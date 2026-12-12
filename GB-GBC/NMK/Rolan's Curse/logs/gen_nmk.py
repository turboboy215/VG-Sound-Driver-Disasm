"""Generate an RGBDS disassembly of the NMK sound driver from a ROM.

python gen_nmk.py KEY rom.gb out.asm      (KEY = RC1, NT or RC2)

The output assembles (with nmk_sound.inc and nmk_ram.inc) to a byte-identical
copy of the driver part of ROM bank 1. Driver code uses no macros; song data
uses the macros from nmk_sound.inc.
"""
import sys, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nmkfmt import GAMES, Rom, ev_len, parse_stream, sound_headers, addr_map
from gbtrace import trace

# ------------------------------------------------------------------ names
CODE_NAMES = {   # RC1 address -> name
    0x5E80: 'SoundUpdate', 0x5E83: 'SoundPlay', 0x5E86: 'SoundInit',
    0x5E89: 'SoundInit_Main', 0x5EEA: 'SoundPlay_Main', 0x5F00: 'SoundUpdate_Main',
    0x5F13: 'StartQueuedSound', 0x5F2D: 'StartQueuedSound_Loop',
    0x5F46: 'UpdateTracks', 0x5F4A: 'UpdateTracks_Loop', 0x5F77: 'UpdateTracks_Active',
    0x5F96: 'UpdateTracks_Next',
    0x5FA6: 'RestartTrackEnvelopes', 0x5FD8: 'SetCh3Gate',
    0x5FEA: 'ReadEvents', 0x5FED: 'ReadEvents_Loop', 0x604B: 'Ev_Rest', 0x604E: 'Ev_NoteDone',
    0x6046: 'Ev_NoiseNote', 0x605C: 'Ev_Command', 0x606C: 'Ev_Dispatch',
    0x60B1: 'Cmd_Envelope', 0x60E6: 'Cmd_Vibrato', 0x6108: 'Cmd_Key', 0x6115: 'Cmd_Tie',
    0x611B: 'Cmd_DetuneOn', 0x6121: 'Cmd_DetuneOff', 0x6127: 'Cmd_PanCenter',
    0x612F: 'Cmd_PanLeft', 0x6137: 'Cmd_PanRight', 0x613F: 'Cmd_NoiseMode',
    0x6146: 'Cmd_Transpose', 0x6155: 'Cmd_OctaveUp', 0x6159: 'Cmd_OctaveDown',
    0x615B: 'AddToBaseNote', 0x6161: 'Cmd_Duty', 0x616E: 'Cmd_Wave', 0x617B: 'Cmd_Speed',
    0x618C: 'Cmd_Jump', 0x6192: 'Cmd_JumpAlt', 0x619D: 'Cmd_LoopStart', 0x61A6: 'Cmd_LoopEnd',
    0x61BB: 'Cmd_Call', 0x61D8: 'Cmd_Ret', 0x61D1: 'Cmd_SetStackPtr', 0x61E9: 'Cmd_End',
    0x61FF: 'SkipBytes3', 0x6206: 'SkipBytes2', 0x620D: 'SkipBytes1', 0x6212: 'SkipBytes',
    0x621D: 'SpeedTable', 0x6221: 'KeyTable',
    0x6281: 'UpdateEnvelopes', 0x6286: 'UpdateEnvelopes_Loop', 0x629A: 'UpdateEnvelopes_Read',
    0x62C0: 'UpdateEnvelopes_Next', 0x62CA: 'EnvPanTracks',
    0x62E6: 'UpdateCh3Gates', 0x62F3: 'Ch3GateCountdown',
    0x6300: 'UpdateVibratos', 0x6305: 'UpdateVibratos_Loop', 0x6312: 'UpdateVibratos_Read',
    0x631C: 'UpdateVibratos_Restart', 0x6331: 'UpdateVibratos_Next', 0x6338: 'RestartSlot',
    0x633F: 'UpdateOutput', 0x6346: 'UpdateOutput_Loop', 0x636F: 'UpdateOutput_Next',
    0x6380: 'OutputTrack', 0x6461: 'OutputTrack_Pan',
    0x6482: 'AddPeriodOffset', 0x648D: 'SubPeriodOffset', 0x6496: 'AddNoiseOffset',
    0x64B0: 'NoiseShiftTable', 0x64BE: 'CommitRegisters', 0x6515: 'CopyChangedRegs',
    0x6524: 'SilenceChannel', 0x6544: 'LoadWave', 0x6574: 'ReadJumpTarget',
    0x657C: 'GetSlotDataPtr', 0x6588: 'ResetSlotIndex', 0x658C: 'ReadSlotByte',
    0x6594: 'SetSlotValue', 0x659F: 'NextSlot', 0x65A6: 'JumpTable',
    0x65B2: 'AddWordIndex', 0x65BA: 'GetWordFromTable', 0x65C5: 'GetByteFromTable',
    0x65CC: 'AddByteIndex', 0x65D1: 'GetCurrentTrack', 0x65D8: 'GetTrackAddr',
    0x65DD: 'GetVolSlot', 0x65E2: 'GetPitchSlot', 0x65E7: 'GetVibSlot', 0x65EA: 'GetSlotFromTable',
    0x65F6: 'TrackAddrs', 0x6606: 'VolSlotAddrs', 0x6616: 'PitchSlotAddrs', 0x6626: 'VibSlotAddrs',
    0x6636: 'GetEnvPtr', 0x663F: 'ActivateSlot', 0x6647: 'FillMemory',
    0x664C: 'StopTrackSlots', 0x665F: 'GetShadowNRx1', 0x6663: 'GetShadowNRx2',
    0x6667: 'GetShadowNRx3', 0x666B: 'GetShadowNRx4', 0x666D: 'GetShadowReg',
    0x6683: 'ShadowRegAddrs', 0x668B: 'IsWaveChannel',
}

