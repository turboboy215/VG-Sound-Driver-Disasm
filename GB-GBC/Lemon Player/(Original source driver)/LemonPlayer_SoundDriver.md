# Lemon Player (LP1) — Sound Driver

Documentation of **Lemon Player**, a homebrew Game Boy music player by G. Raimond ("Lemon"), 1999–2000. Songs are converted from 4-channel ProTracker/FastTracker MODs (64 rows per pattern), one MOD channel per Game Boy channel. The documentation is based on the two source versions in `GBAudioLab\LP`. The MOD converters (`mod2gb7`, `MOD2LP1`, `GB Song Creator`) are not covered, apart from how their output maps back to MOD values. The format is unrelated to the other engines in this project.

| | C version (`LP1c`) | ASM version (`LP1asm`) |
|---|---|---|
| Player | `LP1.297a.c` ("LP1 297a", last changed 26 Aug 2000) | `PLAYER.ASM` (port of LP1 297a by Tomasz "dox" Slanina, for ASMotor/RGBDS 1.x) |
| Song data | `fullos.c` (from `GB Song Creator v0.2.1b`): one `UWORD` array per pattern | `Song.inc` (from `MOD2LP1 Song Creator v0.01b`): `data_song_N:` with `DW` rows |
| Song order | `Songs_def.c`: `patern_definition()`, an if-chain the user writes | `Order.inc`: `l_order_table`, a list of pattern pointers |
| Example | `exemple.c` (GBDK 2.94, `Make.bat`) | `LEMON.ASM` (`COMPILE.BAT`, `LEMON.LNK`) |
| Song | *Fullos* by Lemon (`Fullos.mod`, 9 orders) | *Wierza* by wierza@extern.com.pl (`WIERZA.MOD`, 15 orders) |
| Bundled ROM | `lemon.gb`: 64 KB, MBC1+RAM, title `LEMON` | `LEMON.GB`: 32 KB, no MBC, title `LP`; plays **Fullos**, not Wierza (§7) |

`lemon_player_doc.txt` is the author's own user guide (for v2.95a).

## Summary

- **Fixed-grid tracker player.** Every row holds four 16-bit words, one per channel. A pattern is always 64 rows (512 bytes). There are no pattern breaks, jumps, speed changes or end markers: the song plays its orders in sequence and loops to the first one.
- **Row timing is set by the caller.** The ASM version plays one row every 7 vblanks (`l_tempo equ 7`). The C version plays one row per call of `music()`, and the example calls it every 7 frames. Rows only: there is no per-frame processing.
- **One word per channel per row:** note (7 bits), instrument (3 bits), effect type (2 bits), effect value (4 bits).
- **8 instruments per channel, hard-coded in the player:** duty + envelope for the pulse channels, a wave table for ch3, an NR43/envelope preset for noise.
- **Two effects:** volume (MOD `Cxx`) and pan (MOD `8xx`). Both also work on rows without a note.
- **Volume is per note.** A note without a volume effect always plays at full volume.
- **No song banking in the ASM player.** The data must be in the mapped bank (bank 1 at `$4000` in the example).

---

## 1. Interface

### 1.1 ASM version (`PLAYER.ASM`)

| Routine | `LEMON.GB` address | |
|---|---|---|
| `lemon_init` | `$01DB` | call once. Writes the `"LEMON"` signature, clears `l_step`, `l_patern`, `l_clock`, calls `l_stopmusic` and `l_patern_definition` |
| `lemon_play` | `$01EF` | call every vblank. Counts `l_clock`; on every 7th call plays one row |
| `l_stopmusic` | `$0192` | NR52 = `$8F`, NR51 = 0, NR50 = `$77`, all four pans to centre |
| `l_resetmusic` | `$01B2` | NR52 = 0, step = order = 0, pans to centre, then the same register writes as `l_stopmusic`. Not called |
| `l_voice_start` | `$0161` | shared row-entry reader (§3.1) |
| `l_effect_test` | `$022B` | effect handling (§5) |
| `l_instru_test` | `$03E4` | loads the instrument (§4) |
| `l_voice0` … `l_voice3` | `$05C3` / `$0610` / `$0659` / `$06A7` | per-channel register writes |
| `l_patern_definition` | `$06D3` | `l_data_song_ptr` = `l_order_table[l_patern]` |
| `l_initdataL` | `$06EA` | writes `"LEMON"` to `l_initdata`. Never read |
| `l_wave` | `$06FC` | 8 × 16 bytes, ch3 instruments |
| `l_frequencies` | `$077C` | 72 words |

