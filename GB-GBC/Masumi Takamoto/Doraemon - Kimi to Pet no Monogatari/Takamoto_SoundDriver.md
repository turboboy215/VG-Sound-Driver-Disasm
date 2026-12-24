# Masumi Takamoto — Sound Driver (Doraemon - Kimi to Pet no Monogatari)

Disassembly and documentation of the sound driver in *Doraemon - Kimi to Pet no Monogatari (J) [C][!].gbc*, written by Masumi Takamoto.

| | |
|---|---|
| ROM | 1 MB, MBC5 + RAM + battery, GBC (also runs on DMG: `$0143` = `$80`) |
| Driver code | ROM0 `$3000–$3DE4` (3,557 bytes) |
| Driver tables | ROM0 `$3DE5–$3FDC`: periods, 4 waves, 10 envelopes, song table |
| Music | banks `$1D–$20`, 47 songs (+ 1 unreferenced song and 2 cut-off copies), **LZ-compressed** |
| Sound effects | bank `$20`, `$55A2–$5D55`, 72 effects (not compressed) |
| RAM | WRAM `$DE00–$DF0D` |
| Disassembly | `rgbds\DKP_sound.asm` (driver and all data), `rgbds\music\songNN.asm` (the decompressed music) |
| Rebuild | **byte-identical**: 60,723 bytes in 5 ranges; all 48 music files equal the decompressed ROM data (135,405 bytes) |

Build with RGBDS 0.9.1 (no warnings with `-Wall`):

```
rgbasm -Wall -I rgbds -o build\DKP.o rgbds\DKP_sound.asm
rgblink -o build\DKP.gb build\DKP.o
python tools\build.py          (assembles everything and compares it with the ROM)
```

The driver code uses no macros; RAM fields and registers are named (`wChannel0 + CH_WAIT`, `rNR12` …). The sound data is written with macros (§9).

## Summary

- **Four music channels** (pulse 1, pulse 2, wave, noise), one per sound channel, and **two sound effect channels** (pulse 1 and noise) that take over the music channel while they run.
- **The music is compressed.** Each channel is a chain of blocks; each block is an LZSS stream (32-byte ring per channel, 5-bit position, 3-bit length) that the driver decodes byte by byte while it plays (§4).
- **Events** (once decompressed): a byte with bit 7 set is a wait (0–127 ticks); `$01`–`$08` are commands (note, release, instrument/wave, tempo, next block, end …). A note byte is the MIDI note number; bit 7 means a velocity byte follows (§3).
- **Tempo:** a tick happens in a frame when a counter, increased by the tempo each frame, passes 150. At tempo 75 that is every other frame (29.9 ticks per second), at 150 and above every frame (§5.2).
- **Envelopes** (10, in ROM0) are lists of (time, NRx2) pairs with loops and a release part. Each step retriggers the channel. Time and volume are both scaled by the note's velocity / 16 (§6).
- **Pulse duty is always 12.5 %** (NRx1 = `$3F` after every envelope step). The wave channel plays at 50 % volume with wave 2 (square) in all songs.
- **Sound effects** run one step per frame, with their own envelopes, periods written directly and a sweep (§7).
- **Quirks** (§5.6): the end command on a pulse or noise channel ends the whole `SoundUpdate` (a stack bug); after `next_block` the wave channel, and after `instr` the noise channel, read the rest of that read with the pulse command table; pulse 2's envelope skips ticks; envelope times are multiplied with 8-bit shifts.
- **Verified** in PyBoy (§11): a Python model written from this document reproduces every sound register write *and the driver's RAM after every call*: every song for 3,000 updates, every sound effect, 40 random mixes, 13 synthetic runs (497,447 writes, 0 differences).

---

## 1. Interface

### 1.1 Entry points

| Routine | Address | |
|---|---|---|
| `SoundInit` | `$3011` | clears `$DE19–$DF0D`, sound on, wave 0 loaded, table pointers set (§1.2) |
| `SoundUpdate` | `$3043` | one update (call once per frame) |
| `MusicPlay` | `$3C53` | a = song number (0–46) |
| `SfxPlay` | `$3BE5` | a = sound effect number (0–71) |
| `MusicStop` | `$3D5B` | music off, NR12 = NR22 = NR42 = 0, `ResetSoundHardware` |
| `SfxStop` | `$3D6C` | stops both sound effect channels (§7.4) |
| `MusicStatus` | `$3D16` | a = the four channels' waits ORed (0: the song has ended) |
| `SfxStatus` | `$3D3D` | a = the two sound effect waits ORed |

`$3000` holds a word `$0008` (a version number?) and `$3002` a jump table of five `jp`s: `SoundInit`, `SoundUpdate`, `MusicPlay`, `SfxPlay`, `MusicStop`. The game does not use it; it calls the routines directly.

The driver maps its banks itself (MBC5, `$2000` = bank, `$3000` = 0):

