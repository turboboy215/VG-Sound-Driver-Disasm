"""Data walker for the AJG GBA sound driver (Asterix & Obelix: Bash Them All!).
Walks songs (header -> tracks -> order lists -> patterns), instrument macros,
drum (noise) macros, arpeggio lists, SFX streams.  Records every item with its
byte range and type so that a byte-exact data source and a dump can be made."""
import struct

TONE_CMDS = {  # byte: (name, argkind)   argkind: int n = n fixed bytes, or special
    0xCA: ('NEXT', 0), 0xCB: ('END', 0), 0xCC: ('INSTR_N', 1), 0xCD: ('WAIT', 0),
    0xCE: ('REST', 0), 0xCF: ('LENGTH', 1),
    0xD0: ('DUTY_50', 0), 0xD1: ('DUTY_25', 0), 0xD2: ('DUTY_12', 0), 0xD3: ('DUTY_75', 0),
    0xD4: ('ARP_OFF', 0), 0xD5: ('ARP', 1), 0xD6: ('ARP_INLINE', 'arp'), 0xD7: ('ENV', 1),
    0xD8: ('ENV_SEQ', 'envseq'), 0xD9: ('GLIDE', 1), 0xDA: ('GLIDE_OFF', 0),
    0xDB: ('VIBRATO', 3), 0xDC: ('VIB_OFF', 0), 0xDD: ('LEGATO_ON', 0), 0xDE: ('LEGATO_OFF', 0),
    0xDF: ('CH_TRANSPOSE', 1), 0xE0: ('PAN_C', 0), 0xE1: ('PAN_L', 0), 0xE2: ('PAN_R', 0),
    0xE3: ('DETUNE', 1), 0xE4: ('WAVE_INLINE', 16), 0xE5: ('REST_ENV', 1),
    0xE6: ('NOTE_SEQ1', 'arp'), 0xE7: ('NOTE_SEQ2', 'arp'), 0xE8: ('NOTE_SEQ3', 'arp'),
    0xE9: ('SPEED', 1),
}
# commands understood inside an instrument macro (CmdExec, D0-E9); others ignored
MACRO_OK = set(range(0xD0, 0xEA)) - {0xE6, 0xE7, 0xE8}
NOISE_TRACK = {0x00: ('WAIT', 0), 0xCA: ('NEXT', 0), 0xCB: ('END', 0), 0xCD: ('WAIT', 0),
               0xCE: ('WAIT_CE', 0), 0xCF: ('LENGTH', 1), 0xE0: ('PAN_C', 0),
               0xE1: ('PAN_L', 0), 0xE2: ('PAN_R', 0)}
DRUM = {0xCB: ('END', 0), 0xCD: ('WAIT', 0), 0xCE: ('WAIT_CE', 0), 0xCF: ('LENGTH', 1),
        0xD0: ('NOISE_15', 0), 0xD1: ('NOISE_7', 0), 0xD7: ('ENV', 1), 0xD8: ('ENV_SEQ', 'envseq'),
        0xD9: ('GLIDE', 1), 0xDB: ('VIBRATO', 3), 0xDC: ('VIB_OFF', 0), 0xE0: ('PAN_C', 0),
        0xE1: ('PAN_L', 0), 0xE2: ('PAN_R', 0), 0xE5: ('REST_ENV', 1)}
PCM = {0x00: ('WAIT', 0), 0xCA: ('NEXT', 0), 0xCB: ('END', 0), 0xCD: ('WAIT', 0),
       0xCE: ('STOP', 0), 0xCF: ('LENGTH', 1), 0xD0: ('HOLD', 0), 0xE0: ('PAN_C', 0),
       0xE1: ('PAN_L', 0), 0xE2: ('PAN_R', 0)}