ROUTINE_COMMENTS = {
    0x5E80: 'Jump table at the start of the driver (the game calls these addresses)',
    0x5E89: 'Clear driver RAM and the sound registers, empty the sound queue',
    0x5EEA: 'a = sound id: put it in the 16-entry queue (no overflow check)',
    0x5F00: 'Called once per frame',
    0x5F13: 'Start one queued sound: for each (track, pointer) of its header, flags = $C0',
    0x5F46: 'Run the 8 tracks: start handling, duration countdown, event reading',
    0x5FA6: 'After a note (not rest, not tied): restart volume, pitch and vibrato envelopes',
    0x5FD8: 'Wave channel: copy the gate length (track +8) to the countdown (+F)',
    0x5FEA: 'Read events until a note, a rest or the end of the track',
    0x6281: 'Step the 14 volume / pitch envelope slots',
    0x62E6: 'Count down the wave-channel gate of tracks 2 and 6',
    0x6300: 'Step the 8 vibrato slots',
    0x633F: 'Build the register values of each channel (track ch, else track ch+4)',
    0x6380: 'Output one track to its channel shadow registers',
    0x64BE: 'Write NR51/NR50/NR52 and every shadow register that changed',
    0x6524: 'Shadow: NRx2 = 8, NRx4 = $80, last NRx4 = 0 (forces the write)',
    0x6544: 'Load wave (track +9) into wave RAM',
}