- `MusicPlay` maps the song's bank; every music read maps [`wSongBank`] again.
- `SfxPlay` maps bank `$20` and, at its end, bank `$1D` (a constant, whatever bank the song is in). `SoundUpdate` ends with bank `$20` mapped.
- So the caller must restore its own bank; the game's wrappers do (§1.3).

### 1.2 SoundInit and ResetSoundHardware

`SoundInit`: `$DE19–$DF0D` = 0 (the channel and effect records, the tables, the rings; not `$DE00–$DE18`), `ResetSoundHardware`, then `wSongBase` = `$4000`, `wSongTable` = `$3F46`, `wSfxTable` = `$55A2`.

`ResetSoundHardware` (`$3DA9`, also called by `MusicStop`): `wEnvTable` = `$3EED`; `LoadWave(Wave0)` (NR30 = 0, 16 bytes to wave RAM; NR30 stays 0); NR52 = `$80`, NR50 = `$77`, NR51 = `$FF`.

### 1.3 Callers in the game

| | Address | |
|---|---|---|
| `SoundUpdate` | VBlank handler, `$0361` | every frame, unless the handler is re-entered ([`$C4A5`] ≠ 0) |
| | timer handler, `$0F18` | only while the LCD is off; the game never enables the timer (TAC = `$F8`), so this never runs |
| Music wrapper | `$0EBE`, a = song + 1 | 0: `MusicStop`. The same song as [`$C5D1`]: nothing. Otherwise: `MusicStop`, `wTempoCount` = 0, [`$C5D1`] = a, `MusicPlay(a − 1)` (interrupts off) |
| Sound effect wrapper | `$0E98`, a = effect + 1 | `SfxStop`; then, if a ≠ 0, `SfxPlay(a − 1)` |
| Status | `$0EF6`, `$0EFA` | `MusicStatus`, `SfxStatus` |
| `SoundInit` | `$019D` | at boot |

The wrappers save and restore the game's bank ([`$C5B9`]). Measured in PyBoy: one `SoundUpdate` per frame (59.73 Hz), single speed.

### 1.4 MusicPlay

1. `wBusy` bit 1 is set (a `SoundUpdate` in an interrupt does nothing meanwhile) and cleared at the end.
2. The song table entry (`SongTable` + 3 × a, 8-bit index: songs 86 and above wrap) gives the bank (to `wSongBank`, mapped) and the header offset from `$4000`.
3. For each channel, `StartChannel` (§4.4) sets up the stream of its first block, with wait = 1, and the record's flags = 0.
4. `wTempo` = 60 (the songs set their own with `tempo` at once), `wMusicOn` bit 0 set.

Not reset: the previous song's notes keep sounding until the new notes come; velocity, envelope pointer and envelope state come from the previous song (the songs set them before their first note); `wTempoCount` (the game's wrapper clears it).

---

## 2. Data layout

### 2.1 Song table and headers

```
SongTableHeader: db "SEQ0000", 0, 0, 0   ; $3F46, skipped (MusicPlay adds $0A)
SongTable:       db bank / dw header - $4000     ; 47 entries
```

Song header (10 bytes):

```
db $00, $04                     ; not used (byte 1 is copied to wSongByte1, never read)
dw ch0 - $4000, ch1 - $4000, ch2 - $4000, ch3 - $4000
```

### 2.2 Blocks

Each channel is a chain of blocks:

```
db $00, $00         ; byte 0 goes to CH_HDR, never used
dw length           ; length of the compressed data
db ...              ; compressed data: $03, then the bit stream (§4)
dw link             ; 0: the next block follows right here; otherwise the next block is at $4000 + link
```

A channel reads its block until the event `next_block` (`$07`), then goes to the link. Most songs have one block per channel that links back to itself (the loop); songs 40–42 and 45 have an intro block and a looping block; songs 2, 32–34, 43, 44 and 46 end with `snd_end` (44 and 46 after two blocks). All four channels of a song have the same length in ticks.

The decompressed block is exactly the events up to and including the final `next_block` or `snd_end`.

### 2.3 Banks

| Bank | Contents | Free |
|---|---|---|
| `$1D` | songs 0–10, `$4000–$7C51`; `$7C52–$7FFF` an older version of song 11, cut off by the bank end | – |
| `$1E` | songs 11–25, `$4000–$798B`; `$798C–$7FFF` an older version of song 26, cut off | – |
| `$1F` | songs 26–41, `$4000–$7F14`; `$7F15–$7FFF` the start of a song like 42/43, cut off | – |
| `$20` | songs 42–46 `$4000–$5485`; an unreferenced complete song `$5486–$55A1`; sound effects `$55A2–$5D55` | `$5D56–$7FFF` |

The cut-off copies have channels 1 and 2 identical to the later songs 11 and 26; channel 0 differs. They look like left-overs of an earlier build, where these songs did not fit and were moved to the next bank. They are not reached.

