"""Minimal SM83 (Game Boy CPU) disassembler.
dis(rom, addr, bank) -> (length, text, targets)  ; text uses $xxxx operands
"""
R = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
RP = ['bc', 'de', 'hl', 'sp']
RP2 = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub ', 'sbc a,', 'and ', 'xor ', 'or ', 'cp ']
ROT = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']


def rd(rom, bank, a):
    if a < 0x4000:
        return rom[a]
    return rom[bank * 0x4000 + (a - 0x4000)]


def dis(rom, a, bank=1):
    """returns (len, mnemonic, branch_target or None, kind) kind: 'jp','jr','call','ret','rst','stop'(unconditional end) """
    b = lambda i: rd(rom, bank, a + i)
    op = b(0)
    n8 = lambda: b(1)
    n16 = lambda: b(1) | (b(2) << 8)
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    if op == 0xCB:
        o = b(1)
        x2, y2, z2 = o >> 6, (o >> 3) & 7, o & 7
        if x2 == 0:
            return 2, f'{ROT[y2]} {R[z2]}', None, None
        return 2, f'{["", "bit", "res", "set"][x2]} {y2},{R[z2]}', None, None
    if x == 1:
        if op == 0x76:
            return 1, 'halt', None, None
        return 1, f'ld {R[y]},{R[z]}', None, None
    if x == 2:
        return 1, f'{ALU[y]}{R[z]}', None, None
    if x == 0:
        if z == 0:
            if y == 0: return 1, 'nop', None, None
            if y == 1: return 3, f'ld [${n16():04X}],sp', None, None
            if y == 2: return 2, 'stop', None, None
            d = n8(); d = d - 256 if d > 127 else d
            t = (a + 2 + d) & 0xFFFF
            if y == 3: return 2, f'jr ${t:04X}', t, 'jr!'
            return 2, f'jr {CC[y-4]},${t:04X}', t, 'jr'
        if z == 1:
            if y & 1: return 1, f'add hl,{RP[y>>1]}', None, None
            return 3, f'ld {RP[y>>1]},${n16():04X}', None, None
        if z == 2:
            m = ['ld [bc],a', 'ld a,[bc]', 'ld [de],a', 'ld a,[de]', 'ld [hl+],a', 'ld a,[hl+]', 'ld [hl-],a', 'ld a,[hl-]']
            return 1, m[y], None, None
        if z == 3:
            return 1, f'{"dec" if y&1 else "inc"} {RP[y>>1]}', None, None
        if z == 4: return 1, f'inc {R[y]}', None, None
        if z == 5: return 1, f'dec {R[y]}', None, None
        if z == 6: return 2, f'ld {R[y]},${n8():02X}', None, None
        return 1, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], None, None
    # x==3
    if z == 0:
        if y < 4: return 1, f'ret {CC[y]}', None, None
        if y == 4: return 2, f'ldh [${0xFF00+n8():04X}],a', None, None
        if y == 5:
            d = n8(); d = d - 256 if d > 127 else d
            return 2, f'add sp,{d}', None, None
        if y == 6: return 2, f'ldh a,[${0xFF00+n8():04X}]', None, None
        d = n8(); d = d - 256 if d > 127 else d
        return 2, f'ld hl,sp{d:+d}', None, None
    if z == 1:
        if y & 1 == 0: return 1, f'pop {RP2[y>>1]}', None, None
        return 1, ['ret', 'reti', 'jp hl', 'ld sp,hl'][y >> 1], None, ['ret!', 'ret!', 'jphl!', None][y >> 1]
    if z == 2:
        if y < 4: return 3, f'jp {CC[y]},${n16():04X}', n16(), 'jp'
        if y == 4: return 1, 'ld [$FF00+c],a', None, None
        if y == 5: return 3, f'ld [${n16():04X}],a', None, None
        if y == 6: return 1, 'ld a,[$FF00+c]', None, None
        return 3, f'ld a,[${n16():04X}]', None, None
    if z == 3:
        if y == 0: return 3, f'jp ${n16():04X}', n16(), 'jp!'
        if y == 6: return 1, 'di', None, None
        if y == 7: return 1, 'ei', None, None
        return 1, f'db ${op:02X}', None, 'bad!'
    if z == 4:
        if y < 4: return 3, f'call {CC[y]},${n16():04X}', n16(), 'call'
        return 1, f'db ${op:02X}', None, 'bad!'
    if z == 5:
        if y & 1 == 0: return 1, f'push {RP2[y>>1]}', None, None
        if y == 1: return 3, f'call ${n16():04X}', n16(), 'call'
        return 1, f'db ${op:02X}', None, 'bad!'
    if z == 6: return 2, f'{ALU[y]}${n8():02X}', None, None
    return 1, f'rst ${y*8:02X}', y * 8, 'rst'


def listing(rom, start, end, bank=1):
    a = start
    out = []
    while a < end:
        l, t, tg, k = dis(rom, a, bank)
        bs = ' '.join(f'{rd(rom,bank,a+i):02X}' for i in range(l))
        out.append(f'{a:04X}: {bs:<9} {t}')
        a += l
    return '\n'.join(out)


if __name__ == '__main__':
    import sys
    rom = open(sys.argv[1], 'rb').read()
    bank = int(sys.argv[2], 0)
    print(listing(rom, int(sys.argv[3], 16), int(sys.argv[4], 16), bank))
