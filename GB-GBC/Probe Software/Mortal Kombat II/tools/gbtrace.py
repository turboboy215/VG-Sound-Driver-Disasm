"""Recursive tracer for one bank (plus optional ROM0). Usage: trace.py rom bank entry[,entry...] [--lo $4000 --hi $8000]
Prints listing of reached code, with data gaps shown as db."""
import sys
sys.path.insert(0, 'tools')
from sm83 import decode, fmt


def trace(d, bank, entries, lo=0x4000, hi=0x8000, extra_tables=()):
    base = bank * 0x4000 - (0x4000 if bank else 0)
    code = {}
    todo = list(entries)
    refs = {}
    while todo:
        pc = todo.pop()
        while lo <= pc < hi and pc not in code:
            l, m, k, t = decode(d, base + pc, pc)
            code[pc] = l
            if k in ('jr', 'jp', 'jr_cond', 'jp_cond', 'call', 'call_cond'):
                refs.setdefault(t, set()).add(pc)
                if lo <= t < hi:
                    todo.append(t)
            if k in ('jr', 'jp', 'ret', 'reti', 'jphl', 'bad'):
                break
            pc += l
    return code, refs


def listing(d, bank, code, refs, lo, hi, names={}):
    base = bank * 0x4000 - (0x4000 if bank else 0)
    def lab(t):
        if t in names: return names[t]
        return 'L%04X' % t if (lo <= t < hi) else '$%04X' % t
    out = []
    pc = lo
    while pc < hi:
        if pc in code:
            if pc in refs or pc in names:
                out.append('%s:' % lab(pc))
            l, m, k, t = fmt(d, base + pc, pc, lab)
            out.append('  %04X %-8s %s' % (pc, d[base + pc:base + pc + l].hex(), m))
            pc += l
        else:
            s = pc
            while pc < hi and pc not in code:
                pc += 1
            out.append('  %04X ; data %d bytes: %s' % (s, pc - s, d[base + s:base + min(pc, s + 48)].hex()))
    return '\n'.join(out)


if __name__ == '__main__':
    d = open(sys.argv[1], 'rb').read()
    bank = int(sys.argv[2], 16)
    entries = [int(x, 16) for x in sys.argv[3].split(',')]
    lo = int(sys.argv[4], 16) if len(sys.argv) > 4 else 0x4000
    hi = int(sys.argv[5], 16) if len(sys.argv) > 5 else 0x8000
    code, refs = trace(d, bank, entries, lo, hi)
    print(listing(d, bank, code, refs, lo, hi))
