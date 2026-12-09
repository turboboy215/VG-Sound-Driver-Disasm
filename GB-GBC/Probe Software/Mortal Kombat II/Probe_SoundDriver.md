# Probe Software — Sound Driver (Mortal Kombat II, Jelly Boy, The Pagemaster)

Disassembly and documentation of the sound driver in *Mortal Kombat II (U) [!].gb* (MK2), *Jelly Boy (U).gb* (JB) and *Pagemaster, The (E) [S][!].gb* (PM). The driver is a self-contained ROM bank that starts with the text `(C)Probe`. It is a small MIDI player:

- **Songs** are lists of tracks, and **tracks** are streams of MIDI-like events: notes with velocity, deltas at 96 ticks per quarter note, program changes, tempo in BPM, loops.
- **8 tracks** play at once on the 4 hardware channels. Channels are **allocated per note**, by priority. Any track can land on ch1, ch2 or ch3. Noise instruments always go to ch4.
- **Instruments** hold the volume envelope, duty or wave, a transpose and a pitch LFO.
- Every track ends with `$FF $01`, which looks like a converter's end-of-track marker.

There are two versions:

- **MK2** is the early version. It has a software ADSR envelope (levels 0–255) that is rewritten to NRx2 with a retrigger, a pitch-bend command, and a simple fixed-length noise channel.
- **JB and PM** share the later version, with byte-identical code except `SoundInit`. Envelopes there use the hardware envelope with a software attack ramp, and the noise channel is a full channel.

The sequencer, the event format and the jump table are the same in both versions.

| | Mortal Kombat II | Jelly Boy | The Pagemaster |
|---|---|---|---|
| ROM | 256 KB, MBC1 | 256 KB, MBC1 | 256 KB, MBC1, SGB |
| Driver bank | `$0F` | `$02` | `$0A` |
| Code | `$4000–$4B58` | `$4000–$4C1C` | `$4000–$4C2B` |
| Tables | `$4B59–$4DA7` | `$4C1D–$4D3C` | `$4C2C–$4DBD` |
| Instruments | 42 × 10 bytes | 28 × 6 bytes | 31 × 6 bytes |
| Songs | 29 (5 music, 24 sfx), `SongTable` `$5E1D` | 39 (12 music, 27 sfx), `SongTable` `$7EE6` | 37 (13 music, 24 sfx), `SongTable` `$7F76` |
| End of driver data | `$5E56` (rest of the bank is game data) | `$7F33` (rest is game data) | `$7FBF` (rest is `$FF`) |
| `SoundUpdate` called from | timer interrupt, **60.24 Hz** | timer interrupt, **64 Hz** | LCD STAT interrupt, once per frame (**59.73 Hz**) |
| Disassembly | `rgbds\MK2_sound.asm` + `mk2_ram.inc` | `rgbds\JB_sound.asm` + `jb_ram.inc` | `rgbds\PM_sound.asm` + `pm_ram.inc` |
| Rebuild | **byte-identical**, 7,767 bytes | **byte-identical**, 16,180 bytes | **byte-identical**, 16,320 bytes |

Build (RGBDS 0.9.1, no warnings with `-Wall`):

```
rgbasm -Wall -o JB.o JB_sound.asm
rgblink -o JB.gb JB.o
python ..\tools\verify.py "..\Jelly Boy (U).gb" JB.gb 2 4000 7F34
```

The other two games build the same way:

- `MK2_sound.asm`: verify with bank `F`, range `4000 5E57`.
- `PM_sound.asm`: verify with bank `A`, range `4000 7FC0`.

The linked file contains only the driver bank; all other banks are filler. Song data is written with the macros in `probe_sound.inc` (§2.5). Driver code uses no macros.

## Summary

- **Format.** Each event is followed by a delta, except the `$9x` gate commands. Deltas are 1 or 2 bytes, in units of 1/96 quarter note.
  - Notes are MIDI note numbers. By default each note carries a velocity byte.
  - Tempo is a BPM value. Loops nest up to 4 deep, with a count or forever.
  - Note length is a separate "gate" value, set by `$90–$9F` before the notes.
- **Timing.** On each `SoundUpdate`, an accumulator adds the tempo. Its high byte gives the number of ticks to run (24 per quarter). Each tick advances the tracks by 4 delta units.
  - Effective BPM = (BPM × 436 / 256) × update rate / 102.4.
  - JB's 64 Hz timer makes its music run about **6.4 % faster** than written. MK2 runs at +0.2 %, and PM at −0.7 % (before the rounding of the tempo word).
- **Two tempos.** Tracks that use `$F9` follow a second tempo, fixed at 255 BPM by `SoundInit`. All sound effects in the three games use it.
- **Music vs sfx.** `SoundPlayMusic` stops the music and flags its tracks as music. `SoundPlaySfx` adds tracks without stopping anything. Music and sfx compete for channels by priority.
  - Music uses the master volume `wMusicVolume` (`$BF`; PM sets `$8F`). Sfx use `wSfxVolume` (`$FF`).
- **MK2 vs JB/PM** is summarised in §6. The main differences:
  - the envelope model;
  - gate counting: MK2 counts **ticks**, JB/PM count **updates**, so JB/PM note lengths do not follow the tempo;
  - noise handling and channel stealing;
  - the `$FD` pitch bend;
  - the drum map. MK2 uses one for all its percussion and sfx. In JB/PM the pointer is a leftover into other data and drum mode is never used.
