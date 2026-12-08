"""Small multi-dialect SM83 assembler for the Jeroen Tel / Maniacs of Noise
Game Boy sources (Dracula .zsm, Mortal Kombat .SUB, Rhino Rumble .asm).

Only what the audio-driver parts of the three sources need is implemented.
  * JP/JP cc are relaxed to JR when the target is in range (the shipped ROMs
    show that the original assembler did this).
  * LD (nn),A / LD A,(nn) with nn in $FF00-$FFFF become LDH.
Usage from Python:  asm = Assembler(lines, dialect); asm.assemble(org, ...)
"""
import re

class AsmError(Exception):
    pass

REG8 = {'B': 0, 'C': 1, 'D': 2, 'E': 3, 'H': 4, 'L': 5, '(HL)': 6, 'A': 7}
REG16 = {'BC': 0, 'DE': 1, 'HL': 2, 'SP': 3}
REG16P = {'BC': 0, 'DE': 1, 'HL': 2, 'AF': 3}
COND = {'NZ': 0, 'Z': 1, 'NC': 2, 'C': 3}
ALU = {'ADD': 0, 'ADC': 1, 'SUB': 2, 'SBC': 3, 'AND': 4, 'XOR': 5, 'OR': 6, 'CP': 7}
CBOP = {'RLC': 0, 'RRC': 1, 'RL': 2, 'RR': 3, 'SLA': 4, 'SRA': 5, 'SWAP': 6, 'SRL': 7}
SIMPLE = {'NOP': [0x00], 'RLCA': [0x07], 'RRCA': [0x0F], 'RLA': [0x17], 'RRA': [0x1F],
          'DAA': [0x27], 'CPL': [0x2F], 'SCF': [0x37], 'CCF': [0x3F], 'HALT': [0x76],
          'DI': [0xF3], 'EI': [0xFB], 'RETI': [0xD9], 'STOP': [0x10, 0x00]}


class Line:
    def __init__(self, src, no, label, op, args):
        self.src, self.no, self.label, self.op, self.args = src, no, label, op, args


def split_args(s):
    """Split operand string on commas that are outside quotes/parens."""
    out, cur, depth, q = [], '', 0, None
    for ch in s:
        if q:
            cur += ch
            if ch == q:
                q = None
            continue
        if ch in '"\'':
            q = ch; cur += ch; continue
        if ch == '(':
            depth += 1
        elif ch == ')':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(cur.strip()); cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


