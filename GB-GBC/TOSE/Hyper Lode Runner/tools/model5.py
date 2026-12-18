"""Python model of the GB Harobots TOSE driver (version 5), written from the documentation.

8 slots (0-3 music, 4-7 sound effects, one per channel), events read by pointer,
shadow registers per channel written at the start of the next update.
Driver RAM is kept as a 64 KB byte array in the game's layout.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F

SLOTS = 0xC698
SS = 30
W = 0xFFD8
LOOPS = 0xC638
PERIOD = 0x3942
WAVEVOL = 0x3972
RANDOM = 0x39A2
WAVES = 0x3A09
BANKTAB = 0x3BFB

# work area fields
STEP_PTR = 0xFFD9      # 2 bytes: stream pointer
DUR = 0xFFDB           # 2 bytes: duration
REM = 0xFFDD           # bank in the slot? no: duration remainder (see doc)
NOTE = 0xFFDE
VOL = 0xFFDF
VOLN = 0xFFE0
DUTY = 0xFFE1
PAN = 0xFFE2
ENVA, ENVAC, ENVB, ENVBC = 0xFFE3, 0xFFE4, 0xFFE5, 0xFFE6
VIBD, VIBDC, VIBDEPTH, VIBR, VIBRC, VIBOFS = 0xFFE7, 0xFFE8, 0xFFE9, 0xFFEA, 0xFFEB, 0xFFEC
BANK = 0xFFED
SWEEP = 0xFFEE
FADER, FADEC, FADES = 0xFFEF, 0xFFF0, 0xFFF1
REPN, REPLO, REPHI = 0xFFF2, 0xFFF3, 0xFFF4
DETUNE = 0xFFF5

# globals
G = dict(busy=0xC630, inupd=0xC631, id=0xC632, frame=0xC634, gch1=0xC635, gch1v=0xC636,
         active=0xC788, silence=0xC789, newnote=0xC78A, newvol=0xC78B, newduty=0xC78C, newpan=0xC78D,
         ended=0xC78E, vibupd=0xC78F, swupd=0xC790, alt=0xC791, detune=0xC792, rnd=0xC793,
         tempo=0xC794, cur=0xC795, curinfo=0xC796, saved=0xC797, master=0xC798,
         fadelvl=0xC799, fade=0xC79A, fadecnt=0xC79B, nr51=0xC79D - 1, chsil=0xC79D,
         chnote=0xC79E, chvol=0xC7A2, nr10=0xC7A6, chduty=0xC7A7, chflags=0xC7AA, chofs=0xC7AE,
         nr31=0xC7B1)


class Model5:
    def __init__(self, game='GBH', rom=None):
        self.game = game
        self.rom = rom or F.load(game)
        self.m = bytearray(0x10000)
        self.log = []
        self.step_no = 0
        self.hw = {}
        self.mapped = 0x10
        self.banktab = F.BANKTABLES[game]

    # ------------------------------------------------------------ helpers
    def g(self, n):
        return self.m[G[n]]

    def sg(self, n, v):
        self.m[G[n]] = v & 255

    def rb(self, a):
        return F.rd(self.rom, self.mapped, a)

    def tb(self, a):
        return F.rd(self.rom, 1, a)

    def wr(self, reg, val):
        val &= 255
        self.log.append((self.step_no, reg, val))
        if reg == 0xFF26 and not (val & 0x80):     # APU off: registers cleared
            for r in range(0xFF10, 0xFF26):
                self.hw.pop(r, None)
        self.hw[reg] = val

    def rd_hw(self, reg):
        v = self.hw.get(reg, 0)
        if reg in (0xFF11, 0xFF16):
            return (v & 0xC0) | 0x3F
        if reg == 0xFF1A:
            return v | 0x7F
        return v

    @staticmethod
    def swap(x):
        return ((x << 4) | (x >> 4)) & 255

    def slotno(self):
        b = self.g('cur')
        n = 0
        while not (b & 1):
            b >>= 1
            n += 1
            if n > 8:
                break
        return n

    def copy_in(self, n):
        a = SLOTS + n * SS
        self.m[W:W + SS] = self.m[a:a + SS]

    def copy_out(self, n):
        a = SLOTS + n * SS
        self.m[a:a + SS] = self.m[W:W + SS]

    # ------------------------------------------------------------ entries
    def init(self, a=0):                 # $2D54
        self.wr(0xFF26, 0)
        self.wr(0xFF25, 0)
        self.wr(0xFF24, 0)
        for k in range(8):
            self.m[SLOTS + k * SS] = 0xFF
            self.m[SLOTS + k * SS + 1] = 0xFF
        for i in range(12):
            self.m[0xC788 + i] = 0
        for n in ('saved', 'chsil', 'fade'):
            self.sg(n, 0)
        for i in range(4):
            self.m[0xC7AA + i] = 0
        for i in range(3):
            self.m[0xC7AE + i] = 0
        self.sg('nr31', 0)
        self.sg('gch1', 0)
        self.sg('gch1v', 0)
        self.sg('master', 0x0F)
        for i in range(0xF0):
            self.m[SLOTS + i] = 0
        for i in range(0x78):
            self.m[(LOOPS + 3 * i) & 0xFFFF] = 0
        self.sg('inupd', 0)
        self.sg('busy', 0)
        self.wr(0xFF26, 0x80)
        self.wr(0xFF25, 0xFF)
        self.m[0xC79C] = 0xFF
        self.wr(0xFF24, 0x77)

    def pause(self, a=0):                # $2DD8: music off, sound effects go on
        b = self.g('active')
        self.sg('saved', b & 15)
        self.sg('active', b & 0xF0)
        self.sg('chsil', (~self.swap(b & 0xF0)) & 15)
        self.output()

    def resume(self, a=0):               # $2DCC
        self.sg('active', self.g('active') | self.g('saved'))

    def play4(self, a):
        for i in range(4):
            self.play(a)
            a += 1

    def play(self, a):                   # $2E7D, id in $C632/$C633
        m = self.m
        m[G['id']] = a & 255
        m[G['id'] + 1] = (a >> 8) & 255
        self.sg('busy', 1)
        self.wr(0xFF24, 0x77)
        ent = None
        for first, tab, bank in self.banktab:
            if a >= first:
                ent = (first, tab, bank)
            else:
                break
        first, tab, bank = ent
        saved = self.mapped
        self.mapped = bank
        h = (tab + ((a - first) & 0x3FFF) * 4) & 0xFFFF
        b0, b1, plo, phi = (self.rb(h + i) for i in range(4))
        info = b0 | (b1 & 3)
        self.sg('curinfo', info)
        n = info & 7
        self.sg('cur', 1 << n)
        busy = False
        if self.g('active') & (1 << n):
            if (info & 0x70) < (m[SLOTS + n * SS] & 0x70):
                busy = True
        if not busy:
            self.sg('active', self.g('active') | (1 << n))
            base = SLOTS + n * SS
            m[base] = info
            p = plo | (phi << 8)
            m[base + 1] = (plo + 4) & 255
            m[base + 2] = (phi + (1 if plo + 4 > 255 else 0)) & 255
            s0 = self.rb(p)
            if self.g('cur') & 15:
                self.sg('tempo', s0)
            m[DUTY] = self.rb(p + 1)
            if not (self.g('cur') & 0x88):
                self.sg('newduty', self.g('newduty') | self.g('cur'))
            m[VOL] = m[VOLN] = self.rb(p + 2)
            self.sg('newvol', self.g('newvol') | self.g('cur'))
            self.cmd(0xA1, self.rb(p + 3))
            self.cmd(0xAE, 0)
            self.cmd(0xA3, 0)
            self.cmd(0xA4, 0)
            for i in range(3, 7):
                m[base + i] = 0
            m[base + 7] = m[VOLN]
            m[base + 8] = m[VOLN] & 15
            m[base + 9] = m[DUTY]
            m[base + 10] = 0xFF
            for i in range(11, 21):
                m[base + i] = 0
            m[base + 21] = self.rb(0x4000)
            m[base + 22] = m[SWEEP]
            for i in range(23, 30):
                m[base + i] = 0
            r = LOOPS + n * 12
            for i in range(12):
                m[r + i] = 0
            self.sg('fade', 0)
        self.mapped = saved
        v = (a + 1) & 0xFFFF
        m[G['id']] = v & 255
        m[G['id'] + 1] = v >> 8
        self.sg('busy', 0)

    def fade_out(self, a):               # $2E64
        if not a:
            return
        self.sg('fadecnt', a)
        self.sg('fade', a | 0x80)
        self.sg('fadelvl', 7)

    # ------------------------------------------------------------ update
    def update(self, a=0):               # $2FEA
        if self.g('busy') or self.g('inupd'):
            return
        self.sg('inupd', 1)
        saved = self.mapped
        self.sg('frame', self.g('frame') + 1)
        self.output()
        self.sg('chsil', 0)
        for i in range(4):
            self.m[0xC7AA + i] = 0
        for i in range(3):
            self.m[0xC7AE + i] = 0
        self.sg('cur', 0x80)
        first = True
        n = 7
        while True:
            skip = first and self.g('gch1') and (self.g('active') & 0x20)
            first = False
            if not skip and (self.g('active') & self.g('cur')):
                self.copy_in(n)
                self.mapped = self.m[BANK]
                self.sequence()
                self.effects()
                self.copy_out(n)
            n -= 1
            c = self.g('cur')
            self.sg('cur', c >> 1)
            if c & 1:
                break
        self.mix()
        if self.g('fade') & 0x80:
            self.fade_step()
        self.mapped = saved
        self.sg('inupd', 0)

    def sequence(self):                  # $3089
        m = self.m
        t = self.g('tempo') or 1
        cur = self.g('cur')
        if cur & 0xF0:
            while True:
                if m[DUR]:
                    m[DUR] -= 1
                    return
                self.event()
                if self.g('ended') & cur:
                    return
        while True:
            t = self.g('tempo') or 1          # read again after each event ($AF)
            l, h = m[DUR], m[DUR + 1]
            if not (h == 0 and l < t):
                v = ((h << 8) | l) - t
                m[DUR] = v & 255
                m[DUR + 1] = (v >> 8) & 255
                return
            m[REM] = l
            m[DUR] = l
            self.event()
            if self.g('ended') & cur:
                return

    def event(self):                     # $30DD
        m = self.m
        p = m[STEP_PTR] | (m[STEP_PTR + 1] << 8)
        b, c = self.rb(p), self.rb((p + 1) & 0xFFFF)
        p = (p + 2) & 0xFFFF
        m[STEP_PTR] = p & 255
        m[STEP_PTR + 1] = p >> 8
        self.cmd(b, c)

    def length(self, l):                 # $3769: 75 * l + remainder
        h = (l >> 2) & 0x3F
        s = self.swap(l)
        c = 0
        s1 = ((s << 1) | c) & 255
        c = s >> 7
        s2 = ((s1 << 1) | c) & 255
        lo = s2 & 0xC0
        v = (h << 8) | lo
        for i in range(11):
            v = (v + l) & 0xFFFF
        return (v + self.m[REM]) & 0xFFFF

    def setbit(self, n, b=None):
        self.sg(n, self.g(n) | (self.g('cur') if b is None else b))

    def clrbit(self, n):
        self.sg(n, self.g(n) & ~self.g('cur'))

    def rec(self, x):                    # $374C
        return (LOOPS + self.slotno() * 12 + (x & 15) * 3) & 0xFFFF

    def cmd(self, h, l):                 # $34DC
        m = self.m
        cur = self.g('cur')
        if (h & 0xF0) < 0xA0:
            return self.note(h, l)
        if h == 0xA0:
            m[VOL] = l
            m[VOLN] = l & 15
        elif h == 0xA1:
            if cur & 0x11:
                m[SWEEP] = l
                self.setbit('swupd')
            elif cur & 0x44:
                m[SWEEP] = l
        elif h == 0xA2:
            if not (cur & 0x88):
                self.setbit('newduty')
                m[DUTY] = l
        elif h == 0xA3:
            m[DETUNE] = l
            if l:
                self.setbit('detune')
            else:
                self.clrbit('detune')
        elif h == 0xA4:
            if l:
                self.setbit('rnd')
            else:
                self.clrbit('rnd')
        elif h == 0xA5:
            self.setbit('newpan')
            m[PAN] = l
        elif h == 0xA7:
            v = self.length(l)
            m[DUR] = v & 255
            m[DUR + 1] = v >> 8
        elif h == 0xA8:
            if not l:
                return
            m[REPN] = l
            p = m[STEP_PTR] | (m[STEP_PTR + 1] << 8)
            self.rep_jump(p)
        elif h == 0xA9:
            m[REPN] = (m[REPN] - 1) & 255
            if m[REPN]:
                p = ((m[REPLO] | (m[REPHI] << 8)) - 2) & 0xFFFF
                self.rep_jump(p)
            else:
                m[STEP_PTR] = m[REPLO]
                m[STEP_PTR + 1] = m[REPHI]
        elif h == 0xAB:
            if cur & 0x44:
                self.wr(0xFF1A, 0)
                for r in (0xFF37, 0xFF38, 0xFF39):
                    self.wr(r, l)
                m[0xC7AC] |= 8
        elif h == 0xAD:
            m[FADER] = m[FADEC] = l
            m[FADES] = 0
        elif h == 0xAE:
            if l:
                self.setbit('alt')
            else:
                self.clrbit('alt')
        elif h == 0xAF:
            if cur & 15:
                self.sg('tempo', l)
        elif (h & 0xF0) == 0xB0:
            r = self.rec(l)
            n = h & 15
            if n == 0:
                m[r] = 0x0F
            elif m[r] == 0:
                m[r] = n
            else:
                m[r] = (m[r] - 1) & 255
                if m[r] == 0:
                    return
            m[STEP_PTR] = m[r + 1]
            m[STEP_PTR + 1] = m[r + 2]
        elif h == 0xC0:
            m[ENVA] = m[ENVAC] = l
        elif h == 0xC1:
            m[ENVB] = m[ENVBC] = l
        elif h == 0xD0:
            m[VIBD] = m[VIBDC] = l
        elif h == 0xD1:
            m[VIBDEPTH] = l
        elif h == 0xD2:
            m[VIBR] = m[VIBRC] = l
        elif h == 0xFD:
            r = self.rec(l)
            m[r + 1] = m[STEP_PTR]
            m[r + 2] = m[STEP_PTR + 1]
        elif h == 0xFF:
            self.end()

    def rep_jump(self, p):               # $359E
        m = self.m
        b, c = self.rb(p), self.rb((p + 1) & 0xFFFF)
        p = (p + 2) & 0xFFFF
        m[REPLO] = p & 255
        m[REPHI] = p >> 8
        m[STEP_PTR] = b
        m[STEP_PTR + 1] = c

    def end(self):                       # $36A2
        cur = self.g('cur')
        self.setbit('ended')
        self.sg('active', self.g('active') & ~cur)
        a = cur & 15 or self.swap(cur)
        self.sg('chsil', a)
        self.output()
        if cur & 0xF0:
            b = self.swap(cur & 0xF0)
            if self.g('active') & b:
                for n in ('newvol', 'newduty', 'newpan', 'swupd'):
                    self.setbit(n, b)

    def note(self, h, l):                # $36DD
        m = self.m
        m[NOTE] = h
        cur = self.g('cur')
        v = (h << 8) | l
        if not (cur & 0xF0):
            v = self.length(l)
        m[DUR] = v & 255
        m[DUR + 1] = v >> 8
        if self.g('rnd') & cur:
            i = (self.swap(self.g('frame')) >> 2) & 0x3F
            m[NOTE] = (m[NOTE] + self.tb(RANDOM + i)) & 255
        if (m[NOTE] & 15) >= 14:
            self.setbit('silence')
            m[ENVAC] = m[ENVBC] = m[VIBRC] = 0
        self.setbit('newnote')
        self.setbit('newvol')
        m[ENVAC] = m[ENVA]
        m[ENVBC] = m[ENVB]
        m[VIBDC] = m[VIBD]
        m[VIBRC] = m[VIBR]
        m[VIBOFS] = 0
        if cur & 0x44:
            self.setbit('swupd')

    # ------------------------------------------------------------ effects
    def effects(self):                   # $30F3
        self.fade_slot()
        self.envelope()
        self.vibrato()

    def env_level(self, l):              # $3840
        c = 0
        v = self.m[VOLN] & 15
        if v:
            a = l
            while True:
                c += 1
                a -= v
                if a < 0:
                    break
        return 7 if c >= 8 else c

    def envelope(self):                  # $37A6
        m = self.m
        cur = self.g('cur')
        if m[ENVAC]:
            if m[ENVA] == m[ENVAC]:
                c = self.env_level(m[ENVA])
                c = self.swap(c) | 0x80
                m[VOL] = ((m[VOLN] >> 1) & 7) | c
            m[ENVAC] = (m[ENVAC] - 1) & 255
            return
        if (m[VOL] & 0x80) and not m[ENVBC]:
            m[VOL] = m[VOLN] & 15
            self.setbit('newvol')
            self.setbit('newnote')
            if m[NOTE] == 0x1F:
                self.setbit('silence')
            return
        if not m[ENVBC]:
            return
        if m[ENVB] == m[ENVBC]:
            c = self.env_level(m[ENVB])
            c = self.swap(c) & 0x70
            m[VOL] = (m[VOLN] & 15) | c
            self.setbit('newvol')
            self.setbit('newnote')
            if (m[NOTE] & 15) >= 14:
                self.setbit('silence')
        m[ENVBC] = (m[ENVBC] - 1) & 255

    def vibrato(self):                   # $3855
        m = self.m
        if not m[VIBDEPTH]:
            return
        if m[VIBDC]:
            m[VIBDC] -= 1
            return
        if m[VIBRC]:
            m[VIBRC] -= 1
            return
        m[VIBRC] = m[VIBR]
        self.setbit('vibupd')
        b = m[VIBDEPTH]
        if not (b & 0x80):
            if b == m[VIBOFS]:
                m[VIBDEPTH] = b | 0x80
                m[VIBOFS] = (m[VIBOFS] - 1) & 255
            else:
                m[VIBOFS] = (m[VIBOFS] + 1) & 255
        else:
            t = (-(b & 0x7F)) & 255
            if t == m[VIBOFS]:
                m[VIBDEPTH] = b & 0x7F
                m[VIBOFS] = (m[VIBOFS] + 1) & 255
            else:
                m[VIBOFS] = (m[VIBOFS] - 1) & 255

    def fade_slot(self):                 # $38A5
        m = self.m
        if not m[FADER]:
            return
        if self.g('newnote') & self.g('cur'):
            self.fade_apply()
        m[FADEC] = (m[FADEC] - 1) & 255
        if m[FADEC]:
            return
        m[FADEC] = m[FADER]
        if m[FADES] == 0x10:
            m[FADER] = 0
            self.cmd(0xFF, 0)
            return
        m[FADES] = (m[FADES] + 1) & 255

    def fade_apply(self):                # $38D3
        m = self.m
        b = m[FADES]
        c = m[VOLN]
        if self.g('cur') & 0x44:
            b = self.tb(WAVEVOL + b)
            a = (c & 15) + b
            if a >= 7:
                a = 6
        else:
            a = (c & 15) - b
            if a < 0:
                a = 1
        m[VOL] = ((c & 0xF0) | a) & 255
        m[VOLN] = m[VOL] & 15

    def fade_step(self):                 # $390C
        self.sg('fadecnt', self.g('fadecnt') - 1)
        if self.g('fadecnt'):
            return
        self.sg('fadecnt', self.g('fade') & 0x7F)
        self.sg('fadelvl', self.g('fadelvl') - 1)
        a = self.g('fadelvl')
        self.wr(0xFF24, (self.swap(a) | a) & 0x77)
        if not self.g('fadelvl'):
            self.init()

    # ------------------------------------------------------------ mix
    def master_vol(self):                # $30FD
        m = self.m
        e = m[VOL] & 15
        if self.g('master') == 15:
            return
        a = (e * self.g('master')) & 255
        d = self.swap(a) & 15
        m[VOL] = (m[VOL] & 0xF0) | d

    def mix(self):                       # $313D
        m = self.m
        for c in range(4):
            b = 1 << c
            act = self.g('active')
            if (act >> 4) & b:
                info = b << 4
                n = c + 4
            elif act & b:
                info = b
                n = c
            else:
                if self.g('ended'):
                    self.sg('chsil', self.g('chsil') | b)
                continue
            self.sg('curinfo', info)
            self.copy_in(n)
            if self.g('silence') & info:
                self.sg('chsil', self.g('chsil') | b)
            if self.g('newvol') & info:
                if info & 15:
                    self.master_vol()
                m[0xC7A2 + c] = m[VOL]
                m[0xC7AA + c] |= 4
            if self.g('newnote') & info:
                m[0xC79E + c] = m[NOTE]
                m[0xC7AA + c] |= 2
            if self.g('alt') & info:
                m[0xC7AA + c] |= 0x40
            if self.g('newpan') & info:
                d = (0x11 << c) & 255
                e = m[PAN] & d
                m[0xC79C] = (m[0xC79C] & ~d & 255) | e
                m[0xC7AA] |= 1
            if self.g('newduty') & info:
                m[0xC7A7 + c] = m[DUTY]
                m[0xC7AA + c] |= 0x20
            if info & 0x11 and self.g('swupd') & info:
                self.sg('nr10', m[SWEEP])
                m[0xC7AA] |= 8
            if info & 0x44 and self.g('swupd') & info:
                self.sg('nr31', (~m[SWEEP]) & 255 if m[SWEEP] else 0)
            if not (self.g('cur') & 0x88):
                if self.g('vibupd') & info:
                    m[0xC7AE + c] = m[VIBOFS]
                    m[0xC79E + c] = m[NOTE]
                    m[0xC7AA + c] |= 0x80
            if not (self.g('cur') & 0x88):
                if self.g('detune') & info:
                    m[0xC7AE + c] = (m[VIBOFS] + (~m[DETUNE] & 255)) & 255
                    m[0xC79E + c] = m[NOTE]
                    m[0xC7AA + c] |= 0x80
        for i in range(8):
            m[0xC789 + i] = 0

    # ------------------------------------------------------------ output
    def period(self, ch):                # $3444: returns (h, l, d)
        m = self.m
        hl = 0xC7AA + ch
        fl = m[hl]
        if not (fl & 0xC2):
            return hl >> 8, hl & 255, 0
        c = 0x0C if fl & 0x40 else 0
        ofs = m[0xC7AE + ch]
        d = m[0xC79E + ch]
        i = ((d & 15) + c) & 255
        a = (PERIOD + ((i << 1) & 255)) & 0xFFFF
        bc = self.tb(a) | (self.tb(a + 1) << 8)
        if ofs >= 0x80:
            v = (bc - (((-ofs) & 255) << 3)) & 0xFFFF
        else:
            v = (bc + (ofs << 3)) & 0xFFFF
        v >>= (d >> 4)
        v = (0x800 - v) & 0xFFFF
        return v >> 8, v & 255, d

    def output(self):                    # $32C9
        m = self.m
        sil = self.g('chsil')
        for ch, base in ((0, 0xFF10), (1, 0xFF15)):
            if ch == 1 and self.g('gch1') and (self.g('active') & 0x22):
                self.game_ch1()
                break
            h, l, d = self.period(ch)
            e = m[0xC7AA + ch]
            if sil & (1 << ch):
                d, h = 8, 0x80
                e = (e & 0xFB) | 2
            if ch == 0 and e & 8:
                self.wr(0xFF10, self.g('nr10'))
            if e & 0x20:
                self.wr(base + 1, (m[0xC7A7 + ch] & 3) << 6)
            if e & 4:
                d = self.swap(m[0xC7A2 + ch])
                h |= 0x80
            if e & 0x82:
                if not (e & 0x20):
                    self.wr(base + 1, self.rd_hw(base + 1) & 0xC0)
                self.wr(base + 3, l)
                if h & 0x80:
                    self.wr(base + 2, d)
                self.wr(base + 4, h)
        # wave
        h, l, d = self.period(2)
        e = m[0xC7AC]
        if sil & 4:
            self.wr(0xFF1A, 0)
            e = (e & 0x79) | 4
            m[0xC7A4] = 0
        if e & 0x20:
            self.wr(0xFF1A, 0)
            k = m[0xC7A9]
            ofs = ((k >> 4) << 8) | ((k << 4) & 0xF0)
            for i in range(16):
                self.wr(0xFF30 + i, self.tb((WAVES + ofs + i) & 0xFFFF))
        if e & 2:
            self.wr(0xFF1B, self.g('nr31'))
            self.wr(0xFF1D, l)
        elif e & 0x80:
            self.wr(0xFF1D, l)
        if e & 4:
            self.wr(0xFF1C, self.swap(m[0xC7A4]) & 0x60)
        if e & 0x82:
            if self.g('nr31'):
                h |= 0xC0
            h |= (~self.rd_hw(0xFF1A)) & 0x80
            self.wr(0xFF1A, 0x80)
            self.wr(0xFF1E, h & 255)
        # noise
        e = m[0xC7AD]
        if sil & 8:
            self.wr(0xFF21, 8)
            self.wr(0xFF23, 0x80)
        else:
            if e & 2:
                self.wr(0xFF22, m[0xC7A1])
            if e & 4:
                self.wr(0xFF21, self.swap(m[0xC7A5]))
                self.wr(0xFF23, 0x80)
        if m[0xC7AA] & 1:
            self.wr(0xFF25, m[0xC79C])

    def game_ch1(self):                  # $3929 (game use of channel 1; not modelled further)
        raise NotImplementedError
