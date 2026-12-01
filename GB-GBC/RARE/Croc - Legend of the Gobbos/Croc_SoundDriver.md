# Croc — Sound Driver (Rare engine, Argonaut game)

This page documents the sound driver and data in *Croc (UE) [C][!].gbc*. *Croc* was not developed by Rare, but its driver is a copy of the *Donkey Kong Land 2* driver ([DKL2_SoundDriver.md](DKL2_SoundDriver.md)) with a reworked, smaller command set. This page describes what differs from *DKL2*. For the version comparison, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 1 MB, MBC5 (type `$19`), no SRAM |
| Driver bank | `$0D`, `$44F0–$77A0`: driver code, tables, 21 SFX, all 12 songs and the level-to-song table. `$4000–$44EF` and `$77A1–$7FFF` are other data |
| Disassembly | `rgbds\Croc_sound.asm` (+ `Croc_ram.inc`, `Croc_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM (both sections) |

## Summary

- **A relocated *DKL2* driver.** The block starts with the byte `$01` (*DKL2*'s bank number byte at `$4000`) and the *DKL2* jump table (`SndInitSong`, `SndUpdate`, `SndInitHardware`), which the game never uses. The core routines (`SfxUpdate`, `MusUpdate`, `WriteRegImage`, the SFX commands) are the same code, with the channel pages at `$DA00–$DDFF` and every field from `CH_STACK` on moved up by 1 (2 from the SFX register image on).
- **New command set `$00–$38`** (57 commands, §3). Gone compared with *DKL2*: panning, sweep, tempo add, the "all channels" and "add" transpositions, volume alternation, the repeated note, both loops, `snd_jsub`/`snd_jret` and all the "command + return" forms.
- **New: legato** (`snd_legato` / `snd_legato_off`). Only the first note after `snd_legato` is triggered; the following ones change the frequency only. `snd_legato` also sets a fixed length of 1 tick, and `snd_legato_off` sets the fixed length back to 0. The songs use this for **arpeggiated chords**: short subroutines of `snd_legato` + 3–4 notes + `snd_ret`, called *n* times (`Sub_4E6A`…`Sub_4E7F` before `TblSong`, and many more).
- **10 waves** instead of 9: a new wave 3 (an irregular shape) was inserted, so *DKL2*'s waves 3–8 are waves 4–9 here. The songs use waves 1, 2, 7 and 8 only.
- **No PCM.**

---

## 1. Interface

The game maps bank `$0D` with `rst $18` (`a` = bank; returns the old bank in `a`, so a second `rst $18` maps it back). The bank-0 wrappers:

| Address | Does | Calls |
|---|---|---|
| `$3E20` | `SndStopMusic`: song 0 | none found |
| `$3E23` | `SndPlayLevelSong`: plays `[wLevelSong]` | 1 |
| `$3E26` | `SndPlaySongA`: plays song `a` (`SndPlaySong` in bank `$0D`) | 7 |
| `$3E2F` | `SndStopAllBank0` → `SndStopAll` | 1 |
| `$3E37` | `SndUpdateSfxBank0` → `SndUpdateSfxRequests`; skipped while `wSfxPaused` | 13 |

`SndUpdate` itself is called once per frame from the interrupt code at `$295E` (bank switched with `[$FF80]`/`$2100` directly).

The bank `$0D` side (`$7698–$7741`):

- **`SndPlaySong` (`$76A5`)**: `SndInitSong(b)`, then NR10 = 0, NR30 = `$80`, NR52 = NR51 = `$FF`, NR50 = `$77`.
- **`SndUpdateSfxRequests` (`$76F1`)**: for each channel with a nonzero request in `wSfxRequest1–4` (`$D79F–$D7A2`, values 1–21), calls `SndStartSfx` with `a` = 2(*n* − 1) + 1, then clears all four requests (`SndClearSfxRequests`, `$7728`, does only the clearing).
- **`SndSetLevelSong` (`$772B`)**: `wLevelSong` = `TblLevelSong[wLevel]` (`$7742`, 95 entries; levels `$5F` and up use entry `$5E`).
- **`SndStopAll` (`$76BD`)** clears bytes `$00–$77` of each channel page. It starts with `xor a` / `ld a,l` / NR52 = `a` / `[$FF27]` = `h`: the `xor a` is overwritten at once, so NR52 gets whatever `l` holds.
- **Pause flags.** `SndUpdate` skips `MusUpdate` while `wMusicPaused` (`$C0CD`) is set and `SfxUpdate` while `wSfxPaused` (`$C0CC`) is set.

These call sites were found by reading the code; the game was not run.

## 2. Songs

`SndInitSong` (`$4667`) reads `TblSongTempo` (`$4E5D`, 13 bytes) and `TblSong` (`$4E84`, 13 × 4 words). It differs from *DKL2*'s:

- It **clears bytes `$00–$64` of every page**, the SFX fields included, sets `wSndSweep` = `$08` and calls `SndInitHardware`, which no longer loads a wave (it returns with `a` = `$10`, the old wave argument).
- **`CH_MUS_ON` and `CH_MUS_LEN` are set to the song number**, not 1. Song 0 is therefore "off" on all channels, and song *n* starts after *n* ticks (on all four channels at once).
- **A `$0000` channel pointer** (song 0, and channel 4 of songs 2, 4, 6, 9 and 10) is not skipped: the channel reads bank 0 from `$0000`, i.e. `$C3 $50` (note `NOISE_3`, length 80) and `$01 $00 $00` (`snd_jump $0000`). Because the init cleared `CH_VOL_SET`, the note has volume 0 (DAC off), so the channel loops silently.

All 12 songs loop (39 `snd_jump_back`, 4 `snd_jump`; there is no `snd_end` in the data). Tempos are `$80–$AC`.

## 3. Commands (`Croc_macros.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | as *DKL2* (not used) |
| `$01` | `snd_jump` | address (big-endian) | |
| `$02` | `snd_jump_back` | r | as *DKL2* |
| `$03`, `$04` | `snd_duty_env`, `snd_duty_env_b` | NRx1, NRx2 | `CH_VOL_SET` = NRx2 & `$F0`. Two copies of the same handler (`$04` only also leaves `l` = `CH_FREQ_HI`); only `$04` is used |
| `$05` | `snd_wave` | offset | 16 × wave |
| `$06` | `snd_call` | n, w | 5 levels, as *DKL2* |
| `$07` | `snd_ret` | | |
| `$08` / `$09` | `snd_legato` / `snd_legato_off` | | see above; `snd_legato_off` (456 uses) mostly works as "length bytes again" |
| `$0A` / `$0B` | `snd_env` / `snd_duty` | NRx2 / NRx1 | |
| `$0C` | `snd_duty_40` | NRx1 | also writes `$40` to `CH_FREQ_LO` (probably meant for `CH_FREQ_HI`); the next note overwrites it. Not used |
| `$0D` | `snd_length` | n | |
| `$0E` / `$0F` | `snd_vibrato` / `_off` | len, speed, step | |
| `$10` | `snd_slide` | speed, count, step, reversed, delay | used once |
| `$11` | `snd_slide_short` | count, delay, step | not used |
| `$12` | `snd_tempo` | t | not used |
| `$13` | `snd_transpose` | s | |
| `$14` | `snd_vibrato_delay` | len, speed, step, delay | |
| `$15` / `$16` / `$17` | `snd_duty12_env` / `25` / `50` | NRx2 | |
| `$18–$27` | `snd_vol_0` … `snd_vol_15` | | `CH_VOL_SET` = `$00`–`$F0`; **none is used**: the volumes come from the envelope commands |
| `$28–$30` | `snd_length_0` … `snd_length_8` | | fixed length 0–8 (`snd_length_0` = length bytes) |
| `$31–$38` | `snd_call_1/2/3/4/5/6/8/16` | w | |

- **Effects.** The slide and the vibrato skip notes with volume 0 (rests). **A new note cancels the slide**: `MusUpdate` clears `CH_SLIDE_SPEED` before it reads the next bytes, so a slide command must come right before its note.
- **Leftovers.** `CH_VOL_ALT` (`$59`) is still swapped at every note, but no command sets it. `CH_TRANSPOSE2` (`$5C`) is still added to every note, but nothing writes it. A note `$BC` or higher calls `MusNote_High` (`$47B0`), which is only a `ret` (an empty hook where *DKL* had its dictionary notes). `TblPeriod` entry `$BD` is `$001F` (0 in *DKL2*).
- **Used in the data:** 29 commands; not used: `$00`, `$03`, `$0B`, `$0C`, `$11`, `$12`, all 16 volumes, and `snd_length_1/2/3/5/6/7`.
- **Style:** 4,050 notes, 1,203 of them without a length byte. The most common commands are `snd_legato_off` (456), `snd_ret` (249), `snd_call_1` and `snd_call_2` (241 each) and `snd_legato` (102). 4 subroutines are called with different fixed lengths, without effect on their decoding.

## 4. Sound effects

21 SFX (`TblSfx`, `$4C7E`), stored at `$4CA8–$4E5C`. The format and commands are *DKL2*'s (4-byte header; `$00`, `$02`, `$04`, `$06`, `$08`). `SndStartSfx` still uses `a & $FE` as the table offset, so the wrapper's `2(n − 1) + 1` selects SFX *n*.

**Sfx16 was cut short:** its `sfx_end` at `$4E06` replaced a rest, and the rest of it (`$4E07–$4E0A`: length 2, note `E_2`, 6, `sfx_end`) is not referenced (`Orphan_4E07`).

## 5. RAM (`Croc_ram.inc`)

Globals: `wSndTempoAcc` `$DE80`, `wSndTempo` `$DE81`, `wSndTick` `$DE82`, `wSndSweep` `$DE83`. Channel pages `$DA00–$DD00`.

| Offset | Field | DKL2 |
|---|---|---|
| `$05–$1D` | call stack (5 × 5 bytes) | same |
| `$1E` | not used | – |
| `$1F`–`$29` | `CH_STACK` … `CH_TRANSPOSE` | `$1E`–`$28` |
| `$2B` / `$2C` | `CH_VOL` / `CH_VOL_SET` | `$2A` / `$2B` |
| `$2D–$39` | slide, vibrato | `$2C–$38` |
| `$3A–$4D` | SFX state, slide, vibrato | `$39–$4C` |
| `$4F–$52` | SFX register image (`$4E` not used) | `$4D–$50` |
| `$53–$58` | register mask, output, trigger | `$51–$56` |
| `$59` | `CH_VOL_ALT` | `$57` |
| `$5A` / `$5B` | `CH_LEGATO` / `CH_LEGATO_FIRST` | – |
| `$5C` | `CH_TRANSPOSE2` | `$5A` |

## 6. Tables and data (bank `$0D`)

| Address | Content |
|---|---|
| `$44F0` | `$01` (*DKL2*'s bank byte) |
| `$44F1` | jump table (not used) |
| `$44FA–$4A83` | driver code |
| `$4A84` | `TblPanMask_Unused` (`$EE $DD $BB $77`) |
| `$4A88` / `$4B28` | `TblWave` (10 × 16) / `TblPeriod` (80 words) |
| `$4BC8–$4C01` | 58 zero bytes |
| `$4C02` / `$4C0C` / `$4C7E` | `TblSfxCmd` (5) / `TblMusCmd` (57) / `TblSfx` (21) |
| `$4CA8–$4E5C` | SFX |
| `$4E5D` | `TblSongTempo` (13) |
| `$4E6A–$4E83` | 5 chord subroutines |
| `$4E84` | `TblSong` (13 × 4 words) |
| `$4EEC–$7697` | songs |
| `$7698–$7741` | interface code (§1) |
| `$7742` | `TblLevelSong` (95 bytes, songs 1–11) |

**Unreferenced music** (`Orphan_…`): `$514C` (a 2-note chord), `$536C` (a lone `snd_ret`), `$5C35` (8 notes `$C0` alternating with rests), `$5E16–$5E25` (4 chord subroutines) and `$638B` (a legato pair of noise notes).
