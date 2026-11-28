#!/usr/bin/env python3
"""Generate RGBDS disassemblies of the Ocean (Jonathan Dunn) GB sound driver.

    python tools/ocean_dis.py [game ...]     (run from GBAudioLab\\Ocean\\rgbds)
    game: robocop | robocop2 | hook | parasol | jp1 | jp2   (default: all six)

Writes <Name>_sound.asm and <Name>_ram.inc into the rgbds folder.  The ROMs are
read from the parent folder (GBAudioLab\\Ocean).  build.py assembles the
generated files and compares them with the ROMs.

The driver code is traced from its entry points; the data is walked from the
tables (tune rows -> sequence lists -> sequences, SFX rows -> sequences,
drum / arpeggio / period tables).  Bytes reached by neither are emitted as DB.
"""
import sys, os, difflib, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sm83 import decode

HERE = os.path.dirname(os.path.abspath(__file__))
RGBDS = os.path.dirname(HERE)
ROOT = os.path.dirname(RGBDS)

# ---------------------------------------------------------------------------
# Command sets
# ---------------------------------------------------------------------------
CMD_ORDER = [  # handler order in TblMzCmd (same in every version)
    ('JUMP', 'w'), ('END', ''), ('LENGTH', 'b'), ('MANUAL', ''), ('TIE', ''),
    ('REST', 'L'), ('GLION', 'bb'), ('GLIOFF', ''), ('EFFON', 'bb'), ('EFFOFF', ''),
    ('VIBON', 'bbb'), ('VIBOFF', ''), ('ARPON', 'b'), ('ARPOFF', ''), ('ENV', 'b'),
    ('DRUM', 'bL'), ('POKE', 'pb'), ('WAVE', 'W'), ('TMP_WAVE', 'W'), ('OLD_WAVE', ''),
    ('DUTY', 'b'), ('SWEEP', 'bbbnL'),
]
VERSIONS = {
    # LOOP, TRANS, first command (JUMP), step between codes, sequence note limit
    'v1': dict(loop=0x80, trans=0x82, base=0x84, step=2, notelim=0x84, seq16=False),
    'v1h': dict(loop=0x80, trans=0x82, base=0x84, step=2, notelim=0x84, seq16=False),
    'v2': dict(loop=0xC0, trans=0xC2, base=0xC4, step=2, notelim=0xC0, seq16=True),
    'ps': dict(loop=0xE8, trans=0xE9, base=0xEA, step=1, notelim=0xEA, seq16=True),
    # Jurassic Park 1/2: v1 codes plus new commands; $C0-$FF = length bytes, list $B0 = GTRANS
    'jp1': dict(loop=0x80, trans=0x82, base=0x84, step=2, notelim=0x84, seq16=False, jp=1, gtrans=0xB0,
                order=CMD_ORDER + [('VOLENV_ALT', 'b'), ('VOLENV', 'b')]),
    'jp2': dict(loop=0x80, trans=0x82, base=0x84, step=2, notelim=0x84, seq16=False, jp=2, gtrans=0xB0,
                order=[c if c[0] != 'TIE' else ('LONG', 'b') for c in CMD_ORDER] +
                      [('VOLENV_ALT', 'b'), ('VOLENV', 'b'), ('ENVHOLD', 'b'), ('DUTY12', ''), ('DUTY25', ''),
                       ('DUTY50', ''), ('DUTY75', ''), ('OLDMODE', '')]),
}
for v in VERSIONS.values():
    v.setdefault('order', CMD_ORDER); v.setdefault('jp', 0)
    v['cmds'] = {v['base'] + i * v['step']: c for i, c in enumerate(v['order'])}
    v['code'] = {c[0]: v['base'] + i * v['step'] for i, c in enumerate(v['order'])}
JP_LEN = 0xC0      # $C0-$FF in a sequence: AUTO_LEN = byte - $BF (1-64)
JP_NOISE = 0x60    # JP2: $60 nn = NR43 value as a "note" (ch4)

NOTE_NAMES = ['C', 'CS', 'D', 'DS', 'E', 'F', 'FS', 'G', 'GS', 'A', 'AS', 'B']
def note_name(n):
    return f'{NOTE_NAMES[n % 12]}{n // 12 + 1}' if n < 96 else f'${n:02X}'

HWREG = {0x10: 'rNR10', 0x11: 'rNR11', 0x12: 'rNR12', 0x13: 'rNR13', 0x14: 'rNR14',
         0x16: 'rNR21', 0x17: 'rNR22', 0x18: 'rNR23', 0x19: 'rNR24', 0x1A: 'rNR30',
         0x1B: 'rNR31', 0x1C: 'rNR32', 0x1D: 'rNR33', 0x1E: 'rNR34', 0x20: 'rNR41',
         0x21: 'rNR42', 0x22: 'rNR43', 0x23: 'rNR44', 0x24: 'rNR50', 0x25: 'rNR51',
         0x26: 'rNR52'}

FIELDS = [(0, 'MZ_RET'), (2, 'MZ_STATUS'), (3, 'MZ_FLAGS'), (4, 'MZ_SEQ_CURR'), (6, 'MZ_LST_CURR'),
          (8, 'MZ_SEQ_LOOP'), (9, 'MZ_SEQ_TRAN'), (10, 'MZ_NOTE'), (11, 'MZ_EFF_TRAN'),
          (12, 'MZ_EFF_LEN'), (13, 'MZ_EFF_LEN_V'), (14, 'MZ_ENVELOPE'), (15, 'MZ_VOLUME'),
          (16, 'MZ_PERIOD'), (18, 'MZ_DUTY'), (19, 'MZ_AUTO_LEN'), (20, 'MZ_NOTE_LEN'),
          (22, 'MZ_GLI_TRAN'), (23, 'MZ_GLI_LEN'), (24, 'MZ_GLI_LEN_V'), (25, 'MZ_GLI_DELTA'),
          (27, 'MZ_VIB_LEN'), (28, 'MZ_VIB_LEN_V'), (29, 'MZ_VIB_DELTA'), (31, 'MZ_VIB_DEL_V'),
          (32, 'MZ_VIB_DEL'), (33, 'MZ_VIB_TRAN'), (34, 'MZ_ARP_BASE'), (36, 'MZ_ARP_CURR'),
          (38, 'MZ_DRUM_CURR')]
FIELDS_JP = FIELDS + [(40, 'MZ_UNUSED40'), (41, 'MZ_VENV_PTR'), (43, 'MZ_VENV_CNT'), (44, 'MZ_VENV_VAL'),
                      (45, 'MZ_VENV_IDX'), (46, 'MZ_VENV_HOLD'), (47, 'MZ_LEN_MODE')]
def field_at(fields, size):
    fa = {}
    for i, (o, n) in enumerate(fields):
        nxt = fields[i + 1][0] if i + 1 < len(fields) else size
        for k in range(o, nxt):
            fa[k] = n if k == o else f'{n}+{k-o}'
    return fa
FIELD_AT = field_at(FIELDS, 40)
FIELD_AT_JP = field_at(FIELDS_JP, 48)

# ---------------------------------------------------------------------------
# Games
# ---------------------------------------------------------------------------
R2_NAMES = {
    0x4000: 'KillAllSound', 0x4010: 'KillTune', 0x402C: 'KillSfx', 0x403C: 'InitTune',
    0x4069: 'InitMzChannel', 0x4096: 'InitSfx', 0x40B9: 'InitFxChannel', 0x40E5: 'MzRefresh',
    0x4123: 'MzRefresh.ch1', 0x413F: 'MzRefresh.ch2', 0x415B: 'MzRefresh.ch3', 0x4176: 'MzRefresh.ch4',
    0x4190: 'Mz60Hz', 0x41B6: 'MzReadSeq', 0x41F5: 'MzCmdJump', 0x41FD: 'MzCmdEnd',
    0x420C: 'MzCmdEnd.readList', 0x420D: 'MzCmdEnd.readListByte', 0x4230: 'MzCmdEnd.stopChannel',
    0x4238: 'MzCmdEnd.newSeq',
    0x424A: 'MzCmdLength', 0x4252: 'MzCmdManual', 0x4259: 'MzCmdTie', 0x425F: 'MzCmdRest',
    0x4268: 'MzCmdGliOn', 0x4277: 'MzCmdGliOff', 0x427C: 'MzCmdEffOn', 0x428B: 'MzCmdEffOff',
    0x4290: 'MzCmdArpOn', 0x42A8: 'MzCmdArpOff', 0x42AD: 'MzCmdVibOn', 0x42C1: 'MzCmdVibOff',
    0x42C6: 'MzCmdEnv', 0x42CE: 'MzCmdDrum', 0x42F4: 'MzCmdPoke', 0x42FD: 'MzCmdWave',
    0x4303: 'MzCmdTmpWave', 0x4346: 'MzCmdOldWave', 0x438B: 'MzCmdDuty', 0x4393: 'MzCmdSweep',
    0x43B5: 'MzNote', 0x43D8: 'MzNote.noEffect', 0x442B: 'MzNote.noGlide', 0x445C: 'MzNote.noVibrato',
    0x4467: 'MzNote.setPeriod', 0x446C: 'MzEventLength', 0x4486: 'MzFrame',
    0x44AD: 'MzFrame.noGlide', 0x44CC: 'MzFrame.startVibArp', 0x44FD: 'MzFrame.startArp',
    0x450C: 'MzFrame.noEffect', 0x4539: 'MzFrame.noVibrato', 0x4565: 'MzSaveFlags',
    0x4569: 'MzDrumFrame', 0x4581: 'MzDrumFrame.end',
}

