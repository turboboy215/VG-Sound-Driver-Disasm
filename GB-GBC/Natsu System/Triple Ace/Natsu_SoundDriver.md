# Natsu System — Sound Driver (Triple Ace, Panel Action Bingo, Doraemon Kart, Aqualife)

Disassembly and documentation of the sound driver written by Ookina Fujisan at Natsu System. The credits of *Triple Ace* list him as "MUSIC PROGRAM", next to "MUSIC: GOMACHAN". The driver was later used, with a few changes, in games outside the company.

| Short name | File | Version |
|---|---|---|
| **TA7** | *Triple Ace (U) (Unreleased) [!].gb*, bank 7 (an unused copy, §7.2) | 1a |
| **TA** | *Triple Ace (U) (Unreleased) [!].gb* | 1b |
| **PAB** | *Panel Action Bingo (U) [!].gb* | 2 |
| **DK** | *Doraemon Kart (J) [S].gb* | 3 |
| **AQ** | *Aqualife (J) [C][!].gbc* | 3 |

The driver is small (about 700 bytes of code). It has four music channels, one per sound channel, and one sound effect on pulse channel 2:

- **Songs** have a 9-byte header (a tempo byte and four stream offsets) and four streams of 3-byte notes (note, length, gate) and 2–4-byte commands.
- **Commands:** a jump, a loop counter with "loop" and "jump if" commands, detune, end. Version 3 adds duty, envelope and wave commands.
- **Sound effects** are byte lists played on channel 2 (pulse 2), one note per frame, without volume or duty data.
- **Versions 1 and 2 never retrigger a note.** The pulse and wave channels are started once by `SoundInit` at a fixed volume. A note only writes the period and adds the channel to NR51; the note-off takes it out of NR51.
- **Version 3 retriggers every note**, and the music sets the pulse envelopes and the wave.

The versions:

- **1a (TA7)** is an older copy of Triple Ace's driver in bank 7 with its own songs. The game never calls it.
- **1b (TA)**: music in the timer interrupt; the song header's tempo byte is the timer modulo (TMA).
- **2 (PAB)**: music in VBlank, with a 16-bit tempo counter per channel. Its event reader has a bug with short events (§3.4).
- **3 (DK, AQ)**: a jump table in the sound bank, notes with trigger, commands `$F5`/`$F6`, a jump in sound effects, 7–8 waves, stop and resume. The music runs at a fixed 64 Hz; the tempo byte is ignored. DK and AQ have the same code; only addresses differ.

| | TA7 | TA | PAB | DK | AQ |
|---|---|---|---|---|---|
| ROM | 128 KB, MBC1 | 128 KB, MBC1 | 64 KB, MBC1 | 256 KB, MBC2 + battery | 1 MB, MBC5 + RAM + battery, GBC |
| Version | 1a | 1b | 2 | 3 | 3 |
| Driver code and tables | bank 7, `$4000–$4443` | `$2D7E–$321F` | `$33B3–$387B` | bank 2, `$4000–$444C` | bank 2, `$4000–$43DC`, waves `$5952–$59D1` |
| Song table | bank 7, `$4444` (8 entries) | bank 1, `$4000` (13) | bank 3, `$4000` (15) | bank 2, `$444D` (18) | bank 2, `$43DD` (16) |
| Songs | 7 | 12, plus an unreferenced template song | 12, plus an unreferenced template song | 18 (songs 0 and 9 empty) | 16 (song 0 empty) |
| Sound effects | 14 | 14 | 14 | 31 | 31 |
| Last byte of sound data | `$5C36` | `$7BEE` | `$5F1A` | `$5683` | `$59D1` |
| RAM | HRAM `$FFC1–$FFE9` | HRAM `$FFC3–$FFEB` | `$C165–$C1AA`, HRAM `$FFAF–$FFB3` | `$CBC0–$CBE3`, HRAM `$FFDE–$FFE2` | `$DF06–$DF29`, HRAM `$FFE0–$FFE4` |
| Disassembly | `rgbds\TA7_sound.asm` | `rgbds\TA_sound.asm` | `rgbds\PAB_sound.asm` | `rgbds\DK_sound.asm` | `rgbds\AQ_sound.asm` |
| Rebuild | **byte-identical**, 7,223 bytes | **byte-identical**, 16,529 bytes | **byte-identical**, 9,188 bytes | **byte-identical**, 5,764 bytes | **byte-identical**, 6,610 bytes |

Each file includes `rgbds\natsu_sound.inc` (registers, note names, data macros) and its own `rgbds\<game>_ram.inc` (RAM symbols). Build with RGBDS 0.9.1 (no warnings with `-Wall`):

```
rgbasm -Wall -I rgbds -o build\TA.o rgbds\TA_sound.asm
rgblink -o build\TA.gb build\TA.o
python tools\build.py all          (assembles, links and compares all five with the ROMs)
```

