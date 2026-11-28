# The Little Mermaid II: Pinball Frenzy — Sound Driver (Ocean engine, Left Field version)

Documentation of the original sources `gensound.asm`, `sound1.asm`, `sound2.asm`, `sound.equ` and `bank03.asm`, checked against *Little Mermaid II, The - Pinball Frenzy (E) (M5) [C][!].gbc*.

The driver is the *Beauty and the Beast* driver with a few changes. Command codes, data formats, the channel block, timing and effects are identical; they are described in [BeautyAndTheBeast_SoundDriver.md](BeautyAndTheBeast_SoundDriver.md). This page covers what is different and what is specific to this game.

| | |
|---|---|
| ROM | 1 MB, MBC5+RAM+battery (cart type $1B), GBC |
| Sound code and data | **two copies of the driver**: bank 1 `$4000–$7F21` and bank 2 `$4000–$7D90`, each followed by $FF fill to `$7FFF` |
| Source | `gensound.asm` (14,818 lines; header "Last modified : 31 Oct 1998 by John Brandwood"), included by `sound1.asm` and `sound2.asm` ("Created 20000412 by David Ashley") |
| Rebuild | The source converted to RGBDS assembles **byte-identical** to both banks with **no patches** (§6) |

## Summary

- **The same driver and FX data are assembled twice**, once per bank (`SOUND1`/`SOUND2`). Each bank holds the sequences of different tunes: rows 1–9 in bank 1, rows 10–22 in bank 2.
  - Everything up to the tune table is identical in both banks. The banks first differ at `$5320`, inside `TblMzTune`.
  - This lets the game start SFX, and kill sound, through bank 1 while bank 2 is playing the music.
- **Driver changes from *Beauty and the Beast*:**
  - an optional **1.5× refresh rate** (`wMzShift`);
  - `MZ_DUTY` is cleared when a channel starts;
  - page-safe table lookups.
- **The music data looks machine-converted.** It has one note per line in lowercase `db`, a `GLIOFF` and `ENV` at the start of every sequence, `;total time = N` comments and `[MERM01A,1]` tags. The *Beauty and the Beast* data is hand-written with tempo constants.

---

## 1. Banks and interface

`sound1.asm` / `sound2.asm` set `SOUND1`/`SOUND2`, put a jump table at `$4000` and include `gensound.asm`. The jump table entries are:

| Vector | Bank 1 name | Bank 2 name | Jumps to (both banks) |
|---|---|---|---|
| `$4000` | `KillAllSoundB1` | `KillAllSoundB2` | `KillAllSoundB` `$4012` |
| `$4003` | `KillTuneB1` | `KillTuneB2` | `KillTuneB` `$4025` |
| `$4006` | `KillSfxB1` | `KillSfxB2` | `KillSfxB` `$402C` |
| `$4009` | `InitTuneB1` | `InitTuneB2` | `InitTuneB` `$403D` |
| `$400C` | `InitSfxB1` | `InitSfxB2` | `InitSfxB` `$40AE` |
| `$400F` | `MzRefresh1` | `MzRefresh2` | `MzRefresh` `$412E` |

`gensound.asm`'s own labels are file-local (single colon), so both banks can be linked into one ROM. `PlayingSfxB` (`$411A`) is still assembled but has no vector.

**Bank-0 wrappers:**

| Address | Routine | Bank |
|---|---|---|
| `$08F8` | KillAllSound | 1 |
| `$090C` | KillTune | 1 |
| `$0920` | KillSfx | 1 |
| `$0934` | InitTune(a) | 1 if a < 10, else 2 |
| `$0987` | InitSfx(a) | 1 |

- Before calling the driver, `InitTune` installs a 4-byte RAM stub at `$C44C`: `db bank` then `jp $400F` (`$0967` writes bank 1, `$0977` bank 2).
- The VBlank handler (`$008E`) maps the bank in `[$C44C]` and calls `$C44D`. **The refresh therefore always runs in the bank of the last tune started.**
- **SFX and kills always go through bank 1.** This works because both banks have the same code, RAM, `TblFxList`, FX sequences, `TblMzArp`, `TblMzDrum`, `TblMzFrq` and row 0 of `TblMzTune` at the same addresses.
- Seen in PyBoy:
  - tune 1 (menu) runs with `[$C44C]`=1;
  - starting a table switches to tune 21 with `[$C44C]`=2;
  - in both, ch4 is idle because those tunes' ch4 lists are just `END`.

