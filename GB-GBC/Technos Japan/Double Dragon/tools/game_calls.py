"""Run a game from power-on in PyBoy and count driver calls per frame."""
import os, sys, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import logging, warnings
logging.disable(logging.WARNING); warnings.filterwarnings('ignore')
from pyboy import PyBoy
from tjfmt import Game
name = sys.argv[1]; frames = int(sys.argv[2]) if len(sys.argv) > 2 else 3000
g = Game(name)
from tjfmt import ROMDIR
pb = PyBoy(os.path.join(ROMDIR, g.rom), window='null', sound_emulated=False)
pb.set_emulation_speed(0)
cnt = collections.Counter(); plays = []
cur = [0]
pb.hook_register(g.bank, g.update, lambda c: cnt.__setitem__(cur[0], cnt[cur[0]] + 1), None)
pb.hook_register(g.bank, g.play, lambda c: plays.append((cur[0], pb.register_file.A)), None)
for f in range(frames):
    cur[0] = f
    if f % 600 == 300:
        pb.button('start')
    pb.tick(1, False)
per = collections.Counter(cnt[f] for f in range(60, frames))
print(name, 'updates per frame (frames 60+):', dict(per))
print('  plays:', plays[:40])
pb.stop(save=False)
