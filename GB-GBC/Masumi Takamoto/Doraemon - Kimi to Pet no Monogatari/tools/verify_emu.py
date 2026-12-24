"""Compare the Python model with the original driver in PyBoy: every sound register write, and the
driver's RAM ($DE00-$DF0D) after every call.
  python tools/verify_emu.py            all tests
Writes logs/verify_all.log."""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from emu import Emu
from model_tk import Model, Bad
import tkfmt

ROOT = tkfmt.ROOT
RAM0, RAMN = 0xDE00, 0x10E


class Pair:
    def __init__(self, rompath, model_cls=Model):
        self.e = Emu(rompath)
        self.m = model_cls(self.e.rom)
        self.writes = 0
        self.diff = None
        self.steps = 0

    def reset(self):
        e, m = self.e, self.m
        # clear driver RAM on both sides so earlier runs do not leak into this one
        for a in range(RAM0, RAM0 + RAMN): e.mem[a] = 0
        if not getattr(self, 'synced', False):
            # the model sees the same WRAM as the emulator (only matters for reads outside the driver's RAM)
            m.mem[0xC000:0xE000] = bytes(e.mem[a] for a in range(0xC000, 0xE000))
            self.synced = True
        m.mem[RAM0:RAM0 + RAMN] = bytes(RAMN)
        e.log.clear(); m.log.clear()
        self.do('init')

    def do(self, what, a=0):
        e, m = self.e, self.m
        n0, m0 = len(e.log), len(m.log)
        tgt = {'init': 0x3011, 'update': 0x3043, 'play': 0x3C53, 'sfx': 0x3BE5, 'stop': 0x3D5B,
               'sfxstop': 0x3D6C}[what]
        e.call(tgt, a)
        try:
            {'init': m.sound_init, 'update': m.update, 'stop': m.music_stop, 'sfxstop': m.sfx_stop,
             'play': lambda: m.music_play(a), 'sfx': lambda: m.sfx_play(a)}[what]()
        except Bad as x:
            self.diff = self.diff or ('model: bad command %r at step %d' % (x, self.steps))
        self.steps += 1
        ea, mb = e.log[n0:], m.log[m0:]
        self.writes += len(ea)
        if self.diff is None:
            if ea != mb:
                self.diff = 'step %d (%s %d): emu %s / model %s' % (
                    self.steps, what, a, [(hex(r), hex(v)) for r, v in ea][:10], [(hex(r), hex(v)) for r, v in mb][:10])
            else:
                re = e.ram(RAM0, RAMN); rm = bytes(m.mem[RAM0:RAM0 + RAMN])
                if re != rm:
                    bad = [hex(RAM0 + i) for i in range(RAMN) if re[i] != rm[i]]
                    self.diff = 'step %d (%s %d): RAM differs at %s' % (self.steps, what, a, bad[:12])


def run_all(out=print, rompath=None, nsongs=None, upd=3000, mixes=40):
    rompath = rompath or os.path.join(ROOT, 'roms', 'DKP.gbc')
    if not os.path.exists(rompath): rompath = os.path.join(ROOT, tkfmt.ROMNAME)
    p = Pair(rompath)
    total = runs = bad = 0
    def finish(name):
        nonlocal total, runs, bad
        runs += 1; total += p.writes
        if p.diff: bad += 1; out('DIFF %s: %s' % (name, p.diff))
        p.writes = 0; p.diff = None; p.steps = 0
    nsongs = nsongs or tkfmt.NUM_SONGS
    for s in range(nsongs):
        p.reset(); p.do('play', s)
        for _ in range(upd): p.do('update')
        finish('song %d' % s)
    for x in range(tkfmt.NUM_SFX):
        p.reset(); p.do('play', x % nsongs)
        for _ in range(30): p.do('update')
        p.do('sfx', x)
        for _ in range(400): p.do('update')
        finish('sfx %d' % x)
    rnd = random.Random(1234)
    for k in range(mixes):
        p.reset()
        for _ in range(6000):
            r = rnd.random()
            if r < 0.004: p.do('play', rnd.randrange(nsongs))
            elif r < 0.02: p.do('sfx', rnd.randrange(tkfmt.NUM_SFX))
            elif r < 0.0215: p.do('stop')
            elif r < 0.023: p.do('sfxstop')
            elif r < 0.0235: p.do('init')
            else: p.do('update')
        finish('mix %d' % k)
    out('%d runs, %d writes, %d runs differ' % (runs, total, bad))
    p.e.close()
    return bad


if __name__ == '__main__':
    os.makedirs(os.path.join(ROOT, 'logs'), exist_ok=True)
    lines = []
    def out(s):
        print(s); lines.append(s)
    run_all(out)
    open(os.path.join(ROOT, 'logs', 'verify_all.log'), 'w').write('\n'.join(lines) + '\n')