## 2. Driver changes

| # | Change | `gensound.asm` |
|---|---|---|
| 1 | **Refresh-rate pattern.** `MzRefresh` rotates `wMzShift` right. If the bit rotated out is 1, it runs SFX + music + register writes, then music + register writes again. Otherwise it runs once | `MzRefreshDouble` / `MzRefreshSingle` |
| 2 | **`MZ_DUTY` cleared** on channel start, music and SFX (the init offset starts at `MZ_DUTY` instead of `MZ_AUTO_LEN`) | `InitMzChannel`, `InitFxChannel` |
| 3 | Table lookups load the full address (`LD HL,Tbl…` / `ADD L` / `ADC H`) instead of `ADD LOW()` / `ADC HIGH()`. `MzCommand` uses `LD HL,TblMzCmd-JUMP`, which is equivalent to the *Beauty and the Beast* **ROM** build | all lookups |
| 4 | `InitTuneB`: `LD DE,TblMzTune` / `ADD E` / `ADC D` uses only the low byte of row×8. This works for up to 32 rows; there are 23 | `InitTuneB` |
| 5 | `InitSfxB`: `ADD HL,DE` (16-bit) | `InitSfxB` |
| 6 | `InitFxChannel` keeps the `LD BC,DummyFxLst-1` form of the *Beauty and the Beast* **source** (comment "better not cross page...") | – |

**`wMzShift` values written by the game:**
- **$00:** at boot (`$03F0`), at `$2E75`, and at bank $20 `$5FEB`.
- **$55:** at bank 3 `$551E` and bank $20 `$5E30`. Both are just after a write to `$D09D` and before `call $2283`.

With $55 the pattern alternates single and double updates. The music channels then run 3 times every 2 frames (1.5× tempo), while SFX channels still run once per frame. I did not trace which game state sets $55.

## 3. RAM

| Address | Name |
|---|---|
| $C2A1 / $C2D7 / $C30D / $C343 | `wMzChannel1–4` (54 bytes apart) |
| $C379 / $C3AF / $C3E5 / $C41B | `wFxChannel1–4` |
| $C445 | `wMzSP` |
| $C447 | `wMzNumber` |
| $C448 | `wFxNumber` |
| $C449 | `wMzPlaying` |
| $C44A | `wMzWavePtr` (w) |
| $C44C | music bank (game) |
| $C44D–$C44F | `jp $400F` stub (game) |
| $C450 | `wMzShift` |
| $FFE8–$FFEC | `hChannelVol`, `hShadowNR12/22/32/42` (same as *Beauty and the Beast*) |

## 4. Tables (same addresses in both banks)

| Address | Table |
|---|---|
| `$4253` | `TblMzCmd` |
| `$466F` | `TblMzFrq` (96) |
| `$472F` | `TblMzDrum` |
| `$4B15` | `TblMzArp` (31; the same list as *Beauty and the Beast*) |
| `$4C77` | `TblFxList` (75 × 8 bytes). `bank03.asm` has `MAXSFX EQU 80` |
| `$5318` | `TblMzTune` (23 × 8 bytes). Differs between the banks from `$5320` on |
| `$53D0` | `TblMzSeq` (180 words, `SEQ0`–`SEQ179`) |
| `$5538` | `SILENCE`, `SEQ0`, `SEQ42`, then the bank's sequences |

**How the other bank's sequences are handled.** Each bank assembles only its own sequences inside `IF SOUND1` / `IF SOUND2`. In the `ELSE` branch, the other bank's sequence labels are all placed at one address (empty labels). So `TblMzSeq` entries for the other bank point at whatever data follows. The tune lists themselves are outside the conditionals and exist in both banks.

**Alternative data versions.**
- `OLD1 EQU 0` selects the newer arrangement of tune 1.
- `OLD19 EQU 1` keeps the **old** versions of tune 19's sequences.

### Tunes

