# Pokémon Red/Blue — Sound Engine (Game Freak)

Documentation of the sound engine in *Pokemon - Red Version (UE) [S][!].gb*. It is based on the pret **pokered** disassembly in `Documents\Disassembly\pokered-master` (`audio\engine_1-3.asm`, `audio\headers\*`, `home\audio.asm`, `home\vblank.asm`, `home\fade_audio.asm`). Labels and constants are pokered's.

This is the oldest of the four Game Freak engines covered here. See [GF_SoundEngine_Family.md](GF_SoundEngine_Family.md) for the comparison, and [GF_PokemonYellow_SoundDriver.md](GF_PokemonYellow_SoundDriver.md) for Yellow's changes.

| | |
|---|---|
| ROM | 1 MB, MBC1 + RAM + battery, DMG (SGB) |
| Engine | 3 copies: `Audio1_*` bank `$02`, `Audio2_*` bank `$08` (battle), `Audio3_*` bank `$1F` |
| Data | each bank holds its own SFX headers, music headers, SFX and music. The 19 noise instruments and the 38 cries are in all three |
| RAM | `Audio RAM`, WRAM0 `$C000–$C0FF` (arrays of 8, one entry per channel) |
| Songs | 45 (`MUSIC_*`) |

## Summary

- **Three engine copies.** Each sound bank has a full engine (`AudioN_UpdateMusic`, `AudioN_PlaySound`) that only reads data from its own bank.
  - `wAudioROMBank` chooses the bank.
  - V-Blank switches to that bank and calls the matching `UpdateMusic`.
  - Copy 2 (battle) adds the low-health alarm hook and treats battle SFX like cries.
- **One ID space per bank.** A sound ID is (header address − `SFX_Headers_N`) / 3, so each 3-byte channel entry takes up one ID. This one ID space covers:
  - noise instruments (`$01–$13`);
  - SFX;
  - cries (3 IDs each);
  - music.

  Lower IDs win when an SFX channel is busy.
- **Notes carry their own pitch class `0–11`** (`C_` = 0), so `$00–$BF` are notes and `$C0–$CF` rests. `note_type` (`$Dx`) and `octave` (`$Ex`) put their value in the low nybble.
- **Hardware is written as notes start.** There is no per-frame register image, unlike Gold, Pinball and their `UpdateChannels`. Per-frame effects (vibrato, pitch slide, duty rotation) write NRx1/NRx3/NRx4 directly.
- **Music drums are SFX.** `drum_note` starts noise instrument *n* (a 1-channel SFX on channel 8) through `PlaySound`.
- **Cries** are 3-channel SFX, played with two modifiers:
  - `wFrequencyModifier` is added to each note's low frequency byte;
  - `wTempoModifier` sets the SFX tempo to `$80` + the modifier.

---

## 1. Interface

| Routine | Where | Does |
|---|---|---|
| `PlaySound` | home | `a` = sound ID, `$FF` (`SFX_STOP_ALL_MUSIC`) = stop. Handles a pending fade-out (`wAudioFadeOutControl`). Otherwise it maps `wAudioROMBank` and calls `Audio1/2/3_PlaySound` |
| `PlayMusic` | home | `a` = music ID, `c` = bank. Sets `wAudioROMBank`/`wAudioSavedROMBank`, then `PlaySound` |
| `PlayDefaultMusic…` | home | map music, bike or surf music, with an optional fade-out |
| `FadeOutAudio` | home, every V-Blank | lowers both NR50 levels by 1 every `wAudioFadeOutCounterReloadValue` frames. At 0 it stops everything, switches to `wAudioSavedROMBank` and plays the queued ID. Otherwise it keeps NR50 = `$77` |
| `AudioN_UpdateMusic` | V-Blank | after `FadeOutAudio`, maps `wAudioROMBank` and calls copy 1, 2 or 3. Copy 2 is preceded by `Music_DoLowHealthAlarm` |

**`PlaySound` with music:**

- clears all channel arrays;
- sets `wMusicTempo` = `$0100`, `wStereoPanning` = `$FF`, NR50 = 0, NR10 = 8, NR51 = 0, restarts NR30, NR50 = `$77`;
- loads 1–4 channels from the header.

