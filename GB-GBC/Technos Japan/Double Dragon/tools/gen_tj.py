"""Generate an RGBDS disassembly of the Technos Japan sound driver of one game.

usage: python gen_tj.py GAME out.asm      (GAME = DD1, DIG, DD2, UB)
"""
import sys, os, re, difflib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tjfmt import Game, Parser, coverage, GAMES, CMDLEN
from sm83 import decode
from trace import trace
from names import DD1_NAMES, EXTRA_NAMES, ram_layout

HW = {0xFF10: 'rNR10', 0xFF11: 'rNR11', 0xFF12: 'rNR12', 0xFF13: 'rNR13', 0xFF14: 'rNR14',
      0xFF16: 'rNR21', 0xFF17: 'rNR22', 0xFF18: 'rNR23', 0xFF19: 'rNR24',
      0xFF1A: 'rNR30', 0xFF1B: 'rNR31', 0xFF1C: 'rNR32', 0xFF1D: 'rNR33', 0xFF1E: 'rNR34',
      0xFF20: 'rNR41', 0xFF21: 'rNR42', 0xFF22: 'rNR43', 0xFF23: 'rNR44',
      0xFF24: 'rNR50', 0xFF25: 'rNR51', 0xFF26: 'rNR52', 0xFF30: '_AUD3WAVERAM'}

CMDNAMES = ['set_pitch', 'add_pitch', 'set_fine', 'add_fine', 'set_volume', 'add_volume',
            'unused_c6', 'gate_ratio', 'gate_max', 'rest', 'key_on', 'key_off', 'tempo',
            'instrument', 'snd_loop', 'snd_loop2', 'snd_jump', 'snd_call', 'snd_ret', 'snd_end',
            'sweep', 'snd_nop', 'legato_on', 'legato_off', 'transpose', 'play_sound',
            'repeat_next', 'vibrato', 'vibrato_on', 'vibrato_off', 'load_wave', 'pan']

NOTE = ['C_', 'Cs', 'D_', 'Ds', 'E_', 'F_', 'Fs', 'G_', 'Gs', 'A_', 'As', 'B_']


