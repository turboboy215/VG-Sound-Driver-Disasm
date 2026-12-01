# Battletoads in Ragnarok's World — Sound Driver (Rare)

This page documents the sound driver and data in *Battletoads in Ragnarok's World (E) [!].gb*. The driver is a rework of the one in *Battletoads* ([BT_SoundDriver.md](BT_SoundDriver.md)), and it is the direct ancestor of the *Battletoads & Double Dragon* driver ([BTDD_SoundDriver.md](BTDD_SoundDriver.md)). For the comparison with the other versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 (type `$01`) |
| Driver bank | `$03`, shared with game code. The sound part is `$4233–$649A`: code `$4233–$4909`, waves, 13 songs, 23 SFX |
| Bank 0 | 8 more SFX at `$0B89–$0BDC`, between pieces of game code |
| Disassembly | `rgbds\BT2_sound.asm` (+ `BT2_ram.inc`, `BT2_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM (both sections) |

## Summary

- **The page layout of *Donkey Kong Land 2*.** The music fields start at `$1E` with the call stack below them (5-byte entries from `$05`, as in DKL2), and the SFX fields follow. Pages are `$C200–$C5FF`.
- **SFX are command streams** with a 4-byte header (speed, NRx1, NRx2, NRx4 bit 6 | fixed length). SFX commands are `$00–$04`, not the even bytes of DKL2 (§4).
- **SFX note bytes are byte offsets into `TblPeriod`.** The code does not double `byte & $7F`, so a note is written `$80` + 2 × index, and odd values read a misaligned period (§4).
- **62 music commands (`$00–$3D`)**, with **big-endian `snd_jump`** (as in DKL2) and a **relative `snd_jump_back`** (`$3B`).
- **New since *Battletoads*:** volume alternation (`CH_VOL_ALT`), a vibrato preset, three duty presets with length enable, and a ret that also resets.
- **The data shares bytes between tables.** Song slots 1, 10 and 11 of `TblSong` hold SFX data, and the last SFX before `TblSongTempo` ends on the table's first byte (§6).

---

## 1. Interface

The entry points are called directly (bank 3 is selected with `call $0027`):

| Address | Does | Calls |
|---|---|---|
| `$3285` | once per frame | `SndUpdate` `$4443`, then `SndWriteRegs` `$4233` |
| `$329C` | play the level's song: `b` = `[$3B51 + [$CA39]]` | `$32CB`, then `SndInitSong` `$43FD`; then NR10 = 0, NR30 = `$80`, NR52 = NR50 = NR51 = `$FF` |
| `$32CB` | stop: sound registers off, wave 1, then clear `$57` bytes of each channel page | `SndLoadWave` `$48EC` |
| `$32F2` / `$3309` / `$331A` / `$332B` | start SFX `a` on channel 1 / 2 / 3 / 4 | `SndStartSfx_Ch1–Ch4` `$4272–$427E` |

`SndStartSfx` uses the SFX number directly as the byte offset into `TblSfx`, with no `and $FE`. The numbers are therefore even, and `CH_SFX_ON` keeps the number.

These call sites were found by reading the code; the game was not run.

## 2. Music

- **Notes** work as in *Battletoads* (`$80` rest, `$81+` notes plus `CH_TRANSPOSE`, then a length byte unless a fixed length is set). `$C0` (period 0) is used 23 times in the songs, all on channel 4, and 5 times in an unreferenced subroutine.
- **Volume alternation** (`snd_vol_alt $xy`) works as in DKL2: at each note the nibbles of `CH_VOL_ALT` are swapped, and the new high nibble becomes the note's volume, starting with *y*. **A rest does not swap.** `snd_vol`, `snd_vol_N` and `snd_vol_alt_off` switch it off.
- **`SndInitSong`** clears the fixed length, `$29`, the slide and the transposition. It sets `CH_STACK` = 0, `CH_MUS_ON` = `CH_MUS_LEN` = 1, and `wSndSweep` = `wSndTempoAcc` = 0. It does not clear the volume, the vibrato or `CH_VOL_ALT`.
- **`wSndSweep`** is written to NR10 by `SndWriteRegs` only while channel 1 plays no SFX.

## 3. Commands (`BT2_macros.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | |
| `$01` | `snd_jump` | address (big-endian) | not used |
| `$02` | `snd_wave` | n | loads wave *n* at once |
| `$03` | `snd_duty_env_len` | NRx1, NRx2, x | |
| `$04` | `snd_call` | n, w | 5-byte stack entries |
| `$05` | `snd_ret` | | |
| `$06` / `$07` / `$08` | `snd_pan_left` / `_right` / `_both` | | |
| `$09` | `snd_sweep` | NR10 | `wSndSweep` |
| `$0A` / `$0B` | `snd_length` / `snd_length_off` | n / – | |
| `$0C` / `$0D` | `snd_vibrato` / `_off` | len, speed, step | |
| `$0E` / `$0F` | `snd_slide` / `snd_slide_down` | delay, speed, count, step, reversed | |
| `$10` | `snd_vol` | n | also volume alternation off |
| `$11` / `$12` | `snd_tempo` / `_add` | t / s | |
| `$13` / `$14` / `$15` | `snd_transpose` / `_add` / `_all` | s | |
| `$16` | `snd_vibrato_delay` | len, speed, step, delay | |
| `$19`, `$18`, `$1A`, `$17`, `$1B–$1F`, `$24`, `$25`, `$30` | `snd_vol_1`, `_2`, `_3`, `_4`, `_5`–`_9`, `_10`, `_11`, `_12` | | also volume alternation off |
| `$20` / `$21` | `snd_transpose_0` / `_12` | | |
| `$22` / `$2A` | `snd_duty75_len32` / `snd_duty75_len48` | | NRx1 = `$E0` / `$F0`, NRx2 = volume = `$40`, length enable on |
| `$23`, `$2B`, `$2C`, `$2E`, `$38` | `snd_length_4`, `_2`, `_1`, `_8`, `_6` | | |
| `$26`, `$27`, `$31`, `$28`, `$29`, `$2D`, `$2F` | `snd_call_1`, `_2`, `_3`, `_4`, `_6`, `_8`, `_16` | w | |
| `$32` | `snd_ret_length_off` | | |
| `$33` / `$34` / `$35` | `snd_duty12_env` / `25` / `50` | NRx2 | |
| `$36` / `$37` | `snd_vol_alt` / `_off` | *xy* / – | |
| `$39` | `snd_ret_reset` | | volume alternation off, `snd_length_off`, `snd_ret` |
| `$3A` | `snd_vibrato_preset` | | vibrato (2, 0, 2) from `TblVibPreset`, timer 4 |
| `$3B` | `snd_jump_back` | r | target = (address of *r*) + *r* − 256 |
| `$3C` / `$3D` | `snd_vol_alt_5A` / `_48` | | |

- **Not used in the data:** `$01` `snd_jump` (all 52 jumps are `snd_jump_back`), `$09` sweep, `$0A` `snd_length`, and both tempo commands.
- **Style:** 1,606 notes with a fixed length and 794 with length bytes. `snd_call_1` (198), `snd_duty12_env` (143) and `snd_length_4` (117) are the most common.

## 4. Sound effects

`TblSfx` (`$628C`) has 32 words for SFX numbers 0, 2, … 62. Entry 0 is `SndSeq_Empty`. Of the other 31, 23 are in bank 3 and 8 in bank 0. The bank-0 SFX can be played whichever bank is mapped.

```
Sfx08:
	sfx_header $80, $00, $F7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note C#4, 8
	sfx_end
```

| Code | Name | Args |
|---|---|---|
| `$00` | `sfx_end` | |
| `$01` | `sfx_duty_env_len` | NRx1, NRx2, (NRx4 bit 6 \| fixed length in bits 0–5) |
| `$02` | `sfx_vibrato` | len, step, timer, speed |
| `$03` | `sfx_slide` | delay, speed, count, step, reversed |
| `$04` | `sfx_sweep` | NR10 |

- **Notes.** `SfxUpdate` adds `byte & $7F` to `TblPeriod` without doubling it. `sfx_note NOTE` therefore writes `$80` + 2 × (NOTE − `$80`), and reaches notes up to `$BF` only, so none of the noise presets. 12 note bytes, in 10 SFX (4 of them in bank 0), are odd. These are written `sfx_pitch $k`, and their period is the high byte of one entry plus the low byte of the next. Which channel an SFX plays on is decided by its caller, so the data does not show whether these are noise SFX.
- The SFX speed and accumulator work as in DKL2. The header's fourth byte sets the SFX fixed length, and with a fixed length the notes have no length byte.

## 5. RAM (`BT2_ram.inc`)

Globals: `wSndTempoAcc` `$C7A2`, `wSndTempo` `$C7A3`, `wSndTick` `$C7A4`, `wSndSweep` `$C7A5`.

| Offset | Field |
|---|---|
| `$05–$1D` | call stack, 5 entries of 5 bytes (count, return pointer, start pointer) |
| `$1E` / `$1F` / `$20` / `$21` | `CH_STACK` / `CH_MUS_ON` / `CH_MUS_LEN` / `CH_MUS_PTR` |
| `$23–$26` | NRx1–NRx4 image |
| `$27` / `$28` / `$29` | `CH_FIX_LEN` / `CH_TRANSPOSE` / unused |
| `$2A` / `$2B` | `CH_VOL` / `CH_VOL_SET` |
| `$2C–$31` | slide: speed, step, reversed, delay, timer, count |
| `$32–$36` | vibrato: len, timer, speed, step, count |
| `$37–$3E` | SFX: on (number), speed, accumulator, length, fixed length, volume, volume set, pointer |
| `$40–$45` / `$46–$4A` | SFX slide / SFX vibrato (len, count, step, timer, speed) |
| `$4B–$4E` | SFX NRx1–NRx4 image |
| `$4F` / `$50–$54` | `CH_REG_MASK` / output NRx1–NRx4, trigger |
| `$55` | `CH_VOL_ALT` |

These are DKL2's offsets from `$1E` to `$31`. After that, DKL2 has 2 more bytes before its SFX block.

## 6. Tables and data (bank 3)

| Address | Content |
|---|---|
| `$438C` | `TblSfxCmd` (5) |
| `$45A9` | `TblMusCmd` (62 words) |
| `$4689` / `$4788` | `TblPanMask` / `TblVibPreset` (inside the code) |
| `$484C` | `TblPeriod` (80 words, the same as DKL2) |
| `$490A` | `TblWave` (9 × 16, the same as DKL2) |
| `$499A–$628B` | songs; `SndSeq_Empty` at `$557C` |
| `$628C` | `TblSfx` (32); SFX data `$62CC–$63AF` |
| `$63B0` / `$63C1` | `TblSongTempo` (17) / `TblSong` (17 × 4 words) |
| `$6449–$649A` | more SFX |

- **Songs.** There are 17 slots. Slot 0 is empty, and slots 1, 10 and 11 are SFX bytes (below). That leaves 13 songs: song 2 ends, and the other 12 loop. Tempos range from `$5A` to `$AA`.
- **The tables overlap.**
  - `Sfx42` ends on the `$00` that is the first entry of `TblSongTempo`.
  - The 8 bytes of song slot 1 (`$63C9`) are `Sfx44` plus one spare `$00`.
  - Slots 10 and 11 (`$6411–$6420`) are `Sfx54` plus 3 spare `$00`s.
  - The disassembly writes these slots as SFX, with a comment in `TblSong`.
- **One data error, in song 16.** The subroutine `Song16_49F9` is called with `snd_call_2`. The first pass starts with no fixed length and ends with `snd_length_4`, so the second pass reads `$85 $08` as a note followed by `snd_pan_both`. The disassembly shows the first pass.
- **Unused data:**
  - 2 bytes at `$5F82` follow a `snd_jump_back` and can never be reached.
  - `Orphan_623A` is a complete noise subroutine (12 notes and `snd_ret`) that nothing calls.
