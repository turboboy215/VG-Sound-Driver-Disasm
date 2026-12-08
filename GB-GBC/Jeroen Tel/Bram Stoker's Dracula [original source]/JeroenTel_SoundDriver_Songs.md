# Jeroen Tel (Maniacs of Noise) Sound Driver — Songs and Effects

Companion to `claude/JeroenTel_SoundDriver.md` (§ numbers refer to it).

Ticks = length to the end or to the loop command (first pass). Time = ticks × speed A / 59.73. Notes = note events per pass.

### 10.1 Bram Stoker's Dracula

Channel = the label's last digit + 1 (the source comments use 0–3). Audio numbers `$09–$0B` and `$1A–$1D` are aliases (§9). `$50–$52` are null pointers.

| No. | Label | Ch | Speed | Ticks | Time | End | Notes |
|---|---|---|---|---|---|---|---|
| 01 | `DR_TTLSFT0` | 1 | 5 | 384 | 32.1 s | loop → start | 147 |
| 02 | `DR_TTLSFT1` | 2 | 5 | 256 | 21.4 s | loop → start | 32 |
| 03 | `DR_TTLSFT2` | 3 | 5 | 384 | 32.1 s | loop → start | 60 |
| 04 | `DR_TTLSFT3` | 4 | 5 | 64 | 5.4 s | loop → start | 17 |
| 05 | `DR_TTLORC0` | 1 | 5 | 218 | 18.2 s | stops | 100 |
| 06 | `DR_TTLORC1` | 2 | 5 | 214 | 17.9 s | stops | 98 |
| 07 | `DR_TTLORC2` | 3 | 5 | 135 | 11.3 s | stops | 17 |
| 08 | `DR_TTLORC3` | 4 | 5 | 137 | 11.5 s | stops | 17 |
| 09 | `ENTPASSJ0` | 1 | 3 | 768 | 38.6 s | loop → start | 228 |
| 0A | `ENTPASSJ1` | 2 | 3 | 768 | 38.6 s | loop → start | 228 |
| 0B | `ENTPASSJ3` | 4 | 3 | 1022 | 51.3 s | loop → start | 334 |
| 0C | `HORRORD0` | 1 | 4 | 768 | 51.4 s | loop → start | 228 |
| 0D | `HORRORD1` | 2 | 4 | 768 | 51.4 s | loop → start | 218 |
| 0E | `HORRORN0` | 1 | 3 | 768 | 38.6 s | loop → start | 228 |
| 0F | `HORRORN1` | 2 | 3 | 768 | 38.6 s | loop → start | 218 |
| 10 | `LEVEL10` | 1 | 5 | 413 | 34.6 s | loop → start | 103 |
| 11 | `LEVEL11` | 2 | 5 | 415 | 34.7 s | loop → tick 2 | 103 |
| 12 | `LEVEL20` | 1 | 4 | 32 | 2.1 s | loop → start | 16 |
| 13 | `LEVEL21` | 2 | 4 | 832 | 55.7 s | loop → start | 209 |
| 14 | `LEVEL30` | 1 | 5 | 608 | 50.9 s | loop → start | 184 |
| 15 | `LEVEL31` | 2 | 5 | 614 | 51.4 s | loop → tick 6 | 184 |
| 16 | `GUARD10` | 1 | 4 | 644 | 43.1 s | loop → tick 4 | 101 |
| 17 | `GUARD11` | 2 | 4 | 644 | 43.1 s | loop → tick 4 | 93 |
| 18 | `DRACULA0` | 1 | 4 | 768 | 51.4 s | loop → start | 123 |
| 19 | `DRACULA1` | 2 | 4 | 768 | 51.4 s | loop → start | 177 |
| 1A | `GAMEOVER0` | 1 | 4 | 225 | 15.1 s | stops | 54 |
| 1B | `GAMEOVER1` | 2 | 4 | 225 | 15.1 s | stops | 54 |
| 1C | `GAMEOVER2` | 3 | 4 | 225 | 15.1 s | stops | 54 |
| 1D | `GAMEOVER3` | 4 | 4 | 1033 | 69.2 s | stops | 78 |
| 1E | `GAMECOMPL0` | 1 | 4 | 225 | 15.1 s | stops | 54 |
| 1F | `GAMECOMPL1` | 2 | 4 | 225 | 15.1 s | stops | 40 |
| 20 | `GAMECOMPL2` | 3 | 4 | 225 | 15.1 s | stops | 48 |
| 21 | `GAMECOMPL3` | 4 | 4 | 225 | 15.1 s | stops | 56 |
| 22 | `LVLCOMPL0` | 1 | 4 | 43 | 2.9 s | stops | 21 |
| 23 | `LVLCOMPL1` | 2 | 4 | 52 | 3.5 s | stops | 21 |
| 24 | `LVLCOMPL2` | 3 | 4 | 52 | 3.5 s | stops | 16 |
| 25 | `LVLCOMPL3` | 4 | 4 | 52 | 3.5 s | stops | 25 |
| 26 | `INVINCIB2` | 3 | 9 | 32 | 4.8 s | loop → start | 32 |
| 27 | `LOOSELIF2` | 3 | 6 | 17 | 1.7 s | stops | 11 |
| 28 | `VANHELS0` | 1 | 4 | 113 | 7.6 s | stops | 19 |
| 29 | `VANHELS1` | 2 | 4 | 113 | 7.6 s | stops | 19 |
| 2A | `SWRDSWISH3` | 4 | 3 | 6 | 0.3 s | stops | 1 |
| 2B | `THROWROCK3` | 4 | 3 | 10 | 0.5 s | stops | 1 |
| 2C | `LOBAXE3` | 4 | 2 | 19 | 0.6 s | stops | 16 |
| 2D | `LOBTORCH3` | 4 | 2 | 16 | 0.5 s | stops | 13 |
| 2E | `TORCHSPL2` | 3 | 3 | 8 | 0.4 s | stops | 1 |
| 2F | `TORCHSPL3` | 4 | 3 | 10 | 0.5 s | stops | 1 |
| 30 | `TRPLROCK3` | 4 | 2 | 26 | 0.9 s | stops | 24 |
| 31 | `JUMPER12` | 3 | 3 | 9 | 0.5 s | stops | 1 |
| 32 | `LANDER12` | 3 | 3 | 11 | 0.6 s | stops | 1 |
| 33 | `HARDLAND2` | 3 | 3 | 10 | 0.5 s | stops | 1 |
| 34 | `HARDLAND3` | 4 | 3 | 12 | 0.6 s | stops | 1 |
| 35 | `AAARGH2` | 3 | 2 | 20 | 0.7 s | stops | 18 |
| 36 | `SWITCHON2` | 3 | 2 | 7 | 0.2 s | stops | 3 |
| 37 | `SWITCHOF2` | 3 | 2 | 7 | 0.2 s | stops | 3 |
| 38 | `MECHWHIR2` | 3 | 2 | 14 | 0.5 s | loop → tick 6 | 14 |
| 39 | `NMIKILLED2` | 3 | 3 | 10 | 0.5 s | stops | 1 |
| 3A | `PINGPICK2` | 3 | 3 | 3 | 0.2 s | stops | 1 |
| 3B | `BLOCKCRMB3` | 4 | 3 | 34 | 1.7 s | stops | 1 |
| 3C | `SCCCTING2` | 3 | 3 | 7 | 0.4 s | stops | 1 |
| 3D | `SCCCTING3` | 4 | 3 | 10 | 0.5 s | stops | 1 |
| 3E | `SCCCTUNG2` | 3 | 3 | 7 | 0.4 s | stops | 1 |
| 3F | `SCCCTUNG3` | 4 | 3 | 10 | 0.5 s | stops | 1 |
| 40 | `PHUTROCK2` | 3 | 2 | 6 | 0.2 s | stops | 4 |
| 41 | `PHUTROCK3` | 4 | 2 | 10 | 0.3 s | stops | 1 |
| 42 | `RESTPOIN2` | 3 | 3 | 28 | 1.4 s | stops | 16 |
| 43 | `WOBBWOBB2` | 3 | 2 | 17 | 0.6 s | stops | 16 |
| 44 | `WOBBWOBB3` | 4 | 2 | 18 | 0.6 s | stops | 16 |
| 45 | `SUPRPING2` | 3 | 3 | 17 | 0.9 s | stops | 1 |
| 46 | `MEGAPING2` | 3 | 3 | 17 | 0.9 s | stops | 1 |
| 47 | `EXTRALIF2` | 3 | 3 | 17 | 0.9 s | stops | 1 |
| 48 | `CONTCRDT2` | 3 | 3 | 17 | 0.9 s | stops | 1 |
| 49 | `WARN20SC2` | 3 | 7 | 15 | 1.8 s | stops | 8 |
| 4A | `COUNTDWN2` | 3 | 3 | 5 | 0.3 s | stops | 1 |
| 4B | `TIMEOUT2` | 3 | 3 | 41 | 2.1 s | stops | 5 |
| 4C | `BONUSCNT2` | 3 | 3 | 19 | 1.0 s | stops | 1 |
| 4D | `BONUSPNG2` | 3 | 3 | 17 | 0.9 s | stops | 1 |
| 4E | `EXPLOSIO2` | 3 | 3 | 21 | 1.1 s | stops | 9 |
| 4F | `EXPLOSIO3` | 4 | 3 | 53 | 2.7 s | stops | 4 |
| 50 | #0000 | – | – | – | null pointer | | |
| 51 | #0000 | – | – | – | null pointer | | |
| 52 | #0000 | – | – | – | null pointer | | |
| 53 | `WARN10SC2` | 3 | 4 | 20 | 1.3 s | stops | 8 |

