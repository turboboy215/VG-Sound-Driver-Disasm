# Gerard Gourley — Sound Driver (All Star Tennis 2000, Babe and Friends)

Disassembly and documentation of the sound code and data in *All Star Tennis 2000 (E) [C][!].gbc* (AST) and *Babe and Friends (E) (M5) [C][!].gbc* (Babe). Both games use the same small music driver and play their sound effects as 4-bit PCM on channel 3. The music format, the frequency table and the init sequence are identical, but the code is not:

- **AST** has a version written in C and compiled with GBDK (LCC style: `push af / inc sp` arguments, `ld a,[$3E69]` const reads, globals as loop counters).
- **Babe** has a hand-written assembly version. It has several bugs, and because of them only the two pulse channels are ever heard.

The engine is unrelated to the other engines in this project.

| | All Star Tennis 2000 | Babe and Friends |
|---|---|---|
| ROM | 1 MB, MBC5+RAM+battery, CGB-only flag $80, new licensee "41" (Ubi Soft) | 1 MB, MBC5, CGB flag $80, new licensee "4Z" |
| CPU speed | single speed | double speed on CGB (`wDoubleSpeed`, set at $018B) |
| Music code | ROM0 `$2BF0–$3386` (C), `SoundInit` `$29B8` | bank $3E `$4000–$432F` (asm), stubs in ROM0 `$3ECF–$3FAA` |
| Music data | bank $13 `$4000–$44BF`: **1 tune** | bank $3E `$43E4–$76F5`: **5 songs** |
| Tables | ROM0 `$3C7F–$3D30` (periods, wave), consts `$3E46–$3E5B`, `$3E64–$3E6D` | bank $3E `$4029` (songs), `$4330–$43E3` (wave, periods) |
| PCM player | ROM0 `$3387–$33E4`, blocking, interrupts off | timer interrupt, `$0050` → ROM0 `$3F38` → bank $1D `$5380` |
| PCM data | 22 samples in 22 banks ($11–$38), 64,904 bytes | 4 samples in bank $1D `$53E0–$7627` |
| Disassembly | `rgbds\AST_sound.asm` (+ `ast_ram.inc`, `gourley_sound.inc`) | `rgbds\Babe_sound.asm` (+ `babe_ram.inc`, `gourley_sound.inc`) |
| Rebuild | **byte-identical**, 33 ranges, 66,087 bytes | **byte-identical**, 4 ranges, 23,165 bytes |

Build (RGBDS 0.9.1, no warnings with `-Wall`):

```
rgbasm -Wall -o AST_sound.o AST_sound.asm
rgblink -o AST_sound.gbc AST_sound.o
python tools\verify.py "..\All Star Tennis 2000 (E) [C][!].gbc" AST_sound.gbc ast_ranges.txt
```

Same for `Babe_sound` with `babe_ranges.txt`. The linked file holds only the sound sections; everything else is filler. The PCM data comes in through `INCBIN "pcm/….bin"`.

## Summary

- **Music is a list of 3-byte events per channel:** type, value, length. Each event lasts *length* + 1 frames, commands included. There are no loops, calls or tempo. The tunes look converted from MIDI: long waits are split into `$0A` events of 256 frames, and envelope and duty commands carry the wait to the next note.
- **One update per frame** from VBlank. Neither driver loops a song: every channel ends with type 4. Babe restarts song 2 from the game when its channel 1 has ended.
- **Shared period table.** It has 72 notes from C2 to B7. Entry `$48` is `$7FF`, which is used as the rest.
- **AST** plays 4 channels:
  - ch2 is one octave below the note;
  - ch3 is the wave channel, with a rest done by panning;
  - ch4 plays two noise drums.
- **Babe** only ever plays ch1 and ch2:
  - a typo in `MusicSetup` gives channel 3 a wrong pointer;
  - the channel-3 code reads 4-byte events and writes to the noise registers with NR42 = 0;
  - channel 4 is never enabled (no pointer in the song table, `wCh4On` never set);
  - every song still contains a channel-3 bass line and a channel-4 drum stream, which are never heard.
- **PCM:** 4-bit samples, 16 bytes at a time into wave RAM, retriggered at period `$700` = **8,192 samples/s** in both games.
  - AST plays them with a blocking busy loop.
  - Babe plays them from a 256 Hz timer interrupt, but only while ROM bank 1 is the current bank.
