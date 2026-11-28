# Ocean Sound Engine Family (RoboCop → Hook / RoboCop 2 / Parasol Stars / Super James Pond → Jurassic Park 1 and 2 → Mr. Nutz; Left Field's Disney games)

Overview of the Ocean Game Boy sound engine credited to Jonathan Dunn, as seen in ten games:

| Game | Form | Driver location | Version |
|---|---|---|---|
| RoboCop (U) (V1.1) — file `Robocopy (U) (V1.1).gb` | ROM, 64 KB, MBC1 | bank 3 `$6600–$7FDB` (code `$6600–$6B84`) | **v1** (commands `$80–$AE`) |
| RoboCop 2 (U) | ROM, 128 KB, MBC1 | bank 2 `$4000–$68D4` (code `$4000–$458A`) | **v2** (commands `$C0–$EE`) |
| Hook (E) | ROM, 128 KB, MBC1 | bank 2 `$4000–$6174` (code `$4000–$459E`) | **v2 code with v1 commands** |
| Parasol Stars (UE) | ROM, 128 KB, MBC1 | bank 6 `$4000–$691B` (code `$4000–$459F`) | **v2 code, commands `$E8–$FF`** |
| Jurassic Park (E) (M5) | ROM, 256 KB, MBC1 | bank 13 `$4000–$6C06` (code `$4000–$467C`) | **JP1**: Hook's code and commands + tempo, length bytes, ch3 volume envelope |
| Jurassic Park 2: The Chaos Continues (UE) (M4) | ROM, 256 KB, MBC1 | bank 3 `$4000–$6D10` (code `$4000–$478D`) | **JP2**: JP1 + more commands, envelopes on all music channels |
| Super James Pond (E) | ROM, 128 KB, MBC1 | bank 7 `$4000–$6C8B` (code `$4000–$45B2`) | **SJP**: Hook's code and commands + jump table, a sequence table per tune |
| Mr. Nutz (U) | ROM, 256 KB, MBC1 | bank 3 `$4000–$7D4E` (code `$4000–$47CE`) | **NZ**: JP2's note code, no lists: tunes are chains of 4-channel parts; codes `$80–$A0` |
| Beauty and the Beast: A Board Game Adventure (E) | original source + ROM | bank 5 `$4EF0–$7887` | **LF** (Left Field) |
| The Little Mermaid II: Pinball Frenzy (E) | original source + ROM | banks 1 and 2 `$4000–` | **LF**, two-bank build |

Per-game pages:
- [RoboCop2_SoundDriver.md](RoboCop2_SoundDriver.md) — reference for the pre-Left Field versions;
- [RoboCop_SoundDriver.md](RoboCop_SoundDriver.md), [Hook_SoundDriver.md](Hook_SoundDriver.md), [ParasolStars_SoundDriver.md](ParasolStars_SoundDriver.md);
- [JurassicPark_SoundDriver.md](JurassicPark_SoundDriver.md) — reference for the Jurassic Park revision; [JurassicPark2_SoundDriver.md](JurassicPark2_SoundDriver.md);
- [SuperJamesPond_SoundDriver.md](SuperJamesPond_SoundDriver.md) (differences from Hook); [MrNutz_SoundDriver.md](MrNutz_SoundDriver.md) (differences from Jurassic Park 2);
- [BeautyAndTheBeast_SoundDriver.md](BeautyAndTheBeast_SoundDriver.md) — full engine reference (Left Field version);
- [LittleMermaid2_SoundDriver.md](LittleMermaid2_SoundDriver.md).

All ten rebuild byte-identical with `rgbds\build.py`: the two Disney games from their original sources, the other eight from the disassemblies (`*_sound.asm`).

## Summary

