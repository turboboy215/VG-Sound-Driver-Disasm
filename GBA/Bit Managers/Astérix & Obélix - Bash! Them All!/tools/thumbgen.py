"""Recursive-descent Thumb disassembler that emits GNU as source which
reassembles byte-identically.  Generic part; game-specific names/comments
are passed in a config module."""
import struct, capstone, re

class Gen:
    def __init__(self, rom, base, start, end, entries, jtables, names=None,
                 comments=None, symbols=None, fcomments=None):
        self.rom = rom            # bytes
        self.base = base          # address of rom[0]
        self.start, self.end = start, end
        self.entries = list(entries)
        self.jtables = dict(jtables)   # table addr -> count
        self.names = dict(names or {})
        self.comments = dict(comments or {})
        self.fcomments = dict(fcomments or {})   # block comment before addr
        self.symbols = dict(symbols or {})       # value -> symbol (for literals / bl ext)
        self.md = capstone.Cs(capstone.CS_ARCH_ARM, capstone.CS_MODE_THUMB)
        self.code = {}            # addr -> insn
        self.lits = set()         # literal word addrs
        self.labels = set()
        self.ext = {}             # external symbol name -> addr

    def u32(self, a): return struct.unpack_from('<I', self.rom, a - self.base)[0]
    def u16(self, a): return struct.unpack_from('<H', self.rom, a - self.base)[0]

    def dis1(self, a):
        o = a - self.base
        l = list(self.md.disasm(self.rom[o:o+4], a, 1))
        return l[0] if l else None

    def walk(self):
        todo = list(self.entries)
        for t, n in self.jtables.items():
            for i in range(n):
                v = self.u32(t + 4*i)
                todo.append(v & ~1)
                self.labels.add(v & ~1)
            for i in range(n): self.lits.add(t + 4*i)
            self.labels.add(t)
        for e in self.entries: self.labels.add(e)
        while todo:
            a = todo.pop()
            while self.start <= a < self.end and a not in self.code:
                i = self.dis1(a)
                if i is None: raise Exception('bad insn %08X' % a)
                self.code[a] = i
                m, ops = i.mnemonic, i.op_str
                nxt = a + i.size
                if m.startswith('ldr') and '[pc' in ops:
                    imm = int(ops.split('#')[1].rstrip(']'), 16) if '#' in ops else 0
                    la = ((a + 4) & ~3) + imm
                    self.lits.add(la); self.labels.add(la)
                if m == 'bl':
                    t = int(ops.lstrip('#'), 16)
                    if self.start <= t < self.end:
                        todo.append(t); self.labels.add(t)
                    nxt = a + 4
                elif m == 'b' or (m.startswith('b') and m[1:] in
                        ('eq','ne','cs','hs','cc','lo','mi','pl','vs','vc','hi','ls','ge','lt','gt','le')):
                    t = int(ops.lstrip('#'), 16)
                    todo.append(t); self.labels.add(t)
                    if m == 'b': break
                elif m == 'bx' or (m == 'mov' and ops.startswith('pc')):
                    break
                elif m == 'pop' and 'pc' in ops:
                    break
                elif m == 'svc' and False:
                    break
                a = nxt
        return self

    def lab(self, a):
        if a in self.names: return self.names[a]
        return 'L_%07X' % (a & 0xFFFFFFF)

    def sym(self, v):
        if v in self.symbols: return self.symbols[v]
        if (v & ~1) in self.names and self.start <= (v & ~1) < self.end:
            n = self.names[v & ~1]
            return n + ('+1' if v & 1 else '')
        if self.start <= v < self.end and v in self.labels:
            return self.lab(v)
        return None

    def fmt_insn(self, i):
        m, ops = i.mnemonic, i.op_str
        a = i.address
        if m.startswith('ldr') and '[pc' in ops:
            imm = int(ops.split('#')[1].rstrip(']'), 16) if '#' in ops else 0
            la = ((a + 4) & ~3) + imm
            reg = ops.split(',')[0]
            v = self.u32(la)
            return '%s %s, %s' % (m, reg, self.lab(la)), v
        if m == 'bl' or m == 'b' or (m.startswith('b') and len(m) == 3 and m != 'bic' and m != 'bkp'):
            if ops.startswith('#'):
                t = int(ops.lstrip('#'), 16)
                if self.start <= t < self.end:
                    return '%s %s' % (m, self.lab(t)), None
                s = self.symbols.get(t)
                if s is None:
                    s = 'ext_%07X' % (t & 0xFFFFFFF)
                self.ext[s] = t
                return '%s %s' % (m, s), None
        ops = ops.replace('#0x', '#0x')
        return ('%s %s' % (m, ops)).strip(), None

    def emit(self, out):
        a = self.start
        lines = out
        while a < self.end:
            if a in self.fcomments:
                lines.append('')
                for l in self.fcomments[a].rstrip('\n').split('\n'):
                    lines.append('@ ' + l if l else '@')
            if a in self.labels:
                n = self.lab(a)
                if a in self.names and a in self.code and a in self.entries:
                    lines.append('\t.thumb_func')
                    lines.append('\t.global %s' % n)
                lines.append('%s:' % n)
            if a in self.code:
                i = self.code[a]
                txt, lv = self.fmt_insn(i)
                c = self.comments.get(a, '')
                if lv is not None and not c:
                    pass
                lines.append('\t%-34s @ %08X%s' % (txt, a, ('  ' + c) if c else ''))
                a += i.size
            elif a in self.lits:
                v = self.u32(a)
                s = self.sym(v)
                c = self.comments.get(a, '')
                if s:
                    lines.append('\t.word %-28s @ %08X%s' % (s, a, ('  ' + c) if c else ''))
                else:
                    lines.append('\t.word 0x%08X%s @ %08X%s' % (v, ' ' * 17, a, ('  ' + c) if c else ''))
                a += 4
            else:
                c = self.comments.get(a, '')
                lines.append('\t.hword 0x%04X%s @ %08X%s' % (self.u16(a), ' ' * 21, a,
                             ('  ' + c) if c else '  (padding)'))
                a += 2
        return lines
