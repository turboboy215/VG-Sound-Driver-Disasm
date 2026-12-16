"""Deliberately wrong models must differ from the right one (2,000 updates per sound)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from model_tj import Model
from tjfmt import Game


class NoMute(Model):
    def write_reg(self, b, c, v):
        self.write(0xFF00 + c, v)


class StartTimer1(Model):
    def start_sound(self, de):
        v = self.v; self.v = 1 if v == 2 else v
        Model.start_sound(self, de)
        self.v = v


class NoMusicPan(Model):
    def music_pan(self):
        pass


class NoGateMin(Model):
    def gate_len(self, b, c):
        self.W('wGateLen', b, (self.R('wGateRatio', b) * c) >> 8)


class DigAllTracks(Model):
    def __init__(self, *a, **k):
        Model.__init__(self, *a, **k)
        self.name_real = self.name
        self.name = 'xDIG'


class TableDelta(Model):
    """exact period difference instead of the version's own interpolation"""
    def get_period(self, a, c):
        i = a & 0x3F
        p = self.periods[i]
        if c == 0:
            return p & 0xFF, p >> 8
        d = self.periods[i + 1] - p
        p = p + ((c * d) >> 8)
        return p & 0xFF, (p >> 8) & 0xFF


def count(name, cls, steps=2000, dig=1, over_music=False):
    g = Game(name)
    nd = 0
    music = [i + 1 for i, p in enumerate(g.sound_ptrs()) if g.b(p) & 0x80 and g.b(g.w(p + 2)) != 0xD3]
    for sid in range(1, g.nsounds + 1):
        if name == 'DD1' and sid in (16, 18):
            continue
        ms = [Model(name, dig), cls(name, dig)]
        for m in ms:
            m.step(0)
            if over_music:
                m.step(music[sid % len(music)])
                for k in range(200):
                    m.step()
            m.step(sid)
            for k in range(steps):
                m.step()
        a, b = ms[0].log, ms[1].log
        sa = {}; sb = {}
        for s, r, v in a: sa.setdefault(s, []).append((r, v))
        for s, r, v in b: sb.setdefault(s, []).append((r, v))
        nd += sum(1 for s in set(sa) | set(sb) if sa.get(s) != sb.get(s))
    return nd


if __name__ == '__main__':
    print('%-50s %s' % ('WriteReg does not mute music under sound effects', '  '.join(
        '%s %d' % (g, count(g, NoMute, 400, over_music=True)) for g in ['DD1', 'DIG', 'DD2', 'UB'])))
    tests = [
             ('gate length without the minimum of 1', NoGateMin, ['DD1', 'DIG', 'DD2', 'UB'], 1),
             ('exact period difference for fine pitch', TableDelta, ['DD1', 'DIG', 'DD2', 'UB'], 1),
             ('DD2 tracks 0 and 2 start with timer 1', StartTimer1, ['DD2'], 1),
             ('UB without the music pan writes', NoMusicPan, ['UB'], 1),
             ('Dig Dug ticks all 4 music tracks while $C1F4 = 0', DigAllTracks, ['DIG'], 0)]
    for txt, cls, games, dig in tests:
        print('%-50s %s' % (txt, '  '.join('%s %d' % (g, count(g, cls, dig=dig)) for g in games)))
