"""command usage per game (linear parse of all streams)"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F
from collections import Counter
from model_tose import TABLES, VERSION
def stats(g):
    rom = F.load(g)
    c = Counter(); hdr = Counter()
    for bank, tab, _ in F.GAMES[g]['data_banks']:
        h, _ = F.headers(rom, bank, tab)
        ptrs = {p: ch & 3 for s, ch, p in h}
        for p, ch in sorted(ptrs.items()):
            hd, ev, end = F.stream_events(rom, bank, p, stops=set(ptrs))
            hdr[('b0hi', hd[0] >> 4)] += 1
            for a, b, x in ev:
                if b == 0xFF: k = 'FF'
                elif b < 0xA0:
                    if ch == 3: k = 'noise' if (b < 0x10) else ('rest1F' if b == 0x1F else 'noiseraw')
                    else: k = 'note' if (b & 15) < 12 else ('rest1F' if b == 0x1F else f'rest{b:02X}')
                elif b < 0xB0: k = f'{b:02X}' + ('w' if ch == 2 else '')
                elif b < 0xC0: k = 'B0' if b == 0xB0 else 'Bn'
                elif b < 0xD0: k = 'Cn'
                elif b < 0xE0: k = 'Dn'
                elif b < 0xF0: k = 'En'
                else: k = f'{b:02X}'
                c[k] += 1
    return c, hdr
for g in sys.argv[1:]:
    c, h = stats(g)
    print(g, dict(sorted(c.items())), dict(h))
