; Battletoads & Double Dragon - The Ultimate Team (E) - sound driver and data (Rare)
; Bank $0A $52DA-$79ED (the rest of the bank is game code and data).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "BTDD_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "BTDD_macros.inc"

SECTION "BTDD sound driver", ROMX[$52DA], BANK[$0A]

; Once per frame, after SndUpdate: write each channel's changed registers from its output image (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_52DF:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_52EB
	ld a,[hl]
	ld [de],a

Snd_52EB:
	inc e
	inc l
	rr c
	jr nc,Snd_52F3
	ld a,[hl]
	ld [de],a

Snd_52F3:
	inc e
	inc l
	rr c
	jr nc,Snd_52FB
	ld a,[hl]
	ld [de],a

Snd_52FB:
	inc e
	inc l
	rr c
	jr nc,Snd_5306
	ld a,[hli]
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_5306:
	inc e
	inc e
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_52DF
	ld a,[wSndCh1 + CH_SFX_ON]
	and a
	ret nz
	ld a,[wSndSweep]
	ldh [rNR10],a
	ret

SndStartSfx_Ch1:
	ld b,HIGH(wSndCh1)
	jr SndStartSfx

SndStartSfx_Ch2:
	ld b,HIGH(wSndCh2)
	jr SndStartSfx

SndStartSfx_Ch3:
	ld b,HIGH(wSndCh3)
	jr SndStartSfx

SndStartSfx_Ch4:
	ld b,HIGH(wSndCh4)

; b = channel page, a = SFX number: start the SFX on that channel
SndStartSfx:
	ld h,b
	ld l,CH_SFX_ON
	ld [hl],a
	and $FE
	ld l,a
	ld h,$00
	ld de,TblSfx
	add hl,de
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld h,b
	ld a,HIGH(wSndCh1)
	sub h
	jr nz,Snd_533F
	ldh [rNR10],a

Snd_533F:
	xor a
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SFX_VIB_LEN
	ld [hl],a
	ld l,CH_SFX_SPEED
	ld a,[de]
	inc de
	ld [hl],a
	jp SfxCmd_DutyEnvLen

; h = channel page: advance the SFX (it has priority: while it plays, the music writes no registers)
SfxUpdate:
	ld l,CH_SFX_SPEED
	ld a,[hli]
	add a,[hl]
	ld [hli],a
	jr nc,SfxEffects
	dec [hl]
	ret nz
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e
	cp $80
	jp c,SfxCommand
	and $7F
	jr z,SfxNote_SetVolume
	add a,LOW(TblPeriod)
	ld e,a
	adc a,HIGH(TblPeriod)
	sub e
	ld d,a
	ld a,[de]
	ld l,CH_SFX_FREQ_LO
	ld [hli],a
	inc de
	ld a,[hl]
	and $40
	ld [hl],a
	ld a,[de]
	or [hl]
	ld [hl],a
	ld l,CH_SFX_VOL_SET
	ld a,[hl]

SfxNote_SetVolume:
	ld l,CH_SFX_VOL
	ld [hl],a
	ld l,CH_SFX_VIB_LEN
	ld a,[hli]
	srl a
	adc a,$00
	ld [hl],a
	ld l,CH_SFX_FIX_LEN
	ld a,[hl]
	and a
	jr nz,Snd_539B
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_539B:
	ld l,CH_SFX_LEN
	ld [hl],a
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F

SfxWriteRegs:
	ld l,CH_SFX_VOL
	ld c,[hl]
	ld l,CH_SFX_NRX1
	jp CopyRegs

SfxEffects:
	ld l,CH_SFX_SLIDE_SPEED
	ld a,[hl]
	and a
	jr z,SfxVibrato
	ld l,CH_SFX_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_53BD
	dec [hl]
	jr nz,SfxVibrato

Snd_53BD:
	ld l,CH_SFX_SLIDE_TIMER
	dec [hl]
	jr nz,SfxVibrato
	ld l,CH_SFX_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SFX_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SFX_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_53D1
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],$00

Snd_53D1:
	ld b,h
	ld c,$41
	ld l,CH_SFX_SLIDE_REV
	ld a,[hl]
	and a
	ld a,[bc]
	jr z,Snd_53DE
	dec [hl]
	cpl
	inc a

Snd_53DE:
	ld e,a
	add a,a
	sbc a,a
	ld d,a
	ld l,CH_SFX_FREQ_LO
	ld a,[hl]
	add a,e
	ld [hli],a
	ld a,[hl]
	adc a,d
	and $07
	ld [hl],a
	ld l,CH_REG_MASK
	ld a,[hl]
	or $0C
	ld [hl],a

SfxVibrato:
	ld l,CH_SFX_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_541E
	ld l,CH_SFX_VIB_TIMER
	dec [hl]
	jr nz,Snd_541E
	inc l
	ld a,[hld]
	ld [hld],a
	ld a,[hl]
	add a,a
	sbc a,a
	ld b,a
	ld a,[hl]
	ld l,CH_SFX_FREQ_LO
	add a,[hl]
	ld [hli],a
	ld a,[hl]
	adc a,b
	ld [hl],a
	ld l,CH_REG_MASK
	ld a,[hl]
	or $0C
	ld [hl],a
	ld l,CH_SFX_VIB_COUNT
	dec [hl]
	jr nz,Snd_541E
	ld l,CH_SFX_VIB_LEN
	ld a,[hli]
	ld [hli],a
	xor a
	sub [hl]
	ld [hl],a

Snd_541E:
	jp SfxWriteRegs

SfxCommand:
	ld b,h
	ld l,a
	ld h,$00
	add hl,hl
	ld de,TblSfxCmd
	add hl,de
	ld a,[hli]
	ld h,[hl]
	ld l,a
	push hl
	ld h,b
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld e,a
	ld d,[hl]
	ret

; SFX command handlers
TblSfxCmd:
	dw SfxCmd_End, SfxCmd_DutyEnvLen, SfxCmd_Vibrato, SfxCmd_Slide, SfxCmd_Sweep	; SFX commands $00-$04

SfxCmd_End:
	ld l,CH_SFX_ON
	ld [hl],$00
	jp SilenceChannel

SfxCmd_DutyEnvLen:
	ld l,CH_SFX_NRX1
	ld a,[de]
	ld [hli],a
	inc de
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_SFX_VOL_SET
	ld [hl],a
	inc de
	ld l,CH_SFX_FREQ_HI
	ld a,[de]
	and $40
	ld [hl],a
	ld l,CH_SFX_FIX_LEN
	ld a,[de]
	and $3F
	ld [hl],a

SfxCmd_Next:
	inc de
	ld l,CH_SFX_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ld l,CH_SFX_LEN
	ld a,$01
	ld [hld],a
	ld a,[hld]
	sub [hl]
	inc hl
	ld [hl],a
	ret

SfxCmd_Slide:
	ld a,[de]
	inc de
	ld l,CH_SFX_SLIDE_DELAY
	ld [hl],a
	ld a,[de]
	inc de
	inc a
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SFX_SLIDE_TIMER
	ld [hl],a
	ld a,[de]
	inc de
	ld l,CH_SFX_SLIDE_COUNT
	ld [hl],a
	ld a,[de]
	inc de
	ld l,CH_SFX_SLIDE_STEP
	ld [hl],a
	ld a,[de]
	ld l,CH_SFX_SLIDE_REV
	ld [hl],a
	jr SfxCmd_Next

SfxCmd_Vibrato:
	ld l,CH_SFX_VIB_LEN
	ld a,[de]
	inc de
	ld [hli],a
	srl a
	ld [hli],a
	ld a,[de]
	inc de
	cpl
	inc a
	ld [hli],a
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	ld [hl],a
	jr SfxCmd_Next

SfxCmd_Sweep:
	ld a,[de]
	ldh [rNR10],a
	jr SfxCmd_Next

; a = song: set the tempo from TblSongTempo and the four channel pointers from TblSong
SndInitSong:
	ld c,a
	xor a
	ld b,a
	ld hl,TblSongTempo
	add hl,bc
	ld [wSndSweep],a
	ld [wSndTempoAcc],a
	ld a,[hl]
	ld [wSndTempo],a
	ld l,c
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	ld bc,TblSong
	add hl,bc
	ld e,l
	ld d,h
	ld h,HIGH(wSndCh1)

SndInitSong_Loop:
	ld l,CH_MUS_PTR
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	inc de
	ld [hli],a
	xor a
	ld l,CH_TRANSPOSE2
	ld [hld],a
	ld [hld],a
	ld [hld],a
	ld [hl],a
	ld l,CH_FIX_LEN
	ld [hl],a
	ld l,CH_UNUSED_29
	ld [hl],a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_TRANSPOSE
	ld [hl],a
	ld l,CH_STACK
	ld [hl],a
	inc a
	ld l,CH_MUS_ON
	ld [hl],a
	ld l,CH_MUS_LEN
	ld [hl],a
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndInitSong_Loop
	ret

; Once per frame: add the tempo to the accumulator (a carry = one music tick), then run music and SFX on each channel
SndUpdate:
	ld hl,wSndTempo
	ld a,[hld]
	add a,[hl]
	ld [hli],a
	inc hl
	rra
	ld [hl],a
	ld h,HIGH(wSndCh1)

SndUpdate_ChLoop:
	ld l,CH_MUS_ON
	ld a,[hl]
	and a
	call nz,MusUpdate
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call nz,SfxUpdate
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr nz,SndUpdate_ChLoop
	ret

; h = channel page: on a tick, count down the note and read the next notes and commands; otherwise run the effects
MusUpdate:
	ld a,[wSndTick]
	cp $80
	jp c,MusEffects
	ld l,CH_MUS_LEN
	dec [hl]
	ret nz
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

MusUpdate_Read:
	ld l,CH_REP_COUNT
	ld a,[hld]
	or a
	jr z,MusUpdate_ReadByte
	ld a,[hli]
	dec [hl]
	jr MusNote

MusUpdate_ReadByte:
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e
	cp $80
	jr nc,Snd_553E
	call MusCommand
	jr MusUpdate_Read

Snd_553E:
	jr z,MusRest

MusNote:
	ld l,CH_TRANSPOSE2
	add a,[hl]
	ld l,CH_TRANSPOSE
	add a,[hl]
	add a,a
	add a,LOW(TblPeriod)
	ld e,a
	adc a,HIGH(TblPeriod)
	sub e
	ld d,a
	ld a,[de]
	ld l,CH_FREQ_LO
	ld [hl],a
	inc de
	ld l,CH_FREQ_HI
	ld a,[hl]
	and $40
	ld [hl],a
	ld a,[de]
	or [hl]
	ld [hl],a
	ld l,CH_VOL_ALT
	ld a,[hl]
	swap a
	jr z,Snd_556C
	ld [hl],a
	ld l,CH_VOL
	and $F0
	ld [hli],a
	ld [hl],a
	jr MusNote_Trigger

Snd_556C:
	ld l,CH_VOL_SET
	ld a,[hld]
	ld [hl],a

MusNote_Trigger:
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call z,MusTrigger
	ld l,CH_VIB_LEN
	ld a,[hl]
	srl a
	adc a,$00
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_FIX_LEN
	ld a,[hl]
	and a
	jr nz,Snd_5591
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_5591:
	ld l,CH_MUS_LEN
	ld [hl],a
	ret

MusRest:
	ld l,CH_VOL_ALT
	ld a,[hl]
	swap a
	ld [hl],a
	ld l,CH_VOL
	ld [hl],$00
	jr MusNote_Trigger

; Frames without a tick: slide, then vibrato
MusEffects:
	call MusSlide
	call MusVibrato
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	jp z,MusCopyRegs
	ret

; Pitch slide: after the delay, add the step every speed frames, count times (the first rev steps negated)
MusSlide:
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	and a
	ret z
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_55BC
	dec [hl]
	ret nz

Snd_55BC:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	ret nz
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_55CF
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_55CF:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_55DE
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_55E1

Snd_55DE:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_55E1:
	bit 7,a
	jr nz,Snd_55E6
	inc c

Snd_55E6:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hli],a
	ld a,[hl]
	adc a,c
	and $07
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]
	ret

; Vibrato: add the step every speed frames; after len steps the step is negated
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	ret z
	ld l,CH_VIB_TIMER
	dec [hl]
	ret nz
	inc l
	ld a,[hld]
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_560C
	dec b

Snd_560C:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hli],a
	ld a,[hl]
	adc a,b
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]
	ld l,CH_VIB_COUNT
	dec [hl]
	ret nz
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,$00
	sub [hl]
	ld [hl],a
	ret

; Retrigger the channel and copy the music registers to the output image
MusTrigger:
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F

MusCopyRegs:
	ld l,CH_VOL
	ld c,[hl]
	ld l,CH_NRX1

CopyRegs:
	ld d,h
	ld e,CH_OUT_NRX1
	ld a,[hli]
	ld [de],a
	inc de
	ld b,$0F
	ld a,c
	and a
	jr nz,Snd_5645
	res 3,b

Snd_5645:
	ld a,[hl]
	and b
	or c
	ld [de],a
	inc l
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	ret

; a = command byte $00-$7F: jump to its handler with de = the pointer after the command
MusCommand:
	ld b,h
	add a,a
	add a,LOW(TblMusCmd)
	ld l,a
	adc a,HIGH(TblMusCmd)
	sub l
	ld h,a
	ld a,[hli]
	ld h,[hl]
	ld l,a
	push hl
	ld h,b
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

; Music command handlers
TblMusCmd:
	dw MusCmd_End	; $00 snd_end
	dw MusCmd_Jump	; $01 snd_jump
	dw MusCmd_Wave	; $02 snd_wave
	dw MusCmd_DutyEnvLen	; $03 snd_duty_env_len
	dw MusCmd_Call	; $04 snd_call
	dw MusCmd_Ret	; $05 snd_ret
	dw MusCmd_PanLeft	; $06 snd_pan_left
	dw MusCmd_PanRight	; $07 snd_pan_right
	dw MusCmd_PanBoth	; $08 snd_pan_both
	dw MusCmd_Sweep	; $09 snd_sweep
	dw MusCmd_Length	; $0A snd_length
	dw MusCmd_LengthOff	; $0B snd_length_off
	dw MusCmd_Vibrato	; $0C snd_vibrato
	dw MusCmd_VibratoOff	; $0D snd_vibrato_off
	dw MusCmd_Slide	; $0E snd_slide
	dw MusCmd_SlideDown	; $0F snd_slide_down
	dw MusCmd_Vol	; $10 snd_vol
	dw MusCmd_Tempo	; $11 snd_tempo
	dw MusCmd_TempoAdd	; $12 snd_tempo_add
	dw MusCmd_Transpose	; $13 snd_transpose
	dw MusCmd_TransposeAdd	; $14 snd_transpose_add
	dw MusCmd_TransposeAll	; $15 snd_transpose_all
	dw MusCmd_VibratoDelay	; $16 snd_vibrato_delay
	dw MusCmd_Vol4	; $17 snd_vol_4
	dw MusCmd_Vol2	; $18 snd_vol_2
	dw MusCmd_Vol1	; $19 snd_vol_1
	dw MusCmd_Vol3	; $1A snd_vol_3
	dw MusCmd_Vol5	; $1B snd_vol_5
	dw MusCmd_Vol6	; $1C snd_vol_6
	dw MusCmd_Vol7	; $1D snd_vol_7
	dw MusCmd_Vol8	; $1E snd_vol_8
	dw MusCmd_Vol9	; $1F snd_vol_9
	dw MusCmd_Transpose0	; $20 snd_transpose_0
	dw MusCmd_Transpose12	; $21 snd_transpose_12
	dw MusCmd_Duty75Len32	; $22 snd_duty75_len32
	dw MusCmd_Length4	; $23 snd_length_4
	dw MusCmd_Vol10	; $24 snd_vol_10
	dw MusCmd_Vol11	; $25 snd_vol_11
	dw MusCmd_Call1	; $26 snd_call_1
	dw MusCmd_Call2	; $27 snd_call_2
	dw MusCmd_Call4	; $28 snd_call_4
	dw MusCmd_Call6	; $29 snd_call_6
	dw MusCmd_Duty75Len48	; $2A snd_duty75_len48
	dw MusCmd_Length2	; $2B snd_length_2
	dw MusCmd_Length1	; $2C snd_length_1
	dw MusCmd_Call8	; $2D snd_call_8
	dw MusCmd_Length8	; $2E snd_length_8
	dw MusCmd_Call16	; $2F snd_call_16
	dw MusCmd_Vol12	; $30 snd_vol_12
	dw MusCmd_Call3	; $31 snd_call_3
	dw MusCmd_RetLengthOff	; $32 snd_ret_length_off
	dw MusCmd_Duty12Env	; $33 snd_duty12_env
	dw MusCmd_Duty25Env	; $34 snd_duty25_env
	dw MusCmd_Duty50Env	; $35 snd_duty50_env
	dw MusCmd_VolAlt	; $36 snd_vol_alt
	dw MusCmd_VolAltOff	; $37 snd_vol_alt_off
	dw MusCmd_Length6	; $38 snd_length_6
	dw MusCmd_RetReset	; $39 snd_ret_reset
	dw MusCmd_VibratoPreset	; $3A snd_vibrato_preset
	dw MusCmd_JumpBack	; $3B snd_jump_back
	dw MusCmd_VolAlt5a	; $3C snd_vol_alt_5A
	dw MusCmd_VolAlt48	; $3D snd_vol_alt_48
	dw MusCmd_RetPanBoth	; $3E snd_ret_pan_both
	dw MusCmd_Env	; $3F snd_env
	dw MusCmd_Duty	; $40 snd_duty
	dw MusCmd_Vol14	; $41 snd_vol_14
	dw MusCmd_Duty75Len16	; $42 snd_duty75_len16
	dw MusCmd_Reset	; $43 snd_reset
	dw MusCmd_RepeatNote	; $44 snd_repeat_note
	dw MusCmd_Transpose2	; $45 snd_transpose2

