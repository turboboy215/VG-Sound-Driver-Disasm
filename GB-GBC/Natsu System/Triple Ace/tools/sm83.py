"""Small SM83 disassembler (RGBDS syntax)."""
R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub ', 'sbc a,', 'and ', 'xor ', 'or ', 'cp ']
CB = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']

# returns (length, text, kind, target)  kind: None, 'jp','jr','call','ret','reti','jpcc','jrcc','callcc','retcc','rst','jphl'
def dis(mem, pc, rd=None):
    if rd is None:
        rd = lambda a: mem[a]
    op = rd(pc)
    b1 = lambda: rd(pc + 1)
    w = lambda: rd(pc + 1) | (rd(pc + 2) << 8)
    def rel():
        o = rd(pc + 1)
        if o >= 128: o -= 256
        return (pc + 2 + o) & 0xFFFF
    if op == 0x00: return 1, 'nop', None, None
    if op == 0x10: return 2, 'stop', None, None
    if op == 0x76: return 1, 'halt', None, None
    if op == 0xF3: return 1, 'di', None, None
    if op == 0xFB: return 1, 'ei', None, None
    if 0x40 <= op < 0x80:
        return 1, 'ld %s, %s' % (R8[(op >> 3) & 7], R8[op & 7]), None, None
    if 0x80 <= op < 0xC0:
        return 1, '%s%s' % (ALU[(op >> 3) & 7], R8[op & 7]), None, None
    if op & 0xC7 == 0x06:
        return 2, 'ld %s, $%02X' % (R8[(op >> 3) & 7], b1()), None, None
    if op & 0xC7 == 0x04: return 1, 'inc %s' % R8[(op >> 3) & 7], None, None
    if op & 0xC7 == 0x05: return 1, 'dec %s' % R8[(op >> 3) & 7], None, None
    if op & 0xCF == 0x01: return 3, 'ld %s, $%04X' % (R16[op >> 4], w()), None, None
    if op & 0xCF == 0x03: return 1, 'inc %s' % R16[op >> 4], None, None
    if op & 0xCF == 0x0B: return 1, 'dec %s' % R16[op >> 4], None, None
    if op & 0xCF == 0x09: return 1, 'add hl, %s' % R16[op >> 4], None, None
    t = {0x02: 'ld [bc], a', 0x12: 'ld [de], a', 0x22: 'ld [hli], a', 0x32: 'ld [hld], a',
         0x0A: 'ld a, [bc]', 0x1A: 'ld a, [de]', 0x2A: 'ld a, [hli]', 0x3A: 'ld a, [hld]',
         0x07: 'rlca', 0x0F: 'rrca', 0x17: 'rla', 0x1F: 'rra', 0x27: 'daa', 0x2F: 'cpl',
         0x37: 'scf', 0x3F: 'ccf', 0xE2: 'ldh [c], a', 0xF2: 'ldh a, [c]', 0xF9: 'ld sp, hl'}
    if op in t: return 1, t[op], None, None
    if op == 0x08: return 3, 'ld [$%04X], sp' % w(), None, None
    if op == 0x18: return 2, 'jr $%04X' % rel(), 'jr', rel()
    if op in (0x20, 0x28, 0x30, 0x38):
        return 2, 'jr %s, $%04X' % (CC[(op >> 3) & 3], rel()), 'jrcc', rel()
    if op in (0xC0, 0xC8, 0xD0, 0xD8): return 1, 'ret %s' % CC[(op >> 3) & 3], 'retcc', None
    if op & 0xCF == 0xC1: return 1, 'pop %s' % R16S[(op >> 4) & 3], None, None
    if op & 0xCF == 0xC5: return 1, 'push %s' % R16S[(op >> 4) & 3], None, None
    if op in (0xC2, 0xCA, 0xD2, 0xDA):
        return 3, 'jp %s, $%04X' % (CC[(op >> 3) & 3], w()), 'jpcc', w()
    if op in (0xC4, 0xCC, 0xD4, 0xDC):
        return 3, 'call %s, $%04X' % (CC[(op >> 3) & 3], w()), 'callcc', w()
    if op == 0xC3: return 3, 'jp $%04X' % w(), 'jp', w()
    if op == 0xCD: return 3, 'call $%04X' % w(), 'call', w()
    if op == 0xC9: return 1, 'ret', 'ret', None
    if op == 0xD9: return 1, 'reti', 'reti', None
    if op == 0xE9: return 1, 'jp hl', 'jphl', None
    if op in (0xD3,0xDB,0xDD,0xE3,0xE4,0xEB,0xEC,0xED,0xF4,0xFC,0xFD): return 1, 'db $%02X ; ???' % op, 'bad', None
    if op & 0xC7 == 0xC7: return 1, 'rst $%02X' % (op & 0x38), 'rst', op & 0x38
    if op & 0xC7 == 0xC6: return 2, '%s$%02X' % (ALU[(op >> 3) & 7], b1()), None, None
    if op == 0xE0: return 2, 'ldh [$FF%02X], a' % b1(), None, None
    if op == 0xF0: return 2, 'ldh a, [$FF%02X]' % b1(), None, None
    if op == 0xEA: return 3, 'ld [$%04X], a' % w(), None, None
    if op == 0xFA: return 3, 'ld a, [$%04X]' % w(), None, None
    if op == 0xE8:
        o = b1(); o = o - 256 if o > 127 else o
        return 2, 'add sp, %d' % o, None, None
    if op == 0xF8:
        o = b1(); o = o - 256 if o > 127 else o
        return 2, 'ld hl, sp%+d' % o, None, None
    if op == 0xCB:
        c = b1(); r = R8[c & 7]
        if c < 0x40: return 2, '%s %s' % (CB[c >> 3], r), None, None
        n = ['bit', 'res', 'set'][(c >> 6) - 1]
        return 2, '%s %d, %s' % (n, (c >> 3) & 7, r), None, None
    return 1, 'db $%02X ; ???' % op, 'bad', None


def listing(mem, start, end, base=0, bank_off=0):
    """mem: bytes; addresses are CPU addresses; file offset = addr - base + bank_off"""
    pc = start
    out = []
    rd = lambda a: mem[a - base + bank_off]
    while pc < end:
        n, txt, k, t = dis(None, pc, rd)
        hx = ' '.join('%02X' % rd(pc + i) for i in range(n))
        out.append('%04X  %-9s %s' % (pc, hx, txt))
        pc += n
    return '\n'.join(out)
