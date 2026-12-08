"""Reference model of the Jeroen Tel / Maniacs of Noise Game Boy driver,
written from the assembly sources. One Channel object per hardware channel.
`play()` is one AUDIOPLx call and returns the list of (register, value) writes.

Variants:
  'drac'  - Bram Stoker's Dracula, as shipped (§ROM differences applied)
  'mk'    - Mortal Kombat
  'rhino' - Rhino Rumble assembly source (the shipped game uses a C port)
"""

NR = {1: (0xFF10, 0xFF11, 0xFF12, 0xFF13, 0xFF14),
      2: (None, 0xFF16, 0xFF17, 0xFF18, 0xFF19),
      3: (0xFF1A, 0xFF1B, 0xFF1C, 0xFF1D, 0xFF1E),
      4: (None, 0xFF20, 0xFF21, 0xFF22, 0xFF23)}


class Data:
    """Access to the driver tables in a 16 KB bank image (addresses $4000-$7FFF)."""
    def __init__(self, bank, tabs, rom0=None):
        self.bank = bank
        self.rom0 = rom0
        self.t = tabs   # dict: FRQTABLE, STEPTAB, AMPTAB, VIBTAB, PULTAB, ARPTAB, AUDIOTAB, AUDIOSPDA, SOUNDFIX, SEX, FRQNOISE

    def b(self, a):
        a &= 0xFFFF
        if a < 0x4000 and self.rom0 is not None:
            return self.rom0[a]
        return self.bank[a - 0x4000]

    def w(self, a):
        return self.b(a) | self.b(a + 1) << 8

    def ptr(self, tab, i):
        return self.w(self.t[tab] + 2 * i)


