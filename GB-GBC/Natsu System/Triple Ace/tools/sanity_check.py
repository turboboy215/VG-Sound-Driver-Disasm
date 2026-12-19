"""Deliberately wrong models must be caught by the comparison.
usage: python tools/sanity_check.py"""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
import verify_emu as V
import synth_test as S
from emu import Harness
import model_natsu as M
from model_natsu import Model, rot_left


class NoInitFirst(Model):          # TA: SoundInit at the end of SoundPlay, as in the bank 7 copy
    def sound_play(self, n):
        self.ver = '1a'
        Model.sound_play(self, n)
        self.ver = '1b'


class DetuneNow(Model):            # detune used by the note in the same read
    def command(self, ch, a, p, c):
        r = Model.command(self, ch, a, p, c)
        if a == 0xF4:
            self.wr(self.DT, self.rd(p))
        return r


class NoteOffAtEnd(Model):         # versions 1 / 3 turning the note off at $FF, as version 2
    def command(self, ch, a, p, c):
        if a == 0xFF and self.ver != '2':
            self.note_off(ch)
        return Model.command(self, ch, a, p, c)


class SfxNoOffset(Model):          # version 1 sound effect bytes without the -24
    def set_period(self, b, idx):
        if self.in_sfx:
            idx = (idx + 24) & 0xFF
        Model.set_period(self, b, idx)

    def sfx_update(self):
        self.in_sfx = True
        Model.sfx_update(self)
        self.in_sfx = False
    in_sfx = False


class NoTrigger(Model):            # version 3 notes without the trigger bit
    def set_period(self, b, idx):
        v = self.ver
        self.ver = '1b'
        Model.set_period(self, b, idx)
        self.ver = v


class F6ArgAlways(Model):          # version 3: $F6 always reads its argument
    def command(self, ch, a, p, c):
        if a == 0xF6 and ch >= 2:
            return 0, p + 1, c
        return Model.command(self, ch, a, p, c)


class ResumeRunningOnly(Model):    # version 3: resume only the channels that were running
    def sound_resume(self):
        self.wr(0xFF25, 0xFF)


def run_songs(g, cls, nsongs=None):
    bad = 0
    sl = V.songs(g)[:nsongs] if nsongs else V.songs(g)
    for n in sl:
        q = V.queue_song(g, n, 3000)
        if diff(g, cls, q):
            bad += 1
    return bad, len(sl)


def run_mix(g, cls, n=12):
    bad = 0
    for s in range(n):
        if diff(g, cls, V.queue_mix(g, s * 7919 + 13, 6000)):
            bad += 1
    return bad, n


def run_synth(g, cls, n=4):
    bad = 0
    for s in range(n):
        path = S.build(g, 100 + s)
        q = S.queue(g, 100 + s, 4000)
        if diff(g, cls, q, path):
            bad += 1
    return bad, n


def diff(g, cls, q, path=None):
    h = Harness(g, path)
    a = h.run(q, V.ram_ranges(g))
    m = cls(g, path)
    for lo, hi in V.ram_ranges(g):
        for x in range(lo, hi):
            m.ram[x] = 0
    m.regs[0xFF25] = 0
    b = m.run(q, V.ent(g))
    return a != b


class RestoreB2(Model):
    """version 2 with b restored to the channel in every pass"""
    pass


def _restore_b(self, ch):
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
        if a & 0x7F:
            self.note_on(b, a & 0x7F)
        if a & 0x80:
            ln, gt = self.rd(self.rec(ch, 4)), self.rd(self.rec(ch, 5))
        else:
            ln, gt = self.rd(p), self.rd(p + 1)
            p = (p + 2) & 0xFFFF
        old = self.rd(self.rec(ch, 0))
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


RestoreB2.read_events2 = _restore_b

TESTS = [
    ('TA: SoundInit at the end of SoundPlay (bank 7 order)', 'TA', NoInitFirst, 'songs'),
    ('TA: detune used in the same read', 'TA', DetuneNow, 'songs'),
    ('TA: note-off at the end of a channel', 'TA', NoteOffAtEnd, 'songs'),
    ('TA: sound effect bytes without the -24', 'TA', SfxNoOffset, 'mix'),
    ('DK: notes without the trigger bit', 'DK', NoTrigger, 'songs'),
    ('DK: $F6 reads its argument on channels 2-3', 'DK', F6ArgAlways, 'synth'),
    ('DK: resume only restores NR51', 'DK', ResumeRunningOnly, 'mix'),
    ('PAB: channel restored after a short event', 'PAB', RestoreB2, 'synth'),
    ('AQ: detune used in the same read', 'AQ', DetuneNow, 'songs'),
]

if __name__ == '__main__':
    for name, g, cls, kind in TESTS:
        fn = {'songs': run_songs, 'mix': run_mix, 'synth': run_synth}[kind]
        bad, n = fn(g, cls)
        print('%-50s %s: %d of %d %s runs differ' % (name, g, bad, n, kind))
        sys.stdout.flush()
