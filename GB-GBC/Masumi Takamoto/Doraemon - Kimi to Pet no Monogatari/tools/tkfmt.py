"""Takamoto (Doraemon - Kimi to Pet no Monogatari) sound data: tables, LZ decompression, parsers."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ROMNAME = 'Doraemon - Kimi to Pet no Monogatari (J) [C][!].gbc'


def load_rom():
    for p in (os.path.join(ROOT, 'roms', 'DKP.gbc'), os.path.join(ROOT, ROMNAME)):
        if os.path.exists(p):
            return open(p, 'rb').read()
    raise SystemExit('ROM not found: put it next to tools\\ as "%s" or in roms\\DKP.gbc' % ROMNAME)


SONG_TABLE = 0x3F50      # 3-byte entries: bank, offset (from $4000)
NUM_SONGS = 47
SFX_BANK = 0x20
SFX_TABLE = 0x55A2
ENV_TABLE = 0x3EED
WAVE_PTRS = 0x3EE5
PERIODS = 0x3DE5


class Rom:
    def __init__(self, data):
        self.d = data

    def b(self, bank, a):
        return self.d[a] if a < 0x4000 else self.d[bank * 0x4000 + a - 0x4000]

    def w(self, bank, a):
        return self.b(bank, a) | self.b(bank, a + 1) << 8


def songs(rom):
    out = []
    for i in range(NUM_SONGS):
        a = SONG_TABLE + 3 * i
        out.append((rom.d[a], 0x4000 + (rom.d[a + 1] | rom.d[a + 2] << 8)))
    return out


class BitReader:
    """The driver's bit reader: F holds the bits with a sentinel 1 below them."""
    def __init__(self, rom, bank, ptr):
        self.rom, self.bank, self.ptr = rom, bank, ptr
        self.F = 0

    def byte(self):
        v = self.rom.b(self.bank, self.ptr)
        self.ptr += 1
        return v

    def bit(self):
        c = (self.F >> 7) & 1
        self.F = (self.F << 1) & 0xFF
        if self.F == 0:
            v = self.byte()
            c = v >> 7
            self.F = ((v << 1) | 1) & 0xFF
        return c

    def bits(self, n):
        a = 0
        for _ in range(n):
            a = (a << 1) | self.bit()
        return a

    def read8(self):
        # first bit: if the buffer is empty, a whole byte is read (byte aligned)
        c = (self.F >> 7) & 1
        self.F = (self.F << 1) & 0xFF
        if self.F == 0:
            v = self.byte()
            self.F = 0
            return v
        a = c
        for _ in range(7):
            a = (a << 1) | self.bit()
        return a & 0xFF


def decompress_block(rom, bank, start, limit=None):
    """Decompress one block whose compressed data starts at start (the 03 byte).
    Returns (tokens, data, end) where tokens is a list of ('lit', byte) / ('copy', off5, len3)."""
    br = BitReader(rom, bank, start)
    br.read8()  # first byte skipped
    ring = [0] * 32
    W = 0
    toks = []
    out = []
    end = limit
    while br.ptr < end or (br.ptr == end and (br.F & 0x7F) not in (0,)):
        # stop when all input consumed
        if br.ptr >= end and (br.F & 0xFF) in (0x80, 0):
            break
        f = br.bit()
        if br.ptr > end:
            break
        if f:
            v = br.read8()
            toks.append(('lit', v))
            ring[W] = v; W = (W + 1) & 31
            out.append(v)
        else:
            off = br.bits(5)
            ln = br.bits(3)
            toks.append(('copy', off, ln))
            p = (off - 1) & 0xFF
            for _ in range(ln + 2):
                v = ring[p] if p < 32 else None
                ring[W] = v; W = (W + 1) & 31
                out.append(v)
                p = (p + 1) & 31
    return toks, out, br.ptr, br.F


class Stream:
    """Lazy decompressor, as the driver reads it (ring of 32, read index R, write index W)."""
    def __init__(self, rom, bank, start):
        self.br = BitReader(rom, bank, start)
        self.br.read8()
        self.ring = [0] * 32
        self.R = self.W = 0
        self.toks = []       # (token, input position before, input pos after)
        self.badref = False

    def fill(self):
        br = self.br
        p0 = (br.ptr, br.F)
        if br.bit():
            v = br.read8()
            self.ring[self.W] = v; self.W = (self.W + 1) & 31
            self.toks.append(('lit', v))
        else:
            off = br.bits(5)
            ln = br.bits(3)
            self.toks.append(('copy', off, ln))
            p = (off - 1) & 0xFF
            if p >= 32: self.badref = True
            for _ in range(ln + 2):
                self.ring[self.W] = self.ring[p & 31]
                self.W = (self.W + 1) & 31
                p = (p + 1) & 31

    def get(self):
        if self.R == self.W:
            self.fill()
        v = self.ring[self.R]
        self.R = (self.R + 1) & 31
        return v


def env_release(rom, instr):
    base = ENV_TABLE
    off = rom.w(0, base + 2 + 2 * instr)
    return rom.d[base + off]


