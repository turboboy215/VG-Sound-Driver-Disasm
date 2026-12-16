# Technos Japan — Sound Driver (Double Dragon, Dig Dug, Double Dragon II, Ultraman Ball)

Disassembly and documentation of the sound driver in four Game Boy games developed by Technos Japan:

- *Double Dragon (U) [!].gb* (**DD1**)
- *Dig Dug (E) [!].gb* (**DIG**)
- *Double Dragon 2 (U) [!].gb* (**DD2**)
- *Ultraman Ball (J) [S][!].gb* (**UB**)

All four keep the driver, its tables and all sound data in one ROM bank, starting at `$4000`. It is a tick-based sequencer with **8 tracks**:

- **Tracks 0–3 are music, tracks 4–7 are sound effects.** Track *t* always plays on channel (*t* & 3) + 1. While a sound-effect track is active, every register write of the music track on the same channel is dropped.
- **Music advances on tempo ticks.** A tempo value is added to an accumulator every frame, and each overflow is one tick. Sound-effect tracks advance every frame and count in frames.
- **Music notes are one byte**, a pitch index 0–63 (64 semitones from C2). A separate length byte sets the length of the following notes. A **gate** (a fraction of the length) decides when the note is released.
- **Instruments** are a duty byte plus a one-step release and a multi-step attack/decay envelope of (frames, NRx2) pairs, stepped every frame. Each envelope step retriggers the pulse channel.
- **Drums are sound effects.** A note on music track 3 picks an entry of a drum table, and the driver starts that sound header, which plays on track 7. The drum table is the end of the sound table.
- **Effects:** triangle vibrato (tracks 0–2), fine pitch, transpose, legato, sweep, and a "repeat the next event" counter. Flow control has jump, two loop counters and a one-level call.
- **Sound effects have a priority.** A new sound effect is refused if any of its tracks is held by a sound effect of higher priority.

The four builds differ in RAM address and layout, a few optimisations and some additions (§6):

- **DD1** (version 1) is the reference.
- **DIG** is version 1 with the RAM moved and one game-specific hook: the melody stops while Dig Dug stands still.
- **DD2** (version 2) is a reworked version 1: faster code, a 3-byte period table, and tracks 0 and 2 start one tick late.
- **UB** (version 3) is version 1 plus a pan command, a wave-load command and NR51 handling. It also corrects one period table entry.

| | Double Dragon | Dig Dug | Double Dragon II | Ultraman Ball |
|---|---|---|---|---|
| ROM | 128 KB, MBC1 | 128 KB, MBC1 | 128 KB, MBC1 | 128 KB, MBC1 |
| Driver bank | 2 | 1 | 2 | 4 |
| Version | 1 | 1 (Dig Dug) | 2 | 3 |
| Code | `$4000–$4A4C` | `$4000–$4A61` | `$4000–$4979` | `$4000–$4B22` |
| `SoundPlay` / `SoundUpdate` | `$4006` / `$41F6` (jump table at `$4000`) | `$4000` / `$41F7` (no jump table) | `$4006` / `$41D9` (jump table) | `$4006` / `$4225` (jump table; the game calls the targets directly) |
| RAM | `$D000–$D0FF` | `$CE00–$CEFF` | `$D000–$D0FF` | `$DD00–$DDFF` |
| Sounds | 48 (12 music) | 45 (18 music) | 45 (16 music) | 36 (15 music) |
| End of driver data | `$640B` | `$5B08` | `$7117` | `$6681` |
| Disassembly | `rgbds\DD1_sound.asm` | `rgbds\DIG_sound.asm` | `rgbds\DD2_sound.asm` | `rgbds\UB_sound.asm` |
| Rebuild | **byte-identical**, 9,228 bytes | **byte-identical**, 6,921 bytes | **byte-identical**, 12,568 bytes | **byte-identical**, 9,858 bytes |

All four files include `rgbds\tj_sound.inc` (registers, note names, data macros) and their own `rgbds\<game>_ram.inc` (RAM symbols). Build (RGBDS 0.9.1, no warnings with `-Wall`):

```
rgbasm -Wall -o DD1.o DD1_sound.asm
rgblink -o DD1.gb DD1.o
python ..\tools\verify.py DD1
```

`python tools\build_all.py` (run from the folder with the ROMs) regenerates, assembles, links and compares all four.

The linked file contains only the driver section; everything else is filler. Song data is written with macros (§2.8). The driver code uses no macros: RAM fields appear as `LOW(wArray)`, the RAM page as `HIGH(wSound)` and register offsets as `LOW(rNRxx)`.

## Summary

- **Timing.** `SoundUpdate` is called about once per frame in all four games (§1.3).
  - Music: `wTempoAcc += wTempo` every frame, and each carry is one tick. That is 59.73 × *T* / 256 ticks per second; *T* = 255 is almost one tick per frame.
  - A music header sets the tempo to 255. A `tempo` command in the first events then sets the song's own value (90–230).
  - Note lengths are in ticks. Sound-effect waits are in frames.
- **Pitch.** The pitch index (+ transpose, & 63) selects a 64-entry period table: index 3 = C2 … index 63 = C7. Indexes 0–2 are about 64 Hz.
  - A fine-pitch byte interpolates linearly towards the next entry (*fine*/256 of a semitone).
  - The vibrato offset is added to the fine pitch, so the vibrato is also in 1/256 semitones.
  - The wave channel sounds an octave lower than the pulse channels.
- **Volume.**
  - Music tracks 0–2 have no volume of their own. Their level is the instrument envelope (NRx2, or NR32 for the wave channel).
  - Sound effects write their own NRx2 value at key-on.
- **Gate.** Each music note sets a gate timer: (length × gate ratio) / 256, at least 1, or 255 in legato mode or with the hold flag. When it reaches 0 the note is released. A note that starts while the previous one is still held only changes the pitch (legato); it is not retriggered.
- **Sound effects vs music.** A sound effect takes its channel from the music until its track ends. Then the music track's duty and period are written again, and its volume returns with the next envelope step or note.
- **Quirks** (§3.8, §7.4):
  - DD1 sounds 16 and 18 have a broken header that would start garbage tracks.
  - Music register writes come one frame after the tick that reads them.
  - Every `SoundPlay` of a sound resets the master volume, so a sound effect cancels a fade-out.
  - A music track without an instrument takes its duty from address `$0000`.
  - The DD1/DIG/DD2 period table has a C#5 a third of a semitone flat (fixed in UB).
