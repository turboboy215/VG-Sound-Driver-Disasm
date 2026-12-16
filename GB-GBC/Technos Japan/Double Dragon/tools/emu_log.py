"""Run an original driver in PyBoy and log every sound-register write.

A small harness in WRAM ($C000) maps the driver bank and, once per step,
optionally calls SoundPlay (a = id, c = param) and then SoundUpdate.
Hooks on every register-writing instruction of the driver log
(step, register, value).
"""
import os, sys, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tjfmt import Game, coverage
import logging
logging.disable(logging.WARNING)
import warnings
warnings.filterwarnings('ignore')
from pyboy import PyBoy

HARNESS = r'''
SECTION "h", ROM0[$0000]
LOAD "hw", WRAM0[$C000]
Start:
	di
	ld sp, $CFF0
	xor a
	ldh [$FFFF], a
	ldh [$FF40], a
	inc a
	ldh [$FF50], a		; unmap the boot ROM
	ld a, BANK_
	ld [$2000], a
Loop:
	ld a, [$C100]
	and a
	jr nz, Loop
	ld a, [$C101]
	and a
	jr z, .noplay
	ld a, [$C103]
	ld c, a
	ld a, [$C102]
	call PLAY_
	xor a
	ld [$C101], a
.noplay
	ld a, [$C104]
	and a
	jr z, .noupd
	call UPDATE_
.noupd
	ld a, 1
	ld [$C100], a
	jr Loop
ENDL
'''


def build_harness(bank, play, update):
    src = HARNESS.replace('BANK_', str(bank)).replace('PLAY_', '$%04X' % play).replace('UPDATE_', '$%04X' % update)
    d = tempfile.mkdtemp()
    open(os.path.join(d, 'h.asm'), 'w').write(src)
    subprocess.check_call(['rgbasm', '-o', os.path.join(d, 'h.o'), os.path.join(d, 'h.asm')])
    subprocess.check_call(['rgblink', '-o', os.path.join(d, 'h.gb'), os.path.join(d, 'h.o')])
    return open(os.path.join(d, 'h.gb'), 'rb').read()[:0x40]


class Emu:
    def __init__(self, name):
        g, p, cov, code = coverage(name)
        self.g = g
        from tjfmt import ROMDIR
        romp = os.path.join(ROMDIR, g.rom)
        self.pb = PyBoy(romp, window='null', sound_emulated=False)
        self.pb.set_emulation_speed(0)
        self.log = []
        self.step_no = 0
        # register-writing instructions
        self.sites = {}
        for a, (n, m, i) in code.items():
            if m == 'ldh [c], a':
                self.sites[a] = 'C'
            elif m == 'ldh [{H}], a' and 0x10 <= i['hram'] <= 0x3F:
                self.sites[a] = 0xFF00 + i['hram']
            elif m == 'ld [{I16}], a' and 0xFF10 <= i['imm16'] <= 0xFF3F:
                self.sites[a] = i['imm16']
        for a, r in self.sites.items():
            self.pb.hook_register(g.bank, a, self._hook, r)
        h = build_harness(g.bank, g.play, g.update)
        mem = self.pb.memory
        for k, v in enumerate(h):
            mem[0xC000 + k] = v
        for k in range(0xC100, 0xC110):
            mem[k] = 0
        mem[0xC100] = 1
        self.pb.register_file.PC = 0xC000
        # run the setup part
        self.pb.tick(1, False)

    def _hook(self, r):
        rf = self.pb.register_file
        reg = 0xFF00 + rf.C if r == 'C' else r
        self.log.append((self.step_no, reg, rf.A))

    def step(self, play=None, param=0, update=True):
        mem = self.pb.memory
        if play is not None:
            mem[0xC102] = play
            mem[0xC103] = param
            mem[0xC101] = 1
        else:
            mem[0xC101] = 0
        mem[0xC104] = 1 if update else 0
        mem[0xC100] = 0
        for k in range(50):
            self.pb.tick(1, False)
            if mem[0xC100] == 1:
                break
        else:
            raise RuntimeError('harness did not finish a step')
        self.step_no += 1

    def ram(self, a):
        return self.pb.memory[a]

    def poke(self, a, v):
        self.pb.memory[a] = v

    def close(self):
        self.pb.stop(save=False)


if __name__ == '__main__':
    e = Emu(sys.argv[1])
    e.step(0)
    e.step(int(sys.argv[2]))
    for k in range(int(sys.argv[3]) if len(sys.argv) > 3 else 120):
        e.step()
    for x in e.log[:80]:
        print(x[0], '%04X' % x[1], '%02X' % x[2])
    print(len(e.log))
    e.close()