| Row | Bank | Lists | Source heading | `sound.equ` |
|---|---|---|---|---|
| 0 | both | `SILENCE` | – | – |
| 1 | 1 | `MERM011–4` | MERMAID2/29 MAIN THEME 1 "TITLE-SCREEN-MENU" OR "TABLE 1" | `SONG_MENUS`, `SONG_OPENING` |
| 2 | 1 | `MERM021–4` | /30 MAIN THEME 2 "TABLE 2" | `SONG_TABLE2` |
| 3 | 1 | `MERM031–4` | /31 "STORM" (SAILOR THEME) | `SONG_FLOUNDER` |
| 4 | 1 | `MERM041–4` | /32 "POLAR BEAR" (REGGAE) | `SONG_BEAR` |
| 5 | 1 | `MERM051–4` | /33 "ICE BLOCKS" | `SONG_ICECAVE` |
| 6 | 1 | `MERM061–4` | /34 "CLAMS" | `SONG_CAVE` |
| 7 | 1 | `MERM071–4` | /35 "SCUTTLE" (CALYPSO) | `SONG_SCUTTLE` |
| 8 | 1 | `MERM081–4` | /36 "TRIDENT" (REGGAE) | `SONG_TRIDENT`, `SONG_HAPPY2` |
| 9 | 1 | `NEW21–4` | NEW2 | `SONG_KISS`, `SONG_HAPPY1` |
| 10 | 2 | `MERM091–4` | /37 "TREASURE HUNT" | `SONG_TREASURE` |
| 11 | 2 | `MERM101–4` | /38 "FLOTSAM AND JETSAM" | `SONG_SHIP` |
| 12 | 2 | `MERM111–4` | /39 "ICE PRISON" | `SONG_DASH` |
| 13 | 2 | `MERM121–4` | /40 "CLOAK AND DAGGER" | `SONG_CLOAK` |
| 14 | 2 | `MERM131–4` | /41 "KISS THE GIRL" | `SONG_CREDITS` |
| 15 | 2 | `MERM141–4` | /42 "FLOUNDER" | `SONG_FLOTSAM` |
| 16 | 2 | `MERM151–4` | /43 "MORGANA" | `SONG_MORGANA` |
| 17 | 2 | `MERM161–4` | /44 "URSULA" | `SONG_URSULA` |
| 18 | 2 | `MERM171–4` | /45 "VOLCANO" | `SONG_VOLCANO` |
| 19 | 2 | `MERM181–4` | /46 "LOST SOULS" | `SONG_PRISON` |
| 20 | 2 | `DITTY011–4` | /22 DITTY 01 "game won / level complete #1" | `SONG_HIGHSCORE` |
| 21 | 2 | `NEW11–4` | – | `SONG_TABLE1` |
| 22 | 2 | `DITTY03A1–4` | /24 DITTY 03A LEVEL-ADVANCE (looping) | – |

- **The game's tune numbers often disagree with the composer's headings.** For example, row 3 is headed "STORM" but `sound.equ` calls it `SONG_FLOUNDER`.
- **Looping tunes** end their lists with `JUMP .top`.
- **ch4 is rarely used.** Only rows 4, 5, 8 and 13 have a ch4 list; every other tune's ch4 list is just `END`.

## 5. Other source files

- **`sound.equ`** names the SFX numbers as the game uses them. For example `FX_FLIPPER`=64 and `FX_BUMPER`=63. Many events share an SFX: 58 is used for "lit", "lock open", "table advance" and others.
- **`bank03.asm`** is the game's shell and menu bank, not sound code. Its debug test menu has an "SFX" entry that plays `wSndEffect` through **`InitTune`** (the `InitSfx` call is commented out). The sound-test entry is also commented out.

## 6. Rebuild

`build.py` (in `GBAudioLab\Ocean\rgbds\`) converts `gensound.asm`, `sound1.asm` and `sound2.asm` with `tools\conv.py`. It then assembles each bank with `lm_ram.inc` (RAM read from the ROM) and compares the result:

```
Little Mermaid II sound1           bank 01 $4000-$7FFF  16384 bytes, 0 mismatches
Little Mermaid II sound2           bank 02 $4000-$7FFF  16384 bytes, 0 mismatches
```

Unlike *Beauty and the Beast*, no patches are needed: this source is the shipped build. The generated files are `LittleMermaid2_sound1.asm`, `LittleMermaid2_sound2.asm` and `gensound.asm`.
