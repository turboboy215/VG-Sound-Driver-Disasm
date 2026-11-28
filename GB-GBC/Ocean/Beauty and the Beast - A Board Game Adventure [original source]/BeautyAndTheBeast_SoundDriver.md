# Beauty and the Beast: A Board Game Adventure — Sound Driver (Ocean engine, Left Field version)

Documentation of the sound driver and music data in the original source `sound.asm` / `sound.equ`, checked against *Beauty and the Beast - A Board Game Adventure (E) (M5) [C][!].gbc*. This is the reference description of the engine's command set and data formats. *The Little Mermaid II* uses the same driver with a few changes ([LittleMermaid2_SoundDriver.md](LittleMermaid2_SoundDriver.md)). For RoboCop and RoboCop 2 see [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 1 MB, MBC5+RAM+battery (cart type $1B), GBC |
| Sound code and data | bank 5 `$4EF0–$7887` (10,648 bytes). Bank 5 before `$4EF0` holds other game code |
| Source | `sound.asm` (4,601 lines) and `sound.equ`. The header says "Last modified : 31 Oct 1998 by John Brandwood". `equates.equ`, which holds the RAM addresses, is not part of the release |
| Rebuild | The source converted to RGBDS plus **3 small patches** assembles **byte-identical** to the ROM (§9) |

## Summary

- **Design.** There are 4 music channels and 4 SFX channels, one per hardware voice. Each frame every channel runs its sequencer. An SFX channel that is playing overrides the music channel's register output for that voice, but the music keeps running underneath.
- **Data layout.** Each tune is a row of four **sequence lists**, one per channel. A list is a string of sequence numbers with LOOP, TRANS and JUMP. Each **sequence** is a byte stream of notes and commands. Each SFX is a row of four **sequences** with no list.
- **Notes** are indexes into a 96-entry period table (C1–B8). There are 24 commands (`$C4–$F2`), including glide, a one-shot "effect" transpose, vibrato, table arpeggios, frame-by-frame "drum" period lists, wave loading, direct register pokes and a frequency sweep.
- **Channel blocks.** The driver addresses each channel's 40-byte block through **SP**. `MzRefresh` points SP at the block, so all per-channel fields are read with `ld hl,sp+n`.
- **Volume.** NRx2 is written only when a note starts or a channel goes silent. A "click guard" skips the silencing write while the hardware envelope is already fading down.
- **The shipped ROM is a slightly later build than the source.** Two code changes and one data byte differ (§9).

---

## 1. Interface

| Bank 5 | Routine | Bank-0 wrapper | Notes |
|---|---|---|---|
| `$4EF0` | `KillAllSoundB` | `$0857` | `KillSfxB` + `KillTuneB`, then clears `wMzPlaying` and writes 0 to NR30, NR50, NR51 and NR52 |
| `$4F03` | `KillTuneB` | `$086B` | `wMzNumber`=0, then `InitTuneB(0)` (plays the silence row) |
| `$4F0A` | `KillSfxB` | `$087F` | clears `wFxNumber` and the four SFX `MZ_STATUS` bytes |
| `$4F1B` | `InitTuneB(a)` | `$0893` | a = tune row. A nonzero tune that is already `wMzNumber` is ignored |
| `$4F86` | `InitSfxB(a)` | `$08A9` | a = SFX number, starting at 1. 0 does nothing |
| `$4FF1` | `PlayingSfxB` | – | returns NZ while any SFX channel is on. `sound.equ` does not export it |
| `$5005` | `MzRefresh` | VBlank handler `$008D–$0094` | one call per frame |

- The wrappers save the bank mirror `$FFB0`, select bank 5, call the routine and restore the bank.
- **Both** `InitTuneB` and `InitSfxB` write NR52=$80, NR30=$80, NR10=$00, NR51=$FF and NR50=$77 before starting. Any custom panning or master volume is reset by every tune or SFX start.
- In `InitSfxB`, `IF MAKE_NOISE` debug code (assembled out, `MAKE_NOISE EQU 0`) would replace every SFX with a fixed noise burst.

## 2. Tune and SFX tables

**`TblMzTune` (`$631C`)** has 19 rows of `dw ch1_list, ch2_list, ch3_list, ch4_list`. A 0 pointer leaves that channel untouched.

- Row 0 is `SILENCE`. Each of its lists is `db 0 / dw END`: play sequence 0 (`MANUAL,REST,1,END`), then end.
- `KillTuneB` uses row 0, so the music channels go quiet by the normal list-end path (§5.3).

