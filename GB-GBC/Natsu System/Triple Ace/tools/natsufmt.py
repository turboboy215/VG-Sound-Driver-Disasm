"""Natsu System sound driver: per-game layout and data parsers."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from trace import Rom

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ver: '1a' (Triple Ace bank 7 copy), '1b' (Triple Ace), '2' (Panel Action Bingo), '3' (Doraemon Kart, Aqualife)
GAMES = {
    'TA7': dict(rom='TA.gb', ver='1a', title='Triple Ace (bank 7 copy, unused)',
                code_bank=7, data_bank=7,
                entries=dict(SfxPlay=0x4000, SfxUpdate=0x4026, SoundPlay=0x4070, SoundInit=0x40A8,
                             SoundUpdate=0x410C),
                period=0x4295, noise=0x4278, noise_n=3, wave=0x40FC, nwaves=1,
                sfx_table=0x433D, nsfx=14, song_table=0x4444, nsongs=8,
                ram=dict(mask=0xFFC1, recs=0xFFC2, recsize=8, sfx_lo=0xFFE2, sfx_hi=0xFFE3, sfx_cnt=0xFFE4,
                         tmp=0xFFE5, base_lo=0xFFE7, base_hi=0xFFE8, detune=0xFFE9)),
    'TA': dict(rom='TA.gb', ver='1b', title='Triple Ace',
               code_bank=0, data_bank=1,
               entries=dict(SfxPlay=0x2D7E, SfxUpdate=0x2DA4, SoundPlay=0x2DEE, SoundInit=0x2E28,
                            SoundUpdate=0x2E98),
               period=0x302D, noise=0x3004, noise_n=9, wave=0x2E88, nwaves=1,
               sfx_table=0x30D5, nsfx=14, song_table=0x4000, nsongs=13,
               ram=dict(mask=0xFFC3, recs=0xFFC4, recsize=8, sfx_lo=0xFFE4, sfx_hi=0xFFE5, sfx_cnt=0xFFE6,
                        tmp=0xFFE7, base_lo=0xFFE9, base_hi=0xFFEA, detune=0xFFEB)),
    'PAB': dict(rom='PAB.gb', ver='2', title='Panel Action Bingo',
                code_bank=0, data_bank=3,
                entries=dict(SfxPlay=0x33B3, SfxUpdate=0x33DD, SoundPlay=0x342F, SoundInit=0x3487,
                             SoundUpdate=0x34EF),
                period=0x36CD, noise=0x36A3, noise_n=9, wave=0x34DF, nwaves=1,
                sfx_table=0x3775, nsfx=14, song_table=0x4000, nsongs=15,
                ram=dict(mask=0xC165, recs=0xC166, recsize=16, sfx_lo=0xC1A6, sfx_hi=0xC1A7, sfx_cnt=0xC1A8,
                         tempo_lo=0xC1A9, tempo_hi=0xC1AA,
                         tmp=0xFFAF, base_lo=0xFFB1, base_hi=0xFFB2, detune=0xFFB3, bank=0xFFAE)),
    'DK': dict(rom='DK.gb', ver='3', title='Doraemon Kart',
               code_bank=2, data_bank=2,
               entries=dict(JumpTable=0x4000, SfxPlay=0x4018, SfxUpdate=0x4042, SoundPlay=0x409F,
                            SoundStop=0x40D9, SoundResume=0x40E2, SoundInit=0x40EC, SoundUpdate=0x413F,
                            LoadWave=0x43BF),
               period=0x4317, noise=0x42ED, noise_n=9, wave=0x43DD, nwaves=7,
               sfx_table=0x54D7, nsfx=31, song_table=0x444D, nsongs=18,
               ram=dict(mask=0xCBC0, recs=0xCBC1, recsize=8, sfx_lo=0xCBE1, sfx_hi=0xCBE2, sfx_cnt=0xCBE3,
                        tmp=0xFFDE, base_lo=0xFFE0, base_hi=0xFFE1, detune=0xFFE2)),
    'AQ': dict(rom='AQ.gbc', ver='3', title='Aqualife',
               code_bank=2, data_bank=2,
               entries=dict(JumpTable=0x4000, SfxPlay=0x4018, SfxUpdate=0x4042, SoundPlay=0x409F,
                            SoundStop=0x40D9, SoundResume=0x40E2, SoundInit=0x40EC, SoundUpdate=0x413F,
                            LoadWave=0x43BF),
               period=0x4317, noise=0x42ED, noise_n=9, wave=0x5952, nwaves=None,
               sfx_table=0x57A5, nsfx=31, song_table=0x43DD, nsongs=16,
               ram=dict(mask=0xDF06, recs=0xDF07, recsize=8, sfx_lo=0xDF27, sfx_hi=0xDF28, sfx_cnt=0xDF29,
                        tmp=0xFFE0, base_lo=0xFFE2, base_hi=0xFFE3, detune=0xFFE4)),
}


ORIGINAL = {'TA.gb': 'Triple Ace (U) (Unreleased) [!].gb', 'PAB.gb': 'Panel Action Bingo (U) [!].gb',
            'DK.gb': 'Doraemon Kart (J) [S].gb', 'AQ.gbc': 'Aqualife (J) [C][!].gbc'}


def rom_path(g):
    """roms\\TA.gb etc., or the original file name in the folder above tools\\"""
    short = GAMES[g]['rom']
    p = os.path.join(ROOT, 'roms', short)
    if os.path.exists(p):
        return p
    return os.path.join(ROOT, ORIGINAL[short])


def rom_of(g):
    return Rom(rom_path(g))


class Event:
    def __init__(self, addr, kind, raw, args=None, target=None):
        self.addr = addr
        self.kind = kind
        self.raw = raw          # list of bytes
        self.args = args or []
        self.target = target    # absolute address for jumps

    def __repr__(self):
        return '%04X %s %s' % (self.addr, self.kind, ' '.join('%02X' % b for b in self.raw))


def parse_event(rom, bank, a, base, ver, ch=None):
    rd = lambda x: rom.rd(bank, x)
    b = rd(a)
    if b == 0xFF:
        return Event(a, 'end', [b])
    if b == 0xF0:
        off = rd(a + 1) | rd(a + 2) << 8
        return Event(a, 'jump', [b, rd(a + 1), rd(a + 2)], target=(base + off) & 0xFFFF)
    if b == 0xF1:
        return Event(a, 'loop_set', [b, rd(a + 1)], [rd(a + 1)])
    if b in (0xF2, 0xF3):
        off = rd(a + 2) | rd(a + 3) << 8
        return Event(a, 'loop' if b == 0xF2 else 'loop_if', [b, rd(a + 1), rd(a + 2), rd(a + 3)],
                     [rd(a + 1)], target=(base + off) & 0xFFFF)
    if b == 0xF4:
        return Event(a, 'detune', [b, rd(a + 1)], [rd(a + 1)])
    if ver == '3' and b in (0xF5, 0xF6):
        # $F6 on channels 2-3 and $F5 on channel 3 do not read their argument
        if ch is not None and (ch == 3 or (b == 0xF6 and ch == 2)):
            return Event(a, 'nop1', [b])
        return Event(a, 'reg1' if b == 0xF5 else 'reg2', [b, rd(a + 1)], [rd(a + 1)])
    if b >= 0xF0:
        return Event(a, 'nop', [b])
    if b & 0x80:
        return Event(a, 'note_r', [b], [b & 0x7F])
    return Event(a, 'note', [b, rd(a + 1), rd(a + 2)], [b, rd(a + 1), rd(a + 2)])


def song_headers(g):
    G = GAMES[g]
    rom = rom_of(g)
    bank = G['data_bank']
    out = []
    for i in range(G['nsongs']):
        p = rom.w(bank, G['song_table'] + 2 * i)
        out.append(p)
    return out


def parse_stream(rom, bank, start, base, ver, ch=None):
    """follow a stream; returns dict addr->Event (all reachable events)"""
    evs = {}
    todo = [start]
    while todo:
        a = todo.pop()
        while a not in evs:
            e = parse_event(rom, bank, a, base, ver, ch)
            evs[a] = e
            if e.target is not None:
                todo.append(e.target)
            if e.kind in ('end', 'jump'):
                break
            a += len(e.raw)
    return evs


def parse_song(g, p):
    G = GAMES[g]
    rom = rom_of(g)
    bank = G['data_bank']
    hdr = [rom.rd(bank, p)] + [rom.w(bank, p + 1 + 2 * c) for c in range(4)]
    streams = []
    for c in range(4):
        s = (p + hdr[1 + c]) & 0xFFFF
        streams.append((s, parse_stream(rom, bank, s, p, G['ver'], c)))
    return hdr, streams


def sfx_list(g):
    G = GAMES[g]
    rom = rom_of(g)
    bank = G['code_bank']
    return [rom.w(bank, G['sfx_table'] + 2 * i) for i in range(G['nsfx'])]


def parse_sfx(g, p):
    """returns list of (addr, kind, raw) for one sound effect"""
    G = GAMES[g]
    rom = rom_of(g)
    bank = G['code_bank']
    out = {}
    a = p
    while a not in out:
        b = rom.rd(bank, a)
        if b == 0xFF:
            out[a] = ('end', [b])
            break
        if G['ver'] == '3' and b == 0xF0:
            t = rom.w(bank, a + 1)
            out[a] = ('jump', [b, rom.rd(bank, a + 1), rom.rd(bank, a + 2)], t)
            a = t
            continue
        out[a] = ('off' if b == 0 else 'note', [b])
        a += 1
    return out
