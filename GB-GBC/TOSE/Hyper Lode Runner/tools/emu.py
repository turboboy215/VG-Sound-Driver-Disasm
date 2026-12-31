"""Run the original TOSE driver in PyBoy and log every sound register write.

A small harness in WRAM ($C000) replaces the game: with interrupts off it waits
for a flag, maps the data bank and calls a list of (routine, a) entries, then
waits again. Python fills the list once per step and runs one frame.
"""
import sys, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import warnings
warnings.filterwarnings('ignore')
from pyboy import PyBoy
import tosefmt as F
from sm83 import dis
from trace import trace
from gen_tose import DRV, DRVBANK

HARNESS = bytes([
    0xF3, 0x31, 0xF0, 0xCF,                    # di; ld sp,$CFF0
    0xFA, 0x00, 0xC1, 0xA7, 0x28, 0xFA,        # .wait: ld a,[$C100]; and a; jr z,.wait
    0xFA, 0x02, 0xC1, 0xEA, 0x00, 0x21,        # ld a,[$C102]; ld [$2100],a
    0x21, 0x10, 0xC1,                          # ld hl,$C110
    0x2A, 0x5F, 0x2A, 0x57, 0xB3, 0x28, 0x0C,  # .next: lo, hi, or e, jr z,.done
    0x2A, 0xE5, 0x62, 0x6B, 0xCD, 0x25, 0xC0,  # ld a,[hl+]; push hl; ld hl,de; call .jphl
    0xE1, 0x18, 0xEF, 0x00, 0xE9,              # pop hl; jr .next; nop; .jphl: jp hl
    0xAF, 0xEA, 0x00, 0xC1, 0x18, 0xD8,        # .done: xor a; ld [$C100],a; jr .wait
])

ENTRY = {
    'HLR': dict(setup=0x3DCF, init=0x3E17, play=0x3E4B, play4=0x3E42, update=0x3E78),
    'YC': dict(init=0x2E15, play=0x2E41, play4=0x2E38, update=0x2E96),
    'CS4': dict(init=0x0F0D, play=0x0F3B, play4=0x0F32, update=0x0F9D),
    'KBB': dict(init=0x3507, play=0x3533, play4=0x352A, update=0x3592),
    'LRK': dict(init=0x4014, play=0xC080, play4=0xC086, update=0x4117, pause=0x4046, resume=0x4041,
                setsync=0xC08C, _sync=0x4050),
    'BRM': dict(init=0x3561, play=0x3611, play4=0x3608, update=0x3695, pause=0x35A2, resume=0x3597,
                setsync=0xC08C, _sync=0x35AC),
    'STK': dict(init=0x278E, play=0x2843, play4=0x283A, update=0x28C2, pause=0x27D6, resume=0x27CC,
                setsync=0xC08C, _sync=0x27DF),
    'GMR': dict(init=0x222B, play=0x22D2, play4=0x22C9, update=0x2365, pause=0x2263, resume=0x2258,
                setsync=0xC08C, _sync=0x226D),
    'HKB': dict(init=0x0A32, play=0x0AE2, play4=0x0AD9, update=0x0B66, pause=0x0A73, resume=0x0A68,
                setsync=0xC08C, _sync=0x0A7D),
    'LK2': dict(init=0x2D19, play=0x2DC9, play4=0x2DC0, update=0x2E4D, pause=0x2D5A, resume=0x2D4F,
                setsync=0xC08C, _sync=0x2D64),
    'MGS': dict(init=0x1CC9, play=0xC080, play4=0xC094, update=0x1E3B, pause=0x1D0A, resume=0x1CFF,
                setsync=0xC08C, _sync=0x1D14, id16=0xDD08, _play=0x1D79, _play4=0x1D70),
    'GBH': dict(init=0x2D54, play=0xC080, play4=0xC094, update=0x2FEA, pause=0x2DD8, resume=0x2DCC,
                fade=0x2E64, id16=0xC632, _play=0x2E7D, _play4=0x2E74),
    'DWM': dict(init=0x3331, play=0xC080, play4=0xC086, update=0x3473, pause=0x3363, resume=0x335E,
                setsync=0xC08C, _sync=0x336D, idram=0xDE24, _play=0x33D2, _play4=0x33C9),
    'MAR': dict(init=0x1F27, play=0x1FF9, play4=0x1FF0, update=0x2099, pause=0x1F6E, resume=0x1F63,
                setsync=0xC08C, _sync=0x1F78),
    'ELI': dict(init=0x1F27, play=0x1FF9, play4=0x1FF0, update=0x2099, pause=0x1F6E, resume=0x1F63,
                setsync=0xC08C, _sync=0x1F78),
    'TOP': dict(init=0x1652, play=0x1716, play4=0x170D, update=0x17AA, pause=0x1693, resume=0x1688,
                setsync=0xC08C, _sync=0x169D),
}


RAMCLEAR = {
    'BRM': [(0xDC00, 0xDD00), (0xFFD8, 0xFFFF)],
    'STK': [(0xC200, 0xC300), (0xFFD8, 0xFFFF)],
    'GMR': [(0xD500, 0xD600), (0xFFC7, 0xFFFF)],
    'HKB': [(0xDC00, 0xDD00), (0xFFD8, 0xFFFF)],
    'DWM': [(0xDD80, 0xDE80), (0xFFE4, 0xFFFF)],
    'GBH': [(0xC600, 0xC800), (0xFFD8, 0xFFFF)],
    'MGS': [(0xDC00, 0xDD10), (0xFFD8, 0xFFFF)],
    'LK2': [(0xDD00, 0xDE00), (0xFFD8, 0xFFFF)],
    'MAR': [(0xC680, 0xC7A0), (0xFFD8, 0xFFFF)],
    'ELI': [(0xC680, 0xC7A0), (0xFFD8, 0xFFFF)],
    'TOP': [(0xDE80, 0xDFA0), (0xFFD8, 0xFFFF)],
}