The addresses are those of the bundled `LEMON.GB`, which was built from an earlier copy of `PLAYER.ASM` (§7). The routine order is the same in the current source.

**Set up by the user:**

- `l_tempo` (equate): frames per row.
- **Song length:** `ld a,9` near the top of `lemon_play` loads `l_nbr_patern` on every row. It must equal the number of entries in `l_order_table`.
- `l_order_table`: a `dw` list of pattern labels. It sits in bank 1 with the patterns (`section "ROM",CODE[$4000],BANK[1]`).
- **The vblank handler** at `$0040` saves AF/BC/DE/HL and calls `lemon_play`. The example enables only the vblank interrupt.

### 1.2 C version (`LP1.297a.c`)

| Function | |
|---|---|
| `stopmusic()` | same as `l_stopmusic` |
| `resetmusic()` | same as `l_resetmusic`. Not called |
| `music()` | plays one row (§3.2) |
| `patern_definition()` | in `Songs_def.c`: picks `data_song_ptr` from `song_nbr` and `patern` |

- **Timing.** The example's main loop counts `clock01` from 0 to 6 and calls `music()` when it is 0, after `wait_vbl_done()`. That is one row per 7 frames. The first row plays on the first frame.
- **Song settings in `music()`.** The function holds an if-chain on `song_nbr` that sets the ROM bank and `nbr_patern` (9 for Fullos).
  - It calls `ENABLE_RAM_MBC1` and `SWITCH_ROM_MBC1(1)` before the row and `DISABLE_RAM_MBC1` after it.
  - The bank is never restored.
- **Song selection.** `song_nbr` selects the song. Nothing in the player sets it, so the user's code must. It starts at 0.
- **Init.** The example sets `clock01` = `step` = `patern` = 0, then calls `stopmusic()` and `patern_definition()`.

---

## 2. Song data

### 2.1 Layout

```
pattern:  64 rows × 4 words (ch1, ch2, ch3, ch4), little-endian  = 512 bytes
word address = pattern + (row × 4 + channel) × 2
```

- **ASM:** `l_order_table` lists pattern pointers, one per order position. The same pattern can appear more than once.
- **C:** `patern_definition()` maps each order position to an array. `GB Song Creator` writes one array per order position, so repeated MOD patterns become repeated arrays (in `fullos.c`, `data_song_fullos7` and `…8` are identical).
- **`MOD2LP1`** writes one block per MOD *pattern* (`data_song_0` = MOD pattern 0), but always writes as many blocks as there are order positions. In `Song.inc`, blocks 8–14 are all zeros. `Order.inc` is written by hand.

### 2.2 Row word

| Bits | Field | |
|---|---|---|
| 15–9 | note | 0–71 = `l_frequencies` index; 72 (`$48`) = no note |
| 8–6 | instrument | 0–7 |
| 5–4 | effect | 0 = none, 1 = volume, 2 = pan, 3 = unused (§5.4) |
| 3–0 | effect value | |

Example: `$3F50` = note 31, instrument 5, volume effect, value 0. An empty cell is `$9000`.

**How the player reads the word:**

- **ASM:**
  - note = high byte >> 1;
  - effect = (low byte >> 4) & 3;
  - instrument = bits 6–7 of the low byte, with bit 0 of the high byte as bit 2.
