"""Generate an RGBDS disassembly of the Probe sound bank of MK2 / Jelly Boy / Pagemaster.
usage: gen_probe.py MK2|JB|PM rom out.asm   (also writes <game>_ram.inc next to out.asm)"""
import sys, os, re
sys.path.insert(0, os.path.dirname(__file__))
from sm83 import decode
from gbtrace import trace
from probefmt import parse_track

NOTE_NAMES = ['C_', 'Cs', 'D_', 'Ds', 'E_', 'F_', 'Fs', 'G_', 'Gs', 'A_', 'As', 'B_']


def note_name(n):
    o = n // 12 - 1
    return NOTE_NAMES[n % 12] + (str(o) if o >= 0 else 'm1')


HW = {0xFF10: 'rNR10', 0xFF11: 'rNR11', 0xFF12: 'rNR12', 0xFF13: 'rNR13', 0xFF14: 'rNR14',
      0xFF16: 'rNR21', 0xFF17: 'rNR22', 0xFF18: 'rNR23', 0xFF19: 'rNR24', 0xFF1A: 'rNR30',
      0xFF1B: 'rNR31', 0xFF1C: 'rNR32', 0xFF1D: 'rNR33', 0xFF1E: 'rNR34', 0xFF20: 'rNR41',
      0xFF21: 'rNR42', 0xFF22: 'rNR43', 0xFF23: 'rNR44', 0xFF24: 'rNR50', 0xFF25: 'rNR51', 0xFF26: 'rNR52'}
HRAM = [(0xFF8A, 'hTrkFlags', 1), (0xFF8B, 'hTrkProgram', 1), (0xFF8C, 'hTrkId', 1), (0xFF8D, 'hTrkPriority', 1),
        (0xFF8F, 'hNote', 1), (0xFF90, 'hVelocity', 1), (0xFF91, 'hGate', 2)]

# ---------------------------------------------------------------- per-version configuration
COMMON_RAM = [(0xDEF0, 'wMusicVolume', 1, 'master volume for music tracks (init $BF)'),
              (0xDEF1, 'wSfxVolume', 1, 'master volume for sound-effect tracks (init $FF)'),
              (0xDEF2, 'wSoundOn', 1, '1 = sequencer runs; 0 = paused (SoundPause toggles)'),
              (0xDEF3, 'wStartFlags', 1, 'flags given to started tracks: $10 = music, 0 = sfx')]

RAM_JB = COMMON_RAM + [
    (0xDEF4, 'wTempo', 2, 'ticks per frame * 256 (TempoFromBpm)'),
    (0xDEF6, 'wTempoAcc', 2, 'accumulator; high byte = ticks to run this frame'),
    (0xDEF8, 'wTempo2', 2, 'second tempo (tracks with flag bit 1, init 255 BPM)'),
    (0xDEFA, 'wTempo2Acc', 2, ''),
]
for ch, b in ((1, 0xDEFC), (2, 0xDF0B)):
    RAM_JB += [(b, 'wCh%dPriority' % ch, 1, ''), (b + 1, 'wCh%dOwner' % ch, 1, 'track id'),
               (b + 2, 'wCh%dGate' % ch, 2, 'counts up to 0 (frames)'), (b + 4, 'wCh%dState' % ch, 1, '0 off, 1 release, 2 hold, 3 attack'),
               (b + 5, 'wCh%dTimer' % ch, 1, ''), (b + 6, 'wCh%dVolume' % ch, 1, ''), (b + 7, 'wCh%dAttack' % ch, 1, ''),
               (b + 8, 'wCh%dTarget' % ch, 1, 'peak volume'), (b + 9, 'wCh%dEnvelope' % ch, 1, 'instrument byte 2'),
               (b + 10, 'wCh%dPitch' % ch, 2, 'fraction, note'), (b + 12, 'wCh%dLfo' % ch, 1, ''),
               (b + 13, 'wCh%dLfoTimer' % ch, 1, ''), (b + 14, 'wCh%dPeriodHi' % ch, 1, '')]