- **Verified** against the original ROMs in PyBoy (§10). A Python model of this document reproduces **every sound-register write**:
  - every sound, 6,000 updates each (Dig Dug twice: melody on and off);
  - 160 random scenarios of music, sound effects, fades and pauses;
  - synthetic test sounds for the commands the games never use;
  - about 2.2 million writes in total, 0 differences.

---

## 1. Interface

### 1.1 Entry points

| Routine | Input | |
|---|---|---|
| `SoundPlay` | a = id, c = fade speed (for `$F0` only) | see below |
| `SoundUpdate` | – | one frame (§3.1). Returns a = `wMusicId`, the id of the playing song, 0 when all music tracks have ended |

`SoundPlay` ids:

| Id | Meaning |
|---|---|
| `$00` | **SoundInit** (§1.2) |
| `$01–$7F` | play sound *id* (`SoundTable[id − 1]`, §3.2). Also resets the fade (NR50 = `$77`) |
| `$F0` | **fade out**: every *c* frames NR50 is lowered by `$11`, from `$77` to 0 (7 steps), then the fade stops (§4.6) |
| `$FD` | cancel the repeat of a repeating sound effect (§2.2) |
| `$FE` | **pause**: the music stops advancing and its 4 channels are silenced; sound effects keep running |
| `$FF` | **resume** after a pause |
| other `$80–$FF` | same as `$00` |

`SoundPlay` clears bit 7 of `wStatus` while it runs and sets it at the end. `SoundUpdate` does nothing while that bit is clear. This prevents an update from an interrupt from running in the middle of a `SoundPlay`. Before the first `SoundPlay(0)` the bit is whatever RAM held.

### 1.2 SoundInit

**DD1, DIG, DD2:**

1. NR52 = `$8F`, `wNR50` = 0, NR50 = 0.
2. Clear the 256 bytes of driver RAM.
3. NR30 = 0; copy the 16-byte `InitWave` to wave RAM.
4. Silence channels 4, 3, 2, 1 (§4.1).
5. Reset the fade: `wNR50` = `$77`, NR50 = `$77`, fade off.
6. `EnableOutput`: NR51 = `$FF`, NR30 = `$80`, NR34 = `$80` (starts channel 3, which then runs without ever being retriggered), reset the fade again.

**UB:**

- it writes NR30 = 0 before clearing the RAM, and never writes NR50 = 0;
- `EnableOutput` also sets `wNR51` = `$FF`, `wPanMask` = `$EE` and `wPanBits` = `$11` (§4.7).

`InitWave` is `FF FF FF FF FE CA 86 42 00 00 00 00 24 68 AC EF` in all four games.

Pause (`$FE`) silences the 4 channels, then resets the fade and calls `EnableOutput`. Resume (`$FF`) does the same without silencing.

### 1.3 Callers

The games map the driver bank (MBC1, `$2000`) and call:

- **DD1:** `SoundPlay` through wrappers at `$068C` and `$06A4` and from bank-2 game code. `SoundUpdate` is called at `$009F` (after an interrupt handler), `$0457` and `$31A2`. The return value is stored in `$C469`.
- **DIG:** `SoundPlay` through `$18F3`, `SoundUpdate` through `$1858`.
- **DD2:** `SoundPlay` through `$0CAB`, `SoundUpdate` at `$0C01` and `$0C40`.
- **UB:** calls `$4006` and `$4225` directly after mapping bank 4 (`$C100` holds the bank number), for example at `$01BC` (init) and `$0DE6`. The return value is stored in `$C1A3`.

**Measured rate.** From power-on through title and demo (2,400 frames), `SoundUpdate` runs once in 96–97 % of the frames (DD1, DIG, DD2) and 88 % (UB). The rest are frames with 0 or 2 updates, around lag frames.

**Dig Dug.** The game sets `$C1F4`, which the driver reads (§6.2):

- 1 while a direction button is held, also NR51 = `$FF`;
- 0 when the player stops, also NR51 = `$CC`, which turns channels 1 and 2 off;
- 2 outside the maze (code at `$2602–$2667`).

It also plays sound 40 when the player starts moving and sound 24 when they stop.

---

## 2. Data format

### 2.1 Sound table

`SoundTable` is a list of words, one per id, each pointing to a sound header.

- Several ids may share a header, for example DD1 21–31 and UB 17–23.
- The **drum table** is the end of the sound table: drum *n* is sound (first drum id + *n*) (§2.6).

### 2.2 Sound headers

```
music:   $FF { track stream } $FF
sfx:     priority [ $FF delay ] { track stream } $FF          ; priority < $80
```

**Byte 0, bit 7 set: music.**

- `wMusicId` = id, `wTempo` = `wTempoAcc` = `$FF`, the pause flag is cleared.
- No priority check is made.

**Byte 0, bit 7 clear: sound effect.**

- Byte 0 is the **priority**.
- If the next byte has bit 7 set, it is a **repeat** flag, followed by a delay in frames. *delay* frames later the driver plays the same id again (§3.1), and so on until `SoundPlay($FD)`, `SoundInit` or another repeating sound.
- Then the priority check (§3.2), then the tracks are started.

**Track list.** Each entry is a track number 0–7 and a stream word. A byte with bit 7 set ends the list.

**Variants in the data:**

- **Music headers on sound-effect tracks.** DD2 sound 35 lists tracks 4–7. Each stream is just `snd_end`, so it stops all sound effects.
- **Sound-effect headers on music tracks.** DIG sound 29 is a short jingle on tracks 0–3. Such a header does not set the tempo, so the jingle plays at the tempo of the current song. After `SoundInit` the tempo is 0 and it would never start.

### 2.3 Streams

A track reads events until one ends the read (marked ■ below). Music tracks read at each tick in which their timer runs out, sound-effect tracks at each frame in which it does.