- **C:** the same fields from `data_song >> 9`, `(data_song >> 4) & 3` and `(data_song >> 6) & 7`.
- **Instrument bits on a row without a note** are ignored. The converters write them as 0.

### 2.3 Notes and pitch

`l_frequencies` holds 72 period values (GB frequency register values, accurate to within 0.3 semitone).

| Index | Pulse pitch (ch1/ch2) | Wave pitch (ch3) | MOD note (from converter output) |
|---|---|---|---|
| 0 | C2 (65.4 Hz) | C1 | C-0 (period 1712) |
| 12 | C3 | C2 | C-1 (856) |
| 24 | C4 | C3 | C-2 (428) |
| 36 | C5 | C4 | C-3 (214) |
| 48 | C6 | C5 | C-4 (107) |
| 71 | B7 | B6 | B-5 |

- **MIDI note** = 36 + index on ch1/ch2, and 24 + index on ch3. There is no transpose.
- **Ch4 ignores the note value.** Any note other than 72 triggers the drum, and the pitch comes from the instrument.
- **Indexes 73–127 would read past the table.** Neither song uses them: the note range is 0–53.

---

## 3. Playback

### 3.1 One row

`lemon_play` / `music()` plays one row in this order:

1. **Per channel, in the order ch1, ch2, ch3, ch4:**
   1. read the word;
   2. run the effect (§5);
   3. if note ≠ 72, play the note.
2. **Step the row.** `step`+1. At 64, `step` = 0 and `patern`+1. When `patern` reaches `nbr_patern` it wraps to 0.
3. **Reload the data pointer** (`patern_definition`). This happens on every row.

**ASM detail.** In `l_voice_start`, a row with no note is ended by `add sp,2 / ret`: this drops the voice routine's return address, so control goes straight back to `lemon_play`.

### 3.2 Playing a note

**Common steps.** For every channel, the player:

- writes NR51 with that channel's bits clear and every other channel on both outputs (`$EE`, `$DD`, `$BB`, `$77`);
- writes the channel's registers;
- restores NR51 = `pan0 | pan1 | pan2 | pan3`.

**Per channel:**

| Channel | Registers written |
|---|---|
| ch1 | NR10 = 0, NR11 = duty, NR12 = envelope, NR13 = freq low, NR14 = `$80` \| freq high |
| ch2 | NR21 = duty, NR22 = envelope, NR23, NR24 = `$80` \| freq high |
| ch3 | NR30 = 0, NR34 = 0, wave RAM ← instrument (16 bytes), NR31 = `$FF`, NR32 = volume, NR30 = `$80`, NR33, NR34 = `$80` \| freq high |
| ch4 | NR41 = 1, NR42 = envelope, NR43 = noise, NR44 = `$80` |

**Details:**

- **Length counters are never enabled** (bit 6 of NRx4 is always 0), so the length bits in NR11/NR41 do nothing. Notes last until the next note, a volume-0 effect, or the end of their envelope.
- **Ch3 reloads its wave on every note,** even when the instrument has not changed.
- **The ch1/ch2 frequency high bits** are kept in `freqHI_v1` / `freqHI_v2` for the volume effect (§5.1).

### 3.3 Tempo

- **Rate:** one row per 7 frames is 59.73 / 7 ≈ 8.53 rows per second.
- **In MOD terms,** that is about 128 BPM at 4 rows per beat. In MIDI, 128 BPM with 4 rows per quarter note matches it to within 0.01 %.
- **The MOD's own speed and tempo are ignored.**

---

## 4. Instruments

The instrument fields are computed at note time, using `fx_volume` (§5) as the initial volume:

- **ch1/ch2:** envelope = `fx_volume` | low nibble. Low nibble 2 is a decrease at pace 2 ("sustain short"); 0 is no envelope ("sustain infinite"); 7 is a decrease at pace 7.
- **ch4:** the same, with pace 1 or 3.