MusCmd_Sweep:
	ld a,[de]
	ld [wSndSweep],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_5702

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_5702:
	ld l,CH_SLIDE_STEP
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_REV
	ld [hl],a
	jp MusCmd_Next

ReadSlideArgs:
	ld a,[de]
	ld l,CH_SLIDE_DELAY
	ld [hl],a
	inc de
	ld a,[de]
	inc a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_COUNT
	ld [hl],a
	inc de
	ld a,[de]
	ret

MusCmd_Wave:
	ld a,[de]
	push de
	push hl
	call SndLoadWave
	pop hl
	pop de
	jp MusCmd_Next

MusCmd_PanLeft:
	call GetPanMask
	and $F0

SetPan:
	ld c,a
	ldh a,[rNR51]
	and b
	or c
	ldh [rNR51],a
	ret

MusCmd_PanRight:
	call GetPanMask
	and $0F
	jr SetPan

MusCmd_PanBoth:
	call GetPanMask
	jr SetPan

GetPanMask:
	ld a,h
	sub HIGH(wSndCh1)
	add a,LOW(TblPanMask)
	ld e,a
	adc a,HIGH(TblPanMask)
	sub e
	ld d,a
	ld a,[de]
	ld b,a
	cpl
	ret

; NR51 bits to keep when panning channel 1-4
TblPanMask:
	db $EE, $DD, $BB, $77

MusCmd_End:
	ld l,CH_MUS_ON
	ld [hl],$00
	pop af

; Volume 0 (DAC off) and a retrigger on the next register write
SilenceChannel:
	ld l,CH_OUT_NRX2
	ld [hl],$00
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F
	ret

MusCmd_Jump:
	ld a,[de]
	ld [hld],a
	inc de
	ld a,[de]
	ld [hl],a
	ret

MusCmd_JumpBack:
	ld a,[de]
	dec l
	add a,e
	ld [hli],a
	ld a,$FF
	adc a,d
	ld [hl],a
	ret

MusCmd_Duty50Env:
	call MusCmd_Duty25Env
	sla [hl]
	ret

MusCmd_Duty25Env:
	call MusCmd_Duty12Env
	ld l,CH_NRX1
	ld [hl],$40
	ret

MusCmd_Duty12Env:
	xor a
	ld l,CH_FREQ_HI
	ld [hl],a
	ld l,CH_NRX1
	ld [hli],a
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	jr Snd_57D0

MusCmd_Env:
	ld l,CH_NRX2
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	jr Snd_57D0

MusCmd_Duty:
	ld l,CH_NRX1
	ld a,[de]
	jr Snd_57D0

MusCmd_Duty75Len16:
	ld c,$D0
	jr SetDutyLenPreset

MusCmd_Duty75Len48:
	ld c,$F0
	jr SetDutyLenPreset

MusCmd_Duty75Len32:
	ld c,$E0

SetDutyLenPreset:
	ld l,CH_NRX2
	ld a,$40
	ld [hld],a
	ld [hl],c
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld [hl],a
	jr MusCmd_Store

MusCmd_DutyEnvLen:
	ld l,CH_NRX1
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	inc de
	ld l,CH_FREQ_HI
	ld a,[de]
	and $40

Snd_57D0:
	ld [hl],a

MusCmd_Next:
	inc de

MusCmd_Store:
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ret

MusCmd_Call1:
	ld c,$01
	jr MusCall_Push

MusCmd_Call2:
	ld c,$02
	jr MusCall_Push

MusCmd_Call3:
	ld c,$03
	jr MusCall_Push

MusCmd_Call4:
	ld c,$04
	jr MusCall_Push

MusCmd_Call6:
	ld c,$06
	jr MusCall_Push

MusCmd_Call8:
	ld c,$08
	jr MusCall_Push

MusCmd_Call16:
	ld c,$10
	jr MusCall_Push

MusCmd_Call:
	ld a,[de]
	ld c,a
	inc de

MusCall_Push:
	ld l,CH_STACK
	ld a,[hl]
	add a,$05
	ld [hl],a
	ld l,[hl]
	ld [hl],c
	inc l
	ld [hl],e
	inc l
	ld [hl],d
	inc l
	ld a,[de]
	ld c,a
	ld [hli],a
	inc de
	ld a,[de]
	ld [hl],a
	ld l,$22
	ld [hld],a
	ld [hl],c
	ret

MusCmd_RetPanBoth:
	call GetPanMask
	call SetPan
	jr MusCmd_Ret

MusCmd_RetReset:
	ld l,CH_VOL_ALT
	ld [hl],$00

MusCmd_RetLengthOff:
	call MusCmd_LengthOff

MusCmd_Ret:
	ld l,CH_STACK
	ld l,[hl]
	dec [hl]
	jr z,Snd_582E
	inc l
	inc l
	inc l
	ld a,[hli]
	ld c,[hl]
	ld l,CH_MUS_PTR
	ld [hli],a
	ld [hl],c
	ret

Snd_582E:
	inc l
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
	inc de
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ld l,CH_STACK
	ld a,[hl]
	sub $05
	ld [hl],a
	ret

MusCmd_Length1:
	ld a,$01
	jr Snd_5852

MusCmd_Length2:
	ld a,$02
	jr Snd_5852

MusCmd_Length6:
	ld a,$06
	jr Snd_5852

MusCmd_Length8:
	ld a,$08
	jr Snd_5852

MusCmd_Length4:
	ld a,$04

Snd_5852:
	dec de
	jr SetFixLen

MusCmd_Length:
	ld a,[de]

SetFixLen:
	ld l,CH_FIX_LEN
	ld [hl],a
	jr Snd_587C

MusCmd_Reset:
	ld l,CH_VOL_ALT
	ld [hl],$00

MusCmd_LengthOff:
	ld l,CH_FIX_LEN
	ld [hl],$00
	ret

MusCmd_VibratoPreset:
	push de
	ld de,TblVibPreset
	call ReadVibratoArgs
	pop de
	dec de
	ld a,$04
	jr Snd_5879

TblVibPreset:
	db $02, $00, $02

MusCmd_VibratoDelay:
	call ReadVibratoArgs
	inc de
	ld a,[de]

Snd_5879:
	ld l,CH_VIB_TIMER
	ld [hl],a

Snd_587C:
	jp MusCmd_Next

MusCmd_Vibrato:
	call ReadVibratoArgs
	jr Snd_587C

ReadVibratoArgs:
	ld l,CH_VIB_LEN
	ld a,[de]
	ld [hl],a
	ld l,CH_VIB_COUNT
	srl a
	ld [hl],a
	inc de
	ld l,CH_VIB_TIMER
	ld a,[de]
	ld [hli],a
	ld [hl],a
	inc de
	ld l,CH_VIB_STEP
	ld a,[de]
	dec a
	cpl
	ld [hl],a
	ret

MusCmd_VibratoOff:
	ld l,CH_VIB_LEN
	ld [hl],$00
	ret

MusCmd_Transpose2:
	ld a,[de]
	ld l,CH_TRANSPOSE2
	jp Snd_57D0

MusCmd_RepeatNote:
	ld a,[de]
	inc de
	ld l,CH_REP_NOTE
	ld [hli],a
	ld a,[de]
	jp Snd_57D0

MusCmd_VolAlt48:
	ld a,$48
	jr Snd_58B9

MusCmd_VolAlt5a:
	ld a,$5A
	jr Snd_58B9

MusCmd_VolAlt:
	ld a,[de]
	inc de

Snd_58B9:
	ld l,CH_VOL_ALT
	ld [hl],a
	ld l,CH_VOL_SET
	swap a
	and $F0
	ld [hl],a
	jr Snd_5904

MusCmd_Vol1:
	ld a,$10
	jr SetVolume

MusCmd_Vol2:
	ld a,$20
	jr SetVolume

MusCmd_Vol3:
	ld a,$30
	jr SetVolume

MusCmd_Vol4:
	ld a,$40
	jr SetVolume

MusCmd_Vol5:
	ld a,$50
	jr SetVolume

MusCmd_Vol6:
	ld a,$60
	jr SetVolume

MusCmd_Vol7:
	ld a,$70
	jr SetVolume

MusCmd_Vol8:
	ld a,$80
	jr SetVolume

MusCmd_Vol9:
	ld a,$90
	jr SetVolume

MusCmd_Vol10:
	ld a,$A0
	jr SetVolume

MusCmd_Vol11:
	ld a,$B0
	jr SetVolume

MusCmd_Vol12:
	ld a,$C0
	jr SetVolume

MusCmd_Vol14:
	ld a,$E0
	jr SetVolume

MusCmd_Vol:
	ld a,[de]
	inc de
	swap a

SetVolume:
	ld l,CH_VOL_SET
	ld [hl],a

MusCmd_VolAltOff:
	ld l,CH_VOL_ALT
	ld [hl],$00

Snd_5904:
	jp MusCmd_Store

MusCmd_Tempo:
	ld c,$00

Snd_5909:
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	jr Snd_5925

MusCmd_TempoAdd:
	ld a,[wSndTempo]
	ld c,a
	jr Snd_5909

MusCmd_Transpose0:
	xor a
	jr SetTranspose

MusCmd_Transpose12:
	ld a,$0C

SetTranspose:
	ld l,CH_TRANSPOSE
	ld [hl],a
	jp MusCmd_Store

MusCmd_Transpose:
	ld a,[de]
	ld l,CH_TRANSPOSE
	ld [hl],a

Snd_5925:
	jp MusCmd_Next

MusCmd_TransposeAdd:
	ld l,CH_TRANSPOSE
	ld a,[de]
	add a,[hl]
	ld [hl],a
	jr Snd_5925

MusCmd_TransposeAll:
	ld a,[de]
	ld b,HIGH(wSndCh1)
	ld c,CH_TRANSPOSE
	ld [bc],a
	inc b
	ld [bc],a
	inc b
	ld [bc],a
	inc b
	ld [bc],a
	jr Snd_5925

; Frequency per note: indexed by note - $80
TblPeriod:
	; indexed by note - $80; $C1-$CF are noise presets for channel 4
	dw $0000, $002D, $009C, $0104, $0168, $01C0, $021C, $0270	; $80
	dw $02C1, $030C, $0354, $0395, $03D4, $0414, $044C, $0482	; $88
	dw $04B4, $04E4, $050D, $053A, $0562, $0587, $05AB, $05CD	; $90
	dw $05EC, $060A, $0626, $0641, $0659, $0672, $0687, $069C	; $98
	dw $06B1, $06C4, $06D6, $06E6, $06F6, $0705, $0713, $0720	; $A0
	dw $072D, $0739, $0744, $074F, $0759, $0762, $076B, $0773	; $A8
	dw $077B, $0782, $078A, $0790, $0797, $079C, $07A2, $07A7	; $B0
	dw $07AC, $07B1, $07B5, $07B9, $07BD, $0000, $0000, $0000	; $B8
	dw $0000, $0001, $0005, $0011, $0011, $0051, $0051, $0060	; $C0
	dw $0060, $0061, $0070, $0062, $0079, $007A, $006E, $007D	; $C8

; Sound off and on again, NR50 = $FF, then wave 1
SndInitHardware:
	xor a
	ldh [rNR52],a
	ldh [rNR51],a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR50],a
	ld a,$01

; a = wave number: copy 16 bytes of TblWave to the wave RAM
SndLoadWave:
	ld l,a
	xor a
	ld h,a
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,TblWave
	add hl,de
	ld de,_AUD3WAVERAM
	ld bc,$1000
	ldh [rNR30],a

Snd_5A01:
	ld a,[hli]
	ld [de],a
	inc de
	dec b
	jr nz,Snd_5A01
	ld a,$80
	ldh [rNR30],a
	ret

TblWave:
	db $01, $23, $45, $67, $89, $AB, $CD, $EF, $FE, $DC, $BA, $98, $76, $54, $32, $10	; 0
	db $02, $46, $8A, $CE, $EC, $A8, $64, $20, $02, $46, $8A, $CE, $EC, $A8, $64, $20	; 1
	db $00, $00, $00, $00, $00, $00, $00, $00, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF	; 2
	db $00, $00, $00, $00, $FF, $FF, $FF, $FF, $00, $00, $00, $00, $FF, $FF, $FF, $FF	; 3
	db $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF	; 4
	db $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00	; 5
	db $00, $11, $22, $33, $44, $55, $66, $77, $88, $99, $AA, $BB, $CC, $DD, $EE, $FF	; 6
	db $FF, $EE, $DD, $CC, $BB, $AA, $99, $88, $77, $66, $55, $44, $33, $22, $11, $00	; 7
	db $FF, $00, $EE, $11, $DD, $22, $CC, $33, $BB, $44, $AA, $55, $99, $66, $88, $77	; 8

Song10_Ch1:
	snd_call_1 Song10_5AEC

Song10_5A9F:
	snd_transpose_0
	snd_call_1 Song10_5AAA
	snd_transpose 2
	snd_call_1 Song10_5AAA
	snd_jump_back Song10_5A9F

Song10_5AAA:
	snd_call_1 Song10_5AD7
	snd_call_1 Song10_5AC5
	snd_call_1 Song10_5AD7

Song10_5AB3:
	snd_duty12_env $61
	note D#4, 4
	snd_length_2
	note D_4
	snd_vol_alt $63
	note D#4
	note F_4
	note D_4
	note E_4
	note F_4
	note D#4
	note E_4
	note D_4
	note D#4
	snd_ret_reset

Song10_5AC5:
	snd_duty12_env $61
	note C#4, 4
	snd_length_2
	note A#3
	snd_vol_alt $63
	note C#4
	note F_4
	note A#3
	note C_4
	note F_4
	note C#4
	note C_4
	note A#3
	note C#4
	snd_ret_reset

Song10_5AD7:
	snd_duty25_env $73
	note F_3, 8
	note D#3, 12
	note F#3, 12
	note F_3, 8
	note D#3, 24
	note F_3, 8
	note D#3, 12
	note F#3, 12
	note F_3, 8
	snd_ret

Song10_5AEC:
	snd_duty25_env $92
	snd_length_4
	note B_2
	note A#2
	note A_2
	note G#2
	note G_2
	note F#2
	note F_2
	note E_2
	note B_2
	note A#2
	note A_2
	note G#2
	note G_2
	note F#2
	snd_length_off
	snd_duty25_env $85
	note F_2, 8
	snd_ret

Song10_Ch2:
	snd_transpose -3
	snd_call_1 Song10_5AEC

Song10_5B08:
	snd_transpose_0
	snd_call_1 Song10_5B13
	snd_transpose 2
	snd_call_1 Song10_5B13
	snd_jump_back Song10_5B08

Song10_5B13:
	snd_call_1 Song10_5B28
	snd_transpose_add 12
	snd_call_1 Song10_5AC5
	snd_transpose_add -12
	snd_call_1 Song10_5B28
	snd_transpose_add 12
	snd_call_1 Song10_5AB3
	snd_transpose_add -12
	snd_ret

Song10_5B28:
	snd_duty25_env $73
	note C_3, 8
	note A#2, 12
	note C#3, 12
	note C_3, 8
	note A#2, 24
	note C_3, 8
	note A#2, 12
	note C#3, 12
	note C_3, 8
	snd_ret

Song10_Ch3:
	snd_wave 2
	snd_duty_env_len $F0, $20, $40
	snd_vol_2
	snd_transpose_12
	snd_vibrato_delay 2, 1, 2, 3
	snd_duty75_len32
	snd_call_1 Song10_5B66

Song10_5B4E:
	snd_call 32, Song10_5B5C
	snd_transpose_add 2
	snd_call 32, Song10_5B5C
	snd_transpose_add -2
	snd_jump_back Song10_5B4E

