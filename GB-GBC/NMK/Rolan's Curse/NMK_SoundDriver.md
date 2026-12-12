# NMK — Sound Driver (Rolan's Curse, Ninja Taro, Rolan's Curse II)

Disassembly and documentation of the sound driver shared by *Rolan's Curse (U) [!].gb* (RC1), *Ninja Taro (U) [!].gb* (NT) and *Rolan's Curse II (U) [!].gb* (RC2). All three games keep the whole driver, its tables and all sound data in **ROM bank 1**. It is a frame-based sequencer:

- **8 tracks.** Tracks 0–3 are for sound effects and tracks 4–7 for music. Track *n* always plays on channel (*n* & 3) + 1. On each channel the sound-effect track wins while it is active.
- **Notes are one byte:** a length index (high nibble) and a note in the octave (low nibble). The length index selects a frame count from one of 4 "speed" tables.
- **Per-track effects:** a volume envelope, a pitch envelope and a looping vibrato. All three are lists of (value, frames). There are also pan, duty, wave, transpose and key commands, plus a "detune" that lowers the pitch slightly.
- **Flow control:** jump, jump every second time, counted loop and call/return. Each track has its own call stack in RAM.
- **Register writes are buffered.** Every update builds the 4 channels' register values in RAM. At the end, only the values that differ from the last write are written. A volume change retriggers the note.

The code is the same in all three games except in two places (§6):

- **RC1** (version 1) uses an older "detune" formula.
- **NT** (version 2) has the newer formula.
- **RC2** (version 3) has the newer formula and a shorter `SoundInit` that clears all driver RAM. RC2 also moved the driver to `$5580`, has a corrected period table and stores some tables at the end of the bank.

| | Rolan's Curse | Ninja Taro | Rolan's Curse II |
|---|---|---|---|
| ROM | 64 KB, MBC1 | 128 KB, MBC2 | 128 KB, MBC2 |
| Driver | bank 1, `$5E80` | bank 1, `$5E80` | bank 1, `$5580` |
| Code | `$5E80–$6692` | `$5E80–$6690` | `$5580–$5D50` |
| Sound table | `$69F2`, 64 sounds | `$6A96`, 64 sounds | `$5D61`, 49 sounds |
| Waves / envelopes / vibratos | 10 / 35 / 5 | 12 / 35 / 5 | 5 / 21 / 3 |
| End of driver data | `$7FF3` (`$7F61–$7FF3` are unreferenced leftovers) | `$7E92` (rest of the bank is game graphics) | `$7FF5` |
| Disassembly | `rgbds\RC1_sound.asm` | `rgbds\NT_sound.asm` | `rgbds\RC2_sound.asm` |
| Rebuild | **byte-identical**, 8,564 bytes | **byte-identical**, 8,211 bytes | **byte-identical**, 10,870 bytes |

All three files share `rgbds\nmk_sound.inc` (registers and data macros) and `rgbds\nmk_ram.inc` (RAM). Build (RGBDS 0.9.1, no warnings with `-Wall`):

```
rgbasm -Wall -o RC1.o RC1_sound.asm
rgblink -o RC1.gb RC1.o
python ..\tools\verify.py "..\Rolan's Curse (U) [!].gb" RC1.gb 1 5E80 7FF4
```

The other two games build the same way:

- `NT_sound.asm`: verify with range `5E80 7E93`.
- `RC2_sound.asm`: verify with range `5580 7FF6`.

The linked file contains only the driver section; everything else is filler. Song data is written with macros (§2.6). The driver code uses no macros.

**External dependency.** The driver calls the bank-0 RST vectors `$00–$38`. In all three games each is `ld hl,n / add hl,de / ret`, so `rst $08*n` gives hl = de + n. The code uses this for every access to a track or slot field. The vectors are part of the game, not of the `.asm` files.

## Summary

- **Timing.** Everything counts **updates**: `SoundUpdate` is called once per frame (59.73 Hz). There is no tempo value. Note lengths come from 4 tables, chosen per track with `speed` (§2.3). A quarter note is 36, 32, 28 or 24 frames, which is 99.6, 112.0, 128.0 or 149.3 BPM.
- **Pitch.** The note is the track's **key** (`key`, `octave_up/down`) + the note nibble (0–14) + the **transpose** (sign and magnitude). It indexes a 72-entry period table, C2 to B7. The wave channel sounds an octave lower than the pulse channels.
- **Volume.** On ch1, ch2 and ch4, NRx2 = min(envelope high nibble, track volume) | envelope low nibble. So the envelope value is an NRx2 byte, and the track volume is a cap. The wave channel instead has a **gate**: the note sounds for (gate − 1) frames at NR32 = volume << 1.
- **Sound effects vs music.** A sound is a header of (track, stream) pairs. Starting a sound simply (re)starts those tracks. Track *n* (0–3) hides track *n* + 4 on the same channel while it is active. Nothing is restored when it ends: the music track simply becomes audible again.
- **Quirks** (§3.6, §4.4, §7.4):
  - the volume-envelope slots of tracks 2/6 are shared with tracks 1/5, so starting or ending a wave-channel track freezes the ch2 envelope;
  - a loop in RC1 sound 5 never ends;
  - one RC2 rest has a length index of 0, so its length is read from the byte before the length table;
  - the RC1 / NT period table has a C#5 a third of a semitone flat (fixed in RC2).
