#!/usr/bin/env python3
"""Runs the original ROMs' sound code in PyBoy from a small WRAM harness, logs every sound-register
write made by the driver (hooks on the ldh/ld instructions), and compares the log, frame by frame,
with a Python model of the driver as documented.
  python verify_emu.py ast  "All Star Tennis 2000 (E) [C][!].gbc"
  python verify_emu.py babe "Babe and Friends (E) (M5) [C][!].gbc"
"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from pyboy import PyBoy
from sm83 import decode

GAME, ROMPATH = sys.argv[1], sys.argv[2]
MUTATE = len(sys.argv) > 3 and sys.argv[3] == 'mutate'   # wrong length rule: the check must fail
rom = open(ROMPATH, 'rb').read()


def rd(bank, a):
    return rom[a] if a < 0x4000 else rom[bank * 0x4000 + a - 0x4000]


def reg_writes(bank, s, e):
    """addresses of instructions that write a sound register: (addr, reg) ; reg None = [$0021] bug write"""
    out = []
    pc = s
    while pc < e:
        n, kind, fmt, val, br = decode(lambda x: rd(bank, x), pc)
        if kind == 'mh' and fmt.startswith('ldh [') and 0xFF10 <= val <= 0xFF26:
            out.append((pc, val))
        if kind == 'm16' and fmt.startswith('ld [') and val == 0x0021:
            out.append((pc, val))
        pc += n
    return out


FREQ_LO = [rd(0, 0x3C7F + i) for i in range(73)] if GAME == 'ast' else [rd(0x3E, 0x4352 + i) for i in range(73)]
FREQ_HI = [rd(0, 0x3CC8 + i) for i in range(73)] if GAME == 'ast' else [rd(0x3E, 0x439B + i) for i in range(73)]


# ---------------- models ----------------
def model_ast(frames):
    D = lambda a: rd(0x13, a)
    base = [0x4195, 0x42F7, 0x43BA, 0x4000]
    pos = [1, 1, 1, 1]
    timer = [D(b) for b in base]
    on = [1, 1, 1, 1]
    vib = dict(on=0, delay=0, t=0, step=0, phase=0, up=1, lo=0, hi=0)
    music_on = 1
    log = []
    for f in range(frames):
        W = []
        if music_on:
            # ch1
            if on[0]:
                if timer[0] == 0:
                    t = D(base[0] + pos[0]); pos[0] += 1; v = D(base[0] + pos[0])
                    if t == 0: W += [(0xFF13, FREQ_LO[v]), (0xFF14, FREQ_HI[v] | 0x80)]
                    if t == 3: W.append((0xFF10, v))
                    if t == 2: W.append((0xFF12, v))
                    if t == 1: W.append((0xFF11, v))
                    if t == 4: on[0] = 0
                    pos[0] += 1; timer[0] = max(0, D(base[0] + pos[0]) - MUTATE); pos[0] += 1
                else:
                    timer[0] -= 1
            # ch2
            if on[1]:
                if timer[1] == 0:
                    t = D(base[1] + pos[1]); pos[1] += 1; v = D(base[1] + pos[1])
                    if t == 0:
                        n = v - 12 if v != 0x48 else v
                        vib['lo'], vib['hi'] = FREQ_LO[n], FREQ_HI[n] | 0x80
                        vib['on'] = 0 if v == 0x48 else 1
                        vib.update(delay=15, up=0, phase=0, step=0, t=0)
                        W += [(0xFF18, vib['lo']), (0xFF19, vib['hi'])]
                    if t == 2: W.append((0xFF17, v))
                    if t == 1: W.append((0xFF16, v))
                    if t == 4: on[1] = 0
                    pos[1] += 1; timer[1] = D(base[1] + pos[1]); pos[1] += 1
                else:
                    timer[1] -= 1
                if vib['on']:
                    if vib['delay']:
                        vib['delay'] -= 1
                    else:
                        vib['t'] = (vib['t'] + 1) & 0xFF
                        if vib['t'] == 0:
                            raise RuntimeError('vibrato step reached at frame %d' % f)
            # ch3
            if on[2]:
                if timer[2] == 0:
                    t = D(base[2] + pos[2]); pos[2] += 1; v = D(base[2] + pos[2])
                    if t == 0:
                        W.append((0xFF25, 0xBB))
                        if v != 0x48:
                            W += [(0xFF1E, 0), (0xFF1D, FREQ_LO[v]), (0xFF1E, FREQ_HI[v] | 0x80), (0xFF25, 0xFF)]
                    if t == 4: on[2] = 0
                    pos[2] += 1; timer[2] = D(base[2] + pos[2]); pos[2] += 1
                else:
                    timer[2] -= 1
            # ch4
            if on[3]:
                if timer[3] == 0:
                    t = D(base[3] + pos[3])
                    if t == 0:
                        pos[3] += 1; v = D(base[3] + pos[3])
                        if v == 3: W += [(0xFF20, 0x3F), (0xFF21, 0x71), (0xFF22, 0x25), (0xFF23, 0x80)]
                        if v == 0: W += [(0xFF20, 0x3F), (0xFF21, 0x81), (0xFF22, 0x42), (0xFF23, 0x80)]
                    if t == 4: on[3] = 0
                    pos[3] += 1; timer[3] = D(base[3] + pos[3]); pos[3] += 1
                else:
                    timer[3] -= 1
            music_on = sum(on)
        log.append(W)
    return log, sum(on)


def model_babe(song, frames):
    D = lambda a: rd(0x3E, a)
    w = lambda a: D(a) | D(a + 1) << 8
    p = [w(0x4029 + 6 * song + 2 * i) for i in range(3)]
    p[2] = (p[2] & 0xFF00) | (p[1] >> 8)          # MusicSetup bug
    timer = [D(x) for x in p]
    p = [x + 1 for x in p]
    on = [1, 1, 1]
    rest = [0, 0]
    log = []
    for f in range(frames):
        W = []
        for c in (0, 1):
            if not on[c]: continue
            if timer[c]:
                timer[c] -= 1; continue
            t, v, timer[c] = D(p[c]), D(p[c] + 1), max(0, D(p[c] + 2) - MUTATE); p[c] += 3
            base = 0xFF12 if c == 0 else 0xFF17
            if t == 0:
                if v == 0x48: W.append((base, rest[c]))
                else:
                    W += [(base, 0xC0), (base + 1, FREQ_LO[v]), (base + 2, FREQ_HI[v] | 0x80)]
                    if c == 0: W.append((0xFF25, 0xFF))
                    else: W.append((base, rest[c]))   # ch2: jp to the rest write after the trigger
            elif t == 1: W.append((base - 1, v))
            elif t == 2: rest[c] = v
            elif t == 3 and c == 0: W.append((0xFF10, v))
            elif t == 4: W.append((base, 0)); on[c] = 0
        if on[2]:
            if timer[2]:
                timer[2] -= 1          # (channel 4 would run here; it is never on)
            else:
                t, v, timer[2] = D(p[2]), D(p[2] + 2), D(p[2] + 3); p[2] += 4
                if t == 0 and v != 0x48:
                    W += [(0xFF21, 0), (0xFF22, FREQ_LO[v]), (0xFF23, FREQ_HI[v] | 0x80)]
                elif t == 4:
                    W.append((0xFF1C, 0)); on[2] = 0
        log.append(W)
    return log, sum(on[:2])


# ---------------- emulator ----------------
def run(harness, hooks, frames, frame_hook):
    pb = PyBoy(ROMPATH, window='null', sound_emulated=False, cgb=True)
    pb.set_emulation_speed(0)
    pb.tick(240)  # past the CGB boot ROM (it overlays $0000-$08FF)
    assert pb.memory[0x0100] == rom[0x100]
    for i, b in enumerate(harness):
        pb.memory[0xDF00 + i] = b
    state = dict(f=-1, log=[], cur=None)

    def on_frame(_):
        state['f'] += 1
        state['cur'] = []
        state['log'].append(state['cur'])

    def on_write(reg):
        if state['cur'] is not None:
            state['cur'].append((reg, pb.register_file.A))

    pb.hook_register(frame_hook[0], frame_hook[1], on_frame, None)
    for bank, a, reg in hooks:
        pb.hook_register(bank, a, on_write, reg)
    pb.register_file.PC = 0xDF00
    while state['f'] < frames:
        pb.tick(1)
    out = state['log'][:frames]
    pb.stop(save=False)
    return out, pb


def compare(name, emu, mod):
    bad = 0
    for f, (a, b) in enumerate(zip(emu, mod)):
        if a != b:
            bad += 1
            if bad <= 5: print('  %s frame %d: emu %s model %s' % (name, f, [(hex(r), hex(v)) for r, v in a],
                                                                     [(hex(r), hex(v)) for r, v in b]))
    n = sum(len(x) for x in emu)
    print('%-8s %5d frames, %5d register writes, %d frames differ' % (name, len(emu), n, bad))
    return bad


if GAME == 'ast':
    # di; ld sp,$DE00; xor a; ldh [rIE],a; ld a,1; ld [wCurBank],a; call SoundInit; call MusicStart
    # loop: wait LY=$90; call MusicUpdate; wait LY!=$90; jr loop
    h = [0xF3, 0x31, 0x00, 0xDE, 0xAF, 0xE0, 0xFF, 0x3E, 0x01, 0xEA, 0x9C, 0xC5, 0xCD, 0xB8, 0x29,
         0xCD, 0xF0, 0x2B, 0xAF, 0xE0, 0xFF,
         0xF0, 0x44, 0xFE, 0x90, 0x20, 0xFA, 0xCD, 0xCE, 0x2D, 0xF0, 0x44, 0xFE, 0x90, 0x28, 0xFA, 0x18, 0xEF]
    hooks = [(0, a, r) for a, r in reg_writes(0, 0x2DCE, 0x3387)]
    FR = 1700
    emu, _ = run(h, hooks, FR, (0, 0x2DCE))
    mod, left = model_ast(FR)
    bad = compare('AST', emu, mod)
    print('channels still on after %d frames (model): %d' % (FR, left))
    sys.exit(1 if bad else 0)
else:
    total = 0
    LEN = {0: 3700, 1: 420, 2: 1500, 3: 6720, 4: 330}
    for song in range(5):
        # di; ld sp,$DE00; xor a; ldh [rIE],a; ld [wPaused],a; ld a,song; call MusicStart
        # loop: wait LY=$90; ld a,$3E; ld [$2100],a; call MusicUpdate; wait LY!=$90; jr loop
        h = [0xF3, 0x31, 0x00, 0xDE, 0xAF, 0xE0, 0xFF, 0xEA, 0x99, 0xCE, 0xEA, 0x23, 0xD1, 0x3E, song, 0xCD, 0x67, 0x3F,
             0xF0, 0x44, 0xFE, 0x90, 0x20, 0xFA, 0x3E, 0x3E, 0xEA, 0x00, 0x21, 0xCD, 0xD3, 0x40,
             0xF0, 0x44, 0xFE, 0x90, 0x28, 0xFA, 0x18, 0xEA]
        hooks = [(0x3E, a, r) for a, r in reg_writes(0x3E, 0x40D3, 0x4317)]
        emu, _ = run(h, hooks, LEN[song], (0x3E, 0x40D3))
        mod, left = model_babe(song, LEN[song])
        total += compare('Song %d' % song, emu, mod)
        last = max(i for i, x in enumerate(mod) if x) if any(mod) else -1
        print('         last write at frame %d, pulse channels on at the end: %d' % (last, left))
    sys.exit(1 if total else 0)