RAM_JB += [(0xDF1B, 'wCh3Priority', 1, ''), (0xDF1C, 'wCh3Owner', 1, ''), (0xDF1D, 'wCh3Gate', 2, ''),
           (0xDF1F, 'wCh3State', 1, ''), (0xDF20, 'wCh3Timer', 1, ''), (0xDF21, 'wCh3Volume', 1, ''),
           (0xDF22, 'wCh3Attack', 1, ''), (0xDF23, 'wCh3Target', 1, ''), (0xDF24, 'wCh3Unused', 1, 'never used'),
           (0xDF25, 'wCh3Envelope', 1, ''), (0xDF26, 'wCh3Pitch', 2, ''), (0xDF28, 'wCh3Lfo', 1, ''),
           (0xDF29, 'wCh3LfoTimer', 1, ''), (0xDF2A, 'wCh3Wave', 1, 'instrument byte 3 last loaded'),
           (0xDF2B, 'wCh4Priority', 1, ''), (0xDF2C, 'wCh4Owner', 1, 'never written (bug), stays 0'),
           (0xDF2D, 'wCh4Gate', 2, ''), (0xDF2F, 'wCh4State', 1, ''), (0xDF30, 'wCh4Timer', 1, ''),
           (0xDF31, 'wCh4Volume', 1, ''), (0xDF32, 'wCh4Attack', 1, ''), (0xDF33, 'wCh4Target', 1, ''),
           (0xDF34, 'wCh4Envelope', 1, '')]

RAM_MK2 = COMMON_RAM + [(0xDEF4, 'wPitchBend', 16, '8 words, one per track id ($FD)'),
                        (0xDF04, 'wTempo', 2, ''), (0xDF06, 'wTempoAcc', 2, ''),
                        (0xDF08, 'wTempo2', 2, ''), (0xDF0A, 'wTempo2Acc', 2, '')]
for ch, b in ((1, 0xDF0C), (2, 0xDF19), (3, 0xDF27)):
    RAM_MK2 += [(b, 'wCh%dVelocity' % ch, 1, ''), (b + 1, 'wCh%dState' % ch, 1, 'bit 0-2: phase'),
                (b + 2, 'wCh%dPriority' % ch, 1, ''), (b + 3, 'wCh%dOwner' % ch, 1, ''),
                (b + 4, 'wCh%dProgram' % ch, 1, ''), (b + 5, 'wCh%dLevel' % ch, 1, 'envelope 0-255'),
                (b + 6, 'wCh%dLastVol' % ch, 1, 'last volume written'), (b + 7, 'wCh%dLfo' % ch, 1, ''),
                (b + 8, 'wCh%dLfoTimer' % ch, 1, ''), (b + 9, 'wCh%dGate' % ch, 2, 'counts up to 0 (ticks)'),
                (b + 11, 'wCh%dPitch' % ch, 2, '')]
RAM_MK2 += [(0xDF26, 'wCh3Wave', 1, ''), (0xDF34, 'wCh4Timer', 1, 'frames until noise is cut'),
            (0xDF35, 'wCh4Priority', 1, ''), (0xDF36, 'wCh4Owner', 1, '')]

