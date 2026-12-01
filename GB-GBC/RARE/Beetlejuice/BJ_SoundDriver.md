# Beetlejuice — Sound Driver (Rare)

This page documents the sound driver and data in *Beetlejuice (U).gb*. It uses the early (pre-*Battletoads*) version of Rare's driver described in [RCPA_SoundDriver.md](RCPA_SoundDriver.md), in the form shared with *WWF Superstars* ([WWF_SoundDriver.md](WWF_SoundDriver.md)). For the comparison with all versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 (type `$01`) |
| Driver bank | `$02`, shared with game code. The sound part is `$51BC–$76A6`: code `$51BC–$561D`, tables, 7 SFX, 9 songs |
| Disassembly | `rgbds\BJ_sound.asm` (+ `BJ_ram.inc`, `BJ_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **The early driver** (page `$00–$24`, one call level, SFX priority by number, little-endian `snd_jump`), with three changes that *WWF Superstars* shares and *Battletoads* keeps:
  - **No jump table.** Bank 0 calls the routines directly.
  - **`SndInitSong` writes 0 to NR12/22/32/42** before it loads the song.
  - **`SndLoadWave` copies through `SndMemCopy`** (`$576A`, after the waves).
- **Shortcut commands `$17–$24`:** fixed lengths, ready-made volumes, `snd_call_1`/`_2` and a vibrato preset. *WWF Superstars* has ten (`$17–$20`), of which `$17–$1F` are the same; *Battletoads* has shortcuts too, but numbered differently.
- **An unused routine.** `SndSoundOn` (`$51F2`: NR10 = 0, NR30 = `$80`, NR50/51/52 = `$FF`) is called from nowhere, and the sequence appears nowhere else in the ROM.
- **Song 0 does not exist:** its four pointers are `$0000`.

---

## 1. Interface

Bank 0 switches to bank 2 (`call $001E`) and calls the routines directly:

| Wrapper (bank 0) | Calls |
|---|---|
| `$3E41` (once per frame) | `SndUpdate` `$52E1`, then `SndWriteRegs` `$51BC` |
| `$3E52` (song in b) | `SndInitSong` `$5204` |
| `$3E60` / `$3E77` / `$3E89` / `$3E9B` (SFX in a) | `SndStartSfx_Ch1–Ch4` `$524D–$5259` |

`SndLoadWave` (`$56BE`) is only reached through `snd_wave`. These call sites were found by scanning the ROM; the game was not run.

## 2. Commands (`BJ_macros.inc`)

`$00–$16` are the same as in *Super R.C. Pro-Am* ([RCPA_SoundDriver.md](RCPA_SoundDriver.md) §3). The additions take no arguments, except the calls:

| Code | Name | Does |
|---|---|---|
| `$17` / `$1B` / `$21` / `$24` | `snd_length_4` / `_8` / `_2` / `_1` | fixed length |
| `$1A` / `$22` / `$18` / `$20` / `$1F` / `$19` / `$23` | `snd_vol_2` / `_3` / `_4` / `_5` / `_7` / `_8` / `_9` | `CH_VOL_SET` = *n* `<< 4` |
| `$1C` / `$1D` | `snd_call_1` / `_2` | address; `snd_call` with a fixed count |
| `$1E` | `snd_vibrato_trill` | vibrato len 1, speed 1, step −1 |

- **Not used in the data:** `$09` sweep, `$0E` slide, `$11`/`$12` tempo, `$15` transpose all and `$1E` vibrato trill. The other 31 commands are used.
- **Style:** `snd_duty_env_len` (272), `snd_length_4` (153), `snd_length_off` (135) and `snd_call` (133) are the most common. There are 1,228 notes with a fixed length and 1,668 with length bytes. No note is read under two different fixed lengths.
- **`$C0` is used 8 times**, on channel 4 of song 1. Its period is 0, so NR43 = 0.

## 3. Sound effects

The format and the priority rule are those of *Super R.C. Pro-Am*. `TblSfx` (`$5773`) has 7 words and 7 different SFX (`$5781–$581C`). Entry 0 is a real SFX, but an SFX with number 0 would never advance: `SndUpdate` only steps an SFX while `CH_SFX_ON` is not 0.

## 4. RAM (`BJ_ram.inc`)

Globals: `wSndChIdx` `$C934`, `wSndTempoAcc` `$C935`, `wSndTempo` `$C936`, `wSndTick` `$C937`. Channel pages `$C100`–`$C400`, with the field layout of [RCPA_SoundDriver.md](RCPA_SoundDriver.md) §5.

## 5. Tables and data (bank 2)

| Address | Content |
|---|---|
| `$544F` | `TblMusCmd` (37 words, `$00–$24`) |
| `$54FC` | `TblPanMask` |
| `$561E` | `TblPeriod` (the same 80 words) |
| `$56BE` | `SndLoadWave` |
| `$56DA` | `TblWave` (the same 9 waves) |
| `$576A` | `SndMemCopy` |
| `$5773` | `TblSfx` (7 words); SFX data `$5781–$581C` |
| `$581D–$764C` | songs |
| `$764D` / `$7657` | `TblSongTempo` (10) / `TblSong` (10 × 4 words) |

- **Songs 2, 3 and 5–9 loop.** Songs 1 and 4 end.
- **Tempo** ranges from `$6E` to `$AA`.
- **Every byte from `$51BC` to `$76A6` is reached** by the code or by a walk from the tables, except `SndSoundOn`.