- **Verified in PyBoy** against the original ROMs (§8):
  - every sound-register write of the music matches a model of this document, frame by frame (AST: 1,700 frames; Babe: all 5 songs);
  - every PCM block of all 26 samples reaches wave RAM as expected.

---

## 1. Interface

### 1.1 AST (ROM0, C functions)

| Routine | Address | |
|---|---|---|
| `SoundInit` | `$29B8` | NR52 = $85, NR30 = 0, NR51 = 0, NR50 = $77, NR51 = $FF, NR31 = $80, NR32 = $20, NR33 = 0. Called at boot (`$04E9`) and at `$05C5`. The same 8 writes appear inline at `$06E2` and `$02:40E2` |
| `MusicStart` | `$2BF0` | starts the tune (§3.1). Called once, from `$0581` |
| `MusicUpdate` | `$2DCE` | per frame: VBlank code at `$0FC8`, while `wMusicUpdateOn` (`$C152`) = 1 (set at `$0586`) |
| `MusicTick` | `$2DFC` | the four channels |
| `PlayPcmSfx(id, bank)` | `$1460` | PCM sound 0–11 (§5.1); `bank` is the caller's ROM bank. Called from `$02:4654`, `$3F:46C2`, `$3F:46D3` |
| `PlayPcm` | `$3387` | plays `wPcmBank`:`wPcmPtr`, `wPcmLen` blocks. Also called directly from banks 8, $15 and $3F |

`MusicUpdate` maps bank $13 and runs `MusicTick` while `wMusicOn` ≠ 0. It then sets `wMusicOn` to the sum of the four channel flags and maps `wCurBank` back. When the tune has ended, `wMusicOn` is 0. The link-cable code in bank 8 waits for this (`$08:463C`). Writing 1 to `wMusicOn` (bank 8 `$45E6`, bank $16 `$456E`) does not restart anything, because the channel flags stay 0.

### 1.2 Babe

| Routine | Address | |
|---|---|---|
| `MusicStart(a)` | ROM0 `$3F67` | song 0–4. Sets `wSongReq`, maps $3E with `SetBank` (which also sets `wCurBank` = $3E), calls `MusicInit`, then maps `wBankShadow` back. 17 calls in bank 0 |
| `MusicInit` | $3E:`$4000` | `wCurSong` = `wSongReq`. Reads the 3 words of `SongTable`, then calls `MusicSetup` (hl = ch1, de = ch2, bc = ch3) |
| `MusicSetup` | $3E:`$4047` | pointers, `LoadWave`, first timers, flags, APU init (§4.1) |
| `MusicUpdate` | $3E:`$40D3` | per frame, from the VBlank handler (`$29DB` → `$2BEC` / `$2C65`). Returns at once while `wPaused` (`$CE99`) = 1 |
| `PcmStart(a)` | ROM0 `$3F12` | sample 0–3 (§5.2) |
| `PcmTimerIsr` | ROM0 `$3F38` | timer vector `$0050` jumps here |
| `SoundStop` | ROM0 `$3F79` | see below. 17 calls in bank 0 |

**`SoundStop`:**

- If `wPcmKeep` (`$CFFE`) = 0 and a sample is playing, it stops the sample. It also calls the VBlank handler as a subroutine with `wVBlankMode` = 0; that handler ends in `reti`.
- In all cases it then writes NR30 = 0 and TAC = 0, clears `wCh1On`–`wCh4On`, and writes **NR52 = 0** (sound off).

**Song 2 loops** because the game restarts it. At `$2C68`, after `MusicUpdate`, the game starts song 2 again when `wCh1On` = 0 and `wCurSong` = 2.

**Copies in other banks.** ROM0 `$3E00–$3FFF` is copied byte for byte to `$7E00–$7FFF` of banks 1–8. Since ROM0 is always mapped, only the ROM0 copy runs.

---

## 2. Music format (both games)

### 2.1 Streams

A stream is one start byte followed by events.

- **Start byte:** read as the first timer, so the first event waits that many frames + 1.
- **Event:** 3 bytes, type, value, length:

