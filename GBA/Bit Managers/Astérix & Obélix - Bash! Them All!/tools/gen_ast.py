"""Generate the byte-exact sources for the AJG GBA driver + data of
Asterix & Obelix: Bash Them All! and the data dump.
usage: python3 gen_ast.py <rom> <outdir>
then: python3 dump_ast.py <rom> <outdir>/ast_walk.pkl <outdir>/ajg_ast_data_dump.txt"""
import sys, os, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thumbgen import Gen
from ajgdata import Walker
import ast_names as N

rom = open(sys.argv[1], 'rb').read()
out = sys.argv[2]
os.makedirs(out, exist_ok=True)
B = 0x08000000
def w32(a): return struct.unpack_from('<I', rom, a - B)[0]
def u16(a): return struct.unpack_from('<H', rom, a - B)[0]
def b8(a): return rom[a - B]

CODE0, CODE1 = 0x080740D4, 0x08075FFC
ROD0, ROD1 = 0x08077468, 0x08077AAC
DAT0, DAT1 = 0x08077AAC, 0x0808229C
SMP0, SMP1 = 0x080F6DF4, 0x08159EF4
DT20, DT21 = 0x08159EF4, 0x0815BEF0
SONGTAB, SFXTAB, NSFX, SAMPTAB, NSAMP = 0x0815BE70, 0x0815A1FC, 65, 0x080775E4, 153
MUSSAMP = 0x0807776C