class Emu:
    def __init__(self, game, bank=None, folder='.'):
        self.g = game
        cfg = F.GAMES[game]
        self.rom = F.load(game, folder)
        self.pb = PyBoy(os.path.join(folder, cfg['rom']), window='null', sound_emulated=True)
        pb = self.pb
        pb.tick(1, False)
        pb.memory[0xFF50] = 1            # unmap the boot ROM
        for i, b in enumerate(HARNESS):
            pb.memory[0xC000 + i] = b
        pb.memory[0xC100] = 0
        E = ENTRY[game]
        shim = []
        if game == 'LRK':      # SoundPlay takes the id from $DD9E
            shim += [0xEA, 0x9E, 0xDD, 0xC3, 0xB5, 0x40, 0xEA, 0x9E, 0xDD, 0xC3, 0xAC, 0x40]
        elif 'idram' in E:     # DWM: SoundPlay takes the id from RAM
            r, p1, p4 = E['idram'], E['_play'], E['_play4']
            shim += [0xEA, r & 255, r >> 8, 0xC3, p1 & 255, p1 >> 8, 0xEA, r & 255, r >> 8, 0xC3, p4 & 255, p4 >> 8]
        else:
            shim += [0] * 12
        if 'id16' in E:        # MGS: 16-bit id in RAM (high byte from [$C0F1]); play4 shim at $C094
            r, p1 = E['id16'], E['_play']
            shim = [0xEA, r & 255, r >> 8, 0xFA, 0xF1, 0xC0, 0xEA, (r + 1) & 255, (r + 1) >> 8, 0xC3, p1 & 255, p1 >> 8]
        if '_sync' in E:       # SetSync: b = a, c = [$C0F0]
            shim += [0x47, 0xFA, 0xF0, 0xC0, 0x4F, 0xC3, E['_sync'] & 255, E['_sync'] >> 8]
        elif 'id16' in E:
            shim += [0] * 8
        if 'id16' in E:
            r, p4 = E['id16'], E['_play4']
            shim += [0xEA, r & 255, r >> 8, 0xFA, 0xF1, 0xC0, 0xEA, (r + 1) & 255, (r + 1) >> 8, 0xC3, p4 & 255, p4 >> 8]
        for i, b in enumerate(shim):
            pb.memory[0xC080 + i] = b
        if bank is None:
            bank = cfg['data_banks'][0][0]
        pb.memory[0xC102] = bank
        pb.register_file.PC = 0xC000
        pb.tick(1, False)
        # clear driver RAM
        for r in RAMCLEAR.get(game, [(0xDD00, 0xDE00), (0xFFE6, 0xFFFF)]):
            for a in range(*r):
                pb.memory[a] = 0
        if game == 'HLR':
            for a in range(0xDA00, 0xDC10):
                pb.memory[a] = 0
        self.log = []
        self.step = 0
        self._hooks()

    def _hooks(self):
        lo, hi = DRV[self.g]['code']
        dbank = DRVBANK.get(self.g, 1)
        code = trace(self.rom, DRV[self.g]['entries'], lo, hi, bank=dbank)
        pb = self.pb
        n = 0
        for a in sorted(code):
            l, t, tg, k = dis(self.rom, a, dbank)
            kind = None
            m = re.match(r'ldh \[\$FF([0-9A-F]{2})\],a', t)
            if m and 0x10 <= int(m.group(1), 16) < 0x40:
                kind = ('fix', 0xFF00 + int(m.group(1), 16))
            elif t == 'ld [$FF00+c],a':
                kind = ('c', None)
            elif t == 'ld [de],a':
                kind = ('de', None)
            if kind:
                bank = 0 if a < 0x4000 else dbank
                pb.hook_register(bank, a, self._cb, kind)
                n += 1
        if self.g == 'HLR':
            pb.hook_register(0, 0x0034, self._cb, ('de', None))   # rst $30 copy loop
        self.nhooks = n

    def _cb(self, kind):
        rf = self.pb.register_file
        if kind[0] == 'fix':
            r = kind[1]
        elif kind[0] == 'c':
            r = 0xFF00 + rf.C
            if not (0xFF10 <= r < 0xFF40):
                return
        else:
            r = (rf.D << 8) | rf.E
            if not (0xFF10 <= r < 0xFF40):
                return
        self.log.append((self.step, r, rf.A))

    def run(self, calls, bank=None):
        """calls: list of (routine address, a)"""
        pb = self.pb
        if bank is not None:
            pb.memory[0xC102] = bank
        a = 0xC110
        for (r, v) in calls:
            pb.memory[a] = r & 255
            pb.memory[a + 1] = r >> 8
            pb.memory[a + 2] = v & 255
            a += 3
        pb.memory[a] = 0
        pb.memory[a + 1] = 0
        pb.memory[0xC100] = 1
        for i in range(10):              # a heavy step (GBH: 4 starts + update) can take more than a frame
            pb.tick(1, False)
            if pb.memory[0xC100] == 0:
                break
        else:
            raise RuntimeError('harness did not finish in 10 frames')
        self.step += 1

    def mem(self, a):
        return self.pb.memory[a]

    def setmem(self, a, v):
        self.pb.memory[a] = v

    def stop(self):
        self.pb.stop(save=False)