| Type | Value | AST | Babe |
|---|---|---|---|
| 0 | note 0–71, or `$48` = rest | note (per channel, §3) | note / rest (§4) |
| 1 | NRx1 | duty (ch1, ch2) | duty (ch1, ch2) |
| 2 | envelope | NRx2, used at the next trigger (ch1, ch2) | stored; written at the next rest (ch1, ch2) |
| 3 | NR10 | sweep (ch1) | sweep (ch1) |
| 4 | – | channel off | channel off |
| `$0A` | 0 | ignored: only the length counts | same |

**Timing.** When the channel's timer is 0, the driver reads an event, acts on it and loads the length into the timer. Otherwise it decrements the timer. So every event lasts **length + 1 frames**, and a command placed between notes costs a frame. In the data, commands come with length 0, or with the wait to the next note.

**Streams are stored back to back.** The length byte of a stream's final type-4 event is also the start byte of the next stream. The disassembly writes this as `snd_end v` (2 bytes) followed by the next stream's label and `snd_delay`.

**Macros** (`gourley_sound.inc`): `snd_delay`, `snd_note`, `snd_rest`, `snd_drum`, `snd_duty`, `snd_env`, `snd_sweep`, `snd_wait`, `snd_end`. Note names are `C_2` … `B_7`, and `NOTE_REST` = `$48`.

### 2.2 Notes

`FreqLo`/`FreqHi` hold 73 values, the 11-bit NRx3/NRx4 period, in separate low and high tables. The tables are byte-identical in both games.

- Entry 0 is `$02C` → 131072 / (2048 − 44) = 65.4 Hz = **C2**.
- Entries go up in semitones to entry 71 = B7.
- Entry `$48` (72) is `$7FF`. That is 131 kHz on a pulse channel, which is inaudible, so both drivers treat note `$48` as a rest.
- On the wave channel the same value sounds one octave lower (C1 for entry 0).

### 2.3 Wave

`WaveShape` holds 32 nibbles, one per byte, packed into wave RAM high nibble first.

- **AST** (`$3D11`): 0, 2, 4 … 14, 15, 12, 10 … 0, played twice. This is a triangle at twice the note frequency.
- **Babe** (`$3E:4330`): 17 × 0 then 15 × 15, a near-square wave. Two more `$0F` bytes follow that are not read. Channel 3 is never switched on by Babe's music.

---

## 3. AST driver (C)

### 3.1 `MusicStart`

1. `di`, maps bank $13.
2. Builds wave RAM from `WaveShape` (loop counters in the game globals `wLoopI`/`wLoopJ`, target address read from the const `ConstWaveRam` = `$FF30`).
3. Clears `$C594/5` and `$C584–$C587` (not used anywhere else) and the four positions.
4. Reads each stream's first byte into its timer and sets the positions to 1.
5. NR52 = $80, NR50 = $77, NR51 = $FF; all four channel flags and `wMusicOn` set to 1.
6. Ch2 vibrato state: phase 0, direction up, step 0, timer 0.
7. NR10 = 0, **NR12 = $64**, **NR22 = $F0**, NR30 = $80, **NR32 = $40** (half level).
8. Maps `wCurBank` back and calls `EnableInts`.

The streams are at fixed addresses in the code: `MusCh4` `$4000`, `MusCh1` `$4195`, `MusCh2` `$42F7`, `MusCh3` `$43BA`. Positions are 16-bit offsets from these. All arithmetic uses the const words `ConstOne`/`ConstZero`, which are shared with the game.

### 3.2 Channels (`MusicTick`, order ch1, ch2, ch3, ch4)

**Channel 1:**

- **Note:** NR13 = `FreqLo[n]`, NR14 = `FreqHi[n]` | $80. NR12 is not written, so the envelope is the last type 2 (or the initial `$64`).
- **Rest:** plays entry `$48`, i.e. a triggered, silent note.
- **Commands:** type 3 → NR10, type 2 → NR12, type 1 → NR11, type 4 → off.

**Channel 2:**

