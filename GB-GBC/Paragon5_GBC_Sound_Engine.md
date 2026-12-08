# Paragon 5 Game Boy (Color) Sound Engine — "rv6502's GB sound system V1.1"

Code by Stéphane Hockenhull (rv6502), © 1999–2014, written August 1999. This document is built from the original source in `(Original source driver)` and was checked against two retail ROMs that use it: **Project S-11** (multi-bank build) and **Tom and Jerry – Mouse Hunt** (compact, single-bank build).

---

## 1. Source package overview

| File | Purpose |
|---|---|
| `soundsys.asm` / `soundsys.inc` | **Full (multi-bank) player.** The core frame code and all jump tables live in HOME (ROM0). Every pointer to music, instrument or SFX data is paired with a ROM bank number. |
| `one_bank/sndsys_c.asm` / `sndsys_c.inc` | **Compact player.** It is the same engine with every bank-switching path removed. It is assembled into `CODE[$4000], BANK[1]` with a jump vector at `$4000`, so the whole 16 KiB bank (player + music + SFX) can be lifted out and dropped into any ROM bank. |
| `one_bank/stubs/*` | Glue code for using the compact bank from RGBDS (`audio.inc`) or GBDK C (`sound.h`/`sound.s`). It expects the bank as `audio.bin`. |
| `base.asm`, `base.inc`, `mbc5.inc`, `project.def`, `gfxdef.inc`, `dmadef.inc`, `highram.def` | Paragon 5's generic RGBDS framework: the header, `fcall` far-call macro, MBC5 bank macros (`MBC_SelectRom`, `MBC_SelectRomQuick`), the `ROMBank` and `intRAMBank` shadows, and the CGB/DMG flag. |
| `multibnk/` | Test player for the multi-bank build (`main.asm`, `music.def`, `sfx.def`). `_player.gb` is a 64 KiB build containing `s11space` (Project S-11 "space" theme) and a demo song `music`. |
| `one_bank/` | Test player for the compact build. `_player.gb` is a 32 KiB build with demo songs `music` and `music2`. Neither song appears in either retail game. |
| `Makefile.txt`, `make.bat`, `link.txt` | Build scripts for `rgbasm`, `xlink` and `rgbfix` (old RGBDS 1.x syntax: `SECTION … HOME/CODE/BSS`, `GLOBAL`, `fcall`). |

Song and instrument data were produced by an external tracker/exporter. The tool itself isn't included; `music.def` includes `..\..\export\<name>.inc/.z80`. Labels follow the pattern `Inst_<name>` (instrument pointer table) and `Music_<name>` (order list).

---

## 2. Public API

| Multi-bank | Compact (jump vector) | In | Notes |
|---|---|---|---|
| `SoundSystem_Init` | `Audio_Init` `$4000` | – | Sets all instrument pointers to the dummy `Music_InstrumentEnd`, ChannelVols = `$80`, NR52=`$F1`, NR10=0, NR50=`$77`, NR51=`$FF`, and stops music. |
| `SoundSystem_FrameProcess` | `Audio_FrameProcess` `$4003` | – | Call **once per frame (60 Hz)**, normally after VBlank. The engine never touches interrupts. |
| `Music_Play` | `Audio_Music_Play` `$4006` | Multi: `BC`=bank, `HL`=order list (the caller must fill `MusicInstrumentTable/Bank` first; see `MusicSelect` in `multibnk/main.asm`). Compact: `A`=song number. | Calls `Music_Stop` internally. |
| `Music_Stop` | `Audio_Music_Stop` `$4009` | – | Pauses the sequencer (`MusicPlayMode`=0) and silences every channel music currently owns. SFX keep running. |
| `Music_Resume` | `Audio_Music_Resume` `$400C` | – | `MusicPlayMode`=1. |
| `SFX_Play` | `Audio_SFX_Play` `$400F` | `A`=SFX number, `L`=note (0–71) | Multi: up to 4 pending starts (`SoundFXStart[4]`, `$FF` = empty) sharing one `SoundFXNote`. Compact: a 4-entry ring buffer of (sfx, note) pairs. |
| `SFX_Stop` | `Audio_SFX_Stop` `$4012` | – | Silences channels owned by SFX. |
| `SFX_LockChnl3` | `Audio_SFX_LockChnl3` `$4015` | – | Reserves CH3 for an external routine (e.g. a "real" timer-IRQ sample player): Ch3Lock=1, the CH3 ownership bit is cleared and the CH3 instrument pointer is reset. |
| `SFX_UnlockChnl3` | `Audio_SFX_UnlockChnl3` `$4018` | – | Gives CH3 back. The caller should turn CH3 off first. |