**`TblFxList` (`$5C7A`)** has 80 rows (SFX 1–80) of `dw ch1_seq, ch2_seq, ch3_seq, ch4_seq`.

- The pointers go **straight to sequences**. Each SFX channel's list pointer is set to `DummyFxLst-1`, so the sequence's `END` reads `DummyFxLst` (an `END` byte) and the channel stops.
- **Bit 15** of a pointer marks it **low priority**: it is skipped if that SFX channel is already playing. No pointer in this game sets it.

`InitTuneB`/`InitSfxB` start each channel with these fields:

| Field | Music | SFX |
|---|---|---|
| `MZ_STATUS` | $80 | $80 |
| `MZ_FLAGS` | 0 | 0 |
| `MZ_SEQ_CURR` | `DummyMzSeq` (`END`) | the SFX sequence |
| `MZ_LST_CURR` | list − 1 | `DummyFxLst` − 1 |
| `MZ_SEQ_LOOP` | 1 | 1 |
| `MZ_AUTO_LEN` | 0 (`MANUAL`) | 0 (`MANUAL`) |
| `MZ_NOTE_LEN` | $0101 | $0101 |

So a music channel reads its first list entry on the first frame. Nothing else is reset. `MZ_FLAGS` = 0 switches every effect off, but `MZ_DUTY`, `MZ_ENVELOPE` and the effect parameters keep whatever the previous tune or SFX left there.

### Tunes

| Row | List labels | Source heading | `sound.equ` |
|---|---|---|---|
| 0 | `SILENCE` | – | – |
| 1 | `TITLE1–4` | VICTORY TUNE | `SONG_WON` |
| 2 | `ADVANCE1–4` | LOSING TUNE | `SONG_LOST` |
| 3 | `COMPLETE1–4` | BONUS STAR TUNE | `SONG_GOTSTAR` |
| 4 | `GAMEOVER1–4` | BELLE'S WILDE RIDE | `SONG_WILDRIDE` |
| 5 | `INGAME1–4` | SHOOTING GALLERY | `SONG_TARGET` |
| 6 | `INTRO1–4` | INTRO TUNE | `SONG_UNKNOWN` |
| 7 | `FXA1–4` | – | `SONG_CHOPPER` |
| 8 | `FXB1–4` | – | `SONG_MATCH` (= `SONG_TRIVIA`) |
| 9 | `WANKER1–4` | – | `SONG_TITLE` |
| 10 | `GAYSONG1–4` | – | `SONG_WOLF` |
| 11–18 | `MANU`, `CHAMPIONS`, `TWOONE`, `MUFC`, `GAYJAMES`, `LOVE`, `JERK`, `DAFT` | – | not named |

The row labels are the source's own.

- **Rows 11–18 are in the ROM** but `sound.equ` gives them no name. The game's immediate `InitTune` calls use rows 1–3; 8 more calls pass the row in a register.
- **Seen in PyBoy:** row 9 plays on the title screen with all four music channels active.

## 3. Channel block (`CHANNEL_LENGTH` = 40)

Offsets as used through SP (`ld hl,sp+n`). During command handling DE has been pushed, so the code adds 2.

| Off | Name | Use |
|---|---|---|
| 0 | `MZ_RET` | the return address pushed by `call Mz60Hz` lands here |
| 2 | `MZ_STATUS` | bit 7 = channel on |
| 3 | `MZ_FLAGS` | bit 0 `EFF_V`, 1 `GLI_V`, 2 `DRUM`, 3 `REST`, 4 `EFF`, 5 `GLI`, 6 `VIB`, 7 `ARP` |
| 4 | `MZ_SEQ_CURR` (w) | sequence pointer |
| 6 | `MZ_LST_CURR` (w) | points at the current list entry |
| 8 | `MZ_SEQ_LOOP` | repeats left for the current sequence |
| 9 | `MZ_SEQ_TRAN` | transpose for the current sequence |
| 10 | `MZ_NOTE` | current note (after transpose) |
| 11–13 | `MZ_EFF_TRAN`, `_LEN`, `_LEN_V` | EFFON |
| 14 | `MZ_ENVELOPE` | NRx2 value for new notes (`ENV`) |
| 15 | `MZ_VOLUME` | NRx2 to write this frame; $FF = no write |
| 16 | `MZ_PERIOD` (w) | 11-bit period. Bit 15 = trigger ("INITIAL") |
| 18 | `MZ_DUTY` | NRx1 value (ch1/ch2) |
| 19 | `MZ_AUTO_LEN` | 0 = `MANUAL`, else `LENGTH` value |
| 20 | `MZ_NOTE_LEN` (w) | frame countdown (§4.3) |
| 22–24 | `MZ_GLI_TRAN`, `_LEN`, `_LEN_V` | GLION / SWEEP |
| 25 | `MZ_GLI_DELTA` (w) | |
| 27–28 | `MZ_VIB_LEN`, `_LEN_V` | VIBON |
| 29 | `MZ_VIB_DELTA` (w) | |
| 31–33 | `MZ_VIB_DEL_V`, `MZ_VIB_DEL`, `MZ_VIB_TRAN` | |
| 34 | `MZ_ARP_BASE` (w) | arpeggio list start |
| 36 | `MZ_ARP_CURR` (w) | arpeggio position |
| 38 | `MZ_DRUM_CURR` (w) | drum list position |

