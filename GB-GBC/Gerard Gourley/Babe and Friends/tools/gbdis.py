#!/usr/bin/env python3
# Minimal SM83 disassembler: dis.py rom bank start end
import sys
R8 = ['b','c','d','e','h','l','[hl]','a']
R16 = ['bc','de','hl','sp']
R16S = ['bc','de','hl','af']
CC = ['nz','z','nc','c']
ALU = ['add a,','adc a,','sub ','sbc a,','and ','xor ','or ','cp ']
CB = ['rlc','rrc','rl','rr','sla','sra','swap','srl']

def dis1(d, pc, base):
    """d: bank bytes accessor fn(addr)->byte. returns (len, text, target)"""
    op = d(pc)
    b1 = lambda: d(pc+1)
    w = lambda: d(pc+1) | (d(pc+2) << 8)
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    if op == 0x00: return 1, 'nop', None
    if op == 0x08: return 3, 'ld [$%04X],sp' % w(), None
    if op == 0x10: return 2, 'stop', None
    if op == 0x18:
        t = (pc + 2 + ((b1() ^ 0x80) - 0x80)) & 0xFFFF; return 2, 'jr $%04X' % t, t
    if x == 0 and z == 0 and y >= 4:
        t = (pc + 2 + ((b1() ^ 0x80) - 0x80)) & 0xFFFF; return 2, 'jr %s,$%04X' % (CC[y-4], t), t
    if x == 0 and z == 1:
        if y & 1: return 1, 'add hl,%s' % R16[y >> 1], None
        return 3, 'ld %s,$%04X' % (R16[y >> 1], w()), None
    if x == 0 and z == 2:
        m = ['[bc]', '[de]', '[hl+]', '[hl-]'][y >> 1]
        return 1, ('ld a,%s' % m) if y & 1 else ('ld %s,a' % m), None
    if x == 0 and z == 3: return 1, ('dec ' if y & 1 else 'inc ') + R16[y >> 1], None
    if x == 0 and z == 4: return 1, 'inc ' + R8[y], None
    if x == 0 and z == 5: return 1, 'dec ' + R8[y], None
    if x == 0 and z == 6: return 2, 'ld %s,$%02X' % (R8[y], b1()), None
    if x == 0 and z == 7: return 1, ['rlca','rrca','rla','rra','daa','cpl','scf','ccf'][y], None
    if op == 0x76: return 1, 'halt', None
    if x == 1: return 1, 'ld %s,%s' % (R8[y], R8[z]), None
    if x == 2: return 1, ALU[y] + R8[z], None
    if x == 3:
        if z == 0:
            if y < 4: return 1, 'ret ' + CC[y], None
            if y == 4: return 2, 'ldh [$FF%02X],a' % b1(), None
            if y == 5:
                v = (b1() ^ 0x80) - 0x80; return 2, 'add sp,%d' % v, None
            if y == 6: return 2, 'ldh a,[$FF%02X]' % b1(), None
            v = (b1() ^ 0x80) - 0x80; return 2, 'ld hl,sp%+d' % v, None
        if z == 1:
            if y & 1 == 0: return 1, 'pop ' + R16S[y >> 1], None
            return 1, ['ret', 'reti', 'jp hl', 'ld sp,hl'][y >> 1], ('END' if y in (1, 3, 5) else None)
        if z == 2:
            if y < 4: return 3, 'jp %s,$%04X' % (CC[y], w()), w()
            return [(1, 'ldh [c],a', None), (3, 'ld [$%04X],a' % w(), None),
                    (1, 'ldh a,[c]', None), (3, 'ld a,[$%04X]' % w(), None)][y - 4]
        if z == 3:
            if y == 0: return 3, 'jp $%04X' % w(), w()
            if y == 1:
                c = b1(); xx, yy, zz = c >> 6, (c >> 3) & 7, c & 7
                if xx == 0: return 2, '%s %s' % (CB[yy], R8[zz]), None
                return 2, '%s %d,%s' % (['', 'bit', 'res', 'set'][xx], yy, R8[zz]), None
            if y == 6: return 1, 'di', None
            if y == 7: return 1, 'ei', None
            return 1, 'db $%02X' % op, None
        if z == 4:
            if y < 4: return 3, 'call %s,$%04X' % (CC[y], w()), w()
            return 1, 'db $%02X' % op, None
        if z == 5:
            if y & 1 == 0: return 1, 'push ' + R16S[y >> 1], None
            if y == 1: return 3, 'call $%04X' % w(), w()
            return 1, 'db $%02X' % op, None
        if z == 6: return 2, ALU[y] + '$%02X' % b1(), None
        if z == 7: return 1, 'rst $%02X' % (y * 8), None

def main():
    rom = open(sys.argv[1], 'rb').read()
    bank = int(sys.argv[2], 16); s = int(sys.argv[3], 16); e = int(sys.argv[4], 16)
    def d(a):
        if a < 0x4000: return rom[a]
        return rom[bank * 0x4000 + a - 0x4000]
    pc = s
    while pc < e:
        n, t, _ = dis1(d, pc, 0)
        bs = ' '.join('%02X' % d(pc + i) for i in range(n))
        print('%04X: %-9s %s' % (pc, bs, t))
        pc += n
if __name__ == '__main__': main()
