# AJG sound driver — GBA (Alberto José González)
## Reverse-engineering report and technical reference

*Covers the driver as built into **Astérix & Obélix: Bash Them All!** (2001/02) and the five copies of a
later build inside **The Smurfs: The Revenge of the Smurfs** (2002). The ROMs carry no symbols, so every
function, variable and field name below is invented. Statements marked (inferred) are not read directly from
the code.*

**Subject files** (`…/GBAAudioLab/AJG/`)

| File | Game | Header | Driver |
|---|---|---|---|
| `Asterix & Obelix - Bash! Them All! (E) (M6).gba` | Astérix & Obélix: Bash Them All! | `ASTERIX & OBA` / `AOBP` | full build: music + sfx, PSG + DirectSound |
| `Smurfs, The - The Revenge of the Smurfs (E) (M6).gba` | The Revenge of the Smurfs | `THE REVENGE` / `A7SP` | main game: MP2K; **five mini-game images: AJG driver, sfx only** (§13) |

**Provenance.** Both ROMs contain the text `Sound Driver & Music (C) 2001 Alberto Jose Gonzalez Pedraza`
right in front of the driver's constant tables (Astérix `08077468`). Astérix's credits list
`ALBERTO GONZALEZ` and `BIT MANAGERS`; The Smurfs credits him for `SOUND CONVERSION` (music: Frédéric
Mentzen). The code is compiled C (Thumb, GCC 2.9x-style output: `adds rX, rY, #0` moves, `pop {r0}; bx r0`
returns, `_call_via_r4`), not hand-written assembly as on the Game Boy.

---

## 1. Executive summary

The GBA driver is a **C port of the author's Game Boy driver (version 4, the 1999–2001 Rage Wars / Baby Felix
line)**. It plays the same kind of data — order lists of byte-coded patterns, instruments that are command
macros, GB period values, NRx2 envelope bytes — on the GBA's four **GB-compatible PSG channels**, and adds
the two **DirectSound FIFOs** for 8-bit samples:

* **12 channel slots**, each tied to one hardware channel: music and sfx copies of SQ1, SQ2, WAVE, NOISE,
  FIFO A and FIFO B. An sfx slot that is playing replaces its music slot in the output (the GB driver's
  "SFX page" idea, now for every hardware channel).
* **One tick per frame** (the game calls `Snd_Update` once per main-loop pass, just before waiting for
  V-Blank, 59.73 Hz). An optional speed-up command adds an extra tick every *n*+1 frames.
* **Pitch** = GB period table (C2 = `0x02C`) indexed by a MIDI-style note (36 = C2) + channel transpose +
  arpeggio + glide, plus vibrato and detune added to the period. **Volume** = NRx2 envelope bytes, written
  with a retrigger; on CH3, which has no hardware envelope, the driver **emulates the GB envelope in
  software** and converts the volume to the GBA's 0/25/50/75/100 % NR32 codes.
* **Samples**: a stream byte *n* starts sample *n* from a table of {MP2K-style 16-byte header, Timer
  reload}. Each FIFO runs on its own timer (Timer 0 / Timer 1) at the table's rate, fed by DMA1/DMA2;
  a DMA interrupt counts the bytes and stops the channel at the end. Melodic samples get one table entry
  per pitch.
* **Noise** plays a track of drum numbers; each drum is a small data macro (noise note, NR42 envelope,
  15/7-bit mode) — not code, as on the Game Boy.

Astérix uses it for everything: **32 songs** (SQ1 + SQ2 + WAVE + one or two sample channels, 7 songs with
noise drums) and **65 sound effects** (44 samples, 9 SQ1, 12 WAVE). The Smurfs' mini-games use a 2002
rebuild of the same driver **for 26 PSG sound effects only** — no song player, no samples; 20 of the 26
effects are Astérix's effects byte for byte.

---

## 2. Where everything is (Astérix)

| Range | Contents |
|---|---|
| `080740D4–08075FFB` | driver code (Thumb), 35 functions |
| `08075FFC–0807607B` | C library: BIOS call stubs, `_call_via_rN` (`_call_via_r4` = `08076050`) |
| `08077468–08077AAB` | constant tables: copyright text, period table, noise table, CH3 volume table, 3 waves, sample table (153 × 8) |
| `08077AAC–0808229B` | song data 1: arpeggios, patterns, instrument and drum macros; each song's header follows its patterns |
| `080F6DF4–08159EF3` | 52 samples (404 928 bytes) |
| `08159EF4–0815BEEF` | song data 2: sfx streams, `SfxTable` (`0815A1FC`), order lists, instrument/drum/arpeggio tables, `SongTable` (`0815BE70`) |
| `03001190` (IWRAM) | sound RAM, 0x2F8 bytes (the pointer is kept at `03004C7C`) |
| `08019A04–08019A30` | game start-up: installs `Pcm_DmaIrqA/B` as the DMA1/DMA2 handlers (`0803EB88`, IRQ 9 and 10), then `Snd_Init(03001190)` |

