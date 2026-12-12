"""Python model of the NMK sound driver, written from the documentation.

Produces the same log as emu_log.py: (update, register, value).
RAM layout is kept where the driver's behaviour depends on it (shared
envelope slots, call stacks in RAM, values carried over between sounds).
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nmkfmt import GAMES, Rom, rompath

# envelope slots: 14 vol/pitch slots + 8 vibrato slots
VOL_SLOT = [0, 2, 2, 5, 7, 9, 9, 12]     # track 2 shares slot 2 with track 1, 6 with 5
PIT_SLOT = [1, 3, 4, 6, 8, 10, 11, 13]
PAN_TRACK = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6, 7, 7]  # track whose pan an env $80 sets
LEN_BANK = [0, 12, 24, 36]
CH_REGS = [0xFF11, 0xFF16, 0xFF1B, 0xFF20]   # NRx1 of each channel


class Slot:
    def __init__(self):
        self.flags = 0      # bit 7 active, bit 6 restart
        self.count = 0
        self.ptr = 0
        self.idx = 0
        self.value = 0
        self.header = 0     # vibrato only


class Track:
    def __init__(self):
        self.flags = 0      # 7 active, 6 start, 5 rest, 4 detune, 3 tie, 2 alt-jump, 1 left, 0 right
        self.flags2 = 0     # 7 pitch env, 6 vibrato, 5 wave reload, 4 trigger
        self.dur = 0
        self.ptr = 0
        self.base = 0
        self.per_lo = 0     # +6 (noise: NR43 low bits)
        self.per_hi = 0     # +7 (noise: note index)
        self.duty = 0       # +8 (ch3: gate frames)
        self.wave = 0
        self.vol = 0
        self.lenbank = 0
        self.loop = 0
        self.sp = 0
        self.gate = 0       # +F ch3 countdown


class Model:
    def __init__(self, key, folder=None):
        self.g = g = GAMES[key]
        self.rom = Rom(rompath(key, folder))
        self.ver = g['version']
        self.log = []
        self.n = -1
        self.ram = {}       # call stacks
        self.tracks = [Track() for _ in range(8)]
        self.slots = [Slot() for _ in range(14)]
        self.vib = [Slot() for _ in range(8)]
        self.detune = [0] * 8
        self.queue = [0xFF] * 16
        self.qr = self.qw = 0
        self.new = {}       # shadow register values, keyed by register address
        self.last = {}
        self.hw = {}        # what the hardware reads back for NR50/NR51/NR52
        self.init()

    # ---------------------------------------------------------------- API
    def w(self, reg, val):
        self.log.append((self.n, reg, val))

    def init(self):
        regs = list(range(0xFF10, 0xFF27))
        if self.ver != 3:
            regs = [r for r in regs if r not in (0xFF15, 0xFF1F)]
        for r in regs:
            self.w(r, 0)
        self.hw = {0xFF24: 0, 0xFF25: 0, 0xFF26: 0}
        for t in self.tracks:
            t.__init__()
        for s in self.slots + self.vib:
            s.__init__()
        for r in list(range(0xFF10, 0xFF15)) + list(range(0xFF16, 0xFF1A)) + \
                list(range(0xFF1B, 0xFF1F)) + list(range(0xFF20, 0xFF24)):
            self.new[r] = 0
            self.last[r] = 0
        self.queue = [0xFF] * 16
        self.qr = self.qw = 0
        if self.ver == 3:
            self.detune = [0] * 8
            self.ram = {}

    def play(self, snd):
        self.queue[self.qw & 15] = snd
        self.qw = (self.qw + 1) & 0xFF

    def update(self):
        self.n += 1
        self.start_sound()
        for i in range(8):
            self.sequence(i)
        for b in range(14):
            self.env_step(b)
        for i in (2, 6):
            t = self.tracks[i]
            if t.flags & 0x80 and t.gate:
                t.gate -= 1
        for i in range(8):
            self.vib_step(i)
        self.output()

    # ---------------------------------------------------------- helpers
    def b(self, a):
        return self.rom.b(a & 0xFFFF)

    def wd(self, a):
        return self.rom.w(a & 0xFFFF)

    def stop_slots(self, i):
        self.slots[VOL_SLOT[i]].flags = 0
        self.slots[PIT_SLOT[i]].flags = 0
        self.vib[i].flags = 0

    # ------------------------------------------------------- sound start
    def start_sound(self):
        s = self.queue[self.qr & 15]
        if s == 0xFF:
            return
        self.queue[self.qr & 15] = 0xFF
        self.qr = (self.qr + 1) & 0xFF
        a = self.wd(self.g['sndtab'] + 2 * s)
        while True:
            i = self.b(a)
            if i == 0xFF:
                return
            t = self.tracks[i]
            t.flags = 0xC0
            t.ptr = self.wd(a + 1)
            a += 3

    # --------------------------------------------------------- sequencer
    def sequence(self, i):
        t = self.tracks[i]
        if t.flags & 0x40:
            t.flags &= ~0x40
            t.dur = 1
            t.sp = self.wd(self.g['stack'] + 2 * i)
            self.stop_slots(i)
            self.detune[i] = 0
        if not t.flags & 0x80:
            return
        t.dur = (t.dur - 1) & 0xFF
        if t.dur:
            return
        t.flags &= 0x97
        self.parse(i)
        ch = i & 3
        if ch == 2:
            t.gate = t.duty
        if t.flags & 0x80 and not t.flags & 0x28:
            if ch != 2:
                self.slots[VOL_SLOT[i]].flags |= 0x40
            if t.flags2 & 0x80:
                self.slots[PIT_SLOT[i]].flags |= 0x40
            if t.flags2 & 0x40:
                self.vib[i].flags |= 0x40

    def parse(self, i):
        t = self.tracks[i]
        ch = i & 3
        g = self.g
        while True:
            p = t.ptr
            a = self.b(p)
            self.on_event(i, p, a)
            if a == 0:
                t.ptr += 1
            elif a < 0xD0:
                t.dur = self.b(g['lengths'] + ((a >> 4) + t.lenbank & 0xFF))
                n = a & 15
                if n == 15:
                    t.flags |= 0x20
                elif ch == 3:
                    t.per_hi = n
                else:
                    n = (n + t.base) & 0xFF
                    d = self.detune[i]
                    n = (n - (d & 0x7F)) & 0xFF if d & 0x80 else (n + d) & 0xFF
                    per = self.wd(g['periods'] + 2 * n)
                    t.per_lo, t.per_hi = per & 0xFF, per >> 8
                if not t.flags & 0x08:
                    t.flags2 |= 0x10
                t.ptr += 1
                return
            elif a < 0xE0:
                t.vol = (a & 15) << 4
                t.ptr += 1
            elif a == 0xE0:
                v, q = self.b(p + 1), self.b(p + 2)
                t.flags2 &= ~0x80
                if q != 0xFF:
                    t.flags2 |= 0x80
                    s = self.slots[PIT_SLOT[i]]
                    s.flags |= 0x80
                    s.ptr = self.wd(g['envtab'] + 2 * q)
                if ch == 2:
                    t.duty = v
                else:
                    s = self.slots[VOL_SLOT[i]]
                    s.flags |= 0x80
                    s.ptr = self.wd(g['envtab'] + 2 * v)
                t.ptr += 3
            elif a == 0xE1:
                q = self.b(p + 1)
                t.flags2 &= ~0x40
                if q != 0xFF:
                    t.flags2 |= 0x40
                    h = self.wd(g['vibtab'] + 2 * q)
                    s = self.vib[i]
                    s.header = self.b(h)
                    s.flags |= 0x80
                    s.ptr = h + 1
                t.ptr += 2
            elif a == 0xE2:
                t.base = self.b(g['octtab'] + self.b(p + 1))
                t.ptr += 2
            elif a in (0xE3, 0xE4, 0xE5, 0xE6, 0xE7, 0xE8):
                if a == 0xE3:
                    t.flags |= 0x08
                elif a == 0xE4:
                    t.flags |= 0x10
                elif a == 0xE5:
                    t.flags &= ~0x10
                elif a == 0xE6:
                    t.flags |= 0x03
                elif a == 0xE7:
                    t.flags = (t.flags & ~0x01) | 0x02
                else:
                    t.flags = (t.flags | 0x01) & ~0x02
                t.ptr += 1
            elif a == 0xE9:
                t.per_lo = self.b(p + 1)
                t.ptr += 2
            elif a == 0xEA:
                self.detune[i] = self.b(p + 1)
                t.ptr += 2
            elif a == 0xEB:
                t.base = (t.base + 12) & 0xFF
                t.ptr += 1
            elif a == 0xEC:
                t.base = (t.base - 12) & 0xFF
                t.ptr += 1
            elif a <= 0xEF:
                t.ptr += 1
            elif a <= 0xF3:
                t.duty = (a & 3) << 6
                t.ptr += 1
            elif a == 0xF4:
                t.wave = self.b(p + 1)
                t.flags2 |= 0x20
                t.ptr += 2
            elif a <= 0xF8:
                t.lenbank = LEN_BANK[a - 0xF5]
                t.ptr += 1
            elif a == 0xF9:
                t.ptr = self.wd(p + 1)
            elif a == 0xFA:
                t.flags ^= 0x04
                t.ptr = self.wd(p + 1) if not t.flags & 0x04 else p + 3
            elif a == 0xFB:
                t.loop = self.b(p + 1)
                t.ptr += 2
            elif a == 0xFC:
                t.loop = (t.loop - 1) & 0xFF
                t.ptr = p + 3 if t.loop == 0 else self.wd(p + 1) + 2
            elif a == 0xFD:
                r = p + 3
                self.ram[t.sp] = r >> 8
                self.ram[t.sp - 1] = r & 0xFF
                t.sp -= 2
                t.ptr = self.wd(p + 1)
            elif a == 0xFE:
                t.ptr = self.ram.get(t.sp + 1, 0) | self.ram.get(t.sp + 2, 0) << 8
                t.sp += 2
            else:  # $FF
                t.flags &= ~0x80
                self.stop_slots(i)
                if i == 2 and self.tracks[6].flags & 0x80:
                    self.tracks[6].flags2 |= 0x20
                return

    def on_event(self, i, p, a):
        """called for every event read (statistics tools override it)"""

    # --------------------------------------------------------- envelopes
    def env_step(self, b):
        s = self.slots[b]
        if s.flags & 0x40:
            s.flags = 0x80
            s.idx = 0
        elif s.flags & 0x80:
            s.count = (s.count - 1) & 0xFF
            if s.count:
                return
        else:
            return
        while True:
            a = s.ptr + s.idx
            v = self.b(a)
            if v == 0xFF:
                s.flags = 0
                s.value = 0
                return
            if v == 0x80:
                t = self.tracks[PAN_TRACK[b]]
                t.flags = (t.flags & 0xFC) | self.b(a + 1)
                s.idx = (s.idx + 2) & 0xFF
                continue
            s.value = v
            s.count = self.b(a + 1)
            s.idx = (s.idx + 2) & 0xFF
            return

    def vib_step(self, i):
        s = self.vib[i]
        if s.flags & 0x40:
            s.idx = 0
            s.flags = 0x80
            if s.header & 0x80:
                s.count = s.header & 0x7F
                s.value = 0
                return
        elif s.flags & 0x80:
            s.count = (s.count - 1) & 0xFF
            if s.count:
                return
        else:
            return
        while True:
            a = s.ptr + s.idx
            v = self.b(a)
            if v == 0xFF:
                s.idx = 0
                s.flags = 0x80
                continue
            s.value = v
            s.count = self.b(a + 1)
            s.idx = (s.idx + 2) & 0xFF
            return

    # ------------------------------------------------------------ output
    def silence(self, ch):
        r = CH_REGS[ch]
        self.new[r + 1] = 0x08
        self.new[r + 3] = 0x80
        self.last[r + 3] = 0

    def output(self):
        self.pan = 0
        for ch in range(4):
            if self.tracks[ch].flags & 0x80:
                self.out(ch)
            elif self.tracks[ch + 4].flags & 0x80:
                self.out(ch + 4)
            else:
                self.silence(ch)
        self.commit()

    def out(self, i):
        t = self.tracks[i]
        ch = i & 3
        r = CH_REGS[ch]
        if ch == 2 and t.flags2 & 0x20:
            t.flags2 &= ~0x20
            self.w(0xFF1A, 0)
            self.w(0xFF1A, 0x80)
            wa = self.g['waves'] + 16 * t.wave
            for k in range(16):
                self.w(0xFF30 + k, self.b(wa + k))
        if t.flags & 0x20:
            self.silence(ch)
        else:
            self.new[r] = t.duty
            if ch != 2:
                e = self.slots[VOL_SLOT[i]].value
                hi = e & 0xF0
                v = (hi if hi < t.vol else t.vol) | (e & 0x0F)
            else:
                v = ((t.vol << 1) | (t.vol >> 7)) & 0xFF if t.gate else 0
            self.new[r + 1] = v
            if v != self.last[r + 1]:
                t.flags2 |= 0x10
            c, hb = t.per_lo, t.per_hi
            if ch != 3:
                def add(c, hb, x):
                    if x & 0x80:
                        c -= x & 7
                        if c < 0:
                            c &= 0xFF
                            hb = (hb - 1) & 0xFF
                    else:
                        c += x
                        if c > 0xFF:
                            c &= 0xFF
                            hb = (hb + 1) & 0xFF
                    return c, hb
                if t.flags2 & 0x80:
                    c, hb = add(c, hb, self.slots[PIT_SLOT[i]].value)
                if t.flags2 & 0x40:
                    c, hb = add(c, hb, self.vib[i].value)
                if t.flags & 0x10:
                    if self.ver == 1:
                        x = hb if hb else 1
                    else:
                        x = (8 - hb) & 0xFF
                    c -= x & 7
                    if c < 0:
                        c &= 0xFF
                        hb = (hb - 1) & 0xFF
            else:
                def clamp(n, x):
                    if x & 0x80:
                        n -= x & 0x7F
                        return 0 if n < 0 else n
                    n += x
                    return 13 if n > 0xFF or n >= 14 else n
                if t.flags2 & 0x80:
                    hb = clamp(hb, self.slots[PIT_SLOT[i]].value)
                if t.flags2 & 0x40:
                    hb = clamp(hb, self.vib[i].value)
                c = self.b(self.g['noisetab'] + hb) | c
                hb = 0
            self.new[r + 2] = c
            if t.flags2 & 0x10:
                t.flags2 &= ~0x10
                hb |= 0x80
            self.new[r + 3] = hb
            self.last[r + 3] &= 0x7F
        bits = (1 if t.flags & 1 else 0) | (0x10 if t.flags & 2 else 0)
        self.pan |= bits << ch

    def commit(self):
        powered = self.hw[0xFF26] & 0x80   # writes are ignored while the APU is off
        if self.pan != self.hw[0xFF25]:
            if powered:
                self.hw[0xFF25] = self.pan
            self.w(0xFF25, self.pan)
        if self.hw[0xFF24] != 0xFF:
            if powered:
                self.hw[0xFF24] = 0xFF
            self.w(0xFF24, 0xFF)
        if not self.hw[0xFF26] & 0x80:
            self.hw[0xFF26] = 0x80
            self.w(0xFF26, 'on')

        def copy(regs):
            for r in regs:
                if self.new[r] != self.last[r]:
                    self.last[r] = self.new[r]
                    self.w(r, self.new[r])
        copy(range(0xFF10, 0xFF15))
        copy(range(0xFF16, 0xFF1A))
        if self.new[0xFF1E] != self.last[0xFF1E]:
            self.w(0xFF1A, 0)
            self.w(0xFF1A, 0x80)
        copy(range(0xFF1B, 0xFF1F))
        copy(range(0xFF20, 0xFF24))

    def run(self, updates, sched=None):
        sched = sched or {}
        while self.n + 1 < updates:
            s = sched.get(self.n + 1)
            if s is not None:
                self.play(s)
            self.update()
        return [e for e in self.log if e[0] < updates]
