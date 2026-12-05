# Pokémon Pinball — Sound Driver (Game Freak)

Disassembly and documentation of the sound engine and all sound data in *Pokemon Pinball (E) (M5) [C][!].gbc*. The engine is Game Freak's, and it sits between the Red/Yellow engine and the Gold engine:

- The **code is Gold's**. It uses the same 8 channel structs, the same commands `$D0–$FF`, the same notes and drums, the same frequency table, and Gold's cries and cry table.
- It is **organised like Red**. Five complete copies of the engine (banks `$0F–$13`) each play the songs stored in their own bank. There are no bank bytes in headers or pointers.
- Some features **work here but are dead code in Gold**, such as command `$E2` (a note cutoff) and the NRx2-only "envelope override".

For the other three engines, see [GF_PokemonRed_SoundDriver.md](GF_PokemonRed_SoundDriver.md), [GF_PokemonYellow_SoundDriver.md](GF_PokemonYellow_SoundDriver.md) and [GF_PokemonGold_SoundDriver.md](GF_PokemonGold_SoundDriver.md). For a side-by-side comparison, see [GF_SoundEngine_Family.md](GF_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 2 MB, MBC5 + rumble (`$1E`), GBC-compatible, normal speed. SHA-1 `24c693b8…532d` |
| Engine | 5 copies, banks `$0F–$13`, `$4000–$4B1F` (code), `$4B20–$4CA1` (tables) |
| Sound data | after the engine in each of the 5 banks: songs, 78 SFX, 38 base cries + 151 cry entries |
| Home interface | ROM0 `$047E–$051F` |
| Pikachu PCM | bank `$14`, `$4000–$5FA5` (2 clips + player) |
| RAM | `$DD00–$DEAF` (WRAM bank 1) |
| Disassembly | `GF\PinballAudio\` (RGBDS, one object per bank) |
| Rebuild | **byte-identical**: banks `$0F–$13` completely, bank `$14` `$4000–$5FA5`, ROM0 `$047E–$051F` (90,184 bytes) |

Build: `python build.py "..\Pokemon Pinball (E) (M5) [C][!].gbc"` (needs `rgbasm`/`rgblink` 0.9 or later). The script checks every byte the sources define against the ROM without the ROM present. It also checks that banks `$0F–$13` are fully defined, then links the objects over the ROM and compares the result.

## Summary

- **Five engines, one per sound bank.** Every bank `$0F–$13` has:
  - the same engine code at the same addresses;
  - the same tables: frequency table, wave samples, drumkits;
  - **its own songs**: 8, 6, 5, 5 and 3;
  - **the same 78 SFX and the same cries**, copied into every bank.
- **Picking a bank:** the game calls `SetSongBank` once per screen or stage. After that, `PlaySong`, `PlaySoundEffect`, `PlayCry` and `UpdateSound` all switch to that bank.
- **The copies differ only in 18 bytes:**
  - four unreferenced filler fragments (18 bytes in all) between routines;
  - the three bank-specific table pointers in `_PlaySFX` and `_PlayCry`.
- **The data format is Gold's, without banks.**
  - Header: `channel_count` / `channel n, address`.
  - Notes: pitch nybble 1–12 + length nybble.
  - Commands `$D0–$FF`, numbered as in Gold. The commands Gold uses for stereo, sfx drums, restarts and new songs (`$E7`, `$E8`, `$EA`, `$EB`, `$EE`–`$F9`) do nothing here.
- **Same per-frame logic as Gold**, with these differences:
  - `$E2` (`note_cutoff`) works. It cuts every note after *n* frames. In Gold, the same command only sets a flag that nothing reads.
  - Rests write NRx2 = `$08` with a retrigger, as Red does. Gold switches the channel off through NR52 instead.
  - There is no low-health alarm, no stereo option, no SFX drumkit and no `PlayStereoSFX`.
  - `_PlayMusic` resets the whole engine first, which stops SFX and cries.
  - `_PlayCry` scales the noise channel of a cry by the cry length (§4.7).
- **Bugs:**
  - **Pitch slide.** At the end of a slide, the engine reads the target from the wrong offset (§4.5). No game data uses pitch slides.
  - **`LoadNote` has no `ret`.** It falls through into the per-frame effects routine, so on the frame a note starts the effects run twice.
- **Cries:** the 38 base cries and all 151 Pokémon entries are byte-identical to Gold's Gen 1 data, including Gold's unreferenced `Cry_Unused`. Only the absolute addresses differ.
- **Pikachu voice clips** use Yellow's 1-bit PCM method on channel 3 (§6):
  - the playback routine is the same, and so is the "length − 1" data format;
  - samples play at ~23.3 kHz;
  - there are 2 clips, of 1.11 s and 1.60 s.
- **The engine runs from the timer interrupt during the pinball stages** (TMA = −68 at 4096 Hz ≈ 60.2 Hz). Elsewhere it runs from V-Blank.

---

## 1. Interface (ROM0)

| Routine | Address | Does |
|---|---|---|
| `PlaySong` | `$047E` | maps `wCurrentSongBank` (`$D86F`), saves the song id and bank in `wStageSong`/`wStageSongBank` (`$D7BF/C0`), calls `_PlayMusic` (`$4090`) with `de` = song (0 = silence). 70 call sites |
| `PlaySoundEffect` | `$049D` | `e` = SFX id, `d` = lock time. Returns at once if `wSFXPriority` is set (a cry is playing). While `wSFXTimer` (`$D814`) ≠ 0, only calls with `d` ≠ 0 get through. Stores `d` in `wSFXTimer`, then calls `_PlaySFX` (`$40C0`). 170 call sites |
| `PlaySFXIfNoneActive` | `$04C6` | calls `PlaySoundEffect` only if channels 5–7 are all off |
| `PlayCry` | `$04DD` | `e` = Pokémon (1–151, 0 = none) → `_PlayCry` (`$40F0`) |
| `UpdateSound` | `$04F2` | `_UpdateSound` (`$4180`), then decrements `wSFXTimer` every 4th call (counter `$D815`) |
| `SetSongBank` | `$051A` | `di`, `wCurrentSongBank` = a, `ei`. 24 call sites; bank `$0F` is set at boot |

Every wrapper saves `hLoadedROMBank` (`$FFF8`), writes the new bank to `$2000`, and maps the old bank back afterwards.

`UpdateSound` is called in one of two ways:

- **From V-Blank** (`$0366`), while `wAudioEngineEnabled` is set.
- **From the timer interrupt** (`$0415`) during the pinball stages. TMA = −68 at the 4096 Hz input, so the update rate is 60.2 Hz. This keeps the music steady while V-Blank does heavy work.

The game switches between the two methods through `wToggleAudioEngineUpdateMethod`.

---

## 2. Bank layout

All five banks start the same way:

| Address | Contents |
|---|---|
| `$4000–$4B1F` | engine code (`audio/engine.asm`) |
| `$4B20` | `FrequencyTable`, 25 words (0, then C_–B_ twice) |
| `$4B52` | `WaveSamples`, 5 × 16 bytes |
| `$4BA2` | `Drumkits`, 6 pointers: kits 0, 1, 2, 2, 2, 2 |
| `$4BAE–$4C8D` | kit tables (16 entries each) and 26 drum instruments |
| `$4C8E` | `DefaultTracks` `$11, $22, $44, $88` |
| `$4C92` | `ChannelPointers` → `wChannel1`–`wChannel8` |
| `$4CA2` | `SongHeaderPointers` (one word per song) |

Then the bank-specific part:

| Bank | Songs (id: name) | Music | `SFXPointers` | `CryHeaderPointers` | `CryData` | Unused at the end |
|---|---|---|---|---|---|---|
| `$0F` | 0 Nothing, 1 RedField, 2 CatchEmRed, 3 HurryUpRed, 4 Pokedex, 5 GastlyInTheGraveyard, 6 HaunterInTheGraveyard, 7 GengarInTheGraveyard | `$4CB2–$63CD` | `$63CE` | `$6F63` | `$6FAF` | `$7E72–$7FFF` (398 × `$00`) |
| `$10` | 0 Nothing, 1 BlueField, 2 CatchEmBlue, 3 HurryUpBlue, 4 HiScore, 5 GameOver | `$4CAE–$655A` | `$655B` | `$70F0` | `$713C` | `$7FFF` (1 byte) |
| `$11` | 0 Nothing, 1 WhackTheDiglett, 2 WhackTheDugtrio, 3 SeelStage, 4 Title | `$4CAC–$62D2` | `$62D3` | `$6E68` | `$6EB4` | `$7D77–$7FFF` (649 × `$00`) |
| `$12` | 0 Nothing, 1 MewtwoStage, 2 Options, 3 FieldSelect, 4 MeowthStage | `$4CAC–$5C03` | `$5C04` | `$6799` | `$67E5` | `$76A8–$7FFF`: 2,392 bytes of leftover data (not sound) |
| `$13` | 0 Nothing, 1 EndCredits, 2 NameEntry | `$4CA8–$5EF3` | `$5EF4` | `$6A89` | `$6AD5` | `$7998–$7FFF` (1,640 × `$00`) |

- **Song names** are those of the pret *pokepinball* (US) disassembly. Its bank layout matches this ROM.
- **Data order differs from the table** in two banks:
  - bank `$0F` stores Pokedex before HurryUpRed;
  - bank `$10` stores HiScore and GameOver before HurryUpBlue.
- **What every bank repeats.** The SFX block, the cry block and the 76-byte `Cry_Unused` are **byte-identical in all five banks**, apart from the absolute addresses in their pointers. The disassembly therefore has one `sfx.asm`, `cry_data.asm` and `cries.asm`, and every bank includes them.

**Filler bytes.** Each copy of the engine has 18 unreferenced bytes in four places: `$408B` (5), `$40BB` (5), `$40EC` (4) and `$417C` (4). Each place sits right after a `ret`.

- Bank `$0F`'s `$40EC` bytes `C3 57 41 CD` look like the tail of an older build, with a `jp $4157` in them.
- In the other banks the bytes look random.
- The disassembly keeps them as `ENGINE_UNUSED_*` strings, which each bank file defines.

---

## 3. Data format

### 3.1 Headers

The headers are the same as Gold's, without the bank byte. The first byte holds the channel count − 1 in bits 6–7. Every channel has 3 bytes:

```
Music_RedField:
	channel_count 4            ; (4-1) << 6 in the first channel byte
	channel 1, Music_RedField_Ch1   ; db channel-1, dw address
	channel 2, Music_RedField_Ch2
	...
```

**Which channels are used:**

- Songs use channels 1–4.
- SFX use 5–8. Of the 78, 62 use channel 5 only, 6 use channel 8 only, and the rest use 2–4 channels.
- Cries use 5, 6 and 8.

**Pointer tables.** `SongHeaderPointers`, `SFXPointers` and `CryHeaderPointers` are plain `dw` tables. Gold uses `dba` (bank + address).

**Song 0** (`Music_Nothing`) points all four channels at one `sound_ret`.

### 3.2 Bytes `$00–$CF`

| Mode | Byte | Meaning |
|---|---|---|
| music | `$10–$CF` | `note pitch, length`: high nybble = pitch 1–12 (13–15 index past B_ into the next octave of the table), low nybble = length − 1 |
| music | `$00–$0F` | `rest length` |
| music, channel 4 with drums on | `$x y` | `drum_note x, y+1`: instrument x (1–15) of the current kit; x = 0 is a rest |
| sfx / cry, or after `toggle_sfx` | 4 bytes, ch 1–3/5–7 | `square_note len, vol, fade, freq`: len (the whole byte), NRx2, 11-bit frequency (little-endian) |
| sfx / cry, or after `toggle_sfx` | 3 bytes, ch 4/8 | `noise_note len, vol, fade, freq`: len, NR42, NR43 |

**Which mode applies.** "sfx mode" means flags1 bit `SOUND_SFX` (set by `_PlaySFX`, toggled by `$DF`) or `SOUND_CRY` (set by `_PlayCry`).

**Toggling in SFX.** 35 of the SFX streams use `toggle_sfx` to switch to music notes and back. No song uses it.

### 3.3 Commands `$D0–$FF`

| Byte | Macro | Params | Pinball | Gold |
|---|---|---|---|---|
| `$D0–$D7` | `octave n` | – | octave 8 … 1 | same |
| `$D8` | `note_type len, vol, fade` / `drum_speed len` | 2 / 1 on ch 4, 8 | NOTE_LENGTH, then NRx2 except on channels 4/8 | same |
| `$D9` | `transpose oct, pitch` | 1 | | same |
| `$DA` | `tempo n` | 2 (big-endian) | sets the tempo of **all 4 music** (or all 4 sfx) channels and clears their fractions | same |
| `$DB` | `duty_cycle n` | 1 | | same |
| `$DC` | `volume_envelope vol, fade` | 1 | NRx2; on the wave channel, high nybble = level, low nybble = wave | same |
| `$DD` | `pitch_sweep` | 1 | raw NR10, written at the next note of channel 1/5 | same |
| `$DE` | `duty_cycle_pattern a,b,c,d` | 1 | rotated every frame | same |
| `$DF` | `toggle_sfx` | – | | same |
| `$E0` | `pitch_slide dur, oct, pitch` | 2 | **unused**; see the bug in §4.5 | same |
| `$E1` | `vibrato delay, extent, rate` | 2 | | same |
| `$E2` | **`note_cutoff n`** | 1 | cuts every note after *n* frames (§4.6). **Unused** in the data | sets `FIELD2C` and `SOUND_UNKN_0B`, which nothing reads |
| `$E3` | `toggle_noise [kit]` | 1 when switching on, 0 when switching off | drums for channel 4 | same |
| `$E4` | `force_stereo_panning l, r` | 1 | tracks = default & param | same |
| `$E5` | `volume l, r` | 1 | wVolume (NR50); ignored during a fade | same |
| `$E6` | `pitch_offset n` | 2 (big-endian) | added to the frequency every frame | same |
| `$E7`, `$E8` | – | 0 | no-op (`MusicNoOp`) | set unused fields (1 param) |
| `$E9` | `tempo_relative n` | 1 | **unused** | same |
| `$EA`, `$EB` | – | 0 | no-op | `restart_channel`, `new_song` (2 params) |
| `$EC`/`$ED` | `sfx_priority_on/off` | – | wSFXPriority; **unused** in the data | same |
| `$EE`–`$F9` | – | 0 | no-op | `$EE` cond. jump, `$EF` stereo_panning, `$F0` sfx_toggle_noise, `$F9` flag |
| `$FA` | `set_condition n` | 1 | **unused** | same |
| `$FB` | `sound_jump_if n, addr` | 3 | **unused** | same |
| `$FC` | `sound_jump addr` | 2 | **unused** | same |
| `$FD` | `sound_loop n, addr` | 3 | count 0 = forever (every song uses this to loop) | same |
| `$FE` | `sound_call addr` | 2 | 1 level (one return address per channel) | same |
| `$FF` | `sound_ret` | – | return, or end of channel | same |

**The no-op commands take no parameters.** If Gold data with `stereo_panning` (`$EF`) were played here, its parameter byte would be read as a note.

**`HaunterInTheGraveyard`** is three channels of `transpose 0, 2` + `sound_call Music_GastlyInTheGraveyard_ChN`. It plays Gastly's tune two semitones higher. The called channels end in infinite loops, so they never return.

### 3.4 Drums

`toggle_noise kit` selects one of 6 kits; kits 3–5 are copies of kit 2. The data uses kits 0, 1 and 2.

**Kits.** Each kit is a list of 16 pointers. Entry 0 can never be played, because `drum_note 0` is a rest.

**Instruments.** Each instrument is a list of `noise_note` triplets ended by `$FF`:

- **length:** only the low nybble counts, as delay = (low nybble + 1) frames. The data has `$20`/`$30` in the high nybble, as in Gold.
- **NR42**, then **NR43**.

**Drum speed.** `drum_speed` (`note_type` on channel 4) sets the note length. The drum instrument then runs on its own timer, `wNoiseSampleDelay`.

---

## 4. Engine

### 4.1 Update order (`_UpdateSound`, `$4180`)

For channels 1–8 (`wCurChannel` 0–7), if `SOUND_CHANNEL_ON`:

1. If `NOTE_DURATION` ≥ 2, decrement it. Otherwise, at the end of the note:
   - reload the vibrato delay **and the note-cutoff counter**;
   - clear `SOUND_PITCH_SLIDE`;
   - call `ParseMusic`.
2. Copy duty, envelope and frequency to `wCurTrack*`.
3. `HandleTrackEffects`: duty rotation, pitch offset, **pitch slide**, vibrato, **note cutoff**. Gold does these in `ApplyPitchSlide` and `HandleTrackVibrato`.
4. `HandleNoise` (drum samples).
5. If `wSFXPriority` ≠ 0 and this is a music channel, rest it while any SFX channel is on.
6. **Write to the hardware** (`UpdateChannels`) only for SFX channels, or for music channels whose SFX channel (+4) is off. OR the channel's tracks into `wSoundOutput`.
7. Clear the note flags.

**After the loop:**

- `FadeMusic` (there is no `PlayDanger`);
- NR50 = `wVolume`, NR51 = `wSoundOutput`.

### 4.2 Channel struct (`$32` bytes, `wChannel1` = `$DD01`)

This is Gold's struct without the bank byte or two padding bytes, plus two cutoff bytes:

| Offset | Field | Gold offset |
|---|---|---|
| `$00` | `MUSIC_ID` (2) | `$00` |
| `$02`–`$04` | `FLAGS1`, `FLAGS2`, `FLAGS3` | `$03`–`$05` (`$02` = bank) |
| `$05` | `MUSIC_ADDRESS` (2) | `$06` |
| `$07` | `LAST_MUSIC_ADDRESS` (2), the `sound_call` return | `$08` |
| `$0B` | `NOTE_FLAGS` | `$0C` |
| `$0C` | `CONDITION` | `$0D` |
| `$0D`, `$0E` | `DUTY_CYCLE`, `VOLUME_ENVELOPE` | `$0E`, `$0F` |
| `$0F` | `FREQUENCY` (2) | `$10` |
| `$11`–`$13` | `PITCH`, `OCTAVE`, `TRANSPOSITION` | `$12`–`$14` |
| `$14`, `$15` | `NOTE_DURATION`, fraction | `$15`, `$16` |
| `$16` | `LOOP_COUNT` | `$18` |
| `$17` | `TEMPO` (2) | `$19` |
| `$19` | `TRACKS` | `$1B` |
| `$1A` | `DUTY_CYCLE_PATTERN` | `$1C` |
| `$1B`–`$1E` | vibrato: delay count, delay, extent, rate | `$1D`–`$20` |
| `$1F`–`$23` | pitch slide: target (2), amount, fraction, accumulator | `$21`–`$25` |
| `$24`, `$25` | **`NOTE_CUTOFF_COUNT`, `NOTE_CUTOFF`** | (`$2C` = `FIELD2C`) |
| `$26` | `PITCH_OFFSET` (2) | `$27` |
| `$28` | `NOTE_LENGTH` | `$2D` |
| `$29–$31` | unused | `$29–$31` partly used by `$E7`/`$E8`/stereo SFX |

**Flags.** They are the same as Gold's, except FLAGS2 bit 3, which is `SOUND_NOTE_CUTOFF`. NOTE_FLAGS bit 2 (`NOTE_ENVELOPE_OVERRIDE`) is tested by `UpdateChannels` but never set (§4.8).

### 4.3 RAM (`$DD00–$DEAF`)

| Address | Name | |
|---|---|---|
| `$DD00` | `wMusicPlaying` | `MusicOn`/`MusicOff` |
| `$DD01–$DE90` | `wChannel1`–`wChannel8` | |
| `$DE91–$DE94` | `wCurTrackDuty`, `…VolumeEnvelope`, `…Frequency` | |
| `$DE95` | `wCurNoteDuration` | pitch-slide duration. Gold has an unused byte before it |
| `$DE96`, `$DE97` | `wCurMusicByte`, `wCurChannel` | |
| `$DE98`–`$DE9A` | `wVolume`, `wSoundOutput`, `wPitchSweep` | NR50, NR51, NR10 |
| `$DE9B` | `wMusicID` (2) | |
| `$DE9D`, `$DE9F` | `wNoiseSampleAddress` (2), `wNoiseSampleDelay` | |
| `$DEA1` | `wMusicNoiseSampleSet` | Gold also has `wSFXNoiseSampleSet` and `wLowHealthAlarm` |
| `$DEA2`–`$DEA5` | `wMusicFade`, `wMusicFadeCount`, `wMusicFadeID` (2) | |
| `$DEA8`, `$DEAA` | `wCryPitch` (2), `wCryLength` (2) | |
| `$DEAC`, `$DEAD` | `wLastVolume`, `wSFXPriority` | |
| `$DEAE` | `wLoadingChannel` | written by `LoadChannel`. Gold reuses `wCurChannel` here (see §4.7) |
| `$DEA0`, `$DEA6/7`, `$DEAF` | – | not used by the engine |

`_InitSound` clears `$DD01–$DEAF` (`$1AF` bytes).

### 4.4 Timing and pitch

**Note length.** `SetNoteDuration(a = length − 1)` computes:

  `NOTE_DURATION`, fraction = ((length × `NOTE_LENGTH`) & `$FF`) × `TEMPO` + fraction, as 8.8 fixed point (high byte = frames).

Example: RedField, tempo 144, `note_type 8` → a length-4 note lasts 4 × 8 × 144 / 256 = **18 frames**.

**SFX and cry notes** pass their raw length byte. At the default tempo `$0100` and `NOTE_LENGTH` 1, they last *len* + 1 frames.

**Tempo by song:** 96–272. Most songs use 144 (RedField, BlueField, WhackTheDugtrio, EndCredits, NameEntry); Options and GastlyInTheGraveyard use 272.

**Frequency** (`GetFrequency`):

- the table entry for pitch + transposition pitch;
- the octave (+ transposition octave) shifts it right until octave 7;
- the result is masked to 11 bits.

### 4.5 Effects

**Duty rotation:** the 4 × 2-bit pattern is rotated each frame, and the top 2 bits become NRx1.

**Pitch offset:** `PITCH_OFFSET` is added to the frequency every frame.

- Cries put `wCryPitch` here.
- The music uses `pitch_offset 1` 17 times, a slight detune.

**Pitch slide** (same arithmetic as Gold):

- `LoadNote` splits the distance to the target over `wCurNoteDuration` frames.
- `HandleTrackEffects` steps the frequency.
- **Bug** (`$45AD`): when the slide ends, the engine loads `PITCH_SLIDE_TARGET + 1` and `+ 2` instead of `PITCH_SLIDE_TARGET` and `+ 1`. The final frequency is therefore (target high byte) + (slide amount × 256).
- Gold doesn't write a final frequency at all.
- As in Gold, the "decreasing" direction doubles the fraction byte in place.
- No Pinball data uses `pitch_slide`.

**Vibrato:**

- `extent` *n* is stored as ⌈*n*/2⌉ up and ⌊*n*/2⌋ down.
- `rate` is both the counter and its reload value.
- Vibrato changes only the low byte of the frequency (NRx3, no retrigger).

### 4.6 Note cutoff (`$E2`)

`note_cutoff n` stores *n* in `NOTE_CUTOFF` and sets `SOUND_NOTE_CUTOFF`.

At every new note, `NOTE_CUTOFF_COUNT` = *n*. Once per frame the count is decremented; when it is 0, `NOTE_REST` is set. That makes `UpdateChannels` write NRx2 = `$08` and retrigger, which silences the note. So every note sounds for *n* + 1 frames, a staccato.

The flag is never cleared, except by reloading the channel.

Gold has the same command, with the field at `$2C` and the flag `SOUND_UNKN_0B`, but no code reads either.

### 4.7 Starting sounds

**`_PlayMusic`:**

1. calls `_InitSound` (clears all audio RAM and the APU, volume `$77`). This **stops any SFX or cry** and resets `wLastVolume`/`wSFXPriority`.
2. loads the channels from the header;
3. starts each one with its default panning.

Gold's `_PlayMusic` doesn't reset. The home routine handles "song 0 = `_InitSound`" instead.

**`_PlaySFX`:** loads the channels with `SOUND_SFX`.

- It doesn't turn off the previous SFX channels the way Gold does.
- Which effect may play is decided in ROM0 by `wSFXTimer` (§1), not by Gold's "SFX id = priority" rule.

**`_PlayCry`:** reads the 6-byte entry (`mon_cry` base, pitch, length). Then, for each channel, it:

- sets `SOUND_CRY` and `SOUND_PITCH_OFFSET`;
- stores the pitch in `PITCH_OFFSET`;
- stores the length in `TEMPO`, except when the channel is channel 4/8.

It then saves `wVolume` in `wLastVolume`, sets `wVolume` = `$77`, and sets `wSFXPriority`, which rests the music. `RestoreVolume` undoes this when channel 5 of the cry ends.

**Difference from Gold in cries.** The channel-4/8 test reads `wCurChannel`, but in Pinball `LoadChannel` writes `wLoadingChannel`. `wCurChannel` therefore still holds the last value from `_UpdateSound`: normally 8, which masks to 0. As a result, **the noise channel of a cry is stretched by the cry length too**. Gold and Red play cry noise at a fixed tempo.

**A leftover of the same change.** `StartChannel` still contains Gold's `ld a, [wCurChannel]`, but a `jr` now skips over it. This is the change that introduced `wLoadingChannel`.

### 4.8 Writing to the hardware (`UpdateChannels`)

Note flags are checked in this order: rest, retrigger, vibrato, frequency, envelope, duty.

| Flag | Channels 1/2 | Channel 3 | Channel 4 |
|---|---|---|---|
| `NOTE_PITCH_SWEEP` (ch 1/5) | NR10 = `wPitchSweep` first | | |
| `NOTE_REST` | NRx2 = `$08`, NRx4 = hi \| `$80` | NR30 = 0 | NR42 = `$08`, NR44 = `$80` |
| `NOTE_NOISE_SAMPLING` (note on) | NRx1 = duty \| `$3F`, NRx2, NRx3, NRx4 \| `$80` | NR31 = `$3F`, NR30 = 0, load the wave, NR30 = `$80`, NR33, NR34 \| `$80` | NR41 = `$3F`, NR42, NR43, NR44 = `$80` |
| `NOTE_VIBRATO_OVERRIDE` | NRx3 only | NR33 only | – |
| `NOTE_FREQ_OVERRIDE` | NRx3, NRx4 (no trigger) | NR33, NR34 | NR43 |
| `NOTE_ENVELOPE_OVERRIDE` | NRx2 + retrigger | reload the wave + retrigger | NR42 + `$80` |
| `NOTE_DUTY_OVERRIDE` | NRx1 duty bits | – | – |

**Never set.** No code sets `NOTE_ENVELOPE_OVERRIDE`. Gold removed the handling for it.

**The rest is written as in Red.** Gold instead clears the channel through NR52.

**Wave channel** (`volume_envelope`/`note_type`):

- the low nybble picks one of the 5 `WaveSamples`;
- the high nybble × 32 is NR32: 1 = 100%, 2 = 50%, 3 = 25%.

The data uses only **waves 2 and 3**: `$12`, `$22`, `$32`, `$23`, and `$B3`, whose high nybble overflows to 25%. Waves 0 and 1 are Gold's waves 0 and 1. Waves 2–4 are found in neither Gold nor Red; 3 and 4 are identical.

### 4.9 Fades

`wMusicFade` works like this:

- **bit 7** = fade in; **bits 0–6** = frames per volume step.
- **Fading out:** when `wVolume` reaches 0, `_PlayMusic(wMusicFadeID)` starts and the fade turns into a fade-in.
- **Fading in:** it stops at volume 7.

Gold uses only bits 0–5, and its fade-out has the bicycle and "id 0" special cases. Nothing in Pinball sets `wMusicFade` that was found during this work.

---

## 5. Data

| Bank | Songs | Notes / rests / drum notes | `sound_call` / `sound_loop` |
|---|---|---|---|
| all | 27 headers (22 real songs + 5 × Nothing) | 8,221 / 3,254 / 2,338 | 540 / 130 |

**Songs:**

- Every real song loops with `sound_loop 0` except **GameOver**, which plays once.
- HurryUpRed, HurryUpBlue, GastlyInTheGraveyard, HaunterInTheGraveyard and Options have 3 channels; the rest have 4.

**Effects used in music:** `vibrato` 53, `pitch_sweep` 56 (all on channel 1), `force_stereo_panning` 30, `transpose` 106, `pitch_offset` 17.

**Unused in all data:** `pitch_slide`, `note_cutoff`, `tempo_relative`, `sound_jump`, `sound_jump_if`, `set_condition`, `sfx_priority_on/off` and all no-op commands.

**SFX** (`audio/sfx.asm`): 78 effects (`SFX_00`–`SFX_4D`). Names are by id; what they are in the game was not checked.

| Channels | Count |
|---|---|
| ch 5 | 62 |
| ch 8 | 6 |
| ch 5+6+7 | 5 |
| ch 5+6 | 3 |
| ch 5+8 | 1 |
| ch 5–8 | 1 |

**Cries** (`audio/cries.asm`, `audio/cry_data.asm`):

- **Base cries:** 38, named after Gold's `CRY_*` Gen 1 constants (`CRY_NIDORAN_M` … `CRY_WEEPINBELL`). Each has channels 5, 6 and 8.
- **`CryData`:** 151 × `mon_cry base, pitch, length` (words). It is **byte-identical to Gold's `PokemonCries` for #001–#151**. The values are also Red's (3-byte) values, widened to words.
- **`Cry_Unused`:** after the `Cry_Weepinbell` header, as in Gold, sit three unreferenced cry channels (76 bytes), identical to Gold's `Cry_Unused_Ch5/6/8`.

**Unreferenced music:** bank `$12` `$5052` holds 16 bytes inside MewtwoStage (`.unused_sub`). It is a 4-note `note_type 2` figure followed by `sound_ret`, in the style of the song's other sub-blocks, and nothing calls it.

---

## 6. Pikachu PCM (bank `$14`)

**`PlayPikachuSoundClip`** (`$4000`, called with `callba` from the slot, billboard and Thunder Shock code): `a` = clip 0/1.

**Setup:**

1. `di`, then wait for LY = 0 four times (~3–4 frames).
2. NR50 = NR51 = 0, NR52 = `$80`.
3. Save wave RAM to `wSavedWavePattern` (`$D85F`) and fill it with `$FF`.
4. NR30 = `$80`, NR31 = `$FF`, NR32 = `$20`, NR33 = `$FF`, NR34 = `$87` (frequency `$7FF`).
5. NR50 = `$77`, NR51 = `$44` (channel 3 only).

**Playback:** `PlayPikachuPCM` (`$5F56`). Every sample bit sets NR32 to `$20` (100%) or `$00` (mute).

- Each bit takes exactly **180 cycles**, byte boundaries included. That is 4,194,304 / 180 = **23,302 Hz**, 1-bit, MSB first.

**After playback:**

1. NR50 = NR51 = **NR52 = 0** (sound off).
2. Wave RAM is restored.
3. NR50 = `$77`, NR51 = `$FF`, NR52 = `$80`.
4. `ei`.

**Side effects:** switching NR52 off resets every APU register, so the notes that were playing stay silent until each channel's next note.

The player loop (`PlayPikachuPCM`, `LoadNextSoundClipSample`, `PlaySoundClipSample`) is **byte-identical to Yellow's** (ROM0 `$015B–$01AA` in the Yellow ROM), apart from the call addresses. The only other difference is that Yellow switches the clip's bank in and out around the loop, while Pinball's clips are in the player's own bank. The setup differs:

- Yellow waits with `DelayFrame`, ORs `$44` into NR51 and keeps NR52 on.
- Pinball keeps interrupts off and switches the APU off and on.

| Clip | Address | Length word | Bytes played | Duration |
|---|---|---|---|---|
| 0 `PikachuBillboardBonusSoundClip` ("pi-ka-chu") | `$407A` | `$0CAF` | 3,247 (+1 never played) | 1.11 s |
| 1 `PikachuThundershockSoundClip` ("piiii-kaaa") | `$4D2C` | `$1227` | 4,647 (+1 never played) | 1.60 s |

**Clip format.** Each clip is preceded by a length word that is **one less than its data size**. The last byte is never played, as in Yellow's `pcm` macro: `dw .End - .Start - 1`.

**Trailing bytes.** One stray byte follows clip 1, at `$5F55` (`$00`). The `$1F` after clip 0 is its unplayed last byte.

The raw clips are in `audio\pcm\pikachu_1.pcm` and `pikachu_2.pcm`.

---

## 7. Notes for conversion

**Timing:**

- One update per frame: 59.73 Hz from V-Blank, 60.2 Hz from the timer in the stages.
- Durations follow §4.4. The note length is `note_type`'s first parameter, and tempo applies per 4-channel group.
- A converter can reuse a Gold (pokecrystal) converter. Drop the bank byte from headers and from the three pointer tables, and treat `$E7`/`$E8`/`$EA`/`$EB`/`$EE`–`$F9` as parameterless no-ops.

**Pitch:**

- `octave 8` (`$D0`) is the highest octave and `octave 1` (`$D7`) the lowest, as in Gold. `transpose` adds octaves and semitones.
- On the wave channel, a note sounds an octave lower than on the pulse channels.

**Drums:** channel 4 with `toggle_noise`; instrument *n* of kit 0/1/2 (`audio/engine_data.asm`).

**Panning:** `force_stereo_panning TRUE, FALSE` = left only; `FALSE, TRUE` = right only.

---

## 8. Verification

**Byte-exact rebuild** (`build.py`):

- **Strict check.** The objects are linked twice without the ROM, with pad bytes `$00` and `$FF`. A byte is "defined" when both links agree. Every defined byte must equal the ROM, and every byte of banks `$0F–$13` must be defined. Result: 90,184 bytes, 0 differences.
- **Overlay link.** `rgblink -O` over the ROM produces a file identical to the ROM.

**Stream tracing:**

- The generator follows every channel from every song, SFX and cry header, including `sound_call`/`sound_loop` targets, while tracking the sfx and drum modes.
- Each byte is decoded once, with **no conflicting decodes** in any bank.
- Apart from the leftovers listed in §2/§5, every byte between the song table and the end of the cries is covered.
- `Cry_Unused` and the MewtwoStage fragment decode cleanly as streams.

**Cross-checks with Gold:**

- the 151-entry cry table is found verbatim in Gold;
- 113 of the 114 base-cry channel streams (plus `Cry_Unused`) are found verbatim in Gold. The 114th, `Cry_Drowzee_Ch5`, differs only in the absolute address of its `sound_loop`.

**Not verified:**

- nothing was run in an emulator;
- what each SFX is used for;
- the audible effect of the cry-noise tempo difference (§4.7);
- whether the US version's engine differs from this (E) ROM. The pret (US) disassembly has the same code at the same addresses in bank `$0F`, but `wSavedWavePattern` is `$D84B` there.

---

## 9. Files (`GBAudioLab\GF\PinballAudio\`)

| File | Contents |
|---|---|
| `build.py` | assemble, strict check, overlay link and compare |
| `includes.asm`, `macros\const.asm`, `macros\audio.asm` | data macros (pokegold names; `note_cutoff` for `$E2`; `channel` without bank) |
| `constants\audio_constants.asm`, `constants\hardware.asm` | struct offsets, flags, `CRY_*`, registers, game RAM used by the home code |
| `ram\audio_ram.asm` | `$DD00–$DEAF`, every channel field labelled (`wChannel5Flags1` …) |
| `home\audio.asm` | ROM0 `$047E–$051F` |
| `audio\engine.asm` | the engine code (no code macros), included by each bank |
| `audio\engine_data.asm` | frequency table, waves, drumkits, tracks, channel pointers |
| `audio\bank_0f.asm` … `bank_13.asm` | one object per bank: filler strings, `SongHeaderPointers`, includes, end-of-bank data |
| `audio\music\NN_name.asm` | 27 song files (`NN` = bank) |
| `audio\sfx.asm`, `audio\cry_data.asm`, `audio\cries.asm` | shared by all five banks |
| `audio\pikachu_pcm.asm`, `audio\pcm\*.pcm` | bank `$14` |

Labels are non-exported, so the five banks reuse the same names. Only bank `$0F` exports the entry points that the home code calls.