The whole player uses WRAM `$DF80–$DFFF`. On CGB it switches SVBK (`$FF70`) to `SOUNDSYSTEM_RAMBANK` (1 by default) on entry and restores `intRAMBank` on exit. Multi-bank calls also save and restore the current ROM bank through `ROMBank`.

---

## 3. RAM map

### 3a. Multi-bank build (`soundsys.inc`)
```
DF80 MusicSyncFlag            1   value set by song cmd SYNCFLAG (for visual sync)
DF81 SoundFXLock              1   %4321 4321 : hi nibble/lo nibble per channel, 1 = owned by music, 0 = locked by SFX
DF82 SoundFXTable             2   pointer to SFX table (4 words per SFX)
DF84 SoundFXBank              2
DF86 SoundFXStart             4   pending SFX numbers ($FF = none)
DF8A SoundFXNote              1
DF8B MusicSFXPanning          1   shadow of NR51
DF8C MusicSFXInstPause        4   frames left before each channel's instrument stream is read again
DF90 MusicSFXInstPtr          8   instrument/SFX stream pointer per channel
DF98 MusicSFXInstBank         8
DFA0 MusicSFXInstChnl3WaveID  1
DFA1 MusicSFXInstChnl3Lock    1
DFA2 MusicPlayMode            1
DFA3 MusicNextFrame           1   sequencer tick countdown
DFA4 MusicCommandPtr          2
DFA6 MusicCommandBank         2
DFA8 MusicOrderPtr            2   points to the *next* order entry
DFAA MusicOrderBank           2
DFAC MusicInstrumentTable     2
DFAE MusicInstrumentBank      2
DFB0 MusicPatternLoopCounter  1
DFB1 ChannelMusicFreqs        8   note frequency requested by music (restored after an SFX ends)
DFB9 ChannelMusicNotes        8   (only 4 bytes used: note index per channel)
DFC1 ChannelFreqs             8   current frequency per channel
DFC9 ChannelVols              4   high nibble = volume OR'd into ENVELOPE cmd
DFCD MusicSpeed               1
DFCE ChannelMusicEffects      4   active effect per channel (ch1–3 only are processed)
DFD2 ChannelMusicFXParam      8
DFDA ChannelMusicFXParam2     8
DFE2 Temp                     2
```
### 3b. Compact build (`sndsys_c.inc`)
```
DF80 MusicSyncFlag   DF81 MusicPlayMode   DF82 SoundFXLock   DF83 SoundFXWrite   DF84 SoundFXRead
DF85 SoundFXStart[8] (sfx,note)x4         DF8D MusicSFXPanning   DF8E MusicSFXInstPause[4]
DF92 MusicSFXInstPtr[8]   DF9A Chnl3WaveID   DF9B Chnl3Lock   DF9C MusicNextFrame
DF9D MusicCommandPtr   DF9F MusicOrderPtr   DFA1 MusicInstrumentTable   DFA3 PatternLoopCounter
DFA4 ChannelMusicFreqs[8]  DFAC ChannelMusicNotes[8]  DFB4 ChannelFreqs[8]  DFBC ChannelVols[4]
DFC0 MusicSpeed  DFC1 ChannelMusicEffects[4]  DFC5 FXParam[8]  DFCD FXParam2[8]  DFD5 Temp[2]
```
No bank fields. The SFX table is the linked label `SFX_Table`, and songs are taken from `Music_Table`.

