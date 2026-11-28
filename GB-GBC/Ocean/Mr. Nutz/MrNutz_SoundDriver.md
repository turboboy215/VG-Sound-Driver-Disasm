# Mr. Nutz — Sound Driver (Ocean engine, Jurassic Park 2 revision without lists)

Disassembly and documentation of the sound driver and data in *Mr Nutz (U).gb*. The driver is a rework of *Jurassic Park 2*'s ([JurassicPark2_SoundDriver.md](JurassicPark2_SoundDriver.md)): the per-note code is the same, but the sequence lists, the sequence table and the old command numbering are gone. This page covers what differs from *Jurassic Park 2*. Version comparison: [Ocean_SoundEngine_Family.md](Ocean_SoundEngine_Family.md).

| | |
|---|---|
| ROM | 256 KB, MBC1 |
| Sound code and data | bank 3 `$4000–$7D4E` (15,695 bytes): code `$4000–$47CE`, data `$47CF–$7D4E`. 177 bytes of filler follow, then `$FF` padding (§5) |
| Disassembly | `rgbds\MrNutz_sound.asm` (+ `MrNutz_ram.inc`, `ocean_nz.inc`, `ocean_sound.inc`) |
| Rebuild | assembles **byte-identical** to the ROM |

## Summary

- **No sequence lists.** A tune is a **chain of parts**. A part is four sequence pointers, one per music channel. When all four music channels have reached `END`, `MzNextPart` starts the next part of the chain. A chain ends with 0 or jumps back with `$FFFF, address` (§2).
- **No sequence table.** Parts point straight at the sequences.
- **Tune rows are 3 bytes:** tempo, chain pointer.
- **New command numbering:** consecutive codes `$81–$A0`. `$80` (`TRANS`) is in the table but can't be reached, because `$80` reads as a note. `LOOP`, list `TRANS`, list `GTRANS`, `TIE` and `VOLENV_ALT` are gone; `GTRANS` is now a sequence command, and there are two new commands, `TEMPO` and `HOLDON` (§3).
- **The channel block is 3 bytes shorter at the front** (no list pointer, no `SEQ_LOOP`), so every field after `MZ_SEQ_CURR` has a new offset (§4).
- **`InitTune` switches the sound hardware on** (NR52, NR30, NR10, NR51, NR50). In earlier versions a `POKE` sequence in each tune did this.
- **Unchanged from *Jurassic Park 2*:** the jump table order, `MzNote` (length bytes after notes, `NOISE`, envelope restart), `MzVolEnv`, the two tempo modes, `MzFrame`, `MzEventLength`, `MzDrumFrame`, the handlers themselves, the `$03` for NRx2 = 0, and the period table (identical, including octave 8). The sound registers are written with `ldh` again.
- **The data is 10 tunes (91 parts, 250 sequences), 46 SFX, 20 drums, 6 arpeggios and 28 volume envelopes.**

---

## 1. Interface

The jump table at `$4000` has *Jurassic Park*'s order: `KillAllSound` `$4012`, `KillSfx` `$4056`, `KillTune` `$4022`, `InitTune(a)` `$4074`, `InitSfx(a)` `$4103` (from 0), `MzRefresh` `$4148`.

**Game side (bank 0).** Wrappers map bank 3 through `$2000`, call the vector and map bank 1 back:

| Address | Calls | Also |
|---|---|---|
| `$310D` | `KillAllSound` | saves BC, DE, HL |
| `$3121` | `KillSfx` | saves BC, DE, HL |
| `$3135` | `KillTune` | saves BC, DE, HL |
| `$3149` | `InitTune(a)` | saves BC, DE, HL |
| `$315F` | `InitSfx(a)` | returns to bank 1 |
| `$3175` | `InitSfx(a)` | returns to bank 2 |
| `$318B` | `MzRefresh` | |
| `$3199` | `InitTune([hl+])` | maps bank 8 before and after (reads the tune number from bank 8 data) |

`$3149` is called with 0, 7, 8 and 9 as constants. These call sites were found by reading the code; the game was not run.

## 2. Tunes, chains and parts

`TblMzTune` (`$7D31`) has 10 rows of 3 bytes: tempo, chain pointer.

```
TblMzTune:
	db 3		; tune 0: tempo
	dw Tune00_Chain
	...
Tune00_Chain:
	chain_part Tune00_Part00	; dw part
	chain_part Tune00_Part01
	...
	chain_jump Tune00_Chain		; dw $FFFF, address
Tune00_Part00:
	dw Tune00_Part00_Ch1, Tune00_Part00_Ch2, Tune00_Part00_Ch3, Tune00_Part00_Ch4
```

**`InitTune(a)`** (`$4074`):

- `wMzTempo` = tempo, `wMzTempoCount` = tempo + 1, `wMzTempoSkip` = `wMzTempoMode` = 0;
- the chain's first word is taken as a part, and `wMzPartPtr` = the address of the next word;
- `InitMzChannel` starts each channel whose pointer in that part is nonzero (`SEQ_CURR` = the sequence; the rest as in *Jurassic Park 2*, plus `MZ_HOLDON` = 0);
- NR52 = `$80`, NR30 = `$80`, NR10 = 0, NR51 = `$FF`, NR50 = `$77`.