class Channel:
    def __init__(self, data, ch, variant):
        self.D, self.ch, self.v = data, ch, variant
        self.voictest = 0
        z = ['stpind', 'seqind', 'audionum', 'stepnumb', 'spdcount', 'spdcheck', 'realplay', 'noteinit',
             'realsoun', 'sfxtrans', 'lengcopy', 'realleng', 'realnote', 'lofrq', 'hifrq', 'tranbyte',
             'arpindex', 'arpnumbo', 'arponoto', 'gldspeed', 'glddirec', 'glddelay', 'destnote', 'vibdelay',
             'vibindex', 'amplitud', 'ampindex', 'fx01', 'fx02', 'fx03', 'amplsame', 'pulsvalu', 'pulindex']
        for k in z:
            setattr(self, k, 0)
        self.nr52 = 0
        self.others = None   # list of all channels (Dracula ch3/ch4 source bug needs ch2)

    # ------------------------------------------------------------
    def init(self, n):
        D = self.D
        self.audionum = (2 * n) & 0xFF
        self.seqind = D.w(D.t['AUDIOTAB'] + self.audionum)
        self.stpind = D.t['SEX']
        if self.ch != 4:
            self.sfxtrans = 0
            self.tranbyte = 0
        self.spdcheck = 0
        self.noteinit = 0
        self.stepnumb = 0
        self.ampindex = 0
        self.amplitud = 0
        self.spdcount = 1
        self.voictest = 1
        self.lengcopy = 1
        self.amplsame = 0xFF

    # ------------------------------------------------------------
    def play(self):
        if self.voictest != 1:
            return []
        w = []
        R = NR[self.ch]
        D = self.D
        if self.ch in (1, 2):
            if self.ch == 1:
                w.append((R[0], 0))
            w.append((R[1], self.pulsvalu))
            w.append((R[3], self.lofrq))
            if self.v != 'rhinoC':
                w.append((R[4], self.hifrq))
            if self.amplitud != self.amplsame:
                self.amplsame = self.amplitud
                w.append((R[2], self.amplitud))
                w.append((R[4], self.hifrq | 0x80))
            elif self.v == 'rhinoC':
                w.append((R[4], self.hifrq))
        elif self.ch == 3:
            w.append((R[0], 0x80))
            w.append((R[1], 0))
            w.append((R[3], self.lofrq))
            if self.amplitud != self.amplsame:
                self.amplsame = self.amplitud
                w.append((R[2], self.amplitud))
                w.append((R[4], self.hifrq | 0x80))
            else:
                w.append((R[4], self.hifrq))
        else:
            w.append((R[1], 0))
            if self.v.startswith('rhino'):
                w.append((R[3], D.b(D.t['FRQNOISE'] + self.arponoto)))
            else:
                w.append((R[3], ((self.realnote << 4) | (self.realnote >> 4) | 5) & 0xFF))
            if self.amplitud != self.amplsame:
                self.amplsame = self.amplitud
                v = self.amplitud
                if self.v == 'mk' or (self.v == 'drac' and self.audionum < 0x26):
                    v |= 1
                w.append((R[2], v))
                w.append((R[4], 0x80))
        self.speed_and_step()
        return w

    # ------------------------------------------------------------
    def speed_and_step(self):
        D = self.D
        self.realplay = 0
        self.spdcount = (self.spdcount - 1) & 0xFF
        if self.spdcount == 0:
            self.spdcheck ^= 0xFF
            # Dracula/MK use CPL, which leaves Z from 'DEC SPDCOUNT' (always set):
            # the second speed is never selected. Rhino's source uses XOR 255.
            if self.v != 'rhino' or self.spdcheck == 0:
                self.spdcount = D.b(D.t['AUDIOSPDA'] + self.audionum)
            else:
                self.spdcount = D.b(D.t['AUDIOSPDA'] + 1 + self.audionum)
            self.realplay = 0xFF
        if self.v == 'rhinoC':
            if self.realplay:
                self.lengcopy = (self.lengcopy - 1) & 0xFF
            if self.lengcopy == 0:
                self.step()
                return
        elif self.realplay:
            self.lengcopy = (self.lengcopy - 1) & 0xFF
            if self.lengcopy == 0:
                self.step()
                return
        if self.realnote != 0xFF:
            self.fxplay()
        self.noteinit = 0

    # ------------------------------------------------------------
    def step(self):
        D = self.D
        ch4 = self.ch == 4
        while True:
            if not ch4:
                self.gldspeed = 0
            hl = self.stpind
            a = D.b(hl); hl += 1
            if a != 0xFF:
                break
            # sequence handle
            hl = self.seqind
            a = D.b(hl); hl += 1
            if a == 0xFF:
                e = D.b(hl)
                self.seqind = D.w(D.t['AUDIOTAB'] + self.audionum)
                hl = self.seqind + e
                a = D.b(hl); hl += 1
            elif a == 0xFE:
                self.voictest = 0
                return
            if not ch4:
                if a >= 0x80:
                    self.tranbyte = a & 0x7F
                    a = D.b(hl); hl += 1
                if a >= 0x70:
                    self.sfxtrans = a & 0x0F
                    a = D.b(hl); hl += 1
            self.stepnumb = (a + a) & 0xFF
            self.seqind = hl
            self.stpind = D.w(D.t['STEPTAB'] + (2 * a if self.v == 'rhinoC' else self.stepnumb))
            if self.v == 'rhinoC':
                hl = self.stpind
                a = D.b(hl); hl += 1
                break
        # step handle 2
        tr = 0 if ch4 else self.tranbyte
        newnote = True
        if not ch4 and a == 0xFD:
            hl = self.glide(hl, tr)
        elif a >= 0xE0:
            self.realleng = a & 0x1F
            self.realnote = 0xFF
            self.amplitud = 0
            self.stpind = hl
            self.lengcopy = self.realleng
            return
        else:
            hl, a, newnote = self.cmd_chain(hl, a, tr)
            if newnote == 'pause':
                self.realleng = a & 0x1F
                self.realnote = 0xFF
                self.amplitud = 0
                self.stpind = hl
                self.lengcopy = self.realleng
                return
        self.stpind = hl
        self.noteinit = (self.noteinit + 1) & 0xFF
        if ch4:
            self.ampindex = 0
            self.arpindex = 0
            p = D.t['SOUNDFIX'] + self.sound_index() + 1
            self.fx01 = D.b(p)
            self.fx03 = D.b(p + 2) if self.v.startswith('rhino') else D.b(p + 1)
            self.lengcopy = self.realleng
            return
        p = D.t['SOUNDFIX'] + self.sound_index()
        if self.ch == 3:
            p += 1
        else:
            e = D.b(p); p += 1
            if not e & 0x08:
                self.pulsvalu = e & 0xC0
                self.pulindex = 0
        self.fx01 = D.b(p); self.fx02 = D.b(p + 1); self.fx03 = D.b(p + 2)
        f = D.t['FRQTABLE'] + 2 * self.realnote
        self.lofrq = D.b(f); self.hifrq = D.b(f + 1)
        self.lengcopy = self.realleng

    def sound_index(self):
        return self.realsoun

    def glide(self, hl, tr):
        D = self.D
        self.gldspeed = D.b(hl); hl += 1
        self.realnote = (tr + D.b(hl)) & 0xFF; hl += 1
        self.destnote = (tr + D.b(hl)) & 0xFF; hl += 1
        return hl

    def cmd_chain(self, hl, a, tr):
        """$C0 sound / $80 length / $60 arp prefixes, then a note.
        Returns (hl, a, newnote)."""
        D = self.D
        ch4 = self.ch == 4
        if a >= 0xC0:
            m = 0x0F if (self.ch == 3 and self.v in ('drac', 'mk')) else 0x1F
            if ch4:
                self.realsoun = ((a & 0x1F) * 4) & 0xFF
            else:
                self.realsoun = (((a & m) + self.sfxtrans) * 4) & 0xFF
            a = D.b(hl); hl += 1
            if not ch4 and a == 0xFD:
                return self.glide(hl, tr), a, True
            if ch4 and a == 0xFD and self.v == 'rhinoC':
                return hl, a, 'pause'
            if a >= 0xC0:
                return hl - 1, a, False
        if a >= 0x80:
            self.realleng = a & 0x7F
            a = D.b(hl); hl += 1
            if not ch4 and a == 0xFD:
                return self.glide(hl, tr), a, True
            if ch4 and a == 0xFD and self.v == 'rhinoC':
                return hl, a, 'pause'
            if a >= 0x80:
                return hl - 1, a, False
        if a >= 0x60:
            self.arpnumbo = a & 0x1F
            a = D.b(hl); hl += 1
            if a >= 0x60:
                return hl - 1, a, False
        if ch4:
            self.realnote = a
            if self.v.startswith('rhino'):
                self.arponoto = a
        else:
            self.realnote = (tr + a) & 0xFF
        return hl, a, True

    # ------------------------------------------------------------
    def fxplay(self):
        if self.ch == 4:
            self.amp()
            if self.v.startswith('rhino'):
                self.arp()
            return
        D = self.D
        C = self.v == 'rhinoC'
        if self.noteinit:
            if self.gldspeed and not C:
                c = self.gldspeed
                self.glddelay = (self.realleng - (c >> 4)) & 0xFF
                self.gldspeed = c & 0x0F
                self.glddirec = (self.realnote - self.destnote) & 0xFF
            self.ampindex = 0
            self.vibindex = 0
            self.arpindex = 0
            d = self.fx02 >> 4
            r = self.realleng - d
            if (r < 0) if not C else not (0 < (r & 0xFF) < 0x80):
                self.fx01 &= 0xF0
                r = self.realleng
            self.vibdelay = r & 0xFF
            self.amp()
            self.arp()
            return
        # pulse
        if self.ch != 3 and self.fx02 & 0x0F:
            n = self.fx02 & 0x0F
            base = D.ptr('PULTAB', n)
            a = D.b(base + self.pulindex)
            c = self.pulindex
            ok = True
            if a == 0xFE:
                ok = False
            elif a == 0xFF:
                e = D.b(base + self.pulindex + 1)
                c = e
                a = D.b(base + e)
            if ok:
                self.pulsvalu = a
                self.pulindex = (c + 1) & 0xFF
        # glide
        if self.gldspeed and self.lengcopy < self.glddelay and not C:
            freq = self.lofrq | self.hifrq << 8
            dest = D.w(D.t['FRQTABLE'] + 2 * self.destnote)
            if self.glddirec >= 0x80:
                lo = self.lofrq + self.gldspeed
                if lo > 0xFF:
                    self.hifrq = (self.hifrq + 1) & 0xFF
                self.lofrq = lo & 0xFF
                done = dest < (self.lofrq | self.hifrq << 8)
            else:
                lo = self.lofrq - self.gldspeed
                if lo < 0:
                    self.hifrq = (self.hifrq - 1) & 0xFF
                self.lofrq = lo & 0xFF
                done = (self.lofrq | self.hifrq << 8) < dest
            if done:
                self.realnote = self.destnote
                self.lofrq = dest & 0xFF
                self.hifrq = dest >> 8
                self.gldspeed = 0
            self.amp()
            self.arp()
            return
        # vibrato
        if self.fx01 & 0x0F and (self.lengcopy < self.vibdelay if C else self.vibdelay >= self.lengcopy):
            base = D.ptr('VIBTAB', self.fx01 & 0x0F)
            c = self.vibindex
            a = D.b(base + c)
            if a == 0x80:
                c = 0
                a = D.b(base)
            if a >= 0x80:
                lo = self.lofrq - ((-a) & 0xFF)
                if lo < 0:
                    self.hifrq = (self.hifrq - 1) & 0xFF
                self.lofrq = lo & 0xFF
            else:
                lo = self.lofrq + a
                if lo > 0xFF:
                    self.hifrq = (self.hifrq + 1) & 0xFF
                self.lofrq = lo & 0xFF
            self.vibindex = (c + 1) & 0xFF
        self.amp()
        self.arp()

    def amp(self):
        D = self.D
        base = D.ptr('AMPTAB', self.fx03 & 0x7F)
        a = D.b(base + self.ampindex)
        if a == 0xFE:
            return
        if self.ch == 3 and self.v.startswith('rhino'):
            pass                               # Rhino ch3: raw NR32 value
        elif self.v == 'rhinoC':
            a = (a << 4) & 0xFF                # C port: volume only, envelope bits dropped
        else:
            a = ((a << 4) | (a >> 4)) & 0xFF
        if self.ch == 3 and self.v in ('drac', 'mk'):
            a = ((a >> 1) | (a & 0x80)) & 0x60
        self.amplitud = a
        self.ampindex = (self.ampindex + 1) & 0xFF

    def arp(self):
        if not self.fx01 & 0x40:
            return
        D = self.D
        num = self.arpnumbo | 0x20 if self.fx01 & 0x80 else self.arpnumbo
        base = D.ptr('ARPTAB', num)
        c = self.arpindex
        a = D.b(base + c)
        if a == 0xFF:
            e = D.b(base + c + 1)
            if self.v == 'rhinoC':        # C port: the loop costs a frame
                self.arpindex = e
                return
            c = e
            a = D.b(base + e)
        if a == 0xFE:
            return
        if a < 0x80:
            a = (a + self.realnote) & 0xFF
            if self.v != 'rhinoC':
                a &= 0x7F
        else:
            a &= 0x7F
        self.arponoto = a
        self.arpindex = (c + 1) & 0xFF
        if self.ch == 4:
            if not self.v.startswith('rhino'):
                self.realnote = a
            return
        f = D.t['FRQTABLE'] + 2 * a
        self.lofrq = D.b(f); self.hifrq = D.b(f + 1)