---

## 3. Music events

### 3.1 Commands

The decompressed stream is read until a wait. The command byte indexes a jump table per channel type; there is no range check (bytes `$00` and `$09–$7F` jump through table entry 0, which is `$0000`, or past the table; the data uses only `$01–$08`).

| Byte | Macro | Pulse (ch 0, 1) | Wave (ch 2) | Noise (ch 3) |
|---|---|---|---|---|
| `$80`+*n* | `wait n` | wait *n* ticks, end the read | same | same |
| `$01` *n* [*v*] | `note n[, v]` / `noise x[, v]` | note *n* (§3.2) | note *n* (§3.3) | NR43 = *x* & `$7F` (§3.4) |
| `$02` | `release` / `wave_off` | envelope to its release part (§6.3) | NR33 = `$FF`, NR34 = `$07` | release; if the envelope has none, the rest of this read uses the pulse table |
| `$03` *x* | `cmd3 x` | no effect | no effect | no effect |
| `$04` *x* | `instr x` / `wave x` | envelope *x* | `LoadWave(WaveTable[x])` | envelope *x*, then the rest of this read uses the **pulse table** |
| `$05` | `cmd5` | no effect | no effect | no effect |
| `$06` *x* | `tempo x` | `wTempo` = *x* | same | same |
| `$07` | `next_block` | next block (§4.4) | next block, then the rest of this read uses the **pulse table** | same as wave |
| `$08` | `snd_end` | NRx2 = 0, the channel stops, **`SoundUpdate` returns at once** (§5.6) | NR32 = 0, the channel stops | as pulse (it is the same routine) |

*n* and *x* in the table are the next bytes of the decompressed stream. In the note commands, bit 7 of the note byte means a velocity byte follows (`CH_VEL` = *v*).

"The rest of this read uses the pulse table": the routine jumps into the pulse channel's read loop (`ReadPulse.loop`) and stays there until the wait. Then the next read starts with the channel's own table again. In the data:

- every time the wave channel loops (and in songs 40–42, 45 and 46 at the start of its second block), its first read uses the pulse table: in 36 songs the block starts with `wave 2`, which then acts as `instr 2` (the wave is not loaded again), and in 35 a note follows, which is then a pulse note on the wave registers (§3.3);
- the noise channel has `instr` before 26 noise notes in the first pass of 26 songs (and again at every loop); these are read as pulse notes (§3.4).

### 3.2 Pulse notes

1. `CH_ENV_INDEX` = 0, `CH_ENV_COUNT` = 1.
2. If a sound effect has the channel (`CH_FLAGS` bit 3), nothing else. Otherwise:
3. NRx3 = period low, NRx4 = period high | `$80` (trigger), `CH_NRX4` = the same;
4. `CH_FLAGS` bit 2 (envelope on), `CH_ENV_INDEX` = 1, `CH_ENV_COUNT` = 1.

The envelope runs in the same update (§6), so a note writes NRx3, NRx4, then NRx2, NRx4 (trigger again), NRx1 = `$3F`.