| Byte | Params | Macro | Music track (0–3) | Sound-effect track (4–7) |
|---|---|---|---|---|
| `$00–$3F` | – | `len n` / `wait n` | length *n* ticks for the following notes and rests; gate length = max(1, *n* × ratio / 256) | **wait** *n* frames ■ |
| `$40–$7F` | – | `note p` / `drum n` / `noise x` | **note**, pitch (*byte* + transpose) & 63 (§3.4) ■ | **pitch** = byte (no key-on) |
| `$80–$BF` | *flags* (music only) | `note_x p, f` / `drum_x` | note as above, then a flag byte (§3.4) ■ | pitch = byte |
| `$C0` | *v* | `set_pitch v` | pitch = *v* | |
| `$C1` | *v* | `add_pitch v` | pitch += *v* | |
| `$C2` | *v* | `set_fine v` | fine pitch = *v* | |
| `$C3` | *v* | `add_fine v` | fine pitch += *v* (signed), carry/borrow into the pitch | |
| `$C4` | *v* | `set_volume v` | volume = *v* (an NRx2 value; ch3: bits 5–6 = NR32) | |
| `$C5` | *v* | `add_volume v` | volume += *v* | |
| `$C6` | *v* | `unused_c6 v` | stored in a 4-byte array that nothing reads (never used) | |
| `$C7` | *r* | `gate_ratio r` | gate ratio = *r* (default `$F0`), gate length recomputed | |
| `$C8` | *m* | `gate_max m` | maximum gate for notes with `NX_SHORT` | |
| `$C9` | – | `rest` | timer = length, **key-off** ■ | |
| `$CA` | – | `key_on` | | **key-on**: write volume and trigger |
| `$CB` | – | `key_off` | | **key-off**: NRx2 = `$08`, NRx4 = `$80` |
| `$CC` | *t* | `tempo t` | `wTempo` = *t* | |
| `$CD` | word | `instrument w` | instrument (tracks 0–2), drum table (track 3) | duty pointer (tracks 4–5) |
| `$CE` | *n*, word | `snd_loop n, w` | counter 1: set to *n* if it is 0; −1; if not 0, jump | |
| `$CF` | *n*, word | `snd_loop2 n, w` | the same with counter 2 | |
| `$D0` | word | `snd_jump w` | jump | |
| `$D1` | word | `snd_call w` | call; one return address per track | |
| `$D2` | – | `snd_ret` | return | |
| `$D3` | – | `snd_end` | end of track (§3.7) ■ | |
| `$D4` | *v* | `sweep v` | NR10 = *v* (direct write, never used) | |
| `$D5` | – | `snd_nop` | nothing (never used) | |
| `$D6`, `$D7` | – | `legato_on`, `legato_off` | legato flag on/off, and **key-off** | |
| `$D8` | *t* | `transpose t` | transpose = *t* (added to the note byte) | |
| `$D9` | *id* | `play_sound id` | calls `SoundPlay(id)` (never used) | |
| `$DA` | *n* | `repeat_next n` | the next event is executed *n* times (§3.5) | |
| `$DB` | *d*, *s*, *a* | `vibrato d, s, a` | vibrato: delay, step, depth; vibrato on (§4.4) | |
| `$DC`, `$DD` | – | `vibrato_on`, `vibrato_off` | (never used) | |
| `$DE` | word | `load_wave w` | **UB only**: load a 16-byte wave and restart ch3 (never used) | |
| `$DF` | *p* | `pan p` | **UB only**: pan of the track's channel, 0 off, 1 right, 2 left, 3 both (§4.7) | |

**Command bytes.** DD1, DIG and DD2 have `$C0–$DD`; UB has `$C0–$DF`. A higher byte would jump through the bytes after the command table.

**Same command, different effect.** Commands act on the track's own fields. A few fields only exist for the music tracks or for tracks 0–2, so the same command can mean different things:

- On sound-effect tracks, `set_volume` is the NRx2 value written at key-on. On tracks 0–2 the volume is never written, because their level comes from the envelope.
- `rest`, `gate_ratio`, `vibrato` and `transpose` on a sound-effect track would write into other arrays (`rest` takes its length from the gate-length array of music track *t* − 4). The data never does this.

**Noise.** On track 7 the pitch byte is shifted left by 4 into NR43, and the low nibble of the fine pitch is ORed in: NR43 = (*pitch* << 4) | (*fine* & 15). The low nibble of the note byte is the clock shift, and the fine pitch holds the width bit and the divisor. The `noise` macro takes the byte − `$40`.

### 2.4 Lengths and tempo

- A music **length** byte sets `wLength` (ticks). Every following note or rest lasts that many ticks.
- The **tempo** is global: one value for all four music tracks.
- Ticks per second = 59.73 × `wTempo` / 256. For example, tempo 155 (DD1 sound 33) gives 36.2 ticks per second.

The songs mostly use lengths 3, 6, 12, 24 and 48, with 9, 18 and 36 for dotted values, which suggests 12 or 24 ticks per beat. The driver itself has no beat unit.

### 2.5 Pitch

**Period table.** `PeriodTable` has 65 entries:

- 64 notes plus a 65th used only for interpolation;
- index 3 = C2 (`$02C`), index 63 = C7 (`$7C1`);
- indexes 0–2 are `$001`, `$00A`, `$014`, about 64 Hz, i.e. not notes.

DD1, DIG and DD2 share the same values, and the same flat C#5 (`$70F`, −33 cents) as many other GB drivers. UB corrected it to `$714`.

DD2 stores each entry as 3 bytes, the period word and the low byte of the difference to the next entry.

**Fine pitch.** If the fine value *c* (fine + vibrato offset, §4.4) is not 0:

period = P[*i*] + ((P[*i*+1] − P[*i*]) × *c*) >> 8

- DD1/DIG/UB compute the difference from the low bytes, with a borrow from the high bytes. DD2 reads it from the table.
- Both give the exact difference for every entry, because neighbouring entries differ by less than 256.
- A sanity check with the exact formula gives 0 differences (§10).

**Channels.** For tracks 0–2 the pitch index is (note byte + transpose) & 63. For sound-effect tracks it is the raw pitch byte & 63. The wave channel sounds an octave lower than the pulse channels.

### 2.6 Drums

On music track 3:

- `instrument` points to a **drum table**, a list of sound-header words;
- a note is a drum number *n* (+ transpose);
- at key-on the driver starts header `DrumTable[n]` exactly like `SoundPlay` would, but without changing `wRequest` or the fade.