The linked file contains only the driver and the sound data. The driver code uses no macros; RAM fields and registers are named (`hMusicMask`, `rNR51` …). Sound data is written with macros (§2.7).

## Summary

- **Timing.**
  - TA: `SoundUpdate` runs in the timer interrupt at 4096 / (256 − TMA) Hz, with TMA from the song header ($C0: 64 Hz, $CA: 75.9 Hz, $B0: 51.2 Hz).
  - PAB: `SoundUpdate` runs every frame; a channel advances tempo × 2 / 256 ticks per frame (tempo $90: 67.2 ticks per second).
  - DK, AQ: `SoundUpdate` runs at 64 Hz (every 4th interrupt of a 256 Hz timer; AQ in double speed every 8th).
  - Sound effects advance one byte per frame (VBlank) in all games.
- **Pitch.** Period index *n* is C2 + *n* semitones (MIDI 36 + *n*). In the music, index 0 is the rest. TA and PAB's wave is two cycles of a sawtooth, so the wave channel sounds at the written pitch; DK and AQ's waves are mostly one cycle and sound an octave lower (§4.5).
- **Volume.** Versions 1 and 2 have none in the data: pulse 1 and 2 play at volume 7, the wave at 100 %, the noise with its table envelope. Version 3 sets NR12/NR22 with `$F6` (start: `$C7`).
- **Notes.** Length and gate in ticks. The note goes out of NR51 when the gate runs out. A note byte with bit 7 set reuses the last length and gate.
- **Sound effects** replace the music on pulse 2. The music keeps reading but does not write the channel.
- **Quirks** (§3.6):
  - a `detune` applies from the next update's read, not to the next note;
  - versions 1 and 3 leave the last note sounding when a channel ends;
  - PAB uses the gate length as the channel number after a short event;
  - DK/AQ's `$F6` and `$F5` skip their argument on some channels;
  - DK/AQ's `SoundResume` restarts ended channels;
  - sound effect bytes outside the period table play pointer values as periods (TA).
- **Verified** against the original ROMs in PyBoy (§9). A Python model written from this document reproduces **every timer and sound register write**: every song for 3,000 updates, every sound effect, 40 random mixes per game and synthetic test songs. In total 1,634,082 writes, 0 differences.

---

## 1. Interface

### 1.1 Entry points

| Routine | TA7 | TA | PAB | DK, AQ | |
|---|---|---|---|---|---|
| `SoundInit` | `$40A8` | `$2E28` | `$3487` | `$40EC` (table entries 0, 2) | sound on, registers set up, music stopped (§1.2) |
| `SoundPlay` | `$4070` | `$2DEE` | `$342F` | `$409F` (entry 1) | a = song number |
| `SoundUpdate` | `$410C` | `$2E98` | `$34EF` | `$413F` (entry 4) | one music update |
| `SfxPlay` | `$4000` | `$2D7E` | `$33B3` | `$4018` (entry 3) | a = sound effect number |
| `SfxUpdate` | `$4026` | `$2DA4` | `$33DD` | `$4042` (entry 5) | one sound effect byte |
| `SoundStop` | – | – | – | `$40D9` (entry 6) | music mask = 0, NR51 = 0 |
| `SoundResume` | – | – | – | `$40E2` (entry 7) | NR51 = `$FF`, music mask = `$0F` (§3.6) |

DK and AQ start bank 2 with a jump table of 8 `jp` instructions (`$4000`, `$4003` … `$4015`): `SoundInit`, `SoundPlay`, `SoundInit`, `SfxPlay`, `SoundUpdate`, `SfxUpdate`, `SoundStop`, `SoundResume`. `LoadWave` (`$43BF`, a = wave number) is internal.

The song data must be mapped when `SoundPlay` and `SoundUpdate` run (TA: bank 1, TA7: bank 7, DK/AQ: bank 2). PAB maps bank 3 itself:

- `SoundPlay` writes 3 to the game's bank variable `hRomBank` (`$FFAE`) and to the MBC, and leaves bank 3 mapped.
- `SoundUpdate` maps bank 3 and maps [`hRomBank`] again at the end.

### 1.2 SoundInit

| Step | TA7 | TA | PAB | DK, AQ |
|---|---|---|---|---|
| Timer | – | TMA = `$BA`, TAC = `$BA`, TAC = `$04` | – | – |
| Variables | music mask = 0 | mask = 0, sound effect off | mask = 0, sound effect off | mask = 0, sound effect off |
| NR52, NR51, NR50 | `$80`, 0, `$77` | same | same | same |
| NR10, NR11, NR21 | 0, `$80`, `$80` | same | same | same |
| NR12, NR22 | `$70` | `$70` | `$70` | `$08` (later `$C7`) |
| NR14, NR24 | `$80` (trigger) | same | same | same |
| NR41, NR42, NR43, NR44 | 0, `$F1`, `$30`, `$C0` | same | same | 0, `$08`, `$30`, `$80` |
| Wave | NR30 = 0, the 16-byte wave copied | same | same | `LoadWave(0)`: NR30 = 0, copy, NR30 = `$80` |
| NR31, NR32, NR30, NR34 | 0, `$20`, `$80`, `$80` | same | same | 0, `$20`, `$80`, `$C0` |
| Last | – | – | – | NR12 = NR22 = `$C7` |

