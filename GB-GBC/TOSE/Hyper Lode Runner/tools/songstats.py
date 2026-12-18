"""Per-sound statistics with the model: python tools/songstats.py GAME

Sounds are grouped as runs of consecutive ids on increasing slots (as started
with SoundPlay4/3/2). 'loops' = first update whose slot state repeats an
earlier one exactly, and the period; 'ends' = update at which every slot of
the sound has stopped.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F
from model_tose import Model, TABLES, VERSION


class M(Model):
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.jumps = []

    def events(self):
        w = self.w
        ptr = w[2] | (w[3] << 8)
        st = self.stepno()
        c = self.rb((ptr + st * 2) & 0xFFFF)
        if c == 0xB0:
            self.jumps.append((self.step_no, self.slotidx))
        return super().events()


def groups(hdrs, ss):
    """split the table into sounds: music = consecutive ids on increasing slots >= 2"""
    out = []
    i = 0
    n = len(hdrs)
    while i < n:
        s = hdrs[i][0] // ss if hdrs[i][0] % ss == 0 else -1
        j = i + 1
        if s >= 2:
            last = s
            while j < n and hdrs[j][0] % ss == 0 and hdrs[j][0] // ss == last + 1 and j - i < 4:
                last += 1
                j += 1
        out.append((i, j - i))
        i = j
    return out


def run(game, bank, start, count, maxf=12000):
    m = M(game)
    m.bank = bank
    m.init()
    m.step_no = 0
    m.jumps = []
    a = start
    slots = []
    ss = m.ss
    for k in range(count):
        so = F.rd(m.rom, bank, TABLES[game]['table'] + a * 4)
        slots.append(so // ss)
        a = m.play(a)
    loop = None
    end = None
    seen = {}
    for f in range(maxf):
        m.update()
        m.step_no += 1
        stopped = all((m.slots[s * ss] == 0xFF) for s in slots)
        if stopped:
            end = f + 1
            break
        key = b''.join(bytes(m.slots[s * ss:(s + 1) * ss]) for s in slots)
        if key in seen:
            loop = (seen[key], f - seen[key])
            break
        seen[key] = f
    return slots, loop, end


# Hyper Lode Runner starts its music on slots 0-3 (game calls SoundPlay4/3/2 with these ids)
HLR_GROUPS = {22: 3, 29: 4, 33: 3, 36: 3, 39: 4, 6: 2, 12: 2, 19: 2}


def hlr_groups(n):
    out = []
    i = 0
    while i < n:
        c = HLR_GROUPS.get(i, 1)
        out.append((i, c))
        i += c
    return out


def main(game):
    rom = F.load(game)
    v = VERSION[game]
    ss = 21 if v == 1 else 25
    lines = []
    for bank, tab, _ in F.GAMES[game]['data_banks']:
        hdrs, _ = F.headers(rom, bank, tab)
        for i, cnt in (hlr_groups(len(hdrs)) if game == 'HLR' else groups(hdrs, ss)):
            slots, loop, end = run(game, bank, i, cnt)
            chans = [hdrs[i + k][1] & 3 for k in range(cnt)]
            kind = 'group' if cnt > 1 else 'single'
            if loop:
                res = f'loops: from update {loop[0]}, every {loop[1]} updates'
            elif end:
                res = f'ends after {end} updates'
            else:
                res = 'no repeat within 12000 updates'
            lines.append(f'{game} bank {bank:02X} id {i:3d}' + (f'-{i + cnt - 1:<3d}' if cnt > 1 else '    ') +
                         f' {kind:5s} slots {slots} channels {chans}: {res}')
    print('\n'.join(lines))


if __name__ == '__main__':
    for g in sys.argv[1:]:
        main(g)
