# Monster Max — Sound Driver (Rare)

This page documents the sound driver and data in *Monster Max (U) (M6).gb*. The driver is split over three banks, which no other version documented so far does. Its channel page follows *Battletoads* ([BT_SoundDriver.md](BT_SoundDriver.md)), and its features follow *Ragnarok's World* ([BT2_SoundDriver.md](BT2_SoundDriver.md)). For the comparison with the other versions, see [Rare_SoundEngine_Family.md](Rare_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 256 KB, MBC1 (type `$01`) |
| Bank 0 | `$3BA7–$3CFA`: song start, the per-channel loop, the register copy, the end command and `TblPeriod` |
| Bank 3 | `$4F23–$51E6`: SFX code and tables, 18 SFX (+ 1 unreferenced) |
| Bank 5 | `$42AC–$7C98`: music code and tables, waves, 13 songs |
| Disassembly | `rgbds\MM_sound.asm` (+ `MM_ram.inc`, `MM_macros.inc`, `rare_notes.inc`) |
| Rebuild | assembles **byte-identical** to the ROM (all three sections) |

## Summary

- **Split driver.** `SndUpdate` (bank 5) calls `SndUpdateChannels` in bank 0. For each channel, that loop runs the music (bank 5), then switches to bank 3 for the SFX, then back to bank 5. The routines both parts share live in bank 0: the trigger and register copy, `MusCmd_End`, `SilenceChannel` and `TblPeriod`.
- **The *Battletoads* page layout** (music fields from `$00`, `CH_FIX_LEN` at `$08`) but at `$D500–$D8FF`, with a new **8-level call stack** (§5).
- **47 music commands (`$00–$2E`).** `$00–$16` mean what they mean in *Ragnarok's World* (big-endian `snd_jump`, `$02` = wave). From `$17` on, the set is new: 7 volume presets, `snd_call_1`–`_8` in a single run, five duty/envelope commands, volume alternation, and two ret variants. There are **no fixed-length presets**: only `snd_length n` and `snd_length_off`.
- **SFX choose their own channel and have priorities.** The first byte of an SFX is the channel. An SFX is ignored while one with a higher number plays on that channel. SFX `$80` starts a pair of SFX (§4).
- **SFX note bytes are normal notes.** The code doubles `byte & $7F`, unlike *Ragnarok's World* and *BT&DD*.
- **The game restarts ended songs.** The bank-0 game code at `$02E2` calls `SndIsMusicOn` and replays `wSndSong` when no channel plays music.
- **A different writing style:** 3,092 notes have a length byte and only 546 use a fixed length. In the other three games, fixed lengths are in the majority.

---

## 1. Interface

| Address | Does |
|---|---|
| `$0048–$0063` | the interrupt handler maps bank 5 and calls `SndUpdate` (`$05:42AC`), then restores `hRomBank` |
| `$0064` | `c` = SFX number: maps bank 3 and calls `SndStartSfx` (`$03:4F23`) |
| `$3BA7` | `SndPlaySong(a)`: saves `a` in `wSndSong`, maps bank 5, sets NR10 = 0, NR30 = `$80` and NR50 = NR51 = NR52 = `$FF`, loads wave 1, then calls `SndInitSong` (`$05:42FC`) |
| `$3BD7` | `SndIsMusicOn`: carry set if any channel's `CH_MUS_ON` is nonzero |

The bank is selected through `hRomBank` (`$FF88`), and the previous one is saved in `hRomBankSave` (`$FF89`). `SndUpdate` is `call SndUpdateChannels` then `SndWriteRegs`.

These call sites were found by reading the code; the game was not run.

## 2. Music

- **Notes** are `$80` + index + `CH_TRANSPOSE`, then a length byte unless there is a fixed length. Song 9 uses `$BD` twice (period 0).
- **Volume alternation** is kept in two slots, `CH_VOL_ALT` and `CH_VOL_ALT2`, rather than in the nibbles of one byte:
  - `snd_vol_alt $xy` sets `CH_VOL_SET` = `CH_VOL_ALT` = *x* `<< 4` and `CH_VOL_ALT2` = *y* `<< 4`.
  - At each note the two slots are swapped, and the note gets the old `CH_VOL_ALT`. So the notes alternate *x*, *y*, *x* …, starting with *x*, the opposite order to *Ragnarok's World*.
  - A rest does not swap.
- **`SndInitSong`** clears `CH_FIX_LEN`, `$23`, the slide and the transposition, sets `CH_STACK` = `$09`, `CH_MUS_ON` = `CH_MUS_LEN` = 1, and `wSndSweep` = `wSndTempoAcc` = 0.
- **Duty commands write the NRx4 image** with `$80` (`snd_duty12_env`, `_25_`, `_50_`) or `$00` (`snd_duty12_env_b`). Bit 7 is dropped at the next note, so both forms only clear the length enable, and `$25` and `$29` behave the same.

