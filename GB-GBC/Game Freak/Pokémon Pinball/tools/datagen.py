"""Emit sound data (headers + channel streams) of one bank as RGBDS source using audio macros."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from streams import Tracer, header_channels

PITCHES = ['__', 'C_', 'C#', 'D_', 'D#', 'E_', 'F_', 'F#', 'G_', 'G#', 'A_', 'A#', 'B_']


def env(byte):
    hi, lo = byte >> 4, byte & 15
    if lo & 8 and lo & 7:
        return f'{hi}, -{lo & 7}'
    return f'{hi}, {lo}'


def pitch_name(p):
    return PITCHES[p] if 1 <= p <= 12 else str(p)


class DataGen:
    def __init__(self, rom, bank):
        self.t = Tracer(rom, bank)
        self.bank = bank
        self.globals = {}      # addr -> name
        self.locals = {}       # addr -> local name (without owner)
        self.headers = {}      # addr -> (kind, nchannels)
        self.hdr_entries = {}  # entry addr -> (channel, target)
        self.tables = {}       # addr -> (size, list of lines) for raw pre-rendered items
        self.local_count = {}

    rd = property(lambda self: self.t.rd)
    rw = property(lambda self: self.t.rw)

    # ------------------------------------------------------------ registration
    def add_header(self, addr, name, music):
        self.globals.setdefault(addr, name)
        chans = header_channels(self.t, addr)
        self.headers[addr] = len(chans)
        for ch, target, entry in chans:
            self.hdr_entries[entry] = (ch, target)
            self.globals.setdefault(target, f'{name}_Ch{ch + 1}')
            self.t.trace(target, (ch, not music, False, False))
        return chans

    def add_stream(self, addr, name, ch, sfx):
        self.globals.setdefault(addr, name)
        self.t.trace(addr, (ch, sfx, False, False))

    def add_table(self, addr, size, lines, name=None):
        if name:
            self.globals.setdefault(addr, name)
        self.tables[addr] = (size, lines)

    # ------------------------------------------------------------ labels
    def finalize_labels(self):
        # local labels for branch targets
        kinds = {'sound_loop': 'loop', 'sound_call': 'sub', 'sound_jump': 'branch',
                 'sound_jump_if': 'branch'}
        owners = sorted(self.globals)
        import bisect
        for target in sorted(self.t.refs):
            if target in self.globals:
                continue
            ks = self.t.refs[target]
            k = 'sub' if 'sound_call' in ks else ('loop' if 'sound_loop' in ks else 'branch')
            i = bisect.bisect_right(owners, target) - 1
            owner = self.globals[owners[i]] if i >= 0 else None
            n = self.local_count.get((owner, k), 0) + 1
            self.local_count[(owner, k)] = n
            self.locals[target] = (owner, f'.{k}{n}')
        self.owners = owners

    def owner_of(self, addr):
        import bisect
        i = bisect.bisect_right(self.owners, addr) - 1
        return self.globals[self.owners[i]] if i >= 0 else None

    def ref(self, target, from_addr):
        if target in self.globals:
            return self.globals[target]
        if target in self.locals:
            owner, l = self.locals[target]
            if owner == self.owner_of(from_addr):
                return l
            return owner + l
        return f'${target:04x}'

    # ------------------------------------------------------------ formatting
    def fmt_ins(self, ins):
        a = ins.addr
        b = self.rd(a)
        ch, sfx, noise, sub = ins.ctx
        k = ins.kind
        p = [self.rd(a + i) for i in range(ins.size)]
        if k == 'note':
            return f'note {pitch_name(b >> 4)}, {(b & 15) + 1}'
        if k == 'rest':
            return f'rest {(b & 15) + 1}'
        if k == 'drum_note':
            return f'drum_note {b >> 4}, {(b & 15) + 1}'
        if k == 'square_note':
            return f'square_note {p[0]}, {env(p[1])}, ${p[2] | p[3] << 8:03x}'
        if k == 'noise_note':
            return f'noise_note {p[0]}, {env(p[1])}, ${p[2]:02x}'
        if k == 'octave':
            return f'octave {8 - (b - 0xd0)}'
        if k == 'note_type':
            if ins.size == 2:
                return f'drum_speed {p[1]}'
            return f'note_type {p[1]}, {env(p[2])}'
        if k == 'transpose':
            return f'transpose {p[1] >> 4}, {p[1] & 15}'
        if k == 'tempo':
            return f'tempo {p[1] << 8 | p[2]}'
        if k == 'duty_cycle':
            return f'duty_cycle {p[1]}'
        if k == 'volume_envelope':
            return f'volume_envelope {env(p[1])}'
        if k == 'pitch_sweep':
            return f'pitch_sweep {env(p[1])}'
        if k == 'duty_cycle_pattern':
            v = p[1]
            return f'duty_cycle_pattern {v >> 6}, {(v >> 4) & 3}, {(v >> 2) & 3}, {v & 3}'
        if k == 'toggle_sfx':
            return 'toggle_sfx'
        if k == 'pitch_slide':
            return f'pitch_slide {p[1] + 1}, {8 - (p[2] >> 4)}, {pitch_name(p[2] & 15)}'
        if k == 'vibrato':
            return f'vibrato {p[1]}, {p[2] >> 4}, {p[2] & 15}'
        if k == 'note_cutoff':
            return f'note_cutoff {p[1]}'
        if k == 'toggle_noise':
            return 'toggle_noise' if ins.size == 1 else f'toggle_noise {p[1]}'
        if k == 'force_stereo_panning':
            v = p[1]
            if v in (0x00, 0x0f, 0xf0, 0xff):
                l = 'TRUE' if v & 0xf0 else 'FALSE'
                r = 'TRUE' if v & 0x0f else 'FALSE'
                return f'force_stereo_panning {l}, {r}'
            return f'db ${b:02x}, ${v:02x} ; force_stereo_panning (raw)'
        if k == 'volume':
            return f'volume {p[1] >> 4}, {p[1] & 15}'
        if k == 'pitch_offset':
            return f'pitch_offset {p[1] << 8 | p[2]}'
        if k == 'tempo_relative':
            v = p[1] - 256 if p[1] >= 128 else p[1]
            return f'tempo_relative {v}'
        if k == 'sfx_priority_on':
            return 'sfx_priority_on'
        if k == 'sfx_priority_off':
            return 'sfx_priority_off'
        if k == 'set_condition':
            return f'set_condition {p[1]}'
        if k == 'sound_jump_if':
            return f'sound_jump_if {p[1]}, {self.ref(p[2] | p[3] << 8, a)}'
        if k == 'sound_jump':
            return f'sound_jump {self.ref(p[1] | p[2] << 8, a)}'
        if k == 'sound_loop':
            return f'sound_loop {p[1]}, {self.ref(p[2] | p[3] << 8, a)}'
        if k == 'sound_call':
            return f'sound_call {self.ref(p[1] | p[2] << 8, a)}'
        if k == 'sound_ret':
            return 'sound_ret'
        if k == 'unused_cmd':
            return f'db ${b:02x} ; unused command (no-op)'
        raise ValueError(k)

    # ------------------------------------------------------------ emission
    def emit_range(self, start, end, splits=None, unref_comment='unreferenced'):
        """Return list of (addr, line) for [start, end). splits: addrs where a new chunk starts."""
        out = []
        a = start
        pending_db = []
        db_start = None

        def flush():
            nonlocal pending_db, db_start
            if pending_db:
                # run-length compress big fills
                i = 0
                while i < len(pending_db):
                    j = i
                    while j < len(pending_db) and pending_db[j] == pending_db[i]:
                        j += 1
                    if j - i >= 16:
                        out.append((db_start + i, f'\tds {j - i}, ${pending_db[i]:02x} ; {unref_comment}'))
                        i = j
                        continue
                    k = i
                    row = []
                    while k < len(pending_db) and len(row) < 16:
                        jj = k
                        while jj < len(pending_db) and pending_db[jj] == pending_db[k]:
                            jj += 1
                        if jj - k >= 16:
                            break
                        row.append(pending_db[k])
                        k += 1
                    out.append((db_start + i, '\tdb ' + ', '.join(f'${x:02x}' for x in row)
                                + f' ; {unref_comment}'))
                    i = k
                pending_db = []
                db_start = None

        while a < end:
            label_here = a in self.globals or a in self.locals
            if label_here or a in self.headers or a in self.tables or a in self.t.ins \
                    or a in self.hdr_entries:
                flush()
            if a in self.globals:
                out.append((a, f'{self.globals[a]}:'))
            elif a in self.locals:
                out.append((a, self.locals[a][1]))
            if a in self.tables:
                size, lines = self.tables[a]
                for l in lines:
                    out.append((a, l))
                a += size
                continue
            if a in self.headers:
                n = self.headers[a]
                out.append((a, f'\tchannel_count {n}'))
                for i in range(n):
                    ch, target = self.hdr_entries[a + 3 * i]
                    out.append((a, f'\tchannel {ch + 1}, {self.ref(target, a)}'))
                a += 3 * n
                continue
            if a in self.t.ins:
                ins = self.t.ins[a]
                # make sure no label falls inside this instruction
                inner = [x for x in range(a + 1, a + ins.size)
                         if x in self.globals or x in self.locals]
                if not inner:
                    out.append((a, '\t' + self.fmt_ins(ins)))
                    a += ins.size
                    continue
            if db_start is None:
                db_start = a
            pending_db.append(self.rd(a))
            a += 1
        flush()
        return out