def note_name(i):
    if i < 3:
        return 'X0%d' % i
    k = i - 3
    return '%s%d' % (NOTE[k % 12], 2 + k // 12)


# ---------------------------------------------------------------- code
def norm_code(g):
    """Address-tagged normalised instruction list for aligning versions."""
    ws = [g.w(g.cmds + 2 * i) for i in range(g.ncmds)]
    jphl = [a for a in range(g.cmds - 0x20, g.cmds) if g.b(a) == 0xE9][-1]
    ents = [0x4000, 0x4003] if g.jt else [g.play, g.update]
    code, _ = trace(g.b, ents, {jphl: ws})
    out = []
    for a in sorted(code):
        n, m, i = code[a]
        t = m.replace('{T}', 'T').replace('jr ', 'jp ')
        t = re.sub(r'\{I16\}', 'N', t).replace('{H}', 'H')
        t = re.sub(r'\$[0-9A-F]{2}', 'X', t)
        t = t.replace('ldh', 'ld')
        out.append((a, t))
    return out, code, ws, jphl


def map_names(name):
    """Map DD1 routine names onto this game's addresses."""
    if name == 'DD1':
        names = dict(DD1_NAMES)
    else:
        a_l, _, _, _ = norm_code(Game('DD1'))
        b_l, _, _, _ = norm_code(Game(name))
        sm = difflib.SequenceMatcher(None, [t for _, t in a_l], [t for _, t in b_l], autojunk=False)
        amap = {}
        for op, i1, i2, j1, j2 in sm.get_opcodes():
            if op == 'equal':
                for k in range(i2 - i1):
                    amap[a_l[i1 + k][0]] = b_l[j1 + k][0]
            elif op == 'replace' and i2 - i1 == j2 - j1:
                for k in range(i2 - i1):
                    amap.setdefault(a_l[i1 + k][0], b_l[j1 + k][0])
        names = {}
        for a, n in DD1_NAMES.items():
            if a in amap:
                names[amap[a]] = n
    # command handlers from the table, by index (exact)
    g = Game(name)
    d1 = Game('DD1')
    d1ws = [d1.w(d1.cmds + 2 * i) for i in range(d1.ncmds)]
    ws = [g.w(g.cmds + 2 * i) for i in range(g.ncmds)]
    for i, w in enumerate(ws):
        if i < len(d1ws) and d1ws[i] in DD1_NAMES:
            names[w] = DD1_NAMES[d1ws[i]]
    names = {a: n for a, n in names.items() if not (n.startswith('Cmd_') and a not in ws)}
    names.update(EXTRA_NAMES.get(name, {}))
    names[g.cmds] = 'CommandTable'
    names[g.periods] = 'PeriodTable'
    names[g.sounds] = 'SoundTable'
    names[g.play] = 'SoundPlay'
    names[g.update] = 'SoundUpdate'
    if not g.jt:
        names.pop(0x4000, None)
        names[g.play] = 'SoundPlay'
    return names


class Gen:
    def __init__(self, name):
        self.name = name
        self.g, self.p, self.cov, self.code = coverage(name)
        g = self.g
        self.ram = ram_layout(name, g.ram, g.fs)
        self.names = map_names(name)
        self.labels = {}          # addr -> label (global or .local)
        self.lines = []

    # ---- RAM symbols
    def ram_sym(self, a):
        for n, ad, s in self.ram:
            if ad == a:
                return n
        for n, ad, s in self.ram:
            if ad <= a < ad + s:
                return '%s + %d' % (n, a - ad)
        if a == self.g.ram:
            return 'wSound'
        return None

    def field_sym(self, off, addr):
        """Field offset in an 'ld a,b / add a,XX / ld l,a' access."""
        base = self.g.ram & 0xFF00
        arrs = [(n, ad - base, s) for n, ad, s in self.ram if s > 1 or n in ('wCurFlags',)]
        # special cases: offsets that mean "array - 4" (track index 4-7 used on a 4-entry
        # array of the music tracks, or the priority array)
        exc = self.field_exc.get(addr)
        if exc:
            return exc
        for n, o, s in arrs:
            if o == off and s > 1:
                return 'LOW(%s)' % n
        for n, o, s in arrs:
            if o == off + 4 and s > 1:
                return 'LOW(%s) - 4' % n
        raise ValueError('%s: field %02X at %04X' % (self.name, off, addr))

    # ---- labels
    def build_labels(self):
        g, p = self.g, self.p
        L = {}
        for a, n in self.names.items():
            L[a] = n
        # code branch targets
        for a, (n, m, i) in self.code.items():
            if 'target' in i and i['kind'] in ('jp', 'jr', 'call') and 0x4000 <= i['target'] < 0x8000:
                L.setdefault(i['target'], '.l%04X' % i['target'])
            if 'imm16' in i and 0x4000 <= i['imm16'] < g.end and i['imm16'] not in L:
                L[i['imm16']] = 'Data_%04X' % i['imm16']
        # sound headers
        ptrs = g.sound_ptrs()
        for k, a in enumerate(ptrs):
            L.setdefault(a, 'Sound%02d' % (k + 1))
        for kind, a, t in g.orphans:
            L.setdefault(a, 'UnusedSong' if kind == 'header' else 'UnusedSub')
        # drum tables / drum headers
        for k, (dt, nmax) in enumerate(sorted(p.drumtabs.items())):
            L.setdefault(dt, 'DrumTable' if k == 0 else 'DrumTable%d' % (k + 1))
            for j in range(nmax + 1):
                L.setdefault(g.w(dt + 2 * j), 'Drum%02d' % j)
        # streams listed in headers
        for a in sorted(p.headers):
            h = p.headers[a]
            for t, sp in h['tracks']:
                if sp not in L:
                    L[sp] = '%s_T%d' % (L[a], t)
        # stream targets
        for a, (n, mus) in p.events.items():
            c = g.b(a)
            if c in (0xD1,):
                tg = g.w(a + 1)
                L.setdefault(tg, 'Sub_%04X' % tg)
        for a, (n, mus) in p.events.items():
            c = g.b(a)
            if c in (0xD0, 0xCE, 0xCF):
                tg = g.w(a + n - 2)
                L.setdefault(tg, '.l%04X' % tg)
        self.labels = L
        self.fix_dotted()

    def fix_dotted(self):
        L = self.labels
        cur = None
        for a in sorted(L):
            n = L[a]
            if n.startswith('.'):
                continue
            if '.' in n:
                par = n.split('.')[0]
                if cur != par:
                    L[a] = n.replace('.', '_')
                    cur = L[a]
            else:
                cur = n

    def scopes(self):
        """addr -> scope (last global label at or before addr)."""
        cur = None
        self.scope_of = {}
        for a in sorted(self.labels):
            n = self.labels[a]
            if not n.startswith('.') and '.' not in n:
                cur = n
            self.scope_of[a] = cur

    def ref(self, a, here):
        """Reference to label at a from address here."""
        n = self.labels[a]
        if n.startswith('.'):
            sc = self.scope_of[a]
            if self.cur_scope(here) == sc:
                return n
            return sc + n
        if '.' in n:
            return n
        return n

    def cur_scope(self, here):
        best = None
        for a in self.gl_sorted:
            if a <= here:
                best = self.labels[a]
            else:
                break
        return best

    # ---- emit
    def out(self, s=''):
        self.lines.append(s)

    def emit_label(self, a):
        if a in self.labels:
            n = self.labels[a]
            if n.startswith('.'):
                self.out(n)
            elif '.' in n:
                self.out('.' + n.split('.', 1)[1])
            else:
                self.out()
                self.out(n + ':')

    def emit_code(self, a):
        n, m, i = self.code[a]
        g = self.g
        t = m
        if '{T}' in t:
            tg = i['target']
            t = t.replace('{T}', self.ref(tg, a) if tg in self.labels else '$%04X' % tg)
        if '{H}' in t:
            r = 0xFF00 + i['hram']
            t = t.replace('{H}', HW.get(r, '$%04X' % r))
        if '{I16}' in t:
            v = i['imm16']
            if v in HW:
                s = HW[v]
            elif 0x4000 <= v < 0x8000 and v in self.labels:
                s = self.ref(v, a)
            elif (v & 0xFF00) in (g.ram & 0xFF00,) and self.ram_sym(v):
                s = self.ram_sym(v)
            elif v == g.ram + 8 and t.startswith('ld hl'):
                s = 'wSfxPriority - 4'
            else:
                s = '$%04X' % v
            if t.startswith('ld hl') and v in self.hl_exc:
                s = self.hl_exc[v]
            t = t.replace('{I16}', s)
        # immediates
        mm = re.match(r'(ld h|add a,|ld c|sub a,) ?,? ?\$([0-9A-F]{2})$', t)
        prev = self.prev_text
        if t == 'ld h, $%02X' % (g.ram >> 8):
            t = 'ld h, HIGH(wSound)'
        elif t.startswith('add a, $') and self.next_text(a) == 'ld l, a' and prev in ('ld a, b',):
            off = int(t[8:], 16)
            t = 'add a, ' + self.field_sym(off, a)
        elif t.startswith('add a, $') and prev in ('add a, c', 'ld a, [wCurRegBase]'):
            r = 0xFF00 + int(t[8:], 16)
            t = 'add a, LOW(%s)' % HW[r]
        elif t.startswith('ld c, $'):
            v = int(t[7:], 16)
            if 0x10 <= v <= 0x30 and (0xFF00 + v) in HW:
                t = 'ld c, LOW(%s)' % HW[0xFF00 + v]
        self.prev_text = t
        cmt = ''
        self.out('\t%s%s' % (t, cmt))
        return n

    def next_text(self, a):
        n = self.code[a][0]
        nx = self.code.get(a + n)
        return nx[1] if nx else None

    # ---- data helpers
    def db(self, bs, cmt=''):
        self.out('\tdb ' + ', '.join('$%02X' % x for x in bs) + (('\t; ' + cmt) if cmt else ''))

    def lbl_or_hex(self, v, here):
        if v in self.labels:
            return self.ref(v, here)
        return '$%04X' % v

    def emit_event(self, a):
        g, p = self.g, self.p
        c = g.b(a)
        n, mus = p.events[a]
        ts = p.evt.get(a, set())
        kind = None
        if ts:
            kinds = set('m' if t < 3 else ('d' if t == 3 else ('n' if t == 7 else 's')) for t in ts)
            kind = kinds.pop() if len(kinds) == 1 else 'x'
        if c < 0x40:
            self.out('\t%s %d' % ('len' if mus else 'wait', c))
        elif c < 0xC0:
            idx = c & 0x3F
            if kind == 'd':
                s = 'drum %d' % idx
            elif kind == 'n':
                s = 'noise $%02X' % (c - 0x40)
            else:
                s = 'note %s' % note_name(idx)
            if c >= 0x80:
                if n == 2:
                    f = g.b(a + 1)
                    fl = []
                    for bit, nm in ((0x80, 'NX_HOLD'), (0x40, 'NX_SHORT'), (0x20, 'NX_BIT5')):
                        if f & bit:
                            fl.append(nm)
                    rest = f & 0x1F
                    fs = ' | '.join(fl) if fl else '0'
                    if rest:
                        fs += ' | $%02X' % rest
                    self.out('\t' + s.replace('note ', 'note_x ').replace('drum ', 'drum_x ') + ', ' + fs)
                else:
                    self.out('\t' + s.replace('note ', 'note_h ').replace('drum ', 'drum_h ').replace('noise ', 'noise_h '))
            else:
                self.out('\t' + s)
        else:
            nm = CMDNAMES[c - 0xC0]
            if c in (0xCD, 0xD0, 0xD1, 0xDE):
                self.out('\t%s %s' % (nm, self.lbl_or_hex(g.w(a + 1), a)))
            elif c in (0xCE, 0xCF):
                self.out('\t%s %d, %s' % (nm, g.b(a + 1), self.lbl_or_hex(g.w(a + 2), a)))
            elif c == 0xDB:
                self.out('\t%s %d, $%02X, %d' % (nm, g.b(a + 1), g.b(a + 2), g.b(a + 3)))
            elif CMDLEN[c] == 2:
                v = g.b(a + 1)
                if c in (0xC0, 0xC1, 0xC2, 0xC3, 0xC4, 0xC5, 0xD4):
                    self.out('\t%s $%02X' % (nm, v))
                else:
                    self.out('\t%s %d' % (nm, v))
            else:
                self.out('\t' + nm)
            if c in (0xD0, 0xD2, 0xD3):
                # nothing after an end in the same stream unless labelled
                pass
        return n

    def emit_header(self, a):
        g, h = self.g, self.p.headers[a]
        if h.get('broken'):
            self.out('\tsnd_sfx $%02X\t; header ends here: the driver reads the $FF below as the repeat flag' % h['b0'])
            self.out('\tdb $FF\t\t; (see the documentation: playing this id starts garbage tracks)')
            return 2
        if h['music']:
            self.out('\tsnd_music')
        else:
            self.out('\tsnd_sfx $%02X' % h['b0'])
            if 'repeat' in h:
                self.out('\tsnd_repeat %d' % h['repeat'][1])
        for t, sp in h['tracks']:
            self.out('\tsnd_track %d, %s' % (t, self.lbl_or_hex(sp, a)))
        self.out('\tsnd_hdr_end')
        return h['len']

    # ---- instruments
    def parse_instruments(self, s, e):
        """Sequential instruments in [s, e). Returns list of (addr, len, parts)."""
        g = self.g
        out = []
        a = s
        while a < e:
            q = a + 1
            parts = [('duty', g.b(a))]
            ok = True
            for lst in range(2):
                pairs = []
                while q < e and g.b(q) != 0:
                    pairs.append((g.b(q), g.b(q + 1)))
                    q += 2
                if q >= e:
                    ok = False
                    break
                parts.append(('env', pairs))
                q += 1
            if not ok:
                break
            out.append((a, q - a, parts))
            a = q
        return out, a

    def generate(self):
        g, p = self.g, self.p
        self.build_labels()
        self.gl_sorted = sorted(a for a, n in self.labels.items() if not n.startswith('.') and '.' not in n)
        self.scopes()
        self.prev_text = ''
        # instrument bank and duty table
        refs = sorted(p.instr)
        full = sorted(a for a, ts in p.instr.items() if any(t < 4 for t in ts))
        duty_start = g.end - 4
        istart = full[0]
        while istart - 1 not in self.cov:
            istart -= 1
        inst, iend = self.parse_instruments(istart, duty_start)
        if iend != duty_start:
            raise ValueError('%s: instrument bank ends at %04X, duty table at %04X' % (self.name, iend, duty_start))
        starts = {a for a, _, _ in inst}
        for k, (a, n, parts) in enumerate(inst):
            if a not in self.labels:
                self.labels[a] = 'Inst%02d' % k
        for r in refs:
            if r >= duty_start:
                self.labels.setdefault(r, 'Duty%02X' % g.b(r))
            elif r not in starts:
                raise ValueError('instrument ref %04X not at start' % r)
        self.gl_sorted = sorted(a for a, n in self.labels.items() if not n.startswith('.') and '.' not in n)
        self.scopes()
        unused_inst = [a for a, _, _ in inst if a not in p.instr]
        # init wave address
        initwave = None
        for a, (n, m, i) in self.code.items():
            if m.startswith('ld hl') and i.get('imm16') in self.labels and self.labels[i['imm16']] in ('InitWave', 'Data_%04X' % i['imm16']):
                if i['imm16'] < 0x4100:
                    initwave = i['imm16']
        self.labels[initwave] = 'InitWave'
        self.gl_sorted = sorted(a for a, n in self.labels.items() if not n.startswith('.') and '.' not in n)
        self.scopes()
        # the RAM field exceptions (track 4-7 index into music-track arrays)
        self.field_exc = {}
        self.hl_exc = {}
        self.find_exceptions()

        self.out('; Technos Japan sound driver - %s' % TITLES[self.name])
        self.out('; generated by tools/gen_tj.py from the original ROM (bank %d)' % g.bank)
        self.out()
        self.out('DEF TJ_VERSION EQU %d' % g.ver)
        self.out()
        self.out('INCLUDE "tj_sound.inc"')
        self.out('INCLUDE "%s_ram.inc"' % self.name)
        self.out()
        self.out('SECTION "Sound driver", ROMX[$4000], BANK[%d]' % g.bank)
        a = 0x4000
        inst_by = {x[0]: x for x in inst}
        pan_tab = self.names_rev('PanTable')
        spare = [self.names_rev('SpareWave1'), self.names_rev('SpareWave2')]
        section = None
        while a < g.end:
            if a in self.code:
                if section != 'code':
                    section = 'code'
                self.emit_label(a)
                a += self.emit_code(a)
                continue
            self.emit_label(a)
            if a == initwave or a in spare:
                self.db([g.b(a + k) for k in range(16)])
                a += 16
            elif a == pan_tab:
                for k in range(4):
                    self.db([g.b(a + 5 * k + j) for j in range(5)], 'mask, pan 0-3 for channel %d' % (k + 1))
                a += 20
            elif a == g.cmds:
                for k in range(g.ncmds):
                    self.out('\tdw %s\t; $%02X' % (self.ref(g.w(a + 2 * k), a), 0xC0 + k))
                a += 2 * g.ncmds
            elif a == g.periods:
                for k in range(65):
                    q = a + k * g.pstride
                    if g.pstride == 2:
                        self.out('\tdw $%04X\t; %s' % (g.w(q), note_name(k) if k < 64 else '(next)'))
                    else:
                        self.out('\tperiod $%04X, %d\t; %s' % (g.w(q), g.b(q + 2), note_name(k) if k < 64 else '(next)'))
                a += 65 * g.pstride
            elif a == g.sounds:
                for k in range(g.nsounds):
                    if k and a + 2 * k in self.labels:
                        self.emit_label(a + 2 * k)
                    self.out('\tdw %s\t; %d' % (self.ref(g.w(a + 2 * k), a), k + 1))
                a += 2 * g.nsounds
            elif a in p.headers:
                a += self.emit_header(a)
            elif a in p.drumtabs:
                for k in range(p.drumtabs[a] + 1):
                    self.out('\tdw %s' % self.ref(g.w(a + 2 * k), a))
                a += 2 * (p.drumtabs[a] + 1)
            elif a in p.events:
                a += self.emit_event(a)
            elif a in inst_by:
                _, n, parts = inst_by[a]
                cm = '' if a in p.instr else '\t; unused'
                self.out('\tinst_duty $%02X%s' % (parts[0][1], cm))
                for kind, pairs in parts[1:]:
                    for f, v in pairs:
                        self.out('\tenv %d, $%02X' % (f, v))
                    self.out('\tenv_end')
                a += n
            elif a >= duty_start:
                self.db([g.b(a)])
                a += 1
            elif g.b(a) == 0xD3:
                self.out('\tsnd_end\t; not reached')
                a += 1
            else:
                raise ValueError('%s: nothing at %04X' % (self.name, a))
            # check no label falls inside the item just emitted
        self.check_labels()
        return '\n'.join(self.lines) + '\n'

    def names_rev(self, n):
        for a, x in self.labels.items():
            if x == n:
                return a
        return None

    def check_labels(self):
        emitted = set()
        # crude: every label address must have been an item start
        pass

    def find_exceptions(self):
        """Field accesses whose offset is not an array start."""
        g = self.g
        base = g.ram & 0xFF00
        arr_starts = {ad - base: n for n, ad, s in self.ram if s > 1}
        ks = sorted(self.code)
        prevm = {ks[k]: self.code[ks[k - 1]][1] for k in range(1, len(ks))}
        for a, (n, m, i) in self.code.items():
            if m.startswith('add a, $') and self.next_text(a) == 'ld l, a' and prevm.get(a) == 'ld a, b':
                off = int(m[8:], 16)
                if off in arr_starts:
                    continue
                self.field_exc[a] = None
        # resolve: the end handler's music-flag/update accesses and the priority accesses
        for a in list(self.field_exc):
            off = int(self.code[a][1][8:], 16)
            cand = [n for o, n in arr_starts.items() if o == off + 4]
            if len(cand) == 1:
                self.field_exc[a] = 'LOW(%s) - 4' % cand[0]
            else:
                raise ValueError('%s: unresolved field %02X at %04X' % (self.name, off, a))
        # array starts that are reached as "array - 4" in Cmd_End (music update flags)
        # are written exactly; nothing else to do


TITLES = {'DD1': 'Double Dragon (U)', 'DIG': 'Dig Dug (E)', 'DD2': 'Double Dragon II (U)',
          'UB': 'Ultraman Ball (J)'}


def ram_inc(name):
    g = Game(name)
    lay = ram_layout(name, g.ram, g.fs)
    o = ['; RAM of the Technos Japan sound driver - %s' % TITLES[name],
         '; arrays of 8 are indexed by track (0-3 music, 4-7 sound effects),',
         '; arrays of 4 by music track, arrays of 3 by tone music track (0-2).', '',
         'DEF wSound EQU $%04X' % g.ram, '']
    for n, a, s in lay:
        o.append('DEF %-14s EQU $%04X\t; %d' % (n, a, s))
    return '\n'.join(o) + '\n'


if __name__ == '__main__':
    name, outp = sys.argv[1], sys.argv[2]
    txt = Gen(name).generate()
    open(outp, 'w').write(txt)
    open(os.path.join(os.path.dirname(outp), '%s_ram.inc' % name), 'w').write(ram_inc(name))
