# TOSE — Sound Driver (Hyper Lode Runner, Yoshi's Cookie, Crayon Shin-chan 4, Kirby's Block Ball, Legend of the River King, Bakuchou Retrieve Master, Sanrio Timenet Kako Hen, Gurander Musashi RV, Dragon Warrior Monsters, Hello Kitty no Beads Koubou, Legend of the River King 2, Metal Gear Solid, Marie no Atelier GB, Elie no Atelier GB, Tales of Phantasia: Narikiri Dungeon, GB Harobots)

Disassembly and documentation of the sound driver that TOSE used in these Game Boy games:

- *Hyper Lode Runner (JU) (V1.1) [!].gb* (**HLR**)
- *Yoshi's Cookie (U) [!].gb* (**YC**)
- *Crayon Shin-Chan 4 (J) [S].gb* (**CS4**)
- *Kirby's Block Ball (U) [S][!].gb* (**KBB**)
- *Legend of the River King GB (E) [C][!].gbc* (**LRK**, §10)
- *Bakuchou Retrieve Master (J) [S].gb* (**BRM**, §11)
- *Sanrio Timenet - Kako Hen (J) [C][!].gbc* (**STK**, §11)
- *Gurander Musashi RV (J) [S].gb* (**GMR**, §11)
- *Hello Kitty no Beads Koubou (J) [C][!].gbc* (**HKB**, §12)
- *Legend of the River King 2 (E) [C][!].gbc* (**LK2**, §12)
- *Metal Gear Solid (E) (M5) [C][!].gbc* (**MGS**, §12)
- *Marie no Atelier GB (J) [C][!].gbc* (**MAR**, §12.5)
- *Elie no Atelier GB (J) [C][!].gbc* (**ELI**, §12.5)
- *Tales of Phantasia - Narikiri Dungeon (J) [C][!].gbc* (**TOP**, §12.5)
- *Dragon Warrior Monsters (U) [C][!].gbc* (**DWM**, §13)
- *GB Harobots (J) [C][!].gbc* (**GBH**, §14)

Sections 1–9 describe the first four games. The later games extend the same driver and are described by their differences: §10 (LRK), §11 (BRM, STK, GMR), §12 (HKB, LK2, MGS, MAR, ELI, TOP), §13 (DWM). GB Harobots (§14) has a new driver built on the same data format.

The first four have the same design. The driver code and its tables sit in ROM0. The sound data (a table of 4-byte headers and the streams) sits in one ROM bank. HLR is a 32 KB ROM without an MBC.

- **6 slots, not channels.** A sound header names a slot (0–5) and a channel (0–3). Every frame the slots run in order 0 → 5. The first running slot on a channel *claims* it: lower slots on the same channel keep running, but write nothing. In YC, CS4 and KBB the music uses slots 2–5 and sound effects slots 0–1. HLR's music uses slots 0–3.
- **One sound = one slot.** A song is several consecutive sound ids, started together with `SoundPlay4` (or 3, 2), one id per channel.
- **Streams of 2-byte events**, addressed by a step number (event index). A 4-byte header (steps 0–1) sets the speed, duty, volume and sweep (or wave).
- **Notes** are a byte (octave in the high nibble, semitone in the low nibble) and a length in ticks. Versions 2 and 3 compute the period from a 12-entry table shifted right by the octave. HLR reads a full 6-octave period table.
- **Speed**: one tick every *speed* + 1 frames. KBB uses a fractional speed instead: 16 − *speed* ticks per 16 frames.
- **Effects:** vibrato (8 shapes, 16 steps, on the period low byte only), volume slides, 9–10 **soft envelope** shapes (volume curves over a length in frames), duty, sweep, panning, master volume, loops with two counters, jumps, a loop mark.
- **Wave channel:** HLR has one wave, set once. YC and CS4 have 4 waves, KBB 9, chosen in the header (KBB also with a command). In versions 2 and 3 the wave channel has a decay length instead of a duty.

The four builds are three versions of the driver:

- **Version 1 (HLR)** is the oldest form. It has 21-byte slots, 8-bit steps, a linear period table and RAM copies of its tables. There is no vibrato delay, no wave choice and no `wait` command.
- **Version 2 (YC)** has 25-byte slots, 16-bit steps, octave-shifted periods, an alternate period table (+½ semitone), vibrato delay, 4 waves, and the `wait` and `alt_table` commands.
- **Version 2b (CS4)** is version 2 plus bank switching for the sound table, a music pause flag and a claim check on every volume write. Its `SoundInit` has lost its `ret` (§3.8).
- **Version 3 (KBB)** is version 2 with a fractional speed, 9 waves and a wave command. It writes NRx2 only when the value changes, and its rests silence the channel through NRx2 instead of NR51. Its sound data is in three banks.
- **Version 3b (LRK)** is KBB in a banked jump table, with a music pause, `SetSync` (speed changes at a common note boundary), 12 waves and a wave reload at notes (§10).
- **Version 4 (BRM), 4s (STK), 4g (GMR)** add a bank per sound, numbered loop marks, branch variables with jump tables (one of them set by the game, used by STK for song variants), two envelope tables and 27 waves (§11).
- **Version 4h (HKB), 4r (LK2)** clear the length bits after each trigger and take unused channels out of NR51; **4m (MGS)** adds 16-bit sound ids, 28-byte slots and an echo command (§12).
- **Version 4a (MAR, ELI), 4t (TOP)** build on 4m: 8-bit ids again, 32-byte slots, calls to a part of the stream, a choice of wave tables. Marie and Elie also play PCM voices through NR50 (§12.5–§12.8).
- **Version 3d (DWM)** is River King's driver with banked sounds and 16-bit jumps (§13).
- **Version 5 (GBH)** is a new design: 8 slots (a music and a sound effect slot per channel), events read by address, subroutine calls, a tempo with exact remainders, and shadow registers written one frame later (§14).

| | Hyper Lode Runner | Yoshi's Cookie | Crayon Shin-chan 4 | Kirby's Block Ball |
|---|---|---|---|---|
| ROM | 32 KB, no MBC | 128 KB, MBC1 | 128 KB, MBC1 | 512 KB, MBC1 + RAM + battery |
| Version | 1 | 2 | 2b | 3 |
| Driver code and tables | `$3DCF–$43DC` (runs past `$4000`) | `$2E15–$35D2` | `$0F0D–$1702` | `$3507–$3DAC` |
| Sound table | `$43DD` | bank 3, `$4001` | bank 7, `$6201` | banks `$11`, `$12`, `$13`, `$4001` each |
| Sound ids | 45 | 133 | 105 | 174, 174, 168 |
| Last byte of sound data | `$4B55` | `$678B` | `$7EF2` | `$7807`, `$7849`, `$76B2` |
| RAM | `$DD00–$DD86`, `$DA00–$DC0F`, HRAM `$FFE8–$FFFC` | `$DD00–$DD9E`, HRAM `$FFE6–$FFFE` | `$DD00–$DD9F`, HRAM `$FFE6–$FFFE` | `$DD00–$DD9E`, HRAM `$FFE6–$FFFE` |
| Disassembly | `rgbds\HLR_sound.asm` | `rgbds\YC_sound.asm` | `rgbds\CS4_sound.asm` | `rgbds\KBB_sound.asm` |
| Rebuild | **byte-identical**, 3,463 bytes | **byte-identical**, 12,105 bytes | **byte-identical**, 9,448 bytes | **byte-identical**, 44,968 bytes |

| | Legend of the River King | Bakuchou Retrieve Master | Sanrio Timenet Kako Hen | Gurander Musashi RV |
|---|---|---|---|---|
| ROM | 1 MB, MBC5, GBC | 512 KB, MBC1 | 1 MB, MBC5, GBC | 512 KB, MBC1 |
| Version | 3b | 4 | 4s | 4g |
| Driver code and tables | bank `$18`, `$4000–$49A8` | `$31DC–$3F0E` | `$278D–$3476`, `$3F6E–$3F7F` | `$222A–$2CEC` |
| Sound data (sound tables at `$4001`, except LRK) | bank `$18`, `$49A9–$7F84` | banks `$16`, `$17` | banks `$0C`, `$09`, `$0B`, `$0A` | banks `$17`, `$18` |
| Sound ids | 88 | 111 | 232 | 113 |
| Disassembly | `rgbds\LRK_sound.asm` | `rgbds\BRM_sound.asm` | `rgbds\STK_sound.asm` | `rgbds\GMR_sound.asm` |
| Rebuild | **byte-identical**, 16,261 bytes | **byte-identical**, 30,914 bytes | **byte-identical**, 67,244 bytes | **byte-identical**, 29,848 bytes |

| | Dragon Warrior Monsters | Hello Kitty no Beads Koubou | Legend of the River King 2 | Metal Gear Solid | GB Harobots |
|---|---|---|---|---|---|
| ROM | 2 MB, MBC5, GBC | 1 MB, MBC5, GBC | 1 MB, MBC5, GBC | 4 MB, MBC5, GBC | 2 MB, MBC5, GBC |
| Version | 3d | 4h | 4r | 4m | 5 |
| Driver code and tables | `$316E–$3C24` | `$0A31–$15B5`, `$3114–$3124` | `$2D18–$3A97` | `$1CC8–$2C05` | `$2D51–$3E40` |
| Sound data | banks `$1C`–`$1E` | banks `$05`–`$08` | banks `$1D`, `$1E` | 8 banks, 9 tables | banks `$10`–`$16`, 8 tables |
| Sound ids | 162 | 228 | 179 | 549 (16-bit ids up to 1035) | 288 |
| Disassembly | `rgbds\DWM_sound.asm` | `rgbds\HKB_sound.asm` | `rgbds\LK2_sound.asm` | `rgbds\MGS_sound.asm` | `rgbds\GBH_sound.asm` |
| Rebuild | **byte-identical**, 39,934 bytes | **byte-identical**, 62,033 bytes | **byte-identical**, 31,407 bytes | **byte-identical**, 104,118 bytes | **byte-identical**, 103,320 bytes |

| | Marie no Atelier GB | Elie no Atelier GB | Tales of Phantasia: Narikiri Dungeon |
|---|---|---|---|
| ROM | 2 MB, MBC5, GBC | 2 MB, MBC5, GBC | 2 MB, MBC5, GBC |
| Version | 4a | 4a | 4t |
| Driver code and tables | `$1E93–$2CC1` | `$1E93–$2CC1` | `$1652–$23BA` |
| Sound data | banks `$14`–`$1B` | banks `$14`–`$1B` | banks `$0F`–`$15` |
| Sound ids | 206, and 32 PCM voices | 206, and 32 PCM voices | 228 |
| Disassembly | `rgbds\MAR_sound.asm` | `rgbds\ELI_sound.asm` | `rgbds\TOP_sound.asm` |
| Rebuild | **byte-identical**, 278,489 bytes | **byte-identical**, 286,774 bytes | **byte-identical**, 110,144 bytes |

Each file includes `rgbds\tose_sound.inc` (registers, note names, data macros) and its own `rgbds\<game>_ram.inc` (RAM symbols). Build with RGBDS 0.9.1 (no warnings with `-Wall`); HLR links with `-t` (32 KB ROM):

```
rgbasm -Wall -o YC.o YC_sound.asm
rgblink -o YC.gb YC.o
python tools\build.py YC          (from the folder with the ROMs: assembles, links, compares)
```

`python tools\run_all.py` regenerates, builds and compares all sixteen, then runs the emulator checks (§15).

The linked file contains only the driver and the sound data; everything else is filler. (MAR and ELI take their PCM voices from the ROM with `INCBIN`, so their ROMs must be in the folder above `rgbds`.) The driver code uses no macros. RAM fields are named (`hStepLo`, `wNR51` …) and register offsets are written as `LOW(rNRxx)`. Sound data is written with macros (§2.9).

## Summary

- **Timing.** `SoundUpdate` runs once per frame, from the VBlank interrupt (§1.3).
  - A slot advances one **tick** every *speed* + 1 frames (KBB: 16 − *speed* ticks per 16 frames).
  - Note lengths are in ticks. In YC, CS4 and KBB most streams use speed 0, so one tick is one frame (59.73 per second); HLR mostly uses speeds 1–8.
- **Pitch.** C2 is octave 0, semitone 0 (65.4 Hz). In versions 2 and 3, period = 2048 − (*T*[semitone] >> octave). The wave channel sounds one octave lower. YC, CS4 and KBB have an alternate table about +49 cents higher (§2.4).
- **Volume.** The header and `volume` set NRx2 (volume and hardware envelope). The music has no separate track volume.
  - A **soft envelope** (`envelope n, len`) replaces the hardware envelope with a shape over *len* frames. It is only taken when the NRx2 envelope bits are 0.
  - A **volume slide** (`vol_up`, `vol_down`) steps the volume every few ticks.
- **Rests.** Versions 1 and 2 take the channel out of NR51; the channel keeps playing unheard. Version 3 writes NRx2 = `$08` instead.
- **Priority.** A higher slot that is running claims its channel. The lower slot keeps advancing but writes nothing (with exceptions in YC and KBB, §3.8). When the higher slot stops, the lower slot is heard again from its next write.
- **Quirks** (§3.8):
  - CS4's `SoundInit` has no `ret` and starts sounds `$FF`, 0, 1 and 2.
  - KBB's `volume` command writes NRx2 = `$08` instead of the volume (also in LRK and version 4).
  - LRK, DWM and version 4 play the first wave note after a wave change at a wrong period (§10.2).
  - YC writes volume slides and `volume` over a sound effect.
  - Soft envelope lengths of 128 or more give a wrong curve.
- **Verified** against the original ROMs in PyBoy (§15). A Python model of this document reproduces **every sound register write**:
  - every sound, 3,000 updates each;
  - 40 random scenarios per game;
  - synthetic test sounds for every command;
  - about 6.7 million writes in total for the first four games, 0 differences; for the later games see §15.

---

## 1. Interface

### 1.1 Entry points

| Routine | HLR | YC | CS4 | KBB | |
|---|---|---|---|---|---|
| `SoundSetup` | `$3DCF` | – | – | – | wave RAM and RAM tables (§1.2), once at power-on |
| `SoundInit` | `$3E17` | `$2E15` | `$0F0D` | `$3507` | sound on, all slots stopped |
| `SoundPlay4` | `$3E42` | `$2E38` | `$0F32` | `$352A` | starts sounds a … a+3 |
| `SoundPlay3` | `$3E45` | `$2E3B` | `$0F35` | `$352D` | starts sounds a … a+2 |
| `SoundPlay2` | `$3E48` | `$2E3E` | `$0F38` | `$3530` | starts sounds a, a+1 |
| `SoundPlay` | `$3E4B` | `$2E41` | `$0F3B` | `$3533` | starts sound a; returns a + 1 |
| `SoundUpdate` | `$3E78` | `$2E96` | `$0F9D` | `$3592` | one frame (§3.1) |
| `SoundEnable`, `SoundDisable` | `$3E34`, `$3E3B` | – | – | – | set / clear bit 7 of the game variable `$FFAE` (the driver never reads it) |

`SoundPlay4/3/2` are three `call SoundPlay` in a row that fall into `SoundPlay`. Because `SoundPlay` returns a + 1, they start consecutive ids.

The sound data must be mapped when `SoundPlay` and `SoundUpdate` run. CS4 is the exception: its `SoundPlay` maps bank 7 itself and restores the bank afterwards (it reads the current bank number from `$4000`, which every bank of the game holds).

### 1.2 SoundInit and SoundSetup

`SoundInit`:

1. NR52 = `$80`, NR51 = 0, shadow `wNR51` = 0, NR50 = `$77`.
2. Each slot is marked stopped: step = `$FF` (HLR) or `$FFFF`.
3. Then, depending on the game:
   - HLR sets bit 7 of `$FFAE` (`SoundEnable`).
   - CS4 sets `wMusicOn` = `$80`, then runs on into `SoundPlay4` with a = `$FF` (§3.8).

Nothing else is cleared; a sound sets the fields it needs when it starts (§3.2).