- **All ten use the same engine.** They share:
  - the same routines in the same order (`KillAll`, `KillTune`, `KillSfx`, `InitTune`, `InitSfx`, `MzRefresh`, `Mz60Hz`);
  - the **SP-addressed channel blocks** with the same field offsets (Mr. Nutz: 3 lower after `MZ_SEQ_CURR`);
  - 4 music + 4 SFX channels, the SFX overriding the voice's register output;
  - sequence lists with LOOP/TRANS/JUMP (all but Mr. Nutz);
  - the same 22 command handlers in the same order (checked handler by handler in all eight ROM-only games; Jurassic Park 2 replaces `TIE` with `LONG`; Mr. Nutz drops `TIE` and adds `TRANS`, `GTRANS`, `TEMPO` and `HOLDON` handlers to Jurassic Park 2's set);
  - a `2048 − k/2^oct` period table, identical in RoboCop, RoboCop 2, Hook and Jurassic Park. Parasol Stars' table (also Super James Pond's) has extra high bits from octave 2 up ([ParasolStars_SoundDriver.md §3](ParasolStars_SoundDriver.md)); Jurassic Park 2's octave 8 differs ([JurassicPark2_SoundDriver.md §2.6](JurassicPark2_SoundDriver.md)), and Mr. Nutz uses Jurassic Park 2's table.
- **The command numbering changed four times** (the Jurassic Parks only add codes):
  - RoboCop, Hook and Super James Pond: even codes from `$80`;
  - RoboCop 2 and the Left Field version: even codes from `$C0` (Left Field inserts `EXIT` at `$C8`, moving the later codes up by 2, and adds `HWREGS` at `$F2`);
  - Parasol Stars: consecutive codes `$E8–$FF`;
  - Jurassic Park 1 and 2: Hook's codes, extended upwards (`$B0–$BE`), plus one-byte lengths `$C0–$FF`;
  - Mr. Nutz: consecutive codes `$80–$A0` (`$80` unreachable), with Jurassic Park 2's `$60` and `$C0–$FF`.
- **Hook sits between the two RoboCops.** It has RoboCop 2's code layout and fixes but RoboCop's command codes and 8-bit sequence lookup. It adds a frame-cycle counter the game reads, and a much shallower vibrato.
- **Parasol Stars is RoboCop 2's code** with a jump table in front and the dispatcher and list reader changed for the new numbering.
- **Super James Pond is Hook's code** without the frame-cycle counter, with a jump table in Parasol Stars' order and Parasol Stars' period table. Each tune has its own sequence table: `InitTune` stores the tune number, and the list reader indexes `TblMzTuneSeq[wMzTune]`.
- **Jurassic Park builds on Hook** (same command codes, vibrato and handlers). It adds a jump table, a tempo byte per tune, one-byte lengths, a global-transpose list command and a volume envelope on music ch3. **Jurassic Park 2** adds eight commands, length bytes after notes, a second tempo mode (with `OLDMODE` for the tunes carried over from Jurassic Park) and envelopes on all four music channels.
- **Mr. Nutz builds on Jurassic Park 2** (same jump table, `MzNote`, `MzVolEnv`, tempo modes and handlers) but drops the lists and the sequence table. A tune row is a tempo and a chain; a chain is a list of parts (four sequence pointers) with an end or a jump; `MzNextPart` starts the next part once all four music channels have ended. `InitTune` also switches the sound hardware on, so the data has no `POKE` set-up sequences.
- **Left Field added safety and convenience code.** The handlers themselves are unchanged. The additions are a click guard, shadow registers, a clean channel-end path, a hardware init in `InitTune`/`InitSfx`, a same-tune check, SFX numbered from 1 with a low-priority flag, `PlayingSfx`, and NR31/NR41 cleared every frame.

---

## 1. Command codes

