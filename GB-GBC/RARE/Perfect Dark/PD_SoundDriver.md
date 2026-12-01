# Perfect Dark (GBC) — Sound Driver and PCM (Rare)

This page documents the sound driver, the music/SFX data and the two PCM sample players in *Perfect Dark (U) (M5) [C][!].gbc*. The music driver is the *Donkey Kong Land 2* driver ([DKL2_SoundDriver.md](DKL2_SoundDriver.md)) almost instruction for instruction: the command set and its handlers are the same, so this page describes only what differs. For the version comparison, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 4 MB, MBC5 + rumble + SRAM + battery (type `$1E`); switches to CGB double speed at boot (`$0B:7394`, called from `$0179`) |
| Driver | stored at `$D0:5000–$59AD` (`$9AE` bytes), **run from WRAM** `$D000` |
| Music and SFX | bank `$D1`, `$4000–$4C3D` |
| PCM | bank-0 players `$0F9E`, `$1959–$1BAB`; set-up and ISR templates `$0A:412B–$4259`; tables `$0C:5920` and `$54:7E30`; sample data in banks `$0C–$5E` |
| Disassembly | `rgbds\PD_sound.asm` (+ `PD_ram.inc`, `PD_macros.inc`, `rare_notes.inc`); `PCM\pd_samples.py` writes the samples as WAV files |
| Rebuild | assembles **byte-identical** to the ROM (all 9 sections). The sample data is not part of the source |

## Summary

- **The driver runs from WRAMX.** Bank `$D0` function `$80` (`$D0:4000` with `b` = `$80` → `$601D`) copies `$9AE` bytes from `$D0:5000` to `$D000` in **whatever WRAM bank is mapped**: bank 7 at boot (`$D0:6019`), bank 3 (`SndLoadDriverBank3`, `$3B5D`) or the bank passed to `SndPlaySongInBank` (`$026E`). Modules in banks `$EC`, `$F1`, `$FA`, `$FB` and `$FE` have their own wrappers that call it with WRAM bank 3 or 4.
- **Each channel has a ROM bank.** `TblSong` entries are 12 bytes (bank + address per channel). `MusUpdate` maps `CH_MUS_BANK` before it reads the channel, `SfxUpdate` maps bank `$D1`, and every entry point maps the caller's bank (passed in `c`) back at the end. All five songs use bank `$D1`.
- **Same commands as *DKL2*** (`$00–$51`, `$30` and `$42` empty). Only 22 are used (§3).
- **Two PCM players** that both play samples through **NR50** (§5): a compressed **stream** format (3-bit codes with run-length escapes, 15,888 Hz, timer interrupt, 69 samples, 5.6 minutes) and an uncompressed **raw** format (one byte per sample, 4,599 Hz, LCD STAT interrupt, 54 samples). The stream format is the "high quality" one, used for the speech in the cutscenes; the raw format is used for most of the in-game sounds.

---

## 1. Interface

The driver block starts with its own jump table (no bank byte):

| Address | Name | Does |
|---|---|---|
| `$D000` | → `SndJT_PlaySong` | `a` = song: `SndClearAll`, `SndInitSong`, `SndInitRegs` |
| `$D003` | → `SndFrame` | once per frame: `SndUpdate`, then `SndDoSfxRequests` |
| `$D006` | → `SndStop` | `SndClearAll`, `SndInitRegs` |

All three end by mapping ROM bank `c` (and storing it in `wSndRomBank`, `$DE08`). `SndInitRegs` sets NR10 = 0, NR30 = `$80`, NR52 = `$FF`, NR50 = `$77`, NR51 = `$FF`; no wave is loaded. `SndClearAll` sets NR52 = 0, clears the SFX requests and bytes `$00–$77` of every page.

