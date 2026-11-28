# Hook — Sound Driver (Ocean engine, RoboCop 2 code with RoboCop command codes)

Disassembly and documentation of the sound driver and data in *Hook (E) [!].gb*. The engine is described in [RoboCop2_SoundDriver.md](RoboCop2_SoundDriver.md); this page covers what differs. Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 |
| Sound code and data | bank 2 `$4000–$6174` (8,565 bytes): code `$4000–$459E`, data `$459F–$6174`. Other game data follows |
| Disassembly | `rgbds\Hook_sound.asm` (+ `Hook_ram.inc`, `ocean_v1.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **A mix of the two RoboCop versions.**
  - From **RoboCop 2:** the code layout (same routine addresses `$4000–$40E5`), the fixed `KillAllSound`, and the 2-byte clear in `InitTune`.
  - From **RoboCop:** the command codes (`$80–$AE`, `ocean_v1.inc`) and the 8-bit sequence lookup (at most 128 sequences).
- **Two additions of its own:**
  - a **frame-cycle counter** at `$C2C7`, stepped by `MzRefresh` and read by the game (§2.1);
  - a **much shallower vibrato**: both vibrato set-ups shift twice per loop step instead of once (§2.2).
- **The data is 9 tunes, 31 SFX and 120 sequence-table entries.** Entries 115–119 point at the end of the data and are not sequences. Every tune starts ch1, ch2 and ch3 with the hardware set-up sequence (87).

---

## 1. Interface

The routines are at RoboCop 2's addresses in bank 2: `KillAllSound` `$4000`, `KillTune` `$4010`, `KillSfx` `$402C`, `InitTune(a)` `$403C`, `InitSfx(a)` `$4096` (from 0), `MzRefresh` `$40E5`. `$4095` and `$40E4` are `END` bytes ($86).

**Game side (bank 0).** The wrappers are RoboCop 2's, at other addresses:

| Address | Routine |
|---|---|
| `$3682` | per-frame update: map bank 2; if bit 7 of `$C1A3` is clear, `InitSfx([$C1A3])`; set `$C1A3` = $FF; `MzRefresh`; restore the bank from `$C08D` |
| `$36A1` | start a tune: return if it equals `$CB1A`; otherwise store it (also in `$CB19`), `KillTune`, `InitTune` |
| `$36BA` | `KillTune`, `$CB1A` = $FF |
| `$36C9` | `KillAllSound`, `$CB1A` = `$C1A4` = $FF |

Seen in PyBoy, `InitTune` is called with 8 at boot, then with 2, 5 and 4 as the game goes on.

## 2. Code differences from RoboCop 2

| | Hook | RoboCop 2 |
|---|---|---|
| Command codes | `$80–$AE` (RoboCop's) | `$C0–$EE` |
| Note test, list reader, dispatch | `cp CMD_JUMP` / `cp CMD_LOOP` etc., as RoboCop | |
| Sequence lookup | 8-bit, as RoboCop | 16-bit |
| `MzRefresh` | steps `wMzFrameCycle` first (§2.1) | – |
| Vibrato divide | two shifts per step (§2.2) | one |

### 2.1 Frame-cycle counter (`wMzFrameCycle`, `$C2C7`)

`MzRefresh` starts with:

```
	ld hl,wMzFrameCycle
	dec [hl]
	jr nz,.next	; jumps to the next instruction either way
.next:
	ld a,[hl]
	cp $05
	jr c,.done
	ld [hl],$05
.done:
```

- The `jr nz` is a no-op, so the effect is: decrement, and if the result is 5 or more (including $FF after 0), set it to 5.
- The counter therefore runs **5, 4, 3, 2, 1, 0, 5, …**, a 6-frame cycle.
- The driver does not read it. The game reads it in bank 1 (`$41A4`, `$4281`, `$42FD`) and also writes it (`$40AB`, `$42E0`).

### 2.2 Vibrato depth

In the `VIBON` set-up (in `MzNote` and again where a glide or effect hands over to vibrato in `MzFrame`), RoboCop 2 divides Δ = period(note + t) − period(note) with:

```
	sla c		; c = 2l
.loop:	sra d
	rra		; Δ /= 2
	srl c
	jr nc,.loop
```

For *l* = 2^k this shifts k + 2 times, giving the delta Δ / (4*l*). Hook has a second `sra d` / `rra` inside the loop, so it shifts 2(k + 2) times:

| *l* | RoboCop 2 delta | Hook delta |
|---|---|---|
| 1 | Δ/4 | Δ/16 |
| 2 | Δ/8 | Δ/64 |
| 4 | Δ/16 | Δ/256 |

In general Hook's delta is Δ / (16*l*²). The swing (delta × *l*) is Δ/(16*l*) instead of Δ/4, so Hook's vibrato is 4× shallower at *l* = 1 and gets shallower still as *l* grows. Most of the game's `VIBON`s use *l* = 2 or 3.

## 3. RAM

| Address | Name |
|---|---|
| $C2C0–$C2C1 | `wMzUnused` (cleared by `InitTune`) |
| $C2C2 | `wMzPlaying` |
| $C2C3 | `wMzSP` (w) |
| $C2C5 | `wMzWavePtr` (w) |
| $C2C7 | `wMzFrameCycle` |
| $C296 / $C396 / $C496 / $C596 | `wMzChannel1–4` (256 bytes apart) |
| $C696 / $C796 / $C896 / $C996 | `wFxChannel1–4` |

## 4. Tables

| Address | Table |
|---|---|
| `$41D6` | `TblMzCmd` (22 words) |
| `$459F` | `TblMzFrq` (identical to RoboCop 2's) |
| `$4661` | `TblMzDrum` (19) |
| `$49D7` | `TblMzArp` (32) |
| `$4AF9` | `TblFxList` (31 × 4 words) |
| `$4DD5` | `TblMzTune` (9 × 4 words) |
| `$4E1D` | `TblMzSeq` (120 words) |
| `$4F0D–$6174` | lists and sequences |

## 5. Data

- **Tunes.** Rows 0–2 and 4–8 loop; row 3 ends. Every row's ch1, ch2 and ch3 lists start with sequence 87, the hardware set-up (`POKE` NR52, NR30, NR10, NR51, NR50).
- **SFX** use ch2 (18) and ch4 (13); SFX 21 and 29 also use ch1. No SFX uses ch3.
- **Sequence-table entries 115–119** all point at `$6175`, the first byte after the sound data. They are not sequences; the disassembly ends with a `Seq115:` label there.
- **Unused sequences:** 32, 61, 74 and 106.
- **Unreferenced sequence at `$4BFE`** (`Orphan4BFE`), among the SFX sequences: `ENV $F1`, `DUTY $80`, `SWEEP $00,$66,$0A,C3,10`, `REST 1`, `END`. It looks like an SFX that lost its table entry.
- **Arpeggio 28** (`2,6,24,12,0,0,0,0`) has no `$80`, so it runs on into arpeggio 29. No `ARPON 28` is used.
- **Commands not used:** `ARPOFF`, `TIE`, `TMP_WAVE` and `OLD_WAVE`.
