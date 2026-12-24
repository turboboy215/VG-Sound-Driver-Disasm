"""Deliberately wrong models must be caught by the emulator comparison. Writes logs/sanity.log."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model_tk
from model_tk import Model, Abort, mul_3b95, PERIODS
import verify_emu, tkfmt
from verify_emu import Pair


class NoTrigger(Model):
    def wr(self, a, v):
        if a in (0xFF14, 0xFF19) and getattr(self, '_in_note', False): v &= 0x7F
        super().wr(a, v)
    def pulse_cmd(self, b):
        self._in_note = (b == 1)
        try: return super().pulse_cmd(b)
        finally: self._in_note = False


class FullMultiply(Model):
    def envelope(self):
        old = model_tk.mul_3b95
        model_tk.mul_3b95 = lambda c, b: c * (b & 0x1F)
        try: super().envelope()
        finally: model_tk.mul_3b95 = old


class NoAbort(Model):
    def pulse_cmd(self, b):
        if b == 8:
            reg = (self.mem[0xDE13] + 0x12) & 0xFF
            self.wr(0xFF00 | reg, 0); self.mem[0xDE05] = 0
            return False
        return super().pulse_cmd(b)


class TwoTicks(Model):
    def _update(self):
        if self.mem[0xDE7E] & 1:
            c = 0; a = self.mem[0xDE80]
            if a >= 0x95: c += 1; a = (a - 0x96) & 0xFF
            s = a + self.mem[0xDE81]
            if s > 0xFF: c += 1
            a = s & 0xFF
            if a >= 0x95: a = (a - 0x96) & 0xFF; c += 1
            self.mem[0xDE81] = a
            if c:
                for _ in range(c): self.tick()
            else: self.no_tick()
        self.sfx_update()


class Ch1Envelope(Model):
    def tick(self):
        s = model_tk.CH[1]
        w = self.mem[s + 5]
        super().tick()
        if w > 1:
            self.set_ch(1, 5); self.load6(s + 7); self.envelope(); self.save6(s + 7)


class WaveKeepsTable(Model):
    def read_wave(self):
        orig = self.pulse_loop
        self.pulse_loop = lambda: None
        try:
            # after next_block, continue reading with the wave table
            self.setbank(self.mem[0xDE7B])
            while True:
                b = self.get()
                if b & 0x80: self.mem[0xDE05] = b & 0x7F; return
                if b == 7: self.next_block(); continue
                self._wave_cmd(b)
        finally:
            self.pulse_loop = orig
    def _wave_cmd(self, b):
        # reuse the real reader for one command by feeding it through a tiny stream
        if b == 1:
            n = self.get()
            if n & 0x80: self.mem[0xDE06] = self.get()
            p = PERIODS + ((((n & 0x7F) - 0x21) & 0xFF) << 1)
            self.wr(0xFF1B, 0); self.wr(0xFF1D, self.rd(p)); self.wr(0xFF1A, 0x80)
            hi = self.rd(p + 1)
            if not (self.io_read(0x26) & 4): hi |= 0x80
            self.wr(0xFF1E, hi); self.wr(0xFF1C, 0x40); self.wr(0xFF1A, 0x80)
            self.mem[0xDE0B] |= 4; self.mem[0xDE0A] = 1; self.mem[0xDE07] = 1
        elif b == 2: self.wr(0xFF1D, 0xFF); self.wr(0xFF1E, 7)
        elif b in (3, 6):
            x = self.get()
            if b == 6: self.mem[0xDE80] = x
        elif b == 4: self.load_wave(self.rw(model_tk.WAVE_PTRS + ((self.get() << 1) & 0xFF)))
        elif b == 8: self.wr(0xFF1C, 0); self.mem[0xDE05] = 0


VARIANTS = [('notes without the trigger bit', NoTrigger), ('envelope time = value x velocity (no 8-bit shifts)', FullMultiply),
            ('pulse snd_end does not end SoundUpdate', NoAbort), ('two ticks when the tempo counter passes 150 twice', TwoTicks),
            ('pulse 2 envelope also runs between reads', Ch1Envelope), ('wave channel keeps its command table after next_block', WaveKeepsTable)]


def main():
    rp = os.path.join(tkfmt.ROOT, 'roms', 'DKP.gbc')
    if not os.path.exists(rp): rp = os.path.join(tkfmt.ROOT, tkfmt.ROMNAME)
    lines = []
    for desc, cls in VARIANTS:
        p = Pair(rp, cls)
        bad = 0
        for s in range(tkfmt.NUM_SONGS):
            p.reset(); p.do('play', s)
            for _ in range(1500): p.do('update')
            bad += bool(p.diff); p.diff = None; p.steps = 0
        sb = 0
        for x in range(tkfmt.NUM_SFX):
            p.reset(); p.do('play', 1)
            for _ in range(10): p.do('update')
            p.do('sfx', x)
            for _ in range(200): p.do('update')
            sb += bool(p.diff); p.diff = None; p.steps = 0
        lines.append('%-55s %2d of %d songs, %2d of %d sound effects differ' % (desc, bad, tkfmt.NUM_SONGS, sb, tkfmt.NUM_SFX)); print(lines[-1])
        p.e.close()
    os.makedirs(os.path.join(tkfmt.ROOT, 'logs'), exist_ok=True)
    open(os.path.join(tkfmt.ROOT, 'logs', 'sanity.log'), 'w').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
