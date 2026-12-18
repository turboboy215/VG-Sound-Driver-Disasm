"""Synthetic test sounds for what the games use rarely or never.

Writes patched ROM copies to test/ with five test sounds (ids 0-4) in place of
the first streams, then runs them in PyBoy and in the model:
  ids 0-3  music on slots 2-5 (channels 0-3): every command, all envelope
           shapes, loops, jumps, alternate table, high octaves, wait, speed
  id 4     sound effect on slot 0, channel 1 (claims channel 1 from the music)
python tools/synth_test.py [GAME ...]
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F
from model_tose import Model, TABLES, VERSION
from emu import Emu, ENTRY
from verify_emu import compare


def ev(*b):
    return list(b)


def stream_ch0():
    s = [0x01, 0x02, 0x0F, 0x00]                     # speed 1, duty 2, vol F, sweep 0
    e = []
    e += ev(0xAF, 0x00, 0xA6, 0x77, 0xA1, 0x00, 0xA2, 0x01)
    e += ev(0xFD, 0xFE)                              # mark (step 6)
    e += ev(0x20, 4, 0xA3, 0x12, 0x34, 6, 0xA0, 0x8A, 0x17, 3)
    e += ev(0xD3, 0x02, 0x30, 10, 0xE4, 0x01, 0x32, 10)
    e += ev(0xA0, 0x0A, 0xC3, 0x30, 0x29, 20, 0xC1, 0x08, 0x2B, 9, 0xC9, 0xF0, 0x25, 30)
    e += ev(0xA7, 5, 0xAE, 0x10, 0x20, 3, 0xAE, 0x00, 0x20, 3)
    e += ev(0xA4, 0x12, 0xA8, 0, 0xA9, 0, 0xAA, 0, 0xAB, 0, 0xAC, 0, 0xAD, 0)
    e += ev(0xA5, 0x01, 0xA5, 0x10, 0x24, 2, 0x2C, 3, 0x6B, 2, 0x9B, 2, 0x00, 2)
    e += ev(0xA3, 0x80, 0xA3, 0x47, 0x15, 16, 0xA3, 0x65, 0x45, 8)
    e += ev(0xB2, 0x00)                              # loop to the mark, 3 passes
    e += ev(0xFD, 0xFE, 0x27, 2)
    st = 2 + len(e) // 2 - 1                         # step of the note above
    e += ev(0xB1, st, 0xAF, 0x03, 0x24, 4, 0xF0, 0x00, 0xFE, 0xFE)
    e += ev(0xA0, 0x0F, 0xC5, 0x08, 0x20, 12, 0xC7, 0x40, 0x22, 12, 0xC2, 0x80, 0x24, 30)
    e += ev(0xA0, 0x0C, 0xC4, 0x18, 0x20, 12, 0xC6, 0x50, 0x22, 12, 0xC8, 0x10, 0x24, 30)
    e += ev(0xA0, 0x8F, 0xC5, 0x08, 0x20, 12)        # envelope command ignored (env bits)
    e += ev(0xB0, 0x00, 0xFF)                        # jump to the mark forever
    return s + e


def stream_ch1():
    s = [0x00, 0x01, 0x0A, 0x00]
    e = []
    e += ev(0xFD, 0xFE)
    for shape in range(1, 11):
        for vol, ln in ((0x0F, 0x08), (0x07, 0x24), (0x03, 0x60), (0x0B, 0xC0)):
            e += ev(0xA0, vol, 0xC0 | shape, ln, 0x30 + (shape % 12), 6)
    e += ev(0xA0, 0x08, 0xD5, 0x01, 0x30, 20, 0xE9, 0x02, 0x31, 30, 0xD2, 0x03, 0x32, 8)
    e += ev(0xB0, 0x02)                              # jump to step 2 (absolute)
    return s + e


def stream_ch2():
    s = [0x00, 20, 0x02, 0x01]                       # decay length 20, NR32 $20, wave 1
    e = []
    e += ev(0xFD, 0xFE)
    e += ev(0x20, 8, 0x24, 8, 0xA2, 10, 0x27, 12, 0xA0, 0x04, 0x30, 6, 0x1F, 4)
    e += ev(0xA1, 0x02, 0x22, 6, 0xA1, 0x00, 0xD3, 0x01, 0xE2, 0x01, 0xC3, 0x10, 0x25, 6)
    e += ev(0xA3, 0x21, 0x29, 20, 0xA3, 0x80, 0xA7, 4, 0x2D, 4, 0xA2, 0, 0x2B, 10)
    e += ev(0xB3, 0x00)
    e += ev(0xB0, 0x00)
    return s + e


def stream_ch3():
    s = [0x00, 0x00, 0xF1, 0x00]
    e = []
    e += ev(0xFD, 0xFE)
    for n in range(16):
        e += ev(n, 2)
    e += ev(0x1F, 3, 0x20, 2, 0x45, 2, 0x78, 3, 0x9E, 2)
    e += ev(0xA0, 0x0C, 0xC2, 0x20, 0x03, 8, 0xA0, 0x08, 0xD2, 0x01, 0x04, 6, 0xE3, 0x01, 0x05, 6)
    e += ev(0xA3, 0x31, 0x06, 4)
    e += ev(0xB1, 0x00)
    e += ev(0xFF)
    return s + e


def stream_sfx():
    s = [0x00, 0x03, 0x0F, 0x00]
    e = ev(0x40, 3, 0xA5, 0x01, 0x47, 3, 0x1F, 2, 0x52, 4, 0xFF)
    return s + e


def build(game):
    rom = bytearray(F.load(game))
    v = VERSION[game]
    ss = 21 if v == 1 else 25
    out = []
    for bank, tab, _ in F.GAMES[game]['data_banks']:
        h, end = F.headers(rom, bank, tab)
        a = end
        streams = [stream_ch0(), stream_ch1(), stream_ch2(), stream_ch3(), stream_sfx()]
        slots = [(2, 0), (3, 1), (4, 2), (5, 3), (0, 1)]
        ptrs = []
        for s in streams:
            ptrs.append(a)
            for i, b in enumerate(s):
                rom[bank * 0x4000 + a + i - 0x4000] = b
            a += len(s)
        for i, ((sl, ch), p) in enumerate(zip(slots, ptrs)):
            o = bank * 0x4000 + tab + i * 4 - 0x4000
            rom[o:o + 4] = bytes([sl * ss, ch, p & 255, p >> 8])
        out.append(bank)
    os.makedirs('test', exist_ok=True)
    p = os.path.join('test', F.GAMES[game]['rom'])
    open(p, 'wb').write(rom)
    return bytes(rom), out


def run(game, steps=4000, seed=3):
    rom, banks = build(game)
    tot = 0; bad = 0
    rnd = random.Random(seed)
    for bank in banks[:1]:
        for scen in range(4):
            e = Emu(game, bank, folder='test')
            m = Model(game, rom)
            m.bank = bank
            E = ENTRY[game]

            def call(calls):
                e.run([(E[n], a) for n, a in calls])
                for n, a in calls:
                    getattr(m, n)(a) if n not in ('setup', 'init', 'update') else getattr(m, n)()
                m.step_no += 1
            if game == 'HLR':
                call([('setup', 0)])
            call([('init', 0)])
            call([('play4', 0), ('update', 0)])
            for k in range(steps):
                c = []
                if scen >= 1 and rnd.random() < 0.01:
                    c.append(('play', 4))
                if scen >= 2 and rnd.random() < 0.003:
                    c.append(('play4', 0))
                if game == 'CS4' and scen == 3 and rnd.random() < 0.01:
                    val = rnd.choice([0, 0x80])
                    e.setmem(0xDD9F, val)
                    m.musicon = val
                c.append(('update', 0))
                call(c)
            r = compare(e.log, m.log, f'{game} synthetic scenario {scen}')
            tot += len(e.log)
            if r:
                print(r); bad += 1
            e.stop()
    print(f'{game}: synthetic, 4 scenarios x {steps} steps, {tot} writes, {bad} differ')


if __name__ == '__main__':
    for g in sys.argv[1:] or ['HLR', 'YC', 'CS4', 'KBB']:
        run(g)
