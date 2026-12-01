; Micro Machines (E) - sound RAM (WRAM0)
; game side
DEF wGameRaceSfx    EQU $C51F	; race SFX request from the game, copied to wRaceSfx1
; music driver
DEF wMusRequest     EQU $C943	; song to start on the next update (0 = none)
DEF wMusSfxRequest  EQU $C944	; music-mode SFX to start on the next update (0 = none)
DEF wMusSong        EQU $C945	; current song
DEF wMusicMode      EQU $C946	; non-zero = music driver, 0 = race driver
DEF wSndRAM         EQU $C947	; MusStart clears $77 bytes from here ($C947-$C9BD)
DEF wSpeedTimer     EQU $C948
DEF wSpeed          EQU $C949	; frames per row
DEF wSpeedLock      EQU $C94A	; never set: if non-zero, SPEED would not reload the timer
DEF wMasterVol      EQU $C94B	; 0-15, caps every volume; 0 for song 4, else 15
DEF wRowTimer       EQU $C94C	; rows left in the pattern
DEF wOrderPtr       EQU $C94D	; (word)
DEF wPatternPtr     EQU $C94F	; (word)
DEF wMusKill        EQU $C951	; never set: bit 7 would branch to MusKill
DEF wTmpNote        EQU $C952
DEF wTmpByte        EQU $C953
DEF wTmpMacroVol    EQU $C954
DEF wTmpRetrig      EQU $C955
DEF wTmpSfx         EQU $C956
DEF wTmpVol         EQU $C958
DEF wSaveEnv1       EQU $C959	; ch1 envelope/duty saved over the SFX step
DEF wSaveDuty1      EQU $C95A
DEF wSaveEnv2       EQU $C95B
DEF wSaveDuty2      EQU $C95C
; pulse channel blocks ($17 bytes): ch1 at $C95E, ch2 at $C975
DEF wCh1Vol         EQU $C95E
DEF wCh1Transpose   EQU $C95F
DEF wCh1Note        EQU $C960
DEF wCh1Freq        EQU $C961
DEF wCh1Slide       EQU $C963
DEF wCh1Env         EQU $C964
DEF wCh1Duty        EQU $C965
DEF wCh1Macro       EQU $C966
DEF wCh1MacroStart  EQU $C968
DEF wCh1MacroMode   EQU $C96A
DEF wCh1Retrig      EQU $C96B
DEF wCh1SlideAcc    EQU $C96C
DEF wCh1SfxDuty     EQU $C96F
DEF wCh1Sfx         EQU $C970
DEF wCh1SfxNotes    EQU $C971
DEF wCh1SfxVols     EQU $C973
DEF wCh2Vol         EQU $C975
DEF wCh2Transpose   EQU $C976
DEF wCh2Note        EQU $C977
DEF wCh2Freq        EQU $C978
DEF wCh2Slide       EQU $C97A
DEF wCh2Env         EQU $C97B
DEF wCh2Duty        EQU $C97C
DEF wCh2Macro       EQU $C97D
DEF wCh2MacroStart  EQU $C97F
DEF wCh2MacroMode   EQU $C981
DEF wCh2Retrig      EQU $C982
DEF wCh2SlideAcc    EQU $C983
DEF wCh2SfxDuty     EQU $C986
DEF wCh2Sfx         EQU $C987
DEF wCh2SfxNotes    EQU $C988
DEF wCh2SfxVols     EQU $C98A
DEF wCh3InstStart   EQU $C98C	; ch3 instrument (word)
DEF wCh3InstPtr     EQU $C98E	; ch3 instrument position (word, 0 = off)
DEF wCh3NoNoise     EQU $C990	; never set: would stop ch3 instruments using noise
; race driver
DEF wRacePhase      EQU $C991	; 0-3
DEF wRaceFrame      EQU $C992	; 0-7
DEF wRaceNoiseVol   EQU $C993
DEF wRaceNoiseEngine EQU $C995	; non-zero = engines on the noise channel (from the track table)
DEF wRacePan1       EQU $C999	; ch2 panning bits (doubled, ORed with $DD into NR51)
DEF wRacePan2       EQU $C99B
DEF wEngine1        EQU $C99C	; engine 1: freq (word), duty, volume
DEF wEngine1Vol     EQU $C99F
DEF wRaceSfx1       EQU $C9A4	; SFX request, ch1 slot
DEF wRaceSfx1Id     EQU $C9A5	; playing SFX (0 = none), then 3 stream pointers
DEF wRaceSfx1Noise  EQU $C9AC	; slot is using the noise channel
DEF wEngine2        EQU $C9AD
DEF wEngine2Vol     EQU $C9B0
DEF wRaceSfx2       EQU $C9B5	; SFX request, ch2 slot
DEF wRaceSfx2Id     EQU $C9B6
DEF wRaceSfx2Noise  EQU $C9BD