### RAM

| Address | Name | |
|---|---|---|
| $C09C / $C0D2 / $C108 / $C13E | `wMzChannel1–4` | music ch1–4. Blocks are 54 bytes apart; the driver uses 40 |
| $C174 / $C1AA / $C1E0 / $C216 | `wFxChannel1–4` | SFX ch1–4 |
| $C240 | `wMzSP` | game SP saved during `MzRefresh` |
| $C242 | `wMzNumber` | current tune |
| $C243 | `wFxNumber` | last SFX started |
| $C244 | `wMzPlaying` | nonzero while a music channel is on. At the end of the refresh, if it is 0, `wMzNumber` is cleared |
| $C245 | `wMzWavePtr` (w) | address of the last `WAVE` data |
| $FFE8 | `hChannelVol` | low byte of the current channel's shadow register (for the click guard) |
| $FFE9–$FFEC | `hShadowNR12/22/32/42` | last NRx2 value written per voice |

The source references `hActualNR32` only inside an `IF 0` block, so its address is not in the ROM.

## 4. Per-frame update (`MzRefresh`)

1. SP is saved, then `Mz60Hz` runs for SFX ch1–4.
2. `wMzPlaying` is cleared, then `Mz60Hz` runs for music ch1–4.
3. SP is restored and the registers are written. For each voice, the block used is the SFX block if its `MZ_STATUS` ≠ 0, otherwise the music block:

| Voice | Writes |
|---|---|
| ch1, ch2 | `MZ_VOLUME` → NRx2 and shadow, unless $FF; period low → NRx3; period high → NRx4; `MZ_DUTY` → NRx1 |
| ch3 | `MZ_VOLUME & $60` → NR32 and shadow, unless $FF; NR33; **NR34 = period high & $7F**; NR31 = 0 |
| ch4 | `MZ_VOLUME` → NR42 and shadow, unless $FF; period low → **NR43**; period high → **NR44**; NR41 = 0 |

4. If no music channel ran, `wMzNumber` is set to 0, so the same tune can be started again.

**What the writes mean:**

- **Volume.** `Mz60Hz` sets `MZ_VOLUME` = $FF at the start of every active frame. So NRx2 is only written on frames where a note, rest or channel end set it.
- **Trigger.** Bit 15 of `MZ_PERIOD` is set only on a note's first frame and cleared at the start of the next. ch1, ch2 and ch4 are retriggered once per note.
- **ch3 is never triggered by the refresh.** NR34 is masked with $7F. Only the `WAVE`, `TMP_WAVE` and `OLD_WAVE` commands write NR34=$80. Notes on ch3 only change NR33/NR34 and NR32, so ch3 plays legato. A rest or silence is NR32 = 0.
- **ch4 uses the period word as the noise registers.** The low byte is NR43 and the high byte is NR44. The `DRUM` lists supply these values directly.

### 4.1 `Mz60Hz` (one channel)

If `MZ_STATUS` bit 7 is clear, return. Otherwise:

1. Store the voice id in `hChannelVol` and `wMzPlaying`.
2. Set `MZ_VOLUME` = $FF and clear the trigger bit.
3. Count down `MZ_NOTE_LEN`.
   - **Still running:** run the current note's per-frame work (§6).
   - **At 0:** clear the frame flags (`DRUM`, `REST`, `EFF_V`, `GLI_V`) and read the sequence until a note, rest, drum, `HWREGS` or `SWEEP` sets a new duration, or the channel stops.