Song10_5B5C:
	snd_duty_env_len $F0, $20, $40
	note F_2, 4
	snd_duty75_len48
	note F_2, 4
	snd_ret

Song10_5B66:
	snd_length_4
	note C#3
	note C_3
	note B_2
	note A#2
	note A_2
	note G#2
	note G_2
	note F#2
	note C#3
	note C_3
	note B_2
	note A#2
	note A_2
	note G#2
	snd_length_off
	snd_duty_env_len $80, $40, $40
	note G_2, 8
	snd_ret

Song10_Ch4:
	snd_call_1 Song10_5B9C

Song10_5B80:
	snd_call_1 Song10_5B88
	snd_call_3 Song10_5B9C
	snd_jump_back Song10_5B80

Song10_5B88:
	snd_duty12_env $A1
	snd_length_4
	note NOISE_13
	snd_vol_8
	note NOISE_13
	snd_vol_4
	note NOISE_13
	snd_vol_2
	note NOISE_13
	snd_duty12_env $91
	note NOISE_7
	snd_vol_6
	note NOISE_7
	snd_duty12_env $85
	snd_length_8
	note NOISE_7
	snd_ret_length_off

Song10_5B9C:
	snd_duty12_env $A1
	snd_length_4
	note NOISE_13
	snd_vol_8
	note NOISE_13
	snd_vol_4
	note NOISE_13
	snd_vol_2
	note NOISE_13
	snd_duty12_env $91
	note NOISE_7
	snd_vol_5
	note NOISE_7
	snd_vol_3
	note NOISE_7
	snd_vol_2
	note NOISE_7
	snd_ret_length_off

Song11_Ch1:
	snd_call_2 Song11_5BF8
	snd_duty50_env $B1
	snd_transpose_0
	snd_call_1 Song11_5BF0
	snd_call_2 Song11_5BEC
	note A#3, 8
	note D#4, 8
	snd_transpose_0
	snd_call_1 Song11_5BC6
	snd_jump_back Song11_Ch1

Song11_5BC6:
	snd_duty12_env $81
	note A#3, 4
	snd_length_2
	note C_4
	snd_vol_4
	note F_3
	snd_vol_alt_48
	note D#4
	note C_4
	note C_4
	note D#4
	note D#4
	note C_4
	note F_4
	note D#4
	note D#4
	note F_4
	note F_4
	note D#4
	note G#4
	note F_4
	note F_4
	note G#4
	note G#4
	note F_4
	note A#4
	note G#4
	note G#4
	note A#4
	note A#4
	note G#4
	note C_5
	note A#4
	note D#5
	note C_5
	snd_ret_reset

Song11_5BEC:
	note A#3, 8
	note D#4, 8

Song11_5BF0:
	snd_length_8
	note F_4
	note C_4
	note D#4
	note A#3
	note C_4
	note G#3
	snd_ret_length_off

Song11_5BF8:
	snd_transpose_0
	snd_call_1 Song11_5C08
	snd_transpose -2
	snd_call_1 Song11_5C08
	snd_transpose 3
	snd_call_1 Song11_5C08
	snd_transpose 2

Song11_5C08:
	snd_duty25_env $82
	snd_length_8
	note F_3
	note F_3
	note F_3
	snd_length_4
	snd_duty_env_len $40, $61, $80
	snd_repeat_note F_3, 7
	snd_duty25_env $41
	note F_3
	snd_duty25_env $23
	note F_3
	snd_duty25_env $14
	note F_3
	snd_ret_length_off

Song11_Ch2:
	snd_call_2 Song11_5C38
	snd_transpose_0
	snd_duty_env_len $B0, $55, $80
	rest 9
	snd_call_1 Song11_5BF0
	snd_call_2 Song11_5BEC
	note A#3, 7
	snd_transpose_12
	snd_call_1 Song11_5BC6
	snd_jump_back Song11_Ch2

Song11_5C38:
	snd_transpose -5
	snd_call_1 Song11_5C08
	snd_transpose -7
	snd_call_1 Song11_5C08
	snd_transpose -2
	snd_call_1 Song11_5C08
	snd_transpose -3
	snd_jump_back Song11_5C08

Song11_Ch3:
	snd_wave 2
	snd_duty_env_len $F0, $20, $40
	snd_vol_2
	snd_transpose_12
	snd_vibrato_delay 2, 1, 2, 3

Song11_5C58:
	snd_transpose_12
	snd_call_2 Song11_5C79
	snd_transpose_12
	snd_call_1 Song11_5C6C
	snd_call_2 Song11_5C6A
	snd_transpose 7
	snd_call_1 Song11_5C6C
	snd_jump_back Song11_5C58

Song11_5C6A:
	snd_transpose_add -2

Song11_5C6C:
	snd_call_1 Song11_5CA4
	snd_length_4
	note F_2
	snd_duty_env_len $F0, $60, $40
	note F_2
	note F_2
	note F_2
	snd_ret_length_off

Song11_5C79:
	snd_call_1 Song11_5CA4
	snd_duty75_len32
	snd_transpose_12
	note G#2, 8
	note A#2, 8
	snd_transpose_add -2
	snd_call_1 Song11_5CA4
	snd_duty75_len32
	snd_transpose_12
	note G#2, 8
	note A#2, 8
	snd_transpose_add 3
	snd_call_1 Song11_5CA4
	snd_duty75_len32
	snd_transpose_12
	note G#2, 8
	note A#2, 8
	snd_transpose_add 2
	snd_call_1 Song11_5CA4
	snd_duty75_len32
	snd_transpose_12
	note G#2, 8
	note G_2, 8
	snd_ret

Song11_5CA4:
	snd_call_3 Song11_5CAD
	snd_duty75_len48
	snd_length_4
	snd_repeat_note F_2, 6
	snd_ret_length_off

Song11_5CAD:
	snd_duty_env_len $E0, $20, $40
	note F_2, 4
	snd_duty75_len48
	note F_2, 4
	snd_ret

Song11_Ch4:
	snd_duty12_env $81
	note NOISE_14, 8
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 16
	snd_duty12_env $81
	note NOISE_14, 16
	snd_duty12_env $72
	note NOISE_7, 16
	snd_jump_back Song11_Ch4

Song09_Ch1:
	snd_duty50_env $68
	snd_vibrato_delay 3, 1, 4, 5
	snd_slide 0, 2, 255, 2, 0
	note B_2, 255
	rest 1
	snd_vibrato_off

Song09_5CDD:
	snd_call_2 Song09_5D50
	snd_call_1 Song09_5D10
	snd_call_1 Song09_5CFF
	snd_call_1 Song09_5D10
	snd_call_1 Song09_5CEE
	snd_jump_back Song09_5CDD

Song09_5CEE:
	snd_duty12_env $81
	note A_3, 2
	snd_length_1
	snd_vol_alt_48
	note B_3
	note A_3
	note D_4
	note B_3
	note B_3
	note D_4
	note A_3
	note B_3
	note A#3
	note A_3
	snd_ret_reset

Song09_5CFF:
	snd_duty12_env $81
	note G_3, 2
	snd_length_1
	snd_vol_alt_48
	note A_3
	note G_3
	note C#4
	note A_3
	note A_3
	note C#4
	note G_3
	note A_3
	note G#3
	note G_3
	snd_ret_reset

Song09_5D10:
	snd_length_2
	snd_duty25_env $81
	note B_3
	note B_3
	snd_duty25_env $32
	note B_3
	note B_3
	snd_duty25_env $81
	note D_4
	note D_4
	snd_duty25_env $32
	note D_4
	note D_4
	snd_duty25_env $81
	note C#4
	note C#4
	snd_duty25_env $32
	note C#4
	snd_duty25_env $81
	note A_3
	snd_duty25_env $32
	note A_3
	snd_duty25_env $81
	note A_3
	snd_duty25_env $32
	note A_3
	snd_duty25_env $81
	note A_3
	snd_duty25_env $81
	note B_3
	note B_3
	snd_duty25_env $32
	note B_3
	note B_3
	snd_duty25_env $81
	note D_4
	note D_4
	snd_duty25_env $32
	note D_4
	snd_duty25_env $81
	note C#4
	snd_duty25_env $42
	note C#4
	snd_duty25_env $23
	note C#4
	snd_ret_length_off

Song09_5D50:
	snd_duty25_env $51
	note B_3, 2
	note B_3, 2
	snd_duty25_env $82
	note D_4, 4
	note D_4, 8
	note B_3, 2
	note B_3, 2
	note A_3, 2
	note B_3, 4
	snd_call_1 Song09_5D7A
	snd_duty25_env $82
	note D_4, 4
	note D_4, 2
	note B_3, 2
	note A_3, 2
	note B_3, 4
	snd_transpose_add 12
	snd_call_1 Song09_5E1B
	snd_transpose_0
	snd_ret

Song09_5D7A:
	snd_duty12_env $81
	note F#4, 2
	snd_length_1
	snd_vol_alt_48
	note A_4
	note F#4
	note A#4
	note A_4
	snd_length_4
	snd_vol_alt_off
	note B_4
	snd_ret_length_off

Song09_Ch2:
	snd_duty_env_len $80, $58, $80
	snd_vibrato_delay 3, 1, 4, 5
	snd_slide 0, 2, 255, 2, 0
	rest 1
	note B_2, 255
	snd_vibrato_off

Song09_5D9C:
	snd_call_2 Song09_5DF5
	snd_call_1 Song09_5DB5
	snd_transpose_add 12
	snd_call_1 Song09_5CFF
	snd_transpose_add -12
	snd_call_1 Song09_5DB5
	snd_transpose_add 12
	snd_call_1 Song09_5CEE
	snd_transpose_add -12
	snd_jump_back Song09_5D9C

Song09_5DB5:
	snd_length_2
	snd_duty25_env $81
	note G_3
	note G_3
	snd_duty25_env $32
	note G_3
	note G_3
	snd_duty25_env $81
	note B_3
	note B_3
	snd_duty25_env $32
	note B_3
	note B_3
	snd_duty25_env $81
	note A_3
	note A_3
	snd_duty25_env $32
	note A_3
	snd_duty25_env $81
	note E_3
	snd_duty25_env $32
	note E_3
	snd_duty25_env $81
	note E_3
	snd_duty25_env $32
	note E_3
	snd_duty25_env $81
	note E_3
	snd_duty25_env $81
	note G_3
	note G_3
	snd_duty25_env $32
	note G_3
	note G_3
	snd_duty25_env $81
	note B_3
	note B_3
	snd_duty25_env $32
	note B_3
	snd_duty25_env $81
	note A_3
	snd_duty25_env $42
	note A_3
	snd_duty25_env $23
	note A_3
	snd_ret_length_off

Song09_5DF5:
	snd_duty25_env $51
	note B_2, 2
	note B_2, 2
	snd_duty25_env $82
	note A_3, 4
	note A_3, 8
	note F#3, 2
	note F#3, 2
	note E_3, 2
	note F#3, 4
	snd_transpose_add -12
	snd_call_1 Song09_5D7A
	snd_transpose_0
	snd_duty25_env $82
	note A_3, 4
	note A_3, 2
	note F#3, 2
	note E_3, 2
	note F#3, 4

Song09_5E1B:
	snd_duty12_env $81
	note F#3, 2
	snd_length_1
	snd_vol_alt_48
	note A_3
	note F#3
	note B_3
	note A_3
	note D_4
	note B_3
	note B_3
	note D_4
	note A_3
	note B_3
	note F#3
	note A_3
	snd_ret_reset

Song09_Ch3:
	snd_duty_env_len $F0, $20, $40
	snd_wave 3
	snd_vol_2
	snd_vibrato_delay 1, 0, 1, 1
	snd_length_2
	snd_call 64, Song09_5E7B

Song09_5E3F:
	snd_call_2 Song09_5E5E
	snd_transpose -4
	snd_call 13, Song09_5E7B
	snd_transpose_0
	note G_2
	note A_2
	note C#3
	note A_2
	note G_2
	note G#2
	snd_transpose -2
	snd_call 13, Song09_5E7B
	snd_transpose_0
	note A_2
	note B_2
	note D_3
	note B_2
	note A_2
	note A#2
	snd_jump_back Song09_5E3F

Song09_5E5E:
	snd_transpose_0
	snd_call 6, Song09_5E7B
	snd_duty_env_len $F0, $20, $40
	note B_2
	note F#2
	note A_2
	note A#2
	snd_call_4 Song09_5E7B
	snd_duty_env_len $F0, $20, $40
	note B_2
	note F#2
	note A_2
	note B_2
	note D_3
	note B_2
	note A_2
	note F#2
	snd_ret

Song09_5E7B:
	snd_duty_env_len $F0, $20, $40
	note B_2
	snd_duty75_len48
	note B_2
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_5E83:
	snd_duty_env_len $F0, $20, $40
	note F_2, 42
	note F_2, 5

Song09_Ch4:
	snd_length_2

Song09_5E8C:
	snd_duty12_env $71
	note NOISE_14
	snd_vol_3
	note NOISE_2
	snd_duty25_env $53
	note NOISE_7
	snd_duty12_env $31
	note NOISE_2
	snd_duty12_env $71
	note NOISE_14
	note NOISE_14
	snd_duty_env_len $40, $53, $80
	note NOISE_7
	snd_duty12_env $31
	note NOISE_2
	snd_jump_back Song09_5E8C

Song01_Ch1:
	snd_call_4 Song01_5F90
	snd_call_2 Song01_5F6B
	snd_call_1 Song01_5F23
	snd_call_4 Song01_5F90
	snd_call_2 Song01_5F6B
	snd_call_1 Song01_5F23
	snd_call_1 Song01_5ED5
	snd_call_3 Song01_5F17
	snd_call_1 Song01_5EF4
	snd_transpose_add 5
	snd_call_2 Song01_5F17
	snd_transpose_add -5
	snd_call_2 Song01_5F17
	snd_call_1 Song01_5ED5
	snd_call_1 Song01_5F17
	snd_call_1 Song01_5EF4
	snd_jump_back Song01_Ch1

Song01_5ED5:
	snd_duty12_env $91
	note B_3, 4
	snd_vol_6
	note B_3, 4
	snd_env $82
	note B_3, 8
	snd_env $71
	note B_3, 4
	snd_vol_6
	note B_3, 4
	snd_env $82
	note B_3, 12
	note D_4, 8
	note B_3, 4
	note A_3, 8
	note G_3, 8
	snd_ret

Song01_5EF4:
	snd_duty25_env $91
	snd_call_1 Song01_5F00
	note F#3, 4
	note G_3, 8
	note G#3, 8
	snd_ret

Song01_5F00:
	note E_3, 4
	snd_vol_6
	note E_3, 4
	snd_env $82
	note E_3, 8
	snd_env $71
	note E_3, 4
	snd_vol_6
	note E_3, 4
	snd_env $82
	note E_3, 12
	note E_3, 8
	snd_ret

Song01_5F17:
	snd_duty12_env $91
	snd_call_1 Song01_5F00
	note E_3, 4
	note G_3, 8
	note D_3, 8
	snd_ret

Song01_5F23:
	snd_call_1 Song01_5F48
	snd_call_1 Song01_5F58
	snd_duty25_env $92
	note G_3, 8
	snd_env $91
	note G_2, 4
	note E_2, 4
	note G_2, 4
	snd_call_1 Song01_5F48
	snd_call_1 Song01_5F58
	snd_duty25_env $92
	note B_3, 8
	snd_env $91
	note G#3, 4
	note A_3, 4
	note B_3, 4
	snd_ret

Song01_5F48:
	snd_call_1 Song01_5F58
	snd_duty25_env $83
	note D_4, 8
	snd_env $91
	note D_2, 4
	note E_2, 4
	note G_2, 4
	snd_ret

Song01_5F58:
	snd_duty12_env $92
	note C_4, 8
	note A_3, 8
	note G_3, 8
	note A_3, 8
	snd_env $91
	note C_4, 4
	note B_3, 4
	note A_3, 4
	snd_ret

Song01_5F6B:
	snd_duty50_env $91
	note F#3, 4
	note A_3, 4
	note C#4, 4
	note A_3, 4
	note E_3, 4
	note G#3, 4
	note C#4, 4
	snd_env $83
	note D_3, 8
	snd_env $91
	note F#3, 4
	note C#4, 4
	note A_3, 4
	note D_3, 4
	note F#3, 4
	note G#3, 4
	note A_3, 4
	snd_ret

Song01_5F90:
	snd_duty12_env $91
	note A_3, 8
	note A_3, 4
	note E_3, 4
	note G_3, 4
	note E_3, 4
	note D#3, 4
	snd_env $93
	note D_3, 12
	snd_env $91
	note D_3, 4
	note D#3, 4
	note E_3, 4
	note G_3, 4
	snd_env $92
	note E_3, 8
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_5FB1:
	snd_call_1 Orphan_5FDE
	snd_transpose -5
	snd_call_1 Song01_5F58
	snd_transpose_0
	snd_duty12_env $92
	note D_3, 8
	snd_env $53
	rest 3
	note G_2, 4
	note E_2, 4
	note G_2, 1
	snd_call_1 Orphan_5FDE
	snd_transpose -5
	snd_call_1 Song01_5F58
	snd_transpose_0
	snd_duty12_env $92
	note G#3, 8
	snd_env $91
	note E_3, 4
	note F#3, 4
	note G#3, 4
	snd_ret

