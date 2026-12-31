"""Generate an RGBDS disassembly of the TOSE sound driver and its data.

usage: python tools/gen_tose.py GAME out.asm      (run from the folder with the ROMs)
also writes <GAME>_ram.inc next to out.asm
"""
import sys, os, re, difflib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F
from sm83 import dis
from trace import trace
import names as N

ANNOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'annot')

# ---------------------------------------------------------------- per-game driver layout
DRV = {
    'HLR': dict(entries=[0x3DCF, 0x3E17, 0x3E3B, 0x3E42, 0x3E78],
                tables=[(0x3DD3, 0x3DE4, '.initWave', 'rst', 16),
                        (0x4215, 0x42D5, 'PeriodTable', 'dw', 16),
                        (0x42D5, 0x4355, 'VolTableData', 'db', 16),
                        (0x4355, 0x439D, 'EnvTableData', 'db', 8),
                        (0x439D, 0x43DD, 'VibTableData', 'db', 8)]),
    'YC': dict(entries=[0x2E15, 0x2E38, 0x2E96],
               tables=[(0x2FA5, 0x2FE5, 'WaveTable', 'db', 16), (0x3157, 0x3167, 'NoiseTable', 'db', 16),
                       (0x3393, 0x33C3, 'PeriodTable', 'dw', 12), (0x33C3, 0x3453, 'EnvTable', 'db', 16),
                       (0x3453, 0x3553, 'VolTable', 'db', 16), (0x3553, 0x35D3, 'VibTable', 'db', 16)]),
    'CS4': dict(entries=[0x0F0D, 0x0F32, 0x0F9D],
                tables=[(0x10D0, 0x1110, 'WaveTable', 'db', 16), (0x1282, 0x1292, 'NoiseTable', 'db', 16),
                        (0x14C3, 0x14F3, 'PeriodTable', 'dw', 12), (0x14F3, 0x1583, 'EnvTable', 'db', 16),
                        (0x1583, 0x1683, 'VolTable', 'db', 16), (0x1683, 0x1703, 'VibTable', 'db', 16)]),
    'KBB': dict(entries=[0x3507, 0x352A, 0x3592],
                tables=[(0x36AB, 0x373B, 'WaveTable', 'db', 16), (0x38EA, 0x38FA, 'NoiseTable', 'db', 16),
                        (0x3B5D, 0x3B8D, 'PeriodTable', 'dw', 12), (0x3B8D, 0x3C2D, 'EnvTable', 'db', 16),
                        (0x3C2D, 0x3D2D, 'VolTable', 'db', 16), (0x3D2D, 0x3DAD, 'VibTable', 'db', 16)]),
}
DRV['HLR']['code'] = (0x3DCF, 0x43DD)
DRV['YC']['code'] = (0x2E15, 0x35D3)
DRV['CS4']['code'] = (0x0F0D, 0x1703)
DRV['KBB']['code'] = (0x3507, 0x3DAD)
DRV['LRK'] = dict(entries=[0x4013, 0x4014, 0x4117, 0x40AC, 0x4041, 0x4046], code=(0x4000, 0x49A9),
                  tables=[(0x4000, 0x4013, 'JumpTable', 'jt', 1), (0x43F1, 0x4401, 'NoiseTable', 'db', 16),
                          (0x4667, 0x4697, 'PeriodTable', 'dw', 12), (0x4697, 0x4797, 'VolTable', 'db', 16),
                          (0x4797, 0x4817, 'VibTable', 'db', 16), (0x4839, 0x48F9, 'WaveTable', 'db', 16),
                          (0x48F9, 0x4909, 'EnvTable0', 'db', 16), (0x4909, 0x49A9, 'EnvTable', 'db', 16)])
DRV['BRM'] = dict(entries=[0x3560, 0x3561, 0x3597, 0x35A2, 0x3608, 0x3695], code=(0x31DC, 0x3F0E),
                  tables=[(0x31DC, 0x338C, 'WaveTable', 'db', 16), (0x338C, 0x3390, 'EnvTables', 'dw', 2),
                          (0x3390, 0x3480, 'EnvTable0', 'db', 16), (0x3480, 0x3560, 'EnvTable1', 'db', 16),
                          (0x3A1B, 0x3A2B, 'NoiseTable', 'db', 16), (0x3CA9, 0x3CD9, 'PeriodTable', 'dw', 12),
                          (0x3CD9, 0x3DD9, 'VolTable', 'db', 16), (0x3DD9, 0x3EC9, 'VibTable', 'db', 16),
                          (0x3F05, 0x3F0E, 'BankTable', 'bt', 4)])
DRV['STK'] = dict(entries=[0x278D, 0x278E, 0x27C0, 0x27CC, 0x27D6, 0x283A, 0x28C2], code=(0x278D, 0x3476),
                  tables=[(0x2C1F, 0x2C2F, 'NoiseTable', 'db', 16), (0x2E97, 0x2EC7, 'PeriodTable', 'dw', 12),
                          (0x2EC7, 0x2FC7, 'VolTable', 'db', 16), (0x2FC7, 0x30B7, 'VibTable', 'db', 16),
                          (0x30F2, 0x32A2, 'WaveTable', 'db', 16), (0x32A2, 0x32A6, 'EnvTables', 'dw', 2),
                          (0x32A6, 0x3396, 'EnvTable0', 'db', 16), (0x3396, 0x3476, 'EnvTable1', 'db', 16)],
                  extra=[(0x3F6E, 0x3F7F, 'BankTable', 'bt', 4)])
DRV['GMR'] = dict(entries=[0x222A, 0x222B, 0x2258, 0x2263, 0x22C9, 0x2365], code=(0x222A, 0x2CEC),
                  tables=[(0x270E, 0x271E, 'NoiseTable', 'db', 16), (0x299C, 0x29CC, 'PeriodTable', 'dw', 12),
                          (0x29CC, 0x2ACC, 'VolTable', 'db', 16), (0x2ACC, 0x2B4C, 'VibTable', 'db', 16),
                          (0x2B6E, 0x2B7A, 'BankTable', 'bt', 4), (0x2B7A, 0x2C4A, 'WaveTable', 'db', 16),
                          (0x2C4A, 0x2C4C, 'EnvTables', 'dw', 1), (0x2C4C, 0x2CEC, 'EnvTable0', 'db', 16)])
