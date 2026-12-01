# Battletoads — Sound Driver (Rare)

This page documents the sound driver and data in *Battletoads (U) [!].gb*. It is the oldest version of Rare's driver documented so far, and the simplest. For the comparison with the other versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 (type `$01`) |
| Driver bank | `$02`, shared with game code. The sound part is `$4C8F–$7902`: code `$4C8F–$520A`, waves, 19 SFX, 15 songs |
| Disassembly | `rgbds\BT_sound.asm` (+ `BT_ram.inc`, `BT_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **Same basic design as the later versions:** one 256-byte page per channel (`$C200–$C5FF`), a fractional tempo, music and SFX in the same page with SFX priority, output through a register image and a 4-bit write mask, the same `TblPeriod` (`$514D`) and the same 9 waves (`$520B`).
- **Commands `$00–$31`** come from a 50-word table at `$4F13`. **`$37–$45` are the volumes 1–15**, computed rather than looked up: `CH_VOL_SET` = (command − `$36`) `<< 4`. `$32–$36` would index past the table into code.
- **`snd_jump` is little-endian** here. All the later versions read it big-endian.
- **No volume alternation, repeated note or second transposition.** These first appear in Ragnarok's World and BT&DD.
- **SFX are simple step lists**, not command streams (§4).
- **Call stack entries are 3 bytes** (count, return pointer), starting at `$09`.

---

## 1. Interface

There is no jump table. Bank 0 selects bank 2 with `call $001F` and calls the routines directly:

| Address | Does | Entry points used |
|---|---|---|
| `$35C9` | once per frame | `SndUpdate` `$4DA1`, then `SndWriteRegs` `$4C8F` |
| `$35E0` | play the song for the current level (`b` = `[$3B94 + [$C939]]`, `$FF` = none) | `$360D`, then `SndInitSong` `$4CC5`; then NR10 = 0, NR30 = `$80`, NR52 = NR50 = NR51 = `$FF` |
| `$360D` | stop: NR52 = NR51 = NR10 = 0, NR30 = `$80`, NR50 = `$FF`, load wave 1, then clear `$B0` bytes of each channel page | `SndLoadWave` `$51ED` |
| `$363B` / `$3657` / `$3668` / `$3683` | start SFX `a` on channel 1 / 2 / 3 / 4 | `SndStartSfx_Ch1–Ch4` `$4D10–$4D1C` |

Some callers enter the SFX wrappers a few bytes early, where a fixed number is loaded: `$24` on channel 1, `$1E` on channel 2, and `$0C` or `$08` on channel 4. The SFX number is even (`and $FE`), and `CH_SFX_ON` keeps the number.

These call sites were found by reading the code; the game was not run.

## 2. Notes and timing

- **Notes** are `$80` + an index into `TblPeriod`, plus `CH_TRANSPOSE`. `$80` is a rest (volume 0, so the DAC is off). A length byte follows unless a fixed length is set.
- **Out-of-range notes are used.** `$C0` (period 0) appears 6 times, and `$E0` 11 times, always with length 1 or 2 and 6 times as the first note of a channel. `$E0` reads its "period" from `TblWave` (`$520D`).
- **The slide applies to one note.** `CH_SLIDE_SPEED` is cleared before each tick's notes are read, so `snd_slide` must come directly before its note. The same holds in all four games on these pages.
- **`SndInitSong` clears** the fixed length, the transposition, the slide, `CH_STACK` and `$47`. It sets `CH_MUS_ON` = `CH_MUS_LEN` = 1 and writes 0 to NR12/22/32/42. It does not clear the volume or the vibrato.

## 3. Commands (`BT_macros.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | channel off, silenced |
| `$01` | `snd_jump` | address (**little-endian**) | |
| `$02` | `snd_wave` | n | loads wave *n* at once (`SndLoadWave`) |
| `$03` | `snd_duty_env_len` | NRx1, NRx2, x | x bit 6 = length enable |
| `$04` | `snd_call` | n, w | *n* times |
| `$05` | `snd_ret` | | repeats the call until its count runs out |
| `$06` / `$07` / `$08` | `snd_pan_left` / `_right` / `_both` | | NR51 bits of the channel (`TblPanMask`) |
| `$09` | `snd_sweep` | NR10 | written at once |
| `$0A` / `$0B` | `snd_length` / `snd_length_off` | n / – | fixed length |
| `$0C` / `$0D` | `snd_vibrato` / `_off` | len, speed, step | |
| `$0E` / `$0F` | `snd_slide` / `snd_slide_down` | delay, speed, count, step, reversed | `$0F` negates the step |
| `$10` | `snd_vol` | n | `CH_VOL_SET` = *n* `<< 4` |
| `$11` / `$12` | `snd_tempo` / `_add` | t / s | |
| `$13` / `$14` / `$15` | `snd_transpose` / `_add` / `_all` | s | |
| `$16` | `snd_vibrato_delay` | len, speed, step, delay | |
| `$17`, `$18`, `$1E`, `$23`, `$24`, `$25` | `snd_length_4`, `_8`, `_2`, `_12`, `_1`, `_3` | | |
| `$19`, `$1A`, `$1C`, `$1D`, `$22`, `$26`, `$27`, `$29`, `$2C` | `snd_call_1`, `_2`, `_3`, `_4`, `_8`, `_16`, `_13`, `_7`, `_6` | w | |
| `$1B` | `snd_vibrato_trill` | | vibrato len 1, speed 1, step −1 (unused) |
| `$1F` / `$20` / `$21` | `snd_transpose_0` / `_7` / `_12` | | |
| `$28` / `$2B` / `$2A` | `snd_duty12_env` / `25` / `50` | NRx2 | NRx1 = `$00` / `$40` / `$80`, length enable off |
| `$2D` | `snd_duty75_len16_env` | NRx2 | NRx1 = `$D0` with length enable on |
| `$2E` / `$2F` | `snd_vibrato_preset1` / `2` | delay | vibrato from `TblVibPreset1` (1, 0, 1) / `2` (2, 0, 2) |
| `$30` | `snd_ret_length_off` | | `snd_length_off` + `snd_ret` |
| `$31` | `snd_ret_pan_both` | | `snd_pan_both` + `snd_ret` |
| `$37–$45` | `snd_vol_1` … `snd_vol_15` | | computed volume (no table entry) |

- **Not used in the data:** `$09` sweep, `$11`/`$12` tempo, `$1B`, and `snd_vol_10` to `snd_vol_15`. The other 55 commands are used.
- **Style:** `snd_call_1` (483), `snd_ret` (289), `snd_duty12_env` (274) and `snd_length_4` (231) are the most common. There are 1,578 notes with a fixed length and 1,259 with length bytes.

## 4. Sound effects

`TblSfx` (`$529B`) has 20 words, indexed by number / 2. Entry 0 points at `SndSeq_Empty` and is not a real SFX, so 19 remain (`$52C3–$540E`). An SFX is a 3-byte header and a list of 2-byte steps:

```
Sfx02:
	sfx_header $40, $0F, $02	; NRx1, NRx2, x (bit 6 = length enable, bits 0-3 = speed)
	sfx_step $2, $700	; volume nibble, 11-bit frequency
	sfx_step $7, $700
	sfx_step $F, $740
	sfx_end	; $FF
```

- **Each step lasts speed + 1 frames.** `CH_SFX_TIMER` holds the countdown in its high nibble and the speed in its low nibble.
- **A step with a nonzero volume** sets the NRx2 volume and retriggers the channel.
- **A step with volume 0** stores the new frequency but only marks NRx1 and NRx2 for writing. The frequency is heard only from the next step that has a volume.
- **There are no SFX effects.** The vibrato and slide fields exist only for the music.

## 5. RAM (`BT_ram.inc`)

Globals: `wSndChIdx` `$CA9B`, `wSndTempoAcc` `$CA9C`, `wSndTempo` `$CA9D`, `wSndTick` `$CA9E`. Channel pages `$C200`–`$C500`:

| Offset | Field |
|---|---|
| `$00` / `$01` / `$02` | `CH_MUS_ON` / `CH_MUS_LEN` / `CH_MUS_PTR` |
| `$04–$07` | NRx1–NRx4 image (`$07` bit 6 = length enable) |
| `$08` | `CH_FIX_LEN` |
| `$09–$44` | call stack, 3 bytes per entry (count, return pointer) |
| `$45` | `CH_STACK` (offset of the top entry − 6; +3 per level) |
| `$46` / `$47` | `CH_TRANSPOSE` / cleared by `SndInitSong`, otherwise unused |
| `$48` / `$49` | `CH_VOL` / `CH_VOL_SET` |
| `$4A–$4F` | slide: speed, step, reversed, delay, timer, count |
| `$50–$54` | vibrato: len, timer, speed, step, count |
| `$55` / `$56` / `$57` | `CH_SFX_ON` (the number) / `CH_SFX_TIMER` / `CH_SFX_PTR` |
| `$59` | `CH_REG_MASK` |
| `$5A–$5E` | output NRx1–NRx4, trigger |

## 6. Tables and data (bank 2)

| Address | Content |
|---|---|
| `$4F13` | `TblMusCmd` (50 words, `$00–$31`) |
| `$4FDA` | `TblPanMask`: `$EE $DD $BB $77` |
| `$50B1` / `$50B4` | `TblVibPreset1` / `2` |
| `$514D` | `TblPeriod` (80 words, the same as *DKL*) |
| `$520B` | `TblWave` (9 × 16, the same as *DKL*) |
| `$529B` | `TblSfx` (20); SFX data `$52C3–$540E` |
| `$540F` / `$541E` | `TblSongTempo` (15) / `TblSong` (15 × 4 words) |
| `$5496` | `SndSeq_Empty` (`$00`) |
| `$5497–$7902` | songs, stored from song 1 up |

- **Song 0 is empty.** The other 14 songs all loop.
- **Tempo** ranges from `$6A` to `$FE`.
- **Every byte from `$4C8F` to `$7902` is reached** by the code or by a walk from the tables. Nothing is unreferenced.
- **One data error.** `Song09_71A0` is a noise subroutine written for a fixed length, and song 9 calls it that way (`snd_call_7` at `$7161`). Channel 4 of song 14 also calls it (`snd_call_7` at `$78F5`), but always with fixed length off: the song starts with it off, and its loop jumps back through `snd_length_off`. There, `$71A1–$71A2` would be read as a note with a length byte, and the rest of the subroutine as garbage. The disassembly shows song 9's reading.
