# RoboCop 2 — Sound Driver (Ocean engine, second version)

Disassembly and documentation of the sound driver and data in *Robocop 2 (U).gb*. This is the reference page for the **pre-Left Field** versions of the engine. *RoboCop* ([RoboCop_SoundDriver.md](RoboCop_SoundDriver.md)), *Hook* ([Hook_SoundDriver.md](Hook_SoundDriver.md)) and *Parasol Stars* ([ParasolStars_SoundDriver.md](ParasolStars_SoundDriver.md)) are described as differences from it. The Left Field version is documented in [BeautyAndTheBeast_SoundDriver.md](BeautyAndTheBeast_SoundDriver.md); the version comparison is in [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 |
| Sound code and data | bank 2 `$4000–$68D4` (10,453 bytes): code `$4000–$458A`, data `$458B–$68D4`. Graphics follow |
| Disassembly | `rgbds\RoboCop2_sound.asm` (+ `RoboCop2_ram.inc`, `ocean_v2.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **Same design as the Left Field driver.** There are 4 music and 4 SFX channels, SP-addressed 40-byte channel blocks, sequence lists with LOOP/TRANS/JUMP, and the same 22 command handlers in the same order. What the Left Field version added (EXIT, HWREGS, the click guard, shadow registers, the hardware init in `InitTune`/`InitSfx`) is absent.
- **Command codes are even numbers from `$C0`.** Lists use `$C0` LOOP and `$C2` TRANS. Sequences use `$C4` JUMP to `$EE` SWEEP.
- **The data is 8 tunes, 25 SFX and 132 sequences.** 22 of the sequences are not used by any tune list.
- **One drum list has no terminator.** Drum 13 (used only by SFX 21) runs on into drum 14's bytes (§6).

---

## 1. Interface

| Bank 2 | Routine | What it does |
|---|---|---|
| `$4000` | `KillAllSound` | `KillSfx`, `KillTune`, then NR30 = NR50 = NR51 = NR52 = 0 |
| `$4010` | `KillTune` | clears `MZ_STATUS` and `MZ_VOLUME` of the 4 music channels |
| `$402C` | `KillSfx` | clears `MZ_STATUS` of the 4 SFX channels |
| `$403C` | `InitTune(a)` | starts tune row *a*. Row 0 is a real tune. Also clears `$D390–$D391` |
| `$4096` | `InitSfx(a)` | starts SFX *a*, numbered from 0. No priority check |
| `$40E5` | `MzRefresh` | once per frame |

`$4095` (`DummyMzSeq`) and `$40E4` (`DummyFxLst`) are single `END` bytes ($C6).

**Game side (bank 0):**
- `$29CA` is the per-frame sound update. It maps bank 2, starts the SFX in `$C0AD` if its bit 7 is clear, sets `$C0AD` = $FF and calls `MzRefresh`. So at most one SFX request is taken per frame, and $FF means none.
- `$29F7` starts a tune. It returns if the tune equals `$D287`; otherwise it stores it, calls `KillTune`, then `InitTune`.
- `$2A15` is KillTune (it also sets `$D287` = $FF) and `$2A29` is KillAll.

## 2. Command codes

| Code | Name | Args | |
|---|---|---|---|
| `$00–$BF` | note / sequence number | ([len]) | in sequences a note (index into `TblMzFrq`); in lists a sequence number (index into `TblMzSeq`) |
| `$C0` | `LOOP` | n | lists only |
| `$C2` | `TRANS` | t | lists only |
| `$C4` | `JUMP` | lo, hi | lists and sequences |
| `$C6` | `END` | – | |
| `$C8` | `LENGTH` | l | |
| `$CA` | `MANUAL` | – | |
| `$CC` | `TIE` | – | |
| `$CE` | `REST` | [len] | |
| `$D0` | `GLION` | t, l | |
| `$D2` | `GLIOFF` | – | |
| `$D4` | `EFFON` | t, l | |
| `$D6` | `EFFOFF` | – | |
| `$D8` | `VIBON` | d, t, l | |
| `$DA` | `VIBOFF` | – | |
| `$DC` | `ARPON` | n | |
| `$DE` | `ARPOFF` | – | |
| `$E0` | `ENV` | v | |
| `$E2` | `DRUM` | n, [len] | |
| `$E4` | `POKE` | a, v | |
| `$E6` | `WAVE` | 16 bytes | |
| `$E8` | `TMP_WAVE` | 16 bytes | |
| `$EA` | `OLD_WAVE` | – | |
| `$EC` | `DUTY` | v | |
| `$EE` | `SWEEP` | hi, lo, l, n, [len] | |

[len] is present only in `MANUAL` mode. The meaning of each command is the same as in the Left Field driver ([BeautyAndTheBeast_SoundDriver.md §5](BeautyAndTheBeast_SoundDriver.md)), apart from the differences in §3.

**How bytes are told apart.**
- **In a sequence**, `MzReadSeq` treats any byte below `$C0` as a note. Anything from `$C0` up is dispatched through `TblMzCmd` at `$41C9`, indexed from `$C4`. A `$C0` or `$C2` inside a sequence would therefore jump through the two words before the table (code bytes). The data never does this.
- **In a list**, `MzCmdEnd` reads `$C0` LOOP, `$C2` TRANS and `$C4` JUMP. Bytes below `$C0` are sequence numbers, and **any other byte stops the channel**. The data ends non-looping lists with `END` ($C6).

## 3. Behaviour that differs from the Left Field driver

| | RoboCop 2 | Left Field |
|---|---|---|
| Channel on test | `MZ_STATUS` ≠ 0 | bit 7 |
| End of a list | `MZ_VOLUME` = 0 and `MZ_STATUS` = 0 at once. The refresh then writes NRx2 = 0 every frame, because the stopped music block keeps `MZ_VOLUME` = 0 | `EXIT` path, click guard |
| `REST` | `MZ_VOLUME` = 0 and a retrigger, always | skipped while the envelope is fading |
| End of a drum list | REST flag and `MZ_VOLUME` = 0 | click guard |
| `InitTune` / `InitSfx` | no hardware writes | NR52/30/10/51/50 init |
| ch3 refresh | NR32 = `MZ_VOLUME` (not masked); NR31 not written | `& $60`; NR31 = 0 |
| ch4 refresh | NR41 not written | NR41 = 0 |
| `wMzPlaying` | written, nothing else uses it | clears `wMzNumber` |

The hardware set-up is done by the data instead. **Sequence 110** is `POKE` NR52=$80, NR30=$80, NR10=0, NR51=$FF, NR50=$77, `END`. One channel of every tune starts with it: ch1 in rows 1, 2, 5 and 7, ch3 in rows 0, 3 and 4, ch2 in row 6.

## 4. Channel blocks and RAM

The block layout is the one in [BeautyAndTheBeast_SoundDriver.md §3](BeautyAndTheBeast_SoundDriver.md). The blocks are 172 bytes apart; the driver uses 40.

| Address | Name | |
|---|---|---|
| $D390–$D391 | `wMzUnused` | cleared by `InitTune`. Nothing else in the ROM reads or writes it |
| $D392 | `wMzPlaying` | written by `MzRefresh` and `Mz60Hz` |
| $D393 | `wMzSP` (w) | game SP during `MzRefresh` |
| $D395 | `wMzWavePtr` (w) | last `WAVE` address |
| $D419 / $D4C5 / $D571 / $D61D | `wMzChannel1–4` | |
| $D6C9 / $D775 / $D821 / $D8CD | `wFxChannel1–4` | |

## 5. Tables

| Address | Table |
|---|---|
| `$41C9` | `TblMzCmd` (22 words) |
| `$458B` | `TblMzFrq`: 95 periods C1–A#8, then `$0000` and `$00FF` (identical in RoboCop and Hook) |
| `$464D` | `TblMzDrum` (15) |
| `$49C0` | `TblMzArp` (46) |
| `$4C3E` | `TblFxList` (25 × 4 words, pointers straight to sequences) |
| `$4DF0` | `TblMzTune` (8 × 4 words) |
| `$4E30` | `TblMzSeq` (132 words) |
| `$4F38–$68D4` | lists and sequences, mixed |

### Tunes

- All 8 rows have four lists. Rows 0–6 loop (`JUMP`); row 7 ends (`END`).
- Seen in PyBoy, row 0 is playing 1,500 frames after boot (no input) with all four music channels on.

### Sequences not used by any list

Sequences 1–3, 7, 13, 14, 16, 17, 51, 73, 82, 90, 91, 93–95, 106 and 114–118. Each is still disassembled. For the ones that do not set `LENGTH` or `MANUAL` before their first event, the entry mode is unknown and they are parsed as `MANUAL` (each is marked in the source).

## 6. Data quirks

- **Drum 13 has no `$FF` terminator.** Its last pair is `$00,$FF`; the `$FF` is in the low-byte position, which the driver does not test. The drum reader therefore runs on into drum 14's bytes, one byte out of step. Drum 13 is used only by SFX 21 (`DRUM 13` with length 15), so the last few frames of that SFX play the misaligned values (including `$F1` as NR44, which has the trigger bit set).
- **SFX use ch1, ch2 and ch4 only** (7, 9 and 12 SFX). No SFX uses ch3.
- **Command use.** The data uses every command except `GLION`/`GLIOFF`, `TIE`, `TMP_WAVE`, `OLD_WAVE` and `SWEEP`.

## 7. Disassembly

`RoboCop2_sound.asm` is generated by `tools\ocean_dis.py` and then kept as source.

- **Code.** Labels follow the Left Field source names (`MzRefresh`, `Mz60Hz`, `MzReadSeq`, `MzCmd…`, `MzNote`, `MzFrame`, …). `ld hl,sp+n` is written with the field names (for example `sp+MZ_VOLUME+2` after a `push de`). Table addresses built with `add a,LOW(…)` / `adc a,HIGH(…)` use the labels.
- **Data.** Written with the macros in `ocean_sound.inc`: `mz_seq`, `mz_loop`, `mz_trans` in lists; `mz_note NOTE[, len]`, `mz_rest`, `mz_length`, `mz_vibon` etc. in sequences; `drum_vol` / `drum_step` / `drum_end`; `arp_end`. Notes use the source's names (`C1`…`B8`, `CS`, `DS`, …). The command codes come from `ocean_v2.inc`.
- **Labels.** `TuneNN_ChN`, `SeqNNN`, `FxNN_ChN`, `DrumNN`, `ArpNN`. A `.loop` label marks a list's `JUMP` target.