The drum headers are ordinary sound-effect headers with priority `$30` or `$31`, all on track 7. They are therefore refused while a sound effect of higher priority holds track 7.

| | DD1 | DIG | DD2 | UB |
|---|---|---|---|---|
| Drum table | `$4B25` = sounds 44–48 | `$4B34` = 41–45 | `$4A83` = 36–45 | `$4BE3` = 32–34 |

Music track 3 has no output of its own: its pitch and envelope code returns at once, and its key-off only clears the note-on flag.

### 2.7 Instruments

```
instrument = duty, rel_frames, rel_value, 0, { frames value } 0
```

- **Duty** is written to NRx1 (tracks 0 and 1) when the instrument is set (`ApplyDuty`).
- **Key-on** starts the envelope at offset 4 (attack).
- **Key-off** starts it at offset 1 (release) if the note is sounding, otherwise it stops it.
- **Steps.** Each step holds for *frames* frames (stepped every frame, not every tick) and writes *value*:
  - **ch1, ch2:** NRx2 = *value*, then NRx4 = high period bits | `$80`, which retriggers the channel. The hardware envelope bits in the low nibble therefore restart at every step.
  - **ch3:** NR32 = (*value* & `$30`) × 2, so `$10` = 100 %, `$20` = 50 %, `$30` = 25 %, `$00` = silent. Channel 3 is never retriggered.
- **End.** A *frames* value of 0 ends the envelope; the last value stays.

Every release in the data is one step. Most are `1, $01` (pulse) or `1, $00` (wave), i.e. silence after one frame. The others write a decaying NRx2 such as `12, $26` or `24, $46` and let the hardware envelope fade the note.

**Sound-effect tracks.** The pointer of tracks 4 and 5 only needs the duty byte. The games point into a 4-byte duty table `$00, $40, $80, $C0` at the end of the data.

### 2.8 Macros (`tj_sound.inc`)

**Notes:**

- `note C_4`, `note Cs4` … with names `C_2`–`C_7` and `X00`–`X02` for indexes 0–2;
- `note_x pitch, flags` with `NX_HOLD` (`$80`), `NX_SHORT` (`$40`), `NX_BIT5` (`$20`);
- `note_h` for `$80`-form notes on sound-effect tracks (not used);
- `drum n`, `noise x`, `len n`, `wait n`.

**Commands:** the macro names are listed in §2.3.

**Headers:** `snd_music`, `snd_sfx prio`, `snd_repeat delay`, `snd_track t, stream`, `snd_hdr_end`.

**Instruments:** `inst_duty d`, `env frames, value`, `env_end`.

**DD2 period table:** `period p, diff`.

**Labels in the generated files:**

- `SoundNN` is the header of id *NN* (the first id that uses it);
- `DrumNN` is a drum header;
- `SoundNN_Tt` is the stream that the header lists for track *t*;
- `Sub_XXXX` is a `snd_call` target, `.lXXXX` a jump or loop target;
- `InstNN` is an instrument, `DutyXX` an entry of the duty table.

Unused instruments are marked `; unused`, and a `snd_end` after a final `snd_jump` is marked `; not reached`.

---

## 3. Sequencer

### 3.1 One update (`SoundUpdate`)

1. `wFrameCounter` + 1. If `wStatus` bit 7 is clear, return (§1.1).
2. **Fade** (§4.6).
3. **Repeat.** If a repeating sound is armed (`wStatus` bit 5) and the music is not paused: `wRepeatTimer` − 1; at 0, `SoundPlay(wRepeatId)`.
4. **Sound effects.** For track 7, 6, 5, 4:
   - if active: timer − 1, and at 0 read events (§3.3);
   - if its update flags are not 0: output (§4.1).
5. If paused (`wStatus` bit 6): return.
6. **Music output.** For track 3, 2, 1, 0: vibrato step (§4.4), output (§4.1), envelope step (§4.3).
7. **Music tick.** `wTempoAcc` += `wTempo`. On carry, for track 3, 2, 1, 0, if active: one tick (§3.3).
   - Dig Dug: while `$C1F4` = 0, only tracks 3 and 2 tick (§6.2).

Because step 7 comes after step 6, the events a music track reads in a tick are output at the **next** update: one frame later. Sound effects read and output in the same update.

### 3.2 Starting a sound (`StartSound`)

**Priority check (sound effects only).** For each track *t* listed, the new priority is compared with the stored priority of *t*. If the new priority is **lower** than any of them, nothing at all is started. An equal priority replaces.

- The stored priorities are in `wSfxPriority` (tracks 4–7).
- For a track 0–3 in a sound-effect header the check reads the 4 bytes before that array: in DD1 and UB `wTempoAcc` … `wNR50`, in DIG unused bytes (always 0). Only DIG sound 29 does this.

**Starting each listed track *t*:**

- tracks 4–7: stored priority = the sound's priority (for a music header, whatever `wTemp` holds);
- tracks 0–3: gate ratio = `$F0`, transpose = 0;
- stream pointer, both loop counters = 0, fine pitch = 0;
- timer = 1 (DD2: 2 for tracks 0 and 2, so they start one tick later than tracks 1 and 3);
- update flags = `$80` (key-off), track flags = `$01` (active);
- the channel is silenced (§4.1).

**Values that carry over.** Everything else is kept from the track's previous sound: instrument, length, gate length and maximum, volume, pitch, vibrato settings, tempo, the legato flag (`wFlags` is reset, so it is cleared). Streams set what they need at their start.

### 3.3 Ticks and event reading

**Music tick** (tracks 0–3):

1. Gate timer − 1; at 0, key-off is requested (update flag 7).
2. Timer − 1; if not 0, done.
3. Flag bit 2 is cleared.
4. Events are read.

**Sound-effect frame** (tracks 4–7): timer − 1; at 0, events are read.

**Reading** calls the event handler until an event ends the read (■ in §2.3). The handlers only set fields and update flags; the output happens later (§4.1).

### 3.4 Music notes

A note byte `$40–$BF` on track 0–3:

