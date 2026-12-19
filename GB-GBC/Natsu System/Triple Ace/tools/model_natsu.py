"""Python model of the Natsu System sound driver, written from the documentation.
It produces the same log as tools/emu.py: (step, register, value) for every write
to the timer and sound registers."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, ROOT, rom_path


def rot_left(v, n):
    for _ in range(n):
        v = ((v << 1) | (v >> 7)) & 0xFF
    return v


class Model:
    def __init__(self, g, path=None):
        self.g = g
        G = self.G = GAMES[g]
        self.ver = G['ver']
        self.rom = open(path or rom_path(g), 'rb').read()
        self.ram = {}
        self.regs = {}
        self.log = []
        self.step = 0
        self.bank = 1
        r = G['ram']
        self.MASK = r['mask']
        self.RECS = r['recs']
        self.RS = r['recsize']
        self.SFXLO, self.SFXHI, self.SFXCNT = r['sfx_lo'], r['sfx_hi'], r['sfx_cnt']
        self.BASELO, self.BASEHI = r['base_lo'], r['base_hi']
        self.DT = r['detune']
        self.TMP = r['tmp']
        if self.ver == '2':
            self.TEMPO = r['tempo_lo']
            self.ROMBANK = r['bank']
        self.code_bank = G['code_bank']
        self.data_bank = G['data_bank']

    # ---- memory ----
    def rd(self, a):
        a &= 0xFFFF
        if a < 0x4000:
            return self.rom[a]
        if a < 0x8000:
            return self.rom[self.bank * 0x4000 + a - 0x4000]
        if 0xFF00 <= a < 0xFF80 and a not in (0xFF06, 0xFF07):
            return self.regs.get(a, 0)
        return self.ram.get(a, 0)

    def wr(self, a, v):
        a &= 0xFFFF
        v &= 0xFF
        if a in (0xFF06, 0xFF07) or 0xFF10 <= a < 0xFF40:
            self.log.append((self.step, a, v))
            self.regs[a] = v
        elif 0x2000 <= a < 0x4000:
            self.bank = v
        elif a < 0x8000:
            pass
        else:
            self.ram[a] = v

    def rec(self, ch, f):
        return self.RECS + self.RS * ch + f

    # ---- entry points ----
    def sound_init(self):
        w = self.wr
        v = self.ver
        if v == '1b':
            w(0xFF06, 0xBA)
            w(0xFF07, 0xBA)
            w(0xFF07, 0x04)
        w(self.MASK, 0)
        if v != '1a':
            w(self.SFXHI, 0)
        w(0xFF26, 0x80)
        w(0xFF25, 0x00)
        w(0xFF24, 0x77)
        w(0xFF10, 0)
        w(0xFF11, 0x80)
        w(0xFF16, 0x80)
        if v == '3':
            w(0xFF12, 0x08)
            w(0xFF17, 0x08)
        else:
            w(0xFF12, 0x70)
            w(0xFF17, 0x70)
        w(0xFF14, 0x80)
        w(0xFF19, 0x80)
        w(0xFF20, 0)
        if v == '3':
            w(0xFF21, 0x08)
            w(0xFF22, 0x30)
            w(0xFF23, 0x80)
            w(0xFF1A, 0)
            self.load_wave(0)
        else:
            w(0xFF21, 0xF1)
            w(0xFF22, 0x30)
            w(0xFF23, 0xC0)
            w(0xFF1A, 0)
            for i in range(16):
                w(0xFF30 + i, self.rd(self.G['wave'] + i))
        w(0xFF1B, 0)
        w(0xFF1C, 0x20)
        w(0xFF1A, 0x80)
        if v == '3':
            w(0xFF1E, 0xC0)
            w(0xFF12, 0xC7)
            w(0xFF17, 0xC7)
        else:
            w(0xFF1E, 0x80)

    def load_wave(self, n):
        n &= 0xFF
        ofs = ((n << 4) | (n >> 4)) & 0xFF
        src = (self.G['wave'] + ofs) & 0xFFFF
        self.wr(0xFF1A, 0)
        for i in range(16):
            self.wr(0xFF30 + i, self.rd(src + i))
        self.wr(0xFF1A, 0x80)

    def sound_play(self, n):
        v = self.ver
        if v == '2':
            self.wr(self.ROMBANK, 3)
            self.wr(0x2100, 3)
        if v != '1a':
            self.sound_init()
        p = (self.G['song_table'] + ((2 * n) & 0xFF)) & 0xFFFF
        base = self.rd(p) | self.rd(p + 1) << 8
        self.wr(self.BASELO, base & 0xFF)
        self.wr(self.BASEHI, base >> 8)
        t = self.rd(base)
        de = base + 1
        if v in ('1a', '1b'):
            self.wr(0xFF06, t)
        elif v == '2':
            t2 = (t << 1) & 0x1FF
            self.wr(self.TEMPO, t2 & 0xFF)
            self.wr(self.TEMPO + 1, t2 >> 8)
        for ch in range(4):
            off = self.rd(de) | self.rd(de + 1) << 8
            de += 2
            s = (base + off) & 0xFFFF
            self.wr(self.rec(ch, 0), 1)
            self.wr(self.rec(ch, 1), 1)
            self.wr(self.rec(ch, 2), s & 0xFF)
            self.wr(self.rec(ch, 3), s >> 8)
            if v == '2':
                for f in range(4, 10):
                    self.wr(self.rec(ch, f), 0)
            elif v == '3':
                self.wr(self.rec(ch, 6), 0)
        if v == '1a':
            self.sound_init()
        self.wr(self.MASK, 0x0F)

    def sfx_play(self, n):
        n2 = rot_left(n & 0xFF, 1)
        p = (self.G['sfx_table'] + n2) & 0xFFFF
        old = self.rd(self.SFXHI)
        self.wr(self.SFXLO, self.rd(p))
        self.wr(self.SFXHI, self.rd(p + 1))
        self.wr(self.SFXCNT, 1)
        if old == 0:
            self.wr(0xFF17, 0xC0)
            self.wr(0xFF19, 0x80)

    def sfx_update(self):
        hi = self.rd(self.SFXHI)
        if hi == 0:
            return
        c = (self.rd(self.SFXCNT) - 1) & 0xFF
        self.wr(self.SFXCNT, c)
        if c:
            return
        p = self.rd(self.SFXLO) | hi << 8
        while True:
            b = self.rd(p)
            p = (p + 1) & 0xFFFF
            if self.ver == '3' and b == 0xF0:
                p = self.rd(p) | self.rd(p + 1) << 8
                continue
            break
        if b == 0xFF:
            self.channel_off(1)
            self.wr(0xFF17, 0xA0 if self.ver == '3' else 0x70)
            self.wr(0xFF19, 0x80)
            self.wr(self.SFXHI, 0)
            return
        if b == 0:
            self.channel_off(1)
        else:
            idx = b if self.ver == '3' else (b + 0xE8) & 0xFF
            self.set_period(1, idx)
        self.wr(self.SFXCNT, 1)
        self.wr(self.SFXLO, p & 0xFF)
        self.wr(self.SFXHI, p >> 8)

    def sound_stop(self):          # version 3
        self.wr(self.MASK, 0)
        self.wr(0xFF25, 0)

    def sound_resume(self):        # version 3
        self.wr(0xFF25, 0xFF)
        self.wr(self.MASK, 0x0F)

    # ---- output ----
    # b is the channel register; it is 0-3, except in version 2 after an event of length 0 (see read_events2)
    def channel_on(self, b):
        self.wr(0xFF25, self.rd(0xFF25) | rot_left(0x88, (b + 1) & 0xFF))

    def channel_off(self, b):
        self.wr(0xFF25, self.rd(0xFF25) & rot_left(0x77, (b + 1) & 0xFF))

    def note_off(self, b):
        if b == 1 and self.rd(self.SFXHI):
            return
        self.channel_off(b)

    def set_period(self, b, idx):
        e = (idx * 2) & 0xFF
        de = (self.G['period'] + e) & 0xFFFF
        hl = 0xFF00 | ((5 * b + 0x13) & 0xFF)
        lo = self.rd(de) + self.rd(self.DT)
        self.wr(hl, lo)
        hi = self.rd(de + 1) + (lo >> 8)
        if self.ver == '3':
            hi |= 0x80
        self.wr((hl + 1) & 0xFFFF, hi)
        self.channel_on(b)

    def note_on(self, b, note):
        if b == 1 and self.rd(self.SFXHI):
            return
        if b == 3:
            i = (note & 0x0F) * 2
            t = self.G['noise'] + i
            self.wr(0xFF21, self.rd(t))
            self.wr(0xFF22, self.rd(t + 1))
            self.wr(0xFF23, 0x80 if self.ver == '3' else 0xC0)
            self.channel_on(b)
            return
        self.set_period(b, note)

    def counter_addr(self, b):
        if self.ver == '2':
            return self.RECS + 6 + (((b << 4) | (b >> 4)) & 0xFF)
        return self.RECS + 6 + rot_left(b, 3)

    # ---- sequencer ----
    def command(self, ch, a, p, c):
        """ch = the channel register b; returns (a, p, c); a = $FF ends the reading"""
        base = self.rd(self.BASELO) | self.rd(self.BASEHI) << 8
        cnt = self.counter_addr(ch)
        if a == 0xFF:
            if self.ver == '2':
                self.note_off(ch)
            self.wr(self.MASK, self.rd(self.MASK) & rot_left(0x7F, (ch + 1) & 0xFF))
            return 0xFF, p, c
        if a == 0xF0:
            off = self.rd(p) | self.rd(p + 1) << 8
            return 0, (base + off) & 0xFFFF, (base + off) & 0xFF
        if a == 0xF1:
            c = self.rd(p)
            self.wr(cnt, c)
            return 0, p + 1, c
        if a == 0xF2:
            c = self.rd(p)
            old = self.rd(cnt)
            self.wr(cnt, old + 1)
            if old != c:
                off = self.rd(p + 1) | self.rd(p + 2) << 8
                return 0, (base + off) & 0xFFFF, (base + off) & 0xFF
            return 0, p + 3, c
        if a == 0xF3:
            c = self.rd(p)
            if self.rd(cnt) == c:
                off = self.rd(p + 1) | self.rd(p + 2) << 8
                return 0, (base + off) & 0xFFFF, (base + off) & 0xFF
            return 0, p + 3, c
        if a == 0xF4:
            c = self.rd(p)
            self.wr(cnt + 1, c)
            return 0, p + 1, c
        if self.ver == '3' and a == 0xF5:
            # NR11 / NR21 / wave; on the noise channel the argument is not read
            if ch == 3:
                return 0, p, c
            x = self.rd(p)
            if ch == 0:
                self.wr(0xFF11, x)
            elif ch == 1:
                self.wr(0xFF16, x)
            else:
                self.load_wave(x)
            return 0, p + 1, c
        if self.ver == '3' and a == 0xF6:
            # NR12 / NR22; on channels 2 and 3 the argument is not read
            if ch >= 2:
                return 0, p, c
            x = self.rd(p)
            self.wr(0xFF12 if ch == 0 else 0xFF17, x)
            return 0, p + 1, c
        return a, p, c          # ignored: a is unchanged ($F5-$FE)

    def read_events(self, ch, c):
        """versions 1 and 3"""
        p = self.rd(self.rec(ch, 2)) | self.rd(self.rec(ch, 3)) << 8
        self.wr(self.DT, self.rd(self.rec(ch, 7)))
        a = 0
        b = ch
        while True:
            if a == 0xFF:
                b = rot_left(0x7F, (ch + 1) & 0xFF)
                ln, gt = c, b
                break
            a = self.rd(p)
            p = (p + 1) & 0xFFFF
            if a >= 0xF0:
                a, p, c = self.command(ch, a, p, c)
                continue
            self.wr(self.TMP, a)
            if a & 0x7F:
                self.note_on(ch, a & 0x7F)
            if a & 0x80:
                ln, gt = self.rd(self.rec(ch, 4)), self.rd(self.rec(ch, 5))
            else:
                ln, gt = self.rd(p), self.rd(p + 1)
                p = (p + 2) & 0xFFFF
            break
        self.wr(self.rec(ch, 0), ln)
        self.wr(self.rec(ch, 1), gt)
        self.wr(self.rec(ch, 2), p & 0xFF)
        self.wr(self.rec(ch, 3), p >> 8)
        self.wr(self.rec(ch, 4), ln)
        self.wr(self.rec(ch, 5), gt)

    def read_events2(self, ch):
        """version 2: reads until the event counter is positive.
        After an event that leaves it negative (length 0, or a length too small for the tempo)
        the next pass keeps the record of channel ch but uses the gate length as the channel
        number b (the routine does not restore b)."""
        b = ch
        while True:
            p = self.rd(self.rec(ch, 2)) | self.rd(self.rec(ch, 3)) << 8
            self.wr(self.DT, self.rd(self.rec(ch, 7)))
            c = 0
            while True:
                a = self.rd(p)
                p = (p + 1) & 0xFFFF
                if a >= 0xF0:
                    a, p, c = self.command(b, a, p, c)
                    if a == 0xFF:
                        return
                    continue
                break
            self.wr(self.TMP, a)
            if a & 0x7F:
                self.note_on(b, a & 0x7F)
            if a & 0x80:
                ln, gt = self.rd(self.rec(ch, 4)), self.rd(self.rec(ch, 5))
            else:
                ln, gt = self.rd(p), self.rd(p + 1)
                p = (p + 2) & 0xFFFF
            old = self.rd(self.rec(ch, 0))
            self.wr(self.TMP, old)
            s = old + ln
            self.wr(self.rec(ch, 0), s)
            self.wr(self.rec(ch, 1), old + gt)
            self.wr(self.rec(ch, 2), p & 0xFF)
            self.wr(self.rec(ch, 3), p >> 8)
            self.wr(self.rec(ch, 4), ln)
            self.wr(self.rec(ch, 5), gt)
            self.wr(self.rec(ch, 9), self.rd(self.rec(ch, 8)))
            if s > 0xFF:
                return
            b = gt

    def sound_update(self):
        if self.ver == '2':
            self.wr(0x2100, 3)
            self.sound_update2()
            self.wr(0x2100, self.rd(self.ROMBANK))
            return
        mask = self.rd(self.MASK)
        c = mask
        for ch in range(4):
            bit = c & 1
            c >>= 1
            if not bit:
                continue
            r0 = (self.rd(self.rec(ch, 0)) - 1) & 0xFF
            self.wr(self.rec(ch, 0), r0)
            if r0 == 0:
                self.read_events(ch, c)
                continue
            r1 = (self.rd(self.rec(ch, 1)) - 1) & 0xFF
            self.wr(self.rec(ch, 1), r1)
            if r1 == 0:
                self.note_off(ch)

    def sound_update2(self):
        c = self.rd(self.MASK)
        for ch in range(4):
            bit = c & 1
            c >>= 1
            if not bit:
                continue
            t = self.rd(self.TEMPO) | self.rd(self.TEMPO + 1) << 8
            e = (self.rd(self.rec(ch, 0)) << 8 | self.rd(self.rec(ch, 8))) - t
            self.wr(self.rec(ch, 8), e & 0xFF)
            self.wr(self.rec(ch, 0), (e >> 8) & 0xFF)
            if e < 0:
                self.read_events2(ch)
                continue
            gg = (self.rd(self.rec(ch, 1)) << 8 | self.rd(self.rec(ch, 9))) - t
            self.wr(self.rec(ch, 9), gg & 0xFF)
            self.wr(self.rec(ch, 1), (gg >> 8) & 0xFF)
            if gg < 0:
                self.note_off(ch)

    # ---- driver for a call list ----
    def run(self, queue, entries):
        """queue: list of (bank, address, a) as for the harness; entries: name -> address"""
        inv = dict((v, k) for k, v in entries.items())
        for i, (bank, addr, a) in enumerate(queue):
            self.step = i
            self.bank = bank
            n = inv[addr]
            if n == 'SoundInit':
                self.sound_init()
            elif n == 'SoundPlay':
                self.sound_play(a)
            elif n == 'SfxPlay':
                self.sfx_play(a)
            elif n == 'SoundUpdate':
                self.sound_update()
            elif n == 'SfxUpdate':
                self.sfx_update()
            elif n == 'SoundStop':
                self.sound_stop()
            elif n == 'SoundResume':
                self.sound_resume()
            else:
                raise Exception(n)
        return self.log
