"""SM83 disassembler that emits RGBDS source (byte-exact), with label support."""
R8 = ['b', 'c', 'd', 'e', 'h', 'l', '[hl]', 'a']
R16 = ['bc', 'de', 'hl', 'sp']
R16S = ['bc', 'de', 'hl', 'af']
CC = ['nz', 'z', 'nc', 'c']
ALU = ['add a, ', 'adc a, ', 'sub a, ', 'sbc a, ', 'and a, ', 'xor a, ', 'or a, ', 'cp a, ']
ALU1 = ['add a, ', 'adc a, ', 'sub ', 'sbc a, ', 'and ', 'xor ', 'or ', 'cp ']
CB = ['rlc', 'rrc', 'rl', 'rr', 'sla', 'sra', 'swap', 'srl']


def decode(rd, pc):
    """Return (length, kind, fmt, value, is_branch).
    fmt contains '{}' where the operand value is substituted; kind says how to render value:
    'n8', 'n16' (immediate), 'm16' (memory address), 'mh' (ldh address), 'j' (jump target), None."""
    op = rd(pc)
    b1 = rd(pc + 1)
    w = rd(pc + 1) | (rd(pc + 2) << 8)
    x, y, z = op >> 6, (op >> 3) & 7, op & 7
    if op == 0x00: return 1, None, 'nop', None, False
    if op == 0x08: return 3, 'm16', 'ld [{}], sp', w, False
    if op == 0x10: return 2, None, 'stop', None, False  # RGBDS emits 10 00
    if op == 0x18:
        return 2, 'j', 'jr {}', (pc + 2 + ((b1 ^ 0x80) - 0x80)) & 0xFFFF, True
    if x == 0 and z == 0 and y >= 4:
        return 2, 'j', 'jr %s, {}' % CC[y - 4], (pc + 2 + ((b1 ^ 0x80) - 0x80)) & 0xFFFF, True
    if x == 0 and z == 1:
        if y & 1: return 1, None, 'add hl, %s' % R16[y >> 1], None, False
        return 3, 'n16', 'ld %s, {}' % R16[y >> 1], w, False
    if x == 0 and z == 2:
        m = ['[bc]', '[de]', '[hl+]', '[hl-]'][y >> 1]
        return 1, None, ('ld a, %s' % m) if y & 1 else ('ld %s, a' % m), None, False
    if x == 0 and z == 3: return 1, None, ('dec ' if y & 1 else 'inc ') + R16[y >> 1], None, False
    if x == 0 and z == 4: return 1, None, 'inc ' + R8[y], None, False
    if x == 0 and z == 5: return 1, None, 'dec ' + R8[y], None, False
    if x == 0 and z == 6: return 2, 'n8', 'ld %s, {}' % R8[y], b1, False
    if x == 0 and z == 7: return 1, None, ['rlca', 'rrca', 'rla', 'rra', 'daa', 'cpl', 'scf', 'ccf'][y], None, False
    if op == 0x76: return 1, None, 'halt', None, False
    if x == 1: return 1, None, 'ld %s, %s' % (R8[y], R8[z]), None, False
    if x == 2: return 1, None, ALU1[y] + R8[z], None, False
    if z == 0:
        if y < 4: return 1, None, 'ret ' + CC[y], None, False
        if y == 4: return 2, 'mh', 'ldh [{}], a', 0xFF00 | b1, False
        if y == 5: return 2, None, 'add sp, %d' % ((b1 ^ 0x80) - 0x80), None, False
        if y == 6: return 2, 'mh', 'ldh a, [{}]', 0xFF00 | b1, False
        return 2, None, 'ld hl, sp%+d' % ((b1 ^ 0x80) - 0x80), None, False
    if z == 1:
        if y & 1 == 0: return 1, None, 'pop ' + R16S[y >> 1], None, False
        return 1, None, ['ret', 'reti', 'jp hl', 'ld sp, hl'][y >> 1], None, False
    if z == 2:
        if y < 4: return 3, 'j', 'jp %s, {}' % CC[y], w, True
        return [(1, None, 'ldh [c], a', None, False), (3, 'm16', 'ld [{}], a', w, False),
                (1, None, 'ldh a, [c]', None, False), (3, 'm16', 'ld a, [{}]', w, False)][y - 4]
    if z == 3:
        if y == 0: return 3, 'j', 'jp {}', w, True
        if y == 1:
            c = b1
            xx, yy, zz = c >> 6, (c >> 3) & 7, c & 7
            if xx == 0: return 2, None, '%s %s' % (CB[yy], R8[zz]), None, False
            return 2, None, '%s %d, %s' % (['', 'bit', 'res', 'set'][xx], yy, R8[zz]), None, False
        if y == 6: return 1, None, 'di', None, False
        if y == 7: return 1, None, 'ei', None, False
        return 1, None, 'db ${:02X}'.format(op), None, False
    if z == 4:
        if y < 4: return 3, 'j', 'call %s, {}' % CC[y], w, True
        return 1, None, 'db ${:02X}'.format(op), None, False
    if z == 5:
        if y & 1 == 0: return 1, None, 'push ' + R16S[y >> 1], None, False
        if y == 1: return 3, 'j', 'call {}', w, True
        return 1, None, 'db ${:02X}'.format(op), None, False
    if z == 6: return 2, 'n8', ALU1[y] + '{}', b1, False
    return 1, None, 'rst ${:02X}'.format(y * 8), None, False


def is_stop(op):
    return op in (0xC3, 0xC9, 0xD9, 0xE9, 0x18)
