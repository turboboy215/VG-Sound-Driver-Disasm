# Donkey Kong Land 2 — Sound Driver (Rare)

This page documents the sound driver and data in *Donkey Kong Land 2 (UE) [S][!].gb*. The driver is a reworked version of the one in *Donkey Kong Land* ([DKL_SoundDriver.md](DKL_SoundDriver.md)). The code layout is the same, often instruction for instruction, but the note and command formats differ. This page describes what differs from *Donkey Kong Land* and gives the full command list. For the version comparison, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 512 KB, MBC1 + 8 KB battery SRAM (type `$03`) |
| Driver bank | `$01`, the whole bank: driver code `$4001–$46F1`, tables, 41 SFX, 33 of the 38 songs (`$4EC7–$7F29`), then 214 unreferenced bytes (`$7F2A–$7FFF`) |
| WRAM songs | songs 19, 25, 28, 36 and 8, stored at `$1F:754E–$7FCD` and copied to WRAM `$D000–$DA7F` (§2) |
| Disassembly | `rgbds\DKL2_sound.asm` (+ `DKL2_ram.inc`, `DKL2_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM (both sections) |

## Summary

- **Same structure as *Donkey Kong Land*:** one 256-byte page per channel (`$DB00`–`$DE00` now), the fractional tempo, music and SFX on the same page with SFX priority, the same `TblPeriod` (`$4601`, identical including the noise presets) and the same 9 waves (`$46F2`).
- **No dictionary notes.** Every byte from `$80` up is a rest or a note, followed by a length byte unless a fixed length is set. The data uses notes up to `$CD`.
- **New command set `$00–$51`** (80 commands; `$30` and `$42` have a null handler). `$00–$04` keep their meaning; everything after that is renumbered (§3).
- **New features:** pitch slides (`$0E`/`$0F`/`$10`), panning, music sweep (NR10), tempo commands, transposition of all channels, a second transposition, volume alternation (`CH_VOL_ALT`), a repeated-note command, two nestable loop counters, volumes 1–15, and five call levels instead of three.
- **Gone:** the second jump-and-return slot (`snd_jsub2`), the ready-made envelopes, the ±2/±5 transpositions and `snd_duty_env40`.
- **SFX headers are 4 bytes** (speed, NRx1, NRx2, NRx4 bit 6 | fixed length) instead of 3.
- **The songs are written differently:** 85 `snd_end`s follow a loop jump and can never be reached, and there are 13 unreferenced pieces of data (§6). *Donkey Kong Land* has none of either.

---

## 1. Interface

The jump table is unchanged: `SndInitSong(a)` `$4177`, `SndUpdate` `$41C2`, `SndInitHardware` `$46A1`, with `SndStartSfx` at `$400A`. Bank 0 calls bank 1 through these wrappers, which save the bank number read from `[$4000]`:

| Address | Does | Calls |
|---|---|---|
| `$39A4` | `SndUpdate` | 2 (`$02A1`, `$0454`) |
| `$39B5` | `SndInitSong(a)`, then NR10 = 0, NR30 = `$80`, NR52 = NR50 = NR51 = `$FF` | 35 |
| `$39D7` (`$39D8`) / `$39F3` / `$39F7` / `$39FB` | `SndStartSfx` on channel 1 / 2 / 3 / 4, with **`l`** = SFX 1–41; the wrapper passes `a` = 2(`l` − 1) + 1, or 0 for `l` = 0 | 1 each, from `$051B` |
| `$39FF` | stop everything: NR52 = 0, then clears bytes `$00–$77` of each channel page | 18 |

- **SFX requests are queued.** The game writes one request per channel to `$DF56–$DF59`. Every frame, after `SndUpdate`, the code at `$051B` passes each nonzero request to the channel's wrapper and clears it.
- **`SndInitHardware` is never called.** `$39B5` does the register set-up itself and does not load a wave, so channel 3 keeps the last wave loaded by a `snd_wave` command.

These call sites were found by reading the code; the game was not run.

## 2. Songs in WRAM

The bank-0 routine at `$3747` maps bank `$1F` and copies **`$A80` bytes** from `$754E` to `$D000` (4 bytes per loop, `$2A0` loops). It has 6 call sites (2 in bank 0, 1 in bank 2, 3 in bank 5). The block holds five complete songs in this order: 19 (`$D000`), 25 (`$D240`), 28 (`$D497`), 36 (`$D649`) and 8 (`$D864`). The last `snd_end` is at `$DA75`, and the last 10 bytes copied (`$DA76–$DA7F`) are not sound data.

`$D000` is also a work buffer: the code at `$3620`, for example, copies tiles from `$D000+` to VRAM. So the copy has to be repeated whenever the buffer was used for something else, which is presumably why there are several call sites.

In the disassembly the block is a `LOAD … WRAMX[$D000]` inside the bank `$1F` section.

## 3. Commands (`DKL2_macros.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | as *DKL* |
| `$01` | `snd_jump` | address (big-endian) | used 4 times |
| `$02` | `snd_jump_back` | r | target = (address of *r*) + *r* − 256 |
| `$03` | `snd_duty_env_len` | NRx1, NRx2, x | as *DKL* |
| `$04` | `snd_call` | n, w | as *DKL*; 5 levels |
| `$05` | `snd_ret` | | |
| `$06` / `$07` / `$08` | `snd_pan_left` / `_right` / `_both` | | sets the channel's NR51 bits (`TblPanMask`) |
| `$09` | `snd_sweep` | NR10 | `wSndSweep`, written while channel 1 has no SFX |
| `$0A` | `snd_length` | n | |
| `$0B` | `snd_length_off` | | |
| `$0C` | `snd_vibrato` | len, speed, step | |
| `$0D` | `snd_vibrato_off` | | |
| `$0E`, `$0F` | `snd_slide`, `snd_slide_alt` | speed, count, step, reversed, delay | the same handler |
| `$10` | `snd_slide_short` | count, delay, step | speed 1, no reversed steps |
| `$11` / `$12` | `snd_tempo` / `snd_tempo_add` | t / s | `wSndTempo` |
| `$13` / `$14` | `snd_transpose` / `_add` | s | |
| `$15` | `snd_transpose_all` | s | sets `CH_TRANSPOSE` of all 4 channels |
| `$16` | `snd_vibrato_delay` | len, speed, step, delay | |
| `$17–$25` | `snd_vol_1` … `snd_vol_15` | | `CH_VOL_SET` = `$10`–`$F0`, volume alternation off |
| `$26–$29`, `$2D`, `$2F`, `$31` | `snd_call_1/2/4/6`, `_8`, `_16`, `_3` | w | |
| `$2A` | `snd_duty_env` | NRx1, NRx2 | |
| `$2B`, `$2C`, `$2E`, `$38`, `$41` | `snd_length_2`, `_1`, `_8`, `_6`, `_4` | | |
| `$30`, `$42` | — | | null handler |
| `$32` | `snd_ret_length_off` | | |
| `$33` / `$34` / `$35` | `snd_duty12_env` / `25` / `50` | NRx2 | |
| `$36` | `snd_vol_alt` | *xy* | volume alternation (below) |
| `$37` | `snd_vol_alt_off` | | |
| `$39` | `snd_ret_reset` | | alternation off, `snd_length_off`, `snd_ret` |
| `$3A` | `snd_loop_a_end` | | |
| `$3B` | `snd_wave` | offset | 16 × wave |
| `$3C` / `$3D` | `snd_vol_alt_5A` / `_48` | | the same as `snd_vol_alt $5A` / `$48` |
| `$3E` | `snd_ret_pan_both` | | `snd_pan_both` + `snd_ret` |
| `$3F` | `snd_env` | NRx2 | |
| `$40` | `snd_duty` | NRx1 | |
| `$43` | `snd_reset` | | alternation off, `snd_length_off` |
| `$44` | `snd_repeat_note` | NOTE, n | plays the note *n* times; one length byte per note if no fixed length |
| `$45` | `snd_transpose2` | s | `CH_TRANSPOSE2`, added on top of `CH_TRANSPOSE` |
| `$46` / `$47` | `snd_loop_b` / `_end` | n | |
| `$48` | `snd_ret_transpose_0` | | |
| `$49` / `$4A` | `snd_jsub` / `snd_jret` | w / – | one slot, `CH_JSUB_RET` |
| `$4B` / `$4C` / `$4D` / `$4E` | `snd_jret_length_off` / `_reset` / `_pan_both` / `_transpose_0` | | |
| `$4F` / `$50` | `snd_transpose_0` / `_12` | | |
| `$51` | `snd_loop_a` | n | |

- **Volume alternation.** At each note and rest, the nibbles of `CH_VOL_ALT` are swapped, and the new high nibble becomes the note's volume. `snd_vol_alt $xy` also sets `CH_VOL_SET` to *y* `<< 4`, so the notes alternate between volumes *y* and *x*, starting with *y*. Any `snd_vol_N` switches it off.
- **Loops A and B** (`CH_LOOPA_*`, `CH_LOOPB_*`) are independent, so one can be inside the other.
- **The slide** (`MusSlide`, run on frames without a tick, before the vibrato): after *delay* frames, *step* is added to the period every *speed* frames, *count* times. The first *reversed* steps are negated. Like the SFX slide, it masks the frequency high byte with `$07`, so the **length-enable bit is lost** after a slide.
- **Used in the data:** `$00–$05`, `$08`, `$0A`, `$0B`, `$0D–$10`, `$14`, `$16`, `$1A`, `$1C`, `$26–$29`, `$2B`, `$2D–$2F`, `$31`, `$33–$38`, `$3B`, `$3F`, `$41` and `$50`. **Not used: the other 44**, including panning left/right, sweep, the tempo commands, `snd_vibrato` without delay, the repeated note, both loops, and every `snd_jsub`/`snd_jret` form (the most-used commands in *DKL*).

## 4. Sound effects

`SndStartSfx` and `TblSfx` (`$48AE`, 41 entries) work as in *DKL*. The header and command `$02` now have three bytes after the speed:

```
Sfx00:
	sfx_header $80, $80, $F7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	note E_3, 7
	...
	sfx_end
```

| Code | Name | Args |
|---|---|---|
| `$02` | `sfx_duty_env_len` | NRx1, NRx2, (NRx4 bit 6 \| fixed length in bits 0–5) |
| `$00`, `$04`, `$06`, `$08` | `sfx_end`, `sfx_vibrato`, `sfx_slide`, `sfx_sweep` | as *DKL* |

## 5. RAM (`DKL2_ram.inc`)

Globals: `wSndTempoAcc` `$DAF6`, `wSndTempo` `$DAF7`, `wSndTick` `$DAF8`, `wSndSweep` `$DAFB`. Channel pages `$DB00`–`$DE00`.

The music fields up to the volume moved up by 6 (the stack pointer is at `$1E`, so the stack has room for 5 entries at `$05–$1D`). Slide fields were inserted at `$2C–$31`, and every field from the vibrato on is 12 higher than in *DKL*:

| Offset | Field | DKL |
|---|---|---|
| `$1E` / `$1F` / `$20` / `$21` | `CH_STACK` / `CH_MUS_ON` / `CH_MUS_LEN` / `CH_MUS_PTR` | `$18`–`$1B` |
| `$23–$26` | NRx1–NRx4 image | `$1D–$20` |
| `$27` / `$28` / `$29` | `CH_FIX_LEN` / `CH_TRANSPOSE` / unused | `$21`–`$23` |
| `$2A` / `$2B` | `CH_VOL` / `CH_VOL_SET` | `$24` / `$25` |
| `$2C–$31` | slide: speed, step, reversed, delay, timer, count | – |
| `$32–$38` | vibrato | `$26–$2C` |
| `$39–$50` | SFX (same order) | `$2D–$44` |
| `$51–$56` | register mask, output, trigger | `$45–$4A` |
| `$57` / `$58` / `$59` | `CH_VOL_ALT` / `CH_REP_NOTE` / `CH_REP_COUNT` | – |
| `$5A` | `CH_TRANSPOSE2` | – |
| `$5B` / `$5C` | `CH_LOOPB_COUNT` / `CH_LOOPB_PTR` | (`$4B` / `$4C`) |
| `$5E` / `$5F` | `CH_LOOPA_COUNT` / `CH_LOOPA_PTR` | – |
| `$61` | `CH_JSUB_RET` | (`$50`) |

**`SndInitSong` no longer clears `CH_VOL_SET` or the vibrato.** It clears `CH_VOL_ALT`, the repeated note, `CH_TRANSPOSE2`, `CH_FIX_LEN`, `$29`, the slide and `CH_TRANSPOSE`, sets `CH_STACK` = 0 and `CH_MUS_ON` = `CH_MUS_LEN` = 1, and sets `wSndSweep` = 0. So a song that never sets a volume or switches the vibrato off inherits them from the previous song.

## 6. Tables and data (bank 1)

| Address | Content |
|---|---|
| `$43BD` | `TblPanMask`: `$EE $DD $BB $77` (inside the code) |
| `$4601` | `TblPeriod` (80 words) |
| `$46F2` | `TblWave` (9 × 16, same as *DKL*) |
| `$4782–$47E1` | 9 unreferenced SFX in the DKL2 header format (`Orphan_…`). Several use notes `$D0–$E0`, which lie past `TblPeriod`. The last one ends on the `$00` at `$47E2` |
| `$47E2` | `SndSeq_Empty` (`$00`), then 29 zero bytes |
| `$4800` / `$480A` | `TblSfxCmd` (5) / `TblMusCmd` (82 words, `$00–$51`) |
| `$48AE` | `TblSfx` (41); SFX data `$4900–$4D70` |
| `$4D71` / `$4D97` | `TblSongTempo` (38) / `TblSong` (38 × 4 words) |
| `$4EC7–$7F29` | songs, stored from song 37 down to song 2 |
| `$7F2A–$7FFF` | not referenced: what looks like old sequence data, then fill |

- **10 songs are empty** (all four channels `SndSeq_Empty`): 0, 1, 3, 10, 15, 23, 29, 32, 33 and 34. Songs 2, 5, 6, 18, 20, 21 and 37 end on all channels; the other 21 loop.
- **Tempo** ranges from `$40` (song 37) to `$FF` (song 6).
- **Unreachable `snd_end`:** 85 (`; never reached`): 80 after a `snd_jump_back`, 4 after a `snd_jump` and 1 after a `snd_ret` (the last one in the WRAM block).
- **Unreferenced music:** `Orphan_70A3` (3 notes and `snd_ret`, between subroutines of song 11), `Orphan_79BB` (three calls to song 5 subroutines and `snd_ret`), and two subroutines at `$D9D9`/`$D9F0` in the WRAM block (before song 8's channel 4).
- **Style:** 3,926 notes with length bytes and 2,816 with a fixed length; `snd_env` (306), `snd_call_1` (329) and `snd_ret` (368) are the most common commands. There are 41 `snd_vol_alt`s, 40 slides and 18 `snd_vibrato_delay`s.
- **Waves:** the songs use offsets `$00`–`$80` only (waves 0–8), unlike *DKL*'s reads past the table.
