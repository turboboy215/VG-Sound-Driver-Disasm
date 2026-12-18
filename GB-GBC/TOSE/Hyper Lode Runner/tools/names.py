"""Symbols: hardware registers and driver RAM per version."""

HW = {
    0xFF10: 'rNR10', 0xFF11: 'rNR11', 0xFF12: 'rNR12', 0xFF13: 'rNR13', 0xFF14: 'rNR14',
    0xFF16: 'rNR21', 0xFF17: 'rNR22', 0xFF18: 'rNR23', 0xFF19: 'rNR24',
    0xFF1A: 'rNR30', 0xFF1B: 'rNR31', 0xFF1C: 'rNR32', 0xFF1D: 'rNR33', 0xFF1E: 'rNR34',
    0xFF20: 'rNR41', 0xFF21: 'rNR42', 0xFF22: 'rNR43', 0xFF23: 'rNR44',
    0xFF24: 'rNR50', 0xFF25: 'rNR51', 0xFF26: 'rNR52', 0xFF30: '_AUD3WAVERAM',
    0x2100: 'rROMB0',
}

# version 2/3: 25-byte slot copied to $FFE6-$FFFE
HRAM_V2 = [
    ('hStepLo', 'step (event index) low byte; $FFFF = stopped, 0 = start'),
    ('hChan', 'bits 0-1 channel, bits 4-6 vibrato shape, bit 7 vibrato on'),
    ('hPtrLo', 'stream pointer'),
    ('hPtrHi', ''),
    ('hSpeed', 'bits 0-3 speed, bit 4 alternate period table, bits 6-7 duty'),
    ('hSpeedCnt', 'speed counter (version 3: accumulator)'),
    ('hVolume', 'NRx2 value (wave: NR32 value)'),
    ('hDuration', 'ticks left of the current note'),
    ('hSweep', 'NR10 value (KBB wave channel: wave number)'),
    ('hLoop1', 'loop counter for $Bn 00'),
    ('hLoop2', 'loop counter for $Bn xx'),
    ('hEnvShape', 'soft envelope shape << 4 (0 = off)'),
    ('hEnvLen', 'soft envelope length in frames (wave: decay length)'),
    ('hEnvPos', 'frames since the note started, up to hEnvLen'),
    ('hSlideRate', 'volume slide steps left (signed: + up, - down)'),
    ('hSlidePeriod', 'ticks per volume slide step'),
    ('hSlideCnt', 'volume slide counter'),
    ('hFreqLo', 'period low byte, clamped to 2..253 (vibrato base)'),
    ('hFreqHi', 'last NRx4 value (period high | $80)'),
    ('hMarkLo', 'loop mark (step) low byte'),
    ('hPan', 'NR51 bits for the channel ($FF = both)'),
    ('hVibDelay', 'vibrato delay in ticks'),
    ('hVibCnt', 'vibrato delay counter'),
    ('hStepHi', 'step high byte'),
    ('hMarkHi', 'loop mark high byte'),
]

WRAM_V2 = [
    (0x96, 'wClaimed', 'NR51 bits of the channels already used by a higher slot this update'),
    (0x97, 'wNR51', 'shadow NR51, written at the end of each update'),
    (0x98, 'wChan', 'channel of the current slot (0-3)'),
    (0x99, 'wChanBits', 'NR51 bits of the current channel ($11 << channel)'),
    (0x9A, 'wChanBits2', 'the same (used for the pan)'),
    (0x9B, 'wRegOfs', 'register offset of the channel (channel * 5)'),
    (0x9C, 'wFrame', 'frame counter (vibrato phase)'),
    (0x9D, 'wSlotIdx', 'slot index in SoundUpdate'),
    (0x9E, 'wSoundId', 'sound being started'),
    (0x9F, 'wMusicOn', 'CS4 only: bit 7 clear = slots 2-5 paused'),
]