**`SoundSetup` (HLR only)** copies a 16-byte wave to wave RAM with the game's `rst $30` helper. Then it expands 264 bytes of tables into RAM:

- 200 bytes, two nibbles each, become `wVolTable` (`$DA00`, 256 bytes) and `wEnvTable` (`$DB00`, 144 bytes). Each nibble is stored as a byte with the value in the high nibble.
- 64 bytes become `wVibTable` (`$DB90`, 128 signed bytes).

The volume and vibrato tables are identical to the ROM tables of the later versions. The envelope table has levels only, without the flag bits, and shapes 8 and 9 differ (§2.6). The HLR wave is `00 01 12 35 8A CD EE FF FF FE ED CA 85 32 11 00`, the same as wave 0 of YC and CS4.

### 1.3 Callers

| | SoundUpdate | SoundPlay | Init | Measured (3,000 frames of title and demo) |
|---|---|---|---|---|
| HLR | `$0204` in the VBlank handler (`call $3B66`, which calls `SoundUpdate` first) | `SoundPlay` directly; songs with `SoundPlay4/3/2` (for example ids 22–24 with `SoundPlay3`) | `$0187`, `$1423`, `$34BF`, `$3851` | 1 update in 94 % of the frames, 0 in the rest |
| YC | VBlank handler `$0252`: at `$0279` with bank 3 mapped; when VBlank interrupts a lagging VBlank handler, at `$02BB` | wrappers `$0A46`, `$0A58`, `$0A6A`, `$0A7C` (Play, Play2, Play3, Play4; id in b) map bank 3 | `$01AF` and others | 96 % one update, 4 % none |
| CS4 | `$0209` and `$0239` (VBlank, same nesting scheme) with bank 7 mapped | `$0F3B` directly (banked itself) | before every song (so every song start also starts sounds `$FF`, 0, 1, 2) | 95 % one, 0.1 % two, rest none |
| KBB | `$066F` (bank mapped by `$1345`) | wrappers `$135E` (Play), `$136E` (Play2), `$137E` (Play3), `$138E` (Play4: ids `$C0`+ have bit 7 cleared) | `$0169` and others | 94 % one, 6 % none |

**KBB banks.** The routine at `$1345` maps the sound bank from the game byte `$C220`:

- below `$54`: bank `$13`;
- below `$80`: bank `$11`;
- otherwise: bank `$12`.

The three banks use the same id numbers. The sound effects are mostly the same, but each bank holds the full data only for its own songs. The other song ids in a bank are 1-event stubs (§7.1).

---

## 2. Data format

### 2.1 Sound table

`SoundTable` has one 4-byte header per id:

```
db slot * SLOT_SIZE, channel     ; SLOT_SIZE = 21 (HLR) or 25
dw stream
```

- The **slot** is the first byte divided by the slot size (0–5). It decides the priority (§3.3).
- The **channel** byte (0–3) is copied to `hChan`. Bits 4–7 of `hChan` later hold the vibrato settings.
- Several ids may share a stream; CS4 ids 24–27 point the same stream at four channels.

`SoundPlay(a)`:

1. In versions 2 and 3, if the slot is running (step low byte ≠ `$FF`), its old channel is taken out of `wNR51`. HLR does not do this.
2. Step = 0, then the channel byte and the stream pointer are stored.
3. KBB also sets `hSweep` = `$FF`. This tells the wave channel to take the wave number from the header (§4.6).

The slot starts at the next `SoundUpdate`. Any sound already in that slot is simply replaced.

### 2.2 Streams

```
header speed, b1, b2, b3          ; steps 0 and 1
events, 2 bytes each               ; step 2, 3, ...
```

**Header** (read when the step is 0, §3.2):

| Byte | Tone channels 0, 1, noise 3 | Wave channel 2 |
|---|---|---|
| 0 | low nibble: **speed** (high nibble ignored; YC and KBB have values there) | the same |
| 1 | bits 0–1: **duty** → NRx1 bits 6–7 | HLR: **sound length** (NR31 = −*b1*, length enabled); YC, CS4, KBB: **decay length** in frames (§4.6) |
| 2 | **NRx2 with the nibbles swapped**: low nibble = volume, high nibble = envelope | NR32 swapped: `$02` = 100 %, `$04` = 50 %, `$06` = 25 % |
| 3 | **NR10** value (written to NR10 at each note of channel 0; ignored on 1 and 3) | HLR: unused; YC, CS4: wave number & 3; KBB: wave number (§4.6) |

**Steps.** The header is steps 0–1 and the first event is step 2. The step is a byte in HLR and a word in the other games. Jumps give a step number; KBB has streams of up to 257 steps.

**End.** A stream ends with `$FF` (one byte) or with an endless jump. The next stream may follow directly after the jump.

### 2.3 Events

The reading of a slot goes on until a **note**, a **rest**, `wait` or the end (marked ■).

| Bytes | Macro | Meaning |
|---|---|---|
| `$00–$9F` *len* | `note C_4, len` / `noise n, len` / `rest len` | note, noise or rest of *len* ticks (0 = 256) ■ (§2.4, §2.5) |
| `$A0` *x* | `volume v, e` | `hVolume` = *x* with the nibbles swapped (NRx2 = *v* << 4 \| *e*). HLR: used from the next note. YC: written now (NRx2 + retrigger). CS4: written now unless the channel is claimed. KBB: writes NRx2 = `$08` instead, unless claimed (§3.8) |
| `$A1` *x* | `sweep x` / `wave n` | `hSweep` = *x*: the NR10 value of channel 0. KBB, wave channel: loads wave *x* now (§4.6) |
| `$A2` *x* | `duty d` / `wave_len n` / `decay n` | tone channels: duty = *x* & 3. Wave channel: HLR sound length, others decay length |
| `$A3` *x* | `vibrato s, d` / `vibrato_off` | bit 7 set: vibrato off. Otherwise vibrato on with shape (*x* >> 4) & 7 and, except in HLR, a delay of (*x* & 15) × 2 ticks (§4.4) |
| `$A5` *x* | `pan x` / `pan_swap` | `hPan` = NR51 bits for this channel; `$01` swaps the left and right nibbles |
| `$A6` *x* | `master x` | NR50 = *x* now (never used) |
| `$A7` *x* | `wait n` | versions 2 and 3: duration = *x* ticks, no new note ■. HLR: ignored |
| `$AE` *x* | `alt_table x` | versions 2 and 3: bit 4 of *x* selects the alternate period table. YC and CS4 can only set it; KBB sets and clears it. HLR: ignored |
| `$AF` *x* | `speed n` | speed = *x* & 15. HLR, YC and CS4 also reload the speed counter (never used) |
| `$A4`, `$A8–$AD` | `cmd_x` | argument skipped. `$A4` appears in CS4 and KBB data |
| `$B0` `$00` | `jump_mark` | jump to the loop mark |
| `$B0` *s* | `jump .label` | jump to step *s* (1–255) |
| `$Bn` `$00` | `loop_mark n` | counter 1: jump to the loop mark *n* times (the part plays *n* + 1 times) |
| `$Bn` *s* | `loop n, .label` | counter 2: jump to step *s* *n* times |
| `$Cn` *len* | `envelope n, len` | soft envelope shape *n* over *len* frames; `$C0` = off. Only when the volume's envelope bits are 0, never on the wave channel (§4.3) |
| `$Dn` *p* | `vol_up n, p` | volume + 1 every *p* ticks, *n* times (§4.2) |
| `$En` *p* | `vol_down n, p` | volume − 1 every *p* ticks, *n* times |
| `$FD` *x* | `mark` | loop mark = the next step (argument ignored, normally `$FE`) |
| `$FF` | `snd_end` | end: step = `$FF` / `$FFFF`, channel out of NR51 ■ |
| `$F0–$FE` other | `snd_nop` (`$FE $FE`), `cmd_x` | ignored |

**Loops.** A counter is loaded with *n* when it is 0 (it goes below 0 on the first pass). It counts down on later passes and is 0 again when the loop is done.

- Counter 1 is for the loop mark, counter 2 for loops to a step. A loop to the mark can therefore contain a loop to a step.
- Every `mark` replaces the loop mark.
- A jump target is a step number below 256. Only the loop mark can reach further steps (KBB).

### 2.4 Notes and pitch

The low nibble of the note byte is the semitone (0–11, C to B) and the high nibble the octave. Octave 0 starts at C2 (65.4 Hz). `$xC–$xF` are rests (§2.5).

**Versions 2 and 3:**

period = `$800` − (*T*[semitone] >> octave)

*T* is 2048 minus the octave-0 period (`$7D4` for C … `$426` for B). The 12 values are within 2.2 cents of equal temperament (G♯ is the worst).

- With `alt_table` (`hSpeed` bit 4), the second 12 values are used, about +49 cents higher (+48 to +50). That is a quarter tone up.
- Octaves 0–5 are the normal range (C2–B7). The data stays within it.

**HLR** reads period = `PeriodTable[byte]`. The table has 6 rows of 16 words: 12 notes and 4 zeros.

- Row 0 equals the later table. The other rows are rounded values that differ from the later shifted values by up to 2.
- The index is (byte × 2) & 255. Bytes `$80` and above wrap around, and bytes `$60–$7F` read past the table into the volume data (`note_x`, not used).

**The wave channel** sounds one octave lower than the pulse channels for the same period.

**Note on.** A note writes the period and triggers the channel (§4.1). There is no legato: every note retriggers.

### 2.5 Rests and noise

**Rests.** On channels 0–2 the semitone nibbles `$C–$F` are rests; the data uses `$1F`.

- Versions 1 and 2 take the channel out of NR51 (`ChannelOff`). The channel keeps running at its last settings and is heard again at the next note.
- Version 3 (KBB):
  - `hFreqLo` = 0 and `hFreqHi` = `$80` mark the rest.
  - Tone channels: NRx2 = `$08` (silent, DAC on), NRx4 = `$80`.
  - Wave channel: NR30 = 0.
  - The channel stays in NR51. While the rest lasts, every frame rewrites NRx2 = `$08` if it changed (§4.3).

**Noise (channel 3).**

| | HLR | YC, CS4, KBB |
|---|---|---|
| `$00–$07` | NR43 = `$10` + *n* | NR43 = `NoiseTable[n]` |
| `$08–$0F` | NR43 = `$60` + (*n* & 7) | NR43 = `NoiseTable[n]` |
| `$10–$9F` | rest | `$1F` rest; any other byte is the NR43 value itself (`noise_raw`) |

`NoiseTable` = `00 01 11 12 14 23 07 15 17 32 33 60 61 45 53 62` (same in the three games). NR44 = `$80` (trigger, no length).

### 2.6 Tables

| Table | HLR | YC | CS4 | KBB | |
|---|---|---|---|---|---|
| `PeriodTable` | `$4215` (6 × 16 words) | `$3393` | `$14C3` | `$3B5D` | 24 words: normal and alternate *T* values |
| `WaveTable` | (one wave) | `$2FA5` | `$10D0` | `$36AB` | 4 / 4 / 9 waves of 16 bytes |
| `NoiseTable` | – | `$3157` | `$1282` | `$38EA` | 16 NR43 values |
| `EnvTable` | `wEnvTable` | `$33C3` | `$14F3` | `$3B8D` | shape 1 first, 16 bytes per shape: 9 / 9 / 9 / 10 shapes |
| `VolTable` | `wVolTable` | `$3453` | `$1583` | `$3C2D` | 16 × 16: `VolTable[L][V]` = round(*L* × *V* / 15) << 4 |
| `VibTable` | `wVibTable` | `$3553` | `$1683` | `$3D2D` | 8 shapes × 16 signed offsets |

**Waves** (YC and CS4): 0 = `00 01 12 35 8A CD EE FF FF FE ED CA 85 32 11 00` (sine-like), 1 = triangle, 2 = square, 3 = falling saw. KBB has 9 different waves.

**Vibrato shapes** (offsets added to the period low byte):

| Shape | Offsets |
|---|---|
| 0 | 0 0 1 1 0 0 −1 −1, twice |
| 1 | 0 0 0 0 1 1 1 1 0 0 0 0 −1 −1 −1 −1 |
| 2 | 0 1 2 1 0 −1 −2 −1, twice |
| 3 | 0 0 1 1 2 2 1 1 0 0 −1 −1 −2 −2 −1 −1 |
| 4–7 | constant −1, −2, +1, +2 (a detune) |

**Soft envelope shapes.** Each byte has a level *L* in the high nibble and flags in the low nibble (§4.3). The levels of the 16 steps are:

| Shape | YC, CS4 | HLR, where different | KBB, where different |
|---|---|---|---|
| 1 | F E D … 1 0: linear fade-out | | |
| 2 | 0 1 2 … F: fade-in | | |
| 3 | F E D C B A 9 8, 8 9 A B C D E F: dip | | F D B 9 7 7 7 7 7 8 8 9 A A A A |
| 4 | 8 … F, then F … 8: swell | | (flags only) |
| 5 | F D B 9 7 5 3 1, E C A 8 6 4 2 0: two fast fades | | (flags only) |
| 6 | F E D C C D E D C A 8 6 4 2 1 0 | | F D B 9 7 5 3 1, E C A 8 6 4 2 0 |
| 7 | F D B 9 A B 9 7 6 5 4 3 2 1 1 0 | | F D B 9 6 4 2, then 0 |
| 8 | 5 (7 times) 6 6 7 8 A C F B 8: crescendo | 4 (7 times) 6 6 7 8 A C F B 8 | E F E D D C C B B A A 9 9 8 8 7 |
| 9 | F F A 8 F F A 8 7 7 7 6 6 6 5 5: two accents, then decay | F F A 8 F F A 8 7 7 6 6 5 5 4 2 | C E D D C C B B A A 9 9 8 8 8 7 |
| 10 | – | – | 8 9 A B C D E F F F F F F F F F |

### 2.7 Volume, envelope and duty

- `hVolume` is the NRx2 value: volume in the high nibble, hardware envelope in the low nibble.
- The header and `volume` take it with the nibbles swapped, so in the data the **low** nibble is the volume.
- Duty (`hSpeed` bits 6–7) is written to NRx1 at each note of channels 0 and 1. The length bits are 0, or 63 in KBB. The length counter is never enabled, except on HLR's wave channel.

### 2.8 Panning

- `hPan` is NR51 bits; `$FF` is set when a stream starts.
- At each note (and at `wait`), the bits of this channel in `wNR51` are replaced by those in `hPan`: `wNR51` = (`wNR51` & ~*bits*) | (`hPan` & *bits*).
- `wNR51` is written to NR51 at the end of every update.
- `pan_swap` swaps the nibbles of `hPan`.

### 2.9 Macros (`tose_sound.inc`)

**Notes and events:**

- `note C_4, len` with names `C_2`–`B_11` (octave nibble + 2); the data uses `C_2`–`B_7`;
- `note_x byte, len`, `rest len`, `rest_x byte, len`, `noise n, len`, `noise_raw x, len`;
- `volume v, e`, `sweep x`, `wave n`, `duty d`, `wave_len n`, `decay n`, `vibrato shape, delay`, `vibrato_off`, `pan x`, `pan_swap`, `master x`, `wait n`, `alt_table x`, `speed n`, `cmd_x b, x`;
- `jump .label`, `jump_mark`, `loop n, .label`, `loop_mark n`, `jump_step s`, `loop_step n, s`;
- `envelope n, len`, `vol_up n, p`, `vol_down n, p`, `mark`, `snd_nop`, `snd_end`.

**Headers:** `sound slot, channel, stream`; `stream` (sets the base for step labels); `header speed, b1, b2, b3`.

**Version 4** (§11.3, §11.4): `mark m`, `repeat n, m`, `goto_mark m`, `set_count m, c` (GMR), `vibrato_off4`, `env_table x`, `branch_set x`, `branch_inc`, `branch_dec`, `branch_jump`, `branch_game`, `branch_to .sN` (a table entry), `branch_step s`, `snd_end x`. Data not reached from any sound start (for every branch value) is marked `; not reached`.

