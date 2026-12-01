# Donkey Kong Country (GBC) — Sound Driver and PCM (Rare)

This page documents the sound driver, the music/SFX data and the raw PCM player in *Donkey Kong Country (UE) (M5) [C][!].gbc*. The music driver is the *Donkey Kong Land 2* driver ([DKL2_SoundDriver.md](DKL2_SoundDriver.md)) with the same commands, handlers and channel fields; this page describes what differs. The PCM player is the "raw" one also found in *Perfect Dark* ([PD_SoundDriver.md](PD_SoundDriver.md), §5.2). For the version comparison, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 4 MB, MBC5 + SRAM + battery (type `$1B`), CGB double speed |
| Driver | **bank 0**, `$2F0E–$38C6` (code, tables, song table), command tables `$3F00–$3FAD` |
| Music | songs 1–14 in bank 2 (`$4000–$70E3`), songs 15–33 in bank 1 (`$4000–$7F09`) |
| SFX | bank 2: `TblSfx` `$70E4` (79), data `$7182–$7D0B` |
| PCM | `$50:4571–$4609` (set-up), `$51:4442–$4484` (player), `$51:44B4–$44F0` (ISR template), `$52:41C2` (table); data in banks `$53–$56` |
| Disassembly | `rgbds\DKC_sound.asm` (+ `DKC_ram.inc`, `DKC_macros.inc`, `rare_notes.inc`); `PCM\dkc_samples.py` writes the samples as WAV files |
| Rebuild | assembles **byte-identical** to the ROM (all 8 sections). The sample data is not part of the source |

## Summary

- **The driver is in bank 0** and its channel pages are in **WRAM bank 4** (`$D000–$D3FF`); `SndInit` and `SndFrame` map WRAM bank 4 themselves.
- **One ROM bank per song.** `TblSongBank` (`$30CE`, 35 bytes) gives each song's bank. `SndPlaySong` stores it in `wSndMusicBank`, and `SndUpdate` maps it before each channel's `MusUpdate` and bank 2 before each `SfxUpdate`. Song pointers are plain 2-byte addresses, as in *DKL2*.
- **The fields are exactly *DKL2*'s** (`CH_SFX_ON` = `$39` …); the code differs only around the bank switching, the SFX priority bit and the vibrato delay (§2).
- **Only uncompressed ("raw") PCM.** There is one NR50 sample ISR in the whole ROM, the STAT-line player of §5. The compressed stream codec of *Perfect Dark* does not appear.

---

## 1. Interface

| Address | Name | Does | Called from |
|---|---|---|---|
| `$2F0E` | `SndInit` | clears `$D000–$D3FF`, NR10 = 0, NR30 = `$80`, NR52 = `$8F`, NR50 = `$77`, NR51 = `$FF`, clears the SFX requests | `$01FF` |
| `$2F3D` | `SndIsMusicOn` | `a` = OR of the four `CH_MUS_ON` | 5 |
| `$2F4D` | `SndIsSfxOn` | `d` = channel 1–4, `e` = SFX byte: `z` if it is playing | |
| `$30F1` | `SndPlaySong` | `a` = song; nothing happens if it is already playing, unless bit 7 is set | 15 call sites (one is `jp $30F1` at `$00F3`) |
| `$3167` | `SndFrame` | once per frame: `SndUpdate`, then `SndDoSfxRequests` | `$0226` (and `jp $3167` at `$00F0`) |

- **SFX requests.** The game writes a request byte per channel to `wSfxRequest1–4` (`$C329–$C32C`); `SndDoSfxRequests` starts them and clears the bytes. It does nothing while bit 2 of the SRAM byte `$B0C6` is set (`sOptions`).
- **The request byte is 2 × SFX number**, plus 1 for **"may not be interrupted"**: `SndStartSfx` (`$2F5A`) does not replace a playing SFX that has bit 0 set by one without bit 0.
- **`SndPlaySong`** clears all four pages with `FillMemory` (`$002C`), then does *DKL2*'s `SndInitSong` with the bank added. It saves the caller's bank from the bank-number byte at `$4000` and maps it back at the end. `SndFrame` leaves bank 2 mapped.

These call sites were found by reading the code; the game was not run.

## 2. Differences in the driver code

Compared with *DKL2*, by aligning the two programs instruction by instruction:

- **New:** `SndInit`, `SndIsMusicOn`, `SndIsSfxOn`, `SndFrame` and the SFX requests; the bank handling in `SndPlaySong` (`TblSongBank`) and `SndUpdate` (two bank writes per channel).
- **`SndStartSfx`:** the priority check on bit 0 (above).
- **`MusUpdate`:** as in *Perfect Dark*, `CH_VIB_TIMER` is reloaded from `CH_VIB_DELAY` at every note, so the vibrato delay applies to every note.
- `TblPeriod`, `TblWave` and `TblPanMask` are unchanged, and `SndInitHardware`/`SndLoadWave` follow `TblPeriod` (`$36A7`).