NAMES_JB = {0x4017: 'SoundUpdate', 0x4097: 'TempoFromBpm', 0x40A4: 'Multiply', 0x40B3: 'GateTable',
            0x40CB: 'StartTrack', 0x4117: 'TrackTick', 0x4154: 'TrackEvents', 0x415A: 'EvGate', 0x4195: 'ReadEvent',
            0x41E9: 'EvVelocityOn', 0x41F3: 'EvVelocityOff', 0x41FD: 'EvUseTempo2', 0x4207: 'EvMode',
            0x423B: 'EvLoop', 0x425A: 'EvEndLoop', 0x4286: 'EvPriority', 0x428B: 'EvProgram', 0x4290: 'EvNote',
            0x42DC: 'ReadDelta', 0x42FA: 'EvTempo2', 0x4314: 'EvTempo', 0x432E: 'ReleaseTrackChannels',
            0x4371: 'SoundPlaySfx', 0x4379: 'SoundPlayMusic', 0x4383: 'StartSong', 0x43A8: 'SoundStopMusic',
            0x43C3: 'SoundPause', 0x43E7: 'Ch1NoteOn', 0x44A2: 'Ch1Gate', 0x44CC: 'Ch1Update', 0x4591: 'Ch2NoteOn',
            0x464C: 'Ch2Gate', 0x4676: 'Ch2Update', 0x473B: 'WaveTable', 0x477B: 'Ch3NoteOn', 0x4856: 'Ch3Gate',
            0x4870: 'Ch3Update', 0x493A: 'Ch4NoteOn', 0x49B8: 'Ch4Gate', 0x49DF: 'Ch4Update', 0x4A4B: 'PeriodTable',
            0x4AF5: 'NoteToPeriod', 0x4B19: 'NoteOn', 0x4BBB: 'SoundInit'}
NAMES_MK2 = {0x4017: 'SoundUpdate', 0x408A: 'AdvanceTempo', 0x40B1: 'TempoFromBpm', 0x40BE: 'Multiply',
             0x40CD: 'GateTable', 0x40E5: 'StartTrack', 0x4132: 'TrackTick', 0x4171: 'TrackEvents', 0x4177: 'EvGate',
             0x41B2: 'ReadEvent', 0x4204: 'EvVelocityOn', 0x420E: 'EvVelocityOff', 0x4218: 'EvUseTempo2',
             0x4222: 'EvMode', 0x4256: 'EvPitchBend', 0x426F: 'EvPriority', 0x4275: 'EvProgram', 0x427B: 'EvLoop',
             0x429A: 'EvEndLoop', 0x42C7: 'EvNote', 0x436B: 'ReadDelta', 0x4389: 'EvTempo2', 0x43A4: 'EvTempo',
             0x43BF: 'ReleaseTrackChannels', 0x4403: 'SoundPlaySfx', 0x440B: 'SoundPlayMusic', 0x4415: 'StartSong',
             0x443A: 'SoundStopMusic', 0x4455: 'SoundPause', 0x4479: 'Ch1NoteOn', 0x44CA: 'Ch1Update',
             0x45E3: 'Ch2NoteOn', 0x4634: 'Ch2Update', 0x474D: 'WaveTable', 0x478D: 'Ch3NoteOn', 0x480C: 'Ch3Update',
             0x4928: 'Ch4Update', 0x4937: 'PeriodTable', 0x49DF: 'NoteToPeriod', 0x4A04: 'GetInstrument',
             0x4A12: 'ToneNoteOn', 0x4AF1: 'SoundInit'}

GAMES = {
    'JB': dict(title='Jelly Boy (U)', bank=0x02, ver='jb', names=NAMES_JB, ram=RAM_JB, slot0=0xDF35, slot=0x18,
               code_end=0x4C1D, lfo_time=(0x4C1D, 5), lfo_step=(0x4C45, 5), instr=(0x4C95, 28), drum=None,
               periods=(0x4A4B, 85), song_table=(0x7EE6, 39), music=12, gate_tab=0x40B3, wave=0x473B),
    'PM': dict(title='The Pagemaster (E)', bank=0x0A, ver='jb', names=NAMES_JB, ram=RAM_JB, slot0=0xDF35, slot=0x18,
               code_end=0x4C2C, lfo_time=(0x4C2C, 9), lfo_step=(0x4C74, 9), instr=(0x4D04, 31), drum=None,
               periods=(0x4A4B, 85), song_table=(0x7F76, 37), music=13, gate_tab=0x40B3, wave=0x473B),
    'MK2': dict(title='Mortal Kombat II (U)', bank=0x0F, ver='mk2', names=NAMES_MK2, ram=RAM_MK2, slot0=0xDF37,
                slot=0x19, code_end=0x4B59, lfo_time=(0x4BB9, 6), lfo_step=(0x4B59, 6), instr=(0x4C04, 42),
                drum=(0x4BE9, 27), periods=(0x4937, 84), song_table=(0x5E1D, 29), music=5, gate_tab=0x40CD,
                wave=0x474D),
}
TRK_FIELDS_JB = ['TRK_FLAGS', 'TRK_PROGRAM', 'TRK_PRIORITY', 'TRK_ID', 'TRK_TIMER', 'TRK_TIMER+1', 'TRK_PTR',
                 'TRK_PTR+1', 'TRK_GATE', 'TRK_GATE+1', 'TRK_SP', 'TRK_SP+1']
