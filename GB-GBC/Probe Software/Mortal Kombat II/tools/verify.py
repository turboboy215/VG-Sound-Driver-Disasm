"""Compare a rebuilt ROM against the original over the sound bank range.
usage: verify.py original.gb rebuilt.gb bank start end"""
import sys
o = open(sys.argv[1], 'rb').read(); r = open(sys.argv[2], 'rb').read()
bank, s, e = int(sys.argv[3], 16), int(sys.argv[4], 16), int(sys.argv[5], 16)
b = bank * 0x4000 - 0x4000
diff = [a for a in range(s, e) if b + a >= len(r) or o[b + a] != r[b + a]]
if diff:
    print('MISMATCH: %d bytes differ, first at $%02X:%04X (orig %02X, rebuilt %s)' % (len(diff), bank, diff[0], o[b + diff[0]], '%02X' % r[b + diff[0]] if b + diff[0] < len(r) else '--'))
    sys.exit(1)
print('byte-identical: bank $%02X $%04X-$%04X (%d bytes)' % (bank, s, e - 1, e - s))