- **Note:** plays entry *n* − 12, one octave lower. A rest plays entry `$48` (no −12).
- NR23, then NR24 with trigger.
- Type 2 → NR22, type 1 → NR21, type 4 → off.
- **Vibrato that never runs** (`MusCh2Vibrato` `$3084`):
  - Every note but a rest sets `wCh2VibOn` and a 15-frame delay.
  - After the delay, `wCh2VibTimer` counts up every frame, and a step only happens when it wraps to 0, 256 frames later.
  - A note lasts at most 256 frames and resets the timer, so **no step is ever taken**. The emulator run confirms it.
  - A step would move the period by ±1 (never past `$7FF`/0) and rewrite NR23/NR24 without trigger. Every 4 steps the direction would follow the phase: up, down, down, up.

**Channel 3:**

- **Every type-0 event first writes NR51 = $BB**, which takes ch3 out of both terminals.
- **Note:** NR34 = 0, NR33 = `FreqLo[n]`, NR34 = `FreqHi[n]` | $80, then NR51 = $FF.
- **Rest:** NR51 stays $BB. So **a rest is done by panning**, and the wave keeps running muted.
- Type 4 → off. Other types do nothing.

**Channel 4 (drums):**

- **Only type 0 reads a value byte.** For any other type the second byte is taken as the length, so a non-zero type is a 2-byte event. The data only has type 0 and the final type 4.
- **Drums:**

  | Value | Name | NR41 | NR42 | NR43 | NR44 |
  |---|---|---|---|---|---|
  | 0 | `DRUM_LOW` | $3F | $81 | $42 | $80 |
  | 3 | `DRUM_HIGH` | $3F | $71 | $25 | $80 |

  `$48` and any other value do nothing.

### 3.3 Data

| Stream | Start | Events | Frames | Notes used | Commands |
|---|---|---|---|---|---|
| ch4 | 2 | 134 | 1648 | 45 × `DRUM_LOW`, 23 × `DRUM_HIGH`, 66 rests | – |
| ch1 | 0 | 117 | 1649 | C3–G5 (16 pitches) | duty $80/$00, env $87/$82 |
| ch2 | 0 | 64 | 1649 | C4–A6 written, sounding C3–A5 | duty $80, env $87 |
| ch3 | 2 | 86 | 1649 | D2–C3 written, sounding an octave lower | – |

The tune lasts 1,649 frames, **27.6 s**, and does not loop.

---

## 4. Babe driver (assembly)

### 4.1 `MusicSetup`

1. Stores the ch1 and ch2 pointers. **Bug at `$405B`:** `ld c,a` instead of `ld a,c`, so `wCh3Ptr` = (high byte of the ch3 word) × 256 + high byte of the ch2 word.
2. `LoadWave` (NR30 = 0).
3. Reads the first byte of each of the three streams into its timer.
4. Clears `wCh1Mute`–`wCh3Mute` (nothing ever sets them) and sets `wCh1On`–`wCh3On`.
5. NR52 = $85, NR30 = 0, NR51 = 0, NR50 = $77, NR51 = $FF, NR31 = $80, NR32 = $20, NR33 = 0.

It never sets `wCh4Ptr`, `wCh4On` or `wCh4Mute`.

| Song | ch3 word | Pointer actually used | What the driver does with it |
|---|---|---|---|
| 0 | `$712F` | `$716B` | 3 silent events, then a type 4 after 42 frames |
| 1 | `$65A4` | `$6565` | 12 events, 160 frames |
| 2 | `$5EB4` | `$5E5C` | 4 events, 159 frames |
| 3 | `$5806` | `$584D` | 13 events, 83 frames |
| 4 | `$6424` | `$6463` | 22 events, 221 frames |

### 4.2 Channels (`MusicUpdate`)

The event is read in one go (type → `wEvType`, value → `wEvValue`, length → timer), and the pointer is advanced by 3.

**Channel 1:**

- **Note:** NR12 = **$C0** (volume 12, no envelope), NR13, NR14 | $80, NR51 = $FF.
- **Rest (`$48`):** NR12 = `wCh1RestEnv`, without trigger.
- Type 1 → NR11. Type 2 → `wCh1RestEnv` (no register write). Type 3 → NR10. Type 4 → NR12 = 0, off.

**Channel 2:**

- Same as channel 1, but without type 3 and without the NR51 write.
- **Bug at `$41DE`:** after a note it jumps to the rest code instead of skipping it, so **NR22 = `wCh2RestEnv` is written right after every trigger**.

