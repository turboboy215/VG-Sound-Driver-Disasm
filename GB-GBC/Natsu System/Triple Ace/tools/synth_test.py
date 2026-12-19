"""Synthetic test sounds: patched ROMs (test/<game>_synth.gb) whose song 1 and sound effect 0
use every command, edge values and indices outside the tables; then emulator vs model.
usage: python tools/synth_test.py GAME... | all"""
import os
import random
import sys
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, ROOT, song_headers, rom_path
import verify_emu as V
from emu import Harness
from model_natsu import Model
from annot import code_of

TEST = os.path.join(ROOT, 'test')


def assemble(items, base):
    """items: ints, ('L', name) labels, ('J', name) 16-bit offset from base, ('A', name) absolute"""
    labs = {}
    a = base
    for it in items:
        if isinstance(it, tuple) and it[0] == 'L':
            labs[it[1]] = a
        elif isinstance(it, tuple):
            a += 2
        else:
            a += 1
    out = []
    for it in items:
        if isinstance(it, tuple):
            if it[0] == 'L':
                continue
            v = labs[it[1]] - (base if it[0] == 'J' else 0)
            out += [v & 255, (v >> 8) & 255]
        else:
            out.append(it & 255)
    return out


def hooked_bytes(g):
    code, lo = code_of(g)
    s = set()
    for a, (n, txt, k, t) in code.items():
        if txt.startswith('ldh [$FF') or txt in ('ld [hli], a', 'ld [hl], a', 'ld [hld], a'):
            s.add(a)
    return s


def song_items(g, seed):
    G = GAMES[g]
    v = G['ver']
    rnd = random.Random(seed)
    hk = hooked_bytes(g)
    # noise indices whose table bytes are not hooked instructions (PyBoy would read $DB there)
    okn = [i for i in range(16) if G['noise'] + 2 * i not in hk and G['noise'] + 2 * i + 1 not in hk]
    okp = lambda n: G['period'] + ((2 * n) & 255) not in hk and G['period'] + ((2 * n) & 255) + 1 not in hk
    rn = lambda lo, hi: next(n for n in iter(lambda: rnd.randrange(lo, hi), None) if okp(n))
    st = []
    # channel 0: notes, lengths, loops, detune with carry, ignored commands
    c0 = [('L', 'c0'), 0xF4, 0x01, 10, 3, 1, 0x80 | 20, 0xF7, 0xF1, 0x00, ('L', 'c0a'),
          127, 2, 0, 84, 1, 1, 100, 0, 5, 0x80 | 30, 0xF2, 0x02, ('J', 'c0a'),
          0xF3, 0x03, ('J', 'c0b'), 5, 4, 4, ('L', 'c0b'), 0xF4, 0xF0, 40, 2, 2,
          0xF4, 0xFF, 45, 6, 3, 0, 3, 2, 0x80, 0xF5, 0x80, 0xF6, 0xF0, 50, 5, 9,
          0xFE, 0xF8, 0xF1, 0x05, 0xF3, 0x05, ('J', 'c0c'), 7, 1, 1, ('L', 'c0c'),
          60, 255, 255, 0x80 | 61]
    for i in range(30):
        n = rn(1, 128)
        if rnd.random() < 0.4:
            c0 += [0x80 | n]
        else:
            c0 += [n, rnd.randrange(0, 12), rnd.randrange(0, 14)]
        if rnd.random() < 0.15:
            c0 += [0xF4, rnd.randrange(256)]
    c0 += [0xF0, ('J', 'c0a')]
    # channel 1: duty / envelope, endless with a jump
    c1 = [('L', 'c1'), 0x80 | 12, 0xF5, 0x40, 0xF6, 0xA3, ('L', 'c1a'), 30, 4, 2, 0xF6, 0x00, 31, 3, 3,
          0xF5, 0xC0, 0, 2, 1, 33, 7, 5]
    for i in range(20):
        c1 += [rn(1, 90), rnd.randrange(1, 8), rnd.randrange(0, 8)]
    c1 += [0xF0, ('J', 'c1a')]
    # channel 2: waves (version 3), $F6 without argument on this channel in version 3
    c2 = [('L', 'c2'), 0xF5, 0x01, 20, 5, 4, 0xF6, 0x90, 22, 3, 3, 0xF5, 0x07, 24, 3, 2, 0xF5, 0x0B, 26, 2, 2,
          0xF5, 0x31, 28, 4, 4, 0xFC, 30, 1, 1, 0xFF]
    # channel 3: noise indices, $F5 / $F6 without argument in version 3
    c3 = [('L', 'c3')]
    for i in okn:
        c3 += [0x10 | i, 2, 1]
    c3 += [0xF5, 0x05, 0xF6, 0x40, 0x05, 3, 3, 0x80 | 0x13, 0xF9, 0xF0, ('J', 'c3')]
    items = [0x90, ('J', 'c0'), ('J', 'c1'), ('J', 'c2'), ('J', 'c3')] + c0 + c1 + c2 + c3
    return items


