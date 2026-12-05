"""Emit the engine code of one bank as RGBDS source."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm83 import decode, HW
from symbols import CODE_TABLES, CODE, RAM, RAM_PREFERRED, CH_OFF, BITS, JUNK, CODE_END, CHANNEL_STRUCT_LENGTH

HL_WRITERS = ('ld hl', 'inc hl', 'dec hl', 'pop hl', 'add hl', 'ld h,', 'ld l,', 'ld a, [hli]',
              'ld [hli]', 'ld a, [hld]', 'ld [hld]', 'inc l', 'dec l', 'inc h', 'dec h')


def full_names(code):
    """Map addr -> (global, local or None, full name)."""
    out = {}
    cur = None
    for a in sorted(code):
        n = code[a]
        if n.startswith('.'):
            out[a] = (cur, n, cur + n)
        else:
            cur = n
            out[a] = (n, None, n)
    return out


class CodeGen:
    def __init__(self, rom, bank, comments=None, overrides=None, headers=None, extra=None,
                 code=None, start=0x4000, end=None, tables=None, junk=None):
        self.rom = rom
        self.bank = bank
        self.extra = extra or {}
        self.code = CODE if code is None else code
        self.start = start
        self.end = CODE_END if end is None else end
        self.tables = CODE_TABLES if tables is None else tables
        self.junk = JUNK if junk is None else junk
        self.names = full_names(self.code)
        self.comments = comments or {}
        self.overrides = overrides or {}
        self.headers = headers or {}
        self.warnings = []


    def ref(self, addr, scope):
        if addr in self.extra:
            return self.extra[addr]
        if addr in self.names:
            g, l, full = self.names[addr]
            if l and g == scope:
                return l
            return full
        self.warnings.append(f'unnamed target ${addr:04x}')
        return f'${addr:04x}'

    def ram(self, v):
        if v in self.extra and 0xc000 <= v < 0xfe00:
            return self.extra[v]
        if v in RAM_PREFERRED:
            return RAM_PREFERRED[v]
        return RAM.get(v)

    def listing(self):
        """Decode all code into instruction list (skipping junk)."""
        if self.bank == 0:
            data = bytes(self.rom[0:0x4000])
            self.base = 0
        else:
            data = bytes(self.rom[self.bank * 0x4000:(self.bank + 1) * 0x4000])
            self.base = 0x4000
        junk = {a: n for a, n in self.junk}
        pc = self.start
        ins = []
        while pc < self.end:
            if pc in junk:
                ins.append((pc, junk[pc], 'junk', None, None))
                pc += junk[pc]
                continue
            if pc in self.tables:
                for i in range(self.tables[pc]):
                    w = data[pc - self.base] | data[pc - self.base + 1] << 8
                    ins.append((pc, 2, 'dw', 'dw {}', w))
                    pc += 2
                continue
            ln, kind, fmt, opnd = decode(data, pc - self.base)
            if kind == 'jr':
                opnd += self.base
            ins.append((pc, ln, kind, fmt, opnd))
            pc += ln
        return ins

    def emit(self, junk_names):
        ins = self.listing()
        addrs = {i[0] for i in ins}
        for a in self.code:
            if self.start <= a < self.end and a not in addrs:
                self.warnings.append(f'label {self.code[a]} at ${a:04x} not on instruction boundary')
        # pass 1: hl-field tracking with propagation to branch targets
        state_at = {}
        field = None
        for idx, (pc, ln, kind, fmt, opnd) in enumerate(ins):
            if pc in self.code and pc in state_at:
                field = state_at[pc] if pc in state_at else None
            elif pc in self.code:
                # label reached: keep fall-through state only if label has no other entry
                pass
            text = fmt.format('X') if fmt else ''
            if kind in ('jr', 'jp') and opnd is not None:
                prev = state_at.get(opnd, 'unset')
                if prev == 'unset':
                    state_at[opnd] = field
                elif prev != field:
                    state_at[opnd] = None
            if kind == 'imm16' and text.startswith('ld hl'):
                nxt = ins[idx + 1]
                if nxt[3] == 'add hl, bc' and opnd < 0x190 and opnd % CHANNEL_STRUCT_LENGTH in CH_OFF:
                    field = ('CH', CH_OFF[opnd % CHANNEL_STRUCT_LENGTH])
                elif self.ram(opnd):
                    field = ('RAM', opnd)
                else:
                    field = None
            elif text.startswith('add hl, bc'):
                pass
            elif any(text.startswith(w) for w in HL_WRITERS):
                field = None
            if kind in ('ret', 'jpu', 'jphl') or (kind == 'jr' and fmt.startswith('jr {}')):
                field = 'BARRIER'
            ins[idx] = (pc, ln, kind, fmt, opnd, field)
            if field == 'BARRIER':
                field = None
        # merge state for labels reached by fallthrough
        lines = []
        scope = None
        field = None
        prev_barrier = True
        for idx, (pc, ln, kind, fmt, opnd, fld) in enumerate(ins):
            pass
        # pass 2: real emission with field state recomputed (incl. fallthrough merge)
        field = None
        barrier = False
        for idx, (pc, ln, kind, fmt, opnd, _) in enumerate(ins):
            if pc in self.code:
                g, l, full = self.names[pc]
                incoming = state_at.get(pc, 'unset')
                if barrier:
                    field = None if incoming == 'unset' else incoming
                else:
                    if incoming != 'unset' and incoming != field:
                        field = None
                if l is None:
                    scope = g
                    if pc in self.headers:
                        lines.append('')
                        lines.extend(self.headers[pc])
                    else:
                        lines.append('')
                    lines.append(f'{g}:')
                else:
                    if pc in self.headers:
                        lines.extend(self.headers[pc])
                    lines.append(f'{l}')
            barrier = False
            if kind == 'junk':
                lines.append(f'\tdb {{{junk_names[pc]}}} ; unreferenced; contents differ per bank')
                barrier = True
                continue
            if pc in self.overrides:
                text = self.overrides[pc]
            else:
                text = self.fmt(pc, kind, fmt, opnd, ins, idx, scope, field)
            if pc in self.comments:
                text += ' ; ' + self.comments[pc]
            lines.append('\t' + text)
            # update field state
            raw = fmt.format('X') if fmt else ''
            if kind == 'imm16' and raw.startswith('ld hl'):
                nxt = ins[idx + 1]
                if nxt[3] == 'add hl, bc' and opnd < 0x190 and opnd % CHANNEL_STRUCT_LENGTH in CH_OFF:
                    field = ('CH', CH_OFF[opnd % CHANNEL_STRUCT_LENGTH])
                elif self.ram(opnd):
                    field = ('RAM', opnd)
                else:
                    field = None
            elif raw.startswith('add hl, bc'):
                pass
            elif any(raw.startswith(w) for w in HL_WRITERS):
                field = None
            if kind in ('ret', 'jpu', 'jphl') or (kind == 'jr' and fmt.startswith('jr {}')):
                barrier = True
        return '\n'.join(lines) + '\n'

    def fmt(self, pc, kind, fmt, opnd, ins, idx, scope, field):
        if opnd is None:
            text = fmt
            # bit operations on a known field
            for op in ('bit', 'set', 'res'):
                if text.startswith(op + ' ') and text.endswith('[hl]') and field:
                    n = int(text.split()[1].rstrip(','))
                    fname = None
                    if field[0] == 'CH':
                        fname = field[1]
                    elif field[0] == 'RAM':
                        r = self.ram(field[1]) or ''
                        for k in BITS:
                            if r.endswith(k.replace('CHANNEL_', '').title().replace('_', '')):
                                fname = k
                    if fname in BITS and n < len(BITS[fname]):
                        text = f'{op} {BITS[fname][n]}, [hl]'
            return text
        if kind in ('jr', 'jp', 'jpu', 'call', 'dw'):
            return fmt.format(self.ref(opnd, scope))
        if kind == 'imm8':
            return fmt.format(f'${opnd:02x}')
        if kind == 'hram':
            return fmt.format(HW.get(opnd) or self.extra.get(opnd) or f'${opnd:04x}')
        if kind in ('imm16', 'data16'):
            raw = fmt.format('X')
            if kind == 'imm16' and raw.startswith('ld hl'):
                nxt = ins[idx + 1]
                if nxt[3] == 'add hl, bc' and opnd < 0x190:
                    if opnd == CHANNEL_STRUCT_LENGTH:
                        return fmt.format('CHANNEL_STRUCT_LENGTH')
                    if opnd in CH_OFF:
                        return fmt.format(CH_OFF[opnd])
                    if opnd % CHANNEL_STRUCT_LENGTH in CH_OFF and opnd >= CHANNEL_STRUCT_LENGTH:
                        n = opnd // CHANNEL_STRUCT_LENGTH
                        return fmt.format(f'CHANNEL_STRUCT_LENGTH * {n} + {CH_OFF[opnd % CHANNEL_STRUCT_LENGTH]}')
            if opnd in HW:
                return fmt.format(HW[opnd])
            r = self.ram(opnd)
            if r:
                return fmt.format(r)
            if opnd in self.extra or opnd in self.names:
                return fmt.format(self.ref(opnd, scope))
            if kind == 'imm16' and opnd == CHANNEL_STRUCT_LENGTH:
                return fmt.format('CHANNEL_STRUCT_LENGTH')
            return fmt.format(f'${opnd:04x}')
        return fmt.format(opnd)
