# Rare Game Boy sound driver — version comparison

This page compares the versions of Rare's Game Boy sound driver documented so far. Each game has a page of its own:

- *Battletoads* (1991): [BT_SoundDriver.md](BT_SoundDriver.md)
- *Battletoads in Ragnarok's World* (1993): [BT2_SoundDriver.md](BT2_SoundDriver.md)
- *Battletoads & Double Dragon* (1993): [BTDD_SoundDriver.md](BTDD_SoundDriver.md)
- *Monster Max* (1994): [MM_SoundDriver.md](MM_SoundDriver.md)
- *Donkey Kong Land* (1995): [DKL_SoundDriver.md](DKL_SoundDriver.md)
- *Donkey Kong Land 2* (1996): [DKL2_SoundDriver.md](DKL2_SoundDriver.md)
- *Croc* (GBC, 2000; Argonaut's game, Rare's driver): [Croc_SoundDriver.md](Croc_SoundDriver.md)
- *Perfect Dark* (GBC, 2000): [PD_SoundDriver.md](PD_SoundDriver.md)
- *Donkey Kong Country* (GBC, 2000): [DKC_SoundDriver.md](DKC_SoundDriver.md)

## Common to all nine

- **One 256-byte RAM page per channel.** `h` (or `b`) holds the page and `ld l,FIELD` selects a field. The music state, the SFX state and the register output stage all live in the same page.
- **Fractional timing.** Each frame, the tempo is added to an accumulator, and a carry is one music tick. Music effects (vibrato, slides) run only on frames without a tick. Each channel's SFX has its own speed and accumulator, except in *Battletoads*, where each SFX step lasts speed + 1 frames.
- **SFX have priority.** The music keeps running underneath but writes no registers. Registers are written once per frame from an image, using a 4-bit mask per channel and a trigger byte.
- **The same tables.** `TblPeriod` (80 words, including the channel 4 noise presets) and the 9 waves of `TblWave` are byte for byte the same in all games except *Croc*, which changes one period entry (`$BD`) and inserts a tenth wave.
- **Notes** are `$80` + an index into `TblPeriod`: `$80` is a rest, `$81` = C2 … `$BC` = B6, and `$C1–$CF` are noise presets. A length byte follows unless a fixed length is set.
- **The volume is kept apart from the envelope.** NRx2 is written as `(env & $0F) | volume`, and volume 0 also clears bit 3 (DAC off).
- **Commands are `$00–$7F`**, dispatched through a word table. `$00` end is the same in all nine; `$03` duty/envelope/length and `$04` call ×*n* are the same in all but *Croc*.

## Lines of development

- **The *Battletoads* line.** The four early games share most of their command numbers. `$01` is a jump and `$02` loads a wave in all four. `$06–$16` (pans, sweep, length, vibrato, slides, `snd_vol n`, tempo, the three transpositions, delayed vibrato) are the same in all four.
  - ***Battletoads*** has the simplest set: computed volumes `$37–$45`, little-endian jumps, and SFX as frequency step lists.
  - ***Ragnarok's World*** moves to the page layout later used in *DKL2*, SFX command streams, big-endian jumps, `snd_jump_back`, and volume alternation.
  - ***BT&DD*** is the same code with 8 more commands (`$3E–$45`).
  - ***Monster Max*** keeps the *Battletoads* page layout. It takes the *Ragnarok's World* features and SFX format, but renumbers everything from `$17`.
- ***DKL2* descends from *BT&DD*.** Most of its codes `$06–$45` match *BT&DD*'s: the pans, length and vibrato commands, tempo and transpositions; `snd_call_1/2/4/6/8/16/3` at `$26–$31`; `snd_length_2/1/8/6`; `$33–$37`, `$39`, `$3C`, `$3D`; and the *BT&DD* additions `$3E–$40` and `$43–$45`. The differences:
  - `$02` (wave) and `$3B` (jump back) are swapped.
  - The volumes are renumbered in order at `$17–$25`.
  - `$0F`, `$10`, `$2A`, `$30`, `$3A`, `$41` and `$42` are different commands. *DKL2*'s `$0F` runs the same handler as `$0E`, while *BT&DD*'s negates the step.
  - `$46–$51` are new.
