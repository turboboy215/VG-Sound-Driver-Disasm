# Jurassic Park 2: The Chaos Continues — Sound Driver (Ocean engine, Jurassic Park revision, extended)

Disassembly and documentation of the sound driver and data in *Jurassic Park 2 - The Chaos Continues (UE) (M4) [!].gb*. The driver is *Jurassic Park*'s ([JurassicPark_SoundDriver.md](JurassicPark_SoundDriver.md)) with more commands and a reworked volume envelope. This page covers what differs from *Jurassic Park*. Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 256 KB, MBC1 |
| Sound code and data | bank 3 `$4000–$6D10` (11,537 bytes): code `$4000–$478D`, data `$478E–$6D10`. `$FF` padding follows |
| Disassembly | `rgbds\JurassicPark2_sound.asm` (+ `JurassicPark2_ram.inc`, `ocean_jp2.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **Same base as *Jurassic Park*:** jump table (same order), command codes `$84–$B2`, length bytes `$C0–$FF`, 9-byte tune rows with a tempo byte, list `GTRANS` (`$B0`), 8-bit sequence lookup. `MzFrame`, `MzEventLength`, `MzDrumFrame` and most handlers are unchanged.
- **New commands** `$B4–$BE`: `ENVHOLD`, four fixed-duty commands and `OLDMODE`. **`TIE` is replaced by `LONG n`.** In a sequence, **`$60 nn` plays a raw NR43 value** (§2.1).
- **Length bytes can follow a note.** A length byte right after a note or `REST` is that event's length (§2.2).
- **Two tempo modes.** The tempo now normally *divides* the speed (one tick every *t* + 1 frames). `OLDMODE` switches back to *Jurassic Park*'s frame-skipping and its length-byte reading. The tunes carried over from *Jurassic Park* use it (§2.3).
- **The volume envelope works on all four music channels.** Its levels are NRx2 values, and every step retriggers the voice (§2.4). The `InitMzChannel` bug is fixed.
- **Smaller changes:**
  - `ENV` cancels the envelope; `REST` stops it;
  - the vibrato set-up in `MzNote` never gives a delta of 0;
  - an NRx2 value of 0 is written as `$03`;
  - the sound registers are written with `ld [$FFxx],a` instead of `ldh`;
  - octave 8 of the period table is different (§2.6).
- **The data is 12 tunes, 21 SFX, 115 sequences, 20 drums, 39 arpeggios and 28 volume envelopes.** Tunes 6–10 are *Jurassic Park*'s tunes 1, 2, 3, 5 and 6 with new instruments (§5).

---

## 1. Interface

The jump table at `$4000` has *Jurassic Park*'s order (KillAll, KillSfx, KillTune, InitTune, InitSfx, Refresh). The routines are at `KillAllSound` `$4012`, `KillTune` `$4026`, `KillSfx` `$4050`, `InitTune(a)` `$406E`, `InitSfx(a)` `$40F1` (from 0), `MzRefresh` `$4143`. `$40F0` (`DummyMzSeq`) and `$4142` (`DummyFxLst`) are `END` bytes.

**Game side (bank 0).** The game does not use the jump table. Six wrappers at `$2FAC–$300F` map bank 3, call the routine directly, and map bank 1 back (fixed, not saved):

| Address | Calls | Also |
|---|---|---|
| `$2FAC` | `KillAllSound` | |
| `$2FBA` | `KillTune` | |
| `$2FC8` | `KillSfx` | |
| `$2FD6` | `InitTune(a)` | saves BC, DE, HL |
| `$2FEC` | `InitSfx(a)` | saves BC, DE, HL |
| `$3002` | `MzRefresh` | |

`$3010` reads a tune number at HL+ and calls `$2FD6`. Seen in PyBoy, `InitTune` is called with 10 at the title (frame 933), then with 1, 4 and 8.

## 2. Code differences from *Jurassic Park*

### 2.1 Command codes (`ocean_jp2.inc`)

`$84–$B2` are as in *Jurassic Park* except `$8C`:

| Code | Name | Args | Handler |
|---|---|---|---|
| `$8C` | **`LONG`** (was `TIE`) | n | `MZ_NOTE_LEN` = 32*n* + 256; reading goes on. The next event adds its own length, so it lasts 256 + 32*n* frames longer (if the low bytes don't carry) |
| `$B0` | `VOLENV_ALT` / lists: `GTRANS` | n / t | as before |
| `$B2` | `VOLENV` | n | as before, for any music channel (§2.4) |
| `$B4` | **`ENVHOLD`** | n | `MZ_VENV_HOLD` = n. While it is nonzero, notes don't restart the envelope |
| `$B6` / `$B8` / `$BA` / `$BC` | **`DUTY12`** / **`DUTY25`** / **`DUTY50`** / **`DUTY75`** | | `MZ_DUTY` = `$00` / `$40` / `$80` / `$C0` |
| `$BE` | **`OLDMODE`** | | `MZ_LEN_MODE` = 1 (this channel) and `wMzTempoMode` = 1 (global, until the next `InitTune`) (§2.3) |
| `$60` | **`NOISE`** (sequences) | nn, (len) | `MZ_PERIOD` = `$00nn` (NR43 = nn, NR44 = 0 + trigger), `MZ_VOLUME` = `MZ_ENVELOPE`, then the event length. No transpose, no envelope restart, no length byte after it |

- `MzReadSeq` tests `$60` before the note test, so note 96 (C9) can't be played.
- `LONG` is used 9 times, always as `LONG 1`, length byte, `END` at the end of the last sequence of jingle tunes 0–3. Their lists end straight after, which stops the channel, so the extra length never takes effect.

### 2.2 Length bytes after notes

`MzNote` (and `REST`) first check `MZ_LEN_MODE`. If it is 0 and the next byte is `$C0–$FF`, that byte is read as `MZ_AUTO_LEN` before the event length is worked out. So it applies to **this** note and the ones after it. A length byte anywhere else still works as in *Jurassic Park* (it applies to the next event). `DRUM` and `NOISE` don't look ahead.

```
	mz_note D1	; in JP2's default mode D1 lasts 1 frame (the byte after it),
	mz_len 1	; in Jurassic Park (or after OLDMODE) the previous length
	mz_note F1
```

The disassembly writes the byte as `mz_len n` on the line after the note either way. `MZ_LEN_MODE` is cleared by `InitMzChannel` and set by `OLDMODE`. `InitFxChannel` doesn't touch it, and no SFX uses `OLDMODE`.

### 2.3 Tempo modes

`InitTune` sets `wMzTempoMode` = 0. `MzRefresh` then runs one of two counters:

| `wMzTempoMode` | Each frame | When `wMzTempoCount` wraps (every *t* + 1 frames) | Result |
|---|---|---|---|
| 0 (normal) | `wMzTempoSkip` = 1 | count = *t*, skip = 0 | music runs **one frame in *t* + 1** |
| ≠ 0 (`OLDMODE`) | `wMzTempoSkip` = 0 | count = *t*, skip = *t* | one frame in *t* + 1 is frozen (as *Jurassic Park*) |

Seen in PyBoy: tune 1 (tempo 4) runs on every fifth frame, and tune 10 (tempo 2, `OLDMODE`) is frozen on every third. The new tunes use tempos 4–6 (one tick per 5–7 frames). The carried tunes keep their *Jurassic Park* tempos (2, 2, 3, 2, 2) in `OLDMODE`.

### 2.4 Volume envelope

The envelope moved out of `MzRefresh` into **`MzVolEnv`** (`$4254`), called after `Mz60Hz` for each **music** channel (not for SFX):

- It does nothing if the channel is off or `MZ_VENV_CNT` = $FF. Otherwise it counts `MZ_VENV_CNT` down, and at 0 reads the pair at `MZ_VENV_PTR` + 2 × `MZ_VENV_IDX`:
  - **level $FF** ends the envelope without changing `MZ_VOLUME`. The counter stays at 1, so the `$FF` is read again every frame;
  - otherwise `MZ_VENV_VAL` = `MZ_VOLUME` = level, **the trigger bit is set** (the note restarts with this NRx2), `MZ_VENV_CNT` = frames, `MZ_VENV_IDX` + 1;
  - **frames $FF** holds: the index steps back and the counter stays at $FF.
- Levels are NRx2 values, or NR32 values on ch3. Envelopes 0 and 1 are NR32 shapes for ch3 (0 is *Jurassic Park*'s envelope 0); most others are NRx2 fades (e.g. 2: `$F0` ×2 … `$40` ×4, `$30`–`$00` ×1, end).
- `MzNote` restarts the envelope (`IDX` = 0, `CNT` = 1) unless `MZ_VENV_HOLD` ≠ 0. The first step is then read in the same frame, so it replaces the `ENV` value.
- **`ENV v`** also sets `MZ_VENV_PTR` = `VolEnvDefault` (`$52FE`, a single `$FF`) and `MZ_VENV_IDX` = 0, so it cancels an instrument envelope.
- **`REST`** sets `MZ_VENV_CNT` = $FF.
- **`InitMzChannel`** stores the fields at the right offsets: `MZ_VENV_PTR` = `VolEnvDefault`, `MZ_VENV_CNT` = $FF, `VAL`/`IDX`/`HOLD`/`LEN_MODE` = 0. `KillTune` and `KillSfx` also set `MZ_VENV_CNT` = $FF.

The data uses `VOLENV` 390 times; it is the main way of shaping notes. `ENVHOLD 1` is used twice, around long `LENGTH 84` notes in one sequence.

### 2.5 Other code changes

| | *Jurassic Park 2* | *Jurassic Park* |
|---|---|---|
| Vibrato set-up in `MzNote` | a delta of 0 becomes 1 | delta can be 0 |
| NRx2 output (ch1, ch2, ch4) | 0 is written as `$03` (both values switch the DAC off) | written as is |
| Sound register stores in `KillAllSound`, `MzRefresh`, `WAVE`/`TMP_WAVE`/`OLD_WAVE` | `ld [$FFxx],a` (3 bytes) | `ldh` |
| `MzRefresh` | music channels each followed by `MzVolEnv` | ch3 envelope after all music channels |

The ch1 write guards (NR13 = 0 and NR14 period bits = 0 not written) are unchanged.

### 2.6 Period table

`TblMzFrq` (`$478E`) is *Jurassic Park*'s except for C8–A#8 (entries 84–94). Each is `$1000` minus the old value, e.g. C8 = `$080F` instead of `$07F1`. Only the low 11 bits reach the hardware (`$00F` here, bit 11 lands in an unused NRx4 bit), so these notes play at a very low pitch.

Tune 10 (the title) reaches them: its ch3 sequence 109 runs A4–A8 and back, and its D8 and A8 notes get periods `$00D` and `$008`.

## 3. Channel block and RAM

Fields as in *Jurassic Park*, plus:

| Offset | Name | Use |
|---|---|---|
| 46 | `MZ_VENV_HOLD` | set by `ENVHOLD` |
| 47 | `MZ_LEN_MODE` | set by `OLDMODE`: length bytes only work as prefixes |

| Address | Name |
|---|---|
| $DDF5–$DDF6 | `wMzUnused` (cleared by `InitTune`) |
| $DDF7 / $DDF8 | `wMzTune` / `wMzSfx` |
| $DDF9 | `wMzSfxPass` |
| $DDFA | `wMzPlaying` |
| $DDFB | `wMzSP` (w) |
| $DDFD | `wMzWavePtr` (w) |
| $DDFF | `wMzGlobalTrans` |
| $DE00 / $DE01 / $DE02 | `wMzTempo` / `wMzTempoCount` / `wMzTempoSkip` |
| $DE03 | `wMzTempoMode` |
| $DE0B / $DE41 / $DE77 / $DEAD | `wMzChannel1–4` (54 bytes apart) |
| $DEE3 / $DF19 / $DF4F / $DF85 | `wFxChannel1–4` |

## 4. Tables

| Address | Table |
|---|---|
| `$42E5` | `TblMzCmd` (30 words) |
| `$478E` | `TblMzFrq` (97 words, §2.6) |
| `$4850` | `TblMzDrum` (20) |
| `$4C28` | `TblFxList` (21 × 4 words) |
| `$4E37` | `TblMzSeq` (120 words; 115–119 point at `TblMzTune` and are not sequences) |
| `$4F27` | sequence 0, the hardware set-up (placed right after the table) |
| `$4F37` | `TblMzArp` (39) |
| `$50C8` | `TblMzVolEnv` (28); envelope data `$5100–$52FE` (`VolEnvDefault` = `$52FE`) |
| `$52FF–$6CA1` | lists and sequences |
| `$6CA2` | `TblMzTune` (12 × 9 bytes) |
| `$6D0E–$6D10` | `$00, $11, $86`, not referenced |

## 5. Data

| Row | Tempo | Lists | Notes |
|---|---|---|---|
| 0–3 | 5, 4, 5, 5 | end | jingles; ch1–ch3 play sequence 0 and one more sequence, ch4 only sequence 0 |
| 4, 5 | 6, 6 | loop | |
| 6–10 | 2, 2, 3, 2, 2 | loop | *Jurassic Park*'s tunes 1, 2, 3, 5, 6; 10 is the title (as tune 6 was in *Jurassic Park*) |
| 11 | 6 | loop | |

- **Carried-over tunes (6–10).** The list structure is *Jurassic Park*'s, with sequence numbers 11 higher. Their ch1–ch3 parts each start with a sequence that begins with `OLDMODE` (16 `OLDMODE`s in all). The notes and lengths are the same; the instruments are new (`ENV` replaced by `VOLENV`, and duty commands added). 22 sequences are byte-identical to *Jurassic Park*'s, mostly drum parts. ch4 has no `OLDMODE`, but none of its sequences has a length byte right after a note or `REST`, so its timing is unaffected.
- **Hardware set-up.** Sequence 0 (POKE NR52, NR30, NR10, NR51, NR50) starts ch1, ch2 and ch3 of most tunes.
- **SFX** use ch1 (8), ch2 (5) and ch4 (10); none uses ch3. SFX 12 and 13 use two channels. SFX 3 and 4 use `NOISE`.
- **Unreferenced SFX-style sequences:** nine (`$4D39`–`$4E03`, `Orphan…` labels), among the SFX sequences. Three of them are *Jurassic Park*'s three unreferenced ones with `DUTY n` replaced by a fixed-duty command.
- **Unused sequences:** 17, 23, 28, 29, 42, 45, 52, 60, 66, 75, 85, 89, 93 and 110.
- **Arpeggios 3, 25, 34 and 35** have no `$80` and run on into the next list, as in *Jurassic Park*.
- **Commands not used:** `GLION`, `GLIOFF`, `TMP_WAVE`, `OLD_WAVE` and `VOLENV_ALT`. Used: length bytes 910, `VOLENV` 390, fixed-duty commands 101, `OLDMODE` 16, `LONG` 9, `LENGTH` 8, `DUTY` 8, `NOISE` 7, `ENVHOLD` 6, `MANUAL` 1.
