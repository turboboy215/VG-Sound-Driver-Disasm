"""NMK sound driver data format: per-game layout and parsers.

Shared by the disassembly generator, the checks and the statistics script.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# Per-game layout (all in ROM bank 1). Addresses found from the driver code operands.
GAMES = {
    'RC1': dict(rom="Rolan's Curse (U) [!].gb", short='RC1', base=0x5E80, jtab=0x65A6,
                stack=0x6693, lengths=0x66A2, periods=0x66D3, waves=0x6763,
                vibtab=0x6803, envtab=0x684B, sndtab=0x69F2, nsnd=64, version=1,
                octtab=0x6221, noisetab=0x64B0),
    'NT': dict(rom="Ninja Taro (U) [!].gb", short='NT', base=0x5E80, jtab=0x65A4,
               stack=0x6691, lengths=0x66A0, periods=0x66D1, waves=0x6761,
               vibtab=0x6821, envtab=0x6881, sndtab=0x6A96, nsnd=64, version=2,
               octtab=0x6221, noisetab=0x64AE),
    'RC2': dict(rom="Rolan's Curse II (U) [!].gb", short='RC2', base=0x5580, jtab=0x5C64,
                stack=0x5D51, lengths=0x7F35, periods=0x7F66, waves=0x7EE6,
                vibtab=0x7EBA, envtab=0x7DE5, sndtab=0x5D61, nsnd=49, version=3,
                octtab=0x58E1, noisetab=0x5B6E),
}

# Number of parameter bytes after each command byte $E0-$FF
CMD_PARAMS = {0xE0: 2, 0xE1: 1, 0xE2: 1, 0xE9: 1, 0xEA: 1, 0xF4: 1, 0xFB: 1,
              0xF9: 2, 0xFA: 2, 0xFC: 2, 0xFD: 2}


class Rom:
    def __init__(self, path, bank=1):
        self.d = open(path, 'rb').read()
        self.bank = bank

    def b(self, a):
        return self.d[self.bank * 0x4000 + a - 0x4000]

    def w(self, a):
        return self.b(a) | self.b(a + 1) << 8


def ev_len(op):
    if op < 0xE0:
        return 1
    return 1 + CMD_PARAMS.get(op, 0)


def parse_stream(rom, start, seen=None):
    """Follow a track stream from start. Returns dict addr -> (op, params bytes),
    and a set of branch targets (jumps/loops/calls) for labels."""
    seen = {} if seen is None else seen
    targets = set()
    todo = [start]
    while todo:
        a = todo.pop()
        while a not in seen:
            op = rom.b(a)
            n = ev_len(op)
            seen[a] = bytes(rom.b(a + i) for i in range(n))
            if op in (0xF9, 0xFA, 0xFC, 0xFD):
                t = rom.w(a + 1)
                if op == 0xFC:
                    targets.add(t)          # loop target is t (+2 is where it resumes)
                    todo.append(t + 2)
                else:
                    targets.add(t)
                    todo.append(t)
            if op in (0xF9, 0xFE, 0xFF):
                break
            a += n
    return seen, targets


def env_data(rom, start):
    """Volume / pitch envelope: (value, frames) pairs, $80 x = pan, $FF ends."""
    out = []
    a = start
    while True:
        v = rom.b(a)
        if v == 0xFF:
            out.append((a, (0xFF,)))
            return out, a + 1
        out.append((a, (v, rom.b(a + 1))))
        a += 2


def vib_data(rom, start):
    """Vibrato: header, then (value, frames) pairs, $FF loops back."""
    out = [(start, (rom.b(start),))]
    a = start + 1
    while True:
        v = rom.b(a)
        if v == 0xFF:
            out.append((a, (0xFF,)))
            return out, a + 1
        out.append((a, (v, rom.b(a + 1))))
        a += 2


def sound_headers(rom, g):
    """Returns list of (sound id, header addr, [(track, ptr)], header end)."""
    res = []
    for i in range(g['nsnd']):
        h = rom.w(g['sndtab'] + 2 * i)
        a = h
        tr = []
        while rom.b(a) != 0xFF:
            tr.append((rom.b(a), rom.w(a + 1)))
            a += 3
        res.append((i, h, tr, a + 1))
    return res


def table_count(rom, tab, first_data):
    return (first_data - tab) // 2


def rompath(key, folder=None):
    folder = folder or os.path.join(HERE, '..')
    return os.path.join(folder, GAMES[key]['rom'])


_maps = {}


def addr_map(key, folder=None):
    """Map RC1 driver-code addresses to the same instruction in another game."""
    if key in _maps:
        return _maps[key]
    import difflib, re
    from gbtrace import trace
    lists = {}
    for k in ('RC1', key):
        g = GAMES[k]
        r = Rom(rompath(k, folder))
        e = g['base']
        c, _, _ = trace(r.d, 1, [e, e + 3, e + 6, g['jtab']], jtabs={g['jtab']: 32})
        pcs = sorted(c)
        lists[k] = (pcs, [re.sub(r'\$[0-9A-F]{4}', 'X', c[p][1]) for p in pcs])
    a, b = lists['RC1'], lists[key]
    m = {}
    sm = difflib.SequenceMatcher(None, a[1], b[1], autojunk=False)
    for blk in sm.get_matching_blocks():
        for i in range(blk.size):
            m[a[0][blk.a + i]] = b[0][blk.b + i]
    _maps[key] = m
    return m