- **Verified** against the original ROMs in PyBoy (§10). A Python model of this document reproduces **every sound-register write**:
  - every sound: 6,000 updates each;
  - 60 random scenarios: music with about 60 sound effects each, music changes, and stop;
  - about 6.2 million writes in total, 0 differences.

---

## 1. Interface

### 1.1 Jump table (all three games)

The game maps ROM bank 1 and calls:

| RC1 / NT | RC2 | Routine | Input |
|---|---|---|---|
| `$5E80` | `$5580` | `SoundUpdate` | – one frame of the driver (§3.1) |
| `$5E83` | `$5583` | `SoundPlay` | a = sound id. Puts it in a 16-entry queue (no overflow check). One queued sound starts per update |
| `$5E86` | `$5586` | `SoundInit` | clears the driver RAM and the sound registers, empties the queue |

**`SoundInit`** writes 0 to the sound registers, which turns the APU off (NR52 = 0). The first update turns it on again (§5.5).

- **RC1 / NT** clear the tracks, the slots, the queue indices and both register buffers (`$DC00–$DD2F`, `$DD31–$DD32`, `$DD4F–$DD78`). They write 0 to NR10–NR14, NR21–NR24, NR30–NR34, NR41–NR44 and NR50–NR52, then fill the queue with `$FF`. The transpose bytes (`$DD43–$DD4A`) and the call stacks are not cleared.
- **RC2** clears `$DC00–$DDFF` (256 + 256 bytes), writes 0 to every register `$FF10–$FF26` (including the unused `$FF15` and `$FF1F`), then fills the queue with `$FF`.

### 1.2 Callers

The wrappers map bank 1 and restore the previous bank afterwards:

- RC1 writes the bank to `$3FFF` (MBC1).
- NT writes `$21FF` and RC2 writes `$21FF` (MBC2).

**RC1:**

- `SoundInit` is called at `$01BF`.
- `SoundPlay`: wrapper `$0639`, used from about 40 places.
- `SoundUpdate`: wrapper `$0630`, called from one branch of the VBlank handler (`$04DA`) and from `$058E` and `$1CDA`.

**NT:**

- `SoundInit` at `$01AB`.
- `SoundPlay` wrapper at `$04CD`. Ids below `$0F` are also stored in `$C45F`.
- `SoundUpdate` wrapper at `$04C4`.

**RC2:**

- `SoundInit` at `$01AB`.
- `SoundPlay` wrapper at `$0511`. It ignores ids ≥ `$31` (49). There are fixed entry points at `$0503`, `$0507`, `$050B` and `$050F` for sounds `$2E`, `$1D`, `$20` and `$1F`.
- `SoundUpdate` wrapper at `$04F6`. It does nothing while `$FFC3` ≠ 0, so the sound freezes. It is called from the VBlank handler (`$03D5`) and many wait loops.

**Measured rate.** In the title and demo screens, RC1 and NT call `SoundUpdate` once per frame. RC2 does too, but skips the frames in which `$FFC3` is set.

---

## 2. Data format

### 2.1 Sound table and headers

`SoundTable` is a list of words, one per sound. Each word points to a header:

```
header = { track stream_ptr } $FF      ; track 0-7, stream word
```

Starting a sound (§3.2) sets each listed track's flags to `$C0` (active, starting) and its stream pointer. Tracks not listed keep playing.

**Sound 0** in all three games lists all 8 tracks with one shared stream, so it stops everything:

- In RC1 and NT the stream sets neutral values (`speed 0`, `volume 0`, `envelope 0, NONE`, `vibrato_off`, `detune_off`, `pan_center`, `transpose 0`, `key 2, 0`) and ends. This also resets the values that carry over between sounds (§3.3).
- In RC2 it is `speed 0`, `rest 12`, `end_track`: a 1-frame rest, then the end.

### 2.2 Track stream

