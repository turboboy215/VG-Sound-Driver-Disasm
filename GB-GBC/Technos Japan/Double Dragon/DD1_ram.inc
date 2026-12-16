; RAM of the Technos Japan sound driver - Double Dragon (U)
; arrays of 8 are indexed by track (0-3 music, 4-7 sound effects),
; arrays of 4 by music track, arrays of 3 by tone music track (0-2).

DEF wSound EQU $D000

DEF wTemp          EQU $D000	; 1
DEF wFrameCounter  EQU $D001	; 1
DEF wStatus        EQU $D002	; 1
DEF wRequest       EQU $D003	; 1
DEF wMusicId       EQU $D004	; 1
DEF wRepeatTimer   EQU $D005	; 1
DEF wRepeatId      EQU $D006	; 1
DEF wTempo         EQU $D007	; 1
DEF wTempoAcc      EQU $D008	; 1
DEF wFadeSpeed     EQU $D009	; 1
DEF wFadeTimer     EQU $D00A	; 1
DEF wNR50          EQU $D00B	; 1
DEF wSfxPriority   EQU $D00C	; 4
DEF wUpdate        EQU $D010	; 8
DEF wFlags         EQU $D018	; 8
DEF wPtrLo         EQU $D020	; 8
DEF wPtrHi         EQU $D028	; 8
DEF wInstLo        EQU $D030	; 8
DEF wInstHi        EQU $D038	; 8
DEF wTimer         EQU $D040	; 8
DEF wPitch         EQU $D048	; 8
DEF wFine          EQU $D050	; 8
DEF wVolume        EQU $D058	; 8
DEF wLoop          EQU $D060	; 8
DEF wLoop2         EQU $D068	; 8
DEF wRetLo         EQU $D070	; 8
DEF wRetHi         EQU $D078	; 8
DEF wRepeat        EQU $D080	; 8
DEF wNRx4          EQU $D088	; 8
DEF wLength        EQU $D090	; 4
DEF wGateLen       EQU $D094	; 4
DEF wGateTimer     EQU $D098	; 4
DEF wGateMax       EQU $D09C	; 4
DEF wGateRatio     EQU $D0A0	; 4
DEF wUnusedC6      EQU $D0A4	; 4
DEF wTranspose     EQU $D0A8	; 4
DEF wEnvIndex      EQU $D0AC	; 3
DEF wEnvTimer      EQU $D0AF	; 3
DEF wVibOffset     EQU $D0B2	; 3
DEF wVibStep       EQU $D0B5	; 3
DEF wVibDelay      EQU $D0B8	; 3
DEF wVibTimer      EQU $D0BB	; 3
DEF wVibDepth      EQU $D0BE	; 3