### 4.2 Sequence lists

Each list byte is one of:

| Byte | Meaning |
|---|---|
| `$00–$BF` | sequence number, an index into `TblMzSeq` (`$63B4`, 115 entries) |
| `$C0 n` `LOOP` | play the next sequence *n* times (0 = 256) |
| `$C2 t` `TRANS` | transpose the next sequence by signed *t* |
| `$C4 lo hi` `JUMP` | continue the list at that address. Used to loop tunes |
| anything else | end the channel (§5.3). The data uses `END` ($C6), or `DW END` |

**When a sequence ends:**
- **Repeats left:** `MZ_SEQ_LOOP` is decremented. While it is nonzero, the same sequence plays again with the same transpose.
- **No repeats left:** loop is reset to 1 and transpose to 0, then the next list entry is read. `TRANS` lasts for one sequence and its repeats.

**`SEQ42` is the hardware set-up sequence.** It is `POKE` NR52=$80, NR30=$80, NR10=0, NR51=$FF, NR50=$77, then `END`. Every tune's ch1 list starts with 42 except row 4 (`GAMEOVER1`), which starts with 0. The source heads it "INITIALIZATION"; the Little Mermaid copy adds "KEEP !".

### 4.3 Durations

- **New note.** `MZ_NOTE_LEN` low byte += length, high byte += 1 (+carry).
- **Each frame.** The low byte is decremented. At 0 the high byte is decremented, and the next event is read when it also reaches 0.
- **Lengths.** A length *n* lasts *n* frames, and 0 = 256. `TIE` adds 256 to the next length.
- **`LENGTH l`** makes every following event use *l* frames. **`MANUAL`** makes each event take a length byte.
- **The data uses tempo constants.** For example `TEMPO3 EQU 7`, `SQ3`=7 (semiquaver), `QV3`=14, `CR3`=28, `MN3`=56, `SB3`=112, with dotted and triplet versions. They are named with British note-value names.

## 5. Sequence bytes

| Byte | Meaning |
|---|---|
| `$00–$5F` | note C1–B8, plus `MZ_SEQ_TRAN`. Values `$60–$C3` are also treated as notes but read past the 96-entry period table |
| `$C4–$F2` | commands (even codes), dispatched through `TblMzCmd` (`$5117`) |

### 5.1 Commands

"Event" means the command takes a duration: a length byte under `MANUAL`, otherwise the `LENGTH` value.

| Code | Name | Args | Effect |
|---|---|---|---|
| `$C4` | `JUMP` | lo, hi | continue reading at the address |
| `$C6` | `END` | – | end of sequence (back to the list, §4.2) |
| `$C8` | `EXIT` | – | stop the channel (`MZ_STATUS`=0). Only used internally (`MzDummyExit`) |
| `$CA` | `LENGTH` | l | automatic length *l* for every event |
| `$CC` | `MANUAL` | – | each event takes a length byte |
| `$CE` | `TIE` | – | +256 frames on the next event |
| `$D0` | `REST` | (len) | **event**: silence (§5.3) |
| `$D2` | `GLION` | t, l | glide into each note (§6.1). Cancels `EFFON` |
| `$D4` | `GLIOFF` | – | |
| `$D6` | `EFFON` | t, l | each note starts *t* semitones away for *l* frames. Cancels `GLION` |
| `$D8` | `EFFOFF` | – | |
| `$DA` | `VIBON` | d, t, l | vibrato (§6.2). Cancels `ARPON` |
| `$DC` | `VIBOFF` | – | |
| `$DE` | `ARPON` | n | arpeggio table *n* (§6.3). Cancels `VIBON` |
| `$E0` | `ARPOFF` | – | |
| `$E2` | `ENV` | v | NRx2 value for following notes. On ch3 only bits 5–6 count (output level) |
| `$E4` | `DRUM` | n, (len) | **event**: play drum list *n* (§6.4) |
| `$E6` | `POKE` | a, v | write *v* to `$FF00+a` |
| `$E8` | `WAVE` | 16 bytes | load wave RAM (NR30=0, copy, NR30=$80, **NR34=$80**). Saves the data address in `wMzWavePtr` |
| `$EA` | `TMP_WAVE` | 16 bytes | the same without saving the address |
| `$EC` | `OLD_WAVE` | – | reload wave RAM from `wMzWavePtr` |
| `$EE` | `DUTY` | v | `MZ_DUTY` (written to NR11/NR21 every frame) |
| `$F0` | `SWEEP` | hi, lo, l, n, (len) | **event**: start at note *n* (no transpose) and subtract the word hi:lo from the period every frame for *l* frames |
| `$F2` | `HWREGS` | e, lo, hi, (len) | **event**: NRx2 = *e*, period = hi:lo (triggered), no effects |