| Byte | Params | Macro | Meaning |
|---|---|---|---|
| `$00` | – | `snd_nop` | nothing; reading continues |
| `$01–$CF` | – | `note L, N` / `noise L, N` / `rest L` | **note**: high nibble = length index *L*, low nibble = note *N* (0–14), *N* = 15 is a rest. Reading stops here |
| `$D0–$DF` | – | `volume v` | track volume = *v* << 4 |
| `$E0` | *v*, *p* | `envelope v, p` | volume envelope *v* (wave channel: gate frames), pitch envelope *p* (`$FF` = none) |
| `$E1` | *n* | `vibrato n` / `vibrato_off` | vibrato *n*, `$FF` = off |
| `$E2` | *k* | `key oct, semi` | key = `KeyTable[k]` = 12 × (*k* >> 4) + (*k* & 15) |
| `$E3` | – | `tie` | the next note does not retrigger (§3.4) |
| `$E4`, `$E5` | – | `detune_on`, `detune_off` | detune (§5.3) |
| `$E6`, `$E7`, `$E8` | – | `pan_center`, `pan_left`, `pan_right` | NR51 bits of the track |
| `$E9` | *x* | `noise_mode x` | track +6 = *x*: for the noise channel, the low bits of NR43 (bit 3 = 7-bit LFSR, bits 0–2 = divisor) |
| `$EA` | *t* | `transpose t` | transpose in semitones, bit 7 = negative (`$81` = −1) |
| `$EB`, `$EC` | – | `octave_up`, `octave_down` | key ± 12 |
| `$ED–$EF` | – | `db` | nothing (1 byte) |
| `$F0–$F3` | – | `duty d` | NRx1 = *d* << 6 |
| `$F4` | *w* | `wave w` | wave number; the wave is loaded at the next output (§5.4) |
| `$F5–$F8` | – | `speed s` | length table *s* = 0–3 |
| `$F9` | word | `snd_jump` | jump |
| `$FA` | word | `snd_jump_alt` | toggles track flag bit 2. It jumps when the bit becomes 0, so every second time it is read. The first time, reading continues after it |
| `$FB` | *n* | `loop_start n` | loop counter = *n* |
| `$FC` | word | `loop_end` | counter − 1. If it is not 0, jumps to word + 2, i.e. just after the `loop_start` the word points at |
| `$FD` | word | `snd_call` | pushes the address after the command, jumps |
| `$FE` | – | `snd_ret` | pops the address |
| `$FF` | – | `end_track` | stops the track (§3.5) |

**Reading.** Commands are read one after another until a note, a rest or `$FF`. All of them take effect in the same update as that note.

**Loops.** There is one loop counter per track, so loops do not nest. `loop_start` is always just before the loop body, and `loop_end` points at it. RC1 has one exception, §7.4.

**Calls.** Each track has a 16-word stack (§8), and calls nest. Neither the stack nor `snd_ret` is checked.

### 2.3 Note lengths

The length of a note or rest is `NoteLengths[L + 12 × speed]`, in updates. The table base address is one byte before the table, so index 0 of speed 0 reads the last byte of the previous table. For speeds 1–3, index 0 reads the previous speed's index 12.

| *L* | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| speed 0 | 144 | 108 | 72 | 54 | 36 | 27 | 18 | 9 | 12 | 6 | 3 | 1 |
| speed 1 | 128 | 96 | 64 | 48 | 32 | 24 | 16 | 8 | 12 | 5 | 4 | 1 |
| speed 2 | 112 | 84 | 56 | 42 | 28 | 21 | 14 | 7 | 4 | 3 | 2 | 1 |
| speed 3 | 96 | 72 | 48 | 36 | 24 | 18 | 12 | 6 | 4 | 3 | 2 | 1 |

*L* = 1–8 are whole, dotted half, half, dotted quarter, quarter, dotted eighth, eighth and sixteenth notes. *L* = 9–12 are short values (mostly triplet or grace lengths).

The table is the same in the three games. *L* = 0 occurs once (RC2, §7.4).

### 2.4 Pitch

**Tone channels** (ch1–ch3):

- index = note + key + transpose (all 8-bit; the transpose is sign and magnitude);
- period = `PeriodTable[index]`, 72 words:
  - index 0 = C2 (`$02C`, 65.4 Hz on a pulse channel);
  - index 71 = B7 (`$7DF`).

Larger indexes would read past the table; the data never makes one.

**Key.** `key` sets it to octave × 12 + semitone. The data uses octaves 0–4 and semitones 0–11. `KeyTable` covers octaves 0–5.

**Noise channel** (ch4):

- the note nibble is a **noise step** 0–13 (track +7);
- NR43 = `NoiseShiftTable[step]` | track +6;
- the table is `$D0, $C0, … , $10, $00`, i.e. clock shift = 13 − step, so higher steps sound higher;
- track +6 is set by `noise_mode` (width bit and divisor);
- key and transpose are not used.

**Period table differences.** RC1 and NT use the same table. Its C#5 entry (`$70F`) is a third of a semitone flat. RC2 corrected it to `$714` and changed six other entries by 1–2.

### 2.5 Envelopes and vibratos

**Volume and pitch envelopes** (`EnvelopeTable`, shared by both kinds):

```
envelope = { value frames } $FF        ; frames 0 = 256
         | $80 pan                     ; sets the owning track's pan bits (1 right, 2 left, 3 both)
```

- **Volume envelope.** *value* is an NRx2 byte: volume in the high nibble, hardware envelope bits in the low nibble.
- **Pitch envelope.** *value* is a period offset (§5.2).
- **End.** At `$FF` the slot stops and its value becomes 0. A volume envelope that ends therefore mutes the note; most volume envelopes end on a long last step.

**Vibratos** (`VibratoTable`):

```
vibrato = header { value frames } $FF  ; $FF loops back to the first pair
header  = $80 | delay                  ; value 0 for <delay> frames first
        | $00                          ; no delay
```

*value* is a period offset, like the pitch envelope.

### 2.6 Macros (`nmk_sound.inc`)

**Notes:**

- `note L, N` with the note names `C_`, `Cs_`, `D_`, `Ds_`, `E_`, `F_`, `Fs_`, `G_`, `Gs_`, `A_`, `As_`, `B_`, `C_HI`, `Cs_HI`, `D_HI`;
- `noise L, step` is generated for tracks that play on ch4;
- `rest L`.