- **Verified** against the original ROMs in PyBoy (§10). A Python model of this document reproduces **every sound-register write**:
  - all songs: 6,000 updates each;
  - 60 random scenarios of music with sound effects, pause/unpause and stop/restart;
  - about 2.6 million writes in total, 0 differences.

---

## 1. Interface

### 1.1 Jump table (all three games)

The game maps the driver bank and calls:

| Address | Routine | Input |
|---|---|---|
| `$4008` | `SoundPlayMusic` | a = song. Runs `SoundStopMusic`, sets `wStartFlags` = `$10`, starts the song's tracks |
| `$400B` | `SoundStopMusic` | – stops every music track and silences its channels |
| `$400E` | `SoundPause` | – toggles `wSoundOn`. When it becomes 0: all sfx tracks are stopped and every channel owned by an active track is silenced. Music tracks are kept and resume when it becomes 1 |
| `$4011` | `SoundPlaySfx` | a = song. Sets `wStartFlags` = 0, starts the song's tracks |
| `$4014` | `SoundInit` | APU on, NR50/NR51 = `$FF`, NR10/NR30/NR31 = 0, master volumes, tempos (120 BPM and 255 BPM), track ids, `wSoundOn` = 1 |
| `$4017` | `SoundUpdate` | not in the jump table; called directly at this fixed address |

`SoundInit` clears different RAM in each version:

- **MK2** clears all of `$DEF0–$DFFE`.
- **JB/PM** clear `$DEFC–$DFFA`, so the tempo accumulators are not cleared.
- **PM** also writes NR12/NR17/NR21 = 0 and NR14/NR19/NR23 = `$80` (7 extra writes). This is the only code difference between JB and PM.

### 1.2 Callers

All three games keep the current bank number in the byte at `$7FFF` of every bank and switch banks by writing to `$2150` (MK2, JB) or `$3FFF` (PM).

**MK2:**

- Wrappers at ROM0 `$1A1B` (music), `$1A25` (sfx), `$1A33` (stop) and `$1A3D` (pause). They save the bank at `$1A45` and restore it at `$1A53`.
- `SoundUpdate` runs in the **timer interrupt** (`$0050` → `$1AD3`). The timer is set up at `$1634`: TMA = `$BC`, TAC = `$04`, so 4096 / 68 = **60.24 Hz**.
- It is also called at `$1AC0` and in a wait loop at `$3AB8`.
- `$0A45` writes `wSoundOn` = 1 directly.

**JB:**

- `$0988` plays music; `$1249` plays sfx (bank 2 is written to `$2150` directly).
- `SoundUpdate` runs in the **timer interrupt** (`$0050` → `$093A`). TAC = `$07` (16384 Hz) and TMA is never written, so it stays 0: 16384 / 256 = **64 Hz**.
- While the timer is stopped (TAC = 0 at `$0818`, `$41F3`), the game calls the update itself once per frame (`$0822`, `$0926`).

**PM:**

- `$3E75` maps a game sound number through a table at `$7DAC` and calls `SoundPlaySfx`. Music starts through `$3D70`. `SoundPause` is called at `$234A`, `$2392`, `$23B6` and `$3DD9`.
- `SoundUpdate` runs from the **LCD STAT handler** (`$3E2C`, via `$3E04`/`$3E27`), once per frame: 59.73 Hz.
- After `SoundInit` (`$00A5`), the game writes `wMusicVolume` = `$8F`.

---

## 2. Music format (all versions)

### 2.1 Song table and headers

`SongTable` is a list of words, one per song. Each word points to a header:

- 1 byte: the number of tracks *n*;
- *n* words: each track's offset from the header.

`StartSong` starts the tracks in order, each in the first free track slot. Tracks that find no free slot are dropped.

In all three games:

- each header is followed directly by its tracks;
- songs are stored in table order;
- the table follows the last song;
- there is no unreferenced data.

### 2.2 Track stream

```
track   = start_delay  { event }  $FF $01
event   = command [params] delta          (all commands except $90-$9F)
        | $90-$9F [vlq]                   (gate: no delta, the next event follows directly)
delta   = vlq    ; 0..$7F: 1 byte; $80..$7FFF: ($80 | high), low
```

- **Start.** The start delay is a vlq (0 is taken as 1).
- **Deltas.** After an event, a delta of 0 means the next event runs in the same tick. A non-zero delta is the wait before the next event, in 1/96 quarter notes.
- **End.** `$FF` ends the track and frees its slot. The `$01` after it is never read.

| Byte | Params | Meaning |
|---|---|---|
| `$00–$7F` | [velocity] | **note** (MIDI number). The velocity byte is present while flag bit 0 is set, which it is at track start. Without it, `$FE` is used |
| `$80–$8F` | – | nothing (delta only) |
| `$90–$9B` | – | **gate** = `GateTable[n]`: 3, 6, 9, 12, 18, 24, 36, 48, 72, 96, 144, 192. No delta |
| `$9C–$9E` | – | would read past `GateTable` into code. Not used |
| `$9F` | vlq *v* | **gate** = *v* / 4. No delta |
| `$A0–$F0` | – | nothing |
| `$F1` | *m* | *m* = 0: drum mode on (flag bit 3); 1: drum mode off; 2: **channel lock** on (bit 2); 3: lock off. Other values do nothing |
| `$F2`, `$F8` | *p* | **priority** of the track's notes |
| `$F3`, `$F4` | – | nothing |
| `$F5` | *x* | velocity bytes on (bit 0); *x* is skipped |
| `$F6` | *x* | velocity bytes off; *x* is skipped |
| `$F7` | vlq | second tempo (`wTempo2`), BPM. Only the low byte is used |
| `$F9` | *x* | the track follows the second tempo (bit 1). There is no command to switch back |
| `$FA` | *count* | **loop start**. Pushes (*count*, address of the following delta) on the track's stack |
| `$FB` | *x* | **loop end**, see below |
| `$FC` | vlq | **tempo** (`wTempo`), BPM. Only the low byte is used |
| `$FD` | – | JB/PM: nothing |
| `$FD` | word | MK2: **pitch bend** for the track id, in 1/256 semitone (§5.4) |
| `$FE` | *p* | **program** (instrument) |
| `$FF` | – | end of track |