## 3. Commands (`MM_macros.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00` | `snd_end` | | handler in bank 0 (`$3C49`) |
| `$01` | `snd_jump` | address (big-endian) | |
| `$02` | `snd_wave` | n | |
| `$03` | `snd_duty_env_len` | NRx1, NRx2, x | |
| `$04` / `$05` | `snd_call` / `snd_ret` | n, w / – | |
| `$06` / `$07` / `$08` | `snd_pan_left` / `_right` / `_both` | | |
| `$09` | `snd_sweep` | NR10 | `wSndSweep` |
| `$0A` / `$0B` | `snd_length` / `snd_length_off` | n / – | |
| `$0C` / `$0D` | `snd_vibrato` / `_off` | len, speed, step | |
| `$0E` / `$0F` | `snd_slide` / `snd_slide_down` | delay, speed, count, step, reversed | |
| `$10` | `snd_vol` | n | also volume alternation off |
| `$11` / `$12` | `snd_tempo` / `_add` | t / s | |
| `$13` / `$14` / `$15` | `snd_transpose` / `_add` / `_all` | s | |
| `$16` | `snd_vibrato_delay` | len, speed, step, delay | |
| `$1C`, `$19`, `$17`, `$18`, `$1B`, `$1A`, `$2E` | `snd_vol_2`, `_3`, `_4`, `_6`, `_7`, `_8`, `_9` | | also volume alternation off |
| `$1D`–`$20`, `$24`, `$22`, `$23`, `$21` | `snd_call_1`–`_4`, `_5`, `_6`, `_7`, `_8` | w | |
| `$25` / `$26` / `$28` | `snd_duty12_env` / `25` / `50` | NRx2 | NRx1 = `$00` / `$40` / `$80` |
| `$29` | `snd_duty12_env_b` | NRx2 | as `$25` (see §2) |
| `$27` | `snd_duty_len_env40` | NRx1 | NRx2 = volume = `$40`, length enable on |
| `$2A` | `snd_ret_length_off` | | |
| `$2B` / `$2C` | `snd_vol_alt` / `_off` | *xy* / – | |
| `$2D` | `snd_ret_reset` | | volume alternation off, `snd_length_off`, `snd_ret` |

- **Not used in the data:** `$09` sweep, `$0F` `snd_slide_down`, both tempo commands and `$15` `snd_transpose_all`. The other 42 are used.
- **Most common:** `snd_duty12_env` (433), `snd_call_1` (414), `snd_duty25_env` (394) and `snd_ret` (354).

## 4. Sound effects (bank 3)

`SndStartSfx(a)`:

- **Below `$80`:** starts SFX *a*.
- **With bit 7 set:** starts the two SFX listed in `TblSfxPair` at (2*a* & `$FF`). The table has one entry, so only `$80` is valid: SFX 3, then SFX 4.

For each SFX, `SndStartSfx_One` reads the channel from the first byte. It returns at once if *a* < `CH_SFX_ON` of that channel. Otherwise it stores *a* there and starts the SFX:

```
Sfx03:
	db 1	; channel 2
	sfx_header $8A, $00, $F3, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 11, 44, 1
	note D#4, 14
	sfx_end
```

- **The commands** are those of *Ragnarok's World*: `$00` end, `$01` duty/envelope/length, `$02` vibrato, `$03` slide, `$04` sweep.
- **The note bytes are doubled by the code**, so they are ordinary note constants.
- **`TblSfx` (`$50BB`)** has 19 words. Entry 0 holds `$B918`, which is not a valid pointer: SFX 0 means none.
- **One more SFX** (`Orphan_Sfx_5117`, a vibrato SFX on channel 2) is in the data but not in the table.
- **Shared bytes:** 2 of the SFX streams, without the channel byte, are byte for byte the same as SFX in *Ragnarok's World* and *BT&DD*. Those games read note bytes as byte offsets, so the same bytes give different pitches there.

## 5. RAM (`MM_ram.inc`)

Globals: `wSndChIdx` `$D900`, `wSndTempoAcc` `$D901`, `wSndTempo` `$D902`, `wSndTick` `$D903`, `wSndSweep` `$D904`, `wSndSfxNum` `$D905`, `wSndSong` `$D906`. Channel pages `$D500`–`$D800`:

| Offset | Field |
|---|---|
| `$00` / `$01` / `$02` | `CH_MUS_ON` / `CH_MUS_LEN` / `CH_MUS_PTR` |
| `$04–$07` / `$08` | NRx1–NRx4 image / `CH_FIX_LEN` |
| `$09` | `CH_STACK` = `$09` + depth |
| `$0A–$11` | call counts, at `[CH_STACK]` |
| `$12–$21` | return pointers, at 2 × `[CH_STACK]` − 2 |
| `$22` / `$23` | `CH_TRANSPOSE` / cleared by `SndInitSong`, otherwise unused |
| `$24` / `$25` | `CH_VOL` / `CH_VOL_SET` |
| `$26–$2B` / `$2C–$30` | slide / vibrato (same order as *Battletoads*) |
| `$31–$38` | SFX: on (number = priority), speed, accumulator, length, fixed length, volume, volume set, pointer |
| `$3A–$3F` / `$40–$44` | SFX slide / SFX vibrato |
| `$45–$48` | SFX NRx1–NRx4 image |
| `$49` / `$4A–$4E` | `CH_REG_MASK` / output NRx1–NRx4, trigger |
| `$4F` / `$50` | `CH_VOL_ALT` / `CH_VOL_ALT2` |

## 6. Tables and data

| Address | Content |
|---|---|
| `$00:3C5B` | `TblPeriod` (80 words, the same as DKL2) |
| `$03:504C` | `TblSfxCmd` (5) |
| `$03:50BB` / `$03:50E1` | `TblSfx` (19) / `TblSfxPair` (1 entry); SFX data `$50E3–$51E6` |
| `$05:4467` | `TblMusCmd` (47 words) |
| `$05:4529` | `TblPanMask` |
| `$05:46B6` | `TblWave` (9 × 16, the same as DKL2) |
| `$05:4746` / `$05:4753` | `TblSongTempo` (13) / `TblSong` (13 × 4 words) |
| `$05:47BB–$7C98` | songs |

- **Songs.** There is no empty song. Songs 0 and 10 end (and are then restarted by the game, §1), and the other 11 loop. Tempos range from `$58` to `$8A`.
- **Unreachable music.** Four runs (`$55BC`, `$5672`, `$5732`, `$5C04`; 182 bytes) follow a jump, end or return. Each parses cleanly as music (`Orphan_…`).
- **No data errors.** Every reference reads the same way from every caller.
