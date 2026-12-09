"""Compare the original driver (PyBoy) with the Python model, register write by register write.
usage: verify_emu.py JB|PM|MK2 [iters [romdir]]   or   verify_emu.py JB|PM|MK2 mix
(ROMs are looked for in the current folder, or in %PROBE_ROMS%; PyBoy needed)"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
import emu_log

GAMES = {
    'MK2': ('Mortal Kombat II (U) [!].gb', 0x0F, 29, 'model_mk2', 'MK2'),
    'JB': ('Jelly Boy (U).gb', 0x02, 39, 'model_jb', 'JB'),
    'PM': ('Pagemaster, The (E) [S][!].gb', 0x0A, 37, 'model_jb', 'PM'),
}


def model_run(game, rom, bank, starts, iters, events=()):
    mod = __import__(GAMES[game][3])
    D = mod.Driver(rom, bank, GAMES[game][4])
    D.init()
    for kind, n in starts:
        {'music': D.play_music, 'sfx': D.play_sfx}[kind](n)
    ev = dict(events)
    for i in range(iters):
        if i in ev:
            kind, n = ev[i]
            D.it = i - 1   # writes logged before update i
            {'music': D.play_music, 'sfx': D.play_sfx, 'pause': lambda n: D.pause(),
             'stop': lambda n: D.stop_music()}[kind](n)
        D.update()
    return D.log


def compare(a, b):
    """returns (#iterations differing, first difference)"""
    from collections import defaultdict
    A, B = defaultdict(list), defaultdict(list)
    for it, r, v in a: A[it].append((r, v))
    for it, r, v in b: B[it].append((r, v))
    bad = [k for k in sorted(set(A) | set(B)) if A[k] != B[k]]
    first = None
    if bad:
        k = bad[0]; first = (k, A[k], B[k])
    return len(bad), first


def main():
    game = sys.argv[1]
    iters = int(sys.argv[2]) if len(sys.argv) > 2 else 3000
    romdir = sys.argv[3] if len(sys.argv) > 3 else os.environ.get('PROBE_ROMS', '.')
    fn, bank, n, _, _ = GAMES[game]
    rom = os.path.join(romdir, fn)
    data = open(rom, 'rb').read()
    tot_w = 0
    bad_total = 0
    for sid in range(n):
        kind = 'music'
        emu = emu_log.run(rom, bank, [(kind, sid)], iters)
        mod = model_run(game, data, bank, [(kind, sid)], iters)
        nb, first = compare(emu, mod)
        tot_w += len(emu)
        bad_total += nb
        print('%s %-5s %2d: %6d writes, %s' % (game, kind, sid, len(emu), 'OK' if not nb else '%d frames differ, first %r' % (nb, first)))
    print('total writes', tot_w, 'differing frames', bad_total)



MUSIC = {'MK2': range(0, 5), 'JB': range(0, 12), 'PM': range(0, 13)}


def scenarios(game, count=20, iters=4000, romdir=None, seed=1):
    romdir = romdir or os.environ.get('PROBE_ROMS', '.')
    """music with sound effects, pause/unpause, stop and restart at random frames"""
    import random
    rnd = random.Random(seed)
    fn, bank, n, _, _ = GAMES[game]
    rom = os.path.join(romdir, fn)
    data = open(rom, 'rb').read()
    mus = list(MUSIC[game]); sfx = [i for i in range(n) if i not in mus]
    tot = bad = 0
    for k in range(count):
        m = rnd.choice(mus)
        evs = {}
        for _ in range(rnd.randint(20, 80)):
            evs[rnd.randrange(1, iters)] = ('sfx', rnd.choice(sfx))
        for _ in range(rnd.randint(0, 3)):
            f = rnd.randrange(1, iters - 200)
            evs[f] = ('pause', 0); evs[f + rnd.randint(5, 150)] = ('pause', 0)
        if rnd.random() < 0.5:
            f = rnd.randrange(1, iters)
            evs[f] = ('stop', 0); evs[min(iters - 1, f + 30)] = ('music', rnd.choice(mus))
        ev = sorted(evs.items())
        emu = emu_log.run(rom, bank, [('music', m)], iters, events=ev)
        mod = model_run(game, data, bank, [('music', m)], iters, events=ev)
        nb, first = compare(emu, mod)
        tot += len(emu); bad += nb
        print('%s scenario %2d (music %d, %d events): %6d writes, %s' % (game, k, m, len(ev), len(emu), 'OK' if not nb else '%d differ, first %r' % (nb, first)))
    print('scenarios total writes', tot, 'differing frames', bad)


if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[2] == 'mix':
        scenarios(sys.argv[1])
    else:
        main()