1. pitch = (byte + transpose) & 63;
2. gate timer = 255 if legato is on, otherwise the gate length;
3. timer = length;
4. **`$80–$BF`: a flag byte follows.**
   - `NX_SHORT` (bit 6): gate timer = min(length, gate max);
   - `NX_HOLD` (bit 7): gate timer = 255;
   - bit 5 sets track flag bit 2, which nothing reads;
5. on tracks 0–2, if the previous note is no longer sounding: the vibrato is restarted (§4.4);
6. update flags |= pitch + key-on.

**Key-on only starts a note that is not sounding.** With legato, `NX_HOLD`, or a gate longer than the note, the next note only changes the period: no envelope restart, no retrigger.

**Gate equal to the length.** When the gate expires in the same tick as the note, the key-off and the next key-on are output together, key-off first. The new note simply starts.

### 3.5 `repeat_next`

`repeat_next n` sets a counter and track flag bit 1. Each time the next event is executed, the counter goes down by 1, and the read pointer is put back on that event until the counter reaches 0.

- A **note** is therefore played *n* times in a row.
- A **command** is executed *n* times within the same read. For example, `repeat_next 3` + `add_pitch 1` adds 3.

### 3.6 Loops and calls

- **Loops.** `snd_loop` and `snd_loop2` use one counter each per track, so two loops can nest. The counter is loaded only when it is 0, and is 0 again after the last pass.
- **Calls.** There is one return address per track, so calls do not nest.

### 3.7 End of track (`snd_end`)

- update flags = `$80` (key-off), track flags = 0.
- **Music track:** if all 4 music tracks have ended, `wMusicId` = 0.
- **Sound-effect track *t*:**
  - track 4 writes NR10 = `$08` (no sweep) directly;
  - if music track *t* − 4 is active, its update flags |= duty + pitch, so its NRx1 and period are written again;
  - stored priority = 0.

The music track's volume comes back with its next envelope step or note. On channel 3 the sound effect's key-off leaves NR32 = 0 until then.

### 3.8 Ordering effects and quirks

- **Missing instrument.** If a music track has not set an instrument yet (pointer 0 after `SoundInit`), a sound effect that ends on its channel makes it write NRx1 = the byte at `$0000`: `$C3` in DD1 and DD2, `$FF` in DIG, `$CD` in UB. The emulator tests hit this in a DD1 scenario with sound 40 (§10).
- **Fade cancelled.** Every `SoundPlay` of a sound (`$01–$7F`) resets NR50 to `$77`, so a sound effect during a fade-out ends the fade.
- **Repeat.** It replays the id through `SoundPlay` and resets the fade too. It is not counted down while the music is paused.

---

## 4. Output

### 4.1 Track output (`ApplyTrack`)

The update flags of the track are handled in this order, then cleared:

| Bit | Name | Action |
|---|---|---|
| 7 | key-off | §4.2 |
| 6 | duty | tracks 0, 1, 4, 5: NRx1 = first byte of the instrument |
| 5 | pitch | §2.5. Track 3: nothing. Track 7: NR43. Others: NRx3 = period low, NRx4 = period high (no trigger); the high byte is kept for the triggers |
| 3 | volume | sound-effect tracks with a sounding note: written as at key-on (retrigger) |
| 4 | key-on | §4.2 |

**`WriteReg`.** All channel writes of tracks 0–3 go through `WriteReg`, which drops the write while sound-effect track *t* + 4 is active.

The exceptions are direct writes:

- `sweep`;
- the NR10 write of `snd_end` on track 4;
- `SoundInit`;
- the fade.

**Silencing a channel** (at track start, pause and `SoundInit`):

- ch1, ch2, ch4: NRx2 = `$08`, NRx4 = `$80`;
- ch1 also NR10 = `$08`;
- ch3: NR32 = 0.

### 4.2 Key-on and key-off

**Key-on** does nothing if the note-on flag (track flag bit 7) is set. Otherwise it sets the flag, then:

- **tracks 0–2:** the envelope starts at the attack (§2.7). The first step is output in the same update (the envelope step comes after the output);
- **track 3:** the drum header is started (§2.6);
- **tracks 4, 5, 7:** NRx2 = volume, NRx4 = high period | `$80`;
- **track 6:** NR32 = volume & `$60`.

**Key-off** clears the note-on flag and:

- **tracks 0–2:** starts the release if the note was sounding, otherwise stops the envelope;
- **track 3:** nothing else;
- **tracks 4, 5, 7:** NRx2 = `$08`, NRx4 = `$80`;
- **track 6:** NR32 = 0.

### 4.3 Envelope step (tracks 0–2, every frame)

If the envelope is running:

1. timer − 1; if not 0, done;
2. read the next (frames, value) pair. *frames* = 0 stops the envelope;
3. otherwise the timer = *frames*, and the value is written (§2.7).

### 4.4 Vibrato (tracks 0–2, every frame)

`vibrato d, s, a` sets the **delay** *d*, the **step** *s* (signed) and the **depth** *a*, and turns the vibrato on (track flag bit 4).

**At a note that starts** (not a legato note):

- the vibrato timer = *d*;
- the offset = 0;
- a negative step is made positive.

**Each frame** while the vibrato is on:

1. timer − 1; if not 0, done;
2. timer = 1, so after the delay it steps every frame;
3. offset += step, limited to ±depth. When the limit is reached, the offset is set to it and the step changes sign. The result is a triangle wave;
4. the pitch is output again.

The offset is added to the fine pitch with carry into the pitch index (§2.5), so a depth of *a* is ±*a*/256 semitone. In the data:

- DD1, DIG and DD2 use steps `$0A`–`$3D` and depths 50–120, about ±0.2 to ±0.47 semitone;
- UB never uses `vibrato`.

### 4.5 Sound-effect pitch and volume

- **Pitch.** `set_pitch`, `add_pitch`, notes, `set_fine` and `add_fine` only set the pitch flag; the period is written without a trigger.
- **Volume.** `set_volume` / `add_volume` while a note sounds rewrite NRx2 and retrigger (§4.1).
- A typical sound effect: `set_volume`, `key_on`, a few `set_pitch` + `wait`, `key_off`, `snd_end`.

### 4.6 Fade and master volume

**Start.** `SoundPlay($F0)` with c = *n*: fade timer = fade speed = *n*.