**What the type-2 values do.** They are $C2 or $C7 (volume 12, falling), so the intent was probably a release on rests. A write to NRx2 without a trigger does not restart the envelope, and its effect on the volume ("zombie mode") depends on the hardware revision. Rests are therefore not clean key-offs. For conversion, treat a rest as a note-off and the notes as constant volume 12 on both channels.

**Channel 3:**

- **4-byte steps:** type, a skipped byte, value, length (bug at `$422F`; the data uses 3-byte events).
- **Note:** NR42 = 0, NR43 = `FreqLo[n]`, NR44 = `FreqHi[n]` | $80. These are channel 4's registers. NR42 = 0 switches its DAC off, so the trigger makes no sound.
- **Type 4:** NR32 = 0, off.
- **It runs into channel 4's code only while counting down.** After reading an event it returns without running channel 4, and while `wCh3On` = 0 it returns before channel 4 as well. With the wrong pointer, channel 3 hits a type 4 within 42–221 frames (table above).

**Channel 4 (never runs):**

- **Drum 6** (`DRUM_HIGH`): NR41 $3F, NR42 $71, NR43 $25, trigger.
- **Drum 8** (`DRUM_LOW`): NR41 $3F, NR43 $42, trigger. Its NR42 write is **`ld [$0021],a`**, which writes to the MBC's RAM-enable register instead of `ldh [rNR42],a` (bug at `$42F2`).
- **Value 4:** NR42 = 0, off.
- `wCh4Mute` would skip the event.

### 4.3 Data

Every song has 4 streams in the order ch1, ch2, ch3, ch4, and the song table has 3 pointers. Songs are stored in the order 3, 2, 4, 1, 0.

| Song | Called from | ch1 frames | Length | ch1 / ch2 range | ch3 (bass) | ch4 (drums) |
|---|---|---|---|---|---|---|
| 0 | `$15EC`, `$169A`, `$173F`, `$2591`, `$3FC1` | 3,648 | 61.1 s | F4–Gs6 / D4–G5 | 444 events | empty |
| 1 | `$1719`, `$1BE6`, `$3E13` | 367 | 6.1 s | G3–E4 / B3–G4 | 36 | 60 |
| 2 | `$030C`, `$05CD`, `$08EA`, `$2C7B` (looped by the game) | 1,461 | 24.5 s | A2–G4 / Cs4–G5 | 120 | 304 |
| 3 | `$027F`, `$111B`, `$23BE` | 6,679 | 111.8 s | As3–E6 / C3–A6 | 218 | empty |
| 4 | `$10AE`, `$150F` | 277 | 4.6 s | B4–E5 / B4–F5 | 16 | 32 |