# instruction (RC1 address) whose 16-bit operand points at a data object
DATA_REFS = {
    0x5F27: 'sndtab', 0x5F5D: 'stacktab', 0x6006: 'lengths', 0x6039: 'periods',
    0x60F2: 'vibtab', 0x610A: 'KeyTable', 0x617E: 'SpeedTable', 0x62B0: 'EnvPanTracks',
    0x6385: 'ShadowRegAddrs', 0x642D: 'NoiseShiftTable', 0x6562: 'waves', 0x65D8: 'TrackAddrs',
    0x65DD: 'VolSlotAddrs', 0x65E2: 'PitchSlotAddrs', 0x65E7: 'VibSlotAddrs', 0x6636: 'envtab',
}
DATA_NAMES = {'sndtab': 'SoundTable', 'stacktab': 'StackTops', 'lengths': 'NoteLengths',
              'periods': 'PeriodTable', 'vibtab': 'VibratoTable', 'waves': 'WaveTable',
              'envtab': 'EnvelopeTable'}

RAM_SYMS = [  # (addr, size, name)
    (0xDC00, 0x80, 'wTracks'), (0xDC80, 0x70, 'wEnvSlots'), (0xDCF0, 0x40, 'wVibSlots'),
    (0xDD30, 1, 'wCurTrack'), (0xDD31, 1, 'wQueueRead'), (0xDD32, 1, 'wQueueWrite'),
    (0xDD33, 16, 'wQueue'), (0xDD43, 8, 'wTranspose'), (0xDD4B, 2, 'wShadowPtr'),
    (0xDD4D, 2, 'wCurTrackPtr'), (0xDD4F, 0x13, 'wNewRegs'), (0xDD62, 1, 'wNR51Acc'),
    (0xDD63, 1, 'wUnusedDD63'), (0xDD64, 0x15, 'wLastRegs'), (0xDD79, 0x100, 'wStacks'),
]
RAM_EXACT = {0xDD50: 'wNewCh1', 0xDD54: 'wNewCh2', 0xDD59: 'wNewCh3', 0xDD5D: 'wNewCh4',
             0xDD5C: 'wNewNR34', 0xDD71: 'wLastNR34'}
for i in range(1, 8):
    RAM_EXACT[0xDC00 + 16 * i] = f'wTrack{i}'
    RAM_EXACT[0xDCF0 + 8 * i] = f'wVibSlot{i}'
for i in range(1, 14):
    RAM_EXACT[0xDC80 + 8 * i] = f'wEnvSlot{i}'

HW = {0xFF10: 'rNR10', 0xFF11: 'rNR11', 0xFF12: 'rNR12', 0xFF13: 'rNR13', 0xFF14: 'rNR14',
      0xFF16: 'rNR21', 0xFF17: 'rNR22', 0xFF18: 'rNR23', 0xFF19: 'rNR24',
      0xFF1A: 'rNR30', 0xFF1B: 'rNR31', 0xFF1C: 'rNR32', 0xFF1D: 'rNR33', 0xFF1E: 'rNR34',
      0xFF20: 'rNR41', 0xFF21: 'rNR42', 0xFF22: 'rNR43', 0xFF23: 'rNR44',
      0xFF24: 'rNR50', 0xFF25: 'rNR51', 0xFF26: 'rNR52', 0xFF30: '_AUD3WAVERAM'}

RST_NOTE = {0: 'hl = de + 0', 8: 'hl = de + 1', 0x10: 'hl = de + 2', 0x18: 'hl = de + 3',
            0x20: 'hl = de + 4', 0x28: 'hl = de + 5', 0x30: 'hl = de + 6', 0x38: 'hl = de + 7'}

NOTE_NAMES = ['C_', 'Cs_', 'D_', 'Ds_', 'E_', 'F_', 'Fs_', 'G_', 'Gs_', 'A_', 'As_', 'B_',
              'C_HI', 'Cs_HI', 'D_HI']


def ram_name(a):
    if a in RAM_EXACT:
        return RAM_EXACT[a]
    for base, size, name in RAM_SYMS:
        if base <= a < base + size:
            return name if a == base else f'{name} + ${a - base:02X}'
    return None


