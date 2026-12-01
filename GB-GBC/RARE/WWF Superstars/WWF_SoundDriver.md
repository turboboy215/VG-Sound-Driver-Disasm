# WWF Superstars — Sound Driver (Rare)

This page documents the sound driver and data in *WWF Superstars (UE) [!].gb*. It uses the early (pre-*Battletoads*) version of Rare's driver described in [RCPA_SoundDriver.md](RCPA_SoundDriver.md). Its code is the same as *Beetlejuice*'s ([BJ_SoundDriver.md](BJ_SoundDriver.md)) except for the shortcut commands. For the comparison with all versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 (type `$01`) |
| Driver bank | `$02`, shared with game code. The sound part is `$6395–$7D60`: code `$6395–$67DA`, tables, 8 SFX, 11 songs |
| Disassembly | `rgbds\WWF_sound.asm` (+ `WWF_ram.inc`, `WWF_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **The *Beetlejuice* form of the early driver:** no jump table, NRx2 cleared at song start, `SndLoadWave` through `SndMemCopy`, and the same unused `SndSoundOn` (`$63CB`). Here the game does the same sound-on sequence in bank 0 (`$3B5B`).
- **Shortcut commands `$17–$20`.** `$17–$1F` are *Beetlejuice*'s; `$20` is `snd_vol_3` (*Beetlejuice*'s `$20` is `snd_vol_5`, and its `snd_vol_3` is `$22`).
- **Mostly fixed lengths:** 1,292 of 2,011 notes.
- **Half the SFX are in *Battletoads*:** 4 of the 8 are byte for byte the same.

---

## 1. Interface

Bank 0 switches to bank 2 (`call $0031`) and calls the routines directly:

| Call site (bank 0) | Calls |
|---|---|
| `$3B44`, `$3B47` (once per frame) | `SndUpdate` `$64BA`, then `SndWriteRegs` `$6395` |
| `$3B56` (song in b) | `SndInitSong` `$63DD` |
| `$3B6F` | `SndLoadWave` `$687B` with wave 1, after the sound-on sequence at `$3B5B` |
| `$3B89` / `$3BA0` / `$3BB1` / `$3BD2` (SFX in a) | `SndStartSfx_Ch1–Ch4` `$6426–$6432` |

These call sites were found by scanning the ROM; the game was not run.

## 2. Commands (`WWF_macros.inc`)

`$00–$16` are the same as in *Super R.C. Pro-Am* ([RCPA_SoundDriver.md](RCPA_SoundDriver.md) §3). The additions take no arguments, except the calls:

| Code | Name | Does |
|---|---|---|
| `$17` / `$1B` | `snd_length_4` / `_8` | fixed length |
| `$1A` / `$20` / `$18` / `$1F` / `$19` | `snd_vol_2` / `_3` / `_4` / `_7` / `_8` | `CH_VOL_SET` = *n* `<< 4` |
| `$1C` / `$1D` | `snd_call_1` / `_2` | address; `snd_call` with a fixed count |
| `$1E` | `snd_vibrato_trill` | vibrato len 1, speed 1, step −1 |

- **Not used in the data:** `$09` sweep, `$0D` vibrato off, `$0E`/`$0F` slides, `$11` tempo and `$15` transpose all. The other 27 commands are used.
- **Style:** `snd_duty_env_len` (165), `snd_length_off` (134), `snd_length_4` (133) and `snd_call_1` (77) are the most common. No note is read under two different fixed lengths.
- **Out-of-range notes.** `$C0` (period 0, NR43 = 0) is used 4 times on channel 4. **`$FF`** is the first note of song 1's channel 4 (length 54): index `$7F` reads past `TblPeriod` into `TblWave` (wave 4: `$FF`, `$FF`), so NR43 = `$FF`.

## 3. Sound effects

The format and the priority rule are those of *Super R.C. Pro-Am*. `TblSfx` (`$6930`) has 9 words. Entry 0 points at `$77A5`, the `snd_end` that song 0 uses, so it is not an SFX. The other 8 point at 8 SFX in `$6942–$6A39`.

`Sfx02`, `Sfx03`, `Sfx06` and `Sfx08` are also in *Battletoads* (`Sfx02` is in *Super R.C. Pro-Am* too), and `Sfx04` is in *Sneaky Snakes*.

## 4. RAM (`WWF_ram.inc`)

Globals: `wSndChIdx` `$D512`, `wSndTempoAcc` `$D513`, `wSndTempo` `$D514`, `wSndTick` `$D515`. Channel pages `$C400`–`$C700`, with the field layout of [RCPA_SoundDriver.md](RCPA_SoundDriver.md) §5.

## 5. Tables and data (bank 2)

| Address | Content |
|---|---|
| `$6628` | `TblMusCmd` (33 words, `$00–$20`) |
| `$66CD` | `TblPanMask` |
| `$67DB` | `TblPeriod` (the same 80 words) |
| `$687B` | `SndLoadWave` |
| `$6897` | `TblWave` (the same 9 waves) |
| `$6927` | `SndMemCopy` |
| `$6930` | `TblSfx` (9 words); SFX data `$6942–$6A39` |
| `$6A3A` / `$6A45` | `TblSongTempo` (11) / `TblSong` (11 × 4 words) |
| `$6A9D–$7D60` | songs (song 0's four channels share the `snd_end` at `$77A5`) |

- **Songs 3, 5–8 and 10 loop.** Songs 1, 2 and 4 end; in song 9, channels 1–3 loop and channel 4 ends.
- **Tempo** ranges from `$50` to `$AA` (song 0: 0).
- **Every byte from `$6395` to `$7D60` is reached** by the code or by a walk from the tables, except `SndSoundOn`.