In versions 1 and 2 this is the only trigger of pulse 1, pulse 2 and the wave channel. They keep sounding (volume 7, no envelope; wave at 100 %) and are only switched in NR51.

### 1.3 SoundPlay

1. TA, PAB, DK, AQ: `SoundInit` first. It stops a running sound effect.
2. The header address from `SongTable` [a] is kept as the **song base** (jumps are relative to it).
3. **Tempo byte** (header byte 0):
   - TA7, TA: written to TMA;
   - PAB: × 2 (16 bits) to `wTempo`;
   - DK, AQ: read and ignored.
4. For each channel: wait = 1, gate = 1, pointer = base + offset. Also:
   - PAB clears the last length and gate, the loop counter, the detune and the low counter bytes;
   - DK and AQ clear the loop counter;
   - TA7 and TA clear nothing else: the last length and gate, the loop counter and the detune come from the previous song.
5. TA7 only: `SoundInit` now (it clears the mask).
6. Music mask = `$0F`. The first notes are read at the next `SoundUpdate`.

The index is doubled in 8 bits (`add a, a`), so songs 128 and above wrap. `SfxPlay` uses `rlca`.

### 1.4 Callers

| | SoundUpdate | SfxUpdate | SoundPlay, SfxPlay | Measured |
|---|---|---|---|---|
| TA | timer interrupt (`$0050` → `$01E5`, bank 1 mapped, `$01EF`) | VBlank handler `$01D0` | `SoundPlay` through `$2AA7` (maps bank 1); `SfxPlay` from `$2ACC`; `SoundInit` from `$025D`, `$08D9`, `$0BEB`, `$288F` | music rate = timer rate |
| PAB | VBlank handler `$387C` → `$3883` | `$3886`, right after | `SoundPlay` from 13 places, `SfxPlay` from 24 | one update per frame |
| DK | timer handler `$026F`: every 4th interrupt (TMA `$F0`, TAC 4: 256 Hz) | VBlank, `$025A` | wrappers in ROM0: `$01CD` (init), `$01DE` (SoundPlay; does nothing if the song is already [`$CBE9`]), `$01D2` (SfxPlay; skipped while [`$CBE6`] ≠ 0) | 64 Hz |
| AQ | timer handler `$030F`: every 4th interrupt, every 8th in double speed | VBlank, `$02FA` | `$0235` (init), `$0246` (SoundPlay; waits while a sound effect plays, skips the same song), `$023A` (SfxPlay; skipped while [`$DF2A`] ≠ 0) | 64 Hz |

`SoundStop` and `SoundResume` are not called by DK or AQ. TA7's routines are not called at all.

---

## 2. Data format

### 2.1 Song header

```
db tempo                      ; TMA (TA7, TA) / tempo (PAB) / ignored (DK, AQ)
dw ch0 - header, ch1 - header, ch2 - header, ch3 - header
```

Channels 0–3 are pulse 1, pulse 2, wave and noise. An unused channel points at a `$FF`. Most songs have one at offset 9, right after the header; it is often left over and not referenced.

### 2.2 Events

A channel reads until a note or rest, or the end. Commands are read in the same update.

| Bytes | Macro | Meaning |
|---|---|---|
| `$01–$7F` *len* *gate* | `note A_4, len, gate` / `noise $10, len, gate` | note; *len* ticks to the next event, the note-off after *gate* ticks |
| `$00` *len* *gate* | `rest len, gate` | no new note; the previous note continues until its own gate |
| `$81–$EF` | `note_r A_4` / `noise_r $11` | note with the last length and gate |
| `$80` | `rest_r` | rest with the last length and gate |
| `$F0` *offset* | `jump .label` | continue at song base + offset |
| `$F1` *n* | `loop_set n` | loop counter = *n* |
| `$F2` *n* *offset* | `loop n, .label` | counter + 1; jump unless the counter was *n* |
| `$F3` *n* *offset* | `loop_if n, .label` | jump if the counter is *n* |
| `$F4` *n* | `detune n` | detune = *n* (added to the period low byte) from the next read (§3.6) |
| `$F5` *x* | `nrx1 x` / `wave n` | version 3: NR11 / NR21 = *x*; wave channel: `LoadWave(x)`; noise: no argument (§3.6) |
| `$F6` *x* | `nrx2 x` | version 3: NR12 / NR22 = *x*; channels 2 and 3: no argument (§3.6) |
| `$F5–$FE` (versions 1, 2), `$F7–$FE` (version 3) | `cmd_x b` | one byte, no effect |
| `$FF` | `snd_end` | the channel stops |

