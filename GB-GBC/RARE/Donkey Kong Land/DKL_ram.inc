; Donkey Kong Land - sound driver RAM, channel block fields and hardware registers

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
DEF wSndTempoAcc EQU $CA04	; tempo accumulator
DEF wSndTempo    EQU $CA05	; added to wSndTempoAcc each frame
DEF wSndTick     EQU $CA06	; bit 7 = the add carried: music advances this frame
DEF wSndSweep    EQU $CA07	; NR10 value for music on channel 1 (only ever 0)

; one 256-byte page per channel; h (or b) = page, l = field
DEF wSndCh1 EQU $C200
DEF wSndCh2 EQU $C300
DEF wSndCh3 EQU $C400
DEF wSndCh4 EQU $C500

; --- music ---
DEF CH_STACK_BASE      EQU $05	; 4 usable call-stack entries of 5 bytes: count, return ptr, start ptr
DEF CH_STACK           EQU $18	; offset of the top entry (0 = empty)
DEF CH_MUS_ON          EQU $19
DEF CH_MUS_LEN         EQU $1A	; ticks left of the note
DEF CH_MUS_PTR         EQU $1B	; (2)
DEF CH_NRX1            EQU $1D	; register image NRx1-NRx4
DEF CH_NRX2            EQU $1E
DEF CH_FREQ_LO         EQU $1F
DEF CH_FREQ_HI         EQU $20	; bit 6 = length enable
DEF CH_FIX_LEN         EQU $21	; 0 = a length byte follows each note
DEF CH_TRANSPOSE       EQU $22
DEF CH_UNUSED_23       EQU $23	; cleared by SndInitSong, nothing else
DEF CH_VOL             EQU $24	; volume of the current note (high nibble)
DEF CH_VOL_SET         EQU $25	; volume set by commands
DEF CH_VIB_LEN         EQU $26	; 0 = no vibrato; steps per half period
DEF CH_VIB_TIMER       EQU $27
DEF CH_VIB_SPEED       EQU $28
DEF CH_VIB_STEP        EQU $29
DEF CH_VIB_COUNT       EQU $2A
DEF CH_VIB_DELAY       EQU $2B	; written only
DEF CH_VIB_STEP_INIT   EQU $2C	; written only
; --- sound effect ---
DEF CH_SFX_ON          EQU $2D	; SFX number, 0 = none
DEF CH_SFX_SPEED       EQU $2E
DEF CH_SFX_ACC         EQU $2F
DEF CH_SFX_LEN         EQU $30
DEF CH_SFX_FIX_LEN     EQU $31
DEF CH_SFX_VOL         EQU $32
DEF CH_SFX_VOL_SET     EQU $33
DEF CH_SFX_PTR         EQU $34	; (2)
DEF CH_SFX_SLIDE_SPEED EQU $36
DEF CH_SFX_SLIDE_STEP  EQU $37
DEF CH_SFX_SLIDE_REV   EQU $38
DEF CH_SFX_SLIDE_DELAY EQU $39
DEF CH_SFX_SLIDE_TIMER EQU $3A
DEF CH_SFX_SLIDE_COUNT EQU $3B
DEF CH_SFX_VIB_LEN     EQU $3C
DEF CH_SFX_VIB_COUNT   EQU $3D
DEF CH_SFX_VIB_STEP    EQU $3E
DEF CH_SFX_VIB_TIMER   EQU $3F
DEF CH_SFX_VIB_SPEED   EQU $40
DEF CH_SFX_NRX1        EQU $41	; SFX register image
DEF CH_SFX_NRX2        EQU $42
DEF CH_SFX_FREQ_LO     EQU $43
DEF CH_SFX_FREQ_HI     EQU $44
; --- output ---
DEF CH_REG_MASK        EQU $45	; bits 0-3: NRx1-NRx4 to write this frame
DEF CH_OUT_NRX1        EQU $46
DEF CH_OUT_NRX2        EQU $47
DEF CH_OUT_NRX3        EQU $48
DEF CH_OUT_NRX4        EQU $49
DEF CH_TRIGGER         EQU $4A	; $80, OR'd into NRx4 once
; --- music, continued ---
DEF CH_LOOP_COUNT      EQU $4B
DEF CH_LOOP_PTR        EQU $4C	; (2)
DEF CH_JSUB2_RET       EQU $4E	; (2)
DEF CH_JSUB_RET        EQU $50	; (2)
