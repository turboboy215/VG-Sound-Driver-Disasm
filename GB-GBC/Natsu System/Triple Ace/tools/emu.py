"""PyBoy harness: runs the original driver code with a small stub in WRAM and logs
every write of the driver to the timer and sound registers."""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(__file__))
os.environ.setdefault('PYSDL2_DLL_PATH', '')
import warnings
warnings.filterwarnings('ignore')
from pyboy import PyBoy
from natsufmt import GAMES, ROOT, rom_path
from annot import code_of

STUB = 0xD800
LOOP = STUB + 4
SPIN = STUB + 0x30
CMD = STUB + 0xF0

STUB_CODE = [0xF3, 0x31, 0xF0, 0xD7,              # di; ld sp,$D7F0
             0x00,                                # LOOP: nop (hook)
             0xFA, CMD & 255, CMD >> 8,           # ld a,[bank]
             0xEA, 0x00, 0x21,                    # ld [$2100],a
             0xFA, (CMD + 2) & 255, CMD >> 8,     # ld a,[target lo]
             0x6F,
             0xFA, (CMD + 3) & 255, CMD >> 8,     # ld a,[target hi]
             0x67,
             0xFA, (CMD + 1) & 255, CMD >> 8,     # ld a,[arg]
             0xCD, 0x20, STUB >> 8,               # call STUB+$20
             0x18, 0xE9]                          # jr LOOP

LOGREGS = set([0xFF06, 0xFF07]) | set(range(0xFF10, 0xFF40))


class Harness:
    def __init__(self, g, path=None):
        self.g = g
        self.G = GAMES[g]
        path = path or rom_path(g)
        self.pb = PyBoy(path, window='null', sound_emulated=True, log_level='ERROR')
        self.pb.set_emulation_speed(0)
        self.log = []
        self.queue = []
        self.step = -1
        self.started = False
        self.done = False
        self.pb.hook_register(0, 0x0100, self._boot, None)
        # write hooks
        code, lo = code_of(g)
        bank = self.G['code_bank']
        self.hooks = []
        # A chain of consecutive writing instructions gets one hook that logs all of
        # them (A does not change inside the chain): PyBoy can stall on two hooks in a row.
        def kind(txt):
            m = re.match(r'ldh \[\$(FF[0-9A-F]{2})\], a', txt)
            if m and int(m.group(1), 16) in LOGREGS:
                return ('r', int(m.group(1), 16))
            if txt == 'ld [hli], a':
                return ('hli', 1)
            if txt == 'ld [hl], a':
                return ('hl', 0)
            if txt == 'ld [hld], a':
                return ('hld', -1)
            return None
        seen = set()
        for a in sorted(code):
            if a in seen or kind(code[a][1]) is None:
                continue
            chain = []
            x = a
            while x in code and kind(code[x][1]) is not None:
                chain.append(kind(code[x][1]))
                seen.add(x)
                x += code[x][0]
            self.pb.hook_register(bank, a, self._w_chain, chain)
            self.hooks.append(a)

    def _w_chain(self, chain):
        rf = self.pb.register_file
        if len(self.log) > 3000000:
            print('harness: too many writes at step %d, PC %04X' % (self.step, rf.PC), flush=True)
            os._exit(1)
        v = rf.A
        hl = rf.HL
        for k, r in chain:
            if k == 'r':
                self.log.append((self.step, r, v))
            else:
                if hl in LOGREGS:
                    self.log.append((self.step, hl, v))
                hl = (hl + r) & 0xFFFF

    def _boot(self, ctx):
        mem = self.pb.memory
        for i, b in enumerate(STUB_CODE):
            mem[STUB + i] = b
        mem[STUB + 0x20] = 0xE9          # jp hl
        mem[SPIN] = 0x18
        mem[SPIN + 1] = 0xFE
        for lo, hi in self.ram_clear:
            for a in range(lo, hi):
                mem[a] = 0
        self.pb.hook_register(0, LOOP, self._loop, None)
        self.pb.register_file.PC = STUB
        self.started = True

    def _loop(self, ctx):
        self.step += 1
        mem = self.pb.memory
        if self.step < len(self.queue):
            bank, target, arg = self.queue[self.step]
        else:
            bank, target, arg = 1, SPIN, 0
            self.done = True
        mem[CMD] = bank
        mem[CMD + 1] = arg & 255
        mem[CMD + 2] = target & 255
        mem[CMD + 3] = target >> 8

    def _w_fixed(self, reg):
        self.log.append((self.step, reg, self.pb.register_file.A))

    def _w_hl(self, ctx):
        hl = self.pb.register_file.HL
        if hl in LOGREGS:
            self.log.append((self.step, hl, self.pb.register_file.A))

    def run(self, queue, ram_clear=()):
        """queue: list of (bank, routine address, a)"""
        self.queue = queue
        self.ram_clear = ram_clear
        n = 0
        while not self.done:
            self.pb.tick(1, False, False)
            n += 1
            if n > 20000:
                raise Exception('stuck at step %d' % self.step)
        self.pb.stop(save=False)
        return self.log


if __name__ == '__main__':
    h = Harness('TA')
    log = h.run([(1, 0x2E28, 0), (1, 0x2DEE, 1)] + [(1, 0x2E98, 0)] * 50)
    for x in log[:80]:
        print(x[0], '%04X %02X' % (x[1], x[2]))
    print(len(log))
