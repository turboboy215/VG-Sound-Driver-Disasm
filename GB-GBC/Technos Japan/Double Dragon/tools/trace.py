"""Recursive code tracer.

trace(mem, entries, jumptables) -> dict addr->(len,text,info)
jumptables: {addr_of_jp_hl: [targets]} hints for computed jumps.
"""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sm83 import decode


def trace(mem, entries, jt=None, lo=0x4000, hi=0x8000, stop_rst=()):
    jt = jt or {}
    code = {}
    todo = list(entries)
    calls = set()
    while todo:
        a = todo.pop()
        while lo <= a < hi and a not in code:
            n, m, info = decode(mem, a)
            code[a] = (n, m, info)
            k = info.get('kind')
            if 'target' in info and k in ('jp', 'jr', 'call'):
                t = info['target']
                if lo <= t < hi:
                    todo.append(t)
                if k == 'call':
                    calls.add(t)
            if a in jt:
                todo.extend(jt[a])
            if k in ('jp', 'jr') and not info['cond']:
                break
            if k in ('ret', 'reti', 'jphl') and not info['cond']:
                break
            if info.get('bad'):
                break
            a += n
    return code, calls
