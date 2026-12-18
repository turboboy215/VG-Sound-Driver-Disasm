import sys
sys.path.insert(0, __import__('os').path.dirname(__file__))
from sm83 import dis
def trace(rom, entries, lo, hi, bank=1, inline_rst=(0x30,)):
    """recursive trace; returns dict addr->len of instructions inside [lo,hi)"""
    code = {}
    todo = list(entries)
    while todo:
        a = todo.pop()
        while lo <= a < hi and a not in code:
            l, t, tg, k = dis(rom, a, bank)
            code[a] = l
            if k in ('jr', 'jp', 'call', 'jr!', 'jp!'):
                if tg is not None and lo <= tg < hi:
                    todo.append(tg)
            if k == 'rst' and tg in inline_rst:
                # rst $30: inline count byte + data, continues after
                n = rom[a + 1] if a + 1 < 0x4000 else rom[bank*0x4000 + a + 1 - 0x4000]
                code[a] = 1
                a = a + 2 + n
                continue
            if k and k.endswith('!'):
                break
            a += l
    return code
