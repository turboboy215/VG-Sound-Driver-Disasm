"""Differential check: the driver code from each ROM (or from the assembled
Rhino source) runs in the SM83 interpreter (cpu.py) and the Python model
(model.py) runs on the same data; every sound-register write of every frame
is compared. $FF26 (NR52) writes are left out.

    python tools\\builds.py          (first)
    python tools\\verify.py [frames] [drac|mk|rhino|rhinosrc ...]
"""
import os, sys, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import *
from cpu import CPU
from model import Data, Channel

TABS = ['FRQTABLE', 'STEPTAB', 'AMPTAB', 'VIBTAB', 'PULTAB', 'ARPTAB', 'AUDIOTAB', 'AUDIOSPDA', 'SOUNDFIX', 'SEX']
RHINO_TABS = dict(STEPTAB=0x779B, AMPTAB=0x785B, VIBTAB=0x788F, PULTAB=0x7897, ARPTAB=0x78A7, AUDIOTAB=0x791B,
                  FRQTABLE=0x797E, FRQNOISE=0x7A3E, AUDIOSPDA=0x596F, SOUNDFIX=0x601A, SEX=0x778A)
RHINO_ENTRY = dict(MAININIT=0x4000, AUDIOIN1=0x40CA, AUDIOIN2=0x410B, AUDIOIN3=0x414C, AUDIOIN4=0x418D,
                   AUDIOPL1=0x5177, AUDIOPL2=0x5185, AUDIOPL3=0x5193, AUDIOPL4=0x52DC)


def run_rom(cpu, E, starts, frames, cconv=False):
    cpu.log = []; cpu.sp = 0xDFF0
    cpu.call(E['MAININIT']); cpu.log = []
    for ch, n in starts:
        if cconv:                      # C port: one byte argument on the stack
            cpu.sp -= 1; cpu.wr(cpu.sp, n); cpu.call(E['AUDIOIN%d' % ch]); cpu.sp += 1
        else:
            cpu.a = n; cpu.call(E['AUDIOIN%d' % ch])
    cpu.log = []; out = []
    for f in range(frames):
        for ch in (1, 2, 3, 4):
            cpu.call(E['AUDIOPL%d' % ch])
        out.append([w for w in cpu.log if w[0] != 0xFF26]); cpu.log = []
    return out


def run_model(D, variant, starts, frames):
    chans = {c: Channel(D, c, variant) for c in (1, 2, 3, 4)}
    for ch, n in starts:
        chans[ch].init(n)
    return [sum((chans[c].play() for c in (1, 2, 3, 4)), []) for f in range(frames)]


def first_diff(a, b):
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            return i
    return None


