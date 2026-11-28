# RoboCop — Sound Driver (Ocean engine, first version)

Disassembly and documentation of the sound driver and data in *Robocopy (U) (V1.1).gb* (RoboCop (U) (V1.1)). The engine is described in [RoboCop2_SoundDriver.md](RoboCop2_SoundDriver.md); this page covers what differs. Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 64 KB, MBC1 |
| Sound code and data | bank 3 `$6600–$7FDB` (6,620 bytes): code `$6600–$6B84`, data `$6B85–$7FDB`, then $FF fill to `$7FFF` |
| Disassembly | `rgbds\RoboCop_sound.asm` (+ `RoboCop_ram.inc`, `ocean_v1.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **Command codes are even numbers from `$80`**, `$40` below RoboCop 2: LOOP `$80`, TRANS `$82`, JUMP `$84` … SWEEP `$AE`. The handlers are RoboCop 2's in the same order.
- **Sequence numbers are 7-bit.** The sequence lookup is 8-bit (`add a,a` / `add a,LOW(TblMzSeq)`), so lists can address at most 128 sequences. There are 57.
- **Two code differences from RoboCop 2:** `KillAllSound` calls into the middle of `KillTune` (§2), and `InitTune` does not clear the two bytes RoboCop 2 clears.
- **The data is 6 tunes, 17 SFX and 57 sequences.** It is the only one of the four games that uses all 22 commands, including `TIE`, `TMP_WAVE`, `OLD_WAVE` and `SWEEP`.

---

## 1. Interface

| Bank 3 | Routine |
|---|---|
| `$6600` | `KillAllSound` |
| `$6610` | `KillTune` |
| `$662C` | `KillSfx` |
| `$663C` | `InitTune(a)` (row 0 is a real tune) |
| `$668F` | `InitSfx(a)` (from 0) |
| `$66DE` | `MzRefresh` |

`$668E` (`DummyMzSeq`) and `$66DD` (`DummyFxLst`) are `END` bytes ($86).

**Game side.** Bank-0 stubs (`$0156`, `$015B`, `$0163`, `$0168`, `$016F`, `$0174`) load HL with the routine, map bank 3 and `jp hl`. The `InitTune` stub also stores the tune in `$FFA4`, and the `KillTune` stub clears it.

## 2. Code differences from RoboCop 2

| | RoboCop | RoboCop 2 |
|---|---|---|
| Command codes | `$80–$AE` | `$C0–$EE` |
| Note test in `MzReadSeq` | `cp CMD_JUMP` ($84): `$80` and `$82` inside a sequence count as notes | `cp CMD_LOOP` ($C0) |
| Sequence lookup | `add a,a` / `add a,LOW(TblMzSeq)` / `adc` (8-bit index) | 16-bit (`ld d,0` / `add hl,de` twice) |
| `KillAllSound` | `call KillTune+18`, then `call KillTune` | `call KillSfx`, then `call KillTune` |
| `InitTune` | ch4 by `jp InitMzChannel` | `call`, then clears `$D390–$D391` |

**The `KillAllSound` call.** `KillTune+18` (`$6622`) is in the middle of `KillTune`'s stores, 10 bytes before `KillSfx`. From there the bytes decode as `ld c,c / jp c,$77EA / jp c,$A5EA / jp c,$C9F1`. With carry clear they fall through into `KillSfx`. The only caller is the `$0156` stub, which reaches it with carry clear (from `xor a`), so it works. The disassembly writes the call as `call KillTune+18`. The address looks left over from an earlier layout in which `KillTune` was 10 bytes shorter.

Everything else in the code is RoboCop 2's, instruction for instruction.

## 3. RAM

| Address | Name |
|---|---|
| $DA03 | `wMzPlaying` |
| $DA04 | `wMzSP` (w) |
| $DA06 | `wMzWavePtr` (w) |
| $DA0C / $DA3A / $DA68 / $DA96 | `wMzChannel1–4` (46 bytes apart) |
| $DAC4 / $DAF2 / $DB20 / $DB4E | `wFxChannel1–4` |

## 4. Tables

| Address | Table |
|---|---|
| `$67C2` | `TblMzCmd` (22 words) |
| `$6B85` | `TblMzFrq` (identical to RoboCop 2's) |
| `$6C47` | `TblMzDrum` (16) |
| `$6F1B` | `TblMzArp` (22) |
| `$6FEB` | `TblFxList` (17 × 4 words) |
| `$7190` | `TblMzTune` (6 × 4 words) |
| `$71C0` | `TblMzSeq` (57 words) |
| `$7232–$7FDB` | sequence 12 first, then lists and sequences |

## 5. Data

- **Sequence 12 is the hardware set-up** (`POKE` NR52=$80, NR30=$80, NR10=0, NR51=$FF, NR50=$77, `END`). It is the first sequence in the data, and ch1 of every tune starts with it. Some tunes start other channels with it too. Sequence 0 is `REST 112`, `END`.
- **Tunes.** Rows 0, 1, 4 and 5 loop; rows 2 and 3 end. Seen in PyBoy, row 1 is playing 1,500 frames after boot (no input) with all four channels on.
- **SFX** use ch1 (10), ch2 (2), ch3 (3) and ch4 (6).
- **Unused sequences.**
  - Sequence 15, and 53 and 54 (two `SWEEP` sequences), are not used by any list.
  - Sequences 55 and 56 both point at `$7FDA`, the last two bytes before the $FF fill: `$70`, `$86`. As `MANUAL` data this would run into the fill, so it is written in `LENGTH` mode (note `$70`, `END`). Note `$70` is past the period table.
- `TIE` is used once (sequence 39).
