"""Minimal SM83 (GB CPU) disassembler. decode(rom, off, pc) -> (length, mnemonic, kind, target)
kind: None, 'jp','jr','call','ret','rst','jp_cond','jr_cond','call_cond','ret_cond','jphl','reti'"""
R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub ', 'sbc a,', 'and ', 'xor ', 'or ', 'cp ']
CB = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']


def h8(v): return '$%02X' % v
def h16(v): return '$%04X' % v


def decode(b, o, pc):
    op = b[o]
    n8 = b[o + 1] if o + 1 < len(b) else 0
    n16 = n8 | ((b[o + 2] if o + 2 < len(b) else 0) << 8)
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    if op == 0x00: return 1, 'nop', None, None
    if op == 0x10: return 2, 'stop', None, None
    if op == 0x76: return 1, 'halt', None, None
    if op in (0xD3, 0xDB, 0xDD, 0xE3, 0xE4, 0xEB, 0xEC, 0xED, 0xF4, 0xFC, 0xFD):
        return 1, 'db ' + h8(op), 'bad', None
    if x == 1: return 1, 'ld %s,%s' % (R8[y], R8[z]), None, None
    if x == 2: return 1, ALU[y] + R8[z], None, None
    if x == 0:
        if z == 0:
            if op == 0x08: return 3, 'ld [%s],sp' % h16(n16), None, None
            if op == 0x18:
                t = (pc + 2 + (n8 - 256 if n8 > 127 else n8)) & 0xFFFF
                return 2, 'jr %s', 'jr', t
            if op >= 0x20:
                t = (pc + 2 + (n8 - 256 if n8 > 127 else n8)) & 0xFFFF
                return 2, 'jr %s,%%s' % CC[y - 4], 'jr_cond', t
        if z == 1:
            if y & 1 == 0: return 3, 'ld %s,%s' % (R16[y >> 1], h16(n16)), 'imm16', n16
            return 1, 'add hl,%s' % R16[y >> 1], None, None
        if z == 2:
            m = ['ld [bc],a', 'ld a,[bc]', 'ld [de],a', 'ld a,[de]', 'ld [hli],a', 'ld a,[hli]', 'ld [hld],a', 'ld a,[hld]']
            return 1, m[y], None, None
        if z == 3: return 1, ('inc ' if y & 1 == 0 else 'dec ') + R16[y >> 1], None, None
        if z == 4: return 1, 'inc ' + R8[y], None, None
        if z == 5: return 1, 'dec ' + R8[y], None, None
        if z == 6: return 2, 'ld %s,%s' % (R8[y], h8(n8)), None, None
        if z == 7: return 1, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], None, None
    # x==3
    if z == 0:
        if y < 4: return 1, 'ret ' + CC[y], 'ret_cond', None
        if y == 4: return 2, 'ldh [%s],a' % ('$FF%02X' % n8), 'ldh_w', 0xFF00 | n8
        if y == 5: return 2, 'add sp,%d' % (n8 - 256 if n8 > 127 else n8), None, None
        if y == 6: return 2, 'ldh a,[%s]' % ('$FF%02X' % n8), 'ldh_r', 0xFF00 | n8
        if y == 7: return 2, 'ld hl,sp%+d' % (n8 - 256 if n8 > 127 else n8), None, None
    if z == 1:
        if y & 1 == 0: return 1, 'pop ' + R16S[y >> 1], None, None
        return 1, ['ret', 'reti', 'jp hl', 'ld sp,hl'][y >> 1], ['ret', 'reti', 'jphl', None][y >> 1], None
    if z == 2:
        if y < 4: return 3, 'jp %s,%%s' % CC[y], 'jp_cond', n16
        if y == 4: return 1, 'ldh [c],a', None, None
        if y == 5: return 3, 'ld [%s],a', 'st16', n16
        if y == 6: return 1, 'ldh a,[c]', None, None
        if y == 7: return 3, 'ld a,[%s]', 'ld16', n16
    if z == 3:
        if y == 0: return 3, 'jp %s', 'jp', n16
        if y == 1:
            c = n8
            cx, cy, cz = c >> 6, (c >> 3) & 7, c & 7
            if cx == 0: return 2, '%s %s' % (CB[cy], R8[cz]), None, None
            return 2, '%s %d,%s' % (['', 'bit', 'res', 'set'][cx], cy, R8[cz]), None, None
        if y == 6: return 1, 'di', None, None
        if y == 7: return 1, 'ei', None, None
    if z == 4: return 3, 'call %s,%%s' % CC[y], 'call_cond', n16
    if z == 5:
        if y & 1 == 0: return 1, 'push ' + R16S[y >> 1], None, None
        return 3, 'call %s', 'call', n16
    if z == 6: return 2, ALU[y] + h8(n8), None, None
    if z == 7: return 1, 'rst %s' % h8(y * 8), 'rst', y * 8


def fmt(b, o, pc, label=None):
    l, m, k, t = decode(b, o, pc)
    if '%s' in m:
        m = m % ((label(t) if label else h16(t)),)
    return l, m, k, t