### 4.1 Pulse (ch1, ch2)

| Inst | MOD inst | Duty ch1 (NR11) | Duty ch2 (NR21) | Envelope | Doc name |
|---|---|---|---|---|---|
| 0 | 1 / 9 | 12.5 % (`$07`) | 12.5 % (`$00`) | vol, −, pace 2 | inst1 sustain short |
| 1 | 2 / 10 | 25 % (`$47`) | 25 % (`$40`) | vol, −, pace 2 | inst2 sustain short |
| 2 | 3 / 11 | 50 % (`$87`) | 50 % (`$80`) | vol, −, pace 2 | inst3 sustain short |
| 3 | 4 / 12 | 12.5 % | 12.5 % | vol, held | inst4 sustain infinite |
| 4 | 5 / 13 | 25 % | 25 % | vol, held | inst5 sustain infinite |
| 5 | 6 / 14 | 50 % | 50 % | vol, held | inst6 sustain infinite |
| 6 | 7 / 15 | 12.5 % | **50 %** | vol, −, pace 7 | "create your instrument 7 here" |
| 7 | 8 / 16 | 12.5 % | **50 %** | vol, −, pace 7 | "create your instrument 8 here" |

- **Ch1 sweep:** NR10 is always 0.
- **MOD instrument numbers:** instrument *n* = MOD instrument (*n* + 1). Instruments 9–16 fold onto 1–8, so the user guide sorts FastTracker instruments "by 8".

### 4.2 Wave (ch3)

`wave[]` / `l_wave` holds eight 32-sample (16-byte) waves. The names come from the user guide. The guide also says new waves can be taken from the GameBee synthesizer's RGBDS output.

| Inst | Name | First bytes |
|---|---|---|
| 0 | synth 1 | `FF FF FF FF FF FD CB A8 …` |
| 1 | synth 2 | `FF FF FF FF B7 42 23 46 …` |
| 2 | synth 3 | `FF 89 CB 88 BA 78 99 77 …` |
| 3 | synth 4 | `F8 B8 A9 99 89 89 88 78 …` |
| 4 | flute 1 | `9B DE EF FF FF FE ED B9 …` (sine-like) |
| 5 | flute 2 | `AD FF FF FF FF FF FF DA …` |
| 6 | lead 1 | `FF FE DD CC BB AA 99 88 …` (sawtooth) |
| 7 | flute high | `BE EC BA 98 76 54 31 14` ×2 (two saw cycles, sounds an octave up) |

Ch3 volume comes from the effect (§5.1). The default is `$20` (100 %).

### 4.3 Noise (ch4)

| Inst | Name | NR43 | Envelope |
|---|---|---|---|
| 0 | bass drum | `$55` (15-bit) | vol, −, pace 1 |
| 1 | hihat | `$01` | vol, −, pace 1 |
| 2 | snare | `$52` | vol, −, pace 1 |
| 3 | cymbal | `$02` | vol, −, pace 3 |
| 4 | laser tom high | `$58` (7-bit) | vol, −, pace 1 |
| 5 | laser tom mid | `$59` (7-bit) | vol, −, pace 1 |
| 6 | laser tom low | `$5A` (7-bit) | vol, −, pace 1 |
| 7 | strange reflect | `$4F` (7-bit) | vol, −, pace 3 |

---

## 5. Effects

`effect_test` runs for every word, with or without a note. It always sets the shared variable `fx_volume`, which `instru_test` then uses as the note's volume.

| Effect | `fx_volume`, ch1/ch2/ch4 | `fx_volume`, ch3 (NR32) |
|---|---|---|
| 0 none | `$F0` | `$20` |
| 1 volume | value << 4 | value 0 → `$00`, 1–5 → `$60` (25 %), 6–10 → `$40` (50 %), 11–15 → `$20` (100 %) |
| 2 pan | `$F0` | `$20` |
| 3 | not changed (§5.4) | not changed |

