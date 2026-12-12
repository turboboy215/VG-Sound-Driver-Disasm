"""Check that deliberately wrong models are caught by the emulator comparison.

python sanity_check.py KEY [updates]
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nmkfmt import GAMES
from emu_log import Emu
import model_nmk
from verify_emu import compare


class WrongDetune(model_nmk.Model):
    """uses the other version's detune formula"""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.ver = 2 if self.ver == 1 else 1


class WrongVolume(model_nmk.Model):
    """takes max(envelope, track volume) instead of min"""
    def out(self, i):
        t = self.tracks[i]
        save = t.vol
        if (i & 3) != 2:
            e = self.slots[model_nmk.VOL_SLOT[i]].value & 0xF0
            t.vol = max(e, t.vol)
            self.slots[model_nmk.VOL_SLOT[i]].value |= 0
        super().out(i)
        t.vol = save


class NoSharedSlot(model_nmk.Model):
    """gives tracks 2 and 6 volume slots of their own"""
    def stop_slots(self, i):
        if i in (2, 6):
            self.slots[model_nmk.PIT_SLOT[i]].flags = 0
            self.vib[i].flags = 0
            return
        super().stop_slots(i)


def main():
    key = sys.argv[1]
    ups = int(sys.argv[2]) if len(sys.argv) > 2 else 2000
    g = GAMES[key]
    e = Emu(key)
    logs = [e.run(ups, {0: s}) for s in range(g['nsnd'])]
    e.stop()
    for cls in (model_nmk.Model, WrongDetune, WrongVolume, NoSharedSlot):
        bad = 0
        for s in range(g['nsnd']):
            bad += compare(logs[s], cls(key).run(ups, {0: s}))[1]
        print(f'{key} {cls.__name__:13s}: {bad} differing updates ({cls.__doc__ or "the documented model"})'.strip())


if __name__ == '__main__':
    main()