All five ranges rebuild byte-identically from the delivered sources (§15).

### 2.1 Functions

| Address | Name | Role |
|---|---|---|
| `080740D4` | `Pcm_Start` | start a sample on FIFO A or B |
| `0807423C` | `EnvSeq_Tick` | NRx2 envelope sequence step |
| `0807427C` | `Arp_Tick` | arpeggio / note-sequence step |
| `080742E0` | `Tone_NoteOn` | note on (envelope, arpeggio, glide, vibrato restart) |
| `0807434C` | `Hw_WriteChannel` | write one channel slot to its hardware (switch on 0–11) |
| `08074800` | `Tone_ExecCmd` | command set `D0–E9` (streams and instrument macros) |
| `08074AF4` | `Tone_Tick` | tone channel: stream reader + per-tick effects |
| `08074DC8` | `Noise_ResetDrum` | before each drum |
| `08074DF8` | `Noise_TrackTick` | noise track (drum numbers) |
| `08074F40` | `Noise_DrumTick` | drum macro |
| `08075180` | `Pcm_Tick` | sample channel stream |
| `080752D8` | `Snd_TickAll` | tick every active slot |
| **`08075430`** | **`Snd_Update`** | API: once per frame |
| **`0807578C`** | **`Snd_Pause`** | API: stop and silence the music |
| `08075804` / `0807586C` / `08075C84` | `Noise_Reset` / `Tone_Reset` / `Pcm_Reset` | slot resets |
| `080758F0` | `Snd_ResetMusic` | reset the music slots |
| **`080759D4`** | **`Snd_StopAll`** | API |
| **`08075B44`** | **`Snd_Init`** | API: `Snd_Init(ram)` |
| `08075CA8` | `Tone_RunMacro` | unreferenced (the same loop is inline in `Tone_Tick`) |
| `08075CCC` | `Order_Next` | next order-list entry |
| **`08075CF8`** | **`Snd_PlaySong`** | API: unpause + `Song_Start(n)` |
| **`08075D18`** | **`Snd_PlaySfx`** | API: `Sfx_Dispatch(n)` |
| **`08075D24`** | **`Snd_Resume`** | API: clear the pause bit |
| `08075D3C` / `08075D84` | `Pcm_DmaIrqA` / `Pcm_DmaIrqB` | DMA1 / DMA2 interrupt handlers |
| `08075DCC`, `08075DD0` | — | two empty functions, unreferenced |
| `08075DD4` | `Sfx_Dispatch` | `SfxTable[n].handler(arg0, arg1)` |
| `08075E04` / `08075E38` / `08075E6C` / `08075E8C` | `Sfx_StartPcmA` / `PcmB` / `Sq1` / `Wave` | sfx starters (the table's handlers) |
| `08075EB4` | `Song_Start` | start song *n* |

---

## 3. API and host obligations

```c
void Snd_Init(void *ram);        /* 0x2F8 bytes; Astérix passes 03001190 */
void Snd_Update(void);           /* once per frame */
void Snd_PlaySong(int n);        /* 0..31; unpauses first */
void Snd_PlaySfx(int n);         /* 0..64; no range check, no priority */
void Snd_StopAll(void);
void Snd_Pause(void);            /* music stops and is silenced; sfx go on */
void Snd_Resume(void);           /* music continues where it stopped */
```

The game must install `Pcm_DmaIrqA/B` as its DMA1/DMA2 interrupt handlers and enable those interrupts
(Astérix's start-up does this at `08019A04`); without them a sample never ends and the "hold" command waits
forever. Call sites: `Snd_Update` from the game's wait-for-frame helper (`0807385C`) and 8 other loops;
`Snd_PlaySfx` from 89 places, `Snd_PlaySong` from 8, `Snd_StopAll` from 14.

---

## 4. Channel slots and RAM

| Slot | Offset | Type | Hardware | |
|---|---|---|---|---|
| 0, 1, 2 | `+000`, `+04C`, `+098` | tone (0x4C) | SQ1, SQ2, WAVE | music |
| 3, 4, 5 | `+0E4`, `+130`, `+17C` | tone | SQ1, SQ2, WAVE | sfx, override 0/1/2 |
| 6, 7 | `+1C8`, `+204` | noise (0x3C) | NOISE | music / sfx |
| 8, 9 | `+240`, `+264` | pcm (0x24) | FIFO A, FIFO B | music |
| 10, 11 | `+288`, `+2AC` | pcm | FIFO A, FIFO B | sfx |

Globals: `+2D0` pause (bit 0), `+2D4/+2D8` wave-stream pointer and byte count (§11), `+2DA` NR43
shadow, `+2DC` wave now in wave RAM, `+2E0/+2E1` and `+2E2/+2E3` CH3 volume and envelope timer (music,
sfx), `+2E4/+2E8` FIFO A/B bytes left, `+2EC/+2F0` pointers to the playing slots' "finished" flags,
`+2F4/+2F5` speed-up period and counter.

**Tone slot** — `+00` flags (b0 arpeggio, b1 vibrato, b2 legato, b6 absolute-note arpeggio; high byte =
hardware bit `0x100/0x200/0x400`), `+04` stream pointer (0 = idle), `+08/+09` length / ticks left, `+0A`
note, `+0C` period, `+14/+18/+19/+1A` arpeggio pointer / index / offset / rate, `+1C/+1D` glide step /
accumulator, `+1E` channel transpose, `+20` duty byte or wave pointer, `+24–+2D` envelope (sequence
pointer, index, static value, timer, **NRx2 value**, write flag, rest value), `+30–+35` vibrato (delay timer,
delay, timer, speed, step, period offset), `+38/+3C` order list / position, `+40` pan, `+41` detune,
`+44/+48` the song's arpeggio and instrument tables.

**Noise slot** — `+04` track pointer, `+08/+09` length, `+0C` drum macro pointer, `+10/+11` drum length,
`+12` noise note, `+13/+14` glide, `+18–+21` envelope (as tone `+24`), `+24–+29` vibrato, `+2C/+30` order
list, `+34` pan, `+38` the song's drum table; flag b3 = 7-bit LFSR.

**PCM slot** — `+00` "finished" flag (set by the DMA interrupt), `+02` flags (b5 waiting for the end),
`+04` stream, `+08/+09` length, `+10` trigger (sample 1–127, `0xFF` = stop), `+14/+18` order list,
`+1C` pan, `+20` sample table.

Full layouts are in the header of `ajg_ast_sound.s`.

---

## 5. The frame (`Snd_Update`) and the output stage

```
Snd_TickAll()                         ; music slots 0,1,2,8,9,6 unless paused, then sfx 3,4,5,10,11,7
if speed: every (speed+1)th frame Snd_TickAll() again
CH3 software envelope, for slot 2 and slot 5
for SQ1, SQ2, WAVE, NOISE, FIFO A, FIFO B:
    sfx slot active ? Hw_WriteChannel(sfx); drop the music slot's pending NRx2 write
                    : Hw_WriteChannel(music)
    collect pan bits
NR51 = pan bits (SQ1 << 0, SQ2 << 1, WAVE << 2, NOISE << 3)
```

A slot is ticked while its stream pointer is set (a noise slot's drum macro while `+0C` is set).
`Hw_WriteChannel` runs for every hardware channel every frame, whether or not its slot plays.

### 5.1 Pulse (SQ1, SQ2)

```
index  = note + transpose + arp offset + glide accumulator       (three unsigned bytes + signed glide)
period = (36 <= index <= 107) ? PeriodTable[index] : 0x7FF
period += vibrato offset + detune;  if period > 0x7FF: period = 0x7FF
NR10 = 8 (SQ1 only, no sweep);  NRx1 = duty;  NRx3 = period low
if NRx2 write pending:  NRx2 = value;  NRx4 = high | 0x80 (retrigger)
else                    NRx4 = high
```

One NRx4 write per frame, a retrigger only with an envelope write — the GB driver's model from *Prisoners
of the Sun* on. A note retriggers because `Tone_NoteOn` sets the write flag (unless legato).

### 5.2 Wave (CH3)

The same period. The wave is reloaded (NR30 = 0, 16 bytes, NR30 = `0xC0`, NR34 = `0x80`) only when the
slot's wave differs from the one in wave RAM; otherwise NR33/NR34 are written without a retrigger, so CH3
notes are never retriggered. NR32 = `WaveVolTable[vol]`:

```
vol    0   1-4  5-8  9-12  13-15
NR32   0%  25%  50%  75%   100%        (00, 60, 40, 80, 20 in the high byte)
```

`vol` comes from a **software copy of the GB hardware envelope**: when an NRx2 value is written, vol =
value >> 4; then every (value & 7) frames vol moves by 1 (up if bit 3) between 0 and 15. The two copies
(`+2E0` music, `+2E2` sfx) both run every frame.

### 5.3 Noise

```
i = vibrato STEP + noise note + glide, clamped to -59..59
NR43 = NoiseTable[i] (| 8 for 7-bit)          ; only when it differs from the shadow
if NR42 write pending: NR42 = value; NR44 = 0x80
```

`NoiseTable` has 60 entries: `00–07`, then dividers 4–7 for shifts 1–13. Negative indices read the bytes
before the table (§11).

### 5.4 Samples (FIFO A / FIFO B)

`Hw_PcmA/B` look at the slot's trigger: `0xFF` stops the timer and DMA and raises the "finished" flag;
*n* starts entry *n*−1 of the slot's sample table:

```
Pcm_Start(fifo, header, reload, pan, slot):
    timer and DMA off; bytes_left = header.size - 16; finished_ptr = &slot.finished; *finished_ptr = 0
    SOUNDCNT_H: FIFO A -> L/R from pan (0x10 L, 0x11 L+R, else R), Timer 0, FIFO reset
                FIFO B -> the same in the B bits, Timer 1
    write data[0..15] into the FIFO by hand
    DMA1/DMA2: source data+16, dest FIFO, control 0xF660 (FIFO timing, 32-bit, repeat, IRQ)
    TM0CNT/TM1CNT = reload | enable
DMA IRQ (every 16 bytes): bytes_left -= 16; at <= 0: *finished_ptr = 1, timer and DMA off
```

The sample header is 16 bytes like MP2K's wave header (`+4` = 16384, `+C` = size, data at `+10`, 8-bit
signed); only the size is read. The rate comes from the table: reload `0xFC00` = 16384 Hz. There is **no
sample volume and no looping**: samples play once at full level. `Snd_Init` sets PSG and both DirectSound
channels to 100 % (SOUNDCNT_H low byte `0x0E`), SOUNDBIAS to 6-bit resolution (262 kHz), NR50 = `0x77`,
NR52 = `0x8F`.

---

## 6. Stream formats

All channels share the length range and the order-list commands; each channel type reads its own set.

### 6.1 Tone channels (`Tone_Tick`)

| Byte | Name | Meaning |
|---|---|---|
| `00–7F` | note | note on; ends the tick |
| `80–AF` | `LEN` | length 1–48 ticks |
| `B0–C9` | `INSTR` | instrument 0–25: run the macro from the song's instrument table through `Tone_ExecCmd` until `CB`, then go on |
| `CA` | `NEXT` | next order-list entry (end of a one-shot list → slot reset) |
| `CB` | `END` | stop reading (the last values stay on the hardware) |
| `CC n` | `INSTR_N` | instrument *n* (unused by the data) |
| `CD` | `WAIT` | tie: wait one length |
| `CE` | `REST` | NRx2 = rest value (default 8 = silent), envelope sequence paused 255 ticks; wait |
| `CF n` | `LENGTH` | length *n* |
| `D0–E5`, `E9` | — | `Tone_ExecCmd` (§6.2) |
| `E6/E7/E8 …` | `NOTE_SEQ1/2/3` | absolute notes, a new one every 1/2/3 ticks, up to `CA` (loop) or `CB` (hold); cancelled by the next note |
| `EA–FF` | — | ignored |

### 6.2 Command set `D0–E9` (`Tone_ExecCmd`; streams and instrument macros)

| Byte | Name | Meaning |
|---|---|---|
| `D0/D1/D2/D3` | `DUTY_50/25/12/75` | NRx1 duty `80/40/00/C0`; **on CH3** built-in waves 50 % (`D0`), 25 % (`D1`, `D3`), 12.5 % (`D2`) |
| `D4` | `ARP_OFF` | |
| `D5 n` | `ARP` | arpeggio *n* of the song's arpeggio table (rate 1 tick) |
| `D6 … CA/CB` | `ARP_INLINE` | arpeggio written in place |
| `D7 v` | `ENV` | NRx2 value *v* at each note |
| `D8 v t v t … 0` | `ENV_SEQ` | sequence of (NRx2 value, ticks); each step rewrites NRx2 with a retrigger; time 0 = stay |
| `D9 n` / `DA` | `GLIDE` / `GLIDE_OFF` | note += *n* (signed) every tick |
| `DB d s p` | `VIBRATO` | delay *d*, step *s* (signed, period units per tick), half-period *p* ticks |
| `DC` | `VIB_OFF` | |
| `DD` / `DE` | `LEGATO_ON/OFF` | notes don't restart the envelope, arpeggio or glide |
| `DF n` | `CH_TRANSPOSE` | semitones; added as an **unsigned** byte, so only positive values work (§11.11) |
| `E0/E1/E2` | `PAN_C/L/R` | NR51 bits `11/10/01` |
| `E3 n` | `DETUNE` | added to the period (signed) |
| `E4 16 bytes` | `WAVE_INLINE` | CH3 wave written in place (other channels just skip it) |
| `E5 v` | `REST_ENV` | NRx2 value used by `REST` |
| `E9 n` | `SPEED` | global: an extra tick every *n*+1 frames, 0 = off (unused by the data) |

Arpeggios (table or inline) are byte lists ending in `CA` (loop to the start) or `CB` (hold the last) —
the `NEXT` and `END` bytes, as the GB driver ends its arpeggios with its `NEXT` byte (`$6A`) or `$FF`.

### 6.3 Noise

Track (`Noise_TrackTick`): `00` wait, `01–7F` drum *n* (macro *n*−1 of the song's drum table), `80–AF`
length, `CA` next, `CB` end, `CD/CE` wait, `CF n` length, `E0–E2` pan; others ignored.

Drum macro (`Noise_DrumTick`, runs on its own length while the track waits): `00–7F` noise note (restarts
envelope and vibrato; ends the tick), `80–AF` length, `CB` end of drum, `CD/CE` wait, `CF n` length, `D0`
15-bit, `D1` 7-bit, `D7 v` NR42, `D8 …` NR42 sequence, `D9 n` glide, `DB d s p` vibrato, `DC` vibrato off,
`E0–E2` pan, `E5 v` rest value. The data's drums use noise notes 0 and 1 only and differ by envelope.

### 6.4 Samples (`Pcm_Tick`)

`00` wait, `01–7F` play sample *n* (ends the tick), `80–AF` length, `CA` next, `CB` end, `CD` wait, `CE`
stop the sample, `CF n` length, **`D0` hold: the next event waits until the sample has finished** (the
DMA interrupt's flag), `E0–E2` pan (applied at the next start); others ignored.

### 6.5 Order lists, songs, sound effects

**Order list**: `u32 pattern, …` then either `1, position` (loop) or `0` (end: the slot is reset).
Each slot has its own list, so channels loop independently (7 songs have a short drum or sample loop
under longer melodic parts).

**Song** (`SongTable[n]`, *n* < 32):

```
+00 instrument table   +04 drum table   +08 sample table   +0C arpeggio table
+10 { u32 order list; u8 slot; 3 bytes 0 } ... , u32 0
```

`Song_Start` resets the music slots (0–2, 6, 8, 9) and starts each listed slot with the song's tables.
Every Astérix song uses the sample table from entry 49 (`SampleTable_Music`).

**Sound effects**: `SfxTable[n]` = `{handler, stream, 0}`, called as `handler(stream, 0)`. The four
handlers reset sfx slot 10, 11, 3 or 5 and point it at the stream (sample sfx use the whole
`SampleTable`). There is no starter for SQ2 or noise sfx in this build, no priority (a new effect cuts the
one playing on that slot) and no range check.

---

## 7. Pitch, envelopes and effects

* **Notes** are MIDI-style: period index 36 = C2 = `0x02C` (65.4 Hz on the pulse channels). The table holds
  98 GB periods for notes 30–127, but only 36–107 (C2–B7) are read; anything else gives `0x7FF`. The data's
  raw note bytes run 0–92 and rely on `CH_TRANSPOSE` (149 uses, mostly +24).
* **CH3 pitch** depends on the wave: the built-in `D0–D3` waves hold two pulse cycles in 32 samples and sound
  at the pulse channels' pitch; single-cycle waves (most `WAVE_INLINE` data) sound an octave lower, as on the
  Game Boy.
* **Envelopes** are NRx2 bytes (hi nibble volume, bit 3 direction, low bits step time), written with a
  retrigger at every note and every `ENV_SEQ` step. `ENV_SEQ` replaces the GB driver's `HWENV e, t, e2` with
  a list of any length.
* **Vibrato**: after the delay the period offset moves by *step* every tick and the direction flips every
  *p* ticks (the first half-swing lasts *p*/2), a triangle around the note. Each note on negates the step,
  so the first swing alternates direction from note to note.
* **Glide** adds its step to a note offset every tick until the next note (not reset by a legato note).
* **Arpeggio rate**: table/inline arpeggios step every tick; `NOTE_SEQ2/3` every 2/3 ticks.

---

## 8. Constant tables (`ajg_ast_rodata.s`)

| Address | Name | Contents |
|---|---|---|
| `08077468` | `AJG_Copyright` | the text (the code addresses `PeriodTable` as this address + 2×30) |
| `080774A4` | `PeriodTable` | 98 × u16, notes 30–127 |
| `08077568` | `NoiseTable` | 60 NR43 values |
| `080775A4` | `WaveVolTable` | 16 NR32 codes |
| `080775B4/C4/D4` | `Wave_Duty50/25/12` | built-in CH3 waves |
| `080775E4` | `SampleTable` | 153 × {header, Timer reload}; sfx use entries 0–48, songs entry 49 on |

---

## 9. Content (Astérix)

| | |
|---|---|
| Songs | 32; 29 loop, 3 one-shot jingles (10, 11, 16); 3.6–94 s per pass; slots: SQ1, SQ2, WAVE and FIFO A in all, FIFO B in 28, noise in 7 |
| Sound effects | 65: 22 FIFO A, 22 FIFO B, 9 SQ1, 12 WAVE |
| Patterns | 642 distinct in songs (+ sfx streams); 14 149 notes, 7 190 waits, 1 632 rests, 7 785 sample starts |
| Instruments | 22 tables, 118 macros (91 used) |
| Drums | 6 tables, 18 macros (13 used) |
| Arpeggios | 23 tables, 71 lists |
| Samples | 52 (404 928 bytes) under 153 table entries; melodic samples have one entry per pitch (e.g. `081503B4` at 19 rates) |
| Not used by the data | `INSTR_N`, `DUTY_75`, `LEGATO`, all pan commands, `NOTE_SEQ1`, `SPEED`; no sfx on SQ2 or noise |

Song and sfx tables, lengths, instrument/drum/arpeggio contents and command counts are in the data dump.

---

## 10. Converting (GBA2MID)

* Ticks: 1 per frame, 59.73 Hz (no song uses `SPEED`).
* Per slot: walk the order list; lengths come from `LEN`/`LENGTH` only (instrument macros cannot change the
  length). Notes = index (note + transpose + arpeggio + glide) as MIDI numbers; `REST` = note off.
* Instruments are command macros: run them to know the duty/wave, envelope, arpeggio and vibrato that
  follow. `ENV`/`ENV_SEQ` values map to velocity/expression (NRx2 >> 4) and decay rate.
* Sample slots: "smp *n*" = sample table entry 48+*n* for songs, *n*−1 for sfx; `HOLD` makes the next event
  wait for the sample's real length (size / rate); a melodic sample at several rates = one instrument at
  several pitches.
* Song 19 uses `INSTR 6` with a 6-entry table: emulate the overlap (§11.5).

---

## 11. Bugs, quirks and dead code

1. **Noise sfx clears the wrong byte.** When the noise sfx slot (7) plays, `Snd_Update` should drop slot 6's
   pending NR42 write (`+1E8`) but clears `gSndRam + 0x350`, past the end of the sound RAM (in Astérix the
   byte at `030014E0`). Never reached: no sfx in either game uses slot 7. Present in the Smurfs build too.
2. **Noise vibrato adds the step, not the offset.** The noise output adds field `+28` (the vibrato step),
   so a vibrato on noise is a square-wave alternation of ±step; and since `VIB_OFF` leaves the step and a
   drum note only negates it, the offset stays after the vibrato is switched off. `Noise_ResetDrum` doesn't
   clear vibrato either. (No drum in the data uses vibrato.)
3. **Negative noise indices** (down to −59) read the period table's tail bytes before `NoiseTable`.
4. **`ENV_SEQ` skipping**: the stream skips to the first 0 after the first byte, so a value byte of 0 inside
   a sequence would end the skip early (the data has none).
5. **Song 19, `INSTR 6`**: its instrument table has 6 entries; entry 6 is the first word of the next order
   list (`0807B944`, a pattern). The macro run executes `CH_TRANSPOSE +24`, skips that pattern's other bytes
   and runs on into instrument 0's macro (ARP_OFF, ENV_SEQ, DUTY_50, VIBRATO) up to its `CB`.
6. **Instruments `080804B1` and `080804BC`** are written `D7 F1 09 67 00`: `ENV F1` followed by three bytes
   the macro ignores — an `ENV_SEQ` (`D8`) was probably meant.
7. **Arpeggio tables**: song 22's entry 0 is a null pointer and song 20's entries point one byte early (at
   the `D6` of an inline arpeggio, so the first step would be +214); neither entry is used.
8. **Wave streaming (dead)**: `Hw_Wave` can stream 4-bit PCM through CH3 (16 bytes per frame at period
   `0x3D4`, 1963.7 Hz — not quite one wave per frame) when `+2D4` is set; nothing sets it.
9. **`Tone_RunMacro`** and two empty functions (`08075DCC`, `08075DD0`) are unreferenced. The sfx table
   has no range check: ids 65–67 read further data as handlers.
10. **A stream `END`** only stops reading: the last note keeps sounding until an envelope or a reset
    silences it.
11. **Unsigned transpose and arpeggio offsets** on tone slots: the period index adds the note, the channel
    transpose and the arpeggio offset as unsigned bytes, so a negative transpose (−12 = `F4`) or arpeggio
    step lands above 107 and plays `0x7FF`. (The noise index sums the same way but is then taken as a
    signed byte, so negative values work there.) The data only uses positive transposes (+12 … +82).

---

## 12. Comparison with the Game Boy driver

The closest GB relatives are the last builds of version 4 (Rage Wars line, 1999–2001; Baby Felix 2001), see
`GBAudioLab/AJG/AJG_SoundEngine_Family.md`.

| | GB/GBC, version 4 (Rage Wars line / Baby Felix) | GBA (Astérix, 2001) |
|---|---|---|
| Language | SM83 assembly, one ROM bank | C (Thumb), ~8 KB |
| RAM | one `$100`-byte page per channel: 3 music + 1 sfx | 12 slots (6 tone, 2 noise, 4 pcm) in one 0x2F8-byte block passed to `Snd_Init` |
| Sfx | one sfx page on CH3 (it replaces Ch3); priority ids 1–5 don't cut 6+ | an sfx slot per hardware channel, each replaces its music slot; no priority |
| Songs | song table + `PlaySong` (A = number), the song sets `wInstrTable` | `SongTable` of song headers: four tables + slot list |
| Order lists | `dw pattern …, 0, loop_position` | `.word pattern …, 1, position` or `0` (end) |
| Notes | `$00–$5F`, note 12 = C2, channel transpose default −12 | `00–7F`, MIDI numbers, 36 = C2, transpose default 0 |
| Period table | GB periods, wraps at 95 | the same GB periods; 36–107 used, else `0x7FF` |
| Lengths | `LEN` 1–48 + `LENGTH n` | `LEN` 1–48 (`80–AF`) + `LENGTH n` (`CF`) — the same |
| Instruments | `INSTR` range, macro runs until `END` | `INSTR` `B0–C9` (26), macro runs until `CB` (`END`) — the same model |
| Arpeggios | `ARP` range; Baby Felix `ARP_INLINE`, ends `$6A` (loop) / `$FF` (hold) | `ARP n` command + `ARP_INLINE`, ends `CA` (= `NEXT`, loop) / `CB` (= `END`, hold); new `NOTE_SEQ1/2/3` (absolute notes) |
| Pulse volume | `HWENV e, t, e2` (NRx2 at note on, optional second value) | `ENV v` / `ENV_SEQ` (any number of NRx2 steps) |
| CH3 volume | software `VOLENV` / `VOL`; NR32 table `00×4, 60×4, 40×4, 20×4` | NRx2 value + **software GB-envelope emulation**; NR32 table adds 75 %: `00, 60×4, 40×4, 80×4, 20×3` |
| Rest | NRx2 = 0 (Baby Felix `$08`) | NRx2 = rest value, default `8` (`REST_ENV` sets it) |
| Retrigger | one NRx4 write, retrigger with NRx2 | the same |
| NR51 | always from the pan bits (Rage Wars line) | always from the pan bits (none in the data) |
| Duty | `DUTY_50/75/12`, `DUTY_25` (Rage Wars) | `DUTY_50/25/12/75`; on CH3 they select built-in waves |
| Waves | `WAVE w` (pointer) | `WAVE_INLINE` (16 bytes in the stream) |
| Vibrato | 16-bit pitch offset, delay/depth/speed, direction down at note on | period offset, delay/step/speed, step negated at every note |
| Glide / transpose | `GLIDE`, `CH_TRANSPOSE`, global `TRANSPOSE` | `GLIDE`, `CH_TRANSPOSE`, `DETUNE`; no global transpose |
| Noise | drum sequencer; drum sounds are **code** in the data (`CALL_CODE`) setting NR43/NR42 sequences | a noise track of drum numbers; drums are **data macros** |
| Flow | `NEXT`, `PAT_GOTO`, `PAT_CALL`, `CALL_CODE`, `REPEAT`/`REPEAT_END` | `NEXT`, `END` only |
| Gone | `RELEASE`, `WAIT2`, `AUTOPAN`, `AUTODUTY`, `FADE`, glissando, `PINGPONG`, `WAVE_SEQ`, `STOP_ALL` | — |
| New | — | DirectSound samples (2 FIFOs, `HOLD`), `LEGATO`, `DETUNE`, `SPEED` |
| Tick | VBlank (59.73 Hz) | once per frame from the game loop (59.73 Hz) |
| Text | `(Music & Sound Driver by Alberto Jose Gonzalez, 2001)` (Baby Felix) | `Sound Driver & Music (C) 2001 Alberto Jose Gonzalez Pedraza` |

**Assessment.** The GBA driver keeps the version-4 design wholesale — per-channel order lists, byte-coded
patterns with the same 48 lengths, instruments as command macros ended by the `END` byte, arpeggio lists
ended by the `NEXT`/`END` bytes, GB period values, NRx2 envelopes with a retrigger, the sfx-replaces-music
rule — and the features it shares only with the latest GB builds (`ARP_INLINE`, `REST` = `8`, `DUTY_25`,
NR51 always from the pan bits, one NRx4 write) place its origin at the 2001 Baby Felix stage (inferred).
What changed is everything that depended on SM83 code: no code in the data (drums became macros, `CALL_CODE`
went), no pattern calls or repeats (the converter evidently flattened them, inferred), and the command
bytes were renumbered around MIDI-range notes. The CH3 envelope emulation exists so that the same NRx2
envelope bytes work on all three melodic channels. The DirectSound part is new and simple: sample
triggers on two FIFOs at fixed rates, no mixing.

---

## 13. The Smurfs: The Revenge of the Smurfs

The main game uses Nintendo's MP2K (MusicPlayer2000). **The AJG driver is present five times**, once in
each of five complete GBA program images stored near the end of the ROM. Each image has its own ROM header
(`SMURFS REVEN` / `A7SP`), is linked to run from EWRAM at `02000000` (all its absolute addresses point
there), carries the build text `SMURFS GBA … Jul 23 2002` (14:53–14:56) and a copy of the driver's
constant tables. The main game lists them in a (pointer, size) table at `080A7E58`, has a MultiBoot
(`SWI 25h`) stub at `08029874` and the texts `MINI-GAMES`, `DO YOU WANT TO PLAY A MINI-GAME NOW?` and
`LINK DETECTED`: they are the five mini-games, in multiboot form so that they can be sent to a second GBA
(inferred from the layout; whether the menu also runs them locally was not traced).

| Image | ROM | Size | Driver (EWRAM) | `Snd_Init` | `Snd_Update` | `Snd_StopAll` | `Snd_PlaySfx` | Sfx table | Sound RAM ptr |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `082F2FBC` | `2C5C0` | `020061B0–02007C77` | `02007B6C` | `0200758C` | `02007A70` | `02007C6C` | `0200F550` | `03001F74` |
| 2 | `0831F57C` | `2832C` | `02005B94–0200765B` | `02007550` | `02006F70` | `02007454` | `02007650` | `0200E988` | `03001F34` |
| 3 | `083478A8` | `29BD8` | `02005784–0200724B` | `02007140` | `02006B60` | `02007044` | `02007240` | `0200E6A0` | `03001F64` |
| 4 | `08371480` | `295A4` | `02005EA4–0200796B` | `02007860` | `02007280` | `02007764` | `02007960` | `02010CF4` | `030024E4` |
| 5 | `0839AA24` | `2E0BC` | `0200647C–02007F43` | `02007E38` | `02007858` | `02007D3C` | `02007F38` | `0200F680` | `03001F78` |

(ROM address = image start + EWRAM address − `02000000`.) The five drivers are the same code, relinked;
the sound data (26 effects) is the same in all five.

**What the Smurfs build is.** A 2002 revision of the Astérix driver: the same RAM layout, slot structures,
command set and ranges (same jump tables `CA–E8`, `D0–E9`, `CB–E5`), the same constant tables, and the
noise-flag bug (§11.1). The code is reorganised into more small functions (envelope start/reset/rest,
timer start/stop, a wave loader) and `Tone_RunMacro` is now used. **Sfx only**:

* there is no song table, no `Song_Start`/`Snd_PlaySong`, no pause/resume, and no sample table — the FIFO
  code is still linked in but nothing can start a sample;
* `Snd_PlaySfx(n)` checks *n* ≤ 25 and calls one of four starters that play on the **music** slots:
  SQ1 (slot 0), SQ2 (slot 1), WAVE (slot 2) and **noise (slot 6, with its own drum table)** — so this build
  has SQ2 and noise effects, which Astérix's lacks;
* a new loader for 32-byte (two-bank, 64-sample) waves exists but is not called.

**The 26 effects**: 12 WAVE, 8 SQ1, 3 SQ2, 3 noise (drums 1–3). **20 are Astérix effects byte for
byte**: Smurfs 0, 1, 2, 3, 7, 8, 11–20, 22–25 = Astérix 26, 47, 48, 59, 38, 27, 29, 34, 35, 28,
30, 31, 32, 33, 36, 37, 55, 56, 60, 62 (Smurfs 0, 3 and 8 now on SQ2). New: the three noise effects (4–6)
and 9, 10, 21.

So the answer to "music or sfx only?": in this ROM the AJG driver plays **only sound effects, only on the
PSG, only in the mini-games**; all music (and the main game's effects) is MP2K.

---

## 14. Version differences (Astérix 2001 → Smurfs 2002)

| | Astérix | Smurfs mini-games |
|---|---|---|
| Runs from | ROM | EWRAM (multiboot image), tables copied with the image |
| API | Init, Update, PlaySong, PlaySfx, StopAll, Pause, Resume | Init, Update, PlaySfx, StopAll |
| Sfx | 65, slots 3/5/10/11 (SQ1, WAVE, FIFO A, FIFO B), no range check | 26, slots 0/1/2/6 (SQ1, SQ2, WAVE, noise), n ≤ 25 |
| Samples | 52 | none (FIFO code dead) |
| Code size | `0x1F28` | `0x1AC8` |
| Data format, commands | | identical |

---

## 15. Delivered files and rebuilding

| File | Contents |
|---|---|
| `ajg_ast_sound.s` | driver code, commented: RAM/slot layouts in the header, pseudo-C before every function |
| `ajg_ast_rodata.s` | constant tables |
| `ajg_ast_data.s` + `ajg_ast_samples.bin` | all songs, patterns (one line per tick, every byte decoded in the comment), macros, tables, sfx; samples by `.incbin` |
| `ajg_ast.ld`, `ajg_ast.mk`, `romcheck.py` | linker script, makefile, ROM comparison |
| `ajg_ast_data_dump.txt` | song and sfx tables with lengths, sample table, instruments, drums, arpeggios, command counts |
| `tools/` | `gen_ast.py` (regenerates the sources), `thumbgen.py` (Thumb → GNU as generator), `ajgdata.py` (data walker), `ast_names.py` (names and comments), `dump_ast.py` (data dump), `smurfs_sfx.py` (the Smurfs section of the dump) |

```
make -f ajg_ast.mk check ROM="Asterix & Obelix - Bash! Them All! (E) (M6).gba"

python3 tools/gen_ast.py <asterix.gba> .              # regenerate the .s files, .ld, .mk, samples
python3 tools/dump_ast.py <asterix.gba> ast_walk.pkl ajg_ast_data_dump.txt
python3 tools/smurfs_sfx.py <smurfs.gba> <asterix.gba> >> ajg_ast_data_dump.txt
```

assembles with `arm-none-eabi-as -mcpu=arm7tdmi` (no macros are used), links every section at its ROM
address and reports driver code, constant tables, both song-data ranges and the samples as identical.
