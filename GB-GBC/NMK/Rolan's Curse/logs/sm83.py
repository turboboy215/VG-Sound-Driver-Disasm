"""Minimal SM83 (Game Boy CPU) disassembler.

decode(data, off, pc) -> (length, mnemonic, operand_info)
operand_info: dict with optional 'target' (jump/call target), 'kind'
('jp','jr','call','ret','rst','reti','jphl'), 'cond' (bool), 'imm16', 'imm8'.
"""
R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub', 'sbc a,', 'and', 'xor', 'or', 'cp']
ROT = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']


def s8(v):
    return v - 256 if v >= 128 else v


def decode(d, o, pc):
    op = d[o]
    b1 = d[o + 1] if o + 1 < len(d) else 0
    b2 = d[o + 2] if o + 2 < len(d) else 0
    w = b1 | (b2 << 8)
    info = {}
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    if op == 0xCB:
        x2, y2, z2 = b1 >> 6, (b1 >> 3) & 7, b1 & 7
        if x2 == 0:
            m = f'{ROT[y2]} {R8[z2]}'
        else:
            m = f"{['', 'bit', 'res', 'set'][x2]} {y2}, {R8[z2]}"
        return 2, m, info
    if x == 1:
        if op == 0x76:
            return 1, 'halt', info
        return 1, f'ld {R8[y]}, {R8[z]}', info
    if x == 2:
        a = ALU[y]
        return 1, f'{a} {R8[z]}'.replace(', ', ',').replace(',', ', ') if ',' in a else f'{a} {R8[z]}', info
    if x == 0:
        if z == 0:
            if y == 0:
                return 1, 'nop', info
            if y == 1:
                info['imm16'] = w
                return 3, f'ld [${w:04X}], sp', info
            if y == 2:
                return 2, 'stop', info
            t = (pc + 2 + s8(b1)) & 0xFFFF
            info.update(kind='jr', target=t, cond=(y != 3))
            if y == 3:
                return 2, f'jr ${t:04X}', info
            return 2, f'jr {CC[y-4]}, ${t:04X}', info
        if z == 1:
            if y & 1:
                return 1, f'add hl, {R16[y>>1]}', info
            info['imm16'] = w
            return 3, f'ld {R16[y>>1]}, ${w:04X}', info
        if z == 2:
            p = y >> 1
            src = ['[bc]', '[de]', '[hl+]', '[hl-]'][p]
            if y & 1:
                return 1, f'ld a, {src}', info
            return 1, f'ld {src}, a', info
        if z == 3:
            return 1, f"{'dec' if y & 1 else 'inc'} {R16[y>>1]}", info
        if z == 4:
            return 1, f'inc {R8[y]}', info
        if z == 5:
            return 1, f'dec {R8[y]}', info
        if z == 6:
            info['imm8'] = b1
            return 2, f'ld {R8[y]}, ${b1:02X}', info
        return 1, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], info
    # x == 3
    if z == 0:
        if y < 4:
            info.update(kind='ret', cond=True)
            return 1, f'ret {CC[y]}', info
        if y == 4:
            info['imm8'] = b1
            return 2, f'ldh [${0xFF00+b1:04X}], a', info
        if y == 5:
            return 2, f'add sp, {s8(b1)}', info
        if y == 6:
            info['imm8'] = b1
            return 2, f'ldh a, [${0xFF00+b1:04X}]', info
        return 2, f'ld hl, sp{s8(b1):+d}', info
    if z == 1:
        if y & 1 == 0:
            return 1, f'pop {R16S[y>>1]}', info
        if y == 1:
            info.update(kind='ret', cond=False)
            return 1, 'ret', info
        if y == 3:
            info.update(kind='ret', cond=False)
            return 1, 'reti', info
        if y == 5:
            info.update(kind='jphl')
            return 1, 'jp hl', info
        return 1, 'ld sp, hl', info
    if z == 2:
        if y < 4:
            info.update(kind='jp', target=w, cond=True)
            return 3, f'jp {CC[y]}, ${w:04X}', info
        if y == 4:
            return 1, 'ldh [c], a', info
        if y == 6:
            return 1, 'ldh a, [c]', info
        info['imm16'] = w
        if y == 5:
            return 3, f'ld [${w:04X}], a', info
        return 3, f'ld a, [${w:04X}]', info
    if z == 3:
        if y == 0:
            info.update(kind='jp', target=w, cond=False)
            return 3, f'jp ${w:04X}', info
        if y == 6:
            return 1, 'di', info
        if y == 7:
            return 1, 'ei', info
        return 1, f'db ${op:02X}', {'kind': 'bad'}
    if z == 4:
        if y < 4:
            info.update(kind='call', target=w, cond=True)
            return 3, f'call {CC[y]}, ${w:04X}', info
        return 1, f'db ${op:02X}', {'kind': 'bad'}
    if z == 5:
        if y & 1 == 0:
            return 1, f'push {R16S[y>>1]}', info
        if y == 1:
            info.update(kind='call', target=w, cond=False)
            return 3, f'call ${w:04X}', info
        return 1, f'db ${op:02X}', {'kind': 'bad'}
    if z == 6:
        info['imm8'] = b1
        a = ALU[y]
        return 2, f'{a} ${b1:02X}' if ',' not in a else f'{a} ${b1:02X}'.replace('a,', 'a,'), info
    info.update(kind='rst', target=y * 8)
    return 1, f'rst ${y*8:02X}', info