class Assembler:
    def __init__(self, lines, hexprefix='#', local_prefix='@'):
        self.lines = lines
        self.hexprefix = hexprefix
        self.lp = local_prefix
        self.sym = {}
        self.listing = {}

    # ---------------- expressions ----------------
    def scoped(self, name):
        if name.startswith(self.lp):
            return self.scope + '.' + name.upper()
        return name.upper()

    def tok_expr(self, s):
        toks = []
        i = 0
        s = s.strip()
        while i < len(s):
            c = s[i]
            if c.isspace():
                i += 1; continue
            if c == '$' and self.hexprefix != '$':
                toks.append(('pc',)); i += 1; continue
            if c == self.hexprefix and i + 1 < len(s) and s[i+1] in '0123456789abcdefABCDEF':
                m = re.match(r'[0-9A-Fa-f]+', s[i+1:]); toks.append(('n', int(m.group(), 16))); i += 1 + len(m.group()); continue
            if c == '$':  # pc in '$'-hex dialect when not followed by hex digit
                toks.append(('pc',)); i += 1; continue
            if c == '%' and i + 1 < len(s) and s[i+1] in '01':
                m = re.match(r'[01]+', s[i+1:]); toks.append(('n', int(m.group(), 2))); i += 1 + len(m.group()); continue
            if c.isdigit():
                m = re.match(r'[0-9][0-9A-Fa-f]*[hH]\b|[0-9]+', s[i:])
                t = m.group()
                v = int(t[:-1], 16) if t[-1] in 'hH' else int(t)
                toks.append(('n', v)); i += len(t); continue
            if c in '"\'' and i + 2 < len(s) and s[i+2] == c:
                toks.append(('n', ord(s[i+1]))); i += 3; continue
            m = re.match(r'[A-Za-z_@.][A-Za-z_0-9@.]*', s[i:])
            if m:
                toks.append(('s', m.group())); i += len(m.group()); continue
            toks.append(('o', c)); i += 1
        return toks

    def eval(self, s, need=True):
        toks = self.tok_expr(s)
        pos = [0]

        def peek():
            return toks[pos[0]] if pos[0] < len(toks) else None

        def atom():
            t = peek()
            if t is None:
                raise AsmError('bad expr ' + s)
            pos[0] += 1
            if t[0] == 'n':
                return t[1]
            if t[0] == 'pc':
                return self.pc
            if t[0] == 's':
                k = self.scoped(t[1])
                if k in self.sym:
                    return self.sym[k]
                self.unresolved = True
                if need and self.final:
                    raise AsmError('undefined ' + t[1])
                return 0
            if t == ('o', '('):
                v = expr(); pos[0] += 1; return v
            if t == ('o', '-'):
                return -atom()
            if t == ('o', '<'):
                return atom() & 0xFF
            if t == ('o', '>'):
                return (atom() >> 8) & 0xFF
            raise AsmError('bad token %r in %s' % (t, s))

        def term():
            v = atom()
            while peek() in (('o', '*'), ('o', '/')):
                op = peek()[1]; pos[0] += 1; r = atom()
                v = v * r if op == '*' else v // r
            return v

        def expr():
            v = term()
            while peek() in (('o', '+'), ('o', '-'), ('o', '|'), ('o', '&')):
                op = peek()[1]; pos[0] += 1; r = term()
                v = {'+': v + r, '-': v - r, '|': v | r, '&': v & r}[op]
            return v
        v = expr()
        if peek() in (('o', '>'), ('o', '<'), ('o', '=')):
            op = peek()[1]; pos[0] += 1; r = expr()
            v = int({'>': v > r, '<': v < r, '=': v == r}[op])
        return v

    # ---------------- operands ----------------
    def operand(self, a):
        u = a.upper().replace(' ', '')
        if u in REG8 or u in REG16 or u in ('AF', '(HLI)', '(HLD)', '(HL+)', '(HL-)', '(C)', '(BC)', '(DE)', '(FF00+C)'):
            return ('r', {'(HL+)': '(HLI)', '(HL-)': '(HLD)', '(FF00+C)': '(C)'}.get(u, u))
        if a.startswith('(') and a.endswith(')'):
            # indirect only if the parens enclose the whole thing
            depth = 0
            whole = True
            for i, ch in enumerate(a):
                depth += ch == '('
                depth -= ch == ')'
                if depth == 0 and i < len(a) - 1:
                    whole = False
            if whole:
                return ('m', a[1:-1])
        return ('i', a)

    def b(self, v):
        return v & 0xFF

    def encode(self, op, args):
        A = [self.operand(x) for x in args]
        U = op.upper()
        if U in SIMPLE and not args:
            return SIMPLE[U]
        if U == 'LDH':
            U = 'LDZ'
        if U in ('LD', 'LDZ'):
            d, s = A
            if d[0] == 'r' and s[0] == 'r':
                if d[1] in REG8 and s[1] in REG8:
                    return [0x40 | REG8[d[1]] << 3 | REG8[s[1]]]
                tbl = {('(HLI)', 'A'): 0x22, ('(HLD)', 'A'): 0x32, ('A', '(HLI)'): 0x2A, ('A', '(HLD)'): 0x3A,
                       ('(BC)', 'A'): 0x02, ('(DE)', 'A'): 0x12, ('A', '(BC)'): 0x0A, ('A', '(DE)'): 0x1A,
                       ('(C)', 'A'): 0xE2, ('A', '(C)'): 0xF2, ('SP', 'HL'): 0xF9}
                return [tbl[(d[1], s[1])]]
            if d[0] == 'r' and s[0] == 'i':
                v = self.eval(s[1])
                if d[1] in REG8:
                    return [0x06 | REG8[d[1]] << 3, self.b(v)]
                return [0x01 | REG16[d[1]] << 4, v & 0xFF, (v >> 8) & 0xFF]
            if d[0] == 'm' and s == ('r', 'A'):
                v = self.eval(d[1])
                if U == 'LDZ' or (self.autoldh and 0xFF00 <= v <= 0xFFFF and not self.unres_last):
                    return [0xE0, v & 0xFF]
                return [0xEA, v & 0xFF, (v >> 8) & 0xFF]
            if d == ('r', 'A') and s[0] == 'm':
                v = self.eval(s[1])
                if U == 'LDZ' or (self.autoldh and 0xFF00 <= v <= 0xFFFF and not self.unres_last):
                    return [0xF0, v & 0xFF]
                return [0xFA, v & 0xFF, (v >> 8) & 0xFF]
            if d == ('r', '(HL)') and s[0] == 'i':
                return [0x36, self.b(self.eval(s[1]))]
            if d[0] == 'm' and s == ('r', 'SP'):
                v = self.eval(d[1]); return [0x08, v & 0xFF, v >> 8 & 0xFF]
            raise AsmError('LD form %r' % (A,))
        if U in ALU:
            if U == 'ADD' and len(A) == 2 and A[0] == ('r', 'HL'):
                return [0x09 | REG16[A[1][1]] << 4]
            if len(A) == 2:
                assert A[0] == ('r', 'A'), A
                s = A[1]
            else:
                s = A[0]
            if U == 'ADD' and len(A) == 2 and A[0] == ('r', 'HL'):
                return [0x09 | REG16[A[1][1]] << 4]
            if s[0] == 'r':
                return [0x80 | ALU[U] << 3 | REG8[s[1]]]
            return [0xC6 | ALU[U] << 3, self.b(self.eval(s[1]))]
        if U in ('INC', 'DEC'):
            r = A[0][1]
            if r in REG8:
                return [(0x04 if U == 'INC' else 0x05) | REG8[r] << 3]
            return [(0x03 if U == 'INC' else 0x0B) | REG16[r] << 4]
        if U in ('JP', 'JR', 'CALL'):
            if U == 'JP' and A[0] == ('r', '(HL)'):
                return [0xE9]
            cc = None
            if len(A) == 2:
                cc = COND[A[0][1].upper()]; t = A[1]
            else:
                t = A[0]
            self.unresolved = False
            tgt = self.eval(t[1])
            unres = self.unresolved
            if U == 'CALL':
                return ([0xCD] if cc is None else [0xC4 | cc << 3]) + [tgt & 0xFF, tgt >> 8 & 0xFF]
            key = self.cur_key
            if U == 'JR':
                d = tgt - (self.pc + 2)
                if self.final and not -128 <= d <= 127:
                    raise AsmError('jr out of range')
                return ([0x18] if cc is None else [0x20 | cc << 3]) + [d & 0xFF]
            if self.relax == 'pess':
                st = self.short.get(key, False)
                if not st and not self.final:
                    d = tgt - (self.pc + 2)
                    if -128 <= d <= 127 and not unres:
                        self.short[key] = True
                        self.changed = True
                short = st
            elif self.relax:
                short = self.short.get(key, True)
            else:
                short = False
            if short:
                d = tgt - (self.pc + 2)
                if not -128 <= d <= 127 and not unres:
                    if self.final and self.relax == 'pess':
                        raise AsmError('relaxed jr out of range')
                    self.short[key] = False
                    self.changed = True
                    return ([0xC3] if cc is None else [0xC2 | cc << 3]) + [tgt & 0xFF, tgt >> 8 & 0xFF]
                return ([0x18] if cc is None else [0x20 | cc << 3]) + [d & 0xFF]
            return ([0xC3] if cc is None else [0xC2 | cc << 3]) + [tgt & 0xFF, tgt >> 8 & 0xFF]
        if U == 'RET':
            if A:
                return [0xC0 | COND[A[0][1].upper()] << 3]
            return [0xC9]
        if U in ('PUSH', 'POP'):
            return [(0xC5 if U == 'PUSH' else 0xC1) | REG16P[A[0][1]] << 4]
        if U in CBOP:
            return [0xCB, CBOP[U] << 3 | REG8[A[0][1]]]
        if U in ('BIT', 'SET', 'RES'):
            n = self.eval(A[0][1])
            return [0xCB, {'BIT': 0x40, 'RES': 0x80, 'SET': 0xC0}[U] | n << 3 | REG8[A[1][1]]]
        if U == 'RST':
            return [0xC7 | self.eval(A[0][1])]
        raise AsmError('unknown op ' + op)

    # ---------------- driver ----------------
    def data(self, op, args):
        U = op.upper().lstrip('.')
        out = []
        if U in ('DB', 'BYTE', 'TEXT'):
            for a in args:
                if len(a) >= 2 and a[0] in '"\'' and a[-1] == a[0] and len(a) != 3:
                    out += [ord(c) for c in a[1:-1]]
                else:
                    out.append(self.eval(a) & 0xFF)
            return out
        if U in ('DW', 'WORD'):
            for a in args:
                v = self.eval(a); out += [v & 0xFF, v >> 8 & 0xFF]
            return out
        if U == 'HEX':
            return [int(x, 16) for x in ' '.join(args).split()]
        return None

    def run_pass(self, final):
        self.final = final
        self.changed = False
        self.out = {}
        self.pc = 0
        self.scope = ''
        self.cond = [True]
        self.listing = {}
        for idx, ln in enumerate(self.lines):
            self.cur_key = idx
            op = (ln.op or '').upper()
            if op in ('IF',):
                self.cond.append(bool(self.eval(ln.args[0], need=False)) if all(self.cond) else False); continue
            if op == 'ENDIF':
                self.cond.pop(); continue
            if not all(self.cond):
                continue
            if op == 'ERROR':
                if final:
                    raise AsmError('ERROR directive: ' + ' '.join(ln.args))
                continue
            if ln.label and op not in ('=', 'EQU', '.EQU'):
                if not ln.label.startswith(self.lp):
                    self.scope = ln.label.upper()
                k = self.scoped(ln.label)
                if self.sym.get(k) != self.pc:
                    self.changed = True
                self.sym[k] = self.pc
                self.listing.setdefault(self.pc, ln.label.split(".")[-1])
            if not op:
                continue
            if op in ('=', 'EQU', '.EQU'):
                self.unresolved = False
                v = self.eval(ln.args[0], need=False)
                k = self.scoped(ln.label)
                if self.sym.get(k) != v:
                    self.changed = True
                self.sym[k] = v
                continue
            if op in ('ORG', '.ORG'):
                self.pc = self.eval(ln.args[0]); continue
            if op in ('DS', '.BLOCK'):
                self.pc += self.eval(ln.args[0]); continue
            if op in ('END', '.END', 'SEND', 'EXEC', 'MACRO', 'ENDM'):
                continue
            if op == 'MEMB':  # MK: allocate a WRAM byte
                k = self.scoped(ln.args[0])
                self.sym[k] = self.memb; self.memb += 1; continue
            if op == 'FMEMB':  # MK: allocate an HRAM byte
                k = self.scoped(ln.args[0])
                self.sym[k] = self.fmemb; self.fmemb += 1; continue
            self.unresolved = False
            d = self.data(op, ln.args)
            if d is None:
                self.unres_last = False
                # evaluate memory operand once to learn whether it is resolved
                try:
                    self.unresolved = False
                    for a in ln.args:
                        o = self.operand(a)
                        if o[0] == 'm':
                            self.eval(o[1], need=False)
                    self.unres_last = self.unresolved
                except AsmError:
                    pass
                try:
                    d = self.encode(ln.op, ln.args)
                except (KeyError, AsmError, ValueError, IndexError, AssertionError) as e:
                    raise AsmError('line %d: %s | %s' % (ln.no, ln.src.strip(), e))
            for i, bt in enumerate(d):
                self.out[self.pc + i] = bt & 0xFF
            self.pc += len(d)

    def assemble(self, relax=True, memb=0xC000, fmemb=0xFF80, maxpass=20, autoldh=True):
        self.relax = relax
        self.autoldh = autoldh
        self.short = {}
        self.memb0, self.fmemb0 = memb, fmemb
        for i in range(maxpass):
            self.memb, self.fmemb = memb, fmemb
            self.run_pass(False)
            if not self.changed and i > 1:
                break
        self.memb, self.fmemb = memb, fmemb
        self.run_pass(True)
        return self.out