**Commands:** the macro names are listed in §2.2.

**Headers:** `sound_track track, label` and `sound_end`.

**Envelopes:** `env value, frames`, `env_pan p`, `env_end`.

**Vibratos:** `vib_delay n` / `vib_header x`, `vib value, frames`, `vib_loop`.

**Labels in the generated files:**

- `SoundNN` is a header;
- `SoundNN_Tt` is the first stream that a header lists for track *t*;
- `Sub_XXXX` is a `snd_call` target;
- `.lXXXX` are jump and loop targets;
- `EnvNN` and `VibNN` are the table entries.

Commands that are never read are marked `; not reached` (mostly an `end_track` after a final `snd_jump`).

---

## 3. Sequencer

### 3.1 One update (`SoundUpdate`)

1. **Start sound** (`StartQueuedSound`): take one id from the queue, if any, and start its tracks (§3.2).
2. **Tracks** (`UpdateTracks`): for track 0 to 7, in order: start handling, then the duration countdown, then event reading (§3.3, §3.4).
3. **Envelopes** (`UpdateEnvelopes`): step the 14 volume / pitch slots, in slot order (§4).
4. **Wave gates** (`UpdateCh3Gates`): for tracks 2 and 6, if active and the gate is not 0: gate − 1.
5. **Vibratos** (`UpdateVibratos`): step the 8 vibrato slots.
6. **Output** (`UpdateOutput`): for each channel, take the active track (sfx first), build its register values, and write the changed ones (§5).

### 3.2 Starting a sound

For each (track, stream) pair of the header:

- flags = `$C0` (active, starting);
- stream pointer = stream.

This happens in step 1. Step 2 of the same update then does the start handling for each starting track:

- clear bit 6;
- duration = 1, so the events are read in the same update;
- call stack pointer = `StackTops[track]`;
- stop the track's three slots (volume, pitch, vibrato);
- transpose = 0.

### 3.3 Values that carry over

Starting a track resets only its flags (so also its pan, which is 0 until a pan command), its stack, its slots and its transpose. Everything else stays from the track's previous sound:

- the effect bits (pitch envelope and vibrato enabled);
- key, volume, duty, wave, speed;
- the loop counter;
- the period.

Most streams set these values at their start, several through a shared `snd_call` routine. In RC1 and NT, sound 0 sets them to neutral values (§2.1).

### 3.4 Notes, rests and ties

When the duration reaches 0:

1. Flags bits 6, 5 and 3 are cleared: start, rest, tie.
2. Events are read (§2.2).

**The note or rest event:**

- sets the duration from the length table;
- on a rest, sets the rest flag (bit 5);
- on a note:
  - on ch1–ch3: stores the period from note + key + transpose;
  - on ch4: stores the noise step;
- if the tie flag is clear: sets the **trigger** flag (flags2 bit 4).

**After reading:**

- **Wave channel** (tracks 2 and 6): gate countdown (+F) = gate value (+8).
- **Envelope restart.** If the track is still active and the note is neither a rest nor tied:
  - its volume envelope is restarted (not on the wave channel);
  - its pitch envelope and its vibrato are restarted, if enabled.

**`tie`** must come in the same group of commands as the note it ties (bit 3 is cleared before each read). A tied note:

- changes the period without retriggering;
- does not restart the envelopes;
- still retriggers if its volume changes (§5.1).

**`envelope` and `vibrato`** set the slot's data pointer and its active bit, but not its position. The new envelope therefore starts with the next note that restarts it, normally the note that follows.

### 3.5 End of track (`$FF`)

- **Track flags:** the active bit is cleared, so the other track on the channel (or silence) takes over at the next output.
- **Slots:** its three slots are stopped.
- **Wave channel:** if track 2 ends while track 6 is active, track 6 is flagged to reload its wave. Track 2 may have loaded another wave.

### 3.6 Shared volume slot (bug)

The table of volume slots maps tracks 1 and 2 to the same slot (`wEnvSlot2`), and tracks 5 and 6 to `wEnvSlot9`. The wave-channel tracks never use a volume envelope themselves, but their start handling and `end_track` still stop "their" slot.

**Effects:**

- **When track 2 or 6 starts or ends,** the ch2 track (1 or 5) has its envelope frozen at its current value until its next note. In practice this happens when a sound effect on the wave channel starts or ends.
- **At the start of a song,** tracks are started in the order 4, 5, 6, 7. Track 5 reads its first note and restarts its envelope; then track 6's start handling stops the same slot again. Track 5's **first note therefore has no envelope**: the slot value is still 0 after `SoundInit` or `end_track`, so the note is silent.
  - RC1 and RC2 start every track 5 with a rest.
  - NT starts each track 5 with a 1-frame dummy note (`note 12, C_`), then plays an echo of track 4 (§7.1).

**In the data.** The model with separate slots differs from the original in 12 (RC1), 25 (NT) and 2 (RC2) updates over all sounds (§10).

---

## 4. Envelope and vibrato slots

### 4.1 Slot layout (8 bytes)

| Byte | Contents |
|---|---|
| 0 | flags: bit 7 active, bit 6 restart |
| 1 | frame counter |
| 2/3 | data pointer |
| 4 | index into the data (8-bit, in bytes) |
| 5 | current value |
| 6 | vibrato only: header |

