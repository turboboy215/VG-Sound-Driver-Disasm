#!/usr/bin/env python3
"""Generate AST_sound.asm (All Star Tennis 2000, GBC) - Gourley driver, GBDK C build."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from asmgen import Rom, Gen
from streams import chain

ROMPATH = sys.argv[1]
OUT = sys.argv[2]
rom = Rom(ROMPATH)

# --- PCM samples: (label, bank, addr, length-in-16-byte-blocks, where started) ---
# The 12 sounds of PlayPcmSfx (jump table at $3D61), in sound-number order
SFX = [  # id: (bank, addr, length-const address)
    (0x11, 0x70C3, 0x3E5A), (0x38, 0x4000, 0x3E4A), (0x20, 0x70C3, 0x3E54), (0x30, 0x70C3, 0x3E46),
    (0x28, 0x70C3, 0x3E52), (0x34, 0x4000, 0x3E4C), (0x26, 0x70C3, 0x3E4E), (0x1C, 0x70C3, 0x3E58),
    (0x1E, 0x70C3, 0x3E56), (0x2E, 0x70C3, 0x3E48), (0x22, 0x70C3, 0x3E52), (0x24, 0x70C3, 0x3E50),
]
# samples started directly by game code in other banks: (bank, addr, (const bank, const addr), caller)
EXTRA = [
    (0x2A, 0x4000, (0x08, 0x7F25), '$08:4A6E (and again at $08:4C01)'),
    (0x1F, 0x4000, (0x15, 0x7EA8), '$15:7A2B'),
    (0x1D, 0x4000, (0x15, 0x7EA6), '$15:7B18'),
    (0x14, 0x4000, (0x3F, 0x7CAE), '$3F:46AE'),
    (0x29, 0x4000, (0x3F, 0x7CAC), '$3F:4728'),
    (0x2F, 0x4000, (0x3F, 0x7CAA), '$3F:48C0 / $3F:499A'),
    (0x25, 0x4000, (0x3F, 0x7CA8), '$3F:48C0 / $3F:499A'),
    (0x27, 0x4000, (0x3F, 0x7CA6), '$3F:48C0 / $3F:499A'),
    (0x2D, 0x4000, (0x3F, 0x7CA4), '$3F:48C0 / $3F:499A'),
    (0x2B, 0x4000, (0x3F, 0x7CA2), '$3F:499A'),
]


def w(bank, a):
    return rom.rd(bank, a) | rom.rd(bank, a + 1) << 8


samples = []
for i, (b, a, c) in enumerate(SFX):
    samples.append(dict(label='PcmSfx%02d' % i, bank=b, addr=a, blocks=w(0, c), src='PlayPcmSfx(%d)' % i,
                        file='ast_sfx%02d_b%02X.bin' % (i, b)))
for b, a, (cb, ca), who in EXTRA:
    samples.append(dict(label='PcmBank%02X' % b, bank=b, addr=a, blocks=w(cb, ca), src=who,
                        file='ast_b%02X.bin' % b, const=(cb, ca)))

labels = {
    (0, 0x1460): 'PlayPcmSfx', (0, 0x29B8): 'SoundInit', (0, 0x2BF0): 'MusicStart',
    (0, 0x2DCE): 'MusicUpdate', (0, 0x2DFC): 'MusicTick', (0, 0x3387): 'PlayPcm', (0, 0x3399): 'PcmBlocks',
    (0, 0x3C7F): 'FreqLo', (0, 0x3CC8): 'FreqHi', (0, 0x3D11): 'WaveShape',
    (0, 0x3D61): 'PcmSfxJumpTable',
    (0, 0x3E64): 'ConstPeriodMax', (0, 0x3E66): 'ConstTrigger', (0, 0x3E68): 'ConstOne',
    (0, 0x3E6A): 'ConstZero', (0, 0x3E6C): 'ConstWaveRam',
    (0x13, 0x4000): 'MusCh4', (0x13, 0x4195): 'MusCh1', (0x13, 0x42F7): 'MusCh2', (0x13, 0x43BA): 'MusCh3',
    (0, 0x2DFC): 'MusicTick', (0, 0x2F03): 'MusTickCh2', (0, 0x31A3): 'MusTickCh3', (0, 0x32A0): 'MusTickCh4',
    (0, 0x3084): 'MusCh2Vibrato', (0, 0x160F): 'PlayPcmSfx_Play',
}
# jump-table targets
for i in range(12):
    t = w(0, 0x3D61 + 2 * i)
    labels[(0, t)] = 'PlayPcmSfx_%d' % i
for i, (b, a, c) in enumerate(SFX):
    labels.setdefault((0, c), 'PcmLen_%02X' % b)
for s in samples:
    if 'const' in s:
        labels[s['const']] = 'PcmLen_%02X' % s['bank']

ram = {
    0xC152: 'wMusicUpdateOn', 0xC1E4: 'wLoopI', 0xC1E5: 'wLoopJ',
    0xC56C: 'wCh2FreqHi', 0xC56D: 'wCh2FreqLo', 0xC56E: 'wWaveByte', 0xC56F: 'wCh2VibDelay',
    0xC570: 'wCh2VibOn', 0xC571: 'wCh2VibFreqLo', 0xC572: 'wCh2VibFreqHi', 0xC573: 'wCh2VibStep',
    0xC574: 'wCh2VibTimer', 0xC575: 'wCh2VibPhase', 0xC576: 'wCh2VibUp',
    0xC577: 'wCh1Type', 0xC578: 'wCh2Type', 0xC579: 'wCh3Type', 0xC57A: 'wCh4Type',
    0xC57B: 'wCh1Value', 0xC57C: 'wCh2Value', 0xC57D: 'wCh3Value', 0xC57E: 'wCh4Value',
    0xC57F: 'wMusicOn', 0xC580: 'wCh1On', 0xC581: 'wCh2On', 0xC582: 'wCh3On', 0xC583: 'wCh4On',
    0xC584: 'wMusUnused84', 0xC585: 'wMusUnused85', 0xC586: 'wMusUnused86', 0xC587: 'wMusUnused87',
    0xC588: 'wCh1Pos', 0xC58A: 'wCh2Pos', 0xC58C: 'wCh3Pos', 0xC58E: 'wCh4Pos',
    0xC590: 'wCh1Timer', 0xC591: 'wCh2Timer', 0xC592: 'wCh3Timer', 0xC593: 'wCh4Timer',
    0xC594: 'wMusUnused94', 0xC596: 'wPcmPtr', 0xC598: 'wPcmLen', 0xC59B: 'wPcmBank', 0xC59C: 'wCurBank',
}
ext = {0x02CB: 'EnableInts', 0x02CD: 'DisableInts'}

C = {}
B = {}
B[(0, 0x1460)] = [
    'void PlayPcmSfx(UINT8 id, UINT8 bank)  (GBDK calling convention: id at sp+2, bank at sp+3)',
    'Stores the caller\'s bank in wCurBank (PlayPcm maps it back afterwards), sets the PCM pointer,',
    'length (from a const word) and bank for sound id 0-11 through a switch, and plays it with PlayPcm.',
    'An id above 11 goes straight to PlayPcm with the previous sample settings.']
C[(0, 0x146B)] = 'switch: id + $80 compared with $8B (signed compare by SDCC/LCC)'
B[(0, 0x29B8)] = ['SoundInit: sound on, all channels to both terminals, ch3 length/level. Called at boot ($04E9) and at $05C5.']
C[(0, 0x29B8)] = 'NR52 = $85 (bit 7 = on; bits 0/2 are read-only)'
B[(0, 0x2BF0)] = [
    'MusicStart: called once from $0581. The game has one tune, in bank $13.',
    '1) builds wave RAM from the 32 nibbles of WaveShape (through the const pointer ConstWaveRam = $FF30),',
    '2) clears the positions, reads each stream\'s first byte into its timer, steps the positions to 1,',
    '3) sound on, master $77, NR51 $FF, all four channels on, ch2 vibrato state reset,',
    '4) NR10 = 0, NR12 = $64, NR22 = $F0, NR30 = $80, NR32 = $40 (half level).',
    'Interrupts are off during the routine; the last write maps wCurBank back.']
C[(0, 0x2BF4)] = 'map the music bank'
C[(0, 0x2C1A)] = 'wWaveByte = WaveShape[i] << 4 ...'
C[(0, 0x2C35)] = '... + WaveShape[i+1]'
C[(0, 0x2C56)] = '*(ConstWaveRam + j) = wWaveByte'
C[(0, 0x2CC3)] = 'timer = first byte of each stream'
C[(0, 0x2D75)] = 'NR52 = $80'
C[(0, 0x2DB2)] = 'NR12 = $64: ch1 starts at volume 6, decreasing (pace 4)'
C[(0, 0x2DB6)] = 'NR22 = $F0: ch2 volume 15, no envelope'
C[(0, 0x2DBE)] = 'NR32 = $40: ch3 at half level'
B[(0, 0x2DCE)] = [
    'MusicUpdate: called from the VBlank code at $0FC8 while wMusicUpdateOn = 1.',
    'Maps bank $13, runs MusicTick while wMusicOn != 0, then wMusicOn = sum of the four channel flags',
    '(so it drops to 0 when every stream has ended: the tune does not loop). The game waits for that at $08:463C.']
B[(0, 0x2DFC)] = [
    'MusicTick: one frame for each channel. Each channel: if its timer is 0, read the next event',
    '(type, value) at stream + pos, act on it, then read the length into the timer; else count the timer down.',
    'So an event lasts length + 1 frames. Positions are 16-bit offsets into the bank-$13 streams.',
    '--- channel 1: notes on NR13/NR14 (trigger), type 1 NR11, 2 NR12, 3 NR10, 4 off']
C[(0, 0x2E4D)] = 'type 0: note. $48 plays table entry $48 = period $7FF (a silent rest)'
C[(0, 0x2E5E)] = 'NR13 = FreqLo[note]'
C[(0, 0x2E7E)] = 'NR14 = FreqHi[note] | $80 (trigger). NR12 is not rewritten: the envelope set by type 2 is kept'
C[(0, 0x2E8C)] = 'type 3: NR10 sweep'
C[(0, 0x2E9A)] = 'type 2: NR12 (takes effect at the next trigger)'
C[(0, 0x2EA8)] = 'type 1: NR11 duty'
C[(0, 0x2EB4)] = 'type 4: channel 1 off (the register state is left as it is)'
B[(0, 0x2F03)] = ['--- channel 2: notes one octave down (note - 12), with a "vibrato" that never gets to run (see MusCh2Vibrato)']
C[(0, 0x2F68)] = 'note - 12'
C[(0, 0x2F9F)] = 'rest: entry $48 without the -12'
C[(0, 0x2FD1)] = 'vibrato on, except for a rest'
C[(0, 0x2FE3)] = 'wCh2VibDelay = 15'
C[(0, 0x3000)] = 'NR23 / NR24 (trigger)'
C[(0, 0x3014)] = 'type 2: NR22'
C[(0, 0x3022)] = 'type 1: NR21'
C[(0, 0x302C)] = 'type 4: channel 2 off'
B[(0, 0x3084)] = [
    'Ch2 vibrato. After the 15-frame delay, wCh2VibTimer is incremented every frame and a step only',
    'happens when it wraps to 0, i.e. 256 frames later. A note lasts at most 256 frames (length 255), and the',
    'timer is reset by every note, so no step is ever taken. A step would move the period by 1 (never past',
    '$7FF or 0), write NR23/NR24 without trigger, and every 4 steps advance the phase: up, down, down, up.']
B[(0, 0x31A3)] = ['--- channel 3: wave notes. NR51 = $BB (ch3 off in both terminals) at every type-0 event;',
                  'a real note sets NR51 back to $FF, so note $48 is a rest by panning.']
C[(0, 0x31FC)] = 'NR51 = $BB: ch3 muted'
C[(0, 0x3208)] = 'NR34 = 0, then NR33/NR34 from the table, trigger'
C[(0, 0x323C)] = 'NR51 = $FF'
C[(0, 0x3248)] = 'type 4: channel 3 off'
B[(0, 0x32A0)] = ['--- channel 4: drums. Only type 0 reads a value byte: a non-zero type is a 2-byte event',
                  '(its second byte is the length). The data only has type 0 and the final type 4.']
C[(0, 0x32F6)] = 'drum 3: NR41 $3F, NR42 $71, NR43 $25, trigger'
C[(0, 0x330B)] = 'drum 0: NR41 $3F, NR42 $81, NR43 $42, trigger (any other value: nothing)'
C[(0, 0x332B)] = 'type 4: channel 4 off'
B[(0, 0x3387)] = [
    'PlayPcm: plays wPcmLen 16-byte blocks of 4-bit PCM from wPcmBank:wPcmPtr on channel 3,',
    'with interrupts off; the music and the game stop until it is done. Maps wCurBank back at the end.']
B[(0, 0x3399)] = [
    'PcmBlocks: for each block, DAC off, copy 16 bytes to wave RAM, DAC on, NR34 = $87 (trigger, period $700',
    '-> 8192 samples/s), then a busy loop. One pass is 16,428 cycles (255.3 blocks/s, 8,170 samples/s fed).',
    'NR33 is cleared first, NR32 is not touched. At the end NR30, NR33 and NR34 are 0: the music\'s ch3',
    'stays silent afterwards, because MusicTick never switches the DAC (NR30) back on.']
C[(0, 0x33D0)] = '3 x "ld a,0": padding in the loop'
C[(0, 0x3E64)] = ''

out = []
out += ['; ' + l for l in [
    'All Star Tennis 2000 (E) [C][!].gbc - sound driver by Gerard Gourley (GBDK/LCC-compiled C)',
    'Byte-exact disassembly. RGBDS 0.9.1:',
    '  rgbasm -o AST_sound.o AST_sound.asm && rgblink -o AST_sound.gbc AST_sound.o',
    'then compare the ranges listed in the documentation (tools/verify.py does this).',
    'Code in ROM0, music in bank $13, 22 PCM samples in banks $11-$38.',
]]
out += ['', 'INCLUDE "gourley_sound.inc"', 'INCLUDE "ast_ram.inc"', '',
        'DEF EnableInts  EQU $02CB  ; GBDK enable_interrupts()', 'DEF DisableInts EQU $02CD  ; GBDK disable_interrupts()',
        '', '; drum numbers (channel 4 stream)', 'DEF DRUM_LOW  EQU 0  ; NR42 $81, NR43 $42',
        'DEF DRUM_HIGH EQU 3  ; NR42 $71, NR43 $25']

g = Gen(rom, labels, ram, C, B, ext, {0x4000: 0x13, 0x4195: 0x13, 0x42F7: 0x13, 0x43BA: 0x13})
CODE = [(0, 0x1460, 0x1613), (0, 0x29B8, 0x29D9), (0, 0x2BF0, 0x33E5)]
for b, s, e in CODE: g.scan_code(b, s, e)

out += ['', 'SECTION "PlayPcmSfx", ROM0[$1460]']
out += g.code(0, 0x1460, 0x1613)
out += ['', 'SECTION "SoundInit", ROM0[$29B8]']
out += g.code(0, 0x29B8, 0x29D9)
out += ['', 'SECTION "Music and PCM code", ROM0[$2BF0]']
out += g.code(0, 0x2BF0, 0x33E5)

# tables
out += ['', 'SECTION "Sound tables", ROM0[$3C7F]', '',
        '; Pulse period table (2048 - 131072/f): 72 notes C2-B7, then $48 = $7FF (rest).',
        '; Identical in Babe and Friends. Low bytes, then high bytes.', 'FreqLo:: ; $3C7F']
out += g.db_lines(0, 0x3C7F, 73, 12)
out += ['FreqHi:: ; $3CC8']
out += g.db_lines(0, 0x3CC8, 73, 12)
out += ['', '; 32 wave samples (one nibble per byte), packed into wave RAM by MusicStart', 'WaveShape:: ; $3D11']
out += g.db_lines(0, 0x3D11, 32, 16)
out += ['', 'SECTION "PCM sfx jump table", ROM0[$3D61]', 'PcmSfxJumpTable:: ; $3D61']
out += ['    dw ' + ', '.join('PlayPcmSfx_%d' % i for i in range(j, j + 6)) for j in (0, 6)]
out += ['', 'SECTION "PCM sfx lengths", ROM0[$3E46]',
        '; const UINT16 lengths in 16-byte blocks (shared const area of the C program)']
for a in range(0x3E46, 0x3E5C, 2):
    users = [i for i, (b, x, c) in enumerate(SFX) if c == a]
    out.append('%s:: dw $%04X  ; $%04X  sfx %s' % (labels[(0, a)], w(0, a), a, ', '.join(map(str, users))))
out += ['', 'SECTION "Sound constants", ROM0[$3E64]',
        '; const UINT16 values the compiled code reads instead of immediates']
for a, cm in ((0x3E64, 'highest period'), (0x3E66, 'NRx4 trigger bit'), (0x3E68, '1 (also used by game code)'),
              (0x3E6A, '0 (also used by game code)'), (0x3E6C, 'wave RAM address')):
    out.append('%s:: dw $%04X  ; $%04X  %s' % (labels[(0, a)], w(0, a), a, cm))

# music
out += ['', 'SECTION "Music", ROMX[$4000], BANK[$13]', '',
        '; The only tune. Four streams back to back (ch4 first), each referenced by a fixed address in MusicTick.',
        '; Each stream\'s first byte is the length byte of the previous stream\'s snd_end.']
stats = []
lines, end = chain(rom, 0x13, 0x4000, [('MusCh4', 'drum', ['channel 4 (drums)']), ('MusCh1', 'pulse', ['channel 1']),
                                        ('MusCh2', 'pulse', ['channel 2 (played one octave below the note names)']),
                                        ('MusCh3', 'pulse', ['channel 3 (wave: sounds one octave below the note names)'])],
                   {0: 'DRUM_LOW', 3: 'DRUM_HIGH'}, stats)
out += lines
MUS_END = end
# PCM length constants in other banks
for b, a, n in ((0x08, 0x7F25, 1), (0x15, 0x7EA6, 2), (0x3F, 0x7CA2, 7)):
    out += ['', 'SECTION "PCM lengths bank %02X", ROMX[$%04X], BANK[$%02X]' % (b, a, b),
            '; const UINT16 sample lengths used by the game code in this bank']
    for i in range(n):
        x = a + 2 * i
        out.append('%s:: dw $%04X  ; $%04X' % (labels.get((b, x), 'PcmLen_%02X_%04X' % (b, x)), w(b, x), x))
# samples
for s in samples:
    n = s['blocks'] * 16
    out += ['', 'SECTION "%s", ROMX[$%04X], BANK[$%02X]' % (s['label'], s['addr'], s['bank']),
            '; %d blocks = %d bytes = %d samples (%.3f s at 8192 Hz), started by %s' % (
                s['blocks'], n, 2 * n, 2 * n / 8192, s['src']),
            '%s:: ; $%04X' % (s['label'], s['addr']), '    INCBIN "pcm/%s"' % s['file']]
    s['bytes'] = rom.bytes(s['bank'], s['addr'], n)

open(OUT, 'w').write('\n'.join(out) + '\n')
# RAM include
ri = ['; All Star Tennis 2000: sound RAM (GBDK globals)', '']
for a in sorted(ram):
    ri.append('DEF %-16s EQU $%04X' % (ram[a], a))
open(os.path.join(os.path.dirname(OUT), 'ast_ram.inc'), 'w').write('\n'.join(ri) + '\n')
# sample files
pdir = os.path.join(os.path.dirname(OUT), 'pcm')
os.makedirs(pdir, exist_ok=True)
for s in samples:
    open(os.path.join(pdir, s['file']), 'wb').write(s['bytes'])
# ranges for verification
rng = [(0, 0x1460, 0x1613), (0, 0x29B8, 0x29D9), (0, 0x2BF0, 0x33E5), (0, 0x3C7F, 0x3D31), (0, 0x3D61, 0x3D79),
       (0, 0x3E46, 0x3E5C), (0, 0x3E64, 0x3E6E), (0x13, 0x4000, MUS_END), (0x08, 0x7F25, 0x7F27),
       (0x15, 0x7EA6, 0x7EAA), (0x3F, 0x7CA2, 0x7CB0)]
rng += [(s['bank'], s['addr'], s['addr'] + s['blocks'] * 16) for s in samples]
open(os.path.join(os.path.dirname(OUT), 'ast_ranges.txt'), 'w').write(
    '\n'.join('%02X %04X %04X' % r for r in rng) + '\n')
print('music end $%04X' % MUS_END, stats)
for s in samples: print(s['label'], '%02X:%04X' % (s['bank'], s['addr']), s['blocks'], s['src'])
