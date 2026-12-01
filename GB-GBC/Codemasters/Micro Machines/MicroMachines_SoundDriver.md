# Micro Machines 1 & 2 — Sound Driver

Disassembly and documentation of the sound code and data in *Micro Machines (E) [!].gb* and *Micro Machines 2 (U).gb*. Both games use the same engine. MM2 has a revised version of it. The engine is unrelated to the other engines in this project.

| | Micro Machines (MM1) | Micro Machines 2 (MM2) |
|---|---|---|
| ROM | 256 KB, MBC1, licensee $67 (Ocean) | 512 KB, MBC1, new licensee "67" (Ocean) |
| Sound code and data | bank 14 `$4000–$7985` (14,726 bytes): patterns `$4000–$6583`, music code `$6584–$6BA6`, tables and data `$6BA7–$6FA6`, race code `$6FA7–$7174`, race SFX `$7175–$7985` | bank 12 `$4F54–$7EF9` (12,198 bytes): music code `$4F54–$5575`, tables and songs `$5576–$76AD`, race code `$76AE–$78B6`, race SFX `$78B7–$7EF9` |
| Rest of the bank | non-sound bytes; every bank's last byte is its bank number | game data before `$4F54`; `$80` padding after |
| Disassembly | `rgbds\MM1_sound.asm` (+ `mm1_ram.inc`, `mm_sound.inc`) | `rgbds\MM2_sound.asm` (+ `mm2_ram.inc`, `mm_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM | assembles **byte-identical** to the ROM |

Build: `rgbasm -o MM1_sound.o MM1_sound.asm`, `rgblink -o MM1_sound.gb MM1_sound.o`, then compare file offsets `$38000–$3B985`. For MM2, compare `$30F54–$33EF9`. The linked file holds only the sound section; everything else is filler. Checked with RGBDS 0.9.1.

## Summary

- **Two drivers in one bank.**
  - The **music driver** plays tracker-style songs: order lists of 64-row patterns, with rows for ch1, ch2 and ch3 read together. It also has a small music-mode SFX player.
  - The **race driver** plays the cars' engine sounds and the in-race SFX.
  - MM1 picks between them with `wMusicMode`. In MM2 the game calls one or the other.
- **The music looks converted from tracker modules.** The patterns have 64 rows and 8 commands. Song 1 of MM2 even fades with MOD-style volumes (`$38, $30, $28 … $08`).
  - Wikipedia credits the Game Boy Micro Machines music to Lyndon Sharp.
- **MM2 changes:**
  - per-song pattern tables and per-song instrument tables, with 8-byte song records;
  - order lists with stop/loop markers and a 3-bit field per entry;
  - no RAM clear at song start;
  - race SFX without priorities;
  - ch3 engine drones.
- **Shared tables are identical:** frequency, noise, ch3 instruments and race noise-engine table.
- **Two data-handling bugs matter for conversion** (§3.3):
  - `VOL` replaces the row's note with 0 (MM1) or with the instrument's macro mode (MM2);
  - MM2 applies ch2 slides several times per frame.

---

## 1. Interface

### 1.1 MM1 (bank 14)

| Routine | Address | |
|---|---|---|
| `SoundInit` | `$6584` | `wMusicMode` = $FF, `wMusRequest` = 4, `MusStart(0)` |
| `MusStart(a)` | `$6597` | song *a* (1–12; 0 → 4) |
| `MusSfxStart(a)` | `$6626` | music-mode SFX *a* (1–2) |
| `SoundUpdate` | `$6675` | per frame; runs `RaceUpdate` (`$6FA7`) when `wMusicMode` = 0 |
| `MusKill` | `$666C` | `di`, IE = 0, NR30 = NR52 = 0. Reached only if bit 7 of `wMusKill` is set, which never happens |
| `SoundOff` | `$6BA3` | NR52 = 0. Not called |

**Game side:**

- **Boot** (bank 0 `$3A30`): maps bank 14 and calls `SoundInit`.
- **Every frame:** the interrupt handler at bank 0 `$38F7` maps bank 14 and calls `SoundUpdate`, then restores the bank from `$7FFF`.
- **Songs:** the game writes `wMusRequest` (`$C943`, bank 1 `$7BF4`) after fading `wMasterVol` (`$7BD8`). `SoundUpdate` then calls `MusStart` and clears the request.
- **Music-mode SFX:** the game writes 1 or 2 to `wMusSfxRequest` (`$C944`).
- **Race start** (bank 1 `$7609`):
  - clears `$C991–$C9BD`;
  - copies two 8-byte engine records from a per-track table (`$7644` + 9 × (`[$C6B1]` + 1)) to `wEngine1`/`wEngine2`;
  - sets `wRaceNoiseEngine` from the table's ninth byte;
  - sets `wMusicMode` = 0.
- **Race SFX:** the game writes the SFX number to `wRaceSfx1` (`$C9A4`) or `wRaceSfx2` (`$C9B5`), or to `$C51F`, which `RaceUpdate` copies into `wRaceSfx1`.
- **Back to music:** any `MusStart` sets `wMusicMode` to $FF again.

### 1.2 MM2 (bank 12)

| Routine | Address | |
|---|---|---|
| `SoundOff` | `$4F54` | NR30 = NR52 = 0; also the `wMusKill` target (never taken) |
| `MusSfx1Start` / `MusSfx2Start` | `$4F5A` / `$4F76` | start music-mode SFX 1 / 2 on ch2. No busy check: a running SFX restarts |
| `MusStart(a)` | `$4F92` | song *a* (1–7; 0 → 4) |
| `MusUpdate` | `$501D` | music, per frame |
| `RaceUpdate` | `$76AE` | race sounds, per frame |
| `SoundOff2` | `$5572` | NR52 = 0. Not called |

**Game side (bank 0):**

- **Frame dispatch at `$03EE`,** by the game state in `$D0E8`:
  - `$81` switches to race mode: `$D9FB` = 0 and the race reset at `$02E2`;
  - `$82` and up go to the music frame.
- **Music frame (`$03BA`):** calls `MusUpdate`, then raises `wMasterVol` by 1 per frame up to 14.
- **Starting a song (`$03D2`):** sets `$D9FB` = 1 (music mode), `wMasterVol` = 1 and `$DD9A` = 1, then calls `MusStart`.
- **Race frame (`$0409`):** calls `RaceUpdate`.
- **Race reset (`$02E2`):**
  - clears the race variables;
  - sets NR12 = NR22 = NR42 = 0;
  - sets `wRaceNullStream` (`$DD5F`) and `wRacePan` (`$DD32`) to $FF.
- **Music-mode SFX:** reached by far calls from bank $17 (`$6A99`, `$6AA2`).
- **Race SFX:** the game writes `wRaceSfx1` (`$DD45`) or `wRaceSfx2` (`$DD56`).

---

## 2. Music driver

### 2.1 Timing and song data

- **Rows and patterns:**
  - `wSpeedTimer` counts frames down from `wSpeed` (6 at song start). Each time it runs out, one row is read.
  - `wRowTimer` counts the rows of the pattern (64).
  - When `wRowTimer` runs out, the next order-list byte is read.
- **MM1 song data:**
  - `TblSong` (`$6F8F`): 12 pointers into `OrderLists`.
  - `TblTranspose` (`$6CAB`): per song, the ch1 transpose and the ch2 transpose relative to ch1.
  - Order bytes are pattern numbers. Bit 7 is ignored.
  - `TblPattern` (`$6F00`): 43 offsets from `$4000`.
  - There is **no end marker**. Every song ends with a `JUMP`, whose argument is an offset from `OrderLists` (`$6F56`), so it can reach any song's list.
- **MM2 song data:**
  - `TblSong` (`$58AA`): 7 records of 8 bytes: order list, pattern offset table, pattern data base, instrument table.
  - Order bytes: `$FF` = back to the start of the list; `$FE` = stop.
  - In any other order byte, bits 0–4 are the pattern number. Bits 5–7, if non-zero, are copied to `wOrderBits` (never read) and `wCh2SlideMul` (§3.3).
  - `JUMP n` continues at the song's own order list + *n*.
  - **Stopping (`$FE`) halts the whole music driver.** Neither timer is written back on that path, so every later frame reads the `$FE` again and returns early. Macros, slides, ch3 instruments and music-mode SFX all stop with it, and the channels keep whatever they were last set to.
- **Song files in MM2.** Each song's data (`Song1Header` …) starts with an unused header left from the converter: two words giving the offsets to the pattern table and the patterns, then that song's original order list without the high bits.

### 2.2 Pattern rows

A row is three channel entries in order: ch1, ch2, ch3. Each entry is any number of 2-byte commands (command byte ≥ $80, then an argument), then one note byte (< $80).

| Byte | ch1 / ch2 | ch3 |
|---|---|---|
| `$80 n` | `INST n`: load pulse instrument *n* | `WAVE n`: select ch3 instrument *n* (0 in `TblWaveInst` = none) |
| `$81 n` | `SPEED`: *n* + 1 frames per row | same |
| `$82 n` | `VOL`: volume = *n* & $0F, and the note is retriggered (see §3.3) | ignored |
| `$83 n` | `PAT_BREAK`: end the pattern after this row | same |
| `$84 n` | `JUMP n`: next order position, then break | same |
| `$85 n` | `SLIDE_UP`: frequency value −= *n* & $3F each frame of this row | ignored |
| `$86 n` | `SLIDE_DOWN`: frequency value += *n* & $3F each frame of this row | ignored |
| `$87 n` | ignored | ignored |

The command is `byte & 7`, and the argument byte is always consumed.

**Note byte:**

- **ch1/ch2:** 0 = no new note; otherwise the note number.
- **ch3:** any non-zero value restarts the current ch3 instrument. The value itself is not used.

**Data actually used:**

- **MM1:** ch1 uses `$80 $81 $82 $84`; ch2 `$80 $81 $82 $85 $86`; ch3 `$80` and a single `$82`.
- **MM2:** ch1 uses `$80 $81 $82 $83 $86`; ch2 `$80 $82 $83 $85 $86`; ch3 `$80 $81 $82 $83`.
- **`VOL` never comes with a note** in either game. It is always a volume change on the held note, as a tracker's set-volume effect would be.

### 2.3 Notes and frequencies

- **Frequency table.** `TblFreq` has 84 entries. Entry 0 is C2. The values are *2048 − period*: the pulse code writes `$0800 − value`, and the ch3 code writes `$07FF − value`.
- **Pitch played.** For pulse notes the driver plays entry (note + channel transpose).
- **Naming.** The disassembly names notes by the raw number (`C_2` = 0, `Cs2`, …, `B_8` = 83). This is before transpose.
- **Ch3 pitch.** Ch3 sounds an octave lower than its note name, since it is the wave channel.

### 2.4 Pulse instruments and macros

- **Instrument tables.** MM1 has one table: `TblInst`, 16 entries. MM2 has one table per song.
- **Instrument records** are 6 bytes (`INSTRUMENT`):

  | Byte | Meaning |
  |---|---|
  | 0 | NRx2 envelope. The volume nibble is capped by `wMasterVol` when loaded |
  | 1 | NRx1 duty |
  | 2–3 | macro pointer |
  | 4 | macro mode |
  | 5 | unused ($0A in MM1, $64 or 0 in MM2) |

- **Macros.** A macro is a list of 2-byte steps, one per frame: an offset, and a volume in the low nibble.
  - `$80` (`MLOOP`) restarts the macro. `$81` (`MHOLD`) repeats the previous step.
  - A new note restarts the macro.
- **Macro modes:**
  - **0:** the macro runs but nothing uses it.
  - **1:** the offset is added to the note (arpeggio).
  - **2:** the offset is added to the frequency value.
- **Volume per frame.** For modes 1 and 2, the volume each frame is min(macro volume, channel volume, `wMasterVol`).
- **Channel volume** is `wMasterVol` for a plain note, or the `VOL` value.

### 2.5 Per-frame processing (ch1/ch2)

1. **Row frames:** read ch1, ch2, ch3.
2. **Every frame (`MusPulseFrame`):**
   - recompute the frequency from note + transpose (and the macro);
   - step the macro;
   - apply the volume cap.
3. **Slide:** add the slide to an accumulator, then add the accumulator to the frequency value. The slide is reset at the start of every row; the accumulator is reset by a new note.
4. **Music-mode SFX** for the channel, if active (§2.7).
5. **`MusPulseWrite`** writes NRx1–NRx4 only if one of these holds:
   - a new note;
   - a macro mode other than 0;
   - a slide;
   - an active SFX.

   Every write sets the trigger bit, so macro instruments restart their envelope each frame and their volume shape comes from the macro alone. Plain (mode 0) instruments are written once per note and decay by their own envelope.
6. **NR10.** `MusPulseWrite` also writes NR10 = 0, even for ch2.

### 2.6 Ch3 instruments

`TblWaveInst` has 16 entries:

- **MM1:** only 8, 9 and 11 are filled. `WAVE 6` points at entry 0 (no instrument). It is used once (pattern 0, row 27): the running ch3 instrument is cut off without silencing ch3, and the trigger after it plays nothing.
- **MM2:** every entry points at one of three instruments. These three are byte-identical to MM1's.

An instrument is one entry per frame:

| Entry | Meaning |
|---|---|
| `$80+n, vol` (optional) | also play noise: NR43 = `TblNoise[n]`, NR42 = min(vol, `wMasterVol`) << 4, trigger |
| `note, level` | NR33/34 from the frequency table (`$07FF − value`), NR30 = $80, trigger |
| `$FF` | end: NR30 = 0, NR42 = 0, ch3 off |

**Ch3 level:**

- The `level` byte gives NR32: 1 = full, 2 = ½, 3 = ¼.
- The driver also works out a level from `wMasterVol` (1 at 12–15, 2 at 8–11, 3 at 4–7) and uses whichever of the two is larger, so the quieter one wins.
- When `wMasterVol` is below 4, ch3 is switched off instead (NR32 = NR30 = 0).

**The ch3 instruments also drive the noise channel.** That is how the drums are made: noise at a falling volume, plus a short wave sweep. `wCh3NoNoise` would skip the noise part but is never set.

### 2.7 Music-mode SFX

**MM1 table.** `TblMusSfx` has 5-byte entries: a slot byte (0 = ch1 slot, else ch2), a note stream and a volume stream. Only ids 1 and 2 exist and both use ch2.

- The code indexes from `TblMusSfx − 5`. Id 0 would read the tail of the macro before it.
- A request is ignored while the slot is busy.

**MM2.** The two SFX have fixed pointers in `MusSfx1Start`/`MusSfx2Start`. An unreferenced 4-word copy of the old pointer list sits at `$57F5`.

**Note stream,** one note per frame:

- `$80+n`: noise NR43 = `TblNoise[n]` on this frame.
- `$40+d`: duty *d*.
- `$00–$3F`: note (0 = silent). Each note takes one byte from the volume stream.
  - **MM1:** NRx2 = min(vol, master) << 4 | 2.
  - **MM2:** NRx2 = vol << 4. There is no master cap and no envelope pace.
- `$FF`: end, and NR42 = 0.

While the SFX runs it overwrites the channel's frequency, envelope and duty for that frame. The music's envelope and duty are saved and restored around it.

**Out-of-range noise number.** SFX 1 starts its noise with number 60, one past the 60-entry noise table. It reads the next byte instead: the first transpose (`$FC` in MM1, `$00` in MM2).

### 2.8 Data overview

**MM1:**

| Song | Transpose ch1/ch2 | Patterns played | End |
|---|---|---|---|
| 1 | −4 / +8 | 0 5 2 3 2 4 6 7 2 3 2 4 9 8 11 11 10 10 12 13 12 14 | `JUMP 0` (loop) |
| 2 | −3 / +9 | 15 16 17 17 18 19 17 17 20 21 22 24 23 | loop |
| 3 | −8 / +16 | 25 26 27 27 28 29 | loop to the 3rd entry |
| 4 | 0 / 0 | 31 | silence (2 rows, loops on itself) |
| 5, 6, 8–11 | various | one pattern each (32, 33, 37–40) | → song 4's silence |
| 7 | −3 / +9 | 16 34 34 35 36 | loop to the 2nd entry |
| 12 | 0 / +12 | 41 42 | → silence |

- **Song 4.** `SoundInit` starts song 4, and `MusStart` sets `wMasterVol` = 0 for it (15 for any other song). Pattern 31 sets `VOL 0` on both pulse channels and jumps to itself.
- **Unused data:**
  - patterns 1 and 30;
  - the last two entries of song 1's order list;
  - instruments `$6D0D` and `$6D13`, which are not in `TblInst`;
  - ch3 instrument 9 (`$6EEB`).

**MM2:**

| Song | Transpose | Orders (pattern, ch2 slide mult.) | Patterns | End |
|---|---|---|---|---|
| 1 | 0 / +12 | 0(×3) 1–12 20 21 13(×6) 14 13 15–19 | 22 × 48 rows | loop |
| 2 | −4 / +8 | 0(×6) 1 2(×5) 0(×6) 3(×7) 4(×6) | 5 | loop |
| 3 | −2 / +10 | 0(×4) | 2 | stop |
| 4 | +4 / +16 | 0(×4) 1 0 1 2 3 | 4 | loop |
| 5 | 0 / +12 | 0(×7) | 1 | stop |
| 6 | 0 / +12 | 0(×4) | 1 | stop |
| 7 | 0 / 0 | 0(×4) | 1 | stop |

- **Pattern tables.** Songs 1, 2 and 4 have trailing zero entries in their pattern tables. These repeat pattern 0.
- **Instrument tables.** There are 4 instrument tables: song 1 and 6 share one, and songs 3, 4 and 5 share another. Together they use 13 instrument records.

---

## 3. RAM and quirks

### 3.1 Music RAM

| | MM1 | MM2 |
|---|---|---|
| Speed timer / speed / speed lock | `$C948` / `$C949` / `$C94A` | `$DCDF` / `$DCE0` / `$DCE1` |
| `wMasterVol` | `$C94B` | `$DCE2` |
| Row timer / order ptr / pattern ptr | `$C94C` / `$C94D` / `$C94F` | `$DCE3` / `$DCE4` / `$DCE8` |
| Order start / pattern table / base / instruments | – | `$DCE6` / `$DCF9` / `$DCFB` / `$DCFD` |
| ch1 block / ch2 block (`$17` bytes each) | `$C95E` / `$C975` | `$DCFF` / `$DD16` |
| ch3 instrument start / position | `$C98C` / `$C98E` | `$DD2D` / `$DD2F` |
| ch2 envelope/duty save | `$C95B` | `$D9CB` (outside the block) |

**Channel block offsets:**

| Offset | Field |
|---|---|
| +0 | volume |
| +1 | transpose |
| +2 | note |
| +3 | frequency value (word) |
| +5 | slide |
| +6 | envelope |
| +7 | duty |
| +8 | macro position |
| +10 | macro start |
| +12 | macro mode |
| +13 | new-note flag |
| +14 | slide accumulator |
| +17 | SFX duty |
| +18 | SFX active |
| +19 | SFX note stream |
| +21 | SFX volume stream |

**Clearing at song start.** MM1's `MusStart` clears `$C947–$C9BD` (music and race variables). MM2's does not clear anything.

### 3.2 Flags that are never set

- `wSpeedLock`: if set, `SPEED` would not reload the running timer.
- `wMusKill`.
- `wCh3NoNoise`.
- MM2 only: `wRaceNoteOverride` (`$DD3A`). It is only ever cleared; if non-zero it would replace race SFX notes, and `RaceSfxSlot` returns it into `wRaceSfx1Ret`/`wRaceSfx2Ret`.

### 3.3 Quirks

1. **`VOL` drops the note.**
   - In `PulseNote`, the path for a row with `VOL` stores the accumulator as the note. At that point the accumulator holds the instrument's macro mode, not the note byte.
   - **MM1:**
     - **Mode 0:** the note becomes 0 and is retriggered. A note of 0 plays frequency-table entry 0 (C2, without transpose).
     - **Mode 1 or 2:** the code branches to the end with the wrong pointer. It writes the volume into the high nibble of the low byte of `wChXMacroStart` (`$C968`/`$C97F`) instead of the envelope, and does not retrigger.
     - **In the data,** MM1 only uses `VOL 0`, as a key-off (pattern 31 and six rows in songs 1–3), so all of this is silent.
   - **MM2:**
     - The mode test is replaced by an unconditional `jr` (the old branch is still there, unreachable). So the note always becomes the macro mode (0, 1 or 2) and is retriggered at volume `VOL & $0F`.
     - **Only the low nibble counts,** so the data's MOD-style volumes give 0 for `$00/$10/$20/$30` and 8 for `$08/$18/$28/$38`. 228 of MM2's 241 `VOL`s are silent key-offs.
     - **The other 13 are ch2 fades,** and they do not fade:
       - Song 1 patterns 3 and 5 (rows 24–30) and song 3 pattern 1 (row 44) use a mode-0 instrument. Ch2 plays C2 at volume 8 on the `$x8` rows and is silenced on the `$x0` rows.
       - Song 7 pattern 0 (rows 56–62) uses a mode-1 instrument. Its note becomes 1 (C♯2) with the instrument's arpeggio.
2. **MM2 ch2 slides are multiplied.** The ch2 slide is added `wCh2SlideMul` times per frame. That value comes from bits 5–7 of the order bytes (3–7 in the data). Ch1 slides are added once. If `wCh2SlideMul` were 0, the loop would run 256 times.
3. **Ch3 during a fade.** When `wMasterVol` < 4, ch3 is switched off and the instrument pointer is left on the level byte. On the next frame that byte is read as the next entry. This only matters while the game fades the volume.
4. **MM2's song stop halts everything** (§2.1). That includes the music-mode SFX, so they need a looping song.
5. **The race engine pitch wobble reads the sound registers** (§4.1).

---

## 4. Race driver

`RaceUpdate` runs once per frame:

- counts a 0–7 frame counter (`wRaceFrame`) and a 0–3 phase (`wRacePhase`);
- processes the two SFX slots (ch1, ch2);
- then writes the engines into any channel whose slot is idle.

### 4.1 Engines

The game keeps two 8-byte engine records (`wEngine1`, `wEngine2`). The driver reads four bytes of each:

| Offset | Field |
|---|---|
| +0/+1 | base period (high byte capped at 6) |
| +2 | duty (0–3) |
| +3 | volume (0–15) |

**Each frame, for ch1 / ch2:**

- NRx1 = duty << 6;
- NRx2 = volume << 4, with no envelope;
- NRx3/NRx4 = base period + *offset*, with the trigger bit set.

**The offset** is the byte read from the sound register at NRx3 + phase: `$FF13–$FF16` for ch1 and `$FF18–$FF1B` for ch2. These are mostly write-only registers that read back as $FF or $BF, so the pitch wobbles over a 4-frame cycle.

**Noise mode.** If `wRaceNoiseEngine` is set, the engines go to the noise channel instead:

- NR41 = 0;
- NR43 and NR42 come from `TblRaceNoiseEngine`, an 8-step table indexed by the frame counter (identical in both games);
- skipped while either slot uses the noise channel.
- MM1 writes NR42 = 1 instead when both engine volumes are 0.

**MM1 ch2 panning.** NR51 = `$DD` | (pan × 2). Pan is `wRacePan1` while slot 2 is idle and `wRacePan2` while it is busy. The game sets both. **MM2** writes NR51 = `wRacePan` every frame.

**MM2 ch3 drones.** `wRaceWaveEngine` 1 or 2 adds a ch3 drone, triggered every frame:

| | Type 1 | Type 2 |
|---|---|---|
| NR32 | `wRaceWaveVol` rotated right 3 times | same |
| NR33 | *c* << 6 | frame << 4 |
| NR34 | period high 3 | period high 2 |

*c* is whatever the C register holds after the SFX code.

### 4.2 Race SFX

**Tables.** `TblRaceSfx` holds 3 pointers per SFX: volume stream, note stream, noise stream.

| | MM1 | MM2 |
|---|---|---|
| Number of SFX | 28 | 26 |
| Empty stream | `$7985` | `wRaceNullStream` in RAM, set to $FF |

Streams are shared between SFX. The MM2 SFX are mostly MM1's (about 87 % of the stream bytes match).

**Starting.** A request in `wRaceSfx1`/`wRaceSfx2` is cleared and starts the SFX.

- **MM1:** the request is refused if its priority is lower than the playing SFX's. Priorities are in `TblRaceSfxPrio` at `$7300`, by number. It is page-aligned, and `$721D–$72FF` is filled with `$3D` to align it.
- **MM2** has no priorities: a new request always replaces the playing SFX.

**Streams, per frame:**

- **Volume:** one byte, low nibble → NRx2. It has no terminator: its length is set by the note stream.
- **Note:**
  - `$80–$FE` set the duty from bits 0–1;
  - then one note, written with trigger. Note 0 gives period 0; other notes use `$07FF − TblFreq[n]`.
  - `$FF` ends the SFX: the slot is freed, NRx2 = 0 and NRx4 = $80.
- **Noise:**
  - 0 = keep the noise playing at the new volume;
  - *n* = NR43 = `TblNoise[n]` | $08 (7-bit LFSR), trigger;
  - `$FF` = release the noise channel (NR42 = 0) if this slot had it.

In both games every noise stream ends no later than its note stream, so the noise channel is always released.

---

## 5. Files

| File | Contents |
|---|---|
| `mm_sound.inc` | sound-register names, note numbers, data macros (pattern commands, instruments, macros, ch3 instruments, SFX streams, MM2 order bytes) |
| `mm1_ram.inc`, `mm2_ram.inc` | RAM names |
| `MM1_sound.asm` | `SECTION ROMX[$4000], BANK[14]`: patterns `Pattern00–42`, code, tables, `TblRaceSfx`, streams `RaceStream_xxxx` |
| `MM2_sound.asm` | `SECTION ROMX[$4F54], BANK[12]`: code, tables, `SongNHeader`/`SongNPatTable`/`SongNPat_xx` per song, race code and streams |