DRV['HKB'] = dict(entries=[0x0A31, 0x0A32, 0x0A68, 0x0A73, 0x0AD9, 0x0B66], code=(0x0A31, 0x15B6),
                  tables=[(0x0EF4, 0x0F04, 'NoiseTable', 'db', 16), (0x1198, 0x11C8, 'PeriodTable', 'dw', 12),
                          (0x11C8, 0x12C8, 'VolTable', 'db', 16), (0x12C8, 0x13B8, 'VibTable', 'db', 16),
                          (0x13F4, 0x14D4, 'WaveTable', 'db', 16), (0x14D4, 0x14D6, 'EnvTables', 'dw', 1),
                          (0x14D6, 0x15B6, 'EnvTable0', 'db', 16)],
                  extra=[(0x3114, 0x3125, 'BankTable', 'bt', 4)])
DRV['LK2'] = dict(entries=[0x2D18, 0x2D19, 0x2D4F, 0x2D5A, 0x2DC0, 0x2E4D], code=(0x2D18, 0x3A98),
                  tables=[(0x320B, 0x321B, 'NoiseTable', 'db', 16), (0x34AF, 0x34DF, 'PeriodTable', 'dw', 12),
                          (0x34DF, 0x35DF, 'VolTable', 'db', 16), (0x35DF, 0x36CF, 'VibTable', 'db', 16),
                          (0x370B, 0x3714, 'BankTable', 'bt', 4), (0x3714, 0x38C4, 'WaveTable', 'db', 16),
                          (0x38C4, 0x38C8, 'EnvTables', 'dw', 2), (0x38C8, 0x39B8, 'EnvTable0', 'db', 16),
                          (0x39B8, 0x3A98, 'EnvTable1', 'db', 16)])
DRV['DWM'] = dict(entries=[0x3330, 0x3331, 0x335E, 0x3363, 0x33C9, 0x3473, 0x36B3], code=(0x316E, 0x3C25),
                  tables=[(0x316E, 0x326E, 'WaveTable', 'db', 16), (0x326E, 0x3270, 'EnvTables', 'dw', 1),
                          (0x3270, 0x3330, 'EnvTable0', 'db', 16), (0x3466, 0x3473, 'BankTable', 'bt', 4),
                          (0x37C5, 0x37D5, 'NoiseTable', 'db', 16), (0x3A53, 0x3A83, 'PeriodTable', 'dw', 12),
                          (0x3A83, 0x3B83, 'VolTable', 'db', 16), (0x3B83, 0x3C03, 'VibTable', 'db', 16)])
DRV['MGS'] = dict(entries=[0x1CC8, 0x1CC9, 0x1CFF, 0x1D0A, 0x1D70, 0x1E3B, 0x27BA], code=(0x1CC8, 0x2C06),
                  tables=[(0x2259, 0x2269, 'NoiseTable', 'db', 16), (0x2513, 0x2543, 'PeriodTable', 'dw', 12),
                          (0x2543, 0x2643, 'VolTable', 'db', 16), (0x2643, 0x2733, 'VibTable', 'db', 16),
                          (0x27C3, 0x2973, 'WaveTable', 'db', 16), (0x2973, 0x2979, 'EnvTables', 'dw', 3),
                          (0x2979, 0x29D9, 'EnvTable0', 'db', 16), (0x29D9, 0x29DA, 'EnvTable0Extra', 'db', 1),
                          (0x29DA, 0x29FA, 'EnvTable0End', 'db', 16), (0x29FA, 0x2AEA, 'EnvTable1', 'db', 16),
                          (0x2AEA, 0x2BCA, 'EnvTable2', 'db', 16), (0x2BCA, 0x2C06, 'BankTable', 'bt5', 5)])
DRV['GBH'] = dict(entries=[0x2D51, 0x2DCC, 0x2DD8, 0x2DF3, 0x2E0C, 0x2E28, 0x2E2E, 0x2E49, 0x2E55, 0x2E59, 0x2E64,
                           0x2E74, 0x2FEA, 0x39E2], code=(0x2D51, 0x3E41),
                  tables=[(0x3942, 0x3972, 'PeriodTable', 'dw', 12), (0x3972, 0x39A2, 'Table3972', 'db', 16),
                          (0x39A2, 0x39E2, 'RandomTable', 'db', 16), (0x3A07, 0x3A09, 'WaveTables', 'dw', 1),
                          (0x3A09, 0x3B09, 'WaveTable', 'db', 16), (0x3B09, 0x3B0B, 'EnvTables', 'dw', 1),
                          (0x3B0B, 0x3BFB, 'EnvTable', 'db', 16), (0x3BFB, 0x3C25, 'BankTable', 'bt5', 5),
                          (0x3C25, 0x3E41, 'SoundList', 'db', 4)])
DRV['MAR'] = dict(entries=[0x1E93, 0x1F26, 0x1F27, 0x1F63, 0x1F6E, 0x1FD4, 0x1FF0, 0x2099], code=(0x1E93, 0x2CC2),
                  tables=[(0x253A, 0x254A, 'NoiseTable', 'db', 16), (0x27F5, 0x2825, 'PeriodTable', 'dw', 12),
                          (0x2825, 0x2925, 'VolTable', 'db', 16), (0x2925, 0x2A15, 'VibTable', 'db', 16),
                          (0x2AAC, 0x2AAE, 'WaveTables', 'dw', 1), (0x2AAE, 0x2BAE, 'WaveTable', 'db', 16),
                          (0x2BAE, 0x2BB0, 'EnvTables', 'dw', 1), (0x2BB0, 0x2CA0, 'EnvTable0', 'db', 16),
                          (0x2CA0, 0x2CC1, 'BankTable', 'bt', 4), (0x2CC1, 0x2CC2, 'BankTable2', 'bt', 4)])
DRV['ELI'] = DRV['MAR']
DRV['TOP'] = dict(entries=[0x1652, 0x1688, 0x1693, 0x16F9, 0x170D, 0x17AA], code=(0x1652, 0x23BB),
                  tables=[(0x1C38, 0x1C48, 'NoiseTable', 'db', 16), (0x1EF3, 0x1F23, 'PeriodTable', 'dw', 12),
                          (0x1F23, 0x2023, 'VolTable', 'db', 16), (0x2023, 0x2113, 'VibTable', 'db', 16),
                          (0x21AA, 0x21C7, 'BankTable', 'bt', 4), (0x21C7, 0x21C9, 'WaveTables', 'dw', 1),
                          (0x21C9, 0x22C9, 'WaveTable', 'db', 16), (0x22C9, 0x22CB, 'EnvTables', 'dw', 1),
                          (0x22CB, 0x23BB, 'EnvTable0', 'db', 16)])