GAMES = {
    'robocop2': dict(title='RoboCop 2 (U)', rom='Robocop 2 (U).gb', ver='v2', bank=2,
        entries=[0x4000, 0x4010, 0x402C, 0x403C, 0x4096, 0x40E5],
        cmdtbl=0x41C9, frq=0x458B, drum=0x464D, arp=0x49C0, fx=0x4C3E, tune=0x4DF0, seq=0x4E30,
        dummy_mz=0x4095, dummy_fx=0x40E4,
        ram=dict(mz=[0xD419, 0xD4C5, 0xD571, 0xD61D], fx=[0xD6C9, 0xD775, 0xD821, 0xD8CD],
                 named={0xD390: 'wMzUnused', 0xD392: 'wMzPlaying', 0xD393: 'wMzSP', 0xD395: 'wMzWavePtr'}),
        prefix='RC2'),
    'robocop': dict(title='RoboCop (U) (V1.1)', rom='Robocopy (U) (V1.1).gb', ver='v1', bank=3,
        entries=[0x6600, 0x6610, 0x662C, 0x663C, 0x668F, 0x66DE],
        cmdtbl=0x67C2, frq=0x6B85, drum=0x6C47, arp=0x6F1B, fx=0x6FEB, tune=0x7190, seq=0x71C0,
        dummy_mz=0x668E, dummy_fx=0x66DD, notrace={0x6622},
        ram=dict(mz=[0xDA0C, 0xDA3A, 0xDA68, 0xDA96], fx=[0xDAC4, 0xDAF2, 0xDB20, 0xDB4E],
                 named={0xDA03: 'wMzPlaying', 0xDA04: 'wMzSP', 0xDA06: 'wMzWavePtr'}),
        prefix='RC1'),
    'hook': dict(title='Hook (E)', rom='Hook (E) [!].gb', ver='v1h', bank=2,
        entries=[0x4000, 0x4010, 0x402C, 0x403C, 0x4096, 0x40E5],
        cmdtbl=0x41D6, frq=0x459F, drum=0x4661, arp=0x49D7, fx=0x4AF9, tune=0x4DD5, seq=0x4E1D,
        dummy_mz=0x4095, dummy_fx=0x40E4, orphans=[(0x4BFE, 0, 'SFX-style sequence not referenced by any table')],
        ram=dict(mz=[0xC296, 0xC396, 0xC496, 0xC596], fx=[0xC696, 0xC796, 0xC896, 0xC996],
                 named={0xC2C0: 'wMzUnused', 0xC2C2: 'wMzPlaying', 0xC2C3: 'wMzSP', 0xC2C5: 'wMzWavePtr',
                        0xC2C7: 'wMzFrameCycle'}),
        prefix='HK'),
    'parasol': dict(title='Parasol Stars (UE)', rom='Parasol Stars (UE) [!].gb', ver='ps', bank=6,
        entries=[0x4000, 0x4003, 0x4006, 0x4009, 0x400C, 0x400F],
        cmdtbl=0x41DE, frq=0x45A0, drum=0x4662, arp=0x496E, fx=0x49E1, tune=0x4C21, seq=0x4C59,
        dummy_mz=0x40A7, dummy_fx=0x40F6, as_seq={0x6913},
        ram=dict(mz=[0xD98B, 0xDA37, 0xDAE3, 0xDB8F], fx=[0xDC3B, 0xDCE7, 0xDD93, 0xDE3F],
                 named={0xD900: 'wMzUnused', 0xD904: 'wMzPlaying', 0xD905: 'wMzSP', 0xD907: 'wMzWavePtr'}),
        prefix='PS'),
    'jp1': dict(title='Jurassic Park (E) (M5)', rom='Jurassic Park (E) (M5) [!].gb', ver='jp1', bank=13,
        entries=[0x4000, 0x4003, 0x4006, 0x4009, 0x400C, 0x400F],
        cmdtbl=0x4275, frq=0x467D, venv=0x473F, drum=0x4767, arp=0x505B, fx=0x4B3F, tune=0x4E46, seq=0x4EA0,
        ntune=10, dummy_mz=0x40CA, dummy_fx=0x411C, venv_default=0x4765,
        extra_labels={0x4F98: ('Unref4F98', 'not referenced, and not in any of the sound-data formats')},
        ram=dict(mz=[0xDE49, 0xDE81, 0xDEB9, 0xDEF1], fx=[0xDF29, 0xDF61, 0xDF99, 0xDFD1],
                 named={0xDE30: 'wMzUnused', 0xDE32: 'wMzTune', 0xDE33: 'wMzSfx', 0xDE34: 'wMzSfxPass',
                        0xDE35: 'wMzPlaying', 0xDE36: 'wMzSP', 0xDE38: 'wMzWavePtr', 0xDE3A: 'wMzGlobalTrans',
                        0xDE3B: 'wMzTempo', 0xDE3C: 'wMzTempoCount', 0xDE3D: 'wMzTempoSkip'}),
        prefix='JP1'),
    'jp2': dict(title='Jurassic Park 2 - The Chaos Continues (UE) (M4)',
        rom='Jurassic Park 2 - The Chaos Continues (UE) (M4) [!].gb', ver='jp2', bank=3,
        entries=[0x4000, 0x4003, 0x4006, 0x4009, 0x400C, 0x400F],
        cmdtbl=0x42E5, frq=0x478E, drum=0x4850, fx=0x4C28, seq=0x4E37, arp=0x4F37, venv=0x50C8, tune=0x6CA2,
        ntune=12, dummy_mz=0x40F0, dummy_fx=0x4142, venv_default=0x52FE, end=0x6D11,
        ram=dict(mz=[0xDE0B, 0xDE41, 0xDE77, 0xDEAD], fx=[0xDEE3, 0xDF19, 0xDF4F, 0xDF85],
                 named={0xDDF5: 'wMzUnused', 0xDDF7: 'wMzTune', 0xDDF8: 'wMzSfx', 0xDDF9: 'wMzSfxPass',
                        0xDDFA: 'wMzPlaying', 0xDDFB: 'wMzSP', 0xDDFD: 'wMzWavePtr', 0xDDFF: 'wMzGlobalTrans',
                        0xDE00: 'wMzTempo', 0xDE01: 'wMzTempoCount', 0xDE02: 'wMzTempoSkip',
                        0xDE03: 'wMzTempoMode'}),
        prefix='JP2'),
}