**Lengths.** *len* and *gate* are ticks; a tick is one `SoundUpdate` in versions 1 and 3.

- *len* = 0 is 256 ticks in versions 1 and 3 and 0 ticks in version 2.
- *gate* ≥ *len*: the note is not turned off before the next event (legato in effect; the next note does not retrigger in versions 1 and 2).
- *gate* = 0: the note-off comes after 256 ticks.

**Loops.** There is one counter per channel. The data uses two patterns:

```
    loop_set 0
.a  ...                 ; played n + 1 times
    loop n, .a

    loop_set 0
.b  ...
    loop_if 1, .second  ; second time through: other ending
    ...                 ; first ending
    loop_set 1 / jump .b
```

A `loop` that is done leaves the counter at *n* + 1. Jump offsets are from the song header, so a stream cannot be shared between songs without changing them.

### 2.3 Notes and periods

`PeriodTable` has 84 entries (C2–B8); entry 0 is C2, 65.4 Hz. The note byte is the index (the music uses 1–77).

- **Tone channels:** NRx3 = low byte + detune, NRx4 = high byte + carry (version 3: | `$80`, trigger).
- The index is doubled in 8 bits, and indices above 83 read the bytes after the table: the sound effect table and data (TA, PAB, TA7) or `LoadWave` and the waves (DK, AQ).
- **Noise channel:** the low nibble of the byte indexes `NoiseTable` (pairs NR42, NR43); NR44 = `$C0` (versions 1, 2: trigger with length, NR41 = 0 gives 1/4 s) or `$80`. The data uses `$10`–`$16`, i.e. entries 0–6.

| Noise table | Entries |
|---|---|
| TA, PAB | `F1 70`, `C1 50`, `81 30`, `81 30`, `81 30`, `C1 50`, `C1 50`, `C1 50`, `C1 50` |
| TA7 | the first 3 |
| DK, AQ | `C1 71`, `92 51`, `81 30`, `D2 00`, `E7 00`, `D2 71`, `B2 61`, `B2 62`, `B2 63` |

### 2.4 Detune

`$F4` *n* stores *n* in the channel record. Each read of the channel first copies it to a global `hDetune`, which the notes of that read use. A detune therefore applies from the next update in which the channel reads. The data uses 0, 1 and 2; a value of 1 raises A4 by about 5 cents.

The sound effects use the global value too: whatever the last music read left.

### 2.5 Sound effects

`SfxTable` points to byte lists, one byte per `SfxUpdate` (per frame):

| Byte | Macro | Meaning |
|---|---|---|
| `$FF` | `sfx_end` | end: pulse 2 out of NR51, NR22 = `$70` (version 3: `$A0`), NR24 = `$80`; the music has the channel again |
| `$00` | `sfx_off` | pulse 2 out of NR51 for this frame |
| `$F0` *addr* | `sfx_jump label` | version 3: continue at the address (not used in the data) |
| other | `sfx C_6, …` | period index = byte − 24 (versions 1, 2) or the byte itself (version 3); written like a music note on pulse 2, with the global detune |

`SfxPlay` sets the pointer and a counter of 1. If no sound effect was running, it sets NR22 = `$C0` (volume 12, no envelope) and NR24 = `$80`. While the pointer is set, the music's notes and note-offs on channel 1 do nothing. A new `SfxPlay` replaces a running one without that write.

In version 3 the sound effect notes retrigger pulse 2 every frame. In versions 1 and 2 they only change the period.

TA's sound effects 2 and 5 use 17 bytes whose index is above 83 (`$6C`–`$7A`). These play the sound effect pointers as periods (for example `$30F1`, written as NR23 = `$F1`, NR24 = `$30`: about 72 Hz). The disassembly writes them as `sfx_x`.

### 2.6 Waves

| | Waves | Notes |
|---|---|---|
| TA7, TA, PAB | one: `01 23 45 67 89 AB CD EF` twice | two sawtooth cycles per 32 samples: the wave channel sounds at the written pitch |
| DK | 7 at `$43DD`: 0 `DD…22` (square), 1 rising ramp, 2 the sawtooth above, 3 falling ramp, 4 sine, 5 triangle, 6 an asymmetric wave | one cycle each except wave 2 |
| AQ | the same 7 and an 8th (`FF FF FF FF 77 77 77 77 88 88 88 88 00 00 00 00`) at `$5952` | |

`LoadWave(n)` copies 16 bytes from `WaveTable` + swap(*n*) (so *n* ≥ 16 reads elsewhere). It does NR30 = 0 before the copy and NR30 = `$80` after it. DK's data never changes the wave; AQ's uses waves 0 and 1.

### 2.7 Macros (`natsu_sound.inc`)