class Walker:
    def __init__(self, rom, base=0x08000000):
        self.rom, self.base = rom, base
        self.items = {}     # addr -> (kind, length, info)
        self.events = {}    # addr -> list of (addr, bytes, text) for streams
        self.refs = {}      # addr -> set of referrers (names)
        self.cmdcount = {}
        self.max_instr = {}  # table addr -> max index
        self.max_drum = {}
        self.max_arp = {}
        self.max_sample = {}
        self.errors = []

    def b(self, a): return self.rom[a - self.base]
    def w(self, a): return struct.unpack_from('<I', self.rom, a - self.base)[0]

    def count(self, k):
        self.cmdcount[k] = self.cmdcount.get(k, 0) + 1

    def add(self, a, kind, length, info=None):
        old = self.items.get(a)
        if old and old[1] != length:
            self.errors.append('length clash at %08X %s %s' % (a, old, (kind, length)))
        if not old or old[1] < length:
            self.items[a] = (kind, length, info)

    # ---- variable-length argument helpers -------------------------------
    def arg_len(self, a, kind):
        if isinstance(kind, int): return kind
        if kind == 'arp':      # bytes up to and including CA or CB
            n = 0
            while self.b(a + n) not in (0xCA, 0xCB): n += 1
            return n + 1
        if kind == 'envseq':   # driver: first byte, then bytes until a 0
            n = 1
            while self.b(a + n) != 0: n += 1
            return n + 1
        raise ValueError(kind)

    # ---- tone channel stream ---------------------------------------------
    def tone_stream(self, a, ctx, limit=0x10000):
        """Walk a tone-channel pattern until NEXT or END. ctx: dict with tables."""
        start = a; ev = []
        while True:
            c = self.b(a)
            if c < 0x80:
                ev.append((a, 1, 'NOTE', c)); self.count('t:NOTE'); a += 1; continue
            if c <= 0xAF:
                ev.append((a, 1, 'LEN', c - 0x7F)); self.count('t:LEN'); a += 1; continue
            if c <= 0xC9:
                n = c - 0xB0; ev.append((a, 1, 'INSTR', n)); self.count('t:INSTR')
                self.instr(ctx, n); a += 1; continue
            if c in TONE_CMDS:
                name, k = TONE_CMDS[c]
                l = self.arg_len(a + 1, k)
                args = self.rom[a + 1 - self.base:a + 1 + l - self.base]
                ev.append((a, 1 + l, name, args)); self.count('t:' + name)
                if name == 'INSTR_N': self.instr(ctx, args[0])
                if name == 'ARP': self.arp(ctx, args[0])
                a += 1 + l
                if name in ('NEXT', 'END'): break
                continue
            ev.append((a, 1, 'IGNORED', c)); self.count('t:IGN_%02X' % c); a += 1
        self.events[start] = ev
        self.add(start, 'tone', a - start)
        return a

    def macro(self, a, ctx):
        start = a; ev = []
        while True:
            c = self.b(a)
            if c == 0xCB:
                ev.append((a, 1, 'END', b'')); a += 1; break
            if c in MACRO_OK and c in TONE_CMDS:
                name, k = TONE_CMDS[c]
                l = self.arg_len(a + 1, k)
                args = self.rom[a + 1 - self.base:a + 1 + l - self.base]
                ev.append((a, 1 + l, name, args)); self.count('m:' + name)
                if name == 'ARP': self.arp(ctx, args[0])
                a += 1 + l; continue
            ev.append((a, 1, 'IGNORED', c)); self.count('m:IGN_%02X' % c); a += 1
        self.events[start] = ev
        self.add(start, 'macro', a - start)
        return a

    def instr(self, ctx, n):
        t = ctx.get('instr')
        if not t: self.errors.append('INSTR without table'); return
        self.max_instr[t] = max(self.max_instr.get(t, -1), n)
        p = self.w(t + 4 * n)
        if p and p not in self.events: self.macro(p, ctx)

    def arp(self, ctx, n):
        t = ctx.get('arp')
        if not t: self.errors.append('ARP without table %s' % ctx.get('name')); return
        self.max_arp[t] = max(self.max_arp.get(t, -1), n)

    # ---- noise ---------------------------------------------------------------
    def noise_stream(self, a, ctx):
        start = a; ev = []
        while True:
            c = self.b(a)
            if 0 < c < 0x80:
                ev.append((a, 1, 'DRUM', c)); self.count('n:DRUM')
                t = ctx.get('drum')
                self.max_drum[t] = max(self.max_drum.get(t, 0), c)
                a += 1; continue
            if 0x80 <= c <= 0xAF:
                ev.append((a, 1, 'LEN', c - 0x7F)); self.count('n:LEN'); a += 1; continue
            if c in NOISE_TRACK:
                name, k = NOISE_TRACK[c]; l = k
                args = self.rom[a + 1 - self.base:a + 1 + l - self.base]
                ev.append((a, 1 + l, name, args)); self.count('n:' + name); a += 1 + l
                if name in ('NEXT', 'END'): break
                continue
            ev.append((a, 1, 'IGNORED', c)); self.count('n:IGN_%02X' % c); a += 1
        self.events[start] = ev
        self.add(start, 'noise', a - start)
        return a

    def drum_macro(self, a):
        start = a; ev = []
        while True:
            c = self.b(a)
            if c < 0x80:
                ev.append((a, 1, 'NNOTE', c)); self.count('d:NNOTE'); a += 1; continue
            if c <= 0xAF:
                ev.append((a, 1, 'LEN', c - 0x7F)); self.count('d:LEN'); a += 1; continue
            if c in DRUM:
                name, k = DRUM[c]; l = self.arg_len(a + 1, k)
                args = self.rom[a + 1 - self.base:a + 1 + l - self.base]
                ev.append((a, 1 + l, name, args)); self.count('d:' + name); a += 1 + l
                if name == 'END': break
                continue
            ev.append((a, 1, 'IGNORED', c)); self.count('d:IGN_%02X' % c); a += 1
        self.events[start] = ev
        self.add(start, 'drum', a - start)
        return a

    # ---- pcm -----------------------------------------------------------------
    def pcm_stream(self, a, ctx):
        start = a; ev = []
        while True:
            c = self.b(a)
            if 0 < c < 0x80:
                ev.append((a, 1, 'SAMPLE', c)); self.count('p:SAMPLE')
                t = ctx.get('sample')
                self.max_sample[t] = max(self.max_sample.get(t, 0), c)
                a += 1; continue
            if 0x80 <= c <= 0xAF:
                ev.append((a, 1, 'LEN', c - 0x7F)); self.count('p:LEN'); a += 1; continue
            if c in PCM:
                name, k = PCM[c]; l = k
                args = self.rom[a + 1 - self.base:a + 1 + l - self.base]
                ev.append((a, 1 + l, name, args)); self.count('p:' + name); a += 1 + l
                if name in ('NEXT', 'END'): break
                continue
            ev.append((a, 1, 'IGNORED', c)); self.count('p:IGN_%02X' % c); a += 1
        self.events[start] = ev
        self.add(start, 'pcm', a - start)
        return a

    # ---- order list ------------------------------------------------------------
    def order(self, a, kind, ctx):
        pats = []; i = 0
        while True:
            v = self.w(a + 4 * i)
            if v == 0:
                i += 1; break
            if v == 1:
                loop = self.w(a + 4 * (i + 1)); i += 2; pats.append(('LOOP', loop)); break
            pats.append(('PAT', v)); i += 1
        self.add(a, 'order', 4 * i, pats)
        for t, v in pats:
            if t == 'PAT':
                {'tone': self.tone_stream, 'noise': self.noise_stream,
                 'pcm': self.pcm_stream}[kind](v, ctx)
        return pats

    def song(self, idx, a):
        instr, drum, sample, arp = (self.w(a + 4 * k) for k in range(4))
        ctx = {'instr': instr, 'drum': drum, 'sample': sample, 'arp': arp}
        tracks = []; q = a + 16
        while self.w(q):
            tracks.append((self.w(q), self.b(q + 4))); q += 8
        self.add(a, 'song', q + 4 - a, (idx, ctx, tracks))
        for ol, ch in tracks:
            kind = 'tone' if ch <= 5 else 'noise' if ch <= 7 else 'pcm'
            self.order(ol, kind, ctx)
        return ctx, tracks

    def finish_tables(self):
        """Walk instrument/drum/arp tables now that the highest index is known."""
        for t, m in self.max_instr.items():
            self.add(t, 'instr_tab', 4 * (m + 1))
        for t, m in self.max_drum.items():
            if not t: continue
            self.add(t, 'drum_tab', 4 * m)
            for i in range(m):
                p = self.w(t + 4 * i)
                if p: self.drum_macro(p)
        for t, m in self.max_arp.items():
            self.add(t, 'arp_tab', 4 * (m + 1))
            for i in range(m + 1):
                p = self.w(t + 4 * i)
                if p: self.add(p, 'arp', self.arg_len(p, 'arp'))
