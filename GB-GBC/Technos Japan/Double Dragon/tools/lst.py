"""Plain linear listing: python lst.py ROM bank start end"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sm83 import decode

rom = open(sys.argv[1], 'rb').read()
bank = int(sys.argv[2])
s = int(sys.argv[3], 16)
e = int(sys.argv[4], 16)


def mem(a):
    if a < 0x4000:
        return rom[a]
    return rom[bank * 0x4000 + a - 0x4000]


a = s
while a < e:
    n, m, info = decode(mem, a)
    t = m.replace('{T}', '$%04X' % info.get('target', 0)).replace('{I16}', '$%04X' % info.get('imm16', 0))
    if 'hram' in info:
        t = t.replace('{H}', '$FF%02X' % info['hram'])
    print('%04X  %-9s %s' % (a, ' '.join('%02X' % mem(a + i) for i in range(n)), t))
    a += n