_JP_VEC = ['SndKillAllSound', 'SndKillSfx', 'SndKillTune', 'SndInitTune', 'SndInitSfx', 'SndRefresh']
JP_NAMES = {
    'jp1': {
        0x4012: 'KillAllSound', 0x4022: 'KillTune', 0x403E: 'KillSfx', 0x404E: 'InitTune',
        0x4088: 'InitMzChannel', 0x40CB: 'InitSfx', 0x40F1: 'InitFxChannel', 0x411D: 'MzRefresh',
        0x4155: 'MzRefresh.music', 0x4174: 'MzRefresh.ch3VolEnv', 0x41B4: 'MzRefresh.ch1',
        0x41D9: 'MzRefresh.ch2', 0x41F5: 'MzRefresh.ch3', 0x4210: 'MzRefresh.ch4',
        0x422A: 'Mz60Hz', 0x4257: 'MzReadSeq', 0x4269: 'MzReadSeq.command',
        0x42A5: 'MzCmdJump', 0x42AD: 'MzCmdEnd', 0x42BC: 'MzCmdEnd.readList', 0x42BD: 'MzCmdEnd.readListByte',
        0x42E0: 'MzCmdEnd.globalTrans', 0x42EB: 'MzCmdEnd.stopChannel', 0x42F3: 'MzCmdEnd.newSeq',
        0x4306: 'MzCmdLength', 0x430E: 'MzCmdManual', 0x4315: 'MzCmdTie', 0x431B: 'MzCmdRest',
        0x4324: 'MzCmdGliOn', 0x4333: 'MzCmdGliOff', 0x4338: 'MzCmdEffOn', 0x4347: 'MzCmdEffOff',
        0x434C: 'MzCmdArpOn', 0x4364: 'MzCmdArpOff', 0x4369: 'MzCmdVibOn', 0x437D: 'MzCmdVibOff',
        0x4382: 'MzCmdEnv', 0x438A: 'MzCmdDrum', 0x43B0: 'MzCmdPoke', 0x43B9: 'MzCmdWave',
        0x43BF: 'MzCmdTmpWave', 0x4402: 'MzCmdOldWave', 0x4447: 'MzCmdDuty', 0x444F: 'MzCmdSweep',
        0x4471: 'MzCmdVolEnv', 0x448D: 'MzNote', 0x44C4: 'MzNote.noEffect', 0x4517: 'MzNote.noGlide',
        0x454B: 'MzNote.noVibrato', 0x4556: 'MzNote.setPeriod', 0x455B: 'MzEventLength',
        0x4575: 'MzFrame', 0x459C: 'MzFrame.noGlide', 0x45BB: 'MzFrame.startVibArp',
        0x45EF: 'MzFrame.startArp', 0x45FE: 'MzFrame.noEffect', 0x462B: 'MzFrame.noVibrato',
        0x4657: 'MzSaveFlags', 0x465B: 'MzDrumFrame', 0x4673: 'MzDrumFrame.end'},
    'jp2': {
        0x4012: 'KillAllSound', 0x4026: 'KillTune', 0x4050: 'KillSfx', 0x406E: 'InitTune',
        0x40AD: 'InitMzChannel', 0x40F1: 'InitSfx', 0x4117: 'InitFxChannel', 0x4143: 'MzRefresh',
        0x4185: 'MzRefresh.tempoNormal', 0x4196: 'MzRefresh.music', 0x41C1: 'MzRefresh.ch1',
        0x41EF: 'MzRefresh.ch2', 0x4214: 'MzRefresh.ch3', 0x4232: 'MzRefresh.ch4',
        0x4254: 'MzVolEnv', 0x4291: 'MzVolEnv.end',
        0x4295: 'Mz60Hz', 0x42C2: 'MzReadSeq', 0x42D9: 'MzReadSeq.command',
        0x4321: 'MzCmdJump', 0x4329: 'MzCmdEnd', 0x4338: 'MzCmdEnd.readList', 0x4339: 'MzCmdEnd.readListByte',
        0x435C: 'MzCmdEnd.globalTrans', 0x4367: 'MzCmdEnd.stopChannel', 0x436F: 'MzCmdEnd.newSeq',
        0x4382: 'MzCmdLength', 0x438A: 'MzCmdManual', 0x4391: 'MzCmdLong', 0x43A6: 'MzCmdRest',
        0x43C4: 'MzCmdGliOn', 0x43D3: 'MzCmdGliOff', 0x43D8: 'MzCmdEffOn', 0x43E7: 'MzCmdEffOff',
        0x43EC: 'MzCmdArpOn', 0x4404: 'MzCmdArpOff', 0x4409: 'MzCmdVibOn', 0x441D: 'MzCmdVibOff',
        0x4422: 'MzCmdEnv', 0x4435: 'MzCmdDrum', 0x445B: 'MzCmdPoke', 0x4464: 'MzCmdWave',
        0x446A: 'MzCmdTmpWave', 0x44B1: 'MzCmdOldWave', 0x44FA: 'MzCmdDuty', 0x4502: 'MzCmdSweep',
        0x4524: 'MzCmdEnvHold', 0x452C: 'MzCmdDuty12', 0x4533: 'MzCmdDuty25', 0x453A: 'MzCmdDuty50',
        0x4541: 'MzCmdDuty75', 0x4548: 'MzCmdOldMode', 0x4554: 'MzCmdVolEnv',
        0x4570: 'MzNote', 0x4582: 'MzNote.noLength', 0x45C0: 'MzNote.noise', 0x45CB: 'MzNote.noEffect',
        0x461E: 'MzNote.noGlide', 0x465C: 'MzNote.noVibrato', 0x4667: 'MzNote.setPeriod',
        0x466C: 'MzEventLength', 0x4686: 'MzFrame', 0x46AD: 'MzFrame.noGlide', 0x46CC: 'MzFrame.startVibArp',
        0x4700: 'MzFrame.startArp', 0x470F: 'MzFrame.noEffect', 0x473C: 'MzFrame.noVibrato',
        0x4768: 'MzSaveFlags', 0x476C: 'MzDrumFrame', 0x4784: 'MzDrumFrame.end'},
}
for k in JP_NAMES:
    JP_NAMES[k].update(zip([0x4000, 0x4003, 0x4006, 0x4009, 0x400C, 0x400F], _JP_VEC))


ROUTINE_NOTES = {
    'SndKillAllSound': 'Jump table at the start of the bank (Parasol Stars only); the game calls these vectors.',
    'KillAllSound': 'Stop all SFX and music, then switch the sound hardware off (NR30, NR50, NR51, NR52 = 0).',
    'KillTune': 'Stop the music: clear MZ_STATUS and MZ_VOLUME of the four music channels.',
    'KillSfx': 'Stop all sound effects: clear MZ_STATUS of the four SFX channels.',
    'InitTune': 'Start tune A: DE = TblMzTune + A*8, then start each music channel whose list pointer is nonzero.',
    'InitMzChannel': 'HL = MZ_STATUS of a music channel, DE -> list pointer in the tune row.\n'
                     'STATUS=$80, FLAGS=0, SEQ_CURR=DummyMzSeq, LST_CURR=list-1, SEQ_LOOP=1,\n'
                     'AUTO_LEN=0 (MANUAL), NOTE_LEN=$0101: the first frame reads the first list entry.',
    'InitSfx': 'Start SFX A (numbered from 0): DE = TblFxList + A*8, then start each SFX channel with a nonzero pointer.',
    'InitFxChannel': 'As InitMzChannel, but SEQ_CURR = the SFX sequence and LST_CURR = DummyFxLst-1,\n'
                     'so the sequence\'s END reads DummyFxLst (END) and the channel stops.',
    'DummyMzSeq': None, 'DummyFxLst': None,
    'MzRefresh': 'Once per frame. SP is saved and pointed at each channel block in turn: SFX ch1-4 first,\n'
                 'then music ch1-4. Afterwards each voice\'s registers are written from the SFX block if that\n'
                 'SFX channel is on, otherwise from the music block.',
    'Mz60Hz': 'One channel (block at SP+2). Count down MZ_NOTE_LEN; at 0 read the sequence, else do the\n'
              'per-frame effect. B holds MZ_FLAGS throughout; MzSaveFlags writes it back.',
    'MzReadSeq': 'Read sequence bytes at DE: notes go to MzNote, commands through TblMzCmd.',
    'TblMzCmd': None,
    'MzCmdEnd': 'END: repeat the sequence while MZ_SEQ_LOOP > 0, else read the list (LOOP / TRANS / JUMP /\n'
                'sequence number). Any other list byte stops the channel (MZ_VOLUME = 0, MZ_STATUS = 0).',
    'MzNote': 'A = note. Add MZ_SEQ_TRAN, set the period (with EFFON, GLION, VIBON or ARPON set-up),\n'
              'MZ_VOLUME = MZ_ENVELOPE (.setPeriod), then fall into MzEventLength.',
    'MzEventLength': 'Event duration (also entered by REST and DRUM): the AUTO_LEN value, or the next\n'
                     'sequence byte in MANUAL mode. NOTE_LEN low += length, high += 1 (+carry);\n'
                     'save the sequence pointer and set the trigger bit (MZ_PERIOD bit 15).',
    'MzFrame': 'Between events: drum list, rest (nothing), glide, one-shot effect, vibrato, arpeggio.',
    'MzSaveFlags': 'Store B back into MZ_FLAGS.',
    'MzDrumFrame': 'Next (hi, lo) pair of the drum list into MZ_PERIOD; $FF ends the drum (REST flag, volume 0).',
    'TblMzFrq': 'Period table: 2048 - 131072/f, C1 upward.',
}

