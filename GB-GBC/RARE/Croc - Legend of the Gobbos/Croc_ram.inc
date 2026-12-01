; Croc - sound driver RAM, channel page fields and hardware registers

DEF rDIV  EQU $FF04
DEF rTIMA EQU $FF05
DEF rTMA  EQU $FF06
DEF rTAC  EQU $FF07
DEF rIF   EQU $FF0F
DEF rNR10 EQU $FF10
DEF rNR11 EQU $FF11
DEF rNR12 EQU $FF12
DEF rNR13 EQU $FF13
DEF rNR14 EQU $FF14
DEF rNR21 EQU $FF16
DEF rNR22 EQU $FF17
DEF rNR23 EQU $FF18
DEF rNR24 EQU $FF19
DEF rNR30 EQU $FF1A
DEF rNR31 EQU $FF1B
DEF rNR32 EQU $FF1C
DEF rNR33 EQU $FF1D
DEF rNR34 EQU $FF1E
DEF rNR41 EQU $FF20
DEF rNR42 EQU $FF21
DEF rNR43 EQU $FF22
DEF rNR44 EQU $FF23
DEF rNR50 EQU $FF24
DEF rNR51 EQU $FF25
DEF rNR52 EQU $FF26
DEF _AUD3WAVERAM EQU $FF30
DEF rLCDC EQU $FF40
DEF rSTAT EQU $FF41
DEF rLY   EQU $FF44
DEF rVBK  EQU $FF4F
DEF rHDMA1 EQU $FF51
DEF rHDMA2 EQU $FF52
DEF rHDMA3 EQU $FF53
DEF rHDMA4 EQU $FF54
DEF rHDMA5 EQU $FF55
DEF rSVBK EQU $FF70
DEF rIE   EQU $FFFF

; globals
DEF wSndTempoAcc EQU $DE80	; tempo accumulator
DEF wSndTempo    EQU $DE81	; added to wSndTempoAcc each frame
DEF wSndTick     EQU $DE82	; bit 7 = the add carried: music advances this frame
DEF wSndSweep    EQU $DE83	; NR10 while channel 1 has no SFX (set to $08 by SndInitSong)

; game variables used by the sound code
DEF wSfxPaused   EQU $C0CC	; nonzero: no SfxUpdate, no new SFX requests
DEF wMusicPaused EQU $C0CD	; nonzero: no MusUpdate
DEF wLevel       EQU $C0F7
DEF wLevelSong   EQU $D79A	; set by SndSetLevelSong from TblLevelSong
DEF wSfxRequest1 EQU $D79F	; SFX request per channel (1-21, 0 = none), cleared every frame
DEF wSfxRequest2 EQU $D7A0
DEF wSfxRequest3 EQU $D7A1
DEF wSfxRequest4 EQU $D7A2

; one 256-byte page per channel; h (or b) = page, l = field
DEF wSndCh1 EQU $DA00
DEF wSndCh2 EQU $DB00
DEF wSndCh3 EQU $DC00
DEF wSndCh4 EQU $DD00

; --- music ---
DEF CH_STACK_BASE   EQU $05	; 5 call-stack entries of 5 bytes: count, return ptr, start ptr
DEF CH_STACK        EQU $1F	; offset of the top entry (0 = empty); $1E is not used
DEF CH_MUS_ON       EQU $20	; set to the song number by SndInitSong (0 = off)
DEF CH_MUS_LEN      EQU $21	; ticks left of the note
DEF CH_MUS_PTR      EQU $22	; (2)
DEF CH_NRX1         EQU $24	; register image NRx1-NRx4
DEF CH_NRX2         EQU $25
DEF CH_FREQ_LO      EQU $26
DEF CH_FREQ_HI      EQU $27	; bit 6 = length enable
DEF CH_FIX_LEN      EQU $28	; 0 = a length byte follows each note
DEF CH_TRANSPOSE    EQU $29
DEF CH_VOL          EQU $2B	; volume of the current note (high nibble)
DEF CH_VOL_SET      EQU $2C	; volume set by commands
DEF CH_SLIDE_SPEED  EQU $2D	; 0 = no slide (cleared at every note)
DEF CH_SLIDE_STEP   EQU $2E
DEF CH_SLIDE_REV    EQU $2F	; steps left with the step negated
DEF CH_SLIDE_DELAY  EQU $30
DEF CH_SLIDE_TIMER  EQU $31
DEF CH_SLIDE_COUNT  EQU $32
DEF CH_VIB_LEN      EQU $33	; 0 = no vibrato; steps per half period
DEF CH_VIB_TIMER    EQU $34
DEF CH_VIB_SPEED    EQU $35
DEF CH_VIB_STEP     EQU $36
DEF CH_VIB_COUNT    EQU $37
DEF CH_VIB_DELAY    EQU $38	; written only
DEF CH_VIB_STEP_INIT EQU $39	; written only
; --- sound effect ---
DEF CH_SFX_ON       EQU $3A	; SFX number, 0 = none
DEF CH_SFX_SPEED    EQU $3B
DEF CH_SFX_ACC      EQU $3C
DEF CH_SFX_LEN      EQU $3D
DEF CH_SFX_FIX_LEN  EQU $3E
DEF CH_SFX_VOL      EQU $3F
DEF CH_SFX_VOL_SET  EQU $40
DEF CH_SFX_PTR      EQU $41	; (2)
DEF CH_SFX_SLIDE_SPEED EQU $43
DEF CH_SFX_SLIDE_STEP  EQU $44
DEF CH_SFX_SLIDE_REV   EQU $45
DEF CH_SFX_SLIDE_DELAY EQU $46
DEF CH_SFX_SLIDE_TIMER EQU $47
DEF CH_SFX_SLIDE_COUNT EQU $48
DEF CH_SFX_VIB_LEN   EQU $49
DEF CH_SFX_VIB_COUNT EQU $4A
DEF CH_SFX_VIB_STEP  EQU $4B
DEF CH_SFX_VIB_TIMER EQU $4C
DEF CH_SFX_VIB_SPEED EQU $4D
DEF CH_SFX_NRX1     EQU $4F	; SFX register image ($4E is not used)
DEF CH_SFX_NRX2     EQU $50
DEF CH_SFX_FREQ_LO  EQU $51
DEF CH_SFX_FREQ_HI  EQU $52
; --- output ---
DEF CH_REG_MASK     EQU $53	; bits 0-3: NRx1-NRx4 to write this frame
DEF CH_OUT_NRX1     EQU $54
DEF CH_OUT_NRX2     EQU $55
DEF CH_OUT_NRX3     EQU $56
DEF CH_OUT_NRX4     EQU $57
DEF CH_TRIGGER      EQU $58	; $80, OR'd into NRx4 once
; --- music, continued ---
DEF CH_VOL_ALT      EQU $59	; volume alternation: swapped at each note (never set to nonzero)
DEF CH_LEGATO       EQU $5A	; nonzero = legato (snd_legato)
DEF CH_LEGATO_FIRST EQU $5B	; 1 = the next note is still triggered
DEF CH_TRANSPOSE2   EQU $5C	; added to notes, never written (cleared by SndInitSong)
