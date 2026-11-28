# Jurassic Park — Sound Driver (Ocean engine, Jurassic Park revision)

Disassembly and documentation of the sound driver and data in *Jurassic Park (E) (M5) [!].gb*. The code is Hook's ([Hook_SoundDriver.md](Hook_SoundDriver.md)), which is RoboCop 2's layout with RoboCop's command codes. This page covers what is new. *Jurassic Park 2* extends this revision further ([JurassicPark2_SoundDriver.md](JurassicPark2_SoundDriver.md)). Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 256 KB, MBC1 |
| Sound code and data | bank 13 `$4000–$6C06` (11,271 bytes): code `$4000–$467C`, data `$467D–$6C06`. Compressed game data follows |
| Disassembly | `rgbds\JurassicPark_sound.asm` (+ `JurassicPark_ram.inc`, `ocean_jp1.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **Hook's code is the base.** All 22 old command handlers, `MzFrame`, `MzEventLength`, `MzDrumFrame` and the period table are instruction-for-instruction Hook's (only table addresses differ). That includes Hook's shallow vibrato (Δ/(16*l*²)). Command codes are RoboCop's / Hook's (`$84–$AE`), and the sequence lookup is 8-bit. Hook's frame-cycle counter is gone.
- **A Parasol-Stars-style jump table at `$4000`**, but in a different order: KillAll, **KillSfx**, **KillTune**, InitTune, InitSfx, Refresh.
- **New features:**
  - **length bytes:** `$C0–$FF` in a sequence set `MZ_AUTO_LEN` to byte − `$BF` (1–64 frames) in one byte (§2.2);
  - **a tempo byte per tune:** tune rows are 9 bytes, 4 list pointers + tempo (§2.3);
  - **a global transpose:** list command `$B0` (§2.4);
  - **a volume envelope on music ch3** (NR32 levels), command `$B2` (and `$B0`) (§2.5).
- **Larger channel blocks.** Blocks are 56 bytes apart; fields 41–45 hold the envelope state (§3).
- **A bug in `InitMzChannel`:** the envelope stores land two bytes too far on, so the envelope pointer is never initialised (§2.6). Confirmed in PyBoy.
- **ch1 output:** NR13 is not written when it would be 0, and NR14 is not written when its period bits are 0 (§2.7).
- **The data is 10 tunes, 40 SFX, 116 sequences, 20 drums, 36 arpeggios and 4 volume envelopes.**

---

## 1. Interface

| Bank 13 | Vector | Jumps to |
|---|---|---|
| `$4000` | `SndKillAllSound` | `KillAllSound` `$4012` (calls `KillSfx`, `KillTune`, then NR30/NR50/NR51/NR52 = 0) |
| `$4003` | `SndKillSfx` | `KillSfx` `$403E` |
| `$4006` | `SndKillTune` | `KillTune` `$4022` |
| `$4009` | `SndInitTune` | `InitTune(a)` `$404E` (from 0) |
| `$400C` | `SndInitSfx` | `InitSfx(a)` `$40CB` (from 0; stores A in `wMzSfx`) |
| `$400F` | `SndRefresh` | `MzRefresh` `$411D` |

`$40CA` (`DummyMzSeq`) and `$411C` (`DummyFxLst`) are `END` bytes ($86).

**Game side (bank 0).** Each wrapper loads HL with a vector and goes through a far-call stub at `$0197`. The stub clears `$C618`, maps bank 13 (`$0DF6`, which also writes the bank to `$FF91`), calls the vector, maps the old bank back, and then **rewrites the sound hardware**: NR50 = $77, NR52 = $80, NR30 = $80, NR10 = 0, NR51 = $FF, and sets `$C618` = 1. So `SndKillAllSound`'s hardware-off is undone straight away.

| Address | Vector | Also |
|---|---|---|
| `$0150` | `SndKillAllSound` | `$FF96` = 0 |
| `$0158` | `SndKillTune` | `$FF96` = 0 |
| `$0160` | `SndKillSfx` | |
| `$0165` | `SndInitTune` | skipped if `$C628` ≠ 0 and `$C04E` is 0 or 2; afterwards `$FF96` = NR52 |
| `$0182` | `SndInitSfx` | if `$C628` ≠ 0: returns when `$C04E` = 0, skips the call (hardware rewrite only) when it is 3 |
| `$01C4` | `SndRefresh` | maps bank 13 directly and restores the bank from `$FF91` (no stub) |

Seen in PyBoy, `InitTune` is called with 6 at the title (frame 923) and with 3 in the game.

## 2. Code differences from Hook

| | Jurassic Park | Hook |
|---|---|---|
| Entry | jump table at `$4000` | direct |
| Tune row | 9 bytes: ch1–ch4 list pointers, tempo | 8 bytes |
| `MzReadSeq` | notes `< $84`; `$C0–$FF` = length byte; commands `$84–$B2` | notes `< $84`; commands `$84–$AE` |
| Command table | 24 entries (`$B0` and `$B2` added, same handler) | 22 |
| List reader | also `$B0 t` = global transpose | LOOP / TRANS / JUMP |
| `Mz60Hz` | skips the duration countdown while `wMzTempoSkip` ≠ 0 (§2.3) | – |
| `MzNote` | restarts the volume envelope; adds `wMzGlobalTrans` to music notes | – |
| `MzRefresh` | tempo counter between SFX and music; ch3 envelope after the music (§2.5); ch1 write guards (§2.7) | frame-cycle counter |
| `InitSfx` | stores A in `wMzSfx` | – |
| `InitTune` | stores A in `wMzTune`; tempo; envelope fields (§2.6) | – |
| Channel blocks | 56 bytes apart | 256 |

### 2.1 Command codes (`ocean_jp1.inc`)

| Code | Name | Args | Code | Name | Args |
|---|---|---|---|---|---|
| `$00–$83` | note (lists: sequence number) | (len) | `$9C` | `ARPON` | n |
| `$80` | `LOOP` (lists) | n | `$9E` | `ARPOFF` | |
| `$82` | `TRANS` (lists) | t | `$A0` | `ENV` | v |
| `$84` | `JUMP` | lo, hi | `$A2` | `DRUM` | n, (len) |
| `$86` | `END` | | `$A4` | `POKE` | a, v |
| `$88` | `LENGTH` | l | `$A6` | `WAVE` | 16 bytes |
| `$8A` | `MANUAL` | | `$A8` | `TMP_WAVE` | 16 bytes |
| `$8C` | `TIE` | | `$AA` | `OLD_WAVE` | |
| `$8E` | `REST` | (len) | `$AC` | `DUTY` | v |
| `$90` | `GLION` | t, l | `$AE` | `SWEEP` | hi, lo, l, n, (len) |
| `$92` | `GLIOFF` | | `$B0` | lists: **`GTRANS`**; sequences: `VOLENV_ALT` | t / n |
| `$94` | `EFFON` | t, l | `$B2` | **`VOLENV`** | n |
| `$96` | `EFFOFF` | | `$B4–$BE` | – (would read past the table) | |
| `$98` | `VIBON` | d, t, l | `$C0–$FF` | **length byte**: `MZ_AUTO_LEN` = byte − `$BF` | |
| `$9A` | `VIBOFF` | | | | |

- `$B0` and `$B2` in a sequence go to the same handler. The data only uses `$B2`, which can't be confused with the list's `$B0`. The disassembly names `$B2` `VOLENV` (`mz_volenv`) and `$B0` `VOLENV_ALT` (`mz_volenvalt`).
- `$B4–$BE` have no table entry. They would read words from the code after the table.

### 2.2 Length bytes (`mz_len n`)

`MzReadSeq` tests `cp CMD_LEN` ($C0) after the note test. Any byte `$C0–$FF` sets `MZ_AUTO_LEN` = byte − $BF and reading goes on. It does the same as `LENGTH n` in one byte, but only for 1–64 frames. `LENGTH` (still used 6 times) covers the rest. The data uses length bytes 1,178 times and `MANUAL` twice. A length byte sets the length of the **following** events (it is a prefix). *Jurassic Park 2* changes this (see its page).

### 2.3 Tempo

`InitTune` copies the tune row's ninth byte into `wMzTempo` and `wMzTempoCount`. `MzRefresh` runs the counter between the SFX and the music channels:

```
	xor a
	ld [wMzTempoSkip],a	; (and wMzPlaying, wMzSfxPass = 0)
	ld hl,wMzTempoSkip
	ld [hld],a
	dec [hl]		; wMzTempoCount
	ld a,[hl]
	inc a
	jr nz,.music
	ld a,[wMzTempo]		; wrapped to $FF: reload
	ld [hli],a		; wMzTempoCount = tempo
	ld [hl],a		; wMzTempoSkip = tempo
```

`Mz60Hz` skips the `MZ_NOTE_LEN` countdown (and so the sequence reading) while `wMzTempoSkip` ≠ 0. The per-frame effects (glide, vibrato, arpeggio, drums) still run. The SFX pass always sees `wMzTempoSkip` = 0.

- With tempo *t* ≥ 1 the counter wraps every *t* + 1 frames, so **one frame in *t* + 1 is frozen** and the music runs at *t*/(*t* + 1) of full speed. Tempo 1 is half speed; higher values are faster. Tempo 0 never freezes.
- Seen in PyBoy for tune 3 (tempo 3): the skip flag is set on every fourth frame.
- Tempos in the data: 1 (tune 0), 2, 3 and 5.

### 2.4 Global transpose (`mz_gtrans t`)

In a list, `$B0 t` sets `wMzGlobalTrans` = t and reading goes on. `MzNote` adds it to every music note (after `MZ_SEQ_TRAN`), but not to SFX notes: `MzRefresh` sets `wMzSfxPass` = 1 during the SFX pass. `wMzGlobalTrans` is not reset by `InitTune`, so it stays until the next `GTRANS`. The data has 36. Every tune's ch1 list sets it at or near its start (tune 9 through tune 7's list), and the ch1 and ch2 lists of tunes 1, 2, 3 and 5 change it as the tune goes on, so it works as a key change.

### 2.5 Volume envelope (music ch3)

- **`VOLENV n`** (`$B2`) sets `MZ_VENV_PTR` = `TblMzVolEnv[n]`, `MZ_VENV_CNT` = 1, `MZ_VENV_IDX` = 0.
- **`MzNote`** sets `MZ_VENV_IDX` = 0 and `MZ_VENV_CNT` = 1 on every note, so every note restarts the envelope.
- **`MzRefresh`** runs it for **music ch3 only**, after the music channels and before the register writes:
  - if `MZ_VENV_CNT` = $FF, nothing happens;
  - otherwise `MZ_VOLUME` = `MZ_VENV_VAL` (so NR32 is written every frame), and `MZ_VENV_CNT` counts down;
  - at 0 the next pair (level, frames) is read at `MZ_VENV_PTR` + 2 × `MZ_VENV_IDX`: `MZ_VENV_VAL` = `MZ_VOLUME` = level, `MZ_VENV_CNT` = frames, `MZ_VENV_IDX` + 1;
  - frames = $FF ends the envelope: the index steps back and `MZ_VOLUME` goes back to the previous level. From then on `MZ_VENV_CNT` = $FF, so NR32 is not written again and keeps the previous level. **The level in that last pair is not used.**

On a note's first frame the envelope's first level replaces the `ENV` value, so ch3's `ENV` only matters when no envelope is running.

The levels are NR32 values ($20 = 100 %, $40 = 50 %, $60 = 25 %, $00 = mute). `TblMzVolEnv` (`$473F`) has 4 entries (1 and 3 are the same):

| Envelope | Steps |
|---|---|
| 0 | $20 ×2, $40 ×4, $60 ×8, $00 ×3, end |
| 1, 3 | $20 ×2, $40 ×3, $60 ×8, $00 ×3, end |
| 2 | $20 ×2, $40 ×4, $60 ×12, $00 ×3, end |
| `VolEnvDefault` (`$4765`) | `$20`, end (meant as the default; see §2.6) |

Each ch3 part sets its envelope at the start of its first sequence with notes (`VOLENV 1` or `2`), except tune 8 (§5).

### 2.6 Bug: `InitMzChannel` misses the envelope pointer

After setting `MZ_NOTE_LEN` (offset 21), `InitMzChannel` adds 22 and writes `LOW(VolEnvDefault)`, `HIGH(VolEnvDefault)`, 1, 0, 0. It should land at 41 (`MZ_VENV_PTR`), but HL is already at 21, so it lands at 43. The result:

| Field | Meant | Actually written |
|---|---|---|
| `MZ_VENV_PTR` (41–42) | `VolEnvDefault` | not written |
| `MZ_VENV_CNT` (43) | 1 | $65 |
| `MZ_VENV_VAL` (44) | 0 | $47 |
| `MZ_VENV_IDX` (45) | 0 | 1 |
| 46, 47 | – | 0 |

Confirmed in PyBoy: after `InitTune(6)` music ch3's bytes 41–47 are `00 00 65 47 01 00 00`. *Jurassic Park 2* fixes the offset.

- Until the first note, ch3's `MZ_VOLUME` is set to $47 every frame.
- The first `VOLENV` in a tune sets the pointer. A ch3 part with notes but no `VOLENV` uses whatever pointer was left, from the previous tune or $0000 after power-on. Tune 8 does this (§5).

### 2.7 Register output

The register writes are Hook's, with two guards on **ch1** only: NR13 is not written when the low period byte is 0, and NR14 is not written when its period bits (0–2) are 0. In the period table only C1 (`$002C`) and C#1 (`$009D`) have zero high bits, so on ch1 these two notes don't set the high period bits and don't trigger. ch2, ch3 and ch4 are written as before (ch3's NR34 masked with $7F, NR31 never written).

## 3. Channel block and RAM

Fields 0–38 are as in RoboCop 2 ([RoboCop2_SoundDriver.md](RoboCop2_SoundDriver.md)). New fields (`ocean_sound.inc`):

| Offset | Name | Use |
|---|---|---|
| 41 | `MZ_VENV_PTR` (w) | envelope data |
| 43 | `MZ_VENV_CNT` | frames left on the step; $FF = stopped |
| 44 | `MZ_VENV_VAL` | current level |
| 45 | `MZ_VENV_IDX` | step number |
| 46, 47 | – | cleared by `InitMzChannel`; used by *Jurassic Park 2* |

| Address | Name |
|---|---|
| $DE30–$DE31 | `wMzUnused` (cleared by `InitTune`) |
| $DE32 | `wMzTune` (last `InitTune` argument) |
| $DE33 | `wMzSfx` (last `InitSfx` argument) |
| $DE34 | `wMzSfxPass` (1 while the SFX channels run) |
| $DE35 | `wMzPlaying` |
| $DE36 | `wMzSP` (w) |
| $DE38 | `wMzWavePtr` (w) |
| $DE3A | `wMzGlobalTrans` |
| $DE3B / $DE3C / $DE3D | `wMzTempo` / `wMzTempoCount` / `wMzTempoSkip` |
| $DE49 / $DE81 / $DEB9 / $DEF1 | `wMzChannel1–4` (56 bytes apart) |
| $DF29 / $DF61 / $DF99 / $DFD1 | `wFxChannel1–4` |

## 4. Tables

| Address | Table |
|---|---|
| `$4275` | `TblMzCmd` (24 words) |
| `$467D` | `TblMzFrq` (97 words, identical to RoboCop 2's and Hook's) |
| `$473F` | `TblMzVolEnv` (4) |
| `$4767` | `TblMzDrum` (20) |
| `$4B3F` | `TblFxList` (40 × 4 words) |
| `$4E46` | `TblMzTune` (10 × 9 bytes) |
| `$4EA0` | `TblMzSeq` (116 words) |
| `$4F88` | sequence 114, the hardware set-up (placed right after the table) |
| `$4F98–$505A` | `Unref4F98`: 195 bytes not referenced and not in any of the sound-data formats |
| `$505B` | `TblMzArp` (36) |
| `$5264–$6C06` | lists and sequences |

## 5. Data

| Row | Tempo | ch1 | ch2 | ch3 | ch4 | Notes |
|---|---|---|---|---|---|---|
| 0 | 1 | loop | loop | loop | loop | ch1–ch3 only rest; ch4 loops a drum pattern (seq 9); ch1 sets `GTRANS 2` |
| 1–5 | 2, 2, 3, 3, 2 | loop | loop | loop | loop | |
| 6 | 2 | loop | loop | loop | loop | title (PyBoy) |
| 7 | 2 | loop | loop | loop | loop | |
| 8 | 5 | loop | loop | loop | loop | ch3 has notes but no `VOLENV` |
| 9 | 2 | tune 7's | tune 7's | tune 7's | own | see below |

- **Hardware set-up.** Sequence 114 (POKE NR52, NR30, NR10, NR51, NR50) starts ch3 of every tune. Tune 1 also starts ch1 and ch2 with it.
- **Tune 8, ch3** (sequences 112, 111, 32) never sets an envelope, so it plays with whichever envelope pointer the previous tune left (§2.6).
- **Tune 9** uses tune 7's ch1–ch3 lists. Its ch4 list plays sequence 104 (`ENV $A2` and C5 notes) eight times and then **jumps into tune 7's ch3 list** (`Tune07_Ch3.loop`: `TRANS −12`, sequence 105 forever). ch4 then plays ch3's sequence 105, including its `WAVE`, which rewrites the wave RAM while ch3 is playing. This looks like a wrong jump target.
- **SFX** use ch1 (21), ch2 (9) and ch4 (12); none uses ch3. SFX 13 and 14 use two channels.
- **Unreferenced SFX-style sequences** at `$4CEC`, `$4D22` and `$4DA6` (`Orphan…` labels), between the SFX sequences.
- **Unused sequences:** 0, 2, 3, 5–8, 10, 12, 17, 18, 31, 34, 41, 49, 55, 64, 74, 82, 84, 86 and 103.
- **Dead list bytes.** A few list fragments are not reachable, for example `$5277` (`TRANS 7`, seq 5, `JUMP` to itself) after tune 0's ch3 loop, and several 3-byte `seq, JUMP $xx00` stubs cut short by the next item. They are kept as `db`.
- **Arpeggios 3, 25, 34 and 35** have no `$80` and run on into the next list.
- **Commands not used:** `TIE`, `GLION`, `GLIOFF`, `SWEEP`, `TMP_WAVE`, `OLD_WAVE` and `VOLENV_ALT` ($B0 in sequences).