**Volume / pitch slots:** 14 slots at `$DC80`.

| Track | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| volume slot | 0 | 2 | (2) | 5 | 7 | 9 | (9) | 12 |
| pitch slot | 1 | 3 | 4 | 6 | 8 | 10 | 11 | 13 |

**Vibrato slots:** 8 slots at `$DCF0`, one per track.

**Pan target.** An `env_pan` sets the pan of the track listed in `EnvPanTracks` for that slot. The shared slots 2 and 9 pan tracks 1 and 5.

### 4.2 Volume and pitch envelope step

Each update, for slots 0 to 13:

- **Restart flag set:** flags = `$80`, index = 0, read.
- **Otherwise, if active:** counter − 1. If it is not 0, nothing more. If it is 0, read.

**Read:**

- **`$FF`:** flags = 0, value = 0.
- **`$80` p:** the track's pan bits are set to *p*, index + 2, read again.
- **Otherwise:** value = byte, counter = next byte, index + 2.

### 4.3 Vibrato step

Each update, for slots 0 to 7:

- **Restart:**
  - index = 0, flags = `$80`;
  - if the header has bit 7: counter = header & `$7F`, value = 0, done;
  - otherwise read.
- **Otherwise, if active:** counter − 1. If it is not 0, nothing more. If it is 0, read.

**Read:**

- **`$FF`:** index = 0 and read again. The delay is not repeated. An empty vibrato would hang the driver; none exists.
- **Otherwise:** value = byte, counter = next byte, index + 2.

### 4.4 Frozen envelopes

A slot that is stopped (by `end_track`, a track start, or §3.6) keeps its value. A volume value that is still non-zero therefore keeps the note sounding at that volume.

---

## 5. Output

### 5.1 Channel selection and register values

For channel *c* = 0–3:

- if track *c* is active, it is output;
- otherwise, if track *c* + 4 is active, it is output;
- otherwise the channel is **silenced**:
  - NRx2 = `$08` (volume 0, "increase", so the DAC stays on);
  - NRx4 = `$80`;
  - and the last-written NRx4 is set to 0, so the trigger is written **every update** while nothing plays on the channel.

**Outputting track *t* (channel *c*):**

1. **Wave reload.** On the wave channel, if the track's wave-reload flag is set: clear it and load the wave (§5.4).
2. **Rest.** If the rest flag is set: silence as above, add the pan bits, done.
3. **NRx1** = track +8: the duty; on the wave channel, the gate value is written to NR31.
4. **NRx2:**
   - **ch1, ch2, ch4:** *e* = volume slot value; NRx2 = min(*e* & `$F0`, volume) | (*e* & `$0F`);
   - **wave channel:** NR32 = volume rotated left by 1 if the gate countdown ≠ 0, else 0. Volume 1, 2, 3 give 100 %, 50 % and 25 %. Larger values also set bits 5–6, so 7 and 15 (used in RC1) give 25 %.
   - If the new NRx2 differs from the last written one, the **trigger** flag is set.
5. **Period:**
   - ch1–ch3: §5.2, §5.3;
   - ch4: NR43 from the noise step (§2.4, §5.2).
6. **NRx3** = period low, or NR43 on ch4.
7. **NRx4** = period high (0 on ch4). If the trigger flag is set, it is cleared and bit 7 is added. The last-written NRx4 has its bit 7 cleared, so a trigger is always written.
8. **Pan:** NR51 bits (bit 0 → right, bit 1 → left, shifted by *c*) are ORed into `wNR51Acc`.

**What this means:**

- Every **volume change** retriggers the note, also on ch1, ch2 and ch4 with a hardware envelope. A volume envelope with many steps retriggers at each step, which restarts the hardware envelope too.
- A note with an unchanged volume and a tie only changes the period.

### 5.2 Period offsets (pitch envelope, vibrato)

**Tone channels.** If the pitch envelope is enabled, its slot value *x* is added to the 11-bit period, and then the vibrato value the same way:

- *x* < `$80`: period + *x* (carry into the high byte);
- *x* ≥ `$80`: period − (*x* & 7). **Only the low 3 bits** of a negative offset are used, so −1 … −7.

The offsets are in period units, so the same value bends low notes less than high notes.

**Noise channel.** The same values move the noise step:

- *x* < `$80`: step + *x*, at most 13;
- *x* ≥ `$80`: step − (*x* & `$7F`), at least 0.

### 5.3 Detune (`detune_on`)

When the track flag is set, the period is lowered by *d* after the offsets, where *h* is the period's high byte:

- **RC1:** *d* = *h* & 7, or 1 if *h* = 0. So 1–7, larger for higher notes.
- **NT, RC2:** *d* = (8 − *h*) & 7. So 7 … 1 for *h* = 1 … 7, and 0 for *h* = 0. This is roughly proportional to (2048 − period), so the detune is nearly constant in cents: about 7–14 cents over most of the range, more for the highest notes. In RC1 it goes from about 1 cent for low notes to almost a semitone for the highest.

`detune_on` is used 6 times in RC1 and 3 times in NT. RC2 never uses it.

### 5.4 Wave loading

Loading a wave:

1. NR30 = 0, then NR30 = `$80`.
2. The 16 bytes of `WaveTable[wave]` are copied to wave RAM.

It happens when `wave` was read, and for track 6 after track 2 ended (§3.5).

### 5.5 Commit (`CommitRegisters`)

1. **NR51.** If `wNR51Acc` differs from NR51 (as read from the register), write it.
2. **NR50.** If NR50 ≠ `$FF`, write `$FF`.
3. **NR52.** If NR52 bit 7 is clear, set it.
4. **Channel registers.** For NR10–NR14 and NR21–NR24, then the wave channel, then NR41–NR44: each value that differs from the last written one is written and remembered.
5. **Wave channel.** If the new NR34 differs from the last written NR34, NR30 bit 7 is cleared and set again **before** NR31–NR34 are written. In practice this happens at every trigger, and every update while ch3 is idle.

**NR10** is never changed from 0.

**After `SoundInit`.** The APU is off, so the first update's NR51 and NR50 writes are ignored by the hardware. They are repeated in the second update.

---

## 6. Version differences

| | RC1 (v1) | NT (v2) | RC2 (v3) |
|---|---|---|---|
| Detune (§5.3) | *h* & 7, at least 1 | (8 − *h*) & 7 | (8 − *h*) & 7 |
| `SoundInit` | selective clear; NR10–NR14, NR21–NR24, NR30–NR34, NR41–NR44, NR50–NR52 | as RC1 | clears `$DC00–$DDFF`; `$FF10–$FF26` |
| Code address | `$5E80` | `$5E80` (2 bytes shorter from `$6440` on) | `$5580` |
| Period table | C#5 = `$70F` | as RC1 | corrected (§2.4) |
| Table order after the code | stack tops, lengths, periods, waves, vibratos, envelopes, sounds | as RC1 | stack tops, sounds, envelopes, vibratos, waves, lengths, periods |

Everything else is identical: the command set, the slot logic, the output and the RAM layout. The `NMK_VERSION` symbol in each `.asm` records the version.

---

## 7. Data

### 7.1 Music

Music sounds use tracks 4–7. "Loop" gives the frame at which the track first reaches its final `snd_jump`, then the loop length in frames.

**RC1:**

| Sound | Header | Speeds | Loop (track 4) | Notes |
|---|---|---|---|---|
| 0 | `$6A72` | 0 | – | stop all |
| 1 | `$6A99` | 2 | 897 + 896 | |
| 2 | `$6B42` | 3 | 3265 + 3072 | tracks 5–7 loop every 1536 |
| 3 | `$6C7D` | 0, 2 | 2689 + 2688 | |
| 4 | `$6D2A` | 3 | 769 + 768 | |
| 5 | `$6DD1` | 0, 2 | 1121 + 1120 | track 6 never leaves its first loop (§7.4) |
| 6 | `$6E8B` | 2 | 224 + 224 | |
| 7 | `$6F80` | 0, 2 | 449 + 448 | |
| 8 | `$7047` | 3 | 385 + 384 | |
| 9 | `$713E` | 3 | 1729 + 1536 | |
| 10 | `$7230` | 2 | 3585 + 3584 | |
| 11 | `$7384` | 0, 3 | 769 + 768 | |
| 12 | `$7443` | 3 | 960 + 768 | |
| 13 | `$74CD` | 2, 3 | 3841 + 2304 | |
| 14 | `$765D` | 3 | 385 + 384 | |
| 15 | `$7754` | 0 | 2448 + 2304 | |
| 16 | `$78F2` | 2 | 3585 + 2240 | |
| 17 | `$7B61` | 0, 2 | – | jingle, ends after about 455 frames |
| 18 | `$7BCB` | 0, 2 | – | jingle, 178 frames |
| 19 | `$7C48` | 0 | – | silence (all tracks of the music end) |

**NT.** Sounds 0–17 are music:

- 0 = stop all;
- 1–14 are songs; track 4 first reaches its loop point after 1,024 to 5,148 frames;
- 15, 16 and 17 are jingles (288, 288 and 96 frames);
- sounds 18–25 point at sound 0's header.

**The NT echo.** Every NT track 5 starts with a 1-frame `note 12, C_`. In 8 of the 17 songs it then sets its own volume, duty and pan and `snd_jump`s into track 4's stream, often after a short rest. Track 5 then plays the same part as track 4, a few frames later: an **echo**. Its loop point comes 1–5 frames after track 4's.

**RC2.** Music sounds:

- 0 = stop all;
- 1–8, 10–13 and 22 are songs (loops of 1344 to 4096 frames);
- 15 and 16 are jingles (about 190 and 480 frames);
- 9 and 14 are jingles on the **sound-effect tracks** 0–3, so they play over the music;
- 18 and 19 share a header that loops a 4-frame pattern on track 7.

### 7.2 Sound effects

All sound effects use tracks 0–3:

- **RC1:** 20–63, of which 14 headers are empty (30 sound effects);
- **NT:** 26–63, of which 11 are empty (27);
- **RC2:** 17, 20, 21, 23–48 (29 + the two jingles 9 and 14).

RC1 and NT sound effects use speed 3, RC2's mostly speed 2. They last 3–132 (RC1), 3–112 (NT) and 2–203 (RC2) frames.