**Loop end (`$FB`)**, according to the count on top of the stack:

- **Count 0:** jumps back to the saved address, forever.
- **Count 1:** pops the entry, skips *x* and continues with the delta after it.
- **Otherwise:** decrements the count and jumps back.

**Loop timing.** The jump target is the `$FA`'s own delta. So the wait at the loop start is played again on each pass, and the `$FB`'s delta is used only when the loop ends.

**Stack limits.** The stack holds 4 entries and nothing checks for overflow. The data nests at most 2 deep.

### 2.3 Track flags (slot byte 0)

| Bit | Set by | Meaning |
|---|---|---|
| 7 | `StartTrack` | active |
| 4 | `wStartFlags` | music track: uses `wMusicVolume` and is stopped by `SoundStopMusic` |
| 3 | `$F1 0` | drum mode |
| 2 | `$F1 2` | channel lock: reuse the channel this track already owns (ch1–ch3) |
| 1 | `$F9` | follow `wTempo2` |
| 0 | `StartTrack`, `$F5` | notes carry a velocity byte |

`StartTrack` sets the flags to `wStartFlags | $81`.

**Values carried over between tracks.** `StartTrack` does not reset the slot's program, priority or gate, so these carry over from the slot's previous track. Every track sets a program (or drum mode) and a gate before its first note, but many music tracks never set a priority:

- PM: all tracks after the first in songs 0–11, and all of song 12;
- JB: tracks 1–5 of song 0;
- MK2: track 0 of song 1, and all tracks of songs 2 and 3.

These tracks use whatever priority was left in the slot (0 after `SoundInit`).

### 2.4 Timing

- **Per update.** `SoundUpdate` adds `wTempo` to `wTempoAcc` and `wTempo2` to `wTempo2Acc`. The high bytes are the ticks for this update and are cleared at the end of the update.
- **Per track.** Each active track runs `ticks × 4` steps of its 16-bit timer. The timer counts up from −delta; when it reaches 0, events are read until the next non-zero delta. The `× 4` is 8-bit.
- **Tempo value.** `TempoFromBpm` stores BPM × `$1B4` / 256, which is 256 × ticks per update at 24 ticks per quarter note: (BPM × 436) >> 8. With an update rate *R*, the effective tempo is word × *R* / 102.4 BPM.

| Written BPM 120 | MK2 (60.24 Hz) | JB (64 Hz) | PM (59.73 Hz) |
|---|---|---|---|
| tempo word | 204 | 204 | 204 |
| effective BPM | 120.0 | 127.5 | 119.0 |

**End of track.** When a track ends, its remaining steps for that update are dropped.

### 2.5 Macros (`probe_sound.inc`)

**Track structure:**

- `start_delay d`, `delta d`, `vlq v`;
- `note N, VEL, d` (or `note N, d` after `velocity_off`). Note names are `C_2`…`B_8`, with `C_4` = 60;
- `gate TICKS` for `$90–$9B`; it fails at build time if the value is not in `GateTable`;
- `gate_ex v` for `$9F`;
- `end_track` emits `$FF`, `$01`.

**Commands:**

- `drums_on`, `drums_off`, `channel_lock`, `channel_unlock`;
- `priority`, `priority_f8`;
- `velocity_on`, `velocity_off`;
- `tempo`, `tempo2`, `use_tempo2`;
- `loop count`, followed by a local label and `delta`;
- `end_loop`;
- `program`;
- `pitch_bend` (MK2).

**Instruments:** `instr_tone` and `instr_noise`. Their layout depends on the version: define `PROBE_MK2` before the include for MK2.

**Data the conversion never used.** `$F6`, `$F7`, `$F8`, `$FD`, the no-op bytes and `$9C–$9E` never occur. Loop counts are 0, 1 or 2, and every `$FB` parameter is 0.

---

## 3. Sequencer details (all versions)

### 3.1 Track slots

There are 8 slots: `wTrack0`–`wTrack7`.

- **JB/PM:** `$18` bytes from `$DF35`.
- **MK2:** `$19` bytes from `$DF37`. It has one more byte (+4) that is never used.

| JB/PM | MK2 | |
|---|---|---|
| +0 | +0 | flags |
| +1 | +1 | program |
| +2 | +2 | priority |
| +3 | +3 | track id 0–7, set by `SoundInit` and never changed. Channel ownership is recorded as this id |
| – | +4 | unused |
| +4/+5 | +5/+6 | timer (−delta, counts up) |
| +6/+7 | +7/+8 | stream pointer |
| +8/+9 | +9/+10 | gate (negative) |
| +10/+11 | +11/+12 | loop stack pointer |
| +12… | +13… | loop stack, 4 × (count, address) |

### 3.2 Notes

On a note, the driver computes these values:

- **Velocity.** `hVelocity` = master × (((*v* + 1) & `$FF`) + 1) / 256. A velocity of `$FF` therefore gives nearly 0; the data never uses it (`$FE` is the maximum).
- **Gate.** `hGate` = the slot's gate.
- **Drum mode.** The program becomes `DrumMap[note − $40]`.
  - **MK2** also takes the note from instrument byte 1 and **stores the program in the track**, so the track keeps it after drum mode.
  - **JB/PM** do neither. Their "drum map" address (`$4D9D` / `$4DAC`) lies inside song or instrument data, and drum mode is never used.

### 3.3 Stopping and pausing

`ReleaseTrackChannels` silences every channel whose owner equals the track id and frees it:

- **pulse channels:** NRx2 = 0, NRx4 = `$80`;
- **wave channel:** NR32 = 0;
- **noise:** NR42 = 0, NR44 = `$80`.

It is called for:

- every music track by `SoundStopMusic`;
- every active track when `SoundPause` turns the sequencer off.

**JB/PM noise bug.** The noise channel's owner (`wCh4Owner`) is never written and stays 0. So only track 0 silences ch4 on stop or pause, and `channel_lock` never applies to ch4.

---

## 4. Channels, JB/PM version

### 4.1 Instruments (6 bytes, `Instruments` + program × 6)

| Byte | Tone instrument (byte 0 = 0) | Noise instrument (byte 0 ≠ 0) |
|---|---|---|
| 0 | 0 | non-zero (always 1) |
| 1 | high nibble: volume; bits 0–2: attack rate | same |
| 2 | bit 4: hold until the gate ends; bits 0–2: envelope rate | same |
| 3 | NR11/NR21 (duty), or wave select for ch3 (bits 7–6) | NR43 |
| 4 | transpose (signed semitones) | unused |
| 5 | LFO (`$FF` = none) | unused |

**Peak volume** = volume × (`hVelocity` + 1) / 256.

### 4.2 Channel choice (`NoteOn`)

**Noise instrument.** Ch4 is taken if it is idle, or if the new priority is ≥ its priority. Otherwise the note is dropped.

**Tone instrument:**

1. With channel lock, a channel (ch1, ch2, ch3) whose owner is this track is reused.
2. Otherwise the first idle channel in the order ch1, ch2, ch3 is taken.
3. Otherwise the first channel **in release** (state 1) whose priority is ≤ the new priority.
4. Otherwise the first channel whose priority is ≤ the new priority.
5. Otherwise the note is dropped.

Ch3 is the wave channel, so any tone instrument can end up on it (§4.4).

### 4.3 Envelope (pulse and noise)

Each channel has a state:

| State | Meaning |
|---|---|
| 0 | idle |
| 1 | release |
| 2 | hold |
| 3 | attack |

**Note-on:**

- **With an attack rate *a*:**
  - NRx2 = *a* \| `$09` (volume 0, rising, period *a* \| 1), trigger;
  - state 3, with a software counter that adds 1 to the volume every *a* updates;
  - when it reaches the peak, the end-of-attack step runs (next item).
- **Without attack, or at the end of the attack:**
  - **if byte 2 bit 4 is set:** NRx2 = peak << 4 (constant volume), trigger, state 2;
  - **otherwise:** NRx2 = peak << 4 \| rate (falling hardware envelope), trigger, state 1.

**Gate.** It counts up by 1 **per update** while the state is ≥ 2. When it reaches 0:

- NRx2 = (volume << 4) \| byte 2, trigger, state 1.
- Byte 2 still contains bit 4, which sets bit 0 of the volume nibble (an even volume goes up by 1).

**Release (state 1).**

- The hardware envelope does the fade.
- The driver only follows it with a counter: volume − 1 every *rate* updates. At 0 the channel is free (state 0).
- The first step after a hold waits byte 2 updates (e.g. `$12` = 18), because the counter is loaded with the whole byte.
- A rate of 0 leaves the volume constant. The counter then wraps, so the driver frees the channel only after 256 updates per volume step.

**Pitch.** Every update while the channel is not idle:

- the LFO step is added (§4.5);
- NRx3/NRx4 are rewritten without trigger.

### 4.4 Wave channel (ch3)

**Note-on:**

1. NR30 = 0.
2. If instrument byte 3 differs from the last wave loaded (`wCh3Wave`), copy `WaveTable` entry (byte 3 >> 6) into wave RAM.
3. NR33, then NR30 = `$80` and NR34 with trigger.

**The waves** are pulses at twice the channel frequency, so ch3 sounds at the same pitch as the pulse channels with the same period. The duty codes match NRx1:

| Byte 3 | Duty |
|---|---|
| `$00` | 12.5 % |
| `$40` | 25 % |
| `$80` | 50 % |
| `$C0` | 75 % |

**Volume** goes to NR32. The volume levels map like this:

| Volume | NR32 output |
|---|---|
| 0–3 | mute |
| 4–7 | 25 % |
| 8–11 | 50 % |
| 12–15 | 100 % |

**The envelope is done in software:**

- **Attack:** steps up and writes NR32 at each step.
- **End of attack:** state 2 (hold) or 1 (release).
- **Gate end:** state 1, with **no register write**.
- **Release:** volume − 1 every *rate* updates, writing NR32 at each step. At 0 the channel is free.

### 4.5 Pitch, LFO and period

- **Pitch** is 16 bits: (note + transpose) × 256 + fraction.
- **Period.** `NoteToPeriod` uses `PeriodTable[note − $23]`:
  - 85 words;
  - entry 0 is 0 (B1, not reachable from the data);
  - entry 1 is `$02C` = C2;
  - the last entry is B8.