# version 1: 21-byte slot copied to $FFE8-$FFFC
HRAM_V1 = [
    ('hStep', 'step (event index); $FF = stopped, 0 = start'),
    ('hChan', 'bits 0-1 channel, bits 4-6 vibrato shape, bit 7 vibrato on'),
    ('hPtrLo', 'stream pointer'),
    ('hPtrHi', ''),
    ('hSpeed', 'bits 0-3 speed, bits 6-7 duty'),
    ('hSpeedCnt', 'speed counter'),
    ('hVolume', 'NRx2 value (wave: NR32 value)'),
    ('hDuration', 'ticks left of the current note'),
    ('hSweep', 'NR10 value (wave channel: -length, written to NR31)'),
    ('hLoop1', 'loop counter for $Bn 00'),
    ('hLoop2', 'loop counter for $Bn xx'),
    ('hEnvShape', 'soft envelope shape << 4 (0 = off)'),
    ('hEnvLen', 'soft envelope length in frames'),
    ('hEnvPos', 'frames since the note started, up to hEnvLen'),
    ('hSlideRate', 'volume slide steps left (signed)'),
    ('hSlidePeriod', 'ticks per volume slide step'),
    ('hSlideCnt', 'volume slide counter'),
    ('hFreqLo', 'period low byte, clamped to 2..253 (vibrato base)'),
    ('hFreqHi', 'last NRx4 value'),
    ('hMark', 'loop mark (step)'),
    ('hPan', 'NR51 bits for the channel ($FF = both)'),
]

WRAM_V1 = [
    (0x7E, 'wClaimed', 'NR51 bits of the channels already used by a higher slot this update'),
    (0x7F, 'wNR51', 'shadow NR51, written at the end of each update'),
    (0x80, 'wChan', 'channel of the current slot (0-3)'),
    (0x81, 'wChanBits', 'NR51 bits of the current channel ($11 << channel)'),
    (0x82, 'wChanBits2', 'the same (used for the pan)'),
    (0x83, 'wRegOfs', 'register offset of the channel (channel * 5)'),
    (0x84, 'wFrame', 'frame counter (vibrato phase)'),
    (0x85, 'wSlotIdx', 'slot index in SoundUpdate'),
    (0x86, 'wSoundId', 'sound being started'),
]
RAMTAB_V1 = [
    (0xDA00, 'wVolTable', 'volume table (256 bytes) expanded by SoundSetup'),
    (0xDB00, 'wEnvTable', 'soft envelope table (shape 1..9, 16 bytes each)'),
    (0xDB90, 'wVibTable', 'vibrato table (8 shapes x 16 signed offsets)'),
]


def ram_symbols(version, base=0xDD00):
    """address -> name"""
    sym = {}
    if version == 1:
        for i, (n, c) in enumerate(HRAM_V1):
            sym[0xFFE8 + i] = n
        for o, n, c in WRAM_V1:
            sym[base + o] = n
        for a, n, c in RAMTAB_V1:
            sym[a] = n
    else:
        for i, (n, c) in enumerate(HRAM_V2):
            sym[0xFFE6 + i] = n
        for o, n, c in WRAM_V2:
            if n == 'wMusicOn' and version != '2b':
                continue
            sym[base + o] = n
    sym[base] = 'wSlots'
    return sym


def ram_include(version, game, base=0xDD00):
    L = [f'; {game}: sound driver RAM (generated by gen_tose.py)', '']
    if version == 1:
        hb, hr, wr, ss = 0xFFE8, HRAM_V1, WRAM_V1, 21
    else:
        hb, hr, wr, ss = 0xFFE6, HRAM_V2, WRAM_V2, 25
    L.append(f'DEF SLOT_SIZE EQU {ss}')
    L.append(f'DEF NUM_SLOTS EQU 6')
    L.append(f'DEF wSlots EQU ${base:04X}  ; 6 slots of SLOT_SIZE bytes, same layout as the HRAM work area')
    for o, n, c in wr:
        if n == 'wMusicOn' and version != '2b':
            continue
        L.append(f'DEF {n} EQU ${base + o:04X}  ; {c}')
    if version == 1:
        for a, n, c in RAMTAB_V1:
            L.append(f'DEF {n} EQU ${a:04X}  ; {c}')
    L.append('')
    L.append('; HRAM work area: the slot being updated is copied here')
    for i, (n, c) in enumerate(hr):
        L.append(f'DEF {n} EQU ${hb + i:04X}' + (f'  ; {c}' if c else ''))
    return '\n'.join(L) + '\n'