**Usage in this game's data:**
- **Used:** `LOOP`, `TRANS`, `JUMP`, `END`, `LENGTH`, `MANUAL`, `REST`, `GLION`/`GLIOFF`, `VIBON`, `ARPON`/`ARPOFF`, `ENV`, `DRUM`, `POKE`, `WAVE` and `DUTY`.
- **Never used:** `EXIT`, `TIE`, `EFFON`/`EFFOFF`, `VIBOFF`, `TMP_WAVE`, `OLD_WAVE`, `SWEEP` and `HWREGS`.

### 5.2 New note

1. `MZ_NOTE` = byte + `MZ_SEQ_TRAN`. Then one of three setups runs:
   - **`EFF` on:** the period is set from `MZ_NOTE + MZ_EFF_TRAN`, and the effect timer is armed. Glide, vibrato and arpeggio setup are skipped.
   - **`GLI` on:** the glide is set up (§6.1). Vibrato and arpeggio setup are skipped.
   - **Otherwise:** the period is set from `MZ_NOTE`, then vibrato is set up if on, or else the arpeggio is reset if on.
2. `MZ_VOLUME` = `MZ_ENVELOPE`, the trigger bit is set, and the duration is read.

Vibrato and arpeggio skipped in step 1 start later: when the effect timer or the glide finishes.

### 5.3 Silence and the click guard

Three things silence a channel:
- a `REST`;
- the end of a drum list;
- the end of a list.

In each case the driver looks at the shadow of the voice's last NRx2 value. If `(shadow − 1) & $0F < 7`, the hardware envelope is already decreasing (direction 0, pace 1–7). The driver then **leaves the volume alone** and lets it fade. The source says this avoids "the nasty hardware click".

Otherwise:

| Event | Action |
|---|---|
| **`REST`** | `MZ_VOLUME` = 0 and retrigger. When the guard applies, a rest only stops the effects and does not retrigger |
| **List end** | `MZ_VOLUME` = 0. The sequence pointer is set to `MzDummyExit` (`EXIT`) with a 1-frame length, so NRx2=0 is written once and the channel stops the next frame. When the guard applies, the channel stops at once with no write |

ch3's shadow holds NR32 & $60, whose low nibble is always 0, so ch3 is always silenced by writing NR32=0.

## 6. Per-frame effects

On frames between events only one of these runs, checked in this order:

1. drum;
2. rest (nothing happens);
3. active glide;
4. active effect;
5. vibrato;
6. arpeggio.

### 6.1 `GLION t, l`

