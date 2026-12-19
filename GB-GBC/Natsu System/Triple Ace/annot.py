"""Routine and label names. TA's names are carried to the other builds by code alignment;
a few names are given per build."""
import difflib
import re
import sys
import os
sys.path.insert(0, os.path.dirname(__file__))
from natsufmt import GAMES, rom_of
from trace import trace

# Triple Ace (version 1b) names: address -> (name, comment)
TA_NAMES = {
    0x2D7E: ('SfxPlay', 'a = sound effect number: starts it on channel 1'),
    0x2DA1: ('.done', None),
    0x2DA4: ('SfxUpdate', 'one sound effect byte per call (VBlank)'),
    0x2DC4: ('.next', None),
    0x2DCE: ('.ret', None),
    0x2DCF: ('.end', 'byte $FF: channel 1 back to the music'),
    0x2DE4: ('.off', 'byte $00: channel 1 off'),
    0x2DEE: ('SoundPlay', 'a = song number: starts its four channels'),
    0x2E0E: ('.channel', None),
    0x2E28: ('SoundInit', 'sound on, registers set up, music and sound effect stopped'),
    0x2E70: ('.wave', None),
    0x2E88: ('WaveData', None),
    0x2E98: ('SoundUpdate', 'one music update (timer interrupt)'),
    0x2E9D: ('.loop', None),
    0x2EBB: ('.pop', None),
    0x2EBC: ('.next', None),
    0x2EC4: ('ReadEvents', 'hl = channel record + 1: reads up to the next note'),
    0x2ED4: ('.loop', None),
    0x2EEE: ('.lengths', None),
    0x2F05: ('.newLengths', None),
    0x2F09: ('.store', None),
    0x2F1F: ('GateOff', None),
    0x2F25: ('Command', 'a = command byte ($F0-$FF); returns carry clear'),
    0x2F43: ('.ret', None),
    0x2F45: ('.detune', '$F4 n'),
    0x2F52: ('.jump', '$F0 offset'),
    0x2F60: ('.loopIf', '$F3 n, offset'),
    0x2F72: ('.loop', '$F2 n, offset'),
    0x2F85: ('.loopSet', '$F1 n'),
    0x2F91: ('GetCounter', 'hl = loop counter of channel b'),
    0x2F9D: ('CmdEnd', '$FF: the channel stops'),
    0x2FA0: ('.mask', None),
    0x2FAF: ('NoteOn', 'a = note (1-127), b = channel'),
    0x2FB9: ('.play', None),
    0x2FC0: ('SetPeriod', 'a = period index, b = channel (sound effects enter here)'),
    0x2FDE: ('ChannelOn', None),
    0x2FE1: ('.mask', None),
    0x2FEC: ('.noise', None),
    0x3004: ('NoiseTable', None),
    0x3016: ('NoteOff', 'b = channel: takes it out of NR51 (not channel 1 during a sound effect)'),
    0x301F: ('ChannelOff', None),
    0x3022: ('.mask', None),
}

EXTRA = {
    'TA7': {
        0x4070: ('SoundPlay', 'a = song number: starts its four channels'),
        0x40A8: ('SoundInit', 'sound on, registers set up, music stopped'),
    },
    'TA': {},
    'PAB': {
        0x33DD: ('SfxUpdate', 'one sound effect byte per call (VBlank)'),
        0x3487: ('SoundInit', 'sound on, registers set up, music and sound effect stopped'),
        0x34EF: ('SoundUpdate', 'one music update (VBlank): subtracts the tempo from the counters'),
        0x34F4: None, 0x354C: None, 0x3639: None,
        0x354B: ('ReadEvents', 'hl = channel record + 1: reads events until the event counter is positive'),
        0x354D: ('.event', None),
        0x3634: ('CmdEnd', '$FF: note-off, the channel stops'),
    },
    'DK': {
        0x4000: ('SoundJumpTable', 'entry points'),
        0x4042: ('SfxUpdate', 'one sound effect byte per call (VBlank)'),
        0x40EC: ('SoundInit', 'sound on, registers set up, music and sound effect stopped'),
        0x4097: ('.jump', 'byte $F0: jump to the address that follows'),
        0x409F: ('SoundPlay', 'a = song number: starts its four channels'),
        0x40D9: ('SoundStop', 'music stopped, NR51 = 0'),
        0x40E2: ('SoundResume', 'NR51 = $FF, all four music channels running again'),
        0x41F7: ('.nrx2', '$F6 x'),
        0x4200: ('.nr12', None),
        0x4205: ('.nr22', None),
        0x420A: ('.nrx1', '$F5 x'),
        0x4216: ('.nr11', None),
        0x421B: ('.nr21', None),
        0x4220: ('.wave', None),
        0x4231: ('.done', None),
        0x43BF: ('LoadWave', 'a = wave number: copies it to wave RAM'),
        0x43D0: ('.copy', None),
    },
}
EXTRA['AQ'] = EXTRA['DK']

CODE_END = {'TA7': 0x4295, 'TA': 0x302D, 'PAB': 0x36CD, 'DK': 0x43DD, 'AQ': 0x43DD}


def entries(g):
    G = GAMES[g]
    if G['ver'] == '3':
        return [0x4000 + 3 * i for i in range(8)] + [0x43BF]
    return list(G['entries'].values())


def code_of(g):
    G = GAMES[g]
    rom = rom_of(g)
    ents = entries(g)
    lo = min(ents)
    return trace(rom, G['code_bank'], ents, lo, CODE_END[g]), lo


def norm(txt):
    return re.sub(r'\$[0-9A-F]{2,4}', 'N', txt)


def names(g):
    if g == 'TA':
        return dict(TA_NAMES)
    ta, _ = code_of('TA')
    co, _ = code_of(g)
    ka = sorted(ta)
    kb = sorted(co)
    sa = [norm(ta[a][1]) for a in ka]
    sb = [norm(co[a][1]) for a in kb]
    m = difflib.SequenceMatcher(None, sa, sb, autojunk=False)
    amap = {}
    for blk in m.get_matching_blocks():
        for i in range(blk.size):
            amap[ka[blk.a + i]] = kb[blk.b + i]
    out = {}
    for a, v in TA_NAMES.items():
        if a in amap:
            out[amap[a]] = v
    # data tables
    G = GAMES[g]
    out[G['noise']] = ('NoiseTable', None)
    if G['ver'] != '3':
        out[G['wave']] = ('WaveData', None)
    for a, v in EXTRA.get(g, {}).items():
        if v is None:
            out.pop(a, None)
        else:
            out[a] = v
    return out


if __name__ == '__main__':
    for g in sys.argv[1:]:
        n = names(g)
        for a in sorted(n):
            print(g, '%04X' % a, n[a][0])