# ---------------------------------------------------------------- later games
WRAM_LRK = [
    (0xA0, 'wSyncMask', 'SetSync: slots that change speed together'),
    (0xA1, 'wSyncSpeed', 'SetSync: the new speed (low nibble)'),
    (0xA2, 'wSyncDone', 'slots that reached the end of a note this update'),
    (0xA3, 'wFirstSlot', '0, or 4 while the music is paused (only 2 slots run)'),
    (0xA5, 'wWaveLoaded', 'wave number now in wave RAM'),
]

# version 4: (offset, name, comment)
FIELDS_BRM = [
    (0, 'hStepLo', 'step (event index); $FFFF = stopped, 0 = start'), (1, 'hStepHi', ''),
    (2, 'hChan', 'bits 0-1 channel, bits 4-7 vibrato shape + 1 (0 = off)'),
    (3, 'hPtrLo', 'stream pointer'), (4, 'hPtrHi', ''), (5, 'hBank', 'ROM bank of the stream'),
    (6, 'hSpeed', 'bits 0-3 speed, bit 4 alternate period table, bits 6-7 duty'),
    (7, 'hSpeedAcc', 'speed accumulator'), (8, 'hVolume', 'NRx2 value (wave: NR32 value)'),
    (9, 'hDuration', 'ticks left of the current note'),
    (10, 'hSweep', 'NR10 value (wave channel: wave number)'), (11, 'hUnused11', 'cleared at the start, never read'),
    (12, 'hBranch', 'branch variable of the stream ($A9)'),
    (13, 'hEnvShape', 'soft envelope shape << 4 (0 = off)'), (14, 'hEnvLen', 'soft envelope length (wave: decay length)'),
    (15, 'hEnvPos', 'frames since the note started, up to hEnvLen'),
    (16, 'hSlideRate', 'volume slide steps left (signed)'), (17, 'hSlidePeriod', 'ticks per volume slide step'),
    (18, 'hSlideCnt', 'volume slide counter'), (19, 'hFreqLo', 'period low byte, clamped to 2..253 (0 = rest)'),
    (20, 'hFreqHi', 'last NRx4 value ($80 = rest)'), (21, 'hUnused21', 'never used'),
    (22, 'hPan', 'NR51 bits for the channel ($FF = both)'), (23, 'hVibDelay', 'vibrato delay in ticks'),
    (24, 'hVibCnt', 'vibrato delay counter'), (25, 'hEnvTable', 'soft envelope table number ($A8)'),
    (26, 'hUnused26', 'never used'),
]
FIELDS_GMR = [
    (0, 'hStepLo', 'step (event index); $FFFF = stopped, 0 = start'),
    (1, 'hChan', 'bits 0-1 channel, bits 4-6 vibrato shape, bit 7 vibrato on'),
    (2, 'hPtrLo', 'stream pointer'), (3, 'hPtrHi', ''), (4, 'hBank', 'ROM bank of the stream'),
    (5, 'hSpeed', 'bits 0-3 speed, bit 4 alternate period table, bits 6-7 duty'),
    (6, 'hSpeedAcc', 'speed accumulator'), (7, 'hVolume', 'NRx2 value (wave: NR32 value)'),
    (8, 'hDuration', 'ticks left of the current note'),
    (9, 'hSweep', 'NR10 value (wave channel: wave number)'), (10, 'hUnused10', 'cleared at the start, never read'),
    (11, 'hBranch', 'branch variable of the stream ($A9)'),
    (12, 'hEnvShape', 'soft envelope shape << 4 (0 = off)'), (13, 'hEnvLen', 'soft envelope length (wave: decay length)'),
    (14, 'hEnvPos', 'frames since the note started, up to hEnvLen'),
    (15, 'hSlideRate', 'volume slide steps left (signed)'), (16, 'hSlidePeriod', 'ticks per volume slide step'),
    (17, 'hSlideCnt', 'volume slide counter'), (18, 'hFreqLo', 'period low byte, clamped to 2..253 (0 = rest)'),
    (19, 'hFreqHi', 'last NRx4 value ($80 = rest)'), (20, 'hUnused20', 'never used'),
    (21, 'hPan', 'NR51 bits for the channel ($FF = both)'), (22, 'hVibDelay', 'vibrato delay in ticks'),
    (23, 'hVibCnt', 'vibrato delay counter'), (24, 'hEnvTable', 'soft envelope table number ($A8)'),
    (25, 'hLoop0', 'loop record 0: counter, step low, step high'), (26, 'hLoop0Lo', ''), (27, 'hLoop0Hi', ''),
    (28, 'hLoop1', 'loop record 1'), (29, 'hLoop1Lo', ''), (30, 'hLoop1Hi', ''),
    (31, 'hLoop2', 'loop record 2'), (32, 'hLoop2Lo', ''), (33, 'hLoop2Hi', ''),
    (34, 'hLoop3', 'loop record 3'), (35, 'hLoop3Lo', ''), (36, 'hLoop3Hi', ''),
    (37, 'hStepHi', 'step high byte'),
]
FIELDS_DWM = [
    (0, 'hStepLo', 'step (event index); $FFFF = stopped, 0 = start'),
    (1, 'hChan', 'bits 0-1 channel, bits 4-6 vibrato shape, bit 7 vibrato on'),
    (2, 'hPtrLo', 'stream pointer'), (3, 'hPtrHi', ''), (4, 'hBank', 'ROM bank of the stream'),
    (5, 'hSpeed', 'bits 0-3 speed, bit 4 alternate period table, bits 6-7 duty'),
    (6, 'hSpeedAcc', 'speed accumulator'), (7, 'hVolume', 'NRx2 value (wave: NR32 value)'),
    (8, 'hDuration', 'ticks left of the current note'),
    (9, 'hSweep', 'NR10 value (wave channel: wave number)'),
    (10, 'hLoop1', 'counter of $Bn $00 loops'), (11, 'hLoop2', 'counter of the other $Bn loops'),
    (12, 'hEnvShape', 'soft envelope shape << 4 (0 = off)'), (13, 'hEnvLen', 'soft envelope length (wave: decay length)'),
    (14, 'hEnvPos', 'frames since the note started, up to hEnvLen'),
    (15, 'hSlideRate', 'volume slide steps left (signed)'), (16, 'hSlidePeriod', 'ticks per volume slide step'),
    (17, 'hSlideCnt', 'volume slide counter'), (18, 'hFreqLo', 'period low byte, clamped to 2..253 (0 = rest)'),
    (19, 'hFreqHi', 'last NRx4 value ($80 = rest)'), (20, 'hMarkLo', 'loop mark (low byte)'),
    (21, 'hPan', 'NR51 bits for the channel ($FF = both)'), (22, 'hVibDelay', 'vibrato delay in ticks'),
    (23, 'hVibCnt', 'vibrato delay counter'), (24, 'hEnvTable', 'soft envelope table number ($A8; not reset by SoundPlay)'),
    (25, 'hStepHi', 'step high byte'),
]
FIELDS_MGS = [f for f in FIELDS_BRM if f[0] not in (21, 26)] + [
    (21, 'hEchoVol', 'echo: bits 0-3 level factor - 1, bits 4-7 the volume saved during the echo'),
    (26, 'hEchoCnt', 'echo: ticks left of the echo part of the note'),
    (27, 'hEcho', 'echo: $F0 | length in ticks ($AA), 0 = off'),
]
FIELDS_MGS.sort()
GLOBALS4 = [
    (0, 'Claimed', 'NR51 bits of the channels already used by a higher slot this update'),
    (1, 'NR51', 'shadow NR51, written at the end of each update'),
    (2, 'CurChan', 'channel of the current slot (0-3)'),
    (3, 'ChanBits', 'NR51 bits of the current channel'), (4, 'ChanBits2', 'the same (used for the pan)'),
    (5, 'RegOfs', 'register offset of the channel (channel * 5)'), (6, 'Frame', 'frame counter (vibrato phase)'),
    (7, 'SlotIdx', 'slot index in SoundUpdate'), (8, 'SoundId', 'sound being started'),
]
GLOBALS4B = [
    (0, 'wSyncMask', 'SetSync: slots that change speed together'), (1, 'wSyncSpeed', 'SetSync: the new speed'),
    (2, 'wSyncDone', 'slots that reached the end of a note this update'),
    (3, 'wFirstSlot', '0, or 4 while the music is paused (only 2 slots run)'),
    (4, 'wSavedNR51', 'NR51 shadow restored by SoundResume (nothing writes it)'),
    (5, 'wWaveLoaded', 'wave number now in wave RAM'),
    (6, 'wBranch', 'branch variable set by the game ($A9 $FE)'),
    (7, 'wWaveReload', 'set when a sound effect on the wave channel ends; the music wave is reloaded'),
]
LAYOUT4 = {
    'BRM': dict(slots=0xDC00, size=27, work=0xFFD8, fields=FIELDS_BRM, g1=(0xDCEA, 'w'), g2=0xDCF4, loops=0xDCA2),
    'STK': dict(slots=0xC200, size=27, work=0xFFD8, fields=FIELDS_BRM, g1=(0xFFF3, 'h'), g2=0xC2EA, loops=0xC2A2),
    'GMR': dict(slots=0xD500, size=38, work=0xFFC7, fields=FIELDS_GMR, g1=(0xD5E4, 'w'), g2=0xD5EE, loops=None),
    'DWM': dict(slots=0xDD80, size=26, work=0xFFE4, fields=FIELDS_DWM, g1=(0xDE1C, 'w'), g2=0xDE26, loops=None,
                g2used=(0, 1, 2, 3, 5), extra=[(0xFFFE, 'hMarkHi', 'loop mark (high byte): outside the slot, shared by all slots')]),
    'MGS': dict(slots=0xDC00, size=28, work=0xFFD8, fields=FIELDS_MGS, g1=(0xDCF0, 'w'), g2=0xDCFB, loops=0xDCA8,
                extra=[(0xDCF9, 'wSoundIdHi', 'sound being started (high byte)'),
                       (0xDD08, 'wSoundReq', 'id of the next sound to start (16 bits; written by the game, + 1 per sound)'),
                       (0xDD09, 'wSoundReqHi', ''), (0xC0D7, 'wSoundEnded', 'game variable: set to 0 when any stream ends')]),
    'HKB': dict(slots=0xDC00, size=27, work=0xFFD8, fields=FIELDS_BRM, g1=(0xDCEA, 'w'), g2=0xDCF4, loops=0xDCA2),
    'LK2': dict(slots=0xDD00, size=27, work=0xFFD8, fields=FIELDS_BRM, g1=(0xDDEA, 'w'), g2=0xDDF4, loops=0xDDA2),
}


