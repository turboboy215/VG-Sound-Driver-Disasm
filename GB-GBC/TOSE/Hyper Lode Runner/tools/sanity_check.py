"""Deliberately wrong models must be caught by the emulator comparison.

python tools/sanity_check.py        (each case: 12 random scenarios of 3000 updates)
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model_tose as MT
import verify_emu as V
from model_tose import Model


def case_yc_claim():
    """YC with the CS4 claim check on every NRx2 write (VolSlide, $A0)"""
    orig = Model.write_nrx2
    def w(self, a):
        self.check()
        return orig(self, a)
    return 'YC', {'write_nrx2': w}


def case_kbb_a0():
    """KBB $A0 writes the new volume (instead of $08)"""
    orig = Model.cmd_a
    def c(self, cc, x):
        if (cc & 15) == 0:
            w = self.w
            w[MT.VOL] = ((x << 4) | (x >> 4)) & 255
            if not (self.claimed & self.chanbits):
                self.nrx2_v3(w[MT.VOL])
            return False
        return orig(self, cc, x)
    return 'KBB', {'cmd_a': c}


def case_kbb_speed():
    """KBB with the version 2 speed counter"""
    orig = Model.active
    def act(self):
        self.v = 2
        try:
            orig(self)
        finally:
            self.v = 3
    return 'KBB', {'active': act}


def case_kbb_nr32():
    """KBB: NR32 read back without the unused bits"""
    def rd(self, reg):
        if reg == 0xFF26:
            return 0x80 | (4 if self.ch3on else 0)
        return self.hw.get(reg, 0)
    return 'KBB', {'rd_hw': rd}


def case_cs4_init():
    """CS4 SoundInit with a ret (no sounds $FF, 0, 1, 2)"""
    orig = Model.init
    def init(self):
        self.v = 2
        try:
            orig(self)
        finally:
            self.v = '2b'
    return 'CS4', {'init': init}


def case_hlr_nr51():
    """HLR SoundPlay removes the old channel from NR51 (as version 2)"""
    orig = Model.play
    def play(self, a):
        so = self.rb(self.t['table'] + (a & 255) * 4)
        if self.slots[so] != 0xFF:
            self.nr51 &= ~(0x11 << (self.slots[(so + 1) & 255] & 3)) & 255
        return orig(self, a)
    return 'HLR', {'play': play}


def case_no_clamp(game):
    """period low byte not clamped to 2..253 (vibrato base)"""
    orig_wreg = Model.wreg
    orig_note = Model.note
    def wreg(self, c, a):
        if c == 0x13:
            self._rawlo = a
        return orig_wreg(self, c, a)
    def note(self, c, x):
        self._rawlo = None
        orig_note(self, c, x)
        if self._rawlo is not None:
            self.w[MT.FRLO] = self._rawlo
    return game, {'wreg': wreg, 'note': note}


def cfg4(game, doc, **kw):
    def case():
        return game, {'__cfg4__': kw}
    case.__doc__ = doc
    return case


def case_lrk_noclobber():
    """LRK: the wave reload at a note keeps the period (no hl clobber)"""
    return 'LRK', {'clobber': False}


CASES4 = [case_lrk_noclobber,
          cfg4('BRM', 'BRM: wave reload at a note keeps the period', clobber=False),
          cfg4('BRM', 'BRM: SoundPlay takes the old channel from the channel byte (not the step high byte)', realchan=True),
          cfg4('STK', 'STK: reload flag tests the channel bits only (not the whole hChan)', chan_low=True),
          cfg4('STK', 'STK: speed accumulator starts at the speed (as BRM)', acc_start=True),
          cfg4('BRM', 'BRM: wave command writes NR30 = 0 before the claim check (as STK)', a1_nr30_first=True)]

def case_gbh_tempo():
    """GBH: the tempo is read once per frame (not again after each event)"""
    from model5 import Model5
    orig = Model5.sequence
    def seq(self):
        t = self.g('tempo')
        cur = self.g('cur')
        if cur & 0xF0:
            return orig(self)
        m = self.m
        t = t or 1
        while True:
            l, h = m[0xFFDB], m[0xFFDC]
            if not (h == 0 and l < t):
                v = ((h << 8) | l) - t
                m[0xFFDB] = v & 255
                m[0xFFDC] = (v >> 8) & 255
                return
            m[0xFFDD] = l
            m[0xFFDB] = l
            self.event()
            if self.g('ended') & cur:
                return
    return 'GBH', {'__cls__': Model5, 'sequence': seq}


def case_gbh_apu():
    """GBH: NR52 = 0 does not clear the registers (NR21 read back keeps its duty)"""
    from model5 import Model5
    def wr(self, reg, val):
        val &= 255
        self.log.append((self.step_no, reg, val))
        self.hw[reg] = val
    return 'GBH', {'__cls__': Model5, 'wr': wr}


def case_gbh_fade():
    """GBH: SoundPlay does not cancel SoundFadeOut"""
    from model5 import Model5
    orig = Model5.play
    def play(self, a):
        f = self.g('fade')
        orig(self, a)
        self.sg('fade', f)
    return 'GBH', {'__cls__': Model5, 'play': play}


CASES_B3 = [cfg4('HKB', 'HKB without ClearLength (NRx1 not rewritten after a trigger)', clearlen=False),
            cfg4('HKB', 'HKB: unused channels stay in NR51', nr51_claimed=False),
            cfg4('LK2', 'LK2: SyncApply writes byte 5 (the Bakuchou bug)', sync_ofs=5),
            cfg4('DWM', 'DWM: SyncApply writes hSpeed (byte 5) instead of hBank', sync_ofs=5),
            cfg4('MGS', 'MGS: the echo does not shorten the note', echo_noshort=True),
            case_gbh_tempo, case_gbh_apu, case_gbh_fade]

CASES_B4 = [cfg4('TOP', 'TOP: $AC plays its part once whatever n is', call_once=True, only='calls'),
            cfg4('TOP', 'TOP: SoundPlay does not clear the call counter', call_keep=True),
            cfg4('ELI', 'ELI: the echo does not shorten the note', echo_noshort=True),
            cfg4('MAR', 'MAR: wave reload at a note keeps the period', clobber=False, only='poke'),
            cfg4('MAR', 'MAR without ClearLength', clearlen=False),
            cfg4('TOP', 'TOP: unused channels stay in NR51', nr51_claimed=False)]

CASES = [case_yc_claim, case_kbb_a0, case_kbb_speed, case_kbb_nr32, case_cs4_init, case_hlr_nr51,
         lambda: case_no_clamp('YC')]


def run(case, steps=600):
    game, over = case()
    doc = (case.__doc__ or 'period low byte not clamped to 2..253 (vibrato base)').strip()
    old = {}
    if '__cfg4__' in over:
        from model4 import CFG4
        save = dict(CFG4[game])
        CFG4[game].update(over['__cfg4__'])
        try:
            bad = getattr(V, CFG4[game]['only'])(game) if 'only' in CFG4[game] else V.mix(game, 12, 3000)
        finally:
            CFG4[game].clear(); CFG4[game].update(save)
        only = over['__cfg4__'].get('only')
        what = f'{bad} sounds differ (test "{only}")' if only else f'{bad} of 12 scenarios differ'
        print(f'SANITY {game}: {doc}: {what}')
        return
    cls = over.pop('__cls__', Model)
    for k, v in over.items():
        old[k] = cls.__dict__.get(k)
        setattr(cls, k, v)
    try:
        bad = V.mix(game, 12, 3000)
    finally:
        for k, v in old.items():
            if v is None:
                delattr(cls, k)
            else:
                setattr(cls, k, v)
    print(f'SANITY {game}: {doc}: {bad} of 12 scenarios differ')


if __name__ == '__main__':
    import io, contextlib
    if sys.argv[1:2] == ['v4']:
        CASES = CASES4
        sys.argv.pop(1)
    elif sys.argv[1:2] == ['b3']:
        CASES = CASES_B3
        sys.argv.pop(1)
    elif sys.argv[1:2] == ['b4']:
        CASES = CASES_B4
        sys.argv.pop(1)
    sel = [int(x) for x in sys.argv[1:]] or range(len(CASES))
    for i in sel:
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            run(CASES[i])
        print([l for l in buf.getvalue().splitlines() if l.startswith('SANITY')][0])