VERSION = {'HLR': 1, 'YC': 2, 'CS4': '2b', 'KBB': 3, 'LRK': '3b', 'BRM': 4, 'STK': '4s', 'GMR': '4g', 'HKB': '4h', 'LK2': '4r', 'DWM': '3d', 'MGS': '4m', 'GBH': 5, 'MAR': '4a', 'ELI': '4a', 'TOP': '4t'}
DERIVE = {'CS4': 'YC', 'KBB': 'YC', 'LRK': 'KBB', 'STK': 'BRM', 'GMR': 'BRM', 'HKB': 'BRM', 'LK2': 'HKB', 'DWM': 'LRK', 'MGS': 'LK2', 'MAR': 'MGS', 'ELI': 'MAR', 'TOP': 'MAR'}
DRVBANK = {'LRK': 0x18}


def parse_annot(game):
    p = os.path.join(ANNOT, game + '.txt')
    out = {}
    if not os.path.exists(p):
        return out
    for line in open(p, encoding='utf-8'):
        line = line.rstrip('\n')
        if not line.strip() or line.startswith('#'):
            continue
        m = re.match(r'([0-9A-Fa-f]{4})\s*(.*)$', line)
        a = int(m.group(1), 16)
        rest = m.group(2)
        d = out.setdefault(a, {})
        com = None
        if ';' in rest:
            rest, com = rest.split(';', 1)
            com = com.strip()
        op = None
        if '|' in rest:
            rest, op = rest.split('|', 1)
            op = op.strip()
        lab = rest.strip()
        if lab == '-':
            d['label'] = None
        elif lab:
            d['label'] = lab.rstrip(':')
        if op is not None:
            d['op'] = op
        if com is not None:
            d['com'] = com
    return out


def code_list(rom, game):
    lo, hi = DRV[game]['code']
    c = trace(rom, DRV[game]['entries'], lo, hi, bank=DRVBANK.get(game, 1))
    return c


def norm(t, full=False):
    if full:     # different RAM layouts: keep only the sound registers
        return re.sub(r'\$(?!FF[123][0-9A-F]\b)[0-9A-F]{4}', '$X', t)
    return re.sub(r'\$(?!FF[0-9A-F]{2}\b|DD[0-9A-F]{2}\b)[0-9A-F]{4}', '$X', t)


def full_annot(game, rom=None):
    """annotations of a game: carried over from DERIVE[game] (recursively), then its own file"""
    rom = rom or F.load(game)
    an = {}
    if game in DERIVE:
        src = DERIVE[game]
        an = derive(src, game, {src: F.load(src), game: rom})
    for a, d in parse_annot(game).items():
        an.setdefault(a, {}).update(d)
    return an


def derive(src, dst, roms):
    """carry annotations from src to dst through aligned identical instructions"""
    sa = full_annot(src, roms[src])
    cs = code_list(roms[src], src)
    cd = code_list(roms[dst], dst)
    A = sorted(cs)
    B = sorted(cd)
    full = VERSION[src] != VERSION[dst] and (str(VERSION[dst])[0] == '4')
    bs, bd = DRVBANK.get(src, 1), DRVBANK.get(dst, 1)
    an = [norm(dis(roms[src], a, bs)[1], full) for a in A]
    bn = [norm(dis(roms[dst], a, bd)[1], full) for a in B]
    sm = difflib.SequenceMatcher(None, an, bn, autojunk=False)
    out = {}
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == 'equal':
            for k in range(i2 - i1):
                if A[i1 + k] in sa:
                    out[B[j1 + k]] = dict(sa[A[i1 + k]])
    # map table labels too
    for (s0, s1, n, k, r), (d0, d1, n2, k2, r2) in zip(DRV[src]['tables'], DRV[dst]['tables']):
        pass
    return out


def fmt_hex(v, n=2):
    return f'${v:0{n}X}'