Orphan_5FDE:
	snd_transpose -5
	snd_call_1 Song01_5F58
	snd_transpose_0
	snd_duty12_env $83
	note A_3, 8
	snd_env $53
	snd_pan_right
	rest 3
	note D_2, 4
	note E_2, 4
	note G_2, 1
	snd_ret_pan_both
	; never reached (follows a jump, end or return)
Orphan_5FF4:
	snd_duty50_env $54
	snd_pan_left
	rest 3
	snd_length_4
	note F#3
	note A_3
	note C#4
	note A_3
	note E_3
	note G#3
	note C#4
	snd_length_8
	note D_3
	snd_length_4
	note F#3
	note C#4
	note A_3
	note D_3
	note F#3
	note G#3
	snd_length_off
	note A_3, 1
	snd_ret_pan_both

Song01_Ch3:
	snd_transpose_12
	snd_vibrato_delay 2, 0, 1, 1
	snd_wave 2
	snd_vol_4
	snd_call_2 Song01_6122

Song01_601A:
	snd_call_2 Song01_60FE
	snd_call_2 Song01_60E7
	snd_call_1 Song01_6091
	snd_call_4 Song01_60FE
	snd_call_2 Song01_60E7
	snd_call_1 Song01_6091
	snd_call_1 Song01_604C
	snd_call_3 Song01_6084
	snd_call_1 Song01_6064
	snd_transpose 17
	snd_call_2 Song01_6084
	snd_transpose_12
	snd_call_2 Song01_6084
	snd_call_1 Song01_604C
	snd_call_1 Song01_6084
	snd_call_1 Song01_6064
	snd_call_2 Song01_60FE
	snd_jump_back Song01_601A

Song01_604C:
	snd_transpose 19
	snd_call_2 Song01_6079
	snd_transpose_12
	snd_length_4
	snd_duty75_len32
	note B_2
	snd_duty75_len48
	note D_3
	snd_duty75_len32
	note D_3
	snd_duty75_len48
	note B_2
	snd_duty75_len32
	note A_2
	snd_duty75_len48
	note A_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_ret_length_off

Song01_6064:
	snd_call_2 Song01_6079
	snd_length_4
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note F#2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G#2
	snd_duty75_len48
	note G#2
	snd_ret_length_off

Song01_6079:
	snd_duty75_len48
	note E_2, 4
	note E_2, 4
	snd_duty75_len48
	note E_2, 6
	rest 2
	snd_ret

Song01_6084:
	snd_call_2 Song01_6079
	snd_call_3 Song01_608A

Song01_608A:
	snd_duty75_len32
	note E_2, 4
	snd_duty75_len48
	note E_2, 4
	snd_ret

Song01_6091:
	snd_call_1 Song01_60C2
	snd_call_4 Song01_60E0
	snd_call_1 Song01_60D5
	snd_duty_env_len $F0, $40, $00
	note G_2, 6
	rest 2
	snd_duty75_len32
	note G_2, 4
	note E_2, 4
	note G_2, 4
	snd_call_1 Song01_60C2
	snd_call_4 Song01_60E0
	snd_call_1 Song01_60D5
	snd_duty_env_len $80, $40, $00
	note E_2, 6
	rest 2
	snd_duty75_len32
	note E_2, 4
	note E_2, 4
	note E_2, 4
	snd_ret

Song01_60C2:
	snd_call_4 Song01_60E0
	snd_call_1 Song01_60D5
	snd_duty75_len48
	note D_3, 6
	rest 2
	snd_duty75_len32
	note D_2, 4
	note E_2, 4
	note G_2, 4
	snd_ret

Song01_60D5:
	snd_duty_env_len $F0, $40, $00
	note C_3, 4
	note B_2, 4
	note A_2, 4
	snd_ret

Song01_60E0:
	snd_duty75_len32
	note A_2, 4
	snd_duty75_len48
	note A_2, 4
	snd_ret

Song01_60E7:
	snd_duty75_len32
	note F#2, 12
	note F#2, 4
	note E_2, 12
	snd_duty75_len48
	note D_2, 14
	rest 2
	snd_duty_env_len $1F, $43, $78
	note D_2, 4
	note D_2, 12
	note D_2, 4
	snd_ret

Song01_60FE:
	snd_length_4
	snd_duty75_len32
	note A_2
	snd_duty75_len48
	note A_2
	snd_duty75_len32
	note A_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note D#2
	snd_length_off
	snd_duty75_len48
	note D_2, 6
	rest 2
	snd_length_4
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D#2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_ret_length_off

Song01_6122:
	snd_duty75_len32
	note A_2, 8
	note A_2, 4
	note E_2, 4
	note G_2, 4
	note E_2, 4
	note D#2, 4
	snd_duty_env_len $F0, $40, $00
	note D_2, 10
	rest 2
	snd_duty75_len32
	note D_2, 4
	note D#2, 4
	note E_2, 4
	note G_2, 4
	snd_duty_env_len $F0, $40, $00
	note E_2, 6
	rest 2
	snd_ret

Song01_Ch4:
	snd_call_2 Song01_622E

Song01_614C:
	snd_call_2 Song01_6214
	snd_call_1 Song01_61D1
	snd_call_4 Song01_6214
	snd_call_1 Song01_61D1
	snd_call_1 Song01_617D
	snd_call_8 Song01_619B
	snd_call_1 Song01_617D
	snd_call_1 Song01_619B
	snd_call_1 Song01_617D
	snd_call_2 Song01_6214
	snd_jump_back Song01_614C

Song01_616C:
	snd_duty12_env $71
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $72
	note NOISE_7, 8
	snd_env $71
	note NOISE_14, 4
	note NOISE_14, 4
	snd_ret

Song01_617D:
	snd_call_1 Song01_616C
	snd_env $82
	note NOISE_7, 8
	snd_env $71
	note NOISE_14, 4
	snd_env $72
	note NOISE_7, 8
	note NOISE_7, 4
	snd_env $71
	note NOISE_14, 4
	snd_env $72
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song01_619B:
	snd_call_1 Song01_616C
	snd_env $72
	note NOISE_7, 8
	snd_env $71
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $72
	note NOISE_7, 4
	snd_env $71
	note NOISE_14, 4
	note NOISE_14, 4
	snd_vol_4
	note NOISE_14, 4
	snd_env $72
	note NOISE_7, 8
	snd_ret

Song01_61BA:
	snd_call_1 Song01_61C7
	snd_env $71
	note NOISE_14
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_env $72
	note NOISE_7
	snd_ret

Song01_61C7:
	snd_length_4
	snd_duty12_env $71
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_env $72
	note NOISE_7
	snd_ret

Song01_61D1:
	snd_call_1 Song01_6214
	snd_call_1 Song01_61FE
	snd_call_3 Song01_61DA

Song01_61DA:
	snd_call_1 Song01_61C7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_env $72
	note NOISE_7
	snd_duty_env_len $12, $43, $48
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_duty12_env $72
	note NOISE_7
	snd_duty12_env $71
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	snd_duty12_env $72
	note NOISE_7
	snd_duty12_env $71
	note NOISE_14
	snd_ret_length_off

Song01_61FE:
	snd_call_1 Song01_61BA
	snd_length_8
	note NOISE_7
	snd_length_4
	snd_duty12_env $71
	note NOISE_14
	snd_duty12_env $72
	note NOISE_7
	note NOISE_7
	snd_duty12_env $71
	note NOISE_14
	snd_duty12_env $72
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_ret_length_off

Song01_6214:
	snd_call_1 Song01_61BA
	snd_duty12_env $71
	note NOISE_14
	snd_vol_5
	note NOISE_2
	snd_vol_4
	note NOISE_2
	snd_duty12_env $72
	note NOISE_7
	snd_duty12_env $71
	note NOISE_14
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_duty12_env $72
	note NOISE_7
	snd_duty12_env $41
	note NOISE_2
	snd_ret_length_off

Song01_622E:
	snd_duty12_env $71
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 4
	snd_duty12_env $71
	note NOISE_14, 4
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 4
	snd_duty12_env $71
	note NOISE_14, 12
	snd_length_4
	snd_duty12_env $72
	note NOISE_7
	snd_duty12_env $71
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_length_8
	snd_duty12_env $72
	note NOISE_7
	snd_ret_length_off

Song02_Ch1:
	snd_duty50_env $81
	rest 4
	snd_length_2
	note A_3
	note C_4
	snd_length_4
	note E_4
	note A_4
	note G_4
	note D_4
	note B_3
	note E_4
	snd_duty12_env $71
	note F_3
	note A_3
	note C_4
	note A_3
	note F_3
	note A_3
	note C_4
	note E_4
	snd_length_off

Song02_626B:
	snd_duty25_env $71
	note C_4, 4
	snd_length_4
	note C_4
	snd_vol_8
	note E_4
	snd_vol_5
	note C_4
	note B_3
	snd_vol_8
	note E_4
	snd_vol_5
	note B_3
	snd_length_8
	snd_env $72
	note A_3
	snd_length_4
	snd_env $71
	note A_3
	snd_vol_8
	note E_4
	snd_vol_5
	note A_3
	note B_3
	note C_4
	note D_4
	note B_3
	snd_duty25_env $71
	note C_4
	note C_4
	snd_vol_8
	note E_4
	snd_vol_5
	note C_4
	note B_3
	snd_vol_8
	note E_4
	snd_vol_5
	note B_3
	snd_length_8
	snd_env $72
	note A_3
	snd_length_4
	snd_env $71
	note A_3
	snd_vol_8
	note E_4
	snd_vol_5
	note A_3
	note B_3
	note C_4
	note D_4
	note B_3
	snd_duty25_env $71
	note C_4
	note C_4
	snd_vol_8
	note E_4
	snd_vol_5
	note C_4
	note B_3
	snd_vol_8
	note E_4
	snd_vol_5
	note B_3
	snd_length_8
	snd_env $72
	note A_3
	snd_length_4
	snd_env $71
	note A_3
	snd_vol_8
	note E_4
	snd_vol_5
	note A_3
	note B_3
	note C_4
	note D_4
	snd_length_off
	note B_3, 4
	snd_duty12_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note E_4, 2
	note E_4, 2
	note E_4, 4
	note E_4, 4
	note D_4, 2
	snd_env $82
	note E_4, 18
	snd_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note G#3, 2
	note G#3, 2
	note G#3, 4
	note G#3, 4
	note A_3, 2
	snd_env $82
	note B_3, 18
	snd_duty12_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note E_4, 2
	note E_4, 2
	note E_4, 4
	note E_4, 4
	note D_4, 2
	snd_env $82
	note E_4, 18
	snd_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note G#3, 2
	note G#3, 2
	note G#3, 4
	note G#3, 4
	note A_3, 2
	snd_env $82
	note B_3, 18
	snd_duty25_env $71
	note C_4, 4
	snd_length_4
	note C_4
	snd_vol_8
	note E_4
	snd_vol_5
	note C_4
	note B_3
	snd_vol_8
	note E_4
	snd_vol_5
	note B_3
	snd_length_8
	snd_env $72
	note A_3
	snd_length_4
	snd_env $71
	note A_3
	snd_vol_8
	note E_4
	snd_vol_5
	note A_3
	note B_3
	note C_4
	note D_4
	note B_3
	snd_duty25_env $71
	note C_4
	note C_4
	snd_vol_8
	note E_4
	snd_vol_5
	note C_4
	note B_3
	snd_vol_8
	note E_4
	snd_vol_5
	note B_3
	snd_length_8
	snd_env $72
	note A_3
	snd_length_4
	snd_env $71
	note A_3
	snd_vol_8
	note E_4
	snd_vol_5
	note A_3
	note B_3
	note C_4
	note D_4
	snd_length_off
	note B_3, 4
	snd_duty12_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note E_4, 2
	note E_4, 2
	note E_4, 4
	note E_4, 4
	note D_4, 2
	snd_env $82
	note E_4, 18
	snd_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note G#3, 2
	note G#3, 2
	note G#3, 4
	note G#3, 4
	note A_3, 2
	snd_env $82
	note B_3, 18
	snd_duty12_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note E_4, 2
	note E_4, 2
	note E_4, 4
	note E_4, 4
	note D_4, 2
	snd_env $82
	note E_4, 18
	snd_env $81
	note A_3, 2
	note A_3, 2
	note A_3, 4
	note B_3, 8
	note C_4, 2
	note C_4, 2
	note C_4, 4
	note D_4, 8
	note G#3, 2
	note G#3, 2
	note G#3, 4
	note G#3, 4
	note A_3, 2
	snd_env $82
	note B_3, 18
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note C_4, 8
	note A_3, 12
	note A_3, 8
	note A_3, 4
	snd_length_8
	note D_4
	note G_3
	note A_3
	snd_length_4
	note A_3
	note A_3
	snd_length_off
	note C_4, 8
	note A_3, 8
	snd_duty12_env $81
	note G_2, 4
	snd_length_2
	note D_2
	snd_env $42
	note G_2
	snd_env $81
	note E_2
	snd_env $42
	note D_2
	snd_env $81
	note G_2
	snd_env $42
	note E_2
	snd_env $81
	note E_2
	snd_env $42
	note G_2
	snd_env $81
	note G_2
	snd_env $42
	note G_2
	snd_env $81
	note A_2
	snd_env $42
	note G_2
	snd_env $81
	note C_3
	snd_env $42
	note A_2
	snd_length_off
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note C_4, 8
	note A_3, 12
	note A_3, 8
	note A_3, 4
	snd_length_8
	note D_4
	note G_3
	note A_3
	snd_length_4
	note A_3
	note A_3
	snd_length_off
	note C_4, 8
	note A_3, 8
	snd_duty12_env $81
	note A_2, 4
	snd_length_2
	note G_2
	snd_env $42
	note A_2
	snd_env $81
	note A_2
	snd_env $42
	note G_2
	snd_env $81
	note C_3
	snd_env $42
	note A_2
	snd_env $81
	note A_2
	snd_env $42
	note C_3
	snd_env $81
	note C_3
	snd_env $42
	note A_2
	snd_env $81
	note D_3
	snd_env $42
	note C_3
	snd_env $81
	note E_3
	snd_env $42
	snd_length_off
	note D_3, 2
	snd_transpose_12
	snd_jump Song02_626B

Song02_Ch3:
	rest 1
	snd_transpose_12
	snd_vibrato_delay 2, 0, 1, 1
	snd_wave 2
	snd_duty75_len48
	note A_2, 15
	note G_2, 16
	snd_length_4
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32

Song02_64BE:
	note A_2
	snd_repeat_note A_2, 39
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note A_2
	snd_repeat_note A_2, 23
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note F_2
	snd_duty75_len48
	note F_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_length_off
	snd_duty75_len32
	note A_2, 8
	note A_2, 4
	note A_2, 4
	note C_3, 8
	note A_2, 12
	note A_2, 8
	note A_2, 4
	snd_length_8
	note D_3
	note G_2
	note A_2
	snd_length_4
	note A_2
	note A_2
	snd_length_8
	note C_3
	note A_2
	snd_length_4
	snd_duty75_len32
	note G_2
	note D_2
	note E_2
	note G_2
	note E_2
	note G_2
	note A_2
	note C_3
	snd_length_off
	snd_duty75_len32
	note A_2, 8
	note A_2, 4
	note A_2, 4
	note C_3, 8
	note A_2, 12
	note A_2, 8
	note A_2, 4
	snd_length_8
	note D_3
	note G_2
	note A_2
	snd_length_4
	note A_2
	note A_2
	snd_length_8
	note C_3
	note A_2
	snd_length_4
	snd_duty75_len32
	note A_2
	note G_2
	note A_2
	note C_3
	note A_2
	note C_3
	note D_3
	note E_3
	snd_jump Song02_64BE

Song02_Ch4:
	snd_duty12_env $71
	note NOISE_14, 4
	snd_vol_6
	snd_length_2
	note NOISE_7
	note NOISE_7
	snd_length_4
	note NOISE_7
	note NOISE_7
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_5
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2

Song02_6631:
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_14
	snd_vol_4
	note NOISE_1
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_14
	snd_vol_4
	note NOISE_1
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_14
	snd_vol_4
	note NOISE_1
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_7
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_length_2
	snd_vol_6
	note NOISE_7
	note NOISE_7
	snd_length_4
	note NOISE_7
	snd_call_4 Song02_6742
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_14
	snd_vol_4
	note NOISE_1
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_14
	snd_vol_4
	note NOISE_1
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_7
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_length_2
	snd_vol_6
	note NOISE_7
	note NOISE_7
	snd_length_4
	note NOISE_7
	snd_call_4 Song02_6742
	snd_duty12_env $71
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_3
	note NOISE_14
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_duty12_env $71
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_duty12_env $71
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_3
	note NOISE_14
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_duty12_env $71
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_jump Song02_6631