**`MzNextPart`** (`$4252`) is called by `MzRefresh` after the four music channels:

- It does nothing while any music channel's `MZ_STATUS` is nonzero.
- Otherwise it reads the word at `wMzPartPtr`. If its high byte is `$FF`, the next word is the new chain address (read again from there). If it is 0, the tune has ended and nothing happens (`wMzPartPtr` stays on the 0, so this repeats every frame).
- Otherwise `wMzPartPtr` moves on, and each channel with a nonzero pointer in the part is restarted: `MZ_STATUS` = $80, `MZ_SEQ_CURR`, `MZ_NOTE_LEN` = $0101. **`MZ_FLAGS`, `MZ_AUTO_LEN`, the envelope and the other fields are kept** from the previous part.
- It returns carry set if the ch4 pointer was nonzero. `MzRefresh` then runs the four music channels again in the same frame, so the new part starts without a gap. (Every part in the data has all four pointers.)

So a part lasts until its **longest** channel ends. A channel that ends early stays silent until then.

**`KillTune`** points `wMzPartPtr` at `NullChain` (`$4250`, the two `nop` bytes after `MzRefresh`, read as a 0 word), so no part follows. `END` now just stops the channel: `MZ_SEQ_TRAN` = 0, `MZ_VOLUME` = 0, `MZ_STATUS` = 0.

## 3. Command codes (`ocean_nz.inc`)

| Code | Name | Args | Notes |
|---|---|---|---|
| `$00–$80` | notes | | `$80` reads as a note (period table entry 0, as the doubled index loses the carry) |
| `$60` | `NOISE` | nn, (len) | as *Jurassic Park 2*; tested before the note test |
| `$80` | `TRANS` | t | `MZ_SEQ_TRAN` = t. In the table, but unreachable: `MzReadSeq` tests `cp CMD_JUMP` / `jp c,MzNote` |
| `$81` | `JUMP` | address | |
| `$82` | `END` | | stops the channel (§2) |
| `$83` / `$84` | `LENGTH` / `MANUAL` | l / – | |
| `$85` | `LONG` | n | |
| `$86` | `REST` | (len) | |
| `$87` / `$88` | `GLION` / `GLIOFF` | t, l / – | |
| `$89` / `$8A` | `EFFON` / `EFFOFF` | t, l / – | |
| `$8B` / `$8C` | `VIBON` / `VIBOFF` | d, t, l / – | |
| `$8D` / `$8E` | `ARPON` / `ARPOFF` | n / – | |
| `$8F` | `ENV` | v | also cancels the volume envelope, as *Jurassic Park 2* |
| `$90` | `DRUM` | n, (len) | |
| `$91` | `POKE` | register, value | |
| `$92` / `$93` / `$94` | `WAVE` / `TMP_WAVE` / `OLD_WAVE` | 16 bytes / 16 bytes / – | |
| `$95` | `DUTY` | v | |
| `$96` | `SWEEP` | hi, lo, l, note, (len) | |
| `$97` | **`GTRANS`** | t | `wMzGlobalTrans` = t. Now a sequence command; `MzNote` still adds it only to music (`wMzSfxPass` = 0) |
| `$98` | `VOLENV` | n | |
| `$99` | `ENVHOLD` | n | |
| `$9A`–`$9D` | `DUTY12` / `DUTY25` / `DUTY50` / `DUTY75` | | |
| `$9E` | `OLDMODE` | | |
| `$9F` | **`TEMPO`** | t | new: `wMzTempo` = `wMzTempoCount` = t |
| `$A0` | **`HOLDON`** | | new, no effect: sets `MZ_HOLDON` (offset 45), which nothing reads (below) |
| `$C0–$FF` | length bytes | | as *Jurassic Park 2* |

- **`HOLDON` looks like a bug.** `MzNote` reads `MZ_VENV_HOLD` with `ld hl,sp+45` after a `push de`, which is offset 43. The `HOLDON` handler also uses `ld hl,sp+45`, but without the push, so it writes offset 45. It was probably meant to switch envelope holding on. The data never uses it.
- **`MZ_SEQ_TRAN`** is only set by the unreachable `TRANS`, so it is always 0, though `MzNote` still adds it.

The handler code is *Jurassic Park 2*'s, instruction for instruction, apart from the field offsets and the `ldh`s. The handlers are also in the same order in memory, with the new ones inserted: `TRANS` and `GTRANS` after `JUMP`, `HOLDON` after `GLION`, `TEMPO` after `OLDMODE`.

## 4. Channel block and RAM

All offsets after `MZ_SEQ_CURR` are 3 lower than in *Jurassic Park 2* (`ocean_nz.inc` defines this layout; `ocean_sound.inc` then skips its own):