| Command | RoboCop, Hook, SJP | JP1 / JP2 | Mr. Nutz | RoboCop 2 | Parasol Stars | BatB / LM2 | Args |
|---|---|---|---|---|---|---|---|
| (notes / list sequence numbers) | `$00–$7F` | `$00–$83` (JP2: `$60` = `NOISE`) | `$00–$80` (`$60` = `NOISE`) | `$00–$BF` | `$00–$E7` | `$00–$BF` | |
| `LOOP` (lists) | `$80` | `$80` | – | `$C0` | `$E8` | `$C0` | n |
| `TRANS` (lists) | `$82` | `$82` | `$80` (sequences; unreachable) | `$C2` | `$E9` | `$C2` | t |
| `JUMP` | `$84` | `$84` | `$81` | `$C4` | `$EA` | `$C4` | lo, hi |
| `END` | `$86` | `$86` | `$82` | `$C6` | `$EB` | `$C6` | |
| `EXIT` | – | – | – | – | – | `$C8` | |
| `LENGTH` | `$88` | `$88` | `$83` | `$C8` | `$EC` | `$CA` | l |
| `MANUAL` | `$8A` | `$8A` | `$84` | `$CA` | `$ED` | `$CC` | |
| `TIE` | `$8C` | `$8C` (JP2: `LONG` n) | `LONG` `$85` | `$CC` | `$EE` | `$CE` | |
| `REST` | `$8E` | `$8E` | `$86` | `$CE` | `$EF` | `$D0` | (len) |
| `GLION` | `$90` | `$90` | `$87` | `$D0` | `$F0` | `$D2` | t, l |
| `GLIOFF` | `$92` | `$92` | `$88` | `$D2` | `$F1` | `$D4` | |
| `EFFON` | `$94` | `$94` | `$89` | `$D4` | `$F2` | `$D6` | t, l |
| `EFFOFF` | `$96` | `$96` | `$8A` | `$D6` | `$F3` | `$D8` | |
| `VIBON` | `$98` | `$98` | `$8B` | `$D8` | `$F4` | `$DA` | d, t, l |
| `VIBOFF` | `$9A` | `$9A` | `$8C` | `$DA` | `$F5` | `$DC` | |
| `ARPON` | `$9C` | `$9C` | `$8D` | `$DC` | `$F6` | `$DE` | n |
| `ARPOFF` | `$9E` | `$9E` | `$8E` | `$DE` | `$F7` | `$E0` | |
| `ENV` | `$A0` | `$A0` | `$8F` | `$E0` | `$F8` | `$E2` | v |
| `DRUM` | `$A2` | `$A2` | `$90` | `$E2` | `$F9` | `$E4` | n, (len) |
| `POKE` | `$A4` | `$A4` | `$91` | `$E4` | `$FA` | `$E6` | a, v |
| `WAVE` | `$A6` | `$A6` | `$92` | `$E6` | `$FB` | `$E8` | 16 bytes |
| `TMP_WAVE` | `$A8` | `$A8` | `$93` | `$E8` | `$FC` | `$EA` | 16 bytes |
| `OLD_WAVE` | `$AA` | `$AA` | `$94` | `$EA` | `$FD` | `$EC` | |
| `DUTY` | `$AC` | `$AC` | `$95` | `$EC` | `$FE` | `$EE` | v |
| `SWEEP` | `$AE` | `$AE` | `$96` | `$EE` | `$FF` | `$F0` | hi, lo, l, n, (len) |
| `HWREGS` | – | – | – | – | – | `$F2` | e, lo, hi, (len) |
| `GTRANS` (lists) | – | `$B0` | `$97` (sequences) | – | – | – | t |
| `VOLENV` | – | `$B2` (`$B0` in sequences does the same) | `$98` | – | – | – | n |
| `ENVHOLD` | – | JP2 `$B4` | `$99` | – | – | – | n |
| `DUTY12` / `25` / `50` / `75` | – | JP2 `$B6` / `$B8` / `$BA` / `$BC` | `$9A` / `$9B` / `$9C` / `$9D` | – | – | – | |
| `OLDMODE` | – | JP2 `$BE` | `$9E` | – | – | – | |
| `TEMPO` | – | – | `$9F` | – | – | – | t |
| `HOLDON` | – | – | `$A0` (no effect) | – | – | – | |
| length byte | – | `$C0–$FF` (1–64 frames) | `$C0–$FF` | – | – | – | |

**Note-byte limits in sequences.**
- **RoboCop, Hook, Super James Pond, Jurassic Park 1 and 2, Parasol Stars and Mr. Nutz** compare note bytes with `JUMP` (`$84` in RoboCop, Hook, Super James Pond and the Jurassic Parks, `$EA` in Parasol Stars, `$81` in Mr. Nutz), and the Disney driver with `$C4`. So in all of these, `LOOP`/`TRANS` bytes inside a sequence are treated as notes (in Mr. Nutz this makes its own `TRANS`, `$80`, unreachable). Jurassic Park 2 and Mr. Nutz test `$60` (`NOISE`) first.
- **RoboCop 2 compares with `$C0`.** A `$C0` or `$C2` inside a sequence would therefore jump through the code bytes in front of its command table. The data never does this.
- **In the eight ROM-only games** the period lookup doubles the note with `add a,a` and loses the carry, so note *n* reads table offset 2*n* mod 256. Parasol Stars' data hits this with notes transposed below C1 ([ParasolStars_SoundDriver.md §3](ParasolStars_SoundDriver.md)).