**Each update**, if the timer is not 0:

1. timer − 1; at 0, `wNR50` −= `$11` and it is written to NR50;
2. if NR50 is now 0, the fade stops; otherwise the timer = *n*.

### 4.7 Panning (UB only)

`PanTable` (`$464F`) has 5 bytes per channel: a mask and the NR51 bits for pan 0–3. `pan p` on track *t* sets:

- `wPanMask` = mask(*t*);
- `wPanBits` = bits(*t*, *p*);
- `wNR51` = (`wNR51` & mask) | bits.

It does **not** write NR51. NR51 is written:

- at every key-on of a music track (tracks 0–3), as `wNR51`. The re-applied mask and bits change nothing;
- at key-on and volume change of a sound-effect track, as `wNR51` with the sound effect's channel set to both sides.

**Consequences:**

- A pan change takes effect at the next music key-on on any channel.
- After a sound effect, its channel stays centred until the next music key-on.

UB uses `pan` only on tracks 0 and 1 (1,310 times). For tracks 4–7, the table index would run past the table.

### 4.8 Wave RAM

- `InitWave` is loaded by `SoundInit`.
- UB's `load_wave` (never used) does NR30 = 0, copies 16 bytes, NR30 = `$80`, NR34 = `$80`. Two unreferenced waves follow `InitWave` in UB: a square (`SpareWave1`) and a triangle (`SpareWave2`).
- Otherwise the wave never changes.

---

## 5. Track and status flags

| Field | Bits |
|---|---|
| `wFlags` (per track) | 7 note sounding, 4 vibrato on, 3 legato, 2 set by `NX_BIT5` (never read), 1 `repeat_next` active, 0 active (the whole byte ≠ 0 = active) |
| `wUpdate` (per track) | 7 key-off, 6 duty, 5 pitch, 4 key-on, 3 volume |
| `wStatus` | 7 driver ready, 6 paused, 5 repeat armed |

---

## 6. Version differences

| | DD1 (v1) | DIG (v1) | DD2 (v2) | UB (v3) |
|---|---|---|---|---|
| Jump table at `$4000` | yes | no (`SoundPlay` at `$4000`) | yes | yes (the game calls the targets) |
| RAM base, array shift | `$D000`, 0 | `$CE00`, +`$10` | `$D000`, +2 | `$DD00`, 0 (envelope and vibrato arrays +3) |
| Register writes | `ldh` | `ld [$FFxx]` (3 bytes) | `ldh` | `ldh` |
| Tracks 0 and 2 start | timer 1 | timer 1 | **timer 2** | timer 1 |
| Period table | 2 bytes | 2 bytes | **3 bytes** (period, difference) | 2 bytes, C#5 corrected |
| Commands | `$C0–$DD` | `$C0–$DD` | `$C0–$DD` | `$C0–$DF` (+ `load_wave`, `pan`) |
| `SoundInit` | NR50 = 0 | NR50 = 0 | NR50 = 0 | no NR50 write; NR30 = 0 first |
| Other | | music tick hook (§6.2) | track flags cached in `wCurFlags`, channel register base in `wCurRegBase`, many `jr` | NR51 handling (§4.7) |

### 6.1 DD2

DD2 is the same logic, rewritten for speed:

- the event handlers work on a copy of the track flags (`wCurFlags`), which is written back after the read;
- the channel register base is computed once per track (`SetRegBase`);
- `ApplyPitch` skips the interpolation when the vibrato offset is 0.

**The one audible change** is the start timer of 2 for tracks 0 and 2: the melody and the wave track start one tick after the other two tracks. A model without it differs in 16,853 updates (§10).

A side effect of the flag copy: a `play_sound` that restarted the reading track itself would be overwritten by the copy. The command is never used.

### 6.2 Dig Dug

After the tempo carry, DIG ticks tracks 3 and 2, then checks the game byte `$C1F4`:

- if it is 0, it stops, so tracks 1 and 0 (the melody) do not advance;
- otherwise it ticks tracks 1 and 0 too.

The game sets `$C1F4` = 0 and mutes channels 1 and 2 through NR51 when the player stops (§1.3). As in the arcade game, the melody pauses while Dig Dug stands still. The wave and drum tracks keep going, so the song stays in time.

### 6.3 UB

UB has the version-1 code plus:

- `load_wave` and `pan` (§4.7, §4.8);
- `SfxPanCenter` (sound-effect key-on and volume change) and `WriteMusicPan` (music key-on);
- the pan variables at `$DDAC–$DDAE`, which moved the envelope and vibrato arrays by 3 bytes;
- the corrected period entry.

---

## 7. Data

### 7.1 Music

"Loop" gives the frame at which the first listed track first executes its final `snd_jump`, then the loop length in frames, at the song's tempo. Measured with the model from `songstats.py` (`logs\songstats.log`).

**DD1:**

| Sound | Header | Tempo | Loop |
|---|---|---|---|
| 32 | `$612A` | – | stop music (4 × `snd_end`) |
| 33 | `$4E9C` | 155 | 2535 + 2537 |
| 34 | `$5156` | 120 | 1636 + 1638 |
| 35 | `$5259` | 160 | 920 + 921 |
| 36 | `$536B` | 90 | 1772 + 1638 |
| 37 | `$548D` | 130 | 2739 + 2174 |
| 38 | `$5A68` | 120 | 4401 + 3993 |
| 39 | `$5F5C` | 92 | 2134 + 2137 |
| 40 | `$5D4B` | 160 | 1918 + 1843 |
| 41 | `$5731` | 130 | 5291 + 5293 |
| 42 | `$60CB` | 145 | jingle, 242 frames |
| 43 | `$607C` | 155 | jingle, 157 frames |
| – | `$4B82` | 255 | unreferenced 3-track song (`UnusedSong`, §7.4) |

**DIG:**

- 1 = stop music;
- 2–4, 7–10 and 13 are jingles of 69–367 frames;
- 5, 6, 11, 12, 14–18 loop (loop lengths 289–868 frames, tempos 95–255);
- sound 29 is a sound-effect header on the music tracks (§2.2).

**DD2:**

- 14 = stop music, 35 = stop sound effects;
- 1, 3, 4, 7–13 and 15 loop (1,843–5,421 frames, tempos 100–148);
- 2 ends after 2,699 frames, 5 and 6 are short jingles (195 and 279 frames).

