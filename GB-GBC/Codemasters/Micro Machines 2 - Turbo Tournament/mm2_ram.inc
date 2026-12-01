; Micro Machines 2 (U) - sound RAM
; music driver
DEF wSaveEnv2       EQU $D9CB	; ch2 envelope/duty saved over the SFX step (outside the block)
DEF wSaveDuty2      EQU $D9CC
DEF wSpeedTimer     EQU $DCDF
DEF wSpeed          EQU $DCE0	; frames per row
DEF wSpeedLock      EQU $DCE1	; never set: if non-zero, SPEED would not reload the timer
DEF wMasterVol      EQU $DCE2	; 0-15, caps every volume; the game fades it in (1 -> 14)
DEF wRowTimer       EQU $DCE3	; rows left in the pattern
DEF wOrderPtr       EQU $DCE4	; (word)
DEF wOrderStart     EQU $DCE6	; (word) start of the song's order list
DEF wPatternPtr     EQU $DCE8	; (word)
DEF wMusKill        EQU $DCEA	; never set: bit 7 would branch to SoundOff
DEF wTmpNote        EQU $DCEB
DEF wTmpByte        EQU $DCEC
DEF wTmpMacroVol    EQU $DCED
DEF wTmpRetrig      EQU $DCEE
DEF wTmpSfx         EQU $DCEF
DEF wTmpVol         EQU $DCF1
DEF wSaveEnv1       EQU $DCF2	; ch1 envelope/duty saved over the SFX step
DEF wSaveDuty1      EQU $DCF3
DEF wOrderBits      EQU $DCF7	; top 3 bits of the last order byte that had them (not read)
DEF wCh2SlideMul    EQU $DCF8	; same value: ch2 slides are applied this many times per frame
DEF wPatTable       EQU $DCF9	; (word) song's pattern offset table
DEF wPatBase        EQU $DCFB	; (word) song's pattern data
DEF wInstTable      EQU $DCFD	; (word) song's instrument table
; pulse channel blocks ($17 bytes): ch1 at $DCFF, ch2 at $DD16
DEF wCh1Vol         EQU $DCFF
DEF wCh1Transpose   EQU $DD00
DEF wCh1Note        EQU $DD01
DEF wCh1Freq        EQU $DD02
DEF wCh1Slide       EQU $DD04
DEF wCh1Env         EQU $DD05
DEF wCh1Duty        EQU $DD06
DEF wCh1Macro       EQU $DD07
DEF wCh1MacroStart  EQU $DD09
DEF wCh1MacroMode   EQU $DD0B
DEF wCh1Retrig      EQU $DD0C
DEF wCh1SlideAcc    EQU $DD0D
DEF wCh1SfxDuty     EQU $DD10
DEF wCh1Sfx         EQU $DD11
DEF wCh1SfxNotes    EQU $DD12
DEF wCh1SfxVols     EQU $DD14
DEF wCh2Vol         EQU $DD16
DEF wCh2Transpose   EQU $DD17
DEF wCh2Note        EQU $DD18
DEF wCh2Freq        EQU $DD19
DEF wCh2Slide       EQU $DD1B
DEF wCh2Env         EQU $DD1C
DEF wCh2Duty        EQU $DD1D
DEF wCh2Macro       EQU $DD1E
DEF wCh2MacroStart  EQU $DD20
DEF wCh2MacroMode   EQU $DD22
DEF wCh2Retrig      EQU $DD23
DEF wCh2SlideAcc    EQU $DD24
DEF wCh2SfxDuty     EQU $DD27
DEF wCh2Sfx         EQU $DD28
DEF wCh2SfxNotes    EQU $DD29
DEF wCh2SfxVols     EQU $DD2B
DEF wCh3InstStart   EQU $DD2D	; ch3 instrument (word)
DEF wCh3InstPtr     EQU $DD2F	; ch3 instrument position (word, 0 = off)
DEF wCh3NoNoise     EQU $DD31	; never set: would stop ch3 instruments using noise
; race driver
DEF wRacePan        EQU $DD32	; written to NR51 every frame
DEF wRacePhase      EQU $DD33	; 0-3
DEF wRaceFrame      EQU $DD34	; 0-7
DEF wRaceNoiseVol   EQU $DD35
DEF wRaceWaveVol    EQU $DD37	; ch3 engine: NR32 = this rotated right 3 times
DEF wRaceWaveEngine EQU $DD38	; 1 or 2 = ch3 engine drone type
DEF wRaceNoiseEngine EQU $DD39	; non-zero = engines on the noise channel
DEF wRaceNoteOverride EQU $DD3A	; only ever cleared: if non-zero it would replace SFX notes
DEF wRaceSfx1Ret    EQU $DD3B	; receives RaceSfxSlot's result (always 0)
DEF wRaceSfx2Ret    EQU $DD3C
DEF wEngine1        EQU $DD3D	; engine 1: freq (word), duty, volume
DEF wRaceSfx1       EQU $DD45	; SFX request, ch1 slot
DEF wRaceSfx1On     EQU $DD46	; 1 while playing, then 3 stream pointers
DEF wRaceSfx1Noise  EQU $DD4D	; slot is using the noise channel
DEF wEngine2        EQU $DD4E
DEF wRaceSfx2       EQU $DD56	; SFX request, ch2 slot
DEF wRaceSfx2On     EQU $DD57
DEF wRaceSfx2Noise  EQU $DD5E
DEF wRaceNullStream EQU $DD5F	; set to $FF by the game: SFX use it as an empty stream