### 5.1 Volume (1)

- **MOD side:** `C00`–`C40`. The converter output matches value = ⌊param × 15 / 64⌋ (`C04` → 0, `C06` → 1, `C0D` → 3).

**With a note:** the note plays at that volume, as in the table.

**Without a note,** the effect changes the playing note:

| Channel | Writes |
|---|---|
| ch1 | NR12 = (`snd_env0` & `$0F`) \| vol, then NR14 = `freqHI_v1` \| `$80` |
| ch2 | NR22 = (`snd_env1` & `$0F`) \| vol, then NR24 = `freqHI_v2` \| `$80` |
| ch3 | NR32 only, with no retrigger: a smooth 4-step fade |
| ch4 | NR42 = (`snd_env3` & `$0F`) \| vol, then NR44 = `$80` |

- **Ch1/ch2:** the note is retriggered at the same pitch, since NRx3 is not rewritten. On a decaying instrument, each volume step is a new attack at the lower level.
- **Ch4:** the drum is retriggered at the new volume.
- **Value 0** gives NRx2 `$00`–`$07`. With an envelope that decreases or is held, that switches the channel's DAC off, which is a key-off (ch3: NR32 = 0 mutes it).

### 5.2 Pan (2)

- **MOD side:** `800`, `880`, `8F0`.

| Value | Pan bits (ch*n*) | Result on hardware |
|---|---|---|
| 0 | right bit only (`$01`, `$02`, `$04`, `$08`) | **right** |
| 8 | both (`$11`, `$22`, `$44`, `$88`) | centre |
| F | left bit only (`$10`, `$20`, `$40`, `$80`) | **left** |
| other | no change | |

- **The user guide has left and right swapped.** It says `800` = left, but NR51 bits 0–3 feed the right output.
- **The pan stays** until the next pan effect, including across a song loop. Only `stopmusic`/`resetmusic` restore centre.
- **When NR51 is written:**
  - with a note: at the end of the note write;
  - without a note: immediately.
- **Volume:** a pan effect on a note row also means full volume, since it sets `fx_volume` as in the table above.

### 5.3 What is not supported

No arpeggio, portamento, vibrato, set speed, pattern break, position jump or sample volume. A MOD note without `Cxx` plays at full volume whatever its sample volume is.

### 5.4 Effect type 3

Type 3 leaves `fx_volume` as the previous channel set it, since `fx_volume` is shared. For ch1 that is the previous row's ch4 value. The converters never write type 3.

---

## 6. RAM

### 6.1 ASM version (`SECTION "LemonVars",BSS`, in source order)

| Variable | Size | `LEMON.GB` | |
|---|---|---|---|
| `l_initdata` | 5 | `$C000` | `"LEMON"`, never read |
| `l_fx_pan0`–`3` | 1 each | `$C005`–`$C008` | NR51 bits per channel |
| `l_snd_swp0`, `l_snd_lngh0`, `l_snd_env0`, `l_snd_cons0` | 1 each | `$C009`–`$C00C` | ch1 NR10–NR12, NR14 high bits |
| `l_snd_lngh1`, `l_snd_env1`, `l_snd_cons1` | 1 each | `$C00D`–`$C00F` | ch2 |
| `l_snd_lngh3`, `l_snd_env3`, `l_snd_poly3`, `l_snd_cons3` | 1 each | `$C010`–`$C013` | ch4 NR41–NR44, copied in order |
| `l_nbr_patern` | 1 | `$C014` | song length |
| `l_patern` | 1 | `$C015` | order position |
| `l_voice` | 1 | `$C016` | channel being read |
| `l_data_song_ptr` | 2 | `$C017` | current pattern |
| `l_data_song` | 2 | `$C019` | current word |
| `l_gb_freq` | 1 | `$C01B` | note |
| `l_freqHI`, `l_freqLOW` | 1 each | `$C01C`, `$C01D` | |
| `l_fx_volume`, `l_fx_value` | 1 each | `$C01E`, `$C01F` | |
| `l_step` | 1 | `$C020` | row |
| `l_clock` | 1 | `$C021` | frame counter |
| `l_freqHI_v1`, `l_freqHI_v2` | 1 each | – | added by the volume fix (§7); not in `LEMON.GB` |