class Gen:
    def __init__(self, key, rompath_):
        self.key = key
        self.g = g = GAMES[key]
        self.rom = Rom(rompath_)
        self.d = self.rom.d
        folder = os.path.dirname(os.path.abspath(rompath_))
        self.m = None if key == 'RC1' else addr_map(key, folder)
        e = g['base']
        self.code, _, self.jt = trace(self.d, 1, [e, e + 3, e + 6, g['jtab']], jtabs={g['jtab']: 32})
        self.labels = {}      # addr -> name
        self.objs = []        # (start, end, kind, info)

    def M(self, a):
        """RC1 code address -> this game's"""
        if self.key == 'RC1':
            return a
        return self.m[a]

    # ------------------------------------------------------------ layout
    def layout(self):
        g, r = self.g, self.rom
        for a, n in CODE_NAMES.items():
            try:
                self.labels[self.M(a)] = n
            except KeyError:
                pass
        # data refs from code operands
        refs = {}
        for a, kind in DATA_REFS.items():
            pc = self.M(a)
            n, m, info = self.code[pc]
            refs[kind] = info['imm16']
        # data tables inside the code area
        for kind, cnt, typ in (('SpeedTable', 4, 'db'), ('KeyTable', 0x60, 'db'),
                               ('EnvPanTracks', 14, 'dwram'), ('NoiseShiftTable', 14, 'db'),
                               ('TrackAddrs', 8, 'dwram'), ('VolSlotAddrs', 8, 'dwram'),
                               ('PitchSlotAddrs', 8, 'dwram'), ('VibSlotAddrs', 8, 'dwram'),
                               ('ShadowRegAddrs', 4, 'dwram')):
            a = refs[kind]
            size = cnt * (2 if typ == 'dwram' else 1)
            self.objs.append((a, a + size, typ, kind))
            self.labels[a] = kind
        jt = list(self.jt)[0]
        self.objs.append((jt, jt + 64, 'jumptable', None))
        a = refs['stacktab']
        self.objs.append((a, a + 16, 'dwram', 'StackTops'))
        self.labels[a] = 'StackTops'
        a = refs['lengths'] + 1
        self.objs.append((a, a + 48, 'lengths', None))
        self.labels[a] = 'NoteLengths'
        self.len_ref = refs['lengths']
        a = refs['periods']
        self.objs.append((a, a + 144, 'periods', None))
        self.labels[a] = 'PeriodTable'
        # envelope and vibrato pointer tables
        for kind, name, dname in (('envtab', 'EnvelopeTable', 'Env'), ('vibtab', 'VibratoTable', 'Vib')):
            t = refs[kind]
            ptrs = []
            a = t
            while not ptrs or a < min(ptrs):
                ptrs.append(r.w(a))
                a += 2
            self.objs.append((t, a, 'ptrtab', (dname, ptrs)))
            self.labels[t] = name
            for i, p in enumerate(ptrs):
                self.labels.setdefault(p, f'{dname}{i:02d}')
            setattr(self, kind + '_ptrs', ptrs)
            setattr(self, kind + '_end', a)
        # waves: up to the next object
        w = refs['waves']
        self.labels[w] = 'WaveTable'
        self.wave_start = w
        # sound table
        st = refs['sndtab']
        self.objs.append((st, st + 2 * g['nsnd'], 'sndtab', None))
        self.labels[st] = 'SoundTable'
        self.headers = sound_headers(r, g)
        self.track_ch = {}
        seen = {}
        targets = set()
        for i, h, tr, end in self.headers:
            self.labels.setdefault(h, f'Sound{i:02d}')
            self.objs.append((h, end, 'header', i))
            for t, p in tr:
                if p not in self.labels:
                    self.labels[p] = f'Sound{i:02d}_T{t}'
                self.track_ch.setdefault(p, t & 3)
                s, tg = parse_stream(r, p, seen)
                targets |= tg
        self.seen = seen
        self.targets = targets
        for a, bs in seen.items():
            if bs[0] == 0xFD:
                tgt = r.w(a + 1)
                if tgt not in self.labels:
                    self.labels[tgt] = f'Sub_{tgt:04X}'
        self.objs.sort()
        # wave table extent: up to next object
        nxt = min(o[0] for o in self.objs if o[0] > w)
        nw = (nxt - w) // 16
        self.objs.append((w, w + 16 * nw, 'waves', nw))
        self.objs.sort()
        # end of driver data
        end = self.data_end()
        self.end = end
        # bytes after the last referenced data: leftovers, emitted as db
        last = max([e for (s_, e, t, i) in self.objs] +
                   [a + len(b) for a, b in self.seen.items()])
        self.leftover = last if last < end else None

    def data_end(self):
        r = self.rom
        if self.key == 'RC2':
            return 0x7FF6
        if self.key == 'NT':
            return 0x7E93
        # RC1: leftover track bytes until the $FF padding
        a = 0x8000
        while r.b(a - 1) == 0xFF:
            a -= 1
        return a

    # --------------------------------------------------------------- emit
    def opnd(self, m, info, pc):
        """replace addresses in a mnemonic with symbols"""
        def rep(mm):
            v = int(mm.group(1), 16)
            if 0x4000 <= v < 0x8000:
                if v in self.labels:
                    return self.labels[v]
                if v == self.len_ref:
                    return 'NoteLengths - 1'
                return f'L_{v:04X}'
            if v >= 0xFF00 and v in HW:
                return HW[v]
            n = ram_name(v)
            if n:
                return n
            return mm.group(0)
        return re.sub(r'\$([0-9A-F]{4})', rep, m)

    def emit_code(self, out, pc):
        n, m, info = self.code[pc]
        k = info.get('kind')
        if k == 'rst':
            out.append(f'\trst ${info["target"]:02X} ; {RST_NOTE[info["target"]]}')
            return n
        mm = self.opnd(m, info, pc)
        if mm.startswith('ldh'):
            mm = re.sub(r'\$(FF[0-9A-F]{2})', lambda x: HW.get(int(x.group(1), 16), x.group(0)), mm)
        out.append('\t' + mm)
        return n

    def local_label(self, a):
        return f'.l{a:04X}'

    def emit(self):
        r = self.rom
        g = self.g
        out = []
        # collect jump targets in code that have no name
        for pc, (n, m, info) in self.code.items():
            t = info.get('target')
            if t is not None and 0x4000 <= t < 0x8000 and t not in self.labels:
                self.labels[t] = f'L_{t:04X}'
        # track-data branch targets without names -> parent.local, resolved by address order
        if self.key != 'RC1':
            inv = {v: k for k, v in self.m.items()}
        a = g['base']
        if not hasattr(self, 'local_set'):
            local_targets = {t for t in self.targets if t not in self.labels}
            # assign parent names for locals
            glob = sorted(self.labels)
            import bisect
            for t in local_targets:
                i = bisect.bisect_right(glob, t) - 1
                p = self.labels[glob[i]]
                self.labels[t] = f'{p}.l{t:04X}'
            self.local_set = local_targets

        regions = self.regions()
        while a < self.end:
            if a == self.leftover:
                out.append('')
                out.append('; Leftover bytes after the last referenced data. They look like the end of')
                out.append('; older track data and are never read by the driver.')
                out.append('Leftover:')
                while a < self.end:
                    n = min(16, self.end - a)
                    out.append('\tdb ' + ', '.join(f'${r.b(x):02X}' for x in range(a, a + n)))
                    a += n
                break
            name = self.labels.get(a)
            rc1a = a if self.key == 'RC1' else inv.get(a)
            if name:
                if a in self.local_set:
                    out.append(name[name.index('.'):] + ':')
                else:
                    if rc1a in ROUTINE_COMMENTS and a in self.code:
                        out.append('')
                        out.append('; ' + ROUTINE_COMMENTS[rc1a])
                    out.append(f'{name}:' + (':' if name in ('SoundUpdate', 'SoundPlay', 'SoundInit') else ''))
            if a in self.code:
                a += self.emit_code(out, a)
                continue
            reg = regions(a)
            a = reg(out, a)
        return out

    # data region dispatcher
    def regions(self):
        objs = sorted(self.objs, key=lambda o: o[0])
        starts = {o[0]: o for o in objs}
        r = self.rom

        def next_boundary(a):
            c = [o[0] for o in objs if o[0] > a] + [self.end]
            if self.leftover:
                c.append(self.leftover if self.leftover > a else self.end)
            c += [p for p in self.code if p > a]
            return min(c)

        def lbl_or_hex(v):
            if v in self.labels:
                return self.labels[v]
            return f'${v:04X}'

        def emit_obj(out, a):
            o = starts.get(a)
            if o:
                s, e, typ, info = o
                if typ == 'db':
                    vals = [r.b(x) for x in range(s, e)]
                    for i in range(0, len(vals), 16):
                        out.append('\tdb ' + ', '.join(f'${v:02X}' for v in vals[i:i + 16]))
                    return e
                if typ == 'dwram':
                    vals = [r.w(x) for x in range(s, e, 2)]
                    out.append('\tdw ' + ', '.join(ram_name(v) or f'${v:04X}' for v in vals))
                    return e
                if typ == 'jumptable':
                    vals = [r.w(x) for x in range(s, e, 2)]
                    for i in range(0, 32, 4):
                        out.append('\tdw ' + ', '.join(self.labels[v] for v in vals[i:i + 4])
                                   + f' ; ${0xE0 + i:02X}-${0xE3 + i:02X}')
                    return e
                if typ == 'lengths':
                    for b in range(4):
                        vals = [r.b(s + 12 * b + i) for i in range(12)]
                        out.append('\tdb ' + ', '.join(f'{v:3d}' for v in vals) + f' ; speed {b}: lengths 1-12')
                    return e
                if typ == 'periods':
                    for oc in range(6):
                        vals = [r.w(s + 24 * oc + 2 * i) for i in range(12)]
                        out.append('\tdw ' + ', '.join(f'${v:03X}' for v in vals) + f' ; octave {oc}')
                    return e
                if typ == 'waves':
                    for i in range(info):
                        vals = [r.b(s + 16 * i + k) for k in range(16)]
                        out.append('\tdb ' + ', '.join(f'${v:02X}' for v in vals) + f' ; wave {i}')
                    return e
                if typ == 'ptrtab':
                    dname, ptrs = info
                    for i in range(0, len(ptrs), 8):
                        out.append('\tdw ' + ', '.join(self.labels[p] for p in ptrs[i:i + 8]))
                    return e
                if typ == 'sndtab':
                    hs = [r.w(x) for x in range(s, e, 2)]
                    for i in range(0, len(hs), 8):
                        out.append('\tdw ' + ', '.join(self.labels[p] for p in hs[i:i + 8]))
                    return e
                if typ == 'header':
                    for x in range(s, e - 1, 3):
                        out.append(f'\tsound_track {r.b(x)}, {self.labels[r.w(x + 1)]}')
                    out.append('\tsound_end')
                    return e
            return None

        def handler(a):
            def h(out, a):
                e = emit_obj(out, a)
                if e is not None:
                    return e
                nb = next_boundary(a)
                kind = self.kind_at(a)
                if kind == 'env':
                    return self.emit_env(out, a, nb)
                if kind == 'vib':
                    return self.emit_vib(out, a, nb)
                return self.emit_track(out, a, nb)
            return h
        return handler

    def kind_at(self, a):
        # data between pointer tables and the next table: env / vib data
        cand = [(self.envtab_end, 'env'), (self.vibtab_end, 'vib')]
        best = None
        for s, k in cand:
            if s <= a and (best is None or s > best[0]):
                best = (s, k)
        # anything after the sound table belongs to tracks
        st = self.g['sndtab']
        if a >= st + 2 * self.g['nsnd'] and (best is None or best[0] < st):
            return 'track'
        if best is None:
            return 'track'
        # is there a table between best start and a?
        for o in self.objs:
            if best[0] <= o[0] <= a and o[2] not in ('header',):
                return 'track' if o[2] == 'sndtab' else 'other'
        return best[1]

    def emit_env(self, out, a, nb):
        r = self.rom
        if a not in self.labels:
            out.append(f'Env_{a:04X}: ; not referenced')
        while a < nb:
            v = r.b(a)
            if v == 0xFF:
                out.append('\tenv_end')
                return a + 1
            if a + 1 >= nb:
                out.append(f'\tdb ${v:02X}')
                return a + 1
            if v == 0x80:
                out.append(f'\tenv_pan {r.b(a + 1)}')
            else:
                out.append(f'\tenv ${v:02X}, {r.b(a + 1)}')
            a += 2
            if a in self.labels or a in set(self.envtab_ptrs):
                return a
        return a

    def emit_vib(self, out, a, nb):
        r = self.rom
        if a not in self.labels:
            out.append(f'Vib_{a:04X}: ; not referenced')
        h = r.b(a)
        out.append(f'\tvib_delay {h & 0x7F}' if h & 0x80 else f'\tvib_header ${h:02X}')
        a += 1
        while a < nb:
            v = r.b(a)
            if v == 0xFF:
                out.append('\tvib_loop')
                return a + 1
            out.append(f'\tvib ${v:02X}, {r.b(a + 1)}')
            a += 2
        return a

    def emit_track(self, out, a, nb):
        """decode track events from a up to the next label / object boundary"""
        r = self.rom
        first = True
        while a < nb:
            if not first and a in self.labels:
                return a
            first = False
            op = r.b(a)
            n = ev_len(op)
            if a + n > nb:
                out.append('\tdb ' + ', '.join(f'${r.b(x):02X}' for x in range(a, nb)) + ' ; not reached')
                return nb
            line = self.fmt_event(a, op)
            if a not in self.seen:
                line += ' ; not reached'
            out.append('\t' + line)
            a += n
        return a

    def fmt_event(self, a, op):
        r = self.rom
        p1 = r.b(a + 1)
        w = r.w(a + 1)
        def L(v):
            if v in self.labels:
                return self.labels[v]
            if self.g['base'] <= v < (self.leftover or self.end):
                self.missing.add((v, op))
            return f'${v:04X}'
        ch = self.chan_of(a)
        if op == 0:
            return 'snd_nop'
        if op < 0xD0:
            ln, nt = op >> 4, op & 15
            if nt == 15:
                return f'rest {ln}'
            if ch == 3:
                return f'noise {ln}, {nt}'
            return f'note {ln}, {NOTE_NAMES[nt]}'
        if op < 0xE0:
            return f'volume {op & 15}'
        if op == 0xE0:
            q = r.b(a + 2)
            return f'envelope {p1}, {"NONE" if q == 0xFF else q}'
        if op == 0xE1:
            return 'vibrato_off' if p1 == 0xFF else f'vibrato {p1}'
        if op == 0xE2:
            return f'key {p1 >> 4}, {p1 & 15}'
        simple = {0xE3: 'tie', 0xE4: 'detune_on', 0xE5: 'detune_off', 0xE6: 'pan_center',
                  0xE7: 'pan_left', 0xE8: 'pan_right', 0xEB: 'octave_up', 0xEC: 'octave_down',
                  0xFE: 'snd_ret', 0xFF: 'end_track'}
        if op in simple:
            return simple[op]
        if op == 0xE9:
            return f'noise_mode ${p1:02X}'
        if op == 0xEA:
            if p1 == 0x80:
                return 'db $EA, $80 ; transpose -0'
            return f'transpose {-(p1 & 0x7F) if p1 & 0x80 else p1}'
        if op in (0xED, 0xEE, 0xEF):
            return f'db ${op:02X} ; no-op'
        if op <= 0xF3:
            return f'duty {op & 3}'
        if op == 0xF4:
            return f'wave {p1}'
        if op <= 0xF8:
            return f'speed {op - 0xF5}'
        if op == 0xF9:
            return f'snd_jump {L(w)}'
        if op == 0xFA:
            return f'snd_jump_alt {L(w)}'
        if op == 0xFB:
            return f'loop_start {p1}'
        if op == 0xFC:
            if r.b(w) != 0xFB:
                return f'loop_end {L(w)} ; target is not a loop_start: the loop never ends'
            return f'loop_end {L(w)}'
        if op == 0xFD:
            return f'snd_call {L(w)}'
        raise ValueError(op)

    def chan_of(self, a):
        # channel of the track data at a: entry point at or before a
        best = None
        for p, ch in self.track_ch.items():
            if p <= a and (best is None or p > best[0]):
                best = (p, ch)
        if best is None:
            return 0
        # a subroutine label after the entry? use the first caller's channel if known
        return self._sub_ch.get(self._sub_of(a), best[1]) if hasattr(self, '_sub_ch') else best[1]

    def compute_sub_channels(self):
        """channel for each subroutine: from the tracks that call it"""
        r = self.rom
        self._subs = sorted(a for a, n in self.labels.items() if n.startswith('Sub_'))
        self._sub_ch = {}
        for i, h, tr, end in self.headers:
            for t, p in tr:
                seen = {}
                parse_stream(r, p, seen)
                for a, bs in seen.items():
                    if bs[0] == 0xFD:
                        self._sub_ch.setdefault(r.w(a + 1), t & 3)
        # nested calls inherit
        for _ in range(4):
            for s in list(self._sub_ch):
                seen = {}
                parse_stream(r, s, seen)
                for a, bs in seen.items():
                    if bs[0] == 0xFD:
                        self._sub_ch.setdefault(r.w(a + 1), self._sub_ch[s])

    def _sub_of(self, a):
        import bisect
        entries = sorted(set(self._subs) | set(self.track_ch))
        i = bisect.bisect_right(entries, a) - 1
        if i < 0:
            return None
        e = entries[i]
        return e if e in self._sub_ch else None