A sound effect that uses only some channels leaves the music audible on the others. Because tracks are restarted rather than queued, a sound effect replaces any sound effect on the same tracks.

### 7.3 Tables

| | RC1 | NT | RC2 |
|---|---|---|---|
| `WaveTable` | `$6763`, 10 waves | `$6761`, 12 waves | `$7EE6`, 5 waves |
| `VibratoTable` | `$6803`, 5 | `$6821`, 5 | `$7EBA`, 3 |
| `EnvelopeTable` | `$684B`, 35 | `$6881`, 35 | `$7DE5`, 21 |
| `NoteLengths` (base − 1) | `$66A2` | `$66A0` | `$7F35` |
| `PeriodTable` | `$66D3` | `$66D1` | `$7F66` |

**Envelope data:**

- RC1 and NT use a frame count of 0 (256 frames) for held steps: 22 and 18 times. RC2 never does.
- `env_pan` is used 10 (RC1), 20 (NT) and 24 (RC2) times.

**Noise.** RC2's percussion uses `noise_mode` `$09–$0F` (7-bit LFSR). RC1 and NT mostly use `$00`.

### 7.4 Data oddities

- **RC1 sound 5, track 6** (`$6E6B`): the `loop_end` points at the track start (`$6E56`), not at its `loop_start` (`$6E62`). The jump goes to `$6E58`, which is before the `loop_start`, so the counter is reset to 4 on every pass and **the loop never ends**. The rest of the track never plays: four transposed calls of a 4-note figure at `$6E71–$6E8A`.
- **RC2** (`$7D3E`): a rest with length index 0 (`$0F`). Its length is the byte before the length table: the last byte of wave 4, `$41` = 65 frames.
- **Unreferenced data:**
  - **RC1:** `$7F61–$7FF3` (after the last sound), older track fragments. The `.asm` keeps them as `db` under `Leftover:`.
  - **NT:**
    - one vibrato at `$6873` with a 21-frame delay, not in the table;
    - two short envelopes at `$6936` and `$6939`;
    - 72 bytes at `$69F7–$6A3E` that no table points at. The `.asm` shows them as envelope steps, but where the steps really start is unknown.
- **Dead code:** many tracks end with `snd_jump` followed by an `end_track` that is never read.

---

## 8. RAM (all three games, `nmk_ram.inc`)

| Address | Name | |
|---|---|---|
| `$DC00–$DC7F` | `wTrack0`–`wTrack7` | 16 bytes each (below) |
| `$DC80–$DCEF` | `wEnvSlot0`–`13` | §4.1 |
| `$DCF0–$DD2F` | `wVibSlot0`–`7` | |
| `$DD30` | `wCurTrack` | track being processed |
| `$DD31`, `$DD32` | `wQueueRead`, `wQueueWrite` | queue indices (& 15) |
| `$DD33–$DD42` | `wQueue` | 16 sound ids, `$FF` = empty |
| `$DD43–$DD4A` | `wTranspose` | per track, sign + magnitude |
| `$DD4B`, `$DD4D` | `wShadowPtr`, `wCurTrackPtr` | working pointers |
| `$DD4F–$DD60` | `wNewRegs` | values to write: NR10; NR11–NR14 (`$DD50`); NR21–NR24 (`$DD54`); NR30 (`$DD58`, unused); NR31–NR34 (`$DD59`); NR41–NR44 (`$DD5D`) |
| `$DD62` | `wNR51Acc` | NR51 built during the output |
| `$DD64–$DD75` | `wLastRegs` | last written values, same layout (+`$15`) |
| `$DD79–$DE78` | `wStacks` | call stacks: track *t*'s stack starts at `$DD98` + 32*t* and grows down, 2 bytes per call |

**Track slot:**

| Byte | Name | |
|---|---|---|
| +0 | flags | 7 active, 6 starting, 5 rest, 4 detune, 3 tie, 2 alt-jump toggle, 1 left, 0 right |
| +1 | flags2 | 7 pitch envelope on, 6 vibrato on, 5 load wave, 4 trigger |
| +2 | duration | updates left |
| +3/+4 | pointer | |
| +5 | key | |
| +6/+7 | period | noise: +6 = NR43 low bits, +7 = noise step |
| +8 | duty | NRx1; wave channel: gate frames |
| +9 | wave | |
| +A | volume | high nibble |
| +B | speed | 0, 12, 24, 36 |
| +C | loop counter | |
| +D/+E | stack pointer | |
| +F | gate countdown | wave channel |

---

## 9. Notes for conversion (MIDI)

**Timing:**

- One update is one frame (59.73 Hz). Lengths are in updates, so at 24 ticks per quarter:
  - speed 3 (24 frames per quarter) gives 1 tick = 1 frame, 149.3 BPM;
  - speeds 0, 1 and 2 have 36, 32 and 28 frames per quarter (99.6, 112.0 and 128.0 BPM).
- A simple converter can use 1 tick = 1 frame with a tempo of 59.73 × 60 / PPQN, or switch tempo when a track changes speed.
- Tracks can use different speeds at the same time, so frames are the safe unit.

**Notes:**

