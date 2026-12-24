"""Synthetic tests: test songs and sound effects with every command (also the unused ones and the
paths the game's data never takes) are written into a copy of the ROM (test/*.gbc) and run in PyBoy
against the model. Writes logs/synth.log."""
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tkfmt
from tkfmt import ROOT, load_rom
from lz import compress
from lzenc import encode_tokens
from verify_emu import Pair

BANK = 0x20
SONG_AT = 0x5E00          # free space in bank $20
SFX_AT = 0x7000
ENV_RAM = 0xC000          # synthetic envelope table in WRAM


def n(p, v=None): return [1, p] if v is None else [1, p | 0x80, v]
def w(t): return [0x80 | t]


def build_song(chans, tokens_override=None):
    """chans: 4 lists of blocks; a block is (events bytes, link) with link 'next', 'loop<k>' or 'end'."""
    out = bytearray(10)
    out[0:2] = b'\x00\x04'
    addr = SONG_AT + 10
    starts = []
    blocks = []
    for c, bl in enumerate(chans):
        starts.append(addr)
        caddr = []
        for j, (ev, link) in enumerate(bl):
            comp = compress(bytes(ev)) if not (tokens_override and (c, j) in tokens_override) else tokens_override[(c, j)]
            caddr.append(addr)
            blocks.append([addr, comp, link, c, caddr])
            addr += 4 + len(comp) + 2
    for c in range(4):
        out[2 + 2 * c:4 + 2 * c] = (starts[c] - 0x4000).to_bytes(2, 'little')
    for a, comp, link, c, caddr in blocks:
        b = bytearray([0, 0]) + len(comp).to_bytes(2, 'little') + comp
        if link == 'next' or link == 'end': b += b'\0\0'
        else: b += (caddr[int(link[4:])] - 0x4000).to_bytes(2, 'little')
        out += b
    return bytes(out)


def patch(rom, song, sfx=None, env=None):
    d = bytearray(rom)
    base = BANK * 0x4000 - 0x4000
    d[base + SONG_AT: base + SONG_AT + len(song)] = song
    t = tkfmt.SONG_TABLE
    d[t] = BANK; d[t + 1:t + 3] = (SONG_AT - 0x4000).to_bytes(2, 'little')
    if sfx:
        d[base + SFX_AT: base + SFX_AT + len(sfx)] = sfx
        d[base + tkfmt.SFX_TABLE: base + tkfmt.SFX_TABLE + 2] = (SFX_AT - tkfmt.SFX_TABLE).to_bytes(2, 'little')
    return bytes(d)


def build_sfx():
    """header + pulse stream + noise stream at SFX_AT (offsets from the SFX table)."""
    T = tkfmt.SFX_TABLE
    p = [2, 0x37, 3, 1, 4, 1, 0x83, 0x07, 5, 8, 0x15, 0x82, 3, 0, 1, 0x40, 0x06, 5, 0x83,
         9, 2, 0x99, 0x99, 1, 0x00, 0x07, 5, 0x81, 9, 0xFC & 0xFF]           # jump back 4 bytes (a loop)
    p += [0x85, 6]
    nz = [2, 0x0C, 3, 2, 4, 7, 0x51, 5, 0x82, 1, 0x34, 0x02, 7, 0x22, 5, 0x84, 6]
    hdr_len = 5
    pa = SFX_AT + hdr_len; na = pa + len(p)
    h = bytes([3]) + (pa - T).to_bytes(2, 'little') + (na - T).to_bytes(2, 'little')
    return h + bytes(p) + bytes(nz)


