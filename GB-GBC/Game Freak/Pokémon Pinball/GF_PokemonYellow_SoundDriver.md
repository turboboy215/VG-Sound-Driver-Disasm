# Pokémon Yellow — Sound Engine (Game Freak)

Documentation of the sound engine of *Pokémon Yellow*. It is based on the pret **pokeyellow** disassembly in `Documents\Disassembly\pokeyellow-master`. The ROM *Pokemon - Yellow Version (UE) [C][!].gbc* (SHA-1 `cc7d0326…4a38e1`) is the one pokeyellow builds (`roms.sha1`), and the PCM details in §2 were checked against it.

The data format and the note/command handling are **Red's** ([GF_PokemonRed_SoundDriver.md](GF_PokemonRed_SoundDriver.md)). This page covers what Yellow changed: the engine layout, the stereo options, battle SFX and the Pikachu PCM voice. For the comparison with Pinball and Gold, see [GF_SoundEngine_Family.md](GF_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 1 MB, MBC5 + RAM + battery (`$1B`), GBC-compatible (`$80`), SGB |
| Engine | **one** update engine, `Audio1_UpdateMusic` (bank `$02`). Four `AudioN_PlaySound` front ends in banks `$02`, `$08`, `$1F` and `$20` |
| Data | 4 sound banks: `$02`, `$08`, `$1F`, `$20` (the new bank `$20` holds Surfing Pikachu, the GB Printer song, …) |
| PCM | `PlayPikachuSoundClip` bank `$3C`; 42 Pikachu clips in banks `$21–$25` and `$31–$38` |
| Songs | 49 (Red's 45 + `MUSIC_MEET_JESSIE_JAMES`, `MUSIC_SURFING_PIKACHU`, `MUSIC_YELLOW_UNUSED_SONG`, `MUSIC_GB_PRINTER`) |

## Summary

- **One copy of the music code, four ways in.**
  - `engine_1.asm` has the whole engine.
  - `engine_2/3/4.asm` hold only `PlaySound` and the variable init for their bank's `SFX_Headers_N`.
  - The home routine `DetermineAudioFunction` calls the right `PlaySound` for `wAudioROMBank`.
- **Data is read through a bank switch.** `GetNextMusicByte` is in ROM0. Every byte is read by mapping `wAudioROMBank`, reading, and mapping back. This is the step between Red's "engine per bank" and Gold's `_LoadMusicByte`.
- **V-Blank always calls the same two routines.** First `Music_DoLowHealthAlarm` (bank `$08`), then `Audio1_UpdateMusic`, whatever bank is playing.
- **Data format unchanged from Red:** the same notes, commands `$C0–$FF`, `$10`/`$2x` SFX commands, 3-byte header entries and sound IDs per bank.
- **Stereo options.** `Audio1_ApplyMonoStereo` picks one of four 8-byte enable-mask tables from `wOptions & SOUND_MASK`: mono, and earphone modes 1–3, which put channels 1/2 and 3/4 on different sides.
- **Battle SFX in the shared engine.** `IsBattleSFX` now lives in the one update engine, so it checks that `wAudioROMBank` is the Audio Engine 2 bank. Battle SFX then use the cry tempo/frequency modifiers, as copy 2 does in Red.
- **Low-health alarm:**
  - While it is on, channel 5 only re-enables its output (`Audio1_PlayNextNote`).
  - The frequency modifier is ignored for music channels.
  - The code of Red's unused `ResetCryModifiers` is still there, as the unreferenced local `.asm_9643`.
- **Pikachu's voice** is 1-bit PCM on channel 3 (§2). Pokémon Pinball uses the same player loop.

---

## 1. Engine changes from Red

| | Red | Yellow |
|---|---|---|
| Update code | 3 copies (`$02`, `$08`, `$1F`) | 1 (`$02`) |
| `PlaySound` | 3 copies | 4 (`$02`, `$08`, `$1F`, `$20`), dispatched by `DetermineAudioFunction` |
| Data access | direct (the engine runs in the data bank) | `GetNextMusicByte` in ROM0, with a bank switch per byte |
| V-Blank | `FadeOutAudio`; `Audio2` banks also run the alarm | `FadeOutAudio`, alarm, `Audio1_UpdateMusic`, every frame |
| NR51 enable masks | one table | 4 tables (mono, earphone 1–3) |
| Battle SFX modifiers | copy 2 only | shared engine; `IsBattleSFX` checks for bank `$08` |
| Music init | inline in `PlaySound` | `Audio2_InitMusicVariables` / `InitSFXVariables` / `StopAllAudio`, reached through `homecall` |
| Register names (pret) | `rNR51` … | `rAUDTERM` … (disassembly naming only) |

**Waves.** There is only one wave table: `Audio1_WavePointers`, at the start of "Music 1" in bank `$02`. The waves are copied from the engine's own bank (no bank switch), so songs in every bank use it. It has the same 6 instruments as Red, and wave 5 still reads whatever follows it.

---

## 2. Pikachu PCM

**`PlayPikachuSoundClip` (bank `$3C`):** `e` = clip id.

1. Reads a 3-byte entry (bank, address) from `PikachuCriesPointerTable`.
2. Waits 3 frames (`DelayFrame`).
3. `di`.
4. NR52 = `$80`, NR50 = `$77`, NR30 = 0.
5. Saves wave RAM to `wSavedAudioWavePattern` and fills it with `$FF`.
6. Sets up channel 3:
   - NR30 = `$80` (0 in the Virtual Console build);
   - NR51 |= `$44`;
   - NR31 = `$FF`, NR32 = `$20`, NR33 = `$FF`, NR34 = `$87` (frequency `$7FF`).
7. Calls `PlayPikachuPCM` (ROM0).

**Afterwards:**

1. Wave RAM is restored and NR30 = `$80`.
2. NR51 &= `$BB`.
3. The sound IDs of channels 5–8 are cleared.
4. `ei`.

**`PlayPikachuPCM`** (ROM0) maps the clip's bank, reads the length word, then plays every byte as 8 samples, MSB first. Each sample bit sets NR32 to `$20` (bit = 1) or `$00`. Both the sample-to-sample and the byte-to-byte paths take **180 cycles**, which is 4,194,304 / 180 ≈ **23.3 kHz**.

**Clip data:**

- `pcm` macro: `dw .End - .Start - 1`, then the samples.
- The length is one less than the data, so **the last byte is never played**.
- 42 clips (`PikachuCry1`–`PikachuCry42`), several per bank.

**Checked in the ROM:**

- `PlayPikachuSoundClip` is at `$3C:4000`, and its table `PikachuCriesPointerTable` at `$3C:408E` has 42 entries (bank, address).
- The clips sit in banks `$21–$25` and `$31–$38`. Together they play 180,954 bytes, about 62 s at 23.3 kHz.
- The clips are packed back to back, with the next clip starting at address + 2 + length + 1. For example, the first clip at `$21:4000` has length 2,327, and the second starts at `$21:491A`. This confirms the unplayed trailing byte.
- `PlayPikachuPCM` is at ROM0 `$0150`, and `LoadNextSoundClipSample`/`PlaySoundClipSample` are at `$0199`/`$01A5`.

Pokémon Pinball has the **same three routines** (`PlayPikachuPCM`, `LoadNextSoundClipSample`, `PlaySoundClipSample`). Comparing the two ROMs, the per-byte loop and both helpers are byte-identical apart from the call addresses. Yellow's version adds a bank switch around the loop (`push af`/`ld a, b`/`call BankswitchCommon` before, `pop af`/`call BankswitchCommon` after). Pinball also has the same data convention, and 2 clips of its own. Its setup is stricter: interrupts are off throughout, and the APU is switched off and on around the clip. See [GF_PokemonPinball_SoundDriver.md](GF_PokemonPinball_SoundDriver.md) §6.

---

## 3. Not covered

Per-song statistics. The data of the 45 songs shared with Red is not compared byte for byte here.
