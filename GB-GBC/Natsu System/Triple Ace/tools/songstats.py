"""Song lengths and loop periods in music updates (model run from the song start)."""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, song_headers
from model_natsu import Model

def stats(g, n, maxu=300000):
    m = Model(g)
    G = GAMES[g]; r = G['ram']
    for a in range(r['recs'], r['recs'] + 4 * r['recsize']): m.ram[a] = 0
    m.regs[0xFF25] = 0
    m.bank = G['data_bank']
    m.sound_init(); m.sound_play(n)
    seen = {}
    for u in range(maxu):
        st = tuple(m.ram.get(a, 0) for a in range(r['recs'], r['recs'] + 4 * r['recsize'])) + (m.ram.get(r['mask'], 0), m.regs.get(0xFF25, 0))
        if m.ram.get(r['mask'], 0) == 0:
            return 'ends after %d updates' % u
        if st in seen:
            return 'loops: first repeat at update %d, period %d' % (seen[st], u - seen[st])
        seen[st] = u
        m.sound_update()
    return 'no repeat within %d updates' % maxu

if __name__ == '__main__':
    for g in GAMES:
        for n, p in enumerate(song_headers(g)):
            if p >= 0x4000:
                t = Model(g).rom[GAMES[g]['data_bank'] * 0x4000 + p - 0x4000]
                print('%s song %2d ($%04X, tempo $%02X): %s' % (g, n, p, t, stats(g, n)))