def parse_channel(rom, bank, start, ch, maxblocks=500):
    """Follow a music channel as the driver reads it. Returns blocks:
    list of dict(addr, hdr, len, link, events=[(kind, args, mode)], end) and the loop target."""
    base_mode = 'PPWN'[ch]
    blocks = []
    seen = {}
    a = start
    instr = None
    loop_to = None
    while True:
        if a in seen:
            loop_to = a
            break
        seen[a] = len(blocks)
        ln = rom.w(bank, a + 2)
        blk = dict(addr=a, hdr=(rom.b(bank, a), rom.b(bank, a + 1)), len=ln,
                   link_at=a + 4 + ln, link=rom.w(bank, a + 4 + ln), events=[])
        blocks.append(blk)
        s = Stream(rom, bank, a + 4)
        if not blocks[:-1]: mode = base_mode     # after next_block the read goes on with the same table
        nxt = None
        while True:
            c = s.get()
            if c & 0x80:
                blk['events'].append(('wait', (c & 0x7F,), mode))
                mode = base_mode
                continue
            if c == 1:
                n = s.get(); args = [n]
                if n & 0x80: args.append(s.get())
                blk['events'].append(('note', tuple(args), mode))
            elif c == 2:
                blk['events'].append(('off' if mode == 'W' else 'release', (), mode))
                if mode == 'N' and instr is not None and env_release(rom, instr) == 0xFF:
                    mode = 'P'
            elif c == 3:
                blk['events'].append(('cmd3', (s.get(),), mode))
            elif c == 4:
                x = s.get()
                blk['events'].append(('wave' if mode == 'W' else 'instr', (x,), mode))
                if mode != 'W': instr = x
                if mode == 'N': mode = 'P'
            elif c == 5:
                blk['events'].append(('nop', (), mode))
            elif c == 6:
                blk['events'].append(('tempo', (s.get(),), mode))
            elif c == 7:
                blk['events'].append(('next', (), mode))
                if mode in 'WN': mode = 'P'
                if blk['link']:
                    nxt = 0x4000 + blk['link']
                else:
                    nxt = blk['link_at'] + 2
                break
            elif c == 8:
                blk['events'].append(('end', (), mode))
                break
            else:
                blk['events'].append(('bad', (c,), mode))
                break
        blk['stream'] = s
        blk['comp_end'] = s.br.ptr
        if nxt is None:
            break
        a = nxt
        if len(blocks) > maxblocks: break
    return blocks, loop_to


NUM_SFX = 72


def sfx_list(rom):
    out = []
    for i in range(NUM_SFX):
        a = SFX_TABLE + rom.w(SFX_BANK, SFX_TABLE + 2 * i)
        fl = rom.b(SFX_BANK, a)
        p1 = SFX_TABLE + rom.w(SFX_BANK, a + 1) if fl & 1 else None
        p4 = SFX_TABLE + rom.w(SFX_BANK, a + 3) if fl & 2 else None
        out.append((a, fl, p1, p4))
    return out


def parse_sfx(rom, start, kind):
    """kind 'P' (pulse 1) or 'N' (noise). Returns events [(addr, name, args)] following jumps until end or a loop."""
    ev = []
    a = start
    seen = set()
    while True:
        if a in seen:
            break
        seen.add(a)
        c = rom.b(SFX_BANK, a)
        if c & 0x80:
            ev.append((a, 'wait', (c & 0x7F,))); a += 1; continue
        if kind == 'P':
            if c == 1: ev.append((a, 'period', (rom.w(SFX_BANK, a + 1),))); a += 3
            elif c == 2: ev.append((a, 'vel', (rom.b(SFX_BANK, a + 1),))); a += 2
            elif c == 3: ev.append((a, 'instr', (rom.b(SFX_BANK, a + 1),))); a += 2
            elif c == 4: ev.append((a, 'nop', ())); a += 1
            elif c == 5: ev.append((a, 'env_start', ())); a += 1
            elif c == 6: ev.append((a, 'end', ())); break
            elif c == 8: ev.append((a, 'sweep', (rom.b(SFX_BANK, a + 1),))); a += 2
            elif c == 9:
                o = rom.b(SFX_BANK, a + 1); o = o - 256 if o & 0x80 else o
                t = a + 2 + o
                ev.append((a, 'jump', (t,)))
                if t in seen or t <= a or t < start: break
                a = t
            else: ev.append((a, 'bad', (c,))); break
        else:
            if c == 1: ev.append((a, 'nr13_14', (rom.w(SFX_BANK, a + 1),))); a += 3
            elif c == 2: ev.append((a, 'vel', (rom.b(SFX_BANK, a + 1),))); a += 2
            elif c == 3: ev.append((a, 'instr', (rom.b(SFX_BANK, a + 1),))); a += 2
            elif c == 4: ev.append((a, 'nop', ())); a += 1
            elif c == 5: ev.append((a, 'env_start', ())); a += 1
            elif c == 6: ev.append((a, 'end', ())); break
            elif c == 7: ev.append((a, 'nr43', (rom.b(SFX_BANK, a + 1),))); a += 2
            else: ev.append((a, 'bad', (c,))); break
    return ev, a
