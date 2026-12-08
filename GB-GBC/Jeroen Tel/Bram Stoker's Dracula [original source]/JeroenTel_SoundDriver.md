# Jeroen Tel (Maniacs of Noise) — Sound Driver (Dracula, Mortal Kombat, Rhino Rumble)

Documentation of the Game Boy / Game Boy Color music and sound-effect driver by Jeroen Tel / Maniacs of Noise ("NINTENDO GAMEBOY - AUDIO-DRIVER, (C) 1993 MANIACS OF NOISE"). It is based on the **original source code** in `GBAudioLab\JT`, checked against the three ROMs:

| | Bram Stoker's Dracula | Mortal Kombat | Rhino Rumble |
|---|---|---|---|
| ROM | *Bram Stoker's Dracula (UE) [!].gb* (MBC1, 128 KB) | *Mortal Kombat (U) [!].gb* (MBC1, 256 KB) | *Rhino Rumble (U) [C][!].gbc* (CGB only, MBC5, 1 MB) |
| Music / SFX | Jeroen Tel, March 1993 | Allister Brimble, May 1993 ("unable to complete SFX as yet") | Jeroen Tel; source header "(C) 1993-1999" |
| Source | `Bram Stoker's Dracula.zsm` (driver + test player + data, "FINAL UPDATE VERSION") | `MUSIC.SUB` (driver + data), `MUSICVAR.SUB` (variables) | `Rhino Rumble.asm` (driver + test player + data, stand-alone 32 KB test ROM) |
| Location in the ROM | bank 2, `$4000–$6867` | bank 2, `$6100–$7D9F` | bank 23, `$4000–$7A8D` |
| Driver form in the ROM | assembly, as in the source | assembly, restructured: one routine for channels 1–3 (§1.2) | **a C port** of the driver, written for the game (§8.3) |
| Rebuild from source | **byte-identical** after 8 patches (§8.1) | **byte-identical** with `D3 = $21` (§8.2) | not possible (C port); the source driver was assembled and checked on its own |
| Emulator check (§12) | 387 runs, all writes equal | 406 runs, all writes equal | ROM C port: 164 runs; source: 156 runs; all writes equal |

Build and check (Python 3; the tools are in `GBAudioLab\JT\Rebuild\tools`):

```
python tools\builds.py           rebuild Dracula + MK, compare with the ROMs; assemble the Rhino source
python tools\verify.py 3000      run every audio number on every channel, ROM code vs model
```

## Summary

- **Four independent channel players.** The driver has no "song": the game starts one *audio number* per channel (`AUDIOIN1–4`, A = number) and calls `AUDIOPL1–4` once per frame. Each channel has its own sequence, speed, loop and end. Music and effects are the same kind of data.
- **Hierarchy:** audio number → *sequence* (list of step numbers with transpose commands) → *step* (pattern) of note events → *sound* (instrument: 4 bytes in `SOUNDFIX`) → amplitude, vibrato, pulse and arpeggio tables.
- **Software envelopes.** The volume comes from an amplitude table, one value per frame. The driver retriggers the channel whenever the value changes (NRx2 + trigger), and otherwise only rewrites the period.
- **Timing:** a speed counter gives one *tick* every *speed* frames; a note lasts *length* ticks. The source has two alternating speeds per audio number (A/B), but in all three ROMs only speed A is used (§3.1).
- **Effects:** arpeggio tables (relative or absolute notes, loop), vibrato tables (period deltas), duty-cycle tables, and a glide command (portamento from one note to another after a delay).
- **One-frame pipeline:** each `AUDIOPLx` first writes the values computed on the previous call, then advances. A new note changes the period one frame after it is read and is triggered one frame later still (§3.3).
- **Three versions.** Dracula has four copies of the player. Mortal Kombat merges channels 1–3 into one routine working on a copy in HRAM. Rhino Rumble's source fixes several bugs (two speeds, channel 4 arpeggio and noise table, channel 3 sound number). The shipped Rhino Rumble runs a C translation of that source with its own differences (§8.3).

---

## 1. Interface

### 1.1 Entry points

| Routine | Dracula (bank 2) | Mortal Kombat (bank 2) | Rhino Rumble, C port (bank 23) | |
|---|---|---|---|---|
| `MAININIT` | `$4000` | `$614E` (`INIT_MUSIC`) | `$4000` | sound on, NR50/NR51, wave RAM |
| `AUDIOIN1–4` | `$4025`, `$4070`, `$40BB`, `$4106` | `$6178`, `$6184`, `$6190`, `$619C` | `$40CA`, `$410B`, `$414C`, `$418D` | start audio number on channel 1–4 |
| `AUDIOPL1–4` | `$414B`, `$4578`, `$49A3`, `$4D7E` | `$6321`, `$635C`, `$6393`, `$679F` | `$5177`, `$5185`, `$5193`, `$52DC` | one frame of channel 1–4 |
| all channels | – | `$6100` `MUSIC_INT` (PL1–4) | `$56BA` play, `$5692` start 4, `$56C7` stop 4 | |
| game IDs | – | `$610C` `PLAY_TUNE`, `$612E` `PLAY_FX` | – | |

In Dracula and Mortal Kombat the audio number is passed in A. The Rhino Rumble C functions take a byte argument on the stack (`push af / inc sp`); `$5692` takes four (channels 1–4).

**`MAININIT`:**

| | Dracula | Mortal Kombat | Rhino Rumble (source and ROM) |
|---|---|---|---|
| NR52 | `$80` | `$80` | `$80` |
| NR51 | `$A5`: ch1 and ch3 right, ch2 and ch4 left | `$A5` | `$FF` (all centred) |
| NR50 | `$FF` | `$FF` | source `$FF`, ROM `$77` |
| wave | `DIGIWAVE` → `$FF30` (NR30 = 0 first) | same | same |

The source comment for `$A5` ("CH 4&3 TO SO2, CH 2&1 TO SO1") does not match the value. Neither Dracula nor Mortal Kombat writes NR51 anywhere else, so both play with hard-panned channel pairs.

### 1.2 `AUDIOINx` (start an audio number)

