"""Python model of the TOSE sound driver, written from the documentation.

It keeps the driver RAM in the game's layout (6 slots at $DD00, the HRAM work
area) so that it produces the same sequence of sound register writes as the
original code. Versions: 1 (HLR), 2 (YC), '2b' (CS4), 3 (KBB).
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F

# work-area field offsets (shared by all versions; 21-24 only in versions 2/3)
STEP, CHAN, PTRLO, PTRHI, SPEED, SPDCNT, VOL, DUR, SWEEP, LOOP1, LOOP2, ENVSH, ENVLEN, ENVPOS, \
    SLRATE, SLPER, SLCNT, FRLO, FRHI, MARK, PAN, VIBDL, VIBCNT, STEPHI, MARKHI = range(25)

TABLES = {   # driver tables in ROM0 (version 1: the RAM tables are expanded from ROM)
    'HLR': dict(period=0x4215, voldata=0x42D5, wave0=0x3DD4, table=0x43DD, bank=1),
    'YC': dict(wave=0x2FA5, noise=0x3157, period=0x3393, env=0x33B3, vol=0x3453, vib=0x3553, table=0x4001, bank=3),
    'CS4': dict(wave=0x10D0, noise=0x1282, period=0x14C3, env=0x14E3, vol=0x1583, vib=0x1683, table=0x6201, bank=7),
    'KBB': dict(wave=0x36AB, noise=0x38EA, period=0x3B5D, env=0x3B7D, vol=0x3C2D, vib=0x3D2D, table=0x4001, bank=0x11),
    'LRK': dict(wave=0x4839, noise=0x43F1, period=0x4667, env=0x48F9, vol=0x4697, vib=0x4797, table=0x49A9, bank=0x18,
                drvbank=0x18),
}
VERSION = {'HLR': 1, 'YC': 2, 'CS4': '2b', 'KBB': 3, 'LRK': 3}


class Claimed(Exception):
    """CheckClaimed: the routine returns to its caller's caller"""


