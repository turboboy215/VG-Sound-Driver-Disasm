; RAM of the Technos Japan sound driver - Double Dragon II (U)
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
DEF wCurFlags      EQU $D00C	; 1
DEF wCurRegBase    EQU $D00D	; 1
DEF wSfxPriority   EQU $D00E	; 4
DEF wUpdate        EQU $D012	; 8
DEF wFlags         EQU $D01A	; 8
DEF wPtrLo         EQU $D022	; 8
DEF wPtrHi         EQU $D02A	; 8
DEF wInstLo        EQU $D032	; 8
DEF wInstHi        EQU $D03A	; 8
DEF wTimer         EQU $D042	; 8
DEF wPitch         EQU $D04A	; 8
DEF wFine          EQU $D052	; 8
DEF wVolume        EQU $D05A	; 8
DEF wLoop          EQU $D062	; 8
DEF wLoop2         EQU $D06A	; 8
DEF wRetLo         EQU $D072	; 8
DEF wRetHi         EQU $D07A	; 8
DEF wRepeat        EQU $D082	; 8
DEF wNRx4          EQU $D08A	; 8
DEF wLength        EQU $D092	; 4
DEF wGateLen       EQU $D096	; 4
DEF wGateTimer     EQU $D09A	; 4
DEF wGateMax       EQU $D09E	; 4
DEF wGateRatio     EQU $D0A2	; 4
DEF wUnusedC6      EQU $D0A6	; 4
DEF wTranspose     EQU $D0AA	; 4
DEF wEnvIndex      EQU $D0AE	; 3
DEF wEnvTimer      EQU $D0B1	; 3
DEF wVibOffset     EQU $D0B4	; 3
DEF wVibStep       EQU $D0B7	; 3
DEF wVibDelay      EQU $D0BA	; 3
DEF wVibTimer      EQU $D0BD	; 3
DEF wVibDepth      EQU $D0C0	; 3
