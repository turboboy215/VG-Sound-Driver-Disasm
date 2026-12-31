"""Python model of the version 4 TOSE driver (Bakuchou Retrieve Master, Sanrio Timenet,
Gurander Musashi RV), written from the documentation.

Driver RAM is kept as a 64 KB byte array in the game's own layout, so headers that
point anywhere write where the original would.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F

BRM_FIELDS = dict(steplo=0, stephi=1, chan=2, ptrlo=3, ptrhi=4, bank=5, speed=6, acc=7, vol=8, dur=9,
                  sweep=10, unk=11, branch=12, envsh=13, envlen=14, envpos=15, slrate=16, slper=17,
                  slcnt=18, frlo=19, frhi=20, pan=22, vibdl=23, vibcnt=24, envtab=25)
GMR_FIELDS = dict(steplo=0, chan=1, ptrlo=2, ptrhi=3, bank=4, speed=5, acc=6, vol=7, dur=8,
                  sweep=9, unk=10, branch=11, envsh=12, envlen=13, envpos=14, slrate=15, slper=16,
                  slcnt=17, frlo=18, frhi=19, pan=21, vibdl=22, vibcnt=23, envtab=24, loops=25, stephi=37)

MGS_FIELDS = dict(BRM_FIELDS, echov=21, echoc=26, echo=27)
ATL_FIELDS = dict(MGS_FIELDS, callcnt=28, retlo=29, rethi=30)
DWM_FIELDS = dict(steplo=0, chan=1, ptrlo=2, ptrhi=3, bank=4, speed=5, acc=6, vol=7, dur=8, sweep=9,
                  unk=10, branch=11, loop1=10, loop2=11, envsh=12, envlen=13, envpos=14, slrate=15, slper=16,
                  slcnt=17, frlo=18, frhi=19, marklo=20, pan=21, vibdl=22, vibcnt=23, envtab=24, stephi=25)

G_NAMES = ['claimed', 'nr51', 'chan', 'bits', 'bits2', 'regofs', 'frame', 'slotidx', 'soundid']
G_NAMES2 = ['syncmask', 'syncspeed', 'syncdone', 'firstslot', 'savednr51', 'wloaded', 'branchg', 'reload']

CFG4 = {
    'BRM': dict(slots=0xDC00, size=27, work=0xFFD8, F=BRM_FIELDS, loops=0xDCA2,
                g1=0xDCEA, g2=0xDCF4,
                wave=0x31DC, envptr=0x338C, period=0x3CA9, vol=0x3CD9, vib=0x3DD9, noise=0x3A1B,
                loopmode='up', vibmode=15, acc_start=True, af_acc=True, a1_nr30_first=False,
                reload='end', sync_ofs=5, wavecopy_c=True),
    'STK': dict(slots=0xC200, size=27, work=0xFFD8, F=BRM_FIELDS, loops=0xC2A2,
                g1=0xFFF3, g2=0xC2EA,
                wave=0x30F2, envptr=0x32A2, period=0x2E97, vol=0x2EC7, vib=0x2FC7, noise=0x2C1F,
                loopmode='up', vibmode=15, acc_start=False, af_acc=False, a1_nr30_first=True,
                reload='note', sync_ofs=5, wavecopy_c=True),
    'HKB': dict(base='BRM', slots=0xDC00, size=27, work=0xFFD8, F=BRM_FIELDS, loops=0xDCA2,
                g1=0xDCEA, g2=0xDCF4,
                wave=0x13F4, envptr=0x14D4, period=0x1198, vol=0x11C8, vib=0x12C8, noise=0x0EF4,
                loopmode='up', vibmode=15, acc_start=True, af_acc=True, a1_nr30_first=False,
                reload='end', sync_ofs=6, wavecopy_c=True, nr51_claimed=True, clearlen=True),
    'LK2': dict(base='BRM', slots=0xDD00, size=27, work=0xFFD8, F=BRM_FIELDS, loops=0xDDA2,
                g1=0xDDEA, g2=0xDDF4,
                wave=0x3714, envptr=0x38C4, period=0x34AF, vol=0x34DF, vib=0x35DF, noise=0x320B,
                loopmode='up', vibmode=15, acc_start=True, af_acc=True, a1_nr30_first=False,
                reload='end', sync_ofs=6, wavecopy_c=True, nr51_claimed=True, clearlen=True),
    'MGS': dict(base='BRM', slots=0xDC00, size=28, work=0xFFD8, F=MGS_FIELDS, loops=0xDCA8,
                g1=0xDCF0, g2=0xDCFB,
                wave=0x27C3, envptr=0x2973, period=0x2513, vol=0x2543, vib=0x2643, noise=0x2259,
                loopmode='up', vibmode=15, acc_start=True, af_acc=True, a1_nr30_first=False,
                reload='end', sync_ofs=6, wavecopy_c=True, nr51_claimed=True, clearlen=True,
                id16=0xDD08, echo=True, a9ext=True, endflag=0xC0D7),
    'MAR': dict(base='BRM', slots=0xC680, size=32, work=0xFFD8, F=ATL_FIELDS, loops=0xC740,
                g1=0xC788, g2=0xC792,
                waveptr=0x2AAC, envptr=0x2BAE, period=0x27F5, vol=0x2825, vib=0x2925, noise=0x253A,
                loopmode='up', vibmode=15, acc_start=True, af_acc=True, a1_nr30_first=False,
                reload='end', sync_ofs=6, wavecopy_c=True, nr51_claimed=True, clearlen=True,
                echo=True, a9ext=True, calls=True, busy=0xC79A),
    'TOP': dict(base='BRM', slots=0xDE80, size=32, work=0xFFD8, F=ATL_FIELDS, loops=0xDF40,
                g1=0xDF88, g2=0xDF92,
                waveptr=0x21C7, envptr=0x22C9, period=0x1EF3, vol=0x1F23, vib=0x2023, noise=0x1C38,
                loopmode='up', vibmode=15, acc_start=True, af_acc=True, a1_nr30_first=False,
                reload='end', sync_ofs=6, wavecopy_c=True, nr51_claimed=True, clearlen=True,
                echo=True, a9ext=True, calls=True),
    'DWM': dict(base='DWM', slots=0xDD80, size=26, work=0xFFE4, F=DWM_FIELDS, loops=None,
                g1=0xDE1C, g2=0xDE26,
                wave=0x316E, envptr=0x326E, period=0x3A53, vol=0x3A83, vib=0x3B83, noise=0x37C5,
                loopmode='v3', vibmode=8, acc_start=False, af_acc=False, a1_nr30_first=True,
                reload=None, sync_ofs=4, wavecopy_c=False, idram=True, markhi=0xFFFE),
    'GMR': dict(slots=0xD500, size=38, work=0xFFC7, F=GMR_FIELDS, loops=None,
                g1=0xD5E4, g2=0xD5EE,
                wave=0x2B7A, envptr=0x2C4A, period=0x299C, vol=0x29CC, vib=0x2ACC, noise=0x270E,
                loopmode='down', vibmode=8, acc_start=False, af_acc=False, a1_nr30_first=True,
                reload='note', sync_ofs=5, wavecopy_c=False),
}

CFG4['ELI'] = dict(CFG4['MAR'])


class Claimed(Exception):
    pass


class Model4:
    def __init__(self, game, rom=None):
        self.game = game
        self.base = CFG4[game].get('base', game)
        self.rom = rom or F.load(game)
        c = CFG4[game]
        self.c = c
        self.f = c['F']
        self.ss = c['size']
        self.m = bytearray(0x10000)
        self.G = {n: c['g1'] + i for i, n in enumerate(G_NAMES)}
        self.G.update({n: c['g2'] + i for i, n in enumerate(G_NAMES2)})
        self.log = []
        self.step_no = 0
        self.hw = {}
        self.ch3on = False
        self.banktab = F.BANKTABLES[game]
        self.mapped = self.banktab[0][2]

    # ------------------------------------------------------------ memory
    def g(self, n):
        return self.m[self.G[n]]

    def sg(self, n, v):
        self.m[self.G[n]] = v & 255

    def w(self, n):
        return self.m[self.c['work'] + self.f[n]]

    def sw(self, n, v):
        self.m[self.c['work'] + self.f[n]] = v & 255

    def tb(self, a):
        return self.rom[a]

    def rb(self, a):                     # stream byte, slot bank mapped
        return F.rd(self.rom, self.mapped, a)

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
        if reg == 0xFF1C:
            v |= 0x9F
        elif reg in (0xFF11, 0xFF16):        # NRx1 reads back the duty, length bits set
            v = (v & 0xC0) | 0x3F
        elif reg in (0xFF1B, 0xFF20):        # NR31, NR41 are write-only
            v = 0xFF
        return v

    def clear_len(self):                     # HKB, LK2: NRx1 = NRx1 & $C0 after each trigger
        if self.c.get('clearlen'):
            r = 0xFF00 + ((self.g('regofs') + 0x11) & 255)
            self.wr(r, self.rd_hw(r) & 0xC0)

    def wreg(self, c, a):
        self.wr(0xFF00 + ((self.g('regofs') + c) & 255), a)

    def claimed(self):
        return self.g('claimed') & self.g('bits')

    def check(self):
        if self.claimed():
            raise Claimed()

    def guarded(self, f, *a):
        try:
            return f(*a)
        except Claimed:
            return None

    def stepno(self):
        return self.w('steplo') | (self.w('stephi') << 8)

    def setstep(self, n):
        self.sw('steplo', n)
        self.sw('stephi', n >> 8)

    @staticmethod
    def swap(x):
        return ((x << 4) | (x >> 4)) & 255

    # ------------------------------------------------------------ interface
    def init(self, a=0):
        self.setsync(0, 0)
        self.wr(0xFF26, 0x80)
        self.wr(0xFF25, 0)
        self.sg('nr51', 0)
        self.wr(0xFF24, 0x77)
        for s in range(6):
            b = self.c['slots'] + s * self.ss
            self.m[b + self.f['steplo']] = 0xFF
            self.m[b + self.f['stephi']] = 0xFF
        if self.c['loops'] is not None:
            for i in range(0x48):
                self.m[self.c['loops'] + i] = 0
        self.sg('firstslot', 0)
        if self.base == 'BRM':
            self.sg('reload', 0)

    def setsync(self, b, c=0):
        self.sg('syncmask', b)
        self.sg('syncspeed', c)
        self.sg('syncdone', 0)

    def pause(self, a=0):
        self.sg('firstslot', 4)
        self.sg('nr51', 0)

    def resume(self, a=0):
        self.sg('firstslot', 0)
        if self.base != 'DWM':
            self.sg('nr51', self.g('savednr51'))

    def play4(self, a):
        for i in range(4):
            a = self.play(a)
        return a

    def play(self, a):
        id16 = self.c.get('id16')
        a &= 0xFFFF if id16 else 255
        self.sg('soundid', a)
        if id16:                             # MGS: 16-bit id, the game writes it to wSoundReq
            self.m[self.G['soundid'] + 1] = a >> 8
        ent = None
        for first, tab, bank in self.banktab:
            if a >= first:
                ent = (first, tab, bank)
            else:
                break
        first, tab, bank = ent
        saved = self.mapped
        self.mapped = bank
        h = (tab + ((a - first) & (0x3FFF if id16 else 255)) * 4) & 0xFFFF
        so, ch, plo, phi = (self.rb(h + i) for i in range(4))
        base = self.c['slots'] + so
        if self.m[base] != 0xFF:
            cur = self.m[base + (2 if self.c.get('realchan') else 1)] & 3   # BRM/STK: byte 1 is the step high byte
            self.sg('nr51', self.g('nr51') & (~(0x11 << cur) & 255))
        f = self.f
        if self.base == 'DWM':
            self.m[base] = 0
            self.m[base + 1] = ch
            self.m[base + 2] = plo
            self.m[base + 3] = phi
            self.m[base + 4] = F.rd(self.rom, bank, 0x4000)
            self.m[base + 9] = 0xFF
            self.m[base + 25] = 0
            self.mapped = saved
            self.sg('soundid', a + 1)
            return (a + 1) & 255
        if self.base == 'GMR':
            self.m[base] = 0
            self.m[base + 1] = ch
            self.m[base + 2] = plo
            self.m[base + 3] = phi
            self.m[base + 4] = F.rd(self.rom, bank, 0x4000)
            self.m[base + 9] = 0xFF
            for o in (24, 25, 28, 31, 34):
                self.m[base + o] = 0
            self.m[base + 37] = 0
        else:
            self.m[base] = 0
            self.m[base + 1] = 0
            self.m[base + 2] = ch
            self.m[base + 3] = plo
            self.m[base + 4] = phi
            self.m[base + 5] = F.rd(self.rom, bank, 0x4000)
            self.m[base + 10] = 0xFF
            self.m[base + 25] = 0
            if self.c.get('echo'):           # MGS: echo off
                self.m[base + 26] = self.m[base + 27] = self.m[base + 21] = 0
            if self.c.get('calls') and not self.c.get('call_keep'):   # MAR, ELI, TOP: no call running
                for o in (28, 29, 30, 31):
                    self.m[base + o] = 0
        self.mapped = saved
        if id16:
            n = (a + 1) & 0xFFFF
            self.m[id16] = n & 255
            self.m[id16 + 1] = n >> 8
            return n
        return (a + 1) & 255

    def update(self, a=0):
        b = self.c.get('busy')
        if b and (self.m[b] or self.m[b + 1]):   # MAR, ELI: SoundPlay or SoundUpdate is running
            return
        saved = self.mapped
        first = self.g('firstslot')
        self.sg('slotidx', first)
        self.sg('claimed', 0)
        self.sg('frame', self.g('frame') + 1)
        k = 0
        while True:
            base = self.c['slots'] + k * self.ss
            self.slot(base)
            k += 1
            self.sg('slotidx', self.g('slotidx') + 1)
            if self.g('slotidx') >= 6:
                break
        if self.c.get('nr51_claimed'):          # HKB, LK2: channels no running slot holds leave NR51
            self.sg('nr51', self.g('nr51') & self.g('claimed'))
        self.wr(0xFF25, self.g('nr51'))
        self.mapped = saved
        self.sync_apply()

    def sync_mark(self):
        self.sg('syncdone', self.g('syncdone') | ((1 << self.g('slotidx')) & 255))

    def sync_apply(self):
        mask = self.g('syncmask')
        if (self.g('syncdone') & mask) == mask:
            a = mask
            hl = self.c['slots'] + self.c['sync_ofs']
            sp = self.g('syncspeed') & 15
            while True:
                cbit = a & 1
                a >>= 1
                self.sg('syncdone', a)
                if cbit:
                    self.m[hl] = (self.m[hl] & 0xF0) | sp
                hl = (hl + self.ss) & 0xFFFF
                if not a:
                    break
            self.sg('syncmask', 0)
        self.sg('syncdone', 0)

    # ------------------------------------------------------------ slot
    def slot(self, base):
        c = self.c
        m = self.m
        gmr = self.base in ('GMR', 'DWM')
        if not gmr:
            if (m[base] & m[base + 1]) == 0xFF:
                return
        W = c['work']
        m[W:W + self.ss] = m[base:base + self.ss]
        self.mapped = self.w('bank')
        ch = self.w('chan') & 3
        self.sg('chan', ch)
        self.sg('regofs', ch * 5)
        self.sg('bits', 0x11 << ch)
        self.sg('bits2', 0x11 << ch)
        lo, hi = self.w('steplo'), self.w('stephi')
        if (lo | hi) == 0:
            self.start()
            if c['reload'] == 'end':
                self.reload_end()
        else:
            if gmr and (lo & hi) == 0xFF:
                return
            self.active()
        self.sg('claimed', self.g('claimed') | self.g('bits'))
        m[base:base + self.ss] = m[W:W + self.ss]

    def active(self):
        c = self.c
        self.guarded(self.vibrato)
        self.guarded(self.soft_env)
        p = (self.w('envpos') + 1) & 255
        self.sw('envpos', p if p < self.w('envlen') else self.w('envlen'))
        acc = (self.w('speed') & 15) + self.w('acc')
        if acc >= 16:
            self.sw('acc', acc - 16)
            if c['reload'] == 'end':
                self.reload_end()
            return
        self.sw('acc', acc)
        self.vol_slide()
        if self.w('vibcnt'):
            self.sw('vibcnt', self.w('vibcnt') - 1)
        if c.get('echo') and self.echo_tick():
            if c['reload'] == 'end':
                self.reload_end()
            return
        if not c.get('echo'):
            self.sw('dur', self.w('dur') - 1)
        if self.w('dur'):
            if c['reload'] == 'end':
                self.reload_end()
            elif c['reload'] == 'note':
                self.reload_note_check()
            return
        if c['reload'] == 'note':
            ch = (self.w('chan') & 3) if self.c.get('chan_low') else self.w('chan')
            if ch == 2 and not (self.g('slotidx') & 0xFE):
                self.sg('reload', 0xFF)
        self.sync_mark()
        self.sw('vibcnt', self.w('vibdl'))
        self.guarded(self.events)
        if c['reload'] == 'end':
            self.reload_end()

    def echo_tick(self):
        """MGS: True = no events this tick (note going on, or the echo part)"""
        gate = self.w('echo') & 0xF0
        d = self.w('dur')
        if d:
            d = (d - 1) & 255
            self.sw('dur', d)
            return bool(d) or bool(gate)
        if not gate:
            return False
        n = (self.w('echoc') - 1) & 255
        self.sw('echoc', n)
        if n:
            if n == ((self.w('echo') & 15) - 1) & 255:
                self.echo_vol()
                self.nrx2(self.w('vol'))
            return True
        self.sw('vol', (self.w('echov') & 0xF0) | (self.w('vol') & 15))
        return False

    def echo_vol(self):
        d = (self.w('echov') & 15) + 1
        e = (self.w('vol') >> 4) + 1
        c = ((d * e) >> 4) & 255
        if c == 0:
            c = 1
        c = self.swap(c)
        v = self.w('vol')
        self.sw('echov', (self.w('echov') & 15) | (v & 0xF0))
        self.sw('vol', (v & 15) | c)

    def wave_table(self):
        if 'waveptr' not in self.c:
            return self.c['wave']
        p = self.c['waveptr'] + (self.w('envtab') >> 4) * 2      # MAR, ELI, TOP: $A8 high nibble
        return self.tb(p) | (self.tb(p + 1) << 8)

    def copy_wave(self, n):
        ofs = self.swap(n)
        for i in range(16):
            self.wr(0xFF30 + i, self.tb(self.wave_table() + ofs + i))

    def reload_end(self):             # BRM: after a sound effect on the wave channel ended
        if not self.g('reload'):
            return
        if self.g('chan') != 2 or self.g('slotidx') < 2 or self.claimed():
            return
        if self.g('wloaded') == self.w('sweep'):
            return
        self.sg('wloaded', self.w('sweep'))
        self.sg('reload', 0)
        self.wr(0xFF1A, 0)
        self.copy_wave(self.w('sweep'))
        self.wr(0xFF1A, 0x80)

    def reload_note_check(self):      # STK, GMR
        if not self.g('reload'):
            return
        if self.w('chan') != 2 or not (self.g('slotidx') & 0xFE):
            return
        if self.g('wloaded') == self.w('sweep'):
            return
        self.sg('wloaded', self.w('sweep'))
        self.sg('reload', 0)
        self.copy_wave(self.w('sweep'))

    def start(self):
        c = self.c
        p = self.w('ptrlo') | (self.w('ptrhi') << 8)
        b = [self.rb(p + i) for i in range(4)]
        sp = b[0] & 15
        self.sw('acc', sp if c['acc_start'] else 0)
        if self.g('chan') == 2:
            self.sw('envlen', b[1])
            self.sw('speed', sp)
        else:
            self.sw('speed', ((b[1] & 3) << 6) | sp)
        self.sw('vol', self.swap(b[2]))
        if self.g('chan') == 2:
            self.wr(0xFF1A, 0)
            if self.w('sweep') == 0xFF:
                self.sw('sweep', b[3])
            self.sg('wloaded', self.w('sweep'))
            self.copy_wave(self.w('sweep'))
        else:
            self.sw('sweep', b[3])
        for n in ('unk', 'branch', 'envsh', 'slrate', 'stephi'):   # DWM: unk, branch = the loop counters
            self.sw(n, 0)
        self.sw('pan', 0xFF)
        self.sw('steplo', 2)
        self.sw('vibcnt', self.w('vibdl'))
        self.guarded(self.events)

    # ------------------------------------------------------------ events
    def rec(self, x):
        """loop record of mark x & 15"""
        if self.c['loops'] is None:
            return (self.c['work'] + self.f['loops'] + (x & 15) * 3) & 0xFFFF
        a = (self.g('slotidx') * 12 + (x & 15) * 3) & 255
        return (self.c['loops'] + a) & 0xFFFF

    def events(self):
        m = self.m
        while True:
            ptr = self.w('ptrlo') | (self.w('ptrhi') << 8)
            st = self.stepno()
            pos = (ptr + st * 2) & 0xFFFF
            self.setstep(st + 1)
            c = self.rb(pos)
            x = self.rb(pos + 1)
            if self.base == 'DWM' and c >= 0xB0 and (c >= 0xF0 or c < 0xC0):
                r = self.dwm_flow(c, x, pos)
                if r:
                    return
                continue
            if c >= 0xF0:
                if c == 0xFD:
                    r = self.rec(x)
                    if self.base == 'GMR':
                        m[r + 1] = self.w('steplo')
                        m[r + 2] = self.w('stephi')
                    else:
                        m[r] = 0
                        m[r + 1] = self.w('steplo')
                        m[r + 2] = self.w('stephi')
                    continue
                if c == 0xFF:
                    self.setstep(0xFFFF)
                    if self.c['reload'] == 'end' and self.g('chan') == 2 and self.g('slotidx') < 2:
                        self.sg('reload', 0xFF)
                    self.channel_off()
                    if self.c.get('endflag'):
                        m[self.c['endflag']] = 0
                    return
                continue
            if c >= 0xD0:
                n = c & 15
                rate = n if c < 0xE0 else (-n) & 255
                if self.g('chan') != 2:
                    self.sw('slrate', rate)
                    self.sw('slper', x)
                    self.sw('slcnt', x)
                continue
            if c >= 0xC0:
                if self.g('chan') != 2 and not (self.w('vol') & 15):
                    self.sw('envlen', x)
                    self.sw('envsh', (c & 15) << 4)
                continue
            if c >= 0xB0:
                n = c & 15
                if self.base == 'GMR':
                    if n:
                        r = self.rec(x)
                        cnt = m[r]
                        if cnt == 0:
                            cnt = (n + 1) & 255
                            m[r] = cnt
                        cnt = (cnt - 1) & 255
                        m[r] = cnt
                        if cnt:
                            self.setstep(m[r + 1] | (m[r + 2] << 8))
                        continue
                    if (x & 0xF0) == 0xF0:
                        r = self.rec(x)
                        self.setstep(m[r + 1] | (m[r + 2] << 8))
                    else:
                        m[self.rec(x >> 4)] = x & 15
                    continue
                if n:
                    r = self.rec(x)
                    m[r] = (m[r] + 1) & 255
                    if m[r] < ((n + 1) & 255):
                        self.setstep(m[r + 1] | (m[r + 2] << 8))
                    continue
                if (x & 0xF0) == 0xF0:
                    r = self.rec(x)
                    self.setstep(m[r + 1] | (m[r + 2] << 8))
                continue
            if c >= 0xA0:
                r = self.cmd_a(c, x, pos + 2)
                if r:
                    return
                continue
            self.note(c, x)
            return

    def dwm_flow(self, c, x, pos):
        """DWM: $FD mark, $FF end, $Bn loops (two counters, long jumps with $FC)"""
        m = self.m
        if c >= 0xF0:
            if c == 0xFD:
                self.sw('marklo', self.w('steplo'))
                m[self.c['markhi']] = self.w('stephi')      # outside the slot (shared by all slots)
            elif c == 0xFF:
                self.setstep(0xFFFF)
                self.channel_off()
                return True
            return False
        n = c & 15
        if n:
            k = 'loop1' if x == 0 else 'loop2'
            v = (self.w(k) - 1) & 255
            self.sw(k, v)
            if v == 0:
                if k == 'loop2':                          # skip the next event (low byte only)
                    self.sw('steplo', self.w('steplo') + 1)
                return False
            if v & 0x80:
                self.sw(k, n)
        if x == 0xFC:
            self.setstep(self.rb(pos + 2) | (self.rb(pos + 3) << 8))
        else:
            self.sw('steplo', self.w('marklo'))
            self.sw('stephi', m[self.c['markhi']])
        return False

    def cmd_a(self, c, x, nxt):
        k = c & 15
        ch = self.g('chan')
        cf = self.c
        if k == 0:
            self.sw('vol', self.swap(x))
            if not self.claimed():
                self.nrx2(0)              # a = 0 here (bug)
            return False
        if k == 1:
            if ch != 2:
                self.sw('sweep', x)
                return False
            if cf['a1_nr30_first']:
                self.wr(0xFF1A, 0)
            self.sw('sweep', x)
            if self.claimed():
                return False
            if not cf['a1_nr30_first']:
                self.wr(0xFF1A, 0)
            self.sg('wloaded', x)
            self.copy_wave(x)
            return False
        if k == 2:
            if ch == 2:
                self.sw('envlen', x)
            else:
                self.sw('speed', (self.w('speed') & 0x3F) | ((x & 3) << 6))
            return False
        if k == 3:
            if cf['vibmode'] == 15:
                if x == 0xFE:
                    self.sw('chan', self.w('chan') & 0x0F)
                else:
                    self.sw('vibdl', (x & 15) * 2)
                    self.sw('vibcnt', (x & 15) * 2)
                    self.sw('chan', (self.w('chan') & 0x0F) | ((x + 0x10) & 0xF0))
            else:
                if x & 0x80:
                    self.sw('chan', self.w('chan') & 0x0F)
                else:
                    self.sw('vibdl', (x & 15) * 2)
                    self.sw('vibcnt', (x & 15) * 2)
                    self.sw('chan', (self.w('chan') & 0x0F) | (x & 0x70) | 0x80)
            return False
        if k == 5:
            self.sw('pan', self.swap(self.w('pan')) if x == 1 else x)
            return False
        if k == 6:
            self.wr(0xFF24, x)
            return False
        if k == 7:
            self.sw('dur', x)
            self.set_pan()
            return True
        if k == 8:
            self.sw('envtab', x)
            return False
        if k == 9 and self.base != 'DWM':
            gb = self.G['branchg']
            if x == 0xF0:
                self.sw('branch', self.w('branch') + 1)
            elif x == 0xF1:
                self.sw('branch', self.w('branch') - 1)
            elif cf.get('a9ext') and x in (0xF2, 0xF3):
                self.m[gb] = (self.m[gb] + (1 if x == 0xF2 else -1)) & 255
            elif cf.get('a9ext') and x >= 0x80 and x not in (0xFE, 0xFF):
                self.m[gb] = x - 0x80
            elif x in (0xFE, 0xFF):
                i = self.g('branchg') if x == 0xFE else self.w('branch')
                a = (nxt + ((i << 1) & 255)) & 0xFFFF
                self.setstep(self.rb(a) | (self.rb(a + 1) << 8))
            else:
                self.sw('branch', x)
            return False
        if k == 0xA and cf.get('echo'):
            if x & 0xF0:
                n = x >> 4
                self.sw('echoc', n)
                self.sw('echo', n | 0xF0)
                self.sw('echov', (self.w('echov') & 0xF0) | (x & 15))
            else:
                self.sw('echoc', 0)
                self.sw('echov', 0)
                self.sw('echo', 0)
            return False
        if k == 0xC and cf.get('calls'):           # play the part at a byte offset x times
            n = self.w('callcnt')
            if n == 1 or (n and self.c.get('call_once')):
                self.sw('callcnt', 0)
                self.setstep(self.stepno() + 1)    # skip the word
                return False
            self.sw('callcnt', x if n == 0 else n - 1)
            r = (self.stepno() - 1) & 0xFFFF
            self.sw('retlo', r)
            self.sw('rethi', r >> 8)
            self.setstep((self.rb(nxt) | (self.rb(nxt + 1) << 8)) >> 1)
            return False
        if k == 0xD and cf.get('calls'):           # end of the part: back to the $AC event
            self.setstep(self.w('retlo') | (self.w('rethi') << 8))
            return False
        if k == 0xE:
            self.sw('speed', (self.w('speed') & 0xEF) | (x & 0x10))
            return False
        if k == 0xF:
            self.sw('speed', (self.w('speed') & 0xF0) | (x & 15))
            if cf['af_acc']:
                self.sw('acc', x & 15)
            return False
        return False

    # ------------------------------------------------------------ notes
    def note(self, c, x):
        if self.c.get('echo') and self.w('echo') & 0xF0:
            n = self.w('echo') & 15
            self.sw('echoc', n)
            self.sw('dur', x if self.c.get('echo_noshort') else x - n)
        else:
            self.sw('dur', x)
        ch = self.g('chan')
        if ch == 3:
            if c == 0x1F:
                return self.rest()
            l = self.tb(self.c['noise'] + c) if c < 0x10 else c
            h = 0
        else:
            if (c & 15) >= 12:
                return self.rest()
            e = (c & 15) * 2 + (0x18 if self.w('speed') & 0x10 else 0)
            t = self.tb(self.c['period'] + e) | (self.tb(self.c['period'] + e + 1) << 8)
            t >>= (c >> 4)
            per = (0x800 - t) & 0xFFFF
            l, h = per & 255, per >> 8
        self.sw('envpos', 0)
        if self.claimed():
            return
        if ch == 2:
            if self.g('wloaded') != self.w('sweep'):
                self.sg('wloaded', self.w('sweep'))
                self.wr(0xFF1A, 0)
                self.copy_wave(self.w('sweep'))
                if self.c.get('clobber', True):
                    end = self.wave_table() + self.swap(self.w('sweep')) + 16   # hl after the copy (bug)
                    l, h = end & 255, (end >> 8) & 255
            self.wr(0xFF1A, 0x80)
        self.guarded(self.write_volume)
        if ch == 0:
            self.wreg(0x10, self.w('sweep'))
        self.wreg(0x13, l)
        self.sw('frlo', 2 if l < 2 else (0xFD if l >= 0xFE else l))
        if ch == 2:
            self.wr(0xFF1B, 0)
            a = (h & 7) if self.rd_hw(0xFF26) & 4 else (h & 7) | 0x80
        else:
            if ch < 2:
                self.wreg(0x11, (self.w('speed') & 0xC0) | 0x3F)
            a = (h & 7) | 0x80
        self.sw('frhi', a)
        self.wreg(0x14, a)
        self.clear_len()
        self.set_pan()

    def set_pan(self):
        b = self.g('bits2')
        self.sg('nr51', (self.g('nr51') & ~b & 255) | (self.w('pan') & b))

    def rest(self):
        self.sw('frlo', 0)
        self.sw('frhi', 0x80)
        if self.g('chan') != 2:
            if self.claimed():
                return
            self.nrx2(0)
        else:
            if self.claimed():
                return
            self.wr(0xFF1A, 0)

    def channel_off(self):
        if self.claimed():
            return
        self.sg('nr51', self.g('nr51') & ~self.g('bits') & 255)

    def nrx2(self, a):
        b = a if a & 7 else a | 8
        if self.rd_hw(0xFF00 + self.g('regofs') + 0x12) == b:
            return
        self.wreg(0x12, b)
        self.wreg(0x14, self.w('frhi'))
        self.clear_len()

    def write_volume(self):
        if self.g('chan') == 2:
            return self.wreg(0x12, self.w('vol'))
        if self.w('envsh'):
            return self.env_run()
        return self.nrx2(self.w('vol'))

    def vol_slide(self):
        if self.g('chan') == 2 or not self.w('slrate'):
            return
        self.sw('slcnt', self.w('slcnt') - 1)
        if self.w('slcnt'):
            return
        a = self.swap(self.w('vol'))
        if a >= 0x10:
            return
        b = a & 15
        self.sw('slcnt', self.w('slper'))
        r = self.w('slrate')
        if not (r & 0x80):
            self.sw('slrate', r - 1)
            if b == 15:
                return
            self.sw('vol', self.w('vol') + 0x10)
        else:
            self.sw('slrate', r + 1)
            if b == 0:
                return
            self.sw('vol', self.w('vol') - 0x10)
        self.nrx2(self.w('vol'))

    def vibrato(self):
        self.check()
        if self.g('chan') == 3 or self.w('vibcnt'):
            return
        ch = self.w('chan')
        if self.c['vibmode'] == 15:
            if not (ch & 0xF0):
                return
            e = (((ch & 0xF0) - 0x10) & 255) | (self.g('frame') & 15)
        else:
            if not (ch & 0x80):
                return
            e = (ch & 0x70) | (self.g('frame') & 15)
        self.wreg(0x13, (self.w('frlo') + self.tb(self.c['vib'] + e)) & 255)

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
        self.check()
        if not self.w('frlo') and not (self.w('frhi') & 0x7F):
            return self.nrx2(0)
        if self.g('chan') != 2 and not self.w('envsh'):
            return
        self.env_run()

    def env_run(self):
        ln = self.w('envlen')
        if not ln:
            return
        e = self.frac(self.w('envpos'), ln)
        if self.g('chan') == 2:
            a = (((e >> 1) + 2) << 4) & 255
            if a < self.w('vol'):
                return
            self.wr(0xFF1C, a & 0x60)
            return
        e = self.w('envsh') | e
        ptr = self.c['envptr'] + (((self.w('envtab') & (15 if 'waveptr' in self.c else 255)) << 1) & 255)
        base = self.tb(ptr) | (self.tb(ptr + 1) << 8)
        h = self.tb((base - 0x10 + e) & 0xFFFF)
        e = ((h & 0xF0) | self.swap(self.w('vol'))) & 255
        b = 0
        if not (h & 4):
            b = 1
            a = (ln >> 4) & 15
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
        if h & 2:
            b >>= 1
        b = (h & 8) | b
        vt = self.c['vol']
        if h & 1:
            return self.nrx2(self.tb(vt + e) | b)
        cur = self.rd_hw(0xFF00 + self.g('regofs') + 0x12) & 8
        if (h & 8) == cur:
            return
        return self.nrx2(self.tb(vt + e) | b)