def setup(game):
    if game == 'drac':
        out, sym, _ = pickle.load(open(REBUILD / 'drac_build.pkl', 'rb'))
        rom = DRAC_ROM.read_bytes(); bank = 2; mbc = 'mbc1'
        E = {k: sym[k] for k in ['MAININIT'] + ['AUDIOIN%d' % c for c in (1, 2, 3, 4)] + ['AUDIOPL%d' % c for c in (1, 2, 3, 4)]}
        T = {k: sym[k] for k in TABS}; variant = 'drac'; cconv = False
        tabs = [sym['SFXTAB%d' % c] for c in range(4)]; ntab = sym['SFXTAB1'] - sym['SFXTAB0']
        naud = (sym['AUDIOSPDA'] - sym['AUDIOTAB']) // 2
    elif game == 'mk':
        out, sym, _ = pickle.load(open(REBUILD / 'mk_build.pkl', 'rb'))
        rom = MK_ROM.read_bytes(); bank = 2; mbc = 'mbc1'
        E = {'MAININIT': sym['INIT_MUSIC']}
        for c in (1, 2, 3, 4):
            E['AUDIOIN%d' % c] = sym['AUDIOIN%d' % c]; E['AUDIOPL%d' % c] = sym['AUDIOPL%d' % c]
        T = {k: sym[k] for k in TABS}; variant = 'mk'; cconv = False
        tabs = [sym['SFXTAB%d' % c] for c in range(4)]; ntab = sym['SFXTAB1'] - sym['SFXTAB0']
        naud = (sym['AUDIOSPDA'] - sym['AUDIOTAB']) // 2
    elif game == 'rhino':
        rom = RHINO_ROM.read_bytes(); bank = 23; mbc = 'mbc5'
        E = RHINO_ENTRY; T = RHINO_TABS; variant = 'rhinoC'; cconv = True
        tabs = None; ntab = 0; naud = (0x7969 - 0x791B) // 2
    else:  # rhinosrc: the assembled source driver as a 32 KB image
        out, sym, _ = pickle.load(open(REBUILD / 'rhino_build.pkl', 'rb'))
        img = bytearray(0x8000)
        for a, v in out.items():
            if 0x4000 <= a < 0x8000:
                img[a] = v
        rom = bytes(img); bank = 1; mbc = 'mbc1'
        E = {k: sym[k] for k in ['MAININIT'] + ['AUDIOIN%d' % c for c in (1, 2, 3, 4)] + ['AUDIOPL%d' % c for c in (1, 2, 3, 4)]}
        T = {k: sym[k] for k in TABS + ['FRQNOISE']}; variant = 'rhino'; cconv = False
        tabs = None; ntab = 0; naud = (sym['AUDIOSPDA'] - sym['AUDIOTAB']) // 2
    D = Data(rom[bank * 0x4000:(bank + 1) * 0x4000], T, rom[:0x4000])
    cpu = CPU(rom, mbc); cpu.bank = bank
    return cpu, E, D, variant, cconv, rom, bank, tabs, ntab, naud


def check(game, frames, log):
    cpu, E, D, variant, cconv, rom, bank, tabs, ntab, naud = setup(game)
    tests = []
    if tabs:   # the test player's SFXTAB rows: four channels started together
        b = rom[bank * 0x4000:(bank + 1) * 0x4000]
        for n in range(ntab):
            tests.append(('table row %d' % n, [(c + 1, b[tabs[c] - 0x4000 + n]) for c in range(4)]))
    if game == 'rhino':  # the songs as the game starts them
        for sg in [(1, 0, 2, 3), (4, 0, 5, 6), (7, 0, 8, 9), (0xA, 0, 0xB, 0xC), (0xD, 0, 0xE, 0xF),
                   (0x10, 0, 0x11, 0x12), (0x13, 0x14, 0x15, 0x16), (0x17, 0x18, 0x19, 0x1A)]:
            tests.append(('song %s' % ','.join('%X' % x for x in sg), [(c + 1, n) for c, n in enumerate(sg) if n]))
    for n in range(naud):      # every audio number on every channel
        for c in (1, 2, 3, 4):
            tests.append(('audio %02X ch%d' % (n, c), [(c, n)]))
    bad = 0; writes = 0
    for name, st in tests:
        cpu.wram[:] = bytes(0x2000); cpu.hram[:] = bytes(0x80)
        r = run_rom(cpu, E, st, frames, cconv)
        m = run_model(D, variant, st, frames)
        writes += sum(len(x) for x in r)
        i = first_diff(r, m)
        if i is not None:
            bad += 1
            log.write('MISMATCH %s %s frame %d\n rom %s\n mdl %s\n' % (game, name, i, r[i], m[i]))
    line = '%-9s %4d tests x %d frames, %d register writes, %d mismatches\n' % (game, len(tests), frames, writes, bad)
    log.write(line); print(line, end='')
    return bad == 0


if __name__ == '__main__':
    frames = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1].isdigit() else 3000
    games = [g for g in sys.argv[1:] if not g.isdigit()] or ['drac', 'mk', 'rhino', 'rhinosrc']
    with open(REBUILD / 'verify.log', 'w') as log:
        for g in games:
            check(g, frames, log)