class Model:
    def __init__(self, game, rom=None):
        self.g = game
        self.v = VERSION[game]
        self.rom = rom or F.load(game)
        t = TABLES[game]
        self.t = t
        self.bank = t['bank']
        self.ss = 21 if self.v == 1 else 25
        self.slots = bytearray(256)          # $DD00-$DDFF
        self.w = bytearray(25)               # HRAM work area
        self.claimed = self.nr51 = self.chan = self.chanbits = self.regofs = 0
        self.frame = self.slotidx = self.soundid = 0
        self.musicon = 0
        self.log = []
        self.step_no = 0
        self.hw = {}                         # last value written per register
        self.ch3on = False
        self.lrk = game == 'LRK'           # version 3b: sync, pause, wave tracking
        self.drvbank = t.get('drvbank', 1)
        self.firstslot = 0
        self.sync_mask = self.sync_speed = self.sync_done = 0
        self.wloaded = 0
        if self.v == 1:
            self._v1_tables()

    # ------------------------------------------------------------ helpers
    def rb(self, a, bank=None):
        return F.rd(self.rom, self.bank if bank is None else bank, a)

    def tb(self, a):                 # driver table byte (ROM0, or the driver bank)
        return F.rd(self.rom, self.drvbank, a)

    def wr(self, reg, val):
        val &= 255
        self.log.append((self.step_no, reg, val))
        self.hw[reg] = val
        if reg == 0xFF1A and not (val & 0x80):
            self.ch3on = False
        if reg == 0xFF1E and (val & 0x80) and (self.hw.get(0xFF1A, 0) & 0x80):
            self.ch3on = True

    def rd_hw(self, reg):
        if reg == 0xFF26:
            return 0x80 | (4 if self.ch3on else 0)
        v = self.hw.get(reg, 0)
        if reg == 0xFF1C:               # NR32 reads back with the unused bits set
            v |= 0x9F
        return v

    def wreg(self, c, a):            # WriteReg: [$FF00 + register offset + c] = a
        self.wr(0xFF00 + ((self.regofs + c) & 255), a)

    def check(self):                 # CheckClaimed
        if self.claimed & self.chanbits:
            raise Claimed()

    def _v1_tables(self):
        r = self.rom
        a = self.t['voldata']
        tab = []
        for i in range(200):
            b = r[a + i]
            tab += [b & 0xF0, (b & 0x0F) << 4]
        vib = []
        for i in range(64):
            b = r[a + 200 + i]
            for n in (b >> 4, b & 15):
                vib.append(n | 0xF0 if n & 8 else n)
        ram = tab + vib                       # $DA00-$DC0F as SoundSetup leaves it
        self.vol1 = ram[:256]
        self.env1 = ram[0xF0:]                # wEnvTable - 16 = $DAF0 (shapes > 9 read on)
        self.vib1 = vib

    # ------------------------------------------------------------ interface
    def setup(self):                # version 1 SoundSetup: wave RAM
        a = self.t['wave0']
        for i in range(16):
            self.wr(0xFF30 + i, self.rom[a + i])

    def init(self):
        if self.lrk:
            self.setsync(0, 0)
        self.wr(0xFF26, 0x80)
        if self.v == '2b':
            self.musicon = 0x80
        self.wr(0xFF25, 0)
        self.nr51 = 0
        self.wr(0xFF24, 0x77)
        for s in range(6):
            b = s * self.ss
            self.slots[b] = 0xFF
            if self.v != 1:
                self.slots[b + STEPHI] = 0xFF
        if self.v == '2b':
            self.play4(0xFF)            # the missing ret
        if self.lrk:
            self.firstslot = 0

    # LRK extras: SetSync (b = slot mask, c = speed), pause, resume
    def setsync(self, b, c=0):
        self.sync_mask, self.sync_speed, self.sync_done = b & 255, c & 255, 0

    def pause(self, a=0):
        self.firstslot = 4
        self.nr51 = 0

    def resume(self, a=0):
        self.firstslot = 0

    def sync_mark(self):
        self.sync_done |= (1 << self.slotidx) & 255

    def sync_apply(self):
        if (self.sync_done & self.sync_mask) == self.sync_mask:
            a = self.sync_mask
            base = 4
            while True:
                c = a & 1
                a >>= 1
                self.sync_done = a
                if c:
                    self.slots[base] = (self.slots[base] & 0xF0) | (self.sync_speed & 15)
                base += self.ss
                if not a:
                    break
            self.sync_mask = 0
        self.sync_done = 0

    def play4(self, a):
        for i in range(4):
            a = self.play(a)
        return a

    def play(self, a):
        a &= 255
        self.soundid = a
        h = self.t['table'] + a * 4
        bank = self.bank
        so, ch, plo, phi = (self.rb(h + i, bank) for i in range(4))
        s = self.slots
        if self.v != 1 and s[so] != 0xFF:
            cur = s[(so + 1) & 255] & 3
            self.nr51 &= ~(0x11 << cur) & 255
        s[so] = 0
        s[(so + 1) & 255] = ch
        s[(so + 2) & 255] = plo
        s[(so + 3) & 255] = phi
        if self.v == 3:
            s[(so + 8) & 255] = 0xFF
        if self.v != 1:
            s[(so + 23) & 255] = 0
        return (a + 1) & 255

    def update(self):
        self.slotidx = self.firstslot
        self.claimed = 0
        self.frame = (self.frame + 1) & 255
        for k in range(6 - self.firstslot):
            slot = self.firstslot + k
            self.slotidx = slot
            base = k * self.ss
            w = self.w
            w[:self.ss] = self.slots[base:base + self.ss]
            self.chan = w[CHAN] & 3
            self.regofs = self.chan * 5
            self.chanbits = 0x11 << self.chan
            if self.v == '2b' and not (self.musicon & 0x80) and (slot & 0xFE):
                if not (self.claimed & self.chanbits):
                    self.nr51 &= ~self.chanbits & 255
                continue
            if self.v == 1:
                if w[STEP] == 0:
                    self.start()
                elif w[STEP] == 0xFF:
                    continue
                else:
                    self.active()
            else:
                lo, hi = w[STEP], w[STEPHI]
                if (lo | hi) == 0:
                    self.start()
                elif (lo & hi) == 0xFF:
                    continue
                else:
                    self.active()
            self.claimed |= self.chanbits
            self.slots[base:base + self.ss] = w[:self.ss]
        self.wr(0xFF25, self.nr51)
        if self.lrk:
            self.sync_apply()

    # ------------------------------------------------------------ slot
    def guarded(self, f, *a):
        try:
            return f(*a)
        except Claimed:
            return None

    def active(self):
        w = self.w
        self.guarded(self.vibrato)
        self.guarded(self.soft_env)
        p = (w[ENVPOS] + 1) & 255
        w[ENVPOS] = p if p < w[ENVLEN] else w[ENVLEN]
        if self.v == 3:
            acc = (w[SPEED] & 15) + w[SPDCNT]
            if acc >= 16:
                w[SPDCNT] = acc - 16
                return
            w[SPDCNT] = acc
        else:
            w[SPDCNT] = (w[SPDCNT] - 1) & 255
            if not (w[SPDCNT] & 0x80):
                return
            w[SPDCNT] = w[SPEED] & 15
        self.vol_slide()
        if self.v != 1 and w[VIBCNT]:
            w[VIBCNT] -= 1
        w[DUR] = (w[DUR] - 1) & 255
        if w[DUR]:
            return
        if self.lrk:
            self.sync_mark()
        self.read_events()

    def read_events(self):
        if self.v != 1:
            self.w[VIBCNT] = self.w[VIBDL]
        self.guarded(self.events)

    def start(self):
        w = self.w
        p = w[PTRLO] | (w[PTRHI] << 8)
        b = [self.rb(p + i) for i in range(4)]
        if self.v == 3:
            w[SPDCNT] = 0
        sp = b[0] & 15
        if self.v != 3:
            w[SPDCNT] = sp
        if self.chan == 2:
            if self.v == 1:
                w[SWEEP] = (-b[1]) & 255
            else:
                w[ENVLEN] = b[1]
            w[SPEED] = sp
        else:
            w[SPEED] = ((b[1] & 3) << 6) | sp
        w[VOL] = ((b[2] << 4) | (b[2] >> 4)) & 255
        if self.chan == 2 and self.v != 1:
            self.wr(0xFF1A, 0)
            if self.v == 3:
                if w[SWEEP] == 0xFF:
                    w[SWEEP] = b[3]
                self.wloaded = w[SWEEP]
                ofs = ((w[SWEEP] << 4) | (w[SWEEP] >> 4)) & 255
            else:
                ofs = (b[3] & 3) * 16
            for i in range(16):
                self.wr(0xFF30 + i, self.tb(self.t['wave'] + ofs + i))
        elif self.chan != 2:
            w[SWEEP] = b[3]
        w[LOOP1] = w[LOOP2] = w[ENVSH] = w[SLRATE] = 0
        if self.v != 1:
            w[STEPHI] = 0
        w[PAN] = 0xFF
        w[STEP] = 2
        self.read_events()

    def stepno(self):
        w = self.w
        return w[STEP] | ((w[STEPHI] << 8) if self.v != 1 else 0)

    def setstep(self, n):
        w = self.w
        w[STEP] = n & 255
        if self.v != 1:
            w[STEPHI] = (n >> 8) & 255

    def events(self):
        w = self.w
        while True:
            ptr = w[PTRLO] | (w[PTRHI] << 8)
            st = self.stepno()
            pos = (ptr + st * 2) & 0xFFFF
            self.setstep(st + 1)
            c = self.rb(pos)
            x = self.rb(pos + 1)
            if c >= 0xF0:
                if c == 0xFD:
                    w[MARK] = w[STEP]
                    if self.v != 1:
                        w[MARKHI] = w[STEPHI]
                    continue
                if c == 0xFF:
                    w[STEP] = 0xFF
                    if self.v != 1:
                        w[STEPHI] = 0xFF
                    self.channel_off()
                    return
                continue
            if c >= 0xD0:
                n = c & 15
                rate = n if c < 0xE0 else (-n) & 255
                if self.chan != 2:
                    w[SLRATE] = rate
                    w[SLPER] = w[SLCNT] = x
                continue
            if c >= 0xC0:
                if self.chan != 2 and not (w[VOL] & 15):
                    w[ENVLEN] = x
                    w[ENVSH] = (c & 15) << 4
                continue
            if c >= 0xB0:
                n = c & 15
                if n:
                    k = LOOP1 if x == 0 else LOOP2
                    w[k] = (w[k] - 1) & 255
                    if w[k] == 0:
                        continue
                    if w[k] & 0x80:
                        w[k] = n
                if x:
                    w[STEP] = x
                    if self.v != 1:
                        w[STEPHI] = 0
                else:
                    w[STEP] = w[MARK]
                    if self.v != 1:
                        w[STEPHI] = w[MARKHI]
                continue
            if c >= 0xA0:
                if self.cmd_a(c, x):
                    return
                continue
            self.note(c, x)
            return

    def cmd_a(self, c, x):
        """returns True if the read ends"""
        w = self.w
        v = self.v
        k = c & 15
        if k == 0:
            w[VOL] = ((x << 4) | (x >> 4)) & 255
            if v == 1:
                return False
            if v == 3:
                if self.claimed & self.chanbits:
                    return False
                self.nrx2_v3(0)     # a holds the claim test (0), not the volume
                return False
            self.guarded(self.write_nrx2, w[VOL])
            return False
        if k == 1:
            if v == 3 and self.chan == 2:
                self.wr(0xFF1A, 0)
                w[SWEEP] = x
                if self.claimed & self.chanbits:
                    return False
                self.wloaded = x
                ofs = ((x << 4) | (x >> 4)) & 255
                for i in range(16):
                    self.wr(0xFF30 + i, self.tb(self.t['wave'] + ofs + i))
                return False
            w[SWEEP] = x
            return False
        if k == 2:
            if self.chan == 2:
                if v == 1:
                    w[SWEEP] = (-x) & 255
                else:
                    w[ENVLEN] = x
            else:
                w[SPEED] = (w[SPEED] & 0x3F) | ((x & 3) << 6)
            return False
        if k == 3:
            if x & 0x80:
                w[CHAN] &= 0x0F
            else:
                if v != 1:
                    w[VIBDL] = w[VIBCNT] = ((x & 15) * 2) & 255
                w[CHAN] = (w[CHAN] & 0x0F) | (x & 0x70) | 0x80
            return False
        if k == 5:
            w[PAN] = (((w[PAN] << 4) | (w[PAN] >> 4)) & 255) if x == 1 else x
            return False
        if k == 6:
            self.wr(0xFF24, x)
            return False
        if k == 7 and v != 1:
            w[DUR] = x
            self.set_pan()
            return True
        if k == 0xE and v != 1:
            if v == 3:
                w[SPEED] = (w[SPEED] & 0xEF) | (x & 0x10)
            else:
                w[SPEED] |= x & 0x10
            return False
        if k == 0xF:
            w[SPEED] = (w[SPEED] & 0xF0) | (x & 15)
            if v != 3:
                w[SPDCNT] = x & 15
            return False
        return False

    # ------------------------------------------------------------ notes
    def note(self, c, x):
        w = self.w
        v = self.v
        w[DUR] = x
        if self.chan == 3:
            if v == 1:
                if c >= 0x10:
                    return self.rest()
                n = ((c & 7) + 0x50) if c & 8 else c
                l, h = (n + 0x10) & 255, 0
            else:
                if c == 0x1F:
                    return self.rest()
                l = self.tb(self.t['noise'] + c) if c < 0x10 else c
                h = 0
        else:
            if (c & 15) >= 12:
                return self.rest()
            if v == 1:
                per = F.rdw(self.rom, 1, self.t['period'] + ((c * 2) & 255))
            else:
                e = (c & 15) * 2 + (0x18 if w[SPEED] & 0x10 else 0)
                t = self.tb(self.t['period'] + e) | (self.tb(self.t['period'] + e + 1) << 8)
                t >>= (c >> 4)
                per = (0x800 - t) & 0xFFFF
            l, h = per & 255, per >> 8
        w[ENVPOS] = 0
        if self.claimed & self.chanbits:
            return
        if self.chan == 2:
            if v == 1:
                self.wr(0xFF1A, 0)
            if self.lrk and self.wloaded != w[SWEEP]:      # reload the slot's wave
                self.wloaded = w[SWEEP]
                self.wr(0xFF1A, 0)
                ofs = ((w[SWEEP] << 4) | (w[SWEEP] >> 4)) & 255
                for i in range(16):
                    self.wr(0xFF30 + i, self.tb(self.t['wave'] + ofs + i))
                if getattr(self, 'clobber', True):
                    end = self.t['wave'] + ofs + 16     # the copy leaves hl here: the note's period is lost
                    l, h = end & 255, end >> 8
            self.wr(0xFF1A, 0x80)
        self.guarded(self.write_volume)
        if self.chan == 0:
            self.wreg(0x10, w[SWEEP])
        self.wreg(0x13, l)
        w[FRLO] = 2 if l < 2 else (0xFD if l >= 0xFE else l)
        if self.chan == 2:
            if v == 1:
                self.wreg(0x11, w[SWEEP])     # NR31
                a = (h & 7) | 0xC0
            else:
                self.wr(0xFF1B, 0)
                a = (h & 7) if self.rd_hw(0xFF26) & 4 else (h & 7) | 0x80
        else:
            if self.chan < 2:
                d = w[SPEED] & 0xC0
                if v == 3:
                    d |= 0x3F
                self.wreg(0x11, d)
            a = (h & 7) | 0x80
        w[FRHI] = a
        self.wreg(0x14, a)
        self.set_pan()

    def set_pan(self):
        b = self.chanbits
        self.nr51 = (self.nr51 & ~b & 255) | (self.w[PAN] & b)

    def rest(self):
        w = self.w
        if self.v == 3:
            w[FRLO] = 0
            w[FRHI] = 0x80
            if self.chan != 2:
                if self.claimed & self.chanbits:
                    return
                self.nrx2_v3(0)
            else:
                if self.claimed & self.chanbits:
                    return
                self.wr(0xFF1A, 0)
            return
        self.channel_off()

    def channel_off(self):
        if self.claimed & self.chanbits:
            return
        self.nr51 &= ~self.chanbits & 255

    # ------------------------------------------------------------ volume
    def write_nrx2(self, a):
        """versions 1, 2: NRx2 = a, NRx4 = hFreqHi; 2b checks the claim first"""
        if self.v == '2b':
            self.check()
        if self.v == 3:
            return self.nrx2_v3(a)
        self.wreg(0x12, a)
        self.wreg(0x14, self.w[FRHI])

    def nrx2_v3(self, a):
        b = a if a & 7 else a | 8
        if self.rd_hw(0xFF00 + self.regofs + 0x12) == b:
            return
        self.wreg(0x12, b)
        self.wreg(0x14, self.w[FRHI])

    def write_volume(self):
        w = self.w
        if self.v == 1:
            if self.chan != 2 and w[ENVSH]:
                return self.env_v1()
            return self.write_nrx2(w[VOL])
        if self.chan == 2:
            return self.wreg(0x12, w[VOL])
        if w[ENVSH]:
            return self.env_run()
        return self.write_nrx2(w[VOL])

    def vol_slide(self):
        w = self.w
        if self.chan == 2 or not w[SLRATE]:
            return
        w[SLCNT] = (w[SLCNT] - 1) & 255
        if w[SLCNT]:
            return
        a = ((w[VOL] << 4) | (w[VOL] >> 4)) & 255
        if a >= 0x10:
            return
        b = a & 15
        w[SLCNT] = w[SLPER]
        if not (w[SLRATE] & 0x80):
            w[SLRATE] -= 1
            if b == 15:
                return
            w[VOL] = (w[VOL] + 0x10) & 255
        else:
            w[SLRATE] = (w[SLRATE] + 1) & 255
            if b == 0:
                return
            w[VOL] = (w[VOL] - 0x10) & 255
        self.guarded(self.write_nrx2, w[VOL])

    def vibrato(self):
        w = self.w
        self.check()
        if self.chan == 3:
            return
        if self.v != 1 and w[VIBCNT]:
            return
        if not (w[CHAN] & 0x80):
            return
        e = (w[CHAN] & 0x70) | (self.frame & 15)
        off = self.vib1[e] if self.v == 1 else self.tb(self.t['vib'] + e)
        self.wreg(0x13, (w[FRLO] + off) & 255)

    @staticmethod
    def frac(pos, ln):
        e = 0
        a = pos
        for _ in range(4):
            a = (a * 2) & 255
            bit = 0
            if a >= ln:
                a = (a - ln) & 255
                bit = 1
            e = (e << 1) | bit
        return e

    def soft_env(self):
        w = self.w
        if self.v == 1:
            if not w[ENVSH] or self.chan == 2:
                return
            self.check()
            return self.env_v1()
        self.check()
        if self.v == 3 and not w[FRLO] and not (w[FRHI] & 0x7F):
            return self.nrx2_v3(0)          # rest: keep NRx2 at $08
        if self.chan != 2 and not w[ENVSH]:
            return
        self.env_run()

    def env_v1(self):
        w = self.w
        e = self.frac(w[ENVPOS], w[ENVLEN])
        lvl = self.env1[w[ENVSH] | e]
        a = self.vol1[(((w[VOL] << 4) | (w[VOL] >> 4)) & 15) | lvl]
        self.write_nrx2(a)

    def env_run(self):
        w = self.w
        if not w[ENVLEN]:
            return
        e = self.frac(w[ENVPOS], w[ENVLEN])
        if self.chan == 2:
            a = (((e >> 1) + 2) << 4) & 255
            if a < w[VOL]:
                return
            self.wr(0xFF1C, a & 0x60)
            return
        h = self.tb(self.t['env'] + (w[ENVSH] | e))
        e = (h & 0xF0) | (((w[VOL] << 4) | (w[VOL] >> 4)) & 255)
        e &= 255
        b = 0
        if not (h & 4):
            b = 1
            a = (w[ENVLEN] >> 4) & 15
            if a:
                b = a
                ok = True
                if not (e & 8):
                    b = (b << 1) & 255
                    if not (e & 4):
                        b = (b << 1) & 255
                        if not (e & 2):
                            ok = False
                if not ok or b >= 8:
                    b = 0
        if self.v == 3 and (h & 2):
            b >>= 1
        b = (h & 8) | b
        vt = self.t['vol']
        if h & 1:
            a = self.tb(vt + e) | b
            if self.v == 3:
                return self.nrx2_v3(a)
            if self.rd_hw(0xFF00 + self.regofs + 0x12) == a:
                return
            return self.write_nrx2(a)
        cur = self.rd_hw(0xFF00 + self.regofs + 0x12) & 8
        if (h & 8) == cur:
            return
        a = self.tb(vt + e) | b
        return self.write_nrx2(a)
