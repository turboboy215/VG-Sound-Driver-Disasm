"""Recursive code tracer for one switchable bank.

trace(d, bank, entries, extra_jumptables) -> dict pc -> (len, mnemonic, info)
Calls/jumps outside $4000-$7FFF are recorded but not followed.
"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sm83 import decode


def rd(d, bank, pc):
    return d[bank * 0x4000 + pc - 0x4000]


def trace(d, bank, entries, lo=0x4000, hi=0x8000, jtabs=None):
    """jtabs: {routine_addr: entry_count} for 'call routine; dw ...' jump tables"""
    jtabs = jtabs or {}
    tables = {}
    code = {}
    ext = set()
    todo = list(entries)
    while todo:
        pc = todo.pop()
        while lo <= pc < hi and pc not in code:
            o = bank * 0x4000 + pc - 0x4000
            n, m, info = decode(d, o, pc)
            code[pc] = (n, m, info)
            k = info.get('kind')
            t = info.get('target')
            if k == 'call' and t in jtabs:
                tb = pc + 3
                tables[tb] = jtabs[t]
                for i in range(jtabs[t]):
                    todo.append(rd(d, bank, tb + 2 * i) | rd(d, bank, tb + 2 * i + 1) << 8)
                break
            if k in ('jp', 'jr', 'call', 'rst'):
                if lo <= t < hi:
                    todo.append(t)
                else:
                    ext.add((pc, t))
            if k == 'bad':
                print(f'bad opcode at {pc:04X}', file=sys.stderr)
                break
            if k in ('jp', 'jr') and not info['cond']:
                break
            if k == 'ret' and not info['cond']:
                break
            if k == 'jphl':
                break
            pc += n
    return code, ext, tables


def ranges(code):
    r = []
    for pc in sorted(code):
        n = code[pc][0]
        if r and r[-1][1] == pc:
            r[-1][1] = pc + n
        else:
            r.append([pc, pc + n])
    return r