1. Δ = period(note + *t*) − period(note).
2. delta = Δ / (2*l*), computed by shifting, so ***l* must be a power of 2**.
3. The note starts at period(note) + *l*·delta, which is halfway to note+*t* in period terms (hence the source's "transpose 't'/2").
4. delta is subtracted every frame for *l* frames, ending exactly on the note.
5. Vibrato or arpeggio then starts.

`SWEEP` uses the same per-frame code with a fixed delta.

### 6.2 `VIBON d, t, l`

1. After a delay of *d* frames, delta = (period(note + *t*) − period(note)) / (4*l*) is added every frame.
2. The direction flips after the first *l* frames, then every 2*l* frames.
3. The period swings ±Δ/4 around the note with a cycle of 4*l* frames. The source describes this as "amplitude 't'/4, over 4'l' frames".

### 6.3 `ARPON n`

`TblMzArp` (`$5B2D`) has 31 lists. Each list is signed semitone offsets from `MZ_NOTE`, one per frame, and `$80` restarts the list.

- The constants name the chords: `MAJOR`, `MINOR`, `SEVENTH`, `FIFTHS`, `SPECIAL`, ….
- After `ARP3` comes an unlabelled list (`7`×10, `$80`) that no entry points to.
- `ARP4`'s first line (`5,5,3,3,0,0`, "EDB THANG") has no `$80`, so the list runs on through the next line (`5`×10, `$80`).

### 6.4 `DRUM n`

`TblMzDrum` (`$55E9`) has 22 entries. Each one is:

`db volume` then `db hi, lo` per frame … `db $FF`

1. The volume and the first pair are applied on the event's first frame, with trigger.
2. Each later frame loads the next pair, without trigger.
3. At `$FF` the channel rests (with the click guard).

On ch4 the pair is NR44:NR43, so a drum is a noise-clock sequence. The source's example (`$80,$03,$00,$04,$80,$FF`) is written for a pulse channel's period.

## 7. Sound effects

- 80 SFX, numbered from 1. Most use one or two voices: ch4 for drum-list noises, and ch3 with `WAVE` for the "FIFI" chirps.
- **SFX that use `WAVE` replace `wMzWavePtr`.** No data uses `TMP_WAVE` or `OLD_WAVE`. So after a ch3 SFX, music ch3 keeps the SFX waveform until the music's next `WAVE`.
- **A music voice stays silent after an SFX ends on it.** When an SFX channel stops, the music block takes over the voice again, but its `MZ_VOLUME` is $FF and there is no trigger. The voice stays quiet until the music's next note.

## 8. Tables (bank 5)

| Address | Table |
|---|---|
| `$5117` | `TblMzCmd` (24 words) |
| `$5529` | `TblMzFrq` (96 words, `2048 − (k / 2^octave)` from the C1–B1 constants 2004…1062) |
| `$55E9` | `TblMzDrum` (22) |
| `$5B2D` | `TblMzArp` (31) |
| `$5C7A` | `TblFxList` (80 × 8 bytes) |
| `$5EFA` | SFX sequences, in source order (`FX76`–`FX79`, `FX75`, `FX74`, `FX73`, `FX01`, …, `FX80` last) |
| `$631C` | `TblMzTune` (19 × 8 bytes) |
| `$63B4` | `TblMzSeq` (115 words) |
| `$649A` | `SEQ42`, `SILENCE`, then the tune lists and sequences up to `END_COD` = `$7888` |

## 9. Source versus ROM

The source assembles to the ROM with three differences. The ROM is the later build: its versions are shorter and match how *The Little Mermaid II* source writes the same code.

| # | Place | `sound.asm` | ROM |
|---|---|---|---|
| 1 | `InitFxChannel` (`MZ_LST_CURR`) | `ld BC,DummyFxLst-1` / `ld a,c` … `ld a,b` (lowercase `ld`, a hand edit) | `ld a,LOW(DummyFxLst-1)` … `ld a,HIGH(DummyFxLst-1)` (1 byte shorter) |
| 2 | `MzCommand` | `SUB JUMP` / `ADD A,LOW(TblMzCmd)` / … `HIGH(TblMzCmd)` | `ADD A,LOW(TblMzCmd-JUMP)` / … `HIGH(TblMzCmd-JUMP)` (2 bytes shorter) |
| 3 | `ARP28` | the first `DB` line ends in a comma | an extra byte **$71** after `12,12` |

Patch 3 is probably the original assembler's handling of the dangling comma. The arpeggio then contains a +113 step, which reads past the period table if it is ever used. No song in the data uses `ARP28` (`SPECIAL`).

## 10. Files

In `GBAudioLab\Ocean\rgbds\` (the original sources are left untouched):

| File | Contents |
|---|---|
| `build.py` | converts both games' original sources to RGBDS, applies the patches, assembles and compares with the ROMs |
| `tools\conv.py` | syntax converter: `LDIO`→`LDH`, `LDHL SP,n`→`LD HL,SP+n`, `LD [C],A`→`LDH [C],A`, `JP [HL]`, `ADD A`, column-0 `EQU`→`DEF`, labels without colons, trailing `DB` commas |
| `tools\patch.py`, `tools\BeautyAndTheBeast_rom.patch` | the three ROM-build patches above (each marked `[ROM build: …]` in the output) |
| `bb_ram.inc`, `ocean_hw.inc` | RAM addresses read from the ROM, and register names |
| `BeautyAndTheBeast_sound.asm` | generated RGBDS source (section `ROMX[$4EF0], BANK[5]`) |

```
python build.py
Beauty and the Beast               bank 05 $4EF0-$7887  10648 bytes, 0 mismatches
```

Built with RGBDS 0.9.4. RAM addresses and the SFX and title-tune behaviour were checked in PyBoy.
