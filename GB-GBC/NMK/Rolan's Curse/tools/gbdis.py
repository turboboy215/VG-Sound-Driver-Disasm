"""Plain linear listing: python gbdis.py rom bank start end"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sm83 import decode


def listing(d, bank, start, end):
    out = []
    pc = start
    while pc < end:
        o = (bank * 0x4000 + pc - 0x4000) if pc >= 0x4000 else pc
        n, m, _ = decode(d, o, pc)
        bs = ' '.join(f'{x:02X}' for x in d[o:o + n])
        out.append(f'{pc:04X}: {bs:<9} {m}')
        pc += n
    return out


if __name__ == '__main__':
    d = open(sys.argv[1], 'rb').read()
    print('\n'.join(listing(d, int(sys.argv[2], 16), int(sys.argv[3], 16), int(sys.argv[4], 16))))