- **Commands.** Every song begins with `snd_duty $80` (song 3's ch2: `$C0`) and `snd_env $C2` (song 3: `$C7`) on ch1 and ch2.
- **Types `$0A`** appear in song 0 (ch1, ch3) and song 3 (ch3) as waits of up to 256 frames.
- **Stray and unreferenced bytes:**
  - 2 stray bytes `$03 $49` at `$5804` before `Song3_Ch3`.
  - After song 0, `$766A–$76F5` holds unreferenced leftovers:
    - three more empty streams;
    - a copy of the first 28 bytes of `Song0_Ch3`;
    - three short drum patterns, and the start of a fourth.

---

## 5. PCM

Both players use channel 3:

1. DAC off (NR30 = 0);
2. 16 bytes into wave RAM;
3. DAC on;
4. NR34 = `$87`: trigger, period `$700`, 2,097,152 / 256 = **8,192 samples/s**, 32 samples per block.

The samples are 4-bit unsigned, high nibble first. `tools\pcm2wav.py` writes them as 8-bit WAVs (level *n* → *n* × 17) at the length that is actually played.

### 5.1 AST

**`PlayPcmSfx(id, bank)`:**

1. stores `bank` in `wCurBank`;
2. through `PcmSfxJumpTable` (`$3D61`), sets `wPcmPtr`, `wPcmLen` (from a const word in `$3E46–$3E5B`) and `wPcmBank`;
3. calls `PlayPcm`.

An id above 11 replays the previous settings.

**`PlayPcm`** runs with interrupts off:

- **Per block:** NR30 = 0, 16 bytes, NR30 = $80, NR34 = $87, then a delay loop of `$022E` passes. One block takes **16,428 cycles** (255.3 blocks/s), slightly longer than the 32 samples last (16,384).
- **Before:** NR30 = 0, NR33 = 0. **After:** NR30, NR33 and NR34 = 0. Then `wCurBank` is mapped back and interrupts are enabled.
- **Effects on the rest of the game:**
  - Music and game are frozen while a sample plays.
  - NR32 is not touched, so samples play at half level once `MusicStart` has run (full level after `SoundInit` only).
  - Because NR30 stays 0, **the music's channel 3 stays silent after any PCM sound**: `MusicTick` never switches the DAC back on.

| Sound | Bank:address | Blocks | Bytes | Duration | Played by |
|---|---|---|---|---|---|
| sfx 0 | `$11:70C3` | 203 | 3,248 | 0.79 s | `PlayPcmSfx(0)` |
| sfx 1 | `$38:4000` | 284 | 4,544 | 1.11 s | `PlayPcmSfx(1)` |
| sfx 2 | `$20:70C3` | 173 | 2,768 | 0.68 s | `PlayPcmSfx(2)` |
| sfx 3 | `$30:70C3` | 150 | 2,400 | 0.59 s | `PlayPcmSfx(3)` |
| sfx 4 | `$28:70C3` | 209 | 3,344 | 0.82 s | `PlayPcmSfx(4)` |
| sfx 5 | `$34:4000` | 260 | 4,160 | 1.02 s | `PlayPcmSfx(5)` |
| sfx 6 | `$26:70C3` | 188 | 3,008 | 0.73 s | `PlayPcmSfx(6)` |
| sfx 7 | `$1C:70C3` | 189 | 3,024 | 0.74 s | `PlayPcmSfx(7)` |
| sfx 8 | `$1E:70C3` | 177 | 2,832 | 0.69 s | `PlayPcmSfx(8)` |
| sfx 9 | `$2E:70C3` | 159 | 2,544 | 0.62 s | `PlayPcmSfx(9)` |
| sfx 10 | `$22:70C3` | 209 | 3,344 | 0.82 s | `PlayPcmSfx(10)` |
| sfx 11 | `$24:70C3` | 182 | 2,912 | 0.71 s | `PlayPcmSfx(11)` |
| – | `$2A:4000` | 72 | 1,152 | 0.28 s | `$08:4A6E`, and replayed at `$08:4C01` |
| – | `$1F:4000` | 160 | 2,560 | 0.63 s | `$15:7A2B` |
| – | `$1D:4000` | 105 | 1,680 | 0.41 s | `$15:7B18` |
| – | `$14:4000` | 250 | 4,000 | 0.98 s | `$3F:46AE` |
| – | `$29:4000` | 135 | 2,160 | 0.53 s | `$3F:4728` |
| – | `$2F`, `$25`, `$27`, `$2D`:`4000` | 150 / 186 / 146 / 163 | | 0.59 / 0.73 / 0.57 / 0.64 s | `$3F:48C0` and `$3F:499A` (switches on `$C55C` / `$C55E`) |
| – | `$2B:4000` | 132 | 2,112 | 0.52 s | `$3F:499A` |

**Notes on the table:**

- **Shared length.** Sfx 4 and sfx 10 read the same length const (`$3E52`).
- **Length consts outside ROM0.** The lengths of the other 10 samples are const words in their callers' banks: `$08:7F25`, `$15:7EA6/7EA8`, `$3F:7CA2–7CAF`. They are part of the disassembly.
- **What follows each sample.** Every sample is followed by `$FF` or `$00` padding. In the `$70C3` banks the bytes before the sample belong to other game data.

### 5.2 Babe

**`PcmStart(a)`:**

1. copies `PcmTable[a]` (`$3F02`: address, length in bytes) to `wPcmPtr`/`wPcmLen`;
2. calls `PcmHwInit`: NR52 $85, NR30 0, NR51 0/$FF, NR50 $77, NR31 $80, NR32 $20, NR33 0, `wPcmOn` = 0, IE bit 2 (timer) on, TMA = $F0, TAC = $06;
3. sets `wPcmOn` = 1 and TAC = $04.

The timer then runs at 4096 Hz / 16 = **256 Hz**, or 512 Hz in double speed.

**Callers:** sample 0 at `$19F4`, sample 1 at `$01:4484` and `$01:4598`, sample 2 at `$1B5A`, sample 3 at `$30C2`. The word at `$3F00` is an unreferenced pointer to `PcmTable`.

**`PcmTimerIsr`:**

- Runs `PcmTick` (bank $1D) only while `wPcmOn` = 1 and **`wCurBank` = 1**.
- With any other bank mapped, the tick is skipped and channel 3 keeps looping its last 32 samples. `MusicStart` leaves `wCurBank` at $3E, so a sample stalls after a song start until the game maps bank 1 again.
- After the tick it maps `wCurBank` back and waits for STAT mode 0/1.

**`PcmTick`:**

- When `wDoubleSpeed` ≠ 0, it only works on every second call (parity in `wPcmParity`), so the block rate is 256 Hz in both speeds, matching the 8,192 samples/s of the channel.
- After each block, `wPcmLen` −= 16. When the result is negative: `wPcmOn` = 0, NR30 = 0, TAC = 0.
- So a sample plays **length / 16 + 1 blocks**: 0–16 bytes more than its table length.

| Sample | Address | Length | Blocks played | Bytes read | Duration |
|---|---|---|---|---|---|
| 0 | `$6040` | 1,456 | 92 | `$6040–$65FF` (16 bytes into sample 2) | 0.36 s |
| 1 | `$53E0` | 3,000 | 188 | `$53E0–$5F9F` | 0.73 s |
| 2 | `$65F0` | 1,176 | 74 | `$65F0–$6A8F` (8 bytes into sample 3) | 0.29 s |
| 3 | `$6A88` | 2,964 | 186 | `$6A88–$7627` (`PcmTail`) | 0.73 s |

`$5FA0–$603F`, after sample 1, is PCM-like data that is never read.

---

## 6. RAM

**AST** (`ast_ram.inc`, GBDK globals):

| Address | Name | |
|---|---|---|
| `$C56C/$C56D` | `wCh2FreqHi/Lo` | ch2 period (high byte includes the trigger bit) |
| `$C56F–$C576` | `wCh2Vib…` | delay, on, period copy (2), step, timer, phase, direction |
| `$C577–$C57A` | `wCh1Type`…`wCh4Type` | last event type |
| `$C57B–$C57E` | `wCh1Value`…`wCh4Value` | last value |
| `$C57F` | `wMusicOn` | sum of the channel flags |
| `$C580–$C583` | `wCh1On`…`wCh4On` | |
| `$C588–$C58F` | `wCh1Pos`…`wCh4Pos` | 16-bit offsets |
| `$C590–$C593` | `wCh1Timer`…`wCh4Timer` | |
| `$C596`, `$C598`, `$C59B` | `wPcmPtr`, `wPcmLen`, `wPcmBank` | |
| `$C59C` | `wCurBank` | game's bank shadow |
| `$C152`, `$C1E4/5` | `wMusicUpdateOn`, `wLoopI/J` | game variables used by the driver |

**Babe** (`babe_ram.inc`):

| Address | Name | |
|---|---|---|
| `$D109`, `$D10B`, `$D10D`, `$D10F` | `wCh1Ptr`…`wCh4Ptr` | |
| `$D112–$D115` | `wCh1Timer`…`wCh4Timer` | |
| `$D116–$D119` | `wCh1On`…`wCh4On` | |
| `$D11C`, `$D11D` | `wEvType`, `wEvValue` | shared by all channels |
| `$D11E`, `$D11F` | `wCh1RestEnv`, `wCh2RestEnv` | type-2 values |
| `$D120–$D123` | `wCh1Mute`…`wCh4Mute` | never set |
| `$D441`, `$D442`, `$D443`, `$D445` | `wPcmOn`, `wPcmParity`, `wPcmPtr`, `wPcmLen` | |
| `$CC10`, `$CEC5` | `wSongReq`, `wCurSong` | |
| `$CFEB`, `$CC0F` | `wCurBank`, `wBankShadow` | |
| `$CC58`, `$CE99`, `$CFFE` | `wDoubleSpeed`, `wPaused`, `wPcmKeep` | game variables |

---

## 7. Notes for conversion

- One frame = one VBlank (59.73 Hz). Every event lasts length + 1 frames, and a stream starts after start byte + 1 frames. A MIDI converter can use one tick per frame. `$0A` events are pure waits.
- **AST:**
  - ch2 sounds one octave below its note numbers, and ch3 (wave) one octave below the table's pulse pitch;
  - ch1's volume comes from the last type 2 (the first is `$87`);
  - ch3 rests are mutes, not note-offs of the wave;
  - drums 0 and 3 are the only noise sounds.
- **Babe:** only ch1 and ch2 are heard, at a constant volume of 12. To render what the composer wrote, play stream 3 as a wave bass (3-byte events from the table pointer, one octave below the names) and stream 4 as drums (6 = high, 8 = low). Their pointers are the bytes after the previous streams' ends, as laid out in `Babe_sound.asm`.
- **Neither driver loops.** Only Babe's song 2 is restarted by the game.

---

## 8. Verification

- **Byte-exact rebuild** of every range in `ast_ranges.txt` and `babe_ranges.txt` (`tools\verify.py`). This covers the code, tables and music data, the PCM length consts in banks 8, $15 and $3F, and all sample data.
- **Music vs emulator** (`tools\verify_emu.py`, PyBoy 2.9):
  - **Harness.** A small harness in WRAM runs the original ROM's own `MusicStart` and then `MusicUpdate` once per frame, with interrupts off.
  - **What is logged.** Hooks on every sound-register write instruction in the update code record (frame, register, value).
  - **The model.** A Python model of §3/§4 produces the same list.
  - **AST:** 1,700 frames, 886 writes, **0 frames differ**.
  - **Babe:** songs 0–4 for their full length + ~50 frames, 7,990 writes, **0 frames differ**. The run that first failed found the ch2 bug of §4.2.
  - **Sanity check.** With a deliberately wrong length rule (length instead of length + 1), the AST check reports 217 differing frames.
- **PCM vs emulator** (`tools\verify_pcm.py`): every sample is played through the game's own player.
  - **AST:** the 12 sounds go through `PlayPcmSfx(id)`, which also tests the switch and the const lengths. The 10 others go through `PlayPcm` with the callers' bank, address and length.
  - **Babe:** through `PcmStart` and the real timer interrupt.
  - **Checks.** At every block, wave RAM must hold the expected 16 bytes and the block count must match. **26 samples, all equal.**
  - **Babe block rate.** In double speed, 247–257 blocks/s were measured (frame-granular), which is the expected 256.
- **Not verified:** what each sound is used for in the game, how the type-2 "rest envelopes" sound on hardware, the exact timing of AST's busy-loop PCM, and anything on hardware.

---

## 9. Files (`GBAudioLab\Gourley\`)

| File | Contents |
|---|---|
| `rgbds\AST_sound.asm`, `ast_ram.inc` | AST: ROM0 sections (`PlayPcmSfx`, `SoundInit`, music + PCM code, tables, consts), bank $13 music, length consts, 22 `INCBIN` sample sections |
| `rgbds\Babe_sound.asm`, `babe_ram.inc` | Babe: `$0050` vector, ROM0 stubs and `PcmTable`, bank $3E driver + songs + leftovers, bank $1D `PcmTick` + samples |
| `rgbds\gourley_sound.inc` | registers, note names, stream macros |
| `rgbds\ast_ranges.txt`, `babe_ranges.txt` | compared ranges (bank, start, end) |
| `rgbds\pcm\*.bin`, `*.wav` | sample data (as `INCBIN`ed) and WAV renders (as played, 8,192 Hz) |
| `tools\gen_ast.py`, `gen_babe.py` | generate the `.asm`, `.inc`, ranges and `.bin` files from the ROMs |
| `tools\sm83.py`, `asmgen.py`, `streams.py`, `gbdis.py` | disassembler, emitter, stream formatter, plain disassembler |
| `tools\verify.py`, `verify_emu.py`, `verify_pcm.py`, `pcm2wav.py` | checks and WAV export (PyBoy needed for the `verify_*` emulator checks) |
| `logs\*.log` | output of the emulator checks |

Regenerate: `python tools\gen_ast.py "<AST rom>" rgbds\AST_sound.asm` and `python tools\gen_babe.py "<Babe rom>" rgbds\Babe_sound.asm`, with `gourley_sound.inc` written from `tools\streams.py` (`INC`).