HEADER = """; NMK sound driver — {title}
; ROM bank 1, ${base:04X}-${end:04X}. Generated by tools\\gen_nmk.py from "{rom}".
; Assemble: rgbasm -o {short}.o {short}_sound.asm ; rgblink -o {short}.gb {short}.o
; The driver uses the RST vectors of ROM bank 0 ($00-$38: "ld hl,n / add hl,de / ret",
; i.e. rst $n*8 gives hl = de + n). They are not part of this file.
"""

TITLES = {'RC1': "Rolan's Curse (U)", 'NT': 'Ninja Taro (U)', 'RC2': "Rolan's Curse II (U)"}


def main():
    key, rom, outp = sys.argv[1:4]
    gen = Gen(key, rom)
    gen.layout()
    gen.compute_sub_channels()
    gen.missing = set()
    body = gen.emit()
    if gen.missing:   # branch targets that only unreached data points at
        for v, op in gen.missing:
            gen.labels[v] = f'Sub_{v:04X}' if op == 0xFD else f'Unused_{v:04X}'
        gen.missing = set()
        body = gen.emit()
    g = gen.g
    hdr = HEADER.format(title=TITLES[key], base=g['base'], end=gen.end - 1, rom=g['rom'],
                        short=key)
    lines = [hdr, f'DEF NMK_VERSION EQU {g["version"]}', 'INCLUDE "nmk_sound.inc"', 'INCLUDE "nmk_ram.inc"', '',
             f'SECTION "NMK sound driver", ROMX[${g["base"]:04X}], BANK[1]', '']
    lines += body
    open(outp, 'w', newline='\n').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