_JP_COMMON = {
    'SndKillAllSound': 'Jump table at the start of the bank; the game calls these vectors.\n'
                       'Order: KillAllSound, KillSfx, KillTune, InitTune, InitSfx, MzRefresh.',
    'KillTune': 'Stop the music: clear MZ_STATUS and MZ_VOLUME of the four music channels.',
    'InitTune': 'Start tune A: DE = TblMzTune + A*9 (four list pointers and a tempo byte), start each\n'
                'music channel whose list pointer is nonzero, then wMzTempo = wMzTempoCount = tempo.',
    'InitSfx': 'Start SFX A (numbered from 0): DE = TblFxList + A*8, then start each SFX channel with a nonzero pointer.',
    'Mz60Hz': 'One channel (block at SP+2). MZ_VOLUME = $FF (no NRx2 write) and the trigger bit is cleared.\n'
              'Unless wMzTempoSkip is set, count down MZ_NOTE_LEN; at 0 read the sequence.\n'
              'Then (or otherwise) the per-frame effect. B holds MZ_FLAGS throughout.',
    'MzReadSeq': 'Read sequence bytes at DE: notes go to MzNote, $C0-$FF set MZ_AUTO_LEN to byte-$BF,\n'
                 'commands go through TblMzCmd.',
    'MzCmdEnd': 'END: repeat the sequence while MZ_SEQ_LOOP > 0, else read the list (LOOP / TRANS / JUMP /\n'
                'GTRANS / sequence number). Any other list byte stops the channel (MZ_VOLUME = 0, MZ_STATUS = 0).',
    'MzCmdVolEnv': 'VOLENV n: MZ_VENV_PTR = TblMzVolEnv[n], MZ_VENV_CNT = 1, MZ_VENV_IDX = 0.',
    'MzEventLength': 'Event duration (also entered by REST and DRUM): the AUTO_LEN value, or the next\n'
                     'sequence byte in MANUAL mode. NOTE_LEN low += length, high += 1 (+carry);\n'
                     'save the sequence pointer and set the trigger bit (MZ_PERIOD bit 15).',
    'TblMzFrq': 'Period table: 2048 - 131072/f, C1 upward (97 entries, C1-C9).',
}
ROUTINE_NOTES_JP = {
    'jp1': dict(_JP_COMMON, **{
        'InitMzChannel': 'HL = MZ_STATUS of a music channel, DE -> list pointer in the tune row.\n'
                         'STATUS=$80, FLAGS=0, SEQ_CURR=DummyMzSeq, LST_CURR=list-1, SEQ_LOOP=1,\n'
                         'AUTO_LEN=0, NOTE_LEN=$0101. The last five stores are two bytes too far on:\n'
                         'they set MZ_VENV_CNT/VAL = LOW/HIGH(VolEnvDefault), MZ_VENV_IDX = 1, and\n'
                         'never set MZ_VENV_PTR (bug; Jurassic Park 2 stores the pointer at MZ_VENV_PTR).',
        'MzRefresh': 'Once per frame. SP is saved and pointed at each channel block in turn: SFX ch1-4\n'
                     '(wMzSfxPass = 1, no tempo), then the tempo counter, then music ch1-4.\n'
                     'Music ch3 then runs its volume envelope (NR32 levels). Afterwards each voice\'s\n'
                     'registers are written from the SFX block if that SFX channel is on, otherwise\n'
                     'from the music block.',
        'MzNote': 'A = note. Restart the volume envelope (MZ_VENV_IDX = 0, MZ_VENV_CNT = 1), add MZ_SEQ_TRAN\n'
                  'and, for music, wMzGlobalTrans; set the period (with EFFON, GLION, VIBON or ARPON set-up),\n'
                  'MZ_VOLUME = MZ_ENVELOPE (.setPeriod), then fall into MzEventLength.',
    }),
    'jp2': dict(_JP_COMMON, **{
        'InitMzChannel': 'HL = MZ_STATUS of a music channel, DE -> list pointer in the tune row.\n'
                         'STATUS=$80, FLAGS=0, SEQ_CURR=DummyMzSeq, LST_CURR=list-1, SEQ_LOOP=1,\n'
                         'AUTO_LEN=0, NOTE_LEN=$0101, MZ_VENV_PTR=VolEnvDefault, MZ_VENV_CNT=$FF (off),\n'
                         'MZ_VENV_VAL/IDX/HOLD/LEN_MODE = 0.',
        'KillTune': 'Stop the music: clear MZ_STATUS and MZ_VOLUME of the four music channels and\n'
                    'switch their volume envelopes off (MZ_VENV_CNT = $FF).',
        'KillSfx': 'Stop all sound effects: clear MZ_STATUS of the four SFX channels and set MZ_VENV_CNT = $FF.',
        'InitTune': 'Start tune A: DE = TblMzTune + A*9 (four list pointers and a tempo byte), start each\n'
                    'music channel whose list pointer is nonzero, then wMzTempo = wMzTempoCount = tempo\n'
                    'and wMzTempoMode = 0.',
        'MzRefresh': 'Once per frame. SP is saved and pointed at each channel block in turn: SFX ch1-4\n'
                     '(wMzSfxPass = 1, no tempo), then the tempo counter, then music ch1-4, each followed\n'
                     'by MzVolEnv. Afterwards each voice\'s registers are written from the SFX block if\n'
                     'that SFX channel is on, otherwise from the music block (NRx2 = 0 is written as $03).',
        'MzVolEnv': 'Volume envelope of one music channel (block at SP+2), once per frame after Mz60Hz.\n'
                    'When MZ_VENV_CNT runs out, read the next (NRx2, frames) pair at MZ_VENV_PTR +\n'
                    '2*MZ_VENV_IDX: MZ_VOLUME = NRx2 and retrigger. frames = $FF holds; NRx2 = $FF ends.',
        'MzNote': 'A = note. A length byte ($C0-$FF) right after the note is taken as this note\'s\n'
                  'length unless MZ_LEN_MODE is set. Restart the volume envelope unless MZ_VENV_HOLD is set,\n'
                  'add MZ_SEQ_TRAN and, for music, wMzGlobalTrans; set the period (with EFFON, GLION,\n'
                  'VIBON or ARPON set-up), MZ_VOLUME = MZ_ENVELOPE (.setPeriod), then MzEventLength.',
    }),
}

