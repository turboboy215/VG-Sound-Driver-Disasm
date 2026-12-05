# Pokémon Gold/Silver — Sound Engine (Game Freak)

Documentation of the sound engine in *Pokemon - Gold Version (UE) [C][!].gbc*. It is based on the pret **pokegold** disassembly in `Documents\Disassembly\pokegold-master` (`audio\engine.asm`, `audio\*_pointers.asm`, `audio\drumkits.asm`, `home\audio.asm`, `home\vblank.asm`, `macros\scripts\audio.asm`). Labels and constants are pokegold's.

The Pokémon Pinball engine is a close relative of this one. Its page lists every difference: [GF_PokemonPinball_SoundDriver.md](GF_PokemonPinball_SoundDriver.md). For the overview, see [GF_SoundEngine_Family.md](GF_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 2 MB, MBC3 + timer + RAM + battery, GBC-compatible |
| Engine | one copy, bank `$3A` (`SECTION "Audio"`), with the pointer tables for music (`Music`), SFX (`SFX`) and cries (`Cries`) |
| Data | songs in banks `$3A`–`$3D` (+ "Extra Songs" in `$07` and `$33`); SFX and cries in `$3C`; the per-Pokémon cry table `PokemonCries` in `$3C` |
| RAM | `$C000` (`wMusicPlaying`), `wChannel1` = `$C001`, 8 × `$32`-byte channel structs |
| Count | 93 `Music` entries (incl. `MUSIC_NONE`), 188 SFX, 68 base cries |

## Summary

- **One engine, data in any bank.**
  - Pointer tables use `dba` (bank, address).
  - Each channel struct keeps `CHANNEL_MUSIC_BANK`.
  - `GetMusicByte` reads through the ROM0 routine `_LoadMusicByte`, which maps the bank, reads one byte and maps `$3A` back.
- **Channel structs** of `$32` bytes, one per channel, replace Red's arrays.
- **The same command interface for music, SFX and cries.**
  - Notes are pitch 1–12 + length; pitch 0 is a rest.
  - Commands are `$D0–$FF`, dispatched through a jump table (`MusicCommands`).
  - SFX and cries switch the note format to `square_note`/`noise_note` with the `SOUND_SFX`/`SOUND_CRY` flags, and `toggle_sfx` toggles it from the data.
- **A register image per frame.** `_UpdateSound`:
  1. works out duty, envelope and frequency for every channel (pitch slide, vibrato, pitch offset, duty loop, drums);
  2. writes the hardware in `UpdateChannels`, according to the note flags;
  3. finally writes NR50/NR51.
- **Drums are noise "samples"**: lists of `noise_note` triplets, chosen through 6 drumkits. Music channel 4 uses `toggle_noise`; SFX channel 8 uses `sfx_toggle_noise`.
- **Stereo.**
  - `stereo_panning` (`$EF`) only has an effect with the Stereo option set.
  - `PlayStereoSFX` places battle SFX on the attacker's side (`wStereoPanningMask`).
  - Cries follow `wCryTracks` in battle.
- **Features that aren't finished:**
  - `$E2`, `$E7` and `$E8` set fields (`FIELD2C`, `FIELD29`, `FIELD2A`) and flags (`SOUND_UNKN_0B/0E/0D`) that nothing reads.
  - `PlayStereoSFX` sets `FIELD2E/2F/30` and `SOUND_UNKN_0F`, also never read.
  - `$F9` sets an unused flag.
  - `NOTE_UNUSED` (bit 2) is never handled.

  Pokémon Pinball still has a working `$E2` and a working NOTE_FLAGS bit 2 (§5).

---

## 1. Interface (`home\audio.asm`)

| Routine | Does |
|---|---|
| `InitSound` | `_InitSound`: APU registers to 0/`$08`/`$80`, clears `wAudio`…`wAudioEnd`, `wVolume` = `$77`, `MusicOn` |
| `UpdateSound` / V-Blank | `_UpdateSound` once per frame (every V-Blank mode, including `VBlank_SoundOnly`) |
| `PlayMusic` | `de` = song. 0 → `_InitSound`; otherwise `_PlayMusic`. **No reset**: channels are reloaded, SFX keep playing |
| `PlayMusic2` | plays `MUSIC_NONE`, waits a frame, then the song |
| `PlayCry` | reads 6 bytes from `PokemonCries` (`mon_cry` base, pitch, length; table in bank `$3C`) into `wCryPitch`/`wCryLength`, then `_PlayCry(base)` |
| `PlaySFX` | `de` = SFX. If an SFX is playing (`CheckSFX`) and `wCurSFX` < `e`, nothing happens. **A lower ID has higher priority** |
| `PlayStereoSFX` (engine) | like `_PlaySFX`, but channel tracks &= `wStereoPanningMask` when the Stereo option is on |
| `WaitSFX`, `WaitPlaySFX`, `MaxVolume`/`LowVolume`/`MinVolume`, `FadeToMapMusic`, `PlayMapMusic`, `RestartMapMusic`, `SpecialMapMusic`, … | game-side helpers (volume `$77`/`$33`/`$00`, fades through `wMusicFade`) |

---

## 2. Data format

### 2.1 Headers and tables

```
Music:   dba Music_Nothing, dba Music_TitleScreen, ...   ; 3 bytes per song
Music_X: channel_count n / channel id, address            ; db (n-1)<<6 | id-1, dw address
```

**Which channels each kind uses:**

- songs: channels 1–4;
- SFX: 5–8 (`_PlaySFX` first switches off any channel 5–8 that is on and silences its registers);
- cries: 5, 6, 8.

### 2.2 Notes and commands

| Byte | Macro | Params | Notes |
|---|---|---|---|
| `$00–$CF` | `note p, len` / `rest len` / `drum_note i, len` | – | pitch 1–12 (0 = rest); with `SOUND_NOISE` on channel 4/8: drum instrument |
| (sfx mode) | `square_note len, vol, fade, freq` / `noise_note …` | 3 / 2 | length byte, NRx2, frequency |
| `$D0–$D7` | `octave` | – | |
| `$D8` | `note_type len, vol, fade` / `drum_speed` | 2 / 1 | |
| `$D9` | `transpose` | 1 | |
| `$DA` | `tempo` | 2 (big-endian) | all 4 music (or SFX) channels, fractions cleared |
| `$DB` | `duty_cycle` | 1 | |
| `$DC` | `volume_envelope` | 1 | |
| `$DD` | `pitch_sweep` | 1 | |
| `$DE` | `duty_cycle_pattern` | 1 | |
| `$DF` | `toggle_sfx` | – | |
| `$E0` | `pitch_slide` | 2 | |
| `$E1` | `vibrato` | 2 | |
| `$E2` | `unknownmusic0xe2` | 1 | → `FIELD2C`, `SOUND_UNKN_0B` (no effect) |
| `$E3` | `toggle_noise [kit]` | 1 on / 0 off | `wMusicNoiseSampleSet` |
| `$E4` | `force_stereo_panning` | 1 | |
| `$E5` | `volume` | 1 | ignored during a fade |
| `$E6` | `pitch_offset` | 2 (big-endian) | |
| `$E7`, `$E8` | `unknownmusic0xe7/e8` | 1 | → `FIELD29`/`FIELD2A` (no effect) |
| `$E9` | `tempo_relative` | 1 | |
| `$EA` | `restart_channel addr` | 2 | |
| `$EB` | `new_song id` | 2 | `_PlayMusic(id)` |
| `$EC`/`$ED` | `sfx_priority_on/off` | – | |
| `$EE` | `unknownmusic0xee addr` | 2 | jump if `wChannelNJumpCondition` is set (then clears it) |
| `$EF` | `stereo_panning l, r` | 1 | only with the Stereo option |
| `$F0` | `sfx_toggle_noise [kit]` | 1 on / 0 off | `wSFXNoiseSampleSet` |
| `$F1–$F8` | `music0xf1`… | – | no-ops |
| `$F9` | `unknownmusic0xf9` | – | sets `wUnusedMusicF9Flag` |
| `$FA`–`$FF` | `set_condition`, `sound_jump_if`, `sound_jump`, `sound_loop`, `sound_call`, `sound_ret` | 1, 3, 2, 3, 2, – | |

---

## 3. Engine

**`_UpdateSound`, per channel:**

1. Note duration.
2. At note end: reload the vibrato delay, clear `SOUND_PITCH_SLIDE`, `ParseMusic`.
3. `ApplyPitchSlide`.
4. Copy duty, envelope and frequency to `wCurTrack*`.
5. `HandleTrackVibrato`: duty loop, pitch offset, vibrato.
6. `HandleNoise`.
7. SFX priority rest.
8. `UpdateChannels`, unless the matching SFX channel is on.
9. OR in `CHANNEL_TRACKS`.

**After the loop:** `PlayDanger`, `FadeMusic`, NR50/NR51.

**`UpdateChannels`:**

- **Channel 1** returns at once while the low-health alarm is on.
- **Rest:** switches the channel off through NR52 and `ClearChannel`. Red and Pinball write NRx2 = `$08` with a retrigger instead.
- **Note on** (`NOTE_NOISE_SAMPLING`): NRx1 = duty | `$3F`, NRx2, NRx3, NRx4 | `$80`.
- **Frequency, vibrato and duty overrides** write the matching registers without a trigger.

**`PlayDanger`:** while `wLowHealthAlarm` bit 7 is set and no SFX is playing, channel 1 plays `$750`/`$6EE` beeps (NR12 = `$E2`) every 30 frames.

**`FadeMusic`:** `wMusicFade` bits 0–5 = frames per step, bit 7 = fade in. At volume 0:

- on the bicycle: the fade-in song starts at once;
- otherwise: `MusicFadeRestart` + `_PlayMusic(wMusicFadeID)`, with 0 meaning silence.

**Cries (`_PlayCry`):**

- set `SOUND_CRY` and `SOUND_PITCH_OFFSET` (pitch = `wCryPitch`);
- set `CHANNEL_TEMPO` = `wCryLength` on channels 1–3/5–7 only, so **the noise channel is not stretched**;
- in battle with Stereo, AND the tracks with `wCryTracks`;
- save the volume, set it to max, set `wSFXPriority`;
- `RestoreVolume` undoes this when channel 5 ends.

**Timing:** `NOTE_DURATION` = (length × `NOTE_LENGTH`) × `TEMPO` + `FIELD16`, in 8.8 fixed point. This is the same formula as in Red and Pinball.

---

## 4. RAM (`$C000–`)

| | |
|---|---|
| `wMusicPlaying` | `$C000` |
| `wChannel1`–`wChannel8` | `$C001`, `$32` bytes each. The fields are in `constants\audio_constants.asm` (`CHANNEL_MUSIC_ID` … `CHANNEL_FIELD30`) |
| `ds 1` | |
| `wCurTrackDuty`, `wCurTrackVolumeEnvelope`, `wCurTrackFrequency` | |
| `wUnusedBCDNumber` | |
| `wCurNoteDuration`, `wCurMusicByte`, `wCurChannel` | |
| `wVolume`, `wSoundOutput`, `wPitchSweep` | |
| `wMusicID`, `wMusicBank` | |
| `wNoiseSampleAddress`, `wNoiseSampleDelay` | |
| `ds 1` | |
| `wMusicNoiseSampleSet`, `wSFXNoiseSampleSet` | |
| `wLowHealthAlarm` | |
| `wMusicFade`, `wMusicFadeCount`, `wMusicFadeID` | |
| `ds 5` | |
| `wCryPitch`, `wCryLength` | |
| `wLastVolume`, `wUnusedMusicF9Flag`, `wSFXPriority` | |
| `ds 1` | |
| `wChannel1–4JumpCondition` | |
| `wStereoPanningMask`, `wCryTracks`, `wSFXDuration`, `wCurSFX` | |
| `wAudioEnd` | |

---

## 5. Relation to Pokémon Pinball

Pinball's engine is this code with these differences:

- **Banks.** The bank byte is removed from the channel struct, the headers and the pointer tables. Five copies of the engine (one per data bank) replace `_LoadMusicByte`.
- **Commands removed.** The handlers for `$E7`, `$E8`, `$EA`, `$EB` and `$EE`–`$F9` became parameterless no-ops.
- **`$E2` works** as a note cutoff, and NOTE_FLAGS bit 2 rewrites the envelope.
- **Rests** are written Red-style (NRx2 = `$08` + trigger).
- **No** low-health alarm, stereo option, SFX drumkit, `PlayStereoSFX` or jump conditions.
- **Loading:** `_PlayMusic` resets the engine first, and `LoadChannel` uses its own `wLoadingChannel`. The side effects:
  - the cry noise is stretched (Pinball §4.7);
  - the dead `ld a, [wCurChannel]` in `StartChannel`.
- **Cries.** The 38 Gen 1 base cries, `Cry_Unused` and all 151 `PokemonCries` entries are **byte-identical** to Gold's.

**Which is older?** Several features are complete in Pinball and vestigial in Gold: `$E2`, the envelope override, the struct fields at `$24/$25`. Pinball (released 1999) therefore looks like a branch of the engine that was taken **before** those features were stripped from the Gold/Silver code base. It is not simply a cut-down Gold.