1. `AUDIONUM` = 2 × n. `SEQIND` = `AUDIOTAB[n]`, `STPIND` = `SEX` (a byte `$FF`, so the first tick reads the sequence).
2. Cleared: `SPDCHECK`, `NOTEINIT`, `STEPNUMB`, `AMPINDEX`, `AMPLITUD`, and on channels 1–3 also `SFXTRANS` and `TRANBYTE`. The C port also clears `GLDSPEED`.
3. `SPDCOUNT` = 1, `VOICTEST` = 1 (on), `LENGCOPY` = 1, `AMPLSAME` = `$FF`.
4. NR52 |= channel bit (a no-op on hardware: bits 0–3 are read-only).

Everything else (period, note, sound, effects) is kept from before. Because `AMPLSAME` = `$FF` and `AMPLITUD` = 0, the next `AUDIOPLx` writes NRx2 = 0 with a trigger: **starting an audio number cuts whatever the channel was playing**. Audio number 0 (`CLEARAUD` = `$00,$FE`) is used to silence a channel.

**Mortal Kombat** keeps one 36-byte work area in HRAM (`$FFB6–$FFD9`). `AUDIOINx` and `AUDIOPL1–3` copy the channel's WRAM block in (`copy_x_zp`), run the shared code (`audio_init`, `audioplay`) and copy it back. Channel 3 is recognised by `channel_id` = `$FB` (its NR52 mask). Channel 4's shorter block is copied to the matching fields (`copy_4_zp`), but `AUDIOPL4` is still a separate routine working on WRAM.

**The C port** has one 37-byte structure per channel 1–3 (`$DBB0`, `$DB8B`, `$DB66`; byte 36 = NR52 mask `$FE`/`$FD`/`$FB`) and a pointer to the current one at `$DB64`. Channel 4 uses separate variables (§11).

### 1.3 How the games use it

**Dracula.** The VBlank handler maps bank 2 and calls `AUDIOPL1–4` (`$01A6`). The game starts sounds through bank-0 wrappers that call code placed after the sound data in bank 2:

- `$1179` → `$6868`: **song**. C = first audio number, B = number of channels. Channels 1… B get C, C+1, …; the remaining channels get 0. All songs are therefore groups of consecutive audio numbers.
- `$118D` → `$6893`: **effect**. B = channel (0–3), C = audio number. `$11A1` does the same only when channel 3 is idle (`VOICTEST3` = 0).

| Started as (B, C) | Audio numbers | Use |
|---|---|---|
| (4, `$01`) | `DR_TTLSFT0–3` | title |
| (4, `$05`) | `DR_TTLORC0–3` | title (orchestral) |
| (2, `$0C`), (2, `$0E`) | `HORRORD`, `HORRORN` | stages 0–6 use `$0C`; `$0E` from `$2D6E` |
| (2, `$10`/`$12`/`$14`) | `LEVEL1–3` | stages 7+ in turn |
| (2, `$16`), (2, `$18`) | `GUARD1`, `DRACULA` | |
| (3, `$1A`) | `GAMEOVER0–2` | these labels are empty and point to `GAMECOMPL0` (§10.1) |
| (4, `$1E`), (4, `$22`) | `GAMECOMPL`, `LVLCOMPL` | |
| (2, `$28`) | `VANHELS0–1` | |
| (1, 0) | – | stop all |

Effects found in the game: on channel 3 `$2E $33 $35 $3A $42 $45 $47 $4B $4C $4D` (and `$31` via `$11A1`), on channel 4 `$2B $2C $2F $30 $32 $34`. `$32` (`LANDER12`, labelled for channel 3) is started on channel 4, where its transpose byte `$80` is read as step 0. Levels use only channels 1 and 2 for music, which leaves channels 3 and 4 to the effects.

**Mortal Kombat.** `MUSIC_INT` is called from `$04A7`. The game uses ID numbers 0–49 (listed at the top of `MUSIC.SUB`). `PLAY_TUNE` (called from `$0461`) starts channel 1 with `sfxtab0[ID]`, channel 2 with `sfxtab1[ID]`, then falls into `PLAY_FX`. `PLAY_FX` (called from `$0477`) starts channel 3 with `sfxtab2[ID]` and channel 4 with `sfxtab3[ID]`. Entries of 0 start `CLEARAUD`. So every effect also silences the other effect channel, and every tune restarts all four. The two in-game tunes (IDs 7 and 8) use channels 1–2 only.

**Rhino Rumble.** The game calls `$56BA` (play) once per frame, and once more when it has dropped frames (`$1B76`/`$1B87`). Songs are started with `$5692(ch1, ch2, ch3, ch4)`:

- level music: `$7969[l]`, 0, `$7970[l]`, `$7977[l]` for level l = 1–7 (`$D0B9`), i.e. `LEVEL1`, `LEVEL3`, `LEVEL2`, `LEVEL5`, `LEVEL4`, `LEVEL1`, `LEVEL1`. Channel 2 is left for effects.
- game over `($13,$14,$15,$16)`, next level `($17,$18,$19,$1A)`.

Effects are started on channel 2 with `AUDIOIN2` (`$1B4D`, `$2AF1`). The functions at `$56E0` (save all channel state) and `$57C6` (restore it) are not called.

---

## 2. Data format

### 2.1 Tables

| Table | Entry | Dracula | MK | Rhino | |
|---|---|---|---|---|---|
| `AUDIOTAB` | word | 84 (`$00–$53`) | 89 (`$00–$58`) | 39 (`$00–$26`) | sequence pointer per audio number |
| `AUDIOSPDA/B` | 2 bytes | 84 | 89 | 39 | speed A, speed B per audio number (interleaved: `AUDIOSPDB` = `AUDIOSPDA`+1) |
| `STEPTAB` | word | `$00–$5D` | `$00–$7F` | `$00–$5F` | step (pattern) pointers |
| `SOUNDFIX` | 4 bytes | 32 | 32 | 37 | sounds (instruments), §2.5 |
| `AMPTAB` | word | 20 | 32 | 27 | amplitude tables |
| `VIBTAB` | word | 1–3 | 1–3 (see below) | 1–3 | vibrato tables, entry 0 never used |
| `PULTAB` | word | 1–3 | 1–3 | 1–7 | duty tables, entry 0 never used |
| `ARPTAB` | word | 53 (`$00–$34`) | 32 | 58 (`$00–$39`) | arpeggio tables |
| `FRQTABLE` | word | 96 | 96 | 96 | periods, §6 |
| `FRQNOISE` | byte | – | – | 50 | NR43 values (Rhino channel 4) |
| `DIGIWAVE` | 16 bytes | | | | wave RAM |
| `SFXTAB0–3` | byte | test player | game IDs → audio numbers | test player (ROM: level tables) | |