- **Fraction.** Between two entries, the period is interpolated linearly: base + fraction × difference / 256.

**LFO byte** (instrument byte 5):

- **High nibble** selects one of the LFO tables.
- **Low nibble** is the phase (0, 2, …, 14, 8 phases).
- **Every update,** the pitch changes by `LfoStepTable[byte]` (signed word, 1/256 semitone).
- **Phase changes.** After `LfoTimeTable[byte / 2]` updates, the phase moves on by 2 (low nibble only).
- **Note-on.** The counter is loaded with `LfoTimeTable[(byte + 1) / 2] + 1`.

The steps of a phase are **added up**, so the shape of the pitch is the running sum of the steps:

| Shape | JB | PM | MK2 | Effect |
|---|---|---|---|---|
| +40, +10, +10, −10, −10, −40, −40, −10, −10, +10, +10, +40 (12 updates) | `$20` | `$00` | `$00` | vibrato, ±60/256 (about ±¼) semitone |
| same, halved | – | `$80` | – | light vibrato |
| −768 / +768 every update | `$10` | `$10` | `$30` | alternates note and note − 3 semitones |
| −1280 / +1280 every update | `$00` | `$20` | `$40` | alternates note and note − 5 semitones |
| −3072, 0, +3072, 0 | – | – | `$50` | 2 updates an octave down, 2 at the note |
| +256 per update (+512 in the 8th phase), 7 updates per phase | `$40` | `$50` | – | upward sweep, 1 semitone per update |
| −256 per update | – | `$40` | – | downward sweep |
| −192 per update | – | – | `$10` | downward glide, 0.75 semitone per update |
| −512, +256 alternating | – | – | `$20` | downward trill, 1 semitone per 2 updates |
| uneven steps, net +2 semitones per 8 updates | `$30` (unused) | – | – | rise |
| glides with uneven times | – | `$30`, `$70` (`$60` unused) | – | pitch slides for single instruments |

LFOs in use:

- **JB:** instruments 0, 1, 3 and 11 use `$20`; 4 uses `$00`; 5 uses `$10`; 13 uses `$40`.
- **PM:** instruments 0, 1 and 3 use `$00`; 4 uses `$20`; 5 uses `$10`; 6 uses `$80`; 7 uses `$30`; 17 uses `$40`; 18 uses `$50`; 21 uses `$70`.
- **MK2:** instruments 0 (`$10`), 1 (`$20`), 2 (`$50`), 6 (`$30`), 7–8 and 12–14 (`$00`), 10–11 (`$40`).

The pitch is not reset while a note plays, so a "rising" LFO keeps rising until the next note.

### 4.6 Noise channel (ch4)

- **Note-on:** NR43 = byte 3, then the same attack / hold / release logic as the pulse channels on NR42/NR44.
- **Pitch:** there is no pitch and no LFO.
- **Owner:** see the bug in §3.3.

---

## 5. Channels, MK2 version

### 5.1 Instruments (10 bytes, `Instruments` + program × 10, `GetInstrument`)

| Byte | Tone (byte 0 low nibble = 0) | Noise (low nibble ≠ 0) |
|---|---|---|
| 0 | bits 7–6: duty (NR11/NR21) or wave (ch3) | non-zero low nibble |
| 1 | note used in drum mode | same (unused for noise) |
| 2 | transpose | volume (high nibble × velocity) |
| 3 | LFO | NR42 low nibble (direction, period) |
| 4 | release rate | NR43 |
| 5 | sustain fall rate | unused |
| 6 | sustain level | unused |
| 7 | decay rate | unused |
| 8 | peak level | unused |
| 9 | attack rate | unused |

### 5.2 Envelope (ch1–ch3, levels 0–255)

**Note-on** (`Ch1NoteOn` …):

- stores velocity, priority, owner, program, gate and pitch, and sets the level to 0;
- sets state 3 (attack);
- writes only NR11/NR21, and for ch3:
  - NR30 = 0;
  - the wave, if it changed;
  - NR32 = 0, NR30 = `$80`, NR34 = `$80`.

The channel update in the same `SoundUpdate` then sets the volume and the period.

**Envelope steps.** The update steps the envelope **once per `SoundUpdate` in which at least one tick of `wTempo` passed**:

| State bits | Phase | Step |
|---|---|---|
| `011` | attack | level += [9]; at ≥ [8] (or overflow): level = [8] → decay |
| `010` | decay | level −= [7]; at ≤ [6]: level = [6] → sustain |
| `001` | sustain | level −= [5]; at ≤ 0 the channel stops |
| `100` | release | level −= [4]; at ≤ 0 the channel stops |

**Gate.** In attack, decay and sustain, the gate counts up by the **number of ticks**. When it reaches 0, the state becomes release.

**First release step.** If ticks remained after the gate overflowed, the release step runs at once with the rate byte of the phase that was active (attack [9], decay [7] or sustain [5]), not with [4].

**Tempo used.** The envelope always uses `wTempo`. The state's bit 4 would select `wTempo2` but is never set, so sound effects on the second tempo still step at the music tempo.

**Output:**

- **ch1/ch2:**
  - NRx3/NRx4 every update (no trigger);
  - then *v* = (level × (velocity + 1) / 256) & `$F0`;
  - if *v* differs from the last value: NRx2 = *v* (constant volume) and NRx4 with trigger.
