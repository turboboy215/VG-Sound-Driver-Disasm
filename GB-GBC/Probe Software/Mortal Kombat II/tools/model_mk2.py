"""Behavioural model of the Probe driver, Mortal Kombat II version (doc §3, §5)."""
from model_jb import Driver as _JB

SONG_TABLE, LFO_STEP, LFO_TIME, DRUM_MAP, INSTR = 0x5E1D, 0x4B59, 0x4BB9, 0x4BE9, 0x4C04
GATE_TABLE, WAVE_TABLE, PERIODS = 0x40CD, 0x474D, 0x4937
SLOT0, SLOT_SIZE = 0xDF37, 0x19
# tone channel blocks: vel, state, prio, owner, prog, level, last, lfo, lfoTime, gateLo, gateHi, pitchLo, pitchHi
CH = [dict(b=0xDF0C, r1=0xFF11, r2=0xFF12, r3=0xFF13, r4=0xFF14),
      dict(b=0xDF19, r1=0xFF16, r2=0xFF17, r3=0xFF18, r4=0xFF19),
      dict(b=0xDF27, r2=0xFF1C, r3=0xFF1D, r4=0xFF1E)]
VEL, ST, PRIO, OWN, PROG, LVL, LAST, LFO, LT, GLO, GHI, PLO, PHI = range(13)