# ---------------- dialect front ends ----------------

def parse_zsm(text):
    """Dracula .zsm and Mortal Kombat .SUB: label in column 0 (no colon),
    ';' and leading '*' comments, '#' hex, '@' local labels."""
    lines = []
    in_macro = False
    for no, raw in enumerate(text.splitlines(), 1):
        s = raw.rstrip()
        if s.startswith('*'):
            continue
        # strip comment (not inside quotes)
        out, q = '', None
        for ch in s:
            if q:
                out += ch
                if ch == q:
                    q = None
                continue
            if ch in '"':
                q = ch
            if ch == ';':
                break
            out += ch
        s = out.rstrip()
        if not s.strip():
            continue
        label = None
        if not s[0].isspace():
            m = re.match(r'([A-Za-z_@.][A-Za-z_0-9@.]*):?', s)
            label = m.group(1)
            s = s[m.end():]
        parts = s.strip().split(None, 1)
        op = parts[0] if parts else None
        args = split_args(parts[1]) if len(parts) > 1 else []
        if op and op.upper() == 'MACRO':
            in_macro = True
            continue
        if in_macro:
            if op and op.upper() == 'ENDM':
                in_macro = False
            continue
        if op and op.upper() in ('MEMB', 'FMEMB') and not args:
            pass
        lines.append(Line(raw, no, label, op, args))
    return lines


def parse_tasm(text):
    """Rhino Rumble .asm (TASM style): '$' hex, [] for memory, '_' local labels,
    labels optionally with ':'."""
    lines = []
    skip_def = False
    for no, raw in enumerate(text.splitlines(), 1):
        s = raw.rstrip()
        if s.lstrip().startswith('#DEF'):
            continue
        out, q = '', None
        for ch in s:
            if q:
                out += ch
                if ch == q:
                    q = None
                continue
            if ch == '"':
                q = ch
            if ch == ';':
                break
            out += ch
        s = out.rstrip()
        if not s.strip():
            continue
        label = None
        if not s[0].isspace():
            m = re.match(r'([A-Za-z_@.][A-Za-z_0-9@.]*):?', s)
            label = m.group(1)
            s = s[m.end():]
        s = s.replace('[', '(').replace(']', ')')
        parts = s.strip().split(None, 1)
        op = parts[0] if parts else None
        args = split_args(parts[1]) if len(parts) > 1 else []
        lines.append(Line(raw, no, label, op, args))
    return lines
