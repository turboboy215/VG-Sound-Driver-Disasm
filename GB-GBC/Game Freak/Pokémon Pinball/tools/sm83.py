"""Minimal SM83 (Game Boy CPU) disassembler producing RGBDS syntax."""

R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub', 'sbc a,', 'and', 'xor', 'or', 'cp']
ROT = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']

HW = {
    0xff00: 'rJOYP', 0xff04: 'rDIV', 0xff05: 'rTIMA', 0xff06: 'rTMA', 0xff07: 'rTAC',
    0xff0f: 'rIF', 0xff10: 'rNR10', 0xff11: 'rNR11', 0xff12: 'rNR12', 0xff13: 'rNR13',
    0xff14: 'rNR14', 0xff16: 'rNR21', 0xff17: 'rNR22', 0xff18: 'rNR23', 0xff19: 'rNR24',
    0xff1a: 'rNR30', 0xff1b: 'rNR31', 0xff1c: 'rNR32', 0xff1d: 'rNR33', 0xff1e: 'rNR34',
    0xff20: 'rNR41', 0xff21: 'rNR42', 0xff22: 'rNR43', 0xff23: 'rNR44', 0xff24: 'rNR50',
    0xff25: 'rNR51', 0xff26: 'rNR52', 0xff30: 'rWave_0', 0xff40: 'rLCDC', 0xff41: 'rSTAT',
    0xff44: 'rLY', 0xffff: 'rIE',
}


def decode(data, pc):
    """Decode one instruction at data[pc]. Returns (length, kind, fmt, operand)
    kind: None, 'jp', 'jr', 'call', 'ret', 'jphl', 'rst'
    fmt contains '{}' where the operand (int) is substituted (or no operand)."""
    op = data[pc]

    def n8():
        return data[pc + 1]

    def n16():
        return data[pc + 1] | (data[pc + 2] << 8)

    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    p, q = y >> 1, y & 1
    if op == 0xcb:
        o2 = data[pc + 1]
        x2, y2, z2 = o2 >> 6, (o2 >> 3) & 7, o2 & 7
        if x2 == 0:
            return 2, None, f'{ROT[y2]} {R8[z2]}', None
        name = ['', 'bit', 'res', 'set'][x2]
        return 2, None, f'{name} {y2}, {R8[z2]}', None
    if x == 1:
        if op == 0x76:
            return 1, None, 'halt', None
        return 1, None, f'ld {R8[y]}, {R8[z]}', None
    if x == 2:
        return 1, None, f'{ALU[y]} {R8[z]}', None
    if x == 0:
        if z == 0:
            if y == 0:
                return 1, None, 'nop', None
            if y == 1:
                return 3, 'data16', 'ld [{}], sp', n16()
            if y == 2:
                return 2, None, 'stop', None
            off = n8()
            if off >= 0x80:
                off -= 0x100
            tgt = pc + 2 + off
            if y == 3:
                return 2, 'jr', 'jr {}', tgt
            return 2, 'jr', f'jr {CC[y - 4]}, {{}}', tgt
        if z == 1:
            if q == 0:
                return 3, 'imm16', f'ld {R16[p]}, {{}}', n16()
            return 1, None, f'add hl, {R16[p]}', None
        if z == 2:
            tbl = [['ld [bc], a', 'ld [de], a', 'ld [hli], a', 'ld [hld], a'],
                   ['ld a, [bc]', 'ld a, [de]', 'ld a, [hli]', 'ld a, [hld]']]
            return 1, None, tbl[q][p], None
        if z == 3:
            return 1, None, f'{"inc" if q == 0 else "dec"} {R16[p]}', None
        if z == 4:
            return 1, None, f'inc {R8[y]}', None
        if z == 5:
            return 1, None, f'dec {R8[y]}', None
        if z == 6:
            return 2, 'imm8', f'ld {R8[y]}, {{}}', n8()
        if z == 7:
            return 1, None, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], None
    # x == 3
    if z == 0:
        if y < 4:
            return 1, 'retcc', f'ret {CC[y]}', None
        if y == 4:
            return 2, 'hram', 'ldh [{}], a', 0xff00 + n8()
        if y == 5:
            v = n8()
            if v >= 0x80:
                v -= 0x100
            return 2, None, f'add sp, {v}', None
        if y == 6:
            return 2, 'hram', 'ldh a, [{}]', 0xff00 + n8()
        v = n8()
        if v >= 0x80:
            v -= 0x100
        return 2, None, f'ld hl, sp + {v}', None
    if z == 1:
        if q == 0:
            return 1, None, f'pop {R16S[p]}', None
        return 1, ['ret', 'reti', 'jphl', None][p], ['ret', 'reti', 'jp hl', 'ld sp, hl'][p], None
    if z == 2:
        if y < 4:
            return 3, 'jp', f'jp {CC[y]}, {{}}', n16()
        if y == 4:
            return 1, None, 'ldh [c], a', None
        if y == 5:
            return 3, 'data16', 'ld [{}], a', n16()
        if y == 6:
            return 1, None, 'ldh a, [c]', None
        return 3, 'data16', 'ld a, [{}]', n16()
    if z == 3:
        if y == 0:
            return 3, 'jpu', 'jp {}', n16()
        if y == 6:
            return 1, None, 'di', None
        if y == 7:
            return 1, None, 'ei', None
        return 1, 'bad', f'db ${op:02x}', None
    if z == 4:
        if y < 4:
            return 3, 'call', f'call {CC[y]}, {{}}', n16()
        return 1, 'bad', f'db ${op:02x}', None
    if z == 5:
        if q == 0:
            return 1, None, f'push {R16S[p]}', None
        if p == 0:
            return 3, 'call', 'call {}', n16()
        return 1, 'bad', f'db ${op:02x}', None
    if z == 6:
        return 2, 'imm8', f'{ALU[y]} {{}}', n8()
    return 1, 'rst', f'rst ${y * 8:02x}', None