**Version 3d** (§13): `jump_long .label`, `loop_long n, .label`, `loop_mark2 n, x`, `jump_mark_x x`. **Version 4m** (§12.3): `echo n, f`, `echo_off`, `branch_game_inc`, `branch_game_dec`, `branch_game_set x`. **Versions 4a, 4t** (§12.6): `call_part n, .sN`, `part_ret`. **Version 5** (§14.3): `sound5 info, channel, stream`, `wave5 n`, `detune x`, `random_pitch x`, `call_sub n, .label`, `sub_ret`, `wave_poke x`, `fade n`, `tempo x`, `env_attack n`, `env_decay n`, `vib_delay n`, `vib_depth n`, `vib_rate n`; labels `.aXXXX` mark the parts called by `call_sub`.

**Labels in the generated files:**

- `SndNNN` is the stream of id *NNN* (the first id that uses it). KBB's are prefixed `B11_`, `B12_`, `B13_`.
- `.sN` is step *N* of the stream, used as a jump target.
- Gaps between streams would be marked `unreferenced` (there are none).

---

## 3. Sequencer

### 3.1 One update (`SoundUpdate`)

1. `wFrame` + 1 (the vibrato phase), `wClaimed` = 0.
2. For slots 0 to 5:
   1. Copy the slot to the HRAM work area. Compute the channel, its register offset (channel × 5) and its NR51 bits (`$11` << channel).
   2. **CS4:** if `wMusicOn` bit 7 is clear, slots 2–5 do not run. Their channel is taken out of `wNR51` if no higher slot holds it (§6.3).
   3. Step 0: **start** the slot (§3.2). Step `$FF` / `$FFFF`: **stopped**, the slot is skipped and does not claim its channel.
   4. Otherwise: vibrato (§4.4) and soft envelope (§4.3), every frame. Envelope position + 1, up to the envelope length.
   5. **Speed:**
      - HLR, YC, CS4: the speed counter − 1. Below 0, it is reloaded with the speed and this frame is a **tick**.
      - KBB: the accumulator += speed. A carry out of 16 means no tick in this frame.
   6. **On a tick:**
      1. volume slide (§4.2);
      2. vibrato delay − 1 (not HLR);
      3. duration − 1. At 0, the vibrato delay restarts and the slot **reads events** (§2.3).
   7. The channel is **claimed** (`wClaimed` |= its NR51 bits) and the work area is written back.
3. NR51 = `wNR51`.

### 3.2 Starting a slot

When its step is 0, the slot reads the header:

- speed (and in KBB the accumulator = 0, in the others the speed counter = speed);
- duty or the wave values, and the volume;
- NR10 byte, or the wave load (§4.6).

Then:

- both loop counters, the soft envelope and the volume slide are cleared;
- `hPan` = `$FF`;
- step = 2, and events are read at once.

The first note therefore sounds in the update after `SoundPlay`.

**Fields kept from the previous sound in the slot:** vibrato (`hChan` bits 4–7 come from the channel byte, so it is off), vibrato delay, loop mark, period, envelope length (except on the wave channel), slide period.

### 3.3 Slots and priority

- Each update runs slot 0 first. A running slot marks its channel in `wClaimed`.
- A lower slot on a claimed channel still advances (its timing stays right). Its writes are dropped: `CheckClaimed` makes the writing routine return to its caller's caller.
- Dropped writes: the note's register writes, rest, end, vibrato, soft envelope, and (CS4 and KBB) the `volume` write.
- When the higher slot stops (`snd_end`), the lower slot's channel has whatever the sound effect left.
  - Versions 1 and 2: the lower slot's channel may also still be out of NR51.
  - The music is heard again at its next note, which writes everything (period, duty, volume, pan).

**Not dropped:**

- the volume slide's NRx2 write (YC, KBB) and YC's `volume` write (§3.8);
- the NR50 write of `master`;
- KBB's NR30 = 0 of the `wave` command.

**Slot use in the data:**