def sfx_items(g):
    v = GAMES[g]['ver']
    if v == '3':
        return [('L', 's'), 0x30, 0x31, 0x00, 0x7F, 0x80, 0xC0, 0xFE, 0xF1, 0xF0, ('A', 's2'), 0x11,
                ('L', 's2'), 0x40, 0x41, 0x00, 0x42, 0xFF]
    return [('L', 's'), 0x30, 0x31, 0x00, 0x01, 0x17, 0x18, 0x7F, 0x80, 0x98, 0xC0, 0xF0, 0xFE, 0x00, 0x40, 0xFF]


def build(g, seed):
    G = GAMES[g]
    rom = bytearray(open(rom_path(g), 'rb').read())
    db, cb = G['data_bank'], G['code_bank']
    off = lambda bank, a: a if a < 0x4000 else bank * 0x4000 + a - 0x4000
    # song 1 goes over the longest song
    hdrs = sorted(set(p for p in song_headers(g) if p >= 0x4000))
    lengths = [(b - a, a) for a, b in zip(hdrs, hdrs[1:])]
    base = max(lengths)[1]
    data = assemble(song_items(g, seed), base)
    assert len(data) < max(lengths)[0]
    for i, b in enumerate(data):
        rom[off(db, base) + i] = b
    t = G['song_table'] + 2
    rom[off(db, t)] = base & 255
    rom[off(db, t + 1)] = base >> 8
    # sound effect 0
    sp = min(set(rom[off(cb, G['sfx_table'] + 2 * i)] | rom[off(cb, G['sfx_table'] + 2 * i + 1)] << 8
                 for i in range(G['nsfx'])))
    sd = assemble(sfx_items(g), sp)
    for i, b in enumerate(sd):
        rom[off(cb, sp) + i] = b
    rom[off(cb, G['sfx_table'])] = sp & 255
    rom[off(cb, G['sfx_table'] + 1)] = sp >> 8
    os.makedirs(TEST, exist_ok=True)
    path = os.path.join(TEST, '%s_synth.gb' % g)
    open(path, 'wb').write(rom)
    return path


def queue(g, seed, steps):
    rnd = random.Random(seed)
    e = V.ent(g)
    db = GAMES[g]['data_bank']
    q = [(db, e['SoundInit'], 0), (db, e['SoundPlay'], 1)]
    for i in range(steps):
        r = rnd.random()
        if r < 0.01:
            q.append((db, e['SfxPlay'], 0))
        elif r < 0.012:
            q.append((db, e['SoundPlay'], 1))
        elif r < 0.014 and 'SoundStop' in e:
            q.append((db, e['SoundStop'], 0))
        elif r < 0.016 and 'SoundResume' in e:
            q.append((db, e['SoundResume'], 0))
        elif r < 0.45:
            q.append((db, e['SfxUpdate'], 0))
        else:
            q.append((db, e['SoundUpdate'], 0))
    return q


def run(g, seed):
    path = build(g, seed)
    q = queue(g, seed, 4000)
    h = Harness(g, path)
    a = h.run(q, V.ram_ranges(g))
    m = Model(g, path)
    for lo, hi in V.ram_ranges(g):
        for x in range(lo, hi):
            m.ram[x] = 0
    m.regs[0xFF25] = 0
    b = m.run(q, V.ent(g))
    nd = sum(1 for i in range(max(len(a), len(b))) if (a[i] if i < len(a) else None) != (b[i] if i < len(b) else None))
    first = next(((i, a[i] if i < len(a) else None, b[i] if i < len(b) else None)
                  for i in range(max(len(a), len(b))) if (a[i] if i < len(a) else None) != (b[i] if i < len(b) else None)), None)
    return len(a), len(b), nd, first


if __name__ == '__main__':
    gl = list(GAMES) if sys.argv[1] == 'all' else sys.argv[1:]
    for g in gl:
        tot = [0, 0]
        for s in range(4):
            la, lb, nd, first = run(g, 100 + s)
            tot[0] += la
            tot[1] += nd
            print('%s synthetic %d: %d writes, model %d, %d differ %s' % (g, s, la, lb, nd, first or ''))
        print('%s synthetic: %d writes, %d differ' % (g, tot[0], tot[1]))