### 6.2 C version

The C version has the same variables as globals: `step`, `patern`, `nbr_patern`, `song_nbr`, `data_song_ptr`, `fx_pan0`–`3`, `snd_*`, `freqHI_v1/v2`.

**Song data in `lemon.gb`.** The song arrays are not `const`, so GBDK 2.x places them in WRAM and fills them at start-up with generated code (`ld de,…` / `ld a,n` / `ld [de],a` sequences in bank 1). The ROM has no data copy of the patterns, the wave table or the frequency table to extract.

---

## 7. Quirks and version differences

1. **The bundled `LEMON.GB` is not built from the bundled ASM files.**
   - **It plays Fullos.** The 9 Fullos patterns are at bank 1 `$4000–$51FF`, and the order table at `$5200` has 9 pointers, `$4000`, `$4200` … `$5000`.
   - **It has the old volume code.** Without a note, it does `ldh a,[NR14] / or $80 / ldh [NR14],a` (the same for NR24). The current source writes `freqHI_v1/v2 | $80` instead.
   - **Effect of the old code:** on hardware NR14/NR24 read back `$BF` (only bit 6 is readable, and it is 0 here). So the old code writes `$BF`, which sets the frequency high bits to 7: every volume change without a note makes the pitch jump up sharply. Emulators that return the last written value hide this.
   - The C source's changelog (26 Aug 2000) describes exactly this fix: "a bug in volume update, that trashed the frequencies in voice 1 and 2 on real GB". `lemon.gb` (31 Jul 2000) also predates it.
2. **`Song.inc` / `Order.inc` (Wierza) do not play as converted.**
   - **Song length.** The player's `ld a,9` keeps the song at 9 orders, but `Order.inc` has 15. So orders 9–14 (patterns 5, 6, 6, 6, 6, 7) never play.
   - **First orders.** `Order.inc` starts `0, 0, 0`, while the MOD's order list starts `1, 1, 0`. Pattern 1 is never used.
   - **Unused blocks.** `data_song_8`–`14` are unused all-zero blocks. Played, they would retrigger every channel on note 0 (C2) every row.
3. **ASM instrument 6/7 test (ch1).** The code at `.n05` is `cp 6 / cp c / jr nz`. The second `cp` compares C with itself, so instrument 7 always runs instrument 6's code. Both are identical, so nothing changes.
4. **C if-chains.** In `instru_test`, instruments 3 and 4 are tested with `if` instead of `else if`. This is harmless.
5. **NR51 during note writes.** For the few cycles of each note write, every other channel plays on both outputs, whatever its pan (§3.2).
6. **Shared `fx_volume`.** It is set fresh on every word (§5), so a volume effect never carries over to the next note.
7. **The C `music()` switches to ROM bank 1 on every row** and does not switch back.

---

## 8. Notes for conversion

- **Pitch:** MIDI = 36 + note on ch1/ch2, 24 + note on ch3. Ch4 is a drum kit: map instruments 0–7 to percussion keys.
- **Timing:** 7 frames per row, 64 rows per pattern, `nbr_patern` orders. Loop back to order 0. The pattern list must come from `l_order_table` or `patern_definition()`, since the data has no order list of its own.
- **Velocity:**
  - **ch1/ch2/ch4:** `$F` unless a volume effect is on the same row.
  - **ch3:** 3 levels (100 / 50 / 25 %).
- **Volume without a note:** a retrigger on ch1/ch2/ch4, a level change on ch3, and a note-off at value 0.
- **Pan:** 0 = right, 8 = centre, F = left. The pan stays until changed.