- YC, CS4, KBB: songs on slots 2–5, sound effects on slots 0–1. A sound effect on channel 0 or 1 claims the channel from the music.
- HLR: songs on slots 0–3, sound effects on slots 1, 4 and 5. HLR sound effects on slots 4 and 5 are therefore only heard when no music holds their channel. A sound effect on slot 0 or 1 replaces that part of the song (the song's stream for that slot is gone).

### 3.4 Durations and ticks

- A note, rest or `wait` sets the duration; the slot reads again when it has counted down to 0 (0 = 256 ticks).
- Ticks per second = 59.73 / (*speed* + 1) (KBB: 59.73 × (16 − *speed*) / 16).
- Most streams use speed 0; HLR uses 1–8 for most streams.
- The YC header byte 0 has high nibbles `$1`–`$9`, which the driver ignores.

### 3.5 Starting and stopping

- `snd_end`: step = `$FF` (`$FFFF`), channel out of NR51 (unless claimed). The registers are not silenced: a pulse note keeps its hardware envelope.
- `SoundPlay` on a running slot restarts it at the next update. Versions 2 and 3 first take the old channel out of `wNR51`.
- There is no "stop all"; the games use `SoundInit` or empty streams (YC sounds 0–3, CS4 24–27, KBB stubs).

### 3.6 Reading events: details

- The step is incremented before an event is read. `mark` therefore marks the event after it.
- A loop or jump continues reading at the new step in the same read.
- A loop whose counter has just run out goes on with the event after it.
- The reading never stops on its own: a loop of commands without a note would hang the game.

### 3.7 Version 1 specifics (HLR)

- Step = 8 bits: a stream of 256 steps would wrap to the header (the longest HLR stream has 88).
- `volume` only stores the value; it is written at the next note.
- No `wait`, `alt_table`, vibrato delay, wave choice or noise table.
- The wave channel note does NR30 = 0, then `$80`, NR31 = −length, NR34 = trigger + length enable.
- The soft envelope writes NRx2 and retriggers **every frame** (§4.3).

### 3.8 Quirks and bugs

- **CS4 `SoundInit` has no `ret`.** After marking the slots stopped it runs on into `SoundPlay4` with a = `$FF`, starting sounds `$FF`, 0, 1 and 2.
  - Header `$FF` lies in the stream data (`$65FD`: slot offset `$10`, channel `$29`, pointer `$2718`). Its slot offset is not a slot boundary, so it writes into slot 0 (bytes 16–19) and slot 1 (byte 14). Both slots are stopped, so nothing is heard.
  - Sounds 0–2 start the first three parts of song 0–3 on slots 2–4.
  - The game calls `SoundInit` right before each song, so these slots are replaced in the same frame.
- **KBB `volume` writes `$08`.** The handler tests the claim with `a` and then writes NRx2 from `a`, which is 0 at that point. The written value is `$08`, silent with the DAC on.
  - The new volume is kept in `hVolume` and written at the next note (NRx2 differs, so it is written).
  - KBB uses `volume` 1,842 times, almost always right before a note, so it is rarely audible.
- **YC writes over sound effects.** The volume slide and `volume` write NRx2 and retrigger even when a higher slot holds the channel; the sound effect is cut by the music's retrigger.
  - CS4 moved the claim check into `WriteNRx2`, which fixes both.
  - KBB checks it for `volume` only; its volume slide still writes, but only when the value changes.
- **Soft envelope with length ≥ 128.** The fraction (§4.3) doubles the position in 8 bits. When 2 × position passes 255 the carry is lost, and the curve jumps back.
  - Lengths of 128 and more occur 7 times in YC, 3 in CS4 and 12 in KBB; YC's wave decay length 255 has the same problem.
- **KBB halving check.** `bit 1,h` / `ld a,b` / `jr z` is meant to skip halving a pace of 0. The `jr z` still tests the `bit` result, so the pace is always halved (0 stays 0).
- **KBB `wave`** writes NR30 = 0 before it checks the claim. A sound effect on the wave channel loses its sound until its next note.
- **KBB wave numbers** are used with the nibbles swapped (offset = swap(*n*)). *n* = `$20` (KBB data, 3 headers) reads 16 bytes from offset 2 of wave 0.
- **YC and CS4 `SoundPlay`** test only the step's low byte for "stopped", and `alt_table` can only be switched on.
- **HLR**: `SoundPlay` leaves the old channel in NR51, note bytes `$80`+ wrap the period index, and envelope shapes 10–15 would read `wVibTable`.

---

## 4. Output

### 4.1 Note on

After the claim check:

1. Envelope position = 0. Wave channel: NR30 = `$80` (HLR: 0, then `$80`).
2. **Volume** (`WriteVolume`):
   - wave: NR32 = `hVolume` (HLR also writes NR34 here);
   - with a soft envelope: the envelope value (§4.3);
   - otherwise: NRx2 = `hVolume` and NRx4 = `hFreqHi`. This retriggers with the old period high byte. KBB writes NRx2 only if it differs (§4.5).
3. Channel 0: NR10 = `hSweep`.
4. NRx3 = period low. `hFreqLo` = period low, clamped to 2–253 (the vibrato base).
5. Channels 0, 1: NRx1 = duty (KBB: duty | 63).
6. **Wave channel:**
   - YC, CS4, KBB: NR31 = 0, then NR34 = period high, with the trigger only if channel 3 is off (NR52 bit 2).
   - HLR: NR31 = `hSweep`, NR34 = period high | `$C0`.
7. Other channels: NRx4 = period high | `$80`. `hFreqHi` = the NRx4 value.
8. Panning (§2.8).

### 4.2 Volume slide (every tick)

Only on channels 0, 1 and 3, and only if the rate is not 0 and the envelope bits of `hVolume` are 0:

1. The counter − 1; at 0 it is reloaded with the period *p*.
2. The rate counts towards 0.
3. The volume nibble goes up or down by one, unless it is already at 15 or 0.
4. NRx2 is written with a retrigger.

### 4.3 Soft envelope (every frame)

`envelope n, len` sets the shape (`hEnvShape` = *n* << 4) and `hEnvLen` = *len*. It is ignored on the wave channel and when `hVolume` has envelope bits. Shape 0 turns it off.

**Step 1: the fraction.** *f* = 16 × position / length, as 4 bits (0–15). It is computed by doubling the position 4 times in 8 bits, so it overflows for lengths ≥ 128 (§3.8). The position starts at 0 at each note and stops at the length.

**HLR:** NRx2 = `VolTable[EnvTable[n][f]][V]`, where *V* is the volume nibble. NRx2 and NRx4 (retrigger) are written every frame.

**YC, CS4, KBB:** *h* = `EnvTable[n][f]`. Its level *L* is the high nibble. The low nibble holds flags:

| Bit | Meaning |
|---|---|
| 0 | write the level now (if NRx2 is not already this value) |
| 1 | KBB: halve the hardware pace |
| 2 | no hardware pace |
| 3 | hardware envelope direction (up) |

**The hardware pace** (NRx2 bits 0–2) lets the hardware continue the fade between table steps:

- If bit 2 is set: pace 0.
- Otherwise, with *k* = *len* >> 4:
  - *k* = 0: pace 1;
  - otherwise, pace *k* if *V* ≥ 8, 2*k* if *V* ≥ 4, 4*k* if *V* ≥ 2;
  - a result of 8 or more, or *V* < 2, gives pace 0.
- KBB with bit 1: the pace is halved.

**The value written** is NRx2 = `VolTable[L][V]` | (*h* & 8) | pace. It is written with a retrigger:

- if bit 0 is set and NRx2 (read back from the register) is different;
- if bit 0 is clear and the direction bit of NRx2 differs from bit 3.

So a shape writes a new value only on its marked steps or when the direction changes; between them the hardware envelope does the fading. KBB writes through its compare (§4.5).

**Wave channel** (versions 2 and 3): the header's decay length works as the envelope length, without a shape. The level is ((*f* >> 1) + 2) << 4:

- 100 % for *f* < 4, 50 % for 4–7, 25 % for 8–11, mute from 12 on.
- It is written to NR32 (bits 5–6) when it is at least `hVolume`, i.e. not louder than the start level.

### 4.4 Vibrato (every frame)

Only if bit 7 of `hChan` is set, not on the noise channel, and (versions 2 and 3) the vibrato delay counter is 0:

NRx3 = `hFreqLo` + `VibTable[shape][wFrame & 15]`

- Only the low byte is written, without a trigger. The clamp to 2–253 keeps it from wrapping.
- The phase is the global frame counter, so all channels move together.
- It also runs on the wave channel (NR33).

**Delay.** The vibrato delay counter is reloaded with (*x* & 15) × 2 whenever the slot reads events, and counts down every tick. With a delay, every note starts without vibrato.

**Depth.** The offset is in period units, so the depth in cents depends on the pitch: ±1 is about 3.5 cents at C4 and 14 cents at C6. Shapes 4–7 are a constant detune of the same size.

### 4.5 Register writes and KBB's compare

- All channel writes go through `WriteReg` (`[$FF00 + channel × 5 + c] = a`).
- `WriteNRx2` writes NRx2, then NRx4 = `hFreqHi` (retrigger).
- KBB's `WriteNRx2`:
  - turns a value with envelope bits 0 into value | 8 (DAC stays on);
  - reads NRx2 back, and does nothing if it is the same.
  - NR32 reads back with the unused bits set (`| $9F`), so on the wave channel the compare never matches and KBB rewrites NR32 = `$08` + NR34 every frame during a wave rest.

### 4.6 Wave channel

**Start of a stream:**

- **HLR:** the wave from `SoundSetup` is never changed.
- **YC, CS4:** NR30 = 0, then wave *b3* & 3 is copied to wave RAM.
- **KBB:** NR30 = 0; if `hSweep` = `$FF` (set by `SoundPlay`), `hSweep` = *b3*. The wave at offset swap(`hSweep`) is copied, so the wave number persists only within the sound.

**KBB `wave n`:** NR30 = 0, `hSweep` = *n*, and the wave is copied now (unless the channel is claimed). It sounds at the next note (NR30 = `$80` + trigger).

**Notes.**

- Versions 2 and 3 trigger channel 3 only if it is off (NR52 bit 2). A running wave changes pitch without restarting, unless a rest (KBB) or a wave load turned the DAC off.
- NR32 comes from `hVolume` at each note and from the decay (§4.3).

---

## 5. Flags

| Field | Bits |
|---|---|
| `hChan` | 0–1 channel, 4–6 vibrato shape, 7 vibrato on |
| `hSpeed` | 0–3 speed, 4 alternate period table (not HLR), 6–7 duty |
| `hVolume` | NRx2 / NR32 value |
| `hPan` | NR51 bits |
| `wMusicOn` (CS4) | bit 7 set: music slots run; clear: slots 2–5 frozen and muted |

---

## 6. Version differences

| | HLR (v1) | YC (v2) | CS4 (v2b) | KBB (v3) |
|---|---|---|---|---|
| Slot size, HRAM area | 21, `$FFE8–$FFFC` | 25, `$FFE6–$FFFE` | 25 | 25 |
| Step | 8 bits | 16 bits | 16 bits | 16 bits |
| Period | 6-octave table | *T* >> octave, + alternate table | same | same |
| Noise | `$10`+*n*, `$60`+*n* | table + raw NR43 | same | same |
| Tables | expanded into RAM | ROM | ROM | ROM, envelope table changed + shape 10 |
| Waves | 1 (setup) | 4 (header) | 4 | 9 (header, `wave`) |
| Speed | counter | counter | counter | 16-step accumulator |
| Rests | NR51 | NR51 | NR51 | NRx2 = `$08` / NR30 = 0 |
| `volume` | next note | written (no claim check) | written (claim check) | writes `$08` (bug) |
| Vibrato delay | – | yes | yes | yes |
| `wait`, `alt_table` | – | yes (alt only on) | yes | yes (alt on/off) |
| NRx2 compare | – | soft envelope only | soft envelope only | every NRx2 write |
| `SoundPlay` | keeps old NR51 bits | clears old channel | same, maps bank 7 | same, `hSweep` = `$FF` |
| Other | `SoundSetup`, length-enabled wave | | music pause flag, `SoundInit` without `ret` | NRx1 length bits 63, rest marker in the soft envelope |

### 6.1 HLR → YC

YC is a substantial rework rather than a patch:

- larger slots and 16-bit steps;
- octave arithmetic instead of a full table;
- ROM tables instead of RAM tables;
- a wave choice and a decay for the wave channel;
- the vibrato delay, `wait` and `alt_table`;
- a new soft envelope with flags and hardware pace instead of a write every frame.

The command bytes, the stream layout and the slot scheme are unchanged.

### 6.2 YC → KBB

- fractional speed;
- 9 waves and the `wave` command;
- rests through NRx2 instead of NR51;
- a compare before every NRx2 write;
- the halving flag, a different envelope table and shape 10;
- `alt_table` can be cleared;
- the claim check in `volume`, which brought the `$08` bug.

### 6.3 CS4

- version 2 with `SoundPlay` mapping bank 7;
- the claim check in `WriteNRx2`;
- the `wMusicOn` pause.

The later versions are described in §10–§14.

While `wMusicOn` bit 7 is clear, slots 2–5 are skipped completely: no timing, no claim, no write-back. Their channels are taken out of `wNR51` unless slot 0 or 1 holds them. Sound effects on slots 0–1 keep running. Setting the bit again resumes the music where it stopped, and the channels come back at their next note.

---

## 7. Data

### 7.1 Sounds

"Group" means consecutive ids on increasing slots, as started with `SoundPlay4/3/2` (for HLR, the groups the game starts). "Loops" gives the first update whose slot state repeats an earlier one, and the period in updates (`logs\songstats.log`). The full lists are in the log; in short:

- **HLR** (45 ids):
  - songs 22–24, 29–32, 33–35, 36–38 and 39–42 on slots 0–3;
  - 2-part sound effects 6–7, 12–13 and 19–20 on slots 0–1;
  - the rest are single sound effects on slots 0, 1, 4 and 5.
  - 22–24 ends after 1,513 updates; 29–32, 33–35 and 39–42 are jingles of 181, 71 and 97 updates; 36–38 loops (period 1,008).
- **YC** (133 ids):
  - 0–3 are empty (stop);
  - songs of 4 parts at 7, 11, 32, 36, 40, 44, 48, 52, 56, 69, 94, 101, 105, 109, 116, 120 and 124, plus shorter groups;
  - loop periods 192–3,840 updates;
  - sound effects on slots 0–1.
- **CS4** (105 ids):
  - songs in fours from 0 to 63 and at 85, 96 and 100;
  - 24–27 are empty (all four ids point to one stream);
  - loop periods 512–3,072 updates;
  - 64–104 are mostly sound effects on slot 1.
- **KBB**:
  - Each bank holds ids 0–173 (bank `$13`: 0–167): sound effects first, then songs in fours on slots 2–5 (bank `$11` and `$12`: 68–131, bank `$13`: 33–97), then more sound effects.
  - In each bank many song groups are 1-update stubs; the real data is in the bank that `$1345` maps for that song (§1.3).

### 7.2 Data oddities

- **Unused commands.** `master` (`$A6`) and `speed` (`$AF`) never occur.
  - `$A4` (an ignored command) occurs in CS4 (1) and KBB (38).
  - HLR has one `$AE` (ignored by version 1).
- **Header byte 0 high nibbles.** YC (47 headers) and KBB (6) have them; the driver ignores them.
- **Envelope off.** `$C0` (envelope off) appears 7 times in YC, once in CS4 and 42 times in KBB.
- **Shared streams.** CS4 ids 24–27 share one stream. In KBB banks `$11` and `$12` the first 77 headers are identical, and 76 of their streams too.
- **Gaps.** There are no gaps between streams and no unreferenced data.

---

## 8. RAM

### 8.1 Slots and the work area

Each slot in RAM has the layout of the HRAM work area. HLR fields are at the same offsets up to 20; YC, CS4 and KBB add offsets 21–24.

| Offset | HLR | YC / CS4 / KBB | Name | |
|---|---|---|---|---|
| 0 | `$FFE8` | `$FFE6` | `hStepLo` (`hStep`) | step; `$FF`/`$FFFF` stopped, 0 start |
| 1 | `$FFE9` | `$FFE7` | `hChan` | §5 |
| 2–3 | `$FFEA` | `$FFE8` | `hPtrLo`, `hPtrHi` | stream pointer |
| 4 | `$FFEC` | `$FFEA` | `hSpeed` | §5 |
| 5 | `$FFED` | `$FFEB` | `hSpeedCnt` | counter (KBB: accumulator) |
| 6 | `$FFEE` | `$FFEC` | `hVolume` | NRx2 |
| 7 | `$FFEF` | `$FFED` | `hDuration` | ticks left |
| 8 | `$FFF0` | `$FFEE` | `hSweep` | NR10 / HLR wave −length / KBB wave number |
| 9, 10 | `$FFF1` | `$FFEF` | `hLoop1`, `hLoop2` | loop counters |
| 11 | `$FFF3` | `$FFF1` | `hEnvShape` | shape << 4 |
| 12 | `$FFF4` | `$FFF2` | `hEnvLen` | envelope / decay length |
| 13 | `$FFF5` | `$FFF3` | `hEnvPos` | frames since the note |
| 14–16 | `$FFF6` | `$FFF4` | `hSlideRate`, `hSlidePeriod`, `hSlideCnt` | volume slide |
| 17, 18 | `$FFF9` | `$FFF7` | `hFreqLo`, `hFreqHi` | clamped period low, last NRx4 |
| 19 | `$FFFB` | `$FFF9` | `hMarkLo` (`hMark`) | loop mark |
| 20 | `$FFFC` | `$FFFA` | `hPan` | NR51 bits |
| 21, 22 | – | `$FFFB` | `hVibDelay`, `hVibCnt` | vibrato delay |
| 23 | – | `$FFFD` | `hStepHi` | |
| 24 | – | `$FFFE` | `hMarkHi` | |

### 8.2 Globals

| HLR | YC / CS4 / KBB | Name | |
|---|---|---|---|
| `$DD00` | `$DD00` | `wSlots` | 6 × 21 / 6 × 25 bytes |
| `$DD7E` | `$DD96` | `wClaimed` | channels held this update |
| `$DD7F` | `$DD97` | `wNR51` | shadow NR51 |
| `$DD80` | `$DD98` | `wChan` | channel of the current slot |
| `$DD81`, `$DD82` | `$DD99`, `$DD9A` | `wChanBits`, `wChanBits2` | its NR51 bits |
| `$DD83` | `$DD9B` | `wRegOfs` | channel × 5 |
| `$DD84` | `$DD9C` | `wFrame` | frame counter |
| `$DD85` | `$DD9D` | `wSlotIdx` | slot index |
| `$DD86` | `$DD9E` | `wSoundId` | sound being started |
| – | `$DD9F` | `wMusicOn` | CS4 only |
| `$DA00`, `$DB00`, `$DB90` | – | `wVolTable`, `wEnvTable`, `wVibTable` | HLR RAM tables |

---

## 9. Notes for conversion (MIDI)

**Songs and timing:**

- A song is a group of ids; each id is one track on one channel. For HLR take the groups of §7.1; for the others, the four ids from the `SoundPlay4` call (slots 2–5).
- One update = one frame = 1/59.73 s. A tick is *speed* + 1 frames (KBB: 16/(16 − *speed*) frames on average). Using frames as MIDI ticks is exact for all versions.

**Pitch:**

- MIDI note = 36 + 12 × octave + semitone for the pulse channels (C2 = 36), 12 lower for the wave channel.
- `alt_table` raises by about +49 cents (pitch bend).
- HLR: use the row and column of the table index.

**Notes and rests:**

- Every note is a new attack (no legato).
- A note lasts until the next note or rest on the slot: `wait` continues it, a rest or `snd_end` ends it.
- In versions 1 and 2 a rest only mutes NR51, so the sound under it continues; for MIDI it is a note-off.

**Volume:**

- The volume nibble of `hVolume` (0–15) is the velocity.
- The hardware envelope (low nibble) is a fade of (pace/64 s) per step; it can be approximated with CC 11.
- Volume slides and soft envelopes are CC 11 curves (frames, §4.2, §4.3).

**Effects:**

- **Vibrato:** shapes 0–3 are a small periodic pitch change of 1–2 period units (§4.4), best as a modulation (CC 1) or pitch bend with the pitch-dependent depth. Shapes 4–7 are a fixed detune.
- **Panning:** `hPan` bits per channel → CC 10 (left, right, both); it takes effect at the next note.
- **Noise:** map NR43 values (from `NoiseTable` or the raw byte) to drum keys.
- **Sound-effect priority:** for music conversion ignore slots 0–1 (HLR: 4–5).

**Loops:**

- The final `jump_mark` / `jump` is the song loop.
- Expand `loop` / `loop_mark` (*n* + 1 passes).
- `mark` sets the target of `jump_mark` and `loop_mark`.

---

## 10. Version 3b: Legend of the River King

*Legend of the River King GB (E)* (**LRK**, Game Boy Color, 1 MB, MBC5) has the KBB driver with a few additions. Driver, tables and sound data all sit in ROM bank `$18` (`$4000–$7F84`), and the game reaches the driver only through a jump table.

### 10.1 Interface

`$4000` holds the bank number `$18`, then 9 words:

| Entry | Address | Routine | |
|---|---|---|---|
| 0 | `$4013` | `SoundNop` | `ret` |
| 1 | `$4014` | `SoundReset` | `SetSync(0, 0)`, then `SoundInit` (as KBB, plus `wFirstSlot` = 0) |
| 2 | `$4117` | `SoundUpdate` | one frame |
| 3 | `$40B5` | `SoundPlay` | starts sound [`wSoundId`], then `wSoundId` + 1 |
| 4, 5, 6 | `$40B2`, `$40AF`, `$40AC` | `SoundPlay2`, `3`, `4` | |
| 7 | `$4041` | `SoundResume` | `wFirstSlot` = 0 |
| 8 | `$4046` | `SoundPause` | `wFirstSlot` = 4, `wNR51` = 0 |

`SetSync` (`$4050`, b = slot mask, c = speed) has no jump table entry.

- **Ids from RAM.** `SoundPlay` takes the id from `wSoundId` (`$DD9E`), not from a, and increments it. `SoundPlay4/3/2` therefore start consecutive ids as before. The game writes `wSoundId` and calls the entry through its `rst $18` bank-call helper (hl = `$18` << 8 | entry).
- **Callers.** `$1240` starts a song: entry 1 (reset), then entry 6 (`SoundPlay4`), or entry 5 (`SoundPlay3`) for the 3-part songs `$23`, `$26`, `$29`, `$2C`. `$126D` and `$127F` start one and two sound effects. `SoundUpdate` is called from `$160A` and `$168F`. Pause and resume are never called.
- **Measured** (`tools\rate.py`, 3,000 frames): 93 % of the frames one update, 7 % none.

### 10.2 Differences from KBB

- **Pause.** `SoundUpdate` starts its slot index at `wFirstSlot` (`$DDA3`), but always at slot 0 of the data. Paused (4), only slots 0 and 1 run, as slot indices 4 and 5; the loop stops at index 6. The music slots 2–5 freeze. `SoundResume` only sets the index back to 0: the music's channels return at their next note.
- **SetSync** (`wSyncMask` `$DDA0`, `wSyncSpeed` `$DDA1`, `wSyncDone` `$DDA2`):
  1. Whenever a slot's duration runs out (before it reads events; not at the slot start), bit (1 << slot index) is set in `wSyncDone`.
  2. At the end of the update, if every slot of the mask has marked: the low nibble of `hSpeed` of each masked slot becomes the sync speed, and the mask is cleared. `wSyncDone` is cleared at the end of every update.
  3. So `SetSync` changes the speed of several slots at the same moment, at a note boundary common to all of them. The game only ever calls it through `SoundReset`, with mask 0.
- **12 waves** at `$4839` (KBB: 9, mostly different). The first 12 are the same as the first 12 of version 4.
- **Wave tracking.** `wWaveLoaded` (`$DDA5`) holds the wave in wave RAM. It is set when a stream starts on the wave channel and by `wave`.
- **Wave reload at a note.** A note on the wave channel whose `hSweep` differs from `wWaveLoaded` first does NR30 = 0 and copies its wave (`$4817`). This restores the music's wave after a sound effect used another one.
  - **Bug:** the copy routine uses hl, which holds the note's period. The note is played with period low = `$xx` and high = `$yy` of the address after the wave (`WaveTable` + swap(*n*) + 16): a wrong pitch (usually very high) for that one note. Later notes are right.
- Tables: noise `$43F1`, period `$4667`, volume `$4697`, vibrato `$4797` (8 shapes), envelope `$4909` (10 shapes, as KBB), sound table `$49A9` (88 ids, one bank).

---

## 11. Version 4: Bakuchou Retrieve Master, Sanrio Timenet, Gurander Musashi RV

| | Bakuchou Retrieve Master | Sanrio Timenet Kako Hen | Gurander Musashi RV |
|---|---|---|---|
| File | *Bakuchou Retrieve Master (J) [S].gb* | *Sanrio Timenet - Kako Hen (J) [C][!].gbc* | *Gurander Musashi RV (J) [S].gb* |
| Short name, version | **BRM**, 4 | **STK**, 4s | **GMR**, 4g |
| ROM | 512 KB, MBC1 | 1 MB, MBC5, GBC | 512 KB, MBC1 |
| Driver code and tables | `$31DC–$3F0E` | `$278D–$3476`, bank table `$3F6E–$3F7F` | `$222A–$2CEC` |
| Sound data | banks `$16` (ids 0–51), `$17` (52–110) | banks `$0C` (0–15), `$09` (16–27), `$0B` (28–83), `$0A` (84–231) | banks `$17` (0–47), `$18` (48–112) |
| Slot size, work area | 27, `$FFD8` | 27, `$FFD8` | 38, `$FFC7` |
| Disassembly | `rgbds\BRM_sound.asm` | `rgbds\STK_sound.asm` | `rgbds\GMR_sound.asm` |
| Rebuild | **byte-identical**, 30,914 bytes | **byte-identical**, 67,244 bytes | **byte-identical**, 29,848 bytes |

Version 4 keeps the KBB core: the 6 slots and the claim, the 16-step speed accumulator, rests through NRx2 = `$08` / NR30 = 0, the NRx2 compare, the soft envelope with flags, NRx1 = duty | 63, and the `volume` bug (§3.8). It adds the LRK additions (pause, `SetSync`, wave tracking, and the reload bug) and changes:

- **Banks per sound.** A bank table maps id ranges to banks; each slot keeps its bank.
- **Loops** with 4 numbered marks per slot, each with its own counter. There are no jumps to a step number any more.
- **Branches:** a branch variable per slot and one set by the game, with jump tables in the stream.
- **Two soft envelope tables** (`env_table`), 15 vibrato shapes (BRM, STK), 27 waves.

STK is BRM with its globals moved to HRAM and a reworked wave reload. GMR is a separate line: it keeps the old vibrato byte, puts the loop records in the slot (38-byte slots), and counts loops down.

### 11.1 Interface

| Routine | BRM | STK | GMR | |
|---|---|---|---|---|
| `SoundNop` | `$3560` | `$278D` | `$222A` | `ret` (unused) |
| `SoundReset` | `$3561` | `$278E` | `$222B` | `SetSync(0, 0)`, then `SoundInit` |
| `SoundInit` | `$3567` | `$2794` | `$2231` | sound on, slots stopped, loop records cleared (BRM, STK), not paused; BRM also clears `wWaveReload` |
| `SlotStatus` | – | `$27C0` | – | a = slot: returns step low & step high (`$FF` = stopped); used by the game |
| `SoundResume`, `SoundPause` | `$3597`, `$35A2` | `$27CC`, `$27D6` | `$2258`, `$2263` | as LRK; resume also sets `wNR51` = `wSavedNR51` (never written: 0) |
| `SetSync` | `$35AC` | `$27DF` | `$226D` | b = slot mask, c = speed (§10.2) |
| `SoundPlay4/3/2` | `$3608` … | `$283A` … | `$22C9` … | |
| `SoundPlay` | `$3611` | `$2843` | `$22D2` | starts sound a; returns a + 1 |
| `SoundUpdate` | `$3695` | `$28C2` | `$2365` | one frame |

**Bank table** (BRM `$3F05`, STK `$3F6E`, GMR `$2B6E`): entries of first id, sound table pointer, bank, ended by `$FF`. `SoundPlay` takes the last entry whose first id ≤ a, maps its bank, reads header [a − first id], and stores the bank number found at `$4000` of that bank in the slot. The previous bank is restored afterwards (read from `$4000`), so `SoundPlay` and `SoundUpdate` can be called with any bank mapped. `SoundUpdate` maps each slot's bank in turn.

| | Entries |
|---|---|
| BRM | 0 → bank `$16`, `$34` → `$17` |
| STK | 0 → `$0C`, `$10` → `$09`, `$1C` → `$0B`, `$54` → `$0A` |
| GMR | 0 → `$17`, `$30` → `$18`, `$71` → `$18` (no `$FF` follows, §11.8) |

All sound tables are at `$4001`.

**Callers.**

| | `SoundUpdate` | `SoundPlay` and others | Measured (3,000 frames) |
|---|---|---|---|
| BRM | `$03B1`, `$03B9`, `$0425` | `SoundPlay` `$104F`; `SoundPlay4/3/2` at `$1020`–`$106D`; `SoundReset` `$019E`, `$0FF9`, `$113B`, bank `$1B` | 94 % one, 0.9 % two, 5 % none |
| STK | `$033D`, `$03BC` | about 50 `SoundPlay`, 36 `SoundPlay4`, 7 `SoundPlay3`, 2 `SoundPlay2` and 9 `SlotStatus` calls in banks 1–7; `SoundReset` 19 times | 89 % one, 0.8 % two, 10 % none |
| GMR | `$08D9`, `$0FBB`, `$0FF9` | about 75 `SoundPlay`, 43 `SoundPlay4`, 12 `SoundPlay2`, 1 `SoundPlay3`; `SoundPause` at `1:$430A` and `SoundResume` at `1:$42E0` (the only uses in any game) | 92 % one, 0.1 % two, 8 % none |

`SetSync` is only called by `SoundReset` (mask 0). BRM never pauses.

### 11.2 Slots

**BRM, STK** (27 bytes): 0 step low, **1 step high**, 2 `hChan`, 3–4 pointer, **5 bank**, 6 `hSpeed`, 7 accumulator, 8 volume, 9 duration, 10 sweep / wave, 11 unused, 12 `hBranch`, 13–15 envelope shape, length, position, 16–18 volume slide, 19–20 `hFreqLo`/`Hi`, 21 unused, 22 pan, 23–24 vibrato delay and counter, 25 `hEnvTable`, 26 unused. Loop records are global: `wLoops` (BRM `$DCA2`, STK `$C2A2`), 6 slots × 4 marks × (counter, step low, step high).

**GMR** (38 bytes): 0 step low, 1 `hChan`, 2–3 pointer, 4 bank, 5 speed, 6 accumulator, 7 volume, 8 duration, 9 sweep, 10 unused, 11 `hBranch`, 12–14 envelope, 15–17 slide, 18–19 frequency, 20 unused, 21 pan, 22–23 vibrato delay, 24 `hEnvTable`, **25–36 four loop records**, **37 step high**.

`SoundPlay` stores step 0, the channel byte, the pointer and the bank, and sets `hSweep` = `$FF`, `hEnvTable` = 0. `SoundUpdate` copies each slot to the work area (GMR copies every slot; BRM and STK skip stopped ones first) and back.

**Stream start.** As KBB (§3.2), plus: `hBranch` = 0; the accumulator = the speed (BRM) or 0 (STK, GMR). The loop records are not cleared.

### 11.3 Events

Events are the same as in KBB (§2.3) except:

| Bytes | Macro | BRM, STK | GMR |
|---|---|---|---|
| `$FD` *m* | `mark m` | mark *m* & 15 = the next step; its counter = 0 | mark *m* = the next step (counter kept) |
| `$Bn` *m* (*n* ≥ 1) | `repeat n, m` | counter of mark *m* + 1; if it is below *n* + 1, jump to the mark | if the counter is 0, load *n* + 1; counter − 1; if not 0, jump to the mark |
| `$B0` `$Fm` | `goto_mark m` | jump to mark *m* | the same |
| `$B0` *other* | `cmd_x`, `set_count m, c` | nothing (BRM data: `$B0 $00`, 64 times) | counter of mark *x* >> 4 = *x* & 15 |
| `$A3` *x* | `vibrato s, d`, `vibrato_off4` | `$FE`: off. Otherwise delay (*x* & 15) × 2, shape *x* >> 4 (0–14); `$Fx` also turns it off | as KBB: bit 7 off, shape (*x* >> 4) & 7 |
| `$A8` *x* | `env_table x` | soft envelope table *x* (0 or 1) | table *x* (only table 0 exists) |
| `$A9` *x* | `branch_*` | branch commands (§11.4) | the same |
| `$AF` *x* | `speed n` | speed = *x* & 15; BRM also sets the accumulator | speed only |
| `$A1` *x* (wave) | `wave n` | BRM: claim check, then NR30 = 0 and copy; STK: NR30 = 0 first | as STK |
| `$FF` *x* | `snd_end x` | end (the data always has a second byte, mostly `$FF`) | the same |

In both, either loop form plays the looped part *n* + 1 times, and a loop that is done goes on after the `repeat`. In BRM and STK a loop only works again after its `mark` has been passed again (the mark resets the counter); in GMR the counter resets itself. The data uses marks 0–3 (`$F0`–`$F3`); a mark ≥ 4 would write into the next slot's records.

**There is no jump to a step.** Endless loops are `goto_mark`. Any other jump is written as a one-entry computed jump: `branch_set 0`, `branch_jump`, `branch_to .label` (309 times in STK).

### 11.4 Branches (`$A9`)

| Bytes | Macro | Effect |
|---|---|---|
| `$A9` *x* (*x* < `$F0`) | `branch_set x` | `hBranch` = *x* |
| `$A9 $F0` | `branch_inc` | `hBranch` + 1 |
| `$A9 $F1` | `branch_dec` | `hBranch` − 1 |
| `$A9 $FF` | `branch_jump` | step = word [`hBranch`] of the table that follows |
| `$A9 $FE` | `branch_game` | step = word [`wBranch`] of the table that follows |

The table is a list of step numbers (words, `branch_to .sN`) right after the event; it has no length, and an index beyond it reads whatever follows. `$A9 $F2`–`$FD` set the variable like any other value.

**Per-slot variable: first and second endings.** BRM (and the others) write repeats with different endings this way:

```
    mark $F0
    ...                ; the repeated part
    branch_jump        ; hBranch 0: first ending, 1: second ending
    branch_to .s65
    branch_to .s91
.s65                   ; first ending
    ...
    branch_inc
    repeat 1, $F0      ; back to the mark once
.s91                   ; second ending
    goto_mark ... / branch_set 0 ...
```

The stream start sets `hBranch` = 0; the second ending usually sets it back to 0 for the next time round.

**The game's variable** `wBranch` (BRM `$DCFA`, STK `$C2F0`, GMR `$D5F4`) is written only by STK (`2:$4627`, `2:$4A97`, `2:$67F6`, `4:$7784`, `4:$77AF`, `7:$507E`), before the song starts. BRM and GMR never use `branch_game`.

**Sanrio Timenet's branches.** STK has 116 `branch_game` events in 20 streams, in the first songs:

- **Ids 4–7** (bank `$0C`): each of the four parts starts with a 15-entry table. Each entry is a complete, separate short piece that ends with `snd_end`; entry 10 is empty. These are 15 jingles under one id.
- **Ids 8–11, 12–15** (bank `$0C`) and **16–19, 20–23** (bank `$09`): 3 variants each. The stream branches on the game's variable at the start and again at several later points; each variant then goes on through its own sections and joins the common loop through one-entry jumps.
- Other songs have tables with one entry (variable 0 only).

The disassembly writes every table entry as `branch_to .sN`; the verification plays each of these sounds once with every valid value (§15).

### 11.5 Soft envelope tables and vibrato

- **Envelope tables** (`$A8`): pointer table BRM `$338C`, STK `$32A2` (2 tables), GMR `$2C4A` (1 table). Table 0 begins with the 10 KBB shapes; shapes 11–15 are empty except STK's shape 11 (a swell up and down). Table 1 (BRM, STK) has 14 more shapes (mostly fades of different speeds); its shape 15 reads into the code. `hEnvTable` is reset by `SoundPlay`, so an `env_table` lasts for the sound. BRM uses it 449 times, STK 3 times, GMR never.
- **Vibrato** (BRM, STK): 15 shapes; 0–7 as before, 8–14 are copies of shape 0. The shape is stored + 1 in `hChan` bits 4–7 (0 = off).
- Period, volume and noise tables are unchanged from KBB.

### 11.6 Wave channel

- 27 waves of 16 bytes (BRM `$31DC`, STK `$30F2`); GMR has the first 13 (`$2B7A`). Their first 12 are LRK's waves.
- `wWaveLoaded` is kept as in LRK, and a **note** reloads the slot's wave if another is loaded, **with LRK's period bug** (§10.2).
- **Reload after a sound effect.** A flag `wWaveReload` asks the music to put its wave back:
  - **BRM:** set when a slot 0–1 on the wave channel ends (`snd_end`). Every frame, a music slot (index ≥ 2) on the wave channel that is not claimed, if the flag is set and its wave is not loaded: NR30 = 0, copy, NR30 = `$80`, flag cleared.
  - **STK, GMR:** set at every note boundary of slot 0 or 1 when its whole `hChan` = 2 (wave channel without vibrato bits). In frames without a note boundary, a music slot with `hChan` = 2 and the flag set copies its wave if another is loaded: no NR30 writes and no claim check, so it can overwrite wave RAM under a playing sound effect.

### 11.7 Data

| | Sounds | Streams | Notes | Branch events | Songs (slots 2–5) |
|---|---|---|---|---|---|
| LRK | 88 | 85 | 4,004 | – | ids 15–82 (17 groups; 3-part songs `$23`–`$2E`); sound effects on slots 0–3 |
| BRM | 111 | 108 | 4,405 | 351 (215 `branch_inc`) | ids 0–77 and 101–108; sound effects mostly on slot 0 |
| STK | 232 | 229 | 17,114 | 753 (116 `branch_game`) | ids 0–117, 173–196, 201–203, 219–229; sound effects mostly on slot 0 |
| GMR | 113 | 107 | 5,164 | 134 | ids 0–67, 83–86, 97–104 and some 2-part ones; sound effects on slots 0–1 |

- **Not-reached data** is marked in the disassembly (`; not reached`): mostly the `snd_end` after an endless `goto_mark` (208), plus some dead events after jumps.
- **`$A2` arguments above 3** (STK, 7 times) and `$B0` with arguments that are not `$Fx` (BRM 64, STK 20) are written as `cmd_x`.
- Streams end with `$FF` and a second byte (`$FF`; twice `$00`).

### 11.8 Quirks and bugs

- **Wave reload loses the period** (LRK, BRM, STK, GMR, and also DWM, HKB, LK2, MGS): §10.2. It happens only for the first music note on the wave channel after another wave was loaded.
- **`SoundPlay` takes the old channel from the step** (BRM, STK). To remove a running slot's channel from `wNR51` it reads byte 1, which is the step high byte in this layout (GMR reads the channel correctly). A running slot with step < 256 loses channel 0 from `wNR51`.
- **`SetSync` writes the bank** (BRM, STK). `SyncApply` sets the low nibble of slot byte 5, the old `hSpeed` offset, which is now the bank. Latent: the games only call it with mask 0.
- **GMR's bank table has no `$FF`.** The search stops at the first entry whose first id is above a and takes the entry before it. After the third entry (`$71`) come the waves, read as entries: ids `$71`–`$89` stop at wave byte `$8A` and take the "entry" `00 01 12 35` (table `$1201`, bank `$35`). The third entry is never selected. The game uses no id above `$70`.
- **`SoundResume`** restores `wNR51` from `wSavedNR51`, which nothing writes.
- **`volume` writes `$08`** (as KBB), and NR32 read-back makes the wave rest rewrite NR32 every frame (§4.5).
- **STK's and GMR's reload flag** tests the whole `hChan`: a sound effect on the wave channel with vibrato would not set it. STK and GMR have no sound on slot 0 or 1 that uses the wave channel, so their reload never happens; in BRM only sound 82 uses it.

### 11.9 RAM

| | BRM | STK | GMR |
|---|---|---|---|
| `wSlots` | `$DC00` | `$C200` | `$D500` |
| `wLoops` | `$DCA2` | `$C2A2` | (in the slots) |
| `Claimed`, `NR51`, `CurChan`, `ChanBits`, `ChanBits2`, `RegOfs`, `Frame`, `SlotIdx`, `SoundId` | `$DCEA–$DCF2` (`w…`) | HRAM `$FFF3–$FFFB` (`h…`) | `$D5E4–$D5EC` |
| `wSyncMask`, `wSyncSpeed`, `wSyncDone`, `wFirstSlot`, `wSavedNR51`, `wWaveLoaded`, `wBranch`, `wWaveReload` | `$DCF4–$DCFB` | `$C2EA–$C2F1` | `$D5EE–$D5F5` |
| Work area | `$FFD8–$FFF2` | `$FFD8–$FFF2` | `$FFC7–$FFEC` |

The full lists are in `rgbds\<game>_ram.inc`.

### 11.10 Notes for conversion

- Map each sound through the bank table; the stream pointer is in that bank.
- Expand the branches: for `branch_game` pick the game's value (STK: one MIDI file per value for ids 4–7 and 8–23); `branch_inc`/`branch_jump` follow the slot's variable as the driver does; `branch_set 0` + `branch_jump` is a plain jump.
- Marks: expand `repeat` per mark (*n* + 1 passes); the final `goto_mark` is the song loop.
- `SetSync` and pause are not used by the data.

---

## 12. Later version 4 builds: Hello Kitty no Beads Koubou, Legend of the River King 2, Metal Gear Solid, Marie and Elie no Atelier GB, Tales of Phantasia: Narikiri Dungeon

| | Hello Kitty no Beads Koubou | Legend of the River King 2 | Metal Gear Solid |
|---|---|---|---|
| File | *Hello Kitty no Beads Koubou (J) [C][!].gbc* | *Legend of the River King 2 (E) [C][!].gbc* | *Metal Gear Solid (E) (M5) [C][!].gbc* |
| Short name, version | **HKB**, 4h | **LK2**, 4r | **MGS**, 4m |
| ROM | 1 MB, MBC5, GBC | 1 MB, MBC5, GBC | 4 MB, MBC5, GBC |
| Driver code and tables | `$0A31–$15B5`, bank table `$3114–$3124` | `$2D18–$3A97` | `$1CC8–$2C05` |
| Sound data | banks `$05` (ids 0–33), `$06` (34–112), `$07` (113–184), `$08` (185–227) | banks `$1D` (0–66), `$1E` (67–178) | banks `$02`, `$03`, `$1A`–`$1D`, `$2E`, `$2F`, and a second table in bank `$02` (§12.3) |
| Slots, RAM | 27 bytes at `$DC00`, work area `$FFD8` | 27 bytes at `$DD00`, `$FFD8` | 28 bytes at `$DC00`, `$FFD8` |
| Disassembly | `rgbds\HKB_sound.asm` | `rgbds\LK2_sound.asm` | `rgbds\MGS_sound.asm` |
| Rebuild | **byte-identical**, 62,033 bytes | **byte-identical**, 31,407 bytes | **byte-identical**, 104,118 bytes |

The other three games follow in §12.5. These three are Bakuchou Retrieve Master's driver (§11) with its tables moved behind the code, the MBC5 bank register (`$2100`) and these changes.

### 12.1 Hello Kitty no Beads Koubou (4h)

- **Unused channels leave NR51.** At the end of `SoundUpdate`, `wNR51` &= `wClaimed` before it is written: a channel that no running slot holds is switched off in NR51.
- **Length bits cleared after each trigger.** A new routine (`ClearLength`, `$109C`) runs after every NRx4 write of a note and of `WriteNRx2`: NRx1 = (NRx1 read back) & `$C0`. Channels 0 and 1 keep their duty with length 0. NR31 and NR41 are write-only and read `$FF`, so they get `$C0`.
- **`SetSync` fixed:** `SyncApply` now writes slot byte 6, `hSpeed`. Bakuchou's other bugs remain: `SoundPlay` still takes the old channel from the step high byte, and `volume` still writes `$08`.
- Tables: 15 vibrato shapes; 14 waves (`$13F4`); one soft envelope table (`$14D6`, 14 shapes: Bakuchou's table 1 with a different last shape).
- **Branches:** sounds 14–25 start with `branch_game` and a 2-entry table. The game never writes `wBranch` (`$DCFA`) directly, so they play entry 0 unless it is written through a pointer.
- Callers: `SoundUpdate` from `$0325`, `$03A4`; the play routines from bank 1; `SoundPause` and `SoundResume` are used (`1:$4B0D`, `1:$4BE5` and others). Measured (`tools\rate.py`, 3,000 frames): 94 % of the frames one update, 0.2 % two, 6 % none.

### 12.2 Legend of the River King 2 (4r)

HKB's driver with the two slot copy loops of `SoundUpdate` unrolled (3 x 9 bytes): the behaviour is the same. Tables as Bakuchou: 27 waves (`$3714`), two envelope tables (`$38C8`, `$39B8`), 15 vibrato shapes. Bank table `$370B`: 0 → `$1D`, `$43` → `$1E`. No `branch_game`. Callers: `SoundUpdate` from `$147B`, `$1513`, `B:$6ED7`; the play routines from `$11C9`–`$11FD`. Measured: 90 % one update, 1.2 % two, 8 % none.

### 12.3 Metal Gear Solid (4m)

HKB's driver (with the unrolled copies) plus:

- **16-bit sound ids.** The game writes the id to `wSoundReq` (`$DD08`, 16 bits); `SoundPlay` copies it to `wSoundId` (`$DCF8`) and increments `wSoundReq`, so `SoundPlay4/3/2` start consecutive ids as before.
- **Bank table with 5-byte entries** (`$2BCA`): first id (16 bits), table, bank; it ends with `$FFFF`. The search stops at the first entry whose first id is above the id (16-bit compare) and takes the one before it.

  | First id | Table | Bank | Sounds |
  |---|---|---|---|
  | 0 | `$4A8F` | `$02` | 224 |
  | 224 | `$4001` | `$03` | 28 |
  | 252 / 333 / 366 / 396 | `$4001` | `$1A` / `$1B` / `$1C` / `$1D` | 81 / 33 / 30 / 24 |
  | 420 | `$4001` | `$2E` | 35 (ids 455–511 would read past the table) |
  | 512 and 768 | `$4001` | `$2F` | 82 (768 + *k* = 512 + *k*) |
  | 1024 and 1280 | `$7319` | `$02` | 12 (a second table in bank `$02`, after the first table's data) |

- **28-byte slots.** Byte 27 is new; bytes 21 and 26 (unused in Bakuchou) are used too: `hEchoVol` (21), `hEchoCnt` (26), `hEcho` (27). `SoundPlay` clears them and `hEnvTable`. The loop records move to `$DCA8`.
- **Echo (`$AA $nf`):** each note is cut into a main part and an echo of *n* ticks:
  1. At the note, the duration is set to length − *n*, and `hEchoCnt` = *n*.
  2. When the duration runs out, no event is read.
  3. On the first tick of the echo part, the volume becomes volume × (*f* + 1) / 16 (rounded down, at least 1); the old volume is kept in `hEchoVol`. NRx2 is written with a retrigger, even if the channel is claimed.
  4. After *n* ticks the volume is restored and the next event is read. The note keeps its total length.
  5. `$AA` with *n* = 0 turns it off.
  - **Bugs:** a scaled volume of 16 (*f* = 15 with volume 15) becomes `$01` after the `swap`, so the volume is 0 and envelope bit 0 is set. A note shorter than *n* gets a duration that wraps round (about 256 ticks).
  - Used 3 times in the data.
- **More branch commands:** `$A9 $F2` / `$F3` increment / decrement the game variable `wBranch` (`$DD01`), and `$A9 $80`+*x* sets it to *x* (the slot variable can only be set to 0–`$7F`). Not used in the data.
- **`wSoundEnded`** (`$C0D7`, a game variable) is set to 0 whenever a stream ends; the game sets it and waits for it (`2:$404E`).
- **`SetMasterVolume`** (`$27BA`): NR50 = *a* on both sides (called by the game from bank 2).
- Tables: 15 vibrato shapes; 27 waves (`$27C3`); three envelope tables (`$2973`):
  - a new table 0 (`$2979`): 6 shapes, a stray byte at `$29D9`, then 2 more. Shapes 7 and 8 therefore start one byte early.
  - Bakuchou's tables 0 and 1 as tables 1 and 2.
- Callers: `SoundUpdate` from `$094A`, `$09CF`; the game's sound code is in bank 2 (`SoundPlay4` at `2:$4036`, `SoundPause` and `SoundResume`). Measured: 91 % one update, 0.6 % two, 9 % none.

### 12.4 Data

| | Sounds | Streams | Notes | Songs (consecutive ids on slots 2–5) |
|---|---|---|---|---|
| HKB | 228 | 223 | 12,071 | 55 groups; sound effects mostly on slots 0–1 |
| LK2 | 179 | 176 | 4,721 | 30 groups; 59 sound effects on slot 0 |
| MGS | 549 | 534 | 15,564 | 67 groups; 213 sound effects on slot 0, 63 on slot 1 |

### 12.5 Marie no Atelier GB, Elie no Atelier GB (4a) and Tales of Phantasia: Narikiri Dungeon (4t)

| | Marie no Atelier GB | Elie no Atelier GB | Tales of Phantasia: Narikiri Dungeon |
|---|---|---|---|
| File | *Marie no Atelier GB (J) [C][!].gbc* | *Elie no Atelier GB (J) [C][!].gbc* | *Tales of Phantasia - Narikiri Dungeon (J) [C][!].gbc* |
| Short name, version | **MAR**, 4a | **ELI**, 4a | **TOP**, 4t |
| ROM | 2 MB, MBC5, GBC | 2 MB, MBC5, GBC | 2 MB, MBC5, GBC |
| Driver code and tables | `$1F27–$2CC1`, PCM player `$1E93–$1F26` | the same bytes at the same addresses | `$1652–$23BA` |
| Sound data | banks `$14` (ids 0–27), `$15` (28–48), `$16` (49–70), `$17` (71–91), `$18` (92–113), `$19` (114–134), `$1A` (135–157), `$1B` (158–205) | the same banks and id ranges | banks `$0F` (0–33), `$10` (34–67), `$11` (68–83), `$12` (84–161), `$13` (162–181), `$14` (182–197), `$15` (198–227) |
| Slots, RAM | 32 bytes at `$C680`, loop records `$C740`, globals `$C788–$C79B`, work area `$FFD8–$FFF7` | the same | 32 bytes at `$DE80`, loop records `$DF40`, globals `$DF88–$DF99`, work area `$FFD8–$FFF7` |
| Disassembly | `rgbds\MAR_sound.asm` | `rgbds\ELI_sound.asm` | `rgbds\TOP_sound.asm` |
| Rebuild | **byte-identical**, 278,489 bytes (116,061 without the voices and the game's lists) | **byte-identical**, 286,774 bytes (116,971) | **byte-identical**, 110,144 bytes (109,895) |

**Marie and Elie** have the same driver, byte for byte, and nearly the same sound data. Banks `$16`–`$1B` are identical. In banks `$14` and `$15` only ids 8–15 and 20–31 differ: five songs (numbers 5, 6, 8, 9 and 10 of the game's list, §12.8). Elie's song 9 has three parts instead of four, and id 27 is an empty stream there. The PCM voices are different (§12.7).

**Tales of Phantasia** has the Atelier driver without the PCM player and the busy flags, at other addresses. Its alternate period table is different; all other tables are the same.

**The base is Metal Gear Solid's driver** (§12.3): 15 vibrato shapes, the echo command, the extra `$A9` commands, `ClearLength`, unused channels out of NR51, the corrected `SetSync`. What is different:

- **Ids are 8 bits again.** `SoundPlay` takes the id in *a* and returns *a* + 1, and the bank table has 4-byte entries, as in Hello Kitty. There is no `wSoundReq`, `wSoundEnded` or `SetMasterVolume`.
- **32-byte slots.** Bytes 0–27 are as in Metal Gear Solid; 28 `hCallCnt`, 29–30 `hRetLo`, `hRetHi` (§12.6), 31 unused. `SoundPlay` clears bytes 25–31 and byte 21.
- **`$AC` and `$AD`:** a part of the stream can be called (§12.6).
- **`$A8` *x* selects two tables:** the low nibble is the soft envelope table, the high nibble the wave table, through the pointer table `WaveTables`. There is only one table of each kind and the data never uses `$A8`; a table number other than 0 would read a pointer from the data that follows.
- **Busy flags (MAR, ELI only).** `wSoundBusy` (`$C79A`) is set while `SoundPlay` runs and `wInUpdate` (`$C79B`) while `SoundUpdate` runs. `SoundUpdate` returns at once if either is set, so an interrupt cannot update a half-written slot.
- **A second set of play routines** (`SoundPlay4B`, `3B`, `2B`, `SoundPlayB`) that search a second bank table. They are never called. In the Atelier games `BankTable2` is empty (one byte, `$FF`), and a call would map a wrong bank. In Tales of Phantasia they point to the normal table.

**Interface:**

| Routine | MAR, ELI | TOP | |
|---|---|---|---|
| `PlayPCM` | `$1E93` | – | §12.7 |
| `SoundReset` | `$1F27` | `$1652` | `SetSync(0, 0)`, then `SoundInit` |
| `SoundInit` | `$1F2D` | `$1658` | |
| `SoundResume`, `SoundPause` | `$1F63`, `$1F6E` | `$1688`, `$1693` | never called |
| `SetSync` | `$1F78` | `$169D` | called by `SoundReset` only |
| `SoundPlay4B/3B/2B`, `SoundPlayB` | `$1FD4`, …, `$1FDD` | `$16F9`, …, `$1702` | never called |
| `SoundPlay4/3/2`, `SoundPlay` | `$1FF0`, …, `$1FF9` | `$170D`, …, `$1716` | |
| `SoundUpdate` | `$2099` | `$17AA` | |

| Table | MAR, ELI | TOP | |
|---|---|---|---|
| `NoiseTable` | `$253A` | `$1C38` | as before |
| `PeriodTable` | `$27F5` | `$1EF3` | first 12 values as before; TOP: other alternate values |
| `VolTable`, `VibTable` | `$2825`, `$2925` | `$1F23`, `$2023` | as before, 15 vibrato shapes |
| `WaveTables`, `WaveTable` | `$2AAC`, `$2AAE` | `$21C7`, `$21C9` | 1 pointer, 16 waves |
| `EnvTables`, `EnvTable0` | `$2BAE`, `$2BB0` | `$22C9`, `$22CB` | 1 pointer, 15 shapes |
| `BankTable` | `$2CA0` | `$21AA` | |

- **Alternate period table.** Tales of Phantasia's 12 alternate values are 1.472 times the normal ones: 669 cents lower (the other games: 49 cents higher). In octave 0 the first seven of them are above `$800`, so those periods would wrap. Tales of Phantasia's data never uses `$AE`; Marie has 10 `alt_table` events and Elie 7.
- **Waves.** Waves 0–3 and 8 are Bakuchou's; 4–7, 9–11 and 13 are Bakuchou's waves 17–20, 22–24 and 26, wave 12 is Bakuchou's wave 10. Waves 14 and 15 are waves 14 and 15 of Dragon Warrior Monsters.
- **Wave numbers above 15.** Marie and Elie use `wave 17` (37 and 40 times). The wave offset is the number with the nibbles swapped (§3.8), so 17 (`$11`) reads 16 bytes from offset 17: wave 1 starting one byte late.
- **Soft envelopes.** Shapes 1–12 are those of Bakuchou's table 1. Shapes 13–15 are new; their levels are `0 1 2 4 6 8 9 A B C D E F 8 4 0`, `0 0 1 3 5 8 A C E F B 9 5 4 2 0` and `2 2 2 3 3 4 4 5 6 7 8 A C D E F`.

**Bugs carried over:** `volume` writes `$08` (§3.8), the wave reload at a note loses the period (§10.2; in Marie and Elie it cannot happen, because no sound effect uses the wave channel), `SoundPlay` takes the old channel from the step high byte (§11.8), and the echo with volume 15 and factor 15 becomes silent (§12.3).

### 12.6 Calling a part of the stream (`$AC`, `$AD`)

| Bytes | Macro | Effect |
|---|---|---|
| `$AC` *n* + word | `call_part n, .sN` | play the part at the target *n* times, then go on after the word |
| `$AD` *x* | `part_ret` | end of the part; the argument is ignored |

**The word is a byte offset** from the start of the stream, not a step number as in the `$A9` jump tables. The driver halves it to get the step.

`$AC` works with one counter and one return step per slot:

1. `hCallCnt` = 0: load it with *n*. Otherwise count it down by 1; when it was 1, the call is done: the counter becomes 0 and the step skips the word.
2. The return step = the step of the `$AC` event itself.
3. Jump to the target. `$AD` jumps back to the `$AC` event, which decides again at 1.

- There is only one level, and the data never nests calls. A `call_part` inside a called part would replace the return step and count down the caller's counter.
- *n* = 0 repeats the part for ever (the counter stays 0). The data does not use it.
- Loop marks and called parts are independent: a called part can hold its own `mark` and `repeat`, but it shares the four marks with its caller.
- The parts lie after the end of the main line, each closed by `$AD`.

| | `call_part` events | Parts (`part_ret` reached) | *n* |
|---|---|---|---|
| MAR | 39 | 20 | 1 (38 times), 2 |
| ELI | 39 | 20 | 1 (38 times), 2 |
| TOP | 258 | 96 | 1 (250 times), 2, 3 (5 times), 7, 15 |

GB Harobots' `$A8` / `$A9` (§14.3) serve the same purpose, but there the target is an address.

### 12.7 PCM voices (Marie and Elie)

`PlayPCM` (`$1E93`) plays a 4-bit sample by writing the master volume NR50. It keeps the CPU until the sample has ended.

- **Call:** hl = address, c = bank, b = channels (bits 0–3, used for both sides of NR51). The game always passes b = `$0F`.
- **Set-up:** NR52 off and on, wave RAM = `$FF`, NR50 = NR51 = 0. Channels 0, 1 and 3 get NRx2 = `$08` and a trigger (volume 0, DAC on), channel 2 plays the constant wave at 100 %. The output is then a constant level, and NR50 scales it.
- **Data:** two levels per byte, high nibble first. NR50 = level >> 1 on both sides, so only 3 bits are heard.
- **End:** a **low** nibble of 0 ends the sample. A high nibble of 0 is a normal level.
- **Banks:** past `$7FFF` it goes on at `$4001` of the next bank. No sample in the two games crosses a bank.
- **Rate:** 93 and 92 cycles between the writes at normal speed, about **11.3 kHz**. The two games run at normal speed (KEY1 = 0).
- **After the sample** NR52 = 0: the sound is off, and register writes do nothing until the next `SoundReset` (or the next voice).

The voice table is at `2:$44A1` in both games: 32 entries of address and bank. The code at `2:$445C` plays voice [`$FFA4`].

| No. | Marie | Bytes | Elie | Bytes | | No. | Marie | Bytes | Elie | Bytes |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | `4C:$5F3E` | 4,383 | `4A:$4E29` | 2,090 | | 16 | `2F:$6A11` | 2,349 | `2F:$4A11` | 2,154 |
| 1 | `48:$558E` | 10,374 | `2F:$527C` | 8,758 | | 17 | `4C:$4001` | 7,996 | `4D:$5E36` | 6,594 |
| 2 | `49:$5139` | 4,887 | `4C:$69A6` | 5,521 | | 18 | `4D:$52BA` | 5,238 | `51:$4001` | 5,725 |
| 3 | `49:$6451` | 5,330 | `48:$6151` | 5,131 | | 19 | `4F:$6782` | 6,041 | `50:$5E4E` | 6,505 |
| 4 | `50:$695A` | 5,306 | `49:$4001` | 9,107 | | 20 | `4F:$484D` | 7,988 | `4A:$6023` | 4,352 |
| 5 | `20:$6023` | 1,614 | `2F:$7733` | 2,149 | | 21 | `4A:$69A2` | 2,776 | `51:$565F` | 3,569 |
| 6 | `2E:$66C1` | 3,369 | `28:$5BDC` | 4,740 | | 22 | `4C:$705E` | 3,892 | `2A:$654B` | 3,944 |
| 7 | `4A:$4D6B` | 2,341 | `48:$755D` | 2,644 | | 23 | `49:$4001` | 4,407 | `4B:$6B43` | 4,849 |
| 8 | `4A:$5691` | 4,880 | `2D:$4001` | 3,648 | | 24 | `4E:$4001` | 9,487 | `4E:$4001` | 7,770 |
| 9 | `4B:$74DC` | 2,665 | `48:$4001` | 2,786 | | 25 | `50:$556B` | 5,102 | `4E:$5E5C` | 4,594 |
| 10 | `4A:$747B` | 2,718 | `49:$760A` | 2,515 | | 26 | `4D:$6731` | 6,275 | `4F:$4EAD` | 7,940 |
| 11 | `4A:$4001` | 3,433 | `51:$6451` | 4,006 | | 27 | `4D:$4001` | 4,792 | `4F:$4001` | 3,755 |
| 12 | `4B:$5951` | 7,050 | `2D:$5133` | 3,782 | | 28 | `27:$567C` | 5,523 | `50:$4001` | 7,756 |
| 13 | `4B:$4001` | 6,479 | `4D:$4001` | 7,732 | | 29 | `52:$4001` | 3,191 | `52:$4001` | 3,319 |
| 14 | `20:$4A49` | 4,101 | `4B:$4001` | 11,073 | | 30 | `50:$4001` | 5,481 | `4F:$6DB2` | 4,651 |
| 15 | `4E:$6511` | 3,421 | `4C:$4001` | 10,660 | | 31 | `51:$4001` | 9,295 | `48:$4AE4` | 5,740 |

The samples lie one after another with one unused byte between them. Both `.asm` files take them from the ROM with `INCBIN`, one section per voice.

### 12.8 Callers and song lists

**Marie, Elie:**

- `SoundUpdate` is called from `$043D`, `$04A9`, `$04AF` and `$15C5`; `SoundReset` from `$017F` (start) and `E:$4021`.
- The game's sound code is in bank 2. `SongList` (`2:$43C8`, 74 entries of first id and number of sounds) covers music and sound effects. `2:$4378` starts entry [`$FFA4`] as a song: it first starts entry 53 (ids 178–181, four empty streams on slots 2–5, which stop the music). `2:$435B` starts an entry without that.
- Every id is in the list, except Elie's empty id 27.
- Measured (`tools\rate.py`, 3,000 frames of title and introduction): MAR 80 % one update, 4 % two, 15 % none; ELI 81 %, 4 %, 15 %.

**Tales of Phantasia:**

- `SoundUpdate` is only called from `$01F0`, inside a routine at `$01E8` with its own guard against nesting (`$C71A` bit 0). It is called by the VBlank code (`1:$4330` and others), and by the timer interrupt (`$0193`) while the LCD is off. The timer runs at 4096 / 68.5 = 59.8 Hz, so the music keeps its speed when the screen is switched off.
- The same routine has a countdown (`$C71B`, 16 bits, in updates). When it reaches 0, it starts ids 2–5, four empty streams that stop the music.
- `SongList` (`5:$447C`): 39 songs of 3 bytes (first id, first id of the silence group, number of sounds − 1). `5:$4393` starts song *a* (1–39): it stops the old song with ids 2–5 first. All songs have four parts except song 12 (ids 38–39, two parts).
- `EffectList` (`5:$44F1`): 66 sound effects of 2 bytes (id, number of sounds − 1), started by `5:$440C`. Effect 3 has two sounds (218, 219), the others one.
- Ids 0, 1 and 8 are in neither list; they are empty streams.
- Measured: 95 % one update, 5 % none.

**Data:**

| | Sounds | Streams | Notes | Songs (consecutive ids on slots 2–5) |
|---|---|---|---|---|
| MAR | 206 | 203 | 27,835 | 49 groups (27 of four parts, 22 of three), one of them silence; sound effects on slots 0–1 |
| ELI | 206 | 203 | 28,219 | 49 groups (26 of four parts, 23 of three), one of them silence; sound effects on slots 0–1 |
| TOP | 228 | 223 | 27,801 | 40 groups (39 of four parts, 1 of two), one of them silence; sound effects on slot 0, two on slot 1 |

- `echo`: 49 events in Elie and 48 in Tales of Phantasia (with `echo_off`), none in Marie.
- Branches: Marie and Elie use the slot variable for first and second endings (§11.4); Tales of Phantasia has no `$A9`. No game uses `branch_game`.
- `speed` ($AF) is used 93 times in Marie and 65 times in Elie, never in Tales of Phantasia.
- `$A4` (an ignored command) occurs 6 times in Marie and Elie and once in Tales of Phantasia.
- For conversion: expand `call_part` *n* times (the target is the word / 2 as a step); otherwise as §11.10, with the echo of §12.3.

---

## 13. Version 3d: Dragon Warrior Monsters

*Dragon Warrior Monsters (U)* (**DWM**, GBC, 2 MB, MBC5) has the Legend of the River King driver (§10) with banked sounds. It is a separate line from version 4: no branches, no numbered loop marks.

| | |
|---|---|
| Driver code and tables | `$316E–$3C24` (waves and the envelope table before the code) |
| Sound data | banks `$1C` (ids 0–32), `$1D` (33–54), `$1E` (55–161) |
| Slots, RAM | 26 bytes at `$DD80`; globals `$DE1C–$DE2B`; work area `$FFE4–$FFFD` |
| Disassembly | `rgbds\DWM_sound.asm`, **byte-identical**, 39,934 bytes |

### 13.1 Interface

| Routine | Address | |
|---|---|---|
| `SoundNop` | `$3330` | `ret` |
| `SoundReset` | `$3331` | `SetSync(0, 0)`, then `SoundInit` |
| `SoundResume`, `SoundPause` | `$335E`, `$3363` | as LRK; resume does not restore NR51 |
| `SetSync` | `$336D` | as LRK |
| `SoundPlay4/3/2` | `$33C9`… | |
| `SoundPlay` | `$33D2` | starts sound [`wSoundId`] (`$DE24`, written by the game) and increments it, as LRK |
| `SoundUpdate` | `$3473` | |

**Bank table** `$3466` (inside the code): 0 → `$1C`, `$21` → `$1D`, `$37` → `$1E`, `$FF`. When a bank is mapped, bits 5–6 of the bank number are also written to `$4100` (the MBC5 RAM bank register).

Callers: `SoundUpdate` from `$03AC`, `$0465`; the play routines from `$1B1D`–`$1BA8`; `SoundReset` from several places. Measured: 94 % one update, 6 % none.

### 13.2 Differences from River King

- **Slots** (26 bytes): 0 step low, 1 `hChan`, 2–3 pointer, **4 bank**, 5 speed, 6 accumulator, 7 volume, 8 duration, 9 sweep, 10–11 loop counters, 12–14 envelope, 15–17 slide, 18–19 frequency, 20 mark low, 21 pan, 22–23 vibrato delay, **24 `hEnvTable`**, 25 step high. `SoundUpdate` copies every slot (also stopped ones) and copies back only running ones.
- **Loops and jumps:**

  | Bytes | Macro | Effect |
  |---|---|---|
  | `$Bn $00` | `loop_mark n` | counter 1: back to the loop mark *n* times |
  | `$Bn $FC` + step word | `loop_long n, .label` | counter 2: to the step in the next event *n* times; when done, the word is skipped |
  | `$Bn` *x* (other) | `loop_mark2 n, x` | counter 2: back to the loop mark *n* times; when done, the next event is skipped |
  | `$B0 $FC` + step word | `jump_long .label` | jump to the step |
  | `$B0` *x* (other) | `jump_mark` | jump to the loop mark |

  River King's 8-bit jump targets are gone: jumps are to the mark or to a 16-bit step.
- **`$A8` *x*:** soft envelope table (as version 4). There is only one table (12 shapes, `$3270`), and `SoundPlay` does not reset `hEnvTable`. The data never uses `$A8`.
- `$A9`–`$AD` are skipped. The wave reload at a note, with the period bug, is as in River King; there is no reload flag.
- **Bugs:**
  - **Mark high byte outside the slot.** `$FD` stores the mark's high byte in `$FFFE`, after the 26-byte work area. It is not copied with the slot, so all slots share it: a jump to a mark at step 256 or later can take another slot's high byte.
  - **Skip without carry.** The skip after a finished counter-2 loop increments only the step's low byte (a correct version with carry, `$36B3`, is never reached).
  - **`SetSync` writes the bank:** `SyncApply` writes slot byte 4 (`hBank`), as in Bakuchou.
  - The `volume` bug ($08) is unchanged.
- Tables: 16 waves (`$316E`), 8 vibrato shapes, the KBB period, volume and noise tables.

### 13.3 Data

162 sounds, 157 streams, 10,053 notes; 28 song groups. The data uses `loop_long` 255 times, `jump_long` 14, `loop_mark` 12, `jump_mark` 43, `speed` 25.

---

## 14. Version 5: GB Harobots

*GB Harobots (J)* (**GBH**, GBC, 2 MB, MBC5) has a new driver. It keeps the stream header, the note bytes, the period table and much of the command numbering, but works differently:

| | |
|---|---|
| Driver code and tables | `$2D51–$3E40` |
| Sound data | banks `$10`–`$16` (ids 0–214) and a second table in bank `$14` (215–287) |
| RAM | 8 slots of 30 bytes at `$C698`; loop records `$C638`; globals `$C630–$C636`, `$C788–$C7B1`; work area `$FFD8–$FFF5` |
| Disassembly | `rgbds\GBH_sound.asm`, **byte-identical**, 103,320 bytes |

### 14.1 Design

- **8 slots, one music and one sound effect slot per channel.** The slot number (0–7) comes from the header; slot *n* uses channel *n* & 3; slots 0–3 are music, 4–7 sound effects. A slot is in use when its bit is set in `wActive`.
- **Priority:** a sound does not start on a running slot whose priority (header bits 4–6) is higher. All sound effects have priority 7 and music 0, so it never blocks.
- **Events are read by address.** The slot keeps a pointer, not a step number. Marks (`$FD`) and loop records (`$Bn`) store addresses; `$A8` takes an address.
- **Three stages per frame** (`SoundUpdate`):
  1. **Output** of the register values computed in the last frame (`Output`);
  2. **sequencing**: each running slot, 7 down to 0, reads events and runs its effects;
  3. **mixing**: per channel, the sound effect slot if it runs, otherwise the music slot, copies its requests (new note, volume, duty, pan, …) into per-channel shadow values and request bits.

  So a note sounds one frame after it is read.
- **Tempo:** a music note of length *l* lasts 75 × *l* units; each frame the tempo (`wTempo`, header byte 0 or `$AF`) is subtracted. When less than the tempo is left, the rest is kept and added to the next note (no rounding drift). Sound effect lengths are in frames.

### 14.2 Interface

| Routine | Address | |
|---|---|---|
| `SoundInit` | `$2D54` | NR52 = 0 (clears the APU), all slots stopped, RAM cleared, then NR52 = `$80`, NR51 = `$FF`, NR50 = `$77`. `$2D51` (`ld bc,0`) runs into it |
| `SoundResume`, `SoundPause` | `$2DCC`, `$2DD8` | music slots off / on again; pause silences their channels now |
| `SoundStopEffects` | `$2DF3` | *a* = channels: stop their sound effect slots, then silence every channel without a sound effect (the music too, until its next note) |
| `SoundFadeSlots` | `$2E2E` | *a* = frames per step: start the `$AD` fade on all slots |
| `GameChannel1On/Off` | `$2E28`, `$2E0C` | the game plays its own tone on channel 1 (`GameChannel1`, `$3929`); off gives music slot 1 its settings again |
| `SetTempo` | `$2E49` | |
| `SetMasterVolume` | `$2E59` | NR50 |
| `SoundFadeOut` | `$2E64` | *a* = frames per step: NR50 from 7 down to 0, then `SoundInit` |
| `SoundPlay4/3/2`, `SoundPlay` | `$2E74`, …, `$2E7D` | start sound [`wSoundReq`] (16 bits, `$C632`) and increment it |
| `SoundUpdate` | `$2FEA` | one frame; returns at once while `SoundPlay` runs |
| `SoundRequest` | `$39E2` | *a* = index into `SoundList` (`$3C25`, 135 entries of first id, number of sounds): starts 1–4 sounds |

Callers: `SoundUpdate` from `$03EC`, `$0452`, `$1294`; `SoundRequest` from `1:$601D`; `SoundPause` from `1:$600F`. Measured: 94 % one update, 1.2 % two, 4.5 % none.

**Bank table** `$3BFB`, 5-byte entries as Metal Gear Solid: 0 → `$10`, 20 → `$11`, 40 → `$12`, 64 → `$13`, 88 → `$14`, 104 → `$15`, 124 → `$16`, 215 → `$14` (table `$68AB`), `$FFFF`.

**SoundList:** 56 entries start 1 sound, 42 start 2, 37 start 4 (35 four-part songs on slots 0–3, plus two four-sound effects).

### 14.3 Events

The stream header (4 bytes) is: tempo (music only), duty (wave: wave number), volume, and an `$A1` argument. Events are 2 bytes:

| Bytes | Macro | Effect |
|---|---|---|
| `$00–$9F` *l* | `note`, `note_x`, `rest` | note (octave << 4 \| semitone), length *l*; semitones 14, 15 rest (silence). 12 and 13 read the alternate table's first entries. Noise: the byte is the NR43 value |
| `$A0` *x* | `volume v, e` | volume (low nibble) and envelope (high nibble); used from the next note |
| `$A1` *x* | `sweep x` | channel 0: NR10 = *x*; wave channel: NR31 = cpl *x* (0: no length) |
| `$A2` *x* | `duty d`, `wave5 n` | duty (wave channel: wave number, loaded at the next output); not on the noise channel |
| `$A3` *x* | `detune x` | period offset −(*x* + 1) × 8 before the octave shift, with the vibrato (0 = off) |
| `$A4` *x* | `random_pitch x` | add `RandomTable`[frame] to each note (not used) |
| `$A5` *x* | `pan x` | NR51 bits |
| `$A7` *x* | `wait x` | hold for length *x* (also on sound effect slots, where the 75 × *x* + rest formula then gives a wrong length) |
| `$A8` *n* + address | `call_sub n, .label` | play the part at the address *n* times, then go on after the address (`$A9` ends the part). *n* = 0: nothing, and the address is read as an event |
| `$A9` | `sub_ret` | end of the part |
| `$AB` *x* | `wave_poke x` | wave channel: NR30 = 0, wave RAM bytes 7–9 = *x* (not used) |
| `$AD` *n* | `fade n` | fade the slot out: one step every *n* frames; after 16 steps the slot ends (not used) |
| `$AE` *x* | `alt_table x` | alternate period table on / off |
| `$AF` *x* | `tempo x` | tempo (music slots) |
| `$Bn` *m* | `repeat n, m` | loop to mark *m* (*n* + 1 passes) |
| `$B0` *m* | `goto_mark m` | jump to mark *m* (always) |
| `$C0` *n* | `env_attack n` | attack: for *n* frames after each note, NRx2 = volume / 2 with an upward envelope, pace from *n* / volume |
| `$C1` *n* | `env_decay n` | decay: after the attack, NRx2 = volume with a downward envelope, pace from *n* / volume |
| `$D0` / `$D1` / `$D2` *n* | `vib_delay`, `vib_depth`, `vib_rate` | vibrato: delay, depth (triangle, ±*n*), frames per step |
| `$FD` *m* | `mark m` | mark *m* (0–3) = the address of the next event |
| `$FF` | `snd_end` | the slot ends; its channel is silenced at once (an output pass runs); a sound effect gives the channel back to the music slot, which gets its volume, duty, pan and NR10 again |
| others | `cmd_x` | nothing |

### 14.4 Output

- Each channel has request bits (`wChanReq`): 1 NR51 (channel 0 only), 2 period, 4 volume + trigger, 8 NR10, `$20` duty or wave, `$40` alternate table, `$80` period offset only (vibrato, detune).
- The output writes, for channels 0 and 1:
  - NR10, if requested;
  - NRx1 = duty << 6 (if the duty is not written, NRx1 = NRx1 & `$C0`);
  - NRx3, then NRx2 only with a trigger, then NRx4.
- A silenced channel gets NRx2 = `$08` and a trigger. For the wave channel: NR30 = 0 and volume 0.
- The wave channel loads its wave when the duty request is set. It triggers only when the DAC was off, and NR31 = cpl `hSweep` adds the length bit.
- The noise channel writes NR43 = the note byte, then NR42 and NR44 = `$80`.
- **Music volume:** `wMasterVol` (15 = full) scales the music slots' volume in the mix. The code meant to treat the wave channel differently tests `wCurBit`, which is 0 at that point, so it never does.

### 14.5 Bugs and quirks

- **`wEnded` is never cleared** (only by `SoundInit`). The event loops stop as soon as the slot's bit is set, so once a slot has ended, any later sound on it reads only one event per frame. Commands then delay the notes after them by a frame each, until the next `SoundInit`.

- **Silence writes a stale NR13.** A silenced tone channel writes NRx3 even when no period was computed; the value is then the low byte of the request table address (`$AA` + channel).
- **The first slot is skipped while the game uses channel 1.** With `wGameCh1` set and slot 5 running, `SoundUpdate` skips only the first slot of its loop, slot 7.
- **Loop records are cleared too far.** `SoundInit` clears every third byte from `wLoops` 120 times: past the 32 records, through the slots and globals (it clears them anyway, but not `wMasterVol`, which is set before).
- `SoundPlay` writes NR50 = `$77` and cancels `SoundFadeOut`.
- **Mix checks without effect.** The mix's checks for the noise channel test `wCurBit` (always 0 there), so vibrato and detune also apply to it. The offset of channel 3 is written to `wNR31`.

### 14.6 Data

288 sounds, 288 streams, 22,084 notes (+534 `note_x`); 1,241 `call_sub` (the data stores repeated bars once and calls them), 487 `sub_ret`, 3,158 `env_decay`, 467 `env_attack`, 323 `vib_depth`. Parts called by `$A8` lie after the end of their own stream.

---

## 15. Verification

**Byte-exact rebuild** of each driver and all its sound data (`tools\build.py`, `logs\build.log`). The compared ranges are the driver range in ROM0 (LRK: bank `$18`; STK also its bank table) and each data bank from the sound table to the end of the last stream.

**Driver against emulator** (`tools\verify_emu.py`, PyBoy 2.9).

- **Harness.** A small harness in WRAM (`$C000`) replaces the game:
  - it unmaps the boot ROM and turns interrupts off;
  - each step, it maps the data bank and calls a list of routines (`SoundInit`, `SoundPlay`, `SoundPlay4`, `SoundUpdate`, HLR `SoundSetup`) with a given a.
- **Logging.** Hooks on every register-writing instruction of the driver log (step, register, value), wave RAM included.
- **The model.** `tools\model_tose.py` is a Python model written from §2–§6, with the slots in the game's layout. It produces the same log, and the two are compared write by write.

| Test | HLR | YC | CS4 | KBB |
|---|---|---|---|---|
| Every sound alone, 3,000 updates (`logs\verify_all.log`) | 45 sounds, 154,053 writes, 0 differ | 133 sounds, 597,970 writes, 0 differ | 105 sounds, 1,797,868 writes, 0 differ | 516 sounds (3 banks), 1,980,459 writes, 0 differ |
| 40 scenarios of 3,000 updates: random `SoundPlay`, `SoundPlay4` (ids inside the table) and `SoundInit` calls (CS4: also `wMusicOn` on/off; KBB: a random bank) (`logs\verify_mix.log`) | 412,759 writes, 0 differ | 480,523 writes, 0 differ | 426,725 writes, 0 differ | 514,681 writes, 0 differ |
| Synthetic test sounds, 4 scenarios of 4,000 updates (`logs\synth_test.log`) | 134,904 writes, 0 differ | 76,066 writes, 0 differ | 66,744 writes, 0 differ | 87,955 writes, 0 differ |

**The later four games** are checked the same way. `tools\model_tose.py` covers LRK; `tools\model4.py` is the model of version 4 (§11), with the slot layouts of the three games in RAM. The harness also calls `SoundPause`, `SoundResume` and `SetSync`, and writes the game's branch variable; LRK is called through small shims that write `wSoundId`.

| Test | LRK | BRM | STK | GMR |
|---|---|---|---|---|
| Every sound alone, 3,000 updates; STK: every sound with each valid value of the game's branch variable (`logs\verify_all_v4.log`) | 88 sounds, 405,296 writes, 0 differ | 111 sounds, 504,649 writes, 0 differ | 232 sounds, 320 runs with the branch values, 1,437,824 writes, 0 differ | 113 sounds, 572,697 writes, 0 differ |
| 40 scenarios of 3,000 updates: random `SoundPlay`, `SoundPlay4`, `SoundReset`, pause and resume (LRK, GMR also `SetSync` with random masks and speeds; BRM, STK, GMR a random game branch value 0–2) (`logs\verify_mix_v4.log`) | 450,411 writes, 0 differ | 465,607 writes, 0 differ | 408,765 writes, 0 differ | 479,055 writes, 0 differ |

The comparison found the wave-reload period bug (§10.2): the model first kept the period and differed in LRK. It also found STK's branch values: values beyond a table's length read garbage step numbers, so the checks only use values inside the tables.

There are no synthetic test sounds for these four games: their data already uses every command except `master`, and the scenarios cover pause, resume and `SetSync`.

**The five games of §12–§14** are checked the same way. `tools\model4.py` also covers HKB, LK2, MGS and DWM (with the DWM loop commands); `tools\model5.py` is the model of the GB Harobots driver. The harness passes 16-bit ids for MGS and GBH through RAM; GBH's scenarios also call `SoundFadeOut`. A step may now take up to 10 frames (GBH's `SoundPlay4` plus `SoundUpdate` can take more than one).

| Test | DWM | HKB | LK2 | MGS | GBH |
|---|---|---|---|---|---|
| Every sound alone, 3,000 updates (HKB: with both branch values) (`logs\verify_all_b3.log`) | 162 sounds, 670,075 writes, 0 differ | 228 sounds, 1,138,719 writes, 0 differ | 179 sounds, 780,083 writes, 0 differ | 549 sounds, 2,641,083 writes, 0 differ | 288 sounds, 245,551 writes, 0 differ |
| 40 scenarios of 3,000 updates (`logs\verify_mix_b3.log`) | 407,311 writes, 0 differ | 487,825 writes, 0 differ | 500,158 writes, 0 differ | 538,335 writes, 0 differ | 311,084 writes, 0 differ |

**Marie, Elie and Tales of Phantasia** (§12.5) are checked the same way, with `tools\model4.py`.

| Test | MAR | ELI | TOP |
|---|---|---|---|
| Every sound alone, 3,000 updates (`logs\verify_all_b4.log`) | 206 sounds, 1,216,145 writes, 0 differ | 206 sounds, 1,218,016 writes, 0 differ | 228 sounds, 1,221,580 writes, 0 differ |
| 40 scenarios of 3,000 updates, with pause, resume and `SetSync` (`logs\verify_mix_b4.log`) | 489,380 writes, 0 differ | 490,759 writes, 0 differ | 623,039 writes, 0 differ |
| Forced wave reloads: `wWaveLoaded` and `wWaveReload` changed by hand during every wave channel sound | 49 sounds, 86,882 writes, 0 differ | 49 sounds, 87,807 writes, 0 differ | 40 sounds, 70,096 writes, 0 differ |
| Busy flags set by hand during a song | 3,034 writes, 0 differ, none in the blocked updates | 2,924 writes, 0 differ, none in the blocked updates | – |

`PlayPCM` was run once in the emulator (Marie's voice 1): it wrote the 20,747 levels found in the data, in 109 frames, which agrees with the rate of §12.7. Its register writes are not in the model.

For the five games of §12.1–§14, the comparison found these behaviours, which the first versions of the models did not have:

- HKB's `ClearLength` and its read-back of NR31 / NR41 (`$FF`);
- GBH's tempo, which is read again after each event;
- GBH's NR21 read-back after NR52 = 0 (the APU clears its registers);
- the multi-frame step of GBH's starts.

**Not covered:** GBH commands `$A4`, `$AB` and `$AD` (not in the data; `$AD` is used by `SoundFadeSlots`, which the harness does not call), `GameChannel1`, MGS's extra `$A9` commands, and in MAR, ELI and TOP: the extra `$A9` commands, `$A8`, `call_part` with *n* = 0 and the second set of play routines.

**Synthetic tests** (`tools\synth_test.py`). They write patched ROMs to `test\` with five test sounds (ids 0–4) over the first streams:

- every command, including the unused and ignored ones;
- all envelope shapes with 4 volumes and lengths up to 240;
- volume slides, loops of both kinds, absolute jumps, the alternate table;
- notes of octaves 6–9 and HLR's wrapping note bytes;
- noise table and raw values, wave decay, wave loads;
- a sound effect on slot 0 that claims channel 1 from the music, at random times;
- CS4: `wMusicOn` toggled at random.

The all-sounds test found two errors of the model during the work: KBB's `volume` (§3.8) and the NR32 read-back (§4.5). The synthetic tests found two more: HLR's 8-bit period index (§2.4) and HLR envelope shapes above 9, which read on into `wVibTable`.

**Sanity checks** (`tools\sanity_check.py`, `logs\sanity.log`). Deliberately wrong models are caught (scenarios with differences, of 12):

| Wrong model | Result |
|---|---|
| YC with the CS4 claim check on every NRx2 write | 12 of 12 |
| KBB `volume` writes the volume instead of `$08` | 12 of 12 |
| KBB with the version 2 speed counter | 12 of 12 |
| KBB NR32 read back without the unused bits | 12 of 12 |
| CS4 `SoundInit` with a `ret` | 12 of 12 |
| HLR `SoundPlay` clears the old channel from NR51 | 11 of 12 |
| YC without the period clamp to 2–253 | 0 of 12: the scenarios never play a vibrato note whose period low byte is 0, 1, 254 or 255, so the clamp is not covered |

For the later games (`python tools\sanity_check.py v4`, `logs\sanity_v4.log`):

| Wrong model | Result |
|---|---|
| LRK: the wave reload at a note keeps the period (no hl clobber) | 10 of 12 |
| BRM: wave reload at a note keeps the period | 5 of 12 |
| BRM: SoundPlay takes the old channel from the channel byte (not the step high byte) | 12 of 12 |
| STK: reload flag tests the channel bits only (not the whole hChan) | 0 of 12: not covered (STK has no sound on slot 0 or 1 that uses the wave channel) |
| STK: speed accumulator starts at the speed (as BRM) | 12 of 12 |
| BRM: wave command writes NR30 = 0 before the claim check (as STK) | 6 of 12 |

For the games of §12–§14 (`python tools\sanity_check.py b3`, `logs\sanity_b3.log`):

| Wrong model | Result |
|---|---|
| HKB without `ClearLength` | 12 of 12 |
| HKB: unused channels stay in NR51 | 8 of 12 |
| LK2: `SyncApply` writes byte 5 (the Bakuchou bug) | 5 of 12 |
| DWM: `SyncApply` writes `hSpeed` instead of `hBank` | 3 of 12 |
| MGS: the echo does not shorten the note | 2 of 12 |
| GBH: the tempo is read once per frame | 11 of 12 |
| GBH: NR52 = 0 does not clear the registers | 7 of 12 |
| GBH: `SoundPlay` does not cancel `SoundFadeOut` | 11 of 12 |

For the games of §12.5 (`python tools\sanity_check.py b4`, `logs\sanity_b4.log`):

| Wrong model | Result |
|---|---|
| TOP: `$AC` plays its part once whatever *n* is | 3 of the 4 sounds with repeated calls (`verify_emu.py TOP calls`); the scenarios do not reach it |
| TOP: `SoundPlay` does not clear the call counter | 10 of 12 |
| ELI: the echo does not shorten the note | 11 of 12 |
| MAR: wave reload at a note keeps the period | 47 of 49 sounds with forced wave reloads; never happens in the scenarios |
| MAR without `ClearLength` | 12 of 12 |
| TOP: unused channels stay in NR51 | 10 of 12 |

**Not verified:**

- the games' own code beyond the callers in §1.3, §10.1, §11.1, §12, §13.1 and §14.2 and the update rate;
- the spoken content of the PCM voices;
- which sound is used where in each game;
- anything on hardware. NRx2 read-back follows the DMG (full value for NR12/22/42, `| $9F` for NR32), as PyBoy does.

---

## 16. Files

| File | Contents |
|---|---|
| `rgbds\<game>_sound.asm` (HLR, YC, CS4, KBB, LRK, BRM, STK, GMR, DWM, HKB, LK2, MGS, MAR, ELI, TOP, GBH) | driver code, tables and all sound data of each game (MAR, ELI, TOP also the game's song and effect lists, MAR and ELI the voices) |
| `rgbds\tose_sound.inc` | registers, note names, data macros |
| `rgbds\<game>_ram.inc` | RAM symbols per game |
| `rgbds\*.ranges` | the data ranges compared by `build.py` |
| `annot\*.txt` | the routine names and comments used by the generator (CS4 and KBB carry over YC's, LRK KBB's, STK, GMR and HKB BRM's, LK2 HKB's, MGS LK2's, DWM LRK's, MAR MGS's, ELI and TOP MAR's through code alignment; GBH's are written in full) |
| `tools\gen_tose.py` | generates an `.asm` from a ROM: `python tools\gen_tose.py YC rgbds\YC_sound.asm` (also writes the RAM include) |
| `tools\tosefmt.py` | per-game layout, bank tables, header and stream parsers, version 4 reachability with branch values (a base for a converter) |
| `tools\names.py` | RAM layouts and symbol names |
| `tools\build.py`, `run_all.py` | build and byte compare; everything at once |
| `tools\emu.py`, `model_tose.py`, `model4.py`, `model5.py`, `verify_emu.py`, `synth_test.py`, `sanity_check.py` | emulator harness, models (versions 1–3b; 3d and 4; 5) and checks; PyBoy and RGBDS needed |
| `tools\songstats.py`, `stats.py` | sound groups and loop lengths (§7), command counts |
| `tools\sm83.py`, `trace.py`, `cmpcode.py`, `rate.py` | disassembler, recursive tracer, code comparison of two drivers, update-rate measurement |
| `logs\*.log` | outputs of the checks |