def game_symbols(game, version):
    if game == 'GBH':
        return gbh_symbols()
    if game in LAYOUT4:
        L = LAYOUT4[game]
        sym = {L['slots']: 'wSlots'}
        for o, n, c in L['fields']:
            sym[L['work'] + o] = n
        a, p = L['g1']
        for o, n, c in GLOBALS4:
            sym[a + o] = p + n
        for o, n, c in GLOBALS4B:
            if o in L.get('g2used', range(8)):
                sym[L['g2'] + o] = n
        for a2, n, c in L.get('extra', []):
            sym[a2] = n
        if L['loops']:
            sym[L['loops']] = 'wLoops'
        return sym
    sym = ram_symbols(version if version != '3b' else 3)
    if game == 'LRK':
        for o, n, c in WRAM_LRK:
            sym[0xDD00 + o] = n
    return sym


def game_ram_include(game, version, title):
    if game == 'GBH':
        return gbh_ram_include(title)
    if game not in LAYOUT4:
        s = ram_include(version if version != '3b' else 3, title)
        if game == 'LRK':
            s += '\n; Legend of the River King additions\n'
            for o, n, c in WRAM_LRK:
                s += f'DEF {n} EQU ${0xDD00 + o:04X}  ; {c}\n'
        return s
    L = LAYOUT4[game]
    out = [f'; {title}: sound driver RAM (generated by gen_tose.py)', '',
           f'DEF SLOT_SIZE EQU {L["size"]}', 'DEF NUM_SLOTS EQU 6',
           f'DEF wSlots EQU ${L["slots"]:04X}  ; 6 slots of SLOT_SIZE bytes, same layout as the HRAM work area']
    if L['loops']:
        out.append(f'DEF wLoops EQU ${L["loops"]:04X}  ; loop records: 6 slots x 4 marks x (counter, step low, step high)')
    a, p = L['g1']
    for o, n, c in GLOBALS4:
        out.append(f'DEF {p}{n} EQU ${a + o:04X}  ; {c}')
    for o, n, c in GLOBALS4B:
        if o in L.get('g2used', range(8)):
            out.append(f'DEF {n} EQU ${L["g2"] + o:04X}  ; {c}')
    out += ['', '; HRAM work area: the slot being updated is copied here']
    for o, n, c in L['fields']:
        out.append(f'DEF {n} EQU ${L["work"] + o:04X}' + (f'  ; {c}' if c else ''))
    for a2, n, c in L.get('extra', []):
        out.append(f'DEF {n} EQU ${a2:04X}  ; {c}')
    return '\n'.join(out) + '\n'


