# Super R.C. Pro-Am — Sound Driver (Rare)

This page documents the sound driver and data in *Super R.C. Pro-Am (UE) [!].gb*. It is the plainest of four early games (with *Sneaky Snakes*, *Beetlejuice* and *WWF Superstars*) that use an **earlier version of the driver than *Battletoads***: the same design, the same command numbers `$00–$16`, but a much smaller channel page and a one-level call. This page describes that early driver in full; the other three pages list only what they change. For the comparison with all versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 (type `$01`) |
| Driver bank | `$03`, shared with game code. The sound part is `$5E00–$7E02`: jump table and code `$5E00–$61F3`, tables, 11 songs, 16 SFX |
| Disassembly | `rgbds\RCPA_sound.asm` (+ `RCPA_ram.inc`, `RCPA_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **The same basic design as *Battletoads*:** one 256-byte page per channel (`$DA00–$DDFF`), a fractional tempo, music and SFX in the same page with SFX priority, output through a register image and a 4-bit write mask, the same `TblPeriod` and the same 9 waves.
- **Commands `$00–$16`** (23 words at `$6093`) have the same numbers and arguments as *Battletoads*' `$00–$16`, including the little-endian `snd_jump`. There are no shortcut commands.
- **One call level.** `snd_call` keeps a single count and return pointer (`$09–$0B`); there is no stack. No subroutine in the data calls another.
- **The page uses only `$00–$24`.** *Battletoads* moves the fields up to make room for a call stack.
- **A new SFX starts only if its number is at least the number playing** on that channel. *Battletoads* has no such check.
- **An 8-entry jump table at `$5E00`.** *Battletoads* is called directly.

---

## 1. Interface

Bank 0 calls the jump table at `$5E00`:

| Entry | Routine | Called from (bank 0) |
|---|---|---|
| `$5E00` | `SndLoadWave` `$6294` (a = wave) | `$1C25`, `$33FE` |
| `$5E03` | `SndInitSong` `$5E4E` (a = song) | `$3402` |
| `$5E06` | `SndUpdate` `$5F23` | `$170B` |
| `$5E09` | `SndWriteRegs` `$5E18` | `$170E`, `$1899` |
| `$5E0C` / `$5E0F` / `$5E12` / `$5E15` | `SndStartSfx_Ch1–Ch4` `$5E8F–$5E9B` (a = SFX number) | ch. 1: 3 sites, ch. 2: 8, ch. 3: **none**, ch. 4: 4 |

`SndUpdate` then `SndWriteRegs` run once per frame (`$170B`). Channel 3 never plays an SFX. The game switches the sound on itself in bank 0 (`$340E`: NR10 = 0, NR30 = `$80`, NR50/51/52 = `$FF`).

These call sites were found by scanning the ROM for calls; the game was not run.

## 2. Notes and timing

- **Tempo.** Each frame `SndUpdate` adds `wSndTempo` to `wSndTempoAcc`; the carry, shifted into bit 7 of `wSndTick`, is a music tick. Song 0's tempo is 0, so it never ticks.
- **Notes** are `$80` + an index into `TblPeriod`, plus `CH_TRANSPOSE`. `$80` is a rest (volume 0, so the DAC is off). A length byte follows unless a fixed length is set. No note outside `$81–$CF` is used.
- **On a tick**, `CH_MUS_LEN` counts down; at 0 the next commands and one note are read. `CH_VOL` is reloaded from `CH_VOL_SET` for a note and cleared for a rest. Unless an SFX plays, all four registers are marked and the channel is retriggered.
- **Between ticks**, the slide and the vibrato run. The slide speed is cleared before each tick's notes are read, so `snd_slide` applies to the next note only.
- **`SndInitSong` clears** the fixed length, `$0D` (otherwise unused), the slide and the transposition, and sets `CH_MUS_ON` = `CH_MUS_LEN` = 1. Unlike *Battletoads*, it does not write 0 to the NRx2 registers.

## 3. Commands (`RCPA_macros.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | channel off, silenced |
| `$01` | `snd_jump` | address (**little-endian**) | |
| `$02` | `snd_wave` | n | loads wave *n* at once |
| `$03` | `snd_duty_env_len` | NRx1, NRx2, x | x bit 6 = length enable; `CH_VOL_SET` = NRx2 & `$F0` |
| `$04` | `snd_call` | n, address | *n* times; **one level only** |
| `$05` | `snd_ret` | | repeats the call until its count runs out |
| `$06` / `$07` / `$08` | `snd_pan_left` / `_right` / `_both` | | NR51 bits of the channel (`TblPanMask` `$6127`) |
| `$09` | `snd_sweep` | NR10 | written at once |
| `$0A` / `$0B` | `snd_length` / `snd_length_off` | n / – | fixed length |
| `$0C` / `$0D` | `snd_vibrato` / `_off` | len, speed, step | |
| `$0E` / `$0F` | `snd_slide` / `snd_slide_down` | delay, speed, count, step, reversed | `$0F` negates the step |
| `$10` | `snd_vol` | n | `CH_VOL_SET` = *n* `<< 4` |
| `$11` / `$12` | `snd_tempo` / `_add` | t / s | |
| `$13` / `$14` / `$15` | `snd_transpose` / `_add` / `_all` | s | |
| `$16` | `snd_vibrato_delay` | len, speed, step, delay | |

- **Not used in the data:** `$09` sweep, `$0C`/`$0D` vibrato, `$0E`/`$0F` slides and `$11` tempo. The other 17 are used.
- **Style:** `snd_duty_env_len` (309), `snd_call` (93), `snd_length` and `snd_vol` (80 each) are the most common. There are 916 notes with a fixed length and 1,491 with length bytes. No note is read under two different fixed lengths.

## 4. Sound effects

The SFX format is the one in *Battletoads*: a 3-byte header (NRx1, NRx2, x with bit 6 = length enable and bits 0–3 = speed) and 2-byte steps (volume `<< 4` | frequency high, frequency low) up to `$FF`.

- **Each step lasts speed + 1 frames.** A step with a volume sets the NRx2 volume and retriggers the channel. A step with volume 0 stores the frequency but marks only NRx1 and NRx2 for writing, so the frequency is heard from the next step with a volume.
- **Priority:** `SndStartSfx` compares the new number with `CH_SFX_ON` (the number playing, 0 when idle) and ignores a smaller one.
- **`TblSfx` (`$6347`) has 18 words**, indexed by number / 2. Entries 0 and 17 are `$0000`, and entries 1 and 11 (`$D7AA`, `$D79E`) point into RAM, so they are not SFX. The other 14 point at 14 SFX in `$7C61–$7E02`.
- **Two SFX are not in the table:** `$7C9D` (24 bytes) and `$7D75` (12 bytes). The disassembly labels them `SfxUnused_7C9D` and `SfxUnused_7D75`.

## 5. RAM (`RCPA_ram.inc`)

Globals: `wSndChIdx` `$DE00`, `wSndTempoAcc` `$DE01`, `wSndTempo` `$DE02`, `wSndTick` `$DE03`. Channel pages `$DA00`–`$DD00`; the same layout in all four early games:

| Offset | Field |
|---|---|
| `$00` / `$01` / `$02` | `CH_MUS_ON` / `CH_MUS_LEN` / `CH_MUS_PTR` |
| `$04–$07` | NRx1–NRx4 image (`$07` bit 6 = length enable) |
| `$08` | `CH_FIX_LEN` |
| `$09` / `$0A` | `CH_CALL_COUNT` / `CH_CALL_PTR` (points at the call's address word) |
| `$0C` / `$0D` | `CH_TRANSPOSE` / cleared by `SndInitSong`, otherwise unused |
| `$0E` / `$0F` | `CH_VOL` / `CH_VOL_SET` |
| `$10–$15` | slide: speed, step, reversed, delay, timer, count |
| `$16–$1A` | vibrato: len, timer, speed, step, count |
| `$1B` / `$1C` / `$1D` | `CH_SFX_ON` (the number) / `CH_SFX_TIMER` / `CH_SFX_PTR` |
| `$1F` | `CH_REG_MASK` |
| `$20–$24` | output NRx1–NRx4, trigger |

## 6. Tables and data (bank 3)

| Address | Content |
|---|---|
| `$5E00` | `SndJumpTable` (8 × `jp`) |
| `$6093` | `TblMusCmd` (23 words, `$00–$16`) |
| `$6127` | `TblPanMask`: `$EE $DD $BB $77` |
| `$61F4` | `TblPeriod` (80 words, the same as *Battletoads*) |
| `$6294` | `SndLoadWave` |
| `$62B7` | `TblWave` (9 × 16, the same as *Battletoads*) |
| `$6347` | `TblSfx` (18 words) |
| `$636B` / `$6376` | `TblSongTempo` (11) / `TblSong` (11 × 4 words) |
| `$63CE–$7C60` | songs (song 0's four channels share one `snd_end` at `$63CE`) |
| `$7C61–$7E02` | SFX |

- **Songs 2–4 loop.** Songs 0, 1 and 5–10 end on all four channels.
- **Tempo** ranges from `$7A` to `$A0` (song 0: 0).
- **Every byte from `$5E00` to `$7E02` is reached** by the code or by a walk from the tables, except the two unlisted SFX.
- **One SFX is shared** with *Battletoads* (`Sfx0D`), and one with *Sneaky Snakes* (`Sfx0C`).