def env_table():
    """synthetic envelope table in WRAM: count, offsets, data (skip bytes, loops, releases)."""
    envs = [
        [0x05, 0x02, 0xF0, 0x81, 0xA0, 0x03, 0xC3, 0x04, 0xF7, 0xFF],     # skip bytes, release at 5... (index 5 = $03?)
        [0xFF, 0x01, 0xF8, 0x02, 0x81, 0xC4],                            # loop, no release
        [0x03, 0x7F, 0xF5, 0x10, 0x00, 0xFF],                            # long time, volume 0 release
        [0x01, 0x00, 0xF2, 0x01, 0xA3, 0xFF],                            # time 0 (256 steps in effect)
        [0xFF, 0xFF],                                                    # empty
    ]
    out = bytearray()
    out += (len(envs)).to_bytes(2, 'little')
    off = 2 + 2 * len(envs)
    for e in envs:
        out += off.to_bytes(2, 'little'); off += len(e)
    for e in envs: out += bytes(e)
    return bytes(out)


SCENARIOS = {}


def scenario(f):
    SCENARIOS[f.__name__] = f
    return f


@scenario
def all_commands():
    c0 = [6, 0x95, 3, 0x11, 5, 4, 0] + n(0x45, 0x10) + w(3) + [2] + w(2) + n(0x20, 0xFF) + w(4) + n(0x7F, 0x3F) + w(2) + \
         [4, 1] + n(0x30, 0x07) + w(6) + [2] + w(1) + [4, 2] + n(0x50) + w(9) + [2] + w(5) + [6, 0x40] + [4, 3] + n(0x40, 0x31) + w(20) + [7]
    c0b = [4, 0] + n(0x3C, 0x0C) + w(3) + [6, 0xC8] + n(0x3E) + w(2) + [2] + w(3) + [6, 0x30] + [7]
    c1 = [4, 4] + n(0x48, 0x08) + w(1) + [3, 0x22, 5] + n(0x49) + w(7) + [2] + w(2) + [4, 2] + n(0x22, 0x1F) + w(12) + [2] + w(1) + [7]
    c2 = [4, 0] + n(0x40, 0x09) + w(2) + [2] + w(3) + [3, 0x44, 5, 6, 0x41] + n(0x41) + w(4) + [4, 1] + n(0x42) + w(3) + \
         [4, 3] + n(0x43) + w(2) + [4, 7] + n(0x20) + w(1) + [2] + w(3) + [7] + n(0x44) + [4, 2] + [2] + w(2)
    c2b = n(0x30) + w(5) + [2] + w(1) + [7]
    c3 = [4, 0] + n(0x10, 0x10) + w(3) + [2] + w(2) + [3, 1, 5, 6, 0x41] + n(0x47) + w(2) + [4, 4] + n(0x33) + [2] + w(5) + \
         [4, 1] + n(0x22) + w(2) + [2, 3, 9, 5] + w(3) + [7]
    c3b = n(0x11) + w(4) + [2] + w(2) + [7]
    return [[(c0, 'next'), (c0b, 'loop0')], [(c1, 'loop0')], [(c2, 'next'), (c2b, 'loop0')], [(c3, 'next'), (c3b, 'loop0')]]


@scenario
def ends():
    c0 = [6, 0xFF, 4, 0] + n(0x40, 0x10) + w(30) + [8]
    c1 = [4, 0] + n(0x44, 0x10) + w(50) + [8]
    c2 = n(0x47) + w(40) + [8]
    c3 = [4, 0] + n(0x10, 0x0F) + w(20) + n(0x11) + w(20) + [4, 0] + [8]
    return [[(c0, 'end')], [(c1, 'end')], [(c2, 'end')], [(c3, 'end')]]


@scenario
def ends_noise_mode():
    c0 = [6, 0x50, 4, 0] + n(0x40, 0x10) + w(90) + [7]
    c1 = [4, 0] + n(0x44, 0x10) + w(90) + [7]
    c2 = n(0x47) + w(30) + [7] + n(0x48) + w(3) + [8]          # wave: next block, then pulse table end
    c3 = [4, 0] + n(0x10, 0x0F) + w(20) + [8]                   # noise table end
    return [[(c0, 'loop0')], [(c1, 'loop0')], [(c2, 'end')], [(c3, 'end')]]


