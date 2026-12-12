"""Statistics per sound, from the model.

python songstats.py KEY

For each track: "ends N" = the end_track is read N frames after the start;
"loop A+B" = the main loop (a snd_jump back, read outside any snd_call)
is first reached after A frames and then every B frames.
Also: speeds and envelopes used.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nmkfmt import GAMES, Rom, rompath, sound_headers
from model_nmk import Model


class Probe(Model):
    def on_event(self, i, p, a):
        if i not in self.watch:
            return
        t = self.tracks[i]
        base = self.wd(self.g['stack'] + 2 * i)
        if a == 0xF9 and t.sp == base and self.wd(p + 1) <= p:
            self.jumps.setdefault((i, p), []).append(self.n)
        elif a == 0xFF:
            self.ended.setdefault(i, self.n)
        elif 0xF5 <= a <= 0xF8:
            self.speeds.add(a - 0xF5)


def stats(key, sid, tr):
    m = Probe(key)
    m.watch = {t for t, p in tr}
    m.jumps, m.ended, m.speeds = {}, {}, set()
    m.run(40000, {0: sid})
    parts = []
    for t, p in tr:
        js = [v for (i, pp), v in m.jumps.items() if i == t and len(v) >= 2]
        if t in m.ended:
            parts.append(f'T{t} ends {m.ended[t]}')
        elif js:
            v = min(js, key=lambda v: v[0])
            parts.append(f'T{t} loop {v[0]}+{v[1] - v[0]}')
        else:
            parts.append(f'T{t} ?')
    return parts, sorted(m.speeds)


def main():
    key = sys.argv[1]
    g = GAMES[key]
    r = Rom(rompath(key))
    for sid, h, tr, end in sound_headers(r, g):
        kind = 'empty' if not tr else 'music' if any(t >= 4 for t, p in tr) else 'sfx'
        parts, sp = stats(key, sid, tr)
        print(f'{sid:2d} ${h:04X} {kind:5s} speeds {sp} | ' + ', '.join(parts))


if __name__ == '__main__':
    main()