TRK_FIELDS_MK2 = ['TRK_FLAGS', 'TRK_PROGRAM', 'TRK_PRIORITY', 'TRK_ID', 'TRK_UNUSED', 'TRK_TIMER', 'TRK_TIMER+1',
                  'TRK_PTR', 'TRK_PTR+1', 'TRK_GATE', 'TRK_GATE+1', 'TRK_SP', 'TRK_SP+1']


COMMENTS = {
    'SoundUpdate': 'Called once per frame: advance both tempo accumulators, run the 8 tracks, then update the 4 channels.',
    'AdvanceTempo': 'wTempoAcc += wTempo, wTempo2Acc += wTempo2; the high bytes are the ticks to run this frame.',
    'TempoFromBpm': 'a = BPM -> hl = a * $1B4 / 256 (ticks per frame * 256 at 96 ticks per quarter note).',
    'Multiply': 'hl = a * de (16 bit).',
    'StartTrack': 'de = track data: take the first free slot, read the start delay, reset the loop stack.',
    'TrackTick': 'hl = slot: run ticks*4 delta units of one track, processing events when its timer reaches 0.',
    'TrackEvents': 'Process events until a non-zero delta; returns de = -delta.',
    'EvGate': '$90-$9E: gate from GateTable; $9F n: gate = n / 4. No delta follows.',
    'ReadEvent': 'Event dispatch.',
    'EvNote': '$00-$7F: note [velocity] delta.',
    'ReadDelta': 'Read a 1- or 2-byte delta; 0 continues with the next event.',
    'ReleaseTrackChannels': 'hl = slot: silence and free every channel owned by this track.',
    'SoundPlaySfx': 'a = song number: start its tracks as sound effects.',
    'SoundPlayMusic': 'a = song number: stop the music tracks, start its tracks as music.',
    'StartSong': 'a = song number: start every track listed in its header.',
    'SoundStopMusic': 'Stop all music tracks and free their channels.',
    'SoundPause': 'Toggle wSoundOn. When pausing: stop all sound effects, silence every channel.',
    'NoteOn': 'a = program: pick a channel (noise, or ch1/ch2/ch3 for tone instruments) and start the note.',
    'ToneNoteOn': 'Channel choice for tone instruments (ch1/ch2/ch3).',
    'GetInstrument': 'a = program -> hl = Instruments + a * 10.',
    'NoteToPeriod': 'Pitch (note, fraction) -> de = period, interpolated in PeriodTable.',
    'SoundInit': 'Reset the APU and the driver.',
    'WaveTable': '4 waves of 32 samples.',
}


