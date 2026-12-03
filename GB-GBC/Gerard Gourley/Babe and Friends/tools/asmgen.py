"""Shared emitter: turns code/data ranges of a ROM into RGBDS source lines."""
from sm83 import decode

REGS = {
    0xFF01: 'rSB', 0xFF02: 'rSC', 0xFF06: 'rTMA', 0xFF07: 'rTAC', 0xFF0F: 'rIF',
    0xFF10: 'rNR10', 0xFF11: 'rNR11', 0xFF12: 'rNR12', 0xFF13: 'rNR13', 0xFF14: 'rNR14',
    0xFF16: 'rNR21', 0xFF17: 'rNR22', 0xFF18: 'rNR23', 0xFF19: 'rNR24',
    0xFF1A: 'rNR30', 0xFF1B: 'rNR31', 0xFF1C: 'rNR32', 0xFF1D: 'rNR33', 0xFF1E: 'rNR34',
    0xFF20: 'rNR41', 0xFF21: 'rNR42', 0xFF22: 'rNR43', 0xFF23: 'rNR44',
    0xFF24: 'rNR50', 0xFF25: 'rNR51', 0xFF26: 'rNR52', 0xFF30: 'rWAVE',
    0xFF40: 'rLCDC', 0xFF41: 'rSTAT', 0xFF4D: 'rKEY1', 0xFFFF: 'rIE',
}


class Rom:
    def __init__(self, path):
        self.d = open(path, 'rb').read()

    def off(self, bank, a):
        return a if a < 0x4000 else bank * 0x4000 + a - 0x4000

    def rd(self, bank, a):
        return self.d[self.off(bank, a)]

    def bytes(self, bank, a, n):
        o = self.off(bank, a)
        return self.d[o:o + n]


class Gen:
    def __init__(self, rom, labels, ram, comments=None, blocks=None, ext=None, xbank=None):
        self.xbank = xbank or {}      # {addr: bank}: ROMX bank assumed for $4000+ references from ROM0 code
        self.rom = rom
        self.labels = labels          # {(bank, addr): name}  bank 0 for ROM0
        self.ram = ram                # {addr: name}
        self.comments = comments or {}  # {(bank, addr): text}
        self.blocks = blocks or {}    # {(bank, addr): [lines]} block comments before an address
        self.ext = ext or {}          # {addr: name} known outside symbols (ROM0 code)
        self.locals = {}              # {(bank, addr): (scope, '.jXXXX')}

    # ---------- symbol lookup ----------
    def rom_sym(self, bank, a):
        if a >= 0x4000 and bank == 0 and a in self.xbank: bank = self.xbank[a]
        for b in ((0,) if a < 0x4000 else (bank,)):
            if (b, a) in self.labels: return self.labels[(b, a)]
        return None

    def sym(self, bank, a, kind, scope=None):
        if kind == 'mh':
            return REGS.get(a, '$%04X' % a)
        if kind == 'j':
            s = self.rom_sym(bank, a)
            if s: return s
            k = (0 if a < 0x4000 else bank, a)
            if k in self.locals:
                sc, nm = self.locals[k]
                return nm if sc == scope else sc + nm
            if a in self.ext: return self.ext[a]
            return '$%04X' % a
        # memory / immediate
        if a in REGS: return REGS[a]
        if a >= 0xA000:
            if a in self.ram: return self.ram[a]
            if a - 1 in self.ram: return self.ram[a - 1] + '+1'
            return '$%04X' % a
        s = self.rom_sym(bank, a)
        if s: return s
        s = self.rom_sym(bank, a - 1)
        if s and kind == 'm16': return s + '+1'
        if a in self.ext: return self.ext[a]
        return '$%04X' % a

    # ---------- code ----------
    def scan_code(self, bank, start, end):
        """Collect branch targets inside [start, end) and assign local labels."""
        pc = start
        targets = set()
        while pc < end:
            n, kind, fmt, val, br = decode(lambda x: self.rom.rd(bank, x), pc)
            if br and start <= val < end: targets.add(val)
            pc += n
        scope = None
        pc = start
        while pc < end:
            nm = self.rom_sym(bank, pc)
            if nm: scope = nm
            if pc in targets and not nm:
                self.locals[(0 if pc < 0x4000 else bank, pc)] = (scope, '.j%04X' % pc)
            n = decode(lambda x: self.rom.rd(bank, x), pc)[0]
            pc += n

    def emit_label(self, out, bank, a):
        k = (0 if a < 0x4000 else bank, a)
        if k in self.blocks:
            out.append('')
            for l in self.blocks[k]:
                out.append(('; ' + l) if l else ';')
        nm = self.rom_sym(bank, a)
        if nm:
            if k not in self.blocks: out.append('')
            out.append('%s:: ; $%04X' % (nm, a) if not nm.startswith('.') else nm)
            return nm
        if k in self.locals:
            out.append(self.locals[k][1])
        return None

    def code(self, bank, start, end):
        out = []
        scope = None
        pc = start
        while pc < end:
            nm = self.emit_label(out, bank, pc)
            if nm: scope = nm
            n, kind, fmt, val, br = decode(lambda x: self.rom.rd(bank, x), pc)
            if kind is None:
                ins = fmt
            elif kind == 'n8':
                ins = fmt.format('$%02X' % val)
            else:
                ins = fmt.format(self.sym(bank, val, kind, scope))
            c = self.comments.get((0 if pc < 0x4000 else bank, pc))
            line = '    %-28s; %04X' % (ins, pc)
            if c: line += '  ' + c
            out.append(line)
            pc += n
        assert pc == end, (hex(pc), hex(end))
        return out

    # ---------- data helpers ----------
    def db_lines(self, bank, a, n, per=16, cmt=None):
        out = []
        for i in range(0, n, per):
            bs = self.rom.bytes(bank, a + i, min(per, n - i))
            out.append('    db ' + ', '.join('$%02X' % b for b in bs) + (('  ; ' + cmt) if cmt and i == 0 else ''))
        return out

    def dw_lines(self, bank, a, count, per=8, fmt=None):
        out = []
        for i in range(0, count, per):
            ws = []
            for j in range(i, min(count, i + per)):
                v = self.rom.rd(bank, a + 2 * j) | self.rom.rd(bank, a + 2 * j + 1) << 8
                ws.append(fmt(v) if fmt else '$%04X' % v)
            out.append('    dw ' + ', '.join(ws))
        return out
