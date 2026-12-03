#!/usr/bin/env python3
"""pcm2wav.py ast|babe rom outdir : writes every PCM sample as it is played (8192 Hz, 8-bit mono WAV).
4-bit samples, high nibble first; level n -> 8-bit value n * 17."""
import sys, os, wave
GAME, ROM, OUT = sys.argv[1:4]
rom = open(ROM, 'rb').read()
off = lambda b, a: a if a < 0x4000 else b * 0x4000 + a - 0x4000
w = lambda b, a: rom[off(b, a)] | rom[off(b, a) + 1] << 8
os.makedirs(OUT, exist_ok=True)
items = []
if GAME == 'ast':
    SFX = [(0x11, 0x70C3, 0x3E5A), (0x38, 0x4000, 0x3E4A), (0x20, 0x70C3, 0x3E54), (0x30, 0x70C3, 0x3E46),
           (0x28, 0x70C3, 0x3E52), (0x34, 0x4000, 0x3E4C), (0x26, 0x70C3, 0x3E4E), (0x1C, 0x70C3, 0x3E58),
           (0x1E, 0x70C3, 0x3E56), (0x2E, 0x70C3, 0x3E48), (0x22, 0x70C3, 0x3E52), (0x24, 0x70C3, 0x3E50)]
    for i, (b, a, c) in enumerate(SFX):
        items.append(('ast_sfx%02d_b%02X' % (i, b), b, a, w(0, c) * 16))
    for b, (cb, ca) in ((0x2A, (8, 0x7F25)), (0x1F, (0x15, 0x7EA8)), (0x1D, (0x15, 0x7EA6)), (0x14, (0x3F, 0x7CAE)),
                        (0x29, (0x3F, 0x7CAC)), (0x2F, (0x3F, 0x7CAA)), (0x25, (0x3F, 0x7CA8)), (0x27, (0x3F, 0x7CA6)),
                        (0x2D, (0x3F, 0x7CA4)), (0x2B, (0x3F, 0x7CA2))):
        items.append(('ast_b%02X' % b, b, 0x4000, w(cb, ca) * 16))
else:
    for s in range(4):
        a, n = w(0, 0x3F02 + 4 * s), w(0, 0x3F04 + 4 * s)
        items.append(('babe_pcm%d' % s, 0x1D, a, (n // 16 + 1) * 16))   # as played: length / 16 + 1 blocks
for name, b, a, n in items:
    data = rom[off(b, a): off(b, a) + n]
    pcm = bytearray()
    for x in data:
        pcm += bytes(((x >> 4) * 17, (x & 15) * 17))
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as f:
        f.setnchannels(1); f.setsampwidth(1); f.setframerate(8192); f.writeframes(bytes(pcm))
    print('%-16s %02X:%04X %5d bytes %6.3f s' % (name, b, a, n, 2 * n / 8192))
