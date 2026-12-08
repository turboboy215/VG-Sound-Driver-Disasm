"""Minimal SM83 interpreter for running sound-driver routines out of a ROM.
No timing, no interrupts. Writes to $FF10-$FF3F are logged."""

class Halt(Exception):
    pass


class CPU:
    def __init__(self, rom, mbc='mbc1'):
        self.rom = rom
        self.bank = 1
        self.wram = bytearray(0x2000)
        self.hram = bytearray(0x80)
        self.io = bytearray(0x80)
        self.sram = bytearray(0x2000)
        self.a = self.b = self.c = self.d = self.e = self.h = self.l = 0
        self.fz = self.fn = self.fh = self.fc = 0
        self.sp = 0xDFF0
        self.pc = 0
        self.log = []          # (addr, value) sound register writes
        self.mbc = mbc
        self.steps = 0
        self.wbank = 1

    # ---------------- memory ----------------
    def rd(self, a):
        a &= 0xFFFF
        if a < 0x4000:
            return self.rom[a]
        if a < 0x8000:
            o = self.bank * 0x4000 + a - 0x4000
            return self.rom[o] if o < len(self.rom) else 0xFF
        if a < 0xA000:
            return 0
        if a < 0xC000:
            return self.sram[a - 0xA000]
        if a < 0xE000:
            return self.wram[a - 0xC000]
        if a < 0xFE00:
            return self.wram[a - 0xE000]
        if a < 0xFF00:
            return 0
        if a < 0xFF80:
            return self.io[a - 0xFF00]
        if a == 0xFFFF:
            return 0
        return self.hram[a - 0xFF80]

    def wr(self, a, v):
        a &= 0xFFFF; v &= 0xFF
        if a < 0x8000:
            if 0x2000 <= a < 0x4000:
                if self.mbc == 'mbc5':
                    if a < 0x3000:
                        self.bank = (self.bank & 0x100) | v
                else:
                    self.bank = (v & 0x1F) or 1
            return
        if a < 0xA000:
            return
        if a < 0xC000:
            self.sram[a - 0xA000] = v; return
        if a < 0xE000:
            self.wram[a - 0xC000] = v; return
        if a < 0xFE00:
            self.wram[a - 0xE000] = v; return
        if a < 0xFF00:
            return
        if a < 0xFF80:
            if 0xFF10 <= a <= 0xFF3F:
                self.log.append((a, v))
            self.io[a - 0xFF00] = v; return
        if a == 0xFFFF:
            return
        self.hram[a - 0xFF80] = v

    # ---------------- registers ----------------
    def getf(self):
        return self.fz << 7 | self.fn << 6 | self.fh << 5 | self.fc << 4

    def setf(self, v):
        self.fz, self.fn, self.fh, self.fc = v >> 7 & 1, v >> 6 & 1, v >> 5 & 1, v >> 4 & 1

    def r8(self, i):
        if i == 6:
            return self.rd(self.h << 8 | self.l)
        return (self.b, self.c, self.d, self.e, self.h, self.l, None, self.a)[i]

    def w8(self, i, v):
        v &= 0xFF
        if i == 0: self.b = v
        elif i == 1: self.c = v
        elif i == 2: self.d = v
        elif i == 3: self.e = v
        elif i == 4: self.h = v
        elif i == 5: self.l = v
        elif i == 6: self.wr(self.h << 8 | self.l, v)
        else: self.a = v

    def r16(self, i):
        if i == 0: return self.b << 8 | self.c
        if i == 1: return self.d << 8 | self.e
        if i == 2: return self.h << 8 | self.l
        return self.sp

    def w16(self, i, v):
        v &= 0xFFFF
        if i == 0: self.b, self.c = v >> 8, v & 0xFF
        elif i == 1: self.d, self.e = v >> 8, v & 0xFF
        elif i == 2: self.h, self.l = v >> 8, v & 0xFF
        else: self.sp = v

    def fetch(self):
        v = self.rd(self.pc); self.pc = (self.pc + 1) & 0xFFFF; return v

    def fetch16(self):
        lo = self.fetch(); return lo | self.fetch() << 8

    def push(self, v):
        self.sp = (self.sp - 1) & 0xFFFF; self.wr(self.sp, v >> 8)
        self.sp = (self.sp - 1) & 0xFFFF; self.wr(self.sp, v & 0xFF)

    def pop(self):
        lo = self.rd(self.sp); self.sp = (self.sp + 1) & 0xFFFF
        hi = self.rd(self.sp); self.sp = (self.sp + 1) & 0xFFFF
        return lo | hi << 8

    def cond(self, y):
        return (not self.fz, self.fz, not self.fc, self.fc)[y]

    def alu(self, op, v):
        a = self.a
        if op == 0 or op == 1:
            c = self.fc if op == 1 else 0
            r = a + v + c
            self.fh = int((a & 0xF) + (v & 0xF) + c > 0xF); self.fc = int(r > 0xFF); self.fn = 0
            self.a = r & 0xFF; self.fz = int(self.a == 0)
        elif op == 2 or op == 3 or op == 7:
            c = self.fc if op == 3 else 0
            r = a - v - c
            self.fh = int((a & 0xF) - (v & 0xF) - c < 0); self.fc = int(r < 0); self.fn = 1
            self.fz = int(r & 0xFF == 0)
            if op != 7:
                self.a = r & 0xFF
        elif op == 4:
            self.a &= v; self.fz = int(self.a == 0); self.fn = 0; self.fh = 1; self.fc = 0
        elif op == 5:
            self.a ^= v; self.fz = int(self.a == 0); self.fn = self.fh = self.fc = 0
        elif op == 6:
            self.a |= v; self.fz = int(self.a == 0); self.fn = self.fh = self.fc = 0

    def call(self, addr, sentinel=0xFFF0, maxsteps=2_000_000):
        """Call a routine; returns when it RETs to the sentinel."""
        self.push(sentinel)
        self.pc = addr
        n = 0
        while self.pc != sentinel:
            self.step(); n += 1
            if n > maxsteps:
                raise Halt('too many steps at %04X' % self.pc)
        self.steps += n

    def step(self):
        op = self.fetch()
        x, y, z = op >> 6, op >> 3 & 7, op & 7
        if x == 1:
            if op == 0x76:
                raise Halt('halt')
            self.w8(y, self.r8(z)); return
        if x == 2:
            self.alu(y, self.r8(z)); return
        if op == 0xCB:
            o = self.fetch(); x2, y2, z2 = o >> 6, o >> 3 & 7, o & 7
            v = self.r8(z2)
            if x2 == 0:
                if y2 == 0: c = v >> 7; r = (v << 1 | c) & 0xFF
                elif y2 == 1: c = v & 1; r = v >> 1 | c << 7
                elif y2 == 2: c = v >> 7; r = (v << 1 | self.fc) & 0xFF
                elif y2 == 3: c = v & 1; r = v >> 1 | self.fc << 7
                elif y2 == 4: c = v >> 7; r = (v << 1) & 0xFF
                elif y2 == 5: c = v & 1; r = v >> 1 | (v & 0x80)
                elif y2 == 6: c = 0; r = (v >> 4 | v << 4) & 0xFF
                else: c = v & 1; r = v >> 1
                self.w8(z2, r); self.fz = int(r == 0); self.fn = self.fh = 0; self.fc = c
            elif x2 == 1:
                self.fz = int(not (v >> y2 & 1)); self.fn = 0; self.fh = 1
            elif x2 == 2:
                self.w8(z2, v & ~(1 << y2))
            else:
                self.w8(z2, v | 1 << y2)
            return
        if x == 0:
            if z == 0:
                if op == 0x00: return
                if op == 0x08:
                    a = self.fetch16(); self.wr(a, self.sp & 0xFF); self.wr(a + 1, self.sp >> 8); return
                if op == 0x10: self.fetch(); return
                d = self.fetch(); d = d - 256 if d > 127 else d
                if op == 0x18 or self.cond(y - 4):
                    self.pc = (self.pc + d) & 0xFFFF
                return
            if z == 1:
                if y & 1:
                    hl = self.r16(2); v = self.r16(y >> 1); r = hl + v
                    self.fn = 0; self.fh = int((hl & 0xFFF) + (v & 0xFFF) > 0xFFF); self.fc = int(r > 0xFFFF)
                    self.w16(2, r)
                else:
                    self.w16(y >> 1, self.fetch16())
                return
            if z == 2:
                p = y >> 1
                if p == 0: addr = self.r16(0)
                elif p == 1: addr = self.r16(1)
                else: addr = self.r16(2)
                if y & 1:
                    self.a = self.rd(addr)
                else:
                    self.wr(addr, self.a)
                if p == 2: self.w16(2, addr + 1)
                elif p == 3: self.w16(2, addr - 1)
                return
            if z == 3:
                v = self.r16(y >> 1)
                self.w16(y >> 1, v - 1 if y & 1 else v + 1); return
            if z == 4 or z == 5:
                v = self.r8(y); r = (v + 1 if z == 4 else v - 1) & 0xFF
                self.w8(y, r); self.fz = int(r == 0)
                if z == 4: self.fn = 0; self.fh = int(v & 0xF == 0xF)
                else: self.fn = 1; self.fh = int(v & 0xF == 0)
                return
            if z == 6:
                self.w8(y, self.fetch()); return
            if z == 7:
                a = self.a
                if y == 0: c = a >> 7; self.a = (a << 1 | c) & 0xFF; self.fz = 0; self.fn = self.fh = 0; self.fc = c
                elif y == 1: c = a & 1; self.a = a >> 1 | c << 7; self.fz = 0; self.fn = self.fh = 0; self.fc = c
                elif y == 2: c = a >> 7; self.a = (a << 1 | self.fc) & 0xFF; self.fz = 0; self.fn = self.fh = 0; self.fc = c
                elif y == 3: c = a & 1; self.a = a >> 1 | self.fc << 7; self.fz = 0; self.fn = self.fh = 0; self.fc = c
                elif y == 4:  # daa
                    a = self.a
                    if not self.fn:
                        if self.fc or a > 0x99: a += 0x60; self.fc = 1
                        if self.fh or (a & 0xF) > 9: a += 6
                    else:
                        if self.fc: a -= 0x60
                        if self.fh: a -= 6
                    self.a = a & 0xFF; self.fz = int(self.a == 0); self.fh = 0
                elif y == 5: self.a ^= 0xFF; self.fn = self.fh = 1
                elif y == 6: self.fn = self.fh = 0; self.fc = 1
                else: self.fn = self.fh = 0; self.fc ^= 1
                return
        # x == 3
        if z == 0:
            if y < 4:
                if self.cond(y): self.pc = self.pop()
                return
            if y == 4: self.wr(0xFF00 + self.fetch(), self.a); return
            if y == 6: self.a = self.rd(0xFF00 + self.fetch()); return
            d = self.fetch(); d = d - 256 if d > 127 else d
            sp = self.sp; r = (sp + d) & 0xFFFF
            self.fz = self.fn = 0; self.fh = int((sp & 0xF) + (d & 0xF) > 0xF); self.fc = int((sp & 0xFF) + (d & 0xFF) > 0xFF)
            if y == 5: self.sp = r
            else: self.w16(2, r)
            return
        if z == 1:
            if y & 1 == 0:
                v = self.pop()
                if y >> 1 == 3: self.a = v >> 8; self.setf(v & 0xF0)
                else: self.w16(y >> 1, v)
                return
            if y == 1: self.pc = self.pop(); return
            if y == 3: self.pc = self.pop(); return
            if y == 5: self.pc = self.r16(2); return
            self.sp = self.r16(2); return
        if z == 2:
            if y < 4:
                a = self.fetch16()
                if self.cond(y): self.pc = a
                return
            if y == 4: self.wr(0xFF00 + self.c, self.a); return
            if y == 6: self.a = self.rd(0xFF00 + self.c); return
            if y == 5: self.wr(self.fetch16(), self.a); return
            self.a = self.rd(self.fetch16()); return
        if z == 3:
            if op == 0xC3: self.pc = self.fetch16(); return
            if op in (0xF3, 0xFB): return
            raise Halt('bad op %02X' % op)
        if z == 4:
            a = self.fetch16()
            if y < 4 and self.cond(y):
                self.push(self.pc); self.pc = a
            return
        if z == 5:
            if y & 1 == 0:
                p = y >> 1
                self.push(self.a << 8 | self.getf() if p == 3 else self.r16(p)); return
            if op == 0xCD:
                a = self.fetch16(); self.push(self.pc); self.pc = a; return
            raise Halt('bad op %02X' % op)
        if z == 6:
            self.alu(y, self.fetch()); return
        self.push(self.pc); self.pc = y * 8
