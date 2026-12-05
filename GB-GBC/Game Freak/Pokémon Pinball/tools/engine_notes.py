"""Hand-written comments, header blocks and operand overrides for the engine code."""

OVERRIDES = {
    0x400a: 'ld de, wAudioEnd - wAudio',
    0x4020: 'ld e, NUM_MUSIC_CHANS',
    0x4035: 'ld a, MAX_VOLUME',
    0x4044: 'and NUM_CHANNELS - 1',
    0x4060: 'ld e, CHANNEL_STRUCT_LENGTH',
    0x4149: 'and NUM_MUSIC_CHANS - 1',
    0x414b: 'cp CHAN4',
    0x416e: 'ld a, MAX_VOLUME',
    0x41e4: 'cp CHAN5',
    0x420d: 'cp CHAN5',
    0x4215: 'bit SOUND_CHANNEL_ON, [hl]',
    0x423a: 'cp NUM_CHANNELS',
    0x4253: 'and NUM_CHANNELS - 1',
    0x442b: 'bit MUSIC_FADE_IN_F, d',
    0x4445: 'set MUSIC_FADE_IN_F, [hl]',
    0x464c: 'cp sound_ret_cmd',
    0x4673: 'cp sound_ret_cmd',
    0x4677: 'cp FIRST_MUSIC_CMD',
    0x46d4: 'cp CHAN5',
    0x46ec: 'cp CHAN5',
    0x4707: 'cp CHAN5',
    0x4742: 'and NUM_MUSIC_CHANS - 1',
    0x4744: 'cp CHAN4',
    0x4753: 'cp CHAN4',
    0x4789: 'sub FIRST_MUSIC_CMD',
    0x497e: 'and NUM_MUSIC_CHANS - 1',
    0x4980: 'cp CHAN4',
    0x4a99: 'cp CHAN5',
    0x4af5: 'and NUM_MUSIC_CHANS - 1',
    0x4b09: 'and NUM_MUSIC_CHANS - 1',
    0x4b0b: 'cp CHAN1',
}

COMMENTS = {
    0x4004: 'stop the engine while everything is reset',
    0x4014: 'rNR50, rNR51 = 0, rNR52 = $80 (sound on)',
    0x4022: '',
    0x4030: 'wPitchSweep = $08 (no sweep)',
    0x4042: 'channel id (bits 6-7 of the first entry hold the channel count)',
    0x4058: 'disable the channel while its struct is cleared',
    0x406e: 'default note length 1',
    0x4074: 'channel data pointer',
    0x4095: 'MusicOff is called a second time (already done by _InitSound)',
    0x40a6: 'number of channels - 1 in bits 6-7',
    0x40f3: 'cry 0 = no cry',
    0x40f9: '6 bytes per entry (see audio/cry_data.asm)',
    0x4146: 'NOTE: wCurChannel here is the channel last updated by _UpdateSound, not the one just loaded',
    0x4162: 'mute the music while the cry plays (restored by RestoreVolume)',
    0x41ae: 'reload the note cutoff timer (new in Pinball)',
    0x41d5: 'pitch offset, pitch slide, vibrato, duty loop, note cutoff',
    0x41db: 'SFX priority: rest music channels while any SFX channel is active',
    0x4211: 'is the SFX channel that overlaps this music channel active?',
    0x423f: 'no PlayDanger (low health alarm) in Pinball',
    0x4372: 'turn the wave channel off while its RAM is rewritten',
    0x43a6: 'low nybble of the "envelope" selects one of the WaveSamples',
    0x43c4: 'high nybble = output level (bits 5-6 of NR32)',
    0x4435: 'faded out completely: start the queued song and fade it back in',
    0x44ef: 'NOTE: no ret here; LoadNote falls through into HandleTrackEffects',
    0x45ad: 'BUG: PITCH_SLIDE_TARGET + 1 is read instead of PITCH_SLIDE_TARGET,',
    0x45b1: 'so the "final" frequency is (target_hi | slide_amount << 8)',
    0x4580: 'like Gold, the fraction is doubled in place (rather than accumulated)',
    0x461a: 'Pinball-only: cut the note after NOTE_CUTOFF frames (command $e2)',
    0x4639: 'unlike Gold, no check is made whether channel 8 is already sampling noise',
    0x46bf: 'note on (NOTE_NOISE_SAMPLING acts as the "retrigger" flag for every channel)',
    0x46c9: 'sound_ret: either return from sound_call or end the channel',
    0x4704: 'cry finished (channel 5): undo the cry pitch offsets and restore the music volume',
    0x4723: 'SFX/cry notes: length, volume envelope, frequency (1 byte on the noise channel, 2 otherwise)',
    0x4750: 'only music channel 4 uses drum notes; sfx noise uses noise_note',
    0x475e: 'no separate SFX drumkit like in Gold',
    0x47f7: 'unused commands $e7, $e8, $ea, $eb, $ee-$f9 do nothing',
    0x4846: 'loop counter active?',
    0x484e: 'count 0 = infinite loop',
    0x48b5: 'Gold has this command too, but the counter is never processed there',
    0x48e9: 'extent: hi nybble is split in half (down / up), see the documentation',
    0x48ff: 'duration in frames-ish ticks (stored in wCurNoteDuration for LoadNote)',
    0x4933: 'big-endian parameter',
    0x4976: 'note length (all channels)',
    0x497b: 'noise channel: no volume envelope parameter',
    0x49dd: 'parameter is ignored while a fade is active',
    0x4a54: 'divide by two until octave 7 is reached',
    0x4a5b: 'a = length - 1 (or the raw SFX length byte)',
    0x4a95: 'apply the tempo to all 4 music or all 4 sfx channels',
    0x4ae7: 'unreferenced (skipped by the jr above)',
    0x4b06: 'loading channel 1 resets the hardware sweep',
}

