"""Recursive trace of ROM0 code from entry points; prints listing with gaps."""
import sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sm83 import dis, rd

def trace(rom, entries, lo=0x3000, hi=0x4000, bank=1):
    code = {}
    todo = list(entries)
    jphl = []
    ext = set()
    while todo:
        a = todo.pop()
        while True:
            if a in code: break
            if not (lo <= a < hi):
                ext.add(a); break
            m, l, k, t = dis(rom, a, bank)
            code[a] = (m, l, k, t)
            if t is not None and k in ('jp', 'jpc', 'call', 'callc', 'jr', 'jrc'):
                todo.append(t)
            if k == 'jphl': jphl.append(a)
            if k in ('ret', 'jp', 'jr', 'jphl', 'bad', 'stop'): break
            a += l
    return code, jphl, ext

if __name__ == '__main__':
    rom = open(sys.argv[1], 'rb').read()
    ents = [int(x, 16) for x in sys.argv[2:]]
    code, jphl, ext = trace(rom, ents)
    targets = set()
    for a, (m, l, k, t) in code.items():
        if t is not None: targets.add(t)
    prev = None
    for a in sorted(code):
        m, l, k, t = code[a]
        if prev is not None and a != prev:
            print(f'      ; ---- gap ${prev:04X}-${a-1:04X} ({a-prev} bytes)')
        if a in targets or a in ents: print(f'L{a:04X}:')
        bs = ' '.join(f'{rom[a+i]:02X}' for i in range(l))
        print(f'  {a:04X}  {bs:<9} {m}')
        prev = a + l
        if k in ('ret', 'jp', 'jr', 'jphl'): print()
    print('jp hl at', [hex(x) for x in jphl], 'ext', [hex(x) for x in sorted(ext)])
