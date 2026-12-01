; Donkey Kong Country - sound driver RAM, channel page fields, PCM variables and hardware registers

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

; --- driver globals ---
DEF wSndTempoAcc  EQU $C321	; tempo accumulator
DEF wSndTempo     EQU $C322	; added to wSndTempoAcc each frame
DEF wSndTick      EQU $C323	; bit 7 = the add carried: music advances this frame
DEF wSndSweep     EQU $C324	; NR10 while channel 1 has no SFX
DEF wSndMusicBank EQU $C327	; ROM bank of the playing song (TblSongBank)
DEF wSndSong      EQU $C328	; the playing song
DEF wSfxRequest1  EQU $C329	; SFX request byte per channel (0 = none); cleared by SndFrame
DEF wSfxRequest2  EQU $C32A
DEF wSfxRequest3  EQU $C32B
DEF wSfxRequest4  EQU $C32C

; one 256-byte page per channel, in WRAM bank 4; h (or b) = page, l = field
DEF wSndCh1 EQU $D000
DEF wSndCh2 EQU $D100
DEF wSndCh3 EQU $D200
DEF wSndCh4 EQU $D300

DEF CH_STACK_BASE    EQU $05	; 5 call-stack entries of 5 bytes: count, return ptr, start ptr
DEF CH_STACK         EQU $1E	; offset of the top entry (0 = empty)
DEF CH_MUS_ON        EQU $1F
DEF CH_MUS_LEN       EQU $20	; ticks left of the note
DEF CH_MUS_PTR       EQU $21	; (2)
DEF CH_NRX1          EQU $23	; register image NRx1-NRx4
DEF CH_NRX2          EQU $24
DEF CH_FREQ_LO       EQU $25
DEF CH_FREQ_HI       EQU $26	; bit 6 = length enable
DEF CH_FIX_LEN       EQU $27	; 0 = a length byte follows each note
DEF CH_TRANSPOSE     EQU $28
DEF CH_UNUSED_29     EQU $29	; cleared by SndPlaySong, nothing else
DEF CH_VOL           EQU $2A	; volume of the current note (high nibble)
DEF CH_VOL_SET       EQU $2B	; volume set by commands
DEF CH_SLIDE_SPEED   EQU $2C	; 0 = no slide
DEF CH_SLIDE_STEP    EQU $2D
DEF CH_SLIDE_REV     EQU $2E	; steps left with the step negated
DEF CH_SLIDE_DELAY   EQU $2F
DEF CH_SLIDE_TIMER   EQU $30
DEF CH_SLIDE_COUNT   EQU $31
DEF CH_VIB_LEN       EQU $32	; 0 = no vibrato; steps per half period
DEF CH_VIB_TIMER     EQU $33
DEF CH_VIB_SPEED     EQU $34
DEF CH_VIB_STEP      EQU $35
DEF CH_VIB_COUNT     EQU $36
DEF CH_VIB_DELAY     EQU $37	; copied to CH_VIB_TIMER at every note
DEF CH_VIB_STEP_INIT EQU $38	; written only
DEF CH_SFX_ON        EQU $39	; SFX number, 0 = none; bit 0 = may not be interrupted
DEF CH_SFX_SPEED     EQU $3A
DEF CH_SFX_ACC       EQU $3B
DEF CH_SFX_LEN       EQU $3C
DEF CH_SFX_FIX_LEN   EQU $3D
DEF CH_SFX_VOL       EQU $3E
DEF CH_SFX_VOL_SET   EQU $3F
DEF CH_SFX_PTR       EQU $40	; (2)
DEF CH_SFX_SLIDE_SPEED EQU $42
DEF CH_SFX_SLIDE_STEP EQU $43
DEF CH_SFX_SLIDE_REV EQU $44
DEF CH_SFX_SLIDE_DELAY EQU $45
DEF CH_SFX_SLIDE_TIMER EQU $46
DEF CH_SFX_SLIDE_COUNT EQU $47
DEF CH_SFX_VIB_LEN   EQU $48
DEF CH_SFX_VIB_COUNT EQU $49
DEF CH_SFX_VIB_STEP  EQU $4A
DEF CH_SFX_VIB_TIMER EQU $4B
DEF CH_SFX_VIB_SPEED EQU $4C
DEF CH_SFX_NRX1      EQU $4D	; SFX register image
DEF CH_SFX_NRX2      EQU $4E
DEF CH_SFX_FREQ_LO   EQU $4F
DEF CH_SFX_FREQ_HI   EQU $50
DEF CH_REG_MASK      EQU $51	; bits 0-3: NRx1-NRx4 to write this frame
DEF CH_OUT_NRX1      EQU $52
DEF CH_OUT_NRX2      EQU $53
DEF CH_OUT_NRX3      EQU $54
DEF CH_OUT_NRX4      EQU $55
DEF CH_TRIGGER       EQU $56	; $80, OR'd into NRx4 once
DEF CH_VOL_ALT       EQU $57	; volume alternation: nibbles swapped at each note
DEF CH_REP_NOTE      EQU $58
DEF CH_REP_COUNT     EQU $59
DEF CH_TRANSPOSE2    EQU $5A
DEF CH_LOOPB_COUNT   EQU $5B
DEF CH_LOOPB_PTR     EQU $5C	; (2)
DEF CH_LOOPA_COUNT   EQU $5E
DEF CH_LOOPA_PTR     EQU $5F	; (2)
DEF CH_JSUB_RET      EQU $61	; (2)

; --- game variables used by the sound code ---
DEF sOptions        EQU $B0C6	; SRAM; bit 2 = no SFX
DEF FillMemory      EQU $002C	; bank 0: fill bc bytes at hl with a
DEF StatVector      EQU $0048	; jp $C330 (the jump target at $C331 is changed by PcmSetStatVector)
DEF hRomBank        EQU $FFC5	; the modules' copy of the ROM bank number
DEF hRawPcmFrames   EQU $FFDC	; raw sample: frames left
DEF hRawPcmTableBank EQU $FFDD	; bank of the raw sample table
DEF hRawPcmTable    EQU $FFDE	; (2) address of the raw sample table
DEF wRawPcmBank     EQU $CCE3	; operand in RawPcmStatIsr
DEF wRawPcmAddr     EQU $CCE8	; (2) operand in RawPcmStatIsr