**UB:**

- 17–23 = stop music;
- 24–30 loop (1,596–2,849 frames, tempos 120–154);
- 31 ends after 5,360 frames.

**Track order.** Four DD1 songs and all DD2 songs list track 1 before track 0. The order matters only in the same update, and the output order is fixed anyway (§3.1).

### 7.2 Sound effects

| | Ids | Priorities | Tracks |
|---|---|---|---|
| DD1 | 1–31, drums 44–48 | `$30–$31` (drums), `$40–$4F` | 4, 5, 7 |
| DIG | 19–40, drums 41–45 | `$30–$31`, `$40–$54`, `$7F` | 5, 6, 7 (sound 29: 0–3) |
| DD2 | 16–34, drums 36–45 | `$30–$31`, `$38` (repeating), `$40–$4F` | 4, 5, 7 |
| UB | 1–16, 32–36 | `$30–$31`, `$40` | 5, 7 |

**Repeating sounds.** DD2 22, 28 and 29 are repeating headers, with delays 8, 4 and 40. They repeat until `SoundPlay($FD)`.

**Looping sound effects.** DIG 20, 22–24, 26–28 and 30, and UB 15, loop with `snd_jump` until another sound takes the track.

### 7.3 Instruments

| | Instruments | Unused | Duty table |
|---|---|---|---|
| DD1 | 20 | 2 | `$6408` |
| DIG | 26 | 14 | `$5B05` |
| DD2 | 23 | 11 | `$7114` |
| UB | 21 | 17 | `$667E` |

The instrument banks of the four games share many identical instruments, for example `C0 01 01 00 06 A2 1E 7D 07 17 00`.

### 7.4 Data oddities

- **DD1 sounds 16 and 18** (`$6328`) are `$10, $FF`. The driver reads `$FF` as the repeat flag, the next byte (`$C0`, the first byte of `Inst00`) as the delay, and then instrument bytes as tracks: track 1 at `$0001`, track 6 at `$1EA2`, track "`$7D`" … Playing these ids would corrupt RAM. The generated `.asm` keeps the two bytes and marks them. The verification skips these two ids.
- **DD1 `UnusedSong`** (`$4B82–$4E9B`) is a complete song header for tracks 0–2 with its streams. No sound id points to it.
- **DD2 `UnusedSub`** (`$5845–$5856`) is an 18-byte music subroutine that nothing calls.
- **UB**'s two spare waves and its unused `load_wave` command (§4.8).
- **Dead code:** many tracks end with `snd_jump` followed by a `snd_end` that is never read (DIG has two in a row at `$5290`).

---

## 8. RAM

Addresses for DD1. The other games are at the same offsets from their base, plus their array shift (§6): DIG `$CE00` + `$10`, DD2 `$D000` + 2, UB `$DD00`. Each `<game>_ram.inc` lists the real addresses.

| DD1 | Name | |
|---|---|---|
| `$D000` | `wTemp` | priority of the sound being started; also the update flags during output |
| `$D001` | `wFrameCounter` | + 1 per update (not used by the driver) |
| `$D002` | `wStatus` | §5 |
| `$D003` | `wRequest` | last `SoundPlay` id |
| `$D004` | `wMusicId` | returned by `SoundUpdate` |
| `$D005`, `$D006` | `wRepeatTimer`, `wRepeatId` | |
| `$D007`, `$D008` | `wTempo`, `wTempoAcc` | |
| `$D009`, `$D00A`, `$D00B` | `wFadeSpeed`, `wFadeTimer`, `wNR50` | |
| `$D00C–$D00F` | `wSfxPriority` | tracks 4–7 (DIG `$CE10`, DD2 `$D00E`) |
| `$D010` | `wUpdate` | 8 tracks, §5 |
| `$D018` | `wFlags` | |
| `$D020`, `$D028` | `wPtrLo`, `wPtrHi` | stream pointer |
| `$D030`, `$D038` | `wInstLo`, `wInstHi` | instrument / drum table |
| `$D040` | `wTimer` | ticks (music) or frames (sound effects) |
| `$D048`, `$D050` | `wPitch`, `wFine` | |
| `$D058` | `wVolume` | |
| `$D060`, `$D068` | `wLoop`, `wLoop2` | loop counters |
| `$D070`, `$D078` | `wRetLo`, `wRetHi` | `snd_call` return address |
| `$D080` | `wRepeat` | `repeat_next` counter |
| `$D088` | `wNRx4` | last period high byte |
| `$D090–$D0AB` | `wLength`, `wGateLen`, `wGateTimer`, `wGateMax`, `wGateRatio`, `wUnusedC6`, `wTranspose` | 4 bytes each, music tracks |
| `$D0AC–$D0C0` | `wEnvIndex`, `wEnvTimer`, `wVibOffset`, `wVibStep`, `wVibDelay`, `wVibTimer`, `wVibDepth` | 3 bytes each, tracks 0–2 |

**Game-specific RAM:**

- DD2: `wCurFlags` `$D00C`, `wCurRegBase` `$D00D`.
- UB: `wPanMask` `$DDAC`, `wPanBits` `$DDAD`, `wNR51` `$DDAE`.

**Index offsets.** The code accesses the 8-track arrays as `HIGH(wSound)` / `LOW(array) + track`. A few accesses use `LOW(array) − 4` with a track number 4–7:

- the priority check and store;
- `snd_end` reaching the music track of the same channel.

---

## 9. Notes for conversion (MIDI)

**Timing:**

- One tick = 256 / `wTempo` frames. A simple converter can use 1 MIDI tick = 1 driver tick, with a tempo of 59.73 × `wTempo` / 256 ticks per second and the tick count per quarter chosen to taste (24 suits most songs).
- `tempo` is global and can change in the middle of a song.

**Notes:**

- MIDI note = 36 + (pitch index − 3) for the pulse channels, and 12 lower for the wave channel.
- The pitch index is (note byte + transpose) & 63, with `transpose` from the track and `add_pitch` / `add_fine` changing it.

**Note on and off:**

