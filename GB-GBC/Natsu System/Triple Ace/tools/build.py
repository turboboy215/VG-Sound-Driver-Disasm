"""Assembles, links and compares a disassembly with the original ROM.
usage: python tools/build.py GAME [GAME ...] | all"""
import os
import subprocess
import sys
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, ROOT, rom_path

RGB = os.path.join(ROOT, 'rgbds')
BUILD = os.path.join(ROOT, 'build')


def build(g):
    os.makedirs(BUILD, exist_ok=True)
    obj = os.path.join(BUILD, g + '.o')
    out = os.path.join(BUILD, g + '.gb')
    r = subprocess.run(['rgbasm', '-Wall', '-I', RGB, '-o', obj, os.path.join(RGB, g + '_sound.asm')],
                       capture_output=True, text=True)
    if r.returncode or r.stderr.strip():
        print(r.stderr)
        if r.returncode:
            return False
    r = subprocess.run(['rgblink', '-o', out, obj], capture_output=True, text=True)
    if r.returncode or r.stderr.strip():
        print(r.stderr)
        if r.returncode:
            return False
    orig = open(rom_path(g), 'rb').read()
    new = open(out, 'rb').read()
    total = 0
    bad = 0
    for line in open(os.path.join(RGB, g + '.ranges')):
        bank, lo, hi = [int(x, 16) for x in line.split()]
        base = 0 if bank == 0 else bank * 0x4000 - 0x4000
        for a in range(lo, hi):
            o = base + a
            total += 1
            if o >= len(new) or new[o] != orig[o]:
                if bad < 10:
                    print('  %s: differs at %02X:%04X: %02X / %02X' % (g, bank, a, orig[o], new[o] if o < len(new) else -1))
                bad += 1
    print('%s: %d bytes compared, %d differ%s' % (g, total, bad, ' -> byte-identical' if bad == 0 else ''))
    return bad == 0


if __name__ == '__main__':
    gl = list(GAMES) if sys.argv[1] == 'all' else sys.argv[1:]
    ok = all([build(g) for g in gl])
    sys.exit(0 if ok else 1)
