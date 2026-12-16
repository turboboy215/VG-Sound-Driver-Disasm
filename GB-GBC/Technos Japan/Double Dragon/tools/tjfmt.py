"""Technos Japan GB sound driver: per-game layout and data parsers."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROMDIR = os.path.join(HERE, '..')          # the folder with the original ROMs

# version: 1 = Double Dragon (DD1), 1D = Dig Dug (DIG, RAM moved, Dig Dug hook),
#          2 = Double Dragon II (DD2, optimised, 3-byte period table),
#          3 = Ultraman Ball (UB, + wave and pan commands)
GAMES = {
    'DD1': dict(orphans=[('header', 0x4B82, None)], end=0x640C, rom='Double Dragon (U) [!].gb', bank=2, ram=0xD000, fs=0, jt=True, play=0x4006, update=0x41F6,
                periods=0x4A4D, pstride=2, sounds=0x4ACF, nsounds=48, cmds=0x443D, ncmds=30, ver=1),
    'DIG': dict(orphans=[], end=0x5B09, rom='Dig Dug (E) [!].gb', bank=1, ram=0xCE00, fs=0x10, jt=False, play=0x4000, update=0x41F7,
                periods=0x4A62, pstride=2, sounds=0x4AE4, nsounds=45, cmds=0x4450, ncmds=30, ver=1),
    'DD2': dict(orphans=[('stream', 0x5845, 0)], end=0x7118, rom='Double Dragon 2 (U) [!].gb', bank=2, ram=0xD000, fs=2, jt=True, play=0x4006, update=0x41D9,
                periods=0x497A, pstride=3, sounds=0x4A3D, nsounds=45, cmds=0x43F1, ncmds=30, ver=2),
    'UB': dict(orphans=[], end=0x6682, rom='Ultraman Ball (J) [S][!].gb', bank=4, ram=0xDD00, fs=0, jt=True, play=0x4006, update=0x4225,
               periods=0x4B23, pstride=2, sounds=0x4BA5, nsounds=36, cmds=0x446C, ncmds=32, ver=3),
}

# command lengths (total bytes incl. opcode)
CMDLEN = {0xC0: 2, 0xC1: 2, 0xC2: 2, 0xC3: 2, 0xC4: 2, 0xC5: 2, 0xC6: 2, 0xC7: 2, 0xC8: 2,
          0xC9: 1, 0xCA: 1, 0xCB: 1, 0xCC: 2, 0xCD: 3, 0xCE: 4, 0xCF: 4, 0xD0: 3, 0xD1: 3,
          0xD2: 1, 0xD3: 1, 0xD4: 2, 0xD5: 1, 0xD6: 1, 0xD7: 1, 0xD8: 2, 0xD9: 2, 0xDA: 2,
          0xDB: 4, 0xDC: 1, 0xDD: 1, 0xDE: 3, 0xDF: 2}


class Game:
    def __init__(self, name):
        self.name = name
        self.__dict__.update(GAMES[name])
        self.data = open(os.path.join(ROMDIR, self.rom), 'rb').read()
        self.base = self.bank * 0x4000 - 0x4000

    def b(self, a):
        return self.data[self.base + a] if a >= 0x4000 else self.data[a]

    def w(self, a):
        return self.b(a) | (self.b(a + 1) << 8)

    def sound_ptrs(self):
        return [self.w(self.sounds + 2 * i) for i in range(self.nsounds)]


class Parser:
    """Walks every header reachable from the sound table and every stream,
    instrument, drum table and wave they use. Records items in self.items:
    addr -> (kind, length, extra)."""

    def __init__(self, g):
        self.g = g
        self.items = {}
        self.headers = {}      # addr -> dict
        self.streams = {}      # addr -> set(track)
        self.instr = {}        # addr -> set(track)
        self.drumtabs = {}     # addr -> max index
        self.waves = set()
        self.labels = {}       # addr -> name
        self.cmd_used = {}
        self.events = {}       # addr -> (len, track-kind) for stream events
        self.evt = {}          # addr -> set of tracks
        self.notes_on_drum = {}

    def run(self):
        g = self.g
        for i, p in enumerate(g.sound_ptrs()):
            self.header(p, 'Sound%02d' % (i + 1))
        for kind, a, t in g.orphans:
            if kind == 'header':
                self.header(a, 'UnusedSong')
            else:
                self.labels[a] = 'UnusedSub'
                self.stream(a, t)
        # drum tables may grow as drum streams are parsed; iterate
        changed = True
        while changed:
            changed = False
            for dt, n in list(self.drumtabs.items()):
                for k in range(n + 1):
                    hp = g.w(dt + 2 * k)
                    if hp not in self.headers:
                        self.header(hp, None)
                        changed = True
        return self

    def header(self, a, name):
        g = self.g
        if a in self.headers:
            return
        h = {'addr': a, 'tracks': []}
        self.headers[a] = h
        if name:
            self.labels.setdefault(a, name)
        p = a
        b0 = g.b(p)
        h['music'] = bool(b0 & 0x80)
        h['b0'] = b0
        p += 1
        if not h['music']:
            b1 = g.b(p)
            if b1 & 0x80 and g.w(p + 3) < 0x4000:
                # DD1 sounds 16/18: "prio, $FF" - the driver reads $FF as the
                # repeat flag and then garbage as tracks (see doc)
                h['broken'] = True
                h['len'] = 2
                return
            if b1 & 0x80:
                h['repeat'] = (b1, g.b(p + 1))
                p += 2
        while True:
            t = g.b(p)
            if t & 0x80:
                h['end'] = t
                p += 1
                break
            sp = g.w(p + 1)
            h['tracks'].append((t, sp))
            p += 3
        h['len'] = p - a
        for t, sp in h['tracks']:
            self.stream(sp, t)

    def stream(self, a, t):
        g = self.g
        todo = [(a, t, 0, None)]
        if not hasattr(self, '_seen'):
            self._seen = set()
        while todo:
            p, t, tr, dt0 = todo.pop()
            if (p, t, tr, dt0) in self._seen:
                continue
            self._seen.add((p, t, tr, dt0))
            self.streams.setdefault(p, set()).add(t)
            dtab = dt0
            while True:
                c = g.b(p)
                music = t < 4
                if c < 0x40:
                    n = 1
                elif c < 0xC0:
                    n = 2 if (music and c >= 0x80) else 1
                    if t == 3:
                        idx = ((c & 0x3F) + tr) & 0x3F
                        if dtab is None:
                            self.nodrum = getattr(self, 'nodrum', 0) + 1
                        else:
                            self.drumtabs[dtab] = max(self.drumtabs.get(dtab, 0), idx)
                else:
                    if c - 0xC0 >= g.ncmds:
                        raise ValueError('%s: bad cmd %02X at %04X' % (g.name, c, p))
                    n = CMDLEN[c]
                    self.cmd_used[c] = self.cmd_used.get(c, 0) + 1
                self.events[p] = (n, music)
                self.evt.setdefault(p, set()).add(t)
                if c == 0xCD:
                    ip = g.w(p + 1)
                    if t == 3:
                        dtab = ip
                        self.drumtabs.setdefault(ip, 0)
                    else:
                        self.instr.setdefault(ip, set()).add(t)
                if c == 0xD8:
                    tr = g.b(p + 1)
                if c == 0xDE:
                    self.waves.add(g.w(p + 1))
                if c in (0xD0, 0xD1, 0xCE, 0xCF):
                    tgt = g.w(p + n - 2)
                    todo.append((tgt, t, tr, dtab))
                    self.labels.setdefault(tgt, None)
                if c in (0xD0, 0xD2, 0xD3):
                    break
                p += n



def instr_len(g, a, full):
    if not full:
        return 1
    p = a + 4
    while g.b(p) != 0:
        p += 2
    # release must end at +3
    return p + 1 - a


def coverage(name):
    """Return (game, parser, cov) where cov maps addr -> item tag."""
    import sys
    sys.path.insert(0, HERE)
    from trace import trace
    g = Game(name)
    p = Parser(g).run()
    cov = {}

    def mark(a, n, tag):
        for k in range(n):
            if a + k in cov and cov[a + k] != tag:
                pass
            cov.setdefault(a + k, tag)
    ws = [g.w(g.cmds + 2 * i) for i in range(g.ncmds)]
    # find the jp hl
    jphl = None
    for a in range(g.cmds - 0x20, g.cmds):
        if g.b(a) == 0xE9:
            jphl = a
    entries = [0x4000, 0x4003] if g.jt else [g.play, g.update]
    code, calls = trace(g.b, entries, {jphl: ws})
    for a, (n, m, i) in code.items():
        mark(a, n, 'code')
    mark(g.cmds, 2 * g.ncmds, 'cmdtab')
    mark(g.periods, 65 * g.pstride, 'periods')
    mark(g.sounds, 2 * g.nsounds, 'soundtab')
    for a, h in p.headers.items():
        mark(a, h['len'], 'header')
    for a, (n, mus) in p.events.items():
        mark(a, n, 'stream')
    for a, ts in p.instr.items():
        full = any(t < 4 for t in ts)
        mark(a, instr_len(g, a, full), 'instr')
    for a, n in p.drumtabs.items():
        mark(a, 2 * (n + 1), 'drumtab')
    return g, p, cov, code