class CodeGen:
    def __init__(self, game, rom):
        self.g = game
        self.rom = rom
        self.ver = VERSION[game]
        self.db = DRVBANK.get(game, 1)
        self.sym = dict(N.HW)
        self.sym.update(N.game_symbols(game, self.ver))
        self.code = code_list(rom, game)
        lo, hi = DRV[game]['code']
        self.lo, self.hi = lo, hi
        self.an = full_annot(game, rom)
        # table labels
        self.tables = DRV[game]['tables'] + DRV[game].get('extra', [])
        self.labels = {}       # addr -> full name (Global or Global.local)
        cur = None
        targets = set()
        for a in sorted(self.code):
            l, t, tg, k = dis(rom, a, self.db)
            if k in ('jr', 'jp', 'call', 'jr!', 'jp!') and tg is not None and lo <= tg < hi:
                targets.add(tg)
        allad = sorted(set(self.code) | {t[0] for t in self.tables})
        for a in allad:
            lab = self.an.get(a, {}).get('label')
            tab = [t for t in self.tables if t[0] == a]
            if tab:
                lab = tab[0][2]
            if lab and not lab.startswith('.') and False:
                pass
            if lab and not lab.startswith('.'):
                cur = lab
                self.labels[a] = lab
            elif lab:
                self.labels[a] = cur + lab
            elif a in targets:
                self.labels[a] = f'{cur}.l{a:04X}'

    def ref(self, target, at):
        """label text for target referenced from instruction at address 'at'"""
        full = self.labels.get(target)
        if full is None:
            # inside a table?
            for s, e, n, k, r in self.tables:
                if s <= target < e:
                    return f'{n} + {target - s}'
                if s - 16 <= target < s:
                    return f'{n} - {s - target}'
            return None
        if '.' in full:
            g, l = full.split('.', 1)
            cg = self.global_of(at)
            if cg == g:
                return '.' + l
        return full

    def global_of(self, a):
        g = None
        for x in sorted(self.labels):
            if x > a:
                break
            if '.' not in self.labels[x]:
                g = self.labels[x]
        return g

    def instr(self, a):
        l, t, tg, k = dis(self.rom, a, self.db)
        an = self.an.get(a, {})
        t = t.replace('ld [$FF00+c],a', 'ldh [c],a').replace('ld a,[$FF00+c]', 'ldh a,[c]')
        if 'op' in an:
            t = re.sub(r'\$[0-9A-F]{2,4}(?!.*\$[0-9A-F])', lambda m: an['op'], t, count=1)
            return l, t
        if tg is not None and k in ('jr', 'jp', 'call', 'jr!', 'jp!'):
            r = self.ref(tg, a)
            if r:
                t = t.replace(f'${tg:04X}', r)
            return l, t
        m = re.search(r'\$([0-9A-F]{4})', t)
        if m:
            v = int(m.group(1), 16)
            r = None
            if v in self.sym:
                r = self.sym[v]
            elif self.lo <= v < self.hi or any(s <= v < e for s, e, n, k_, r_ in self.tables):
                r = self.ref(v, a)
            if r:
                t = t.replace('$' + m.group(1), r)
        return l, t

    def emit_table(self, out, tab):
        rom, db = self.rom, self.db
        s, e, n, kind, row = tab
        com = self.an.get(s, {}).get('com')
        if com:
            out.append(f'    ; {com}')
        if kind == 'dw':
            for i in range(s, e, row * 2):
                ws = [F.rdw(rom, db, j) for j in range(i, min(e, i + row * 2), 2)]
                out.append('    dw ' + ','.join((self.ref(w, s) or fmt_hex(w, 4)) for w in ws))
        elif kind == 'jt':
            out.append(f'    db ${F.rd(rom, db, s):02X}  ; bank number')
            for i in range(s + 1, e, 2):
                w = F.rdw(rom, db, i)
                out.append(f'    dw {self.ref(w, s) or fmt_hex(w, 4)}')
        elif kind == 'bt':
            for i in range(s, e - 1, 4):
                f_, w, b = F.rd(rom, db, i), F.rdw(rom, db, i + 1), F.rd(rom, db, i + 2 + 1)
                out.append(f'    db ${f_:02X}  ; first id\n    dw ${w:04X}\n    db ${b:02X}  ; bank')
            if (e - s) % 4:
                out.append(f'    db ${F.rd(rom, db, e - 1):02X}  ; end')
        elif kind == 'bt5':
            for i in range(s, e - (e - s) % 5, 5):
                f_, w, b = F.rdw(rom, db, i), F.rdw(rom, db, i + 2), F.rd(rom, db, i + 4)
                out.append(f'    dw {f_}  ; first id\n    dw ${w:04X}\n    db ${b:02X}  ; bank')
            if (e - s) % 5:
                out.append('    db ' + ', '.join(f'${F.rd(rom, db, j):02X}' for j in range(e - (e - s) % 5, e)) + '  ; end')
        elif kind == 'rst':
            n_ = F.rd(rom, db, s)
            out.append(f'    db {n_}  ; byte count')
            bs = [F.rd(rom, db, j) for j in range(s + 1, e)]
            out.append('    db ' + ','.join(fmt_hex(b) for b in bs))
        else:
            for i in range(s, e, row):
                bs = [F.rd(rom, db, j) for j in range(i, min(e, i + row))]
                out.append('    db ' + ','.join(fmt_hex(b) for b in bs))

    def emit(self, out):
        a = self.lo
        rom = self.rom
        last_global = None
        while a < self.hi:
            if a in self.labels:
                name = self.labels[a]
                if '.' in name:
                    out.append(f'.{name.split(".", 1)[1]}')
                else:
                    out.append('')
                    out.append(f'{name}:')
            tab = [t for t in self.tables if t[0] == a]
            if tab:
                self.emit_table(out, tab[0])
                a = tab[0][1]
                continue
            if a not in self.code:
                raise SystemExit(f'{self.g}: no code or table at {a:04X}')
            l, t = self.instr(a)
            com = self.an.get(a, {}).get('com')
            line = f'    {t}'
            if com:
                line = f'{line:<40}; {com}'
            out.append(line)
            a += l


# ---------------------------------------------------------------- sound data
NOTE = ['C_', 'Cs', 'D_', 'Ds', 'E_', 'F_', 'Fs', 'G_', 'Gs', 'A_', 'As', 'B_']


def note_name(b):
    o, s = b >> 4, b & 15
    return f'{NOTE[s]}{o + 2}'


