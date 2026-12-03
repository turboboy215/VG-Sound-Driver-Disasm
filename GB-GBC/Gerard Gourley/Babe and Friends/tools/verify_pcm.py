#!/usr/bin/env python3
"""Plays every PCM sample through the original ROM's own player in PyBoy and checks, block by block,
that wave RAM receives the expected 16 bytes; reports block counts and the block rate.
  python verify_pcm.py ast  "All Star Tennis 2000 (E) [C][!].gbc"
  python verify_pcm.py babe "Babe and Friends (E) (M5) [C][!].gbc"
"""
import sys
from pyboy import PyBoy

GAME, ROMPATH = sys.argv[1], sys.argv[2]
rom = open(ROMPATH, 'rb').read()
off = lambda b, a: a if a < 0x4000 else b * 0x4000 + a - 0x4000
w = lambda b, a: rom[off(b, a)] | rom[off(b, a) + 1] << 8


def boot():
    pb = PyBoy(ROMPATH, window='null', sound_emulated=True, cgb=True)
    pb.set_emulation_speed(0)
    pb.tick(240)
    return pb


bad = 0
if GAME == 'ast':
    SFX = [(0x11, 0x70C3, 0x3E5A), (0x38, 0x4000, 0x3E4A), (0x20, 0x70C3, 0x3E54), (0x30, 0x70C3, 0x3E46),
           (0x28, 0x70C3, 0x3E52), (0x34, 0x4000, 0x3E4C), (0x26, 0x70C3, 0x3E4E), (0x1C, 0x70C3, 0x3E58),
           (0x1E, 0x70C3, 0x3E56), (0x2E, 0x70C3, 0x3E48), (0x22, 0x70C3, 0x3E50 + 2), (0x24, 0x70C3, 0x3E50)]
    tests = []
    for i in range(12):   # through PlayPcmSfx(id, bank): exercises the switch and the const lengths
        b, a, c = SFX[i]
        tests.append(('sfx %2d' % i, b, a, w(0, c), i))
    for b, (cb, ca) in ((0x2A, (8, 0x7F25)), (0x1F, (0x15, 0x7EA8)), (0x1D, (0x15, 0x7EA6)), (0x14, (0x3F, 0x7CAE)),
                        (0x29, (0x3F, 0x7CAC)), (0x2F, (0x3F, 0x7CAA)), (0x25, (0x3F, 0x7CA8)), (0x27, (0x3F, 0x7CA6)),
                        (0x2D, (0x3F, 0x7CA4)), (0x2B, (0x3F, 0x7CA2))):
        tests.append(('bank %02X' % b, b, 0x4000, w(cb, ca), None))
    for name, b, a, n, sid in tests:
        pb = boot()
        if sid is not None:
            # di; ld sp,$DE00; xor a; ldh [rIE],a; ld a,1; push af; inc sp; ld a,id; push af; inc sp;
            # call PlayPcmSfx; add sp,2; jr @
            h = [0xF3, 0x31, 0x00, 0xDE, 0xAF, 0xE0, 0xFF, 0x3E, 0x01, 0xF5, 0x33, 0x3E, sid, 0xF5, 0x33,
                 0xCD, 0x60, 0x14, 0xE8, 0x02, 0x18, 0xFE]
        else:
            h = [0xF3, 0x31, 0x00, 0xDE, 0xAF, 0xE0, 0xFF, 0x3E, 0x01, 0xEA, 0x9C, 0xC5,
                 0x3E, a & 0xFF, 0xEA, 0x96, 0xC5, 0x3E, a >> 8, 0xEA, 0x97, 0xC5,
                 0x3E, n & 0xFF, 0xEA, 0x98, 0xC5, 0x3E, n >> 8, 0xEA, 0x99, 0xC5, 0x3E, b, 0xEA, 0x9B, 0xC5,
                 0xCD, 0x87, 0x33, 0x18, 0xFE]
        for i, x in enumerate(h): pb.memory[0xDF00 + i] = x
        st = dict(blk=0, err=0, done=False)

        def blk(_):
            exp = rom[off(b, a) + 16 * st['blk']: off(b, a) + 16 * st['blk'] + 16]
            got = bytes(pb.memory[0xFF30 + i] for i in range(16))
            if got != exp: st['err'] += 1
            st['blk'] += 1

        pb.hook_register(0, 0x33C0, blk, None)
        pb.hook_register(0, 0x33DC, lambda _: st.__setitem__('done', True), None)
        pb.register_file.PC = 0xDF00
        t = 0
        while not st['done'] and t < 2000:
            pb.tick(1); t += 1
        ok = st['done'] and st['blk'] == n and st['err'] == 0
        bad += not ok
        print('%-8s %02X:%04X  %3d blocks expected, %3d played, %d wrong  %s' % (name, b, a, n, st['blk'], st['err'],
                                                                              'OK' if ok else 'FAIL'))
        pb.stop(save=False)
else:
    for s in range(4):
        a, n = w(0, 0x3F02 + 4 * s), w(0, 0x3F04 + 4 * s)
        pb = boot()
        ds = pb.memory[0xCC58]
        # di; ld sp,$DE00; xor a; ldh [rIE],a; ld a,1; ld [wCurBank],a; ld a,s; call PcmStart; ei; jr @
        h = [0xF3, 0x31, 0x00, 0xDE, 0xAF, 0xE0, 0xFF, 0x3E, 0x01, 0xEA, 0x00, 0x21, 0xEA, 0xEB, 0xCF,
             0x3E, s, 0xCD, 0x12, 0x3F, 0xFB, 0x18, 0xFE]
        for i, x in enumerate(h): pb.memory[0xDF00 + i] = x
        st = dict(blk=0, err=0, done=False, first=None, last=None, t=0)

        def blk(_):
            exp = rom[off(0x1D, a) + 16 * st['blk']: off(0x1D, a) + 16 * st['blk'] + 16]
            got = bytes(pb.memory[0xFF30 + i] for i in range(16))
            if got != exp: st['err'] += 1
            if st['first'] is None: st['first'] = st['t']
            st['last'] = st['t']
            st['blk'] += 1

        pb.hook_register(0x1D, 0x53B2, blk, None)
        pb.hook_register(0x1D, 0x53D6, lambda _: st.__setitem__('done', True), None)
        pb.register_file.PC = 0xDF00
        while not st['done'] and st['t'] < 2000:
            pb.tick(1); st['t'] += 1
        exp_blocks = n // 16 + 1
        rate = (st['blk'] - 1) / max(1, st['last'] - st['first']) * 59.7275
        ok = st['done'] and st['blk'] == exp_blocks and st['err'] == 0
        bad += not ok
        print('sample %d 1D:%04X len %4d: %3d blocks expected, %3d played, %d wrong, %.1f blocks/s '
              '(KEY1 %02X, wDoubleSpeed %d)  %s' % (s, a, n, exp_blocks, st['blk'], st['err'], rate,
                                                    pb.memory[0xFF4D], ds, 'OK' if ok else 'FAIL'))
        pb.stop(save=False)
sys.exit(1 if bad else 0)