| Offset | Field | JP2 |
|---|---|---|
| 0 / 2 / 3 / 4 | `MZ_RET` / `MZ_STATUS` / `MZ_FLAGS` / `MZ_SEQ_CURR` | same |
| – | (`MZ_LST_CURR`, `MZ_SEQ_LOOP`) | 6, 8 |
| 6 | `MZ_SEQ_TRAN` | 9 |
| 7–35 | `MZ_NOTE` … `MZ_DRUM_CURR` | 10–38 |
| 37 | unused | 40 |
| 38 / 40 / 41 / 42 / 43 / 44 | `MZ_VENV_PTR` / `CNT` / `VAL` / `IDX` / `HOLD` / `MZ_LEN_MODE` | 41–47 |
| 45 | `MZ_HOLDON` (new; written by `HOLDON` and `InitMzChannel` only) | – |

The blocks are still 54 bytes apart.

| Address | Name |
|---|---|
| $DDC0 / $DDC1 | `wMzTune` / `wMzSfx` (written, never read) |
| $DDC2 | `wMzSfxPass` |
| $DDC3 | `wMzPlaying` |
| $DDC4 | `wMzSP` (w) |
| $DDC6 | `wMzWavePtr` (w) |
| $DDC8 | `wMzGlobalTrans` |
| $DDC9 / $DDCA / $DDCB | `wMzTempo` / `wMzTempoCount` / `wMzTempoSkip` |
| $DDCC | `wMzTempoMode` |
| $DDCD | `wMzPartPtr` (w) |
| $DDD5 / $DE0B / $DE41 / $DE77 | `wMzChannel1–4` |
| $DEAD / $DEE3 / $DF19 / $DF4F | `wFxChannel1–4` |

There is no `wMzUnused`; `InitTune` no longer clears 2 bytes.

## 5. Tables and data

| Address | Table |
|---|---|
| `$4250` | `NullChain` (2 bytes, in the code) |
| `$4354` | `TblMzCmd` (33 words, `$80–$A0`) |
| `$47CF` | `TblMzFrq` (97 words, identical to *Jurassic Park 2*'s) |
| `$4891` | `TblMzDrum` (20) |
| `$4C9D` | `TblFxList` (46 × 4 words); SFX sequences `$4E0D–$51D5` |
| `$51D6` | `TblMzArp` (6) |
| `$5200` | `TblMzVolEnv` (28); envelope data `$5238–$53E8`, `VolEnvDefault` = `$53E9` (a single `$FF`) |
| `$53EA–$7D30` | chains, parts and sequences, tune by tune |
| `$7D31` | `TblMzTune` (10 × 3 bytes) |
| `$7D4F–$7DFF` | not referenced: 3 zero bytes, then bytes that look like random filler |

| Tune | Tempo | Chain | Distinct parts |
|---|---|---|---|
| 0 | 3 | 33 parts, loops | 20 |
| 1 | 4 | 38, loops | 19 |
| 2 | 3 | 23, loops | 11 |
| 3 | 6 | 20, loops | 11 |
| 4 | 3 | 33, loops | 11 |
| 5 | 6 | 26, loops | 10 |
| 6 | 3 | 5, loops | 3 |
| 7 | 3 | 1, ends | 1 |
| 8 | 7 | 2, loops | 2 |
| 9 | 3 | 3, ends | 3 |

- **Parts are reused** within a tune (184 chain entries, 91 distinct parts). No part or sequence is shared between tunes. Every chain jump goes back to the start of its chain.
- **Tempo.** Tempo mode is always 0 (`OLDMODE` is not used): the music runs one frame in *t* + 1. Eight `TEMPO` commands change it inside tunes 1, 2, 4, 6, 7 and 9, e.g. tune 1 uses 4 and 6, and tune 9 (row tempo 3) sets 7 in its first part.
- **Style.** Length bytes after notes as in *Jurassic Park 2*'s new tunes (2,575 length bytes, 14 `LENGTH`s, 1 `MANUAL`), and `VOLENV` instruments everywhere (528). Each tune's first ch3 sequence starts with a `WAVE`. There are no `POKE`s, as `InitTune` does the hardware set-up.
- **`LONG`** is used once, as `REST`, `LONG 1`, length byte, `END`. `END` stops the channel straight after, so the extra length never takes effect (as in *Jurassic Park 2*).
- **SFX** use ch1 (26), ch2 (6) and ch4 (22); SFX 12, 15, 16, 17 and 25 use ch1+ch2, SFX 20 ch1+ch4, SFX 31 ch1+ch2+ch4. No SFX uses ch3. SFX 3, 4 and 29 use `NOISE`.
- **Unreferenced SFX-style sequences:** nine (`$4E8F`–`$4FCA`, `Orphan…` labels), among the SFX sequences.
- **Volume envelopes 6, 7 and 9** end with a hold (`$00, $FF`) followed by an extra `$FF` that is never read (`venv_end ; never reached`).
- **Commands not used:** `TRANS`, `JUMP`, `GLION`, `GLIOFF`, `EFFOFF`, `VIBOFF`, `POKE`, `TMP_WAVE`, `OLD_WAVE`, `SWEEP`, `GTRANS`, `ENVHOLD`, `DUTY75`, `OLDMODE` and `HOLDON`. So the new `GTRANS` placement and `OLDMODE`'s second tempo mode are never exercised.
