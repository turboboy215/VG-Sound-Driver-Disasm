"""Compare the model with the original driver running in PyBoy.

python verify_emu.py KEY [updates]        every sound, alone
python verify_emu.py KEY mix [n]          random scenarios
Run from the folder that holds the ROMs (or pass --roms DIR).
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nmkfmt import GAMES
from emu_log import Emu
from model_nmk import Model


def compare(a, b):
    """returns (writes, number of differing updates, first difference)"""
    from collections import defaultdict
    da, db = defaultdict(list), defaultdict(list)
    for n, r, v in a:
        da[n].append((r, v))
    for n, r, v in b:
        db[n].append((r, v))
    bad = [n for n in sorted(set(da) | set(db)) if da[n] != db[n]]
    first = None
    if bad:
        n = bad[0]
        first = (n, da[n], db[n])
    return len(a), len(bad), first


def main():
    args = [x for x in sys.argv[1:] if not x.startswith('--')]
    folder = None
    for x in sys.argv[1:]:
        if x.startswith('--roms='):
            folder = x[7:]
    key = args[0]
    g = GAMES[key]
    tot_w = tot_bad = 0
    e = Emu(key, folder)
    if len(args) > 1 and args[1] == 'mix':
        nsc = int(args[2]) if len(args) > 2 else 20
        rnd = random.Random(1234)
        for sc in range(nsc):
            ups = 3000
            sched = {}
            music = rnd.randrange(1, g['nsnd'])
            sched[0] = music
            for _ in range(rnd.randrange(20, 80)):
                sched[rnd.randrange(1, ups)] = rnd.randrange(0, g['nsnd'])
            a = e.run(ups, sched)
            m = Model(key, folder)
            b = m.run(ups, sched)
            nw, nb, first = compare(a, b)
            tot_w += nw
            tot_bad += nb
            print(f'scenario {sc:2d}: {len(sched)} sounds, {nw} writes, {nb} differing updates'
                       + (f'\n  first: {first}' if first else ''))
    else:
        ups = int(args[1]) if len(args) > 1 else 6000
        for s in range(g['nsnd']):
            a = e.run(ups, {0: s})
            m = Model(key, folder)
            b = m.run(ups, {0: s})
            nw, nb, first = compare(a, b)
            tot_w += nw
            tot_bad += nb
            print(f'sound {s:2d}: {nw} writes, {nb} differing updates'
                       + (f'\n  first: {first}' if first else ''))
    e.stop()
    print(f'TOTAL {key}: {tot_w} writes, {tot_bad} differing updates')


if __name__ == '__main__':
    main()