Song02_6742:
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_3
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_3
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_3
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_3
	snd_ret

Song03_Ch1:
	snd_call_2 Song03_67FE
	snd_call_2 Song03_67D4
	snd_call_1 Song03_67FE
	snd_call_3 Song03_679D
	snd_call_1 Song03_67A0
	snd_duty50_env $81
	snd_call_1 Song03_677D
	note A_4, 4
	note B_4, 4
	snd_jump_back Song03_Ch1

Song03_677D:
	snd_length_4
	note F_3
	note E_3
	note F_3
	note G_3
	note A_3
	note G_3
	note A_3
	note B_3
	note C_4
	note B_3
	note C_4
	note D_4
	note E_4
	note D_4
	note E_4
	note F_4
	note G#3
	note F#3
	note G#3
	note A_3
	note B_3
	note A_3
	note B_3
	note C#4
	note D_4
	note C#4
	note D_4
	note E_4
	note F#4
	note G#4
	snd_ret_length_off

Song03_679D:
	snd_call_2 Song03_67C7

Song03_67A0:
	snd_duty12_env $61
	note B_3, 4
	snd_length_2
	note B_3
	snd_vol_1
	note B_3
	snd_vol_alt $36
	note D_4
	note B_3
	note D_4
	note D_4
	note C#4
	note D_4
	note C#4
	note C#4
	note A_3
	note C#4
	note A_3
	note A_3
	note F#3
	note A_3
	note F#3
	note F#3
	note B_3
	note F#3
	note B_3
	note B_3
	note A_3
	note B_3
	note A_3
	note A_3
	note E_3
	note A_3
	note E_3
	note E_3
	snd_ret_reset

Song03_67C7:
	snd_duty25_env $91
	note B_3, 4
	snd_length_8
	note D_4
	note E_4
	snd_length_4
	snd_vol_6
	note B_4
	note D_5
	note E_5
	snd_ret_length_off

Song03_67D4:
	snd_call_1 Song03_67F3
	snd_duty25_env $82
	note E_3, 8
	note E_3, 4
	note G_3, 8
	note E_3, 8
	note G_3, 8
	snd_call_1 Song03_67F3
	snd_duty25_env $82
	note G_3, 8
	note G_3, 4
	note A_3, 8
	note C_4, 8
	note D_4, 8
	snd_ret

Song03_67F3:
	snd_length_4
	snd_duty50_env $81
	note C_4
	note G_3
	note A_3
	note E_3
	note G_3
	snd_length_8
	note D_3
	snd_ret_length_off

Song03_67FE:
	snd_call_1 Song03_684A
	snd_call_1 Song03_683D
	snd_length_4
	snd_duty25_env $91
	note G_2
	note A_2
	note C_3
	note D_3
	note E_3
	note G_3
	note E_3
	snd_length_off
	snd_call_1 Song03_684A
	snd_call_1 Song03_683D
	snd_length_4
	snd_duty25_env $91
	note G_2
	note A_2
	note C_3
	note D_3
	note E_3
	note G_3
	note A_3
	snd_length_off
	snd_duty25_env $91
	note A_3, 8
	note A_3, 12
	snd_duty25_env $82
	note C_4, 8
	note B_3, 12
	snd_duty25_env $41
	note B_3, 4
	note B_3, 4
	snd_vol_6
	note B_3, 4
	note B_3, 4
	snd_vol_8
	note B_3, 4
	note B_3, 4
	snd_ret

Song03_683D:
	snd_duty25_env $91
	note A_3, 8
	note A_3, 12
	snd_duty25_env $82
	note C_4, 8
	note G_3, 8
	snd_ret

Song03_684A:
	snd_duty25_env $91
	note A_3, 8
	note A_3, 12
	snd_duty25_env $82
	note C_4, 8
	note G_3, 12
	snd_duty25_env $91
	note G_3, 12
	snd_duty25_env $82
	note C_4, 12
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_685F:
	snd_call_1 Orphan_687B
	snd_duty25_env $82
	note B_2, 8
	note B_2, 4
	snd_length_8
	note D_3
	note B_2
	note D_3
	snd_length_off
	snd_call_1 Orphan_687B
	snd_duty25_env $82
	note D_3, 8
	note D_3, 4
	snd_length_8
	note E_3
	note G_3
	note A_3
	snd_ret_length_off

Orphan_687B:
	snd_duty50_env $52
	rest 3
	snd_length_4
	note C_4
	note G_3
	note A_3
	note E_3
	note G_3
	snd_length_off
	note D_3, 5
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_6889:
	snd_call_2 Orphan_68A4
	snd_duty25_env $91
	note F_3, 8
	note F_3, 12
	snd_duty25_env $82
	note A_3, 8
	note G#3, 12
	snd_length_4
	snd_duty25_env $41
	note G#3
	note G#3
	snd_vol_6
	note G#3
	note G#3
	snd_vol_8
	note G#3
	note G#3
	snd_ret_length_off

Orphan_68A4:
	snd_duty25_env $91
	note E_3, 8
	note E_3, 12
	snd_duty25_env $62
	note G_3, 8
	note D_3, 12
	snd_duty25_env $91
	note D_3, 12
	snd_duty25_env $82
	note G_3, 12
	snd_duty25_env $91
	note E_3, 8
	note E_3, 12
	snd_duty25_env $82
	note G_3, 8
	note D_3, 8
	snd_duty25_env $62
	rest 3
	snd_length_4
	note G_2
	note A_2
	note C_3
	note D_3
	note E_3
	note G_3
	snd_length_1
	note E_3
	snd_ret_length_off

Song03_Ch3:
	snd_wave 2
	snd_transpose_12
	snd_vibrato_delay 2, 0, 1, 2
	snd_length_4
	snd_duty75_len32

Song03_68DC:
	snd_call_2 Song03_6940
	snd_length_off
	snd_call_2 Song03_691E
	snd_length_4
	snd_call_1 Song03_6940
	snd_call_3 Song03_68FB
	snd_call_4 Song03_6914
	snd_call_2 Song03_690F
	snd_call_2 Song03_690A
	snd_call_8 Song03_6970
	snd_call_8 Song03_690F
	snd_jump_back Song03_68DC

Song03_68FB:
	snd_call_4 Song03_6919
	snd_call_4 Song03_690A
	snd_call_4 Song03_6914
	snd_call_2 Song03_690F
	snd_call_1 Song03_690A

Song03_690A:
	snd_duty75_len32
	note A_2
	snd_duty75_len48
	note A_2
	snd_ret

Song03_690F:
	snd_duty75_len32
	note E_2
	snd_duty75_len48
	note E_2
	snd_ret

Song03_6914:
	snd_duty75_len32
	note G_2
	snd_duty75_len48
	note G_2
	snd_ret

Song03_6919:
	snd_duty75_len32
	note B_2
	snd_duty75_len48
	note B_2
	snd_ret

Song03_691E:
	snd_duty75_len16
	note A_2, 12
	note A_2, 4
	note A_2, 12
	note E_2, 8
	note E_2, 4
	note G_2, 8
	note E_2, 8
	note G_2, 8
	note F_2, 12
	note F_2, 4
	note F_2, 12
	note G_2, 8
	note G_2, 4
	note A_2, 8
	note C_3, 8
	note D_3, 8
	snd_ret

Song03_6940:
	snd_call_1 Song03_695C
	note E_3
	snd_call_1 Song03_695C
	note A_3
	snd_call_3 Song03_6970
	snd_duty75_len32
	note D_2
	snd_length_off
	snd_duty75_len16
	note D_2, 12
	snd_length_4
	snd_duty75_len48
	note E_2
	note E_2
	snd_duty75_len32
	note E_2
	note E_2
	snd_duty75_len16
	note E_2
	note E_2
	snd_ret

Song03_695C:
	snd_call 12, Song03_690A
	snd_duty75_len32
	note A_2
	snd_duty75_len48
	note G_2
	snd_duty75_len32
	note A_2
	snd_duty75_len48
	note C_3
	snd_duty75_len32
	note D_3
	snd_duty75_len48
	note E_3
	snd_duty75_len32
	note G_3
	snd_duty75_len48
	snd_ret

Song03_6970:
	snd_duty75_len32
	note D_2
	snd_duty75_len48
	note D_2
	snd_ret

Song03_Ch4:
	snd_call_2 Song03_6984
	snd_call_4 Song03_69A4
	snd_call_1 Song03_6984
	snd_call 36, Song03_69CD
	snd_jump_back Song03_Ch4

Song03_6984:
	snd_call_16 Song03_69CD
	snd_call_1 Song03_69CD
	snd_duty25_env $71
	note NOISE_14, 4
	snd_vol_2
	note NOISE_1, 4
	snd_duty25_env $42
	note NOISE_7, 4
	snd_duty25_env $41
	note NOISE_2, 12
	snd_length_4
	snd_vol_2
	note NOISE_7
	note NOISE_7
	snd_vol_4
	note NOISE_7
	note NOISE_7
	snd_vol_6
	note NOISE_7
	note NOISE_7
	snd_ret_length_off

Song03_69A4:
	snd_length_4
	snd_duty25_env $71
	note NOISE_14
	snd_vol_6
	note NOISE_1
	snd_duty25_env $42
	note NOISE_7
	snd_duty25_env $71
	note NOISE_14
	note NOISE_14
	snd_vol_2
	note NOISE_1
	snd_duty25_env $42
	note NOISE_7
	snd_duty25_env $71
	note NOISE_14
	snd_vol_2
	note NOISE_1
	snd_vol_5
	note NOISE_14
	snd_duty25_env $42
	note NOISE_7
	snd_duty25_env $21
	note NOISE_1
	snd_vol_5
	note NOISE_14
	snd_vol_2
	note NOISE_1
	snd_duty25_env $42
	note NOISE_7
	snd_duty25_env $21
	snd_ret_length_off

Song03_69CD:
	snd_length_4
	snd_duty25_env $71
	note NOISE_14
	snd_vol_2
	note NOISE_1
	snd_duty25_env $42
	note NOISE_7
	snd_duty25_env $41
	note NOISE_2
	snd_ret_length_off

Song05_Ch1:
	snd_vibrato_delay 2, 1, 2, 4
	snd_duty12_env $91
	snd_vol_alt $59
	snd_length_2
	snd_call 5, Song05_69F8
	snd_vol_alt_off
	snd_length_4

Song05_69EA:
	snd_duty50_env $71
	note D_5
	snd_duty50_env $31
	note D_5
	snd_duty50_env $51
	note D_5
	snd_duty50_env $31
	note D_5
	snd_jump_back Song05_69EA

Song05_69F8:
	note D_4
	note F_3
	note C_4
	note D_4
	note A_3
	note C_4
	note D_4
	note A_3
	rest
	note D_4
	note D_4
	rest
	note C_4
	note D_4
	note A_3
	note C_4
	note D_4
	note A_3
	note C_4
	note D_4
	note A_3
	note C_4
	note F_4
	note A_3
	rest
	note F_4
	note F_4
	rest
	note D_4
	note F_4
	note C_4
	note D_4
	note D_4
	note C_4
	note C_4
	note D_4
	note A_3
	note C_4
	note D_4
	note A_3
	rest
	note D_4
	note D_4
	rest
	note C_4
	note D_4
	note A_3
	note C_4
	note C_4
	note A#3
	note A_3
	note C_4
	note G_3
	note A_3
	note A_3
	note G_3
	rest
	note A_3
	note A_3
	rest
	note G_3
	note A_3
	note F_3
	note G_3
	snd_ret

Song05_Ch2:
	snd_vibrato_delay 2, 1, 2, 4
	snd_duty25_env $05
	note D_2, 128
	note D_2, 128
	rest 128
	snd_length_4

Song05_6A47:
	snd_duty25_env $B1
	note D_2
	snd_duty25_env $72
	note D_2
	snd_duty25_env $B1
	note D_3
	note D_3
	note C_3
	note D_3
	snd_duty25_env $72
	note D_3
	snd_duty25_env $B1
	note D_3
	note D_2
	snd_duty25_env $72
	note D_2
	snd_length_off
	snd_duty25_env $53
	note D_2, 24
	snd_length_4
	snd_duty25_env $B1
	note G_2
	snd_duty25_env $72
	note G_2
	snd_duty25_env $B1
	note G_3
	note G_3
	note F_3
	note G_3
	snd_duty25_env $72
	note G_3
	snd_duty25_env $B1
	note G_3
	note A_2
	note A_3
	snd_duty25_env $72
	note A_3
	snd_duty25_env $B1
	note A_3
	note A_3
	note G_3
	note F_3
	note E_3
	snd_jump_back Song05_6A47

Song05_Ch3:
	snd_wave 3
	snd_duty12_env $40
	snd_vibrato_delay 2, 1, 2, 2
	note D_2, 128
	note D_2, 128
	snd_wave 2
	snd_transpose_12
	snd_duty75_len32
	rest 128

Song05_6A96:
	note D_2, 8
	note D_3, 4
	note D_3, 4
	note C_3, 4
	note D_3, 8
	note D_3, 4
	note D_2, 32
	note G_2, 8
	note G_3, 4
	note G_3, 4
	note F_3, 4
	note G_3, 8
	note G_3, 4
	note A_2, 4
	note A_3, 8
	snd_length_4
	note A_3
	note A_3
	note G_3
	note F_3
	note E_3
	snd_length_off
	snd_jump_back Song05_6A96

Song05_Ch4:
	snd_length_4
	snd_duty12_env $71

Song05_6AC0:
	note $C0
	note NOISE_3
	note NOISE_2
	note NOISE_1
	note $C0
	note NOISE_3
	note NOISE_2
	note $C0
	note $C0
	note NOISE_3
	note NOISE_5
	note NOISE_5
	note $C0
	note NOISE_3
	note NOISE_5
	note NOISE_3
	snd_jump_back Song05_6AC0

Song08_Ch1:
	snd_vibrato_delay 1, 0, 1, 2
	snd_duty12_env $A1
	note D_3, 2
	note D#3, 2

Song08_6ADD:
	snd_call_2 Song08_6B77
	snd_call_1 Song08_6AE5
	snd_jump_back Song08_6ADD

Song08_6AE5:
	snd_duty12_env $86
	note C_3, 12
	snd_length_4
	snd_duty12_env $51
	note C_3
	snd_vol_alt_48
	snd_repeat_note C_3, 5
	snd_reset
	snd_duty12_env $93
	note C_3, 12
	note C_3, 8
	note C_3, 8
	snd_duty12_env $86
	note D_3, 12
	snd_length_4
	snd_duty12_env $51
	note D_3
	snd_vol_alt_48
	snd_repeat_note D_3, 5
	snd_reset
	snd_duty12_env $83
	note D_3, 12
	note D_3, 12
	snd_duty12_env $91
	note D_3, 2
	note D#3, 2
	snd_ret

Song08_Ch2:
	snd_vibrato_delay 1, 0, 1, 2
	snd_duty25_env $91
	note A_2, 2
	note A#2, 2

Song08_6B1F:
	note B_2, 9
	snd_duty25_env $65
	snd_pan_right
	snd_length_4
	snd_call_1 Song08_6B3B
	note A_2
	note B_2
	note E_3
	snd_call_1 Song08_6B3B
	snd_pan_both
	snd_length_off
	note A_2, 3
	snd_transpose_add -5
	snd_call_1 Song08_6AE5
	snd_transpose_add 5
	snd_jump_back Song08_6B1F

Song08_6B3B:
	note E_3
	note D_3
	note B_2
	note D_3
	note D_3
	note B_2
	note A_2
	note B_2
	note B_2
	note A_2
	note G_2
	note E_2
	note G_2
	snd_ret

Song08_Ch3:
	snd_wave 2
	snd_duty75_len32
	snd_transpose_12
	snd_vibrato_delay 2, 1, 2, 3
	note D_3, 2
	note D#3, 2

Song08_6B56:
	snd_call_2 Song08_6B77
	snd_length_4
	snd_call_3 Song08_6B72
	note C_3
	note C_3
	note B_2
	note C_3
	snd_call_3 Song08_6B6D
	note D_3
	note C_3
	note A_2
	snd_length_2
	note D_3
	note D#3
	snd_length_off
	snd_jump_back Song08_6B56

Song08_6B6D:
	note D_3
	note D_3
	note C_3
	note A_2
	snd_ret

Song08_6B72:
	note C_3
	note C_3
	note B_2
	note G_2
	snd_ret

Song08_6B77:
	snd_length_4
	note E_3
	snd_call_1 Song08_6B3B
	note A_2
	note B_2
	snd_ret_length_off