# GB Harobots (version 5)
FIELDS_GBH = [
    (0, 'hInfo', 'slot info from the header: bits 0-2 slot, bits 4-6 priority'),
    (1, 'hPtrLo', 'stream pointer (address of the next event)'), (2, 'hPtrHi', ''),
    (3, 'hDurLo', 'duration (music: 75 per length unit, minus the tempo each frame; sound effects: frames)'),
    (4, 'hDurHi', ''), (5, 'hDurRem', 'music: duration left over when the last event was read'),
    (6, 'hNote', 'note byte (octave << 4 | semitone; 14, 15 = rest; noise: NR43 value)'),
    (7, 'hVolume', 'NRx2 value with the nibbles swapped (low nibble = volume)'),
    (8, 'hVolBase', 'volume (low nibble) used by the envelopes and the fade'),
    (9, 'hDuty', 'duty (wave channel: wave number)'), (10, 'hPan', 'NR51 bits of the slot'),
    (11, 'hEnvA', '$C0: attack length'), (12, 'hEnvACnt', 'attack counter'),
    (13, 'hEnvB', '$C1: decay length'), (14, 'hEnvBCnt', 'decay counter'),
    (15, 'hVibDelay', '$D0: vibrato delay'), (16, 'hVibDelayCnt', 'vibrato delay counter'),
    (17, 'hVibDepth', '$D1: vibrato depth (bit 7: going down)'),
    (18, 'hVibRate', '$D2: frames per vibrato step'), (19, 'hVibRateCnt', 'vibrato step counter'),
    (20, 'hVibOfs', 'vibrato offset (signed, x 8 period units before the octave shift)'),
    (21, 'hBank', 'ROM bank of the stream'), (22, 'hSweep', '$A1: NR10 value (wave channel: NR31 = cpl)'),
    (23, 'hFadeRate', '$AD: frames per fade step (0 = off)'), (24, 'hFadeCnt', 'fade counter'),
    (25, 'hFadeStep', 'fade step (0-16; at 16 the slot ends)'),
    (26, 'hRepCnt', '$A8: passes left of the subroutine'), (27, 'hRepLo', 'return address'), (28, 'hRepHi', ''),
    (29, 'hDetune', '$A3: period offset added with the vibrato'),
]
GLOBALS_GBH = [
    (0xC630, 'wSoundBusy', 'set while SoundPlay runs (SoundUpdate returns at once)'),
    (0xC631, 'wInUpdate', 'set while SoundUpdate runs'),
    (0xC632, 'wSoundReq', 'id of the next sound to start (16 bits, + 1 per sound)'), (0xC633, 'wSoundReqHi', ''),
    (0xC634, 'wFrame', 'frame counter (random pitch)'),
    (0xC635, 'wGameCh1', 'game flag: the game uses channel 1 itself (see GameChannel1)'),
    (0xC636, 'wGameCh1Freq', 'NR23 value for the game use of channel 1'),
    (0xC638, 'wLoops', 'loop records: 8 slots x 4 marks x (counter, address low, high)'),
    (0xC698, 'wSlots', '8 slots of 30 bytes: 0-3 music, 4-7 sound effects (slot n uses channel n & 3)'),
    (0xC788, 'wActive', 'running slots (bit per slot)'),
    (0xC789, 'wSilenceReq', 'slots whose channel is silenced this frame (rest)'),
    (0xC78A, 'wNoteReq', 'slots with a new period this frame'), (0xC78B, 'wVolReq', 'slots with a new volume'),
    (0xC78C, 'wDutyReq', 'slots with a new duty (wave: wave)'), (0xC78D, 'wPanReq', 'slots with a new pan'),
    (0xC78E, 'wEnded', 'slots that have ended'), (0xC78F, 'wVibReq', 'slots with a new vibrato offset'),
    (0xC790, 'wSweepReq', 'slots with a new NR10 (wave: NR31) value'),
    (0xC791, 'wAltTable', 'slots using the alternate period table ($AE)'),
    (0xC792, 'wDetune', 'slots with a detune ($A3)'), (0xC793, 'wRandom', 'slots with random pitch ($A4)'),
    (0xC794, 'wTempo', 'tempo: subtracted from the music durations each frame'),
    (0xC795, 'wCurBit', 'bit of the slot being updated'), (0xC796, 'wCurInfo', 'info byte of the slot being started or mixed'),
    (0xC797, 'wSavedMusic', 'music slots saved by SoundPause'), (0xC798, 'wMasterVol', 'music volume factor (15 = full)'),
    (0xC799, 'wFadeLevel', 'master fade: NR50 level'), (0xC79A, 'wFade', 'master fade: bit 7 on, bits 0-6 frames per step'),
    (0xC79B, 'wFadeCnt', 'master fade counter'), (0xC79C, 'wNR51', 'shadow NR51'),
    (0xC79D, 'wChanSilence', 'channels to silence at the next output (bit per channel)'),
    (0xC79E, 'wChanNote', 'note byte per channel (4)'), (0xC7A2, 'wChanVol', 'volume byte per channel (4)'),
    (0xC7A6, 'wNR10', 'NR10 value'), (0xC7A7, 'wChanDuty', 'duty per channel 0, 1, wave number (3)'),
    (0xC7AA, 'wChanReq', 'register writes requested per channel (4): bit 0 NR51 (channel 0 only), 1 period, 2 volume + trigger, 3 NR10, 5 duty or wave, 6 alternate table, 7 period offset only'),
    (0xC7AE, 'wChanOfs', 'period offset per channel (3; channel 3 writes wNR31)'), (0xC7B1, 'wNR31', 'NR31 value (0 = no length)'),
]


def gbh_symbols():
    sym = {0xFFD8 + o: n for o, n, c in FIELDS_GBH}
    for a, n, c in GLOBALS_GBH:
        sym[a] = n
    return sym


def gbh_ram_include(title):
    out = [f'; {title}: sound driver RAM (generated by gen_tose.py)', '',
           'DEF SLOT_SIZE EQU 30', 'DEF NUM_SLOTS EQU 8']
    for a, n, c in GLOBALS_GBH:
        out.append(f'DEF {n} EQU ${a:04X}' + (f'  ; {c}' if c else ''))
    out += ['', '; HRAM work area: the slot being updated is copied here']
    for o, n, c in FIELDS_GBH:
        out.append(f'DEF {n} EQU ${0xFFD8 + o:04X}' + (f'  ; {c}' if c else ''))
    return '\n'.join(out) + '\n'
