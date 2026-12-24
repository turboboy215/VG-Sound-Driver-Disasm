"""PyBoy harness: calls driver routines from a WRAM stub and logs every sound register write."""
import os, sys, warnings
warnings.filterwarnings('ignore')
os.environ.setdefault('PYSDL2_DLL_PATH', '')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pyboy import PyBoy
from sm83 import dis
from sm83trace import trace

STUB = 0xC800
DONE = 0xC900
ENTRIES = dict(init=0x3011, update=0x3043, play=0x3C53, sfx=0x3BE5, stop=0x3D5B, sfxstop=0x3D6C,
               mstatus=0x3D16, sstatus=0x3D3D)
from annot import CODE_ENTRIES


def write_points(rom):
    code, _, _ = trace(rom, CODE_ENTRIES)
    pts = {}
    for a, (m, l, k, t) in code.items():
        op = rom[a]
        if op == 0xE0 and 0x10 <= rom[a + 1] <= 0x3F:
            pts[a] = ('n', 0xFF00 | rom[a + 1])
        elif op == 0xE2:
            pts[a] = ('c', None)
        elif a == 0x3DCB:
            pts[a] = ('hl', None)
    return pts


class Emu:
    def __init__(self, rompath, sound=True):
        self.rom = open(rompath, 'rb').read()
        self.pb = PyBoy(rompath, window='null', sound_emulated=sound, cgb=True)
        self.pb.set_emulation_speed(0)
        self.log = []
        self.pts = write_points(self.rom)
        for a, (kind, reg) in self.pts.items():
            self.pb.hook_register(0, a, self._hook, (a, kind, reg))
        # let the CGB boot ROM finish (it is mapped over $0000-$08FF until then)
        for _ in range(600):
            self.pb.tick(1, False)
            if self.pb.register_file.PC >= 0x100 and self.pb.memory[0xFF50] != 0: break
        self.pb.tick(10, False)
        self.mem = self.pb.memory
        self.rf = self.pb.register_file
        stub = [0xF3, 0x3E, 0x00, 0xCD, 0x00, 0x00, 0x21, DONE & 0xFF, DONE >> 8, 0x34, 0x18, 0xFE]
        for i, b in enumerate(stub): self.mem[STUB + i] = b
        self.mem[0xFFFF] = 0
        self.mem[0xFF70] = 1

    def _hook(self, ctx):
        a, kind, reg = ctx
        rf = self.rf
        if kind == 'n': self.log.append((reg, rf.A))
        elif kind == 'c': self.log.append((0xFF00 | rf.C, rf.A))
        else: self.log.append((rf.HL, rf.A))

    def call(self, target, a=0):
        self.mem[STUB + 2] = a & 0xFF
        self.mem[STUB + 4] = target & 0xFF; self.mem[STUB + 5] = target >> 8
        d0 = self.mem[DONE]
        self.rf.SP = 0xCFF0
        self.rf.PC = STUB
        for _ in range(20):
            self.pb.tick(1, False)
            if self.mem[DONE] != d0: return self.rf.A
        raise RuntimeError('driver call did not return: %04X' % target)

    def ram(self, a, n):
        return bytes(self.mem[a + i] for i in range(n))

    def close(self):
        self.pb.stop(save=False)