Song08_Ch4:
	snd_duty12_env $A1
	snd_vol_7
	note NOISE_9, 2
	note NOISE_9, 2

Song08_6B86:
	snd_call_3 Song08_6BAE
	snd_call_1 Song08_6BA4
	snd_call_3 Song08_6BAE
	snd_call_1 Song08_6BA4
	snd_call 7, Song08_6BAE
	snd_length_4
	snd_vol_9
	note NOISE_15
	note NOISE_9
	snd_length_2
	snd_vol_8
	note NOISE_9
	snd_vol_4
	note NOISE_9
	snd_vol_7
	note NOISE_9
	note NOISE_9
	snd_jump_back Song08_6B86

Song08_6BA4:
	snd_length_4
	snd_vol_9
	note NOISE_15
	note NOISE_9
	snd_length_2
	snd_vol_alt_48
	snd_repeat_note NOISE_9, 4
	snd_ret_reset

Song08_6BAE:
	snd_length_4
	snd_vol_9
	note NOISE_15
	note NOISE_15
	snd_vol_8
	note NOISE_9
	snd_vol_4
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_vol_1
	note NOISE_9
	snd_ret_length_off

Song04_Ch1:
	snd_call_2 Song04_6C76

Song04_6BBE:
	snd_call_1 Song04_6C10
	snd_call_2 Song04_6C76
	snd_call_1 Song04_6C10
	snd_duty25_env $91
	note D#3, 4
	note D#3, 4
	note D#3, 4
	snd_env $92
	note D_3, 8
	snd_env $71
	note D_3, 4
	snd_env $91
	note D_3, 8
	snd_call_2 Song04_6C36
	snd_call_2 Song04_6BE3
	snd_jump_back Song04_6BBE

Song04_6BE3:
	snd_length_4
	snd_duty25_env $91
	note G_3
	note G_3
	note G_3
	snd_length_8
	snd_env $92
	note E_3
	snd_call_1 Song04_6C05
	note B_3
	snd_length_off
	note D_4, 12
	snd_length_4
	snd_duty25_env $91
	note G_3
	note G_3
	note G_3
	snd_length_8
	snd_env $92
	note D_3
	snd_call_1 Song04_6C05
	snd_length_off
	note E_3, 16
	snd_ret

Song04_6C05:
	snd_length_4
	snd_duty50_env $A1
	note D_3
	note E_3
	note D_3
	note G_3
	note E_3
	note A_3
	note G_3
	snd_ret

Song04_6C10:
	snd_call_1 Song04_6C60
	snd_env $91
	note D_3, 8
	snd_call_1 Song04_6C60
	snd_vol_9
	note D_3, 8
	snd_call_2 Song04_6C36
	snd_duty25_env $91
	note D#3, 4
	note D#3, 4
	note D#3, 4
	snd_env $92

Song04_6C2A:
	note D_3, 8
	snd_env $71
	note D_3, 4
	snd_vol_9
	note D_3, 8
	snd_call_1 Song04_6C36

Song04_6C36:
	snd_env $71
	note D_3, 4
	note D_3, 4
	snd_vol_9
	note D_3, 8
	snd_ret

Song04_6C40:
	snd_duty25_env $91
	note G_3, 4
	note G_3, 4
	note G_3, 4
	snd_env $92
	note A_3, 8
	snd_env $71
	note A_3, 4
	snd_vol_9
	note A_3, 8

Song04_6C53:
	snd_duty25_env $91
	note G_3, 4
	note G_3, 4
	note G_3, 3
	snd_env $92
	rest 1
	snd_ret

Song04_6C60:
	snd_call_1 Song04_6C40
	note E_3, 8
	snd_env $71
	note E_3, 4
	snd_vol_9
	note E_3, 8
	snd_call_1 Song04_6C40
	note D_3, 8
	snd_env $71
	note D_3, 4
	snd_ret

Song04_6C76:
	snd_call_1 Song04_6C53
	note E_3, 8
	snd_env $71
	note E_3, 4
	snd_vol_9
	note E_3, 8
	snd_call_2 Song04_6C8A
	snd_call_1 Song04_6C53
	snd_jump_back Song04_6C2A

Song04_6C8A:
	snd_env $71
	note E_3, 4
	note E_3, 4
	snd_vol_9
	note E_3, 8
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_6C94:
	snd_call_1 Orphan_6CAC
	note B_2, 8
	snd_call_1 Orphan_6CB7
	note B_3
	snd_length_off
	note D_4, 7
	snd_call_1 Orphan_6CAC
	note A_2, 8
	snd_call_1 Orphan_6CB7
	snd_length_off
	note E_3, 11
	snd_ret

Orphan_6CAC:
	snd_duty25_env $91
	note D_3, 4
	note D_3, 4
	note D_3, 4
	snd_env $92
	snd_ret

Orphan_6CB7:
	snd_duty50_env $63
	rest 5
	snd_length_4
	note D_3
	note E_3
	note D_3
	note G_3
	note E_3
	note A_3
	note G_3
	snd_ret

Song04_Ch3:
	snd_transpose_12
	snd_vibrato_delay 2, 0, 1, 1
	snd_wave 2
	snd_duty75_len32
	snd_call_2 Song04_6D85

Song04_6CD0:
	snd_call_1 Song04_6D00
	snd_call_2 Song04_6D85
	snd_call_1 Song04_6D00
	snd_duty75_len32
	note D#2, 4
	note D#2, 4
	note D#2, 4
	snd_duty_env_len $80, $40, $00
	note D_2, 6
	rest 2
	snd_duty75_len32
	note D_2, 4
	snd_call 5, Song04_6D3E
	snd_call_2 Song04_6D85
	snd_jump_back Song04_6CD0

Song04_6CF4:
	snd_duty75_len16
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_env_len $9F, $43, $18
	snd_ret

Song04_6D00:
	snd_call_1 Song04_6D45
	snd_call_1 Song04_6CF4
	note D_2, 6
	rest 2
	snd_duty75_len32
	note D_2, 4
	snd_duty75_len16
	note D_2, 8
	snd_call_1 Song04_6D45
	snd_duty75_len32
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_env_len $E0, $40, $00
	note D_2, 6
	rest 2
	snd_duty75_len32
	note D_2, 4
	snd_call 5, Song04_6D3E
	snd_duty75_len32
	note D#2, 4
	note D#2, 4
	note D#2, 4

Song04_6D30:
	snd_duty_env_len $80, $40, $00
	note D_2, 6
	rest 2
	snd_duty75_len32
	note D_2, 4
	snd_call_4 Song04_6D3E

Song04_6D3E:
	snd_duty75_len32
	note D_2, 4
	snd_duty75_len48
	note D_2, 4
	snd_ret

Song04_6D45:
	snd_duty75_len16
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_env_len $9F, $43, $18
	note A_2, 6
	rest 2
	snd_duty75_len32
	note A_2, 4
	snd_duty75_len16
	note A_2, 8
	snd_duty75_len16
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_env_len $9F, $43, $18
	note E_2, 6
	rest 2
	snd_duty75_len32
	note E_2, 4
	snd_duty75_len16
	note E_2, 8
	snd_duty75_len16
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_env_len $9F, $43, $18
	note A_2, 6
	rest 2
	snd_duty75_len32
	note A_2, 4
	snd_duty75_len16
	note A_2, 8
	snd_ret

Song04_6D85:
	snd_duty75_len32
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_env_len $E0, $40, $00
	note E_2, 6
	rest 2
	snd_duty75_len32
	note E_2, 4
	snd_call 5, Song04_6DA4
	snd_duty75_len32
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_jump_back Song04_6D30

Song04_6DA4:
	snd_duty75_len32
	note E_2, 4
	snd_duty75_len48
	note E_2, 4
	snd_ret

Song04_Ch4:
	snd_call_4 Song04_6DD3
	snd_call 7, Song04_6DBE
	snd_call_6 Song04_6DD3
	snd_call 7, Song04_6DBE
	snd_call_3 Song04_6DD3
	snd_jump_back Song04_Ch4

Song04_6DBE:
	snd_duty12_env $72
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $52
	note NOISE_7, 4
	snd_env $72
	note NOISE_14, 8
	note NOISE_14, 4
	snd_env $52
	note NOISE_7, 8
	snd_ret

Song04_6DD3:
	snd_duty12_env $52
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_14, 8
	note NOISE_14, 4
	snd_env $52
	note NOISE_7, 8
	snd_duty12_env $72
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $52
	note NOISE_7, 8
	snd_duty12_env $72
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $52
	note NOISE_7, 8
	snd_ret

Song07_Ch1:
	snd_call_2 Song07_702E
	snd_call_2 Song07_6F31
	snd_duty50_env $72
	snd_call_2 Song07_6EF1
	snd_length_4
	rest
	snd_duty50_env $71
	note G_5
	snd_env $42
	note G_5
	snd_env $71
	note G_5
	snd_env $51
	snd_call_1 Song07_6ED4
	note D_5
	snd_duty50_env $42
	note D_5
	snd_env $71
	note A#4
	snd_env $42
	note A#4
	rest
	snd_env $71
	note G_5
	snd_env $42
	note G_5
	snd_env $71
	note G_5
	snd_call_1 Song07_6ED4
	note F_5
	snd_duty50_env $42
	note F_5
	note F_5
	snd_env $14
	note F_5
	snd_call_1 Song07_6EBC
	note G_3
	snd_vol_6
	note G_3
	snd_env $43
	note G_3
	snd_call_1 Song07_6EBC
	snd_env $62
	note F_2
	snd_length_8
	snd_env $43
	note F_2
	snd_length_4
	snd_call_1 Song07_6EBC
	note G_3
	snd_env $62
	note G_3
	snd_env $43
	note G_3
	snd_env $91
	note C_3
	note C_3
	note A#2
	note G_2
	note A#2
	note G_2
	snd_env $43
	note G_2
	snd_env $91
	note C_2
	snd_env $53
	note C_2
	snd_env $91
	note C_2
	note D#2
	note C_2
	snd_length_off
	snd_duty12_env $3F
	snd_slide 1, 1, 11, 4, 0
	note D#4, 16
	snd_duty12_env $81
	rest 4
	snd_transpose2 12
	snd_call_1 Song07_6EA4
	rest 4
	snd_transpose2 11
	snd_call_1 Song07_6EA4
	rest 4
	snd_transpose2 16
	snd_call_1 Song07_6EA4
	rest 4
	snd_transpose2 14
	snd_call_1 Song07_6EA4
	rest 4
	snd_transpose2 19
	snd_call_1 Song07_6EA4
	rest 4
	snd_transpose2 12
	snd_call_1 Song07_6EA4
	snd_transpose2 0
	snd_call_1 Song07_6F01
	snd_jump_back Song07_Ch1

Song07_6EA4:
	snd_vol_7
	note D#3, 2
	note D#3, 2
	note D#3, 4
	snd_vol_5
	note D#3, 4
	snd_vol_7
	note D#3, 2
	note D#3, 2
	note D#3, 4
	snd_vol_5
	note D#3, 4
	snd_vol_3
	note D#3, 4
	snd_ret

Song07_6EBC:
	snd_env $91
	note C_3
	note C_3
	note A#2
	note G_2
	note A#2
	note G_2
	snd_duty50_env $53
	note G_2
	snd_env $91
	note C_2
	snd_env $53
	note C_2
	snd_env $91
	note C_2
	note D#2
	note C_2
	note F_2
	snd_ret

Song07_6ED4:
	snd_length_2
	note G_5
	snd_vol_alt $52
	note G_5
	note F_5
	note G_5
	note D#5
	note F_5
	snd_vol_alt_off
	snd_length_4
	snd_duty50_env $42
	note D#5
	snd_duty50_env $71
	note C_5
	snd_duty50_env $42
	note C_5
	snd_duty50_env $71
	note D#5
	snd_duty50_env $42
	note D#5
	snd_duty50_env $71
	snd_ret

Song07_6EF1:
	snd_call_4 Song07_6F28
	snd_transpose_add -4
	snd_call_2 Song07_6F28
	snd_transpose_add 2
	snd_call_2 Song07_6F28
	snd_transpose_add 2
	snd_ret

Song07_6F01:
	snd_duty12_env $71
	note C_4, 4
	snd_length_2
	note D_4
	snd_vol_4
	note C_4
	snd_vol_alt $47
	note D#4
	note D_4
	note D_4
	note D#4
	note D#4
	note D_4
	note F_4
	note D#4
	note D#4
	note F_4
	note F_4
	note D#4
	note G_4
	note F_4
	note F_4
	note G_4
	note G_4
	note F_4
	note G#4
	note G_4
	note G_4
	note G#4
	note G#4
	note G_4
	note A#4
	note G#4
	note G_4
	note A#4
	snd_ret_reset

Song07_6F28:
	snd_duty50_env $71
	note G_4, 4
	snd_duty50_env $42
	note G_4, 4
	snd_ret

Song07_6F31:
	snd_length_4
	snd_duty12_env $81
	note C_4
	note C_4
	note D#4
	snd_call_1 Song07_6FE0
	snd_vol_2
	note A#3, 4
	snd_vol_4
	note A#3, 6
	snd_vol_8
	note F_3, 4
	snd_vol_alt_48
	snd_length_2
	note F_3
	note F_3
	note G_3
	note F_3
	note F_3
	note G_3
	note G_3
	note F_3
	snd_vol_5
	note A#3
	snd_length_off
	snd_vol_2
	note G_3, 4
	note A#3, 6
	snd_vol_8
	note D#4, 4
	snd_call_1 Song07_6FE0
	note A#3, 4
	snd_vol_4
	note A#3, 6
	snd_vol_8
	note F_3, 4
	note F_3, 2
	snd_vol_4
	note F_3, 2
	snd_vol_8
	note G_3, 2
	snd_vol_4
	note F_3, 2
	snd_duty12_env $91
	note D#4, 4
	note D#4, 4
	snd_duty25_env $81
	note F_3, 4
	snd_call_1 Song07_6FED
	snd_duty25_env $81
	snd_length_2
	snd_vol_alt_48
	note G_3
	note F_3
	note A#3
	note G_3
	note G_3
	note A#3
	snd_reset
	snd_duty12_env $92
	snd_vibrato_delay 2, 1, 3, 5
	note D#4, 8
	snd_vibrato_off
	snd_duty50_env $81
	note D#5, 4
	snd_vol_alt_48
	snd_length_2
	note D_5
	note D#5
	note A#4
	note D_5
	note G_3
	note A#4
	note A#3
	note G_3
	note F_3
	note A#3
	snd_reset
	snd_duty25_env $92
	snd_vibrato_delay 2, 1, 3, 5
	note A#3, 8
	snd_vibrato_off
	snd_duty50_env $81
	note F_4, 4
	snd_vol_alt_48
	snd_length_2
	note G_4
	note F_4
	note A#4
	note G_4
	note G_3
	note A#4
	note A#3
	note G_3
	note G_3
	note A#3
	snd_reset
	snd_duty25_env $92
	snd_vibrato_delay 2, 1, 3, 5
	note D#4, 8
	snd_vibrato_off
	snd_duty50_env $81
	note D#5, 4
	snd_vol_alt_48
	snd_length_2
	note D_5
	note D#5
	note A#4
	note D_5
	snd_reset
	snd_duty12_env $92
	snd_vibrato_delay 2, 1, 3, 5
	note G#3, 8
	note G#3, 8
	note A#3, 16
	snd_vibrato_off
	snd_ret

Song07_6FE0:
	snd_length_2
	snd_vol_alt_48
	note D#4
	note D#4
	note D_4
	note D#4
	note D_4
	note D_4
	note A#3
	note D_4
	note A#3
	snd_length_off
	snd_ret

Song07_6FED:
	snd_call_1 Song07_701A
	snd_duty25_env $81
	note F_3, 4
	snd_length_2
	snd_vol_alt_48
	note G_3
	note F_3
	note A#3
	note G_3
	note F_3
	note A#3
	snd_reset
	snd_duty12_env $93
	snd_vibrato_delay 2, 1, 3, 5
	note A#3, 16
	snd_vibrato_off
	snd_duty25_env $81
	note F_3, 4
	snd_call_1 Song07_701A
	snd_duty12_env $81
	note F_3, 4
	note G#3, 8
	note G#3, 8
	note A#3, 16
	snd_vibrato_off
	snd_ret

Song07_701A:
	snd_vol_alt_48
	snd_length_2
	note G_3
	note F_3
	note A#3
	note G_3
	note G_3
	note A#3
	snd_reset
	snd_duty12_env $93
	snd_vibrato_delay 2, 1, 3, 5
	note D#4, 16
	snd_vibrato_off
	snd_ret

Song07_702E:
	snd_call_1 Song07_7054
	note F_4
	snd_length_off
	snd_call_1 Song07_706A
	snd_transpose2 4
	snd_call_1 Song07_7054
	snd_transpose2 0
	note F_4
	snd_length_off