- **ch3:**
  - NR33 and NR34 (bits 0–2) every update;
  - NR32 from the top two bits of level × (velocity + 1) / 256, written when it changes.

### 5.3 Channel choice (`ToneNoteOn`, noise in `EvNote`)

**Tone instrument:**

1. With channel lock, the channel owned by the track is reused.
2. Otherwise the first idle channel in the order ch1, ch2, ch3.
3. Otherwise, if any channels are in release: the one with the lowest level.
4. Otherwise the channel with the lowest priority, if ≤ the new priority.
   - On equal priority, the one whose gate is closer to its end wins (compared high byte, then low byte, not as one 16-bit number).
5. Otherwise the note is dropped.

**Noise instrument** (no gate, no envelope state):

- **When it plays:** if ch4 is still sounding (`wCh4Timer` ≠ 0) and the new priority is lower, the note is dropped.
- **NR42** = (byte 2 × (velocity + 1) / 256 & `$F0`) \| byte 3.
- **NR43** = byte 4, then a trigger.
- **Cut-off timer:** (NR42 period) × 8 updates, or 64 if the envelope rises. When it runs out, NR42 = 0 with a trigger.

### 5.4 Pitch

The pitch gets the track's **pitch bend** added (`wPitchBend` + 2 × track id, word, 1/256 semitone). Then `PeriodTable[note − $24]` is used: 84 entries, C2–B8, the same values as JB without its leading 0.

- **LFO** works as in §4.5, but the counter starts at `LfoTimeTable[(byte + 1) / 2]` without the + 1.
- **Pitch bend:** `$FD` is never used in the data, so `wPitchBend` stays 0.

### 5.5 Drum map

MK2 uses `DrumMap` for all percussion and most sound effects:

- Notes `$40–$5A` select programs 15–41, all noise instruments.
- Example: sfx 5–9, 14, 17–21, 23–25 and 28 are single drum hits played with `drums_on`.
- Songs 0, 1 and 3 use drum mode on their percussion tracks. `$F1 0` appears 20 times in all.

---

## 6. Version differences

| | MK2 | JB / PM |
|---|---|---|
| Track slot | `$19` bytes at `$DF37` | `$18` bytes at `$DF35` |
| Tempo RAM | `$DF04–$DF0B` | `$DEF4–$DEFB` |
| `$FD` | pitch bend, per track id | no-op |
| Instruments | 10 bytes, software ADSR 0–255 | 6 bytes, hardware envelope + attack ramp |
| Volume writes | NRx2 + retrigger whenever the 4-bit volume changes | NRx2 at note-on, end of attack, gate end |
| Gate counting | ticks (follows tempo) | updates (does not follow tempo) |
| Noise | fixed length from the envelope, priority only | full channel (attack/hold/release, gate), owner never set |
| Stealing | quietest releasing channel, then lowest priority | releasing channel with priority ≤ new, then any with priority ≤ new |
| Drum mode | used; program and note from the map, program kept | not used; map pointer is stale |
| Period table | 84 entries from C2 | 85 entries (extra 0 first) |
| LFO start | time | time + 1 |
| `SoundInit` | clears `$DEF0–$DFFE` | clears `$DEFC–$DFFA`; PM also writes NR12/17/21 and NR14/19/23 |

**JB vs PM.** The two are the same driver with different data:

- PM has 3 more instruments and 4 more LFO tables;
- both have the same `GateTable`, `WaveTable` and `PeriodTable`.

---

## 7. Data

### 7.1 Music

"One pass" is the intro plus one pass of the loop. Times use the effective tempo of each game.

**MK2:**

| Song | Header | Tracks | BPM | One pass | Loops | Programs |
|---|---|---|---|---|---|---|
| 0 | `$4DA8` | 6 | 140 | 1536 ticks, 27.4 s | yes | 0, 8, 9, 10 + drums |
| 1 | `$51EB` | 5 | 120 | 864 ticks, 18.0 s | yes | 0, 8, 11, 12 + drums |
| 2 | `$56F7` | 4 | 120 | 192 ticks, 4.0 s | yes | 0, 8, 9 |
| 3 | `$583C` | 5 | 120 | 384 ticks, 8.0 s | no | 0, 9, 13 + drums |
| 4 | `$5B2E` | 3 | 80 | 92 ticks, 2.9 s | no | 9, 14 |

**JB** (all loop):

| Song | Header | Tracks | BPM | One pass | Programs |
|---|---|---|---|---|---|
| 0 | `$4D3D` | 6 | 85 | 768 ticks, 21.3 s | 1, 3, 4, 7, 8, 9 |
| 1 | `$5031` | 7 | 105 | 1152 ticks, 25.9 s | 0, 1, 2, 3, 7, 8, 10 |
| 2 | `$5412` | 7 | 120 | 1152 ticks, 22.6 s | 1, 2, 3, 7, 8, 10 |
| 3 | `$5779` | 5 | 98 | 960 ticks, 23.1 s | 1, 6, 7, 8, 10 |
| 4 | `$5E3B` | 7 | 114 | 960 ticks, 19.8 s | 1, 3, 6, 7, 8, 10 |
| 5 | `$60FE` | 6 | 120 | 1152 ticks, 22.6 s | 1, 3, 4, 7, 8, 10 |
| 6 | `$658F` | 4 | 80 | 864 ticks, 25.4 s | 0, 6 |
| 7 | `$694B` | 7 | 104 | 1728 ticks, 39.1 s | 0, 1, 3, 7, 8, 10 |
| 8 | `$6D71` | 7 | 154 | 1920 ticks, 29.3 s | 0, 1, 3, 6, 7, 8, 10 |
| 9 | `$71D3` | 2 | 128 | 384 ticks, 7.0 s | 0, 3 |
| 10 | `$72ED` | 7 | 128 | 1152 ticks, 21.1 s | 0, 1, 3, 7, 8, 9, 10 |
| 11 | `$77A8` | 7 | 170 | 1344 ticks, 18.6 s | 1, 2, 7, 8, 10, 11 |

