"""Minimal SM83 disassembler: dis(rom, addr, bank) -> (text, length, targets)."""
R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16P = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub', 'sbc a,', 'and', 'xor', 'or', 'cp']
CB = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']


def rd(rom, bank, a):
    if a < 0x4000:
        return rom[a]
    return rom[bank * 0x4000 + a - 0x4000]


def dis(rom, a, bank=1):
    """returns (mnemonic, length, kind, target). kind in None,'jp','call','ret','jr','jpc','callc','jrc','rst','jphl','retc','reti','stop'"""
    b = lambda i: rd(rom, bank, a + i)
    op = b(0)
    n8 = lambda: b(1)
    n16 = lambda: b(1) | b(2) << 8
    s8 = lambda: (b(1) ^ 0x80) - 0x80
    if op == 0x00: return 'nop', 1, None, None
    if op == 0x10: return 'stop', 2, 'stop', None
    if op == 0x76: return 'halt', 1, None, None
    if op == 0xCB:
        x = b(1)
        r = R8[x & 7]
        g = x >> 6
        if g == 0: return f'{CB[(x>>3)&7]} {r}', 2, None, None
        return f'{["","bit","res","set"][g]} {(x>>3)&7}, {r}', 2, None, None
    if 0x40 <= op < 0x80:
        return f'ld {R8[(op>>3)&7]}, {R8[op&7]}', 1, None, None
    if 0x80 <= op < 0xC0:
        return f'{ALU[(op>>3)&7]} {R8[op&7]}', 1, None, None
    lo = op & 0xF
    hi = op >> 4
    if op < 0x40:
        r16 = R16[hi]
        if lo == 1: return f'ld {r16}, ${n16():04X}', 3, None, None
        if lo == 3: return f'inc {r16}', 1, None, None
        if lo == 0xB: return f'dec {r16}', 1, None, None
        if lo == 9: return f'add hl, {r16}', 1, None, None
        if lo in (4, 0xC): return f'inc {R8[op>>3]}', 1, None, None
        if lo in (5, 0xD): return f'dec {R8[op>>3]}', 1, None, None
        if lo in (6, 0xE): return f'ld {R8[op>>3]}, ${n8():02X}', 2, None, None
        if op == 0x02: return 'ld [bc], a', 1, None, None
        if op == 0x12: return 'ld [de], a', 1, None, None
        if op == 0x22: return 'ld [hli], a', 1, None, None
        if op == 0x32: return 'ld [hld], a', 1, None, None
        if op == 0x0A: return 'ld a, [bc]', 1, None, None
        if op == 0x1A: return 'ld a, [de]', 1, None, None
        if op == 0x2A: return 'ld a, [hli]', 1, None, None
        if op == 0x3A: return 'ld a, [hld]', 1, None, None
        if op == 0x08: return f'ld [${n16():04X}], sp', 3, None, None
        if op == 0x18:
            t = (a + 2 + s8()) & 0xFFFF
            return f'jr ${t:04X}', 2, 'jr', t
        if op in (0x20, 0x28, 0x30, 0x38):
            t = (a + 2 + s8()) & 0xFFFF
            return f'jr {CC[(op>>3)&3]}, ${t:04X}', 2, 'jrc', t
        return {0x07: 'rlca', 0x0F: 'rrca', 0x17: 'rla', 0x1F: 'rra', 0x27: 'daa', 0x2F: 'cpl', 0x37: 'scf', 0x3F: 'ccf'}[op], 1, None, None
    # C0-FF
    if op in (0xC0, 0xC8, 0xD0, 0xD8): return f'ret {CC[(op>>3)&3]}', 1, 'retc', None
    if op == 0xC9: return 'ret', 1, 'ret', None
    if op == 0xD9: return 'reti', 1, 'ret', None
    if lo == 1: return f'pop {R16P[(op>>4)-0xC]}', 1, None, None
    if lo == 5: return f'push {R16P[(op>>4)-0xC]}', 1, None, None
    if op in (0xC2, 0xCA, 0xD2, 0xDA): return f'jp {CC[(op>>3)&3]}, ${n16():04X}', 3, 'jpc', n16()
    if op == 0xC3: return f'jp ${n16():04X}', 3, 'jp', n16()
    if op in (0xC4, 0xCC, 0xD4, 0xDC): return f'call {CC[(op>>3)&3]}, ${n16():04X}', 3, 'callc', n16()
    if op == 0xCD: return f'call ${n16():04X}', 3, 'call', n16()
    if lo in (6, 0xE): return f'{ALU[(op>>3)&7]} ${n8():02X}', 2, None, None
    if lo in (7, 0xF): return f'rst ${op&0x38:02X}', 1, 'rst', op & 0x38
    if op == 0xE0: return f'ldh [$FF{n8():02X}], a', 2, None, None
    if op == 0xF0: return f'ldh a, [$FF{n8():02X}]', 2, None, None
    if op == 0xE2: return 'ldh [c], a', 1, None, None
    if op == 0xF2: return 'ldh a, [c]', 1, None, None
    if op == 0xEA: return f'ld [${n16():04X}], a', 3, None, None
    if op == 0xFA: return f'ld a, [${n16():04X}]', 3, None, None
    if op == 0xE8: return f'add sp, {s8()}', 2, None, None
    if op == 0xF8: return f'ld hl, sp{s8():+d}', 2, None, None
    if op == 0xE9: return 'jp hl', 1, 'jphl', None
    if op == 0xF9: return 'ld sp, hl', 1, None, None
    if op == 0xF3: return 'di', 1, None, None
    if op == 0xFB: return 'ei', 1, None, None
    return f'db ${op:02X} ; ???', 1, 'bad', None


def listing(rom, a, bank, n=40, stop=True):
    out = []
    for _ in range(n):
        m, l, k, t = dis(rom, a, bank)
        bs = ' '.join(f'{rd(rom,bank,a+i):02X}' for i in range(l))
        out.append(f'{bank:02X}:{a:04X}  {bs:<9} {m}')
        a += l
        if stop and k in ('ret', 'jp', 'jphl', 'bad') :
            if k != 'ret' or True:
                out.append('')
    return '\n'.join(out)


if __name__ == '__main__':
    import sys
    rom = open(sys.argv[1], 'rb').read()
    bank = int(sys.argv[2], 16)
    a = int(sys.argv[3], 16)
    n = int(sys.argv[4]) if len(sys.argv) > 4 else 40
    print(listing(rom, a, bank, n))