---

## 4. Frame processing order (`SoundSystem_FrameProcess`)

1. **SFX start.** For each pending SFX, look up its 4 channel pointers (`SFX_Table + n*8`). Any non-NULL pointer replaces that channel's instrument stream. The channel's `ChannelFreqs` is set from `FrequencyTable[note]`, its music-ownership bit in `SoundFXLock` is cleared (`and %11101110` etc.), and its pause is set to 1 so it runs this frame. If CH3 is externally locked, CH3 SFX are ignored.
2. **Instrument/SFX streams, channels 1→4.** `MusicSFXInstPause[ch]` is decremented. When it reaches 0, commands are read until a `FRAMEEND n` (which reloads the pause with `n`, where 0 = 256) or `END`.
3. **Music effects** (only if `MusicPlayMode`≠0) for channels 1–3, and only where music still owns the channel. Vibrato, arpeggio ("triple note") and pitch slides all write NRx3/NRx4 directly every frame. CH4 has no effect table.
4. **Sequencer tick.** When `--MusicNextFrame` reaches 0, pattern commands are read until one of the `ENDOFFRAME*` commands sets the next delay.

All register writes happen at frame rate. There is no timer IRQ anywhere in the engine.

---

## 5. Song data format

### 5a. Song tables
* **Compact:** `Music_Table: dw Inst_<song>, dw Music_<song>` (4 bytes per song, all in the player bank). `Audio_Music_Play(A)` indexes it with `A*4`.
* **Multi-bank:** the table is user code. The test player and Project S-11 both use 8-byte entries: `dw BANK(Inst), dw Inst, dw BANK(Music), dw Music`.

### 5b. Order list (`Music_<song>`)
4 bytes per entry: `dw pattern_ptr, dw pattern_bank`. The compact player reads only the pointer but keeps the 4-byte stride. There is no terminator. A pattern ends the song with `ENDOFSONG` or loops with `GOTOORDER`.

### 5c. Pattern commands (one byte opcode, index ×2 into `SSFP_Music_JumpTable`)

The channel/instrument byte used below is `II` = `(instrument << 2) | channel` (channel 0–3 → CH1–CH4). The instrument pointer is `Inst_table[instrument]` (word table, `and $FC / srl a` = ×2).

| Op | Name | Args | Effect |
|---|---|---|---|
| `00` | ENDOFFRAME | `n` | Wait `n` ticks (frames). |
| `01` | PLAYINSTNOTE | `note`, `II` | Store `note` in ChannelMusicNotes, `FrequencyTable[note]` in ChannelMusicFreqs, then do PLAYINST. |
| `02` | PLAYINST | `II` | If music owns the channel: set the stream pointer to the instrument, pause=1, ChannelFreqs = ChannelMusicFreqs (retrigger with the last note). |
| `03` | SETVOLUME | `VVVV00cc` | ChannelVols[c] = V<<4 (used by the instrument `ENVELOPE` cmd). |
| `04` | VIBRATO_ON | `DDDD00cc` | Triangle vibrato of ±1 freq unit/frame. Depth D is the half-period in frames (FXParam = D, (D>>1)\|(D&1)). |
| `05` | EFFECT_OFF | `c` | Clear the effect on channel c. |
| `06` | SYNCFLAG | `v` | MusicSyncFlag = v. |
| `07` | ENDOFPATTERN | – | Advance to the next order entry (switching to its bank), next tick = 1. |
| `08` | GOTOORDER | `lo`,`hi` | MusicOrderPtr += signed 16-bit **byte** offset (relative to the *next* order, so `−4×k` jumps back k+1 entries). Takes effect at the next ENDOFPATTERN. |
| `09` | ENDOFSONG | – | MusicPlayMode = 0. The pointer is left on the command. |
| `0A` | SETSPEED | `s` | MusicSpeed = s. |
| `0B`–`0E` | ENDOFFRAME1X…4X | – | Wait speed×1/×2/×3/×4 ticks. |
| `0F` | PITCHUP_ON | `RRRRSS cc` | Every R frames add (S+1) to the frequency. |
| `10` | PITCHDOWN_ON | `RRRRSS cc` | Same, subtracting. |
| `11` | TRIPLENOTE_ON | `XY`, `c` | Arpeggio: note+X, note+Y, note, one step per frame (clamped to note 71). |
| `12` | EXTRA | `vvvvvv cc` | Write `v & $FC` straight to NR11/NR21 (duty/length) or NR32 (CH3 volume, unless locked). CH4 is ignored. |

