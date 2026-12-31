"""Compare the model with the original driver running in PyBoy.

python tools/verify_emu.py GAME              every sound alone, 1500 updates each
python tools/verify_emu.py GAME mix N STEPS  N random scenarios
python tools/verify_emu.py GAME calls        MAR, ELI, TOP: the sounds with repeated calls
python tools/verify_emu.py GAME poke         MAR, ELI, TOP: forced wave reloads
python tools/verify_emu.py GAME busy         MAR, ELI: SoundUpdate does nothing while a busy flag is set
"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from emu import Emu, ENTRY
from model_tose import Model, TABLES
from model4 import Model4, CFG4
import tosefmt as F


def compare(a, b, label):
    n = min(len(a), len(b))
    for i in range(n):
        if a[i] != b[i]:
            return f'{label}: first difference at write {i}: emu {fmt(a[i])} model {fmt(b[i])}  (emu ctx {[fmt(x) for x in a[max(0,i-3):i+2]]})'
    if len(a) != len(b):
        return f'{label}: lengths differ emu {len(a)} model {len(b)}'
    return None


def fmt(x):
    return f'step {x[0]} ${x[1]:04X}={x[2]:02X}'


class Pair:
    def __init__(self, game, bank=None):
        self.g = game
        self.e = Emu(game, bank)
        self.v4 = game in CFG4 or game == 'GBH'
        if game == 'GBH':
            from model5 import Model5
            self.m = Model5(game)
        else:
            self.m = Model4(game) if game in CFG4 else Model(game)
        if bank is not None and not self.v4:
            self.m.bank = bank
        self.E = ENTRY[game]
        if game == 'HLR':
            self.call([('setup', 0)])

    def call(self, calls, bank=None):
        """calls: list of (name, a)"""
        if bank is not None and not self.v4:
            self.m.bank = bank
        for c in calls:
            if c[0] == 'setsync':
                self.e.setmem(0xC0F0, c[2])
            if c[0] in ('play', 'play4') and 'id16' in self.E:
                self.e.setmem(0xC0F1, c[1] >> 8)
        self.e.run([(self.E[c[0]], c[1] & 255) for c in calls], bank)
        m = self.m
        for c in calls:
            n, a = c[0], c[1]
            if n == 'setsync':
                m.setsync(a, c[2])
            elif n == 'pause':
                m.pause()
            elif n == 'resume':
                m.resume()
            elif n == 'setup':
                m.setup()
            elif n == 'init':
                m.init()
            elif n == 'play':
                m.play(a)
            elif n == 'play4':
                m.play4(a)
            elif n == 'update':
                m.update()
            elif n == 'fade':
                m.fade_out(a)
        m.step_no += 1

    def set_branch(self, v):
        a = self.m.G['branchg']
        self.e.setmem(a, v)
        self.m.m[a] = v

    def set_music_on(self, v):
        self.e.setmem(0xDD9F, v)
        self.m.musicon = v


def nsounds(game, bank):
    rom = F.load(game)
    h, _ = F.headers(rom, bank, TABLES[game]['table'])
    return len(h)


def sound_list(game):
    """[(bank to map, id)] for every sound of the game"""
    rom = F.load(game)
    out = []
    if game in F.BANKTABLES:
        seen = set()
        for first, tab, bank in F.BANKTABLES[game]:
            if (tab, bank) in seen:
                continue
            seen.add((tab, bank))
            h, _ = F.headers(rom, bank, tab)
            out += [(bank, first + i) for i in range(len(h))]
        return out
    for bank, tab, _ in F.GAMES[game]['data_banks']:
        h, _ = F.headers(rom, bank, tab)
        out += [(bank, i) for i in range(len(h))]
    return out


def branch_counts(game):
    """(bank, id) -> number of entries of the smallest $A9 $FE table in its stream (1 if none)"""
    if CFG4.get(game, {}).get('base') == 'DWM':
        return {}
    rom = F.load(game)
    out = {}
    for first, tab, bank in F.BANKTABLES[game]:
        h, _ = F.headers(rom, bank, tab)
        ptrs = sorted({p for s, c, p in h})
        for i, (s_, c_, p) in enumerate(h):
            j = ptrs.index(p)
            lim = ptrs[j + 1] if j + 1 < len(ptrs) else 0x8000
            st, tb, end = F.analyze4(rom, bank, p, lim, CFG4.get(game, {}).get('base', game) == 'GMR',
                                      calls=game in F.CALLGAMES)
            ns = [len(v) for k, v in tb.items() if st.get(k - 1) == (0xA9, 0xFE)]
            out[(bank, first + i)] = min(ns) if ns else 1
    return out


def all_sounds(game, steps=1500):
    tot = 0; bad = 0
    bc = branch_counts(game) if game in CFG4 else {}
    for bank, i in sound_list(game):
        for br in range(min(bc.get((bank, i), 1), 16)):
            p = Pair(game, bank)
            if game in CFG4:
                p.set_branch(br)
            p.call([('init', 0)])
            p.call([('play', i), ('update', 0)])
            for k in range(steps):
                p.call([('update', 0)])
            r = compare(p.e.log, p.m.log, f'bank {bank:02X} sound {i} branch {br}')
            tot += len(p.e.log)
            if r:
                print(r); bad += 1
            p.e.stop()
    print(f'{game}: all sounds, {tot} writes, {bad} sounds differ')
    return bad


SYNCGAMES = ('LRK', 'GMR', 'HKB', 'LK2', 'DWM', 'MGS', 'MAR', 'ELI', 'TOP')


def mix(game, nscen, steps, seed=1):
    rnd = random.Random(seed)
    sl = sound_list(game)
    banks = sorted({b for b, i in sl})
    tot = 0; bad = 0
    E = ENTRY[game]
    nbr = 3
    if game in CFG4:
        big = [v for v in branch_counts(game).values() if v > 1]
        nbr = min(big) if big else 3          # game branch values that every game table covers
    for s in range(nscen):
        bank = rnd.choice(banks)
        ids = [i for b, i in sl if b == bank]
        if game in CFG4:
            ids = [i for b, i in sl]
        idset = set(ids)
        p = Pair(game, bank)
        p.call([('init', 0)])
        for k in range(steps):
            calls = []
            r = rnd.random()
            if r < 0.01:
                q = rnd.choice([i for i in ids if i + 3 in idset])
                calls.append(('play4', q))
            elif r < 0.04:
                calls.append(('play', rnd.choice(ids)))
            elif r < 0.042:
                calls.append(('init', 0))
            elif r < 0.045 and 'pause' in E:
                calls.append((rnd.choice(['pause', 'resume']), 0))
            elif r < 0.046 and 'fade' in E:
                calls.append(('fade', rnd.randrange(1, 16)))
            elif r < 0.047 and game in SYNCGAMES:
                calls.append(('setsync', rnd.randrange(64), rnd.randrange(256)))
            if game in CFG4 and rnd.random() < 0.01:
                p.set_branch(rnd.randrange(nbr))
            if game == 'CS4' and rnd.random() < 0.01:
                p.set_music_on(rnd.choice([0, 0x80]))
            calls.append(('update', 0))
            p.call(calls)
        r = compare(p.e.log, p.m.log, f'scenario {s} bank {bank:02X}')
        tot += len(p.e.log)
        if r:
            print(r); bad += 1
        p.e.stop()
    print(f'{game}: {nscen} scenarios x {steps} steps, {tot} writes, {bad} differ')
    return bad


def calls(game):
    """version 4a, 4t: every sound with a call_part of 2 or more passes, 3000 updates"""
    rom = F.load(game)
    tot = bad = 0
    ids = []
    for first, tab, bank in F.BANKTABLES[game]:
        h, _ = F.headers(rom, bank, tab)
        ptrs = sorted({p for s, c, p in h})
        for i, (s_, c_, p_) in enumerate(h):
            j = ptrs.index(p_)
            lim = ptrs[j + 1] if j + 1 < len(ptrs) else 0x8000
            st, tb, end = F.analyze4(rom, bank, p_, lim, calls=True)
            if any(c == 0xAC and x != 1 for c, x in st.values()):
                ids.append(first + i)
                p = Pair(game, bank)
                p.call([('init', 0)])
                p.call([('play', first + i), ('update', 0)])
                for k in range(3000):
                    p.call([('update', 0)])
                tot += len(p.e.log)
                bad += bool(compare(p.e.log, p.m.log, ''))
                p.e.stop()
    print(f'{game}: sounds with repeated calls {ids}, {tot} writes, {bad} sounds differ')
    return bad


def busy(game):
    """MAR, ELI: set wSoundBusy / wInUpdate by hand during a song; compare, and count the writes of the blocked updates"""
    p = Pair(game, F.GAMES[game]['data_banks'][0][0])
    p.call([('init', 0)])
    p.call([('play4', 8), ('update', 0)])
    blocked = 0
    for k in range(600):
        for a in (0xC79A, 0xC79B):
            v = int(k % 7 == (3 if a == 0xC79A else 5))
            p.e.setmem(a, v)
            p.m.m[a] = v
        n = len(p.e.log)
        p.call([('update', 0)])
        if k % 7 in (3, 5):
            blocked += len(p.e.log) - n
    r = compare(p.e.log, p.m.log, 'busy')
    print(r or f'{game}: busy flags, 600 updates, {len(p.e.log)} writes, 0 differ; {blocked} writes in the blocked updates')
    p.e.stop()


def poke(game):
    """version 4a, 4t: hardly any sound makes the driver reload a wave (in MAR and ELI none), so change
    wWaveLoaded and wWaveReload by hand:
    every sound on the wave channel, 600 updates, the variables changed every 40 updates"""
    rom = F.load(game)
    tot = bad = n = 0
    for first, tab, bank in F.BANKTABLES[game]:
        h, _ = F.headers(rom, bank, tab)
        for i, (s_, c_, p_) in enumerate(h):
            if c_ & 3 != 2:
                continue
            p = Pair(game, bank)
            p.call([('init', 0)])
            p.call([('play', first + i), ('update', 0)])
            for k in range(600):
                if k % 40 == 20:
                    for v, x in (('wloaded', 0x3F),) + ((('reload', 0xFF),) if k % 80 == 20 else ()):
                        p.e.setmem(p.m.G[v], x)
                        p.m.m[p.m.G[v]] = x
                p.call([('update', 0)])
            r = compare(p.e.log, p.m.log, f'sound {first + i}')
            tot += len(p.e.log)
            n += 1
            if r:
                bad += 1
                if '-v' in sys.argv:
                    print(r)
            p.e.stop()
    print(f'{game}: forced wave reloads, {n} sounds, {tot} writes, {bad} sounds differ')
    return bad


if __name__ == '__main__':
    g = sys.argv[1]
    if len(sys.argv) > 2 and sys.argv[2] == 'calls':
        calls(g)
        sys.exit()
    if len(sys.argv) > 2 and sys.argv[2] == 'poke':
        poke(g)
        sys.exit()
    if len(sys.argv) > 2 and sys.argv[2] == 'busy':
        busy(g)
    elif len(sys.argv) > 2 and sys.argv[2] == 'mix':
        mix(g, int(sys.argv[3]), int(sys.argv[4]))
    else:
        all_sounds(g, int(sys.argv[2]) if len(sys.argv) > 2 else 1500)
