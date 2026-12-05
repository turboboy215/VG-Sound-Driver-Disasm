"""Stream tracer for the Pokemon Pinball (Game Freak) sound engine data format."""

# parameter byte counts for commands $D0-$FF in MUSIC mode (static part)
CMD_NAMES = {
    0xd8: 'note_type', 0xd9: 'transpose', 0xda: 'tempo', 0xdb: 'duty_cycle',
    0xdc: 'volume_envelope', 0xdd: 'pitch_sweep', 0xde: 'duty_cycle_pattern',
    0xdf: 'toggle_sfx', 0xe0: 'pitch_slide', 0xe1: 'vibrato', 0xe2: 'note_cutoff',
    0xe3: 'toggle_noise', 0xe4: 'force_stereo_panning', 0xe5: 'volume',
    0xe6: 'pitch_offset', 0xe9: 'tempo_relative', 0xec: 'sfx_priority_on',
    0xed: 'sfx_priority_off', 0xfa: 'set_condition', 0xfb: 'sound_jump_if',
    0xfc: 'sound_jump', 0xfd: 'sound_loop', 0xfe: 'sound_call', 0xff: 'sound_ret',
}
FIXED_LEN = {0xd9: 2, 0xda: 3, 0xdb: 2, 0xdc: 2, 0xdd: 2, 0xde: 2, 0xdf: 1, 0xe0: 3,
             0xe1: 3, 0xe2: 2, 0xe4: 2, 0xe5: 2, 0xe6: 3, 0xe9: 2, 0xec: 1, 0xed: 1,
             0xfa: 2, 0xfb: 4, 0xfc: 3, 0xfd: 4, 0xfe: 3, 0xff: 1}


class Ins:
    __slots__ = ('addr', 'size', 'kind', 'args', 'ctx', 'target')

    def __init__(self, addr, size, kind, args, ctx, target=None):
        self.addr, self.size, self.kind, self.args, self.ctx, self.target = addr, size, kind, args, ctx, target


class Tracer:
    """ctx = (channel 0-7, sfxmode bool, noise bool, in_sub bool)"""

    def __init__(self, rom, bank):
        self.rom = rom
        self.bank = bank
        self.ins = {}          # addr -> Ins
        self.owner = {}        # byte addr -> ins addr
        self.conflicts = []
        self.refs = {}         # target addr -> set(kind)

    def rd(self, a):
        assert 0x4000 <= a < 0x8000, hex(a)
        return self.rom[self.bank * 0x4000 + a - 0x4000]

    def rw(self, a):
        return self.rd(a) | self.rd(a + 1) << 8

    def add_ref(self, t, kind):
        self.refs.setdefault(t, set()).add(kind)

    def trace(self, start, ctx):
        work = [(start, ctx)]
        seen = set()
        while work:
            pc, ctx = work.pop()
            while True:
                key = (pc, ctx)
                if key in seen:
                    break
                seen.add(key)
                ch, sfx, noise, sub = ctx
                b = self.rd(pc)
                if b < 0xd0:
                    if sfx:
                        size = 3 if (ch & 3) == 3 else 4
                        kind = 'noise_note' if size == 3 else 'square_note'
                    elif noise and ch == 3:
                        kind, size = 'drum_note', 1
                    else:
                        kind, size = ('rest' if b >> 4 == 0 else 'note'), 1
                    nxt = pc + size
                    target = None
                elif b < 0xd8:
                    kind, size, nxt, target = 'octave', 1, pc + 1, None
                elif b == 0xd8:
                    size = 2 if (ch & 3) == 3 else 3
                    kind = 'note_type'
                    nxt, target = pc + size, None
                elif b == 0xe3:
                    kind = 'toggle_noise'
                    if noise:
                        size = 1
                        ctx = (ch, sfx, False, sub)
                    else:
                        size = 2
                        ctx = (ch, sfx, True, sub)
                    nxt, target = pc + size, None
                elif b == 0xdf:
                    kind, size, nxt, target = 'toggle_sfx', 1, pc + 1, None
                    ctx = (ch, not sfx, noise, sub)
                elif b in FIXED_LEN:
                    kind, size = CMD_NAMES[b], FIXED_LEN[b]
                    nxt = pc + size
                    target = None
                    if b == 0xfc:
                        target = self.rw(pc + 1)
                    elif b in (0xfb, 0xfd):
                        target = self.rw(pc + 2)
                    elif b == 0xfe:
                        target = self.rw(pc + 1)
                else:
                    kind, size, nxt, target = 'unused_cmd', 1, pc + 1, None
                self.record(pc, size, kind, ctx if b not in (0xe3, 0xdf) else key[1])
                if target is not None:
                    self.add_ref(target, kind)
                    if kind == 'sound_call':
                        work.append((target, (ch, sfx, noise, True)))
                    else:
                        work.append((target, ctx))
                if kind == 'sound_jump':
                    break
                if kind == 'sound_loop' and self.rd(pc + 1) == 0:
                    break  # infinite loop
                if kind == 'sound_ret':
                    break  # either subroutine return or end of channel
                pc = nxt

    def record(self, pc, size, kind, ctx):
        if pc in self.ins:
            old = self.ins[pc]
            if old.kind != kind or old.size != size:
                self.conflicts.append((pc, old.kind, kind))
            return
        for i in range(size):
            if pc + i in self.owner and self.owner[pc + i] != pc:
                self.conflicts.append((pc, 'overlap', self.owner[pc + i]))
        self.ins[pc] = Ins(pc, size, kind, None, ctx)
        for i in range(size):
            self.owner[pc + i] = pc


def header_channels(t, hdr):
    """Parse a song/sfx/cry header; returns list of (channel, address, header_entry_addr)."""
    first = t.rd(hdr)
    n = (first >> 6) + 1
    out = []
    a = hdr
    for i in range(n):
        ch = t.rd(a) & 7
        out.append((ch, t.rw(a + 1), a))
        a += 3
    return out