**Table number 0 means "off"** for vibrato and pulse, so `VIBTAB[0]` and `PULTAB[0]` are never read as such. Dracula and Rhino place the tables so that these slots are the last amplitude table and the last vibrato table: `AMPTAB` runs on into `VIBTAB` (`VIBTAB DW AM13` / `AM1A`) and `VIBTAB` into `PULTAB` (`PULTAB DW V04`). In Mortal Kombat `VIBTAB` and `PULTAB` start with `V01` and `P01`, so vibrato *n* uses `V0(n+1)` and pulse *n* uses `P0(n+1)`. The same overlap lets MK sound `$D1` (amplitude table `$20`) read `VIBTAB[0]` = `V01` as an amplitude table.

The empty `S00` (`$E1`, `$FF`: a 1-tick rest) and `SEX` (`$FF`) are shared by all audio numbers. Many labels in the sources have their data commented out. Such a label points to whatever follows it (§10).

### 2.2 Sequence (`AUDIOTAB[n]`)

| Byte | Channels 1–3 | Channel 4 |
|---|---|---|
| `$00–$6F` | step number | step number |
| `$70–$7F` | **sound transpose** `SFXTRANS` = b & `$0F` (added to sound numbers), then a step number | step number |
| `$80–$FD` | **note transpose** `TRANBYTE` = b & `$7F` (0–125 semitones up), then optionally `$7x`, then a step number | step number (b × 2 wraps: `$80` = step 0) |
| `$FE` | end: channel off | end |
| `$FF nn` | loop to byte offset nn of this sequence | loop |

- Both transposes stay set until changed. On the loop the offset can point into the middle of an entry (Dracula `LEVEL11` = `8D 13 71 14 FF 03` loops to `14`, keeping `SFXTRANS` = 1).
- Step numbers `$70–$7F` cannot be used on channels 1–3. Mortal Kombat has steps up to `$7F`, and four channel-3 effects (`SCORPIENWEPA2`, `SUBZEROWEPA2`, `SUBZEROWEPB2`, `WIZARDA2`, all `$80,$7x,$FE`) therefore read `$FE` as a step number and play `CLEARAUD` and the following data instead of steps `s71`/`s73`/`s75`/`s79`.
- `$FE` stops the driver writing the channel; the hardware keeps whatever it was doing. Data therefore ends with a rest before `$FE` (`S00`, or MK `REST8,REST8`).
- The source has a commented-out `$FC` ("DO THE FADE! GODDAMNED!! STILL TO BE PROGRAMMED").

### 2.3 Step

A step is a list of events ended by `$FF`. When it ends, the next sequence entry is read in the same tick.

| Byte | Meaning |
|---|---|
| `$00–$5F` | note (+ `TRANBYTE`), lasting `REALLENG` ticks. Channel 4: noise value, no transpose |
| `$60–$7F` | arpeggio prefix: `ARPNUMBO` = b & `$1F` |
| `$80–$BF` | length prefix: `REALLENG` = b & `$7F` (0 = 256 ticks) |
| `$C0–$DF` | sound prefix: `REALSOUN` = ((b & `$1F`) + `SFXTRANS`) × 4. Dracula/MK channel 3: b & `$0F` |
| `$E0–$FC`, `$FE` | rest of b & `$1F` ticks; this **also sets `REALLENG`** |
| `$FD sp n1 n2` | glide (channels 1–3; on channel 4 it is a rest): play n1, slide to n2 (both + `TRANBYTE`); sp high nibble = delay, low nibble = speed (§5.4) |
| `$FF` | end of step |

**Event rule.** An event is `[sound] [length] [arp] note`, in this order, each prefix optional. Length, arpeggio number and sound are sticky. After a sound or length prefix a `$FD` starts a glide. A byte that is not allowed after a prefix (a sound after a length, a length after an arpeggio, …) ends the event without a note: the previous note (`REALNOTE`) is replayed with the new settings, and the byte is read again as the next event.

Every note event (including a replay) reloads the sound record, the effects and the period. A rest sets `REALNOTE` = `$FF`, `AMPLITUD` = 0 and skips all effects.

### 2.4 Lengths

- A note or rest of length L occupies L ticks. L = 0 gives 256 ticks in the assembly driver. In the C port it gives 256 ticks at speed 1 and one frame otherwise (§8.3).
- `REALLENG` is shared by notes and rests, so a rest `$E4` followed by a bare note gives that note 4 ticks.

### 2.5 Sound record (`SOUNDFIX`, 4 bytes)

| Byte | Channels 1–2 | Channel 3 | Channel 4 |
|---|---|---|---|
| 0 | bits 7–6 = duty → `PULSVALU`, pulse index reset. Bit 3 set: keep duty and pulse index (pulse sweep runs on across notes, "PULSRUN") | ignored | ignored |
| 1 `FX01` | bit 7: arpeggio table + 32; bit 6: arpeggio on; bits 3–0: vibrato table (0 = none) | same | Rhino: bits 7–6 as for 1–3 (noise arpeggio). Dracula/MK: unused |
| 2 `FX02` | bits 7–4: vibrato delay (ticks); bits 3–0: pulse table (0 = none) | vibrato delay | **Dracula/MK: amplitude table** |
| 3 `FX03` | amplitude table (bits 6–0) | same | Rhino: amplitude table |

In Dracula and Mortal Kombat channel 4 takes its amplitude table from byte 2, not byte 3. Most of their channel-4 sounds have byte 2 = 0, so they all use `AM00` (Dracula `RANDOM` = `$00,$00,$00,$0F` gets `AM00`, not the random table `AM0F`). Rhino's source reads byte 3 (an extra `INC HL`).

Rhino has 37 sounds. The sound prefix reaches 32 of them; `$E0–$E4` (`HARDLAND` … `FOOTSTEP`) are used through `SFXTRANS`.

The sound names from the sources:

| No. | Dracula | MK | Rhino |
|---|---|---|---|
| `$C0–$C7` | SOFTLEAD, SOFTLEAD-1, ARPEGSFT, HARDLEAD, ARPEGSFT, SISSERSHARD, SOFTLEAD-2, MIDLEAD | VOL15, VOL12, VOL10, VOL8, VOL6, VOL4, VOL2, LONGDOWN | LEADHARD-PULSERESTART, WHACKYLEAD, DRUM+BAS-CH3, DRUMLOS-CH3, BASLOS-CH3, LEADHARD-ARPEGGIO, FLUTE, LEAD-VIBAFTER4 |
| `$C8–$CF` | MIDLEAD-1, MIDARPLEAD, MIDARPLEAD-1, BASSVIBWIDE, HARDARP, SISSERSSOFTARP, SISSERSSOFT, LONGFADEU&D | KOTO, DRUM, NOISEHARD, BOLD DELAY, BIGBASS VIB, BIGBASSNOVIB, FADEINOUT, FADESMOOTHSOFT | LEAD-VIBAFTER4-1, CRASHCHAN4, HHCCHAN4, SNARECHAN4, HHCCHAN4-1, LEADHARD-ARPEGGIO-1, LEADHARD-ARPEGGIO-FADE, FLUTE-1 |
| `$D0–$D7` | LONGFADEU&D+V, SHORTFADEU&D, SISSERSARP, MIDSOUNDFADE, SHORTFADEMID, SHORTFADEMI-1, SHORTFADEMI-2, PING! | FADEUPFAST, (unnamed) | FLUTE-2, FLUTE-3, FLUTE-4, LEADHARD-ARP-soft, SPOOKARP+$20, DangerLevelNoise, DRUM+BASVIB-CH3, LEAD-8_steady |
| `$D8–$DF` | RANDOM, CHCHFADEUP, METALPINGFADE, PING-EXCELLENT, EXPLOSION, SOFTADDARPLEAD, MIDLEAD, SISFADEMIDQUIK | (unnamed) | DRUMLOS-CH3-1, SNARECHAN4-1, LEADHARDARP+$20, LEADHARDARPNORMAL, FLUTEDARP+$20, PLINGCHANNEL3, FluteyPling, LAND |
| `$E0–$E4` | – | – | HARDLAND, SHOOT, ENEMDIE, PICKUP, FOOTSTEP |

### 2.6 Effect tables

| Table | Values | End codes |
|---|---|---|
| amplitude (`AMxx`) | one per frame: volume 0–15 (the nibbles are swapped into NRx2, so a high nibble would become envelope bits; no table uses one). Rhino channel-3 tables hold raw NR32 values `$00`/`$20`/`$40`/`$60` | `$FE` = hold the last value |
| vibrato (`Vxx`) | signed period delta per frame, added to the current period (cumulative; the tables sum to 0) | `$80` = back to the start |
| pulse (`Pxx`) | NRx1 value per frame (`$00`/`$40`/`$80`/`$C0`) | `$FE` = hold, `$FF nn` = loop to index nn |
| arpeggio (`Axx`) | `$00–$7F`: semitones above the note; `$80–$FF`: absolute note (b & `$7F`) | `$FE` = hold, `$FF nn` = loop to index nn |

Dracula `AM0F` is a fixed pseudo-random volume sequence. The absolute arpeggio tables (Dracula `A2E` `$A4,$A1,…,$80`, `A30`–`A33`) are pitch drops for effects.

---

## 3. Timing

### 3.1 Speed and ticks

Every `AUDIOPLx` (after writing the registers):

1. `REALPLAY` = 0; `SPDCOUNT` −1.
2. At 0: `SPDCHECK` is inverted and `SPDCOUNT` is reloaded, `REALPLAY` = `$FF` (a **tick**).
3. On a tick `LENGCOPY` −1; at 0 the next event is read (§2.3) and nothing else is done this frame.
4. Otherwise, unless the channel rests, the effects run (§5). `NOTEINIT` = 0.

The first call always ticks and reads the first event. Ticks then come every *speed* frames.

**The second speed is never used.** The source intends speeds A and B to alternate (a shuffle):

```
LD A,(SPDCHECK1) / CPL / LD (SPDCHECK1),A / JP NZ,@SECONS1   ; "IF SPDCHECK #FF, GOTO 2ND-SPD"
```

`CPL` does not change the flags. Z still comes from the `DEC A` of `SPDCOUNT` that just reached 0, so the jump is never taken and the speed is always A. The Rhino source uses `XOR 255` and alternates (B first, then A, B, …). The Rhino C port tests `SPDCHECK == $FF` but never changes `SPDCHECK`, so it too always uses A.

| | Dracula | MK | Rhino source | Rhino ROM |
|---|---|---|---|---|
| speeds that differ (A ≠ B) | 18 audio numbers (5/4 titles, 2/3 effects) | none | 4/3 for `NEXTLEVELA–D` | same data |
| speed used | A | A | B, A, B, … | A |

Tick rate = 59.73 / speed per second (at one call per frame).

### 3.2 Channels are independent

Every channel has its own speed, loop and end. A song only stays in step if its channels' sequences have equal lengths; the data is written that way (§10).

### 3.3 Frame pipeline of a note

| Frame | What happens |
|---|---|
| t (tick, length runs out) | registers written from the old state; event read: period of the new note, sound record, `LENGCOPY` = length, `NOTEINIT`+1 |
| t+1 | **NRx3/NRx4 = new period** (no trigger). Effect init: indexes reset, amplitude value 0, first arpeggio note |
| t+2 | **NRx2 = amplitude value 0, trigger** (only if it differs from the last value written) |
| t+2+k | amplitude value k, etc. |

Consequences:

- The new pitch is heard one frame before the new envelope, on the old note's volume.
- If the first amplitude value equals the last one written (e.g. a sustained volume followed by the same instrument), there is **no retrigger**: the note is played legato.
- Every change of volume is a retrigger, which restarts the duty cycle (channel 3: the wave position).
- A rest writes NRx2 = 0 with a trigger at t+1, which turns the channel off.

---

## 4. Register output per frame

Before advancing, each call writes (from the state left by the previous call):

