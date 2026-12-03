#!/usr/bin/env python3
"""verify.py rom built.gbc ranges.txt : compare the listed (bank, start, end) ranges byte by byte."""
import sys
rom = open(sys.argv[1], 'rb').read(); out = open(sys.argv[2], 'rb').read()
bad = 0; total = 0
for line in open(sys.argv[3]):
    b, s, e = (int(x, 16) for x in line.split())
    o = s if s < 0x4000 else b * 0x4000 + s - 0x4000
    n = e - s; total += n
    if rom[o:o + n] != out[o:o + n]:
        bad += 1
        i = next(i for i in range(n) if o + i >= len(out) or rom[o + i] != out[o + i])
        print('MISMATCH %02X:%04X-%04X first diff at %04X' % (b, s, e - 1, s + i))
print('%d ranges, %d bytes, %d mismatching' % (sum(1 for _ in open(sys.argv[3])), total, bad))
sys.exit(1 if bad else 0)