Songs 3, 4 and 7 have a 192-tick intro before the loop; song 6 has a 96-tick intro.

**PM:**

| Song | Header | Tracks | BPM | One pass | Loops | Programs |
|---|---|---|---|---|---|---|
| 0 | `$4DBE` | 3 | 143 | 768 ticks, 13.5 s | yes | 0, 3, 4 |
| 1 | `$5117` | 5 | 120 | 1536 ticks, 32.3 s | yes | 0, 1, 2, 3, 5 |
| 2 | `$5416` | 4 | 124 | 1920 ticks, 39.0 s | yes | 0, 1, 3, 4 |
| 3 | `$5941` | 3 | 120 | 576 ticks, 12.1 s | yes | 0, 1, 3 |
| 4 | `$5BA2` | 4 | 134 | 1152 ticks, 21.7 s | yes | 0, 1, 3, 4 |
| 5 | `$60EE` | 3 | 131 | 288 ticks, 5.5 s | no | 0, 1, 3 |
| 6 | `$61E9` | 3 | 123 | 768 ticks, 15.8 s | yes | 0, 1, 3 |
| 7 | `$6407` | 3 | 120 | 576 ticks, 12.1 s | no | 6 |
| 8 | `$6650` | 5 | 128 | 1536 ticks, 30.2 s | yes | 1, 2, 3, 4 |
| 9 | `$6AAE` | 3 | 128 | 1728 ticks, 34.0 s | yes | 0, 1, 2 |
| 10 | `$70FC` | 4 | 124 | 768 ticks, 15.6 s | yes | 1, 3, 5 |
| 11 | `$7368` | 4 | 147 | 1536 ticks, 26.3 s | yes | 0, 1, 2, 4 |
| 12 | `$78A5` | 4 | 120 | 1152 ticks, 24.2 s | yes | 0, 1, 5 |

### 7.2 Sound effects

All sound effects are single-track songs:

- they set `use_tempo2`, so they run at 255 BPM;
- they set a priority of 97–127 (MK2), 100 or 127 (JB), 100 or 110 (PM);
- they play one program, or a drum note in MK2.

| Game | Sound effects |
|---|---|
| MK2 | 5–28 |
| JB | 12–38 |
| PM | 13–36 |

The longest is PM 27: 480 ticks of program 20.

### 7.3 Instruments in use

**JB.** 28 instruments:

- tone: 0–6, 11, 13, 15, 16, 27;
- noise: the rest.

Most tone instruments are:

- volume 15, no attack, hold (bit 4), release rate 1–7;
- mostly duty 50 %.

Instrument 1 is transposed −12. Tone 13 and noise 14, 21 and 24 have an attack rate of 1.

**PM.** 31 instruments, laid out in the same way:

- tone: 0–7, 15, 17, 18, 21, 24, 25, 28;
- noise: the rest.

Noise instrument 16 has volume 6, noise instrument 23 has volume 0, and noise instrument 20 has an attack rate of 7.

**MK2.** 42 instruments:

- 0–14: tone;
- 15–41: noise, the `DrumMap` targets.

Instrument 0 has transpose −22. All tone envelopes peak at 255:

- attack rates run from 6 to 255 (255 is instant);
- the sustain level is mostly 127;
- decay rates run from 4 to 64.

---

## 8. RAM

**JB/PM** (`jb_ram.inc` / `pm_ram.inc`):

| Address | Name | |
|---|---|---|
| `$DEF0`, `$DEF1` | `wMusicVolume`, `wSfxVolume` | `$BF`, `$FF` |
| `$DEF2`, `$DEF3` | `wSoundOn`, `wStartFlags` | |
| `$DEF4`/`$DEF6` | `wTempo`, `wTempoAcc` | high byte of `wTempoAcc` = ticks this update |
| `$DEF8`/`$DEFA` | `wTempo2`, `wTempo2Acc` | |
| `$DEFC–$DF0A` | ch1 | priority, owner, gate (2), state, timer, volume, attack, peak, envelope byte, pitch (2), LFO, LFO timer, NR14 high bits |
| `$DF0B–$DF19` | ch2 | same layout |
| `$DF1B–$DF2A` | ch3 | same layout, except: `$DF24` unused, and `$DF2A` = last wave |
| `$DF2B–$DF34` | ch4 | priority, owner (never written), gate, state, timer, volume, attack, peak, envelope byte |
| `$DF35–$DFF4` | `wTrack0`–`wTrack7` | §3.1 |

**MK2** (`mk2_ram.inc`):

| Address | Name | |
|---|---|---|
| `$DEF0–$DEF3` | as JB | |
| `$DEF4–$DF03` | `wPitchBend` | 8 words, indexed by track id |
| `$DF04–$DF0B` | `wTempo`, `wTempoAcc`, `wTempo2`, `wTempo2Acc` | |
| `$DF0C–$DF18` | ch1 | velocity, state, priority, owner, program, level, last volume, LFO, LFO timer, gate (2), pitch (2) |
| `$DF19–$DF25` | ch2 | same layout |
| `$DF26` | `wCh3Wave` | |
| `$DF27–$DF33` | ch3 | same layout |
| `$DF34–$DF36` | ch4 | timer, priority, owner |
| `$DF37–$DFFE` | `wTrack0`–`wTrack7` | |

