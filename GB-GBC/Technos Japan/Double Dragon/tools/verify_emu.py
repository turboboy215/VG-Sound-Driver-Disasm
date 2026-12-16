"""Compare the Python model with the original driver running in PyBoy.

python verify_emu.py GAME [steps]          every sound id, from SoundInit
python verify_emu.py GAME mix [n] [steps]  random scenarios (music + sound effects + commands)
"""
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from emu_log import Emu
from model_tj import Model
from tjfmt import Game


def compare(e, m, label, out):
    a, b = e.log, m.log
    n = min(len(a), len(b))
    for k in range(n):
        if a[k] != b[k]:
            out.write('%s: first difference at write %d: emu %s model %s\n' % (
                label, k, fmt(a[k]), fmt(b[k])))
            ctx = a[max(0, k - 4):k + 4]
            out.write('   emu  : %s\n' % ' '.join(fmt(x) for x in ctx))
            out.write('   model: %s\n' % ' '.join(fmt(x) for x in b[max(0, k - 4):k + 4]))
            return False
    if len(a) != len(b):
        out.write('%s: lengths differ: emu %d model %d\n' % (label, len(a), len(b)))
        return False
    return True


def fmt(x):
    return '%d:%02X=%02X' % (x[0], x[1] & 0xFF, x[2])


def run_all(name, steps, out, dig_moving=1):
    g = Game(name)
    tot = 0
    bad = 0
    for sid in range(1, g.nsounds + 1):
        if name == 'DD1' and sid in (16, 18):
            continue        # broken header: starts garbage tracks (see documentation)
        e = Emu(name)
        m = Model(name, dig_moving)
        if name == 'DIG':
            e.poke(0xC1F4, dig_moving)
        for x in (e, m):
            x.step(0)
            x.step(sid)
            for k in range(steps):
                x.step()
        ok = compare(e, m, '%s sound %d' % (name, sid), out)
        tot += len(e.log)
        bad += not ok
        e.close()
    out.write('%s: %d sounds, %d steps each, %d writes, %d sounds differ\n' % (
        name, g.nsounds, steps, tot, bad))
    return bad


def run_mix(name, n, steps, out, seed=1):
    g = Game(name)
    rnd = random.Random(seed)
    tot = bad = 0
    # which ids are music
    from tjfmt import Parser
    music = [i + 1 for i, p in enumerate(g.sound_ptrs()) if g.b(p) & 0x80]
    sfx = [i + 1 for i, p in enumerate(g.sound_ptrs()) if not g.b(p) & 0x80
           and not (name == 'DD1' and i + 1 in (16, 18))]
    for sc in range(n):
        e = Emu(name)
        m = Model(name, 1)
        dig = 1
        events = {0: (0, 0), 1: (rnd.choice(music), 0)}
        for k in range(rnd.randint(20, 80)):
            t = rnd.randint(2, steps - 1)
            r = rnd.random()
            if r < 0.80:
                events[t] = (rnd.choice(sfx), 0)
            elif r < 0.88:
                events[t] = (rnd.choice(music), 0)
            elif r < 0.91:
                events[t] = (0xF0, rnd.randint(1, 12))
            elif r < 0.94:
                events[t] = (0xFE, 0)
            elif r < 0.97:
                events[t] = (0xFF, 0)
            else:
                events[t] = (0xFD, 0)
        for t in range(steps):
            if name == 'DIG' and t % 97 == 0:
                dig = rnd.randint(0, 1)
                e.poke(0xC1F4, dig)
                m.dig_moving = dig
            ev = events.get(t)
            for x in (e, m):
                if ev:
                    x.step(ev[0], ev[1])
                else:
                    x.step()
        ok = compare(e, m, '%s scenario %d' % (name, sc), out)
        tot += len(e.log)
        bad += not ok
        e.close()
    out.write('%s: %d scenarios of %d steps, %d writes, %d scenarios differ\n' % (name, n, steps, tot, bad))
    return bad


if __name__ == '__main__':
    name = sys.argv[1]
    if len(sys.argv) > 2 and sys.argv[2] == 'mix':
        n = int(sys.argv[3]) if len(sys.argv) > 3 else 20
        st = int(sys.argv[4]) if len(sys.argv) > 4 else 3000
        run_mix(name, n, st, sys.stdout)
    else:
        st = int(sys.argv[2]) if len(sys.argv) > 2 else 3000
        run_all(name, st, sys.stdout)
        if name == 'DIG':
            run_all(name, st, sys.stdout, dig_moving=0)
