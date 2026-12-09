"""Behavioural model of the Probe driver, Jelly Boy / Pagemaster version (doc §4-§6).
Produces the same (iteration, register, value) log as emu_log.py."""

CFG = {
    'JB': dict(song_table=0x7EE6, lfo_time=0x4C1D, lfo_step=0x4C45, instr=0x4C95, drum_map=0x4D9D, pm_init=False),
    'PM': dict(song_table=0x7F76, lfo_time=0x4C2C, lfo_step=0x4C74, instr=0x4D04, drum_map=0x4DAC, pm_init=True),
}
GATE_TABLE = 0x40B3
WAVE_TABLE = 0x473B
PERIODS = 0x4A4B
SLOT0, SLOT_SIZE = 0xDF35, 0x18
NR = dict(NR10=0xFF10, NR11=0xFF11, NR12=0xFF12, NR13=0xFF13, NR14=0xFF14, NR21=0xFF16, NR22=0xFF17,
          NR23=0xFF18, NR24=0xFF19, NR30=0xFF1A, NR31=0xFF1B, NR32=0xFF1C, NR33=0xFF1D, NR34=0xFF1E,
          NR41=0xFF20, NR42=0xFF21, NR43=0xFF22, NR44=0xFF23, NR50=0xFF24, NR51=0xFF25, NR52=0xFF26)

# pulse channel RAM blocks: base of (prio, owner, gateLo, gateHi, state, timer, vol, attack, target, env,
# pitchLo, pitchHi(note), lfo, lfoTimer, nrx4) and their registers
PULSE = [dict(b=0xDEFC, r1=0xFF11, r2=0xFF12, r3=0xFF13, r4=0xFF14),
         dict(b=0xDF0B, r1=0xFF16, r2=0xFF17, r3=0xFF18, r4=0xFF19)]
# offsets inside a pulse block
P_PRIO, P_OWN, P_GLO, P_GHI, P_ST, P_TIM, P_VOL, P_ATK, P_TGT, P_ENV, P_PLO, P_PHI, P_LFO, P_LT, P_HI = range(15)