**`PlaySound` with an SFX:** for each channel in the header, the effect is played on that channel if:

- the channel is free;
- or the new ID ≤ the playing ID (lower ID = higher priority);
- on channel 8, there are extra rules for noise instruments.

---

## 2. Data format

### 2.1 Headers

```
Music_PalletTown::
	channel_count 3
	channel 1, Music_PalletTown_Ch1   ; db (count-1)<<6 | channel-1, dw address
```

- **Music** uses channels 1–4; **SFX and cries** use 5–8.
- **Header tables.** `SFX_Headers_N` begin with 3 bytes of `$FF` padding (ID 0). The music headers follow the SFX headers in each bank's ID space.

### 2.2 Command table

| Byte | Macro | Params | Notes |
|---|---|---|---|
| `$00–$BF` | `note pitch, len` | – | pitch 0–11 (C_–B_) in the high nybble, length − 1 in the low |
| `$C0–$CF` | `rest len` | – | |
| `$Dx` | `note_type speed, vol, fade` / `drum_speed speed` | 1 / 0 on music ch 4 | speed = low nybble. On ch 3/7 the param is `%00vv wwww`: volume (→ NR32) and wave instrument |
| `$E0–$E7` | `octave n` | – | stores 8 − n |
| `$E8` | `toggle_perfect_pitch` | – | frequency + 1. **Bug:** `inc e` doesn't set carry, so a carry into d never happens |
| `$E9` | – | – | not a command |
| `$EA` | `vibrato delay, depth, rate` | 2 | |
| `$EB` | `pitch_slide len, oct, pitch` | 2 | the note that follows is read at once and becomes the start of the slide |
| `$EC` | `duty_cycle n` | 1 | |
| `$ED` | `tempo n` | 2 (big-endian) | `wMusicTempo` on music channels, `wSfxTempo` on SFX channels; clears the 4 fractions |
| `$EE` | `stereo_panning l, r` | 1 | `wStereoPanning`, applied as notes start |
| `$EF` | `unknownmusic0xef id` | 1 | plays SFX `id` from inside the data; then sets `wDisableChannelOutputWhenSfxEnds` to channel 8's sound ID. Unused |
| `$F0` | `volume l, r` | 1 | written straight to NR50 |
| `$F8` | `execute_music` | – | on SFX channels: read the rest as music (notes instead of `square_note`) |
| `$FC` | `duty_cycle_pattern a,b,c,d` | 1 | |
| `$FD` | `sound_call addr` | 2 | 1 level |
| `$FE` | `sound_loop n, addr` | 3 | n = 0: forever |
| `$FF` | `sound_ret` | – | |

**SFX channels** (and music channel 4) interpret two more ranges instead of notes:

- **`$10`** `pitch_sweep` (+1 byte → NR10). SFX channels only.
- **`$20–$2F`** `square_note len, vol, fade, freq` (3 more bytes) or `noise_note` on channel 8 (2 more bytes). The length is in the low nybble of the command byte.

Neither applies while `execute_music` is active.

**Music channel 4:**

- `drum_note inst, len` = `$B0 | len−1`, then the instrument (1–19), which is played as noise SFX `inst`.
- A byte below `$B0` with a nybble of 1, 3–10 also works as a 1-byte drum (`drum_note_short`). It is unused, and instrument 2 can't be reached that way because `$2x` is taken by `noise_note`.

**Commands are tested one after another** in `AudioN_sound_ret` … `AudioN_note`. There is no jump table, so an unknown byte falls through to the note code.

---

## 3. Engine

### 3.1 RAM

pokered `ram\wram.asm`, section *Audio RAM* at `$C000`. Every per-channel variable is an array of 8 bytes: a structure of arrays.

