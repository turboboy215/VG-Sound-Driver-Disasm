"""Compares the original driver (PyBoy) with the Python model, write by write.
usage: python tools/verify_emu.py [all|songs|sfx|mix] GAME..."""
import os
import random
import sys
import time
import gc
import resource
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, ROOT, song_headers, sfx_list
from emu import Harness
from model_natsu import Model


def ram_ranges(g):
    r = GAMES[g]['ram']
    out = [(r['recs'], r['recs'] + 4 * r['recsize'])]
    for k in ('mask', 'sfx_lo', 'sfx_hi', 'sfx_cnt', 'tmp', 'base_lo', 'base_hi', 'detune', 'tempo_lo', 'tempo_hi'):
        if k in r:
            out.append((r[k], r[k] + 1))
    return out


def ent(g):
    e = dict(GAMES[g]['entries'])
    e.pop('JumpTable', None)
    e.pop('LoadWave', None)
    return e


def compare(g, queue, label):
    h = Harness(g)
    a = h.run(queue, ram_ranges(g))
    m = Model(g)
    for lo, hi in ram_ranges(g):
        for x in range(lo, hi):
            m.ram[x] = 0
    m.regs[0xFF25] = 0
    b = m.run(queue, ent(g))
    del h
    gc.collect()
    nd = 0
    first = None
    for i in range(max(len(a), len(b))):
        x = a[i] if i < len(a) else None
        y = b[i] if i < len(b) else None
        if x != y:
            nd += 1
            if first is None:
                first = (i, x, y)
    return len(a), len(b), nd, first


def songs(g):
    return [i for i, p in enumerate(song_headers(g)) if p >= 0x4000]


def queue_song(g, n, updates, rnd=None):
    e = ent(g)
    db = GAMES[g]['data_bank']
    q = [(db, e['SoundInit'], 0), (db, e['SoundPlay'], n)]
    q += [(db, e['SoundUpdate'], 0)] * updates
    return q


def queue_sfx(g, n, song, frames):
    e = ent(g)
    db = GAMES[g]['data_bank']
    q = [(db, e['SoundInit'], 0), (db, e['SoundPlay'], song), (db, e['SfxPlay'], n)]
    for f in range(frames):
        q.append((db, e['SfxUpdate'], 0))
        q.append((db, e['SoundUpdate'], 0))
    return q


def queue_mix(g, seed, steps):
    rnd = random.Random(seed)
    e = ent(g)
    db = GAMES[g]['data_bank']
    sl = songs(g)
    ns = GAMES[g]['nsfx']
    q = [(db, e['SoundInit'], 0), (db, e['SoundPlay'], rnd.choice(sl))]
    for i in range(steps):
        r = rnd.random()
        if r < 0.004:
            q.append((db, e['SoundPlay'], rnd.choice(sl)))
        elif r < 0.02:
            q.append((db, e['SfxPlay'], rnd.randrange(ns)))
        elif r < 0.022:
            q.append((db, e['SoundInit'], 0))
        elif r < 0.024 and 'SoundStop' in e:
            q.append((db, e['SoundStop'], 0))
        elif r < 0.026 and 'SoundResume' in e:
            q.append((db, e['SoundResume'], 0))
        elif r < 0.5:
            q.append((db, e['SfxUpdate'], 0))
        else:
            q.append((db, e['SoundUpdate'], 0))
    return q


def main():
    what = sys.argv[1]
    gl = list(GAMES) if sys.argv[2] == 'all' else sys.argv[2:]
    for g in gl:
        t0 = time.time()
        tot = [0, 0, 0]
        lines = []
        if what in ('all', 'songs'):
            for n in songs(g):
                la, lb, nd, first = compare(g, queue_song(g, n, 3000), 'song')
                tot[0] += 1
                tot[1] += la
                tot[2] += nd
                lines.append('%s song %d: %d writes, model %d, %d differ %s' % (g, n, la, lb, nd, first or ''))
        if what in ('all', 'sfx'):
            sl = songs(g)
            for n in range(GAMES[g]['nsfx']):
                la, lb, nd, first = compare(g, queue_sfx(g, n, sl[n % len(sl)], 400), 'sfx')
                tot[0] += 1
                tot[1] += la
                tot[2] += nd
                lines.append('%s sfx %d: %d writes, model %d, %d differ %s' % (g, n, la, lb, nd, first or ''))
        if what in ('all', 'mix'):
            for s in range(int(os.environ.get('NMIX', '40'))):
                la, lb, nd, first = compare(g, queue_mix(g, s * 7919 + 13, 6000), 'mix')
                tot[0] += 1
                tot[1] += la
                tot[2] += nd
                lines.append('%s mix %d: %d writes, model %d, %d differ %s' % (g, s, la, lb, nd, first or ''))
        for l in lines:
            if ' 0 differ' not in l or os.environ.get('VERBOSE'):
                print(l)
        print('%s %s: %d runs, %d writes, %d differ (%.0f s)' % (g, what, tot[0], tot[1], tot[2], time.time() - t0))
        sys.stdout.flush()


if __name__ == '__main__':
    main()
