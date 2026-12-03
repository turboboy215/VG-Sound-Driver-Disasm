"""Data dump for the AJG GBA driver data of Asterix & Obelix: Bash Them All!"""
import sys, pickle, struct
# usage: python3 dump_ast.py <rom> <ast_walk.pkl> <out.txt>
rom = open(sys.argv[1], 'rb').read()
P = pickle.load(open(sys.argv[2], 'rb'))
B = 0x08000000
def w(a): return struct.unpack_from('<I', rom, a - B)[0]
items, events, L = P['items'], P['events'], P['labels']
SAMPTAB = 0x080775E4
NOTE = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
def nn(n): return '%s%d' % (NOTE[n % 12], n // 12 - 1)
FPS = 16777216 / 280896.0

def smp_frames(tab, n):
    p, rl = w(tab + 8 * (n - 1)), w(tab + 8 * (n - 1) + 4)
    size = w(p + 12)
    hz = 16777216 / (0x10000 - rl)
    return size / hz * FPS

def pattern_ticks(a, kind, st):
    """ticks of one pattern; st carries the current length across patterns."""
    t = 0
    for e in events[a]:
        name = e[2]
        if name == 'LEN': st['len'] = e[3]
        elif name == 'LENGTH': st['len'] = e[3][0]
        elif name in ('NOTE', 'WAIT', 'REST', 'NOTE_SEQ1', 'NOTE_SEQ2', 'NOTE_SEQ3', 'DRUM',
                      'WAIT_CE', 'SAMPLE', 'STOP'):
            if kind == 'pcm' and name == 'SAMPLE' and st.get('hold'):
                t += max(1, int(smp_frames(st['tab'], e[3]) + 0.999)); st['hold'] = 0
            else:
                t += st['len']
        elif name == 'HOLD': st['hold'] = 1
    return t

def order_ticks(ol, kind, tab):
    k, l, pats = items[ol]
    st = {'len': 0, 'tab': tab}
    t = 0; pos = []; loop = None
    for typ, v in pats:
        if typ == 'PAT':
            pos.append(t); t += pattern_ticks(v, kind, st)
        else:
            loop = pos[v] if v < len(pos) else None
    return t, loop, len([p for p in pats if p[0] == 'PAT'])

o = []
o.append('AJG GBA sound driver -- data dump: Asterix & Obelix: Bash Them All! (E) (M6) [AOBP]')
o.append('=' * 86)
o.append('')
o.append('Layout')
o.append('  08077468-08077AAB  constant tables (copyright string, period table, noise table,')
o.append('                     CH3 volume table, 3 waves, sample table of 153 entries)')
o.append('  08077AAC-0808229B  song data 1: arpeggios, patterns, instrument and drum macros,')
o.append('                     one song header after each song\'s patterns')
o.append('  080F6DF4-08159EF3  153 table entries -> 52 distinct samples, 404 928 bytes of 8-bit signed PCM')
o.append('  08159EF4-0815BEEF  song data 2: sfx streams, SfxTable (0815A1FC, 65 x 12),')
o.append('                     order lists, instrument / drum / arpeggio tables, SongTable (0815BE70)')
o.append('')
o.append('Timing: one tick per frame (59.73 Hz).  No song uses SPEED (E9).')
o.append('')

# ---------------------------------------------------------------- songs
o.append('Songs (SongTable 0815BE70, 32 entries; Snd_PlaySong(n))')
o.append('-' * 86)
o.append(' n  header    instr     drums     arps      channels  pass(ticks)  loop start  length')
for i, p, ctx, tr in P['songs']:
    chs = sorted(c for _, c in tr)
    res = []
    for ol, ch in tr:
        kind = 'tone' if ch <= 5 else 'noise' if ch <= 7 else 'pcm'
        res.append((ch,) + order_ticks(ol, kind, ctx['sample']))
    full = max(r[1] for r in res)
    loops = [r for r in res if r[2] is not None]
    lp = min((r[2] for r in loops), default=None)
    tag = 'loops' if loops else 'one-shot'
    o.append('%2d  %08X  %-8s  %-8s  %-8s  %-8s  %6d       %-10s  %s (%.1f s)' % (
        i, p, ('%08X' % ctx['instr'])[-6:] if ctx['instr'] else '-',
        ('%08X' % ctx['drum'])[-6:] if ctx['drum'] else '-',
        ('%08X' % ctx['arp'])[-6:] if ctx['arp'] else '-',
        ','.join(str(c) for c in chs), full, ('%d' % lp) if lp is not None else '-', tag, full / FPS))
o.append('')
o.append('Per channel: order list, patterns, ticks for one pass, loop position (ticks)')
for i, p, ctx, tr in P['songs']:
    o.append('  song %d' % i)
    for ol, ch in tr:
        kind = 'tone' if ch <= 5 else 'noise' if ch <= 7 else 'pcm'
        t, lp, npat = order_ticks(ol, kind, ctx['sample'])
        k, l, pats = items[ol]
        end = pats[-1]
        o.append('    ch%-2d %-5s %08X  %3d patterns  %6d ticks  %s' % (
            ch, kind, ol, npat, t, ('loop to entry %d (tick %d)' % (end[1], lp)) if end[0] == 'LOOP'
            else 'ends (channel reset)'))
o.append('')

# ---------------------------------------------------------------- sfx
o.append('Sound effects (SfxTable 0815A1FC, 65 entries; Snd_PlaySfx(n))')
o.append('-' * 86)
HN = {0x08075E05: 'Sfx_StartPcmA (ch10, FIFO A)', 0x08075E39: 'Sfx_StartPcmB (ch11, FIFO B)',
      0x08075E6D: 'Sfx_StartSq1  (ch3, SQ1)', 0x08075E8D: 'Sfx_StartWave (ch5, WAVE)'}
for i, f, x, y, kind, ch in P['sfx']:
    ev = events[x]
    if kind == 'pcm':
        smps = [e[3] for e in ev if e[2] == 'SAMPLE']
        desc = 'samples %s' % ','.join(str(s) for s in smps)
    else:
        notes = [e for e in ev if e[2] in ('NOTE', 'NOTE_SEQ1', 'NOTE_SEQ2', 'NOTE_SEQ3')]
        st = {'len': 0, 'tab': SAMPTAB}
        desc = '%d notes, %d ticks' % (len(notes), pattern_ticks(x, 'tone', st))
    o.append('%2d  %-30s %08X  %3d bytes  %s' % (i, HN[f], x, items[x][1], desc))
o.append('')
o.append('Usage by type: PCM A %d, PCM B %d, SQ1 %d, WAVE %d.  No sfx uses SQ2 or noise.' % tuple(
    sum(1 for s in P['sfx'] if s[1] == h) for h in (0x08075E05, 0x08075E39, 0x08075E6D, 0x08075E8D)))
o.append('')

# ---------------------------------------------------------------- samples
o.append('Sample table (08077 5E4, 153 x {header, Timer reload}); song index = entry - 49')
o.append('-' * 86)
o.append('entry  music  header    size   reload   rate(Hz)')
for i in range(153):
    p, rl = w(SAMPTAB + 8 * i), w(SAMPTAB + 8 * i + 4)
    o.append('%4d   %5s  %08X  %5d  %04X  %8.1f' % (i, ('%d' % (i - 48)) if i >= 49 else '-', p,
             w(p + 12), rl, 16777216 / (0x10000 - rl)))
o.append('(music sample numbers in the streams are 1-based: "smp n" = entry 48+n)')
o.append('')

# ---------------------------------------------------------------- instruments
o.append('Instrument tables (INSTR n / CC n; entries past the highest index used are unused)')
o.append('-' * 86)
for t in sorted(a for a, it in items.items() if it[0] == 'instr_tab'):
    k, l, _ = items[t]
    used = P['max_instr'].get(t, -1)
    songs = [i for i, p, ctx, tr in P['songs'] if ctx['instr'] == t]
    o.append('  %08X  %2d entries, highest used %d, songs %s' % (t, l // 4, used, songs))
    for q in range(t, t + l, 4):
        m = w(q)
        if m in events:
            txt = '; '.join(e[2] + ((' ' + e[3].hex()) if isinstance(e[3], bytes) and e[3] else '')
                            for e in events[m] if e[2] != 'END')
            o.append('     %2d %08X  %s' % ((q - t) // 4, m, txt))
o.append('')
o.append('Drum tables (noise track byte n -> entry n-1)')
o.append('-' * 86)
for t in sorted(a for a, it in items.items() if it[0] == 'drum_tab'):
    k, l, _ = items[t]
    songs = [i for i, p, ctx, tr in P['songs'] if ctx['drum'] == t]
    o.append('  %08X  %d entries, songs %s' % (t, l // 4, songs))
    for q in range(t, t + l, 4):
        m = w(q)
        if m in events:
            txt = '; '.join(e[2] + ((' ' + (e[3].hex() if isinstance(e[3], bytes) else str(e[3])))
                            if e[3] not in (b'', None) else '') for e in events[m] if e[2] != 'END')
            o.append('     %2d %08X  %s' % ((q - t) // 4 + 1, m, txt))
o.append('')
o.append('Arpeggio tables (ARP n)')
o.append('-' * 86)
for t in sorted(a for a, it in items.items() if it[0] == 'arp_tab'):
    k, l, _ = items[t]
    songs = [i for i, p, ctx, tr in P['songs'] if ctx['arp'] == t]
    ent = []
    for q in range(t, t + l, 4):
        m = w(q); n = 0
        bs = []
        if not (0x08077AAC <= m < 0x0808229C): ent.append('-> %08X ?' % m); continue
        while rom[m - B + n] not in (0xCA, 0xCB): bs.append(rom[m - B + n]); n += 1
        ent.append('%s%s' % (' '.join(str(x) for x in bs), ' loop' if rom[m - B + n] == 0xCA else ' hold'))
    o.append('  %08X songs %-12s %s' % (t, songs, ' | '.join(ent)))
o.append('')

# ---------------------------------------------------------------- command usage
o.append('Command usage (all reachable streams)')
o.append('-' * 86)
grp = {'t': 'tone streams', 'm': 'instrument macros', 'n': 'noise tracks', 'd': 'drum macros',
       'p': 'pcm streams'}
for g, nm in grp.items():
    lst = sorted((k[2:], v) for k, v in P['cmdcount'].items() if k[0] == g)
    o.append('  %-18s %s' % (nm, ', '.join('%s %d' % kv for kv in lst)))
o.append('')

# ---------------------------------------------------------------- notes
lo, hi = 999, -1
for a, ev in events.items():
    if items[a][0] in ('tone',):
        for e in ev:
            if e[2] == 'NOTE': lo, hi = min(lo, e[3]), max(hi, e[3])
o.append('Raw tone note bytes range %d-%d (%s-%s) before transposition.' % (lo, hi, nn(lo), nn(hi)))
o.append('')
o.append('Unreferenced data')
o.append('-' * 86)
o.append('  see the "@ unreferenced" blocks in ajg_ast_data.s: unused patterns at 08079FF8,')
o.append('  0807A132, 0807A222, 0807A411 (tone) and 0807A35B (noise/pcm-like), unused drum')
o.append('  macros at 08078347, small leftovers and two dead "1, 0" order-list tails.')
o.append('  Instrument table 0815AFC8 (song 19) has 6 entries but the song uses INSTR 6:')
o.append('  entry 6 is the first word of the following order list (0815AFE0).')
open(sys.argv[3], 'w').write('\n'.join(o) + '\n')