### 10.2 Mortal Kombat

Game ID = index into `sfxtab0–3` (names at the top of `MUSIC.SUB`: 1 title, 2 hiscore, 3 game over, 4 continue, 5 flawless, 6 mortality bonus, 7/8 in-game tunes, 9–49 effects). Channel = the table that maps it. Note that `TITLE0` plays on channel 3 and `TITLE2` on channel 1.

| No. | Label | Game ID | Ch | Speed | Ticks | Time | End | Notes |
|---|---|---|---|---|---|---|---|---|
| 01 | `TITLE0` | 1 | 3 | 7 | 256 | 30.0 s | stops | 142 |
| 02 | `TITLE1` | 1 | 2 | 7 | 256 | 30.0 s | stops | 59 |
| 03 | `TITLE2` | 1 | 1 | 7 | 256 | 30.0 s | stops | 101 |
| 04 | `TITLE3` | 1 | 4 | 7 | 240 | 28.1 s | stops | 70 |
| 05 | `HISCORE0` | 2 | 1 | 7 | 208 | 24.4 s | loop → tick 16 | 66 |
| 06 | `HISCORE1` | 2 | 2 | 7 | 208 | 24.4 s | loop → tick 16 | 87 |
| 07 | `HISCORE2` | 2 | 3 | 7 | 208 | 24.4 s | loop → tick 16 | 47 |
| 08 | `HISCORE3` | 2 | 4 | 7 | 208 | 24.4 s | loop → tick 32 | 12 |
| 09 | `GAMEOVER0` | 3 | 1 | 7 | 48 | 5.6 s | stops | 8 |
| 0A | `GAMEOVER1` | 3 | 2 | 7 | 48 | 5.6 s | stops | 7 |
| 0B | `GAMEOVER2` | 3 | 3 | 7 | 48 | 5.6 s | stops | 3 |
| 0C | `CONTINUE0` | 4 | 1 | 7 | 31 | 3.6 s | stops | 4 |
| 0D | `CONTINUE1` | 4 | 2 | 7 | 31 | 3.6 s | stops | 4 |
| 0E | `CONTINUE2` | 4 | 3 | 7 | 32 | 3.8 s | stops | 4 |
| 0F | `FLAWLESS0` | 5 | 1 | 7 | 32 | 3.8 s | stops | 12 |
| 10 | `FLAWLESS1` | 5 | 2 | 7 | 32 | 3.8 s | stops | 12 |
| 11 | `FLAWLESS2` | 5 | 3 | 7 | 32 | 3.8 s | stops | 12 |
| 12 | `MORTALITY0` | 6 | 1 | 7 | 31 | 3.6 s | stops | 9 |
| 13 | `MORTALITY1` | 6 | 2 | 7 | 32 | 3.8 s | stops | 7 |
| 14 | `MORTALITY2` | 6 | 3 | 7 | 31 | 3.6 s | stops | 9 |
| 15 | `INGAMEA0` | 7 | 1 | 7 | 704 | 82.5 s | loop → start | 446 |
| 16 | `INGAMEA1` | 7 | 2 | 7 | 704 | 82.5 s | loop → start | 559 |
| 17 | `INGAMEB0` | 8 | 1 | 7 | 976 | 114.4 s | loop → start | 891 |
| 18 | `INGAMEB1` | 8 | 2 | 7 | 976 | 114.4 s | loop → start | 757 |
| 19 | `BLOCK1` | 9 | 4 | 7 | 18 | 2.1 s | stops | 1 |
| 1A | `BLOCK2` | 10 | 4 | 7 | 18 | 2.1 s | stops | 1 |
| 1B | `BODYA2` | 11 | 3 | 7 | 4 | 0.5 s | stops | 1 |
| 1C | `BODYA3` | 11 | 4 | 7 | 2 | 0.2 s | stops | 1 |
| 1D | `BODYB2` | 12 | 3 | 7 | 4 | 0.5 s | stops | 1 |
| 1E | `BODYB3` | 12 | 4 | 7 | 2 | 0.2 s | stops | 1 |
| 1F | `SMACKA2` | 13 | 3 | 7 | 4 | 0.5 s | stops | 1 |
| 20 | `SMACKA3` | 13 | 4 | 7 | 2 | 0.2 s | stops | 1 |
| 21 | `SMACKB2` | 14 | 3 | 7 | 4 | 0.5 s | stops | 1 |
| 22 | `SMACKB3` | 14 | 4 | 7 | 2 | 0.2 s | stops | 1 |
| 23 | `ROUNDHSE2` | 15 | 3 | 2 | 4 | 0.1 s | stops | 1 |
| 24 | `ROUNDHSE3` | 15 | 4 | 2 | 12 | 0.4 s | stops | 2 |
| 25 | `SPARKA2` | 16 | 3 | 6 | 16 | 1.6 s | stops | 0 |
| 26 | `SPARKA3` | 16 | 4 | 6 | 4 | 0.4 s | stops | 1 |
| 27 | `SPARKB2` | 17 | 3 | 6 | 16 | 1.6 s | stops | 0 |
| 28 | `SPARKB3` | 17 | 4 | 6 | 4 | 0.4 s | stops | 1 |
| 29 | `SPARKC2` | 18 | 3 | 6 | 16 | 1.6 s | stops | 0 |
| 2A | `SPARKC3` | 18 | 4 | 6 | 4 | 0.4 s | stops | 1 |
| 2B | `FALLA3` | 19 | 4 | 6 | 7 | 0.7 s | stops | 2 |
| 2C | `FALLB3` | 20 | 4 | 6 | 7 | 0.7 s | stops | 2 |
| 2D | `BIGFALL3` | 21 | 4 | 6 | 7 | 0.7 s | stops | 2 |
| 2E | `LAND3` | 22 | 4 | 2 | 7 | 0.2 s | stops | 3 |
| 2F | `NUTS2` | 23 | 3 | 6 | 4 | 0.4 s | stops | 1 |
| 30 | `NUTS3` | 23 | 4 | 6 | 7 | 0.7 s | stops | 2 |
| 31 | `BLOODSPLATA2` | 24 | 3 | 2 | 16 | 0.5 s | stops | 1 |
| 32 | `BLOODSPLATA3` | 24 | 4 | 2 | 8 | 0.3 s | stops | 4 |
| 33 | `BLOODSPLATB2` | 25 | 3 | 2 | 16 | 0.5 s | stops | 1 |
| 34 | `BLOODSPLATB3` | 25 | 4 | 2 | 8 | 0.3 s | stops | 4 |
| 35 | `CHEER3` | 26 | 4 | 6 | 42 | 4.2 s | stops | 1 |
| 36 | `CLAP3` | 27 | 4 | 6 | 42 | 4.2 s | stops | 1 |
| 37 | `FALLBRIDGE2` | 28 | 3 | 6 | 16 | 1.6 s | stops | 1 |
| 38 | `FALLBRIDGE3` | 28 | 4 | 6 | 2 | 0.2 s | stops | 1 |
| 39 | `WEAPONBLOCK2` | 29 | 3 | 2 | 4 | 0.1 s | stops | 1 |
| 3A | `WEAPONBLOCK3` | 29 | 4 | 2 | 6 | 0.2 s | stops | 4 |
| 3B | `RAID2` | 30 | 3 | 6 | 4 | 0.4 s | stops | 1 |
| 3C | `RAID3` | 31 | 4 | 6 | 11 | 1.1 s | stops | 4 |
| 3D | `SONYADEATHA3` | 32 | 4 | 6 | 4 | 0.4 s | stops | 1 |
| 3E | `SONYADEATHA2` | 32 | 3 | 6 | 16 | 1.6 s | stops | 1 |
| 3F | `SONYADEATHB2` | 33 | 3 | 6 | 4 | 0.4 s | stops | 1 |
| 40 | `SONYADEATHB3` | 33 | 4 | 6 | 5 | 0.5 s | stops | 5 |
| 41 | `FLAMETHROW3` | 34 | 4 | 6 | 28 | 2.8 s | stops | 1 |
| 42 | `KANOSPINA3` | 35 | 4 | 6 | 28 | 2.8 s | stops | 12 |
| 43 | `KANOSPINB2` | 36 | 3 | 6 | 2 | 0.2 s | stops | 1 |
| 44 | `KNIFEA3` | 37 | 4 | 2 | 6 | 0.2 s | stops | 2 |
| 45 | `KNIFEB3` | 38 | 4 | 6 | 11 | 1.1 s | stops | 4 |
| 46 | `SONYAWEPA2` | 39 | 3 | 6 | 10 | 1.0 s | stops | 1 |
| 47 | `SONYAWEPA3` | 39 | 4 | 6 | 7 | 0.7 s | stops | 2 |
| 48 | `SONYAWEPB2` | 40 | 3 | 6 | 4 | 0.4 s | stops | 1 |
| 49 | `SONYAWEPB3` | 40 | 4 | 6 | 7 | 0.7 s | stops | 2 |
| 4A | `RAIDENDIVE2` | 41 | 3 | 6 | 16 | 1.6 s | stops | 1 |
| 4B | `RAIDENDIVE3` | 41 | 4 | 6 | 17 | 1.7 s | stops | 2 |
| 4C | `SCORPIENWEPA2` | 42 | 3 | 6 | 426 | 42.8 s | loop → start | 3 |
| 4D | `SCORPIENWEPA3` | 42 | 4 | 6 | 8 | 0.8 s | stops | 1 |
| 4E | `SCORPIENWEPB3` | 43 | 4 | 2 | 4 | 0.1 s | stops | 3 |
| 4F | `SUBZEROWEPA2` | 44 | 3 | 6 | 304 | 30.5 s | stops | 2 |
| 50 | `SUBZEROWEPA3` | 44 | 4 | 6 | 2 | 0.2 s | stops | 1 |
| 51 | `SUBZEROWEPB2` | 45 | 3 | 6 | 388 | 39.0 s | loop → start | 7 |
| 52 | `SUBZEROWEPB3` | 45 | 4 | 6 | 16 | 1.6 s | stops | 1 |
| 53 | `SUBZEROSLIDE3` | 46 | 4 | 6 | 5 | 0.5 s | stops | 2 |
| 54 | `CAGETRAILS3` | 47 | 4 | 2 | 14 | 0.5 s | stops | 7 |
| 55 | `WIZARDA2` | 48 | 3 | 6 | 388 | 39.0 s | loop → start | 8 |
| 56 | `WIZARDA3` | 48 | 4 | 6 | 8 | 0.8 s | stops | 1 |
| 57 | `WIZARDB2` | 49 | 3 | 6 | 4 | 0.4 s | stops | 1 |
| 58 | `WIZARDB3` | 49 | 4 | 6 | 8 | 0.8 s | stops | 1 |