H = {}


def hdr(addr, *lines):
    H[addr] = ['; ' + l if l else ';' for l in lines]


hdr(0x4000,
    'Reset all audio RAM and the APU registers, then start the engine.',
    '(Gold: _InitSound. Pinball clears RAM first and the registers after.)')
hdr(0x4042,
    'Load one channel entry of a song/sfx/cry header into its channel struct.',
    'in:  de = header entry (db channel, dw address)',
    'out: bc = channel struct, de = next header entry')
hdr(0x4090,
    'Play song de (index into SongHeaderPointers of this bank).',
    'Called from home/audio.asm with the ROM bank set to wCurrentSongBank.')
hdr(0x40c0,
    'Play sound effect de (index into SFXPointers).',
    'Unlike Gold, the sound engine is not reset and there is no check',
    'for an SFX of higher priority (the caller handles wSFXTimer).')
hdr(0x40f0,
    'Play the cry of Pokemon e (1-151) using the 6-byte CryData entry:',
    'base cry id, pitch offset, length (tempo).')
hdr(0x4180,
    'Called once per frame (V-Blank) or from the timer interrupt during the pinball',
    'stages. Processes all 8 channels and updates rNR50/rNR51.')
hdr(0x424d,
    'Write the current channel state to the hardware registers.',
    'Channels 5-8 share the routines of channels 1-4.')
hdr(0x440d,
    'wMusicFade: bit 7 = fade in, bits 0-6 = frames per volume step.',
    'When a fade-out reaches volume 0, song wMusicFadeID is started and faded in.',
    '(Unused by the game as far as known.)')
hdr(0x445c,
    'Set up the pitch slide for the note that was just read.')
hdr(0x44f0,
    'Per-frame effects: duty cycle loop, pitch offset, pitch slide, vibrato',
    'and note cutoff. Gold splits this into ApplyPitchSlide and HandleTrackVibrato.')
hdr(0x4632,
    'Drum (noise sample) playback for music channel 4.')
hdr(0x4670,
    'Read bytes from the channel until a note, rest or end is found.')
hdr(0x4786,
    'Jump to the handler of command wCurMusicByte ($d0-$ff).')
hdr(0x47f8,
    'sound_ret: return to the address saved by sound_call')
hdr(0x480d, 'sound_call address')
hdr(0x4833, 'sound_jump address (unused in the game data)')
hdr(0x4843, 'sound_loop count, address (count 0 = loop forever)')
hdr(0x4885, 'set_condition n (unused in the game data)')
hdr(0x488e, 'sound_jump_if n, address: jump if the channel condition equals n (unused)')
hdr(0x48b5, 'note_cutoff n: cut every note after n frames (0 = off is not possible;',
    'the flag stays set for the rest of the channel). Unused in the game data.')
hdr(0x48c4, 'vibrato delay, extent, rate')
hdr(0x48ff, 'pitch_slide duration, octave, pitch (unused in the game data)')
hdr(0x4926, 'pitch_offset n (added to the frequency every frame)')
hdr(0x4939, 'duty_cycle_pattern a, b, c, d (rotated every frame)')
hdr(0x4951, 'toggle_sfx: switch between music notes and sfx-style notes')
hdr(0x495f, 'toggle_noise [drumkit]: the drumkit parameter is only read when turning drums on')
hdr(0x4973, 'note_type length, volume, fade (no volume parameter on channel 4/8)')
hdr(0x4987, 'pitch_sweep (raw NR10 value)')
hdr(0x4994, 'duty_cycle 0-3')
hdr(0x49a1, 'volume_envelope (raw NRx2 value; wave channel: see LoadWavePattern)')
hdr(0x49aa, 'tempo (big-endian word)')
hdr(0x49b6, 'octave 1-8 (commands $d0-$d7)')
hdr(0x49c1, 'transpose octaves, pitches')
hdr(0x49ca, 'force_stereo_panning: AND the default NR51 bits of the channel with the parameter')
hdr(0x49da, 'volume (master volume, rNR50)')
hdr(0x49e9, 'tempo_relative: signed tempo change (unused)')
hdr(0x4a05, 'sfx_priority_on: mute music channels while SFX play')
hdr(0x4a0b, 'sfx_priority_off')
hdr(0x4a10, 'Read the next byte of the channel data into a and wCurMusicByte.')
hdr(0x4a2b, 'in: d = octave register value, e = pitch (1-12)',
    'out: de = frequency, adjusted by the channel transposition')
hdr(0x4a5b, 'in: a = length - 1',
    'NOTE_DURATION = (length * NOTE_LENGTH * TEMPO + fraction) >> 8')
hdr(0x4a95, 'in: de = tempo')
hdr(0x4adf, 'Set the default panning of the loaded channel and turn it on.')
hdr(0x4af4, 'in: a = channel')
hdr(0x4b15, 'Enable/disable _UpdateSound.')