Song07_703F:
	snd_duty12_env $81
	note A#3, 4
	snd_length_2
	snd_vol_alt_48
	note G#4
	note A#3
	note A#3
	note G#4
	note G_4
	note A#3
	note A#3
	note G_4
	note F_4
	snd_length_4
	note A#3
	snd_vol_alt_off
	snd_length_2
	note F_4
	snd_ret_length_off

Song07_7054:
	snd_length_4
	snd_duty25_env $81
	note D#4
	note D#4
	snd_env $42
	note D#4
	snd_env $81
	note D#4
	note D#4
	snd_env $42
	note D#4
	snd_env $81
	note D#4
	snd_length_8
	snd_env $82
	snd_ret

Song07_706A:
	snd_duty12_env $81
	note A#3, 4
	snd_length_2
	note D_4
	snd_vol_2
	note A#3
	snd_vol_alt_48
	note A#3
	note D_4
	note D#4
	note A#3
	note A#3
	note D#4
	note F_4
	snd_length_4
	note A#3
	snd_reset
	note F_4, 2
	snd_ret

Song07_Ch2:
	snd_call_2 Song07_7128
	snd_call_1 Song07_71DF
	snd_call_2 Song07_719E
	snd_call_1 Song07_71DF
	snd_call_2 Song07_719E
	snd_duty50_env $81
	snd_call_2 Song07_718A
	snd_call_2 Song07_7165
	rest 5
	snd_length_4
	snd_pan_left
	snd_duty50_env $52
	snd_call_1 Song07_7112
	note G_3
	snd_env $32
	note G_3
	note G_3
	snd_env $51
	snd_call_1 Song07_7112
	snd_env $32
	note F_2
	snd_length_off
	note F_2, 3
	snd_pan_both
	snd_duty12_env $81
	snd_length_4
	snd_call 7, Song07_715C
	snd_length_off
	snd_duty12_env $4F
	snd_slide 1, 1, 11, 4, 0
	note A#3, 16
	snd_env $81
	rest 4
	snd_transpose2 9
	snd_call_1 Song07_70FB
	rest 4
	snd_transpose2 7
	snd_call_1 Song07_70FA
	rest 4
	snd_transpose2 12
	snd_call_1 Song07_70FA
	rest 4
	snd_transpose2 11
	snd_call_1 Song07_70FA
	rest 4
	snd_transpose2 16
	snd_call_1 Song07_70FA
	rest 4
	snd_transpose2 9
	snd_call_1 Song07_70FA
	snd_transpose2 0
	snd_transpose_add 12
	snd_call_1 Song07_6F01
	snd_transpose_add -12
	snd_jump_back Song07_Ch2

Song07_70FA:
	snd_vol_8

Song07_70FB:
	note D#3, 2
	note D#3, 2
	note D#3, 4
	snd_vol_4
	note D#3, 4
	snd_vol_8
	note D#3, 2
	note D#3, 2
	note D#3, 4
	snd_vol_4
	note D#3, 4
	snd_vol_2
	note D#3, 4
	snd_ret

Song07_7112:
	note C_3
	note C_3
	note A#2
	note G_2
	note A#2
	note G_2
	snd_env $32
	note G_2
	snd_env $51
	note C_2
	snd_env $32
	note C_2
	snd_env $51
	note C_2
	note D#2
	note C_2
	note F_2
	snd_ret

Song07_7128:
	snd_call_1 Song07_7149
	snd_length_off
	note D_4, 8
	snd_transpose_add 12
	snd_call_1 Song07_706A
	snd_transpose_add -12
	snd_transpose2 3
	snd_call_1 Song07_7149
	snd_transpose2 0
	snd_length_8
	snd_env $42
	note D_4
	snd_length_off
	snd_transpose_add 12
	snd_call_1 Song07_703F
	snd_transpose_add -12
	snd_ret

Song07_7149:
	snd_length_4
	snd_duty25_env $81
	note C_4
	note C_4
	snd_env $42
	note C_4
	snd_env $81
	note C_4
	note C_4
	snd_env $42
	note C_4
	snd_env $81
	note C_4
	snd_ret

Song07_715C:
	snd_vol_8
	note C_4
	snd_vol_6
	note C_4
	snd_vol_4
	note C_4
	snd_vol_6
	note C_4
	snd_ret

Song07_7165:
	snd_duty12_env $81
	note F_3, 4
	snd_length_2
	snd_vol_alt_48
	note G#3
	note F_3
	note C_4
	note G#3
	note D#4
	note C_4
	note G_4
	note D#4
	note D#4
	note G_4
	note C_4
	note D#4
	note D#4
	note C_4
	note G#3
	note D#4
	note C_4
	note G#3
	note D#4
	note C_4
	note C_4
	note D#4
	note A#3
	note C_4
	note D_4
	note A#3
	note F_4
	note D_4
	note D_4
	note F_4
	snd_ret_reset

Song07_718A:
	snd_duty12_env $71
	snd_length_4
	note D#4
	note C_4
	note D#4
	note C_4
	note D#4
	note C_4
	note D#4
	note C_4
	note C_4
	note G#3
	note C_4
	note G#3
	note D_4
	note A#3
	note D_4
	note A#3
	snd_ret_length_off

Song07_719E:
	snd_call_1 Song07_71CB
	snd_duty25_env $81
	note F_2, 4
	snd_vol_alt_48
	snd_length_2
	note G_2
	note F_2
	note A#2
	note G_2
	note F_2
	note A#2
	snd_reset
	snd_duty12_env $93
	snd_vibrato_delay 1, 1, 4, 5
	note F_3, 16
	snd_vibrato_off
	snd_duty25_env $81
	note F_2, 4
	snd_call_1 Song07_71CB
	snd_duty12_env $81
	note F_2, 4
	note D#3, 8
	note D#3, 8
	note F_3, 16
	snd_vibrato_off
	snd_ret

Song07_71CB:
	snd_vol_alt_48
	snd_length_2
	note G_2
	note F_2
	note A#2
	note G_2
	note G_2
	note A#2
	snd_reset
	snd_duty12_env $93
	snd_vibrato_delay 1, 1, 4, 5
	note A#3, 16
	snd_vibrato_off
	snd_ret

Song07_71DF:
	snd_length_4
	snd_duty12_env $81
	note G_3
	note G_3
	snd_vol_4
	note G_3
	snd_vol_2
	note G_3
	snd_vol_alt_48
	snd_repeat_note C_2, 9
	snd_length_2
	snd_vol_alt_48
	note F_2
	note C_2
	note G_2
	note F_2
	note A#2
	note G_2
	snd_length_4
	snd_repeat_note C_2, 12
	snd_vol_8
	note C_2
	snd_duty12_env $91
	note A#3
	note A#3
	snd_duty25_env $81
	note F_2
	snd_ret_length_off

Song07_Ch3:
	snd_wave 2
	snd_vol_4
	snd_transpose_12
	snd_vibrato_delay 1, 0, 1, 1

Song07_720B:
	snd_duty75_len32
	snd_call_4 Song07_7292
	snd_length_4
	snd_call_1 Song07_7285
	snd_call_2 Song07_7268
	snd_call_1 Song07_7285
	snd_call_2 Song07_7268
	snd_call_4 Song07_7259
	snd_duty75_len48
	snd_call_1 Song07_7244
	snd_length 16
	note F_3
	snd_length_4
	snd_call_1 Song07_7244
	snd_length_off
	snd_duty_env_len $10, $40, $80
	snd_slide 1, 1, 11, 4, 0
	note F#2, 16
	snd_duty75_len16
	snd_length_8
	snd_repeat_note G#2, 24
	snd_duty75_len32
	snd_length_4
	snd_repeat_note A#2, 16
	snd_length_off
	snd_jump_back Song07_720B

Song07_7244:
	snd_call_1 Song07_724C
	note F_3
	snd_length 12
	note G_3
	snd_length_4

Song07_724C:
	note C_3
	note C_3
	note A#2
	note G_2
	note A#2
	snd_length_8
	note G_2
	note C_3
	snd_length_4
	note C_3
	note D#3
	note C_3
	snd_ret

Song07_7259:
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	snd_repeat_note G#2, 4
	snd_repeat_note A#2, 4
	snd_ret

Song07_7268:
	note G_2
	note A#2
	note G_2
	snd_repeat_note C_3, 4
	note F_2
	note G_2
	note A#2
	note F_2
	snd_repeat_note G_2, 4
	note F_2
	note G_2
	note A#2
	note G_2
	snd_repeat_note C_3, 4
	note G_2
	snd_repeat_note G#2, 4
	note A#2
	note A#2
	note A#2
	note F_2
	snd_ret

Song07_7285:
	snd_repeat_note C_3, 13
	note F_2
	note G_2
	note A#2
	snd_repeat_note C_3, 13
	note D#3
	note D#3
	note F_2
	snd_ret

Song07_7292:
	snd_duty75_len32
	note G#2, 4
	note G#2, 8
	note G#2, 4
	note G#2, 8
	note G#2, 4
	snd_duty_env_len $10, $40, $40
	note A#2, 7
	rest 1
	snd_duty75_len32
	snd_length_4
	snd_repeat_note A#2, 7
	snd_ret_length_off

Song07_Ch4:
	snd_duty12_env $81
	snd_call_4 Song07_736C
	snd_call_2 Song07_7348
	snd_call 15, Song07_7329
	snd_vol_9
	note NOISE_14, 4
	snd_vol_4
	note NOISE_2, 4
	snd_vol_8
	note NOISE_6, 1
	note NOISE_6, 3
	note NOISE_6, 1
	note NOISE_6, 3
	snd_length_4
	snd_call_1 Song07_72F4
	snd_vol_9
	note NOISE_14
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_call_1 Song07_72F4
	snd_vol_4
	note NOISE_14
	snd_length_off
	snd_duty12_env $3F
	note D#4, 16
	snd_call 12, Song07_731B
	snd_duty12_env $91
	snd_length_4
	snd_call_3 Song07_7312
	snd_vol_8
	snd_length_2
	note NOISE_7
	note NOISE_6
	note NOISE_7
	note NOISE_6
	note NOISE_7
	note NOISE_6
	note NOISE_7
	note NOISE_7
	snd_length_off
	snd_jump_back Song07_Ch4

Song07_72F4:
	snd_call_1 Song07_7300
	snd_vol_9
	note NOISE_14
	snd_vol_8
	note NOISE_7
	note NOISE_7
	snd_vol_5
	note NOISE_7
	snd_vol_3
	note NOISE_7

Song07_7300:
	snd_vol_9
	note NOISE_14
	note NOISE_4
	snd_vol_8
	note NOISE_7
	snd_vol_9
	note NOISE_14
	snd_vol_8
	note NOISE_7
	snd_length_8
	snd_vol_9
	note NOISE_14
	note NOISE_14
	snd_length_4
	note NOISE_14
	snd_vol_8
	note NOISE_7
	snd_ret

Song07_7312:
	snd_vol_9
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_ret

Song07_731B:
	snd_duty12_env $91
	note NOISE_14, 4
	snd_vol_4
	note NOISE_2, 2
	note NOISE_2, 2
	snd_duty12_env $82
	note NOISE_7, 8
	snd_ret

Song07_7329:
	snd_vol_9
	note NOISE_14, 4
	snd_vol_4
	note NOISE_2, 4
	snd_vol_8
	note NOISE_6, 1
	note NOISE_6, 3
	snd_vol_4
	note NOISE_2, 4
	snd_ret

Song07_7338:
	snd_call_1 Song07_7357
	snd_length_4
	snd_call_3 Song07_7363
	snd_vol_9
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_8
	note NOISE_6
	snd_vol_4
	note NOISE_14
	snd_ret_length_off

Song07_7348:
	snd_length_4
	snd_call_3 Song07_7363
	snd_vol_9
	note NOISE_14
	note NOISE_14
	snd_vol_8
	note NOISE_6
	snd_vol_9
	note NOISE_14
	snd_length_off
	snd_call_2 Song07_7338

Song07_7357:
	snd_length_4
	snd_call_3 Song07_7363
	snd_vol_9
	note NOISE_14
	snd_vol_8
	note NOISE_7
	note NOISE_7
	snd_vol_9
	note NOISE_14
	snd_ret_length_off

Song07_7363:
	snd_vol_9
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_8
	note NOISE_6
	snd_vol_4
	note NOISE_2
	snd_ret

Song07_736C:
	snd_vol_8
	note NOISE_6, 4
	snd_length_2
	note NOISE_6
	snd_vol_2
	note NOISE_6
	snd_vol_4
	note NOISE_6
	snd_vol_5
	note NOISE_6
	snd_vol_8
	note NOISE_6
	snd_vol_2
	note NOISE_6
	snd_vol_8
	note NOISE_6
	snd_vol_2
	note NOISE_6
	snd_vol_4
	note NOISE_6
	snd_vol_5
	note NOISE_6
	snd_length_off
	snd_vol_8
	note NOISE_6, 4
	snd_duty12_env $72
	note NOISE_6, 8
	snd_duty12_env $91
	snd_length_4
	snd_vol_9
	note NOISE_14
	snd_vol_8
	note NOISE_6
	snd_vol_4
	note NOISE_2
	snd_vol_9
	note NOISE_14
	note NOISE_14
	snd_vol_8
	note NOISE_6
	snd_vol_4
	note NOISE_2
	snd_ret_length_off

Song06_Ch1:
	snd_vibrato_delay 2, 0, 1, 3
	snd_duty25_env $92
	note C_3, 4
	snd_call_2 Song06_7409
	snd_call_1 Song06_73EB
	snd_transpose_0
	snd_call_1 Song06_73EB
	snd_duty12_env $71
	snd_length_1
	snd_vol_alt $37
	snd_call_2 Song06_73CA
	snd_reset
	snd_duty25_env $91
	note F_4, 4
	note D#4, 4
	note F_4, 8
	snd_vol_7
	note F_4, 8
	snd_vol_5
	note F_4, 9
	snd_vol_3
	note F_4, 8

SndSeq_Empty:
	snd_end

Song06_73CA:
	note F_3
	rest
	note G#3
	note F_3
	note C#4
	note G#3
	note F_4
	note C#4
	note G#4
	note F_4
	note C#5
	note G#4
	note F_5
	note C#5
	note G#5
	note F_5
	note C#6
	note G#5
	note G#5
	note C#6
	note F_5
	note G#5
	note C#5
	note F_5
	note G#4
	note C#5
	note F_4
	note G#4
	note C#4
	note F_4
	note G#3
	note C#4
	snd_ret

Song06_73EB:
	snd_call_2 Song06_73F3
	snd_transpose_add 5
	snd_call_1 Song06_73F3

Song06_73F3:
	snd_length_4
	snd_duty25_env $82
	note C_4
	snd_vol_5
	snd_repeat_note C_4, 4
	snd_length_8
	snd_vol_8
	note D#4
	note F_4
	snd_length_4
	snd_vol_5
	snd_repeat_note F_4, 4
	snd_length_off
	snd_vol_8
	note D#4, 12
	snd_ret

Song06_7409:
	snd_duty12_env $92
	note C_3, 8
	note C_4, 8
	note C_4, 4
	note A#3, 20
	note F_4, 8
	note F_4, 4
	note D#4, 8
	snd_duty25_env $92
	note C_3, 4
	note C_3, 8
	snd_duty12_env $92
	note C_4, 8
	note C_4, 4
	note A#3, 8
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note F_4, 4
	note D#4, 4
	note D#4, 4
	snd_duty25_env $92
	note C_3, 4
	snd_ret

Song06_Ch2:
	snd_vibrato_delay 2, 0, 1, 3
	snd_duty25_env $92
	note G_2, 4
	snd_call_2 Song06_747E
	snd_call_1 Song06_7468
	snd_transpose_0
	snd_call_1 Song06_7468
	snd_vol_8
	note G#3, 64
	snd_duty25_env $91
	note C_4, 4
	note A#3, 4
	note C_4, 8
	snd_vol_8
	note C_4, 8
	snd_vol_5
	note C_4, 9
	snd_vol_3
	note C_4, 8
	snd_end
	; never reached (follows a jump, end or return)
Orphan_7460:
	snd_call_2 Song06_7468
	snd_transpose_add 5
	snd_call_1 Song06_7468

Song06_7468:
	snd_length_4
	snd_duty25_env $82
	note G_3
	snd_vol_5
	snd_repeat_note G_3, 4
	snd_length_8
	snd_vol_8
	note A#3
	note C_4
	snd_length_4
	snd_vol_5
	snd_repeat_note C_4, 4
	snd_length_off
	snd_vol_8
	note A#3, 12
	snd_ret

