"""Run the original driver in PyBoy and log every sound-register write.

A harness in WRAM ($D000) turns the LCD off, calls SoundInit, then loops:
  if [$D100] != $FF: SoundPlay([$D100]); [$D100] = $FF
  SoundUpdate
Hooks on the driver's register-write instructions log (update, reg, value).
NR30 bit-7 toggles are logged as the values $00 / $80, NR52 power-on as 'on'.

PyBoy 2.x note: hooks on two instructions that execute back to back make
tick() never return. The commit's NR30 toggle (res 7 / set 7 on consecutive
instructions) is therefore hooked once, at the res, and logged as both writes.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nmkfmt import GAMES, addr_map, rompath

# hook points, RC1 addresses: (addr, kind)
HOOKS_RC1 = [
    (0x651C, 'bc'),     # commit: ld [bc],a
    (0x64C7, 'hl'),     # NR51
    (0x64D0, 'hl'),     # NR50
    (0x64D8, 'nr52'),   # set 7,[NR52]
    (0x64FD, 'nr30toggle'),  # res 7,[NR30] / set 7,[NR30]
    (0x6545, 'nr30off'),
    (0x6549, 'nr30on'),
    (0x656D, 'de'),     # wave RAM
    (0x6647, 'hlfill'),  # SoundInit fill (only $FF10-$FF3F logged)
]


def harness(g):
    base = g['base']
    init, queue, update = base + 6, base + 3, base
    code = [0xF3, 0x31, 0xFE, 0xCF,          # di; ld sp,$CFFE
            0xAF, 0xE0, 0x40,                # xor a; ldh [rLCDC],a  (LCD off)
            0x3E, 0x01, 0xEA, 0x00, 0x21,    # ld a,1; ld [$2100],a
            0xCD, init & 0xFF, init >> 8]    # call SoundInit
    loop = 0xD000 + len(code)
    code += [0xFA, 0x00, 0xD1,               # ld a,[$D100]
             0xFE, 0xFF,                     # cp $FF
             0x28, 0x08,                     # jr z,+8
             0xCD, queue & 0xFF, queue >> 8,  # call SoundQueue
             0x3E, 0xFF, 0xEA, 0x00, 0xD1,   # ld a,$FF; ld [$D100],a
             0xCD, update & 0xFF, update >> 8,  # call SoundUpdate
             0x18, 0]
    code[-1] = (loop - (0xD000 + len(code))) & 0xFF
    return code


class Emu:
    def __init__(self, key, folder=None):
        from pyboy import PyBoy
        self.g = g = GAMES[key]
        self.pb = PyBoy(rompath(key, folder), window='null', sound_emulated=True)
        self.pb.set_emulation_speed(0)
        self.log = []
        self.hung = False
        self.restarting = False
        self.n = -1           # update number (incremented at SoundUpdate entry)
        self.sched = {}       # update -> sound id (queued just before that update)
        m = addr_map(key, folder) if key != 'RC1' else None
        for a, kind in HOOKS_RC1:
            aa = a if m is None else m[a]
            self.pb.hook_register(1, aa, self._hook, kind)
        self.pb.hook_register(1, g['base'], self._upd, None)
        self._code = harness(g)
        self.pb.hook_register(0, 0x0100, self._boot, None)

    def _boot(self, _):
        mem = self.pb.memory
        for i, b in enumerate(self._code):
            mem[0xD000 + i] = b
        mem[0xD100] = self.sched.get(0, 0xFF)
        self.pb.register_file.PC = 0xD000

    def _upd(self, _):
        if self.restarting:
            # abandon this update and re-enter the harness (SoundInit again)
            self.restarting = False
            mem = self.pb.memory
            mem[0xD100] = self.sched.get(0, 0xFF)
            self.pb.register_file.PC = 0xD000
            self.log = []
            self.n = -1
            return
        self.n += 1
        nxt = self.sched.get(self.n + 1)
        if nxt is not None:
            self.pb.memory[0xD100] = nxt

    def _hook(self, kind):
        r = self.pb.register_file
        n = self.n
        if kind == 'bc':
            self.log.append((n, r.B << 8 | r.C, r.A))
        elif kind == 'hl':
            self.log.append((n, r.HL, r.A))
        elif kind == 'de':
            self.log.append((n, r.D << 8 | r.E, r.A))
        elif kind == 'nr52':
            self.log.append((n, 0xFF26, 'on'))
        elif kind == 'nr30toggle':
            self.log.append((n, 0xFF1A, 0x00))
            self.log.append((n, 0xFF1A, 0x80))
        elif kind == 'nr30off':
            self.log.append((n, 0xFF1A, 0x00))
        elif kind == 'nr30on':
            self.log.append((n, 0xFF1A, 0x80))
        elif kind == 'hlfill':
            hl = r.HL
            if 0xFF10 <= hl <= 0xFF3F:
                self.log.append((n, hl, r.A))

    def run(self, updates, sched=None):
        """sched: {update_number: sound_id}; the sound is queued before that update.
        A second run() on the same Emu restarts the harness (SoundInit again)."""
        self.sched = dict(sched or {})
        if self.n >= 0:
            self.restarting = True
            while self.restarting:
                self.pb.tick(1, False, False)
        frames = 0
        while self.n < updates:
            self.pb.tick(1, False, False)
            frames += 1
            if frames > updates + 600:     # the driver stopped returning
                self.hung = True
                break
        # drop writes of the update that overran
        return [e for e in self.log if e[0] < updates]

    def stop(self):
        self.pb.stop(save=False)
