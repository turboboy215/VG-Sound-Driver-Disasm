"""Minimal SM83 (Game Boy CPU) disassembler.

decode(mem, addr) -> (length, mnemonic_template, operand_info)
  mnemonic text uses RGBDS syntax.
  info: dict with optional keys 'target' (jump/call address), 'kind'
        ('jp','jr','call','ret','rst','jphl','reti'), 'cond' (bool), 'imm16', 'imm8'.
"""

R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a,', 'adc a,', 'sub a,', 'sbc a,', 'and a,', 'xor a,', 'or a,', 'cp a,']
ROT = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']


def h8(v):
    return '$%02X' % v


def h16(v):
    return '$%04X' % v


def decode(mem, a):
    """mem: callable(addr)->byte."""
    op = mem(a)
    b1 = lambda: mem(a + 1)
    w1 = lambda: mem(a + 1) | (mem(a + 2) << 8)
    info = {}
    if op == 0x00:
        return 1, 'nop', info
    if op == 0x10:
        return 2, 'stop', info
    if op == 0x76:
        return 1, 'halt', info
    if op == 0xCB:
        c = b1()
        r = R8[c & 7]
        x = c >> 6
        y = (c >> 3) & 7
        if x == 0:
            return 2, '%s %s' % (ROT[y], r), info
        return 2, '%s %d, %s' % (['', 'bit', 'res', 'set'][x], y, r), info
    x = op >> 6
    y = (op >> 3) & 7
    z = op & 7
    if x == 1:
        return 1, 'ld %s, %s' % (R8[y], R8[z]), info
    if x == 2:
        return 1, '%s %s' % (ALU[y], R8[z]), info
    if x == 0:
        if z == 0:
            if y == 1:
                info['imm16'] = w1()
                return 3, 'ld [%s], sp' % h16(w1()), info
            if y == 3 or y >= 4:
                d = b1()
                d = d - 256 if d >= 128 else d
                t = (a + 2 + d) & 0xFFFF
                info.update(target=t, kind='jr', cond=(y >= 4))
                return 2, 'jr %s' % ((CC[y - 4] + ', ') if y >= 4 else '') + '{T}', info
        if z == 1:
            p = y >> 1
            if y & 1 == 0:
                info['imm16'] = w1()
                return 3, 'ld %s, {I16}' % R16[p], info
            return 1, 'add hl, %s' % R16[p], info
        if z == 2:
            p = y >> 1
            m = ['[bc]', '[de]', '[hli]', '[hld]'][p]
            if y & 1 == 0:
                return 1, 'ld %s, a' % m, info
            return 1, 'ld a, %s' % m, info
        if z == 3:
            p = y >> 1
            return 1, ('inc ' if y & 1 == 0 else 'dec ') + R16[p], info
        if z == 4:
            return 1, 'inc ' + R8[y], info
        if z == 5:
            return 1, 'dec ' + R8[y], info
        if z == 6:
            info['imm8'] = b1()
            return 2, 'ld %s, %s' % (R8[y], h8(b1())), info
        if z == 7:
            return 1, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], info
    # x == 3
    if z == 0:
        if y < 4:
            info.update(kind='ret', cond=True)
            return 1, 'ret ' + CC[y], info
        if y == 4:
            return 2, 'ldh [{H}], a', {'hram': b1()}
        if y == 5:
            d = b1()
            d = d - 256 if d >= 128 else d
            return 2, 'add sp, %d' % d, info
        if y == 6:
            return 2, 'ldh a, [{H}]', {'hram': b1()}
        if y == 7:
            d = b1()
            d = d - 256 if d >= 128 else d
            return 2, 'ld hl, sp%+d' % d, info
    if z == 1:
        if y & 1 == 0:
            return 1, 'pop ' + R16S[y >> 1], info
        if y == 1:
            info.update(kind='ret', cond=False)
            return 1, 'ret', info
        if y == 3:
            info.update(kind='reti', cond=False)
            return 1, 'reti', info
        if y == 5:
            info.update(kind='jphl', cond=False)
            return 1, 'jp hl', info
        if y == 7:
            return 1, 'ld sp, hl', info
    if z == 2:
        if y < 4:
            info.update(target=w1(), kind='jp', cond=True)
            return 3, 'jp %s, {T}' % CC[y], info
        if y == 4:
            return 1, 'ldh [c], a', info
        if y == 5:
            info['imm16'] = w1()
            return 3, 'ld [{I16}], a', info
        if y == 6:
            return 1, 'ldh a, [c]', info
        if y == 7:
            info['imm16'] = w1()
            return 3, 'ld a, [{I16}]', info
    if z == 3:
        if y == 0:
            info.update(target=w1(), kind='jp', cond=False)
            return 3, 'jp {T}', info
        if y == 6:
            return 1, 'di', info
        if y == 7:
            return 1, 'ei', info
        return 1, 'db $%02X' % op, {'bad': True}
    if z == 4:
        if y < 4:
            info.update(target=w1(), kind='call', cond=True)
            return 3, 'call %s, {T}' % CC[y], info
        return 1, 'db $%02X' % op, {'bad': True}
    if z == 5:
        if y & 1 == 0:
            return 1, 'push ' + R16S[y >> 1], info
        if y == 1:
            info.update(target=w1(), kind='call', cond=False)
            return 3, 'call {T}', info
        return 1, 'db $%02X' % op, {'bad': True}
    if z == 6:
        info['imm8'] = b1()
        return 2, '%s %s' % (ALU[y], h8(b1())), info
    if z == 7:
        info.update(target=y * 8, kind='rst', cond=False)
        return 1, 'rst %s' % h8(y * 8), info
    raise ValueError(op)