- MIDI note = 36 + key + note + transpose on the pulse channels;
- the wave channel sounds an octave lower: 24 + key + note + transpose;
- `octave_up/down` and `key` can occur anywhere, also inside subroutines.

**Lengths:**

- A note lasts its full length, unless the next event is tied.
- `tie` + note = legato: the pitch changes, no new note-on, except when the volume changes.
- On the wave channel, the sound stops after (gate − 1) frames; gate `$FE` is effectively "full length".

**Volume:**

- min(envelope, track volume) per frame.
- For MIDI, the track volume (`volume`) maps to velocity or CC7. The first envelope value is the attack level.
- Envelopes with long steps can be approximated by CC11.

**Pitch effects:**

- The vibrato and the pitch envelope are offsets in period units: the cents depend on the note.
- A vibrato with ±2–3 units on a mid note is about ±10–20 cents.

**Loops:**

- The final `snd_jump` back marks the song loop.
- `loop_start` / `loop_end` and `snd_call` must be expanded.
- `snd_jump_alt` alternates between falling through and jumping, and needs its toggle bit per track.

**Channels:**

- Tracks map 1:1 to channels.
- Sound effects (tracks 0–3) are separate sounds; for music conversion only tracks 4–7 matter, except RC2 sounds 9 and 14 (§7.1).

**Echo tracks in NT:** track 5 is a delayed copy of track 4 (§7.1). Convert it as is.

---

## 10. Verification

**Byte-exact rebuild** of each driver from the base address to the end of its data (`tools\verify.py`, logs in `logs\`).

**Driver against emulator** (`tools\verify_emu.py`, PyBoy 2.9):

- **Harness.** A small harness in WRAM runs the original ROM's driver with interrupts off:
  - it turns the LCD off;
  - calls `SoundInit`, then `SoundPlay(n)`;
  - then calls `SoundUpdate` in a loop.
  - Further sounds are queued between updates through a command byte.
- **Logging.** Hooks on every sound-register write instruction log (update, register, value). The NR30 off/on pair is logged from one hook (see the note below).
- **The model.** `tools\model_nmk.py` is a Python model written from §2–§5. It produces the same log, and the two are compared update by update.

| Test | RC1 | NT | RC2 |
|---|---|---|---|
| Every sound, 6,000 updates each (`logs\verify_emu_*.log`) | 64 sounds, 1,973,588 writes, 0 differ | 64 sounds, 1,969,416 writes, 0 differ | 49 sounds, 1,548,140 writes, 0 differ |
| 20 scenarios each: one music, 20–80 random sounds (including stop and other music) at random updates over 3,000 updates (`logs\verify_mix_*.log`) | 209,412 writes, 0 differ | 238,356 writes, 0 differ | 237,147 writes, 0 differ |

**Sanity checks** (`tools\sanity_check.py`, 2,000 updates per sound, `logs\sanity.log`). Deliberately wrong models are caught:

| Wrong model | RC1 | NT | RC2 |
|---|---|---|---|
| the other version's detune formula | 646 differing updates | 895 | 0 (RC2 never uses detune) |
| max instead of min for envelope and track volume | 4,643 | 1,543 | 2,582 |
| separate volume slots for tracks 2 and 6 (§3.6) | 12 | 25 | 2 |

**Coverage.** The runs cover 99 % of the model. Not covered:

- `$00`;
- `$ED–$EF`;
- a negative period offset that borrows from the high byte.

None of these occur in the data.

**Not verified:**

- the game-side code (§1.2), beyond a count of update calls per frame in the title screens;
- which sound is used where in each game;
- anything on hardware. Two things the comparison takes from the emulator rather than tests are that NR50, NR51 and NR52 read back as written, and that writes to them while the APU is off are ignored.

**Note on PyBoy.** Hooks on two instructions that execute back to back (the NR30 `res 7` / `set 7` pair) make PyBoy 2.x hang in `tick()`, as can a running LCD with this harness. The harness avoids both.

---

## 11. Files (`GBAudioLab\NMK\`)

| File | Contents |
|---|---|
| `rgbds\RC1_sound.asm`, `NT_sound.asm`, `RC2_sound.asm` | driver code, tables and all sound data of each game |
| `rgbds\nmk_sound.inc` | registers, note names, data macros |
| `rgbds\nmk_ram.inc` | RAM symbols and field offsets |
| `tools\gen_nmk.py` | generates an `.asm` from a ROM: `python tools\gen_nmk.py RC1 "Rolan's Curse (U) [!].gb" rgbds\RC1_sound.asm` (also `NT`, `RC2`) |
| `tools\nmkfmt.py` | per-game layout and the stream / envelope parsers (a base for a converter) |
| `tools\verify.py` | byte compare of a bank range |
| `tools\verify_emu.py`, `emu_log.py`, `model_nmk.py`, `sanity_check.py` | emulator harness, model and checks. Run as `python tools\verify_emu.py RC1` (all sounds) or `… RC1 mix` (scenarios), from the folder with the ROMs; PyBoy needed |
| `tools\songstats.py` | loop lengths and speeds per sound (§7) |
| `tools\sm83.py`, `gbtrace.py`, `gbdis.py` | disassembler, recursive tracer, plain listing |
| `logs\*.log` | outputs of the checks |