- A note sounds from its tick until its gate expires or a rest comes. The gate is max(1, length × ratio / 256) ticks, or 255 with legato / `NX_HOLD`.
- If the next note comes while the gate is still open, it is a legato pitch change (no new attack).
- The output is one frame after the tick (§3.1); this can be ignored.

**Volume:**

- Tracks 0–2: the instrument envelope's first attack value (NRx2 high nibble, or the NR32 level on ch3) is the velocity. Later steps can be CC 11.
- Sound effects use `set_volume`.

**Drums:** track 3 notes are drum numbers; each drum is a sound-effect header on ch4 (§2.6). Map each drum number to a GM percussion key.

**Vibrato:** triangle, ±depth/256 semitone, *s*/256 semitone per frame, after *d* frames. It can be pitch bend or CC 1.

**Loops:** the final `snd_jump` marks the song loop. Expand `snd_loop`, `snd_loop2`, `snd_call` and `repeat_next`.

**Dig Dug:** tracks 0 and 1 only advance while the player moves. For music conversion treat `$C1F4` as 1.

**Panning (UB):** `pan` on tracks 0 and 1 maps to CC 10. It takes effect at the next note on any music track.

---

## 10. Verification

**Byte-exact rebuild** of each driver from `$4000` to the end of its data (`tools\verify.py`, `tools\build_all.py`, `logs\verify.log`).

**Driver against emulator** (`tools\verify_emu.py`, PyBoy 2.x).

- **Harness.** A small harness in WRAM (`$C000`) runs the original driver with interrupts and the LCD off:
  - it unmaps the boot ROM and maps the driver bank;
  - each step, it optionally calls `SoundPlay` (a = id, c = parameter), then `SoundUpdate`.
- **Logging.** Hooks on every register-writing instruction of the driver log (step, register, value).
- **The model.** `tools\model_tj.py` is a Python model written from §2–§6, with the driver RAM as a 256-byte array in the game's layout. It produces the same log, and the two are compared write by write.

| Test | DD1 | DIG | DD2 | UB |
|---|---|---|---|---|
| Every sound, 6,000 updates each (`logs\verify_emu_*.log`) | 46 sounds, 169,044 writes, 0 differ | 45 sounds × 2 (`$C1F4` = 1 and 0), 363,635 writes, 0 differ | 45 sounds, 351,189 writes, 0 differ | 36 sounds, 133,354 writes, 0 differ |
| 40 scenarios each: one music, 20–80 random sounds, music changes, fades, pauses, resumes and repeat cancels at random updates over 3,000 updates; DIG also toggles `$C1F4` (`logs\verify_mix_*.log`) | 208,591 writes, 0 differ | 301,388 writes, 0 differ | 425,351 writes, 0 differ | 237,596 writes, 0 differ |

**Synthetic tests** (`tools\synth_test.py`, `logs\synth_test.log`). Patched copies of DD1 and UB (written to `test\`) put test sounds into unused space: DD1 `UnusedSong`, UB's unused instruments. They exercise what the games never use:

- `add_volume`, `unused_c6`, `sweep`, `snd_nop`, `play_sound`, `vibrato_on` / `vibrato_off`, `NX_BIT5`, `NX_SHORT`, `gate_max`;
- legato, negative vibrato steps, fine-pitch borrow and carry;
- volume changes on sound-effect tracks 4 and 6 while a note sounds;
- `SoundPlay($85)`, pause, resume and fade;
- UB's `pan` 1–3 and `load_wave` on music and sound-effect tracks.

7 scenarios, 4,062 writes, 0 differ. This test found the one model error during the work: UB also re-centres the pan when the volume of the wave sound effect changes (§4.7).

**Sanity checks** (`tools\sanity_check.py`, `logs\sanity.log`). Deliberately wrong models are caught (differing updates):

| Wrong model | DD1 | DIG | DD2 | UB |
|---|---|---|---|---|
| no muting of music under sound effects (each sound over a song) | 260 | 176 | 451 | 74 |
| gate length without the minimum of 1 | 11 | 0 | 0 | 0 |
| DD2 tracks 0 and 2 start with timer 1 | | | 16,853 | |
| UB without the music NR51 writes | | | | 1,908 |
| Dig Dug ticks all 4 tracks while `$C1F4` = 0 | | 11,501 | | |
| exact period difference instead of each version's interpolation | 0 | 0 | 0 | 0 (same values, §2.5) |

**Coverage.** The model runs cover 99 % of its lines. Not covered:

- `SoundUpdate` while `SoundPlay` is running (the harness cannot interrupt);
- a volume command on a music track while a note sounds;
- a vibrato that carries into the next pitch index.

**Not verified:**

- the game-side code (§1.3), beyond the update count in the title and demo screens and the Dig Dug `$C1F4` code;
- which sound is used where in each game;
- anything on hardware.

---

## 11. Files

| File | Contents |
|---|---|
| `rgbds\DD1_sound.asm`, `DIG_sound.asm`, `DD2_sound.asm`, `UB_sound.asm` | driver code, tables and all sound data of each game |
| `rgbds\tj_sound.inc` | registers, note names, data macros |
| `rgbds\DD1_ram.inc`, `DIG_ram.inc`, `DD2_ram.inc`, `UB_ram.inc` | RAM symbols per game |
| `tools\gen_tj.py` | generates an `.asm` from a ROM: `python tools\gen_tj.py DD1 rgbds\DD1_sound.asm` (also writes the RAM include) |
| `tools\tjfmt.py` | per-game layout, header / stream / instrument / drum parsers (a base for a converter) |
| `tools\names.py` | routine names and RAM layouts |
| `tools\build_all.py`, `verify.py` | build and byte compare |
| `tools\emu_log.py`, `model_tj.py`, `verify_emu.py`, `synth_test.py`, `sanity_check.py` | emulator harness, model and checks. Run from the folder with the ROMs: `python tools\verify_emu.py DD1` (all sounds) or `… DD1 mix 40 3000` (scenarios); PyBoy and RGBDS needed |
| `tools\songstats.py`, `game_calls.py` | per-sound statistics (§7), game-side call counts (§1.3) |
| `tools\sm83.py`, `trace.py`, `lst.py` | disassembler, recursive tracer, plain listing (`python tools\lst.py ROM bank start end`) |
| `logs\*.log` | outputs of the checks |
