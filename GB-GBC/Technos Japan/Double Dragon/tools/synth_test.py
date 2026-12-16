"""Synthetic test: commands and paths the game data never uses.

Builds patched copies of the Double Dragon and Ultraman Ball ROMs with test
sounds written into unused space (DD1: the unused song at $4B82, UB: the
unused instruments at $6599), then compares the model with the emulator.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tjfmt
from tjfmt import GAMES

ROMS = tjfmt.ROMDIR
TEST = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'test')


def patch(src, dst, bank, writes):
    d = bytearray(open(os.path.join(ROMS, GAMES[src]['rom']), 'rb').read())
    for a, bs in writes:
        o = bank * 0x4000 + a - 0x4000
        d[o:o + len(bs)] = bytes(bs)
    os.makedirs(TEST, exist_ok=True)
    open(os.path.join(TEST, dst), 'wb').write(d)


def w(v):
    return [v & 0xFF, v >> 8]


def build():
    # ---------------- DD1: region $4B82-$4E9B, sound ids 16 and 18 repointed
    base = 0x4B82
    hdrA = base
    t0 = hdrA + 14
    T0 = ([0xCC, 0xB0, 0xCD] + w(0x632A) + [0xDB, 2, 0xFE, 3, 0x0C, 0xC7, 0x80,
          0x80 + 27, 0x20, 0xC5, 0x10, 0xC6, 0x33, 0xD4, 0x15, 0xD5, 0xDD, 0x4F, 0xDC, 0x50,
          0xC3, 0xF0, 0x51, 0xC3, 0x30, 0x52, 0xC1, 0x02, 0x53,
          0xDB, 0, 0x7F, 0x7F, 0x54, 0x55, 0x56, 0x57, 0xD9, 0x05, 0x58, 0x59, 0xD3])
    t1 = t0 + len(T0)
    T1 = ([0xCD] + w(0x6335) + [0x0C, 0x4C, 0x4D, 0xD6, 0x4E, 0x4F, 0x50, 0xD7, 0xC8, 0x04,
          0x80 + 30, 0x40, 0x80 + 31, 0xC0, 0x51, 0xD3])
    t2 = t1 + len(T1)
    T2 = [0xCD] + w(0x63F8) + [0x18, 0x40 + 20, 0x40 + 22, 0x40 + 24, 0xD3]
    t3 = t2 + len(T2)
    T3 = [0xCD] + w(0x4B25) + [0x0C, 0x40, 0x41, 0x42, 0x43, 0x40, 0xD3]
    HA = [0xFF, 0] + w(t0) + [1] + w(t1) + [2] + w(t2) + [3] + w(t3) + [0xFF]
    assert len(HA) == 14
    hdrB = t3 + len(T3)
    t4 = hdrB + 8
    T4 = ([0xCD] + w(0x6408) + [0xC4, 0xF0, 0xCA, 0xC0, 0x45, 0x04, 0xC5, 0xF0, 0x04, 0xC5, 0x10, 0x04,
          0xC2, 0x80, 0x04, 0xD3])
    t6 = t4 + len(T4)
    T6 = [0xC4, 0x20, 0xCA, 0xC0, 0x50, 0x06, 0xC5, 0x20, 0x06, 0xC2, 0x40, 0x06, 0xD3]
    HB = [0x7F, 4] + w(t4) + [6] + w(t6) + [0xFF]
    end = t6 + len(T6)
    assert end <= 0x4E9C
    writes = [(hdrA, HA + T0 + T1 + T2 + T3), (hdrB, HB + T4 + T6),
              (0x4ACF + 2 * 15, w(hdrA)), (0x4ACF + 2 * 17, w(hdrB))]
    patch('DD1', 'DD1T.gb', 2, writes)

    # ---------------- UB: region $6599-$6610, sound ids 22 and 23 repointed
    base = 0x6599
    hA = base
    u0 = hA + 5
    U0 = ([0xCC, 0xC0, 0xCD] + w(0x6611) + [0xDF, 2, 0x0C, 0x4F, 0xDF, 1, 0x50, 0xDF, 3, 0x51,
          0xDE] + w(0x4089) + [0x52, 0xD3])
    HA = [0xFF, 0] + w(u0) + [0xFF]
    hB = u0 + len(U0)
    u5 = hB + 8
    U5 = [0xCD] + w(0x667E) + [0xC4, 0xF0, 0xCA, 0xC0, 0x45, 0x04, 0xC5, 0xF0, 0x04, 0xD3]
    u6 = u5 + len(U5)
    U6 = [0xC4, 0x20, 0xCA, 0xC0, 0x50, 0x06, 0xC5, 0x20, 0x06, 0xDE] + w(0x4099) + [0x04, 0xD3]
    HB = [0x7F, 5] + w(u5) + [6] + w(u6) + [0xFF]
    end = u6 + len(U6)
    assert end <= 0x6611, hex(end)
    writes = [(hA, HA + U0), (hB, HB + U5 + U6), (0x4BA5 + 2 * 21, w(hA)), (0x4BA5 + 2 * 22, w(hB))]
    patch('UB', 'UBT.gb', 4, writes)


def register():
    GAMES['DD1T'] = dict(GAMES['DD1'], rom=os.path.join('test', 'DD1T.gb'), orphans=[])
    GAMES['UBT'] = dict(GAMES['UB'], rom=os.path.join('test', 'UBT.gb'))


if __name__ == '__main__':
    build()
    register()
    from emu_log import Emu
    import model_tj
    from model_tj import Model
    from verify_emu import compare

    class M(Model):
        def __init__(self, name):
            Model.__init__(self, name)
            self.name = name[:-1]           # same code paths as the real game
    tests = {'DD1T': [[(0, 0), (16, 0)], [(0, 0), (18, 0)], [(0, 0), (33, 0), (120, 18), (200, 16), (420, 0x85)],
                      [(0, 0), (16, 0), (30, 0xFE), (60, 0xFF), (90, 0xF0, 3)]],
             'UBT': [[(0, 0), (22, 0)], [(0, 0), (23, 0)], [(0, 0), (24, 0), (150, 23), (300, 22), (330, 23)]]}
    bad = 0
    for name, scs in tests.items():
        for k, sc in enumerate(scs):
            e = Emu(name)
            m = M(name)
            ev = {i: x for i, x in enumerate(sc[:2])}
            ev.update({x[0]: x[1:] for x in sc[2:]})
            ev[0] = (0,)
            ev[1] = (sc[1][0],)
            for t in range(600):
                for x in (e, m):
                    if t in ev:
                        x.step(*ev[t])
                    else:
                        x.step()
            ok = compare(e, m, '%s test %d' % (name, k), sys.stdout)
            print('%s test %d: %d writes, %s' % (name, k, len(e.log), 'same' if ok else 'DIFFERENT'))
            bad += not ok
            e.close()
    sys.exit(1 if bad else 0)
