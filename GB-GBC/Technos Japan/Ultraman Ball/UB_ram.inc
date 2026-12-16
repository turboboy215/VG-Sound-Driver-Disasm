; RAM of the Technos Japan sound driver - Ultraman Ball (J)
; arrays of 8 are indexed by track (0-3 music, 4-7 sound effects),
; arrays of 4 by music track, arrays of 3 by tone music track (0-2).

DEF wSound EQU $DD00

DEF wTemp          EQU $DD00	; 1
DEF wFrameCounter  EQU $DD01	; 1
DEF wStatus        EQU $DD02	; 1
DEF wRequest       EQU $DD03	; 1
DEF wMusicId       EQU $DD04	; 1
DEF wRepeatTimer   EQU $DD05	; 1
DEF wRepeatId      EQU $DD06	; 1
DEF wTempo         EQU $DD07	; 1
DEF wTempoAcc      EQU $DD08	; 1
DEF wFadeSpeed     EQU $DD09	; 1
DEF wFadeTimer     EQU $DD0A	; 1
DEF wNR50          EQU $DD0B	; 1
DEF wSfxPriority   EQU $DD0C	; 4
DEF wUpdate        EQU $DD10	; 8
DEF wFlags         EQU $DD18	; 8
DEF wPtrLo         EQU $DD20	; 8
DEF wPtrHi         EQU $DD28	; 8
DEF wInstLo        EQU $DD30	; 8
DEF wInstHi        EQU $DD38	; 8
DEF wTimer         EQU $DD40	; 8
DEF wPitch         EQU $DD48	; 8
DEF wFine          EQU $DD50	; 8
DEF wVolume        EQU $DD58	; 8
DEF wLoop          EQU $DD60	; 8
DEF wLoop2         EQU $DD68	; 8
DEF wRetLo         EQU $DD70	; 8
DEF wRetHi         EQU $DD78	; 8
DEF wRepeat        EQU $DD80	; 8
DEF wNRx4          EQU $DD88	; 8
DEF wLength        EQU $DD90	; 4
DEF wGateLen       EQU $DD94	; 4
DEF wGateTimer     EQU $DD98	; 4
DEF wGateMax       EQU $DD9C	; 4
DEF wGateRatio     EQU $DDA0	; 4
DEF wUnusedC6      EQU $DDA4	; 4
DEF wTranspose     EQU $DDA8	; 4
DEF wPanMask       EQU $DDAC	; 1
DEF wPanBits       EQU $DDAD	; 1
DEF wNR51          EQU $DDAE	; 1
DEF wEnvIndex      EQU $DDAF	; 3
DEF wEnvTimer      EQU $DDB2	; 3
DEF wVibOffset     EQU $DDB5	; 3
DEF wVibStep       EQU $DDB8	; 3
DEF wVibDelay      EQU $DDBB	; 3
DEF wVibTimer      EQU $DDBE	; 3
DEF wVibDepth      EQU $DDC1	; 3