**Pitch.** The period is `PeriodTable`[*n* − `$21`]: the note byte is the MIDI note number (`$21` = A1, `$45` = A4, 440 Hz). The table has 96 entries; the first three (A1–B1) are 0. Notes below `$21` read past the table (the index is (*n* − `$21`) & `$FF`); the data uses them only on the noise channel (§3.4). The music uses `$2B`–`$6A` on the pulse channels (G2–A#7).

### 3.3 Wave notes

`WaveNote`: NR31 = 0, NR33 = period low, NR30 = `$80`; NR34 = period high, **with the trigger bit only if NR52 says the wave channel is off**; NR32 = `$40` (50 %); NR30 = `$80`. `CH_FLAGS` bit 2, index and count = 1 (not used: the wave channel has no envelope).

So after the first note the wave channel is not retriggered; notes only change the period, until `wave x` turns the DAC off (NR30 = 0) and the next note triggers again. `wave_off` sets the highest period (inaudible).

The data's waves are all one cycle long, so the wave channel sounds an **octave below** the pulse channels for the same note byte. Every song selects wave 2 (a square wave) at its start.

**Notes after `next_block`** (pulse table): NR33 = period low, NR34 = period high | `$80`, i.e. a retrigger, without the NR30/NR32 writes. No envelope runs for channel 2.

### 3.4 Noise notes

`NoiseNote`: `CH_ENV_INDEX` = 0, count = 1, NR43 = byte & `$7F`, `CH_NRX4` = `$80`, envelope on, index = count = 1. The envelope then writes NR42, NR44 = `$80`, NR41 = `$3F`.

NR43 values in the data: `$10` (6,251 times), `$11`, `$30`, `$37`, `$39`, `$3C`, `$40`, `$48`, `$4A`, `$4F`.

**After `instr`** the rest of the read uses the pulse table, so a noise note right after it is a pulse note: NR43 = period low, NR44 = period high | `$80`. In the data this happens 26 times, always after `instr 1`:

| Byte | Meant as | Written | Effect |
|---|---|---|---|
| `$10` (20×) | NR43 `$10` | NR43 = `$5A`, NR44 = `$B1` | index (`$10` − `$21`) & `$FF` reads the song table at `$3FC3`; bit 6 of NR44 enables the length counter, and NR41 = `$3F` makes the hit about 4 ms long |
| `$3C` (3×) | NR43 `$3C` | NR43 = `$0B`, NR44 = `$86` | |
| `$30`, `$11`, `$37` | | NR43 = `$16`, `$1F`, `$63` | |

---

## 4. Compression

### 4.1 Format

A block's data is a format byte `$03` (skipped by the driver) and an MSB-first bit stream of tokens:

| Bits | Token |
|---|---|
| `1` *bbbbbbbb* | literal byte |
| `0` *ppppp* *lll* | copy *l* + 2 bytes (2–9) from ring position *p* − 1 |

The decoder keeps a 32-byte ring per channel (`wRing0–3`), filled from index 0 when the block starts. A copy reads from index *p* − 1 and on, wrapping at 32; overlapping copies (a source within the bytes being written) work as usual.

- *p* = 0 would read `wRingPtr` + 255 (outside the ring; only the first byte, then index 0). The data never has it.
- The bit stream ends with 6 to 13 zero bits (the length is 1 + (bits + 13) / 8 bytes).

### 4.2 Bit reader

`wWork + CH_BITS` holds the bits with a 1 below them as an end mark (refilled from the stream with `scf` / `rl`). Reads of 1, 3, 5 and 8 bits go through one unrolled routine (`Read8Bits` and its entries `.bit4`, `.bit6`). An 8-bit read that starts with the buffer empty reads a whole byte (byte aligned), which gives the same bits.

### 4.3 Reading

`GetByte` (`$38D0`): if the ring's read index equals its write index, decode one token (one literal, or 2–9 bytes); then return the byte at the read index. So the ring is filled a token at a time as the events are read.

### 4.4 Starting a block

- `StartChannel` (`MusicPlay`): pointer = block + 4, `CH_HDR` = block byte 0, `CH_BLOCK` = block + 4, wait = 1, ring indices and bits = 0, then an 8-bit read skips the `$03`. (That read uses the bit buffer of `wWork`, left from the last channel processed; it still consumes exactly the one byte, because a leftover buffer holds at most 7 bits.)
- `next_block` (`$07`): the link is read at `CH_BLOCK` + length; 0 means the block header right after the link, otherwise `$4000` + link. Ring indices and bits = 0, and the `$03` is skipped.

### 4.5 The compressor

`tools\lz.py` compresses with an Okumura-style LZSS (binary tree, N = 32, F = 9, threshold 1, position 0 never used). Its output decodes correctly for every block, and it reproduces **126 of the 212 original blocks byte for byte** (the rest differ in the choice between equal matches; the total is 84 bytes smaller). The original compressor:

- never uses position 0, and never searches at ring position 31 (encoder position 0), which suggests position 0 was its tree's "no node";
- uses distances of at most 23 (= N − F), with overlap;
- prefers, among equal matches, the one its tree finds last.

The disassembly keeps the original compressed bytes; `tools\lz.py c` gives a valid stream for a changed block.

---

## 5. Sequencer

### 5.1 Records

Music channels (`wChannel0–3`, 16 bytes) and the work copy `wWork`:

| Offset | Name | |
|---|---|---|
| 0–1 | `CH_PTR` | compressed stream pointer |
| 2 | `CH_HDR` | block header byte 0 (unused) |
| 3–4 | `CH_BLOCK` | start of the block's compressed data |
| 5 | `CH_WAIT` | ticks to the next read; 0 = the channel is stopped |
| 6 | `CH_VEL` | velocity (only bits 0–4 are used) |
| 7 | `CH_ENV_COUNT` | frames (or ticks, §6.4) to the next envelope step |
| 8–9 | `CH_ENV_PTR` | envelope |
| 10 | `CH_ENV_INDEX` | position in the envelope |
| 11 | `CH_FLAGS` | bit 2: envelope running; bit 3: a sound effect has the channel |
| 12 | `CH_NRX4` | period high byte; bit 7: retrigger at the next envelope step |
| 13, 14 | `CH_RING_W`, `CH_RING_R` | ring write and read index |
| 15 | `CH_BITS` | bit buffer |

Sound effect records (`wSfx1`, `wSfx4`) use bytes 0–12 the same way (§7.1).

A channel is processed by copying its record to `wWork` (`LoadChannel`, all 16 bytes) and back (`SaveChannel`). Between reads only bytes 7–12 are copied (`LoadEnvState`). `wWork` keeps whatever the last channel left in the other bytes, which matters for one check (§6.2).

### 5.2 Tempo

Every `SoundUpdate` with the music on:

```
c = 0
a = tempo;           if a >= $95: c++, a -= $96
a = a + count;       if carry: c++
                     if a >= $95: c++, a -= $96
count = a
```

If c > 0, one **tick** (§5.3), even when c is 2. Otherwise the "no tick" step (§5.4).

So a tick comes in a fraction tempo / 150 of the frames; at 150 and above (or 149, see below) in every frame. Ticks per second = 59.73 × min(tempo, 150) / 150:

| Tempo | 55 | 60 | 70 | 75 | 80 | 90 | 107 | ≥ 149 |
|---|---|---|---|---|---|---|---|---|
| Ticks/s | 21.9 | 23.9 | 27.9 | 29.9 | 31.9 | 35.8 | 42.6 | 59.73 |

The comparison is with `$95` (149) but `$96` (150) is subtracted: a count of exactly 149 becomes 255 and gives a tick in the next frame too. Tempos in the data: 55–142, 150 and 170.

The `tempo` command changes the global tempo at once, for all channels; the songs change it often (1,190 commands, all on channel 0).

### 5.3 A tick

For channels 0–3 in order, if `CH_WAIT` ≠ 0: wait − 1, and

| | wait reaches 0: read | wait not 0 |
|---|---|---|
| Pulse 1 | `LoadChannel`, read events, envelope step, `SaveChannel` | envelope step |
| Pulse 2 | the same | **nothing** (bytes 7–12 copied in and out) |
| Wave | `LoadChannel`, read events, `SaveChannel` (no envelope) | nothing |
| Noise | as pulse 1 | envelope step |

Then the sound effects (§7). A stopped channel (wait 0) is skipped.

### 5.4 Frames without a tick

Envelope steps for pulse 1, pulse 2 and noise (also for stopped channels: see §6.2), then the sound effects. The wave channel is not touched.

### 5.5 Reading

The events are read until a wait (`$80`+): `CH_WAIT` = *n*. A wait of 0 (`$80`) stops the channel (wait 0 is "stopped"); the data has none.

### 5.6 Quirks and bugs

- **`snd_end` on pulse and noise ends the whole update.** `PulseEnd` pops two words: the second is the return address of the read routine, so its `ret` returns from `SoundUpdate`. The channel's record is not saved (its wait is already 0, so it is stopped), and the later channels and both sound effects are skipped in that update. In the data, all four channels of songs 2, 32–34, 43, 44 and 46 end together: channel 0 ends the update, the next tick channel 1 does, the next channel 2 ends (the wave version returns normally) and channel 3 ends the update. Channels 1–3 are not decreased in those updates, so they end one tick later each, and the sound effects skip three frames.
- **The pulse table after `next_block` (wave, noise) and `instr` / a release without a release part (noise)** (§3.1, §3.3, §3.4).
- **Pulse 2's envelope skips ticks** (§5.3): it runs in frames without a tick and in ticks where the channel reads, but not in other ticks.
- **The envelope check uses `wWork`'s wait.** Between reads, `CH_WAIT` is not copied to `wWork`, so the "wait ≠ 0" test of the envelope (§6.2) sees the wait of the last channel or sound effect that was loaded completely (usually not 0).
- **Command bytes are not range checked** (§3.1).
- **`SfxPlay` maps bank `$1D`** at its end, whatever the song's bank (§1.1).
- **The 8-bit multiplies** (§6.2).
- **`MusicPlay` index**: `3 × a` in 8 bits; `SfxPlay`: `2 × a` in 8 bits.

---

## 6. Envelopes

### 6.1 Format

`EnvTable` (`$3EED`): a word count (10, not used), then one offset (from `EnvTable`) per envelope. `instr x` uses offset *x* + 1, i.e. envelope *x*.

```
db release_index      ; $FF: none
db time, nrx2         ; a step (time < $80)
db $80-$BF            ; skipped
db $C0 | n            ; go back n bytes (from the byte after this one)
db $FF                ; stop
```

The 10 envelopes:

| # | Steps | Release |
|---|---|---|
| 0 | (`$0F`, `$F8`) loop | (`$10`, `$F1`) |
| 1 | (`$1E`, `$F2`) | – |
| 2 | (`$2D`, `$F3`) | – |
| 3 | (`$28`, `$F9`), (`$1E`, `$F2`) | – |
| 4 | (`$0F`, `$09`), (`$05`, `$F8`), (`$0F`, `$E1`) | – |
| 5 | (`$02`, `$F9`), (`$1E`, `$F1`) loop | stop |
| 6 | (`$14`, `$09`), (`$1E`, `$F2`) | – |
| 7 | (`$0F`, `$F9`) loop | (`$08`, `$81`) |
| 8, 9 | (`$0F`, `$F1`) | – |

The music uses envelope 7 on the pulse channels (8 twice), 1 and 7 on the noise channel; the sound effects use 0–4 and 6. Each envelope is followed by one more `$FF`, never reached.

### 6.2 A step

`Envelope` (`$3355`) does nothing if `wWork`'s wait is 0, a sound effect has the channel, or the envelope is off. Otherwise `CH_ENV_COUNT` − 1; at 0:

1. Read bytes at `CH_ENV_PTR` + `CH_ENV_INDEX`, the index increasing with each byte:
   - `$FF`: envelope off (bit 2 cleared); on the noise channel NR42 = 0. Pulse channels keep their last setting.
   - `$C0`+*n*: index − *n*, read again.
   - `$80–$BF`: skipped.
   - *t* < `$80`: a step with the next byte *e*:
2. `CH_ENV_COUNT` = (*t* × *vel*) / 16 and volume = (*e* >> 4) × *vel* / 16, where *vel* is the low 5 bits of `CH_VEL` (16 = unchanged).

   The multiplies shift the first factor in 8 bits: the sum of (*t* << *k*) & `$FF` for each bit *k* of *vel* (`Multiply16`, a 16-bit sum, then >> 4), and for the volume the same in 8 bits (`Multiply8`), & `$F0`. With velocities 1–7 (the music) this is exact; with `$10` (sound effects) and *t* ≥ 16 it is not: *t* = `$1E` at velocity 16 gives 14 frames, not 30.
3. NRx2 value = volume | (*e* & `$0F`).
4. **Write**, unless `CH_NRX4` bit 7 is clear and NRx2 already holds this value:
   - NRx2 = value (if it is below `$80` or differs from the register),
   - NRx4 = `CH_NRX4` | `$80` (trigger), and `CH_NRX4` bit 7 is cleared,
   - NRx1 = `$3F` (duty 12.5 %, length 63, not enabled).

So every step with a new volume or direction retriggers the note; a step with the same NRx2 does nothing.

A time of 0 gives a count of 0: the next step comes after 256 calls.

### 6.3 Release

`release` (`$02`): count = 1; if byte 0 (the release index) is not `$FF`, index = it. So the next step (in the next envelope call) reads the release part. Without one, the envelope continues where it was.

### 6.4 Rate

| Channel | Envelope steps |
|---|---|
| Pulse 1, noise | every frame (in ticks and in frames without one) |
| Pulse 2 | frames without a tick, and ticks where it reads |
| Sound effects | every frame |

---

## 7. Sound effects

### 7.1 Format

`SfxTable` (bank `$20`, `$55A2`): 72 offsets from the table. An effect:

```
db flags                    ; bit 0: pulse 1 stream used, bit 1: noise stream used
dw pulse - SfxTable, noise - SfxTable
pulse stream
noise stream                ; an unused stream is a single sfx_end
```

40 effects use pulse 1, 32 the noise channel, none both.

| Byte | Pulse 1 | Noise |
|---|---|---|
| `$80`+*n* | `sfx_wait n`: *n* frames (127: hold until `SfxStop`) | same |
| `$01` *w* | `sfx_period w`: NR13, NR14 (no trigger); `CH_NRX4` = high \| `$80` | `sfx_nr13_14 w`: **NR13, NR14** (pulse 1); not used |
| `$02` *x* | `sfx_vel x` | same |
| `$03` *x* | `sfx_instr x` | same |
| `$04` | `sfx_nop` | same |
| `$05` | `sfx_env`: envelope on, index = count = 1, retrigger; **velocity = `$10`** | same, velocity unchanged |
| `$06` | `sfx_end`: NR12 = 8, NR14 = `$80`, NR10 = 0, envelope off, music channel 0 flags bits 2–3 cleared | `sfx_end`: NR42 = 0, music channel 3 flags bits 2–3 cleared |
| `$07` *x* | jumps to `$0000` (not used) | `sfx_nr43 x` |
| `$08` *x* | `sfx_sweep x`: NR10 | (past the table) |
| `$09` *d* | `sfx_jump`: *d* signed, from the byte after it | (past the table) |

### 7.2 Playing

`SfxPlay`: `wSfxFlags` = flags; for each set flag the record is set up (pointer, wait = 1, velocity = `$FF`, envelope cleared) and the music channel's `CH_FLAGS` bit 3 is set. A running effect on the same channel is replaced.

`SoundUpdate` (after the music, every frame) for each record with wait ≠ 0 and ≠ 127: wait − 1; at 0 the stream is read (no compression) until a wait, then the envelope steps; otherwise only the envelope steps. The envelope rules are those of §6 with the channel's registers (pulse 1 or noise).

Effect 41 loops: its `sfx_jump` goes back to the last byte of its own header (`$05`, the high byte of the noise offset), which is read as `sfx_env`.

### 7.3 The music while an effect plays

With bit 3 set, the music channel's notes write nothing and its envelope does not run; the music keeps reading. When the effect ends, bits 2 and 3 are cleared: the music channel is silent until its next note.

### 7.4 SfxStop

For a running pulse 1 effect: NR12 = 8, NR14 = `$80`, NR10 = 0, wait = 0, its envelope off, music channel 0 bits 2–3 cleared. For a noise effect: NR42 = 0, wait = 0, music channel 3 bits 2–3 cleared. `wDE85` = 0 (never read).

---

## 8. RAM

| Address | Name | |
|---|---|---|
| `$DE00–$DE0F` | `wWork` | the record being processed |
| `$DE10` | `wEnvTable` | `$3EED` |
| `$DE12`, `$DE13` | `wChIndex`, `wChReg` | channel (0–5, never read) and register offset (0, 5, `$0A`, `$0F`) |
| `$DE15–$DE18` | `wEnvByte`, `wOutNRx2`, `wOutNRx4`, `wOutNRx1` | envelope output |
| `$DE19`, `$DE29`, `$DE39`, `$DE49` | `wChannel0–3` | music records |
| `$DE59`, `$DE66` | `wSfx1`, `wSfx4` | sound effect records (13 bytes) |
| `$DE73`, `$DE75`, `$DE77` | `wSongTable`, `wSongBase`, `wSfxTable` | `$3F46`, `$4000`, `$55A2` |
| `$DE79` | `wBusy` | bit 1 while a play/status routine runs |
| `$DE7B` | `wSongBank` | |
| `$DE7C` | `wSongHeader` | header address, big endian (not read) |
| `$DE7E` | `wMusicOn` | bit 0 |
| `$DE80`, `$DE81` | `wTempo`, `wTempoCount` | |
| `$DE86` | `wSfxFlags` | |
| `$DE88–$DE8B` | `wCopyCount`, `wCopyIndex`, `wBitTemp`, `wByteTemp` | decoder |
| `$DE8C` | `wRingPtr` | ring of the channel being read |
| `$DE8E`, `$DEAE`, `$DECE`, `$DEEE` | `wRing0–3` | 32 bytes each |

---

## 9. The disassembly

`rgbds\DKP_sound.asm`:

- `SECTION "Sound driver", ROM0[$3000]`: the code (routine names from this document; local labels `.lXXXX` keep the address), the jump tables, `PeriodTable`, `Wave0–3`, `WaveTable`, `EnvTable` and `Env0–9`, the song table. Bytes the driver never reaches are marked `; not reached` (a few dead routines and `jp`s, `$3B32` `01 02 04 08`).
- `SECTION "Music bank $1D"` … `$20`: `SongNN::` with `song_header`, then each block as `SongNN_ChC:` `block_start`, the compressed bytes (`db`), `block_end` *target* (or `0`); the cut-off songs as raw bytes; in bank `$20` the sound effects (`SfxTable`, `SfxNN` with `sfx_header` and `sfx_*` macros).

`rgbds\music\songNN.asm` (and `unusedsong20.asm`): the decompressed events of every block with the macros of §3.1, one label per block (`Song05_Ch2`). Comments mark the commands read with the pulse table and notes below the period table. `tools\build.py` assembles each file and compares it with the decompressed blocks.

`rgbds\tk_sound.inc`: registers, record offsets, RAM, note names (`C_4` = 60 …), the macros.

To change a song: edit its music file, assemble it to binary, cut it into blocks and compress each with `tools\lz.py c`, then replace the block's `db` lines (the block macros recompute the lengths).

---

## 10. Notes for conversion (MIDI)

- **Timing:** one MIDI tick per driver tick; ticks per second = 59.73 × min(tempo, 150) / 150, changed by `tempo` events (global).
- **Pitch:** pulse note = the note byte (MIDI number). Wave: the note byte − 12 (one-cycle waves). Noise: map the NR43 value to drums (`$10` is the common hit).
- **Notes:** a note sounds until the next note on the channel; `release` starts the release part (envelope 7: (`$08`, `$81`), a short fade; envelope 0: (`$10`, `$F1`)). With envelopes without a release (1–6, 8, 9) the note fades by itself. The usual pattern is `note`, `wait`, `release`, `wait`.
- **Volume:** the envelope's start volume (`$F` in envelope 7) × velocity / 16; the data's velocities are 1–7 (and 10, 12, 14 once each), so most notes are quiet (velocity 5: volume 4 of 15). The wave channel is always at 50 %.
- **Loops:** follow `next_block`'s link; a link back to an earlier block is the song loop. 7 songs end with `snd_end`.
- **Sound effects:** frame based (59.73 Hz); skip them for music.

---

## 11. Verification

**Byte-exact rebuild** (`tools\build.py`, `logs\build.log`): the driver and tables (4,061 bytes) and banks `$1D–$20` (56,662 bytes) are identical; the 48 music files equal the decompressed ROM blocks (135,405 bytes).

**Driver against emulator** (`tools\verify_emu.py`, PyBoy 2.x, `logs\verify_all.log`).

- **Harness.** After the CGB boot ROM has finished, a stub in WRAM (`$C800`) calls one driver routine per frame with a given a (interrupts off).
- **Logging.** A hook on each driver instruction that writes `$FF10–$FF3F` logs (register, value).
- **The model.** `tools\model_tk.py` is a Python model written from this document. It works on the driver's own RAM layout, so after every call the whole driver RAM (`$DE00–$DF0D`, including the rings and the decoder's temporaries) is compared as well as the register writes.

