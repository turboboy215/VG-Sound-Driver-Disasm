# Imagineering (New Potato Technologies) — Sound Driver (Frogger GBC, Home Alone)

Documentation of the Game Boy music and sound-effect driver written for Imagineering, Inc. by Stuart E. Ross (New Potato Technologies, Danbury, CT), "Copyright (c) 1991 Imagineering, Inc." It is based on the **original source code** in `GBAudioLab\Frogger`, checked against two ROMs:

- *Frogger (E) (M6) [C][!].gbc* (CGB-compatible, MBC5, 512 KB). The sources are the Frogger set.
- *Home Alone (U) [!].gb* (MBC1, 128 KB). The Frogger audio was made by reworking this game's sound module, and the source set still contains most of it (`HOME.MUS`, `HOME_S*.SQ1`, `HOME_` labels everywhere).

Both games keep the whole driver and all music in **ROM bank 2 from `$4000`**.

| | Frogger | Home Alone |
|---|---|---|
| Bank 2 range | `$4000–$4E92` (3,731 bytes) | `$4000–$5D50` (7,505 bytes) |
| Jump table | 6 entries (with `killid`) | 5 entries (no `killid`) |
| Songs | 7: four Frogger tunes, three 5-note placeholders | 7 full songs |
| Song ends | all songs stop | songs 1, 2, 3, 4, 7 loop; 5, 6 stop |
| `sngnum` | `$C0A0` | `$C0B7` |
| Rebuild from source | **byte-identical**, sources as delivered | **byte-identical**, with 8 changed/added files (§9) |
| Emulator check | 7 songs, every sound-register write equal (§11) | 7 songs, every write equal |