NOTE = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
def nn(n): return '%s%d' % (NOTE[n % 12], n // 12 - 1)

# ------------------------------------------------------------------ code
entries = [a for a in N.NAMES if CODE0 <= a < CODE1 and N.NAMES[a][0].isupper()
           and not N.NAMES[a].endswith('JumpTable')]
fun_entries = [0x080740D4, 0x0807423C, 0x0807427C, 0x080742E0, 0x0807434C, 0x08074800,
               0x08074AF4, 0x08074DC8, 0x08074DF8, 0x08074F40, 0x08075180, 0x080752D8,
               0x08075430, 0x0807578C, 0x08075804, 0x0807586C, 0x080758F0, 0x080759D4,
               0x08075B44, 0x08075C84, 0x08075CA8, 0x08075CCC, 0x08075CF8, 0x08075D18,
               0x08075D24, 0x08075D3C, 0x08075D84, 0x08075DCC, 0x08075DD0, 0x08075DD4,
               0x08075E04, 0x08075E38, 0x08075E6C, 0x08075E8C, 0x08075EB4]
jt = {0x08074368: 12, 0x08074820: 26, 0x08074BBC: 31, 0x08074E6C: 25, 0x08074FE0: 27, 0x080751F0: 25}
g = Gen(rom, B, CODE0, CODE1, fun_entries, jt, names=N.NAMES, comments=N.C,
        symbols=N.SYMBOLS, fcomments=N.F).walk()
for a in N.C:
    assert a in g.code or a in g.lits, '%08X' % a
lines = [N.HEADER.rstrip('\n'), '', '\t.syntax unified', '\t.thumb', '',
         '\t.global gSndRam, SongTable, SfxTable, _call_via_r4',
         '\t.equ gSndRam, 0x03004C7C            @ u8 *: set by Snd_Init',
         '\t.equ SongTable, 0x0815BE70          @ in ajg_ast_data.s',
         '\t.equ SfxTable, 0x0815A1FC           @ in ajg_ast_data.s', '',
         '\t.section .ajgtext, "ax"', '\t.balign 4']
g.emit(lines)
lines += ['', '@ _call_via_r4 belongs to the C library (08076050, after the driver);',
          '@ it is assembled here only so that the linker sees a Thumb target.',
          '\t.section .callvia, "ax"', '\t.thumb_func', '_call_via_r4:', '\tbx r4', '']
# the .equ lines duplicate labels defined in ajg_ast_data.s -> drop them there; keep simple:
src = '\n'.join(lines) + '\n'
src = src.replace('\t.equ SongTable, 0x0815BE70          @ in ajg_ast_data.s\n', '')
src = src.replace('\t.equ SfxTable, 0x0815A1FC           @ in ajg_ast_data.s\n', '')
open(os.path.join(out, 'ajg_ast_sound.s'), 'w').write(src)

# ------------------------------------------------------------------ data walk
W = Walker(rom)
songs = []
for i in range(32):
    p = W.w(SONGTAB + 4 * i)
    ctx, tr = W.song(i, p); ctx['name'] = 'song%d' % i
    songs.append((i, p, ctx, tr))
H = {0x08075E05: ('pcm', 10, 'Sfx_StartPcmA+1'), 0x08075E39: ('pcm', 11, 'Sfx_StartPcmB+1'),
     0x08075E6D: ('tone', 3, 'Sfx_StartSq1+1'), 0x08075E8D: ('tone', 5, 'Sfx_StartWave+1')}
sfx = []
for i in range(NSFX):
    f, x, y = W.w(SFXTAB + 12 * i), W.w(SFXTAB + 12 * i + 4), W.w(SFXTAB + 12 * i + 8)
    kind, ch, hn = H[f]
    ctx = {'sample': SAMPTAB, 'name': 'sfx%d' % i}
    (W.pcm_stream if kind == 'pcm' else W.tone_stream)(x, ctx)
    sfx.append((i, f, x, y, kind, ch))
used_macros = set(a for a, it in W.items.items() if it[0] == 'macro')
W.finish_tables()
for i, p, ctx, tr in songs:   # tables of songs that never index them
    for key, kind in (('instr', 'instr_tab'), ('drum', 'drum_tab'), ('arp', 'arp_tab')):
        t = ctx[key]
        if t and t not in W.items: W.items[t] = (kind, 0, None)
used_drums = set(a for a, it in W.items.items() if it[0] == 'drum')
used_arps = set(a for a, it in W.items.items() if it[0] == 'arp')

# extend tables over unused trailing entries (pointers into the song data)
starts = set(W.items)
def extend(kind, walk):
    for t, (k, l, info) in list(W.items.items()):
        if k != kind: continue
        n = l
        while (n == 0 or (t + n) not in starts) and DAT0 <= W.w(t + n) < DAT1:
            n += 4
        if n != l:
            W.items[t] = (k, n, info)
        for q in range(t, t + n, 4):
            p = W.w(q)
            if DAT0 <= p < DAT1 and p not in W.items:
                walk(p)
extend('instr_tab', lambda p: W.macro(p, {'arp': None, 'name': 'unused'}))
extend('drum_tab', W.drum_macro)
extend('arp_tab', lambda p: W.add(p, 'arp', W.arg_len(p, 'arp')))
W.errors = [e for e in W.errors if 'ARP without table unused' not in e]

W.add(SONGTAB, 'song_tab', 4 * 32)
W.add(SFXTAB, 'sfx_tab', 12 * NSFX)
smp = sorted(set(W.w(SAMPTAB + 8 * i) for i in range(NSAMP)))
for p in smp: W.add(p, 'sample', 16 + W.w(p + 12))

# instrument table overlapping a following item: truncate (data bug noted in docs)
items = sorted(W.items.items())
overlaps = []
for (a, (k, l, info)), (b, _) in zip(items, items[1:]):
    if a + l > b:
        overlaps.append((a, k, l, b))
        W.items[a] = (k, b - a, info)

# ------------------------------------------------------------------ labels
L = {}
for i, p, ctx, tr in songs:
    L.setdefault(p, 'Song%02d' % i)
for t, n in [(SONGTAB, 'SongTable'), (SFXTAB, 'SfxTable'), (MUSSAMP, 'SampleTable_Music')]:
    L[t] = n
for i, f, x, y, kind, ch in sfx: L.setdefault(x, 'Sfx%02d' % i)
for i, p in enumerate(smp): L[p] = 'Smp_%07X' % (p & 0xFFFFFFF)
pref = {'tone': 'Pat', 'noise': 'NPat', 'pcm': 'PPat', 'macro': 'Instr', 'drum': 'Drum',
        'arp': 'Arp', 'order': 'Ord', 'instr_tab': 'InstrTab', 'drum_tab': 'DrumTab',
        'arp_tab': 'ArpTab'}
for a, (k, l, info) in W.items.items():
    if a not in L and k in pref:
        L[a] = '%s_%07X' % (pref[k], a & 0xFFFFFFF)

def lab(v):
    if v in L: return L[v]
    if v == 0: return '0'
    if v in N.SYMBOLS: return N.SYMBOLS[v]
    for a, (k, l, info) in W.items.items():
        if a < v < a + l and a in L:
            return '%s+%d' % (L[a], v - a)
    if SAMPTAB <= v < ROD1: return 'SampleTable+%d' % (v - SAMPTAB)
    return '0x%08X' % v

def hx(bs): return ', '.join('0x%02X' % c for c in bs)

TICK_END = {'NOTE', 'WAIT', 'REST', 'NEXT', 'END', 'NOTE_SEQ1', 'NOTE_SEQ2', 'NOTE_SEQ3',
            'DRUM', 'NNOTE', 'SAMPLE', 'WAIT_CE', 'STOP'}

def ev_text(kind, e):
    a, l, name, arg = e
    if name == 'NOTE': return nn(arg)
    if name == 'NNOTE': return 'noise %d' % arg
    if name in ('LEN',): return 'len %d' % arg
    if name == 'INSTR': return 'instr %d' % arg
    if name == 'DRUM': return 'drum %d' % arg
    if name == 'SAMPLE': return 'smp %d' % arg
    if name == 'IGNORED': return '(ignored %02X)' % arg
    if isinstance(arg, bytes) and arg:
        if name in ('NOTE_SEQ1', 'NOTE_SEQ2', 'NOTE_SEQ3'):
            return '%s %s' % (name, ' '.join(nn(c) if c < 0x80 else ('loop' if c == 0xCA else 'hold')
                                            for c in arg))
        if name in ('ARP_INLINE',):
            return '%s %s' % (name, ' '.join(('%d' % c) if c < 0xCA else ('loop' if c == 0xCA else 'hold')
                                             for c in arg))
        if name in ('VIBRATO',):
            return 'VIBRATO delay %d, depth %d, speed %d' % (arg[0], struct.unpack('b', arg[1:2])[0], arg[2])
        if name in ('GLIDE', 'DETUNE', 'CH_TRANSPOSE'):
            return '%s %d' % (name, struct.unpack('b', arg[:1])[0])
        if name == 'WAVE_INLINE': return 'WAVE_INLINE ' + arg.hex()
        if name == 'ENV_SEQ':
            return 'ENV_SEQ ' + ' '.join('%02X' % c for c in arg)
        return '%s %s' % (name, ' '.join('0x%02X' % c for c in arg))
    return name

def emit_stream(o, a, kind):
    ev = W.events[a]
    grp = []
    for e in ev:
        grp.append(e)
        if e[2] in TICK_END or e is ev[-1]:
            bs = b''.join(rom[x[0] - B:x[0] - B + x[1]] for x in grp)
            o.append('\t.byte %-40s @ %s' % (hx(bs), ', '.join(ev_text(kind, x) for x in grp)))
            grp = []

def emit_item(o, a, k, l, info):
    if a in L: o.append('%s:' % L[a])
    if k in ('tone', 'noise', 'pcm', 'macro', 'drum'):
        emit_stream(o, a, k)
    elif k == 'arp':
        o.append('\t.byte %s' % hx(rom[a - B:a - B + l]))
    elif k == 'order':
        q = a
        while q < a + l:
            v = W.w(q)
            if v == 1:
                o.append('\t.word 1, %-26d @ loop to position %d' % (W.w(q + 4), W.w(q + 4))); q += 8
            elif v == 0:
                o.append('\t.word 0                           @ end'); q += 4
            else:
                o.append('\t.word %s' % lab(v)); q += 4
    elif k == 'song':
        idx, ctx, tracks = info
        o.append('\t.word %s, %s, %s, %s   @ instruments, drums, samples, arpeggios'
                 % tuple(lab(W.w(a + 4 * i)) for i in range(4)))
        q = a + 16
        for ol, ch in tracks:
            o.append('\t.word %s' % lab(ol))
            o.append('\t.byte %d, 0x%02X, 0x%02X, 0x%02X                @ channel %d'
                     % (ch, b8(q + 5), b8(q + 6), b8(q + 7), ch)); q += 8
        o.append('\t.word 0')
    elif k in ('instr_tab', 'drum_tab', 'arp_tab', 'song_tab'):
        for q in range(a, a + l, 4):
            o.append('\t.word %s' % lab(W.w(q)))
    elif k == 'sfx_tab':
        for i in range(NSFX):
            q = a + 12 * i
            f = W.w(q)
            o.append('\t.word %-16s, %-12s, %d   @ sfx %d' % (H[f][2], lab(W.w(q + 4)), W.w(q + 8), i))
    elif k == 'sample':
        o.append('\t.incbin "ajg_ast_samples.bin", 0x%X, %d   @ header + %d bytes'
                 % (a - SMP0, l, l - 16))
    else:
        raise Exception(k)

def emit_region(o, lo, hi, section):
    o.append('')
    o.append('\t.section %s, "a"' % section)
    a = lo
    starts = sorted(x for x in W.items if lo <= x < hi)
    si = 0
    while a < hi:
        if a in W.items:
            k, l, info = W.items[a]
            emit_item(o, a, k, l, info)
            a += l
            continue
        nxt = min([x for x in starts if x > a] + [hi])
        n = nxt - a
        bs = rom[a - B:nxt - B]
        if all(c == 0 for c in bs):
            o.append('\t.byte %s   @ padding' % hx(bs) if n <= 4 else '\t.space %d   @ zeros' % n)
        else:
            o.append('@ unreferenced (%d bytes at %08X)' % (n, a))
            for q in range(0, n, 16):
                o.append('\t.byte %s' % hx(bs[q:q + 16]))
        a = nxt

d = ['@ ===========================================================================',
     '@  AJG GBA sound driver -- music and sound-effect data of',
     '@  Asterix & Obelix: Bash Them All! (E) (M6) [AOBP].  Byte-exact.',
     '@  Region 1: 08077AAC-0808229B (patterns, instrument macros, song headers)',
     '@  Samples : 080F6DF4-08159EF3 (ajg_ast_samples.bin)',
     '@  Region 2: 08159EF4-0815BEEF (sfx streams, sfx table, order lists, tables,',
     '@            song table)',
     '@  Comments decode every byte: notes are MIDI-style (36 = C2), "len n" = ticks',
     '@  per note, instr/drum/smp = table index.  See the technical reference.',
     '@ ===========================================================================',
     '\t.global SongTable, SfxTable, SampleTable_Music',
     '\t.equ SampleTable_Music, SampleTable + 49*8   @ songs use SampleTable from entry 49',
     '\t.equ Sfx_StartPcmA, 0x08075E04', '\t.equ Sfx_StartPcmB, 0x08075E38',
     '\t.equ Sfx_StartSq1, 0x08075E6C', '\t.equ Sfx_StartWave, 0x08075E8C']
del L[MUSSAMP]
L[MUSSAMP] = 'SampleTable_Music'
emit_region(d, DAT0, DAT1, '.ajgdata1')
emit_region(d, SMP0, SMP1, '.ajgsamples')
emit_region(d, DT20, DT21, '.ajgdata2')
import re
txt = re.sub(r'(?m)^(\w+):$', r'\t.global \1\n\1:', '\n'.join(d) + '\n')
# SampleTable_Music is defined by .equ, avoid a duplicate label
txt = txt.replace('\nSampleTable_Music:\n', '\n')
open(os.path.join(out, 'ajg_ast_data.s'), 'w').write(txt)
open(os.path.join(out, 'ajg_ast_samples.bin'), 'wb').write(rom[SMP0 - B:SMP1 - B])

# ------------------------------------------------------------------ rodata
r = ['@ ===========================================================================',
     '@  AJG GBA sound driver -- constant tables (ROM 08077468-08077AAB)',
     '@ ===========================================================================',
     '\t.global PeriodTable, NoiseTable, WaveVolTable, Wave_Duty50, Wave_Duty25,',
     '\t.global Wave_Duty12, SampleTable',
     '\t.section .ajgrodata, "a"', '',
     '@ The code addresses PeriodTable as "PeriodTable-60" (index = note, the -30',
     '@ note offset folded into the base), which is exactly this string.',
     'AJG_Copyright:', '\t.asciz "Sound Driver & Music (C) 2001 Alberto Jose Gonzalez Pedraza"', '',
     '@ GB periods (2048 - 131072/f) for notes 30-127; the driver only reads 36-107',
     '@ (C2-B7) and uses 0x7FF outside that range.',
     'PeriodTable:']
for i in range(0, 98, 12):
    vals = [u16(0x080774A4 + 2 * (i + j)) for j in range(min(12, 98 - i))]
    r.append('\t.hword %s   @ %s-' % (', '.join('0x%03X' % v for v in vals), nn(30 + i)))
r += ['', '@ noise "notes": NR43 = shift << 4 | divider (8 + 13*4 entries)', 'NoiseTable:']
for i in range(0, 60, 12):
    r.append('\t.byte %s' % hx(rom[0x77568 + i:0x77568 + i + 12]))
r += ['', '@ CH3 volume 0-15 -> NR32 high byte (0x20 100 %, 0x80 75 %, 0x40 50 %, 0x60 25 %)',
      'WaveVolTable:', '\t.byte %s' % hx(rom[0x775A4:0x775B4]), '',
      '@ built-in CH3 waves for D0-D3 on the wave channel: two pulse cycles per wave,',
      '@ so they sound at the same pitch as SQ1/SQ2',
      'Wave_Duty50:', '\t.byte %s' % hx(rom[0x775B4:0x775C4]),
      'Wave_Duty25:', '\t.byte %s' % hx(rom[0x775C4:0x775D4]),
      'Wave_Duty12:', '\t.byte %s' % hx(rom[0x775D4:0x775E4]), '',
      '@ 153 samples {header, Timer reload}; entries 0-48 for sfx, songs use the',
      '@ table from entry 49 (SampleTable_Music).  0xFC00 = 16384 Hz.',
      'SampleTable:']
for i in range(NSAMP):
    p, rl = W.w(SAMPTAB + 8 * i), W.w(SAMPTAB + 8 * i + 4)
    hz = 16777216 / (0x10000 - rl)
    r.append('\t.word %s, 0x%04X   @ %3d%s %7.1f Hz' % (L[p], rl, i,
             (' (music %3d)' % (i - 48)) if i >= 49 else '            ', hz))
open(os.path.join(out, 'ajg_ast_rodata.s'), 'w').write(re.sub(r'(?m)^(\w+):$', r'\t.global \1\n\1:', '\n'.join(r) + '\n'))

# ------------------------------------------------------------------ build files
open(os.path.join(out, 'ajg_ast.ld'), 'w').write('''/* link every section at its ROM address (Asterix & Obelix: Bash Them All!) */
SECTIONS {
  .ajgtext     0x080740D4 : { ajg_ast_sound.o(.ajgtext) }
  .callvia     0x08076050 : { ajg_ast_sound.o(.callvia) }
  .ajgrodata   0x08077468 : { ajg_ast_rodata.o(.ajgrodata) }
  .ajgdata1    0x08077AAC : { ajg_ast_data.o(.ajgdata1) }
  .ajgsamples  0x080F6DF4 : { ajg_ast_data.o(.ajgsamples) }
  .ajgdata2    0x08159EF4 : { ajg_ast_data.o(.ajgdata2) }
  /DISCARD/ : { *(.ARM.attributes) }
}
''')
open(os.path.join(out, 'ajg_ast.mk'), 'w').write('''# make -f ajg_ast.mk check ROM="Asterix & Obelix - Bash! Them All! (E) (M6).gba"
AS = arm-none-eabi-as
LD = arm-none-eabi-ld
OBJCOPY = arm-none-eabi-objcopy
ASFLAGS = -mcpu=arm7tdmi

ajg_ast.elf: ajg_ast_sound.o ajg_ast_rodata.o ajg_ast_data.o ajg_ast.ld
\t$(LD) -T ajg_ast.ld -o $@ ajg_ast_sound.o ajg_ast_rodata.o ajg_ast_data.o

%.o: %.s
\t$(AS) $(ASFLAGS) -o $@ $<

ajg_ast_data.o: ajg_ast_data.s ajg_ast_samples.bin

check: ajg_ast.elf
\tpython3 romcheck.py ajg_ast.elf "$(ROM)"

clean:
\trm -f *.o ajg_ast.elf
''')
open(os.path.join(out, 'romcheck.py'), 'w').write('''"""Compare every section of the linked ELF with the ROM.
usage: python3 romcheck.py ajg_ast.elf rom.gba"""
import sys, subprocess, tempfile, os
elf, rom = sys.argv[1], open(sys.argv[2], 'rb').read()
names = {'.ajgtext': 'driver code', '.ajgrodata': 'constant tables',
         '.ajgdata1': 'song data 1', '.ajgsamples': 'samples', '.ajgdata2': 'song data 2'}
ok = True
for sec, desc in names.items():
    with tempfile.TemporaryDirectory() as t:
        f = os.path.join(t, 'x.bin')
        subprocess.check_call(['arm-none-eabi-objcopy', '-O', 'binary', '-j', sec, elf, f])
        data = open(f, 'rb').read()
        hdr = subprocess.check_output(['arm-none-eabi-objdump', '-h', elf]).decode()
        vma = [l.split() for l in hdr.splitlines() if (' ' + sec + ' ') in l][0]
        addr = int(vma[3], 16)
        off = addr - 0x08000000
        same = rom[off:off + len(data)] == data
        ok &= same
        print('%-12s %08X-%08X  %-16s %s' % (sec, addr, addr + len(data) - 1, desc,
              'identical' if same else 'DIFFERENT'))
sys.exit(0 if ok else 1)
''')

# ------------------------------------------------------------------ report for the dump
import pickle
pickle.dump({'items': W.items, 'events': W.events, 'songs': songs, 'sfx': sfx,
             'cmdcount': W.cmdcount, 'max_instr': W.max_instr, 'max_drum': W.max_drum,
             'max_arp': W.max_arp, 'max_sample': W.max_sample, 'overlaps': overlaps,
             'used_macros': used_macros, 'used_drums': used_drums, 'used_arps': used_arps,
             'labels': L, 'errors': W.errors},
            open(os.path.join(out, 'ast_walk.pkl'), 'wb'))
print('code insns', len(g.code), 'items', len(W.items), 'overlaps', overlaps, 'errors', W.errors[:5])