| Channel | Every frame | When `AMPLITUD` ≠ `AMPLSAME` |
|---|---|---|
| 1 | NR10 = 0, NR11 = `PULSVALU`, NR13 = period low, NR14 = period high | NR12 = `AMPLITUD`, NR14 = high \| `$80` |
| 2 | NR21, NR23, NR24 as above | NR22, NR24 \| `$80` |
| 3 | NR30 = `$80`, NR31 = 0, NR33 = low; NR34 = high only if no trigger | NR32 = `AMPLITUD`, NR34 = high \| `$80` |
| 4 | NR41 = 0, NR43 (below) | NR42 = `AMPLITUD` (+ envelope, below), NR44 = `$80` |

- **NR43.** Dracula/MK: `swap(REALNOTE) | 5` — the note's low nibble is the shift clock, bits 4–5 of the note select divisor 5 or 7, width 15 bits. Rhino: `FRQNOISE[ARPONOTO]` (50 values `$D7,$D6,$D5,$D4,$C7,…,$17,$16`, low to high).
- **NR42.** Dracula: for audio numbers below `$13` (in practice the title songs' drums) `AMPLITUD | 1`, i.e. the hardware also decays the noise by one step per 1/64 s; at `$13` and above (including `GAMECOMPL3` and `LVLCOMPL3`) the plain value. MK: always `| 1`. Rhino: plain value.
- **NR32.** Dracula/MK channel 3: the swapped table value, `SRA`, `AND $60`. So table values 4, 8, 12 give 100 %, 50 %, 25 % and 0–3 mute (`$0C` → 25 %). Rhino: the raw table value.
- The C port writes NR14/NR24 once per frame (with or without trigger); the assembly versions write it first without, then again with the trigger. Order: NRx2 before NRx4 in all.
- A channel turned off by `$FE` is no longer written at all.

---

## 5. Effects

On the first frame after a note (`NOTEINIT` ≠ 0) the driver only initialises: glide setup, `AMPINDEX` = `VIBINDEX` = `ARPINDEX` = 0, vibrato delay, then amplitude and arpeggio. On later frames: pulse (channels 1–2), then glide **or** vibrato, then amplitude, then arpeggio. Channel 4: amplitude only (Rhino: amplitude and arpeggio). `AMPINDEX` and `ARPINDEX` of channel 4 are reset when the note is read.

### 5.1 Amplitude

`AMPLITUD` = swap(`AMPTAB[FX03 & $7F][AMPINDEX]`), index +1; `$FE` holds. The register is written on the next frame (§3.3).

### 5.2 Pulse (channels 1–2)

If `FX02` bits 3–0 ≠ 0: `PULSVALU` = `PULTAB[n][PULINDEX]`, index +1. `$FE` holds; `$FF nn` jumps to entry nn and uses it in the same frame. Sound byte 0 sets the starting duty (unless bit 3).

### 5.3 Vibrato

- **Delay.** At note init `VIBDELAY` = `REALLENG` − delay. If the note is shorter than the delay, the vibrato is switched off for this note (`FX01` &= `$F0`).
- **Run.** Active while `LENGCOPY` ≤ `VIBDELAY`, i.e. once *delay* ticks of the note have passed (delay 0: from the frame after the init frame).
- **Step.** Each frame adds the next delta to the period; `$80` restarts the table, taking its first value in the same frame.
- Vibrato does not run while a glide is active, and an active arpeggio rewrites the period every frame (so the vibrato is only heard on a held arpeggio note or with the arpeggio off).

### 5.4 Glide (`$FD sp n1 n2`, channels 1–3)

1. The step plays n1. At note init: `GLDDELAY` = `REALLENG` − (sp >> 4), `GLDSPEED` = sp & `$0F`, direction from n1 − n2.
2. The glide is active while `LENGCOPY` < `GLDDELAY`, i.e. after delay + 1 ticks (one tick later than a vibrato with the same delay). A delay larger than the note wraps and starts at once.
3. Each frame the period moves by `GLDSPEED` towards n2's period.
4. When it passes n2's period it is set to it exactly, `REALNOTE` = n2 and the glide ends.
5. `GLDSPEED` is cleared on every event read, so a glide never continues into the next note.

The C port has no glide: `$FD` is read, n1 is played, nothing moves.

### 5.5 Arpeggio

If `FX01` bit 6: table = `ARPNUMBO` (+32 if bit 7). Each frame (including the init frame) the next entry gives a note:

- `$00–$7F`: `REALNOTE` + value, masked with `$7F`;
- `$80–$FF`: value & `$7F`.

The period is taken from `FRQTABLE` (channel 4 Rhino: `ARPONOTO` → `FRQNOISE`). `$FE` holds the last note; `$FF nn` continues at entry nn in the same frame.

The arpeggio replaces the period computed by glide or vibrato. A table of `$00,$FE` (Dracula `A1C`, `A2D`) therefore just fixes the base note.

---

## 6. Pitch, wave and noise

`FRQTABLE` is identical in all three games: 96 periods, index 0 = `$0010`.

- Pulse frequency = 131072 / (2048 − period). Index 0 = 64.5 Hz, i.e. **C2, 24 cents flat**; each index is one semitone, and the whole table is about 24 cents flat (it fits A4 ≈ 434 Hz).
- Indexes 0–83 = C2–B8 (accuracy falls off above index 60, where one period step is up to ~40 cents).
- Indexes 84–95 (`$07F0–$07FB`, comment "+/-8") are consecutive periods, not notes.
- For conversion: **MIDI note = index + 36** (−24 cents).

Mortal Kombat's note names (`OCT EQU 8`, `A2 EQU 0+OCT`) call index 8 "A2"; index 8 is G♯2. Brimble's names are one semitone above the real pitch (MK `C4` = index 23 = B3). Note also that `D3` was not defined (§8.2).

**Wave.** Dracula and MK `DIGIWAVE` = 8 × `$FF`, 8 × `$00`: a 32-sample square wave, one cycle per buffer, so channel 3 sounds **one octave below** the pulse channels (MIDI = index + 24). Rhino = 7 × `$00`, 9 × `$FF` (14 low and 18 high samples), also one cycle.

**Noise.**

- Dracula/MK: NR43 = `swap(note) | 5`. Notes `$x0–$xF` give shift 0–15; bits 4–5 of the note select the divisor (`$0x`/`$1x`/`$4x`/`$5x` → 5, `$2x`/`$3x` → 7).
- Rhino: `FRQNOISE[n]`, n = 0–49 (source: "Note range Channel 4 NOISE = $00-$31").

---

## 7. Versions compared

| | Dracula source | Dracula ROM | Mortal Kombat | Rhino source | Rhino ROM (C port) |
|---|---|---|---|---|---|
| code layout | 4 copies | 4 copies | ch1–3 shared via HRAM copy | 4 copies | C: ch1–3 shared via struct pointer |
| speed B | never (CPL) | never | never | alternates | never |
| ch3 sound number | **`REALSOUN2`** (channel 2's!), mask `$0F` | own, `$0F` | own, `$0F` | own, `$1F` | own, `$1F` |
| ch3 volume | swap, `SRA`, `AND $60` | same | same | raw table value | raw |
| ch4 sound number | **`REALSOUN2`** | own | own | own | own |
| ch4 amplitude table | sound byte 2 | byte 2 | byte 2 | byte 3 | byte 3 |
| ch4 NR42 | plain | `\|1` below audio `$13` | always `\|1` | plain | plain |
| ch4 NR43 | swap \| 5 | swap \| 5 | swap \| 5 | `FRQNOISE` | `FRQNOISE` |
| ch4 arpeggio | off | off | off | on | on (C loop rule) |
| glide | yes | yes | yes | yes | **no** |
| vibrato start | `LENGCOPY` ≤ `VIBDELAY` | | | | `LENGCOPY` < `VIBDELAY` |
| arpeggio `$FF` | next entry same frame | | | | costs a frame |
| amplitude → NRx2 | swap | swap | swap | swap | `value << 4` |
| NR51 / NR50 | `$A5` / `$FF` | same | same | `$FF` / `$FF` | `$FF` / `$77` |
| assembler | `#` hex, `@` locals, JP→JR relaxed, auto `LDH` | | `MEMB`/`FMEMB`, explicit `LDZ`, no relaxing | TASM style (`$`, `[ ]`, `_` locals) | – |

The C port also has the event, length and sequence differences listed in §8.3. All differences in this table were confirmed by running each driver's own code (§12).

---

## 8. Source vs ROM

### 8.1 Dracula

The `.zsm` is called "THE --FINAL-- UPDATE VERSION" ("IF THIS ONE DOESN'T WORK, EAT SHOES..."), but the ROM differs from it. With these changes the driver part (`MAININIT` … `DIGIWAVE`, at `$4000`, variables at `$C732`) assembles **byte-identical to bank 2 `$4000–$6867`** (`tools\patches_drac.py`, patched source `Rebuild\dracula_rom.zsm`):

| Source line | Change in the ROM | Effect |
|---|---|---|
| 2663 | ch3 `LD A,(REALSOUN2)` → `REALSOUN3` | channel 3 uses its own sound |
| 2690 | `JP @PAUSEX3` removed | none (jumped to the next line) |
| 3112–3118 | channel 4: for `AUDIONUM4` < `$26`, NR42 = `AMPLITUD \| 1` | decaying drums in the music |
| 3340 | ch4 `REALSOUN2` → `REALSOUN4` | channel 4 uses its own sound |
| 3424 | second `jp @noarp04` removed | none |
| 3550, 3992 | `ARPTAB` gets `A34` = `$01,$00,$FF,$00` | – |
| 3857–3859 | `AM13` = `$0F,$0E,$0D,$0C,$0B,$0A,$09,$09,$08,$07,$06,$05,$04,$03,$03,$02,$02,$01,$01,$FE` | faster fade for sound `$DF` |
| 4064 | sound `$DA` `METALPINGFADE` = `$C0,$00,$00,$0B` (was `$00,$02,$10,$0B`) | duty 75 %, no vibrato |
| 5258 | `S46` = `$E3,$DA,$83,$74,$38,$FF` (arpeggio `$14` added) | `SCCCTING`/`SCCCTUNG` effects |

The original assembler relaxes `JP`/`JP cc` to `JR` when the target is in range. It decides this with a pessimistic, iterative pass: a jump starts long and becomes short once it fits. An optimistic pass gives a different result here — one jump at `$43D8` is exactly 127 bytes from its target in the final layout but stays long in the ROM. `LD (nn),A`/`LD A,(nn)` with nn ≥ `$FF00` become `LDH`.

The rest of the `.zsm` is a test player (UP/DOWN select a row of `SFXTAB0–3`, SELECT starts it, A/B fast-forward, START jumps to a downloader at `$0153` with "HELP, FEED ME !!!"). It also includes the note that the audio numbers are "IDENTICAL TO THE 'DRACULA' 'SEGA MASTERSYSTEM' AND 'NINTENDO ENTERTAINMENT SYSTEM' AUDIO-NUMBERS".

### 8.2 Mortal Kombat

`MUSICVAR.SUB` + `MUSIC.SUB` at `$6100`, `MEMB` from `$D87C`, `FMEMB` from `$FFB6`, assemble **byte-identical to bank 2 `$6100–$7D9F`** with one addition:

- **`D3` is used but not defined.** The equate is called `NOTE_D3` (`D3` is also a register-like name). Steps `S11`, `S22`, `S36`, `S39`, `S47` and `S49` use `D3` 7 times.
- **In the ROM those bytes are `$21`.** The symbol must have come from elsewhere in the game's build; `$21` is index 33 (A♯4 in Brimble's naming).
- **Effect.** These notes play 20 semitones higher than the D3 (index 13) that was meant.

The rest is unchanged: this assembler does not relax jumps and uses `LDH` only where the source says `LDZ`. The `IF $>#7FFF / ERROR MUSIC FUCK` check passes (the data ends at `$7D9F`).

### 8.3 Rhino Rumble

The game (Lost Boys Games' handheld division, Formula; Telegames) does **not** contain the assembly driver. Bank 23 holds a translation into C:

- `$4000–$596E` compiled code. It has the shape of lcc/GBDK output: byte arguments on the stack, `add sp,n`, 16-bit constants read from a pool at `$7A70`.
- `$596F–$7A8D` data: `AUDIOSPD`, amplitude tables, `SOUNDFIX` (`$601A`), steps, `SEX`/`DIGIWAVE` (`$778A`), `STEPTAB` `$779B`, `AMPTAB` `$785B`, `VIBTAB` `$788F`, `PULTAB` `$7897`, `ARPTAB` `$78A7`, `AUDIOTAB` `$791B`, level tables `$7969`, `FRQTABLE` `$797E`, `FRQNOISE` `$7A3E`.
- `Rebuild\rhino_cport_listing.txt` is the annotated disassembly.

The port follows the Rhino source (struct fields in the same order as the variables, the same command bytes, `FRQNOISE`, channel 3/4 fixes). It differs as follows (all reproduced by the model and confirmed against the ROM code):

| | Source | C port |
|---|---|---|
| speed | A/B alternate | always A (`SPDCHECK` never changes) |
| length check | only on a tick | every frame: `LENGCOPY` = 0 reads the next event at once (length 0 lasts 1 frame unless speed is 1) |
| new step | re-checks for `$FF` (empty step) and loops | uses the first byte directly; an empty step is read as a 31-tick rest |
| glide | yes | none |
| vibrato | delay kept if `REALLENG` ≥ delay; runs while `LENGCOPY` ≤ `VIBDELAY` | kept only if 0 < `REALLENG` − delay < 128; runs while `LENGCOPY` < `VIBDELAY` (one tick later) |
| arpeggio `$FF nn` | jumps and plays entry nn | only sets the index; the next frame plays entry nn |
| relative arpeggio note | & `$7F` | not masked |
| NRx2 (ch 1, 2, 4) | swap(value) | value << 4 (no envelope bits) |
| ch4 `$FD` after a sound/length prefix | replays the note | read as a rest of 29 ticks |
| sequence step index | (2 × b) & `$FF` | 16-bit (only matters for invalid data) |
| extras | – | `$56E0`/`$57C6` save/restore all channels (unused); `VOICTEST` tested with `& 1` |

**Data.** The ROM's music data is the same music in a compacted form:

- Every sound, length, arpeggio and transpose byte that repeats the current value has been removed (e.g. source `C4 84 72 0C` → ROM `C4 72 0C` after a `C4 84` event; sequences lose repeated `8A` transposes). `LEVEL4C` is shortened from 8 × step `$33` to 1.
- Played through the same driver, the source data and the ROM data give **identical register output** for all 38 audio numbers except `FOOTSTEPRUN` (`$26`), whose transpose changed from `$8C` (+12) to `$84` (+4).
- Amplitude, vibrato, pulse, arpeggio tables, `SOUNDFIX` and `AUDIOSPD` are byte-identical.
- 60 of 96 steps and 12 of 39 sequences differ in bytes.

The Rhino source's `SFXTAB0–3` belong to its test player. The game uses its own level tables at `$7969` (§1.3).

---

## 9. Bugs and quirks

- **Speed B never used** (Dracula, MK, Rhino ROM): `CPL` does not set Z (§3.1).
- **Dracula source, channels 3 and 4 read channel 2's sound** (`REALSOUN2`). This is fixed in the ROM.
- **Channel 4 amplitude from sound byte 2** in Dracula and MK (byte 3 intended; fixed in the Rhino source).
- **MK: undefined `D3`** assembled as `$21` (§8.2).
- **MK: steps `$70–$7F` unreachable** on channels 1–3; four effects play the wrong data (§2.2).
- **MK: `VIBTAB`/`PULTAB` without a dummy entry 0** — vibrato/pulse *n* uses the (n+1)-th table, and amplitude table `$20` reads `VIBTAB[0]`.
- **Dracula aliased labels:** `ENTPASSJ0/1/3` (password music, data commented out) point to `HORRORD0`'s sequence. `GAMEOVER0–3` point to `GAMECOMPL0`'s, so the game-over jingle is the game-complete lead line played on channels 1–3. `GAMEOVER3` is marked "DON'T USE".
- **Dracula `LOOSELIF2`** (label: channel 3; comment: channel 4) uses a transpose, which only works on channels 1–3. **`WOBBWOBB3`**'s comment says channel 3.
- **Length 0 = 256 ticks** (assembly versions).
- **A rest sets the sticky length.**
- **`$FE` (end) leaves the channel sounding.**
- **NR52 writes** in `AUDIOIN`/end try to set or clear read-only bits.
- **Unused code:** the commented "fade" command `$FC` and the commented "cut note at length end" block in each player.
- **Vibrato is one tick earlier than a glide** with the same delay (≤ vs <).
- **Glide delay larger than the note** wraps and starts at once.

---

## 10. Songs and effects

The per-audio-number tables (channel, speed, ticks, time, loop/end, note count) for all three games are in `claude/JeroenTel_SoundDriver_Songs.md` (also `python tools\songtables.py drac|mk|rhino`).

---

## 11. RAM

Per channel, in this order (channels 1–2: 36 bytes; channel 3: 34, no `PULSVALU`/`PULINDEX`; channel 4: 23):

`VOICTEST`, `STPINDLO/HI`, `SEQINDLO/HI`, `AUDIONUM`, `STEPNUMB`, `SPDCOUNT`, `SPDCHECK`, `REALPLAY`, `NOTEINIT`, `REALSOUN`, `SFXTRANS`, `LENGCOPY`, `REALLENG`, `REALNOTE`, `LOFRQWRD`, `HIFRQWRD`, `TRANBYTE`, `ARPINDEX`, `ARPNUMBO`, `ARPONOTO`, `GLDSPEED`, `GLDDIREC`, `GLDDELAY`, `DESTNOTE`, `VIBDELAY`, `VIBINDEX`, `AMPLITUD`, `AMPINDEX`, `FX01WORD`, `FX02WORD`, `FX03WORD`, `AMPLSAME`, `PULSVALU`, `PULINDEX`.

Channel 4 has no `SFXTRANS`, `LOFRQWRD/HIFRQWRD`, `TRANBYTE`, glide and vibrato variables, `FX02WORD`, `PULSVALU/PULINDEX`.

| | Dracula | Mortal Kombat | Rhino source | Rhino ROM (C port) |
|---|---|---|---|---|
| ch1 | `$C732` | `$D87C` | `$C000` | struct `$DBB0` (37 bytes) |
| ch2 | `$C756` | `$D8A0` | `$C024` | struct `$DB8B` |
| ch3 | `$C77A` | `$D8C4` | `$C048` | struct `$DB66` |
| ch4 | `$C79C–$C7B2` | `$D8E6–$D8FC` | `$C06A` | globals `$DAC8–$DAF4` |
| other | – | `channel_id` `$D8FD`, `AUDIOR` `$D8FE`, `AUDIONR` `$D8FF`; work copy `$FFB6–$FFD9` | – | current struct `$DB64`; save copies `$DB3F`, `$DB1A`, `$DAF5` |

C port channel-4 globals (each 2 bytes apart; the byte below each is its save copy): `VOICTEST` `$DAF4`, `STPIND` `$DAF1`, `SEQIND` `$DAED`, `AUDIONUM` `$DAEA`, `STEPNUMB` `$DAE8`, `SPDCOUNT` `$DAE6`, `SPDCHECK` `$DAE4`, `REALPLAY` `$DAE2`, `NOTEINIT` `$DAE0`, `REALSOUN` `$DADE`, `LENGCOPY` `$DADC`, `REALLENG` `$DADA`, `REALNOTE` `$DAD8`, `ARPINDEX` `$DAD6`, `ARPNUMBO` `$DAD4`, `ARPONOTO` `$DAD2`, `AMPLITUD` `$DAD0`, `AMPINDEX` `$DACE`, `FX01` `$DACC`, `FX03` `$DACA`, `AMPLSAME` `$DAC8`.

---

## 12. Verification

**Byte-exact rebuilds.** `tools\builds.py` with `tools\jtasm.py` (an assembler for both source dialects):

- Dracula bank 2 `$4000–$6867` from the patched `.zsm` (unpatched: 6,873 bytes differ);
- Mortal Kombat bank 2 `$6100–$7D9F` (with `D3 = NOTE_D3`: 7 bytes differ).

This confirms every address in §1 and §11 and the patch list of §8.

**Driver vs model** (`tools\verify.py`):

- **Setup.** The driver code of each ROM runs in an SM83 interpreter (`tools\cpu.py`), called the same way as by the games (C calling convention for Rhino). `tools\model.py` implements §2–§5 with the variants of §7. Every sound-register write of every frame is compared (NR52 excluded). 3,000 frames (50 s) per run.

| Code under test | Runs | Writes | Mismatches |
|---|---|---|---|
| Dracula ROM | 51 test-player rows + 84 × 4 audio/channel | 1,840,340 | 0 |
| Mortal Kombat ROM | 50 game IDs + 89 × 4 | 1,127,575 | 0 |
| Rhino Rumble ROM (C port) | 8 songs as the game starts them + 39 × 4 | 1,317,463 | 0 |
| Rhino Rumble source (assembled, on its own data) | 39 × 4 | 1,124,049 | 0 |

- **Interpreter finding.** The speed bug was found this way: a model with the A/B alternation the source describes did not match the ROM code.
- **Rhino data.** The source and ROM music data were played through the same (C port) model, with the result of §8.3.

**Not verified:**

- anything on hardware (in particular the audible effect of retriggering every envelope step, and the NR51 panning);
- the exact sound of the MK effects that run into wrong data;
- game-side call sites beyond those listed in §1.3.

---

## 13. Notes for conversion

**Timing:**

- Use speed A only for these ROMs (Rhino source data: alternate B, A, …).
- One tick = speed frames; events start at the running sum of lengths (L = 0 → 256).
- Each channel loops on its own (`$FF nn` = byte offset).

**Pitch:**

- MIDI = index + 36 (+ `TRANBYTE`); channel 3 one octave lower; about −24 cents.
- Arpeggio tables change the note every frame; absolute entries (≥ `$80`) are fixed notes.

**Volume:**

- The first amplitude value (or its maximum) per note is the velocity.
- The tables give the envelope at frame rate.
- Channel 3 Dracula/MK: 4/8/12 = 100/50/25 %.
- Channel 4 Dracula/MK takes the table from sound byte 2.

**Notes on and off:**

- Note-on = the event frame + 2 (+1 for the period).
- A rest is a note-off.
- A note whose first amplitude equals the previous volume is not retriggered (tie).

**Glide:** `$FD`: note n1, pitch bend to n2 starting after delay + 1 ticks at speed periods/frame (not in Rhino ROM).

**Channel 4:**

- Dracula/MK: noise value = note (shift = low nibble, divisor from bits 4–5);
- Rhino: index into `FRQNOISE`.
- Map to drum notes by value.

**Locating the data in other ROMs:**

- Search for `FRQTABLE` (`10 00 82 00 EE 00 53 01`). The tables before it in Dracula/MK (`STEPTAB`, `AMPTAB`, …) and after it are found through the code's `LD HL,nnnn` (§1.1 addresses).
- `AUDIOSPDA` = `AUDIOTAB` + 2 × entries.
- Rhino: see §8.3.

---

## 14. Files (`GBAudioLab\JT\Rebuild\`)

| File | Contents |
|---|---|
| `tools\builds.py` | builds Dracula and MK from the sources and compares them with the ROMs; assembles the Rhino source |
| `tools\jtasm.py` | assembler for the `.zsm`/`.SUB` and TASM-style dialects (jump relaxation, `MEMB`/`FMEMB`, `LDZ`) |
| `tools\patches_drac.py` | the Dracula source → ROM changes (§8.1) |
| `tools\cpu.py`, `tools\sm83.py` | SM83 interpreter (logs sound-register writes) and disassembler |
| `tools\model.py` | the driver model, variants `drac`, `mk`, `rhino` (source) and `rhinoC` (C port) |
| `tools\verify.py` | ROM code vs model for all three games (§12); writes `verify.log` |
| `tools\songtables.py`, `tools\analyze.py` | the tables of §10 |
| `tools\rhino_cport_listing.py` | writes `rhino_cport_listing.txt` |
| `tools\paths.py` | file names (the sources and ROMs are read from `GBAudioLab\JT`) |
| `dracula_rom.zsm` | Dracula source with the ROM changes (rebuilds bank 2 exactly) |
| `dracula_bank2.bin`, `mk_bank2.bin`, `rhino_src_driver.bin` | assembled output |
| `rhino_cport_listing.txt` | annotated disassembly of the Rhino Rumble C port |
| `verify.log` | output of the last `verify.py` run |