Song06_747E:
	snd_duty25_env $92
	note G_2, 8
	snd_duty12_env $92
	note G_3, 8
	note G_3, 4
	note G_3, 20
	note C_4, 8
	note C_4, 4
	note C_4, 8
	snd_duty25_env $92
	note G_2, 4
	note G_2, 8
	snd_duty12_env $92
	note G_3, 8
	note G_3, 4
	snd_length_8
	note G_3
	note C_4
	note C_4
	snd_length_4
	snd_repeat_note C_4, 4
	snd_duty25_env $92
	note G_2
	snd_ret_length_off

Song06_Ch3:
	snd_duty75_len32
	snd_wave 2
	snd_transpose_12
	snd_vibrato_delay 2, 0, 1, 3
	note C_2, 4
	snd_call_2 Song06_74FC
	snd_length_4
	snd_duty75_len32
	snd_call_1 Song06_74E0
	snd_transpose_12
	snd_call_1 Song06_74E0
	snd_length_off
	snd_duty_env_len $00, $40, $40
	note C#3, 16
	note C#3, 16
	note C#3, 16
	note C#3, 16
	snd_duty_env_len $C0, $40, $40
	note F_2, 4
	note D#2, 4
	note F_2, 8
	snd_duty75_len16
	note F_2, 8
	snd_duty75_len32
	note F_2, 9
	snd_duty75_len48
	note F_2, 8
	snd_end

Song06_74E0:
	snd_call_1 Song06_74E5
	snd_transpose_add 5

Song06_74E5:
	snd_repeat_note C_2, 5
	note D#2
	note D#2
	snd_repeat_note F_2, 6
	note G_2
	note G_2
	note G_2
	snd_repeat_note G#2, 5
	note G_2
	note G_2
	snd_repeat_note F_2, 6
	note D#2
	note D#2
	note D#2
	snd_ret

Song06_74FC:
	note C_2, 60
	note C_2, 4
	note C_2, 60
	note C_2, 4
	snd_ret

Song06_Ch4:
	snd_duty12_env $11
	note $C0, 4
	snd_duty25_env $B1
	snd_call_2 Song06_756D
	snd_length_8
	snd_duty25_env $A1
	note NOISE_14
	snd_vol_5
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_vol_5
	note NOISE_2
	snd_vol_11
	note NOISE_14
	snd_vol_5
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_length_4
	snd_vol_11
	note NOISE_14
	note NOISE_14
	snd_length_8
	snd_vol_11
	note NOISE_14
	snd_vol_5
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_vol_5
	note NOISE_2
	snd_length_4
	snd_call_1 Song06_7549
	snd_call_2 Song06_7543
	snd_call_1 Song06_755F
	snd_length_2
	snd_vol_8
	snd_repeat_note NOISE_7, 4
	snd_length_8
	note NOISE_7
	note NOISE_5
	snd_length_off
	note NOISE_3, 9
	note NOISE_1, 8
	snd_end

Song06_7543:
	snd_call_3 Song06_755F
	snd_call_2 Song06_7556

Song06_7549:
	snd_vol_11
	note NOISE_14
	note NOISE_14
	snd_vol_8
	note NOISE_7
	snd_length_2
	note NOISE_7
	note NOISE_7
	snd_length_4
	snd_repeat_note NOISE_7, 4
	snd_ret

Song06_7556:
	snd_vol_11
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_ret

Song06_755F:
	snd_duty25_env $A1
	snd_call_3 Song06_7556
	snd_vol_11
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_8
	note NOISE_7
	snd_vol_11
	note NOISE_14
	snd_ret

Song06_756D:
	note NOISE_14, 16
	note NOISE_14, 16
	note NOISE_14, 16
	note NOISE_14, 12
	note NOISE_14, 4
	snd_ret

Song12_Ch1:
	snd_duty_env_len $B0, $92, $80
	note D_4, 2
	note D#4, 2
	note E_4, 4
	note D_4, 4
	note B_3, 4
	note D_4, 8
	note B_3, 4
	note A_3, 4
	note A_3, 2
	note A#3, 2
	note B_3, 4
	note A_3, 4
	note G_3, 4
	note A_3, 8
	note B_3, 4
	note D_4, 8
	note E_4, 8
	snd_end

Song12_Ch2:
	snd_duty_env_len $B0, $46, $80
	rest 5
	note D_4, 2
	note D#4, 2
	note E_4, 4
	note D_4, 4
	note B_3, 4
	note D_4, 8
	note B_3, 4
	note A_3, 4
	note A_3, 2
	note A#3, 2
	note B_3, 4
	note A_3, 4
	note G_3, 4
	note A_3, 8
	note B_3, 4
	note D_4, 8
	note E_4, 6
	snd_end

Song12_Ch3:
	snd_wave 2
	snd_duty_env_len $F0, $20, $40
	snd_vol_2
	snd_transpose 12
	snd_vibrato_delay 2, 1, 2, 3
	snd_duty_env_len $F0, $40, $40
	note D_3, 2
	note D#3, 2
	snd_duty_env_len $E0, $40, $40
	note E_3, 4
	note E_3, 4
	note E_3, 4
	note B_2, 8
	note B_2, 4
	note B_2, 4
	snd_duty_env_len $F0, $40, $40
	note B_2, 2
	note B_2, 2
	snd_duty75_len32
	note C_3, 4
	note C_3, 4
	note C_3, 4
	note D_3, 8
	note D_3, 4
	note D_3, 8
	note E_3, 8
	snd_end

Song12_Ch4:
	snd_duty_env_len $00, $52, $80
	note NOISE_7, 2
	note NOISE_7, 2
	snd_duty_env_len $00, $81, $80
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty_env_len $00, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $00, $81, $80
	note NOISE_14, 8
	note NOISE_14, 4
	snd_duty_env_len $00, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $00, $52, $80
	note NOISE_7, 2
	note NOISE_7, 2
	snd_duty_env_len $00, $81, $80
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty_env_len $00, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $00, $81, $80
	note NOISE_14, 8
	note NOISE_14, 4
	snd_duty_env_len $00, $72, $80
	note NOISE_7, 8
	note NOISE_7, 8
	snd_end

Song13_Ch2:
	snd_transpose_add -5

Song13_Ch1:
	snd_vibrato_off
	snd_slide 0, 0, 0, 0, 0
	rest 1
	snd_call_2 Song13_76E9
	snd_duty_env_len $40, $82, $80
	note G_3, 8
	note A_3, 8
	snd_duty_env_len $40, $52, $80
	note G_3, 8
	note A_3, 4
	snd_duty_env_len $40, $83, $80
	note C_4, 12
	note A_3, 8
	snd_duty_env_len $40, $52, $80
	note C_4, 8
	note A_3, 8
	snd_duty_env_len $40, $82, $80
	note G_3, 8
	note A_3, 12
	note C_4, 8
	note A_3, 8
	snd_duty_env_len $00, $71, $80
	note A_3, 4
	note G_3, 4
	note E_3, 4
	note G_3, 4
	note A_3, 4
	snd_duty_env_len $00, $51, $80
	note G_3, 4
	note A_3, 4
	snd_duty_env_len $40, $82, $80
	note G_3, 8
	note A_3, 8
	snd_duty_env_len $40, $52, $80
	note G_3, 8
	note A_3, 4
	snd_duty_env_len $40, $83, $80
	note C_4, 12
	note A_3, 8
	snd_duty_env_len $40, $52, $80
	note C_4, 8
	note A_3, 8
	snd_duty_env_len $40, $82, $80
	note G_3, 8
	note A_3, 12
	note C_4, 8
	note D_4, 8
	snd_duty_env_len $40, $81, $80
	note D_4, 4
	note D_4, 4
	snd_duty_env_len $40, $82, $80
	note D_4, 8
	snd_duty_env_len $40, $81, $80
	note D_4, 4
	snd_duty_env_len $40, $82, $80
	note D_4, 8
	snd_jump_back Song13_Ch1

Song13_76E9:
	snd_duty_env_len $40, $82, $80
	note E_3, 8
	note F#3, 8
	snd_duty_env_len $40, $52, $80
	note E_3, 8
	note F#3, 4
	snd_duty_env_len $40, $83, $80
	note G_3, 12
	note A_3, 8
	snd_duty_env_len $40, $52, $80
	note G_3, 8
	note A_3, 8
	snd_duty_env_len $40, $82, $80
	note B_3, 8
	note D_4, 12
	note D#4, 8
	note E_4, 8
	snd_duty_env_len $00, $71, $80
	note E_4, 4
	note D_4, 4
	note B_3, 4
	note D_4, 4
	note E_4, 4
	snd_duty_env_len $00, $51, $80
	note D_4, 4
	note E_4, 4
	snd_ret

Song13_Ch3:
	rest 1
	snd_wave 2
	snd_duty_env_len $F0, $20, $40
	snd_vol_2
	snd_transpose 12
	snd_vibrato_delay 2, 1, 2, 3
	snd_call 32, Song13_775C
	snd_transpose_add 5
	snd_call 16, Song13_775C
	snd_transpose_add -2
	snd_call 8, Song13_775C
	snd_transpose_add -2
	snd_call 4, Song13_775C
	snd_transpose_add 2
	snd_call 4, Song13_775C
	snd_transpose_add -3
	snd_jump_back Song13_Ch3

Song13_775C:
	snd_vol_2
	note E_2, 4
	snd_vol_4
	note E_2, 4
	snd_ret

Song13_Ch4:
	rest 1
	snd_duty_env_len $00, $71, $80
	note NOISE_14, 8
	snd_duty_env_len $00, $52, $80
	note NOISE_7, 8
	snd_duty_env_len $00, $71, $80
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty_env_len $00, $52, $80
	note NOISE_7, 8
	snd_jump_back Song13_Ch4

TblSfx:
	dw SndSeq_Empty	; SFX number 0
	dw Sfx02	; SFX number 2
	dw Sfx04	; SFX number 4
	dw Sfx06	; SFX number 6
	dw Sfx08	; SFX number 8
	dw Sfx10	; SFX number 10
	dw Sfx12	; SFX number 12
	dw Sfx14	; SFX number 14
	dw Sfx16	; SFX number 16
	dw Sfx18	; SFX number 18
	dw Sfx20	; SFX number 20
	dw Sfx22	; SFX number 22
	dw Sfx24	; SFX number 24
	dw Sfx26	; SFX number 26
	dw Sfx28	; SFX number 28
	dw Sfx30	; SFX number 30
	dw Sfx32	; SFX number 32
	dw Sfx34	; SFX number 34
	dw Sfx36	; SFX number 36
	dw Sfx38	; SFX number 38
	dw Sfx40	; SFX number 40
	dw Sfx42	; SFX number 42
	dw Sfx44	; SFX number 44
	dw Sfx46	; SFX number 46
	dw Sfx48	; SFX number 48
	dw Sfx50	; SFX number 50
	dw Sfx52	; SFX number 52
	dw Sfx54	; SFX number 54
	dw Sfx56	; SFX number 56
	dw Sfx58	; SFX number 58
	dw Sfx60	; SFX number 60
	dw Sfx62	; SFX number 62
	dw Sfx64	; SFX number 64

Sfx10:
	sfx_header $8A, $00, $F3, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 11, 44, 1
	sfx_note C#3, 14
	sfx_end

Sfx12:
	sfx_header $8A, $00, $67, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	rest 3
	sfx_slide 0, 0, 11, 44, 1
	sfx_pitch $1D, 14
	sfx_end

Sfx20:
	sfx_header $80, $80, $F8, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 233, 0
	sfx_pitch $03, 3
	rest 1
	sfx_note C_2, 2
	rest 1
	sfx_pitch $01, 2
	sfx_end

Sfx02:
	sfx_header $80, $00, $F8, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 222, 0
	sfx_note D_4, 3
	sfx_end

Sfx04:
	sfx_header $80, $00, $D7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 222, 0
	sfx_note D#4, 2
	sfx_end

Sfx06:
	sfx_header $80, $00, $F7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 11, 0
	sfx_note D#4, 2
	sfx_end

Sfx08:
	sfx_header $80, $00, $F7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note C#4, 8
	sfx_end

Sfx22:
	sfx_header $7A, $80, $2F, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 11, 7, 1, 1
	sfx_note G#3, 63
	sfx_end

Sfx24:
	sfx_header $7A, $80, $2F, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 11, 7, 1, 1
	rest 7
	sfx_note G#3, 56
	sfx_end

Sfx14:
	sfx_header $7A, $80, $F2, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 11, 55, 1
	sfx_note A#2, 10
	sfx_end

Sfx18:
	sfx_header $80, $80, $F1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 2, 55, 33, 0
	sfx_pitch $09, 8
	sfx_end

Sfx16:
	sfx_header $60, $80, $F4, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 244, 3
	sfx_note A_2, 2
	sfx_end

Sfx26:
	sfx_header $80, $80, $F4, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_pitch $57, 1
	sfx_note G_5, 1
	sfx_pitch $59, 1
	sfx_end

Sfx30:
	sfx_header $80, $80, $B4, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_pitch $55, 1
	sfx_note F#5, 1
	sfx_end

Sfx32:
	sfx_header $80, $80, $37, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 27, 0
	sfx_note F#3, 3
	sfx_note F#3, 3
	sfx_note F#3, 5
	sfx_end

Sfx28:
	sfx_header $10, $80, $6F, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 1, 88, 1, 1
	sfx_slide 1, 0, 244, 6, 0
	sfx_pitch $11, 7
	sfx_end

Sfx34:
	sfx_header $60, $08, $F4, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 2, 0
	sfx_note F#5, 1
	sfx_note F#5, 1
	sfx_end

Sfx64:
	sfx_header $60, $08, $F4, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 2, 0
	sfx_note D_6, 1
	sfx_end

Sfx36:
	sfx_header $80, $40, $F7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 1, 22, 11, 1
	sfx_note D#2, 28
	sfx_end

Sfx42:
	sfx_header $50, $80, $F8, $40	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 27, 0
	sfx_note F#3, 3
	sfx_end

Sfx44:
	sfx_header $80, $80, $68, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note B_5, 3
	sfx_end
	; not referenced
	db $00

Sfx54:
	sfx_header $50, $80, $88, $40	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 5, 0
	sfx_note F#3, 18
	sfx_end

Sfx58:
	sfx_header $80, $80, $F1, $40	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 10, 16, 1, 255
	sfx_note B_3, 1
	sfx_note D#4, 1
	sfx_note G_4, 1
	sfx_note B_4, 1
	sfx_note D#5, 1
	sfx_end

Sfx52:
	sfx_header $60, $00, $F0, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note G_2, 1
	sfx_note A_2, 1
	sfx_note B_2, 1
	sfx_note C#3, 1
	sfx_end

Sfx56:
	sfx_header $80, $80, $F8, $40	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 100, 16, 0
	sfx_note G_4, 2
	sfx_end

Sfx60:
	sfx_header $80, $80, $F0, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 1, 16, 1, 255
	sfx_note G_4, 1
	sfx_note D_4, 1
	sfx_pitch $29, 1
	sfx_note D#3, 1
	sfx_end

Sfx62:
	sfx_header $0A, $80, $6F, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 1, 88, 1, 1
	sfx_slide 1, 0, 244, 6, 0
	sfx_pitch $11, 7
	sfx_end

Sfx40:
	sfx_header $80, $80, $D1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_pitch $55, 2
	sfx_end

Sfx38:
	sfx_header $80, $80, $B1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_pitch $55, 4
	sfx_end

Sfx46:
	sfx_header $FF, $80, $F0, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note B_2, 1
	sfx_note D#2, 1
	sfx_note G_2, 1
	rest 1
	sfx_end

Sfx50:
	sfx_header $90, $00, $F0, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note B_5, 2
	sfx_note D#5, 2
	sfx_note B_5, 2
	sfx_end

Sfx48:
	sfx_header $80, $00, $F0, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note G_2, 3
	rest 1
	sfx_note F_2, 3
	rest 1
	sfx_note D#2, 3
	rest 1
	sfx_note C#2, 3
	sfx_end

; Tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
TblSongTempo:
	db $00, $6A, $6A, $75, $8A, $82, $6A, $6A	; 0
	db $62, $41, $70, $A0, $70, $80	; 8

; Channel 1-4 sequences per song
TblSong:
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 0
	dw Song01_Ch1, SndSeq_Empty, Song01_Ch3, Song01_Ch4	; 1
	dw Song02_Ch1, SndSeq_Empty, Song02_Ch3, Song02_Ch4	; 2
	dw Song03_Ch1, SndSeq_Empty, Song03_Ch3, Song03_Ch4	; 3
	dw Song04_Ch1, SndSeq_Empty, Song04_Ch3, Song04_Ch4	; 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; 9
	dw Song10_Ch1, Song10_Ch2, Song10_Ch3, Song10_Ch4	; 10
	dw Song11_Ch1, Song11_Ch2, Song11_Ch3, Song11_Ch4	; 11
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12
	dw Song13_Ch1, Song13_Ch2, Song13_Ch3, Song13_Ch4	; 13