class Disasm:
    def __init__(self, key):
        g = self.g = GAMES[key]
        self.key = key
        self.v = VERSIONS[g['ver']]
        self.rom = open(os.path.join(ROOT, g['rom']), 'rb').read()
        self.bank = g['bank']
        self.start = g['entries'][0] if key != 'parasol' else 0x4000
        self.items = {}       # addr -> (size, [lines]) data items
        self.labels = {}      # addr -> label
        self.comments = {}    # addr -> comment for label line
        self.code = {}        # addr -> decoded instruction tuple
        self.warn = []
        self.jp = self.v['jp']
        self.fat = FIELD_AT_JP if self.jp else FIELD_AT
        self.blocklen = 48 if self.jp else 40
        self.order = self.v['order']
        self.ram_names()

    def b(self, a):
        if a < 0x4000: return self.rom[a]
        return self.rom[self.bank * 0x4000 + a - 0x4000]

    def w(self, a):
        return self.b(a) | (self.b(a + 1) << 8)

    # ---------------- RAM ----------------
    def ram_names(self):
        r = self.g['ram']; self.ram = {}
        for kind, bases in (('wMzChannel', r['mz']), ('wFxChannel', r['fx'])):
            for i, base in enumerate(bases):
                for off in range(self.blocklen):
                    self.ram[base + off] = f'{kind}{i+1}+{self.fat[off]}'
        for a, n in r['named'].items():
            self.ram[a] = n; self.ram[a + 1] = self.ram.get(a + 1, f'{n}+1')

    def ramexpr(self, a):
        if a in self.ram: return self.ram[a]
        if 0xFF00 <= a:
            return HWREG.get(a & 0xFF, f'${a:04X}')
        return None

    # ---------------- code ----------------
    def trace(self):
        g = self.g
        todo = list(g['entries'])
        for i in range(len(self.order)):
            todo.append(self.w(g['cmdtbl'] + 2 * i))
        notrace = g.get('notrace', set())
        self.calls = collections.defaultdict(set)
        while todo:
            a = todo.pop()
            while a not in self.code:
                if a in notrace: break
                ins = decode(self.b, a)
                l, t, k, val, flow, cond = ins
                if t is None:
                    self.warn.append(f'bad opcode at ${a:04X}'); break
                self.code[a] = ins
                if flow in ('jp', 'jr', 'call') and val >= 0x4000:
                    if val not in notrace: todo.append(val)
                    self.calls[val].add(a)
                if flow in ('jp', 'jr') and not cond: break
                if flow in ('ret', 'reti', 'jphl') and not cond: break
                a += l
        self.code_end = max(a + self.code[a][0] for a in self.code)

    # ---------------- data ----------------
    def add(self, a, size, lines, label=None, comment=None):
        if a in self.items:
            return False
        for x in range(a, a + size):
            if x in self.owned:
                self.warn.append(f'overlap at ${x:04X} (item ${a:04X})')
                break
        for x in range(a, a + size): self.owned.add(x)
        self.items[a] = (size, lines)
        if label: self.labels.setdefault(a, label)
        if comment: self.comments[a] = comment
        return True

    def lab(self, a, name):
        self.labels.setdefault(a, name)
        return self.labels[a]

    def walk_data(self):
        g, v = self.g, self.v
        self.owned = set()
        P = ''
        if self.jp:
            for k, n in (('frq', 'TblMzFrq'), ('drum', 'TblMzDrum'), ('arp', 'TblMzArp'), ('fx', 'TblFxList'),
                         ('tune', 'TblMzTune'), ('seq', 'TblMzSeq'), ('venv', 'TblMzVolEnv')):
                self.labels[g[k]] = n
            for a, (n, com) in g.get('extra_labels', {}).items():
                self.labels[a] = n; self.comments[a] = com
        # command table
        lines = []
        for i, (n, _) in enumerate(self.order):
            t = self.w(g['cmdtbl'] + 2 * i)
            code = v['base'] + i * v['step']
            lines.append(f'\tdw {{L{t:04X}}}\t; ${code:02X} {n}')
        self.add(g['cmdtbl'], 2 * len(self.order), lines, 'TblMzCmd')
        self.add(g['dummy_mz'], 1, ['\tmz_end'], 'DummyMzSeq')
        self.add(g['dummy_fx'], 1, ['\tmz_end'], 'DummyFxLst')

        # table extents by the gap method
        tbls = sorted([g['frq'], g['drum'], g['arp'], g['fx'], g['tune'], g['seq']] + ([g['venv']] if 'venv' in g else []))
        def nexttbl(a):
            return min([t for t in tbls if t > a] + [0x8000])

        # period table
        n = (min(t for t in tbls if t > g['frq']) - g['frq']) // 2
        frq = [self.w(g['frq'] + 2 * i) for i in range(n)]
        lines = []
        for i in range(0, n, 12):
            row = frq[i:i + 12]
            lines.append('\tdw ' + ', '.join(f'${x:04X}' for x in row) + f'\t; {note_name(i)}+')
        self.add(g['frq'], 2 * n, lines, 'TblMzFrq')
        self.nfrq = n

        # pointer tables
        allptrs = set()
        def ptrtable(base, stride, limitfn):
            ptrs = []; a = base
            lo = min([nexttbl(base)] + [p for p in allptrs if p > base])
            while a < lo:
                row = [self.w(a + 2 * k) for k in range(stride)]
                ptrs.append(row)
                for p in row:
                    p &= 0x7FFF
                    if base < p < lo and p >= 0x4000: lo = p
                a += 2 * stride
            for row in ptrs:
                for p in row:
                    if p & 0x7FFF >= 0x4000: allptrs.add(p & 0x7FFF)
            return ptrs
        # first pass: collect every pointer so each table is bounded by all of them
        if self.jp:
            # tune rows are 9 bytes (4 list pointers + tempo) and the count is fixed
            for i in range(g['ntune']):
                for ch in range(4):
                    p = self.w(g['tune'] + 9 * i + 2 * ch)
                    if p >= 0x4000: allptrs.add(p)
            if 'venv_default' in g: allptrs.add(g['venv_default'])
        ptbls = ((g['drum'], 1), (g['arp'], 1), (g['seq'], 1), (g['fx'], 4)) + \
                (((g['venv'], 1),) if 'venv' in g else ()) + ((() if self.jp else ((g['tune'], 4),)))
        for _ in range(2):
            for t, st in ptbls:
                ptrtable(t, st, None)

        # pre-label every table target so items split where another pointer lands
        drums = ptrtable(g['drum'], 1, None)
        arps0 = ptrtable(g['arp'], 1, None)
        seqs0 = ptrtable(g['seq'], 1, None)
        tunes0 = self.tunerows() if self.jp else ptrtable(g['tune'], 4, None)
        fx0 = ptrtable(g['fx'], 4, None)
        for i, (p,) in enumerate(drums): self.lab(p, f'Drum{i:02d}')
        for i, (p,) in enumerate(arps0): self.lab(p, f'Arp{i:02d}')
        for i, (p,) in enumerate(seqs0): self.lab(p, f'Seq{i:03d}')
        for i, row in enumerate(tunes0):
            for ch, p in enumerate(row):
                if p >= 0x4000: self.lab(p, f'Tune{i:02d}_Ch{ch+1}')
        for i, row in enumerate(fx0):
            for ch, p in enumerate(row):
                if p & 0x7FFF >= 0x4000: self.lab(p & 0x7FFF, f'Fx{i:02d}_Ch{ch+1}')
        # drums
        lines = []
        for i, (p,) in enumerate(drums):
            lines.append(f'\tdw {{L{p:04X}}}\t; {i}')
            self.walk_drum(p, i)
        self.add(g['drum'], 2 * len(drums), lines, 'TblMzDrum')
        self.ndrum = len(drums)
        # arps
        arps = ptrtable(g['arp'], 1, None)
        lines = []
        for i, (p,) in enumerate(arps):
            lines.append(f'\tdw {{L{p:04X}}}\t; {i}')
            self.walk_arp(p, i)
        self.add(g['arp'], 2 * len(arps), lines, 'TblMzArp')
        self.narp = len(arps)

        # sequence table
        seqs = ptrtable(g['seq'], 1, None)
        self.seqptr = [p for (p,) in seqs]
        tblnames = {g[k]: n for k, n in (('frq', 'TblMzFrq'), ('drum', 'TblMzDrum'), ('arp', 'TblMzArp'),
                    ('fx', 'TblFxList'), ('tune', 'TblMzTune'), ('venv', 'TblMzVolEnv')) if k in g}
        lines = [f'\tdw {{L{p:04X}}}\t; {i}' + (f' (points at {tblnames[p]}: not a sequence)'
                 if self.jp and p in tblnames else '') for i, p in enumerate(self.seqptr)]
        self.add(g['seq'], 2 * len(seqs), lines, 'TblMzSeq')
        for i, p in enumerate(self.seqptr):
            self.lab(p, f'Seq{i:03d}')
        self.seqptr_real = [p for p in self.seqptr if not (self.jp and p in tblnames)]

        # volume envelopes (Jurassic Park)
        if 'venv' in g:
            if 'venv_default' in g:
                self.lab(g['venv_default'], 'VolEnvDefault')
            venvs = ptrtable(g['venv'], 1, None)
            for i, (p,) in enumerate(venvs): self.lab(p, f'VolEnv{i:02d}')
            lines = []
            for i, (p,) in enumerate(venvs):
                lines.append(f'\tdw {{L{p:04X}}}\t; {i}')
                self.walk_venv(p)
            self.add(g['venv'], 2 * len(venvs), lines, 'TblMzVolEnv')
            if 'venv_default' in g: self.walk_venv(g['venv_default'])
            self.nvenv = len(venvs)
        # tunes
        tunes = self.tunerows() if self.jp else ptrtable(g['tune'], 4, None)
        self.ntune = len(tunes)
        self.seq_state = {}   # seq addr -> set of entry states
        self.seq_users = collections.defaultdict(set)
        lines = []
        for i, row in enumerate(tunes):
            names = []
            for ch, p in enumerate(row):
                if p == 0: names.append('0'); continue
                names.append(f'{{L{p:04X}}}')
                self.lab(p, f'Tune{i:02d}_Ch{ch+1}')
                self.walk_list(p, i, ch)
            lines.append('\tdw ' + ', '.join(names) + f'\t; tune {i}')
            if self.jp:
                lines.append(f'\tdb {self.b(g["tune"] + 9 * i + 8)}\t\t; tempo')
        self.add(g['tune'], (9 if self.jp else 8) * len(tunes), lines, 'TblMzTune')

        # sfx
        fx = ptrtable(g['fx'], 4, None)
        self.nfx = len(fx)
        lines = []
        for i, row in enumerate(fx):
            names = []
            for ch, p in enumerate(row):
                pp = p & 0x7FFF
                if p == 0: names.append('0'); continue
                if pp < 0x4000:
                    names.append(f'${p:04X}'); continue
                self.lab(pp, f'Fx{i:02d}_Ch{ch+1}')
                names.append(f'{{L{pp:04X}}}' + ('|$8000' if p & 0x8000 else ''))
                self.walk_seq(pp, 0, f'fx{i}')
            lines.append('\tdw ' + ', '.join(names) + f'\t; sfx {i}')
        self.add(g['fx'], 8 * len(fx), lines, 'TblFxList')

        for a, st, com in g.get('orphans', []):
            self.lab(a, f'Orphan{a:04X}'); self.comments[a] = com
            self.walk_seq(a, st, 'orphan')
        # sequences never referenced by a list
        for i, p in enumerate(self.seqptr):
            if p not in self.items:
                self.comments[p] = 'not used by any tune list'
                self.walk_seq(p, None, f'seq{i}')
        if self.jp:
            self.find_orphans()

    def find_orphans(self):
        """Unreferenced gaps that are filled exactly by END-terminated sequences become Orphan labels."""
        lo = self.g['frq']; hi = max(a + s for a, (s, _) in self.items.items())
        a = lo
        while a < hi:
            if a in self.owned: a += 1; continue
            e = a
            while e < hi and e not in self.owned: e += 1
            chain = []; x = a
            while x < e:
                for st in (0, 255):
                    r = self.walk_seq0(x, st, 'orphan', dry=True)
                    if r and self._dry_end <= e and not self._dry_jump: break
                else:
                    chain = None; break
                chain.append((x, st)); x = self._dry_end
            if chain and x == e:
                for x, st in chain:
                    self.lab(x, f'Orphan{x:04X}')
                    self.comments[x] = 'not referenced by any table or list' + ('' if st == 0 else
                                       ' (parsed in LENGTH mode)')
                    self.walk_seq0(x, st, 'orphan')
            a = e

    def tunerows(self):
        t = self.g['tune']
        return [[self.w(t + 9 * i + 2 * ch) for ch in range(4)] for i in range(self.g['ntune'])]

    def walk_venv(self, a):
        """Volume envelope: (level, frames) pairs. JP1: a pair with frames $FF ends it.
        JP2: also a lone $FF level ends it."""
        if a in self.items: return
        lines = []; x = a
        while True:
            if x != a and x in self.labels:
                lines.append('\t; runs on into the next envelope'); break
            v = self.b(x)
            if self.jp == 2 and v == 0xFF:
                lines.append('\tvenv_end'); x += 1; break
            c = self.b(x + 1)
            if c == 0xFF:
                lines.append(f'\tvenv_hold ${v:02X}'); x += 2; break
            lines.append(f'\tvenv_step ${v:02X},{c}'); x += 2
        self.add(a, x - a, lines)

    def walk_drum(self, a, i):
        self.lab(a, f'Drum{i:02d}')
        if a in self.items: return
        lines = [f'\tdrum_vol ${self.b(a):02X}']; x = a + 1
        while self.b(x) != 0xFF:
            if x in self.labels or x + 1 in self.labels:
                if x + 1 in self.labels:
                    lines.append(f'\tdb ${self.b(x):02X}'); x += 1
                lines.append('\t; no $FF terminator: the driver reads on into the next list')
                self.comments[a] = 'runs on into the next list (no $FF)'
                self.warn.append(f'drum {i} unterminated'); break
            lines.append(f'\tdrum_step ${self.b(x):02X},${self.b(x+1):02X}'); x += 2
        else:
            lines.append('\tdrum_end'); x += 1
        self.add(a, x - a, lines)

    def walk_arp(self, a, i):
        self.lab(a, f'Arp{i:02d}')
        if a in self.items: return
        x = a; vals = []
        runon = False
        while self.b(x) != 0x80:
            if x != a and x in self.labels:
                runon = True; break
            v = self.b(x); vals.append(v - 256 if v > 127 else v); x += 1
            if x - a > 256: self.warn.append(f'arp {i} runaway'); return
        lines = []
        for k in range(0, len(vals), 16):
            lines.append('\tdb ' + ', '.join(str(v) for v in vals[k:k+16]))
        if runon:
            self.comments[a] = 'no $80: runs on into the next list'
            self.add(a, x - a, lines); return
        lines.append('\tarp_end')
        self.add(a, x + 1 - a, lines)

    def walk_list(self, a, tune, ch):
        v = self.v
        if a in self.g.get('as_seq', ()):
            if a not in self.items:
                self.labels[a] = 'SilentList'
                self.comments[a] = ('a MANUAL sequence (4 x REST 128) used as a list: as a list its '
                                    'first byte, REST, is not a list command, so the channel stops at once')
                self.walk_seq(a, 0, 'as list')
            return
        start = a; lines = []; x = a; state = 0  # list starts in MANUAL
        seen_pos = {}
        while True:
            c = self.b(x)
            if x != start and x in self.labels and x not in seen_pos and x in self.owned:
                break
            seen_pos[x] = True
            if c == v['loop']:
                lines.append((x, f'\tmz_loop {self.b(x+1)}')); x += 2
            elif c == v['trans']:
                t = self.b(x + 1); t = t - 256 if t > 127 else t
                lines.append((x, f'\tmz_trans {t}')); x += 2
            elif self.jp and c == v['gtrans']:
                t = self.b(x + 1); t = t - 256 if t > 127 else t
                lines.append((x, f'\tmz_gtrans {t}')); x += 2
            elif c == v['code']['JUMP']:
                t = self.w(x + 1)
                lines.append((x, f'\tmz_jump {{L{t:04X}}}')); x += 3
                self.lab(t, f'Tune{tune:02d}_Ch{ch+1}.loop' if t != start else self.labels.get(t))
                break
            elif c < v['loop']:
                p = self.seqptr[c] if c < len(self.seqptr) else None
                lines.append((x, f'\tmz_seq {c}'))
                x += 1
                if p is not None:
                    self.seq_users[p].add(tune)
                    state = self.walk_seq(p, state, f'tune{tune}')
            else:
                lines.append((x, '\tmz_end' if c == v['code']['END'] else f'\tdb ${c:02X}\t; ends the list'))
                x += 1; break
        # list may contain labels in the middle (JUMP target): split
        self.emit_split(start, x, lines)

    def emit_split(self, start, end, lines):
        # lines: [(addr, text)] or [(addr, size, text)]; emit contiguous runs, split at labels
        if lines and len(lines[0]) == 2:
            ls = sorted(lines)
            el = []
            for i, (ad, t) in enumerate(ls):
                nx = ls[i + 1][0] if i + 1 < len(ls) else end
                el.append((ad, nx - ad, t))
        else:
            el = sorted(lines)
        runs = []
        for ad, sz, t in el:
            if runs and runs[-1][1] == ad and ad not in self.labels:
                runs[-1][1] = ad + sz; runs[-1][2].append(t)
            else:
                runs.append([ad, ad + sz, [t]])
        for s0, e0, ts in runs:
            if s0 not in self.items:
                self.add(s0, e0 - s0, ts)

    def walk_seq(self, a, state, user):
        if state is None and a not in getattr(self, 'seqparse', {}):
            ok = self.walk_seq0(a, None, user, dry=True)
            okl = self.walk_seq0(a, 255, user, dry=True)
            if ok and okl and ok[1] > okl[1]:
                # MANUAL parse hits notes past the period table, LENGTH parse does not
                r = self.walk_seq0(a, 255, user)
                self.comments[a] = (self.comments.get(a, '') + '; ' if a in self.comments else '') + \
                    'entry length mode unknown; parsed in LENGTH mode (a MANUAL parse gives notes past the table)'
                return r
            if not ok:
                ok2 = self.walk_seq0(a, 255, user, dry=True)
                if not ok2:
                    self.comments[a] = 'table entry points past the sound data (no sequence here)'
                    self.warn.append(f'seq ${a:04X} not parsed (past the data)')
                    self.pastend = a
                    return None
                if ok2:
                    r = self.walk_seq0(a, 255, user)
                    self.comments[a] = (self.comments.get(a, '') + '; ' if a in self.comments else '') + \
                        'entry length mode unknown; not valid in MANUAL mode, parsed in LENGTH mode'
                    return r
        return self.walk_seq0(a, state, user)

    def walk_seq0(self, a, state, user, dry=False):
        """Parse a sequence starting with AUTO_LEN state (0 = manual, else length).
        Returns the state at END.  None = unknown (parse as manual and flag)."""
        v = self.v
        if not hasattr(self, 'seqparse'): self.seqparse = {}
        el = []; x = a; st = state; visited = set()
        guessed = False
        jp = self.jp
        def leg():
            return (st or 0) & 0x100
        def evlen():
            nonlocal x, st, guessed
            if st is None:
                guessed = True; st = 0
            if st & 0xFF == 0:
                n = self.b(x); x += 1
                return n
            return None
        def postfix():
            # JP2: a length byte right after a note / REST belongs to it (unless MZ_LEN_MODE is set)
            nonlocal x, st
            if jp == 2 and not leg() and self.b(x) >= JP_LEN:
                n = self.b(x) - 0xBF
                el.append((x, 1, f'\tmz_len {n}')); x += 1
                st = n
        while True:
            if x in visited: break
            visited.add(x)
            ad = x; c = self.b(x); x += 1
            if jp == 2 and c == JP_NOISE:
                ops = [f'${self.b(x):02X}']; x += 1
                ln = evlen()
                if ln is not None: ops.append(str(ln))
                el.append((ad, x - ad, '\tmz_noise ' + ', '.join(ops))); continue
            if c < v['notelim']:
                el.append((ad, 1, f'\tmz_note {note_name(c)}'))
                postfix()
                ad2 = x
                ln = evlen()
                if ln is not None:
                    # MANUAL length goes with the note on one line unless a postfix byte came between
                    if ad2 == ad + 1:
                        el[-1] = (ad, 2, f'\tmz_note {note_name(c)}, {ln}')
                    else:
                        el.append((ad2, 1, f'\tdb {ln}\t; length'))
                continue
            if jp and c >= JP_LEN:
                n = c - 0xBF
                el.append((ad, 1, f'\tmz_len {n}'))
                st = n | leg(); continue
            if c not in v['cmds']:
                if dry: return False
                el.append((ad, 1, f'\tdb ${c:02X}\t; ?? not a command'))
                self.warn.append(f'bad seq byte ${c:02X} at ${ad:04X}')
                break
            name, args = v['cmds'][c]
            ops = []
            post = None
            for k in args:
                bb = self.b(x)
                sb = bb - 256 if bb > 127 else bb
                if k == 'b':
                    if name in ('LENGTH', 'ARPON', 'DRUM', 'VOLENV', 'VOLENV_ALT', 'LONG', 'ENVHOLD'): ops.append(str(bb))
                    elif name in ('GLION', 'EFFON', 'VIBON'):
                        ops.append(str(sb) if (len(ops) == 0 and name != 'VIBON') or (len(ops) == 1 and name == 'VIBON') else str(bb))
                    else: ops.append(f'${bb:02X}')
                    x += 1
                elif k == 'n':
                    ops.append(note_name(bb)); x += 1
                elif k == 'p':
                    ops.append(HWREG.get(bb, f'$FF{bb:02X}')); x += 1
                elif k == 'w':
                    t = self.w(x); x += 2; ops.append(f'{{L{t:04X}}}')
                elif k == 'W':
                    ops.append(','.join(f'${self.b(x+i):02X}' for i in range(16))); x += 16
                elif k == 'L':
                    if name == 'REST' and jp == 2 and not leg() and self.b(x) >= JP_LEN:
                        post = self.b(x) - 0xBF; x += 1; st = post
                    ln = evlen()
                    if ln is not None: ops.append(str(ln))
            mac = 'mz_' + name.lower().replace('_', '')
            if post is not None:
                el.append((ad, 1, f'\t{mac}'))
                el.append((ad + 1, x - ad - 1, f'\tmz_len {post}' + (f'\n\tdb {ops[0]}\t; length' if ops else '')))
            else:
                el.append((ad, x - ad, f'\t{mac}' + (' ' + ', '.join(ops) if ops else '')))
            if name == 'LENGTH':
                st = self.b(x - 1) | leg()
            elif name == 'MANUAL':
                st = leg()
            elif name == 'OLDMODE':
                st = (st or 0) | 0x100
            elif name == 'END':
                break
            elif name == 'JUMP':
                t = self.w(x - 2)
                if dry:
                    x = t; continue
                if t not in self.labels:
                    self.labels[t] = (self.labels.get(a) or f'L{a:04X}') + f'.j{t:04X}'
                x = t
        self._dry_end = x; self._dry_jump = any('mz_jump' in t for _, _, t in el)
        if dry: return (True, sum(1 for _, _, t in el if t.startswith('\tmz_note $')))
        text = [t for _, _, t in el]
        if guessed:
            self.comments[a] = (self.comments.get(a, '') + '; ' if a in self.comments else '') + 'entry length mode unknown, parsed as MANUAL'
        prev = self.seqparse.get(a)
        if prev is not None:
            if prev[1] != text:
                self.warn.append(f'seq ${a:04X} parses differently: entry {state} ({user}) vs {prev[0]} ({prev[2]})')
            return st
        self.seqparse[a] = (state, text, user)
        self.emit_split(a, None, el)
        return st

    # ---------------- output ----------------
    def build_labels(self):
        # code labels from R2 by alignment
        if self.key == 'robocop2':
            names = dict(R2_NAMES)
        elif self.jp:
            names = dict(JP_NAMES[self.key])
        else:
            ref = Disasm('robocop2'); ref.trace()
            names = self.align(ref)
        self.names = names
        for a in self.code:
            ins = self.code[a]
            l, t, k, val, flow, cond = ins
            if flow in ('jp', 'jr', 'call') and val in self.code:
                if val not in names:
                    names[val] = f'.l{val:04X}'
        if self.key == 'parasol':
            for a, n in zip(self.g['entries'], ['SndKillAllSound', 'SndKillTune', 'SndKillSfx',
                                                'SndInitTune', 'SndInitSfx', 'SndRefresh']):
                names[a] = n
        for a in self.g['entries']:
            names.setdefault(a, f'Entry{a:04X}')
        for a, n in names.items():
            self.labels[a] = n

    def align(self, ref):
        def norm(d):
            seq = []
            for a in sorted(d.code):
                l, t, k, val, flow, cond = d.code[a]
                seq.append((a, t))
            return seq
        A = norm(ref); B = norm(self)
        sm = difflib.SequenceMatcher(None, [t for _, t in A], [t for _, t in B], autojunk=False)
        out = {}
        for tag, i1, i2, j1, j2 in sm.get_opcodes():
            if tag == 'equal':
                for i, j in zip(range(i1, i2), range(j1, j2)):
                    if A[i][0] in R2_NAMES:
                        out[B[j][0]] = R2_NAMES[A[i][0]]
        # data-ish code labels
        return out

    def render_operand(self, k, val, flow):
        if k == 'n8': return f'${val:02X}'
        if k == 'io':
            n = HWREG.get(val & 0xFF) or self.ramexpr(val)
            return n if n else f'${val:04X}'
        if k in ('a16', 'n16', 'e8'):
            if self.lo <= val < self.hi:
                return self.labref(val)
            r = self.ramexpr(val)
            if r and k != 'n16' or (r and k == 'n16' and 0xC000 <= val < 0xE000):
                return r
            return f'${val:04X}'
        return f'${val:04X}'

    def labref(self, val, scope=None):
        if val in self.labels:
            n = self.labels[val]
            if n.startswith('.'):
                return self.fullname(val)
            return n
        # inside an instruction or data item: nearest preceding label + offset
        b = max(a for a in self.labels if a <= val)
        return f'{self.fullname(b)}+{val-b}'

    def fullname(self, a):
        n = self.labels[a]
        if not n.startswith('.'): return n
        p = max(x for x in self.labels if x < a and '.' not in self.labels[x])
        return self.labels[p] + n

    def render(self):
        g = self.g
        self.lo = self.start
        hi = max([a + s for a, (s, _) in self.items.items()] + [self.code_end, g.get('end', 0)])
        self.hi = hi
        out = []
        addr = self.lo
        cur_global = None
        keys = sorted(set(list(self.code) + list(self.items)))
        def resolve(txt):
            # replace {LXXXX}
            import re
            return re.sub(r'\{L([0-9A-F]{4})\}', lambda m: self.labref(int(m.group(1), 16)), txt)
        while addr < hi:
            if addr in self.labels:
                n = self.labels[addr]
                if '.' in n and not n.startswith('.'):
                    par, loc = n.split('.', 1)
                    if par != cur_global:
                        # parent label not emitted yet: emit as global (should not happen)
                        n = n
                    else:
                        n = '.' + loc
                if not n.startswith('.'):
                    cur_global = n
                    out.append('')
                    note = (ROUTINE_NOTES_JP[self.g['ver']] if self.jp else {}).get(n, ROUTINE_NOTES.get(n))
                    if note:
                        out.append('; ' + '-' * 75)
                        for ln in note.split('\n'): out.append('; ' + ln)
                        out.append('; ' + '-' * 75)
                    out.append(f'{n}::' if n in self.exported else f'{n}:')
                else:
                    out.append(f'{n}:')
                if addr in self.comments:
                    out[-1] += f'\t; {self.comments[addr]}'
            if addr in self.code:
                l, t, k, val, flow, cond = self.code[addr]
                if k:
                    t = t.replace('{}', self.opov.get(addr) or self.render_operand(k, val, flow))
                t = self.fix_sp(t, addr)
                bs = ' '.join(f'{self.b(addr+i):02X}' for i in range(l))
                out.append(f'\t{t:24}; ${addr:04X}  {bs}' if self.listing else f'\t{t}')
                addr += l
            elif addr in self.items:
                s, lines = self.items[addr]
                for ln in lines: out.append(resolve(ln))
                addr += s
            else:
                # raw bytes until next known thing
                nxt = min([a for a in keys if a > addr] + [hi])
                lbl = [a for a in self.labels if addr < a < nxt]
                if lbl: nxt = min(lbl)
                for i in range(addr, nxt, 16):
                    out.append('\tdb ' + ', '.join(f'${self.b(x):02X}' for x in range(i, min(i + 16, nxt)))
                                + f'\t; ${i:04X} unreferenced')
                addr = nxt
        if hi in self.labels:
            out.append('')
            out.append(f'{self.labels[hi]}:\t; {self.comments.get(hi, "")}')
        return out, hi

    def stack_depth(self):
        """Depth of pushes (relative to Mz60Hz entry) at every instruction reachable from Mz60Hz."""
        start = [a for a, n in self.labels.items() if n == 'Mz60Hz'][0]
        depth = {}
        todo = [(start, 0)]
        for i in range(len(self.order)):
            todo.append((self.w(self.g['cmdtbl'] + 2 * i), 0))
        while todo:
            a, d = todo.pop()
            while a in self.code and a not in depth:
                depth[a] = d
                l, t, k, val, flow, cond = self.code[a]
                if t.startswith('push'): d += 2
                elif t.startswith('pop'): d -= 2
                if flow in ('jp', 'jr') and val in self.code:
                    todo.append((val, d))
                    if not cond: break
                if flow in ('ret', 'jphl') and not cond: break
                a += l
        self.depth = depth

    def fix_sp(self, t, addr):
        import re
        m = re.match(r'ld hl,sp\+(\d+)$', t)
        if not m or addr not in self.depth: return t
        n = int(m.group(1)) - self.depth[addr]
        if n in self.fat:
            f = self.fat[n]
        else:
            return t
        return f'ld hl,sp+{f}' + (f'+{self.depth[addr]}' if self.depth[addr] else '')

    def table_refs(self):
        """Find add a,lo ... adc a,hi / ld a,hi ... adc a,0 pairs that build a table address."""
        self.opov = {}
        addrs = sorted(self.code)
        idx = {a: i for i, a in enumerate(addrs)}
        for i, a in enumerate(addrs):
            l, t, k, val, flow, cond = self.code[a]
            if t != 'add a,{}': continue
            lo = val
            for j in range(i + 1, min(i + 5, len(addrs))):
                b = addrs[j]; lb, tb, kb, vb, _, _ = self.code[b]
                if tb == 'adc a,{}' and vb != 0:
                    hi, hia = vb, b; break
                if tb == 'ld a,{}' and kb == 'n8':
                    nb = addrs[j + 1]
                    if self.code[nb][1] == 'adc a,{}' and self.code[nb][3] == 0:
                        hi, hia = vb, b; break
            else:
                continue
            V = (hi << 8) | lo
            cmd = self.g['cmdtbl'] - self.v['base']
            if V in self.labels and '.' not in self.labels[V]:
                e = self.labels[V]
            elif V == cmd:
                e = 'TblMzCmd-CMD_JUMP'
            else:
                continue
            self.opov[a] = f'LOW({e})'; self.opov[hia] = f'HIGH({e})'
        # ld [hl],lo / inc hl / ld [hl],hi storing a dummy pointer; cp/sub against command codes
        cmdname = {self.v['loop']: 'CMD_LOOP', self.v['trans']: 'CMD_TRANS', self.v['base']: 'CMD_JUMP'}
        if self.jp:
            cmdname[self.v['gtrans']] = 'CMD_GTRANS'
        for i, a in enumerate(addrs):
            l, t, k, val, flow, cond = self.code[a]
            mznote = [x for x, n in self.labels.items() if n == 'MzNote'][0]
            if t in ('cp {}', 'sub {}') and val in cmdname and a < mznote:
                self.opov[a] = cmdname[val]
            if self.jp and k == 'n8':
                if t == 'cp {}' and val == JP_LEN: self.opov[a] = 'CMD_LEN'
                if t == 'sub {}' and val == JP_LEN - 1: self.opov[a] = 'CMD_LEN-1'
                if t == 'cp {}' and val == JP_NOISE and self.jp == 2: self.opov[a] = 'CMD_NOISE'
            if t == 'ld [hl],{}' and i + 2 < len(addrs):
                b = addrs[i + 2]; lb, tb, kb, vb, _, _ = self.code[b]
                if tb == 'ld [hl],{}' and self.code[addrs[i + 1]][1] == 'inc hl':
                    V = (vb << 8) | val
                    for tgt, off in ((self.g['dummy_mz'], 0), (self.g['dummy_fx'], 1), (self.g['dummy_mz'], 1)):
                        if V + off == tgt:
                            e = self.labels[tgt] + ('-1' if off else '')
                            self.opov[a] = f'LOW({e})'; self.opov[b] = f'HIGH({e})'; break
                    else:
                        if V == self.g.get('venv_default'):
                            self.opov[a] = 'LOW(VolEnvDefault)'; self.opov[b] = 'HIGH(VolEnvDefault)'

    def run(self, listing=False):
        self.listing = listing
        self.trace()
        self.build_labels()
        self.walk_data()
        self.stack_depth()
        self.table_refs()
        self.exported = {'KillAllSound', 'KillTune', 'KillSfx', 'InitTune', 'InitSfx', 'MzRefresh',
                         'SndKillAllSound', 'SndKillTune', 'SndKillSfx', 'SndInitTune', 'SndInitSfx', 'SndRefresh'}
        return self.render()