- ***Donkey Kong Land* is a separate rework.** Its numbering follows neither line: calls at `$05–$0B`, ready-made envelopes, two jump-and-return slots, and dictionary notes.
- **The three GBC games all use the *DKL2* driver.** Aligning the code instruction by instruction shows the same routines, mostly unchanged:
  - ***Donkey Kong Country*** keeps *DKL2*'s commands and channel fields exactly. It adds a ROM bank per song, an SFX priority bit and the per-note vibrato delay.
  - ***Perfect Dark*** keeps the commands too, but inserts a bank field per channel (`$21`, all later fields + 1) and runs from WRAM. It also has the per-note vibrato delay.
  - ***Croc*** is a copy of the *DKL2* block (it still starts with *DKL2*'s bank byte `$01` and jump table) with a new, smaller command set `$00–$38`: legato with chord arpeggios, no panning, loops, `snd_jsub` or volume alternation.

## Differences

| | *BT* | *BT2* | *BT&DD* | *Monster Max* | *DKL* | *DKL2* | *Croc* | *PD* | *DKC* |
|---|---|---|---|---|---|---|---|---|---|
| Driver location | bank 2 (shared) | bank 3 (shared) + 8 SFX in bank 0 | bank `$0A` (shared) | banks 0 + 3 (SFX) + 5 (music) | bank `$0C` (shared) | bank 1 (sound only) | bank `$0D` (shared) | copied from `$D0:5000` to WRAMX `$D000` | bank 0 |
| Data banks | same | same | same | 3 (SFX), 5 (music) | `$0C` + SRAM copies | 1 + WRAM copies | same | `$D1`, one bank per channel | 1 or 2 per song; SFX in 2 |
| Entry | direct calls | direct calls | direct calls | direct calls | jump table at `$4001` | jump table at `$4001` | direct calls (jump table unused) | jump table at `$D000` | direct calls |
| Channel pages | `$C200` | `$C200` | `$C200` | `$D500` | `$C200` | `$DB00` | `$DA00` | `$DA00` (WRAMX) | `$D000` (WRAM bank 4) |
| Music fields | from `$00` | from `$1E` | from `$1E` | from `$00` | from `$18` | from `$1E` | from `$1F` | from `$1E` (+ bank at `$21`) | from `$1E` |
| Commands | `$00–$31`, volumes `$37–$45` | `$00–$3D` | `$00–$45` | `$00–$2E` | `$00–$48` | `$00–$51` | `$00–$38` | `$00–$51` | `$00–$51` |
| `snd_jump` | little-endian | big-endian | big-endian | big-endian | big-endian | big-endian | big-endian | big-endian | big-endian |
| `snd_jump_back` | – | `$3B` | `$3B` | – | `$02` | `$02` | `$02` | `$02` | `$02` |
| Call stack | 3-byte entries | 5 × 5 bytes | 5 × 5 bytes | 8 levels (counts and pointers apart) | 5-byte entries, 3 safe | 5 × 5 bytes | 5 × 5 bytes | 5 × 5 bytes | 5 × 5 bytes |
| Jump-and-return / loops | – / – | – / – | – / – | – / – | 2 / 1 | 1 / 2 (nestable) | – / – | 1 / 2 | 1 / 2 |
| Volume alternation | – | yes | yes (rest swaps too) | yes (two slots) | – | yes | field only | yes | yes |
| Repeated note, 2nd transposition | – | – | yes | – | – | yes | – / field only | yes | yes |
| Dictionary notes | – | – | – | – | yes | – | – (empty hook) | – | – |
| Legato | – | – | – | – | – | – | yes | – | – |
| SFX format | steps (vol \| freq, freq), `$FF` end | commands `$00–$04` | commands `$00–$04` | channel byte + commands `$00–$04` | commands `$00–$08` (even) | commands `$00–$08` (even) | as *DKL2* | as *DKL2* | as *DKL2* |
| SFX header | NRx1, NRx2, x | speed, NRx1, NRx2, x | speed, NRx1, NRx2, x | channel, speed, NRx1, NRx2, x | speed, (length \| duty), NRx2 | speed, NRx1, NRx2, x | as *DKL2* | as *DKL2* | as *DKL2* |
| SFX note byte | – | byte offset into `TblPeriod` | byte offset into `TblPeriod` | note | note | note | note | note | note |
| SFX choice | per channel, by the caller | per channel, by the caller | per channel, by the caller | channel in the data; number = priority | per channel | per channel | request per channel (1–21) | request per channel (= index) | request per channel (2*n*, bit 0 = priority) |
| Song slots / SFX | 15 / 19 | 17 (3 hold SFX bytes) / 31 | 14 / 32 | 13 / 18 | see its page | 38 / 41 | 13 / 21 | 5 / 33 | 35 / 79 |
| Fixed-length notes | 1,578 of 2,837 | 1,606 of 2,400 | 1,627 of 2,583 | 546 of 3,638 | see its page | 2,816 of 6,742 | 1,203 of 4,050 | 0 of 731 | 1,438 of 8,784 |
| Fixed-length mismatches | 1 (song 14, ch. 4) | 1 (song 16) | none | none | not noted | not noted | none | none | none |
| Unreferenced data | none | 1 subroutine, 2 bytes | 272 bytes of music, 1 byte | 182 bytes of music, 1 SFX | none | 85 `snd_end`s; 9 SFX and 4 music pieces | 5 music pieces, the tail of 1 SFX | 12 `snd_end`s | 42 `snd_end`s; 27 music pieces |
| PCM | – | – | – | – | – | – | – | stream (compressed, 15,888 Hz) + raw (4,599 Hz) | raw (4,599 Hz) |

*BT2* and *BT&DD* also share their SFX: 30 of *BT&DD*'s 32 SFX are byte for byte the same as *Ragnarok's World*'s.

## PCM in the GBC games

Both PCM players write each sample to **NR50**: the set-up routine (the same code in *PD* and *DKC*) switches the channel DACs on without triggering them, so they give a constant level that the master volume scales. The **raw** format (*PD* and *DKC*) is one NR50 byte per sample, played by a STAT ISR in WRAM on every other line (77 per frame). The **stream** format (*PD* only) packs 3-bit levels with a run-length escape (code 0 + 3-bit count = repeat 3–10 times), decoded into a 2 × 256-byte buffer for a timer ISR in HRAM. Both games run in CGB double speed, which doubles the timer rate but not the LCD-driven raw rate. See [PD_SoundDriver.md](PD_SoundDriver.md) §5.

## Rebuilding

Each `*_sound.asm` assembles on its own with RGBDS 0.9 (no other source is needed). Its sections are at fixed addresses, so the original ROM can be used as an overlay:

```
rgbasm -o BT_sound.o BT_sound.asm
rgblink -O "Battletoads (U) [!].gb" -o BT_test.gb BT_sound.o
```

All nine rebuild byte-identical to the original ROM this way:

| Source | ROM |
|---|---|
| `BT_sound.asm` | `Battletoads (U) [!].gb` |
| `BT2_sound.asm` | `Battletoads in Ragnarok's World (E) [!].gb` |
| `BTDD_sound.asm` | `Battletoads Double Dragon - The Ultimate Team (E) [!].gb` |
| `MM_sound.asm` | `Monster Max (U) (M6).gb` |
| `DKL_sound.asm` | `Donkey Kong Land (U) [S][!].gb` |
| `DKL2_sound.asm` | `Donkey Kong Land 2 (UE) [S][!].gb` |
| `Croc_sound.asm` | `Croc (UE) [C][!].gbc` |
| `PD_sound.asm` | `Perfect Dark (U) (M5) [C][!].gbc` |
| `DKC_sound.asm` | `Donkey Kong Country (UE) (M5) [C][!].gbc` |

*BT2*, *Monster Max*, *Croc*, *PD* and *DKC* have more than one section, and the overlay covers all of them. Linking without `-O` gives a ROM in which every byte the sections cover matches the original. The *PD* and *DKC* sources leave out the PCM sample data; `pd_samples.py` and `dkc_samples.py` extract it as WAV files.
