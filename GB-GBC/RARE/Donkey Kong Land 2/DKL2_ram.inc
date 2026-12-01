; Donkey Kong Land 2 - sound driver RAM, channel block fields and hardware registers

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

; globals
DEF wSndTempoAcc EQU $DAF6	; tempo accumulator
DEF wSndTempo    EQU $DAF7	; added to wSndTempoAcc each frame
DEF wSndTick     EQU $DAF8	; bit 7 = the add carried: music advances this frame
DEF wSndSweep    EQU $DAFB	; NR10 value for music on channel 1

; one 256-byte page per channel; h (or b) = page, l = field
DEF wSndCh1 EQU $DB00
DEF wSndCh2 EQU $DC00
DEF wSndCh3 EQU $DD00
DEF wSndCh4 EQU $DE00

; --- music ---
DEF CH_STACK_BASE   EQU $05	; 5 call-stack entries of 5 bytes: count, return ptr, start ptr
DEF CH_STACK        EQU $1E	; offset of the top entry (0 = empty)
DEF CH_MUS_ON       EQU $1F
DEF CH_MUS_LEN      EQU $20	; frames (ticks) left of the note
DEF CH_MUS_PTR      EQU $21	; (2)
DEF CH_NRX1         EQU $23	; register image NRx1-NRx4
DEF CH_NRX2         EQU $24
DEF CH_FREQ_LO      EQU $25
DEF CH_FREQ_HI      EQU $26	; bit 6 = length enable
DEF CH_FIX_LEN      EQU $27	; 0 = a length byte follows each note
DEF CH_TRANSPOSE    EQU $28
DEF CH_UNUSED_29    EQU $29	; cleared by SndInitSong, nothing else
DEF CH_VOL          EQU $2A	; volume of the current note (high nibble)
DEF CH_VOL_SET      EQU $2B	; volume set by commands
DEF CH_SLIDE_SPEED  EQU $2C	; 0 = no slide
DEF CH_SLIDE_STEP   EQU $2D
DEF CH_SLIDE_REV    EQU $2E	; steps left with the step negated
DEF CH_SLIDE_DELAY  EQU $2F
DEF CH_SLIDE_TIMER  EQU $30
DEF CH_SLIDE_COUNT  EQU $31
DEF CH_VIB_LEN      EQU $32	; 0 = no vibrato; steps per half period
DEF CH_VIB_TIMER    EQU $33
DEF CH_VIB_SPEED    EQU $34
DEF CH_VIB_STEP     EQU $35
DEF CH_VIB_COUNT    EQU $36
DEF CH_VIB_DELAY    EQU $37	; written only
DEF CH_VIB_STEP_INIT EQU $38	; written only
; --- sound effect ---
DEF CH_SFX_ON       EQU $39	; SFX number, 0 = none
DEF CH_SFX_SPEED    EQU $3A
DEF CH_SFX_ACC      EQU $3B
DEF CH_SFX_LEN      EQU $3C
DEF CH_SFX_FIX_LEN  EQU $3D
DEF CH_SFX_VOL      EQU $3E
DEF CH_SFX_VOL_SET  EQU $3F
DEF CH_SFX_PTR      EQU $40	; (2)
DEF CH_SFX_SLIDE_SPEED EQU $42
DEF CH_SFX_SLIDE_STEP  EQU $43
DEF CH_SFX_SLIDE_REV   EQU $44
DEF CH_SFX_SLIDE_DELAY EQU $45
DEF CH_SFX_SLIDE_TIMER EQU $46
DEF CH_SFX_SLIDE_COUNT EQU $47
DEF CH_SFX_VIB_LEN   EQU $48
DEF CH_SFX_VIB_COUNT EQU $49
DEF CH_SFX_VIB_STEP  EQU $4A
DEF CH_SFX_VIB_TIMER EQU $4B
DEF CH_SFX_VIB_SPEED EQU $4C
DEF CH_SFX_NRX1     EQU $4D	; SFX register image
DEF CH_SFX_NRX2     EQU $4E
DEF CH_SFX_FREQ_LO  EQU $4F
DEF CH_SFX_FREQ_HI  EQU $50
; --- output ---
DEF CH_REG_MASK     EQU $51	; bits 0-3: NRx1-NRx4 to write this frame
DEF CH_OUT_NRX1     EQU $52
DEF CH_OUT_NRX2     EQU $53
DEF CH_OUT_NRX3     EQU $54
DEF CH_OUT_NRX4     EQU $55
DEF CH_TRIGGER      EQU $56	; $80, OR'd into NRx4 once
; --- music, continued ---
DEF CH_VOL_ALT      EQU $57	; volume alternation: nibbles swapped at each note
DEF CH_REP_NOTE     EQU $58
DEF CH_REP_COUNT    EQU $59
DEF CH_TRANSPOSE2   EQU $5A
DEF CH_LOOPB_COUNT  EQU $5B
DEF CH_LOOPB_PTR    EQU $5C	; (2)
DEF CH_LOOPA_COUNT  EQU $5E
DEF CH_LOOPA_PTR    EQU $5F	; (2)
DEF CH_JSUB_RET     EQU $61	; (2)