class DataGen:
    def __init__(self, game, rom, bank, tab, prefix):
        self.g, self.rom, self.bank, self.tab, self.prefix = game, rom, bank, tab, prefix
        self.ver = VERSION[game]
        if self.ver == '3b':
            self.ver = 3
        self.ss = 21 if self.ver == 1 else 25

    def build(self):
        rom, bank = self.rom, self.bank
        hdrs, tend = F.headers(rom, bank, self.tab)
        self.hdrs = hdrs
        ptrs = {}
        for i, (s, c, p) in enumerate(hdrs):
            ptrs.setdefault(p, []).append(i)
        self.ptrs = ptrs
        # parse streams
        streams = {}
        for p in sorted(ptrs):
            streams[p] = F.stream_events(rom, bank, p, stops=set(ptrs))
        self.streams = streams
        self.tend = tend
        return self

    def chan_of(self, p):
        return {self.hdrs[i][1] & 3 for i in self.ptrs[p]}

    def emit(self, out):
        rom, bank, pre = self.rom, self.bank, self.prefix
        ss = self.ss
        name = {}
        for p, ids in self.ptrs.items():
            name[p] = f'{pre}Snd{ids[0]:03d}'
        out.append(f'{pre}SoundTable:')
        for i, (s, c, p) in enumerate(self.hdrs):
            extra = ''
            if s % ss:
                extra = f'  ; slot offset ${s:02X} is not a slot boundary'
                out.append(f'    db ${s:02X}, ${c:02X}\n    dw {name[p]}  ; {i}{extra}')
                continue
            out.append(f'    sound {s // ss}, {c}, {name[p]}  ; {i}')
        a = self.tend
        order = sorted(self.streams)
        for p in order:
            if a < p:
                self.raw(out, a, p, 'unreferenced')
                a = p
            if a > p:
                raise SystemExit(f'overlap at {p:04X}')
            hdr, ev, end = self.streams[p]
            ids = self.ptrs[p]
            chans = self.chan_of(p)
            out.append('')
            out.append(f'{name[p]}:  ; sound ' + ', '.join(str(i) for i in ids) +
                       ' (channel ' + ', '.join(str(c) for c in sorted(chans)) + ')')
            self.stream(out, p, hdr, ev, chans)
            a = end
        self.end = a
        return a

    def raw(self, out, a, b, why):
        out.append(f'    ; ${a:04X}-${b - 1:04X} {why}')
        for i in range(a, b, 16):
            bs = [F.rd(self.rom, self.bank, j) for j in range(i, min(b, i + 16))]
            out.append('    db ' + ','.join(fmt_hex(x) for x in bs))

    def stream(self, out, p, hdr, ev, chans):
        ver = self.ver
        wave = chans == {2}
        noise = chans == {3}
        b0, b1, b2, b3 = hdr
        out.append(f'    stream')
        out.append(f'    header ${b0:02X}, {b1}, ${b2:02X}, ${b3:02X}')
        # targets
        steps = {}
        for (a, c, x) in ev:
            steps[(a - p) // 2] = a
        tgt = set()
        for (a, c, x) in ev:
            if c is not None and 0xB0 <= c <= 0xBF and x:
                if x in steps:
                    tgt.add(x)
        mark_lbl = {}
        for (a, c, x) in ev:
            st = (a - p) // 2
            if st in tgt:
                out.append(f'.s{st}')
            out.append('    ' + self.event(c, x, steps, wave, noise))

    def event(self, c, x, steps, wave, noise):
        ver = self.ver
        if c == 0xFF:
            return 'snd_end'
        if c < 0xA0:
            if noise:
                if c == 0x1F:
                    return f'rest {x}'
                if ver == 1:
                    if c >= 0x10:
                        return f'rest_x ${c:02X}, {x}'
                    return f'noise {c}, {x}'
                if c < 0x10:
                    return f'noise {c}, {x}'
                return f'noise_raw ${c:02X}, {x}'
            if (c & 15) >= 12:
                if c == 0x1F:
                    return f'rest {x}'
                return f'rest_x ${c:02X}, {x}'
            if ver == 1 and c >= 0x60:
                return f'note_x ${c:02X}, {x}'
            return f'note {note_name(c)}, {x}'
        if c < 0xB0:
            k = c & 15
            if k == 0:
                return f'volume {x & 15}, ${x >> 4:X}'
            if k == 1:
                if ver == 3 and wave:
                    return f'wave {x}'
                return f'sweep ${x:02X}'
            if k == 2:
                if wave:
                    return f'wave_len {x}' if ver == 1 else f'decay {x}'
                if x < 4:
                    return f'duty {x}'
            if k == 3:
                if x & 0x80:
                    return 'vibrato_off' if x == 0x80 else f'vibrato_off_x ${x:02X}'
                if not (x & 0x0F) or ver != 1:
                    return f'vibrato {(x >> 4) & 7}, {x & 15}'
                return f'vibrato {(x >> 4) & 7}, {x & 15}'
            if k == 5:
                if x == 1:
                    return 'pan_swap'
                return f'pan ${x:02X}'
            if k == 6:
                return f'master ${x:02X}'
            if k == 7 and ver != 1:
                return f'wait {x}'
            if k == 0xE and ver != 1:
                return f'alt_table ${x:02X}'
            if k == 0xF:
                if x < 16:
                    return f'speed {x}'
            return f'cmd_x ${c:02X}, ${x:02X}'
        if c < 0xC0:
            n = c & 15
            if n == 0:
                if x == 0:
                    return 'jump_mark'
                return f'jump .s{x}' if x in steps else f'jump_step {x}'
            if x == 0:
                return f'loop_mark {n}'
            return f'loop {n}, .s{x}' if x in steps else f'loop_step {n}, {x}'
        if c < 0xD0:
            return f'envelope {c & 15}, {x}'
        if c < 0xE0:
            return f'vol_up {c & 15}, {x}'
        if c < 0xF0:
            return f'vol_down {c & 15}, {x}'
        if c == 0xFD:
            return 'mark' if x == 0xFE else f'mark ${x:02X}'
        if c == 0xFE and x == 0xFE:
            return 'snd_nop'
        return f'cmd_x ${c:02X}, ${x:02X}'


class DataGen4:
    """version 4 sound data of one bank"""
    def __init__(self, game, rom, bank, tab, prefix):
        self.g, self.rom, self.bank, self.tab, self.prefix = game, rom, bank, tab, prefix
        self.gmr = game == 'GMR'
        self.calls = game in F.CALLGAMES
        self.ext = self.calls or game == 'MGS'      # echo, more $A9 commands
        self.ss = N.LAYOUT4[game]['size']

    def build(self):
        rom, bank = self.rom, self.bank
        hdrs, tend = F.headers(rom, bank, self.tab)
        self.hdrs, self.tend = hdrs, tend
        ptrs = {}
        for i, (s_, c, p) in enumerate(hdrs):
            ptrs.setdefault(p, []).append(i)
        self.ptrs = ptrs
        order = sorted(ptrs)
        self.an = {}
        for j, p in enumerate(order):
            lim = order[j + 1] if j + 1 < len(order) else 0x8000
            steps, tables, end = F.analyze4(rom, bank, p, lim, self.gmr, calls=self.calls)
            if j + 1 == len(order):
                if (end - p) % 2 and F.rd(rom, bank, end) == 0xFF:
                    end += 1             # second byte of the final $FF
                lim = end
            self.an[p] = (steps, tables, lim)
        return self

    def emit(self, out):
        rom, bank, pre = self.rom, self.bank, self.prefix
        name = {p: f'{pre}Snd{ids[0]:03d}' for p, ids in self.ptrs.items()}
        out.append(f'{pre}SoundTable:')
        first = [f for f, t, b in F.BANKTABLES[self.g] if b == bank][0]
        for i, (s_, c, p) in enumerate(self.hdrs):
            if s_ % self.ss:
                out.append(f'    db ${s_:02X}, ${c:02X}\n    dw {name[p]}  ; {first + i} (slot offset ${s_:02X} is not a slot boundary)')
                continue
            out.append(f'    sound {s_ // self.ss}, {c}, {name[p]}  ; {first + i} (${first + i:02X})')
        a = self.tend
        for p in sorted(self.ptrs):
            if a != p:
                raise SystemExit(f'{self.g}: gap or overlap before {p:04X}')
            ids = self.ptrs[p]
            chans = {self.hdrs[i][1] & 3 for i in ids}
            out.append('')
            out.append(f'{name[p]}:  ; sound ' + ', '.join(f'{first + i}' for i in ids) +
                       ' (channel ' + ', '.join(str(c) for c in sorted(chans)) + ')')
            a = self.stream(out, p, chans)
        self.end = a
        return a

    def stream(self, out, p, chans):
        rom, bank = self.rom, self.bank
        steps, tables, lim = self.an[p]
        wave = chans == {2}
        noise = chans == {3}
        tabpos = {}
        targets = set()
        incall = {t for t in tables if self.calls and steps.get(t - 1, (0,))[0] == 0xAC}
        for t, ents in tables.items():
            for k, w in enumerate(ents):
                tabpos[t + k] = w
                targets.add(w)
        hdr = [F.rd(rom, bank, p + i) for i in range(4)]
        out.append('    stream')
        out.append(f'    header ${hdr[0]:02X}, {hdr[1]}, ${hdr[2]:02X}, ${hdr[3]:02X}')
        nsteps = (lim - p) // 2
        for st in range(2, nsteps):
            a = p + st * 2
            if st in targets:
                out.append(f'.s{st}')
            if st in incall:                 # the word of a call_part, already written
                continue
            if st in tabpos:
                w = tabpos[st]
                ok = w in steps or w in tabpos
                out.append(f'    branch_to .s{w}' if (2 <= w < nsteps) else f'    branch_step {w}')
                continue
            c, x = F.rd(rom, bank, a), F.rd(rom, bank, a + 1)
            if st + 1 in incall:
                w = tabpos[st + 1]
                if F.rdw(rom, bank, a + 2) & 1 or not 2 <= w < nsteps:
                    raise SystemExit(f'{self.g}: odd or bad call at {a:04X}')
                out.append(f'    call_part {x}, .s{w}')
                continue
            t = self.event(c, x, wave, noise)
            if st not in steps:
                t = f'{t:<28}; not reached'
            out.append('    ' + t)
        if (lim - p) % 2:
            b = F.rd(rom, bank, lim - 1)
            out.append('    snd_end' if b == 0xFF else f'    db ${b:02X}')
        # labels of targets must exist
        for w in targets:
            if not (2 <= w < nsteps):
                pass
        return lim

    def event(self, c, x, wave, noise):
        if c == 0xFF:
            return f'snd_end ${x:02X}'
        if c < 0xA0:
            if noise:
                if c == 0x1F:
                    return f'rest {x}'
                if c < 0x10:
                    return f'noise {c}, {x}'
                return f'noise_raw ${c:02X}, {x}'
            if (c & 15) >= 12:
                return f'rest {x}' if c == 0x1F else f'rest_x ${c:02X}, {x}'
            return f'note {note_name(c)}, {x}'
        if c < 0xB0:
            k = c & 15
            if k == 0:
                return f'volume {x & 15}, ${x >> 4:X}'
            if k == 1:
                return f'wave {x}' if wave else f'sweep ${x:02X}'
            if k == 2:
                if wave:
                    return f'decay {x}'
                if x < 4:
                    return f'duty {x}'
            if k == 3:
                if self.gmr:
                    if x & 0x80:
                        return 'vibrato_off' if x == 0x80 else f'vibrato_off_x ${x:02X}'
                    return f'vibrato {(x >> 4) & 7}, {x & 15}'
                if x == 0xFE:
                    return 'vibrato_off4'
                return f'vibrato {x >> 4}, {x & 15}'
            if k == 5:
                return 'pan_swap' if x == 1 else f'pan ${x:02X}'
            if k == 6:
                return f'master ${x:02X}'
            if k == 7:
                return f'wait {x}'
            if k == 8:
                return f'env_table {x}'
            if k == 9:
                if self.ext:
                    if x in (0xF2, 0xF3):
                        return 'branch_game_inc' if x == 0xF2 else 'branch_game_dec'
                    if x >= 0x80 and x not in (0xF0, 0xF1, 0xFE, 0xFF):
                        return f'branch_game_set {x - 0x80}'
                return {0xF0: 'branch_inc', 0xF1: 'branch_dec', 0xFE: 'branch_game', 0xFF: 'branch_jump'}.get(x, f'branch_set {x}')
            if k == 0xD and self.calls:
                return 'part_ret' if x == 0 else f'part_ret ${x:02X}'
            if k == 0xA and self.ext:
                return f'echo {x >> 4}, {x & 15}' if x & 0xF0 else ('echo_off' if x == 0 else f'echo_off_x ${x:02X}')
            if k == 0xE:
                return f'alt_table ${x:02X}'
            if k == 0xF and x < 16:
                return f'speed {x}'
            return f'cmd_x ${c:02X}, ${x:02X}'
        if c < 0xC0:
            n = c & 15
            if n:
                return f'repeat {n}, ${x:02X}'
            if (x & 0xF0) == 0xF0:
                return f'goto_mark ${x:02X}'
            if self.gmr:
                return f'set_count {x >> 4}, {x & 15}'
            return f'cmd_x ${c:02X}, ${x:02X}'
        if c < 0xD0:
            return f'envelope {c & 15}, {x}'
        if c < 0xE0:
            return f'vol_up {c & 15}, {x}'
        if c < 0xF0:
            return f'vol_down {c & 15}, {x}'
        if c == 0xFD:
            return f'mark ${x:02X}'
        if c == 0xFE and x == 0xFE:
            return 'snd_nop'
        return f'cmd_x ${c:02X}, ${x:02X}'


class DataGenDWM(DataGen4):
    """Dragon Warrior Monsters (version 3d) sound data of one bank"""
    def build(self):
        rom, bank = self.rom, self.bank
        hdrs, tend = F.headers(rom, bank, self.tab)
        self.hdrs, self.tend = hdrs, tend
        ptrs = {}
        for i, (s_, c, p) in enumerate(hdrs):
            ptrs.setdefault(p, []).append(i)
        self.ptrs = ptrs
        order = sorted(ptrs)
        self.an = {}
        for j, p in enumerate(order):
            lim = order[j + 1] if j + 1 < len(order) else 0x8000
            steps, longs, end = F.analyze_dwm(rom, bank, p, lim)
            if j + 1 == len(order):
                lim = end
            self.an[p] = (steps, longs, lim)
        return self

    def stream(self, out, p, chans):
        rom, bank = self.rom, self.bank
        steps, longs, lim = self.an[p]
        wave = chans == {2}
        noise = chans == {3}
        nsteps = (lim - p) // 2
        targets = {t for t in longs.values() if 2 <= t < nsteps}
        hdr = [F.rd(rom, bank, p + i) for i in range(4)]
        out.append('    stream')
        out.append(f'    header ${hdr[0]:02X}, {hdr[1]}, ${hdr[2]:02X}, ${hdr[3]:02X}')
        st = 2
        while st < nsteps:
            a = p + st * 2
            if st in targets:
                out.append(f'.s{st}')
            c, x = F.rd(rom, bank, a), F.rd(rom, bank, a + 1)
            if 0xB0 <= c <= 0xBF and x == 0xFC and st + 1 < nsteps:
                w = F.rd(rom, bank, a + 2) | (F.rd(rom, bank, a + 3) << 8)
                n = c & 15
                lbl = f'.s{w}' if 2 <= w < nsteps else None
                if lbl:
                    t = f'jump_long {lbl}' if n == 0 else f'loop_long {n}, {lbl}'
                else:
                    t = f'jump_long_step {w}' if n == 0 else f'loop_long_step {n}, {w}'
                if st not in steps:
                    t = f'{t:<28}; not reached'
                out.append('    ' + t)
                st += 2
                continue
            t = self.event_dwm(c, x, wave, noise)
            if st not in steps:
                t = f'{t:<28}; not reached'
            out.append('    ' + t)
            st += 1
        if (lim - p) % 2:
            b = F.rd(rom, bank, lim - 1)
            out.append(f'    db ${b:02X}')
        return lim

    def event_dwm(self, c, x, wave, noise):
        if c == 0xFF:
            return f'snd_end ${x:02X}'
        if 0xB0 <= c <= 0xBF:
            n = c & 15
            if n == 0:
                return 'jump_mark' if x == 0 else f'jump_mark_x ${x:02X}'
            return f'loop_mark {n}' if x == 0 else f'loop_mark2 {n}, ${x:02X}'
        if c == 0xFD:
            return 'mark' if x == 0xFE else f'mark ${x:02X}'
        if 0xA0 <= c <= 0xAF:
            k = c & 15
            if k == 1:
                return f'wave {x}' if wave else f'sweep ${x:02X}'
            if k == 2:
                if wave:
                    return f'decay {x}'
                if x < 4:
                    return f'duty {x}'
                return f'cmd_x ${c:02X}, ${x:02X}'
            if k == 3:
                if x & 0x80:
                    return 'vibrato_off' if x == 0x80 else f'vibrato_off_x ${x:02X}'
                return f'vibrato {(x >> 4) & 7}, {x & 15}'
            if k == 9:
                return f'cmd_x ${c:02X}, ${x:02X}'
        return self.event(c, x, wave, noise)


class DataGen5:
    """GB Harobots (version 5) sound data of one table: events read by address"""
    def __init__(self, game, rom, bank, tab, prefix):
        self.g, self.rom, self.bank, self.tab, self.prefix = game, rom, bank, tab, prefix

    def build(self):
        rom, bank = self.rom, self.bank
        hdrs, tend = F.headers(rom, bank, self.tab)
        self.hdrs, self.tend = hdrs, tend
        ptrs = {}
        for i, (b0, b1, p) in enumerate(hdrs):
            ptrs.setdefault(p, []).append(i)
        self.ptrs = ptrs
        order = sorted(ptrs)
        self.an = {}
        for j, p in enumerate(order):
            lim = order[j + 1] if j + 1 < len(order) else 0x8000
            starts, subs, end = self.analyze(p, lim)
            if j + 1 == len(order):
                lim = end
            self.an[p] = (starts, subs, lim)
        return self

    def analyze(self, p, lim):
        rom, bank = self.rom, self.bank
        starts, subs = set(), set()
        work = [p + 4]
        end = p + 4
        while work:
            a = work.pop()
            while p + 4 <= a < lim and a not in starts:
                starts.add(a)
                c, x = F.rd(rom, bank, a), F.rd(rom, bank, a + 1)
                if c == 0xA8 and x:
                    t = F.rd(rom, bank, a + 2) | (F.rd(rom, bank, a + 3) << 8)
                    subs.add(t)
                    work.append(t)
                    end = max(end, a + 4)
                    a += 4
                    continue
                end = max(end, a + 2)
                if c in (0xFF, 0xA9, 0xB0):
                    break
                a += 2
        return starts, subs, end

    def emit(self, out):
        rom, bank, pre = self.rom, self.bank, self.prefix
        name = {p: f'{pre}Snd{ids[0]:03d}' for p, ids in self.ptrs.items()}
        first = [f for f, t, b in F.BANKTABLES[self.g] if b == bank and t == self.tab][0]
        out.append(f'{pre}SoundTable:')
        for i, (b0, b1, p) in enumerate(self.hdrs):
            out.append(f'    sound5 ${b0:02X}, ${b1:02X}, {name[p]}  ; {first + i}')
        a = self.tend
        for p in sorted(self.ptrs):
            if a != p:
                raise SystemExit(f'{self.g}: gap or overlap before {p:04X}')
            ids = self.ptrs[p]
            out.append('')
            out.append(f'{name[p]}:  ; sound ' + ', '.join(str(first + i) for i in ids))
            a = self.stream(out, p)
        self.end = a
        return a

    def stream(self, out, p):
        rom, bank = self.rom, self.bank
        starts, subs, lim = self.an[p]
        wave = all((self.hdrs[i][0] | (self.hdrs[i][1] & 3)) & 3 == 2 for i in self.ptrs[p])
        hdr = [F.rd(rom, bank, p + i) for i in range(4)]
        out.append(f'    header ${hdr[0]:02X}, {hdr[1]}, ${hdr[2]:02X}, ${hdr[3]:02X}')
        a = p + 4
        while a < lim:
            if a in subs:
                out.append(f'.a{a:04X}')
            if a in starts and a + 1 < lim:
                c, x = F.rd(rom, bank, a), F.rd(rom, bank, a + 1)
                if c == 0xA8 and x and a + 3 < lim:
                    t = F.rd(rom, bank, a + 2) | (F.rd(rom, bank, a + 3) << 8)
                    out.append(f'    call_sub {x}, .a{t:04X}')
                    a += 4
                    continue
                out.append('    ' + self.event(c, x, wave))
                a += 2
                continue
            # not reached: bytes up to the next reached event or label
            b = a + 1
            while b < lim and b not in starts and b not in subs:
                b += 1
            while a + 1 < b:
                c, x = F.rd(rom, bank, a), F.rd(rom, bank, a + 1)
                out.append(f'    {self.event(c, x, wave):<28}; not reached')
                a += 2
            if a < b:
                out.append(f'    db ${F.rd(rom, bank, a):02X}  ; not reached')
                a = b
        return lim

    def event(self, c, x, wave):
        if c < 0xA0:
            if (c & 15) >= 14:
                return f'rest {x}' if c == 0x1F else f'rest_x ${c:02X}, {x}'
            if (c & 15) >= 12:
                return f'note_x ${c:02X}, {x}'
            return f'note {note_name(c)}, {x}'
        if c == 0xA0:
            return f'volume {x & 15}, ${x >> 4:X}'
        if c == 0xA1:
            return f'sweep ${x:02X}'
        if c == 0xA2:
            return f'wave5 {x}' if wave else (f'duty {x}' if x < 4 else f'cmd_x $A2, ${x:02X}')
        names = {0xA3: 'detune', 0xA4: 'random_pitch', 0xA5: 'pan', 0xA7: 'wait', 0xAB: 'wave_poke', 0xAD: 'fade',
                 0xAE: 'alt_table', 0xAF: 'tempo', 0xC0: 'env_attack', 0xC1: 'env_decay', 0xD0: 'vib_delay',
                 0xD1: 'vib_depth', 0xD2: 'vib_rate', 0xFD: 'mark', 0xFF: 'snd_end'}
        if c in (0xA7, 0xAD, 0xAF, 0xC0, 0xC1, 0xD0, 0xD1, 0xD2, 0xA3):
            return f'{names[c]} {x}'
        if c in names:
            return f'{names[c]} ${x:02X}'
        if c == 0xA9:
            return 'sub_ret' if x == 0 else f'sub_ret ${x:02X}'
        if 0xB0 <= c <= 0xBF:
            return f'goto_mark ${x:02X}' if c == 0xB0 else f'repeat {c & 15}, ${x:02X}'
        return f'cmd_x ${c:02X}, ${x:02X}'


# the game's own tables: (label, bank, first, end, kind, comment)
GAMETABS = {
    'MAR': [('SongList', 0x02, 0x43C8, 0x445C, 'list', 'number -> first sound id, sounds to start; songs and sound effects (code at $4378, $435B)'),
            ('VoiceTable', 0x02, 0x44A1, 0x4501, 'voice', 'voice number -> address, bank (code at $445C calls PlayPCM)')],
    'TOP': [('SongList', 0x05, 0x447C, 0x44F1, 'song3', 'song number - 1 -> first sound id, first id of the silence group, sounds to start - 1 (code at $4393)'),
            ('EffectList', 0x05, 0x44F1, 0x4575, 'pair0', 'sound effect number - 1 -> sound id, sounds to start - 1 (code at $440C)')],
}
GAMETABS['ELI'] = GAMETABS['MAR']


def voices(rom, bank, lo, hi):
    """[(bank, address, last bank, last address)] of the PCM samples: a sample ends at a byte with low nibble 0"""
    out = []
    for a in range(lo, hi, 3):
        p, b = F.rdw(rom, bank, a), F.rd(rom, bank, a + 2)
        s = (b, p)
        while F.rd(rom, b, p) & 15:
            p += 1
            if p == 0x8000:
                b, p = b + 1, 0x4001
        out.append(s + (b, p))
    return out


def game_tables(game, rom, out, ends):
    for name, bank, lo, hi, kind, com in GAMETABS.get(game, []):
        out += ['', f'SECTION "{game} {name}", ROMX[${lo:04X}], BANK[${bank:02X}]', f'{name}:  ; {com}']
        ends.append((bank, lo, hi))
        if kind == 'voice':
            vs = voices(rom, bank, lo, hi)
            for i, v in enumerate(vs):
                out.append(f'    dw Voice{i:02d}\n    db BANK(Voice{i:02d})')
            for i, (b, p, b2, p2) in sorted(enumerate(vs), key=lambda x: x[1]):
                if b2 != b:
                    raise SystemExit(f'{game}: voice {i} crosses a bank')
                n = p2 - p + 1
                out += ['', f'SECTION "{game} voice {i}", ROMX[${p:04X}], BANK[${b:02X}]',
                        f'Voice{i:02d}:  ; {2 * n - 1} levels, high nibble first; the last byte has low nibble 0',
                        f'    INCBIN "../{F.GAMES[game]["rom"]}", ${b * 0x4000 + p - 0x4000:X}, {n}']
                ends.append((b, p, p2 + 1))
            continue
        w = 3 if kind == 'song3' else 2
        first = 0 if kind == 'list' else 1
        for i, a in enumerate(range(lo, hi, w)):
            out.append('    db ' + ', '.join(str(F.rd(rom, bank, a + k)) for k in range(w)) + f'  ; {i + first}')


def data_banks(game):
    if game in F.BANKTABLES:
        seen = []
        for f_, t, b in F.BANKTABLES[game]:
            if (b, t) not in [(x[0], x[1]) for x in seen]:
                seen.append((b, t, None))
        return seen
    return F.GAMES[game]['data_banks']


def main():
    game, outp = sys.argv[1], sys.argv[2]
    cfg = F.GAMES[game]
    rom = F.load(game)
    out = [f'; {cfg["title"]} - TOSE sound driver (version {VERSION[game]}) and sound data',
           f'; generated by tools/gen_tose.py from "{cfg["rom"]}"', '',
           'INCLUDE "tose_sound.inc"', f'INCLUDE "{game}_ram.inc"', '']
    cg = CodeGen(game, rom)
    lo, hi = DRV[game]['code']
    if game in DRVBANK:
        out.append(f'SECTION "{game} sound driver", ROMX[${lo:04X}], BANK[${DRVBANK[game]:02X}]')
    else:
        out.append(f'SECTION "{game} sound driver", ROM0[${lo:04X}]')
    cg.emit(out)
    out.append('')
    for t in DRV[game].get('extra', []):
        out.append(f'SECTION "{game} {t[2]}", ROM0[${t[0]:04X}]')
        out.append(f'{t[2]}:  ; first id, sound table, bank')
        cg.emit_table(out, t)
        out.append('')
    ends = []
    banks = data_banks(game)
    v4 = str(VERSION[game])[0] == '4'
    for bank, tab, _ in banks:
        pre = f'B{bank:02X}_' if len(banks) > 1 else ''
        if [b for b, t, _ in banks].count(bank) > 1 and tab != min(t for b, t, _ in banks if b == bank):
            pre = f'B{bank:02X}{tab:04X}_'          # a second sound table in the same bank (MGS)
        cls = DataGenDWM if game == 'DWM' else DataGen5 if game == 'GBH' else (DataGen4 if v4 else DataGen)
        dg = cls(game, rom, bank, tab, pre).build()
        if VERSION[game] == 1 or game in DRVBANK:
            out.append(f'; sound data follows the tables (same section)')
        else:
            out.append(f'SECTION "{game} sound data {bank:02X} {tab:04X}", ROMX[${tab:04X}], BANK[${bank:02X}]')
        out.append('')
        e = dg.emit(out)
        ends.append((bank, tab, e))
    nd = len(ends)
    game_tables(game, rom, out, ends)
    open(outp, 'w', newline='\n').write('\n'.join(out) + '\n')
    inc = os.path.join(os.path.dirname(outp), f'{game}_ram.inc')
    open(inc, 'w', newline='\n').write(N.game_ram_include(game, VERSION[game], cfg['title']))
    with open(os.path.join(os.path.dirname(outp), f'{game}.ranges'), 'w') as f:
        for k, (b, t, e) in enumerate(ends):
            f.write(f'{b:02X} {t:04X} {e:04X}\n')
            if k < nd:
                print(f'{game}: bank {b:02X} data ${t:04X}-${e - 1:04X}')


if __name__ == '__main__':
    main()