## 3. Songs and SFX

- **35 songs.** Song 0 uses `SndSeq_Empty` (`$3788`, the byte after `TblWave`) on all channels. Song 33 has only channel 1 (bank 1, `$4000`). Song 34 points to three `$00` bytes at `$38C4–$38C6` and `SndSeq_Empty`, so it is empty too. Tempos range from `$58` to `$F0`.
- **Used commands (43):** `$00–$05`, `$0A–$0D`, `$11`, `$13`, `$14`, `$16–$20`, `$26–$29`, `$2B`, `$2D–$2F`, `$31–$35`, `$3B`, `$3F–$41`, `$4F`, `$50`. Not used: panning, sweep, `snd_slide*`, `snd_tempo_add`, `snd_transpose_all`, `snd_vol_11–15`, `snd_duty_env`, `snd_length_1/6`, volume alternation, the loops, the repeated note, `snd_reset`, the "command + `snd_ret`" forms and every `snd_jsub`/`snd_jret` form.
- **Style:** 8,784 notes, 1,438 without a length byte. The most common commands are `snd_call_1` (1,119), `snd_env` (985), `snd_duty25_env` (544) and `snd_ret` (457).
- **Waves:** offsets `$00–$80` (waves 0–8) and also `$A0` and `$E0` (4 uses each), which read past `TblWave` into `TblSongTempo` (`$3798`) and `TblSong` (`$37D8`), as *DKL* did with its own tables.
- **Unreachable `snd_end`:** 42 (20 in bank 1, 22 in bank 2), each after a loop jump.
- **Unreferenced music:** 26 pieces in bank 1 and one in bank 2 (`$6D1E`), labelled `B1_Orphan_…`/`B2_Orphan_…`. They decode cleanly as subroutines; some call each other or the songs' subroutines, and `$557A` runs on into a referenced subroutine.
- **SFX:** 79, *DKL2* format, stored from SFX 78 down to SFX 0; no gaps and no unreferenced SFX.

Subroutine labels carry the bank (`B1_Sub_4FB6`), since the same address exists in both banks.

## 4. RAM (`DKC_ram.inc`)

| Address | Name |
|---|---|
| `$C321` / `$C322` / `$C323` / `$C324` | `wSndTempoAcc` / `wSndTempo` / `wSndTick` / `wSndSweep` |
| `$C327` / `$C328` | `wSndMusicBank` / `wSndSong` |
| `$C329–$C32C` | `wSfxRequest1–4` |
| `$D000–$D3FF` (WRAM bank 4) | `wSndCh1–4` |

The channel fields are the same as in `DKL2_ram.inc`.

## 5. Raw PCM

The player belongs to the game modules in banks `$50`–`$52` (the module code at `$50:4000` and `$55:4000` installs it); bank 0 and the music driver know nothing about it.

- **Set-up** (`$50:4571`, `PcmInitHardware`): byte for byte the same as *Perfect Dark*'s: all channel DACs on, nothing triggered, so NR50 scales a constant level. It also sets the table pointer `hRawPcmTableBank`/`hRawPcmTable` to `$52:41C2`. `PcmSetStatVector` (`$50:45F8`) makes the STAT vector (`$0048`: `jp $C330`) jump to `RawPcmStatIsr` (`$CCC0`).
- **ISR** (`RawPcmStatIsr`, `$CCC0`, template `$51:44B4–$44F0`): first does the module's raster effects (scroll changes at lines `$2A` and `$3F`), then a gate at `$CCDE`: `nop`, `nop` while off, `jr z,+2` while on. With the gate on, even lines go on to `ld a,[bank:address]` / NR50 = `a` / step the address (77 samples per frame, about **4,599 Hz**); the bank is not changed within a sample.
- **Start** (`RawPcmPlay`, `$51:4442`, `c` = sample): reads the 4-byte entry (bank, address, length in frames) and writes it into the ISR (`wRawPcmBank` `$CCE3`, `wRawPcmAddr` `$CCE8`) and `hRawPcmFrames` (`$FFDC`); does nothing while `[$C8AA]` is set.
- **Table** (`TblRawPcm`, `$52:41C2`): 11 samples in banks `$53–$56`, 0.1–3.0 s each (45,430 bytes in all). The bytes after entry 10 are not a valid entry.

Because the length is counted in frames, the end of a sample is approximate: samples 1 and 3 run 24 and 13 bytes into the next sample when 77 bytes per frame are assumed.

`python3 dkc_samples.py "Donkey Kong Country (UE) (M5) [C][!].gbc" outdir` writes `raw_00–10.wav` (4,599 Hz, 8-bit mono).