class Driver(_JB):
    def __init__(self, rom, bank, game='MK2'):
        self.rom = rom
        self.base = bank * 0x4000 - 0x4000
        self.ram = bytearray(0x10000)
        self.log = []
        self.it = -1

    def lfo_time(self, idx):
        return self.rb((LFO_TIME + idx) & 0xFFFF)

    def period(self, pitch, bend):   # $49DF: hl = pitch + bend + $DC00
        v = (pitch + bend + 0xDC00) & 0xFFFF
        idx, frac = v >> 8, v & 0xFF
        t = (PERIODS + idx * 2) & 0xFFFF
        lo = self.rw(t)
        diff = (self.rw(t + 2) - lo) & 0xFFFF
        return (lo + (self.mul(frac, diff) >> 8)) & 0xFFFF

    def instr(self, prog):
        return (INSTR + prog * 10) & 0xFFFF

    def init(self):
        for a in range(0xDEF0, 0xDEF0 + 0x10F):
            self.ram[a] = 0
        R = self.reg
        R(0xFF26, 0x80); R(0xFF10, 0); R(0xFF1A, 0); R(0xFF1B, 0); R(0xFF24, 0xFF); R(0xFF25, 0xFF)
        self.w(0xDF26, 0xFF); self.w(0xDEF1, 0xFF); self.w(0xDEF0, 0xBF)
        t = self.tempo(0x78); self.w(0xDF04, t); self.w(0xDF05, t >> 8)
        t = self.tempo(0xFF); self.w(0xDF08, t); self.w(0xDF09, t >> 8)
        for i in range(8):
            self.w(SLOT0 + i * SLOT_SIZE + 3, i)
        self.w(0xDEF2, 1)

    def start(self, n):
        hdr = self.rw((SONG_TABLE + ((n * 2) & 0xFF)) & 0xFFFF)
        cnt = self.rb(hdr)
        for i in range(cnt or 256):
            self.start_track((hdr + self.rw(hdr + 1 + 2 * i)) & 0xFFFF)

    def start_track(self, p):
        for i in range(8):
            s = SLOT0 + i * SLOT_SIZE
            if not self.ram[s] & 0x80:
                break
        else:
            return
        dl, p = self.vlq(p)
        nd = (-(dl or 1)) & 0xFFFF
        self.w(s + 5, nd); self.w(s + 6, nd >> 8)
        self.w(s + 7, p); self.w(s + 8, p >> 8)
        self.w(s + 11, s + 13); self.w(s + 12, (s + 13) >> 8)
        self.w(s, self.ram[0xDEF3] | 0x81)

    def stop_music(self):
        for i in range(8):
            s = SLOT0 + i * SLOT_SIZE
            if self.ram[s] & 0x80 and self.ram[s] & 0x10:
                self.ram[s] = 0
                self.release(s)

    def pause(self):
        self.ram[0xDEF2] ^= 1
        if self.ram[0xDEF2]:
            return
        for i in range(8):
            s = SLOT0 + i * SLOT_SIZE
            if self.ram[s] & 0x80:
                if not self.ram[s] & 0x10:
                    self.ram[s] = 0
                self.release(s)

    def release(self, s):   # $43BF
        c = self.ram[s + 3]
        if self.ram[0xDF0F] == c:
            self.w(0xDF0D, 0); self.reg(0xFF12, 0); self.reg(0xFF14, 0x80)
        if self.ram[0xDF1C] == c:
            self.w(0xDF1A, 0); self.reg(0xFF17, 0); self.reg(0xFF19, 0x80)
        if self.ram[0xDF2A] == c:
            self.w(0xDF28, 0); self.reg(0xFF1C, 0)
        if self.ram[0xDF36] == c:
            self.w(0xDF34, 0); self.reg(0xFF21, 0); self.reg(0xFF23, 0x80)

    def update(self):
        self.it += 1
        for acc, tmp in ((0xDF06, 0xDF04), (0xDF0A, 0xDF08)):
            v = (self.rw(tmp) + self.rw(acc)) & 0xFFFF
            self.w(acc, v); self.w(acc + 1, v >> 8)
        if self.ram[0xDEF2]:
            for i in range(8):
                s = SLOT0 + i * SLOT_SIZE
                if self.ram[s] & 0x80:
                    self.track_tick(s)
        for ch in range(3):
            if self.ram[CH[ch]['b'] + ST] & 7:
                self.tone_update(ch)
        if self.ram[0xDF34]:
            a = (self.ram[0xDF34] - 1) & 0xFF
            if a == 0:
                self.reg(0xFF21, 0); self.reg(0xFF23, 0x80)
            self.ram[0xDF34] = a
        self.w(0xDF07, 0); self.w(0xDF0B, 0)

    def track_tick(self, s):
        self.fl = self.ram[s]
        ticks = self.ram[0xDF0B] if self.fl & 2 else self.ram[0xDF07]
        if not ticks:
            return
        b = (ticks * 4) & 0xFF
        self.prog, self.prio, self.id = self.ram[s + 1], self.ram[s + 2], self.ram[s + 3]
        de = self.rw(s + 5)
        while True:
            de = (de + 1) & 0xFFFF
            if de == 0:
                de, b = self.events(s, b)
            b = (b - 1) & 0xFF
            if b == 0:
                break
        self.w(s + 5, de); self.w(s + 6, de >> 8)
        self.w(s + 2, self.prio); self.w(s + 1, self.prog); self.w(s, self.fl)

    def events(self, s, b):
        p = self.rw(s + 7)
        while True:
            a = self.rb(p); p += 1
            if a < 0x80:
                self.note = a
                e = 0xFE
                if self.fl & 1:
                    e = self.rb(p); p += 1
                vol = self.ram[0xDEF0] if self.fl & 0x10 else self.ram[0xDEF1]
                self.vel = self.mul(vol, ((e + 1) & 0xFF) + 1) >> 8
                self.glo, self.ghi = self.ram[s + 9], self.ram[s + 10]
                if self.fl & 8:
                    self.prog = self.rb((DRUM_MAP + ((a - 0x40) & 0xFF)) & 0xFFFF)
                    self.note = self.rb(self.instr(self.prog) + 1)
                ins = self.instr(self.prog)
                if self.rb(ins) & 0x0F == 0:
                    self.tone_alloc(ins)
                else:
                    self.noise_on(ins)
            elif 0x90 <= a < 0xA0:
                i = a & 0x0F
                if i != 0x0F:
                    g = self.rw(GATE_TABLE + 2 * i)
                else:
                    v, p = self.vlq(p)
                    g = (-(v >> 2)) & 0xFFFF
                self.w(s + 9, g); self.w(s + 10, g >> 8)
                continue
            elif a == 0xF1:
                m = self.rb(p); p += 1
                if m == 0: self.fl |= 8
                elif m == 1: self.fl &= ~8
                elif m == 2: self.fl |= 4
                elif m == 3: self.fl &= ~4
            elif a in (0xF2, 0xF8):
                self.prio = self.rb(p); p += 1
            elif a == 0xF5:
                p += 1; self.fl |= 1
            elif a == 0xF6:
                p += 1; self.fl &= ~1
            elif a == 0xF9:
                p += 1; self.fl |= 2
            elif a in (0xF7, 0xFC):
                v, p = self.vlq(p)
                t = self.tempo(v & 0xFF)
                ad = 0xDF08 if a == 0xF7 else 0xDF04
                self.w(ad, t); self.w(ad + 1, t >> 8)
            elif a == 0xFA:
                sp = self.rw(s + 11)
                self.w(sp, self.rb(p)); p += 1
                self.w(sp + 1, p); self.w(sp + 2, p >> 8)
                sp += 3
                self.w(s + 11, sp); self.w(s + 12, sp >> 8)
            elif a == 0xFB:
                sp = self.rw(s + 11)
                cnt = self.ram[sp - 3]
                tgt = self.rw(sp - 2)
                if cnt == 0:
                    p = tgt
                elif cnt == 1:
                    sp -= 3
                    self.w(s + 11, sp); self.w(s + 12, sp >> 8)
                    p += 1
                else:
                    self.ram[sp - 3] = cnt - 1
                    p = tgt
            elif a == 0xFD:
                v = self.rw(p); p += 2
                ad = 0xDEF4 + self.id * 2
                self.w(ad, v); self.w(ad + 1, v >> 8)
            elif a == 0xFE:
                self.prog = self.rb(p); p += 1
            elif a == 0xFF:
                self.fl = 0
                return 0, 1
            dl, p = self.vlq(p)
            if dl:
                self.w(s + 7, p); self.w(s + 8, p >> 8)
                return (-dl) & 0xFFFF, b

    def noise_on(self, ins):   # $4325
        r = self.ram
        if r[0xDF34] and self.prio < r[0xDF35]:
            return
        self.w(0xDF35, self.prio); self.w(0xDF36, self.id)
        h = self.mul(self.rb(ins + 2), self.vel + 1) >> 8
        a = (h & 0xF0) | self.rb(ins + 3)
        self.reg(0xFF21, a)
        self.w(0xDF34, 0x40 if a & 8 else (a & 7) * 8)
        self.reg(0xFF22, self.rb(ins + 4)); self.reg(0xFF23, 0x80)

    def tone_alloc(self, ins):  # $4A12
        r = self.ram
        if self.fl & 4:
            for ch in range(3):
                if r[CH[ch]['b'] + OWN] == self.id:
                    return self.tone_on(ch, ins)
        B = [c['b'] for c in CH]
        if r[B[0] + ST] & 7 == 0:
            return self.tone_on(0, ins)
        if r[B[0] + ST] & 4:
            h, d, bc, l, e = 0xFF, 0, 0, r[B[0] + LVL], 1
        else:
            l, e, h, d, bc = 0xFF, 0, r[B[0] + PRIO], 1, (r[B[0] + GLO], r[B[0] + GHI])
        for ch in (1, 2):
            X = B[ch]
            if r[X + ST] & 7 == 0:
                return self.tone_on(ch, ins)
            if r[X + ST] & 4:
                if r[X + LVL] < l:
                    l, e = r[X + LVL], ch + 1
                continue
            pr = r[X + PRIO]
            if pr < h:
                bc = (r[X + GLO], r[X + GHI]); h, d = pr, ch + 1
            elif pr == h:
                if r[X + GHI] < bc[1] or r[X + GLO] < bc[0]:
                    continue
                bc = (r[X + GLO], r[X + GHI]); h, d = pr, ch + 1
        if e:
            return self.tone_on(e - 1, ins)
        if self.prio < h:
            return
        return self.tone_on(d - 1, ins)

    def tone_on(self, ch, ins):
        X = CH[ch]['b']; r = self.ram
        if ch == 2:
            self.reg(0xFF1A, 0)
        self.w(X + LVL, 0); self.w(X + PLO, 0); self.w(X + LAST, 0xFF)
        self.w(X + OWN, self.id); self.w(X + PRIO, self.prio); self.w(X + VEL, self.vel)
        self.w(X + GLO, self.glo); self.w(X + GHI, self.ghi); self.w(X + PROG, self.prog)
        if ch < 2:
            self.reg(CH[ch]['r1'], self.rb(ins) & 0xC0)
        else:
            wv = self.rb(ins)
            if wv != r[0xDF26]:
                self.w(0xDF26, wv)
                t = WAVE_TABLE + (32 if wv & 0x80 else 0) + (16 if wv & 0x40 else 0)
                for i in range(16):
                    self.reg(0xFF30 + i, self.rb(t + i))
        self.w(X + PHI, self.note + self.rb(ins + 2))
        lfo = self.rb(ins + 3)
        self.w(X + LFO, lfo)
        if lfo != 0xFF:
            self.w(X + LT, self.lfo_time(((lfo + 1) & 0xFF) >> 1))
        if ch == 2:
            self.reg(0xFF1C, 0); self.reg(0xFF1A, 0x80); self.reg(0xFF1E, 0x80)
        self.w(X + ST, 3)

    def tone_update(self, ch):
        C = CH[ch]; X = C['b']; r = self.ram
        c = r[X + ST]
        # LFO
        b = r[X + LFO]
        if b != 0xFF:
            t = (r[X + LT] - 1) & 0xFF
            if t == 0:
                b = (b & 0xF0) | ((b + 2) & 0x0F)
                r[X + LFO] = b
                t = self.lfo_time(b >> 1)
            r[X + LT] = t
            v = (self.rw(X + PLO) + self.rw((LFO_STEP + b) & 0xFFFF)) & 0xFFFF
            self.w(X + PLO, v); self.w(X + PHI, v >> 8)
        ticks = r[0xDF0B] if c & 0x10 else r[0xDF07]
        if ticks:
            ins = self.instr(r[X + PROG])
            lvl = r[X + LVL]
            if c & 4:                  # release by [4]
                lvl = self.release_step(X, ins + 4)
                if lvl == 0:
                    c &= ~4
            else:
                if not c & 2:          # sustain: fall by [5]
                    ri = ins + 5
                    a = lvl - self.rb(ri)
                    if a <= 0:
                        r[X + LVL] = 0
                        return self.tone_out(ch, c & ~3)
                elif c & 1:            # attack: rise by [9] to [8]
                    ri = ins + 9
                    pk = self.rb(ins + 8)
                    a = lvl + self.rb(ri)
                    if a > 0xFF or a >= pk:
                        c &= ~1; a = pk
                else:                  # decay: fall by [7] to [6]
                    ri = ins + 7
                    sl = self.rb(ins + 6)
                    a = lvl - self.rb(ri)
                    if a < 0 or a <= sl:
                        c = (c | 1) & ~2; a = sl
                r[X + LVL] = a
                if self.gate(X, ticks):
                    c = (c & ~3) | 4
                    if self.left:      # first release step uses the rate byte of the phase
                        if self.release_step(X, ri) == 0:
                            c &= ~4
        self.tone_out(ch, c)

    def release_step(self, X, ri):
        a = self.ram[X + LVL] - self.rb(ri)
        a = max(a, 0)
        self.ram[X + LVL] = a
        return a

    def gate(self, X, ticks):
        r = self.ram
        a = r[X + GLO] + ticks
        r[X + GLO] = a & 0xFF
        if a & 0xFF == 0 or a > 0xFF:
            self.left = a & 0xFF
            r[X + GHI] = (r[X + GHI] + 1) & 0xFF
            if r[X + GHI] == 0:
                return True
        return False

    def tone_out(self, ch, c):
        C = CH[ch]; X = C['b']; r = self.ram
        r[X + ST] = c & 0xFF
        bend = self.rw(0xDEF4 + r[X + OWN] * 2)
        per = self.period(self.rw(X + PLO), bend)
        self.reg(C['r3'], per)
        if ch < 2:
            self.reg(C['r4'], per >> 8)
            hi = per >> 8
            h = (self.mul(r[X + LVL], r[X + VEL] + 1) >> 8) & 0xF0
            if h == r[X + LAST]:
                return
            r[X + LAST] = h
            self.reg(C['r2'], h); self.reg(C['r4'], hi | 0x80)
        else:
            self.reg(C['r4'], (per >> 8) & 7)
            h = self.mul(r[X + LVL], r[X + VEL] + 1) >> 8
            if h & 0x40:
                h ^= 0x80
            a = (h & 0xC0) >> 1
            if a == r[X + LAST]:
                return
            r[X + LAST] = a
            self.reg(C['r2'], a)