Build (Python 3; `tools\` and `homealone_src\` are in `GBAudioLab\Frogger\Rebuild`):

```
python tools\build_imagineering.py frogger   ..  "..\Frogger (E) (M6) [C][!].gbc"  frog_bank2.bin
python tools\build_imagineering.py homealone ..  homealone_src  "..\Home Alone (U) [!].gb"  home_bank2.bin
```

## Summary

- **Hierarchical format:** song → 4 driver *sequence lists* → *measure lists* → *measures* of 3-byte events `time, note, duration`. A program-change event (`$FF`) selects an instrument + volume byte from a per-game table.
- **Tempo accumulator:** each call adds the song's tempo to an 8-bit fraction; a carry is one tick. Ticks/s = tempo / 256 × 59.73 (called once per VBlank in both games).
- **Instrument routines, not envelopes in data:** `BASIC` (constant volume, keyed off after *duration* − 1 ticks), `PLUKBASS`/`PLUKSTR` (hardware decay, never keyed off), the `X` variants auto-pan through a 4-step cycle, and a fixed noise **drum kit** for driver 4. Three vibrato instruments exist but are unused (and broken, §8).
- **Fixed pitch table** A1–B6 (A1–B1 hold the A2–B2 values), plus a silent "rest" value `$7FE`.
- **Sound effects:** a 4-slot queue of one-shot register writes (6 bytes each). The effect locks its channel against the music for a frame count taken from the length byte, then silences it.
- **The driver is a port of an NES driver:** a disabled `if 0` block in `MUSIC.AUD` still has the original 6502 code as comments (`;lda ctshad,x`), and several RAM variables are never used.

---

## 1. Interface

### 1.1 Jump table (bank 2)

| Entry | Frogger | Home Alone | Routine | |
|---|---|---|---|---|
| `$4000` | → `$4012` | → `$400F` | `music` | one frame of music |
| `$4003` | → `$470C` | → `$4707` | `setseq` | a = song 1–7; 0 = stop |
| `$4006` | → `$479B` | → `$4796` | `alloff` | clear SFX queue, locks and song; silence all 4 channels |
| `$4009` | → `$4547` | → `$4544` | `sound` | one frame of sound effects |
| `$400C` | → `$4514` | → `$4511` | `setsnd` | a = effect ID, queue it |
| `$400F` | → `$4572` | – | `killid` | a = effect ID, remove it from the queue |

The game calls these through small ROM0 wrappers that map bank 2 and restore the previous bank:

| | Frogger (bank var `$C10F`, map `$0363`, restore `$036D`) | Home Alone (bank var `$C182`, map `$10D7`, restore `$10E1`) |
|---|---|---|
| music | `$04B2` (skipped while `$C10C` ≠ 0) | `$132C` (skipped while `$C13C` ≠ 0) |
| sound | `$04C7` | `$1341` |
| setseq | `$04D6` | `$1350` |
| setsnd | `$04ED` | `$1367` |
| alloff | `$0502` | – |
| killid | `$0511` (never called) | – |

**Call rate.** Both games call music and sound from the VBlank handler: Frogger at `$0219`/`$021C` (music first), Home Alone at `$0330`/`$0333` (sound first). Home Alone also calls `$132C` from `$04EA`, `$051E`, `$059A` and `$0720`; these were not examined. Home Alone points the timer vector `$0050` at a handler that calls music, but never enables the timer interrupt (IE = `$13`).

**Songs started by the games.**

- *Frogger:* 6 (`$0239`, start-up), 7 (`$0F52`, when nothing is playing), 6/5/2 (`$1C78–$1C84`), 4 or 2 (`$0CD3`, from `$C1AB`). Songs 1 and 3 are never started.
- *Home Alone:* 1 (`$01A8`), 2 (`$2756`), 5 (`$2F50`), 4 (`$31DD`, `$3213`), 6 (bank 1 `$4E30`), stop (`$2FA8`), and per level from the table at `$0304` = 1, 3, 7, 1, 1, 1, 1 (index `$C135`). All 7 songs are used.

**Effect IDs** are passed with bit 7 set (`$80`+n). The driver loses bit 7 when it indexes its tables, but stores and compares it in full.

- *Frogger:* effects 0, 2, 4, 6, $C as constants, plus some from variables.
- *Home Alone:* every effect but 9.

### 1.2 `setseq` (song n ≥ 1)

1. `sngnum` = n. Copies the 4 sequence-list pointers of `sngtab[n]` to `sngpt0` (HRAM).
2. Clears the music variables (`sqini`…`sqinix`, 65 bytes, and `sqini2`…, 24 bytes). This sets every driver's instrument to 0 (the drum kit) until a program change.
3. `stereo` = `sngpan[n]`.
4. NR30 = 0, copies `waveform` to wave RAM, NR30 = `$80`.
5. All four `mtime` = 1, `mentron` = 1, `stflag` = `tfract` = `$FF`, `tempo` = `tempos[n]`.

`setseq(0)` silences every channel that no effect has locked (`gen_off`, §4.7). The driver never writes NR50, NR51 (except per channel, §4.6) or NR52; the game sets those up.

---

## 2. Music data format

All tables are 1-based: `sngpan equ $-1`, `mute equ $-4`, `sngtab equ $-8`, `tempos equ $-1`.

| Table | Entry | |
|---|---|---|
| `sngpan` | 1 byte per song | NR51 mask; each driver uses its own 2 bits (§4.6) |
| `mute` | 4 bytes per song | bit 7 set = driver skipped entirely. All 0 in both games |
| `instyp` | 1 byte per instrument | high nibble = volume, low nibble = instrument routine (§4.1) |
| `sngtab` | 4 words per song | sequence list for drivers 1–4 (= ch1, ch2, ch3 wave, ch4 noise) |
| `tempos` | 1 byte per song | tempo (§3) |

### 2.1 Sequence list (`sNdDsl`, in `HOME.MUS`)

A list of words, each one a measure-list pointer. A word with **high byte 0** is a control word:

| Word | Source name | Meaning |
|---|---|---|
| `$00FF` (low byte ≥ `$80`) | `endsng` | **song over**: `setseq(0)`, and the remaining drivers are not processed this tick |
| `$0000`–`$007F` | `sloop0`–`sloop3` | jump to sequence index n (`sloop0` = loop to start) |

Each song in both games uses `dw mlXXX` followed by one control word. Indexing uses `sla e` without carry, so a list can hold at most 128 entries.

### 2.2 Measure list (`mlSQD`, in the `.SQ1` files)

A list of measure pointers ending with `dw mend` (`$0000`; any word with high byte 0). At the end the driver moves to the next sequence entry. Indexing carries into `d`, so up to 255 measures are allowed. Home Alone's songs reuse measures heavily (song 2 driver 1 has 69 measure entries).

### 2.3 Measure (`mMMSQD`)

Events of 3 bytes, ended by a single `$00` byte (`db mend`).

| Byte 0 | Byte 1 | Byte 2 | |
|---|---|---|---|
| 1–`$FE` = ticks to the next event | note: bits 0–5 = pitch index 0–62, 63 = `.rst`; bits 6/7 (`ss`/`tt`, "sustain"/"tie") are masked off | duration in ticks (§3.2) | note |
| `$FF` (`prgcng`) | index into `instyp` | effect (`normal` = 0, ignored) | program change, takes no time |
| `$00` | – | – | end of measure |

On driver 4 the pitch byte is a drum number (§4.5). Driver 4 never has a program change, so it stays on instrument 0, the drum kit.

The event offset is 8-bit, so a measure holds at most 85 events. The `.SQ1` files end with comments such as `;MIDI events found = 605 / records generated = 68`, and `HOME.MUS` names songs "DTseq 1/2": the data was converted from MIDI by a tool.

---

## 3. Timing

### 3.1 Ticks

Every `music` call:

1. `npt_clk`++. The following `and %0000000` was meant to divide the rate, but it is always 0, so it never skips a frame.
2. If `sngnum` = 0, return.
3. `tfract` += `tempo`; the carry is shifted into bit 7 of `tflag`. **A carry is one tick.** `setseq` sets `tfract` = `$FF`, so the first call always ticks.
4. On a tick: `mentron+1` counts 1…96 and then wraps to 1, incrementing `mentron` (a 96-pulse "measure" metronome, only used by auto-pan).
5. Drivers in the order **4, 3, 2, 1**:
   - skipped if muted, or if there is no tick;
   - `mtime`−−; at 0, read the next event (§2);
   - then run the instrument's play routine (§4) — also on the tick where a new note started.
6. `stflag` >>= 1 (it is `$FF` only during the first call).

**Tick rate** = tempo × 59.7275 / 256 per second; one tick = 256 / tempo frames.

An event lasts *time* ticks. The very first event of each driver starts on the first tick. Within a measure the driver advances 3 bytes **before** reading (`ieflag`), except on the song's first event and after a measure change.

### 3.2 Duration and key-off

At note start, `envcnt` = *duration*. The `BASIC` play routine then runs on the same tick:

- `envcnt` = 0 → nothing;
- otherwise it decrements, and at 0 calls `note_off`.

So a `BASIC` note sounds for **duration − 1 ticks**:

- duration 1 = cut on the same tick;
- duration 0 = never cut;
- duration − 1 ≥ time = legato (the next note reloads `envcnt` first).

Example: `3,As4,3` sounds 2 ticks and is silent for 1. The `PLUK*` instruments and the drum kit have a null play routine and are never keyed off.

### 3.3 Song end and loops

**End.** The song ends when the **first** driver reaches `endsng`, i.e. after the shortest driver's total time. `setseq(0)` silences every channel at once, so longer drivers are cut. Examples:

- *Frogger song 1:* drivers 1, 2 and 4 are 84 ticks long and driver 3 is 90, so the last two bass notes never play.
- *Frogger song 2:* driver 3 was shortened to 174 ticks (`6,fs2,4 ;12,Fs2,10`), so it ends the song before the other drivers' last note finishes.

**Loops.** With `sloopN` each driver loops on its own; all looping Home Alone songs have equal driver lengths.

---

## 4. Instruments (`INST.AUD`)

### 4.1 Directory

`instyp` low nibble → `inst_init[n]` (note start) and `inst_play[n]` (every tick).

| n | Init | Play | Source equate | Notes |
|---|---|---|---|---|
| 0 | `drum_kit` | null | `I_DRUMKIT` | §4.5 |
| 1 | `basic_init` | `basic_play` | `I_BASIC` | duty `$80`, NRx2 = volume (`$V0`: no envelope), key-off at duration − 1 |
| 2 | `plukbass_init` | null | `I_PLUKBASS` | duty `$80`, NRx2 = `$V1` (falls 1 step per 1/64 s) |
| 3 | `plukbassX_init` | null | `I_PLUKBASSX` | as 2, with 4-step auto-pan |
| 4 | `plukstr1_init` | null | `I_PLUKSTR1` | duty `$C0`, NRx2 = `$V2` |
| 5 | `plukstr2_init` | null | `I_PLUKSTR2` | duty `$00`, NRx2 = `$V2` |
| 6 | `plukstrX_init` | null | (`I_PLUKSTRX` = 5!) | duty `$C0`, `$V2`, auto-pan |
| 7–9 | `basic_init` | `vibe1`–`vibe3` | (`I_VIBE1–3` = 6–8!) | vibrato; unused and buggy (§8) |

The equates are off by one from `I_PLUKSTRX` on (they say 5, 6, 7, 8 for directory entries 6, 7, 8, 9). The data only uses 0–4, so nothing is affected.

**Instruments used.**

| Song | Frogger | Home Alone |
|---|---|---|
| 1 | `PLUKBASS`/C, `PLUKBASS`/E, `BASIC`/8 | `PLUKBASS`/C, `PLUKBASS`/E, `BASIC`/F |
| 2 | `PLUKSTR1`/8, `PLUKBASSX`/D, `BASIC`/F (`$83` unused) | `PLUKSTR1`/8, `PLUKBASSX`/D, `BASIC`/F (2nd `PLUKBASSX` entry `$D3`, used later in driver 2) |
| 3–7 | `PLUKBASS`/C, `PLUKSTR1`/C, `BASIC`/F; song 5: `PLUKSTR1`/**8** | same; song 5 `PLUKSTR1`/C |

Driver 1 is always a pluck bass, driver 2 a pluck string/bass, and driver 3 (wave) always `BASIC`.

### 4.2 Note start

The order is: pan (`set_stereo` or `note4_pan`), `stuff_duty`, `set_pitch`, `stuff_vol`, `note_on`; `BASIC` pans after setting the volume.

- **`stuff_duty`:** NR11/NR21 = duty, length 0. Drivers 3 and 4: nothing.
- **`stuff_vol`:**
  - ch1: NR12 = v, **then NR10 = 0**;
  - ch2: NR22 = v;
  - ch3: NR32 = `vol2nr3[v >> 4]`, i.e. volume 0 → mute, 1–5 → 25 %, 6–10 → 50 %, 11–15 → 100 %;
  - ch4: nothing.
- **`note_on`:** NRx3 = period low, NRx4 = period high | `$80` (trigger, no length). Driver 4: nothing.

### 4.3 Rest

Pitch 63 plays `rstv` = `$7FE`: a triggered note at 65.5 kHz (pulse) or 32.8 kHz (wave), so it is inaudible. `BASIC` still keys it off later. The drum kit skips rests.

### 4.4 Pluck instruments

These are never keyed off; the hardware envelope ends them.

- Volume V with `$V1` reaches 0 after V/64 s (`$C1`: 0.19 s, `$E1`: 0.22 s).
- `$V2` takes twice as long (`$C2`: 0.38 s).
- On channel 3, which has no envelope, a pluck would sustain until the next note. No song puts one there.

### 4.5 Drum kit (`AUDIODRU.AUD`, `drumtab equ $-4`)

The drum number from the event indexes 4 bytes copied to NR41–NR44. The kit returns at once if effect lock bit 3 is set.

| No. | Name | NR41 | NR42 | NR43 | NR44 |
|---|---|---|---|---|---|
| 1–3 | `bassd1–3` | `$00` | `$41` | `$00` | `$80` |
| 4–5 | `clshi1–2` | `$00` | `$41` | `$15` | `$80` |
| 6 | `cowbl1` | `$00` | `$41` | `$19` | `$80` |
| 7–13 | `cymbl1–7` | `$00` | `$43` | `$04` | `$80` |
| 14–24 | `lcong1–4`, `snare1`, `hitom1`, `hicng1`, `lotom1`, `mitom1`, `timba1`, `handcl` | `$00` | `$51` | `$00` | `$80` |

There are only four different sounds. The "snare", the toms, the congas and the hand clap are all a louder version of the bass drum.

**Drums used:**

- *Frogger:* `snare1` only; song 3 uses `bassd1`.
- *Home Alone:* `snare1`, `hicng1`, `hitom1`, `bassd1`, `handcl`.

### 4.6 Panning

**`set_stereo`:** NR51 = (NR51 & ~`pos[d]`) | (`stereo` & `pos[d]`), with `pos` = `$11`, `$22`, `$44`, `$88`. It reads NR51 back from the hardware.

**`sngpan`:**

| Song | Value | ch1 | ch2 | ch3 | ch4 |
|---|---|---|---|---|---|
| 1 | `$DE` | left | right | both | both |
| 2 | `$FF` | both | both | both | both |
| 3, 5, 7 | `$DB` | both | right | left | both |
| 4, 6 | `$BD` | both | left | right | both |

The values are the same in both games (left = SO2, bits 4–7).

**`note4_pan`** (the `X` instruments) picks the pan from the metronome. The cycle is 96 ticks; the source treats it as a 4-beat measure.

| Metronome | Pan |
|---|---|
| 1–23 | both |
| 24–47 | right (`$0F`) |
| 48–71 | both |
| 72–96 | left (`$F0`) |

### 4.7 Key-off (`note_off` / `gen_off`)

| Driver | Writes |
|---|---|
| ch1 | NR10 = 0, NR13 = `$FF`, NR14 = `$07` |
| ch2 | NR23 = `$FF`, NR24 = `$07` |
| ch3 | NR33 = `$FF`, NR34 = `$07` |
| ch4 | NR42 = 0 |

For ch1–ch3 there is no trigger: the channel keeps running at period `$7FF`, which is inaudible. Every routine first checks the effect lock (§6) and does nothing on a locked channel.

---

## 5. Pitch table and wave

`ptctab` holds 64 words, from `an1v` to `bn6v`, then `rstv`.

- `cn2v` = 44: 131072 / (2048 − 44) = 65.4 Hz = **C2**, and so on up to B6 (1982).
- **Indexes 0–2** (`an1`–`bn1`) hold the same values as A2–B2 (856, 923, 986), because the hardware cannot go below C2 on the pulse channels. A1–B1 therefore sound an octave high. The data never uses them.
- Note names in the sources: `cn4`, `cs4` … (`Bn4`, `Fs4` in the Frogger files; the assembler ignores case).

**`waveform`** (`WAVE.DAT`) = `DE FF FF FF FF FF FF ED 21 00 00 00 00 00 00 12`:

- a rounded square wave, one cycle per 32 samples, so **channel 3 sounds one octave below** the pulse channels for the same period;
- the comment table in `WAVE.DAT` describes a triangle (8…F…0…7), which is not what the data contains;
- it is loaded by every `setseq`.

---

## 6. Sound effects (`SOUND.AUD`, `FROG.SND`)

### 6.1 Queue

`setsnd`:

- If 4 effects are already queued, the request is dropped.
- Otherwise it stores the ID in `sndtype[slot]` and `snd_init_tab[ID]` in `sndpnt[slot]`. The vector is stored high byte first.
- All 15 vectors in both games are `play_one_shot`.

`sound` calls the vector of every slot, from the last slot down to 0:

1. **`play_one_shot`** (first frame) runs `one_shot_snd`, then sets the slot's vector to `one_shot_wait`.
2. **`one_shot_wait`** decrements `sndcnt`; at 0 it calls `killsnd`.
3. **`killsnd`:**
   - `sound_off` clears the slot's mask from `sndlock` and runs `gen_off` (§4.7) on every channel in the mask;
   - the later slots are moved down one place.

So an effect lasts **`sndcnt` + 1 frames**, and is then cut even if its envelope is still going. `sndcnt` = 0 gives 257 frames.

### 6.2 One-shot record (6 bytes)

| Byte | Use |
|---|---|
| 0 | ORed into NR51 (`c1en` `$11`, `c2en` `$22`, `c4en` `$88`), never removed |
| 1–5 | NR10, NRx1, NRx2, NRx3, NRx4 |

**Bits 3–5 of byte 5** (unused bits of NRx4) select the channel (`+ch1` = 0, `+ch2` = 8, `+ch4` = `$18`):

| Value | Channel | Registers written | `sndcnt` |
|---|---|---|---|
| 0 | ch1 | NR10–NR13, NR14 = byte 5 & `$C7` | NR11 & `$3F` |
| 1 | ch2 | NR21–NR23, NR24 = byte 5 & `$C7` (byte 1 skipped) | NR21 & `$3F` |
| anything else | ch4 | NR41 = byte 2, NR42, NR43, NR44 = byte 5 & `$C0` | the whole NR41 byte |

The lock mask is `sndposmsk[value]`. Values above 3 read past that 4-byte table into `sndnegmsk` (`$FE`, `$FD`, `$FB`, `$F7`).

### 6.3 Effects

| ID | Name (source) | Home Alone | Frogger |
|---|---|---|---|
| 0 | open a door or drawer | ch4: 41=`$01` 42=`$F4` 43=`$50` 44=`$C0`, 2 frames | same |
| 1 | tooth glitter on game over | ch1: 10=`$76` 11=`$D0` 12=`$C2` 13=`$70` 14=`$87`, 17 f | **ch4 by mistake**: byte 5 `$A6` selects value 4 → 41=`$CF` 42=`$C2` 43=`$30` 44=`$80`, **208 f, lock `$FE`** (ch2–ch4) |
| 2 | boy takes a hit | ch1: `$1C $C8 $F4 $80 $87`, 9 f | same |
| 3 | enemy takes a hit | ch1: `$1D $84 $F2 $80 $87`, 5 f | same |
| 4 | enemy dead/gone | ch1: `$C7 $A0 $F3 $20 $86`, 33 f | ch2: 21=`$A0` 22=`$F3` 23=`$20` 24=`$86`, 33 f |
| 5 | boss takes a hit | ch1: `$1D $84 $F2 $80 $86`, 5 f | ch4: `$84 $C2 $80 $80`, 133 f |
| 6 | boy gets treasure | ch1: `$75 $10 $F2 $00 $86`, 17 f | same |
| 7 | boy gets … (item) | ch1: `$74 $10 $F2 $00 $86`, 17 f | ch1: `$C7 $0F $FF $20 $C7`, 16 f |
| 8 | drop item into chute | ch1: `$FE $50 $C3 $00 $86`, 17 f | ch4: `$50 $83 $00 $80`, 81 f |
| 9 | object falling | ch1: `$FF $50 $C7 $00 $C7`, 17 f | **ch4 by mistake**: byte 5 `$B0` selects value 6 → `$50 $87 $00 $80`, **81 f, lock `$FB`** (ch1, ch2, ch4) |
| A | general thump | ch1: `$1D $84 $E0 $80 $86`, 5 f | ch1: `$5D $84 $E0 $80 $86`, 5 f |
| B | one-up | ch1: `$00 $E0 $F1 $C0 $C6`, 33 f | same |
| C | select/start key | ch1: `$24 $84 $80 $20 $C6`, 5 f | same |
| D | big explosion | ch4: `$50 $F5 $54 $80`, 81 f | ch4: `$50 $F5 $52 $80` |
| E | bonus award | ch1: `$00 $C8 $A1 $39 $87`, 9 f | same |

The source keeps the Home Alone values as commented-out lines; Frogger reassigned several effects to other channels. The two Frogger mistakes come from writing ch1 data without the `+ch1` term, with an NR14 value that has bit 5 set.

### 6.4 Lock interaction

**While an effect is locked:**

- The music's `stuff_duty`, `stuff_vol`, `set_stereo`, `note_on`, `note_off` and `drum_kit` skip its channel.
- The music's timing continues, so the channel comes back on its next note.

**Side effects of the effect itself:**

- NR51 keeps the effect's enable bits until that channel's next music note.
- A ch1 effect's sweep stays in NR10 until the next music note (`stuff_vol`) or key-off clears it.
- When an effect ends, `sound_off` clears *all* the bits of its mask from `sndlock`. The Frogger masks `$FE`/`$FB` can therefore release another effect's lock early.

### 6.5 `killid`

`killid` searches the queue for the ID and kills that slot.

- **Home Alone:** the code lacks `ld d,a` / `ld a,d` (marked `;drl` in the Frogger source), so it compares the slot index with the IDs. It is also not in the jump table.
- **Frogger:** fixed and exported as entry 6, but never called.

---

## 7. Differences between the games

The driver code is the same apart from:

- the `killid` fix and its jump-table entry;
- the place of `sngnum` in RAM (Home Alone declares it after `sndmsk`, so `sndlock`…`sndmsk` are 1 lower and `sngnum` is `$C0B7`).

Every relative jump and table offset is otherwise identical.

| | Home Alone | Frogger source |
|---|---|---|
| `instyp` | song 1 ch3 `BASIC`+`$F0`; song 2 2nd bass `$D3`; song 5 ch2 `$C4` | `$81`, `$83`, `$84` (the old values are in the `;was` comments) |
| Sequence lists | `sloop0` for songs 1, 2, 3, 4, 7; `endsng` for 5, 6 | `endsng` everywhere |
| Songs 1, 2, 5, 6 | `HOME_S1/S2/S5/S6.SQ1` | `FROG_S1/S2/S5/S6.SQ1` |
| Songs 3, 4, 7 | full songs (not in the source set; rebuilt from the ROM, §9) | `HOME_S3/S4/S7.SQ1`: 5-note placeholders, also played by Frogger (songs 4 and 7) |
| Tempos 1–7 | 99, 154, 154, 101, 119, 119, 135 | 49, 170, 240, 200, 110, 57, 135 |
| SFX | §6.3 | §6.3 |

`HOME.MUS` warns when the module passes `$5D80`. Home Alone ends at `$5D50`.

---

## 8. Source notes, unused and broken parts

**Files** (`GBAudioLab\Frogger`):

| File | Contents |
|---|---|
| `MUS.AUD` | main module: `home equ 1`, RAM `org`s (`$C0A0`, `$FF8A`), `thisbank 2`, jump table, includes |
| `AUDIO.INC` | register, duty, envelope, pitch-value and pitch-index equates. Includes `..\frogdef.snd` (**missing**; must define `song1`–`song7` ≠ 0) |
| `MUSIC.AUD` | `music`, `next_event`, `current_event`; disabled NES effects |
| `INST.AUD` | instruments, pan, pitch table, register helpers; includes `AUDIODRU.AUD` |
| `SOUND.AUD`, `FROG.SND` | effect queue and one-shot table (the header of `FROG.SND` still reads `HOME.SND`) |
| `COMMON.AUD`, `WAVE.DAT` | `setseq`, `alloff`, waveform |
| `AUDIONFF.AUD`, `AUDIOFFP.AUD` | WRAM and HRAM variables |
| `HOME.MUS` | pan, mute, `instyp`, `sngtab`, sequence lists, `tempos`; includes the `.SQ1` files |
| `FROG_S6.OLD` | earlier song 6: three notes 6 ticks shorter and one drum fewer. The ROM matches `FROG_S6.SQ1` |
| `HOME_S1–S7.SQ1` | Home Alone song data (3, 4 and 7 are placeholders) |

The `ifdef bart` / `ifdef turn` / `ifdef devapd` branches point at two other projects and at a development directory (`home\s3.sq1` etc.). The real Home Alone songs 3, 4 and 7 were probably there.

**Assembler dialect** (the original assembler is unknown):

- Z80 mnemonics (`ld a,(hli)`);
- `ld (nn),a` / `ld a,(nn)` assembled as `ldh` for `$FF00–$FFFF`;
- reusable local labels `l0`–`l9`, resolved to the nearest definition;
- `:` before equates;
- case-insensitive symbols;
- `.SET`, `low`, `pseudwarn`, `dumpsym`.

`tools\imasm.py` implements just enough of this to rebuild both banks.

**Unused or broken parts:**

- **Frame divider.** `and %0000000` in `music` makes it a no-op.
- **Vibrato instruments (7–9):**
  - they decrement `envcnt` twice per tick (in `vibrato` and again in `basic_play`), so they last half as long;
  - they write only NRx3, so the offset can wrap without carrying into the high bits — on a rest (`$FE` + 3) the period becomes `$701`, which is audible;
  - the index comes from the frame counter `npt_clk`.
- **Instrument equates.** The off-by-one equates (§4.1) would select the wrong routine for `I_PLUKSTRX` and `I_VIBE*`.
- **Unreachable code.** `dr4v` (ch4 volume) can never be reached.
- **Unused variables:** `cntmes`, `duty`, `pan`, `suscnt`, `spec`, `specnt`, `tie`, `susdur`, `drumnum`, `drumcnt`, `stingf`, `inspnt`, and `synct2`…`asynt2`.
- **Ignored data:** the program-change effect byte and the tie/sustain note bits.
- **NES remnants.** The disabled `if 0` block (duty sweep, vibrato/tremolo/pitch-bend tables) is a line-by-line translation of 6502 code, which still appears as comments.

---

## 9. Home Alone rebuild

`Rebuild\homealone_src` holds the files that differ from the delivered set. The build searches that folder first:

| File | Change |
|---|---|
| `MUS.AUD` | no `jp killid` |
| `AUDIONFF.AUD` | `sngnum` moved after `sndmsk` |
| `SOUND.AUD` | the two `;drl` lines removed |
| `HOME.MUS` | the three `;was` instrument bytes; `sloop0` instead of `endsng` except for songs 5 and 6 |
| `home.snd` | Home Alone one-shot table (§6.3) |
| `s3.sq1`, `s4.sq1`, `s7.sq1` | songs 3, 4, 7 rebuilt from the ROM by `tools\decomp.py`, in the `.SQ1` style (labels `mlSQD`, `mMMSQD`) |

The file map also substitutes `HOME_S1/S2/S5/S6.SQ1` for the `FROG_` files. With these, `$4000–$5D50` is byte-identical. `HOME_S1/S2/S5/S6.SQ1` are thus confirmed as the Home Alone songs, unchanged.

---

## 10. Songs

The names come from `HOME.MUS`. Length is the shortest driver; "s" assumes 59.73 calls per second.

### 10.1 Home Alone

| # | Name | Tempo | Ticks/s | Length | Events (d1/d2/d3/d4) | Range d1 / d2 / d3 | End |
|---|---|---|---|---|---|---|---|
| 1 | Theme | 99 | 23.1 | 864 ticks, 37.4 s | 211/135/145/65 | D3–D5 / D2–A♯4 / A4–F6 | loop |
| 2 | Nut Run | 154 | 35.9 | 1056, 29.4 s | 311/172/85/352 | C4–F5 / C3–C4 / C4–F5 | loop |
| 3 | RUNchuka | 154 | 35.9 | 1152, 32.1 s | 192/108/108/197 | C3–E4 / G4–D♯6 / C5–D♯6 | loop |
| 4 | spookRUN | 101 | 23.6 | 864, 36.7 s | 144/103/109/140 | D♯2–D♯4 / F♯4–A♯5 / E4–B5 | loop |
| 5 | DEAD | 119 | 27.8 | 118, 4.3 s | 8/8/8/11 | E2–C3 / F4–E5 / B4–G♯5 | end |
| 6 | acomplsh | 119 | 27.8 | 78, 2.8 s | 7/17/17/16 | C3–C4 / G5–C6 / D♯5–G6 | end |
| 7 | memryRUN | 135 | 31.5 | 1152, 36.6 s | 189/171/132/193 | A♯2–D4 / C4–G5 / A♯4–F♯6 | loop |

Driver 3 (wave) sounds one octave below the ranges given.

### 10.2 Frogger

| # | File | Tempo | Ticks/s | Length | Notes |
|---|---|---|---|---|---|
| 1 | `FROG_S1` | 49 (`099-50`) | 11.4 | 84 ticks, 7.3 s | d3 is 90 ticks (cut); not started by the game |
| 2 | `FROG_S2` | 170 (`150+20`) | 39.7 | 174, 4.4 s | d3 ends the song |
| 3 | `HOME_S3` | 240 | 56.0 | 30, 0.5 s | placeholder C4–G4; not started |
| 4 | `HOME_S4` | 200 | 46.7 | 48, 1.0 s | placeholder |
| 5 | `FROG_S5` | 110 | 25.7 | 87, 3.4 s | |
| 6 | `FROG_S6` | 57 (`49+8`) | 13.3 | 87, 6.5 s | song 1's tune, slower, with longer held notes; played at start-up |
| 7 | `HOME_S7` | 135 | 31.5 | 48, 1.5 s | placeholder C5–G5, played when nothing else is playing |

Each Frogger song is a single measure per driver.

---

## 11. Verification

- **Byte-exact rebuild** of bank 2 from the original sources with `tools\build_imagineering.py`: Frogger `$4000–$4E92` (as delivered) and Home Alone `$4000–$5D50` (with §9). This confirms:
  - every address in this document;
  - that the sources are the shipped versions;
  - the reconstructed Home Alone songs 3, 4 and 7.
- **Music vs emulator** (`tools\verify_emu.py`, PyBoy 2.x):
  - **Harness.** The ROM's start code is replaced by a harness that maps bank 2, calls `setseq(n)` and then `music` once per VBlank.
  - **What is logged.** Hooks on every store instruction in the driver record each sound-register and wave-RAM write.
  - **The model.** `tools\model.py` implements §2–§5 and produces the same list.
  - **Result:** all 14 songs over 2,400 frames (looping songs pass their loop point), 24,187 writes, **0 frames differ**.
  - **Limit on NR51.** NR51 is compared only on the bits of the channel being set, because PyBoy reads NR51 back as 0 (real hardware returns the value).
  - **Sanity check.** A model with key-off one tick later reports 45 differing frames on Frogger song 1.
- **Not verified:**
  - the effect queue in the emulator (§6 is from the source, the ROM tables and the rebuilt code);
  - what the extra Home Alone music calls do;
  - anything on hardware.

---

## 12. RAM

Addresses are Frogger / Home Alone where they differ.

| Address | Name | |
|---|---|---|
| `$C0A0` / `$C0B7` | `sngnum` | current song, 0 = none |
| `$C0A1` / `$C0A0` | `sndlock` | channel lock bits (bit 0 = ch1 … bit 3 = ch4) |
| `$C0A2` / `$C0A1` | `numsnds` | effects in the queue |
| `$C0A3` / `$C0A2` | `sndindx` | |
| `$C0A4` / `$C0A3` | `sndtype[4]` | IDs |
| `$C0A8` / `$C0A7` | `sndpnt[4]` | vectors, high byte first |
| `$C0B0` / `$C0AF` | `sndcnt[4]` | |
| `$C0B4` / `$C0B3` | `sndmsk[4]` | |
| `$C0B8` | `insnum[4]` | start of the cleared area |
| `$C0BC` | `pitch[4]` | |
| `$C0C0` | `mtime[4]` | ticks to the next event |
| `$C0CC`, `$C0D0` | `freqla[4]`, `freqha[4]` | period |
| `$C0D4` | `vol[4]` | `instyp` high nibble |
| `$C0DF` | `envcnt[3]` | key-off counter |
| `$C0EB` | `dur[3]` | |
| `$C0F1/2` | `mentron` | measure, pulse 1–96 |
| `$C0F3`, `$C0F4` | `tempo`, `tfract` | |
| `$C0F7`, `$C0F8` | `stflag`, `tflag` | |
| `$C0F9` | `npt_clk` | frame counter |
| `$FF8A` | `sngpt0[4]` | sequence-list pointers |
| `$FF92` | `sndtmp` | |
| `$FF94`, `$FF96`, `$FF98` | `sngpnt`, `mslpnt`, `mespnt` | temporaries |
| `$FF9A`, `$FF9E`, `$FFA2` | `seqnum[4]`, `mesnum[4]`, `evtnum[4]` | positions |
| `$FFA6–$FFA9` | `seqi`, `mesi`, `evti`, `ieflag` | |
| `$FFAA` | `stereo` | |
| `$FFAB`, `$FFAC` | `synct0`, `synct1` | |

---

## 13. Notes for conversion

**Timing:**

- One tick = 256 / tempo frames. A MIDI converter can use one tick per MIDI tick and set the tempo from `tempos`; the metronome implies 24 ticks per beat.
- Events start at the running sum of *time*.
- `BASIC` notes (driver 3 in every song) end after duration − 1 ticks (none if 0, legato if ≥ time).
- Pluck notes have no note-off: use their decay (V/64 s or 2V/64 s), or end them at the next note.

**Pitch:**

- Note index 3 = C2 (MIDI 36), so MIDI = index + 33; A1–B1 (0–2) sound as A2–B2.
- Driver 3 (wave) sounds one octave lower.
- 63 is a rest.

**Volume:**

- the `instyp` high nibble;
- the wave channel uses only 3 levels (§4.2);
- all drums are short noise bursts (4 distinct sounds, §4.5).

**Loops and endings:**

- Home Alone songs 1–4 and 7 loop to the start (`sloop0`); 5 and 6 end.
- Frogger songs all end at the shortest driver.

**Locating songs in the ROM:** the song table is at `instyp` end − 8; walk it as in §2 (`tools\decomp.py`).

---

## 14. Files (`GBAudioLab\Frogger\Rebuild\`)

| File | Contents |
|---|---|
| `tools\imasm.py` | assembler for the source dialect |
| `tools\build_imagineering.py` | builds bank 2 for either game, compares it with the ROM, writes the `.bin` |
| `tools\decomp.py` | song walker and `.SQ1` writer (used for `s3/s4/s7.sq1`) |
| `tools\model.py`, `tools\verify_emu.py` | driver model and PyBoy check |
| `tools\sm83.py` | plain disassembler |
| `homealone_src\` | Home Alone variant files (§9) |
| `verify_emu.log` | output of the emulator check |
