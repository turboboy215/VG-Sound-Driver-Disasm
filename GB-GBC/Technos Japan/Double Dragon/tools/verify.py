"""Byte-compare a rebuilt driver with the original ROM bank range: python verify.py GAME"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tjfmt import Game
g = Game(sys.argv[1])
reb = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'rgbds', sys.argv[1] + '.gb'), 'rb').read()
n = 0
first = None
for a in range(0x4000, g.end):
    x = g.b(a)
    y = reb[g.base + a] if g.base + a < len(reb) else None
    if x != y:
        n += 1
        if first is None:
            first = a
print('%s: $4000-$%04X (%d bytes): %s' % (g.name, g.end - 1, g.end - 0x4000,
      'byte-identical' if n == 0 else '%d differ, first at $%04X' % (n, first)))
sys.exit(1 if n else 0)