- Notes: `C_2`, `Cs2`, `D_2`, … `B_8` (index 0–83). `note`, `note_r`, `rest`, `rest_r`, `noise`, `noise_r`.
- Commands: `jump`, `loop_set`, `loop`, `loop_if`, `detune`, `nrx1`, `wave`, `nrx2`, `cmd_x`, `snd_end`.
- Songs: `song SongName` (label and jump base), `header tempo, .ch0, .ch1, .ch2, .ch3`.
- Sound effects: `sfx` (several notes; the version's offset of 24 is in `SFX_OFS`), `sfx_off`, `sfx_end`, `sfx_jump`, `sfx_x`.
- Labels: `.chN` channel starts, `.lXXXX` jump targets. Bytes the driver never reads are marked `; not reached` (§7.1).

---

## 3. Sequencer

### 3.1 Channel record

| Offset | Name | |
|---|---|---|
| 0 | `CH_WAIT` | ticks to the next event (version 2: high byte of a 16-bit counter) |
| 1 | `CH_GATE` | ticks to the note-off (version 2: high byte) |
| 2–3 | `CH_PTR` | stream pointer |
| 4, 5 | `CH_LEN`, `CH_GLEN` | last length and gate (for `$80`–`$EF`) |
| 6 | `CH_COUNT` | loop counter |
| 7 | `CH_DETUNE` | detune |
| 8, 9 | `CH_WAIT_LO`, `CH_GATE_LO` | version 2: low bytes |

Records are 8 bytes, 16 in PAB (bytes 10–15 unused).

### 3.2 One update (versions 1 and 3)

For channels 0 to 3 with their bit set in the music mask (the mask is read once, at the start):

1. wait − 1. At 0: **read events** (§3.3) and go to the next channel.
2. Otherwise gate − 1. At 0: **note-off** (§4.3).

The gate keeps counting after the note-off, so the same note-off repeats every 256 ticks (it only rewrites NR51).

### 3.3 Reading events

1. `hDetune` = the channel's detune.
2. Commands are carried out until a note byte (`$00–$EF`) or `$FF`.
3. Note byte: if its low 7 bits are not 0, **note-on** (§4.2). The length and gate come from the stream, or from the record for bit 7.
4. Wait = length, gate = gate, pointer stored, last length and gate stored.

The note-on comes before the length is known, and a rest does nothing to the channel.

At `$FF` the mask bit of the channel is cleared. Versions 1 and 3 also store "length" and "gate" there, from the routine's registers:

- the length is the last value of register c: the mask shifted by channel + 1, or a value left by the last command;
- the gate is the mask byte (`$FE`, `$FD`, `$FB` or `$F7`).

Both end up in the record's last length and gate, which the next song still uses for a `note_r` before its first full note (§1.3).

### 3.4 Version 2 (PAB)

Each record has two 16-bit counters, wait (bytes 0, 8) and gate (1, 9). Every update subtracts `wTempo` (header byte × 2) from the wait of each running channel.

- **Borrow** (the wait went below 0): read events (as §3.3). For each note:
  1. the new wait high byte = old high byte + length;
  2. the gate high byte = old high byte + gate, with the low byte copied from the wait;
  3. if the addition did not carry (the wait is still below 0), the next event is read at once.

  The fraction is kept, so the tempo does not drift.
- **No borrow:** the gate counter is decreased the same way; a borrow is the note-off.

So a tick lasts 256 / (2 × tempo) frames. Tempo `$80` is one tick per frame; tempo `$90` is 1.125 ticks per frame.

**Bug: the channel number after a short event.** When an event leaves the wait below 0 (length 0, or the counter far behind), the routine reads the next event with register b still holding that event's gate length, not the channel number. The record and pointer are still the right channel's. But:

- the note-on goes to channel *gate* (registers `$FF13` + 5 × *gate*; for a gate of 4 to 13 these are other I/O registers);
- the loop commands use that "channel's" counter;
- `$FF` clears that channel's mask bit. The real channel keeps a stale pointer and reads the same `$FF` again on every update.

The data has no length 0 and every channel starts with a full note, so this never happens in the game.

`$FF` in version 2 first does a note-off (§4.3).

### 3.5 Starting and stopping

- `SoundPlay` restarts all four channels (§1.3).
- A channel stops at `$FF`. The other channels go on; the song ends when the mask is 0.
- DK, AQ `SoundStop`: mask = 0, NR51 = 0. `SoundResume`: NR51 = `$FF`, mask = `$0F`.
- There is no fade, no pause of a single channel and no volume control.

### 3.6 Quirks and bugs

- **Detune from the next read.** `$F4` only stores the value; the note right after it, in the same read, still uses the old one (§2.4).
- **A channel's last note keeps sounding** after `$FF` in versions 1 and 3 if its gate had not run out: the channel is no longer updated, so the note-off never comes. Version 2 does a note-off at `$FF`.
- **PAB's channel number** after a short event (§3.4).
- **`$F6` on channels 2–3 and `$F5` on channel 3** (version 3) do not read their argument: the next byte is read as an event. The data never uses them there.
- **`SoundResume` restarts ended channels.** It sets the mask to `$0F`, so a channel that had reached `$FF` goes on reading the bytes after it as events.
- **Sound effects and the music on pulse 2.** While an effect plays, the music's `$F5` and `$F6` still write NR21 and NR22. After an effect, NR22 is `$70` (version 3: `$A0`). In version 3 the music keeps that envelope until its next `$F6`, so pulse 2 can play without decay after a sound effect.
- **Indices above 83** read whatever follows `PeriodTable` (§2.3, §2.5).
- **TA7's `SoundInit`** does not stop the sound effect, and its `SoundPlay` calls it after setting up the channels.

---

## 4. Output

### 4.1 Registers per note

| | Versions 1, 2 | Version 3 |
|---|---|---|
| Pulse, wave | NRx3 = period low + detune, NRx4 = period high + carry (no trigger), NR51 \|= channel bits | the same, NRx4 with `$80` |
| Noise | NR42, NR43 from the table, NR44 = `$C0`, NR51 \|= `$88` | NR44 = `$80` |
| Note-off | NR51 &= ~(`$11` << channel) | the same |

NR51 is read back from the register each time.

### 4.2 Note-on

On channel 1 (pulse 2), while a sound effect plays, the note-on does nothing. The channel bits are `$11`, `$22`, `$44`, `$88`; a note-on always sets both sides.

### 4.3 Note-off

The channel is taken out of NR51 (not channel 1 during a sound effect). The registers are not touched: in versions 1 and 2 the channel keeps running unheard at the last period. The next note puts it back in NR51 at the new period, without a new attack.

### 4.4 Volume

- **Versions 1 and 2:** NR12 = NR22 = `$70` from `SoundInit` (volume 7 of 15, no envelope), NR32 = `$20` (100 %). Notes never change them; a sound effect's end writes NR22 = `$70` again.
- **Version 3:** NR12 = NR22 = `$C7` (volume 12, decreasing, pace 7) from `SoundInit`. `$F6` sets them, for example `$C0`, `$A0`, `$93`, `$B4`. Every note retriggers the envelope.
- **Noise:** the table envelope (`F1`, `C1`, `81` … start volume and decay).

### 4.5 Pitch of the wave channel

The channel plays 32 samples per period cycle, half the rate of a pulse channel for the same period. With TA and PAB's wave (two sawtooth cycles per 32 samples) it sounds at the pulse pitch. DK and AQ's waves 0, 1 and 3–7 have one cycle and sound an octave lower; wave 2 is TA's sawtooth.

---

## 5. Version differences

| | 1a (TA7) | 1b (TA) | 2 (PAB) | 3 (DK, AQ) |
|---|---|---|---|---|
| Timing | timer (TMA from the header) | timer (TMA from the header) | VBlank, 16-bit tempo counters | 64 Hz timer, tempo byte ignored |
| `SoundPlay` | sets the channels, then `SoundInit` | `SoundInit`, then the channels | `SoundInit`, clears the records, maps bank 3 | `SoundInit`, clears the loop counter |
| `SoundInit` | no timer, sound effect not stopped | timer set, effect stopped | effect stopped | effect stopped, NRx2 `$C7`, `LoadWave(0)` |
| Note trigger | no | no | no | yes |
| `$F5`, `$F6` | no effect | no effect | no effect | duty, wave, envelope |
| Length 0 | 256 ticks | 256 ticks | 0 ticks | 256 ticks |
| `$FF` | no note-off | no note-off | note-off | no note-off |
| Sound effects | byte − 24, NR22 = `$70` at the end | same | same | the byte, `$F0` jump, NR22 = `$A0` |
| Noise table | 3 entries | 9 | 9 | 9 (other values) |
| Waves | 1 | 1 | 1 | 7 (DK), 8 (AQ) |
| Interface | routines in bank 7 | ROM0 | ROM0 | jump table in bank 2, stop and resume |
| RAM | HRAM | HRAM | WRAM + HRAM | WRAM + HRAM |

TA7 and TA are the same code apart from `SoundPlay`, `SoundInit` and the noise table; TA7 looks older (no timer setup, no stopping of the sound effect). PAB rewrote the timing; DK and AQ go back to TA's 8-byte records and simple counters, add the trigger and the register commands, and move everything into one bank.

---

## 6. RAM

| Field | TA7 | TA | PAB | DK | AQ |
|---|---|---|---|---|---|
| music mask (`MusicMask`) | `$FFC1` | `$FFC3` | `$C165` | `$CBC0` | `$DF06` |
| channel records (`Channels`) | `$FFC2` (4 × 8) | `$FFC4` (4 × 8) | `$C166` (4 × 16) | `$CBC1` (4 × 8) | `$DF07` (4 × 8) |
| sound effect pointer (`SfxPtr`), high byte 0 = none | `$FFE2` | `$FFE4` | `$C1A6` | `$CBE1` | `$DF27` |
| sound effect wait (`SfxWait`) | `$FFE4` | `$FFE6` | `$C1A8` | `$CBE3` | `$DF29` |
| event byte (`Event`) | `$FFE5` | `$FFE7` | `$FFAF` | `$FFDE` | `$FFE0` |
| song base (`SongBase`) | `$FFE7` | `$FFE9` | `$FFB1` | `$FFE0` | `$FFE2` |
| detune of the current read (`Detune`) | `$FFE9` | `$FFEB` | `$FFB3` | `$FFE2` | `$FFE4` |
| tempo × 2 (`wTempo`) | – | – | `$C1A9` | – | – |

---

## 7. Data

### 7.1 Songs and sound effects

| | Songs | Notes | Rests | Commands | Sound effect bytes |
|---|---|---|---|---|---|
| TA7 | 7 | 2,975 | 152 | 128 | 235 |
| TA | 12 | 8,107 | 708 | 358 | 303 |
| PAB | 12 | 4,145 | 818 | 151 | 235 |
| DK | 18 | 2,144 | 73 | 204 | 367 |
| AQ | 16 | 2,204 | 30 | 278 | 367 |

Lengths from the song start (`logs\songstats.log`, in music updates):

- **TA:** 10 looping songs (periods 576–7,296 updates); songs 10 and 11 end after 865 and 1,585 updates.
- **PAB:** songs 2–8 and 13 loop; 9–12 are jingles of 140–258 updates. Song table entries 0, 1 and 14 are 0.
- **DK:** songs 0 and 9 are empty; 1–5 and 17 loop; 6–8 and 16 are jingles; 10–15 are 5–30 updates long (a note or a few).
- **AQ:** song 0 is empty; 1–10 and 15 loop; 11–14 are jingles.
- **TA7:** all 7 loop; songs 6 and 7 only after about 195,000 updates, because their channels have loops of different lengths.

**Not reached.** The data has bytes the driver never reads, marked in the disassembly:

- the `$FF` after a header, where the four offsets do not use it;
- a `$FF` after each stream's final `jump`;
- `$00 $1A` (a DOS end-of-file mark) at the end of most songs (TA, TA7, PAB): each song was a separate file;
- TA's and PAB's unreferenced template song (`aa 0a 00 09 00 0a 00 09 00 ff 20 14 0f ff`: one note on channels 0 and 2); DK and AQ's song 0 is the same bytes with all four offsets at the `$FF`;
- TA7: three unreferenced stream parts in song 6 (`$5756`, `$5806`, `$58BC`).

### 7.2 Triple Ace's bank 7

Bank 7 holds the driver (version 1a) with its own song table, 7 songs and 14 sound effects. No code calls it. Only song 5 is close to a song in bank 1: about 90 % of its bytes match TA's song 5, an earlier version of it. The other six have no close match in bank 1 (byte comparison) and are probably unused music.

### 7.3 Sound effects

- TA, TA7, PAB: 14 each; TA's effects 2 and 5 use indices outside the table (§2.5).
- DK, AQ: 31 each, the same data in both. Effects 0 and 25–30 are a single `$FF`. No effect uses `$F0`.

---

## 8. Notes for conversion (MIDI)

**Timing.** One MIDI tick per tick:

- TA: 4096 / (256 − header byte) ticks per second;
- DK and AQ: 64 per second;
- PAB: 59.73 × tempo / 128 per second. The fraction carries over, so lengths are exact in units of 1/256 tick.

**Pitch.** MIDI note = 36 + index.

- Wave channel: the same for TA and PAB; 12 lower for DK and AQ's one-cycle waves, the same for wave 2.
- Detune: +*n* in the period low byte (a few cents; pitch bend if wanted), from the next read on.

**Notes.**

- A note lasts min(*gate*, *len*) ticks.
- When *gate* ≥ *len*, versions 1 and 2 glide into the next note without a new attack: tie, or legato.
- A rest does not end the previous note; only its gate does.
- The last note of a channel that ends with *gate* ≥ *len* never ends (versions 1, 3).

**Volume.**

- Versions 1 and 2: constant (pulse velocity about half, wave full).
- Version 3: `$F6` → velocity from the high nibble, with a decay of pace × 1/64 s per step.

**Noise.** The low nibble indexes the noise table; map the entries to drum keys.

**Loops.** Expand `loop` (*n* + 1 passes) and follow `loop_if` with the counter. The final `jump` is the song loop.

**Sound effects.** Channel 2 only, one note per frame (59.73 Hz). Skip them for music.

---

## 9. Verification

**Byte-exact rebuild** of the driver and all sound data of each build (`tools\build.py`, `logs\build.log`). The compared ranges are in `rgbds\<game>.ranges`.

**Driver against emulator** (`tools\verify_emu.py`, PyBoy 2.x).

- **Harness.** A small stub in WRAM (`$D800`) replaces the game: interrupts off; each step maps the data bank and calls one routine with a given a.
- **Logging.** Hooks on every driver instruction that writes TMA, TAC, `$FF10–$FF3F` or wave RAM log (step, register, value). A run of consecutive writes gets one hook, because PyBoy can stall on two hooks in a row at a frame boundary.
- **The model.** `tools\model_natsu.py` is a Python model written from this document, working on the RAM layout of each game. It produces the same log, and the two are compared write by write.

| Test | TA7 | TA | PAB | DK | AQ |
|---|---|---|---|---|---|
| Every song alone, 3,000 updates; every sound effect over a song, 400 frames; 40 random mixes of 6,000 calls (`SoundPlay`, `SfxPlay`, `SoundInit`, `SoundStop`/`SoundResume`, updates) (`logs\verify_all.log`) | 61 runs, 300,668 writes, 0 differ | 66 runs, 374,476 writes, 0 differ | 66 runs, 344,370 writes, 0 differ | 89 runs, 254,123 writes, 0 differ | 87 runs, 252,524 writes, 0 differ |
| Synthetic songs, 4 scenarios of 4,000 calls (`tools\synth_test.py`) | 13,005 writes, 0 differ | 13,240 writes, 0 differ | 42,844 writes, 0 differ | 19,416 writes, 0 differ | 19,416 writes, 0 differ |

**Synthetic tests** write patched ROMs to `test\`:

- Song 1 becomes a test song with every command, lengths 0, gates 0 and ≥ length, indices up to 127, detunes with carry, ignored commands, `$F5`/`$F6` on all four channels, every usable noise index and wave numbers beyond the table.
- Sound effect 0 has notes, offs, bytes outside the table and (version 3) a jump.
- Table indices whose bytes are hooked instructions are left out, since PyBoy reads its hook opcode there.

**What the comparison found** in the first model:

- **NR51 reads as 0** when PyBoy's sound emulation is off. The harness turns it on.
- **`$F6` on channel 2** (DK mix 18, after `SoundResume` had restarted ended channels): the argument is not read.
- **PAB's channel number after a short event** (synthetic tests).

**Sanity checks** (`tools\sanity_check.py`, `logs\sanity.log`). Deliberately wrong models are caught:

| Wrong model | Runs that differ |
|---|---|
| TA: `SoundInit` at the end of `SoundPlay` (TA7's order) | 12 of 12 songs |
| TA: detune used by the note in the same read | 9 of 12 songs |
| TA: note-off at the end of a channel | 2 of 12 songs (the two that end) |
| TA: sound effect bytes without the −24 | 12 of 12 mixes |
| DK: notes without the trigger bit | 16 of 18 songs (the other two are empty) |
| DK: `$F6` reads its argument on channels 2–3 | 4 of 4 synthetic |
| DK: `SoundResume` does not set the mask | 12 of 12 mixes |
| PAB: channel number restored after a short event | 4 of 4 synthetic |
| AQ: detune used in the same read | 15 of 16 songs |

**Song statistics** (`tools\songstats.py`) run the model from each song start until the channel state repeats.

**Not verified:**

- the games' own code beyond the callers in §1.4;
- which song or effect is used where;
- anything on hardware. NR51 is read back as written, as on the hardware.

---

## 10. Files

| File | Contents |
|---|---|
| `rgbds\<game>_sound.asm` (TA7, TA, PAB, DK, AQ) | driver code, tables and all sound data |
| `rgbds\natsu_sound.inc` | registers, record offsets, note names, data macros |
| `rgbds\<game>_ram.inc` | RAM symbols per game |
| `rgbds\<game>.ranges` | the ranges compared by `build.py` |
| `tools\gen_natsu.py` | generates the `.asm`, RAM include and ranges from the ROM: `python tools\gen_natsu.py all` |
| `tools\natsufmt.py` | per-game layout, header, stream and sound effect parsers (a base for a converter) |
| `tools\annot.py` | routine names (TA's, carried to the other builds by code alignment) |
| `tools\build.py` | assemble, link, compare |
| `tools\emu.py`, `model_natsu.py`, `verify_emu.py`, `synth_test.py`, `sanity_check.py` | emulator harness, model and checks; PyBoy and RGBDS needed |
| `tools\songstats.py`, `stats.py`, `coverage.py` | song lengths, command counts, data coverage |
| `tools\sm83.py`, `trace.py`, `d.py`, `xref.py`, `find.py` | disassembler, recursive tracer, listing, cross references |
| `logs\*.log` | outputs of the checks |

The tools read the ROMs under their original names from the folder that holds `tools\` and `rgbds\` (or from `roms\TA.gb`, `PAB.gb`, `DK.gb`, `AQ.gbc` if that folder exists). `build\` and `test\` are created by the tools.