The long "times" of `SCORPIENWEPA2`, `SUBZEROWEPA2/B2` and `WIZARDA2` are the wrong data of §2.2.

### 10.3 Rhino Rumble (ROM data)

Channel from the source comments, which match the game's calls. Times use speed A, as the game does.

| No. | Label | Ch | Speed | Ticks | Time | End | Notes |
|---|---|---|---|---|---|---|---|
| 01 | `LEVEL1A` | 1 | 3 | 2176 | 109.3 s | loop → start | 345 |
| 02 | `LEVEL1B` | 3 | 3 | 2176 | 109.3 s | loop → start | 463 |
| 03 | `LEVEL1C` | 4 | 3 | 2176 | 109.3 s | loop → start | 518 |
| 04 | `WHACKY1A` | 1 | 3 | 256 | 12.9 s | loop → start | 100 |
| 05 | `WHACKY1B` | 3 | 3 | 128 | 6.4 s | loop → start | 47 |
| 06 | `WHACKY1C` | 4 | 3 | 16 | 0.8 s | loop → start | 6 |
| 07 | `LEVEL2A` | 1 | 3 | 1664 | 83.6 s | loop → start | 277 |
| 08 | `LEVEL2B` | 3 | 3 | 1664 | 83.6 s | loop → start | 433 |
| 09 | `LEVEL2C` | 4 | 3 | 1664 | 83.6 s | loop → start | 419 |
| 0A | `LEVEL3A` | 1 | 3 | 1536 | 77.2 s | loop → start | 163 |
| 0B | `LEVEL3B` | 3 | 3 | 1536 | 77.2 s | loop → start | 192 |
| 0C | `LEVEL3C` | 4 | 3 | 1536 | 77.2 s | loop → start | 168 |
| 0D | `LEVEL4A` | 1 | 3 | 1152 | 57.9 s | loop → start | 187 |
| 0E | `LEVEL4B` | 3 | 3 | 1152 | 57.9 s | loop → start | 319 |
| 0F | `LEVEL4C` | 4 | 3 | 48 | 2.4 s | loop → start | 16 |
| 10 | `LEVEL5A` | 1 | 3 | 1280 | 64.3 s | loop → start | 269 |
| 11 | `LEVEL5B` | 3 | 3 | 1280 | 64.3 s | loop → start | 233 |
| 12 | `LEVEL5C` | 4 | 3 | 1280 | 64.3 s | loop → start | 324 |
| 13 | `GAMEOVERA` | 1 | 3 | 94 | 4.7 s | stops | 15 |
| 14 | `GAMEOVERB` | 2 | 3 | 94 | 4.7 s | stops | 15 |
| 15 | `GAMEOVERC` | 3 | 3 | 94 | 4.7 s | stops | 26 |
| 16 | `GAMEOVERD` | 4 | 3 | 94 | 4.7 s | stops | 26 |
| 17 | `NEXTLEVELA` | 1 | 4 | 384 | 25.7 s | loop → start | 33 |
| 18 | `NEXTLEVELB` | 2 | 4 | 128 | 8.6 s | loop → start | 8 |
| 19 | `NEXTLEVELC` | 3 | 4 | 128 | 8.6 s | loop → start | 25 |
| 1A | `NEXTLEVELD` | 4 | 4 | 128 | 8.6 s | loop → start | 31 |
| 1B | `JUMP` | 2 | 3 | 5 | 0.3 s | stops | 1 |
| 1C | `LAND` | 2 | 3 | 5 | 0.3 s | stops | 1 |
| 1D | `LANDHARD` | 2 | 3 | 21 | 1.1 s | stops | 1 |
| 1E | `SHOOT` | 2 | 3 | 7 | 0.4 s | stops | 1 |
| 1F | `ENEMDIE1` | 2 | 3 | 7 | 0.4 s | stops | 1 |
| 20 | `ENEMDIE2` | 2 | 3 | 7 | 0.4 s | stops | 1 |
| 21 | `PICKUP1` | 2 | 3 | 27 | 1.4 s | stops | 1 |
| 22 | `PICKUP2` | 2 | 3 | 27 | 1.4 s | stops | 1 |
| 23 | `WAGGONWHEEL` | 2 | 1 | 13 | 0.2 s | stops | 3 |
| 24 | `RHINODIE` | 2 | 1 | 106 | 1.8 s | stops | 35 |
| 25 | `FOOTSTEP` | 2 | 3 | 3 | 0.2 s | stops | 1 |
| 26 | `FOOTSTEPRUN` | 2 | 2 | 9 | 0.3 s | loop → start | 3 |

