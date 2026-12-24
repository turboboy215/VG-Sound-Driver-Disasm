"""Per-song statistics from the parsed data: ticks per channel (first block(s) and loop), tempos, events.
Writes logs/songstats.log."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tkfmt import *
from lzenc import block_tokens


def main():
    rom = Rom(load_rom())
    lines = ['song bank:addr  comp/decomp bytes  tempos        ch ticks (intro+loop / end)']
    tc = tl = 0
    items = [(i, bk, h) for i, (bk, h) in enumerate(songs(rom))] + [('U20', 0x20, 0x5486)]
    for i, bk, h in items:
        tempos = []; chs = []; comp = dec = 0
        for c in range(4):
            bl, lp = parse_channel(rom, bk, 0x4000 + rom.w(bk, h + 2 + 2 * c), c)
            intro = loop = 0
            for b in bl:
                comp += b['len']; dec += len(block_tokens(rom, bk, b['addr'])[2])
                t = sum(a[0] for k, a, m in b['events'] if k == 'wait')
                tempos += [a[0] for k, a, m in b['events'] if k == 'tempo']
                if lp is not None and b['addr'] >= lp: loop += t
                else: intro += t
            chs.append('%d+%d' % (intro, loop) if lp is not None else '%d end' % intro)
        tc += comp; tl += dec
        tp = sorted(set(tempos))
        lines.append('%-4s $%02X:$%04X  %5d/%5d  %-12s  %s' % (i, bk, h, comp, dec, ','.join(map(str, tp[:4])) + ('..' if len(tp) > 4 else ''), '  '.join(chs)))
    lines.append('total: %d compressed bytes, %d decompressed' % (tc, tl))
    for l in lines: print(l)
    os.makedirs(os.path.join(ROOT, 'logs'), exist_ok=True)
    open(os.path.join(ROOT, 'logs', 'songstats.log'), 'w').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
