# Donkey Kong Land — Sound Driver (Rare)

This page documents the sound driver and data in *Donkey Kong Land (U) [S][!].gb*. It is the first of the Rare Game Boy drivers covered here; *Donkey Kong Land 2* is documented as a set of differences from this one ([DKL2_SoundDriver.md](DKL2_SoundDriver.md)). For the version comparison, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 512 KB, MBC1 + 8 KB battery SRAM (cartridge type `$03`) |
| Driver bank | `$0C`. `$4000–$58C1` holds the driver code, the tables, 38 SFX and the 9 songs kept in ROM, plus `$58B3–$58C1`, which is the end of the bank-0 song start routine. The rest of the bank (`$58C2–$71D8`, `$7E7B–$7FFF`) is game code and data |
| SRAM songs | 12 songs that are copied to SRAM `$A000` before they play. Their copies are stored in banks `$03`, `$09`, `$0C` and `$12` (§2) |
| Disassembly | `rgbds\DKL_sound.asm` (+ `DKL_ram.inc`, `DKL_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM (all 5 sections) |

## Summary

- **One 256-byte page per channel.** Channel *n* uses page `$C1+n` (`$C200`–`$C500`). The code keeps the page in `h` (or `b`) and selects a field with `ld l,FIELD`. Music and SFX use separate fields in the same page.
- **Fractional tempo.** Every frame, `wSndTempo` is added to `wSndTempoAcc`. When the add carries, the music moves on by one tick and note lengths count down. SFX use the same method with a speed of their own for each channel.
- **Note bytes.** `$81–$CF` are notes (`$81` = C2; `$C1–$CF` are the channel 4 noise presets) and `$80` is a rest. Each is followed by a length byte unless a fixed length is set. **`$D0–$FF` and `$50–$7F` are one-byte "dictionary notes":** each selects one of 96 fixed (length, note) pairs in `TblNoteDict` (§3).
- **`$00–$48` are commands** (73 of them; §4). They include calls with a repeat count, two separate one-level "jump and return" slots, one loop counter, vibrato, transposition, and ready-made envelopes and volumes. There is no pitch slide, panning, tempo or sweep command.
- **SFX have priority.** While an SFX plays on a channel, the music on that channel keeps running but writes no registers.
- **SRAM is enabled only for the copy and while `SndUpdate` runs.** The bank-0 frame call writes `$0A` to `$0000` before calling `SndUpdate` and `$00` after it.

---

## 1. Interface

The jump table at `$4001` (after the bank-number byte) has three entries: `SndInitSong(a)` `$4176`, `SndUpdate` `$41B7`, `SndInitHardware` `$46A4`. `SndStartSfx` follows at `$400A` and is called directly.

**Game side (bank 0).** Each wrapper saves the current bank (read from `[$4000]`, as every bank starts with its own number), maps bank `$0C`, calls the driver and maps the old bank back.

| Address | Does | Calls |
|---|---|---|
| `$1E29` | enables SRAM, `SndUpdate`, disables SRAM | 3 call sites |
| `$1E43` | starts song `b`: `SndInitHardware`, `SndInitSong`, NR10 = 0, then jumps to `$58B3` in bank `$0C` (NR30 = `$80`, NR52 = NR50 = NR51 = `$FF`), which returns through `$1E7D` | 7 |
| `$1E6A` / `$1E85` / `$1E97` | `SndStartSfx(a)` on channel 1 / 2 / 4 | 16 / 8 / 9 |
| `$1E69` / `$1E92` / `$1E96` | the same with `a` = 0 (stop the SFX) | |
| `$1E8A` | stop everything: song 0, then SFX 0 on channels 1, 2 and 4 | 12 |

There is no SFX wrapper for channel 3. These call sites were found by reading the code; the game was not run.

`SndInitHardware` (`$46A4`): NR52 = NR51 = NR10 = 0, NR30 = `$80`, NR50 = `$FF`, then loads wave 1 (`SndLoadWave` with `a` = `$10`) and sets NR30 = `$80` again.

## 2. Songs in SRAM

When a level starts, the bank-0 code at `$08C8` reads the level's music block number (`[$C463]`). The block number indexes `TblLevelMusic` at `$092F` in bank 0, which has 14 rows of 3 bytes (low address, high address, bank). The code copies **`$4B7` bytes** from that address to SRAM `$A000` with SRAM enabled, and then starts the song number in `[$C19F]` (`$1E43`).

The level table in bank `$0C` (`$5D8A`, 74 levels, column-major, `$4A` bytes per column) gives both numbers: column 4 is the block and column 8 the song. Every block is used with exactly one SRAM song, although a level can also start a ROM song (10, 16 or 21) instead of its block's song:

| Block | Source | Song | Size | Block | Source | Song | Size |
|---|---|---|---|---|---|---|---|
| 0 | `$12:428B` | 17 | `$289` | 8 | `$09:765D` | 12 | `$25E` |
| 1 | `$0C:71D9` | 3 | `$3F8` | 9 | `$0C:78AD` | 6 | `$2AE` |
| 2 | `$0C:75D1` | 4 | `$2DC` | 10 | `$09:78BB` | 11 | `$1CD` |
| 3 | `$03:6308` | 20 | `$27C` | 11 | `$12:4001` | 13 | `$28A` |
| 4 | `$0C:7B5B` | 5 | `$320` | 12 | `$12:4514` | 14 | `$20D` |
| 5, 6 | bank 0, `$0000` | (10, 21) | | 13 | `$09:74BE` | 19 | `$19F` |
| 7 | `$03:608C` | 7 | `$27C` | | | | |

- Blocks 5 and 6 are null rows: the code still copies `$4B7` bytes from `$0000`, but the levels that use them play ROM songs 10 and 21.
- In each bank the songs lie **back to back** (`$12`: 13, 17, 14; `$03`: 7, 20; `$09`: 19, 12, 11; `$0C`: 3, 4, 6, 5). The largest song is `$3F8` bytes, so the fixed `$4B7`-byte copy always takes in the start of the next song or other bytes as well. Nothing reads them.
- All pointers in these songs (channel starts in `TblSong`, jumps, calls) are SRAM addresses (`$A000–$A3F7`). Every song's channel 1 starts at `$A000`. No SRAM song refers to ROM data.
- In the disassembly each song is a `LOAD … SRAM[$A000]` block inside its ROM section, so its labels have the SRAM addresses. The SRAM bank number given to each `LOAD` (0–11) only keeps the copies apart for the linker.

## 3. Notes and lengths

| Byte | Meaning |
|---|---|
| `$81–$BC` | note C2–B6 (`TblPeriod` entry *byte* − `$80`) |
| `$BD–$C0` | period 0 (`$C0` is used on channel 4 of songs 14 and 15: NR43 = 0) |
| `$C1–$CF` | channel 4 noise presets `NOISE_1`–`NOISE_15`: NR43 = the entry's low byte, NR44 bits 0–2 = its high byte (0) |
| `$80` | rest: volume 0 (NRx2 bit 3 is cleared, so the DAC is switched off), registers written with a trigger |
| `$D0–$FF` | dictionary pairs 0–47 |
| `$50–$7F` | dictionary pairs 48–95 |

- **The length byte** follows a note or rest only while `CH_FIX_LEN` is 0. Lengths count ticks. `snd_length n` and the `snd_length_1/2/4/6/8` commands set a fixed length; `snd_length_off` returns to length bytes.
- **Dictionary notes never take a length byte.** `TblNoteDict` (`$45E4`) has 96 pairs of (length, note). The pair is read as note at `$45E5 + 2n`, length at `$45E4 + 2n`. The note is transposed like a normal note. The lengths are 1–16; for example, pair 9 is (4, C4) and pair 63 is (12, F4). The disassembly writes them as `dnote n` with the pair in a comment.
- **Every note** sets the frequency registers from `TblPeriod` (`$4544`) after adding `CH_TRANSPOSE`, keeps NRx4 bit 6 (length enable), copies `CH_VOL_SET` to `CH_VOL`, and restarts the vibrato's half period. If no SFX is playing on the channel, the four registers are written with a trigger. NRx2 is written as `(CH_NRX2 & $0F) | CH_VOL`, so the envelope's volume nibble always comes from `CH_VOL`.

## 4. Commands (`DKL_macros.inc`)

`snd_`*name*. Addresses (`w`) are little-endian except for `snd_jump`.

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | stops the channel: NRx2 = 0 with a trigger |
| `$01` | `snd_jump` | address (**big-endian**) | used once (song 13, channel 1) |
| `$02` | `snd_jump_back` | r | goes back to (address of *r*) + *r* − 256: up to 256 bytes back. All the other song loops (72) use it |
| `$03` | `snd_duty_env_len` | NRx1, NRx2, x | `CH_VOL_SET` = NRx2 & `$F0`; `CH_FREQ_HI` = x & `$40` (length enable) |
| `$04` | `snd_call` | n, w | runs the subroutine *n* times (§5) |
| `$05–$0B` | `snd_call_1/2/3/4/6/8/16` | w | the same with a fixed count |
| `$0C` | `snd_ret` | | |
| `$0D` | `snd_length` | n | fixed length *n* (0 = length bytes) |
| `$0E–$12` | `snd_length_1/2/4/6/8` | | |
| `$13` | `snd_length_off` | | length bytes after notes |
| `$14` | `snd_vibrato` | len, speed, step | §6 |
| `$15` | `snd_vibrato_off` | | |
| `$16` / `$17` | `snd_transpose_0` / `_12` | | `CH_TRANSPOSE` = 0 / 12 |
| `$18` / `$19` | `snd_transpose` / `_add` | s | set / add |
| `$1A–$1D` | `snd_transpose_up2` / `down2` / `up5` / `down5` | | add 2, −2, 5, −5 |
| `$1E` | `snd_vibrato_delay` | len, speed, step, delay | as `$14`; the first step waits *delay* frames |
| `$1F–$25` | `snd_vol_1` … `snd_vol_7` | | `CH_VOL_SET` = `$10`–`$70` |
| `$26` / `$27` / `$28` | `snd_duty12_env` / `25` / `50` | NRx2 | NRx1 = `$00` / `$40` / `$80` |
| `$29` | `snd_duty_env` | NRx1, NRx2 | |
| `$2A` | `snd_jsub` | w | jumps and saves the return address in `CH_JSUB_RET` (one level, no count) |
| `$2B` | `snd_ret_length_off` | | `snd_length_off` + `snd_ret` |
| `$2C` | `snd_wave` | offset | loads 16 bytes from `TblWave` + offset (§7) |
| `$2D` | `snd_env` | NRx2 | also sets `CH_VOL_SET` |
| `$2E–$3B` | `snd_env_23` … `snd_env_22` | | fixed NRx2: `$23 $51 $71 $61 $37 $38 $53 $67 $A1 $58 $68 $32 $33 $22` |
| `$3C` | `snd_duty` | NRx1 | |
| `$3D` | `snd_jret` | | returns from `snd_jsub` |
| `$3E` | `snd_loop` | n | loop start: the body runs *n* times |
| `$3F` / `$40` / `$41` | `snd_loop_2` / `3` / `4` | | |
| `$42` | `snd_loop_end` | | |
| `$43` | `snd_ret_transpose_0` | | `snd_transpose_0` + `snd_ret` |
| `$44` | `snd_jsub2` | w | a second jump-and-return slot, `CH_JSUB2_RET` |
| `$45` | `snd_jret2` | | |
| `$46` | `snd_jret2_length_off` | | `snd_length_off` + `snd_jret2` |
| `$47` | `snd_jret2_transpose_0` | | `snd_transpose_0` + `snd_jret2` |
| `$48` | `snd_duty_env40` | NRx1 | NRx2 = `$40`, `CH_VOL_SET` = `$40`, `CH_FREQ_HI` = `$40` |

- The command table (`TblMusCmd`, `$480A`) has exactly 73 entries; `TblSfx` follows straight after it. Bytes `$49–$4F` would read SFX pointers as handlers.
- **Every command is used** somewhere in the ROM and SRAM songs together. In the ROM songs alone, `$01`, `$0A`, `$0E`, `$0F`, `$11`, `$1B`, `$1F`, `$29`, `$2E`, `$35`, `$37`, `$38`, `$3B`, `$43` and `$47` do not appear.

## 5. Calls, jumps and loops

- **`snd_call n, address`** pushes a 5-byte entry (count, return pointer, start address) on the channel's call stack. Each `snd_ret` decrements the count. While it is nonzero, the subroutine starts again; at zero the entry is popped and the channel goes on after the call. `CH_STACK` (`$18`) holds the offset of the top entry. Entries start at `$05`, so the fourth entry (`$14–$18`) would overlap `CH_STACK`: **3 nested calls** is the safe limit.
- **`snd_jsub` / `snd_jsub2`** are two independent one-level "go there, then come back" slots without a count. Both are used a lot (`snd_jsub2` 369 times, `snd_jsub` 126 times).
- **`snd_loop n` … `snd_loop_end`**: one loop counter per channel (`CH_LOOP_COUNT`, start in `CH_LOOP_PTR`), so loops cannot nest.
- `END` pops the return address to `MusReadLoop` off the CPU stack, stores the pointer, and silences the channel (`SilenceChannel`).

## 6. Effects, tempo and priority

- **`MusUpdate`** (`$4215`) checks `wSndTick` first. On a **tick** it only counts the note down (`ret nz`). On frames **without** a tick it runs the vibrato and (if no SFX plays) rewrites the registers without a trigger. So effects run on the frames *between* ticks, and their speed depends on the tempo.
- **Vibrato** (`snd_vibrato len, speed, step`): every *speed* frames, *step* (signed) is added to the period; after *len* steps the step is negated. The first half period after each note is (*len* + 1) / 2 steps, so the pitch swings around the note. The changed frequency registers are written without a trigger (mask bits 2 and 3).
- **SFX** (`SfxUpdate`, `$4031`) run after the music on the same channel. They have their own speed accumulator and slide and vibrato (§8). `SndUpdate` then writes the registers set in each channel's `CH_REG_MASK`, ORing `CH_TRIGGER` into NRx4. If channel 1 has no SFX, NR10 = `wSndSweep`, which is always 0 in this version.
- When an SFX ends, it silences the channel. The music on that channel is heard again only from its next note.

## 7. Waves

`TblWave` (`$46F5`) has 9 waves of 16 bytes. `snd_wave` takes a byte offset (16 × wave). The data uses waves 1, 2, 6, 7 and 8, and also two offsets past the table:

- `snd_wave $A0` (songs 8 and 20) reads `$4795–$47A4`, which is part of SFX 7, and `snd_wave $E0` (song 20) reads `$47D5–$47E4`, which is part of the rising run of notes in SFX 1. These SFX bytes are used as wave shapes.
- **Song 0 is the last byte of wave 7.** All four channel pointers of song 0 point to `$4774`, the final `$00` of wave 7, which reads as `snd_end` (`SndSeq_Empty`).

## 8. Sound effects

`SndStartSfx` (`$400A`, `b` = channel page, `a` = number) stores `a` in `CH_SFX_ON` and uses `a & $FE` as a byte offset into `TblSfx` (`$489C`, 38 entries), so bit 0 is only a flag. On channel 1 it also sets NR10 = 0. An SFX starts with a 3-byte **header**: speed, then (fixed length | duty), then the envelope:

```
Sfx00:
	sfx_header $80, $88, $1F	; speed $80, duty $80, fixed length 8, NRx2 $1F
	note NOISE_6
	sfx_end
```

| Code | Name | Args |
|---|---|---|
| `≥$80` | note / rest | length byte unless a fixed length is set |
| `$00` | `sfx_end` | `CH_SFX_ON` = 0, silences the channel |
| `$02` | `sfx_len_duty_env` | (fixed length in bits 0–5 \| duty in bits 6–7), NRx2; NR44 bit 6 is cleared |
| `$04` | `sfx_vibrato` | len, step (stored negated), first delay, speed |
| `$06` | `sfx_slide` | delay, speed − 1, count, step, reversed steps |
| `$08` | `sfx_sweep` | NR10 |

- **Every SFX command costs a frame**: `SfxCmd_Next` stores the pointer and returns, setting the length to 1 and moving the accumulator back so that the next frame is a tick.
- The slide adds *step* to the period every *speed* frames, *count* times (the first *reversed* steps negated). It masks the frequency high byte with `$07`, which clears the length-enable bit.
- SFX notes use the same `TblPeriod`, and there are no dictionary notes: every byte from `$80` up is a note (the data goes up to `$CE`).
- SFX 1, 6 and 7 are stored at `$4785–$47F7`, in front of the tables. The others are at `$48E8–$4B16`.

## 9. RAM (`DKL_ram.inc`)

| Address | Name |
|---|---|
| `$CA04` / `$CA05` / `$CA06` | `wSndTempoAcc` / `wSndTempo` / `wSndTick` (bit 7) |
| `$CA07` | `wSndSweep` (set to 0 by `SndInitSong` and never changed) |
| `$C200–$C5FF` | `wSndCh1`–`wSndCh4` |

| Offset | Field | Offset | Field |
|---|---|---|---|
| `$05–$17` | call stack (5-byte entries) | `$2D` | `CH_SFX_ON` |
| `$18` | `CH_STACK` | `$2E` / `$2F` / `$30` / `$31` | SFX speed / accumulator / length / fixed length |
| `$19` / `$1A` / `$1B` | `CH_MUS_ON` / `CH_MUS_LEN` / `CH_MUS_PTR` | `$32` / `$33` / `$34` | SFX volume / volume set / pointer |
| `$1D–$20` | `CH_NRX1`, `CH_NRX2`, `CH_FREQ_LO`, `CH_FREQ_HI` | `$36–$3B` | SFX slide |
| `$21` | `CH_FIX_LEN` | `$3C–$40` | SFX vibrato |
| `$22` | `CH_TRANSPOSE` | `$41–$44` | SFX NRx1–NRx4 image |
| `$23` | cleared by `SndInitSong`, not used | `$45` | `CH_REG_MASK` |
| `$24` / `$25` | `CH_VOL` / `CH_VOL_SET` | `$46–$49` / `$4A` | output NRx1–NRx4 / `CH_TRIGGER` |
| `$26–$2A` | vibrato: length, timer, speed, step, count | `$4B` / `$4C` | `CH_LOOP_COUNT` / `CH_LOOP_PTR` |
| `$2B` / `$2C` | vibrato delay / first step (written, never read) | `$4E` / `$50` | `CH_JSUB2_RET` / `CH_JSUB_RET` |

`SndInitSong` sets, for each channel: pointer, `CH_STACK` = 0, `CH_MUS_ON` = `CH_MUS_LEN` = 1, and clears `$21–$26` (fixed length, transposition, volumes and vibrato). It does not touch the SFX fields.

## 10. Tables and data (bank `$0C`)

| Address | Content |
|---|---|
| `$4000` | `$0C` (bank number) |
| `$4001–$4543` | code. `GetPanMask` (`$432B`) and `TblPanMask` (`$433A`) are never used (left over from a version with panning; *DKL2* has the panning commands) |
| `$4544` | `TblPeriod` (80 words, `$80–$CF`) |
| `$45E4` | `TblNoteDict` (96 × 2 bytes) |
| `$46A4–$46F4` | `SndInitHardware`, `SndLoadWave` |
| `$46F5` | `TblWave` (9 × 16); `$4774` = song 0 |
| `$4785–$47F7` | SFX 7, 6, 1; `$47F8–$47FF` zeros |
| `$4800` | `TblSfxCmd` (5 words) |
| `$480A` | `TblMusCmd` (73 words) |
| `$489C` | `TblSfx` (38 words); SFX data `$48E8–$4B16` |
| `$4B17` | `TblSongTempo` (22 bytes) |
| `$4B2D` | `TblSong` (22 × 4 words) |
| `$4BDD–$58B2` | ROM songs 1, 8, 9, 10, 15, 16, 18, 21 |
| `$58B3–$58C1` | end of the bank-0 song start routine |

| Song | Tempo | Where | Song | Tempo | Where |
|---|---|---|---|---|---|
| 0 | `$60` | empty (`$4774`) | 11 | `$80` | SRAM, block 10 |
| 1 | `$BA` | ROM | 12 | `$A0` | SRAM, block 8 |
| 2 | `$C0` | **null** (all four pointers `$0000`) | 13 | `$8D` | SRAM, block 11 |
| 3 | `$80` | SRAM, block 1 | 14 | `$CC` | SRAM, block 12 |
| 4 | `$A0` | SRAM, block 2 | 15 | `$C0` | ROM |
| 5 | `$80` | SRAM, block 4 | 16 | `$97` | ROM |
| 6 | `$BA` | SRAM, block 9 | 17 | `$58` | SRAM, block 0 |
| 7 | `$58` | SRAM, block 7 | 18 | `$97` | ROM |
| 8 | `$D0` | ROM, ends | 19 | `$C0` | SRAM, block 13 |
| 9 | `$E0` | ROM, ends | 20 | `$BA` | SRAM, block 3 |
| 10 | `$EA` | ROM | 21 | `$80` | ROM |

- Songs 8 and 9 end with `snd_end` on all channels. All the others loop (with `snd_jump_back`, apart from one `snd_jump`). Song 2 would play bank-0 code as music.
- **Style.** Heavy use of dictionary notes (525 in ROM songs, 1,105 in SRAM songs), of `snd_jsub2`/`snd_jsub`, of the ready-made envelope commands, and of fixed lengths mixed with length bytes.
- **Every byte is accounted for.** There are no unreferenced sequences, and there is no unreachable `snd_end` (unlike *DKL2*).
