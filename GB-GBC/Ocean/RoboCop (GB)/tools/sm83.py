"""Minimal SM83 (Game Boy CPU) instruction decoder producing RGBDS syntax."""

R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub ', 'sbc a,', 'and ', 'xor ', 'or ', 'cp ']
ROT = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']

# kinds: n8 (imm8), n16 (imm16), a16 (address), e8 (rel), io (ldh a8), sp8
def decode(mem, pc):
    """Return (length, mnemonic_template, operand_kind, operand_value, flow).
    flow: None, 'jp', 'jr', 'call', 'ret', 'reti', 'jphl', 'rst', 'stop' ; cond flag for conditional."""
    op = mem(pc)
    b1 = lambda: mem(pc + 1)
    w1 = lambda: mem(pc + 1) | (mem(pc + 2) << 8)
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    if op == 0xCB:
        c = b1()
        cx, cy, cz = c >> 6, (c >> 3) & 7, c & 7
        if cx == 0:
            return 2, f'{ROT[cy]} {R8[cz]}', None, None, None, False
        return 2, f'{["", "bit", "res", "set"][cx]} {cy},{R8[cz]}', None, None, None, False
    if x == 1:
        if op == 0x76:
            return 1, 'halt', None, None, None, False
        return 1, f'ld {R8[y]},{R8[z]}', None, None, None, False
    if x == 2:
        return 1, f'{ALU[y]}{R8[z]}', None, None, None, False
    if x == 0:
        if z == 0:
            if y == 0: return 1, 'nop', None, None, None, False
            if y == 1: return 3, 'ld [{}],sp', 'a16', w1(), None, False
            if y == 2: return 2, 'stop', None, None, 'stop', False
            e = b1(); e = e - 256 if e > 127 else e
            t = (pc + 2 + e) & 0xFFFF
            if y == 3: return 2, 'jr {}', 'e8', t, 'jr', False
            return 2, f'jr {CC[y-4]},{{}}', 'e8', t, 'jr', True
        if z == 1:
            if y & 1: return 1, f'add hl,{R16[y>>1]}', None, None, None, False
            return 3, f'ld {R16[y>>1]},{{}}', 'n16', w1(), None, False
        if z == 2:
            t = ['ld [bc],a', 'ld a,[bc]', 'ld [de],a', 'ld a,[de]', 'ld [hli],a', 'ld a,[hli]', 'ld [hld],a', 'ld a,[hld]']
            return 1, t[y], None, None, None, False
        if z == 3:
            return 1, f'{"dec" if y & 1 else "inc"} {R16[y>>1]}', None, None, None, False
        if z == 4: return 1, f'inc {R8[y]}', None, None, None, False
        if z == 5: return 1, f'dec {R8[y]}', None, None, None, False
        if z == 6: return 2, f'ld {R8[y]},{{}}', 'n8', b1(), None, False
        return 1, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], None, None, None, False
    # x == 3
    if z == 0:
        if y < 4: return 1, f'ret {CC[y]}', None, None, 'ret', True
        if y == 4: return 2, 'ldh [{}],a', 'io', 0xFF00 | b1(), None, False
        if y == 5:
            e = b1(); e = e - 256 if e > 127 else e
            return 2, f'add sp,{e}', None, None, None, False
        if y == 6: return 2, 'ldh a,[{}]', 'io', 0xFF00 | b1(), None, False
        e = b1(); e = e - 256 if e > 127 else e
        return 2, f'ld hl,sp{"+" if e >= 0 else "-"}{abs(e)}', None, None, None, False
    if z == 1:
        if y & 1 == 0: return 1, f'pop {R16S[y>>1]}', None, None, None, False
        return 1, ['ret', 'reti', 'jp hl', 'ld sp,hl'][y >> 1], None, None, \
            [ 'ret', 'reti', 'jphl', None][y >> 1], False
    if z == 2:
        if y < 4: return 3, f'jp {CC[y]},{{}}', 'a16', w1(), 'jp', True
        if y == 4: return 1, 'ldh [c],a', None, None, None, False
        if y == 5: return 3, 'ld [{}],a', 'a16', w1(), None, False
        if y == 6: return 1, 'ldh a,[c]', None, None, None, False
        return 3, 'ld a,[{}]', 'a16', w1(), None, False
    if z == 3:
        if y == 0: return 3, 'jp {}', 'a16', w1(), 'jp', False
        if y == 6: return 1, 'di', None, None, None, False
        if y == 7: return 1, 'ei', None, None, None, False
        return 1, None, None, None, 'bad', False
    if z == 4:
        if y < 4: return 3, f'call {CC[y]},{{}}', 'a16', w1(), 'call', True
        return 1, None, None, None, 'bad', False
    if z == 5:
        if y & 1 == 0: return 1, f'push {R16S[y>>1]}', None, None, None, False
        if y == 1: return 3, 'call {}', 'a16', w1(), 'call', False
        return 1, None, None, None, 'bad', False
    if z == 6: return 2, f'{ALU[y]}{{}}', 'n8', b1(), None, False
    return 1, f'rst ${y*8:02X}', None, None, 'rst', False