- **SFX requests.** The game writes an SFX number per channel to `wSfxRequest1–4` (`$DE04–$DE07`); `SndFrame` starts them and clears the bytes. `SndStartSfx` uses the number × 2 as the offset into `TblSfx` (*DKL2*'s `and $FE` is gone), so the number is the table index.
- **Callers.** `$D000`: 8 calls (`SndPlaySongInBank` and the modules); `$D003`: from the VBlank handler (`$02A6`, WRAM bank `[wSndWramBank]`), `SndFrameBank3` (`$3B39`) and the modules; `$D006`: 15 calls.
- `$D0D8–$D0EE` is a small dispatcher (`l` = 0 or 3 → `SndInitSong` / `SndUpdate`) that nothing calls.

## 2. Differences in the driver code

Compared with *DKL2*, by aligning the two programs instruction by instruction:

- **New:** the jump table, the wrappers and the SFX requests (`$D000–$D0F1`).
- **`SndStartSfx`:** maps bank `$D1` and does not clear bit 0 of the number.
- **`SndInitSong`:** maps bank `$D1`, reads 12-byte `TblSong` entries and stores `CH_MUS_BANK`. As in *DKL2*, it leaves `CH_VOL_SET` and the vibrato alone.
- **`MusUpdate`:** maps `CH_MUS_BANK` first. When a note starts, `CH_VIB_TIMER` is reloaded from `CH_VIB_DELAY`, so **the delay of `snd_vibrato_delay` applies to every note** (in *DKL2* the field is written only).
- **`MusCmd_Wave`** is followed by mapping `wRomBank`, and `SndInitHardware`/`SndLoadWave` sit between `TblPeriod` and `TblWave` (`$D7B5`), as in *DKL2*.
- `TblPeriod` and `TblWave` are the same as *DKL2*'s, and `TblPanMask` is still at `$D4D1`.

## 3. Music and SFX (bank `$D1`)

| Address | Content |
|---|---|
| `$4000` | `TblSfx` (34 words; entry 0 = `SndSeq_Empty`) |
| `$4044` | `TblSongTempo` (5): `$01 $01 $B0 $90 $7C` |
| `$4049` | `SndSeq_Empty` (`$00`; song 1 and SFX 0) |
| `$404A` | `TblSong` (5 × 12 bytes, `song_ch` macro) |
| `$4086–$42D4` | SFX 33 down to 1 |
| `$42D5` | `SndSeq_Empty2` (song 0) |
| `$42D6–$4C3D` | songs 2, 3 and 4 (all loop) |

- **Used commands:** `$00–$05`, `$0D`, `$14`, `$16`, `$26–$29`, `$2D`, `$31`, `$33–$35`, `$3B`, `$3F`, `$4F`, `$50`. Every note has a length byte (731 notes, no fixed length). 12 `snd_end`s after a loop jump can never be reached.
- **Waves:** only `snd_wave $60` (wave 6).
- The SFX use the *DKL2* format unchanged.

## 4. RAM (`PD_ram.inc`)

Globals at `$DE00–$DE08` (tempo accumulator, tempo, tick, sweep, the four SFX requests, ROM bank). Channel pages `$DA00–$DD00`, in the WRAM bank the driver was copied to. The fields are *DKL2*'s, with **`CH_MUS_BANK` inserted at `$21`**: every field from `CH_MUS_PTR` on is 1 higher (`CH_SFX_ON` = `$3A`, `CH_REG_MASK` = `$52`, `CH_JSUB_RET` = `$62`).

## 5. PCM

Both players use the same trick, set up by `PcmInitHardware` (`$0A:4162`): NR52 = `$8F`, NR51 = `$FF`, and channels 1, 2 and 4 have their DACs switched on (envelope `$F8`, period `$7FF`) **without being triggered**; wave RAM is filled with `$FF` and channel 3's DAC is switched off again. The channels then give a constant level, and **NR50** (master volume, 3 bits per terminal) scales it: every NR50 write is one sample. The sample bytes have the same 3-bit level in both nibbles, so there are 8 levels.

### 5.1 Stream samples (the "high quality" codec)

| | |
|---|---|
| Table | `TblPcmStream`, `$0C:5920`: 69 entries of (bank, address) |
| Start | `PcmStart` (`$1970`) plays `[wPcmSample]`; called from `$02:79C8`. `PcmPlaySample` (`$1959`, `bc` = sample) is not called |
| Output | `hPcmIsr` (`$FFE8`), copied from `$0A:41ED` by `PcmInitStream` (`$0A:4142`). The timer vector `$0050` jumps there |
| Rate | 524288 / (256 − TMA) Hz (the timer's 262144 Hz clock runs twice as fast in double speed); TMA is `$DF` in every header: **15,888 Hz** |

**Header** (4 bytes): byte 0 is not read; bytes 1–2 are a 16-bit count *N* + 6 (the decoder plays *N* + 1 pages of 256 samples); byte 3 is the timer reload.

**Data:** a bit stream, read MSB first, in 3-bit codes:

| Code | Output |
|---|---|
| 1–7 | one sample: NR50 = code × `$11` |
| 0 | the next 3 bits *n*: the previous sample *n* + 3 more times (3–10) |

When the address reaches `$8000`, the decoder goes on at `$4000` of the next bank, so samples run across banks.

**Double buffer.** `PcmRefill` (`$19E8`) decodes 256 samples at a time into the half of `$CC00`/`$CD00` that the ISR is not playing. The VBlank handler calls it (`$02D4`) whenever `[hPcmIsr]` = `$F5`. The ISR's first byte is the switch: `$D9` (`reti`) = off, `$F5` (`push af`) = on. The body plays `[hPcmIsrPtr]`, steps the low byte, and at the end of a page flips the high byte between `$CC` and `$CD`. When the count runs out, `PcmRefill` writes `$D9` back.

The 69 samples hold 5,329,664 samples (335 s) in 1,141,023 bytes: **1.7 bits per sample** on average. The longest, sample 0, is 20.3 s.

### 5.2 Raw samples

| | |
|---|---|
| Table | `TblPcmRaw`, `$54:7E30`: 116 entries of (bank, address, length in frames); 54 are used, the rest are zero |
| Start | `RawPcmPlay` (`$1B5D`), sample number in `[hPcmTemp]`; 17 calls from banks 1, `$0A` and `$0B`. Nothing starts while `wRawSample` = `$39` or `wRawBlock` ≠ `$FF` |
| Output | `RawPcmIsr` (`$CED0`), copied from `$0A:4219` by `PcmInitRaw` (`$0A:413D`). The STAT handler (`$0A1C`) calls it on odd lines, 77 times a frame: **4,599 Hz** (set by the LCD, so the CPU speed does not change it) |
| End | `RawPcmFrame` (`$0F9E`, once per frame) counts `wPcmCount` down and turns the ISR off |

Each data byte is written to NR50 as it is. The ISR's code is self-modifying: `RawPcmPlay` writes the bank (`wRawPcmBank`) and address (`wRawPcmAddr`) into it, and its first byte is `$C9` (`ret`, off) or `$F1` (`pop af`, which drops the return address of the STAT handler's `call`, so the ISR then finishes the interrupt itself). The raw samples total 168,938 bytes (36.7 s).

Other module banks (`$EB`, `$F0`, `$F1`, `$F4`, `$F7`, `$F8`, `$FA`, `$FB`) also switch `RawPcmIsr` on and off, and banks `$E1` and `$E6` contain their own NR50 ISRs. They are not covered here.

### 5.3 `pd_samples.py`

`python3 pd_samples.py "Perfect Dark (U) (M5) [C][!].gbc" outdir` writes `stream_00–68.wav` (15,888 Hz) and `raw_NNN.wav` (4,599 Hz), 8-bit mono, level *v* → 16 + 32*v*. As a check of the decoder: decoding each stream sample's page count ends inside its own data for 67 of the 69 samples (samples 10 and 63 read 12 and 1 bytes into the next sample, which the game's decoder would do too, since it always decodes whole pages), and the decoded signal centres on level 4 with a high sample-to-sample correlation, as speech does. An earlier version of the script used 7,944 Hz (the single-speed rate), which played the speech at half speed.