- **Pointers and IDs:** `wChannelCommandPointers` (8 words), `wChannelReturnAddresses` (8 words), `wChannelSoundIDs`.
- **Flags:** `wChannelFlags1`, which holds perfect pitch, sound call, noise/SFX, vibrato direction, pitch slide on/decreasing and duty rotation; and `wChannelFlags2`, which holds `execute_music`.
- **Per-channel values:** duty, duty pattern, vibrato (delay counter, extent, rate, reload), frequency low byte, pitch slide (length modifier, step + fraction, current frequency + fraction, target), note delay + fraction, loop counter, note speed, octave, volume.
- **Globals:** `wMusicWaveInstrument`/`wSfxWaveInstrument`, `wMusicTempo`/`wSfxTempo`, `wStereoPanning`, `wSavedVolume`, `wMuteAudioAndPauseMusic`, `wDisableChannelOutputWhenSfxEnds`, `wFrequencyModifier`/`wTempoModifier`, `wAudioROMBank`/`wAudioSavedROMBank`, `wNewSoundID`, `wSoundID`.

### 3.2 Per frame (`AudioN_UpdateMusic`)

For channels 1–8 with a sound ID:

- **Music channels** are skipped while `wMuteAudioAndPauseMusic` is set. On the first such frame, NR51 = 0 and channel 3 is restarted.
- **`ApplyMusicAffects`:**
  - If the note delay is 1, the next note is read (`PlayNextNote`).
  - Otherwise the delay is decremented. A music channel then stops here while its SFX channel (+4) is busy.
  - The rest runs in this order: duty rotation; pitch slide or vibrato (not on noise/SFX channels unless `execute_music`). Vibrato moves NRx3 by the up/down extents every *rate* frames, once the delay has run out.

### 3.3 Notes

**Length.** `note_length` × `note_speed` × tempo + fraction → delay (8.8). The tempo comes from:

- music channels: `wMusicTempo`;
- SFX channel 8: fixed `$0100`;
- other SFX channels: `wSfxTempo`, which `SetSfxTempo` replaces with `$80 + wTempoModifier` while a cry plays.

**Starting a note:**

- frequency from `CalculateFrequency` (12-entry table, shifted for the octave);
- NRx2 = channel volume;
- NRx1 = duty | (delay & `$3F`);
- NR51 enable;
- for channel 3, the wave instrument is copied in;
- then NRx3/NRx4 with trigger;
- cries add `wFrequencyModifier`.

**The music channel is not written while its SFX channel is busy.**

**Rests:**

- channels 1, 2, 4: NRx2 = `$08` + trigger;
- channel 3: its NR51 bits are cleared.

**Waves.** Six instruments (`Audio1_WavePointers`). Wave 5 points past the table into whatever data follows, which differs per bank; Lavender Town and Pokémon Tower use it.

### 3.4 End of channel

At `sound_ret` outside a call:

- **Music channels 1–3:** their NR51 bits are cleared.
- **Channels 4–8:** the noise/SFX and `execute_music` flags are cleared. When SFX channel 7 ends, hardware channel 3 is restarted (NR30 off/on).
- **Cries:** when channel 5 of a cry ends, NR50 is restored from `wSavedVolume`. Channels 6/8 of a cry step back one command until channel 5 is done (`GoBackOneCommandIfCry`).

### 3.5 The three copies

- **Copy 1** (bank `$02`) and **copy 3** (`$1F`) are identical apart from their `SFX_Headers_N`/`MAX_SFX_ID_N`.
- **Copy 2** (bank `$08`, battle):
  - the low-health alarm owns channel 5 while `wLowHealthAlarm` bit 7 is set (`Music_DoLowHealthAlarm`, run before `Audio2_UpdateMusic`);
  - `IsBattleSFX` makes battle SFX use the cry tempo/frequency modifiers, so move sounds can be pitched;
  - plus an unused `ResetCryModifiers`.

---

## 4. Notes for conversion

- **Timing:** one update per V-Blank. Note delay = length × speed × tempo / 256 frames, with fractions carried over.
- **Pitch:** octave register 0–7 (`$E0` = octave 8, the highest); pitch 0 = C. The wave channel sounds an octave lower.
- **Drums are SFX:** `drum_note` instrument *n* = sound ID *n* in the same bank (`SFX_Noise_Instrument01–19`).
- **Cries:** base cry + frequency modifier + tempo modifier `$80 + x`. Pokémon Pinball and Gold keep the same base data and per-Pokémon values in a 6-byte table.

---

## 5. Not covered

- per-song statistics;
- verification against the ROM. This page documents pret's disassembly, which itself builds the ROM byte-exactly.