class Gen:
    def __init__(self, tag, rom):
        self.tag = tag
        self.g = GAMES[tag]
        self.d = rom
        self.base = self.g['bank'] * 0x4000 - 0x4000
        self.out = []

    def b(self, a):
        return self.d[self.base + a]

    def w(self, a):
        return self.b(a) | self.b(a + 1) << 8

    # ---------------- symbols
    def ram_sym(self, a):
        g = self.g
        s0, sz = g['slot0'], g['slot']
        if s0 <= a < s0 + 8 * sz:
            n, k = divmod(a - s0, sz)
            f = TRK_FIELDS_JB if g['ver'] == 'jb' else TRK_FIELDS_MK2
            fld = f[k] if k < len(f) else 'TRK_STACK+%d' % (k - len(f))
            return 'wTrack%d+%s' % (n, fld) if k else 'wTrack%d' % n
        for ad, nm, size, _ in g['ram']:
            if ad <= a < ad + size:
                return nm if a == ad else '%s+%d' % (nm, a - ad)
        for ad, nm, size in HRAM:
            if ad <= a < ad + size:
                return nm if a == ad else '%s+%d' % (nm, a - ad)
        if a in HW:
            return HW[a]
        return None

    def rom_label(self, a):
        return self.labels.get(a)

    def sym(self, a, cur=None):
        if 0x4000 <= a < 0x8000:
            l = self.labels.get(a)
            if l:
                if l.startswith('.'):
                    par = self.parent_of(a)
                    return l if par == cur else par + l
                return l
            return '$%04X' % a
        s = self.ram_sym(a)
        return s if s else '$%04X' % a

    def parent_of(self, a):
        best = None
        for x in self.globals:
            if x <= a:
                best = x
        return self.labels[best]

    # ---------------- code
    def gen_code(self):
        g = self.g
        code, refs = trace(self.d, g['bank'], [0x4008, 0x400B, 0x400E, 0x4011, 0x4014, 0x4017], 0x4000, g['code_end'])
        self.code = code
        self.labels = dict(g['names'])
        self.labels.update({g['lfo_time'][0]: 'LfoTimeTable', g['lfo_step'][0]: 'LfoStepTable',
                            g['instr'][0]: 'Instruments', g['song_table'][0]: 'SongTable'})
        if g['drum']:
            self.labels[g['drum'][0]] = 'DrumMap'
        else:
            # JB/PM: drum-map pointer refers into other data (drum mode unused)
            pass
        self.globals = sorted(a for a, n in self.labels.items() if not n.startswith('.'))
        for t in refs:
            if 0x4000 <= t < g['code_end'] and t not in self.labels:
                self.labels[t] = '.l%04X' % t
        o = self.out
        o.append('\tdb "(C)Probe"\n')
        o.append('\n; jump table: the game calls these with the bank mapped\n')
        pc = 0x4008
        cur = None
        tables = {g['gate_tab']: ('gate', 24), g['wave']: ('wave', 64), g['periods'][0]: ('per', g['periods'][1] * 2)}
        while pc < g['code_end']:
            if pc in tables:
                kind, n = tables[pc]
                if self.labels[pc] in COMMENTS:
                    o.append('\n; ' + COMMENTS[self.labels[pc]])
                o.append('\n%s:\n' % self.labels[pc])
                cur = self.labels[pc]
                self.emit_table(kind, pc, n)
                pc += n
                continue
            if pc not in code:
                s = pc
                while pc < g['code_end'] and pc not in code and pc not in tables:
                    pc += 1
                o.append('\tdb ' + ', '.join('$%02X' % self.b(x) for x in range(s, pc)) + ' ; unreferenced\n')
                continue
            if pc in self.labels:
                l = self.labels[pc]
                if not l.startswith('.'):
                    if l in COMMENTS:
                        o.append('\n; ' + COMMENTS[l])
                    o.append('\n%s:\n' % l)
                    cur = l
                else:
                    o.append('%s:\n' % l)
            l, m, k, t = decode(self.d, self.base + pc, pc)
            txt = self.operand(pc, l, m, k, t, cur)
            if k == 'imm16' and txt.endswith('$%04X' % t) and 0x4000 <= t < 0x8000:
                txt += ' ; no drum map here: this address is inside other data (drum mode is not used in this game)'
            o.append('\t%s\n' % txt)
            pc += l

    def operand(self, pc, l, m, k, t, cur):
        if '%s' in m:
            m = m % self.sym(t, cur)
        if k == 'imm16':
            s = self.sym(t, cur)
            if t < 0x4000 or (0x4000 <= t < 0x8000 and not self.labels.get(t)) or s.startswith('$'):
                s = '$%04X' % t
            m = re.sub(r'\$[0-9A-F]{4}$', s, m)
        if k in ('ldh_w', 'ldh_r'):
            s = self.ram_sym(t) or HW.get(t)
            m = m.replace('$%04X' % t, s)
        m = re.sub(r'^(\w+) ', lambda x: x.group(1) + ' ', m)
        m = m.replace(',', ', ')
        if m.startswith('jp ') and k in ('jp', 'jp_cond') and False:
            pass
        return m

    def emit_table(self, kind, a, n):
        o = self.out
        if kind == 'gate':
            vals = [self.w(a + 2 * i) for i in range(n // 2)]
            unit = 'ticks (24 per quarter note)' if self.g['ver'] == 'mk2' else 'updates (counted per SoundUpdate call, not per tick)'
            o.append('; note length (gate) for commands $90-$9B, negative, in %s\n' % unit)
            o.append('\tdw ' + ', '.join('-%d' % (0x10000 - v) for v in vals) + '\n')
        elif kind == 'wave':
            for i in range(4):
                o.append('\tdb ' + ', '.join('$%02X' % self.b(a + 16 * i + j) for j in range(16)) +
                         ' ; wave %d (instrument byte 3 = $%02X)\n' % (i, i << 6))
        elif kind == 'per':
            o.append('; 11-bit periods; NoteToPeriod interpolates between entries with the pitch fraction\n')
            cnt = n // 2
            first = 0x23 if self.g['ver'] == 'jb' else 0x24
            for i in range(0, cnt, 6):
                vals = [self.w(a + 2 * j) for j in range(i, min(cnt, i + 6))]
                o.append('\tdw ' + ', '.join('$%03X' % v for v in vals) +
                         ' ; %s-%s\n' % (note_name(first + i), note_name(first + i + len(vals) - 1)))

    # ---------------- data
    def gen_data(self):
        g = self.g
        o = self.out
        order = []
        for key, nm in (('lfo_time', 'LfoTimeTable'), ('lfo_step', 'LfoStepTable'), ('drum', 'DrumMap'), ('instr', 'Instruments')):
            if g[key]:
                order.append((g[key][0], key))
        order.sort()
        for a, key in order:
            if key == 'lfo_time':
                o.append('\nLfoTimeTable: ; frames per LFO phase (8 phases per LFO, index = LFO byte / 2)\n')
                for k in range(g['lfo_time'][1]):
                    o.append('\tdb ' + ', '.join('%d' % self.b(a + 8 * k + j) for j in range(8)) + ' ; LFO $%X0\n' % k)
            elif key == 'lfo_step':
                o.append('\nLfoStepTable: ; pitch change per frame in 1/256 semitone (index = LFO byte)\n')
                for k in range(g['lfo_step'][1]):
                    vals = [self.w(a + 16 * k + 2 * j) for j in range(8)]
                    o.append('\tdw ' + ', '.join(str(v - 0x10000 if v & 0x8000 else v) for v in vals) + ' ; LFO $%X0\n' % k)
            elif key == 'drum':
                o.append('\nDrumMap: ; drum mode: program for notes $40, $41, ...\n')
                n = g['drum'][1]
                o.append('\tdb ' + ', '.join('%d' % self.b(a + j) for j in range(n)) + '\n')
            elif key == 'instr':
                self.gen_instruments(a, g['instr'][1])
        self.gen_songs()

    def gen_instruments(self, a, n):
        o = self.out
        o.append('\nInstruments:\n')
        if self.g['ver'] == 'jb':
            o.append('; tone:  instr_tone  volume, attack, envelope, duty/wave, transpose, lfo\n')
            o.append('; noise: instr_noise volume, attack, envelope, NR43 (+ 2 unused bytes)\n')
            for i in range(n):
                x = [self.b(a + 6 * i + j) for j in range(6)]
                if x[0] == 0:
                    o.append('\tinstr_tone  %2d, %d, $%02X, $%02X, %d, $%02X ; %d\n' %
                             (x[1] >> 4, x[1] & 15, x[2], x[3], x[4] - 256 if x[4] & 0x80 else x[4], x[5], i))
                    assert x[1] & 8 == 0
                else:
                    o.append('\tinstr_noise %2d, %d, $%02X, $%02X, $%02X, $%02X ; %d\n' %
                             (x[1] >> 4, x[1] & 15, x[2], x[3], x[4], x[5], i))
                    assert x[0] == 1 and x[1] & 8 == 0
        else:
            o.append('; tone:  instr_tone  duty/wave, drum note, transpose, lfo, release, fall, sustain, decay, peak, attack\n')
            o.append('; noise: instr_noise type, drum note, volume, envelope, NR43 (+ 5 unused bytes)\n')
            for i in range(n):
                x = [self.b(a + 10 * i + j) for j in range(10)]
                if x[0] & 0x0F == 0:
                    o.append('\tinstr_tone  $%02X, %d, %d, $%02X, %d, %d, %d, %d, %d, %d ; %d\n' %
                             (x[0], x[1], x[2] - 256 if x[2] & 0x80 else x[2], x[3], *x[4:], i))
                else:
                    o.append('\tinstr_noise $%02X, %d, $%02X, $%02X, $%02X, %s ; %d\n' %
                             (x[0], x[1], x[2], x[3], x[4], ', '.join('$%02X' % v for v in x[5:]), i))

    def vlqv(self, v):
        return str(v)

    def gen_songs(self):
        g = self.g
        o = self.out
        tab, n = g['song_table']
        heads = [self.w(tab + 2 * i) for i in range(n)]
        for i, h in enumerate(heads):
            kind = 'music' if i < g['music'] else 'sound effect'
            cnt = self.b(h)
            name = 'Song%02d' % i
            o.append('\n%s: ; %s\n\tdb %d\n' % (name, kind, cnt))
            trks = [(h + self.w(h + 1 + 2 * t)) & 0xFFFF for t in range(cnt)]
            for t in range(cnt):
                o.append('\tdw %s_Track%d - %s\n' % (name, t, name))
            pos = h + 1 + 2 * cnt
            for t, a in enumerate(trks):
                assert a == pos, (name, t, hex(a), hex(pos))
                o.append('\n%s_Track%d:\n' % (name, t))
                pos = self.gen_track(a, '%s_Track%d' % (name, t))
            if i + 1 < n:
                assert pos == heads[i + 1]
            else:
                assert pos == tab
        o.append('\nSongTable:\n')
        for i in range(n):
            o.append('\tdw Song%02d\n' % i)

    def gen_track(self, a, lab):
        ev, end = parse_track(self.d, self.base, a, self.g['ver'])
        o = self.out
        loops = {}
        # loop targets are the delta after $FA: label them
        for e in ev:
            if e[2] == 'loop':
                loops[e[0] + 2] = '.loop%04X' % (e[0] + 2)
        for e in ev:
            ad, size, kind, args, dl, dn = e
            if kind == 'start':
                o.append('\tstart_delay %d\n' % args[0])
                continue
            if kind == 'note':
                if len(args) == 2:
                    o.append('\tnote %s, $%02X, %d\n' % (note_name(args[0]), args[1], dl))
                else:
                    o.append('\tnote %s, %d\n' % (note_name(args[0]), dl))
            elif kind == 'gate':
                if args[0] == 0x9F:
                    o.append('\tgate_ex %d\n' % args[1])
                else:
                    gv = 0x10000 - self.w(self.g['gate_tab'] + 2 * (args[0] & 15))
                    assert args[0] <= 0x9B
                    o.append('\tgate %d\n' % gv)
            elif kind == 'mode':
                nm = {0: 'drums_on', 1: 'drums_off', 2: 'channel_lock', 3: 'channel_unlock'}[args[1]]
                o.append('\t%s %d\n' % (nm, dl))
            elif kind == 'prio':
                o.append('\t%s %d, %d\n' % ('priority' if args[0] == 0xF2 else 'priority_f8', args[1], dl))
            elif kind == 'loop':
                o.append('\tloop %d\n' % args[1])
                o.append('%s: ; loop restarts here\n' % loops[ad + 2])
                o.append('\tdelta %d\n' % dl)
            elif kind in ('velon', 'veloff', 'tempo2sel', 'endloop', 'prog'):
                nm = {'velon': 'velocity_on', 'veloff': 'velocity_off', 'tempo2sel': 'use_tempo2',
                      'endloop': 'end_loop', 'prog': 'program'}[kind]
                o.append('\t%s %d, %d\n' % (nm, args[1], dl))
            elif kind in ('tempo', 'tempo2'):
                o.append('\t%s %d, %d\n' % (kind, args[1], dl))
            elif kind == 'bend':
                o.append('\tpitch_bend $%04X, %d\n' % (args[1], dl))
            elif kind == 'end':
                o.append('\tend_track\n')
            else:
                raise Exception(kind)
        return end + 2

    def ram_inc(self):
        g = self.g
        L = ['; RAM used by the Probe sound driver, %s\n\n' % g['title']]
        for ad, nm, size, cm in g['ram']:
            L.append('DEF %-16s EQU $%04X%s\n' % (nm, ad, (' ; ' + cm) if cm else ''))
        L.append('\n; 8 track slots of $%02X bytes\n' % g['slot'])
        for i in range(8):
            L.append('DEF wTrack%d EQU $%04X\n' % (i, g['slot0'] + i * g['slot']))
        f = TRK_FIELDS_JB if g['ver'] == 'jb' else TRK_FIELDS_MK2
        L.append('\n')
        k = 0
        for nm in f:
            if '+' in nm:
                k += 1
                continue
            L.append('DEF %-12s EQU %d\n' % (nm, k))
            k += 1
        L.append('DEF %-12s EQU %d ; loop stack, 4 entries of 3 bytes (count, address)\n' % ('TRK_STACK', k))
        L.append('\n; HRAM work variables (current track while it is processed)\n')
        for ad, nm, size in HRAM:
            L.append('DEF %-16s EQU $%04X\n' % (nm, ad))
        return ''.join(L)

    def asm(self, incname):
        g = self.g
        head = ('; Probe Software sound driver - %s\n; bank $%02X, $4000-$%04X. Generated by tools/gen_probe.py\n\n'
                '%sINCLUDE "probe_sound.inc"\nINCLUDE "%s"\n\nSECTION "Probe sound driver", ROMX[$4000], BANK[$%02X]\n\n'
                % (g['title'], g['bank'], g['song_table'][0] + 2 * g['song_table'][1] - 1,
                   'DEF PROBE_MK2 EQU 1\n' if g['ver'] == 'mk2' else '', incname, g['bank']))
        self.gen_code()
        self.gen_data()
        return head + ''.join(self.out)


if __name__ == '__main__':
    tag, romf, outf = sys.argv[1:4]
    G = Gen(tag, open(romf, 'rb').read())
    inc = {'JB': 'jb_ram.inc', 'PM': 'pm_ram.inc', 'MK2': 'mk2_ram.inc'}[tag]
    txt = G.asm(inc)
    open(outf, 'w').write(txt)
    open(os.path.join(os.path.dirname(outf) or '.', inc), 'w').write(G.ram_inc())
