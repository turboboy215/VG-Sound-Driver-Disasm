; RAM of the Technos Japan sound driver - Dig Dug (E)
; arrays of 8 are indexed by track (0-3 music, 4-7 sound effects),
; arrays of 4 by music track, arrays of 3 by tone music track (0-2).

DEF wSound EQU $CE00

DEF wTemp          EQU $CE00	; 1
DEF wFrameCounter  EQU $CE01	; 1
DEF wStatus        EQU $CE02	; 1
DEF wRequest       EQU $CE03	; 1
DEF wMusicId       EQU $CE04	; 1
DEF wRepeatTimer   EQU $CE05	; 1
DEF wRepeatId      EQU $CE06	; 1
DEF wTempo         EQU $CE07	; 1
DEF wTempoAcc      EQU $CE08	; 1
DEF wFadeSpeed     EQU $CE09	; 1
DEF wFadeTimer     EQU $CE0A	; 1
DEF wNR50          EQU $CE0B	; 1
DEF wSfxPriority   EQU $CE10	; 4
DEF wUpdate        EQU $CE20	; 8
DEF wFlags         EQU $CE28	; 8
DEF wPtrLo         EQU $CE30	; 8
DEF wPtrHi         EQU $CE38	; 8
DEF wInstLo        EQU $CE40	; 8
DEF wInstHi        EQU $CE48	; 8
DEF wTimer         EQU $CE50	; 8
DEF wPitch         EQU $CE58	; 8
DEF wFine          EQU $CE60	; 8
DEF wVolume        EQU $CE68	; 8
DEF wLoop          EQU $CE70	; 8
DEF wLoop2         EQU $CE78	; 8
DEF wRetLo         EQU $CE80	; 8
DEF wRetHi         EQU $CE88	; 8
DEF wRepeat        EQU $CE90	; 8
DEF wNRx4          EQU $CE98	; 8
DEF wLength        EQU $CEA0	; 4
DEF wGateLen       EQU $CEA4	; 4
DEF wGateTimer     EQU $CEA8	; 4
DEF wGateMax       EQU $CEAC	; 4
DEF wGateRatio     EQU $CEB0	; 4
DEF wUnusedC6      EQU $CEB4	; 4
DEF wTranspose     EQU $CEB8	; 4
DEF wEnvIndex      EQU $CEBC	; 3
DEF wEnvTimer      EQU $CEBF	; 3
DEF wVibOffset     EQU $CEC2	; 3
DEF wVibStep       EQU $CEC5	; 3
DEF wVibDelay      EQU $CEC8	; 3
DEF wVibTimer      EQU $CECB	; 3
DEF wVibDepth      EQU $CECE	; 3
