# Battletoads & Double Dragon — Sound Driver (Rare)

This page documents the sound driver and data in *Battletoads Double Dragon - The Ultimate Team (E) [!].gb*. The driver is the *Ragnarok's World* driver ([BT2_SoundDriver.md](BT2_SoundDriver.md)) with 8 more commands and two more features. This page describes what differs from that driver and gives the new commands. For the comparison with the other versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 256 KB, MBC1 (type `$01`) |
| Driver bank | `$0A`, shared with game code. The sound part is `$52DA–$79ED`: code `$52DA–$5A0B`, waves, 13 songs, 32 SFX |
| Disassembly | `rgbds\BTDD_sound.asm` (+ `BTDD_ram.inc`, `BTDD_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **The *Ragnarok's World* driver, instruction for instruction**, with the same page layout, SFX format and commands `$00–$3D`. Only the addresses and the RAM globals moved.
- **8 new commands, `$3E–$45`:**
  - `snd_ret_pan_both`, `snd_env`, `snd_duty`, `snd_vol_14`, `snd_duty75_len16`, `snd_reset`, `snd_repeat_note` and `snd_transpose2`.
  - Six of them have **the same codes in *Donkey Kong Land 2***: `$3E`, `$3F`, `$40`, `$43`, `$44` and `$45`.
- **New fields:** `CH_REP_NOTE` / `CH_REP_COUNT` (`$56`/`$57`) for the repeated note, and `CH_TRANSPOSE2` (`$58`), which is added on top of `CH_TRANSPOSE`.
- **`SndStartSfx` masks the number with `$FE`**, which *Ragnarok's World* does not.
- **A separate `SndInitHardware`** (`$59DD`): sound off and on, NR50 = `$FF`, then it falls into `SndLoadWave` with wave 1.
- **The SFX are almost all shared:** 30 of the 32 SFX are byte for byte the same as *Ragnarok's World* SFX.

---

## 1. Interface

Bank 0 selects bank `$0A` directly (`ld a,$0A / ld [$2000],a`):

| Address | Does | Calls |
|---|---|---|
| `$1C2A` | once per frame | `SndUpdate` `$54F1`, then `SndWriteRegs` `$52DA` |
| `$1C43` | play the level's song: `b` = `[$3C51 + [$CA3B]]` | `$1C74`, then `SndInitSong` `$54A6`; then NR10 = 0, NR30 = `$80`, NR52 = NR50 = NR51 = `$FF` |
| `$1C74` | `SndInitHardware` (`jp $59DD`) | also used by `$1C7C` |
| `$1C85` / `$1C9E` / `$1CB1` / `$1CC4` | start SFX `a` on channel 1 / 2 / 3 / 4 | `SndStartSfx_Ch1–Ch4` `$5319–$5325` |

These call sites were found by reading the code; the game was not run.

## 2. What changed in the music code

- **Repeated note.** `MusUpdate` first checks `CH_REP_COUNT`. If it is nonzero, the count is decremented and `CH_REP_NOTE` is played in place of reading a byte. That byte goes through the transpositions and the volume alternation like any note, and a length byte is still read if there is no fixed length.
- **The note index** is note + `CH_TRANSPOSE2` + `CH_TRANSPOSE`.
- **A rest now swaps the volume-alternation nibbles** too. In *Ragnarok's World* only notes do.
- **`SndInitSong` also clears** `CH_VOL_ALT`, the repeated note and `CH_TRANSPOSE2`.

## 3. New commands (`BTDD_macros.inc`)

Commands `$00–$3D` are those of [BT2_SoundDriver.md §3](BT2_SoundDriver.md).

| Code | Name | Args | Notes | DKL2 |
|---|---|---|---|---|
| `$3E` | `snd_ret_pan_both` | | `snd_pan_both` + `snd_ret` | same |
| `$3F` | `snd_env` | NRx2 | also `CH_VOL_SET` = NRx2 & `$F0` | same |
| `$40` | `snd_duty` | NRx1 | | same |
| `$41` | `snd_vol_14` | | `CH_VOL_SET` = `$E0` | `snd_length_4` |
| `$42` | `snd_duty75_len16` | | NRx1 = `$D0`, NRx2 = volume = `$40`, length enable on | null |
| `$43` | `snd_reset` | | volume alternation off, `snd_length_off` | same |
| `$44` | `snd_repeat_note` | NOTE, n | plays the note *n* times; one length byte per note if no fixed length | same |
| `$45` | `snd_transpose2` | s | `CH_TRANSPOSE2` | same |

- **Used in the data:** `$3E`, `$3F` (151 times), `$42`, `$43`, `$44` (31 places, always with a fixed length, so no length bytes follow) and `$45` (18).
- **Not used:** 14 commands in all.
  - From the new set: `$40` and `$41`.
  - From the old set: `$09` sweep, `$0C` `snd_vibrato`, `$0F` `snd_slide_down`, `$10` `snd_vol`, `$11`/`$12` tempo, `$15` `snd_transpose_all`, `snd_vol_10`, `snd_vol_12`, `snd_length_6`, `snd_vibrato_preset` and `snd_vol_alt_5A`.
- **Style:** 1,627 notes with a fixed length and 956 with length bytes. The most common commands are `snd_call_1` (193), `snd_duty25_env` (164), `snd_env` (151) and `snd_duty75_len32` (136).

## 4. Sound effects

The format is that of *Ragnarok's World*: a 4-byte header, commands `$00–$04`, and note bytes that are byte offsets into `TblPeriod`. `TblSfx` (`$7781`) has 33 words: entry 0 is `SndSeq_Empty` (`$73C9`), and the 32 SFX are at `$77C3–$796F`, all in bank `$0A`. 12 note bytes, in 10 SFX, are odd (`sfx_pitch`). One `$00` after `Sfx44` (`$78D7`) is not referenced. It matches the spare `$00` after `Sfx44` in song slot 1 of *Ragnarok's World*, so the SFX block was probably copied from there with the spare byte.

## 5. RAM (`BTDD_ram.inc`)

Globals: `wSndTempoAcc` `$CB66`, `wSndTempo` `$CB67`, `wSndTick` `$CB68`, `wSndSweep` `$CB69`. The channel pages (`$C200–$C5FF`) are those of *Ragnarok's World*, plus:

| Offset | Field |
|---|---|
| `$56` / `$57` | `CH_REP_NOTE` / `CH_REP_COUNT` |
| `$58` | `CH_TRANSPOSE2` |

## 6. Tables and data (bank `$0A`)

| Address | Content |
|---|---|
| `$5435` / `$5665` | `TblSfxCmd` (5) / `TblMusCmd` (70 words) |
| `$5754` / `$5871` | `TblPanMask` / `TblVibPreset` |
| `$593D` | `TblPeriod` (the same as DKL2) |
| `$5A0C` | `TblWave` (9 × 16, the same as DKL2) |
| `$5A9C–$7780` | songs; `SndSeq_Empty` at `$73C9` |
| `$7781` | `TblSfx` (33); SFX data `$77C3–$796F` |
| `$7970` / `$797E` | `TblSongTempo` (14) / `TblSong` (14 × 4 words) |

- **Songs.** Song 0 is empty, songs 6 and 12 end, and the other 11 loop. Tempos range from `$41` to `$A0`.
- **Unreachable music.** Five runs of song data (272 bytes in all, at `$5E83`, `$5FB1`, `$685F`, `$6C94` and `$7460`) follow a jump, end or return and are not referenced. All five parse cleanly as music, as 7 pieces (`Orphan_…`): mostly calls and notes, like song sections left over after a loop was changed.
- **No data errors.** Every reference reads the same way from every caller, so each fixed-length state is consistent.