OUTNAMES = {'robocop': 'RoboCop', 'robocop2': 'RoboCop2', 'hook': 'Hook', 'parasol': 'ParasolStars',
            'jp1': 'JurassicPark', 'jp2': 'JurassicPark2'}
INC = {'v1': 'ocean_v1.inc', 'v1h': 'ocean_v1.inc', 'v2': 'ocean_v2.inc', 'ps': 'ocean_ps.inc',
       'jp1': 'ocean_jp1.inc', 'jp2': 'ocean_jp2.inc'}

def write(key, outdir):
    d = Disasm(key)
    out, hi = d.run()
    g = d.g; name = OUTNAMES[key]
    r = g['ram']
    ram = [f'; {g["title"]} - sound RAM (read from the ROM)']
    for kind, bases in (('wMzChannel', r['mz']), ('wFxChannel', r['fx'])):
        for i, b in enumerate(bases):
            ram.append(f'DEF {kind}{i+1}\tEQU ${b:04X}')
    for a, n in sorted(r['named'].items()):
        ram.append(f'DEF {n}\tEQU ${a:04X}')
    open(os.path.join(outdir, f'{name}_ram.inc'), 'w').write('\n'.join(ram) + '\n')
    hdr = [f'; {g["title"]} - sound driver and data (Ocean, Jonathan Dunn)',
           f'; Bank {d.bank}, ${d.start:04X}-${hi-1:04X}. Generated disassembly; rebuilds byte-identical.',
           f'; See {name}_SoundDriver.md for the documentation.', '',
           f'\t\tINCLUDE\t"{INC[g["ver"]]}"', '\t\tINCLUDE\t"ocean_sound.inc"',
           f'\t\tINCLUDE\t"{name}_ram.inc"', '',
           f'SECTION "{name}Sound",ROMX[${d.start:04X}],BANK[{d.bank}]']
    open(os.path.join(outdir, f'{name}_sound.asm'), 'w').write('\n'.join(hdr + out) + '\n')
    return d, hi

if __name__ == '__main__':
    keys = sys.argv[1:] or ['robocop', 'robocop2', 'hook', 'parasol', 'jp1', 'jp2']
    for key in keys:
        d, hi = write(key, RGBDS)
        for w in dict.fromkeys(d.warn): print('  note:', w)
        print(f'{OUTNAMES[key]}_sound.asm: bank {d.bank} ${d.start:04X}-${hi-1:04X}, tunes {d.ntune}, '
              f'SFX {d.nfx}, sequences {len(d.seqptr)}, drums {d.ndrum}, arpeggios {d.narp}')