class Driver:
    def __init__(self, rom, bank, game):
        self.rom = rom
        self.base = bank * 0x4000 - 0x4000
        self.c = CFG[game]
        self.ram = bytearray(0x10000)
        self.log = []
        self.it = -1

    # --- helpers
    def rb(self, a):
        return self.rom[self.base + a] if 0x4000 <= a < 0x8000 else self.ram[a]

    def rw(self, a):
        return self.rb(a) | self.rb(a + 1) << 8

    def w(self, a, v):
        self.ram[a] = v & 0xFF

    def reg(self, r, v):
        self.log.append((self.it, r, v & 0xFF))

    @staticmethod
    def mul(a, de):          # $40A4: hl = a * de (16 bit)
        return (a * de) & 0xFFFF

    def tempo(self, a):      # $4097
        return (self.mul(a, 0xDA) * 2 >> 8) & 0xFFFF

    def period(self, note, frac):   # $4AF5
        idx = (note + 0xDD) & 0xFF
        t = (PERIODS + idx * 2) & 0xFFFF
        lo = self.rw(t)
        diff = (self.rw(t + 2) - lo) & 0xFFFF
        h = self.mul(frac, diff) >> 8
        return (lo + h) & 0xFFFF

    def lfo_time(self, idx):
        return self.rb((self.c['lfo_time'] + idx) & 0xFFFF)

    # --- entry points
    def init(self):
        R = self.reg
        R(0xFF26, 0x80); R(0xFF10, 0); R(0xFF1A, 0); R(0xFF1B, 0)
        if self.c['pm_init']:
            R(0xFF12, 0); R(0xFF17, 0); R(0xFF21, 0)
            R(0xFF14, 0x80); R(0xFF19, 0x80); R(0xFF23, 0x80)
        R(0xFF24, 0xFF); R(0xFF25, 0xFF)
        self.w(0xDEF1, 0xFF); self.w(0xDEF0, 0xBF)
        for a in range(0xDEFC, 0xDEFC + 0xFF):
            self.ram[a] = 0
        t = self.tempo(0x78); self.w(0xDEF4, t); self.w(0xDEF5, t >> 8)
        t = self.tempo(0xFF); self.w(0xDEF8, t); self.w(0xDEF9, t >> 8)
        for i in range(8):
            self.w(SLOT0 + i * SLOT_SIZE + 3, i)
        self.w(0xDEF2, 1)

    def play_music(self, n):
        self.stop_music()
        self.w(0xDEF3, 0x10)
        self.start(n)

    def play_sfx(self, n):
        self.w(0xDEF3, 0)
        self.start(n)

    def start(self, n):
        hdr = self.rw((self.c['song_table'] + ((n * 2) & 0xFF)) & 0xFFFF)
        cnt = self.rb(hdr)
        for i in range(cnt or 256):
            off = self.rw(hdr + 1 + 2 * i)
            self.start_track((hdr + off) & 0xFFFF)

    def start_track(self, p):
        for i in range(8):
            s = SLOT0 + i * SLOT_SIZE
            if not self.ram[s] & 0x80:
                break
        else:
            return
        dl, p = self.vlq(p)
        if dl == 0:
            dl = 1
        nd = (-dl) & 0xFFFF
        self.w(s + 4, nd); self.w(s + 5, nd >> 8)
        self.w(s + 6, p); self.w(s + 7, p >> 8)
        sp = s + 12
        self.w(s + 10, sp); self.w(s + 11, sp >> 8)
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

    def release(self, s):   # $432E
        c = self.ram[s + 3]
        if self.ram[0xDEFD] == c:
            self.w(0xDF00, 0); self.reg(0xFF12, 0); self.reg(0xFF14, 0x80)
        if self.ram[0xDF0C] == c:
            self.w(0xDF0F, 0); self.reg(0xFF17, 0); self.reg(0xFF19, 0x80)
        if self.ram[0xDF1C] == c:
            self.w(0xDF1F, 0); self.reg(0xFF1C, 0)
        if self.ram[0xDF2C] == c:
            self.w(0xDF2F, 0); self.reg(0xFF21, 0); self.reg(0xFF23, 0x80)

    def vlq(self, p):
        a = self.rb(p); p += 1
        if a >= 0x80:
            return ((a & 0x7F) << 8) | self.rb(p), p + 1
        return a, p

    # --- per frame
    def update(self):
        self.it += 1
        for acc, tmp in ((0xDEF6, 0xDEF4), (0xDEFA, 0xDEF8)):
            v = (self.rw(tmp) + self.rw(acc)) & 0xFFFF
            self.w(acc, v); self.w(acc + 1, v >> 8)
        if self.ram[0xDEF2]:
            for i in range(8):
                s = SLOT0 + i * SLOT_SIZE
                if self.ram[s] & 0x80:
                    self.track_tick(s)
        self.pulse_update(0)
        self.pulse_update(1)
        self.wave_update()
        self.noise_update()
        self.w(0xDEF7, 0); self.w(0xDEFB, 0)

    def track_tick(self, s):
        self.fl = self.ram[s]
        ticks = self.ram[0xDEFB] if self.fl & 2 else self.ram[0xDEF7]
        if not ticks:
            return
        b = (ticks * 4) & 0xFF
        self.prog, self.prio, self.id = self.ram[s + 1], self.ram[s + 2], self.ram[s + 3]
        de = self.rw(s + 4)
        while True:
            de = (de + 1) & 0xFFFF
            if de == 0:
                de, b = self.events(s, b)
            b = (b - 1) & 0xFF
            if b == 0:
                break
        self.w(s + 4, de); self.w(s + 5, de >> 8)
        self.w(s + 2, self.prio); self.w(s + 1, self.prog); self.w(s, self.fl)

    def events(self, s, b):
        p = self.rw(s + 6)
        while True:
            a = self.rb(p); p += 1
            if a < 0x80:
                self.note = a
                e = 0xFE
                if self.fl & 1:
                    e = self.rb(p); p += 1
                vol = self.ram[0xDEF0] if self.fl & 0x10 else self.ram[0xDEF1]
                de = ((e + 1) & 0xFF) + 1
                self.vel = self.mul(vol, de) >> 8
                self.glo, self.ghi = self.ram[s + 8], self.ram[s + 9]
                if self.fl & 8:
                    pr = self.rb((self.c['drum_map'] + ((a - 0x40) & 0xFF)) & 0xFFFF)
                else:
                    pr = self.prog
                self.note_on(pr)
            elif 0x90 <= a < 0xA0:
                i = a & 0x0F
                if i != 0x0F:
                    g = self.rw(GATE_TABLE + 2 * i)
                else:
                    v, p = self.vlq(p)
                    g = (-(v >> 2)) & 0xFFFF
                self.w(s + 8, g); self.w(s + 9, g >> 8)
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
                ad = 0xDEF8 if a == 0xF7 else 0xDEF4
                self.w(ad, t); self.w(ad + 1, t >> 8)
            elif a == 0xFA:
                sp = self.rw(s + 10)
                self.w(sp, self.rb(p)); p += 1
                self.w(sp + 1, p); self.w(sp + 2, p >> 8)
                sp += 3
                self.w(s + 10, sp); self.w(s + 11, sp >> 8)
            elif a == 0xFB:
                sp = self.rw(s + 10)
                cnt = self.ram[sp - 3]
                tgt = self.rw(sp - 2)
                if cnt == 0:
                    p = tgt
                elif cnt == 1:
                    sp -= 3
                    self.w(s + 10, sp); self.w(s + 11, sp >> 8)
                    p += 1
                else:
                    self.ram[sp - 3] = cnt - 1
                    p = tgt
            elif a == 0xFE:
                self.prog = self.rb(p); p += 1
            elif a == 0xFF:
                self.fl = 0
                return 0, 1   # de unchanged in reality; slot is cleared anyway
            # $80-$8F, $A0-$F0, $F3, $F4, $FD: nothing
            dl, p = self.vlq(p)
            if dl:
                self.w(s + 6, p); self.w(s + 7, p >> 8)
                return (-dl) & 0xFFFF, b

    # --- channel allocation ($4B19)
    def note_on(self, prog):
        ins = (self.c['instr'] + prog * 6) & 0xFFFF
        r = self.ram
        if self.rb(ins):
            if r[0xDF2F] < 1 or self.prio >= r[0xDF2B]:
                self.noise_on(ins + 1)
            return
        if self.fl & 4:
            c = self.id
            if r[0xDEFD] == c: return self.pulse_on(0, ins + 1)
            if r[0xDF0C] == c: return self.pulse_on(1, ins + 1)
            if r[0xDF1C] == c: return self.wave_on(ins + 1)
        if r[0xDF00] == 0: return self.pulse_on(0, ins + 1)
        if r[0xDF0F] == 0: return self.pulse_on(1, ins + 1)
        if r[0xDF1F] == 0: return self.wave_on(ins + 1)
        b = self.prio
        if r[0xDF00] == 1 and r[0xDEFC] <= b: return self.pulse_on(0, ins + 1)
        if r[0xDF0F] == 1 and r[0xDF0B] <= b: return self.pulse_on(1, ins + 1)
        if r[0xDF1F] == 1 and r[0xDF1B] <= b: return self.wave_on(ins + 1)
        if r[0xDEFC] <= b: return self.pulse_on(0, ins + 1)
        if r[0xDF0B] <= b: return self.pulse_on(1, ins + 1)
        if r[0xDF1B] <= b: return self.wave_on(ins + 1)

    def lfo_start(self, lfo_addr, time_addr, val):
        self.w(lfo_addr, val)
        if val != 0xFF:
            self.w(time_addr, self.lfo_time(((val + 1) & 0xFF) >> 1) + 1)

    def lfo_step(self, lfo_addr, time_addr, pitch_addr):
        b = self.ram[lfo_addr]
        if b == 0xFF:
            return
        t = (self.ram[time_addr] - 1) & 0xFF
        if t == 0:
            b = (b & 0xF0) | ((b + 2) & 0x0F)
            self.w(lfo_addr, b)
            t = self.lfo_time(b >> 1)
        self.w(time_addr, t)
        v = (self.rw(pitch_addr) + self.rw((self.c['lfo_step'] + b) & 0xFFFF)) & 0xFFFF
        self.w(pitch_addr, v); self.w(pitch_addr + 1, v >> 8)

    # --- pulse channels
    def pulse_on(self, ch, h):
        P = PULSE[ch]; B = P['b']; r = self.ram
        self.w(B + P_ST, 0); self.w(B + P_VOL, 0)
        self.w(B + P_PRIO, self.prio); self.w(B + P_OWN, self.id)
        self.w(B + P_GLO, self.glo); self.w(B + P_GHI, self.ghi)
        x = self.rb(h)
        self.w(B + P_TGT, self.mul(x >> 4, self.vel + 1) >> 8)
        self.w(B + P_ATK, x & 7)
        self.w(B + P_ENV, self.rb(h + 1))
        self.reg(P['r1'], self.rb(h + 2))
        n = (self.note + self.rb(h + 3)) & 0xFF
        self.w(B + P_PHI, n); self.w(B + P_PLO, 0)
        per = self.period(n, 0)
        self.reg(P['r3'], per); self.w(B + P_HI, per >> 8)
        self.lfo_start(B + P_LFO, B + P_LT, self.rb(h + 4))
        if r[B + P_ATK]:
            self.w(B + P_TIM, r[B + P_ATK])
            self.reg(P['r2'], r[B + P_ATK] | 9); self.reg(P['r4'], r[B + P_HI] | 0x80)
            self.w(B + P_ST, 3)
            return
        self.w(B + P_VOL, r[B + P_TGT])
        c = (r[B + P_TGT] << 4) & 0xFF
        env = r[B + P_ENV]
        if env & 0x10:
            self.reg(P['r2'], c); self.reg(P['r4'], r[B + P_HI] | 0x80); self.w(B + P_ST, 2)
        else:
            self.w(B + P_TIM, env & 7)
            self.reg(P['r2'], c | (env & 7)); self.reg(P['r4'], r[B + P_HI] | 0x80); self.w(B + P_ST, 1)

    def pulse_update(self, ch):
        P = PULSE[ch]; B = P['b']; r = self.ram
        if r[B + P_ST] == 0:
            return
        self.lfo_step(B + P_LFO, B + P_LT, B + P_PLO)
        per = self.period(r[B + P_PHI], r[B + P_PLO])
        self.reg(P['r3'], per); self.reg(P['r4'], per >> 8); self.w(B + P_HI, per >> 8)
        if r[B + P_ST] == 1:
            r[B + P_TIM] = (r[B + P_TIM] - 1) & 0xFF
            if r[B + P_TIM]:
                return
            r[B + P_VOL] = (r[B + P_VOL] - 1) & 0xFF
            if r[B + P_VOL] == 0:
                r[B + P_ST] = 0
                return
            r[B + P_TIM] = r[B + P_ENV] & 7
            return
        # gate
        g = (self.rw(B + P_GLO) + 1) & 0xFFFF
        r[B + P_GLO] = g & 0xFF
        if g & 0xFF == 0:
            r[B + P_GHI] = g >> 8
            if g == 0 and r[B + P_ST] >= 2:
                c = (r[B + P_VOL] << 4) & 0xFF
                r[B + P_TIM] = r[B + P_ENV]
                self.reg(P['r2'], r[B + P_ENV] | c); self.reg(P['r4'], r[B + P_HI] | 0x80)
                r[B + P_ST] = 1
        if r[B + P_ST] != 3:
            return
        r[B + P_TIM] = (r[B + P_TIM] - 1) & 0xFF
        if r[B + P_TIM]:
            return
        r[B + P_VOL] = (r[B + P_VOL] + 1) & 0xFF
        if r[B + P_VOL] < r[B + P_TGT]:
            r[B + P_TIM] = r[B + P_ATK]
            return
        c = (r[B + P_TGT] << 4) & 0xFF
        env = r[B + P_ENV]
        if env & 0x10:
            self.reg(P['r2'], c); self.reg(P['r4'], r[B + P_HI] | 0x80); r[B + P_ST] = 2
        else:
            r[B + P_TIM] = env & 7
            self.reg(P['r2'], c | (env & 7)); self.reg(P['r4'], r[B + P_HI] | 0x80); r[B + P_ST] = 1

    # --- wave channel (RAM $DF1B-$DF2A)
    @staticmethod
    def wvol(v):
        a = ((v << 4) | (v >> 4)) & 0xFF
        if a & 0x40:
            a ^= 0x80
        return (a & 0xC0) >> 1

    def wave_on(self, h):
        r = self.ram
        self.w(0xDF1F, 0); self.w(0xDF21, 0); self.reg(0xFF1A, 0)
        self.w(0xDF1B, self.prio); self.w(0xDF1C, self.id)
        self.w(0xDF1D, self.glo); self.w(0xDF1E, self.ghi)
        x = self.rb(h)
        self.w(0xDF23, self.mul(x >> 4, self.vel + 1) >> 8)
        self.w(0xDF22, x & 7)
        self.w(0xDF25, self.rb(h + 1))
        wv = self.rb(h + 2)
        if wv != r[0xDF2A]:
            self.w(0xDF2A, wv)
            t = WAVE_TABLE + (32 if wv & 0x80 else 0) + (16 if wv & 0x40 else 0)
            for i in range(16):
                self.reg(0xFF30 + i, self.rb(t + i))
        n = (self.note + self.rb(h + 3)) & 0xFF
        self.w(0xDF27, n); self.w(0xDF26, 0)
        per = self.period(n, 0)
        self.reg(0xFF1D, per); c = per >> 8
        self.lfo_start(0xDF28, 0xDF29, self.rb(h + 4))
        if r[0xDF22]:
            self.w(0xDF20, r[0xDF22])
            self.reg(0xFF1C, 0); self.reg(0xFF1A, 0x80); self.reg(0xFF1E, 0x80 | c)
            self.w(0xDF1F, 3)
            return
        self.w(0xDF21, r[0xDF23])
        self.reg(0xFF1C, self.wvol(r[0xDF23]))
        self.reg(0xFF1A, 0x80); self.reg(0xFF1E, 0x80 | c)
        if r[0xDF25] & 0x10:
            self.w(0xDF1F, 2)
        else:
            self.w(0xDF20, r[0xDF25] & 7); self.w(0xDF1F, 1)

    def wave_update(self):
        r = self.ram
        if r[0xDF1F] == 0:
            return
        self.lfo_step(0xDF28, 0xDF29, 0xDF26)
        per = self.period(r[0xDF27], r[0xDF26])
        self.reg(0xFF1D, per); self.reg(0xFF1E, per >> 8)
        if r[0xDF1F] == 1:
            r[0xDF20] = (r[0xDF20] - 1) & 0xFF
            if r[0xDF20]:
                return
            r[0xDF21] = (r[0xDF21] - 1) & 0xFF
            self.reg(0xFF1C, self.wvol(r[0xDF21]))
            if r[0xDF21] == 0:
                r[0xDF1F] = 0
                return
            r[0xDF20] = r[0xDF25] & 7
            return
        g = (self.rw(0xDF1D) + 1) & 0xFFFF
        r[0xDF1D] = g & 0xFF
        if g & 0xFF == 0:
            r[0xDF1E] = g >> 8
            if g == 0 and r[0xDF1F] >= 2:
                r[0xDF20] = r[0xDF25]; r[0xDF1F] = 1
        if r[0xDF1F] != 3:
            return
        r[0xDF20] = (r[0xDF20] - 1) & 0xFF
        if r[0xDF20]:
            return
        r[0xDF21] = (r[0xDF21] + 1) & 0xFF
        self.reg(0xFF1C, self.wvol(r[0xDF21]))
        if r[0xDF21] < r[0xDF23]:
            r[0xDF20] = r[0xDF22]
            return
        if r[0xDF25] & 0x10:
            r[0xDF1F] = 2
        else:
            r[0xDF20] = r[0xDF25] & 7; r[0xDF1F] = 1

    # --- noise channel (RAM $DF2B-$DF34)
    def noise_on(self, h):
        r = self.ram
        self.w(0xDF2F, 0); self.w(0xDF31, 0)
        self.w(0xDF2B, self.prio)
        self.w(0xDF2D, self.glo); self.w(0xDF2E, self.ghi)
        x = self.rb(h)
        self.w(0xDF33, self.mul(x >> 4, self.vel + 1) >> 8)
        self.w(0xDF32, x & 7)
        self.w(0xDF34, self.rb(h + 1))
        self.reg(0xFF22, self.rb(h + 2))
        if r[0xDF32]:
            self.w(0xDF30, r[0xDF32])
            self.reg(0xFF21, r[0xDF32] | 9); self.reg(0xFF23, 0x80); self.w(0xDF2F, 3)
            return
        self.w(0xDF31, r[0xDF33])
        c = (r[0xDF33] << 4) & 0xFF
        env = r[0xDF34]
        if env & 0x10:
            self.reg(0xFF21, c); self.reg(0xFF23, 0x80); self.w(0xDF2F, 2)
        else:
            self.w(0xDF30, env & 7)
            self.reg(0xFF21, c | (env & 7)); self.reg(0xFF23, 0x80); self.w(0xDF2F, 1)

    def noise_update(self):
        r = self.ram
        if r[0xDF2F] == 0:
            return
        if r[0xDF2F] == 1:
            r[0xDF30] = (r[0xDF30] - 1) & 0xFF
            if r[0xDF30]:
                return
            r[0xDF31] = (r[0xDF31] - 1) & 0xFF
            if r[0xDF31] == 0:
                r[0xDF2F] = 0
                return
            r[0xDF30] = r[0xDF34] & 7
            return
        g = (self.rw(0xDF2D) + 1) & 0xFFFF
        r[0xDF2D] = g & 0xFF
        if g & 0xFF == 0:
            r[0xDF2E] = g >> 8
            if g == 0 and r[0xDF2F] >= 2:
                c = (r[0xDF31] << 4) & 0xFF
                r[0xDF30] = r[0xDF34]
                self.reg(0xFF21, r[0xDF34] | c); self.reg(0xFF23, 0x80)
                r[0xDF2F] = 1
        if r[0xDF2F] != 3:
            return
        r[0xDF30] = (r[0xDF30] - 1) & 0xFF
        if r[0xDF30]:
            return
        r[0xDF31] = (r[0xDF31] + 1) & 0xFF
        if r[0xDF31] < r[0xDF33]:
            r[0xDF30] = r[0xDF32]
            return
        c = (r[0xDF33] << 4) & 0xFF
        env = r[0xDF34]
        if env & 0x10:
            self.reg(0xFF21, c); self.reg(0xFF23, 0x80); r[0xDF2F] = 2
        else:
            r[0xDF30] = env & 7
            self.reg(0xFF21, c | (env & 7)); self.reg(0xFF23, 0x80); r[0xDF2F] = 1
