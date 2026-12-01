# Sneaky Snakes — Sound Driver (Rare)

This page documents the sound driver and data in *Sneaky Snakes (UE) [!].gb*. It uses the early (pre-*Battletoads*) version of Rare's driver described in [RCPA_SoundDriver.md](RCPA_SoundDriver.md). The code is the same as in *Super R.C. Pro-Am* apart from four extra commands. For the comparison with all versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 (type `$01`) |
| Driver bank | `$05`, sound only. The sound part is `$4000–$7BFB` (the rest of the bank is `$FF`): jump table, SFX, code, tables, 15 songs |
| Disassembly | `rgbds\SS_sound.asm` (+ `SS_ram.inc`, `SS_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **The *Super R.C. Pro-Am* driver**, instruction for instruction, with its addresses moved: the same jump table, the same page layout, the same one-level call and the same SFX priority check.
- **Four extra commands `$17–$1A`** set ready-made instruments (duty and envelope) without arguments.
- **The SFX come first.** `TblSfx` and the SFX data sit between the jump table and the code.
- **Much more music:** 4,952 notes, 668 of them with a fixed length. The songs lean on `snd_call` (247 times).

---

## 1. Interface

Bank 0 calls the jump table at `$4000`, in the same order as *Super R.C. Pro-Am*: `SndLoadWave` `$4973` (6 call sites), `SndInitSong` `$44CC` (6), `SndUpdate` `$45A1` (4), `SndWriteRegs` `$4496` (4) and `SndStartSfx_Ch1–Ch4` `$450D–$4519` (3, 3, 2 and 1 sites). The game switches the sound on itself in bank 0 (`$157E`). These call sites were found by scanning the ROM; the game was not run.

## 2. Commands (`SS_macros.inc`)

`$00–$16` are the same as in *Super R.C. Pro-Am* ([RCPA_SoundDriver.md](RCPA_SoundDriver.md) §3). The four additions take no arguments and work like `snd_duty_env_len` with fixed values, length enable off:

| Code | Name | NRx1 | NRx2 | `CH_VOL_SET` |
|---|---|---|---|---|
| `$17` | `snd_duty25_env23` | `$40` | `$23` | 2 |
| `$18` | `snd_duty25_env82` | `$40` | `$82` | 8 |
| `$19` | `snd_duty50_env92` | `$80` | `$92` | 9 |
| `$1A` | `snd_duty25_env73` | `$40` | `$73` | 7 |

- **Not used in the data:** `$09` sweep, `$0D` vibrato off, `$0E` slide and `$11` tempo. The other 23 commands are used.
- **Style:** `snd_duty_env_len` (268), `snd_call` (247), `snd_vol` (116) and `snd_ret` (113) are the most common. The new presets are used 38–52 times each. No note is read under two different fixed lengths, and no note outside `$81–$CF` is used.

## 3. Sound effects

The format and the priority rule are those of *Super R.C. Pro-Am*. `TblSfx` (`$4018`) has 27 words; entry 19 (number 38) is `$DA33`, a RAM address, and is not an SFX. The other 26 point at 26 SFX in `$404E–$4495`. Four more SFX in that block are in no table: `$40F2`, `$4120`, `$4142` and `$42C8` (`SfxUnused_…` in the disassembly).

One SFX is shared with *Super R.C. Pro-Am* (`Sfx0A`), and one with *WWF Superstars* (`Sfx05`).

## 4. RAM (`SS_ram.inc`)

Globals: `wSndChIdx` `$D900`, `wSndTempoAcc` `$D901`, `wSndTempo` `$D902`, `wSndTick` `$D903`. Channel pages `$D400`–`$D700`, with the field layout of [RCPA_SoundDriver.md](RCPA_SoundDriver.md) §5.

## 5. Tables and data (bank 5)

| Address | Content |
|---|---|
| `$4000` | `SndJumpTable` (8 × `jp`) |
| `$4018` | `TblSfx` (27 words); SFX data `$404E–$4495` |
| `$4496` | code (`SndWriteRegs` first) |
| `$4711` | `TblMusCmd` (27 words, `$00–$1A`) |
| `$47AA` | `TblPanMask` |
| `$48D3` | `TblPeriod` (the same 80 words) |
| `$4973` | `SndLoadWave` |
| `$4998` | `TblWave` (the same 9 waves) |
| `$4A28` / `$4A37` | `TblSongTempo` (15) / `TblSong` (15 × 4 words) |
| `$4AAF–$7BFB` | songs |

- **Songs 1–4, 8, 9, 12 and 13 loop.** Songs 6, 10, 11 and 14 end.
- **Empty channels:** songs 0, 5 and 7 have all four channels at the `snd_end` at `$4AAF`, and song 14 has channels 3 and 4 there. Channels 3 and 4 of song 11 point at single `snd_end`s at `$7317` and `$7318`.
- **Tempo** ranges from `$58` to `$DA`.
- **Every byte from `$4000` to `$7BFB` is reached** by the code or by a walk from the tables, except the four unlisted SFX.
