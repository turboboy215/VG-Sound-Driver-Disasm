"""Generates rgbds/<game>_sound.asm and rgbds/<game>_ram.inc from a ROM.
usage: python tools/gen_natsu.py GAME   (TA, TA7, PAB, DK, AQ, or all)"""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, ROOT, rom_of, parse_event, parse_sfx, song_headers
from annot import names, code_of, CODE_END

NOTE = ['C_', 'Cs', 'D_', 'Ds', 'E_', 'F_', 'Fs', 'G_', 'Gs', 'A_', 'As', 'B_']


def nname(i):
    return '%s%d' % (NOTE[i % 12], 2 + i // 12)


REGS = {0xFF06: 'rTMA', 0xFF07: 'rTAC', 0xFF10: 'rNR10', 0xFF11: 'rNR11', 0xFF12: 'rNR12',
        0xFF13: 'rNR13', 0xFF14: 'rNR14', 0xFF16: 'rNR21', 0xFF17: 'rNR22', 0xFF18: 'rNR23',
        0xFF19: 'rNR24', 0xFF1A: 'rNR30', 0xFF1B: 'rNR31', 0xFF1C: 'rNR32', 0xFF1D: 'rNR33',
        0xFF1E: 'rNR34', 0xFF20: 'rNR41', 0xFF21: 'rNR42', 0xFF22: 'rNR43', 0xFF23: 'rNR44',
        0xFF24: 'rNR50', 0xFF25: 'rNR51', 0xFF26: 'rNR52', 0xFF30: 'rWAVE', 0x2100: 'MBC_BANK'}

# ends of the sound data
DATA_END = {'TA7': 0x5C37, 'TA': 0x7BEF, 'PAB': 0x5F1B, 'DK': 0x5684, 'AQ': 0x59D2}
SFX_END = {'TA7': 0x4444, 'TA': 0x3220, 'PAB': 0x387C, 'DK': 0x5684, 'AQ': 0x5952}
# unreferenced song headers (empty songs) in the data
EXTRA_SONGS = {'TA': [0x401A], 'PAB': [0x401E]}
NWAVES = {'DK': 7, 'AQ': 8}


def ram_symbols(g):
    G = GAMES[g]
    r = G['ram']
    p = lambda a: 'h' if a >= 0xFF80 else 'w'
    s = {}
    s[r['mask']] = p(r['mask']) + 'MusicMask'
    s[r['recs']] = p(r['recs']) + 'Channels'
    s[r['sfx_lo']] = p(r['sfx_lo']) + 'SfxPtr'
    s[r['sfx_hi']] = p(r['sfx_lo']) + 'SfxPtr + 1'
    s[r['sfx_cnt']] = p(r['sfx_cnt']) + 'SfxWait'
    s[r['tmp']] = p(r['tmp']) + 'Event'
    s[r['base_lo']] = p(r['base_lo']) + 'SongBase'
    s[r['base_hi']] = p(r['base_lo']) + 'SongBase + 1'
    s[r['detune']] = p(r['detune']) + 'Detune'
    if 'tempo_lo' in r:
        s[r['tempo_lo']] = 'wTempo'
        s[r['tempo_hi']] = 'wTempo + 1'
    if 'bank' in r:
        s[r['bank']] = 'hRomBank'
    s[r['recs'] + 6] = s[r['recs']] + ' + CH_COUNT'
    return s


def ram_inc(g):
    G = GAMES[g]
    r = G['ram']
    p = lambda a: 'h' if a >= 0xFF80 else 'w'
    L = ['; %s: sound driver RAM' % G['title'], '']
    rows = [(r['mask'], p(r['mask']) + 'MusicMask', 'bit n set: music channel n running'),
            (r['recs'], p(r['recs']) + 'Channels', '4 channel records of %d bytes (CH_* offsets)' % r['recsize']),
            (r['sfx_lo'], p(r['sfx_lo']) + 'SfxPtr', 'sound effect pointer; high byte 0 = no sound effect'),
            (r['sfx_cnt'], p(r['sfx_cnt']) + 'SfxWait', 'frames to the next sound effect byte (always 1)'),
            (r['tmp'], p(r['tmp']) + 'Event', 'event byte being handled' + (' (also the old wait counter)' if G['ver'] == '2' else '')),
            (r['base_lo'], p(r['base_lo']) + 'SongBase', 'address of the song header (jump offsets are from here)'),
            (r['detune'], p(r['detune']) + 'Detune', 'detune of the channel being read')]
    if 'tempo_lo' in r:
        rows.append((r['tempo_lo'], 'wTempo', 'tempo byte x 2 (16 bits), subtracted every update'))
    if 'bank' in r:
        rows.append((r['bank'], 'hRomBank', 'game variable: the mapped ROM bank'))
    for a, n, c in sorted(rows):
        L.append('DEF %-14s EQU $%04X  ; %s' % (n, a, c))
    L.append('DEF SFX_OFS        EQU %d      ; sound effect byte - period index' % (0 if G['ver'] == '3' else 24))
    return '\n'.join(L) + '\n'


class Gen:
    def __init__(self, g):
        self.g = g
        self.G = GAMES[g]
        self.rom = rom_of(g)
        self.ver = self.G['ver']
        self.out = []
        self.labels = {}         # addr -> full label (Global or Global.local)
        self.ram = ram_symbols(g)

    def rd(self, bank, a):
        return self.rom.rd(bank, a)

    def emit(self, s=''):
        self.out.append(s)

    # ---------------- code ----------------
    def code_labels(self):
        code, lo = code_of(self.g)
        nm = names(self.g)
        targets = set(v[3] for v in code.values() if v[3] is not None and v[2] != 'rst')
        scope = None
        lab = {}
        comments = {}
        for a in sorted(set(list(code.keys()) + list(nm.keys()))):
            if a in nm:
                n, c = nm[a]
                if not n.startswith('.'):
                    scope = n
                    lab[a] = (n, n)
                else:
                    lab[a] = (n, scope + n)
                if c:
                    comments[a] = c
            elif a in targets:
                lab[a] = ('.l%04X' % a, '%s.l%04X' % (scope, a))
        self.code = code
        self.lo = lo
        self.code_lab = lab
        self.code_comments = comments
        for a, (short, full) in lab.items():
            self.labels[a] = full

    def ref(self, a, scope):
        full = self.labels[a]
        if '.' in full:
            gl, loc = full.split('.', 1)
            if gl == scope:
                return '.' + loc
        return full

    def sym(self, a):
        """symbol for a 16-bit operand"""
        if a in REGS:
            return REGS[a]
        if a in self.ram:
            return self.ram[a]
        if a in self.labels:
            return self.labels[a]
        return None

    def fix_operands(self, txt, kind, target, scope):
        if kind in ('jp', 'jr', 'call', 'jpcc', 'jrcc', 'callcc'):
            t = self.ref(target, scope)
            return re.sub(r'\$[0-9A-F]{4}', t, txt)

        def rep(m):
            v = int(m.group(1), 16)
            s = self.sym(v)
            if s is None:
                return m.group(0)
            return s
        txt = re.sub(r'\$([0-9A-F]{4})', rep, txt)
        txt = txt.replace('a,', 'a, ').replace('a,  ', 'a, ')
        # low-byte constants used with "ld h, $FF" addressing
        if txt == 'add a, $13':
            txt = 'add a, LOW(rNR13)'
        return txt

    def emit_code_range(self, lo, hi, bank, data_blocks):
        """data_blocks: addr -> (end, emitter)"""
        a = lo
        scope = None
        while a < hi:
            if a in self.code_lab:
                short, full = self.code_lab[a]
                if not short.startswith('.'):
                    scope = short
                    self.emit()
                    if a in self.code_comments:
                        self.emit('; ' + self.code_comments[a])
                    self.emit('%s::' % short if short in ('SoundJumpTable',) else '%s:' % short)
                else:
                    self.emit('%s%s' % (short, ('  ; ' + self.code_comments[a]) if a in self.code_comments else ''))
            if a in data_blocks:
                end, fn = data_blocks[a]
                fn()
                a = end
                continue
            if a not in self.code:
                raise Exception('%s: no code at %04X' % (self.g, a))
            n, txt, kind, target = self.code[a]
            self.emit('\t' + self.fix_operands(txt, kind, target, scope))
            a += n

    # ---------------- tables ----------------
    def emit_wave(self, bank, a, n=1):
        for i in range(n):
            self.emit('\tdb ' + ', '.join('$%02X' % self.rd(bank, a + 16 * i + k) for k in range(16)) +
                      ('  ; wave %d' % i if n > 1 else ''))

    def emit_noise(self, bank, a, n):
        for i in range(n):
            self.emit('\tdb $%02X, $%02X  ; %d: NR42, NR43' % (self.rd(bank, a + 2 * i), self.rd(bank, a + 2 * i + 1), i))

    def emit_period(self, bank, a):
        self.emit()
        self.emit('; period of each note, index 0 = C2; the music adds the channel detune to the low byte')
        self.emit('PeriodTable:')
        for i in range(0, 84, 6):
            vals = [self.rom.w(bank, a + 2 * (i + k)) for k in range(6)]
            self.emit('\tdw ' + ', '.join('$%04X' % v for v in vals) + '  ; %s-%s' % (nname(i), nname(i + 5)))

    def emit_sfx(self, bank):
        G = self.G
        ptrs = [self.rom.w(bank, G['sfx_table'] + 2 * i) for i in range(G['nsfx'])]
        self.emit()
        self.emit('; sound effects: one byte per frame on channel 1')
        self.emit('SfxTable:')
        names_ = {}
        for i, p in enumerate(ptrs):
            names_.setdefault(p, 'Sfx%02d' % i)
        for i, p in enumerate(ptrs):
            self.emit('\tdw %s' % names_[p])
        a = G['sfx_table'] + 2 * G['nsfx']
        end = SFX_END[self.g]
        # collect all bytes kinds
        kinds = {}
        jt = set()
        for p in ptrs:
            for x, v in parse_sfx(self.g, p).items():
                kinds[x] = v
                if v[0] == 'jump':
                    jt.add(v[2])
        lab = dict((p, n) for p, n in names_.items())
        for t in jt:
            if t not in lab:
                lab[t] = '.j%04X' % t
        ofs = 0 if self.ver == '3' else 24
        cur = []

        def flush():
            if cur:
                self.emit('\tsfx ' + ', '.join(cur))
                cur.clear()
        while a < end:
            if a in lab:
                flush()
                if lab[a].startswith('.'):
                    self.emit(lab[a])
                else:
                    self.emit(lab[a] + ':')
            if a not in kinds:
                raise Exception('sfx gap %04X' % a)
            k = kinds[a]
            b = self.rd(bank, a)
            if k[0] == 'note':
                idx = b - ofs
                if 0 <= idx < 84:
                    cur.append(nname(idx))
                    if len(cur) == 8:
                        flush()
                else:
                    flush()
                    self.emit('\tsfx_x $%02X  ; index %d, outside the period table' % (b, idx & 0xFF))
                a += 1
            elif k[0] == 'off':
                flush()
                self.emit('\tsfx_off')
                a += 1
            elif k[0] == 'end':
                flush()
                self.emit('\tsfx_end')
                a += 1
            elif k[0] == 'jump':
                flush()
                t = k[2]
                self.emit('\tsfx_jump %s' % (lab[t] if not lab[t].startswith('.') else lab[t]))
                a += 3
        flush()

    # ---------------- songs ----------------
    def emit_song_table(self, bank):
        G = self.G
        self.emit()
        self.emit('; song headers')
        self.emit('SongTable:')
        for i, p in enumerate(song_headers(self.g)):
            self.emit('\tdw %s' % ('Song%02d' % i if p >= 0x4000 else '0  ; song %d: none' % i))

    def emit_songs(self, bank, start, end):
        G = self.G
        hdrs = {}
        for i, p in enumerate(song_headers(self.g)):
            if p >= 0x4000:
                hdrs.setdefault(p, 'Song%02d' % i)
        for p in EXTRA_SONGS.get(self.g, []):
            hdrs[p] = 'SongUnused%04X' % p
        # parse all streams with their song base and channel
        evs = {}       # addr -> (event, songname, channel set)
        labels = {}    # addr -> local label name
        chan_of = {}
        for p, sname in sorted(hdrs.items()):
            hdr = [self.rd(bank, p)] + [self.rom.w(bank, p + 1 + 2 * c) for c in range(4)]
            for c in range(4):
                s = (p + hdr[1 + c]) & 0xFFFF
                labels.setdefault(s, '.ch%d' % c)
                todo = [s]
                while todo:
                    a = todo.pop()
                    while True:
                        if a in evs:
                            evs[a][2].add(c)
                            break
                        e = parse_event(self.rom, bank, a, p, self.ver, c)
                        evs[a] = (e, sname, {c})
                        if e.target is not None:
                            todo.append(e.target)
                            labels.setdefault(e.target, '.l%04X' % e.target)
                        if e.kind in ('end', 'jump'):
                            break
                        a += len(e.raw)
        # walk
        a = start
        cur_song = None
        cur_base = None
        reached = True
        nr = 0
        while a < end:
            if a in hdrs:
                cur_song = hdrs[a]
                cur_base = a
                h = [self.rd(bank, a)] + [self.rom.w(bank, a + 1 + 2 * c) for c in range(4)]
                self.emit()
                if cur_song.startswith('SongUnused'):
                    self.emit('; not referenced by the song table')
                self.emit('\tsong %s' % cur_song)
                chl = []
                for c in range(4):
                    t = (a + h[1 + c]) & 0xFFFF
                    chl.append(labels[t])
                self.emit('\theader $%02X, %s' % (h[0], ', '.join(chl)))
                a += 9
                continue
            if a in labels:
                # several channels may share a start
                lab = labels[a]
                same = [l for x, l in labels.items() if x == a]
                self.emit(lab)
            if a in evs:
                e, sname, chans = evs[a]
                self.emit('\t' + self.event_text(e, chans, cur_base, labels))
                a += len(e.raw)
                continue
            # not reached: FF / 00 1A / leftovers
            b = self.rd(bank, a)
            if b == 0x00 and self.rd(bank, a + 1) == 0x1A:
                self.emit('\tdb $00, $1A  ; not reached (end-of-file bytes)')
                a += 2
                continue
            if b == 0xFF:
                self.emit('\tsnd_end  ; not reached')
                a += 1
                continue
            # a stretch of unreferenced events: parse until the next known address
            self.emit('; not reached (leftover events)')
            while a < end and a not in evs and a not in hdrs and a not in labels:
                e = parse_event(self.rom, bank, a, cur_base, self.ver)
                if a + len(e.raw) > end:
                    raise Exception('overrun')
                if e.target is not None and e.target not in labels:
                    self.emit('\tdb ' + ', '.join('$%02X' % x for x in e.raw))
                else:
                    self.emit('\t' + self.event_text(e, None, cur_base, labels))
                a += len(e.raw)
                if e.kind in ('end',):
                    break

    def event_text(self, e, chans, base, labels):
        k = e.kind
        noisech = chans is not None and chans == {3}
        wavech = chans is not None and chans == {2}
        if k == 'note':
            n, ln, gt = e.args
            if n == 0:
                return 'rest %d, %d' % (ln, gt)
            if noisech:
                return 'noise $%02X, %d, %d' % (n, ln, gt)
            if n < 84:
                return 'note %s, %d, %d' % (nname(n), ln, gt)
            return 'note $%02X, %d, %d' % (n, ln, gt)
        if k == 'note_r':
            n = e.args[0]
            if n == 0:
                return 'rest_r'
            if noisech:
                return 'noise_r $%02X' % n
            if n < 84:
                return 'note_r %s' % nname(n)
            return 'note_r $%02X' % n
        if k == 'jump':
            return 'jump %s' % labels[e.target]
        if k == 'loop_set':
            return 'loop_set %d' % e.args[0]
        if k == 'loop':
            return 'loop %d, %s' % (e.args[0], labels[e.target])
        if k == 'loop_if':
            return 'loop_if %d, %s' % (e.args[0], labels[e.target])
        if k == 'detune':
            v = e.args[0]
            return 'detune %d' % (v if v < 128 else v - 256)
        if k == 'reg1':
            if wavech:
                return 'wave %d' % e.args[0]
            if chans is not None and chans <= {0, 1}:
                return 'nrx1 $%02X' % e.args[0]
            return 'cmd_x $F5, $%02X  ; no effect on this channel' % e.args[0]
        if k == 'reg2':
            if chans is not None and chans <= {0, 1}:
                return 'nrx2 $%02X' % e.args[0]
            return 'cmd_x $F6, $%02X  ; no effect on this channel' % e.args[0]
        if k == 'nop':
            return 'cmd_x $%02X' % e.raw[0]
        if k == 'nop1':
            return 'cmd_x $%02X  ; no effect on this channel, no argument' % e.raw[0]
        if k == 'end':
            return 'snd_end'
        raise Exception(k)

    # ---------------- whole file ----------------
    def run(self):
        g, G = self.g, self.G
        self.code_labels()
        self.labels[G['period']] = 'PeriodTable'
        self.labels[G['sfx_table']] = 'SfxTable'
        self.labels[G['song_table']] = 'SongTable'
        if self.ver == '3':
            self.labels[G['wave']] = 'WaveTable'
        cb = G['code_bank']
        db = G['data_bank']
        self.emit('; %s: sound driver and sound data' % G['title'])
        self.emit('; generated by tools/gen_natsu.py from the ROM; builds byte-identical (tools/build.py)')
        self.emit()
        self.emit('INCLUDE "natsu_sound.inc"')
        self.emit('INCLUDE "%s_ram.inc"' % g)
        self.emit()
        if cb == 0:
            self.emit('SECTION "Sound driver", ROM0[$%04X]' % self.lo)
        else:
            self.emit('SECTION "Sound driver", ROMX[$%04X], BANK[$%02X]' % (self.lo, cb))
        blocks = {}
        if self.ver != '3':
            wa = G['wave']
            blocks[wa] = (wa + 16, lambda: self.emit_wave(cb, wa))
        na = G['noise']
        nn = G['noise_n']
        blocks[na] = (na + 2 * nn, lambda: self.emit_noise(cb, na, nn))
        hi = CODE_END[g]
        if self.ver == '3':
            # code runs to $4317, then the period table, LoadWave
            self.emit_code_range(self.lo, 0x4317, cb, blocks)
            self.emit_period(cb, 0x4317)
            self.emit_code_range(0x43BF, 0x43DD, cb, {})
        else:
            self.emit_code_range(self.lo, hi, cb, blocks)
            self.emit_period(cb, G['period'])
        if self.ver == '3':
            if g == 'DK':
                self.emit()
                self.emit('WaveTable:')
                self.emit_wave(cb, G['wave'], NWAVES[g])
            self.emit_song_table(db)
            self.emit_songs(db, G['song_table'] + 2 * G['nsongs'], G['sfx_table'])
            self.emit_sfx(cb)
            if g == 'AQ':
                self.emit()
                self.emit('WaveTable:')
                self.emit_wave(cb, G['wave'], NWAVES[g])
        else:
            self.emit_sfx(cb)
            if db != cb:
                self.emit()
                self.emit()
                self.emit('SECTION "Sound data", ROMX[$4000], BANK[$%02X]' % db)
            self.emit_song_table(db)
            self.emit_songs(db, G['song_table'] + 2 * G['nsongs'], DATA_END[g])
        return '\n'.join(self.out) + '\n'


def ranges(g):
    G = GAMES[g]
    lo = code_of(g)[1]
    if G['ver'] == '3':
        return [(G['code_bank'], lo, DATA_END[g])]
    if G['code_bank'] == G['data_bank']:
        return [(G['code_bank'], lo, DATA_END[g])]
    return [(G['code_bank'], lo, SFX_END[g]), (G['data_bank'], 0x4000, DATA_END[g])]


if __name__ == '__main__':
    gl = list(GAMES) if sys.argv[1] == 'all' else sys.argv[1:]
    for g in gl:
        txt = Gen(g).run()
        open(os.path.join(ROOT, 'rgbds', '%s_sound.asm' % g), 'w').write(txt)
        open(os.path.join(ROOT, 'rgbds', '%s_ram.inc' % g), 'w').write(ram_inc(g))
        open(os.path.join(ROOT, 'rgbds', '%s.ranges' % g), 'w').write(
            '\n'.join('%02X %04X %04X' % r for r in ranges(g)) + '\n')
        print(g, 'written')
