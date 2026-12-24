"""Python model of the Takamoto sound driver (Doraemon - Kimi to Pet no Monogatari), written from the
documentation. It works on the driver's own RAM layout ($DE00-$DF0D) so that its state can be compared
with the emulator byte for byte. Every sound register write is logged as (register, value)."""

WORK = 0xDE00
CH = [0xDE19, 0xDE29, 0xDE39, 0xDE49]
SFX1, SFX4 = 0xDE59, 0xDE66
RINGS = [0xDE8E, 0xDEAE, 0xDECE, 0xDEEE]
PERIODS = 0x3DE5
WAVE_PTRS = 0x3EE5
WAVE0 = 0x3EB5
ENV_TABLE = 0x3EED


class Model:
    def __init__(self, rom):
        self.rom = rom
        self.mem = bytearray(0x10000)
        self.io = bytearray(0x100)
        self.bank = 1
        self.log = []
        self.ch3_on = False
        self.aborted = False

    # ---------------- memory helpers
    def rd(self, a):
        a &= 0xFFFF
        if a < 0x4000: return self.rom[a]
        if a < 0x8000: return self.rom[self.bank * 0x4000 + a - 0x4000]
        if a >= 0xFF00: return self.io_read(a & 0xFF)
        return self.mem[a]

    def wr(self, a, v):
        a &= 0xFFFF; v &= 0xFF
        if a >= 0xFF00: self.io_write(a & 0xFF, v); return
        if a < 0x8000: return
        self.mem[a] = v

    def rw(self, a): return self.rd(a) | self.rd(a + 1) << 8

    def ww(self, a, v): self.wr(a, v & 0xFF); self.wr(a + 1, v >> 8)

    def io_read(self, r):
        if r == 0x26:
            return 0xF0 | (4 if self.ch3_on else 0) | (self.io[0x26] & 0x0B)
        return self.io[r]

    def io_write(self, r, v):
        if 0x10 <= r <= 0x3F:
            self.log.append((0xFF00 | r, v))
        self.io[r] = v
        if r == 0x1A and not (v & 0x80): self.ch3_on = False
        if r == 0x1E and (v & 0x80) and (self.io[0x1A] & 0x80): self.ch3_on = True

    def setbank(self, a):
        if a: self.bank = a

    # ---------------- public entry points
    def sound_init(self):                       # $3011
        for a in range(0xDE19, 0xDE19 + 0xF5): self.mem[a] = 0
        self.reset_hw()
        self.ww(0xDE75, 0x4000); self.ww(0xDE73, 0x3F46); self.ww(0xDE77, 0x55A2)

    def reset_hw(self):                         # $3DA9
        self.ww(0xDE10, ENV_TABLE)
        self.load_wave(WAVE0)
        self.wr(0xFF26, 0x80); self.wr(0xFF24, 0x77); self.wr(0xFF25, 0xFF)

    def load_wave(self, src):                   # $3DC2
        self.wr(0xFF1A, 0)
        for i in range(16): self.wr(0xFF30 + i, self.rd(src + i))

    def busy(self, on):
        v = self.mem[0xDE79]
        self.mem[0xDE79] = (v | 2) if on else (v & 0xFD)

    def music_stop(self):                       # $3D5B
        self.mem[0xDE7E] = 0
        self.wr(0xFF12, 0); self.wr(0xFF17, 0); self.wr(0xFF21, 0)
        self.reset_hw()

    def sfx_stop(self):                         # $3D6C
        self.mem[0xDE85] = 0
        if self.mem[0xDE5E]:
            self.wr(0xFF12, 8); self.wr(0xFF14, 0x80); self.wr(0xFF10, 0)
            self.mem[0xDE5E] = 0
            self.mem[0xDE64] &= 0xFB
            self.mem[0xDE24] &= 0xF3
        if self.mem[0xDE6B]:
            self.wr(0xFF21, 0)
            self.mem[0xDE6B] = 0
            self.mem[0xDE54] &= 0xF3

    def music_status(self):                     # $3D16
        return self.mem[0xDE1E] | self.mem[0xDE2E] | self.mem[0xDE3E] | self.mem[0xDE4E]

    def sfx_status(self):                       # $3D3D
        return self.mem[0xDE5E] | self.mem[0xDE6B]

    def music_play(self, n):                    # $3C53
        self.busy(True)
        e = (self.rw(0xDE73) + 0x0A + ((3 * n) & 0xFF)) & 0xFFFF
        bank = self.rd(e)
        self.mem[0xDE7B] = bank
        self.setbank(bank)
        hdr = (self.rw(e + 1) + self.rw(0xDE75)) & 0xFFFF
        self.mem[0xDE7C] = hdr >> 8; self.mem[0xDE7D] = hdr & 0xFF
        self.mem[0xDE7F] = self.rd(hdr + 1)
        for ch in range(4):
            start = (self.rw(hdr + 2 + 2 * ch) + self.rw(0xDE75)) & 0xFFFF
            self.channel_start(CH[ch], start)
            self.mem[CH[ch] + 0x0B] = 0
        self.mem[0xDE80] = 0x3C
        self.mem[0xDE7E] |= 1
        self.busy(False)

    def channel_start(self, s, blk):            # $3B36
        self.block_set(s, blk)
        self.mem[s + 5] = 1
        self.mem[WORK + 0] = self.mem[s]; self.mem[WORK + 1] = self.mem[s + 1]
        # $38A8: clears the record's +D..+F, then reads 8 bits with the WORK bit buffer
        self.mem[s + 0x0D] = self.mem[s + 0x0E] = self.mem[s + 0x0F] = 0
        self.ww(0xDE8C, self.rw(0x395F))
        self.read8(self.rd(0x3960))             # a = high byte of the ring pointer just loaded
        self.mem[s] = self.mem[WORK]; self.mem[s + 1] = self.mem[WORK + 1]

    def block_set(self, s, blk):                # $3B57: hl=s, de=block header
        b = self.rd(blk)
        d = (blk + 4) & 0xFFFF
        self.mem[s] = d & 0xFF; self.mem[s + 1] = d >> 8
        self.mem[s + 2] = b
        self.mem[s + 3] = d & 0xFF; self.mem[s + 4] = d >> 8

    def sfx_play(self, n):                      # $3BE5
        self.busy(True)
        self.setbank(0x20)
        base = self.rw(0xDE77)
        h = (self.rw(base + ((2 * n) & 0xFF)) + base) & 0xFFFF
        fl = self.rd(h)
        self.mem[0xDE86] = fl
        if fl & 1:
            lo = self.rd(h + 1)
            p = (self.rw(h + 1) + base) & 0xFFFF
            self.sfx_init(SFX1, p, lo)
            self.mem[0xDE24] |= 8
        if self.mem[0xDE86] & 2:
            lo = self.rd(h + 3)
            p = (self.rw(h + 3) + base) & 0xFFFF
            self.sfx_init(SFX4, p, lo)
            self.mem[0xDE54] |= 8
        self.setbank(0x1D)
        self.busy(False)

    def sfx_init(self, s, p, a):                # $3BD1 (a = low byte of the offset)
        self.mem[s] = p & 0xFF; self.mem[s + 1] = p >> 8
        self.mem[s + 2] = self.mem[s + 3] = self.mem[s + 4] = a
        self.mem[s + 5] = 1
        self.mem[s + 6] = 0xFF
        for k in range(7, 12): self.mem[s + k] = 0

    # ---------------- decompression ($38D0 ...)
    def raw_byte(self):                         # $31DB
        p = self.rw(WORK)
        v = self.rd(p)
        self.ww(WORK, p + 1)
        return v

    def shiftF(self):
        F = self.mem[0xDE0F]
        c = F >> 7
        F = (F << 1) & 0xFF
        self.mem[0xDE0F] = F
        return c, F == 0

    def refill(self):
        v = self.raw_byte()
        c = v >> 7
        self.mem[0xDE0F] = ((v << 1) | 1) & 0xFF
        return c

    def bits(self, a, n):
        """read n bits into a (the unrolled reader after its first bit)."""
        for _ in range(n):
            c, z = self.shiftF()
            if z:
                self.mem[0xDE8A] = a
                c = self.refill()
            a = ((a << 1) | c) & 0xFF
        return a

    def read8(self, a):                         # $398B
        c, z = self.shiftF()
        if z:
            v = self.raw_byte()
            self.mem[0xDE8B] = v
            self.mem[0xDE0F] = 0
            return v
        a = ((a << 1) | c) & 0xFF
        return self.bits(a, 7)

    def ring(self):
        return self.rw(0xDE8C)

    def ring_put(self, v):                      # $38F7
        i = self.mem[0xDE0D]
        self.wr(self.ring() + i, v)
        self.mem[0xDE0D] = (i + 1) & 0x1F

    def get(self):                              # $38D0
        if self.mem[0xDE0E] == self.mem[0xDE0D]:
            self.token()
        i = self.mem[0xDE0E]
        v = self.rd(self.ring() + i)
        self.mem[0xDE0E] = (i + 1) & 0x1F
        return v

    def token(self):                            # $390E
        a = self.mem[0xDE0D]                    # register a still holds [$DE0D] from $38D0
        c, z = self.shiftF()
        if z:
            v = self.raw_byte()
            a = v
            c = v >> 7
            self.mem[0xDE0F] = ((v << 1) | 1) & 0xFF
        if c:
            v = self.read8(a)                   # a's old bits only show in $DE8A
            self.ring_put(v)
            return
        off = self.bits(0, 5)
        self.mem[0xDE89] = (off - 1) & 0xFF
        ln = self.bits(0, 3)
        n = (ln + 2) & 0xFF
        self.mem[0xDE88] = n
        while True:
            i = self.mem[0xDE89]
            v = self.rd(self.ring() + i)
            self.mem[0xDE89] = (i + 1) & 0x1F
            self.ring_put(v)
            n = (self.mem[0xDE88] - 1) & 0xFF
            self.mem[0xDE88] = n
            if n == 0: break

    # ---------------- update
    def load16(self, s):
        for k in range(16): self.mem[WORK + k] = self.mem[s + k]

    def save16(self, s):
        for k in range(16): self.mem[s + k] = self.mem[WORK + k]

    def load6(self, s):                         # $3B00: +7..+C from s (= record + 7)
        for k in range(6): self.mem[WORK + 7 + k] = self.mem[s + k]

    def save6(self, s):
        for k in range(6): self.mem[s + k] = self.mem[WORK + 7 + k]

    def set_ch(self, idx, reg):
        self.mem[0xDE12] = idx; self.mem[0xDE13] = reg

    def update(self):                           # $3043
        self.aborted = False
        if self.mem[0xDE79] & 2: return
        try:
            self._update()
        except Abort:
            self.aborted = True

    def _update(self):
        if self.mem[0xDE7E] & 1:
            c = 0
            a = self.mem[0xDE80]
            if a >= 0x95:
                c += 1; a = (a - 0x96) & 0xFF
            s = a + self.mem[0xDE81]
            if s > 0xFF: c += 1
            a = s & 0xFF
            if a >= 0x95:
                a = (a - 0x96) & 0xFF; c += 1
            self.mem[0xDE81] = a
            if c:
                self.tick()
            else:
                self.no_tick()
        self.sfx_update()

    def tick(self):
        # channel 0
        self.set_ch(0, 0)
        if self.pulse_tick(0, 0): pass
        self.set_ch(1, 5)
        s = CH[1]
        if self.mem[s + 5]:
            self.mem[s + 5] = (self.mem[s + 5] - 1) & 0xFF
            if self.mem[s + 5] == 0:
                self.read_channel(1, self.read_pulse)
            else:
                self.load6(s + 7); self.save6(s + 7)       # no envelope step here
        self.set_ch(2, 0x0A)
        s = CH[2]
        if self.mem[s + 5]:
            self.mem[s + 5] = (self.mem[s + 5] - 1) & 0xFF
            if self.mem[s + 5] == 0:
                self.read_channel(2, self.read_wave, env=False)
        self.set_ch(3, 0x0F)
        self.pulse_tick(3, 0x0F, reader=self.read_noise)

    def pulse_tick(self, ch, reg, reader=None):
        s = CH[ch]
        if not self.mem[s + 5]: return
        self.mem[s + 5] = (self.mem[s + 5] - 1) & 0xFF
        if self.mem[s + 5] == 0:
            self.read_channel(ch, reader or self.read_pulse)
        else:
            self.load6(s + 7); self.envelope(); self.save6(s + 7)

    def read_channel(self, ch, reader, env=True):
        s = CH[ch]
        self.load16(s)
        self.ww(0xDE8C, RINGS[ch])
        reader()
        if env: self.envelope()
        self.save16(s)

    def no_tick(self):                          # $3178
        for idx, reg, ch in ((0, 0, 0), (1, 5, 1), (3, 0x0F, 3)):
            self.set_ch(idx, reg)
            s = CH[ch]
            self.load6(s + 7); self.envelope(); self.save6(s + 7)

    # ---------------- event readers
    def read_pulse(self):                       # $31ED
        self.setbank(self.mem[0xDE7B])
        self.pulse_loop()

    def pulse_loop(self):                       # $31F6
        while True:
            b = self.get()
            if b & 0x80:
                self.mem[0xDE05] = b & 0x7F
                return
            if not self.pulse_cmd(b): return

    def pulse_cmd(self, b):
        """returns False when the read ends (wait stored or channel ended)."""
        if b == 1:                              # note
            n = self.get()
            if n & 0x80: self.mem[0xDE06] = self.get()
            self.mem[0xDE0A] = 0; self.mem[0xDE07] = 1
            if not (self.mem[0xDE0B] & 8):
                i = (((n & 0x7F) - 0x21) & 0xFF) << 1
                p = PERIODS + i
                reg = (self.mem[0xDE13] + 0x13) & 0xFF
                self.wr(0xFF00 | reg, self.rd(p))
                hi = self.rd(p + 1)
                self.mem[0xDE0C] = hi | 0x80
                self.wr(0xFF00 | ((reg + 1) & 0xFF), hi | 0x80) if False else self.wr(0xFF00 | ((reg + 1) & 0xFF), self.mem[0xDE0C])
                self.mem[0xDE0B] |= 4
                self.mem[0xDE0A] = 1; self.mem[0xDE07] = 1
            return True
        if b == 2: return self.release(self.pulse_loop)
        if b == 3: self.get(); return True
        if b == 4: self.instrument(self.get()); return True
        if b == 5: return True
        if b == 6: self.mem[0xDE80] = self.get(); return True
        if b == 7: self.next_block(); return True
        if b == 8:                              # $32DB: pops the return address: the whole update ends
            reg = (self.mem[0xDE13] + 0x12) & 0xFF
            self.wr(0xFF00 | reg, 0)
            self.mem[0xDE05] = 0
            raise Abort()
        raise Bad(b)

    def release(self, loop):                    # $3281 / $35BA
        e = self.rw(0xDE08)
        self.mem[0xDE07] = 1
        v = self.rd(e)
        if v == 0xFF:
            return 'pulse'
        self.mem[0xDE0A] = v
        return True

    def instrument(self, x):                    # $32A2 / $36C2 / $3813
        base = self.rw(0xDE10)
        off = self.rw(base + ((x << 1) & 0xFF) + 2)
        self.ww(0xDE08, base + off)

    def next_block(self):                       # $330C
        d = self.rw(0xDE03)
        ln = self.rw(d - 2)
        h = (d + ln) & 0xFFFF
        bc = self.rw(h)
        h += 2
        if bc == 0:
            blk = h
        else:
            blk = (self.rw(0xDE75) + bc) & 0xFFFF
        self.block_set(WORK, blk)
        # $38C1
        self.mem[0xDE0D] = self.mem[0xDE0E] = self.mem[0xDE0F] = 0
        self.read8(0)

    def read_wave(self):                        # $3440
        self.setbank(self.mem[0xDE7B])
        while True:
            b = self.get()
            if b & 0x80:
                self.mem[0xDE05] = b & 0x7F
                return
            if b == 1:
                n = self.get()
                if n & 0x80: self.mem[0xDE06] = self.get()
                i = (((n & 0x7F) - 0x21) & 0xFF) << 1
                p = PERIODS + i
                self.wr(0xFF1B, 0)
                self.wr(0xFF1D, self.rd(p))
                self.wr(0xFF1A, 0x80)
                hi = self.rd(p + 1)
                if not (self.io_read(0x26) & 4): hi |= 0x80
                self.wr(0xFF1E, hi)
                self.wr(0xFF1C, 0x40)
                self.wr(0xFF1A, 0x80)
                self.mem[0xDE0B] |= 4
                self.mem[0xDE0A] = 1; self.mem[0xDE07] = 1
            elif b == 2:
                self.wr(0xFF1D, 0xFF); self.wr(0xFF1E, 0x07)
            elif b == 3: self.get()
            elif b == 4:
                x = self.get()
                src = self.rw(WAVE_PTRS + ((x << 1) & 0xFF))
                self.load_wave(src)
            elif b == 5: pass
            elif b == 6: self.mem[0xDE80] = self.get()
            elif b == 7:
                self.next_block(); self.pulse_loop(); return
            elif b == 8:
                self.wr(0xFF1C, 0)
                self.mem[0xDE05] = 0
                return
            else: raise Bad(b)

    def read_noise(self):                       # $3544
        self.setbank(self.mem[0xDE7B])
        while True:
            b = self.get()
            if b & 0x80:
                self.mem[0xDE05] = b & 0x7F
                return
            if b == 1:
                n = self.get()
                if n & 0x80: self.mem[0xDE06] = self.get()
                self.mem[0xDE0A] = 0; self.mem[0xDE07] = 1
                self.wr(0xFF22, n & 0x7F)
                self.mem[0xDE0C] = 0x80
                self.mem[0xDE0B] |= 4
                self.mem[0xDE0A] = 1; self.mem[0xDE07] = 1
            elif b == 2:
                if self.release(None) == 'pulse':
                    self.pulse_loop(); return
            elif b == 3: self.get()
            elif b == 4:
                self.instrument(self.get()); self.pulse_loop(); return
            elif b == 5: pass
            elif b == 6: self.mem[0xDE80] = self.get()
            elif b == 7:
                self.next_block(); self.pulse_loop(); return
            elif b == 8:
                self.pulse_cmd(8)
            else: raise Bad(b)

    # ---------------- envelope ($3355)
    def envelope(self):
        if self.mem[0xDE05] == 0: return
        if self.mem[0xDE0B] & 8: return
        if not (self.mem[0xDE0B] & 4): return
        self.mem[0xDE07] = (self.mem[0xDE07] - 1) & 0xFF
        if self.mem[0xDE07]: return
        while True:
            e = (self.rw(0xDE08) + self.mem[0xDE0A]) & 0xFFFF
            while True:
                self.mem[0xDE0A] = (self.mem[0xDE0A] + 1) & 0xFF
                v = self.rd(e); e += 1
                if v == 0xFF:
                    self.mem[0xDE0B] &= 0xFB
                    if self.mem[0xDE13] == 0x0F:
                        self.wr(0xFF21, 0)
                    return
                if v >= 0xC0:
                    self.mem[0xDE0A] = (self.mem[0xDE0A] - (v & 0x3F)) & 0xFF
                    break                       # re-read from the pointer
                if v >= 0x80: continue
                vel = self.mem[0xDE06]
                self.mem[0xDE07] = (mul_3b95(v, vel) >> 4) & 0xFF
                self.mem[0xDE0A] = (self.mem[0xDE0A] + 1) & 0xFF
                x = self.rd(e)
                self.mem[0xDE15] = x
                hi = mul_3b6d(x >> 4, vel) & 0xF0
                b = hi | (x & 0x0F)
                self.out_env(b)
                return

    def out_env(self, b):
        reg2 = (self.mem[0xDE13] + 0x12) & 0xFF
        if not (self.mem[0xDE0C] & 0x80):
            if self.io_read(reg2) == b: return
        self.mem[0xDE16] = b
        self.mem[0xDE17] = self.mem[0xDE0C] | 0x80
        self.mem[0xDE0C] &= 0x7F
        self.mem[0xDE18] = 0x3F
        cur = self.io_read(reg2)
        d = self.mem[0xDE17]
        a = self.mem[0xDE16]
        if a < 0x80 or a != cur:
            self.wr(0xFF00 | reg2, a)
        self.wr(0xFF00 | ((reg2 + 2) & 0xFF), d)
        self.wr(0xFF00 | ((reg2 - 1) & 0xFF), 0x3F)

    # ---------------- sound effects
    def sfx_update(self):
        self.sfx_pulse()
        self.sfx_noise()

    def sfx_load(self, s):                      # $3603
        self.mem[0xDE00] = self.mem[s]; self.mem[0xDE01] = self.mem[s + 1]
        for k in range(5, 13): self.mem[WORK + k] = self.mem[s + k]

    def sfx_save(self, s):                      # $3715
        self.mem[s] = self.mem[0xDE00]
        for k in (1, 2, 3, 4): self.mem[s + k] = self.mem[0xDE01]
        for k in range(5, 13): self.mem[s + k] = self.mem[WORK + k]

    def sfx_pulse(self):                        # $35ED
        self.set_ch(4, 0) if False else None
        self.mem[0xDE12] = 4; self.mem[0xDE13] = 0
        self.setbank(0x20)
        s = SFX1
        w = self.mem[s + 5]
        if w == 0 or w == 0x7F: return
        w = (w - 1) & 0xFF; self.mem[s + 5] = w
        if w:
            self.mem[0xDE12] = 0; self.mem[0xDE13] = 0
            self.load6(s + 7); self.envelope(); self.save6(s + 7)
            return
        self.sfx_load(s)
        p = self.rw(WORK)
        while True:
            b = self.rd(p); p += 1
            if b & 0x80:
                self.mem[0xDE05] = b & 0x7F
                self.ww(WORK, p)
                break
            if b == 1:
                self.wr(0xFF13, self.rd(p)); self.wr(0xFF14, self.rd(p + 1))
                self.mem[0xDE0C] = self.rd(p + 1) | 0x80; p += 2
            elif b == 8: self.wr(0xFF10, self.rd(p)); p += 1
            elif b == 9:
                o = self.rd(p); p += 1
                p = (p + (o - 256 if o & 0x80 else o)) & 0xFFFF
            elif b == 5:
                self.mem[0xDE0A] = 1; self.mem[0xDE07] = 1
                self.mem[0xDE0C] |= 0x80
                self.mem[0xDE0B] |= 4
                self.mem[0xDE06] = 0x10
            elif b == 2: self.mem[0xDE06] = self.rd(p); p += 1
            elif b == 3: self.instrument(self.rd(p)); p += 1
            elif b == 4: pass
            elif b == 6:
                self.wr(0xFF12, 8); self.wr(0xFF14, 0x80); self.wr(0xFF10, 0)
                self.mem[0xDE05] = 0
                self.mem[0xDE0B] &= 0xFB
                self.mem[0xDE24] &= 0xF3
                break
            else: raise Bad(('sfx1', b))
        self.mem[0xDE12] = 0; self.mem[0xDE13] = 0
        self.envelope()
        self.sfx_save(s)

    def sfx_noise(self):                        # $375B
        self.mem[0xDE12] = 5; self.mem[0xDE13] = 0x0F
        self.setbank(0x20)
        s = SFX4
        w = self.mem[s + 5]
        if w == 0 or w == 0x7F: return
        w = (w - 1) & 0xFF; self.mem[s + 5] = w
        if w:
            self.load6(s + 7); self.envelope(); self.save6(s + 7)
            return
        self.sfx_load(s)
        p = self.rw(WORK)
        while True:
            b = self.rd(p); p += 1
            if b & 0x80:
                self.mem[0xDE05] = b & 0x7F
                self.ww(WORK, p)
                break
            if b == 1:
                self.wr(0xFF13, self.rd(p)); self.wr(0xFF14, self.rd(p + 1))
                self.mem[0xDE0C] = self.rd(p + 1) | 0x80; p += 2
            elif b == 7: self.wr(0xFF22, self.rd(p)); p += 1
            elif b == 5:
                self.mem[0xDE0A] = 1; self.mem[0xDE07] = 1
                self.mem[0xDE0C] |= 0x80
                self.mem[0xDE0B] |= 4
            elif b == 2: self.mem[0xDE06] = self.rd(p); p += 1
            elif b == 3: self.instrument(self.rd(p)); p += 1
            elif b == 4: pass
            elif b == 6:
                self.wr(0xFF00 | ((self.mem[0xDE13] + 0x12) & 0xFF), 0)
                self.mem[0xDE05] = 0
                self.mem[0xDE54] &= 0xF3
                break
            else: raise Bad(('sfx4', b))
        self.mem[0xDE12] = 5; self.mem[0xDE13] = 0x0F
        self.envelope()
        self.sfx_save(s)


def mul_3b95(c, b):
    """$3B95: c times the low 5 bits of b, but c is shifted in 8 bits: the sum of (c << k) & $FF
    for each set bit k (16-bit sum)."""
    s = 0
    for k in range(5):
        if b >> k & 1: s += (c << k) & 0xFF
    return s


def mul_3b6d(c, b):
    """$3B6D: the same, but the sum is 8-bit."""
    return mul_3b95(c, b) & 0xFF


class Abort(Exception):
    pass


class Bad(Exception):
    pass
