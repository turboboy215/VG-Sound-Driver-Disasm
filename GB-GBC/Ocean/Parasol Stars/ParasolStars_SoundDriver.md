# Parasol Stars — Sound Driver (Ocean engine, renumbered commands)

Disassembly and documentation of the sound driver and data in *Parasol Stars (UE) [!].gb*. The code is RoboCop 2's ([RoboCop2_SoundDriver.md](RoboCop2_SoundDriver.md)) with a jump table in front and a different numbering of the commands. The period table is also different. Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 128 KB, MBC1 |
| Sound code and data | bank 6 `$4000–$691B` (10,524 bytes): code `$4000–$459F`, data `$45A0–$691B`. Four bytes (`$78,$CD,$8B,$61`) and then graphics follow |
| Disassembly | `rgbds\ParasolStars_sound.asm` (+ `ParasolStars_ram.inc`, `ocean_ps.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **New command numbering.** The codes are consecutive, `$E8–$FF`, instead of even numbers: LOOP `$E8`, TRANS `$E9`, JUMP `$EA`, END `$EB` … SWEEP `$FF`. The handlers and their order are RoboCop 2's. Notes and sequence numbers can go up to `$E7`.
- **A 6-entry jump table at `$4000`** in front of RoboCop 2's routines. The game calls the driver only through it.
- **The period table has extra high bits** in every octave from 2 up (§3). In octaves 2 and 3 they land in the trigger and length-enable bits of NRx4; in octaves 7 and 8 they corrupt the pitch.
- **Different data style.** The sequences set `LENGTH` before notes (865 `LENGTH`s, 11 `MANUAL`s) and every list entry carries its own `TRANS`. The hardware set-up `POKE`s are inside the first ch3 sequence of each tune rather than in a separate sequence.
- **The data is 7 tunes, 20 SFX and 139 sequences.**

---

## 1. Interface

| Bank 6 | Vector | Jumps to |
|---|---|---|
| `$4000` | `SndKillAllSound` | `KillAllSound` `$4012` |
| `$4003` | `SndKillTune` | `KillTune` `$4022` |
| `$4006` | `SndKillSfx` | `KillSfx` `$403E` |
| `$4009` | `SndInitTune` | `InitTune(a)` `$404E` (row 0 is a real tune) |
| `$400C` | `SndInitSfx` | `InitSfx(a)` `$40A8` (from 0) |
| `$400F` | `SndRefresh` | `MzRefresh` `$40F7` |

`$40A7` (`DummyMzSeq`) and `$40F6` (`DummyFxLst`) are `END` bytes ($EB).

**Game side (bank 0).** `$3C70` maps bank 6 (the bank goes to the mirror `$D8D7` and to `$2004`). The wrappers save the bank, map 6, call the vector and restore the bank:

| Address | Calls | Also |
|---|---|---|
| `$3C8D` | `SndKillAllSound` | sets `$D5BC` = $FF |
| `$3C9F` | `SndInitTune` | returns at once if `$D46A` ≠ 0; stores the tune in `$D5C2` |
| `$3CB6` | `SndRefresh` | |
| `$3CC3` | `SndInitSfx` | |

The game never calls `SndKillTune` or `SndKillSfx`. At boot (`$05A2`) it clears `$D900–$DFEF`, which covers all the driver's RAM. Seen in PyBoy, tune 0 starts 388 frames after boot.

## 2. Code differences from RoboCop 2

Apart from the jump table and addresses, the code differs only where the command numbers are used:

| | Parasol Stars | RoboCop 2 |
|---|---|---|
| Note test in `MzReadSeq` | `cp CMD_JUMP` ($EA): bytes below `$EA` are notes, so `$E8` and `$E9` inside a sequence would count as notes | `cp CMD_LOOP` ($C0) |
| Dispatch | `sub CMD_JUMP` / `add a,a` / `add a,LOW(TblMzCmd)` / `adc` | `add a,LOW(TblMzCmd-CMD_JUMP)` (codes are already even) |
| List reader | `cp CMD_LOOP` / `CMD_TRANS` / `CMD_JUMP` = $E8 / $E9 / $EA; bytes below `$E8` are sequence numbers | $C0 / $C2 / $C4 |
| Sequence lookup | `ld h,0` / `ld l,a` / `add hl,hl` / `ld de,TblMzSeq` / `add hl,de` (16-bit) | `ld d,0` / `add hl,de` twice (16-bit) |

### Command codes (`ocean_ps.inc`)

| Code | Name | Code | Name | Code | Name |
|---|---|---|---|---|---|
| `$E8` | `LOOP` (lists) | `$EF` | `REST` | `$F7` | `ARPOFF` |
| `$E9` | `TRANS` (lists) | `$F0` | `GLION` | `$F8` | `ENV` |
| `$EA` | `JUMP` | `$F1` | `GLIOFF` | `$F9` | `DRUM` |
| `$EB` | `END` | `$F2` | `EFFON` | `$FA` | `POKE` |
| `$EC` | `LENGTH` | `$F3` | `EFFOFF` | `$FB` | `WAVE` |
| `$ED` | `MANUAL` | `$F4` | `VIBON` | `$FC` | `TMP_WAVE` |
| `$EE` | `TIE` | `$F5` | `VIBOFF` | `$FD` | `OLD_WAVE` |
| | | `$F6` | `ARPON` | `$FE` | `DUTY` |
| | | | | `$FF` | `SWEEP` |

The arguments are the same as in RoboCop 2.

## 3. The period table

`TblMzFrq` (`$45A0`) has the same 97-word layout as RoboCop 2's (95 notes C1–A#8, then `$0000`, `$00FF`). Octave 1 is identical. **From octave 2 up, every entry has an extra bit 2^(17 − octave) set**, and most are also 1 lower:

| Octave | Extra | Example (C) | RoboCop 2 |
|---|---|---|---|
| 1 | – | `$002C` | `$002C` |
| 2 | `$8000` | `$8416` | `$0416` |
| 3 | `$4000` | `$460B` | `$060B` |
| 4 | `$2000` | `$2705` | `$0706` |
| 5 | `$1000` | `$1782` | `$0783` |
| 6 | `$0800` | `$0FC1` | `$07C2` |
| 7 | `$0400` | `$0BE0` | `$07E1` |
| 8 | `$0200` | `$09F0` | `$07F1` |

The extra value is 2^16 / 2^(octave − 1). That is what you get if 2048 − k/2^n is computed as ((−k) + 2048·2^n) / 2^n with −k held as an unsigned 16-bit number ($10000 − k) and the division done without discarding bit 16. The 1-lower entries fit rounding down in the same division. This explanation is a guess.

**What the driver does with these bits.** The period word's high byte goes to NRx4 (ch1, ch2 and ch4 unmasked; ch3 masked with $7F). `Mz60Hz` clears bit 15 at the start of every frame and `MzNote` sets it.

| Octave | Bit | Effect |
|---|---|---|
| 2 | 15 = NRx4 trigger | No change on a note's first frame. But code that reloads the period from the table on later frames (arpeggio steps, and the end of an `EFFON` effect) sets it again, so those frames **retrigger** ch1, ch2 and ch4 (ch3's trigger bit is masked off) |
| 3 | 14 = NRx4 length enable | ch1/ch2: no audible effect, because `MZ_DUTY` is written to NRx1 every frame, which reloads the length counter (the game's `DUTY` values all have length bits 0). ch3: the length counter runs from whatever NR31 holds, because this driver never writes NR31 |
| 4–6 | 13, 12, 11 = unused NRx4 bits | none |
| 7, 8 | 10, 9 = inside the period | **wrong pitch** (C7 plays period `$3E0` instead of `$7E1`) |

**Glides and vibrato** compute their delta as period(note + t) − period(note). When note and note + t are in different octaves, the difference includes the extra bits (for example `$4000 − $8000`), so the delta is far too large. Most of the game's `VIBON`s use t = 1, which only crosses an octave from B to C.

Going by the notes in the tune lists with their transpositions, the music stays within octaves 1–5, so the octave 7–8 corruption is not heard. Octaves 2 and 3 are used a lot.

### Notes below C1

`MzNote` looks the period up with `add a,a` / `add a,LOW(TblMzFrq)` / `adc`. The carry out of `add a,a` is lost, so note *n* reads table offset 2*n* mod 256. RoboCop, RoboCop 2 and Hook have the same code, but only Parasol Stars' data reaches it.

- **Tune 0, ch3:** the list transposes sequences 31 and 34 by −27. Their C3 and CS3 become notes −3 and −2, i.e. bytes $FD and $FE. These read offsets 250 and 252, which are in the drum data at `$469A` and `$469C`. Confirmed in PyBoy: ch3's `MZ_NOTE` takes the values 253 and 254 and its period is `$0060`. That is close to the C1 entry (`$002C`), so these notes play at about C1 instead of two or three semitones below it.
- **Tune 2, ch3** does the same for a few notes (down to −1).
- **Tune 6, ch1:** see §6.

## 4. RAM

| Address | Name |
|---|---|
| $D900–$D901 | `wMzUnused` (cleared by `InitTune`) |
| $D902–$D903 | not used by the driver |
| $D904 | `wMzPlaying` |
| $D905 | `wMzSP` (w) |
| $D907 | `wMzWavePtr` (w) |
| $D98B / $DA37 / $DAE3 / $DB8F | `wMzChannel1–4` (172 bytes apart, as RoboCop 2) |
| $DC3B / $DCE7 / $DD93 / $DE3F | `wFxChannel1–4` |

## 5. Tables

| Address | Table |
|---|---|
| `$41DE` | `TblMzCmd` (22 words) |
| `$45A0` | `TblMzFrq` (§3) |
| `$4662` | `TblMzDrum` (18) |
| `$496E` | `TblMzArp` (9) |
| `$49E1` | `TblFxList` (20 × 4 words) |
| `$4C21` | `TblMzTune` (7 × 4 words) |
| `$4C59` | `TblMzSeq` (139 words) |
| `$4D6F–$691B` | lists and sequences |

## 6. Data

### Tunes

| Row | ch1 | ch2 | ch3 | ch4 | Hardware set-up in |
|---|---|---|---|---|---|
| 0 | loop | loop | loop | loop | ch3, seq 37 |
| 1 | loop | loop | loop | loop | ch3, seq 46 |
| 2 | end | end | end | end | ch3, seq 55 |
| 3 | loop | loop | loop | loop | ch3, seq 70 |
| 4 | loop | loop | loop | loop | ch3 and ch4, seq 114 |
| 5 | `SilentList` | `SilentList` | `SilentList` | loop | ch4, seq 137 |
| 6 | end | end | end | `SilentList` | ch1, seq 130 |

- **`SilentList` (`$6913`)** is `REST 128` ×4, `END` in `MANUAL` form. Tunes 5 and 6 use it as a *list*. Read as a list, its first byte (`$EF`, REST) is not a list command, so the channel stops at once. It is the last item in the sound data.
- **Tune 6's ch1 list looks like a ch3 part.** Its first sequence (130) holds the hardware set-up, `ENV $20` (a ch3 output level) and a `WAVE`, which every other tune has on ch3. The list transposes sequences 130, 133 and 136 by −45. Their notes run from AS2 to AS4, so most of them end up below C1 (down to −23). The 8-bit sums are `$E9–$FF`, which read offsets 210–254, the drum table and the first drum lists (§3, "Notes below C1"). I did not check whether the game plays tune 6.
- **Transpositions.** Every list entry has its own `TRANS`, for example −3 on every ch1 entry of tune 0 and −13 to −19 on the ch3 lists.

### Other

- **SFX** use ch1 (7), ch2 (13), ch3 (1) and ch4 (4).
- **Unused sequences:** 63, 64 and 65. Sequence 65 is written in `LENGTH` mode, because read as `MANUAL` it gives a note past the period table.
- **Commands not used:** `TIE` and `SWEEP`.
