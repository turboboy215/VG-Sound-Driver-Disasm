"""Per-sound statistics from the model: python songstats.py GAME"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from model_tj import Model
from tjfmt import Game, Parser


class StatModel(Model):
    def __init__(self, *a, **k):
        Model.__init__(self, *a, **k)
        self.jumps = []
        self.tempos = set()
        self.ended = {}

    def command(self, b, c, de):
        if c == 0xD0:
            self.jumps.append((self.step_no, b, de - 1))
        if c == 0xCC:
            self.tempos.add(self.g.b(de))
        if c == 0xD3:
            self.ended.setdefault(b, self.step_no)
        return Model.command(self, b, c, de)


def stats(name, steps=12000):
    g = Game(name)
    p = Parser(g).run()
    rows = []
    for sid in range(1, g.nsounds + 1):
        hp = g.w(g.sounds + 2 * (sid - 1))
        h = p.headers[hp]
        if h.get('broken'):
            rows.append((sid, hp, 'broken', '', '', ''))
            continue
        m = StatModel(name)
        m.step(0)
        m.step(sid)
        t0 = m.step_no
        n = 0
        for k in range(steps):
            m.step()
            n += 1
            if not any(m.R('wFlags', t) for t in range(8)):
                break
        tracks = [t for t, _ in h['tracks']]
        kind = 'music' if h['music'] else 'sfx %02X' % h['b0']
        if 'repeat' in h:
            kind += ' repeat %d' % h['repeat'][1]
        # loop: first track listed; first and second pass of a backward jump
        loop = ''
        if any(m.R('wFlags', t) for t in range(8)):
            t = tracks[0]
            js = [(s, a) for s, b, a in m.jumps if b == t]
            seen = {}
            for s, a in js:
                if a in seen:
                    loop = '%d + %d' % (seen[a] - t0, s - seen[a])
                    break
                seen[a] = s
            if not loop:
                loop = 'loops'
        else:
            loop = 'ends after %d' % n
        rows.append((sid, hp, kind, ''.join(map(str, tracks)), loop,
                     ','.join(str(x) for x in sorted(m.tempos | ({255} if h['music'] else set())))))
    return rows


if __name__ == '__main__':
    for r in stats(sys.argv[1]):
        print('%3d  $%04X  %-18s %-8s %-16s %s' % r)
