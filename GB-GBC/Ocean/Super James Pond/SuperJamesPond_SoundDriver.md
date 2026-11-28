# Super James Pond — Sound Driver (Ocean engine, Hook code with per-tune sequence tables)

Disassembly and documentation of the sound driver and data in *Super James Pond (E) [!].gb*. The driver is *Hook*'s ([Hook_SoundDriver.md](Hook_SoundDriver.md)), which is RoboCop 2's code with RoboCop's command codes ([RoboCop2_SoundDriver.md](RoboCop2_SoundDriver.md)). This page covers what differs from *Hook*. Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 |
| Sound code and data | bank 7 `$4000–$6C8B` (11,404 bytes): code `$4000–$45B2`, data `$45B3–$6C8B`. An unreferenced 4 KB copy of older sound data follows (§5) |
| Disassembly | `rgbds\SuperJamesPond_sound.asm` (+ `SuperJamesPond_ram.inc`, `ocean_v1.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **Hook's driver, with three changes:**
  - a **jump table** at `$4000`, in Parasol Stars' order (§1);
  - **each tune has its own sequence table.** `InitTune` stores the tune number in `wMzTune`, and the list reader looks sequence numbers up in `TblMzTuneSeq[wMzTune]` (§2.1);
  - Hook's **frame-cycle counter is gone.**
- **Unchanged from Hook:** the command codes (`$80–$AE`, `ocean_v1.inc`), the 8-bit sequence lookup, the shallow vibrato and all 22 handlers.
- **The period table is Parasol Stars'** (with the extra high bits from octave 2 up, [ParasolStars_SoundDriver.md §3](ParasolStars_SoundDriver.md)), not Hook's.
- **The data is 8 tunes, 11 SFX, two sequence tables (118 and 80 entries), 18 drums and 6 arpeggios.** Tunes 0–5 use table A, tunes 6 and 7 table B.

---

## 1. Interface

The jump table at `$4000` has Parasol Stars' order:

| Vector | Routine |
|---|---|
| `$4000` | `KillAllSound` `$4012` |
| `$4003` | `KillTune` `$4022` |
| `$4006` | `KillSfx` `$403E` |
| `$4009` | `InitTune(a)` `$404E` |
| `$400C` | `InitSfx(a)` `$40AB` (from 0) |
| `$400F` | `MzRefresh` `$40FD` |

`$40AA` (`DummyMzSeq`) and `$40FC` (`DummyFxLst`) are `END` bytes ($86).

**Game side (bank 0).** The game calls the vectors, with bank 7 mapped through `$2004` (MBC1 ROM bank register):

| Address | Routine |
|---|---|
| `$0153` | call the vector in HL with A = B, then map bank 1 back. Used with HL = `$4000` (`KillAllSound`) |
| `$0164` | per-frame update (ends with `ei`): map bank 7; if `$C11C` ≠ $FF, `InitSfx([$C11C])` and `$C11C` = $FF; if `$C150` ≠ $FF, `InitTune([$C150])` and `$C150` = $FF; `MzRefresh`; map bank 1 |

So tunes and SFX are requested by writing their numbers to `$C150` and `$C11C`, and started at the next frame. The code writes tune numbers 0, 2, 3, 4 and 5 as constants, and one more (`$035E`) from a byte in a data table. These call sites were found by reading the code; the game was not run.

## 2. Code differences from Hook

| | Super James Pond | Hook |
|---|---|---|
| Entry | 6-vector jump table | direct |
| `InitTune` | also `wMzTune` = A | – |
| `InitSfx` | also `wMzSfx` = A (never read) | – |
| Sequence lookup | `TblMzTuneSeq[wMzTune]` + 2*n* (§2.1) | `TblMzSeq` + 2*n* |
| `MzRefresh` | – | steps `wMzFrameCycle` first |
| Period table | Parasol Stars' | RoboCop 2's |

Everything else (`KillAllSound` calling `KillSfx` and `KillTune`, the 2-byte clear of `wMzUnused` in `InitTune`, `Mz60Hz`, the list reader, the handlers, the vibrato) is Hook's code at new addresses.

### 2.1 Per-tune sequence tables

At the end of `MzCmdEnd`, a sequence number *n* read from a list is looked up like this:

```
	add a,a			; 2n (the carry is lost: n < 128)
	ld e,a
	ld a,[wMzTune]
	add a,a
	add a,LOW(TblMzTuneSeq)
	ld l,a
	ld a,HIGH(TblMzTuneSeq)
	adc a,$00
	ld h,a
	ld a,[hli]		; HL = TblMzTuneSeq[wMzTune]
	ld h,[hl]
	ld l,a
	ld a,e
	add a,l			; HL += 2n
	...
```

- `TblMzTuneSeq` (`$4B2B`) has 11 entries. Tunes 0–5 point at `TblMzSeqA` (`$4B41`, 118 entries), tunes 6 and 7 at `TblMzSeqB` (`$4C2D`, 80 entries). Entries 8–10 also point at table B; there are no tunes 8–10.
- So the same list byte means a different sequence in tunes 6–7 than in tunes 0–5. The disassembly names the sequences `SeqA000…` and `SeqB000…` after their table. The two tables share no sequence. In table A, entries 46 and 47 point at the same sequence.
- The index is still 8-bit (`add a,a` drops the carry), as in Hook, so a table can have at most 128 entries.
- SFX never read a list (their `END` reads `DummyFxLst`), so `wMzTune` doesn't affect them.

## 3. RAM

| Address | Name |
|---|---|
| $C597–$C598 | `wMzUnused` (cleared by `InitTune`) |
| $C599 | `wMzTune` |
| $C59A | `wMzSfx` (written, never read) |
| $C59B | `wMzPlaying` |
| $C59C | `wMzSP` (w) |
| $C59E | `wMzWavePtr` (w) |
| $C622 / $C6CE / $C77A / $C826 | `wMzChannel1–4` (172 bytes apart, as in RoboCop 2 and Parasol Stars) |
| $C8D2 / $C97E / $CA2A / $CAD6 | `wFxChannel1–4` |

The channel block fields are RoboCop 2's (`ocean_sound.inc`).

## 4. Tables

| Address | Table |
|---|---|
| `$41E1` | `TblMzCmd` (22 words) |
| `$45B3` | `TblMzFrq` (97 words, identical to Parasol Stars') |
| `$4675` | `TblMzDrum` (18) |
| `$4981` | `TblMzArp` (6) |
| `$49AD` | `TblFxList` (11 × 4 words) |
| `$4AEB` | `TblMzTune` (8 × 4 words) |
| `$4B2B` | `TblMzTuneSeq` (11 words) |
| `$4B41` | `TblMzSeqA` (118 words) |
| `$4C2D` | `TblMzSeqB` (80 words) |
| `$4CCD–$6C8B` | lists and sequences |

## 5. Data

| Row | Lists | Sequence table |
|---|---|---|
| 0, 1, 5 | loop | A |
| 2, 3, 4 | end (jingles: one sequence on ch1–ch3; ch4 plays only the set-up sequence, plus one more in tune 2) | A |
| 6, 7 | loop | B |

- **Hardware set-up.** `SeqA021`, `SeqB001` and `SeqB034` each `POKE` NR52, NR30, NR10, NR51 and NR50; every tune starts at least one channel with one of them (tune 0: ch1–ch3; tunes 1 and 7: ch3; tunes 5 and 6: ch1; jingles 2–4: ch4).
- **Style.** As in Parasol Stars: a `TRANS` before most list entries (258) and `LENGTH` before notes (903 `LENGTH`s, 10 `MANUAL`s).
- **SFX** use ch1 (3), ch2 (5) and ch4 (3), one channel each. No SFX uses ch3.
- **Unused sequences in table A:** 6, 7, 8, 62, 66, 70, 74, 78, 82, 86, 90, 102, 110 and 114. Every table B entry is used.
- **Commands not used:** `TIE`, `TMP_WAVE`, `OLD_WAVE` and `SWEEP`. `LOOP` is used 3 times.
- **Leftover data after the driver.** `$6C8C–$7C8B` (exactly `$1000` bytes) is not referenced. It is sound data in this driver's format, lists and sequences, whose list `JUMP`s point inside the block itself (e.g. the list at `$6EDF` jumps to `$6EDF`). Its last 11 bytes are the same as the last 11 bytes of the real data (`$6C81–$6C8B`). It looks like the tail of an older, 4 KB longer build of this bank that was never cleared. `$7C8C–$7FFF` is random filler.
