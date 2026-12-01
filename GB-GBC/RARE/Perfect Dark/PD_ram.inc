; Perfect Dark - sound driver RAM, channel page fields, PCM variables and hardware registers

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

; --- driver globals (in the WRAMX bank the driver was copied to) ---
DEF wSndTempoAcc EQU $DE00	; tempo accumulator
DEF wSndTempo    EQU $DE01	; added to wSndTempoAcc each frame
DEF wSndTick     EQU $DE02	; bit 7 = the add carried: music advances this frame
DEF wSndSweep    EQU $DE03	; NR10 while channel 1 has no SFX
DEF wSfxRequest1 EQU $DE04	; SFX number to start on channel 1 (0 = none); cleared by SndFrame
DEF wSfxRequest2 EQU $DE05
DEF wSfxRequest3 EQU $DE06
DEF wSfxRequest4 EQU $DE07
DEF wSndRomBank  EQU $DE08	; the ROM bank the driver last mapped

; one 256-byte page per channel; h (or b) = page, l = field
DEF wSndCh1 EQU $DA00
DEF wSndCh2 EQU $DB00
DEF wSndCh3 EQU $DC00
DEF wSndCh4 EQU $DD00

DEF CH_STACK_BASE    EQU $05	; 5 call-stack entries of 5 bytes: count, return ptr, start ptr
DEF CH_STACK         EQU $1E	; offset of the top entry (0 = empty)
DEF CH_MUS_ON        EQU $1F
DEF CH_MUS_LEN       EQU $20	; ticks left of the note
DEF CH_MUS_BANK      EQU $21	; ROM bank of the channel's data (new in PD)
DEF CH_MUS_PTR       EQU $22	; (2)
DEF CH_NRX1          EQU $24	; register image NRx1-NRx4
DEF CH_NRX2          EQU $25
DEF CH_FREQ_LO       EQU $26
DEF CH_FREQ_HI       EQU $27	; bit 6 = length enable
DEF CH_FIX_LEN       EQU $28	; 0 = a length byte follows each note
DEF CH_TRANSPOSE     EQU $29
DEF CH_UNUSED_2A     EQU $2A	; cleared by SndInitSong, nothing else
DEF CH_VOL           EQU $2B	; volume of the current note (high nibble)
DEF CH_VOL_SET       EQU $2C	; volume set by commands
DEF CH_SLIDE_SPEED   EQU $2D	; 0 = no slide
DEF CH_SLIDE_STEP    EQU $2E
DEF CH_SLIDE_REV     EQU $2F	; steps left with the step negated
DEF CH_SLIDE_DELAY   EQU $30
DEF CH_SLIDE_TIMER   EQU $31
DEF CH_SLIDE_COUNT   EQU $32
DEF CH_VIB_LEN       EQU $33	; 0 = no vibrato; steps per half period
DEF CH_VIB_TIMER     EQU $34
DEF CH_VIB_SPEED     EQU $35
DEF CH_VIB_STEP      EQU $36
DEF CH_VIB_COUNT     EQU $37
DEF CH_VIB_DELAY     EQU $38	; copied to CH_VIB_TIMER at every note
DEF CH_VIB_STEP_INIT EQU $39	; written only
DEF CH_SFX_ON        EQU $3A	; SFX number, 0 = none
DEF CH_SFX_SPEED     EQU $3B
DEF CH_SFX_ACC       EQU $3C
DEF CH_SFX_LEN       EQU $3D
DEF CH_SFX_FIX_LEN   EQU $3E
DEF CH_SFX_VOL       EQU $3F
DEF CH_SFX_VOL_SET   EQU $40
DEF CH_SFX_PTR       EQU $41	; (2)
DEF CH_SFX_SLIDE_SPEED EQU $43
DEF CH_SFX_SLIDE_STEP EQU $44
DEF CH_SFX_SLIDE_REV EQU $45
DEF CH_SFX_SLIDE_DELAY EQU $46
DEF CH_SFX_SLIDE_TIMER EQU $47
DEF CH_SFX_SLIDE_COUNT EQU $48
DEF CH_SFX_VIB_LEN   EQU $49
DEF CH_SFX_VIB_COUNT EQU $4A
DEF CH_SFX_VIB_STEP  EQU $4B
DEF CH_SFX_VIB_TIMER EQU $4C
DEF CH_SFX_VIB_SPEED EQU $4D
DEF CH_SFX_NRX1      EQU $4E	; SFX register image
DEF CH_SFX_NRX2      EQU $4F
DEF CH_SFX_FREQ_LO   EQU $50
DEF CH_SFX_FREQ_HI   EQU $51
DEF CH_REG_MASK      EQU $52	; bits 0-3: NRx1-NRx4 to write this frame
DEF CH_OUT_NRX1      EQU $53
DEF CH_OUT_NRX2      EQU $54
DEF CH_OUT_NRX3      EQU $55
DEF CH_OUT_NRX4      EQU $56
DEF CH_TRIGGER       EQU $57	; $80, OR'd into NRx4 once
DEF CH_VOL_ALT       EQU $58	; volume alternation: nibbles swapped at each note
DEF CH_REP_NOTE      EQU $59
DEF CH_REP_COUNT     EQU $5A
DEF CH_TRANSPOSE2    EQU $5B
DEF CH_LOOPB_COUNT   EQU $5C
DEF CH_LOOPB_PTR     EQU $5D	; (2)
DEF CH_LOOPA_COUNT   EQU $5F
DEF CH_LOOPA_PTR     EQU $60	; (2)
DEF CH_JSUB_RET      EQU $62	; (2)

; --- game variables used by the sound code ---
DEF wRomBank     EQU $C001	; the game's copy of the ROM bank number
DEF wSndWramBank EQU $C044	; WRAM bank that holds the driver
DEF wPcmPtr      EQU $C005	; (2) stream sample: read pointer
DEF wPcmBank     EQU $C007	; stream sample: ROM bank
DEF wPcmPage     EQU $C008	; buffer page the ISR played last time
DEF wPcmCount    EQU $C009	; stream: pages left (low) / raw: frames left
DEF wPcmCountHi  EQU $C00A
DEF wPcmSample   EQU $C012	; (2) stream sample number
DEF wRawSample   EQU $C1F9	; raw sample playing ($39: none may start)
DEF wRawBlock    EQU $C1FD	; $FF = a raw sample may start
DEF wPcmBuffer   EQU $CC00	; 2 x 256 bytes of NR50 values for hPcmIsr
DEF wRawPcmBank  EQU $CED2	; operand in RawPcmIsr
DEF wRawPcmAddr  EQU $CED7	; (2) operand in RawPcmIsr
DEF hPcmTemp     EQU $FF86
DEF hPcmBits     EQU $FF88	; decoder: bits of the current code
DEF hPcmLast     EQU $FF89	; decoder: last NR50 value
DEF hPcmByte     EQU $FF8A	; decoder: data byte being shifted
DEF hPcmBitMask  EQU $FF8B	; decoder: bit counter ($80 = byte used up)
DEF hPcmRun      EQU $FF8C	; decoder: repeats left
DEF hPcmIsrPtr   EQU $FFEA	; (2) operand in hPcmIsr