@scenario
def wait_zero_and_tempos():
    c0 = [6, 1] + [4, 0] + n(0x40, 0x10) + w(3) + [6, 0x94] + w(3) + [6, 0x96] + w(3) + [6, 0xFF] + w(3) + [6, 0] + w(2) + [6, 0x80] + [7]
    c1 = [4, 0] + n(0x44, 0x10) + w(9) + w(0)                    # wait 0: the channel stops
    c2 = n(0x47) + w(30) + [7]
    c3 = [4, 1] + w(1) + n(0x60) + w(7) + [7]                   # instr: pulse table for the note
    return [[(c0, 'loop0')], [(c1, 'end')], [(c2, 'loop0')], [(c3, 'loop0')]]


def offset0_tokens():
    """a block whose stream copies from ring index 31 ($DE8C + 255): offset 0"""
    toks = [('lit', 4), ('lit', 0), ('lit', 1), ('lit', 0x40 | 0x80), ('lit', 0x10)] + [('lit', 0x83), ('lit', 2), ('lit', 0x81)] + \
           [('copy', 0, 0)] + [('lit', 0x82)] * 3 + [('lit', 7)]
    return encode_tokens(toks, 3)


def run(out):
    rom = load_rom()
    os.makedirs(os.path.join(ROOT, 'test'), exist_ok=True)
    total = 0; bad = 0
    sfx = build_sfx()
    for name, f in SCENARIOS.items():
        song = build_song(f())
        for variant in ('plain', 'env', 'sfx'):
            data = patch(rom, song, sfx)
            path = os.path.join(ROOT, 'test', 'synth_%s.gbc' % name)
            open(path, 'wb').write(data)
            p = Pair(path)
            p.reset()
            if variant == 'env':
                et = env_table()
                for i, b in enumerate(et):
                    p.e.mem[ENV_RAM + i] = b; p.m.mem[ENV_RAM + i] = b
                for side in ('e', 'm'):
                    mem = p.e.mem if side == 'e' else p.m.mem
                    mem[0xDE10] = ENV_RAM & 0xFF; mem[0xDE11] = ENV_RAM >> 8
            p.do('play', 0)
            rnd = random.Random(sum(map(ord, name)))
            for i in range(4000):
                if variant == 'sfx' and rnd.random() < 0.01: p.do('sfx', rnd.choice([0, 0, 3, 7, 41, 130]))
                elif variant == 'sfx' and rnd.random() < 0.002: p.do('sfxstop')
                else: p.do('update')
            out('%-22s %-6s %6d writes  %s' % (name, variant, p.writes, p.diff or 'same'))
            total += p.writes; bad += bool(p.diff)
            p.e.close()
    # offset 0 token
    song = build_song([[([], 'loop0')], [([0x80 | 90, 7], 'loop0')], [([0x80 | 90, 7], 'loop0')], [([0x80 | 90, 7], 'loop0')]],
                      tokens_override={(0, 0): offset0_tokens()})
    path = os.path.join(ROOT, 'test', 'synth_offset0.gbc')
    open(path, 'wb').write(patch(rom, song))
    p = Pair(path); p.reset()
    p.e.mem[0xDF8D] = 0x85; p.m.mem[0xDF8D] = 0x85      # what the copy reads at $DE8E + 255
    p.do('play', 0)
    for i in range(2000): p.do('update')
    out('%-22s %-6s %6d writes  %s' % ('offset0', 'plain', p.writes, p.diff or 'same'))
    total += p.writes; bad += bool(p.diff)
    out('synthetic: %d writes, %d runs differ' % (total, bad))
    return bad


if __name__ == '__main__':
    lines = []
    def out(s): print(s); lines.append(s)
    run(out)
    os.makedirs(os.path.join(ROOT, 'logs'), exist_ok=True)
    open(os.path.join(ROOT, 'logs', 'synth.log'), 'w').write('\n'.join(lines) + '\n')