**HRAM** (all three): `$FF8A–$FF92` hold the track being processed: flags, program, id, priority, note, velocity and gate. `$FF8E` is unused.

---

## 9. Notes for conversion (MIDI)

**Timing:**

- Deltas are MIDI ticks at **96 PPQN**, and `tempo` is the BPM. A converter can copy them directly.
- For the real speed, scale by the effective BPM (§2.4): JB ×1.064, PM ×0.993, MK2 ×1.002 (before rounding).
- Run all tracks of a song in parallel. The tempo is global: a `tempo` in any track changes it for all.

**Note length:**

- A note lasts until its gate ends, not until the next note. With the default deltas the gate is usually shorter.
- In **MK2** the gate is in ticks of 24 per quarter note; `gate_ex v` = *v* / 4 ticks.
- In **JB/PM** the gate counts **updates**: 64 Hz in JB, 59.73 Hz in PM. To reproduce the timing, convert the gate to seconds.
- After the gate, the release continues for the instrument's release time.

**Velocity:** MIDI velocity ≈ velocity byte / 2. The driver scales the instrument volume by velocity × master / 65536.

**Loops:** `loop 0` … `end_loop` marks the song loop. Its first delta belongs to the loop.

**Channels:**

- Channel allocation is dynamic, so a "track" is not a Game Boy channel.
- Map each track to its own MIDI channel, and use its programs to choose instruments:
  - noise programs → percussion;
  - in MK2, drum-mode tracks → percussion with the note from `DrumMap`.

**Echo notes.** Many tracks repeat each note at a lower velocity a few ticks later, e.g. `note A_4, $D2, 16` / `note A_4, $5A, 16`. This is part of the composition.

---

## 10. Verification

**Byte-exact rebuild** of each driver bank, from the start of the bank to the end of `SongTable` (`tools\verify.py`, `logs\verify_rebuild.log`).

**Driver against emulator** (`tools\verify_emu.py`, PyBoy 2.x):

- **Harness.** A small harness in WRAM runs the original ROM's driver bank with interrupts off:
  - `SoundInit`, then `SoundPlayMusic(n)`;
  - then `SoundUpdate` in a loop;
  - plus a command byte for further calls between updates.
- **Logging.** Hooks on every sound-register write instruction of the driver (`ldh [rNRxx],a` and `ldh [c],a` for wave RAM) log (update number, register, value).
- **The models.** `tools\model_jb.py` and `tools\model_mk2.py` are Python models written from §2–§5. They produce the same log, and the two logs are compared update by update.

| Test | MK2 | JB | PM |
|---|---|---|---|
| Every song, 6,000 updates each (`logs\verify_emu_*.log`) | 29 songs, 146,696 writes, 0 differ | 39 songs, 483,360 writes, 0 differ | 37 songs, 493,552 writes, 0 differ |
| 20 scenarios each: a music track, 20–80 sound effects at random updates, up to 3 pause/unpause pairs, and stop + restart (`logs\verify_mix_*.log`) | 396,188 writes, 0 differ | 549,881 writes, 0 differ | 531,493 writes, 0 differ |

**Sanity checks.** Deliberately wrong models are caught (JB, 2,000 updates per song):

- velocity + 2 instead of + 1: 217 differing updates;
- one extra delta step per tick: 23,827 differing updates.

**Coverage.** The run covers 98 % of the model lines. Not covered:

- drum mode in JB/PM;
- `$F1 3`;
- `$F6`;
- `$FD` (MK2 pitch bend);
- JB attack followed by hold;
- the MK2 case where the first release step reaches 0.

None of these occur in the data.

**Not verified:**

- the game-side code (§1.2: callers, rates, PM's sfx remapping);
- which sound is used where in each game;
- anything on hardware.

---

## 11. Files (`GBAudioLab\Probe\`)

| File | Contents |
|---|---|
| `rgbds\MK2_sound.asm`, `mk2_ram.inc` | MK2 bank `$0F`: driver code, tables, 42 instruments, 29 songs |
| `rgbds\JB_sound.asm`, `jb_ram.inc` | JB bank `$02` |
| `rgbds\PM_sound.asm`, `pm_ram.inc` | PM bank `$0A` |
| `rgbds\probe_sound.inc` | registers, note names (`C_0` = 12 … `G_9` = 127), music and instrument macros |
| `tools\gen_probe.py` | generates the `.asm` and RAM `.inc` from a ROM: `python tools\gen_probe.py JB "Jelly Boy (U).gb" rgbds\JB_sound.asm` (also `MK2`, `PM`) |
| `tools\probefmt.py` | track parser, shared by the generator, the checks and `songstats.py` (a ready base for a converter) |
| `tools\verify.py` | byte compare of a bank range |
| `tools\verify_emu.py`, `emu_log.py`, `model_jb.py`, `model_mk2.py` | emulator harness and models. Run as `python tools\verify_emu.py JB` (all songs) or `… JB mix` (scenarios), from the folder with the ROMs; PyBoy needed |
| `tools\sm83.py`, `gbtrace.py`, `gbdis.py` | disassembler, recursive tracer, plain listing |
| `tools\evmap.py`, `songstats.py` | event map / overlap checks; song statistics (§7) |
| `logs\*.log` | outputs of the checks |
