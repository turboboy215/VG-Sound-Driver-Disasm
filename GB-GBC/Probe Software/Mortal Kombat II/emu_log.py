"""Run the original driver in PyBoy and log every sound-register write.
log = [(iteration, reg, value)], iteration -1 = SoundInit + start call, k = k-th SoundUpdate.
Usage as module: run(rom, bank, starts=[('music'|'sfx', id), ...], iters, pre=[(addr,val)])"""
import sys, re, os, io, contextlib
sys.path.insert(0, os.path.dirname(__file__))
from sm83 import decode

ENTRY = {'init': 0x4014, 'music': 0x4008, 'sfx': 0x4011, 'update': 0x4017, 'stop': 0x400B, 'pause': 0x400E}


def sound_writes(d, bank, lo, hi):
    """addresses of ldh [$FF10-$FF3F],a and ldh [c],a in lo..hi (linear sweep of the traced code)"""
    from gbtrace import trace
    code, refs = trace(d, bank, [0x4008, 0x400B, 0x400E, 0x4011, 0x4014, 0x4017], 0x4000, hi)
    base = bank * 0x4000 - 0x4000
    out = {}
    for pc in code:
        op = d[base + pc]
        if op == 0xE0 and 0x10 <= d[base + pc + 1] <= 0x3F:
            out[pc] = 0xFF00 | d[base + pc + 1]
        elif op == 0xE2:
            out[pc] = 'c'
    return out


def run(rom, bank, starts, iters, pre=(), events=()):
    from pyboy import PyBoy
    d = open(rom, 'rb').read()
    with contextlib.redirect_stderr(io.StringIO()):
        p = PyBoy(rom, window='null', sound_emulated=False, log_level='ERROR')
    log = []
    state = {'it': -1}
    rf = p.register_file

    def mk(reg):
        def cb(ctx):
            r = reg if reg != 'c' else 0xFF00 | rf.C
            log.append((state['it'], r, rf.A))
        return cb
    for pc, reg in sound_writes(d, bank, 0x4000, 0x8000).items():
        p.hook_register(bank, pc, mk(reg), None)

    evs = {}
    for k, (kind, arg) in events:
        evs[k] = ({'music': 1, 'sfx': 2, 'pause': 3, 'stop': 4}[kind], arg)

    def upd(ctx):
        state['it'] += 1
        nxt = state['it'] + 1
        if nxt in evs:
            p.memory[0xC0F0], p.memory[0xC0F1] = evs[nxt]
    p.hook_register(bank, 0x4017, upd, None)
    # harness
    code = [0xF3, 0xAF, 0xE0, 0xFF, 0x31, 0xFE, 0xCF, 0x3E, bank, 0xEA, 0x00, 0x20, 0xCD, 0x14, 0x40]
    for a, v in pre:
        code += [0x3E, v, 0xEA, a & 0xFF, a >> 8]
    for kind, sid in starts:
        e = ENTRY[kind]
        code += [0x3E, sid, 0xCD, e & 0xFF, e >> 8]
    # command loop: [$C0F0] = 1 music / 2 sfx / 3 pause / 4 stop, [$C0F1] = argument
    L = 0xC100 + len(code)
    body = [0xFA, 0xF0, 0xC0, 0xA7, 0x28, None, 0x47, 0xAF, 0xEA, 0xF0, 0xC0, 0xFA, 0xF1, 0xC0,
            0x05, 0x20, 0x05, 0xCD, 0x08, 0x40, 0x18, None,
            0x05, 0x20, 0x05, 0xCD, 0x11, 0x40, 0x18, None,
            0x05, 0x20, 0x05, 0xCD, 0x0E, 0x40, 0x18, None,
            0xCD, 0x0B, 0x40]
    upd = len(body)
    body += [0xCD, 0x17, 0x40, 0x18, None]
    for i, b in enumerate(body):
        if b is None:
            tgt = 0 if i == len(body) - 1 else upd
            body[i] = (tgt - (i + 1)) & 0xFF
    code += body
    for i, b in enumerate(code):
        p.memory[0xC100 + i] = b
    for a in list(range(0xDE00, 0xE000)) + list(range(0xFF80, 0xFFFF)):
        p.memory[a] = 0
    p.memory[0xC0F0] = 0
    rf.PC = 0xC100
    while state['it'] < iters:
        p.tick(1, False)
    p.stop(save=False)
    return [x for x in log if x[0] < iters]


if __name__ == '__main__':
    rom, bank, kind, sid, iters = sys.argv[1], int(sys.argv[2], 16), sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
    for it, r, v in run(rom, bank, [(kind, sid)], iters):
        print(it, '%04X' % r, '%02X' % v)