| Test | Runs | Writes | Differ |
|---|---|---|---|
| Every song alone, 3,000 updates | 47 | | 0 |
| Every sound effect over a song, 400 frames | 72 | | 0 |
| 40 random mixes of 6,000 calls (`MusicPlay`, `SfxPlay`, `MusicStop`, `SfxStop`, `SoundInit`, updates) | 40 | | 0 |
| Total | 159 | 441,170 | 0 |
| Synthetic songs and effects (`tools\synth_test.py`, `logs\synth.log`) | 13 | 56,277 | 0 |

**Synthetic tests** write patched ROMs to `test\` (a test song in the free space of bank `$20` as song 0, a test effect as effect 0):

- every music command on every channel type, including `cmd3`, `cmd5`, tempo on all channels, notes below and above the period table, velocities with bits above 4, `wave` numbers past the table;
- the pulse table after `next_block` and `instr`, all `snd_end` variants, a wait of 0, tempos 0, 1, `$80`, `$94`–`$96`, `$FF`;
- a synthetic envelope table in WRAM with skip bytes, loops, time 0 and releases;
- the test effect with every command (sweep, jumps, a noise `sfx_nr13_14`), effect numbers above 127, random `SfxStop`s;
- a copy token with position 0 (reading `$DE8E` + 255).

**Sanity checks** (`tools\sanity_check.py`, `logs\sanity.log`): deliberately wrong models are caught.

| Wrong model | Songs differ | Effects differ |
|---|---|---|
| notes without the trigger bit | 47 / 47 | 72 / 72 |
| envelope time = *t* × velocity (no 8-bit shifts) | 0 / 47 | 56 / 72 |
| pulse `snd_end` does not end `SoundUpdate` | 5 / 47 | 0 / 72 |
| two ticks when the counter passes 150 twice | 1 / 47 | 0 / 72 |
| pulse 2 envelope also between reads | 47 / 47 | 72 / 72 |
| wave channel keeps its table after `next_block` | 11 / 47 | 0 / 72 |

**What the comparison found** in the first model:

- `$DE8A` (the bit reader's saved a): a literal read starts with a = `CH_RING_W` (or the refilled byte), and `StartChannel`'s read with a = `$DE` (the high byte of `wRingPtr`, just loaded); these bits only show in `$DE8A`.
- The envelope multiplies shift in 8 bits (found with the sound effects' velocity `$10`).
- Wave numbers past the table read through the boot ROM until it is unmapped: the harness now waits for the boot ROM to finish.

**Song statistics** (`tools\songstats.py`, `logs\songstats.log`): ticks per channel (all four channels of a song have the same length), tempos, compressed and decompressed sizes.

**Not verified:** which song or effect is used where in the game; anything on hardware (the model reads NRx2 and NR52 back as the hardware does).

---

## 12. Files

| File | Contents |
|---|---|
| `rgbds\DKP_sound.asm` | driver, tables, all music (compressed) and sound effects |
| `rgbds\music\songNN.asm`, `unusedsong20.asm` | decompressed music events |
| `rgbds\tk_sound.inc` | registers, RAM, record offsets, note names, macros |
| `rgbds\DKP.ranges` | the ranges compared by `build.py` |
| `tools\gen_tk.py` | generates the `.asm` files, the include and the ranges from the ROM |
| `tools\tkfmt.py` | song table, LZ decoder, channel and sound effect parsers (a base for a converter) |
| `tools\lz.py`, `lzenc.py`, `okumura2.py` | decompressor, compressor, token re-encoder |
| `tools\annot.py` | routine, label and RAM names |
| `tools\build.py` | assemble, link, compare |
| `tools\emu.py`, `model_tk.py`, `verify_emu.py`, `synth_test.py`, `sanity_check.py` | emulator harness, model and checks (PyBoy, RGBDS) |
| `tools\songstats.py` | song lengths and sizes |
| `tools\sm83.py`, `sm83trace.py` | disassembler, recursive tracer |
| `logs\*.log` | outputs of the checks |

The tools read the ROM under its original name from the folder that holds `tools\` and `rgbds\` (or from `roms\DKP.gbc`). `build\` and `test\` are created by the tools.
