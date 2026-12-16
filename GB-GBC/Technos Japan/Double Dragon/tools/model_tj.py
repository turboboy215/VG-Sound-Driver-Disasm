"""Python model of the Technos Japan sound driver (all four versions).

Written from the documentation. It keeps the driver RAM as a 256-byte array
with the same layout as the original (so stray writes land where they land
in the game) and logs every sound-register write as (step, reg, value).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tjfmt import Game
from names import ram_layout


class Model:
    def __init__(self, name, dig_moving=1):
        g = self.g = Game(name)
        self.name = name
        self.v = g.ver
        self.ram = bytearray(256)
        self.base = g.ram
        self.sym = {n: a - g.ram for n, a, s in ram_layout(name.rstrip('T'), g.ram, g.fs)}
        self.log = []
        self.step_no = 0
        self.dig_moving = dig_moving       # Dig Dug: game variable $C1F4
        # sfx priority array as seen from track index t (raw offset of t = 0)
        self.prio0 = self.sym['wSfxPriority'] - 4
        self.periods = [g.w(g.periods + g.pstride * i) for i in range(65)]
        if g.pstride == 3:
            self.pdelta = [g.b(g.periods + 3 * i + 2) for i in range(65)]
        self.c_reg = 0
        self.initwave = self._initwave()

    def _initwave(self):
        g = self.g
        # SoundInit loads 16 bytes from the address after "ld hl," in SoundInit
        a = {'DD1': 0x4077, 'DIG': 0x4074, 'DD2': 0x4074, 'UB': 0x4079}[self.name.rstrip('T')]
        return [g.b(a + k) for k in range(16)]

    # ------------------------------------------------ RAM helpers
    def R(self, n, t=0):
        return self.ram[(self.sym[n] + t) & 0xFF]

    def W(self, n, t, v):
        self.ram[(self.sym[n] + t) & 0xFF] = v & 0xFF

    def OR(self, n, t, m):
        self.W(n, t, self.R(n, t) | m)

    def AND(self, n, t, m):
        self.W(n, t, self.R(n, t) & m)

    def g_(self, n):
        return self.R(n, 0)

    def s_(self, n, v):
        self.W(n, 0, v)

    # ------------------------------------------------ registers
    def write(self, reg, v):
        self.log.append((self.step_no, reg, v & 0xFF))

    def write_reg(self, b, c, v):
        """WriteReg: music tracks are muted while the sfx track of the channel is active."""
        if b < 4 and self.R('wFlags', b + 4):
            return
        self.write(0xFF00 + c, v)

    @staticmethod
    def rbase(b):
        return 5 * (b & 3) + 0x10

    # ------------------------------------------------ interface
    def play(self, a, c=0):
        self.s_('wRequest', a)
        self.s_('wStatus', self.g_('wStatus') & 0x7F)
        if a == 0:
            self.init()
        elif a < 0x80:
            hp = self.g.w(self.g.sounds + 2 * (a - 1))
            self.start_sound(hp)
            self.reset_fade()
        elif a == 0xF0:
            self.s_('wFadeSpeed', c)
            self.s_('wFadeTimer', c)
        elif a == 0xFF:
            self.s_('wStatus', self.g_('wStatus') & 0xBF)
            self.reset_fade()
            self.enable_output()
        elif a == 0xFE:
            self.s_('wStatus', self.g_('wStatus') | 0x40)
            self.silence_all()
            self.reset_fade()
            self.enable_output()
        elif a == 0xFD:
            self.s_('wStatus', self.g_('wStatus') & 0xDF)
        else:
            self.init()
        self.s_('wStatus', self.g_('wStatus') | 0x80)

    def init(self):
        self.write(0xFF26, 0x8F)
        if self.v == 3:
            self.s_('wNR50', 0)
            self.write(0xFF1A, 0)
            for k in range(256):
                self.ram[k] = 0
        else:
            self.s_('wNR50', 0)
            self.write(0xFF24, 0)
            for k in range(256):
                self.ram[k] = 0
            self.write(0xFF1A, 0)
        for k in range(16):
            self.write(0xFF30 + k, self.initwave[k])
        self.silence_all()
        self.reset_fade()
        self.enable_output()

    def reset_fade(self):
        self.s_('wNR50', 0x77)
        self.write(0xFF24, 0x77)
        self.s_('wFadeTimer', 0)
        self.s_('wFadeSpeed', 0)

    def enable_output(self):
        self.write(0xFF25, 0xFF)
        if self.v == 3:
            self.s_('wNR51', 0xFF)
            self.s_('wPanMask', 0xEE)
            self.s_('wPanBits', 0x11)
        self.write(0xFF1A, 0x80)
        self.write(0xFF1E, 0x80)
        self.reset_fade()

    def silence_all(self):
        for b in (3, 2, 1, 0):
            self.silence_channel(b)

    def silence_channel(self, b):
        if b & 3 == 2:
            self.write_reg(b, 0x1C, 0)
            return
        c = self.rbase(b) + 2
        self.write_reg(b, c, 0x08)
        self.write_reg(b, c + 2, 0x80)
        if b in (0, 4):
            self.write_reg(b, 0x10, 0x08)

    def start_sound(self, de):
        g = self.g
        b0 = g.b(de)
        if b0 & 0x80:
            self.s_('wMusicId', self.g_('wRequest'))
            self.s_('wTempoAcc', 0xFF)
            self.s_('wTempo', 0xFF)
            self.s_('wStatus', self.g_('wStatus') & 0xBF)
            de += 1
        else:
            self.s_('wTemp', b0)
            de += 1
            if g.b(de) & 0x80:
                de += 1
                self.s_('wRepeatTimer', g.b(de))
                self.s_('wRepeatId', self.g_('wRequest'))
                self.s_('wStatus', self.g_('wStatus') | 0x20)
                de += 1
            q = de
            while not (g.b(q) & 0x80):
                t = g.b(q)
                if self.g_('wTemp') < self.ram[(self.prio0 + t) & 0xFF]:
                    return
                q += 3
        # StartTracks
        while True:
            t = g.b(de)
            if t & 0x80:
                return
            if t >= 4:
                self.ram[(self.prio0 + t) & 0xFF] = self.g_('wTemp')
            else:
                self.W('wGateRatio', t, 0xF0)
                self.W('wTranspose', t, 0)
            self.W('wPtrLo', t, g.b(de + 1))
            self.W('wPtrHi', t, g.b(de + 2))
            self.W('wLoop', t, 0)
            self.W('wLoop2', t, 0)
            self.W('wFine', t, 0)
            if self.v == 2:
                self.W('wTimer', t, 2 if t in (0, 2) else 1)
            else:
                self.W('wTimer', t, 1)
            self.W('wUpdate', t, 0x80)
            self.W('wFlags', t, 1)
            de += 3
            self.silence_channel(t)

    # ------------------------------------------------ update
    def update(self):
        self.s_('wFrameCounter', self.g_('wFrameCounter') + 1)
        if not (self.g_('wStatus') & 0x80):
            return
        self.update_fade()
        st = self.g_('wStatus')
        if st & 0x20 and not st & 0x40:
            self.s_('wRepeatTimer', self.g_('wRepeatTimer') - 1)
            if self.g_('wRepeatTimer') == 0:
                self.play(self.g_('wRepeatId'), self.c_reg)
        for b in (7, 6, 5, 4):
            if self.R('wFlags', b):
                self.W('wTimer', b, self.R('wTimer', b) - 1)
                if self.R('wTimer', b) == 0:
                    self.read_events(b)
            if self.R('wUpdate', b):
                self.apply(b)
        if self.g_('wStatus') & 0x40:
            return
        for b in (3, 2, 1, 0):
            self.update_vibrato(b)
            self.apply(b)
            self.update_envelope(b)
        acc = self.g_('wTempoAcc') + self.g_('wTempo')
        self.s_('wTempoAcc', acc)
        if acc > 0xFF:
            tracks = (3, 2, 1, 0)
            if self.name == 'DIG' and self.dig_moving == 0:
                tracks = (3, 2)
            for b in tracks:
                if self.R('wFlags', b):
                    self.music_tick(b)

    def update_fade(self):
        t = self.g_('wFadeTimer')
        if t == 0:
            return
        t -= 1
        self.s_('wFadeTimer', t)
        if t:
            return
        v = (self.g_('wNR50') - 0x11) & 0xFF
        self.s_('wNR50', v)
        self.write(0xFF24, v)
        self.s_('wFadeTimer', 0 if v == 0 else self.g_('wFadeSpeed'))

    def music_tick(self, b):
        self.W('wGateTimer', b, self.R('wGateTimer', b) - 1)
        if self.R('wGateTimer', b) == 0:
            self.OR('wUpdate', b, 0x80)
        self.W('wTimer', b, self.R('wTimer', b) - 1)
        if self.R('wTimer', b):
            return
        self.AND('wFlags', b, 0xFB)
        self.read_events(b)

    def read_events(self, b):
        de = self.R('wPtrLo', b) | (self.R('wPtrHi', b) << 8)
        while True:
            if self.R('wFlags', b) & 2:
                d0 = de
                carry, de = self.do_event(b, de)
                self.W('wRepeat', b, self.R('wRepeat', b) - 1)
                if self.R('wRepeat', b):
                    de = d0
                else:
                    self.AND('wFlags', b, 0xFD)
            else:
                carry, de = self.do_event(b, de)
            if carry:
                break
        self.W('wPtrLo', b, de)
        self.W('wPtrHi', b, de >> 8)

    def gate_len(self, b, c):
        h = (self.R('wGateRatio', b) * c) >> 8
        self.W('wGateLen', b, h if h else 1)

    def do_event(self, b, de):
        g = self.g
        c = g.b(de)
        if c < 0x40:
            if b < 4:
                self.W('wLength', b, c)
                self.gate_len(b, c)
                return False, de + 1
            self.W('wTimer', b, c)
            return True, de + 1
        if c < 0xC0:
            if b >= 4:
                self.W('wPitch', b, c)
                self.OR('wUpdate', b, 0x20)
                return False, de + 1
            self.W('wPitch', b, (c + self.R('wTranspose', b)) & 0x3F)
            gate = 0xFF if self.R('wFlags', b) & 8 else self.R('wGateLen', b)
            self.W('wGateTimer', b, gate)
            self.W('wTimer', b, self.R('wLength', b))
            if c & 0x80:
                de += 1
                f = g.b(de)
                if f & 0x40:
                    self.W('wGateTimer', b, min(self.R('wLength', b), self.R('wGateMax', b)))
                if f & 0x80:
                    self.W('wGateTimer', b, 0xFF)
                if f & 0x20:
                    self.OR('wFlags', b, 4)
            if b < 3 and not (self.R('wFlags', b) & 0x80):
                self.reset_vibrato(b)
            self.OR('wUpdate', b, 0x30)
            return True, de + 1
        return self.command(b, c, de + 1)

    def command(self, b, c, de):
        g = self.g
        p = g.b(de)
        if c == 0xC0:
            self.W('wPitch', b, p); self.OR('wUpdate', b, 0x20); return False, de + 1
        if c == 0xC1:
            self.W('wPitch', b, p + self.R('wPitch', b)); self.OR('wUpdate', b, 0x20); return False, de + 1
        if c in (0xC2, 0xC3):
            if c == 0xC2:
                v = p
            else:
                s = p + self.R('wFine', b)
                v = s & 0xFF
                if p & 0x80:
                    if s <= 0xFF:
                        self.W('wPitch', b, self.R('wPitch', b) - 1)
                elif s > 0xFF:
                    self.W('wPitch', b, self.R('wPitch', b) + 1)
            self.W('wFine', b, v); self.OR('wUpdate', b, 0x20); return False, de + 1
        if c == 0xC4:
            self.W('wVolume', b, p); self.OR('wUpdate', b, 8); return False, de + 1
        if c == 0xC5:
            self.W('wVolume', b, p + self.R('wVolume', b)); self.OR('wUpdate', b, 8); return False, de + 1
        if c == 0xC6:
            self.W('wUnusedC6', b, p); return False, de + 1
        if c == 0xC7:
            self.W('wGateRatio', b, p)
            self.gate_len(b, self.R('wLength', b))
            return False, de + 1
        if c == 0xC8:
            self.W('wGateMax', b, p); return False, de + 1
        if c == 0xC9:
            self.W('wTimer', b, self.R('wLength', b)); self.OR('wUpdate', b, 0x80); return True, de
        if c == 0xCA:
            self.OR('wUpdate', b, 0x10); return False, de
        if c == 0xCB:
            self.OR('wUpdate', b, 0x80); return False, de
        if c == 0xCC:
            self.s_('wTempo', p); return False, de + 1
        if c == 0xCD:
            self.W('wInstLo', b, p); self.W('wInstHi', b, g.b(de + 1)); self.OR('wUpdate', b, 0x40)
            return False, de + 2
        if c in (0xCE, 0xCF):
            n = 'wLoop' if c == 0xCE else 'wLoop2'
            if self.R(n, b) == 0:
                self.W(n, b, p)
            de += 1
            self.W(n, b, self.R(n, b) - 1)
            if self.R(n, b):
                return False, g.w(de)
            return False, de + 2
        if c == 0xD0:
            return False, g.w(de)
        if c == 0xD1:
            r = de + 2
            self.W('wRetLo', b, r); self.W('wRetHi', b, r >> 8)
            return False, g.w(de)
        if c == 0xD2:
            return False, self.R('wRetLo', b) | (self.R('wRetHi', b) << 8)
        if c == 0xD3:
            self.W('wUpdate', b, 0x80)
            self.W('wFlags', b, 0)
            if b < 4:
                if not any(self.R('wFlags', t) for t in range(4)):
                    self.s_('wMusicId', 0)
                return True, de
            if b == 4:
                self.write(0xFF10, 0x08)
            if self.R('wFlags', b - 4):
                self.OR('wUpdate', b - 4, 0x60)
            self.ram[(self.prio0 + b) & 0xFF] = 0
            return True, de
        if c == 0xD4:
            self.write(0xFF10, p); return False, de + 1
        if c == 0xD5:
            return False, de
        if c == 0xD6:
            self.OR('wFlags', b, 8); self.OR('wUpdate', b, 0x80); return False, de
        if c == 0xD7:
            self.AND('wFlags', b, 0xF7); self.OR('wUpdate', b, 0x80); return False, de
        if c == 0xD8:
            self.W('wTranspose', b, p); return False, de + 1
        if c == 0xD9:
            self.play(p, self.c_reg); return False, de + 1
        if c == 0xDA:
            self.W('wRepeat', b, p); self.OR('wFlags', b, 2); return False, de + 1
        if c == 0xDB:
            self.W('wVibDelay', b, p); self.W('wVibStep', b, g.b(de + 1)); self.W('wVibDepth', b, g.b(de + 2))
            self.OR('wFlags', b, 0x10)
            return False, de + 3
        if c == 0xDC:
            self.OR('wFlags', b, 0x10); return False, de
        if c == 0xDD:
            self.AND('wFlags', b, 0xEF); return False, de
        if c == 0xDE and self.v == 3:
            hl = g.w(de)
            self.write(0xFF1A, 0)
            for k in range(16):
                self.write(0xFF30 + k, g.b(hl + k))
            self.write(0xFF1A, 0x80)
            self.write(0xFF1E, 0x80)
            return False, de + 2
        if c == 0xDF and self.v == 3:
            e = g.b(0x464F + 5 * b)
            bits = g.b(0x464F + 5 * b + 1 + p)
            self.s_('wPanMask', e)
            self.s_('wPanBits', bits)
            self.s_('wNR51', (self.g_('wNR51') & e) | bits)
            return False, de + 1
        raise ValueError('cmd %02X' % c)

    # ------------------------------------------------ output
    def apply(self, b):
        u = self.R('wUpdate', b)
        if not u:
            return
        self.s_('wTemp', u)
        if u & 0x80:
            self.key_off(b)
        if self.g_('wTemp') & 0x40:
            self.apply_duty(b)
        if self.g_('wTemp') & 0x20:
            self.apply_pitch(b)
        if self.g_('wTemp') & 0x08:
            self.apply_volume(b)
        if self.g_('wTemp') & 0x10:
            self.key_on(b)
        self.W('wUpdate', b, 0)

    def key_off(self, b):
        if b < 3:
            self.W('wEnvIndex', b, 1 if self.R('wFlags', b) & 0x80 else 0)
            self.W('wEnvTimer', b, 1)
        elif b == 6:
            self.write_reg(b, 0x1C, 0)
        elif b >= 4:
            c = self.rbase(b) + 2
            self.write_reg(b, c, 0x08)
            self.write_reg(b, c + 2, 0x80)
        self.AND('wFlags', b, 0x7F)

    def sfx_pan_center(self, b):
        g = self.g
        e = g.b(0x464F + 5 * (b - 4))
        bits = g.b(0x464F + 5 * (b - 4) + 4)
        self.write(0xFF25, (self.g_('wNR51') & e) | bits)

    def music_pan(self):
        self.write(0xFF25, (self.g_('wNR51') & self.g_('wPanMask')) | self.g_('wPanBits'))

    def key_on(self, b):
        if self.R('wFlags', b) & 0x80:
            return
        self.OR('wFlags', b, 0x80)
        if b == 3:
            if self.v == 3:
                self.music_pan()
            self.play_drum()
        elif b == 6:
            if self.v == 3:
                self.sfx_pan_center(b)
            self.write_reg(b, 0x1C, self.R('wVolume', b) & 0x60)
        elif b >= 4:
            if self.v == 3:
                self.sfx_pan_center(b)
            self.sfx_volume(b)
        else:
            if self.v == 3:
                self.music_pan()
            self.W('wEnvIndex', b, 4)
            self.W('wEnvTimer', b, 1)

    def sfx_volume(self, b):
        c = self.rbase(b) + 2
        self.write_reg(b, c, self.R('wVolume', b))
        self.write_reg(b, c + 2, self.R('wNRx4', b) | 0x80)

    def play_drum(self):
        g = self.g
        ip = self.R('wInstLo', 3) | (self.R('wInstHi', 3) << 8)
        hl = (ip + ((self.R('wPitch', 3) * 2) & 0xFF)) & 0xFFFF
        # 8-bit add of pitch*2 to the low byte, carry into the high byte
        lo = (ip & 0xFF) + ((self.R('wPitch', 3) * 2) & 0xFF)
        hl = ((ip & 0xFF00) + lo) & 0xFFFF
        self.start_sound(g.w(hl))

    def apply_duty(self, b):
        if b & 3 >= 2:
            return
        ip = self.R('wInstLo', b) | (self.R('wInstHi', b) << 8)
        self.write_reg(b, self.rbase(b) + 1, self.g.b(ip))

    def apply_volume(self, b):
        if not self.R('wFlags', b) & 0x80:
            return
        if b < 4:
            return
        if self.v == 3:
            self.sfx_pan_center(b)
        if b == 6:
            self.write_reg(b, 0x1C, self.R('wVolume', b) & 0x60)
        else:
            self.sfx_volume(b)

    def apply_pitch(self, b):
        if b == 3:
            return
        if b == 7:
            v = ((self.R('wPitch', b) << 4) & 0xF0) | (self.R('wFine', b) & 0x0F)
            self.write_reg(b, 0x22, v)
            return
        if b >= 4:
            pitch, c = self.R('wPitch', b), self.R('wFine', b)
        else:
            vo = self.R('wVibOffset', b)
            s = self.R('wFine', b) + vo
            pitch = self.R('wPitch', b)
            if vo & 0x80:
                if s <= 0xFF:
                    pitch -= 1
            elif s > 0xFF:
                pitch += 1
            c = s & 0xFF
        e, d = self.get_period(pitch & 0xFF, c)
        self.W('wNRx4', b, d)
        self.write_reg(b, self.rbase(b) + 3, e)
        self.write_reg(b, self.rbase(b) + 4, d)

    def get_period(self, a, c):
        i = a & 0x3F
        p = self.periods[i]
        if c == 0:
            return p & 0xFF, p >> 8
        if self.v == 2:
            delta = self.pdelta[i]
        else:
            q = self.periods[i + 1]
            borrow = 1 if (q >> 8) < (p >> 8) else 0
            delta = ((q & 0xFF) - (p & 0xFF) - borrow) & 0xFF
        p = p + ((c * delta) >> 8)
        return p & 0xFF, (p >> 8) & 0xFF

    def update_vibrato(self, b):
        if b >= 3 or not self.R('wFlags', b) & 0x10:
            return
        self.W('wVibTimer', b, self.R('wVibTimer', b) - 1)
        if self.R('wVibTimer', b):
            return
        self.W('wVibTimer', b, 1)
        c = (self.R('wVibOffset', b) + 0x80) & 0xFF
        st = self.R('wVibStep', b)
        s = st + c
        if not st & 0x80:
            if s > 0xFF:
                self.set_vib(b, 0xFF); self.neg_vib(b)
            else:
                lim = (self.R('wVibDepth', b) + 0x80) & 0xFF
                if lim >= s:
                    self.set_vib(b, s)
                else:
                    self.set_vib(b, lim); self.neg_vib(b)
        else:
            if s <= 0xFF:
                self.set_vib(b, 1); self.neg_vib(b)
            else:
                s &= 0xFF
                lim = (0x80 - self.R('wVibDepth', b)) & 0xFF
                if lim < s:
                    self.set_vib(b, s)
                else:
                    self.set_vib(b, lim); self.neg_vib(b)

    def set_vib(self, b, c):
        self.W('wVibOffset', b, c - 0x80)
        self.OR('wUpdate', b, 0x20)

    def neg_vib(self, b):
        self.W('wVibStep', b, -self.R('wVibStep', b))

    def reset_vibrato(self, b):
        self.W('wVibTimer', b, self.R('wVibDelay', b))
        self.set_vib(b, 0x80)
        if self.R('wVibStep', b) & 0x80:
            self.neg_vib(b)
        self.OR('wUpdate', b, 0x20)

    def update_envelope(self, b):
        if b >= 3:
            return
        i = self.R('wEnvIndex', b)
        if not i:
            return
        self.W('wEnvTimer', b, self.R('wEnvTimer', b) - 1)
        if self.R('wEnvTimer', b):
            return
        ip = self.R('wInstLo', b) | (self.R('wInstHi', b) << 8)
        p = (ip + i) & 0xFFFF
        f = self.g.b(p)
        if f == 0:
            self.W('wEnvIndex', b, 0)
            return
        self.W('wEnvTimer', b, f)
        v = self.g.b(p + 1)
        if b == 2:
            self.write_reg(b, 0x1C, (v & 0x30) * 2)
        else:
            self.write_reg(b, self.rbase(b) + 2, v)
            self.write_reg(b, self.rbase(b) + 4, self.R('wNRx4', b) | 0x80)
        self.W('wEnvIndex', b, i + 2)

    # ------------------------------------------------ stepping (same as the harness)
    def step(self, play=None, param=0, update=True):
        if play is not None:
            self.c_reg = param
            self.play(play, param)
        if update:
            self.update()
        self.step_no += 1