Opcodes that exist in the source but were **disabled at build time** (commented out in the `.inc`, so they don't take a table slot): SETPANNING, DUALNOTE_ON, SETMASTERVOLUME, LOOPPATTERN (`MUSIC_CMD_LP`).

### 5d. Note/frequency table (`FrequencyTable`, HOME `$3F70` / compact `$7F70`)
72 words, notes 0–71 = **C1…B6** (the author's naming, from `audio.inc`). CH1–3 use the same 11-bit value. Note 11 (B1) = `$03D4` → CH3 wave frequency 65536/(2048−980) = 61.4 Hz.

---

## 6. Instrument / SFX stream format

SFX and instruments use the same byte-code. Each channel has its own interpreter and jump table (multi: HOME `$3EE8/$3F28/$3F40/$3F58`, compact `$7Exx/$7Fxx`). Opcodes 0–9 are common and 10–11 are channel-specific.

| Op | Name | Args | CH1 / CH2 | CH3 | CH4 |
|---|---|---|---|---|---|
| `00` | FRAMEEND | `n` | Stop reading for n frames (0 = 256). | ← | ← |
| `01` | START | `hi` | NRx3 = ChannelFreqs.lo, NRx4 = hi \| ChannelFreqs.hi (`$80` = trigger at the current note). | Same, plus NR30=`$80` (DAC on) first. | NR44 = hi |
| `02` | END | – | Rewinds onto itself (stream parks here). If an SFX held the channel, ownership returns to music and the music frequency is restored. | CH3 also writes NR30=0. | ← |
| `03` | ENVELOPE | `e` | NRx2 = e \| ChannelVols | Mapped to ENVELOPEVOL ("crash prevent"). | NR42 = e \| vol |
| `04` | STARTFREQ | `lo`,`hi` | Fixed frequency, ignoring the note. | Also NR30=`$80`. | NR43, NR44 |
| `05` | ENVELOPEVOL | `e` | NRx2 = e | NR32 = e (`$20`=100 %, `$40`=50 %, `$60`=25 %, 0=mute) | NR42 = e |
| `06` | STARTENVVOLFREQ | `e`,`lo`,`hi` | NRx2, NRx3, NRx4 | NR32, NR33, NR30=`$80`, NR34 | NR42, NR43, NR44 |
| `07`–`09` | PANMID / PANRIGHT / PANLEFT | – | Set/clear this channel's bits in NR51 (shadowed in MusicSFXPanning). | ← | ← |
| `0A` | (ch-specific) | | **PULSELEN** `d` → NR11/NR21 | **WAVE** `id` + 16 bytes → NR30=0, copy to `$FF30–$FF3F` | **POLYLOAD** `p` → NR43 |
| `0B` | (ch-specific) | | **SWEEP** `s` → NR10 (CH2 skips the byte) | **LEN** → NR31 | **LEN** → NR41 |

A typical one-shot instrument is `ENVELOPEVOL $20 / WAVE … / START $80 / FRAMEEND n / … / END`. Because START reads `ChannelFreqs`, every instrument plays at whatever note the pattern gave it.

### WAVE caching quirk
`WAVE` compares its ID byte with `MusicSFXInstChnl3WaveID` and skips the 16-byte load if they match, unless the ID is `$FF`. However, **nothing ever writes a new ID into that variable**: it stays `$FF` from `Init`. In practice every WAVE command reloads wave RAM, so the cache does nothing. Tom and Jerry's wave-morph drums use IDs `00`, `01`, `02`…; Project S-11's PCM uses `$FF` throughout.

---

## 7. How the 1920 Hz "PCM" works (no IRQ)

Sample playback isn't a separate feature. It's simply a CH3 instrument that changes the whole wave pattern every frame:

```
0A FF <16 bytes = 32 4-bit samples>   ; WAVE  (NR30=0, reload wave RAM)
01 80                                 ; START (NR30=$80, NR33/NR34 = note freq, trigger)
00 01                                 ; FRAMEEND 1
… repeated once per 32 samples …
02                                    ; END
```

* Each frame plays one 32-sample block, so **32 × 60 = 1920 samples/s**. Your assumption is right: the rate is locked to the 60 Hz frame call, so no timer interrupt is needed. The retrigger each frame restarts the wave at sample 0.
* The composer triggers these instruments at **note 11 (B1, `$03D4`)**. The wave then cycles at 61.4 Hz, a playback rate of **1963.8 Hz**, about 2.7 % faster than the 59.73 Hz frame. Each 32-sample block finishes about 0.9 sample before the next retrigger, which re-plays the first sample or so. This is the source of the faint frame-rate buzz.
* Triggering the same instrument at other notes resamples it (pitched drums or speech). Project S-11's `s11space` song uses this: inst 29 at C2 and inst 30 (which holds each block for 2 frames) at G2/C3.
* Volume is NR32 (only 4 levels), set with ENVELOPEVOL inside the stream.
* The cost is 16 bytes + 4 bytes of commands per frame, so a 1.6 s drum loop takes 2,112 bytes. Project S-11 uses 1.6 s and 3.2 s drum breaks heavily.

`SFX_LockChnl3` exists for an external, higher-rate sample player, but neither game examined here uses it.

---

## 8. Retail games

### 8a. Project S-11 (U) — multi-bank build
* MBC5, 512 KiB. The engine is in ROM0. Jump tables and the frequency table are at the source's fixed addresses (`$3EB8`/`$3EE8`/`$3F00`/`$3F28`/`$3F40`/`$3F58`/`$3F70`). The code is byte-identical to the multibnk test build apart from relocation (`Music_InstrumentEnd` is at `$16A3`).
* `MusicSelect`-style routine at `$167E`. **Song table at `$161E`**, 8 bytes per song, 12 songs. **SFX table at `10:7343`** (32 SFX, none use CH3).
* Song 7 (`0C:4E2A`) is the `s11space` song from the test ROM, byte-for-byte.

| Song | Instr. table | Order list | Orders / loop-to |
|---|---|---|---|
| 0 | 10:6587 | 10:4000 | 59 / 2 |
| 1 | 0B:5FAD | 0B:4000 | 57 / 2 |
| 2 | 0D:567B | 0D:4B66 | 53 / 12 |
| 3 | 0E:7D9B | 0E:7900 | 36 / 9 |
| 4 | 19:6763 | 19:4000 | 55 / 0 |
| 5 | 0A:7FB9 | 0A:7900 | 43 / 12 |
| 6 | 09:5FB9 | 09:5197 | 54 / 1 |
| 7 | 0C:59EF | 0C:4E2A | 57 / 9 (s11space) |
| 8 | 0A:5E0F | 0A:5000 | 39 / 0 |
| 9 | 0C:4DF2 | 0C:4000 | 37 / 2 |
| 10 | 03:647D | 03:4A00 | 18 / 1 |
| 11 | 01:7FB5 | 01:79E0 | 27 / 6 |

Patterns are spread across many banks (e.g. song 2 uses banks 01, 06, 0E, 15–1C), which is why this build is needed.

### 8b. Tom and Jerry – Mouse Hunt (E) — compact build
* MBC5, 1 MiB. The 16 KiB compact player bank is duplicated **17 times, in banks `$2D–$3D`**, each with its own music (and its own copy of the SFX). The code matches `one_bank` except for the 4 bytes holding the `Music_Table`/`SFX_Table` addresses. In every bank `SFX_Table` is at `$5768` (33 SFX) and songs start at `$5870`.
* The game switches to the bank for the current level and calls `Audio_Init`/`Audio_Music_Play` there, as `README.TXT` describes for "more than one bank of the audio system".

| Bank | Music_Table | Songs (orders) |
|---|---|---|
| 2D | 7256 | 0 (61), 1 (67) |
| 2E | 602D | 0 (77) |
| 2F | 631F | 0 (47) |
| 30 | 634B | 0 (59) |
| 31 | 62F1 | 0 (53) |
| 32 | 7DBF | 0 (37), 1 = same as 0 |
| 33 | 5FB8 | 0 (53) |
| 34–39 | 5F19 / 5F49 / 5F55 / 5F9A / 5F96 / 5F80 | 0 each (34–41) |
| 3A | 64CE | 0 (17) + 3 short jingles |
| 3B | 6880 | 0 (11) **← PCM drums** + 3 jingles |
| 3C | 664C | 0 (21), 1 (7) |
| 3D | 68D9 | 0 (16), 1 (3) |

Most Tom and Jerry "drums" on CH3 are **not** PCM. They are wavetable sequences: 4–12 smooth single-cycle shapes, morphing from saw to triangle, with wave IDs `00`–`06`, held 1–15 frames each and played at the note's pitch. True 1920 Hz PCM appears only in **bank 3B song 0** (three drum hits) and in **SFX 10**, which is present in all 17 banks.

---

## 9. Extracted PCM samples

Format: 8-bit unsigned mono WAV at **1920 Hz** (nibble×17). Each 32-sample block is one frame; a block held N frames is repeated N times, matching the hardware when played at ~60 Hz. `hw_render_*/` contains approximate CGB renders at 32768 Hz of each instrument at its most-used note, with NR32 volume steps applied. `hw_render_waveseq.zip` holds the same kind of render for the non-PCM wave-morph instruments. The SFX render uses B1 because the game supplies the SFX note at runtime.

| Game | Instrument | Bank:Addr | ROM offset | Blocks | Length | Main note | Uses | File |
|---|---|---|---|---|---|---|---|---|
| S-11 | song00 inst01 | 10:40F1–5176 | 0x0400F1 | 192 | 3.20 s | B1 | 24 | song00_inst01_10-40F1.wav |
| S-11 | song00 inst02 | 10:5177–61FC | 0x041177 | 192 | 3.20 s | B1 | 34 | song00_inst02_10-5177.wav |
| S-11 | song01 inst02 | 0B:4221–4A66 | 0x02C221 | 96 | 1.60 s | B1 | 6 | song01_inst02_0B-4221.wav |
| S-11 | song01 inst03 | 0B:4A67–52AC | 0x02CA67 | 96 | 1.60 s | B1 | 44 | song01_inst03_0B-4A67.wav |
| S-11 | song01 inst21 | 0B:566F–5EB4 | 0x02D66F | 96 | 1.60 s | B1 | 16 | song01_inst21_0B-566F.wav |
| S-11 | song04 inst01 | 19:40E1–5166 | 0x0640E1 | 192 | 3.20 s | B1 | 8 | song04_inst01_19-40E1.wav |
| S-11 | song04 inst14 | 19:52EA–5B2F | 0x0652EA | 96 | 1.60 s | B1 | 30 | song04_inst14_19-52EA.wav |
| S-11 | song04 inst28 | 19:5ED1–6714 | 0x065ED1 | 96 | 1.60 s | B1 | 22 | song04_inst28_19-5ED1.wav |
| S-11 | song06 inst01 | 09:5274–5AB9 | 0x025274 | 96 | 1.60 s | B1 | 161 | song06_inst01_09-5274.wav |
| S-11 | song07 inst29 | 0C:52C4–53D4 | 0x0312C4 | 12 (+tail) | 0.88 s | C2 | 3 | song07_inst29_0C-52C4.wav |
| S-11 | song07 inst30 | 0C:53D5–583E | 0x0313D5 | 51 (2 fr each) | 1.98 s | G2 | 7 | song07_inst30_0C-53D5.wav |
| S-11 | song08 inst01 | 0A:50A1–58E6 | 0x0290A1 | 96 | 1.60 s | B1 | 146 | song08_inst01_0A-50A1.wav |
| S-11 | song09 inst01 | 0C:4099–48DE | 0x030099 | 96 | 1.60 s | B1 | 44 | song09_inst01_0C-4099.wav |
| S-11 | song10 inst01 | 03:4A4D–5290 | 0x00CA4D | 96 | 1.60 s | B1 | 8 | song10_inst01_03-4A4D.wav |
| S-11 | song10 inst03 | 03:52C9–5B0E | 0x00D2C9 | 96 | 1.60 s | B1 | 9 | song10_inst03_03-52C9.wav |
| S-11 | song10 inst04 | 03:5B0F–6354 | 0x00DB0F | 96 | 1.60 s | B1 | 15 | song10_inst04_03-5B0F.wav |
| S-11 | song11 inst08 | 01:7B80–7CE4 | 0x007B80 | 16 (+tail) | 1.18 s | C4 | 17 | song11_inst08_01-7B80.wav |
| T&J | bank3B song00 inst29 | 3B:5F68–6033 | 0x0EDF68 | 9 | 0.15 s | B1 | 4 | bank3B_song00_inst29_3B-5F68.wav |
| T&J | bank3B song00 inst30 | 3B:6034–61F1 | 0x0EE034 | 20 | 0.33 s | B1 | 1 | bank3B_song00_inst30_3B-6034.wav |
| T&J | bank3B song00 inst31 | 3B:61F2–6399 | 0x0EE1F2 | 19 | 0.32 s | B1 | 4 | bank3B_song00_inst31_3B-61F2.wav |
| T&J | SFX 10 (CH3 part) | 2D:4ECF–5037 (+16 identical copies, banks 2E–3D) | 0x0B4ECF | 16 | 0.28 s | game-set | – | bank2D_sfx10_2D-4ECF.wav |

The 1.6 s and 3.2 s Project S-11 instruments are complete drum loops (one or two bars), retriggered every bar on B1.

Instruments classified as wavetable sequences rather than PCM, with full details in `p5_ch3_instruments.csv`:
* Project S-11 song07 inst12: 18 loads, played melodically on about 30 notes.
* Project S-11 song11 inst06/14/15: 3 loads each with long holds.
* 109 Tom and Jerry wave-morph drum/bass instruments.

---

## 10. Detection recipe (for GBPCM configs)

1. Find the frame code by its wave-load signature `21 30 FF AF` (`ld hl,$FF30 / xor a`) followed by `EA 1A FF` or `E0 1A`, and the frequency table `20 00 91 00 FC 00 60 01` at `$3F70` (multi) or `$7F70` (compact).
2. Compact song table: `87 87 C6 lo 6F 3E hi CE 00` (`add a / add a / add Music_Table&$FF …`). SFX table: `C6 lo 6F 78 CE hi`.
3. Multi-bank song table: find writes to `MusicInstrumentBank` (`EA AE DF`) and look back for `29 29 29 11 lo hi` (`ld de, MusicTable`).
4. Walk the order lists and patterns, then decode CH3 instruments. **PCM = at least 6 `0A FF` loads, at least 75 % of them distinct, median hold ≤ 2 frames, not played across many notes.**
5. Each `0A FF` gives 16 bytes = 32 nibbles (high nibble first). Output them in order at 1920 Hz.

Tools in this folder: `tools/p5parse.py` (song/instrument walker) and `tools/p5extract.py` (classifier + WAV writer; expects `s11.gbc` and `tj.gbc` in the working directory).
