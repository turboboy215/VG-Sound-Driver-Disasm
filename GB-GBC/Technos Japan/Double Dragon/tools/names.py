"""Routine names (Double Dragon addresses) and RAM layouts for the four games."""

DD1_NAMES = {
    0x4000: 'SoundJumpTable',
    0x4006: 'SoundPlay', 0x4030: 'SoundPlay.fade', 0x403A: 'SoundPlay.cancelRepeat',
    0x4045: 'SoundInit', 0x4077: 'InitWave', 0x4087: 'SoundPlay.pause',
    0x4098: 'SoundPlay.resume', 0x40A6: 'SoundPlay.playId',
    0x40BD: 'SilenceAll', 0x40C9: 'SilenceChannel', 0x4101: 'EnableOutput',
    0x4110: 'SoundPlayDone', 0x411D: 'ResetFade', 0x412C: 'StartSound',
    0x416F: 'StartSound.music', 0x4186: 'StartTracks',
    0x41F6: 'SoundUpdate', 0x428B: 'UpdateFade', 0x42A6: 'SfxTick', 0x42B0: 'MusicTick',
    0x42D8: 'ReadEvents', 0x42FB: 'ReadEvent', 0x4324: 'DoEvent',
    0x4346: 'DoEvent.musicLength', 0x4369: 'DoEvent.sfxLength', 0x4373: 'SetPitch',
    0x4387: 'DoEvent.musicNote', 0x442A: 'DoEvent.command', 0x443D: 'CommandTable',
    0x4479: 'Cmd_SetPitch', 0x447E: 'Cmd_AddPitch', 0x448A: 'Cmd_SetFine', 0x448F: 'Cmd_AddFine',
    0x44B6: 'StoreFine',
    0x44CA: 'Cmd_SetVolume', 0x44D4: 'Cmd_AddVolume', 0x44EA: 'Cmd_UnusedC6',
    0x44F5: 'Cmd_GateRatio', 0x4507: 'Cmd_GateMax', 0x4512: 'Cmd_Rest', 0x4525: 'Cmd_KeyOn',
    0x4531: 'Cmd_KeyOff', 0x453D: 'Cmd_LegatoOn', 0x454A: 'Cmd_LegatoOff', 0x4557: 'Cmd_Tempo',
    0x455E: 'Cmd_Instrument', 0x457C: 'Cmd_PlaySound', 0x4583: 'Cmd_Transpose',
    0x458E: 'Cmd_Nop', 0x4590: 'Cmd_Sweep', 0x4596: 'Cmd_Loop', 0x45AC: 'Cmd_Loop2',
    0x45C2: 'Cmd_Jump', 0x45CB: 'Cmd_Call', 0x45E5: 'Cmd_Return', 0x45F5: 'Cmd_End',
    0x4647: 'Cmd_RepeatNext', 0x465C: 'Cmd_Vibrato', 0x4683: 'Cmd_VibratoOn',
    0x468F: 'Cmd_VibratoOff',
    0x469B: 'ApplyTrack', 0x46DF: 'UpdateEnvelope', 0x476E: 'ApplyKeyOff', 0x47CF: 'ApplyKeyOn',
    0x47F8: 'SfxWaveKeyOn', 0x4806: 'SfxKeyOn', 0x4828: 'StartEnvelope', 0x4839: 'PlayDrum',
    0x4860: 'ApplyDuty', 0x4882: 'ApplyVolume', 0x489B: 'ApplyPitch', 0x4942: 'WriteReg',
    0x4959: 'UpdateVibrato', 0x49C9: 'NegateVibStep', 0x49D3: 'ResetVibrato',
    0x49FF: 'SetVibOffset', 0x4A0C: 'GetPeriod', 0x4A3A: 'Multiply8',
}

# names only in some games (by game address)
EXTRA_NAMES = {
    'UB': {0x45FE: 'Cmd_LoadWave', 0x4620: 'Cmd_Pan', 0x4644: 'PanTableEntry',
           0x464F: 'PanTable', 0x48DC: 'SfxPanCenter', 0x48F9: 'WriteMusicPan',
           0x4089: 'SpareWave1', 0x4099: 'SpareWave2'},
    'DD2': {0x496F: 'SetRegBase'},
    'DIG': {},
    'DD1': {},
}

# RAM: (name, DD1-layout offset, size). Arrays are indexed by track 0-7.
GLOBALS = [('wTemp', 0, 1), ('wFrameCounter', 1, 1), ('wStatus', 2, 1), ('wRequest', 3, 1),
           ('wMusicId', 4, 1), ('wRepeatTimer', 5, 1), ('wRepeatId', 6, 1), ('wTempo', 7, 1),
           ('wTempoAcc', 8, 1), ('wFadeSpeed', 9, 1), ('wFadeTimer', 0xA, 1), ('wNR50', 0xB, 1)]
ARRAYS = [('wUpdate', 0x10, 8), ('wFlags', 0x18, 8), ('wPtrLo', 0x20, 8), ('wPtrHi', 0x28, 8),
          ('wInstLo', 0x30, 8), ('wInstHi', 0x38, 8), ('wTimer', 0x40, 8), ('wPitch', 0x48, 8),
          ('wFine', 0x50, 8), ('wVolume', 0x58, 8), ('wLoop', 0x60, 8), ('wLoop2', 0x68, 8),
          ('wRetLo', 0x70, 8), ('wRetHi', 0x78, 8), ('wRepeat', 0x80, 8), ('wNRx4', 0x88, 8),
          ('wLength', 0x90, 4), ('wGateLen', 0x94, 4), ('wGateTimer', 0x98, 4),
          ('wGateMax', 0x9C, 4), ('wGateRatio', 0xA0, 4), ('wUnusedC6', 0xA4, 4),
          ('wTranspose', 0xA8, 4)]
ENVVIB = [('wEnvIndex', 0xAC, 3), ('wEnvTimer', 0xAF, 3), ('wVibOffset', 0xB2, 3),
          ('wVibStep', 0xB5, 3), ('wVibDelay', 0xB8, 3), ('wVibTimer', 0xBB, 3),
          ('wVibDepth', 0xBE, 3)]


def ram_layout(name, base, fs):
    """Return list of (name, address, size)."""
    out = [(n, base + o, s) for n, o, s in GLOBALS]
    if name == 'DIG':
        out.append(('wSfxPriority', base + 0x10, 4))
    elif name == 'DD2':
        out += [('wCurFlags', base + 0x0C, 1), ('wCurRegBase', base + 0x0D, 1),
                ('wSfxPriority', base + 0x0E, 4)]
    else:
        out.append(('wSfxPriority', base + 0x0C, 4))
    out += [(n, base + o + fs, s) for n, o, s in ARRAYS]
    ev = 3 if name == 'UB' else 0
    out += [(n, base + o + fs + ev, s) for n, o, s in ENVVIB]
    if name == 'UB':
        out += [('wPanMask', base + 0xAC, 1), ('wPanBits', base + 0xAD, 1), ('wNR51', base + 0xAE, 1)]
    return sorted(out, key=lambda x: x[1])
