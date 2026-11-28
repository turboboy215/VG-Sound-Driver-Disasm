#!/usr/bin/env python3
"""Convert the original Ocean/Left Field sound sources (ASMotor-style syntax)
to RGBDS syntax.  Only syntax is changed; every byte the source describes is
kept.  usage: conv.py in.asm out.asm [section-line] [include-file]"""
import re, sys

src, dst = sys.argv[1], sys.argv[2]
section = (sys.argv[3] if len(sys.argv) > 3 else "") or None
incl = (sys.argv[4] if len(sys.argv) > 4 else "") or None

out = []
for raw in open(src, encoding='latin-1').read().replace('\r', '').split('\n'):
    code, sep, com = raw.partition(';')
    c = code
    # directives
    if re.match(r'\s*INCLUDE\s+"equates.equ"', c, re.I):
        c = f'\t\tINCLUDE\t"{incl}"' if incl else ''
    elif re.match(r'\s*INCLUDE\s+"pin.equ"', c, re.I):
        c = ''
    elif re.match(r'\s*section\s+\w+\s*$', c, re.I):
        c = section or ''
    elif re.match(r'\s*GLOBAL\s', c, re.I):
        c = re.sub(r'GLOBAL', 'EXPORT', c, flags=re.I)
    elif re.match(r'\w+\s+EQU\s', c, re.I):
        c = 'DEF ' + c
    else:
        c = re.sub(r'\bLDIO\s+\[(\w+)\]\s*,\s*A\b', r'LDH [\1],A', c, flags=re.I)
        c = re.sub(r'\bLDIO\s+A\s*,\s*\[(\w+)\]', r'LDH A,[\1]', c, flags=re.I)
        c = re.sub(r'\bLDHL\s+SP\s*,\s*', 'LD HL,SP+', c, flags=re.I)
        c = re.sub(r'\bLD\s+\[C\]\s*,\s*A\b', 'LDH [C],A', c, flags=re.I)
        c = re.sub(r'\bLD\s+A\s*,\s*\[C\]', 'LDH A,[C]', c, flags=re.I)
        c = re.sub(r'\bJP\s+\[HL\]', 'JP HL', c, flags=re.I)
        c = re.sub(r'\bADD\s+A\s*$', 'ADD A,A', c, flags=re.I)
        # label glued to mnemonic: "Foo::LDHL" -> "Foo:: LDHL"
        c = re.sub(r'^(\.?\w+::?)(?=[^\s:])', r'\1 ', c)
        # colon-less label at column 0
        c = re.sub(r'^([A-Za-z_]\w*)(\s+)(?=(DB|DW|LD|JP|JR|CALL|RET|XOR|OR|AND|PUSH|POP|INC|DEC)\b)', r'\1:\2', c, flags=re.I)
        # trailing comma on a DB line
        c = re.sub(r',\s*$', '', c) if re.match(r'\s*(\.?\w+::?\s*)?D[BW]\s', c, re.I) else c
    out.append(c + (sep + com if sep else ''))
open(dst, 'w').write('\n'.join(out))