## 2. What changed between versions

| Feature | RoboCop | Hook | SJP | RoboCop 2 | Parasol Stars | BatB / LM2 | JP1 | JP2 | Mr. Nutz |
|---|---|---|---|---|---|---|---|---|---|
| Entry | direct | direct | 6-vector jump table (Parasol Stars' order); the game calls the vectors | direct | 6-vector jump table at `$4000` | direct (LM2: jump table per bank) | 6-vector jump table (KillSfx before KillTune) | same table; the game calls the routines directly | JP1's table; the game calls the vectors |
| Sequence table index | 8-bit (≤128 sequences) | 8-bit | 8-bit, into the current tune's own table | 16-bit | 16-bit | 16-bit | 8-bit | 8-bit | none: parts point at sequences |
| `KillAllSound` | `call KillTune+18` (into the middle of `KillTune`; works) | `call KillSfx` | `call KillSfx` | `call KillSfx` | `call KillSfx` | `KillSfx` + `KillTune`; also clears `wMzPlaying` | `call KillSfx` + `KillTune` | same | `call KillSfx` + `KillTune` (`KillTune` also points `wMzPartPtr` at `NullChain`) |
| `InitTune` | no RAM clear | clears 2 unused bytes | clears 2 unused bytes; `wMzTune` = A | clears 2 unused bytes | clears 2 unused bytes | NR init, silence row 0, same-tune check | clears 2 unused bytes; 9-byte rows with tempo; envelope init lands 2 bytes off | same, envelope init fixed; tempo mode 0 | 3-byte rows (tempo, chain); NR52/NR30/NR10/NR51/NR50 init; no RAM clear |
| `InitSfx` | 0-based, no priority | same | same (`wMzSfx` = A, unused) | same | same | 1-based, low-priority bit | 0-based, no priority | same | same |
| Channel on test | `MZ_STATUS` ≠ 0 | ≠ 0 | ≠ 0 | ≠ 0 | ≠ 0 | bit 7 | ≠ 0 | ≠ 0 | ≠ 0 |
| End of a list | `MZ_VOLUME` = 0 and `MZ_STATUS` = 0 at once; NRx2 = 0 is then written every frame | same | same | same | same | `EXIT` path or a fading envelope | same | same | no lists: `END` stops the channel at once; the next part starts when all four music channels have stopped |
| `REST`, end of drum | volume 0 (+ retrigger on `REST`) | same | same | same | same | click guard | same | same; `REST` also stops the envelope | as JP2 |
| ch3 refresh | NR32 = `MZ_VOLUME` (unmasked); NR31 never written | same | same | same | same | NR32 & $60; NR31 = 0 | same | same | same |
| Extra | – | `wMzFrameCycle` (5…0) stepped by `MzRefresh`; vibrato delta Δ/(16*l*²) instead of Δ/(4*l*) | Hook's vibrato, no frame-cycle counter; `TblMzTuneSeq` | – | – | shadows, `PlayingSfx`, `HWREGS` | Hook's vibrato; tempo (frame skip), `GTRANS`, ch3 NR32 envelope, ch1 NR13/NR14 write guards | JP1's + tempo modes, NRx2 envelopes on all music channels, length bytes after notes, `NOISE`, NRx2 0 → $03 | JP2's + chains of parts (`MzNextPart`), `TEMPO`, `GTRANS` in sequences, `HOLDON` (no effect); `ldh` again |
| Period table | standard | standard | as Parasol Stars | standard | extra bits 2^(17 − octave) from octave 2 | 96 entries C1–B8 | standard | octave 8 = $1000 − standard | as JP2 |

Everything else is the same code: the note, glide, effect, vibrato (apart from Hook, Super James Pond, the two Jurassic Parks and Mr. Nutz, which share Hook's shallow vibrato), arpeggio, drum, wave, duty and sweep handlers, the list reader (not in Mr. Nutz), and the duration counter.

## 3. Tables and RAM at a glance

| | RoboCop | Hook | Super James Pond | RoboCop 2 | Parasol Stars | Jurassic Park | Jurassic Park 2 | Mr. Nutz |
|---|---|---|---|---|---|---|---|---|
| `TblMzCmd` | `$67C2` | `$41D6` | `$41E1` | `$41C9` | `$41DE` | `$4275` (24) | `$42E5` (30) | `$4354` (33) |
| `TblMzFrq` | `$6B85` | `$459F` | `$45B3` | `$458B` | `$45A0` | `$467D` | `$478E` | `$47CF` |
| `TblMzDrum` | `$6C47` (16) | `$4661` (19) | `$4675` (18) | `$464D` (15) | `$4662` (18) | `$4767` (20) | `$4850` (20) | `$4891` (20) |
| `TblMzArp` | `$6F1B` (22) | `$49D7` (32) | `$4981` (6) | `$49C0` (46) | `$496E` (9) | `$505B` (36) | `$4F37` (39) | `$51D6` (6) |
| `TblFxList` | `$6FEB` (17) | `$4AF9` (31) | `$49AD` (11) | `$4C3E` (25) | `$49E1` (20) | `$4B3F` (40) | `$4C28` (21) | `$4C9D` (46) |
| `TblMzTune` | `$7190` (6) | `$4DD5` (9) | `$4AEB` (8) | `$4DF0` (8) | `$4C21` (7) | `$4E46` (10, 9-byte rows) | `$6CA2` (12, 9-byte rows) | `$7D31` (10, 3-byte rows: tempo, chain) |
| `TblMzSeq` | `$71C0` (57) | `$4E1D` (120, of which 115–119 point past the data) | `$4B41` (118) and `$4C2D` (80), chosen per tune by `TblMzTuneSeq` `$4B2B` | `$4E30` (132) | `$4C59` (139) | `$4EA0` (116) | `$4E37` (120, of which 115–119 point at `TblMzTune`) | – (parts point at sequences) |
| Music ch1 block | $DA0C | $C296 | $C622 | $D419 | $D98B | $DE49 | $DE0B | $DDD5 |
| SFX ch1 block | $DAC4 | $C696 | $C8D2 | $D6C9 | $DC3B | $DF29 | $DEE3 | $DEAD |
| Block spacing | 46 | 256 | 172 | 172 | 172 | 56 | 54 | 54 |
| Saved SP | $DA04 | $C2C3 | $C59C | $D393 | $D905 | $DE36 | $DDFB | $DDC4 |

The counts come from the gap between each table and the lowest address any table points to (fixed counts for the Jurassic Park and Mr. Nutz tune tables). The Jurassic Parks and Mr. Nutz also have `TblMzVolEnv`: `$473F` (4), `$50C8` (28) and `$5200` (28).

## 4. Data style

- **RoboCop, RoboCop 2 and Hook:**
  - tune lists of sequence numbers with LOOP and TRANS; looping tunes end with list `JUMP`;
  - a separate hardware set-up sequence (POKE NR52/NR30/NR10/NR51/NR50) at the start of one or more channels of each tune: RoboCop seq 12 (the first sequence in its data), RoboCop 2 seq 110, Hook seq 87 (ch1–3 of every tune).
- **Super James Pond:** Parasol Stars' style (a `TRANS` before most list entries, 903 `LENGTH`s); three set-up sequences (one in table A, two in table B). An unreferenced 4 KB copy of an older build of the data follows the real data in the bank.
- **Parasol Stars:**
  - `LENGTH` before notes rather than `MANUAL` lengths (865 `LENGTH`s);
  - a `TRANS` before every list entry;
  - the set-up POKEs inside each tune's first ch3 sequence, together with a `WAVE`;
  - a shared `SilentList` (a REST sequence that ends a channel at once when read as a list).
- **Jurassic Park:**
  - length bytes before notes (1,178; only 6 `LENGTH`s);
  - the hardware set-up sequence (114) starts ch3 of every tune;
  - `GTRANS` key changes in the ch1 and ch2 lists; every ch3 part except tune 8's sets a `VOLENV`.
- **Jurassic Park 2:**
  - in the new tunes, length bytes both before and right after notes; `VOLENV` instruments on every channel (390), fixed-duty commands;
  - tunes 6–10 are Jurassic Park's tunes 1, 2, 3, 5 and 6 with new instruments, played in `OLDMODE`.
- **Mr. Nutz:**
  - chains of parts instead of lists (184 chain entries, 91 distinct parts, 250 sequences); parts are reused within a tune, never across tunes;
  - Jurassic Park 2's new-tune style: length bytes right after notes (2,575), `VOLENV` instruments (528); no `POKE`s, a `WAVE` at the start of each tune's first ch3 sequence, and `TEMPO` changes inside some tunes.
- ***Beauty and the Beast*:** hand-written sequences using tempo constants with British note-value names (`SQ`, `QV`, `CR`, `MN`, `SB`), arpeggio chord tables and drum period lists.
  - Rows 11–18 of its tune table have labels unrelated to the game (`MANU`, `CHAMPIONS`, `TWOONE`, `MUFC`, …) and are not named in `sound.equ`.
- ***The Little Mermaid II*:** converted-looking data, one note per line with explicit lengths, plus `;total time` comments.

## 5. Disassembly files

In `GBAudioLab\Ocean\rgbds\`:

| File | Contents |
|---|---|
| `RoboCop_sound.asm`, `RoboCop2_sound.asm`, `Hook_sound.asm`, `ParasolStars_sound.asm`, `JurassicPark_sound.asm`, `JurassicPark2_sound.asm`, `SuperJamesPond_sound.asm`, `MrNutz_sound.asm` | the eight disassemblies (code + data) |
| `*_ram.inc` | each game's RAM addresses |
| `ocean_sound.inc` | channel-block offsets, note names (`C1`…`B8`), and the data macros (`mz_seq`, `mz_loop`, `mz_trans`, `mz_note`, `mz_rest`, `mz_length`, …, `drum_vol`/`drum_step`/`drum_end`, `arp_end`; for the Jurassic Parks also `mz_len`, `mz_gtrans`, `mz_volenv`, `mz_long`, `mz_noise`, `mz_envhold`, `mz_duty12`…`mz_duty75`, `mz_oldmode`, `venv_step`/`venv_hold`/`venv_end`). The channel-block offsets are skipped when `ocean_nz.inc` has already defined Mr. Nutz's layout |
| `ocean_v1.inc`, `ocean_v2.inc`, `ocean_ps.inc`, `ocean_jp1.inc`, `ocean_jp2.inc` | the command codes of each numbering; the macros use these, so the same macro text assembles for every version (Super James Pond uses `ocean_v1.inc`) |
| `ocean_nz.inc` | Mr. Nutz: command codes, its channel-block layout, and the macros only it uses (`mz_tempo`, `mz_holdon`, `chain_part`, `chain_jump`, `chain_end`) |
| `tools\ocean_dis.py`, `tools\sm83.py` | the generator that wrote the eight `*_sound.asm` files (`python tools\ocean_dis.py [robocop robocop2 hook parasol jp1 jp2 sjp nutz]`). Re-running it overwrites the files |
| `build.py` | assembles everything and compares it with the ROMs |

```
python build.py
Beauty and the Beast               bank 05 $4EF0-$7887  10648 bytes, 0 mismatches
Little Mermaid II sound1           bank 01 $4000-$7FFF  16384 bytes, 0 mismatches
Little Mermaid II sound2           bank 02 $4000-$7FFF  16384 bytes, 0 mismatches
RoboCop                            bank 03 $6600-$7FDB   6620 bytes, 0 mismatches
RoboCop2                           bank 02 $4000-$68D4  10453 bytes, 0 mismatches
Hook                               bank 02 $4000-$6174   8565 bytes, 0 mismatches
ParasolStars                       bank 06 $4000-$691B  10524 bytes, 0 mismatches
JurassicPark                       bank 0D $4000-$6C06  11271 bytes, 0 mismatches
JurassicPark2                      bank 03 $4000-$6D10  11537 bytes, 0 mismatches
SuperJamesPond                     bank 07 $4000-$6C8B  11404 bytes, 0 mismatches
MrNutz                             bank 03 $4000-$7D4E  15695 bytes, 0 mismatches
ALL MATCH
```

Built with RGBDS 0.9.4.
