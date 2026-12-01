; Battletoads (U) - sound driver and data (Rare)
; Bank 2 $4C8F-$7902 (the rest of the bank is game code and data).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "BT_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "BT_macros.inc"

SECTION "Battletoads sound driver", ROMX[$4C8F], BANK[$02]

; Once per frame, after SndUpdate: write each channel's changed registers from its output image (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_4C94:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_4CA0
	ld a,[hl]
	ld [de],a

Snd_4CA0:
	inc de
	inc l
	rr c
	jr nc,Snd_4CA8
	ld a,[hl]
	ld [de],a

Snd_4CA8:
	inc de
	inc l
	rr c
	jr nc,Snd_4CB0
	ld a,[hl]
	ld [de],a

Snd_4CB0:
	inc de
	inc l
	rr c
	jr nc,Snd_4CBC
	ld a,[hl]
	inc l
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_4CBC:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_4C94
	ret

; a = song: set the tempo from TblSongTempo and the four channel pointers from TblSong
SndInitSong:
	ld c,a
	xor a
	ldh [rNR12],a
	ldh [rNR22],a
	ldh [rNR32],a
	ldh [rNR42],a
	ld b,a
	ld hl,TblSongTempo
	add hl,bc
	xor a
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
	ld l,CH_FIX_LEN
	ld [hl],a
	ld l,CH_UNUSED_47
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
	ld e,[hl]
	inc hl
	ld d,[hl]
	ld h,b
	ld l,CH_OUT_NRX1
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	inc l
	ld a,[de]
	and $40
	ld [hl],a
	ld l,CH_SFX_TIMER
	ld a,[de]
	and $0F
	ld [hl],a

Snd_4D44:
	inc de
	ld l,CH_SFX_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ret

; h = channel page: advance the SFX (it has priority: while it plays, the music writes no registers)
SfxUpdate:
	ld l,CH_SFX_TIMER
	ld a,[hl]
	sub $10
	jr c,SfxStep
	ld [hl],a
	ret

SfxStep:
	add a,a
	add a,a
	add a,a
	add a,a
	or [hl]
	ld [hl],a
	ld l,CH_SFX_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	cp $FF
	jr nz,SfxStep_Note
	ld l,CH_SFX_ON
	ld [hl],$00

; Volume 0 (DAC off) and a retrigger on the next register write
SilenceChannel:
	ld l,CH_OUT_NRX2
	ld [hl],$00
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F
	ret

SfxStep_Note:
	and $F0
	jr z,SfxStep_Freq
	ld c,a
	ld l,CH_OUT_NRX2
	ld a,[hl]
	and $0F
	or c
	ld [hl],a
	ld l,CH_OUT_TRIG
	set 7,[hl]
	ld l,CH_REG_MASK
	ld [hl],$0F

SfxStep_Freq:
	ld a,[de]
	and $0F
	ld c,a
	ld l,CH_OUT_NRX4
	ld a,[hl]
	and $F0
	or c
	ld [hl],a
	inc de
	dec l
	ld a,[de]
	ld [hl],a
	ld l,CH_REG_MASK
	set 0,[hl]
	set 1,[hl]
	jp Snd_4D44

; Once per frame: add the tempo to the accumulator (a carry = one music tick), then run music and SFX on each channel
SndUpdate:
	ld a,[wSndTempoAcc]
	ld e,a
	ld a,[wSndTempo]
	add a,e
	ld [wSndTempoAcc],a
	rra
	ld [wSndTick],a
	xor a
	ld [wSndChIdx],a

SndUpdate_ChLoop:
	ld a,[wSndChIdx]
	add a,HIGH(wSndCh1)
	ld h,a
	ld l,CH_MUS_ON
	ld a,[hl]
	and a
	call nz,MusUpdate
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call nz,SfxUpdate
	ld a,[wSndChIdx]
	inc a
	ld [wSndChIdx],a
	cp $04
	jr c,SndUpdate_ChLoop
	ret

; h = channel page: on a tick, count down the note and read the next notes and commands; otherwise run the effects
MusUpdate:
	ld a,[wSndTick]
	cp $80
	jr c,MusEffects
	ld l,CH_MUS_LEN
	dec [hl]
	ret nz
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

MusUpdate_Read:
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
	jr nc,Snd_4DF6
	call MusCommand
	jr MusUpdate_Read

Snd_4DF6:
	jr z,MusRest
	ld l,CH_TRANSPOSE
	add a,[hl]
	add a,a
	add a,LOW(TblPeriod)
	ld e,a
	ld a,$00
	adc a,HIGH(TblPeriod)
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
	ld l,CH_VOL_SET
	ld a,[hl]
	dec l
	ld [hl],a

MusNote_Volume:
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
	jr nz,Snd_4E38
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_4E38:
	ld l,CH_MUS_LEN
	ld [hl],a
	ret

MusRest:
	ld l,CH_VOL
	ld [hl],$00
	jr MusNote_Volume

; Frames without a tick: slide, then vibrato
MusEffects:
	call MusSlide
	call MusVibrato
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call z,MusCopyRegs
	ret

; Pitch slide: after the delay, add the step every speed frames, count times (the first rev steps negated)
MusSlide:
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	and a
	jr z,Snd_4E9A
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_4E5F
	dec [hl]
	jr nz,Snd_4E9A

Snd_4E5F:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	jr nz,Snd_4E9A
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_4E73
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_4E73:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_4E82
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_4E85

Snd_4E82:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_4E85:
	bit 7,a
	jr nz,Snd_4E8A
	inc c

Snd_4E8A:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hl],a
	inc l
	ld a,[hl]
	adc a,c
	and $07
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]

Snd_4E9A:
	ret

; Vibrato: add the step every speed frames; after len steps the step is negated
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_4ED2
	ld l,CH_VIB_TIMER
	dec [hl]
	jr nz,Snd_4ED2
	inc l
	ld a,[hl]
	dec l
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_4EB4
	dec b

Snd_4EB4:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hl],a
	inc l
	ld a,[hl]
	adc a,b
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]
	ld l,CH_VIB_COUNT
	dec [hl]
	jr nz,Snd_4ED2
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	xor a
	sub [hl]
	ld [hl],a

Snd_4ED2:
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
	ld d,h
	ld e,CH_OUT_NRX1
	ld a,[hli]
	ld [de],a
	inc de
	ld b,$0F
	ld a,c
	and a
	jr nz,Snd_4EEE
	res 3,b

Snd_4EEE:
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
	cp $37
	jp nc,MusVolume
	ld b,h
	ld l,a
	ld h,$00
	add hl,hl
	ld de,TblMusCmd
	add hl,de
	ld a,[hli]
	ld h,[hl]
	ld l,a
	push hl
	ld h,b

MusCommand_Ptr:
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
	dw MusCmd_Length4	; $17 snd_length_4
	dw MusCmd_Length8	; $18 snd_length_8
	dw MusCmd_Call1	; $19 snd_call_1
	dw MusCmd_Call2	; $1A snd_call_2
	dw MusCmd_VibratoTrill	; $1B snd_vibrato_trill
	dw MusCmd_Call3	; $1C snd_call_3
	dw MusCmd_Call4	; $1D snd_call_4
	dw MusCmd_Length2	; $1E snd_length_2
	dw MusCmd_Transpose0	; $1F snd_transpose_0
	dw MusCmd_Transpose7	; $20 snd_transpose_7
	dw MusCmd_Transpose12	; $21 snd_transpose_12
	dw MusCmd_Call8	; $22 snd_call_8
	dw MusCmd_Length12	; $23 snd_length_12
	dw MusCmd_Length1	; $24 snd_length_1
	dw MusCmd_Length3	; $25 snd_length_3
	dw MusCmd_Call16	; $26 snd_call_16
	dw MusCmd_Call13	; $27 snd_call_13
	dw MusCmd_Duty12Env	; $28 snd_duty12_env
	dw MusCmd_Call7	; $29 snd_call_7
	dw MusCmd_Duty50Env	; $2A snd_duty50_env
	dw MusCmd_Duty25Env	; $2B snd_duty25_env
	dw MusCmd_Call6	; $2C snd_call_6
	dw MusCmd_Duty75LenEnv	; $2D snd_duty75_len_env
	dw MusCmd_VibratoPreset1	; $2E snd_vibrato_preset1
	dw MusCmd_VibratoPreset2	; $2F snd_vibrato_preset2
	dw MusCmd_RetLengthOff	; $30 snd_ret_length_off
	dw MusCmd_RetPanBoth	; $31 snd_ret_pan_both

MusCmd_Sweep:
	ld a,[de]
	ldh [rNR10],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_4F87

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_4F87:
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
	ld a,$00
	adc a,HIGH(TblPanMask)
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
	call SilenceChannel
	inc sp
	inc sp
	ret

MusCmd_Jump:
	dec l
	ld a,[de]
	ld [hl],a
	inc l
	inc de
	ld a,[de]
	ld [hl],a
	ret

MusCmd_Duty75LenEnv:
	ld a,$D0
	jr SetDutyEnv

MusCmd_Duty50Env:
	ld a,$80
	jr SetDutyEnv

MusCmd_Duty25Env:
	ld a,$40
	jr SetDutyEnv

MusCmd_Duty12Env:
	xor a

SetDutyEnv:
	ld l,CH_FREQ_HI
	ld [hl],a
	ld l,CH_NRX1
	ld [hli],a
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	jr Snd_501E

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

Snd_501E:
	ld [hl],a

MusCmd_Next:
	inc de

MusCmd_Store:
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ret

MusCmd_Call13:
	ld a,$0D
	jr MusCall_Push

MusCmd_Call16:
	ld a,$10
	jr MusCall_Push

MusCmd_Call6:
	ld a,$06
	jr MusCall_Push

MusCmd_Call7:
	ld a,$07
	jr MusCall_Push

MusCmd_Call8:
	ld a,$08
	jr MusCall_Push

MusCmd_Call4:
	ld a,$04
	jr MusCall_Push

MusCmd_Call3:
	ld a,$03
	jr MusCall_Push

MusCmd_Call2:
	ld a,$02
	jr MusCall_Push

MusCmd_Call1:
	ld a,$01
	jr MusCall_Push

MusCmd_Call:
	ld a,[de]
	inc de

MusCall_Push:
	push af
	ld l,CH_STACK
	ld a,[hl]
	add a,$03
	ld [hl],a
	add a,$06
	ld l,a
	pop af
	ld [hli],a
	ld [hl],e
	inc l
	ld [hl],d

MusCall_Jump:
	ld l,CH_MUS_PTR
	ld a,[de]
	ld [hli],a
	inc de
	ld a,[de]
	ld [hl],a
	ret

MusCmd_RetPanBoth:
	call MusCmd_PanBoth
	jr MusCmd_Ret

MusCmd_RetLengthOff:
	call MusCmd_LengthOff

MusCmd_Ret:
	ld l,CH_STACK
	ld a,[hl]
	add a,$06
	ld l,a
	dec [hl]
	jr z,Snd_507A
	inc l
	ld e,[hl]
	inc l
	ld d,[hl]
	jr MusCall_Jump

Snd_507A:
	ld l,CH_STACK
	ld a,[hl]
	sub $03
	ld [hl],a
	add a,$0A
	ld l,a
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
	jr MusCmd_Next

MusCmd_Length3:
	ld a,$03
	jr SetFixLen

MusCmd_Length1:
	ld a,$01
	jr SetFixLen

MusCmd_Length12:
	ld a,$0C
	jr SetFixLen

MusCmd_Length2:
	ld a,$02
	jr SetFixLen

MusCmd_Length4:
	ld a,$04
	jr SetFixLen

MusCmd_Length8:
	ld a,$08

SetFixLen:
	ld l,CH_FIX_LEN
	ld [hl],a
	jp MusCmd_Store

MusCmd_Length:
	ld a,[de]
	ld l,CH_FIX_LEN
	ld [hl],a

Snd_50A9:
	jp MusCmd_Next

MusCmd_LengthOff:
	ld l,CH_FIX_LEN
	ld [hl],$00
	ret

TblVibPreset1:
	db $01, $00, $01

TblVibPreset2:
	db $02, $00, $02

MusCmd_VibratoPreset1:
	ld bc,TblVibPreset1
	jr SetVibratoPreset

MusCmd_VibratoPreset2:
	ld bc,TblVibPreset2

SetVibratoPreset:
	push de
	push bc
	pop de
	call ReadVibratoArgs
	pop de
	jr Snd_50CC

MusCmd_VibratoDelay:
	call ReadVibratoArgs
	inc de

Snd_50CC:
	ld a,[de]
	ld l,CH_VIB_TIMER
	ld [hl],a
	jr Snd_50A9

MusCmd_VibratoTrill:
	ld l,CH_VIB_COUNT
	xor a
	ld [hld],a
	cpl
	ld [hld],a
	ld a,$01
	ld [hld],a
	ld [hld],a
	ld [hld],a
	jp MusCmd_Store

MusCmd_Vibrato:
	call ReadVibratoArgs

Snd_50E3:
	jr Snd_50A9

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
	ld [hl],a
	inc l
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

MusVolume:
	sub $36
	swap a
	ld l,CH_VOL_SET
	ld [hl],a
	call MusCommand_Ptr

Snd_510C:
	jp MusCmd_Store

MusCmd_Vol:
	ld l,CH_VOL_SET
	ld a,[de]
	swap a
	ld [hl],a

Snd_5115:
	jr Snd_50E3

MusCmd_Tempo:
	ld c,$00

Snd_5119:
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	jr Snd_5115

MusCmd_TempoAdd:
	ld a,[wSndTempo]
	ld c,a
	jr Snd_5119

MusCmd_Transpose0:
	xor a
	jr SetTranspose

MusCmd_Transpose7:
	ld a,$07
	jr SetTranspose

MusCmd_Transpose12:
	ld a,$0C
	jr SetTranspose

MusCmd_Transpose:
	ld a,[de]
	inc de

SetTranspose:
	ld l,CH_TRANSPOSE
	ld [hl],a
	jr Snd_510C

MusCmd_TransposeAdd:
	ld l,CH_TRANSPOSE
	ld a,[de]
	add a,[hl]
	ld [hl],a
	jr Snd_5115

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
	jr Snd_5115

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

Snd_5200:
	ld a,[hli]
	ld [de],a
	inc de
	dec b
	jr nz,Snd_5200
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

TblSfx:
	dw SndSeq_Empty	; SFX number 0
	dw Sfx01	; SFX number 2
	dw Sfx02	; SFX number 4
	dw Sfx03	; SFX number 6
	dw Sfx04	; SFX number 8
	dw Sfx05	; SFX number 10
	dw Sfx06	; SFX number 12
	dw Sfx07	; SFX number 14
	dw Sfx08	; SFX number 16
	dw Sfx09	; SFX number 18
	dw Sfx10	; SFX number 20
	dw Sfx11	; SFX number 22
	dw Sfx12	; SFX number 24
	dw Sfx13	; SFX number 26
	dw Sfx14	; SFX number 28
	dw Sfx15	; SFX number 30
	dw Sfx16	; SFX number 32
	dw Sfx17	; SFX number 34
	dw Sfx18	; SFX number 36
	dw Sfx19	; SFX number 38

Sfx01:
	sfx_header $00, $F8, $02	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $478
	sfx_step $7, $400
	sfx_end

Sfx02:
	sfx_header $40, $0F, $02	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $2, $700
	sfx_step $7, $700
	sfx_step $F, $740
	sfx_step $F, $780
	sfx_end

Sfx03:
	sfx_header $C0, $F0, $41	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $733
	sfx_step $F, $644
	sfx_step $F, $755
	sfx_step $F, $666
	sfx_step $F, $777
	sfx_end

Sfx07:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $7D0
	sfx_step $B, $7D0
	sfx_step $7, $7D0
	sfx_step $4, $7D0
	sfx_step $3, $7D0
	sfx_step $2, $7D0
	sfx_step $1, $7D0
	sfx_end

Sfx04:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $720
	sfx_step $C, $720
	sfx_step $8, $720
	sfx_step $6, $720
	sfx_step $5, $720
	sfx_step $4, $720
	sfx_step $3, $720
	sfx_step $2, $720
	sfx_step $2, $720
	sfx_step $1, $720
	sfx_step $1, $720
	sfx_step $1, $720
	sfx_step $1, $720
	sfx_end

Sfx18:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $4, $760
	sfx_step $3, $760
	sfx_step $2, $760
	sfx_step $1, $760
	sfx_end

Sfx05:
	sfx_header $00, $F8, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $488
	sfx_end

Sfx06:
	sfx_header $32, $08, $06	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $16E
	sfx_step $E, $17A
	sfx_step $D, $17A
	sfx_step $C, $17A
	sfx_step $7, $17A
	sfx_step $3, $17A
	sfx_end

Sfx08:
	sfx_header $32, $08, $03	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $180
	sfx_step $D, $180
	sfx_step $B, $17A
	sfx_step $9, $16E
	sfx_step $7, $17A
	sfx_step $5, $17A
	sfx_end

Sfx09:
	sfx_header $C0, $F0, $45	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $080
	sfx_step $F, $060
	sfx_step $F, $040
	sfx_step $D, $020
	sfx_step $5, $000
	sfx_step $2, $000
	sfx_step $1, $000
	sfx_end

Sfx10:
	sfx_header $80, $60, $8F	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $B, $033
	sfx_step $B, $031
	sfx_step $8, $002
	sfx_step $8, $002
	sfx_step $8, $002
	sfx_step $8, $002
	sfx_step $8, $002
	sfx_step $8, $002
	sfx_step $8, $002
	sfx_step $7, $002
	sfx_step $6, $002
	sfx_step $5, $002
	sfx_step $4, $002
	sfx_step $3, $002
	sfx_step $2, $002
	sfx_step $1, $002
	sfx_end

Sfx11:
	sfx_header $B3, $FA, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $746
	sfx_step $F, $756
	sfx_step $F, $750
	sfx_step $F, $760
	sfx_step $F, $75A
	sfx_step $F, $76A
	sfx_step $F, $764
	sfx_step $F, $774
	sfx_step $F, $76E
	sfx_step $D, $77E
	sfx_step $B, $778
	sfx_step $9, $788
	sfx_step $7, $782
	sfx_step $5, $792
	sfx_step $3, $78C
	sfx_step $1, $79C
	sfx_end

Sfx12:
	sfx_header $00, $00, $02	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $3, $740
	sfx_end

Sfx13:
	sfx_header $C0, $F0, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $A, $700
	sfx_step $A, $711
	sfx_step $A, $733
	sfx_step $A, $744
	sfx_step $A, $766
	sfx_step $A, $777
	sfx_end

Sfx14:
	sfx_header $B3, $8A, $45	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $768
	sfx_step $F, $768
	sfx_step $F, $7B8
	sfx_end

Sfx15:
	sfx_header $C0, $F0, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $722
	sfx_step $F, $744
	sfx_step $F, $766
	sfx_step $F, $788
	sfx_step $F, $7AA
	sfx_end

Sfx16:
	sfx_header $A2, $08, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $455
	sfx_step $F, $4AA
	sfx_step $B, $455
	sfx_step $B, $4AA
	sfx_step $7, $455
	sfx_step $7, $4AA
	sfx_step $3, $455
	sfx_step $3, $4AA
	sfx_end

Sfx17:
	sfx_header $A2, $08, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $455
	sfx_step $F, $5AA
	sfx_step $B, $455
	sfx_step $B, $6AA
	sfx_step $7, $455
	sfx_step $7, $3AA
	sfx_step $3, $455
	sfx_end

Sfx19:
	sfx_header $40, $00, $31	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $770
	sfx_step $9, $770
	sfx_step $3, $770
	sfx_step $F, $770
	sfx_step $C, $770
	sfx_step $8, $770
	sfx_step $5, $770
	sfx_step $3, $770
	sfx_step $2, $770
	sfx_step $1, $770
	sfx_step $1, $770
	sfx_end

; Tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
TblSongTempo:
	db $00, $8A, $80, $7A, $AA, $7A, $78, $7A	; 0
	db $8A, $7A, $6A, $AA, $B2, $FE, $6A	; 8

; Channel 1-4 sequences per song
TblSong:
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 0
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; 1
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; 2
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; 9
	dw Song10_Ch1, Song10_Ch2, Song10_Ch3, Song10_Ch4	; 10
	dw Song11_Ch1, Song11_Ch2, Song11_Ch3, Song11_Ch4	; 11
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12
	dw Song13_Ch1, Song13_Ch2, Song13_Ch3, Song13_Ch4	; 13
	dw Song14_Ch1, Song14_Ch2, Song14_Ch3, Song14_Ch4	; 14

SndSeq_Empty:
	snd_end

Song01_Ch1:
	note $E0, 1

Song01_5499:
	snd_duty50_env $82
	snd_transpose_12
	snd_vibrato 2, 0, 1
	snd_call_1 Song01_552A
	snd_transpose_0
	snd_call_4 Song01_55CD
	snd_call_1 Song01_5950
	snd_call_1 Song01_554E
	snd_call_2 Song01_55CD
	snd_call_1 Song01_5950
	snd_duty50_env $A1
	snd_length_4
	note D#4
	note D#4
	note D_4
	note D#4
	snd_vol_6
	note D#4
	snd_vol 10
	note D#4
	note D_4
	snd_vol_6
	note D_4
	snd_duty50_env $A2
	note C_3
	note E_3
	note G_3
	note C_4
	note E_4
	note G_4
	note C_5
	note E_5
	snd_length_off
	snd_duty50_env $83
	snd_vibrato_delay 3, 0, 2, 3
	snd_call_1 Song01_58DD
	note C_5
	note D#5
	note C_5
	snd_length_8
	note F_5
	snd_length_4
	note D#5
	snd_length_8
	note C_5
	snd_length_4
	note A#4
	note G#4
	snd_length_8
	note F_4
	snd_duty50_env $83
	snd_call_1 Song01_58DD
	note F_4
	note D#4
	snd_length_8
	note F_4
	snd_length_4
	note G_4
	note F_4
	snd_length_8
	note G_4
	snd_length_4
	note G#4
	note G_4
	note F_4
	note C_4
	snd_length_off
	snd_duty_env_len $C0, $91, $80
	snd_call_1 Song01_592B
	note G_4
	note G_4
	note G_4
	snd_vol_6
	note G_4
	snd_length_off
	snd_vol_3
	note G_4, 12
	snd_vol_9
	snd_call_1 Song01_592B
	snd_vol_6
	note G_4
	snd_length_8
	snd_vol_3
	note G_4
	snd_length_4
	snd_vol_9
	note G_4
	snd_vol_6
	note G_4
	snd_length_off
	snd_vol_3
	note G_4, 8
	snd_call_4 Song01_55B3
	snd_call_2 Song01_5598
	snd_call_2 Song01_557A
	snd_call_2 Song01_554E
	snd_jump Song01_5499

Song01_552A:
	snd_length_4
	snd_vol_9
	note F_2
	note G_2
	note A#2
	note C_3
	snd_vol_5
	note C_3
	snd_vol_9
	note A#2
	note C_3
	note D#3
	snd_vol_5
	note D#3
	snd_vol_9
	note C_3
	note D#3
	note F_3
	snd_length_2
	snd_vol_9
	note G_3
	snd_vol_5
	note F_3
	snd_vol_9
	note A#3
	snd_vol_5
	note G_3
	snd_vol_9
	note C_4
	snd_vol_5
	note A#3
	snd_vol_9
	note D#4
	snd_vol_5
	note C_4
	snd_ret_length_off

Song01_554E:
	snd_length_2
	snd_duty12_env $81
	snd_vol_7
	note F_3
	snd_vol_4
	rest
	snd_vol_7
	note G#3
	snd_vol_4
	note F_3
	snd_call_1 Song01_5917
	note G#3
	snd_vol_4
	note D#4
	snd_call_1 Song01_5917
	note F_4
	snd_vol_4
	note D#4
	snd_vol_7
	note C_4
	snd_vol_4
	note F_4
	snd_vol_7
	note D#4
	snd_vol_4
	note C_4
	snd_call_1 Song01_5921
	note D#4
	snd_vol_4
	note G#4
	snd_call_1 Song01_5921
	note C_5
	snd_vol_4
	note G#4
	snd_ret_length_off

Song01_557A:
	snd_duty50_env $92
	note F_4, 8
	note G_4, 4
	note G#4, 8
	note G_4, 4
	snd_length_8
	note F_4
	note G#4
	note C_5
	note A#4
	note G_4
	note F_4
	snd_length_4
	note G_4
	snd_length_8
	note G#4
	snd_length_4
	note G_4
	snd_length_8
	note F_4
	note C#4
	note G#4
	note G_4
	note D#4
	snd_ret_length_off

Song01_5598:
	snd_duty12_env $21
	snd_length_4
	snd_call_1 Song01_58CC
	snd_call_2 Song01_58CB
	snd_call_1 Song01_58D4
	snd_call_2 Song01_58CB
	snd_vol_2
	note F_4
	snd_vol_4
	note F_4
	snd_vol_6
	note F_4
	snd_vol_8
	note F_4
	snd_call_1 Song01_58D4
	snd_ret_length_off

Song01_55B3:
	snd_duty25_env $A1
	snd_call_1 Song01_593B
	snd_call_1 Song01_58FF
	note A#2
	note A#2
	note F_2
	note C_2
	note D#2
	note F_2
	note G_2
	note G#2
	snd_ret_length_off

Song01_55C4:
	snd_duty50_env $A1
	snd_length_4
	note G#4
	snd_vol_6
	note G#4
	snd_vol_3
	note G#4
	snd_ret_length_off

Song01_55CD:
	snd_duty12_env $81
	note C_2, 4
	snd_duty12_env $A2
	snd_length_8
	note D#4
	note D#4
	snd_duty12_env $81
	snd_length_4
	note C_2
	note D#2
	note F_2
	note G_2
	snd_duty12_env $A2
	snd_length_8
	note A#3
	note A#3
	snd_duty12_env $81
	snd_length_4
	note F_2
	note G_2
	note A#2
	snd_ret_length_off

Song01_Ch2:
	snd_duty50_env $82
	snd_transpose_7
	snd_vibrato 2, 0, 1
	snd_call_1 Song01_552A
	snd_transpose_0
	snd_call_4 Song01_56FD
	snd_call_1 Song01_595F
	snd_call_1 Song01_554E
	snd_transpose_0
	snd_call_2 Song01_56FD
	snd_call_1 Song01_595F
	snd_transpose_0
	snd_duty50_env $A1
	snd_length_4
	note G_3
	note G_3
	note F_3
	note G_3
	snd_vol_6
	note G_3
	snd_vol 10
	note G_3
	note F_3
	snd_vol_6
	note F_3
	snd_length_off
	snd_duty50_env $65
	snd_vibrato 3, 0, 2
	snd_pan_right
	rest 5
	snd_length_4
	note C_3
	note E_3
	note G_3
	note C_4
	note E_4
	note G_4
	snd_length_off
	note C_5, 3
	snd_pan_both
	snd_duty50_env $83
	snd_vibrato_delay 3, 0, 2, 3
	snd_call_1 Song01_598C
	snd_pan_left
	snd_call_1 Song01_5997
	note C_5
	note D#5
	note C_5
	snd_length_8
	note F_5
	snd_length_4
	note D#5
	snd_length_8
	note C_5
	snd_length_4
	note A#4
	note G#4
	snd_length_off
	note F_4, 3
	snd_pan_both
	snd_duty50_env $83
	snd_call_1 Song01_598C
	snd_pan_right
	snd_call_1 Song01_5997
	note F_4
	note D#4
	snd_length_8
	note F_4
	snd_length_4
	note G_4
	note F_4
	snd_length_8
	note G_4
	snd_length_4
	note G#4
	note G_4
	snd_length_off
	note F_4, 3
	snd_pan_both
	snd_duty_env_len $C0, $91, $80
	snd_call_1 Song01_5908
	note D#4
	note A#3
	note C_4
	note C#4
	snd_vol_6
	note C#4
	snd_length_off
	snd_vol_3
	note C#4, 12
	snd_vol_9
	snd_call_1 Song01_5908
	note D#4
	snd_vol_6
	note D#4
	snd_length_8
	snd_vol_3
	note D#4
	snd_length_4
	snd_vol_9
	note D#4
	snd_vol_6
	note D#4
	snd_length_off
	snd_vol_3
	note D#4, 8
	snd_call_4 Song01_56D0
	snd_call_2 Song01_56B8
	snd_call_2 Song01_5695
	snd_transpose_12
	snd_call_2 Song01_554E
	snd_transpose_0
	snd_jump Song01_Ch2

Song01_5695:
	snd_duty50_env $55
	snd_pan_right
	rest 5
	note F_4, 8
	note G_4, 4
	note G#4, 8
	note G_4, 4
	snd_length_8
	note F_4
	note G#4
	note C_5
	note A#4
	note G_4
	note F_4
	snd_length_4
	note G_4
	snd_length_8
	note G#4
	snd_length_4
	note G_4
	snd_length_8
	note F_4
	note C#4
	note G#4
	note G_4
	snd_length_off
	note D#4, 3
	snd_ret_pan_both

Song01_56B8:
	snd_duty12_env $21
	snd_length_4
	snd_call_1 Song01_58ED
	snd_call_1 Song01_58EC
	snd_vol_2
	note F_4
	snd_vol_4
	note F_4
	snd_vol_6
	note F_4
	snd_vol_8
	note F_4
	snd_call_3 Song01_58EC
	snd_call_2 Song01_58F5
	snd_ret_length_off

Song01_56D0:
	snd_duty25_env $62
	snd_pan_right
	rest 3
	snd_call_1 Song01_593B
	snd_length_off
	snd_pan_left
	snd_call_1 Song01_58FE
	note A#2
	note A#2
	note F_2
	note C_2
	note D#2
	note F_2
	note G_2
	snd_length_off
	note G#2, 1
	snd_ret_pan_both

Song01_56E8:
	snd_duty50_env $A1
	snd_length_4
	note F_4
	snd_vol_6
	note F_4
	snd_vol_3
	note F_4
	snd_vol_6
	note D#4
	snd_vol_3
	note D#4
	snd_vol_3
	note D#4
	snd_vol_6
	note C#4
	snd_vol_3
	note C#4
	snd_vol_3
	note C#4
	snd_ret_length_off

Song01_56FD:
	snd_duty12_env $52
	snd_pan_right
	snd_length_2
	rest
	note C_2
	snd_pan_both
	snd_duty12_env $A2
	snd_length_8
	note C_4
	note C_4
	snd_duty12_env $52
	snd_pan_left
	snd_length_2
	rest
	snd_length_4
	note C_2
	note D#2
	note F_2
	snd_length_2
	note G_2
	snd_pan_both
	snd_duty12_env $A2
	snd_length_8
	note F_3
	note F_3
	snd_duty12_env $52
	snd_pan_right
	snd_length_2
	rest
	snd_length_4
	note F_2
	note G_2
	snd_length_off
	note A#2, 2
	snd_ret_pan_both

Song01_Ch3:
	snd_duty_env_len $E7, $81, $41
	snd_vol_4
	note $E0, 1
	snd_transpose_12
	snd_wave 2
	note F_2, 3
	snd_length_4
	note G_2
	note A#2
	note C_3
	snd_vol_6
	note C_3
	snd_vol_4
	note A#2
	note C_3
	note D#3
	snd_vol_6
	note D#3
	snd_vol_4
	note C_3
	note D#3
	note F_3
	note G_3
	note A#3
	note C_4
	note D#4
	snd_length_off
	snd_duty_env_len $E4, $81, $41
	snd_wave 2
	snd_vol_4
	snd_call_4 Song01_580C
	snd_call_1 Song01_57F0
	snd_transpose_add -5
	snd_call_1 Song01_57F0
	snd_transpose_12
	snd_vol_4
	snd_length_4
	snd_call_16 Song01_59A0
	snd_length_off
	snd_call_2 Song01_580C
	snd_call_1 Song01_57F0
	snd_transpose_add -5
	snd_call_1 Song01_57F0
	snd_transpose_12
	snd_length_4
	snd_vol_4
	note C_3
	note C_3
	note A#2
	snd_length_off
	note C_3, 8
	note C_3, 4
	note A#2, 8
	snd_duty_env_len $C0, $40, $00
	snd_vol_4
	note C_2, 32
	snd_duty_env_len $E4, $81, $41
	snd_length_8
	snd_vol_4
	snd_call_8 Song01_59A2
	snd_call_8 Song01_59A4
	snd_call_8 Song01_59A2
	note C_2
	note C_2
	note C#2
	note C#2
	note D#2
	note D#2
	note F_2
	note F_2
	snd_length_off
	snd_call_1 Song01_59AC
	note D#2
	note D#2
	note D#2
	snd_length 20
	note D#2
	snd_call_1 Song01_59AC
	snd_vol_2
	note D#2
	snd_vol_4
	note D#2
	snd_length_8
	snd_vol_6
	note D#2
	snd_length_4
	snd_vol_2
	note D#2
	snd_vol_4
	note D#2
	snd_length_off
	snd_vol_6
	note D#2, 8
	snd_vol_4
	snd_wave 1
	snd_call_2 Song01_57E2
	snd_vol_2
	snd_call_2 Song01_57E2
	snd_wave 2
	snd_vol_4
	snd_call_4 Song01_57CE
	snd_duty_env_len $C0, $40, $00
	note C#2, 64
	note D#2, 64
	snd_jump Song01_Ch3

Song01_57CE:
	snd_length_4
	snd_call_8 Song01_59A2
	snd_call_4 Song01_59AA
	snd_call_4 Song01_59A6
	snd_call_8 Song01_59A2
	snd_call_4 Song01_59A8
	snd_call_4 Song01_59A6
	snd_ret_length_off

Song01_57E2:
	snd_wave 1
	snd_vol_4
	snd_length 16
	note F_2
	note D#2
	note C#2
	note D#2
	note F_2
	note D#2
	note A#2
	note D#2
	snd_ret_length_off

Song01_57F0:
	snd_length_4
	snd_vol_2
	note C#3
	snd_vol_4
	note C#3
	snd_vol_6
	note C#3
	snd_vol_2
	note C_3
	snd_vol_4
	note C_3
	snd_vol_6
	note C_3
	snd_vol_2
	note A#2
	snd_vol_4
	note A#2
	snd_vol_6
	note A#2
	snd_length_8
	snd_vol_2
	note A#2
	note A#2
	note A#2
	snd_length_off
	note A#2, 4
	snd_ret

Song01_580C:
	snd_length_4
	note C_3
	note C_3
	note C_3
	note C_3
	note C_3
	note C_2
	note D#2
	note F_2
	snd_call 5, Song01_5B4D
	note F_2
	note G_2
	note A#2
	snd_ret_length_off

Song01_Ch4:
	snd_duty_env_len $01, $81, $80
	snd_length_4
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_length_8
	note NOISE_7
	snd_length_4
	note NOISE_5
	note NOISE_5
	snd_length_8
	note NOISE_5
	snd_length_4
	note NOISE_7
	note NOISE_7
	note NOISE_7
	note NOISE_6
	note NOISE_5
	note NOISE_4
	note NOISE_2
	snd_length_off
	snd_call_4 Song01_58B4
	snd_call_2 Song01_5883
	snd_call 12, Song01_58A9
	snd_call_2 Song01_5883
	snd_call_2 Song01_58A9
	note NOISE_15, 32
	snd_call_4 Song01_58B4
	snd_length_4
	snd_vol_8
	snd_call_1 Song01_5947
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_length_off
	note NOISE_7, 20
	snd_length_4
	snd_call_1 Song01_5947
	snd_vol_9
	note NOISE_7
	snd_vol_6
	note NOISE_7
	snd_length_8
	snd_vol_3
	note NOISE_7
	snd_length_4
	snd_vol_9
	note NOISE_7
	snd_vol_6
	note NOISE_7
	snd_length_off
	snd_vol_3
	note NOISE_7, 8
	snd_call_16 Song01_5879
	snd_call 32, Song01_58A9
	snd_call_16 Song01_58A9
	snd_call_8 Song01_5879
	snd_jump Song01_Ch4

Song01_5879:
	snd_length_4
	snd_vol_8
	note NOISE_15
	snd_vol_4
	note NOISE_15
	snd_vol_8
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_ret_length_off

Song01_5883:
	snd_length_4
	snd_vol_9
	note NOISE_9
	snd_vol_5
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_vol_9
	note NOISE_7
	snd_vol_5
	note NOISE_7
	snd_vol_2
	note NOISE_7
	snd_vol_9
	note NOISE_9
	snd_vol_5
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_vol_8
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_8
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_length_2
	snd_vol_8
	note NOISE_7
	note NOISE_7
	snd_vol_4
	note NOISE_7
	note NOISE_7
	snd_vol_9
	note NOISE_7
	note NOISE_7
	snd_ret_length_off

Song01_58A9:
	snd_length_4
	snd_vol 10
	note NOISE_14
	snd_vol_3
	note NOISE_14
	snd_vol_8
	note NOISE_9
	snd_vol_3
	note NOISE_3
	snd_ret_length_off

Song01_58B4:
	snd_length_8
	snd_vol 12
	note NOISE_14
	snd_vol_3
	note NOISE_14
	snd_vol_9
	note NOISE_9
	snd_vol_5
	note NOISE_1
	snd_vol 10
	note NOISE_14
	snd_length_4
	snd_vol_3
	note NOISE_14
	note NOISE_3
	snd_length_8
	snd_vol_9
	note NOISE_9
	snd_vol_5
	note NOISE_1
	snd_ret_length_off

Song01_58CB:
	snd_vol_2

Song01_58CC:
	note G#4
	snd_vol_4
	note G#4
	snd_vol_6
	note G#4
	snd_vol_8
	note G#4
	snd_ret

Song01_58D4:
	snd_vol_2
	note G_4
	snd_vol_4
	note G_4
	snd_vol_6
	note G_4
	snd_vol_8
	note G_4
	snd_ret

Song01_58DD:
	snd_length_12
	note G#4
	note G_4
	note G#4
	note G_4
	snd_length_8
	note F_4
	note C_4
	snd_length_4
	note D#4
	note F_4
	snd_length_8
	note D#4
	snd_length_4
	snd_ret

Song01_58EC:
	snd_vol_2

Song01_58ED:
	note D#4
	snd_vol_4
	note D#4
	snd_vol_6
	note D#4
	snd_vol_8
	note D#4
	snd_ret

Song01_58F5:
	snd_vol_2
	note C#4
	snd_vol_4
	note C#4
	snd_vol_6
	note C#4
	snd_vol_8
	note C#4
	snd_ret

Song01_58FE:
	snd_length_4

Song01_58FF:
	note F_2
	note F_2
	note F_2
	note C_2
	note D#2
	note C_2
	note D#2
	note F_2
	snd_ret

Song01_5908:
	snd_length_4
	note C#4
	note C#4
	note C#4
	note C#4
	snd_vol_6
	note C#4
	snd_vol_3
	note C#4
	snd_vol_9
	note F_4
	snd_vol_5
	note F_4
	snd_vol_9
	snd_ret

Song01_5917:
	snd_vol_7
	note C_4
	snd_vol_4
	note G#3
	snd_vol_7
	note D#4
	snd_vol_4
	note C_4
	snd_vol_7
	snd_ret

Song01_5921:
	snd_vol_7
	note F_4
	snd_vol_4
	note D#4
	snd_vol_7
	note G#4
	snd_vol_4
	note F_4
	snd_vol_7
	snd_ret

Song01_592B:
	snd_length_4
	note F_4
	note F_4
	note F_4
	note F_4
	snd_vol_6
	note F_4
	snd_vol_3
	note F_4
	snd_vol_9
	note G#4
	snd_vol_5
	note G#4
	snd_vol_9
	note G_4
	snd_ret

Song01_593B:
	snd_call_1 Song01_58FE
	note C#2
	note C#2
	note G#2
	note F_2
	note D#2
	note D#2
	note A#2
	note G_2
	snd_ret

Song01_5947:
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_12
	note NOISE_5
	snd_length_8
	note NOISE_5
	snd_length_4
	snd_ret

Song01_5950:
	snd_call_3 Song01_55C4
	snd_call_1 Song01_596C
	snd_transpose_7
	snd_call_3 Song01_55C4
	snd_call_1 Song01_596C
	snd_transpose_0
	snd_ret

Song01_595F:
	snd_call_1 Song01_56E8
	snd_transpose_12
	snd_call_1 Song01_596C
	snd_transpose_7
	snd_call_1 Song01_56E8
	snd_transpose_add 12

Song01_596C:
	snd_duty12_env $93
	snd_length_2
	snd_vol_7
	note G#3
	snd_vol_4
	rest
	snd_vol_7
	note A#3
	snd_vol_4
	note G#3
	snd_vol_7
	note C#4
	snd_vol_4
	note A#3
	snd_vol_7
	note F_4
	snd_vol_4
	note C#4
	snd_vol_7
	note G#4
	snd_vol_4
	note F_4
	snd_vol_7
	note A#4
	snd_vol_4
	note G#4
	snd_vol_7
	note C#5
	snd_vol_4
	note A#4
	snd_ret_length_off

Song01_598C:
	snd_length_12
	note C_4
	note A#3
	note C_4
	note A#3
	snd_length_off
	note G#3, 16
	snd_duty50_env $55
	snd_ret

Song01_5997:
	rest 5
	snd_length_4
	note D#4
	note F_4
	snd_length_8
	note D#4
	snd_length_4
	snd_ret

Song01_59A0:
	note G#2
	snd_ret

Song01_59A2:
	note F_2
	snd_ret

Song01_59A4:
	note C_2
	snd_ret

Song01_59A6:
	note D#2
	snd_ret

Song01_59A8:
	note A#2
	snd_ret

Song01_59AA:
	note C#2
	snd_ret

Song01_59AC:
	snd_length_4
	note A#2
	note A#2
	note A#2
	snd_length 20
	note A#2
	snd_length_4
	snd_ret

Song02_Ch1:
	snd_duty12_env $81
	snd_vibrato 2, 0, 2
	snd_call_1 Song02_5BE1
	note G_3

Song02_59BF:
	snd_length_4
	snd_call_1 Song02_5B66
	snd_call_1 Song02_5B85
	snd_duty12_env $63
	snd_length_8
	note D_4
	note D_4
	note D_4
	snd_duty12_env $81
	snd_call_1 Song02_5BE1
	snd_call_1 Song02_5B65
	snd_call_1 Song02_5B85
	snd_call_1 Song02_5B7C
	note G#3
	snd_length_8
	note G#3
	note G#3
	note A_3
	snd_length_4
	note A_3
	snd_call_3 Song02_5A1C
	rest 4
	snd_length_8
	note G_4
	note G_4
	snd_length_4
	note F_4
	snd_length_8
	note E_4
	snd_length_4
	rest
	snd_length_8
	note F_4
	note F_4
	snd_length_4
	note E_4
	snd_length_8
	note D_4
	snd_call_3 Song02_5A1C
	snd_length_4
	rest
	snd_duty12_env $83
	note E_4
	snd_duty12_env $43
	note E_4
	snd_duty12_env $24
	note E_4
	snd_duty12_env $83
	note E_4
	snd_duty12_env $43
	note E_4
	snd_duty12_env $83
	note E_4
	snd_length_12
	note E_4
	snd_duty12_env $53
	snd_length_8
	note E_4
	snd_duty12_env $34
	note E_4
	snd_duty12_env $15
	note E_4
	snd_jump Song02_59BF

Song02_5A1C:
	snd_duty12_env $63
	snd_length_4
	rest
	snd_length_12
	note D_4
	note E_4
	note F_4
	snd_length_8
	note D_4
	note E_4
	note D_4
	snd_ret_length_off

Song02_Ch2:
	snd_duty12_env $45
	snd_vibrato 2, 0, 2
	snd_pan_right
	snd_call_1 Song02_5B93

Song02_5A33:
	snd_call_1 Song02_5BA4
	note B_3
	note B_3
	note B_3
	snd_duty12_env $45
	snd_pan_left
	snd_call_1 Song02_5B93
	snd_call_1 Song02_5BA4
	note D_3
	note D_3
	note D_3
	snd_length_4
	note D_3
	note D#3
	snd_length_8
	note D#3
	note D#3
	note E_3
	snd_length_4
	note E_3
	snd_call_3 Song02_5A84
	rest 4
	note D_4, 8
	note D_4, 24
	snd_length_8
	note A_3
	note A_3
	snd_length_4
	note A_3
	snd_length_8
	note A_3
	snd_call_3 Song02_5A84
	snd_length_4
	rest
	snd_duty12_env $83
	note G#3
	snd_duty12_env $43
	note G#3
	snd_duty12_env $24
	note G#3
	snd_duty12_env $83
	note A_3
	snd_duty12_env $43
	note A_3
	snd_duty12_env $83
	note A#3
	snd_length_12
	note B_3
	snd_duty12_env $53
	snd_length_8
	note B_3
	snd_duty12_env $34
	note B_3
	snd_duty12_env $15
	note B_3
	snd_jump Song02_5A33

Song02_5A84:
	snd_duty12_env $63
	snd_length_4
	rest
	snd_length_12
	note A#3
	note A#3
	note A#3
	snd_length_8
	note A#3
	note A#3
	note A#3
	snd_ret_length_off

Song02_Ch3:
	snd_duty_env_len $E7, $81, $41
	snd_vol_4
	snd_transpose_12
	snd_wave 2
	rest 36

Song02_5A9B:
	snd_call_1 Song02_5B59
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 4
	note G_2, 36
	snd_call_1 Song02_5B59
	snd_length_4
	note G_2
	snd_length_8
	note G_2
	note G_2
	note G_2
	snd_length_4
	note G_2
	note G#2
	snd_length_8
	note G#2
	note G#2
	note A_2
	snd_length_4
	note A_2
	snd_length_4
	snd_call_16 Song01_59A8
	snd_call 15, Song01_59A4
	note C_3
	snd_call_13 Song01_5B4D
	note G_3
	note G_2
	note G_3
	snd_call_2 Song02_5B4F
	snd_call_16 Song01_59A8
	snd_call_13 Song01_59A4
	note C_3
	note C_2
	note C_3
	snd_call_13 Song01_5B4D
	note G_3
	note G_2
	note G_3
	snd_length_off
	note E_2, 4
	note E_2, 12
	note E_2, 8
	note E_2, 4
	note E_2, 36
	snd_jump Song02_5A9B

Song02_Ch4:
	snd_duty12_env $71
	rest 24
	snd_vol_7
	snd_length_4
	note NOISE_7
	note NOISE_7
	note NOISE_7

Song02_5AF0:
	snd_length_4
	snd_call_13 Song02_5B40
	snd_duty50_env $71
	note NOISE_13
	snd_duty12_env $41
	note NOISE_1
	snd_duty12_env $72
	note NOISE_7
	snd_length_off
	note NOISE_7, 24
	snd_length_4
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_call 12, Song02_5B40
	snd_duty12_env $71
	note NOISE_7
	snd_length_8
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_4
	note NOISE_13
	snd_call_4 Song02_63B2
	note NOISE_6
	note NOISE_6
	note NOISE_5
	note NOISE_5
	snd_call 28, Song02_5B33
	snd_duty50_env $71
	note NOISE_13
	note NOISE_13
	snd_vol_4
	note NOISE_13
	snd_vol_2
	note NOISE_13
	snd_duty12_env $72
	note NOISE_7
	snd_duty12_env $41
	note NOISE_7
	snd_duty12_env $72
	note NOISE_7
	snd_length_off
	note NOISE_7, 36
	snd_jump Song02_5AF0

Song02_5B33:
	snd_duty50_env $71
	note NOISE_13
	snd_duty12_env $31
	note NOISE_13
	snd_duty12_env $52
	note NOISE_7
	snd_duty12_env $31

Song02_5B3E:
	note NOISE_7
	snd_ret

Song02_5B40:
	snd_duty50_env $61
	note NOISE_13
	snd_duty12_env $31
	note NOISE_1
	snd_duty12_env $52
	note NOISE_7
	snd_duty12_env $61
	note NOISE_1
	snd_ret

Song01_5B4D:
	note G_2
	snd_ret

Song02_5B4F:
	note D_2
	note D_2
	note D_3
	snd_call_4 Song02_63B4
	note D_3
	snd_ret

Song02_5B57:
	note A_2
	snd_ret

Song02_5B59:
	snd_length_8
	snd_call_8 Song02_5B57
	snd_call_8 Song01_5B4D
	snd_call_8 Song01_59A2
	snd_ret

Song02_5B64:
	snd_length_4

Song02_5B65:
	note G_3

Song02_5B66:
	snd_duty_env_len $C0, $82, $80
	rest
	note A_3
	note C_4
	note D_4
	snd_length_12
	note E_4
	snd_length_8
	note A_3
	snd_length_4
	note A_3
	note C_4
	note D_4
	snd_length_8
	note E_4
	snd_length_4
	note D_4
	note C_4
	snd_ret

Song02_5B7C:
	snd_duty12_env $63
	snd_length_8
	note G_3
	note G_3
	note G_3
	snd_length_4

Song02_5B83:
	note G_3
	snd_ret

Song02_5B85:
	note D_4
	snd_call_1 Song02_5B7C
	note G_3
	snd_length_8
	note G_3
	note G_3
	note G_3
	snd_call_1 Song02_5B64
	note G_4
	snd_ret

Song02_5B93:
	snd_length_3
	rest
	snd_length_2
	note G_3
	note G#3
	snd_length_4
	note A_3
	note C_4
	note A_3
	snd_length_8
	note D_4
	snd_length_4
	note C_4
	note A_3
	snd_length_1
	note G_3
	snd_ret_pan_both

Song02_5BA4:
	snd_duty_env_len $C0, $45, $80
	snd_pan_left
	snd_call_1 Song02_5BCB
	note D_4
	snd_pan_both
	snd_duty12_env $63
	snd_length_8
	note D_3
	note D_3
	note D_3
	snd_length_4
	note D_3
	note D_3
	snd_length_8
	note D_3
	note D_3
	note D_3
	snd_length_4
	note D_3
	snd_duty_env_len $C0, $45, $80
	snd_pan_right
	snd_call_1 Song02_5BCB
	note G_4
	snd_pan_both
	snd_duty12_env $63
	snd_length_8
	snd_ret

Song02_5BCB:
	snd_length_3
	rest
	snd_length_4
	rest
	note A_3
	note C_4
	note D_4
	snd_length_12
	note E_4
	snd_length_8
	note A_3
	snd_length_4
	note A_3
	note C_4
	note D_4
	snd_length_8
	note E_4
	snd_length_4
	note D_4
	note C_4
	snd_length_1
	snd_ret

Song02_5BE1:
	snd_length_2
	note G_3
	note G#3
	snd_duty12_env $82
	snd_length_4
	note A_3
	note C_4
	note A_3
	snd_length_8
	note D_4
	snd_length_4
	note C_4
	note A_3
	snd_ret

Song03_Ch1:
	snd_length_4
	rest

Song03_5BF2:
	rest
	snd_length_off
	snd_duty_env_len $C0, $72, $80
	snd_transpose_0
	rest 120
	snd_vol_9
	snd_length_4
	note G#3
	note A_3
	snd_length_3
	note C_4
	note A_3
	snd_vol_6
	snd_call_7 Song03_5CF7
	snd_length_4
	note C_4
	snd_vol_7
	note G_3
	note F_3
	snd_length_off
	note D_3, 60
	snd_duty12_env $94
	snd_call_2 Song03_5CFA
	snd_transpose_add 5
	snd_call_2 Song03_5CFA
	snd_length_4
	snd_call_2 Song03_5C20
	rest
	snd_jump Song03_5BF2

Song03_5C20:
	snd_transpose_0
	snd_call_1 Song03_5C26
	snd_transpose 5

Song03_5C26:
	snd_duty_env_len $C0, $84, $80
	note C_3
	note C#3
	note D_3
	snd_length_12
	note F_3
	note D_3
	snd_duty12_env $83
	note G_3
	snd_length_8
	note G_3
	snd_length_4
	note G_3
	note F_3
	snd_ret

Song03_Ch2:
	snd_length_4
	rest

Song03_5C3B:
	rest
	snd_length_off
	snd_duty_env_len $C0, $75, $80
	snd_transpose_0
	rest 120
	snd_length_4
	rest
	snd_pan_left
	snd_vol_4
	note G#3
	note A_3
	snd_length_3
	snd_call_8 Song03_5CF7
	snd_length_4
	note C_4
	note G_3
	note F_3
	snd_length_off
	note D_3, 56
	snd_pan_both
	snd_duty12_env $94
	snd_call_2 Song03_5D0A
	snd_transpose_add 5
	snd_call_2 Song03_5D0A
	snd_length_4
	snd_call_2 Song03_5C68
	rest
	snd_jump Song03_5C3B

Song03_5C68:
	snd_transpose_0
	snd_call_1 Song03_5C6E
	snd_transpose 5

Song03_5C6E:
	snd_duty_env_len $C0, $84, $80
	note G_2
	note G#2
	note A_2
	snd_length_12
	note C_3
	note A_2
	snd_duty12_env $83
	note D_3
	snd_length_8
	note D_3
	snd_length_4
	note D_3
	note C_3
	snd_ret

Song03_Ch3:
	snd_duty_env_len $E7, $81, $41

Song03_5C85:
	snd_vol_2
	snd_transpose_12
	snd_wave 2
	snd_length_4
	note C_2
	note C#2
	snd_call_4 Song03_5CDC
	snd_call_1 Song03_5CC6
	snd_length_4
	note F_2
	note F#2
	snd_transpose_add 5
	snd_call_1 Song03_5CC6
	snd_transpose_12
	snd_length_4
	snd_call_1 Song03_5CB4
	note F_2
	note F#2
	snd_transpose 17
	snd_call_1 Song03_5CB6
	snd_transpose_12
	snd_call_1 Song03_5CB4
	note F_2
	note F#2
	snd_transpose 17
	snd_call_1 Song03_5CB6
	snd_jump Song03_5C85

Song03_5CB4:
	note C_2
	note C#2

Song03_5CB6:
	snd_vol_2
	note D_2
	snd_length_12
	note F_2
	snd_length_8

Song03_5CBB:
	note D_2
	snd_vol_4
	note D_2
	snd_vol_2
	note D_2
	snd_vol_4
	note D_2
	snd_vol_2
	note D_2
	snd_length_4
	snd_ret

Song03_5CC6:
	snd_call_1 Song03_5CB6
	note C_2
	note C#2
	snd_call_1 Song03_5CDC
	snd_call_1 Song03_5CB6
	note C_2
	note C#2

Song03_5CD3:
	snd_length_8
	snd_vol_2
	note D_2
	snd_vol_4
	note D_2
	snd_vol_2
	snd_jump Song03_5CBB

Song03_5CDC:
	snd_call_1 Song03_5CD3
	note C_2
	note C#2
	snd_ret

Song03_Ch4:
	snd_duty12_env $71
	snd_length_4
	note NOISE_5
	note NOISE_5
	snd_length_8

Song03_5CE8:
	snd_duty50_env $81
	note NOISE_13
	snd_duty50_env $41
	note NOISE_2
	snd_duty50_env $72
	note NOISE_8
	snd_duty50_env $41
	note NOISE_2
	snd_jump Song03_5CE8

Song03_5CF7:
	note C_4
	note A_3
	snd_ret

Song03_5CFA:
	snd_length_4
	note C_3
	note C#3
	note D_3
	snd_length_off
	note F_3, 12
	note D_3, 40
	note C_3, 4
	note C#3, 4
	note D_3, 56
	snd_ret

Song03_5D0A:
	snd_length_4
	note G_2
	note G#2
	note A_2
	snd_length_off
	note C_3, 12
	note A_2, 40
	note G_2, 4
	note G#2, 4
	note A_2, 56
	snd_ret

Song04_Ch1:
	snd_duty12_env $48
	snd_length_2
	note C#5
	note D_5
	note D#5
	snd_length_off
	snd_slide_down 2, 0, 111, 2, 0
	note E_4, 232
	note D_3, 8
	note E_3, 8
	note G_5, 8

Song04_5D2F:
	snd_call_2 Song04_5D65
	snd_duty12_env $83
	snd_call_1 Song04_605F
	snd_slide_down 4, 0, 111, 2, 0
	note G_4, 128
	note G_5, 8
	snd_call_2 Song04_5D65
	snd_duty12_env $83
	snd_call_1 Song04_5FD4
	note A_3, 32
	note A_3, 10
	note A_3, 11
	note A#3, 11
	snd_transpose 2
	snd_call_1 Song04_605F
	snd_slide_down 4, 0, 127, 2, 0
	note G_4, 248
	rest 16
	snd_transpose_all 0
	snd_jump Song04_5D2F

Song04_5D65:
	snd_duty25_env $85
	note E_3, 13
	snd_call_1 Song04_609C
	snd_duty12_env $65
	snd_call_1 Song04_6081
	snd_vibrato_delay 3, 0, 3, 4
	note G_4, 24
	snd_vibrato_off
	snd_duty25_env $85
	note A_3, 13
	snd_call_1 Song04_609C
	snd_duty12_env $64
	note A_2, 16
	snd_length_8
	note A_2
	note B_2
	note B_2
	note C_3
	note D_3
	note E_3
	snd_duty12_env $62
	note G_5
	snd_ret_length_off

Song04_Ch2:
	snd_duty12_env $48
	snd_length_2
	note G#4
	note A_4
	note A#4
	snd_length_off
	snd_slide_down 2, 0, 111, 2, 0
	note B_3, 232
	note D_2, 8
	note E_2, 8
	note D_5, 8

Song04_5DA4:
	snd_call_1 Song04_6006
	snd_call_1 Song04_608F
	snd_slide_down 4, 0, 111, 2, 0
	note E_4, 128
	note D_5, 8
	snd_call_1 Song04_6006
	note E_3, 32
	note E_3, 10
	note E_3, 11
	note F_3, 11
	snd_transpose 2
	snd_call_1 Song04_6017
	note E_3, 16
	snd_transpose 14
	snd_call_1 Song04_5FA3
	snd_transpose 2
	snd_duty12_env $83
	snd_call_1 Song04_6017
	snd_call_1 Song04_608F
	snd_slide_down 4, 0, 127, 2, 0
	note E_4, 248
	rest 16
	snd_transpose_all 0
	snd_jump Song04_5DA4

Song04_5DE4:
	snd_duty25_env $85
	note B_2, 13
	snd_call_1 Song04_60A7
	rest 22
	snd_pan_right
	snd_duty12_env $37
	snd_call_1 Song04_6081
	snd_vibrato_delay 4, 0, 4, 2
	note G_4, 13
	snd_vibrato_off
	snd_pan_both
	snd_duty25_env $85
	note E_3, 13
	snd_call_1 Song04_60A7
	rest 18
	snd_pan_left
	snd_duty12_env $37
	note A_2, 16
	snd_length_8
	note A_2
	note B_2
	note B_2
	note C_3
	note D_3
	snd_length_off
	note E_3, 1
	snd_duty12_env $62
	note D_5, 8
	snd_ret_pan_both

Song04_Ch3:
	snd_transpose_12
	snd_duty_env_len $80, $40, $00
	snd_wave 2
	snd_vibrato_preset1 2
	snd_vol_5
	snd_length_2
	note E_4
	note F_4
	note F#4
	snd_length_off
	snd_call 32, Song04_6047

Song04_5E2B:
	snd_transpose_12
	snd_call_1 Song04_6032
	snd_call 31, Song04_5F99
	snd_call 17, Song04_5F9E
	snd_call_1 Song04_6032
	snd_call 28, Song04_5F99
	note A_2, 8
	rest 2
	note A_2, 9
	rest 2
	note A_2, 9
	rest 2
	snd_transpose_add 2
	snd_call_1 Song04_6035
	snd_call 31, Song04_5F99
	snd_call 33, Song04_5F9E
	snd_jump Song04_5E2B

Song04_5E5A:
	snd_call_1 Song04_6047
	snd_call_1 Song04_604C
	snd_call_1 Song04_5F99
	note E_2, 13
	rest 3
	snd_call_1 Song04_604C
	note B_2, 5
	rest 3
	snd_call_1 Song04_605A
	snd_call_2 Song04_5F99
	note F#2, 5
	rest 3
	note F#2, 5
	rest 3
	snd_call_1 Song04_605A
	note D_2, 5
	rest 3
	snd_call_1 Song04_6047
	note A_2, 13
	rest 3
	snd_call_1 Song04_5F99
	note B_2, 5
	rest 3
	note B_2, 5
	rest 3
	note C_3, 5
	rest 3
	note D_3, 5
	rest 3
	note E_3, 5
	rest 3
	snd_jump Song04_605A

Song04_Ch4:
	snd_duty12_env $81
	snd_length_1
	note NOISE_4
	rest
	note NOISE_3
	rest
	note NOISE_2
	rest
	snd_length_off
	snd_call_3 Song04_5F6B
	snd_call_1 Song04_5F48

Song04_5EB4:
	snd_call_3 Song04_5F6B
	snd_call_1 Song04_5F48
	snd_call_3 Song04_5F6B
	snd_call_1 Song04_5F2E
	snd_call_7 Song04_5F6B
	snd_call_1 Song04_5F05
	snd_call_1 Song04_5F6B
	snd_call_1 Song04_5F48
	snd_call_3 Song04_5F6B
	snd_call_1 Song04_5F48
	snd_call_3 Song04_5F6B
	snd_call_1 Song04_5F2E
	snd_call_7 Song04_5F6B
	snd_call_1 Song04_606A
	snd_duty12_env $A1
	snd_call_1 Song04_6077
	snd_length_2
	snd_call_2 Song04_607E
	snd_length_off
	snd_duty12_env $B1
	note NOISE_14, 8
	rest 2
	note NOISE_9, 9
	rest 2
	note NOISE_9, 9
	rest 2
	snd_call_7 Song04_5F6B
	snd_call_1 Song04_5F05
	snd_call_3 Song04_5F6B
	snd_call_1 Song04_5F48
	snd_jump Song04_5EB4

Song04_5F05:
	snd_call_1 Song04_606A
	snd_length_2
	snd_duty12_env $B1
	note NOISE_9
	rest
	snd_duty12_env $71
	note NOISE_2
	rest
	snd_length_off
	snd_call_1 Song04_5F94
	snd_duty12_env $A1
	note NOISE_14, 5
	rest 3
	snd_duty12_env $71
	snd_call_1 Song04_5F94
	snd_length_2
	snd_duty12_env $A1
	note NOISE_9
	rest
	snd_duty12_env $71
	note NOISE_2
	rest
	note NOISE_3
	rest
	note NOISE_2
	rest
	snd_ret

Song04_5F2E:
	snd_length_2
	snd_duty12_env $A1
	note NOISE_10
	rest
	snd_call_6 Song04_607E
	snd_length_1
	note NOISE_8
	rest
	note NOISE_8
	rest
	snd_length_2
	snd_call_2 Song04_607C
	note NOISE_8
	rest
	note NOISE_9
	rest
	note NOISE_8
	rest
	note NOISE_7
	rest
	snd_ret_length_off

Song04_5F48:
	snd_call_1 Song04_606A
	snd_duty12_env $B1
	snd_call_1 Song04_6077
	snd_length_2
	snd_duty12_env $71
	note NOISE_2
	rest
	snd_length_1
	snd_duty12_env $B1
	snd_call_2 Song04_607E
	snd_length_off
	snd_call_2 Song04_6077
	snd_length_2
	snd_call_2 Song04_607E
	snd_length_off
	snd_duty12_env $F1
	note NOISE_5, 5
	rest 3
	snd_ret

Song04_5F6B:
	snd_length_2
	snd_duty12_env $B1
	note NOISE_14
	rest
	snd_duty12_env $71
	note NOISE_2
	rest
	snd_length_off
	snd_call_1 Song04_5F94
	snd_duty12_env $A1
	snd_call_1 Song04_6077
	snd_duty12_env $71
	snd_call_1 Song04_5F94
	snd_duty12_env $A1
	note NOISE_14, 5
	rest 3
	snd_duty12_env $71
	snd_call_1 Song04_5F94
	snd_duty12_env $A1
	snd_call_1 Song04_6077
	snd_duty12_env $71

Song04_5F94:
	note NOISE_2, 5
	rest 3
	snd_ret

Song04_5F99:
	note A_2, 5
	rest 3
	snd_ret

Song04_5F9E:
	note C_3, 5
	rest 3
	snd_ret

Song04_5FA3:
	snd_duty12_env $71
	note C_5, 5
	snd_duty12_env $42
	note A_3, 3
	snd_duty12_env $71
	note B_4, 5
	snd_duty12_env $42
	note C_5, 3
	snd_duty12_env $71
	note G_4, 5
	snd_duty12_env $42
	note B_4, 3
	snd_duty12_env $71
	note A_4, 5
	snd_duty12_env $42
	note G_4, 3
	snd_duty12_env $71
	note E_4, 5
	snd_duty12_env $42
	note A_4, 3
	snd_duty12_env $71
	note G_4, 5
	snd_duty12_env $42
	note E_4, 3
	snd_ret

Song04_5FD4:
	snd_call_1 Song04_5FDE
	note A_3, 16
	snd_call_1 Song04_5FA3
	snd_duty12_env $83

Song04_5FDE:
	snd_call_1 Song04_5FFD
	snd_call_1 Song04_6001
	note G_3, 13
	rest 3
	note G_3, 16
	rest 8
	note G_3, 16
	rest 8
	note F#3, 13
	rest 3
	note F#3, 16
	rest 8
	note F#3, 16
	rest 8
	snd_ret

Song04_5FFD:
	note A_3, 13
	rest 3

Song04_6001:
	note A_3, 16
	rest 8
	snd_ret

Song04_6006:
	snd_call_2 Song04_5DE4
	snd_duty12_env $83
	snd_call_1 Song04_6017
	note E_3, 16
	snd_transpose_12
	snd_call_1 Song04_5FA3
	snd_transpose_0
	snd_duty12_env $83

Song04_6017:
	note E_3, 13
	rest 3
	note E_3, 16
	rest 8
	note E_3, 16
	rest 8
	snd_call_1 Song04_6026

Song04_6026:
	note D_3, 13
	rest 3
	snd_call_1 Song04_602D

Song04_602D:
	note D_3, 16
	rest 8
	snd_ret

Song04_6032:
	snd_call_2 Song04_5E5A

Song04_6035:
	snd_call 23, Song04_5F99
	note A_2, 13
	rest 3
	snd_call_1 Song04_5F99
	snd_call_1 Song04_604F
	note D_2, 5
	rest 3

Song04_6047:
	note E_2, 5
	rest 3
	snd_ret

Song04_604C:
	snd_call_1 Song04_6047

Song04_604F:
	note F#2, 5
	rest 3
	note F#2, 5
	rest 3
	snd_call_1 Song04_605A

Song04_605A:
	note G_2, 5
	rest 3
	snd_ret

Song04_605F:
	snd_call_1 Song04_5FD4
	snd_call_1 Song04_5FFD
	note B_3, 16
	snd_duty12_env $48
	snd_ret

Song04_606A:
	snd_length_2
	snd_duty12_env $B1
	note NOISE_14
	rest
	snd_duty12_env $71
	note NOISE_2
	rest
	snd_length_off
	snd_jump Song04_5F94

Song04_6077:
	note NOISE_9, 5
	rest 3
	snd_ret

Song04_607C:
	note NOISE_10
	rest

Song04_607E:
	note NOISE_9
	rest
	snd_ret

Song04_6081:
	snd_slide 0, 0, 7, 5, 0
	note G_4, 16
	snd_call_3 Song04_608C

Song04_608C:
	note A_4, 8
	snd_ret

Song04_608F:
	note E_3, 13
	rest 3
	note E_3, 16
	rest 8
	note F#3, 16
	snd_duty12_env $48
	snd_ret

Song04_609C:
	rest 3
	note F#3, 13
	rest 3
	note G_3, 13
	rest 11
	snd_ret

Song04_60A7:
	rest 3
	note C#3, 13
	rest 3
	note D_3, 13
	snd_ret

Song08_Ch1:
	note $E0, 1

Song08_60B2:
	snd_vibrato_off
	snd_duty25_env $A2
	snd_call_2 Song08_6155
	snd_call_2 Song08_60BE
	snd_jump Song08_60B2

Song08_60BE:
	snd_duty50_env $83
	snd_call_1 Song08_62EF
	rest 36
	snd_call_1 Song08_62EF
	rest 24
	snd_call_1 Song08_638C
	snd_call_3 Song08_6304
	snd_duty50_env $83
	snd_length_8
	note F_4
	snd_length_12
	note F_4
	note F#4
	snd_length_off
	snd_duty25_env $63
	note F_3, 16
	note F_3, 8
	note F_3, 12
	note F#3, 24
	snd_call_1 Song08_6309
	note F#4, 24
	snd_duty12_env $63
	note F_5, 12
	note F#5, 4
	note G#5, 12
	snd_duty50_env $83
	rest 12
	note F_4, 8
	note F_4, 12
	note F#4, 16
	snd_duty12_env $71
	snd_call_1 Song08_6314
	note F_6
	note F#6
	snd_length_off
	snd_call_1 Song08_6309
	note F#4, 16
	snd_duty50_env $28
	snd_pan_left
	rest 5
	snd_slide_down 1, 1, 22, 22, 0
	note B_2, 19
	snd_pan_both
	snd_duty50_env $83
	snd_call_1 Song08_638C
	snd_duty50_env $93
	snd_vibrato_preset2 1
	note A#4, 20
	note G#4, 4
	rest 12
	note C#5, 20
	note B_4, 4
	rest 12
	note A#4, 12
	snd_call_1 Song08_6395
	note A#4, 20
	note G#4, 4
	rest 12
	note C#5, 20
	note B_4, 4
	snd_length_12
	rest
	note A#4
	note G#4
	snd_length_off
	snd_duty25_env $92
	note B_4, 8
	note B_4, 12
	note B_4, 4
	note B_4, 8
	note C#5, 4
	note B_4, 8
	note A#4, 4
	snd_duty50_env $63
	snd_call_1 Song08_6322
	note F_4
	note F#4
	snd_ret_length_off

Song08_6155:
	snd_call_1 Song08_62BB
	note F#2, 24
	snd_call_1 Song08_62BB
	note A#2, 24
	snd_ret

Song08_Ch2:
	snd_vibrato_off
	snd_duty25_env $53
	snd_transpose_12
	snd_call_1 Song08_6155
	snd_transpose_7
	snd_duty25_env $92
	snd_call_1 Song08_6155
	snd_transpose_0
	snd_call_2 Song08_6174
	snd_jump Song08_Ch2

Song08_6174:
	snd_duty50_env $83
	snd_call_1 Song08_62CB
	rest 36
	snd_call_1 Song08_62CB
	rest 24
	note C#4, 3
	rest 1
	note C#4, 4
	rest 4
	snd_call_3 Song08_62DB
	snd_duty50_env $83
	note D#4, 8
	note D#4, 12
	note D#4, 12
	snd_duty25_env $63
	note D#3, 16
	note D#3, 8
	note D#3, 12
	note D#3, 24
	snd_call_1 Song08_6378
	note D#4, 24
	snd_duty12_env $63
	note G#4, 12
	note B_4, 4
	note C#5, 12
	snd_duty50_env $83
	rest 12
	note D#4, 8
	note D#4, 12
	note D#4, 16
	snd_duty12_env $35
	snd_pan_right
	rest 5
	snd_call_1 Song08_6314
	snd_length_off
	note F_6, 3
	snd_pan_both
	snd_call_1 Song08_6378
	note D#4, 16
	snd_duty50_env $38
	snd_slide_down 1, 1, 22, 22, 0
	note B_2, 24
	snd_duty50_env $83
	note C#4, 3
	rest 1
	note C#4, 4
	rest 4
	snd_duty50_env $45
	snd_vibrato 3, 0, 3
	snd_pan_right
	rest 7
	snd_call_1 Song08_62E0
	snd_call_1 Song08_6395
	snd_call_1 Song08_62E0
	note G#4, 5
	snd_pan_both
	snd_duty25_env $92
	note C#4, 8
	note C#4, 12
	note C#4, 4
	note C#4, 8
	note F#4, 4
	note F#4, 8
	note C#4, 4
	snd_duty50_env $35
	snd_pan_left
	rest 5
	snd_call_1 Song08_6322
	snd_length_off
	note F_4, 3
	snd_ret_pan_both

Song08_Ch3:
	snd_duty_env_len $00, $40, $00
	snd_vol_4
	snd_wave 3
	snd_call_2 Song08_6248
	snd_vol_4
	snd_call_2 Song08_632E
	snd_jump Song08_Ch3

Song08_621B:
	note F#2, 6
	rest 2
	note F#2, 3
	rest 1
	snd_ret

Song08_6224:
	note C#2, 6
	rest 2
	note C#2, 3
	rest 1
	snd_ret

Song08_622D:
	note E_2, 6
	rest 2
	note E_2, 3
	rest 1
	snd_ret

Song08_6236:
	note C#3, 6
	rest 2
	note C#3, 3
	rest 1
	snd_ret

Song08_623F:
	note B_2, 6
	rest 2

Song07_6243:
	note B_2, 3
	rest 1
	snd_ret

Song08_6248:
	snd_call_1 Song08_629C
	note F#2, 23
	rest 1
	snd_call_1 Song08_629C
	note A#2, 23
	rest 1
	snd_ret

Song08_Ch4:
	note $E0, 1

Song08_6259:
	snd_call_2 Song08_634E
	snd_call_2 Song08_6361
	snd_jump Song08_6259

Song08_6262:
	snd_call_1 Song08_6383
	note NOISE_7, 3
	rest 5
	note NOISE_7, 4
	snd_ret

Song08_626C:
	snd_call_1 Song08_6383
	note NOISE_7, 3
	rest 1
	note NOISE_7, 4
	rest 4
	snd_ret

Song08_6278:
	snd_call_1 Song08_6383
	note NOISE_7, 12
	snd_ret

Song08_627E:
	snd_call_1 Song08_6288
	snd_duty12_env $52
	snd_length_8
	note NOISE_12
	note NOISE_12
	note NOISE_12
	snd_length_off

Song08_6288:
	snd_duty12_env $62
	snd_length_4
	note NOISE_14
	snd_duty12_env $41
	note NOISE_2
	snd_duty12_env $61
	note NOISE_14
	snd_duty12_env $63
	note NOISE_7
	snd_duty12_env $41
	note NOISE_2
	snd_duty12_env $42
	note NOISE_3
	snd_ret_length_off

Song08_629C:
	snd_call_1 Song08_623F
	snd_call_1 Song08_62B1
	note F#2, 7
	rest 1
	note F_2, 7
	rest 1
	note C#2, 7
	rest 1
	snd_call_1 Song08_623F

Song08_62B1:
	snd_call_1 Song05_6650
	note F#2, 3
	rest 1
	snd_jump Song05_6B88

Song08_62BB:
	snd_call_1 Song08_62C3
	snd_length_8
	note F#2
	note F_2
	note C#2
	snd_length_off

Song08_62C3:
	note B_2, 8
	snd_length_4
	note B_2
	note F_2
	note F#2
	note G#2
	snd_ret_length_off

Song08_62CB:
	rest 12
	note D#4, 8
	note D#4, 12
	note D#4, 16
	rest 56
	snd_call_1 Song08_637A
	note D#4, 16
	snd_ret

Song08_62DB:
	snd_duty50_env $41
	note C#3, 4
	snd_ret

Song08_62E0:
	note A#4, 20
	note G#4, 4
	rest 12
	note C#5, 20
	note B_4, 4
	rest 12
	note A#4, 12
	snd_ret

Song08_62EF:
	rest 12
	note F_4, 8
	note F_4, 12
	note F#4, 16
	rest 56
	note F_4, 12
	note F_4, 12
	note F#4, 4
	note G#4, 8
	note F#4, 16
	snd_ret

Song08_6304:
	snd_duty50_env $41
	note F_3, 4
	snd_ret

Song08_6309:
	snd_duty50_env $83
	note F_4, 12
	note F_4, 12
	note F#4, 4
	note G#4, 8
	snd_ret

Song08_6314:
	snd_length_4
	note G#5
	note B_4
	note D#5
	note F#5
	note B_4
	note D#5
	note F_5
	note F#4
	note B_4
	note F_5
	note F#5
	note G#5
	snd_ret

Song08_6322:
	snd_length_4
	note F#3
	note F_3
	note F#3
	note G#3
	note F#3
	note G#3
	note A#3
	note B_3
	note C#4
	note D#4
	snd_ret

Song08_632E:
	snd_call_2 Song08_633D
	snd_call_16 Song08_622D
	snd_call_8 Song08_6224
	snd_call_4 Song08_621B
	rest 48
	snd_ret

Song08_633D:
	snd_call_16 Song08_623F
	snd_call_8 Song08_6B84
	snd_call_7 Song08_6236
	snd_call_1 Song05_7214
	note F_3, 4
	rest 4
	snd_ret

Song08_634E:
	snd_call_1 Song08_627E
	snd_call_1 Song08_6288
	snd_call_1 Song08_627E
	snd_duty12_env $71
	snd_length_4
	note NOISE_4
	note NOISE_4
	note NOISE_4
	note NOISE_5
	note NOISE_5
	note NOISE_2
	snd_ret_length_off

Song08_6361:
	snd_call 15, Song08_6278
	snd_call_1 Song08_626C
	snd_call 15, Song08_6278
	snd_call_1 Song08_626C
	snd_call_13 Song08_6278
	snd_call_1 Song08_6262
	rest 48
	snd_ret

Song08_6378:
	snd_duty50_env $83

Song08_637A:
	note D#4, 12
	note D#4, 12

Song06_637E:
	note D#4, 4
	note D#4, 8
	snd_ret

Song08_6383:
	snd_duty12_env $81
	note NOISE_14, 8
	note NOISE_14, 4
	snd_duty12_env $53
	snd_ret

Song08_638C:
	note G#4, 3
	rest 1
	note G#4, 4
	rest 4
	snd_ret

Song08_6395:
	note G#4, 12
	note A#4, 8
	note B_4, 4
	note A#4, 8
	note G#4, 4
	rest 12
	note A#3, 8
	note B_3, 4
	note A#3, 8
	note G#3, 4
	rest 12
	note A#3, 8
	note B_3, 4
	note C#4, 12
	snd_ret

Song02_63B2:
	note NOISE_7
	snd_ret

Song02_63B4:
	note D_2
	snd_ret

Song11_Ch1:
	snd_duty12_env $81
	snd_vibrato_off
	snd_call_1 Song11_66D6
	snd_call_1 Song11_66F1
	snd_call_1 Song11_671D
	note D#4
	note C_4
	snd_call_1 Song11_671D
	note G#4
	note G_4
	snd_length_off
	snd_call_4 Song11_649C
	snd_transpose -7
	snd_call_2 Song11_649C
	note $E0, 1
	snd_transpose_0
	snd_duty12_env $92
	note G_3, 24
	note G_3, 12
	snd_length_4
	note G_3
	note G_3
	note G_3
	snd_length_off

Song11_63E0:
	snd_call_1 Song11_6429
	snd_transpose 9
	snd_call_2 Song11_649C
	snd_transpose_0
	snd_duty12_env $83
	note A_3, 8
	note A_3, 12
	note A_3, 16
	snd_call_1 Song11_6738
	snd_length_off
	snd_call_1 Song11_6429
	snd_duty12_env $82
	rest 12
	snd_length_4
	note G_5
	note D_5
	note C_5
	snd_length_8
	note D_5
	snd_length_4
	note C_5
	note A_4
	note G_4
	note E_4
	snd_length_off
	note C_5, 8
	note A_4, 16
	snd_duty12_env $53
	note A_4, 12
	snd_duty12_env $24
	note A_4, 12
	snd_duty12_env $82
	snd_call_1 Song11_679D
	note E_4, 24
	rest 12
	note G_5, 4
	snd_call_1 Song11_6777
	snd_length_4
	note C_4
	note A_3
	snd_length_off
	snd_jump Song11_63E0

Song11_6429:
	snd_call_1 Song11_67C3
	snd_duty12_env $83
	note D#4, 2
	note E_4, 14
	note D#4, 2
	note E_4, 10
	note D#4, 2
	note E_4, 6
	snd_call_1 Song11_67D1
	snd_call_1 Song11_67C3
	snd_duty12_env $83
	note E_4, 16
	note E_4, 12
	snd_call_1 Song11_6738
	snd_duty50_env $72
	note D_4
	snd_duty50_env $43
	note C_4
	snd_duty50_env $72
	note E_4
	snd_duty50_env $43
	note D_4
	snd_duty50_env $72
	note G_4
	snd_duty50_env $43
	note E_4
	snd_duty12_env $83
	snd_length_off
	snd_call_1 Song11_67C5
	snd_duty12_env $83
	note E_4, 16
	note A_4, 8
	snd_call_1 Song11_67D1
	snd_vibrato_off
	snd_length_2
	snd_duty50_env $72
	note C_4
	snd_duty50_env $43
	rest
	snd_duty50_env $72
	note B_3
	snd_duty50_env $43
	note C_4
	snd_duty50_env $72
	note G_3
	snd_duty50_env $43
	note B_3
	snd_duty12_env $83
	snd_length_12
	note A_4
	snd_length_8
	note G_4
	snd_length_4
	note E_4
	snd_length_12
	note G_4
	note E_4
	snd_length_8
	note D_4
	snd_length_4
	note C_4
	snd_length_8
	note D_4
	snd_length_4
	note E_4
	snd_length_2
	note C#4
	snd_length_off
	note D_4, 6
	snd_length_4
	note C_4
	note A_3
	note G_3
	note C_4
	snd_ret_length_off

Song11_649C:
	snd_duty12_env $91
	note C_3, 8
	note D#2, 4
	snd_duty12_env $94
	note C_3, 8
	snd_duty12_env $91
	note C_3, 4
	snd_ret

Song11_Ch2:
	snd_duty12_env $56
	snd_pan_right
	rest 5
	snd_call_1 Song11_66D6
	snd_pan_left
	snd_call_1 Song11_66F1
	snd_pan_right
	snd_call_1 Song11_671D
	note D#4
	note C_4
	snd_pan_left
	snd_call_1 Song11_671D
	snd_length_off
	note G#4, 3
	snd_pan_both
	snd_transpose -5
	snd_call_4 Song11_649C
	snd_transpose -12
	snd_call_2 Song11_649C
	snd_transpose_0
	snd_duty12_env $92
	note D_3, 24
	note D_3, 12
	snd_length_4
	note D_3
	note D_3
	note D_3
	snd_length_off

Song11_64DB:
	snd_call_1 Song11_6538
	snd_transpose 4
	snd_call_2 Song11_649C
	snd_transpose_0
	snd_duty12_env $83
	note E_3, 8
	note E_3, 12
	note E_3, 16
	snd_call_1 Song11_674C
	snd_length_off
	snd_call_1 Song11_6538
	snd_duty12_env $82
	rest 12
	note D_5, 2
	note C_5, 7
	snd_duty12_env $55
	snd_pan_right
	snd_length_4
	note D_5
	note C_5
	snd_length_8
	note D_5
	snd_length_4
	note C_5
	note A_4
	snd_length_off
	note G_4, 3
	snd_pan_both
	snd_duty12_env $83
	note G_4, 8
	note E_4, 16
	snd_duty12_env $53
	note E_4, 12
	snd_duty12_env $24
	note E_4, 12
	snd_duty12_env $55
	snd_pan_right
	rest 5
	snd_call_1 Song11_679D
	note E_4, 19
	snd_pan_both
	snd_duty50_env $82
	rest 12
	note D_5, 2
	note D#5, 7
	snd_duty12_env $55
	snd_pan_left
	snd_call_1 Song11_6777
	snd_length_off
	note C_4, 3
	snd_pan_both
	snd_jump Song11_64DB

Song11_6538:
	snd_call_1 Song11_67A7
	note C_4, 12
	note C_4, 8
	snd_duty12_env $87
	snd_vibrato_delay 2, 1, 2, 2
	note D_4, 16
	snd_call_1 Song11_67A7
	note C_4, 12
	snd_call_1 Song11_674C
	snd_duty50_env $72
	note A_3
	snd_duty50_env $43
	note G_3
	snd_duty50_env $72
	note B_3
	snd_duty50_env $43
	note A_3
	snd_duty50_env $72
	note D_4
	snd_duty50_env $43
	note B_3
	snd_duty12_env $83
	snd_length_off
	snd_vibrato_off
	rest 12
	note D#4, 2
	note E_4, 6
	snd_call_1 Song11_67AE
	note E_4, 8
	snd_call_1 Song11_67B9
	snd_vibrato_off
	snd_length_2
	snd_duty50_env $72
	note G_3
	snd_duty50_env $43
	rest
	snd_duty50_env $72
	note F#3
	snd_duty50_env $43
	note G_3
	snd_duty50_env $72
	note D_3
	snd_duty50_env $43
	note G_3
	snd_duty12_env $83
	snd_length_12
	note E_4
	note D_4
	note D_4
	note C_4
	note A_3
	note A_3
	snd_length_off
	note A_3, 11
	snd_duty12_env $57
	snd_pan_right
	snd_length_4
	note C_4
	note A_3
	note G_3
	snd_length_off
	note C_4, 1
	snd_ret_pan_both

Song11_Ch3:
	note $E0, 1
	snd_duty_env_len $40, $00, $00
	snd_transpose_12
	note $E0, 1
	snd_wave 2
	snd_vol_4
	note C_4, 2
	rest 8
	snd_call 14, Song11_66A6
	note A#3, 3
	rest 9
	snd_call 15, Song11_66AB
	note G_3, 3
	rest 9
	snd_call_8 Song11_66B0
	snd_call_8 Song11_66B5
	snd_call_2 Song11_6655
	snd_call_1 Song11_6649
	note G_2, 6
	rest 18
	note G_2, 6
	rest 6
	snd_call_3 Song05_6644

Song11_65D6:
	snd_call_1 Song11_66BA
	snd_call_1 Song04_5F99
	note A_2, 5
	rest 7
	note A_2, 5
	rest 11
	snd_call_1 Song11_66C8
	snd_call_1 Song11_66BA
	snd_call_1 Song04_5F99
	note A_2, 4
	rest 12
	snd_vol_6
	note A_2, 4
	rest 20
	snd_vol_4
	snd_call_1 Song11_6649
	snd_transpose 14
	snd_call_1 Song11_6649
	snd_transpose 16
	snd_call_2 Song11_6649
	snd_transpose_12
	snd_call_1 Song11_6649
	snd_call_2 Song11_6641
	snd_call_2 Song04_605A
	snd_call_2 Song05_6644
	snd_transpose_12
	snd_jump Song11_65D6

Song11_6615:
	snd_call_7 Song11_66C0
	snd_call_1 Song11_66C8
	snd_call_6 Song11_66C0
	snd_call_1 Song11_66C8
	note D_3, 3
	rest 1
	note E_3, 3
	rest 1
	snd_call_1 Song05_6F8A
	snd_call_7 Song11_66C0
	snd_call_1 Song05_66CE
	snd_call_1 Song07_6243
	snd_call_1 Song05_6644
	snd_call_4 Song11_66C0
	snd_call_2 Song11_664C
	snd_call_1 Song11_6641

Song11_6641:
	snd_call_1 Song04_605A

Song05_6644:
	note G_2, 3
	rest 1
	snd_ret

Song11_6649:
	snd_call_3 Song11_664C

Song11_664C:
	note F_2, 5
	rest 3

Song05_6650:
	note F_2, 3
	rest 1
	snd_ret

Song11_6655:
	snd_call_3 Song11_6658

Song11_6658:
	snd_call_1 Song04_5F9E
	snd_jump Song05_66CE

Song11_Ch4:
	snd_call 12, Song11_66D3
	snd_call_6 Song08_6278
	snd_duty12_env $71
	note NOISE_7, 24
	note NOISE_7, 12
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off

Song11_6670:
	snd_call 18, Song08_6278
	snd_duty12_env $71
	note NOISE_14, 8
	note NOISE_9, 12
	note NOISE_9, 16
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_call 18, Song08_6278
	snd_duty_env_len $00, $71, $70
	note NOISE_9, 8
	note NOISE_9, 16
	note NOISE_5, 12
	snd_duty12_env $41
	note NOISE_5, 12
	snd_call 11, Song08_6278
	snd_duty12_env $63
	note NOISE_7, 8
	note NOISE_7, 8
	snd_duty12_env $91
	note NOISE_5, 4
	note NOISE_5, 4
	snd_jump Song11_6670

Song11_66A6:
	note C_4, 3
	rest 9
	snd_ret

Song11_66AB:
	note G#3, 3
	rest 9
	snd_ret

Song11_66B0:
	note F_3, 3
	rest 9
	snd_ret

Song11_66B5:
	note A#2, 3
	rest 9
	snd_ret

Song11_66BA:
	snd_call_1 Song11_6615
	snd_call_3 Song11_66C0

Song11_66C0:
	snd_call_1 Song04_5F99

Song11_66C3:
	note A_2, 3
	rest 1
	snd_ret

Song11_66C8:
	snd_call_1 Song05_6644
	snd_call_1 Song11_66C3

Song05_66CE:
	note C_3, 3
	rest 1
	snd_ret

Song11_66D3:
	rest 48
	snd_ret

Song11_66D6:
	snd_length_4
	snd_call_2 Song11_66ED
	note G#5
	note D#5
	note C_5
	note G#5
	note D#5
	note C_5
	snd_call_2 Song11_6734
	snd_call_2 Song11_66ED
	snd_call_1 Song11_670D

Song11_66E9:
	note D_5
	note A#4
	note F_4
	snd_ret

Song11_66ED:
	note G_5
	note D#5
	note C_5
	snd_ret

Song11_66F1:
	snd_call_1 Song11_670D
	note D#5
	note C_5
	note G_4
	note C_5
	note G#4
	note D#4
	note C_5
	note G#4
	note D#4
	snd_call_2 Song11_66E9
	note A#4
	note F_4
	note D_4
	note A#4
	note F_4
	note D_4
	note C_5
	note G#4
	note D#4
	note A#4
	note F_4
	note D_4
	snd_ret

Song11_670D:
	note D#5
	note C_5
	note G#4
	note D#5
	note C_5
	note G#4
	snd_call_2 Song11_6734
	snd_call_2 Song11_66E9
	note D#5
	note C_5
	note G_4
	snd_ret

Song11_671D:
	note G#3
	note C_4
	note D#4
	note G_4
	note G#4
	note C_5
	note D#5
	note G_5
	note G#5
	note C_6
	note D#6
	note F_6
	note G_6
	note G_6
	note D#6
	note C_6
	note G#5
	note G_5
	note D#5
	note C_5
	note G#4
	note G_4
	snd_ret

Song11_6734:
	note F_5
	note D_5
	note A#4
	snd_ret

Song11_6738:
	snd_length_2
	snd_duty50_env $72
	note G_3
	snd_duty50_env $43
	rest
	snd_duty50_env $72
	note A_3
	snd_duty50_env $43
	note G_3
	snd_duty50_env $72
	note C_4
	snd_duty50_env $43
	note A_3
	snd_ret

Song11_674C:
	snd_length_2
	snd_duty50_env $72
	note D_3
	snd_duty50_env $43
	rest
	snd_duty50_env $72
	note E_3
	snd_duty50_env $43
	note D_3
	snd_duty50_env $72
	note G_3
	snd_duty50_env $43
	note E_3
	snd_ret

Song11_6760:
	snd_length_12
	rest
	snd_length_2
	note D_4
	note D#4
	snd_length_4
	note D_4
	note C_4
	snd_length_2
	note D_4
	note D#4
	snd_length_4
	note D_4
	note C_4
	note D#4
	note D_4
	note C_4
	snd_length_off
	note D#4, 2
	note E_4, 6
	snd_ret

Song11_6777:
	note D_5, 4
	note C_5, 4
	note G_4, 2
	note D_5, 6
	note C_5, 4
	note A_4, 8
	note G_4, 4
	note G#4, 2
	note A_4, 6
	snd_length_4
	note C_5
	note A_4
	note G_4
	note E_4
	note G_4
	note E_4
	note D_4
	note C_4
	note A_3
	note G_3
	snd_call_1 Song11_6760
	snd_length_8
	note G_4
	note A_4
	note D#4
	note D_4
	snd_ret

Song11_679D:
	snd_call_1 Song11_6760
	note G_4, 8
	note G_4, 4
	note A_4, 4
	snd_ret

Song11_67A7:
	snd_duty12_env $83
	snd_vibrato_off
	rest 12
	note E_4, 8

Song11_67AE:
	snd_call_1 Song11_67B9
	rest 8
	snd_vibrato_off
	snd_duty12_env $83
	note C_4, 16
	snd_ret

Song11_67B9:
	snd_duty12_env $87
	snd_vibrato_delay 3, 1, 2, 2
	note D_4, 16
	snd_ret

Song11_67C3:
	snd_duty12_env $83

Song11_67C5:
	snd_vibrato_off
	rest 12
	note A_4, 8
	snd_call_1 Song11_67D1
	rest 8
	snd_vibrato_off
	snd_ret

Song11_67D1:
	snd_duty12_env $87
	snd_vibrato_delay 3, 1, 2, 2
	note G_4, 16
	snd_ret

Song07_Ch1:
	snd_vibrato_preset2 3
	snd_duty25_env $52
	note B_3, 4

Song07_67E1:
	snd_call_2 Song07_6B9D
	snd_length_off
	snd_duty12_env $92
	snd_call_2 Song06_637E
	snd_duty12_env $93
	note F#4, 8
	snd_duty12_env $92
	note F#4, 4
	note F#4, 8
	note F#4, 4
	note F#4, 8
	snd_duty12_env $93
	note D#4, 8
	snd_duty12_env $92
	snd_call_1 Song06_637E
	note D#4, 4
	snd_duty12_env $94
	note D#4, 8
	snd_duty12_env $91
	note G_2, 4
	snd_call_1 Song07_6B30
	snd_duty12_env $95
	note G_5, 16
	snd_call_2 Song07_68C1
	snd_call_2 Song07_688B
	snd_duty12_env $92
	rest 8
	note D#4, 12
	note D#4, 8
	note D_4, 12
	note D_4, 8
	snd_duty50_env $91
	snd_length_4
	note A#3
	note D_4
	note A#3
	snd_length_12
	note G#3
	snd_duty12_env $92
	note F_4
	snd_length_8
	note F_4
	snd_length_12
	note D#4
	snd_length_8
	note D#4
	snd_duty50_env $91
	snd_length_4
	note C_4
	note D#4
	note C_4
	snd_length_12
	note A#3
	snd_duty12_env $92
	note D#4
	snd_length_8
	note D#4
	snd_length_12
	note D_4
	snd_length_8
	note D_4
	snd_duty50_env $91
	snd_length_4
	note A#3
	note F_3
	note F#3
	snd_length_12
	note G_3
	snd_duty12_env $92
	snd_length_8
	note F_4
	snd_length_4
	note D_4
	note F_4
	note F#4
	note G_4
	snd_duty12_env $81
	snd_length_2
	note B_4
	note D_4
	note B_4
	note D_4
	note B_4
	note D_4
	snd_length_off
	snd_duty12_env $A2
	note B_4, 20
	snd_call_2 Song07_68C1
	snd_call_2 Song07_688B
	snd_duty12_env $92
	rest 4
	snd_call_1 Song07_6B4A
	note D_4, 8
	snd_duty12_env $72
	note G_3, 8
	snd_length_4
	snd_call_7 Song02_5B83
	note G_4
	note F_4
	note D_4
	snd_length_off
	note G_4, 16
	snd_vibrato_preset2 3
	snd_duty25_env $54
	note B_3, 8
	snd_jump Song07_67E1

Song07_688B:
	snd_duty12_env $92
	snd_length_8
	rest
	note D#4
	snd_length_4
	note D#4
	snd_length_12
	note D#4
	snd_length_4
	note D#4
	snd_length_8
	note D#4
	note D#4
	snd_duty50_env $91
	snd_vol_7
	snd_length_2
	note F_3
	rest
	note F#3
	snd_vol_3
	snd_pan_right
	note F_3
	snd_pan_both
	snd_vol_7
	note G_3
	snd_vol_3
	snd_pan_left
	note F#3
	snd_pan_both
	snd_duty12_env $92
	snd_length_8
	rest
	note D#4
	snd_length_4
	note D#4
	snd_length_8
	note D#4
	snd_length_4
	note C_4
	snd_duty75_len_env $91
	note F_3
	note F#3
	note G_3
	snd_length_8
	note A#3
	snd_length_4
	note G_3
	note F_3
	note D#3
	snd_ret_length_off

Song07_68C1:
	snd_duty25_env $61
	snd_length_4
	snd_call 12, Song07_6B6E
	note C_2
	note F_3
	note F#3
	note G_3
	snd_call_8 Song07_6B6E
	note F_3
	note F#3
	note G_3
	snd_length_8
	note A#3
	snd_length_4
	note G_3
	note F_3
	note D#3
	snd_ret_length_off

Song07_Ch2:
	snd_vibrato_preset2 3
	snd_duty25_env $52
	note F#3, 4

Song07_68DF:
	snd_duty25_env $52
	snd_length_4
	snd_call_6 Song07_6B8D
	snd_duty25_env $54
	snd_length_8
	note F#3
	snd_duty25_env $52
	snd_length_4
	snd_call_6 Song07_6B8D
	snd_length_off
	snd_duty25_env $54
	note F#3, 8
	snd_duty12_env $92
	note A#3, 4
	note A#3, 8
	note A#3, 4
	note A#3, 8
	snd_duty12_env $93
	note C#4, 8
	snd_duty12_env $92
	note C#4, 4
	note C#4, 8
	note C#4, 4
	note C#4, 8
	snd_duty12_env $93
	note B_3, 8
	snd_duty12_env $92
	note B_3, 4
	note B_3, 8
	note B_3, 4
	snd_duty12_env $94
	note B_3, 8
	snd_duty12_env $45
	note D_3, 4
	snd_pan_left
	rest 3
	snd_call_1 Song07_6B30
	snd_pan_both
	snd_duty12_env $47
	snd_vibrato_delay 3, 1, 2, 4
	note G_5, 13
	snd_vibrato_preset2 3
	snd_transpose -7
	snd_call_2 Song07_68C1
	snd_transpose_0
	snd_call_2 Song07_69BE
	snd_duty12_env $92
	rest 8
	snd_call_1 Song07_6B8F
	rest 5
	snd_length_4
	note A#3
	note D_4
	note A#3
	snd_length_off
	note G#3, 7
	snd_pan_both
	snd_duty12_env $92
	note A#3, 12
	note D_4, 8
	note A#3, 12
	note A#3, 8
	snd_duty50_env $45
	snd_pan_left
	rest 5
	snd_length_4
	note C_4
	note D#4
	note C_4
	snd_length_off
	note A#3, 7
	snd_pan_both
	snd_duty12_env $92
	snd_call_1 Song07_6B8F
	note D#3, 5
	snd_length_4
	note A#3
	note F_3
	note F#3
	snd_length_off
	note G_3, 7
	snd_pan_both
	snd_duty12_env $82
	snd_vibrato_off
	snd_length_2
	note C_4
	note B_3
	note A#3
	note B_3
	snd_duty12_env $45
	snd_pan_left
	snd_length_3
	rest
	snd_length_4
	note D_4
	note F_4
	note F#4
	note G_4
	snd_length_2
	note B_4
	note D_4
	note B_4
	note D_4
	snd_length_off
	note B_4, 1
	snd_pan_both
	snd_duty12_env $A2
	note D_4, 20
	snd_transpose -7
	snd_call_2 Song07_68C1
	snd_transpose_0
	snd_call_2 Song07_69BE
	snd_duty12_env $45
	snd_vibrato_preset2 4
	snd_pan_left
	rest 9
	snd_call_1 Song07_6B4A
	note D_4, 3
	snd_pan_both
	snd_duty12_env $72
	note D_3, 8
	snd_length_4
	snd_call_7 Song07_6B9B
	note D_4
	note D_4
	note B_3
	snd_length_off
	note D_4, 16
	snd_vibrato_preset2 3
	snd_duty25_env $54
	note F#3, 8
	snd_jump Song07_68DF

Song07_69BE:
	snd_duty12_env $92
	snd_length_8
	rest
	note A#3
	snd_length_4
	note A#3
	snd_length_12
	note A#3
	snd_length_4
	note A#3
	snd_length_8
	note A#3
	note A#3
	snd_duty50_env $91
	snd_vol_7
	snd_length_2
	note F_2
	rest
	note F#2
	snd_vol_3
	snd_pan_left
	note F_2
	snd_pan_both
	snd_vol_7
	note G_2
	snd_vol_3
	snd_pan_right
	note F#2
	snd_pan_both
	snd_duty12_env $92
	snd_length_8
	rest
	note A#3
	snd_length_off
	note A#3, 4
	note A#3, 8
	note G_3, 4
	snd_duty75_len_env $45
	snd_pan_right
	rest 5
	snd_length_4
	note F_3
	note F#3
	note G_3
	snd_length_off
	note A#3, 8
	note G_3, 4
	note F_3, 3
	snd_ret_pan_both

Song07_Ch3:
	snd_duty_env_len $40, $00, $00
	snd_transpose_12
	snd_wave 2
	snd_vol_4
	snd_call_1 Song07_6243

Song07_6A05:
	snd_call_6 Song07_6243
	note B_2, 6
	rest 2
	snd_call_6 Song07_6243
	note B_2, 6
	rest 2
	snd_call_6 Song07_6243
	note A#2, 6
	rest 2
	snd_call_6 Song07_6B7F
	note G#2, 6
	rest 2
	snd_call_6 Song05_6B88
	note G_2, 56
	rest 12
	snd_call_1 Song07_6A37
	rest 16
	snd_call_1 Song07_6A37
	rest 12
	note B_2, 8
	snd_jump Song07_6A05

Song07_6A37:
	snd_call_4 Song07_6A75
	snd_call_1 Song07_6B70
	note D_3, 3
	rest 1
	snd_call_1 Song07_6B7F
	snd_call_1 Song05_6B88
	snd_call 5, Song05_6644
	note A#2, 6
	rest 2
	note C_3, 6
	rest 2
	snd_call_4 Song05_66CE
	note D#3, 3
	rest 1
	snd_call_1 Song05_66CE
	snd_call_1 Song07_6B7F
	snd_call_1 Song07_6B70
	snd_call_1 Song05_6650
	note F#2, 3
	rest 1
	note G_2, 6
	rest 2
	snd_call 10, Song05_6644
	note G_2, 4
	snd_ret

Song07_6A75:
	snd_call_13 Song05_6A90
	snd_call_1 Song07_6A95
	snd_call_8 Song05_6A90
	snd_call_1 Song07_6A95
	note A#2, 6
	rest 2
	snd_call_1 Song05_6644
	snd_call_1 Song05_6650

Song05_6A8B:
	note D#2, 3
	rest 1
	snd_ret

Song05_6A90:
	note C_2, 3
	rest 1
	snd_ret

Song07_6A95:
	snd_call_1 Song05_6650
	note F#2, 3
	rest 1
	snd_jump Song05_6644

Song07_Ch4:
	snd_duty12_env $71
	snd_length_4

Song07_6AA2:
	snd_vol_7
	note NOISE_14
	snd_length_4
	snd_vol_3
	note NOISE_2
	snd_vol_6
	note NOISE_9
	snd_vol_3
	note NOISE_2
	snd_call_4 Song07_6B1F
	snd_vol_7
	note NOISE_14
	snd_vol_3
	note NOISE_14
	snd_vol_6
	note NOISE_9
	snd_length_12
	note NOISE_9
	snd_vol_7
	snd_length_8
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_length_off
	note NOISE_9, 16
	snd_call_1 Song07_6ADF
	note NOISE_10, 20
	snd_call_1 Song07_6ADF
	note NOISE_10, 16
	snd_length_8
	snd_jump Song07_6AA2

Song07_6ACE:
	snd_call_1 Song07_6B11
	snd_vol_7
	note NOISE_14
	snd_length_8
	note NOISE_5
	note NOISE_5
	snd_length_4
	note NOISE_14
	note NOISE_9
	snd_vol_3
	note NOISE_2
	snd_call_1 Song07_6B12
	snd_ret_length_off

Song07_6ADF:
	snd_call_3 Song07_6B01
	snd_call_6 Song07_6B11
	snd_call_1 Song07_6B18
	snd_vol_8
	snd_length_8
	note NOISE_9
	snd_vol_7
	snd_length_4
	note NOISE_14
	snd_length_2
	note NOISE_9
	note NOISE_9
	note NOISE_9
	note NOISE_9
	snd_call_3 Song07_6ACE
	snd_call_1 Song07_6B11
	snd_call_1 Song07_6B12
	snd_vol_9
	note NOISE_5
	note NOISE_6
	note NOISE_7
	snd_ret_length_off

Song07_6B01:
	snd_call_6 Song07_6B11
	snd_call_1 Song07_6B18
	snd_vol_8
	snd_length_8
	note NOISE_9
	snd_vol_7
	snd_length_4
	note NOISE_14
	note NOISE_9
	snd_vol_3
	note NOISE_2
	snd_ret_length_off

Song07_6B11:
	snd_length_4

Song07_6B12:
	snd_call_1 Song07_6B18
	snd_vol_3
	note NOISE_1
	snd_ret

Song07_6B18:
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_7
	note NOISE_8
	snd_ret

Song07_6B1F:
	snd_vol_7
	note NOISE_14
	snd_vol_3
	note NOISE_14
	snd_vol_6
	note NOISE_9
	snd_vol_7
	snd_length_8
	note NOISE_10
	snd_vol_7
	snd_length_4
	note NOISE_14
	snd_vol_6
	note NOISE_9
	snd_vol_3
	note NOISE_2
	snd_ret

Song07_6B30:
	snd_length_2
	note G_3
	note B_3
	note D_4
	note F_4
	note G_3
	note B_3
	note D_4
	note F_4
	note G_4
	note B_4
	note D_5
	note F_5
	note G_4
	note B_4
	note D_5
	note F_5
	note G_5
	note B_5
	note D_6
	note F_6
	note D_6
	note B_5
	note G_5
	note F_5
	snd_ret_length_off

Song07_6B4A:
	snd_call_1 Song07_6B5F
	note D_4, 16
	note G_3, 4
	note A#3, 8
	note F_4, 4
	note D_4, 16
	note G_3, 4
	note C_4, 8
	note D#4, 4
	note C_4, 16

Song07_6B5F:
	note F_3, 4
	note G#3, 8
	note D#4, 4
	note C_4, 16
	note F_3, 4
	note A#3, 8
	note F_4, 4
	snd_ret

Song07_6B6E:
	note C_3
	snd_ret

Song07_6B70:
	snd_call 5, Song05_6650
	note G#2, 6
	rest 2
	note A#2, 6
	rest 2
	snd_call_3 Song07_6B7F

Song07_6B7F:
	note A#2, 3
	rest 1
	snd_ret

Song08_6B84:
	note G#2, 6
	rest 2

Song05_6B88:
	note G#2, 3
	rest 1
	snd_ret

Song07_6B8D:
	note F#3
	snd_ret

Song07_6B8F:
	note G#3, 12
	note C_4, 8
	note G#3, 12
	note G#3, 8
	snd_duty50_env $45
	snd_pan_right
	snd_ret

Song07_6B9B:
	note D_3
	snd_ret

Song07_6B9D:
	snd_duty25_env $52
	snd_length_4
	snd_call_6 Song07_6BA6
	snd_duty25_env $54
	snd_length_8

Song07_6BA6:
	note B_3
	snd_ret

Song12_Ch1:
	note $E0, 1

Song12_6BAA:
	snd_call_2 Song12_6C1E
	snd_call_2 Song12_6C04
	snd_call_1 Song12_6C1E
	snd_call_2 Song12_6BCB
	snd_call_1 Song12_6C1E
	snd_call_2 Song12_6BBF
	snd_jump Song12_6BAA

Song12_6BBF:
	snd_duty_env_len $C0, $82, $80
	snd_vibrato_preset1 2
	snd_call_1 Song12_6DCF
	note C_4, 16
	snd_ret

Song12_6BCB:
	snd_duty25_env $72
	snd_vibrato_preset1 2
	snd_vol_7
	note $C0, 16
	snd_length_8
	note G_5
	snd_vol_5
	note G_5
	snd_vol_7
	note G_5
	snd_vol_5
	note G_5
	snd_vol_3
	note G_5
	snd_vol_2
	note G_5
	snd_vol_7
	note F_5
	snd_vol_5
	note F_5
	snd_vol_7
	note D#5
	note C_5
	snd_vol_5
	note C_5
	snd_vol_3
	note C_5
	snd_vol_2
	note C_5
	snd_length_off
	snd_vol_1
	note C_5, 24
	snd_length_8
	snd_vol_7
	note D_5
	note D#5
	note D_5
	snd_vol_5
	note D_5
	snd_vol_7
	note A#4
	note C_5
	snd_vol_5
	note C_5
	snd_vol_3
	note C_5
	snd_vol_2
	note C_5
	snd_length_off
	snd_vol_1
	note C_5, 40
	snd_ret

Song12_6C04:
	snd_vibrato_delay 3, 2, 2, 3
	snd_duty50_env $10
	note $C0, 32
	snd_duty50_env $30
	note D#4, 32
	note F_4, 64
	snd_duty50_env $10
	note $C0, 32
	snd_duty50_env $30
	note D_4, 32
	note C_4, 64
	snd_ret

Song12_6C1E:
	note $E0, 1
	snd_duty25_env $71
	snd_vibrato_preset1 2
	snd_vol_7
	note C_2, 3
	snd_length_4
	snd_vol_4
	note C_2
	snd_vol_7
	note C_2
	note C_2
	note G_2
	snd_vol_4
	note G_2
	snd_call_1 Song12_6D9E
	note G_2
	snd_vol_4
	note G_2
	snd_call_1 Song12_6DAA
	note G#2
	snd_vol_4
	note G#2
	snd_call_1 Song12_6D9E
	note G#2
	snd_vol_4
	note G#2
	snd_call_1 Song12_6DAA
	note A#2
	snd_vol_4
	note A#2
	snd_call_1 Song12_6D9E
	note A#2
	snd_vol_4
	note A#2
	snd_call_1 Song12_6DAA
	note D#3
	snd_vol_4
	note D#3
	snd_vol_7
	note D_3
	snd_vol_4
	note D_3
	snd_vol_7
	note A#2
	snd_vol_4
	note A#2
	snd_vol_7
	note C_3
	snd_vol_4
	note C_3
	snd_vol_7
	note G_2
	snd_vol_4
	note G_2
	snd_vol_7
	note A#2
	snd_vol_4
	note A#2
	snd_ret_length_off

Song12_Ch2:
	snd_transpose_add 12
	snd_call_2 Song12_6C1E
	snd_transpose_0
	snd_call_2 Song12_6CCF
	snd_transpose_add 12
	snd_call_1 Song12_6C1E
	snd_transpose_0
	snd_call_2 Song12_6C96
	snd_transpose_add 7
	snd_call_1 Song12_6C1E
	snd_transpose_0
	snd_call_2 Song12_6C87
	snd_jump Song12_Ch2

Song12_6C87:
	snd_duty_env_len $C0, $56, $80
	snd_vibrato_preset2 1
	snd_pan_right
	rest 10
	snd_call_1 Song12_6DCF
	note C_4, 6
	snd_ret_pan_both

Song12_6C96:
	snd_duty25_env $72
	snd_vibrato_preset1 2
	snd_vol_7
	note $C0, 16
	snd_length_8
	note D#5
	snd_vol_5
	note D#5
	snd_vol_7
	note D#5
	snd_vol_5
	note D#5
	snd_vol_3
	note D#5
	snd_vol_2
	note D#5
	snd_vol_7
	note G#4
	snd_vol_5
	note G#4
	snd_vol_7
	note G#4
	note G#4
	snd_vol_5
	note G#4
	snd_vol_3
	note G#4
	snd_vol_2
	note G#4
	snd_length_off
	snd_vol_1
	note G#4, 24
	snd_length_8
	snd_vol_7
	note A#4
	note A#4
	note A#4
	snd_vol_5
	note A#4
	snd_vol_7
	note F_4
	note G_4
	snd_vol_5
	note G_4
	snd_vol_3
	note G_4
	snd_vol_2
	note G_4
	snd_length_off
	snd_vol_1
	note G_4, 40
	snd_ret

Song12_6CCF:
	snd_vibrato_delay 3, 2, 3, 3
	snd_duty50_env $10
	note $C0, 32
	snd_duty50_env $30
	note G_3, 32
	note G#3, 64
	snd_duty50_env $10
	note $C0, 32
	snd_duty50_env $30
	note F_3, 32
	note D#3, 64
	snd_ret

Song12_Ch3:
	note $E0, 2
	snd_duty_env_len $40, $00, $00
	snd_transpose_12
	snd_wave 2
	snd_vol_4
	note C_2, 4

Song12_6CF5:
	rest 2
	snd_call_1 Song10_6DBC
	note G_2, 6
	snd_call_1 Song12_6DC4
	note G_2, 6
	snd_call_1 Song12_6DB4
	note G#2, 6
	snd_call_1 Song12_6DC4
	note G#2, 6
	snd_call_1 Song12_6DB4
	note A#2, 6
	snd_call_1 Song12_6DC4
	note A#2, 6
	snd_call_1 Song12_6DB4
	note D#3, 6
	rest 2
	note D_3, 4
	rest 4
	note A#2, 6
	rest 2
	note C_3, 4
	rest 4
	note G_2, 6
	rest 2
	note A#2, 4
	rest 4
	note C_2, 6
	snd_jump Song12_6CF5

Song12_Ch4:
	snd_duty25_env $71
	snd_vol_1
	note NOISE_1, 191

Song12_6D3A:
	note $E0, 1
	snd_call_1 Song12_6D7A
	snd_call 15, Song12_6D57
	snd_call_1 Song12_6D7A
	snd_call 11, Song12_6D57
	snd_call_1 Song12_6D7A
	snd_call_8 Song12_6D57
	snd_duty25_env $67
	note NOISE_7, 191
	snd_jump Song12_6D3A

Song12_6D57:
	snd_duty25_env $71
	snd_length_4
	snd_vol_5
	note NOISE_12
	snd_vol_2
	note NOISE_12
	snd_vol_5
	note NOISE_12
	note NOISE_12
	snd_vol_6
	note NOISE_5
	snd_vol_3
	note NOISE_5
	snd_vol_5
	note NOISE_12
	snd_vol_3
	note NOISE_12
	snd_vol_2
	note NOISE_12
	snd_vol_1
	note NOISE_12
	snd_vol_5
	note NOISE_12
	snd_vol_2
	note NOISE_12
	snd_vol_6
	note NOISE_5
	snd_vol_3
	note NOISE_5
	snd_vol_5
	note NOISE_12
	snd_vol_2
	note NOISE_12
	snd_ret_length_off

Song12_6D7A:
	snd_duty25_env $71
	snd_length_4
	snd_vol_6
	note NOISE_12
	snd_vol_3
	note NOISE_12
	snd_vol_6
	note NOISE_12
	note NOISE_12
	snd_vol_7
	note NOISE_5
	snd_vol_3
	note NOISE_5
	snd_vol_6
	note NOISE_12
	note NOISE_12
	snd_vol_7
	note NOISE_5
	note NOISE_5
	snd_vol_6
	note NOISE_12
	note NOISE_12
	snd_vol_7
	note NOISE_5
	snd_vol_3
	note NOISE_5
	snd_vol_7
	note NOISE_5
	note NOISE_5
	snd_ret_length_off

Song12_6D99:
	snd_vol_7
	note C_2
	snd_vol_4
	note C_2
	snd_ret

Song12_6D9E:
	snd_call_1 Song12_6D99
	snd_vol_2
	note C_2
	snd_vol_1
	note C_2
	snd_call_1 Song12_6D99
	snd_vol_7
	snd_ret

Song12_6DAA:
	snd_call_1 Song12_6D99
	snd_call_1 Song12_6D99
	snd_vol_7
	note C_2
	note C_2
	snd_ret

Song12_6DB4:
	rest 2
	snd_call_1 Song12_6DCA
	snd_call_1 Song12_6DCA

Song10_6DBC:
	snd_call_1 Song05_6A90

Song10_6DBF:
	note C_2, 2
	rest 2
	snd_ret

Song12_6DC4:
	rest 2
	note C_2, 6
	rest 10

Song12_6DCA:
	note C_2, 6
	rest 2
	snd_ret

Song12_6DCF:
	snd_length_8
	note G_4
	note C_5
	note D#5
	note G_4
	note D_5
	note G_4
	note D#5
	note G_4
	note D_5
	note D#4
	note G#4
	snd_length_off
	note C_5, 16
	snd_length_8
	note D#4
	note G#4
	note C_5
	note D_5
	note F_4
	note C_5
	note F_4
	note A#4
	note F_4
	note D_5
	note D#5
	note C_5
	note D#4
	note G_4
	note D#4
	note D_4
	note D#4
	snd_ret_length_off

Song05_Ch1:
	snd_vibrato_preset1 2

Song05_6DF3:
	snd_duty12_env $72
	snd_vol_9
	snd_call_2 Song05_6F04
	snd_duty50_env $52
	snd_call_8 Song05_6E01
	snd_jump Song05_6DF3

Song05_6E01:
	snd_length_4
	note C_6
	note G_5
	note G#5
	note F_5
	snd_ret_length_off

Song05_Ch2:
	snd_vibrato_preset2 3
	rest 5

Song05_6E0B:
	snd_duty12_env $47
	snd_pan_right
	snd_call_2 Song05_6F04
	snd_pan_left
	snd_duty50_env $27
	snd_call_8 Song05_6E01
	snd_pan_both
	snd_jump Song05_6E0B

Song05_Ch3:
	snd_transpose_12
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_preset1 2
	snd_vol_4

Song05_6E25:
	snd_call_8 Song05_6F79
	snd_call_4 Song05_6F7F
	snd_call_2 Song05_6F87
	snd_call_1 Song05_6650
	snd_call_1 Song05_7214
	snd_call_1 Song05_6A8B
	note D#3, 3
	rest 1
	snd_jump Song05_6E25

Song05_Ch4:
	snd_duty12_env $71

Song05_6E40:
	snd_length_4
	snd_vol_8
	note NOISE_14
	snd_vol_5
	note NOISE_3
	snd_vol_7
	note NOISE_9
	snd_vol_5
	note NOISE_3
	snd_vol_8
	note NOISE_14
	note NOISE_14
	snd_vol_7
	note NOISE_9
	snd_vol_5
	note NOISE_3
	snd_jump Song05_6E40

Song06_Ch1:
	snd_pan_both
	snd_vibrato_delay 3, 0, 3, 1

Song06_6E59:
	snd_call_2 Song06_6E69
	snd_duty75_len_env $72
	snd_length_2
	snd_call_2 Song06_6F22
	snd_call_2 Song06_6F2B
	snd_length_off
	snd_jump Song06_6E59

Song06_6E69:
	snd_call_1 Song06_6F34
	note D#4, 8
	note D#4, 4
	note D#4, 12
	snd_call_1 Song06_6F34
	note D_4, 8
	note C_4, 4
	note A#3, 12
	snd_ret

Song06_Ch2:
	snd_vibrato_delay 3, 0, 3, 1
	snd_pan_both

Song06_6E82:
	snd_call_2 Song06_6EA2
	snd_duty75_len_env $35
	rest 3
	snd_length_2
	snd_pan_left
	snd_call_2 Song06_6F22
	snd_pan_both
	snd_duty75_len_env $45
	snd_pan_right
	snd_call_1 Song06_6F2B
	note G_3
	note C_4
	note D#4
	note G_4
	note A#4
	note G_4
	snd_length_off
	note C_4, 1
	snd_pan_both
	snd_jump Song06_6E82

Song06_6EA2:
	snd_call_1 Song06_6F46
	note A#3, 4
	note A#3, 12
	snd_call_1 Song06_6F46
	note F_3, 16
	snd_ret

Song06_Ch3:
	snd_transpose_12
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_preset1 2

Song06_6EB8:
	snd_call_2 Song06_6EC4
	snd_call_2 Song06_6F5B
	snd_call_2 Song06_6F65
	snd_jump Song06_6EB8

Song06_6EC4:
	snd_call_4 Song06_6F6F
	snd_call_2 Song06_6F65
	snd_call_1 Song06_6ECD

Song06_6ECD:
	snd_vol_4
	snd_call_1 Song06_6ED2
	snd_vol_2

Song06_6ED2:
	note A#2, 5
	rest 3
	snd_ret

Song06_Ch4:
	snd_duty25_env $72

Song06_6ED9:
	snd_length_8
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_length_4
	snd_vol_3
	note NOISE_2
	snd_vol_7
	note NOISE_14
	snd_length_8
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_3
	note NOISE_2
	snd_vol_7
	note NOISE_14
	snd_vol_4
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_3
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_length_4
	snd_vol_6
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_length_off
	snd_vol_3
	note NOISE_2, 8
	snd_jump Song06_6ED9

Song05_6F04:
	rest 4
	note C_4, 4
	note D_4, 4
	note D#4, 24
	snd_length_4
	note C_4
	note D_4
	note D#4
	snd_length_8
	note G#4
	snd_length_12
	note G_4
	snd_length_4
	note C_4
	note D_4
	snd_length_off
	note D#4, 24
	snd_length_4
	note C_4
	note D_4
	note D#4
	snd_length_8
	note G#4
	note G_4
	snd_ret_length_off

Song06_6F22:
	note F_3
	note A#3
	note D_4
	note F_4
	note A#4
	note F_4
	note D_4
	note A#3
	snd_ret

Song06_6F2B:
	note G_3
	note C_4
	note D#4
	note G_4
	note A#4
	note G_4
	note C_4
	note G_3
	snd_ret

Song06_6F34:
	snd_duty12_env $92
	rest 8
	note D#4, 8
	snd_call_1 Song06_637E
	snd_duty12_env $95
	note D#4, 10
	rest 2
	snd_duty12_env $92
	snd_ret

Song06_6F46:
	snd_duty12_env $92
	rest 8
	note A#3, 8
	note A#3, 4
	note A#3, 8
	snd_duty12_env $95
	note A#3, 10
	rest 2
	snd_duty12_env $92
	note A#3, 8
	snd_ret

Song06_6F5B:
	snd_vol_4
	snd_call_1 Song06_6F60
	snd_vol_2

Song06_6F60:
	note G_2, 5
	rest 3
	snd_ret

Song06_6F65:
	snd_vol_4
	snd_call_1 Song06_6F6A
	snd_vol_2

Song06_6F6A:
	note G#2, 5
	rest 3
	snd_ret

Song06_6F6F:
	snd_vol_4
	snd_call_1 Song06_6F74
	snd_vol_2

Song06_6F74:
	note C_2, 5
	rest 3
	snd_ret

Song05_6F79:
	snd_call_1 Song05_6A90
	snd_jump Song05_66CE

Song05_6F7F:
	snd_call_1 Song05_6B88
	note G#3, 3
	rest 1
	snd_ret

Song05_6F87:
	snd_call_1 Song05_6644

Song05_6F8A:
	note G_3, 3
	rest 1
	snd_ret

Song09_Ch1:
	snd_call_1 Song09_704A

Song09_6F92:
	snd_duty25_env $71
	snd_call_1 Song09_712D
	snd_call_2 Song09_7038
	snd_call_1 Song09_7028
	snd_call_1 Song09_704A
	snd_vibrato_off
	snd_call_2 Song09_6FF2
	snd_transpose_add -12
	snd_call_4 Song09_6FDA
	snd_transpose_0
	snd_duty50_env $72
	snd_length_4
	note D#4
	note D#4
	note D#4
	snd_length_12
	note D#4
	snd_length_4
	note D#4
	note D#4
	note D_4
	snd_length_12
	note D_4
	snd_length_4
	note G#4
	note G#4
	snd_length_8
	note G#4
	snd_length_4
	note D#4
	note D#4
	note D#4
	snd_length_12
	note D#4
	snd_length_4
	note D#4
	note D#4
	note F_4
	snd_length_12
	note F_4
	snd_length_4
	note G#4
	snd_length_2
	note G#4
	snd_duty25_env $81
	snd_length_1
	note C_5
	note C#5
	snd_length_4
	note D_5
	snd_vol_5
	note D_5
	snd_length_off
	snd_jump Song09_6F92

Song09_6FDA:
	snd_duty75_len_env $57
	snd_vibrato_delay 2, 1, 2, 3
	note D#4, 16
	note D#4, 20
	note F_4, 12
	note F_4, 16
	note F#4, 16
	note F#4, 20
	note G_4, 12
	note G_4, 16
	snd_ret

Song09_6FF2:
	snd_duty75_len_env $72
	rest 8
	note C_5, 12
	note C_5, 12
	snd_duty75_len_env $48
	snd_slide 0, 0, 8, 4, 0
	note A#4, 11
	rest 1
	snd_duty75_len_env $72
	note C_5, 12
	snd_length_4
	note D#5
	note D#5
	snd_length_8
	rest
	snd_length_12
	note A#4
	note A#4
	snd_length_off
	snd_duty75_len_env $48
	snd_slide 0, 0, 8, 4, 0
	note G#4, 11
	rest 1
	snd_duty75_len_env $72
	note A#4, 12
	note A#4, 4
	note A#4, 4
	snd_ret

Song09_7028:
	snd_duty25_env $71
	snd_call_1 Song09_7246
	snd_call_1 Song09_7264
	snd_length_off
	snd_vol_1
	note C_5, 16
	snd_call_1 Song09_7246
	snd_ret_length_off

Song09_7038:
	snd_vibrato_delay 3, 0, 2, 4
	snd_duty50_env $48
	note D#4, 48
	snd_duty50_env $76
	note D#5, 16
	snd_duty50_env $64
	note D_5, 64
	snd_ret

Song09_704A:
	snd_duty50_env $81
	snd_length_4
	note F_3
	note G_4
	note G_3
	note G_3
	note A#4
	note A#3
	note A#4
	note C_5
	snd_ret_length_off

Song09_Ch2:
	snd_call_1 Song09_70DE

Song09_7059:
	snd_duty25_env $45
	rest 5
	snd_pan_right
	snd_call_1 Song09_7219
	snd_call_1 Song09_7295
	snd_pan_both
	snd_call_2 Song09_70CC
	snd_transpose_add -12
	snd_call_1 Song09_7028
	snd_transpose_0
	snd_call_1 Song09_70DE
	snd_vibrato_off
	snd_call_2 Song09_7096
	snd_transpose_add -7
	snd_call_4 Song09_6FDA
	snd_transpose_0
	snd_duty50_env $72
	snd_call_1 Song09_71B2
	note D_4, 4
	note D_4, 8
	snd_call_1 Song09_71B2
	note D_4, 2
	snd_duty25_env $81
	snd_length_1
	note D#4
	note E_4
	snd_length_4
	note F_4
	snd_vol_5
	note F_4
	snd_length_off
	snd_jump Song09_7059

Song09_7096:
	snd_duty75_len_env $72
	rest 8
	note G_4, 12
	note G_4, 12
	snd_duty75_len_env $48
	snd_slide 0, 0, 8, 4, 0
	note F_4, 11
	rest 1
	snd_duty75_len_env $72
	note G_4, 12
	snd_length_4
	note A#4
	note A#4
	snd_length_8
	rest
	snd_length_12
	note F_4
	note F_4
	snd_length_off
	snd_duty75_len_env $48
	snd_slide 0, 0, 8, 4, 0
	note D#4, 11
	rest 1
	snd_duty75_len_env $72
	note F_4, 12
	note F_4, 4
	note F_4, 4
	snd_ret

Song09_70CC:
	snd_vibrato_delay 3, 1, 3, 5
	snd_duty50_env $48
	note G_3, 48
	snd_duty50_env $86
	note G_4, 16
	snd_duty50_env $74
	note F_4, 64
	snd_ret

Song09_70DE:
	snd_duty50_env $81
	snd_length_4
	note F_2
	note F_4
	note G_3
	note G_3
	note G_4
	note A#3
	note G_4
	note A#4
	snd_ret_length_off

Song09_Ch3:
	snd_transpose_12
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_preset1 2
	snd_vol_4
	snd_call_1 Song09_7138

Song09_70F7:
	snd_call_2 Song09_712D
	snd_call_1 Song09_7219
	snd_call_1 Song09_7138
	snd_call_1 Song09_712D
	snd_call_2 Song09_7119
	snd_call_1 Song09_71C5
	note A#2, 4
	rest 4
	snd_call_1 Song09_71C5
	snd_call_1 Song07_6B7F
	snd_call_1 Song07_6243
	snd_jump Song09_70F7

Song09_7119:
	snd_call_1 Song09_71DC
	note D#3, 3
	rest 1
	snd_call_1 Song05_66CE
	snd_call_1 Song09_71DC
	note F#3, 3
	rest 1
	snd_jump Song05_6F8A

Song09_712D:
	snd_call_1 Song09_7219

Song09_7130:
	snd_call_1 Song09_7295
	rest 1
	snd_jump Song05_6650

Song09_7138:
	snd_call_1 Song05_6650
	note D_4, 3
	rest 1
	snd_call_2 Song05_6644
	note F_4, 3
	rest 1
	snd_call_1 Song07_6B7F
	note F_4, 3
	rest 1
	note G_4, 3
	rest 1
	snd_ret

Song09_Ch4:
	snd_duty12_env $72
	snd_length_4
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_13
	note NOISE_13
	note NOISE_7
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_7

Song09_7161:
	snd_call_7 Song09_71A0
	snd_vol_7
	note NOISE_14
	snd_vol_3
	snd_call_1 Song09_726E
	snd_vol_3
	snd_call_1 Song09_726E
	snd_call_1 Song09_7276
	snd_vol_6
	snd_call_8 Song02_5B3E
	snd_call_8 Song09_7186
	snd_call_1 Song09_7281
	snd_length_8
	note NOISE_7
	snd_length_4
	snd_call_1 Song09_7281
	note NOISE_7
	note NOISE_8
	snd_jump Song09_7161

Song09_7186:
	snd_vol_7
	note NOISE_14
	snd_call_1 Song09_719A
	snd_vol_6
	note NOISE_12
	snd_vol_3
	note NOISE_3
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_12
	note NOISE_12
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_vol_6
	note NOISE_12

Song09_719A:
	snd_vol_3
	note NOISE_2
	snd_vol_7
	note NOISE_14
	note NOISE_14
	snd_ret

Song09_71A0:
	snd_vol_7
	note NOISE_14
	snd_call_3 Song09_726D
	snd_vol_4
	note NOISE_2
	note NOISE_3
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	snd_vol_4
	note NOISE_2
	snd_vol_5
	note NOISE_7
	note NOISE_7
	snd_ret

Song09_71B2:
	note G#3, 4
	note G#3, 4
	note G#3, 4
	note G#3, 12
	note G#3, 4
	note G#3, 4
	note A#3, 4
	note A#3, 12
	note D_4, 4
	snd_ret

Song09_71C5:
	snd_call_3 Song05_6650
	note F_2, 4
	rest 8
	snd_call_2 Song05_6650
	snd_call_1 Song05_6644
	note G_2, 4
	rest 8
	snd_call_1 Song07_6B7F
	snd_jump Song05_6644

Song09_71DC:
	note G#2, 4
	rest 4
	snd_call_2 Song05_6B88
	note G#3, 4
	rest 4
	snd_call_2 Song05_6B88
	snd_call_1 Song07_6B7F
	note A#3, 4
	rest 4
	snd_call_1 Song07_6B7F
	note A#3, 4
	rest 4
	snd_call_2 Song07_6B7F
	note B_2, 4
	rest 4
	snd_call_2 Song07_6243
	note B_3, 4
	rest 4
	snd_call_2 Song07_6243
	note C_3, 4
	rest 4
	snd_call_2 Song05_66CE
	note D#3, 3
	rest 1

Song05_7214:
	note F_3, 3
	rest 1
	snd_ret

Song09_7219:
	snd_call_1 Song09_72A6
	snd_call_2 Song05_66CE
	snd_call_1 Song09_722C
	snd_call_1 Song09_7130
	snd_call_1 Song09_72A6
	note C_3, 4
	rest 4

Song09_722C:
	snd_call_1 Song05_66CE
	note D#3, 4
	rest 4
	snd_call_1 Song05_66CE
	snd_call_1 Song07_6B7F
	snd_call_1 Song05_6650
	snd_call_3 Song05_6644
	note G_2, 6
	rest 6
	snd_jump Song05_6644

Song09_7246:
	snd_length_4
	snd_call_1 Song09_7259
	note C_5
	note A#4
	note C_5
	snd_vol_5
	note C_5
	snd_call_1 Song09_7264
	snd_vol_1
	note C_5
	snd_call_1 Song09_7259
	note A#4
	snd_ret

Song09_7259:
	snd_vol_6
	note A#4
	note C_5
	note C_5
	note C_5
	note D#5
	snd_vol_5
	note D#5
	snd_vol_6
	note C_5
	snd_ret

Song09_7264:
	snd_vol_6
	note C_5
	snd_vol_5
	note C_5
	snd_vol_3
	note C_5
	snd_vol_2
	note C_5
	snd_ret

Song09_726D:
	snd_vol_4

Song09_726E:
	snd_call_1 Song09_7277
	snd_vol_7
	note NOISE_14
	snd_ret

Song14_7274:
	snd_vol_7
	note NOISE_14

Song09_7276:
	snd_vol_3

Song09_7277:
	note NOISE_2
	note NOISE_3
	note NOISE_2
	snd_vol_6
	note NOISE_7
	snd_vol_3
	note NOISE_2
	note NOISE_3
	note NOISE_2
	snd_ret

Song09_7281:
	snd_vol_7
	note NOISE_14
	snd_vol_6
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_length_8
	snd_vol_7
	note NOISE_14
	snd_length_4
	snd_vol_6
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_length_12
	note NOISE_7
	snd_length_4
	note NOISE_7
	note NOISE_7
	snd_ret

Song09_7295:
	snd_call_1 Song05_6650
	note G_2, 4
	rest 4
	snd_call_1 Song05_6644
	note A#2, 4
	rest 4
	note G_2, 3
	snd_ret

Song09_72A6:
	snd_call_1 Song07_6B7F
	snd_call_3 Song05_66CE
	note C_3, 6
	rest 10
	snd_jump Song07_6B7F

Song13_Ch1:
	snd_call_1 Song13_749C
	snd_call_4 Song13_7337
	snd_duty12_env $82
	snd_vibrato_preset2 4
	snd_call_1 Song13_7523
	rest 32
	snd_call_4 Song13_7341
	snd_call_1 Song13_756E
	note C_4, 38
	rest 16
	note D#4, 16
	note D#4, 16
	note F_4, 10
	note D#4, 70
	rest 16
	note F_4, 16
	note F_4, 16
	note G_4, 10
	note F_4, 70
	snd_call_1 Song13_74A4
	note D#4, 22
	rest 32
	snd_call_1 Song13_756E
	note C_4, 22
	snd_duty75_len_env $63
	snd_transpose_add 12
	note A#4, 16
	note A#4, 16
	snd_transpose_0
	snd_duty75_len_env $83
	note D#4, 16
	note D#4, 16
	note F_4, 10
	note D#4, 20
	snd_duty75_len_env $63
	snd_call_1 Song13_74AF
	note C_4, 16
	snd_transpose_0
	snd_duty75_len_env $83
	note F_4, 16
	note F_4, 16
	note G_4, 10
	note F_4, 6
	snd_duty75_len_env $63
	snd_transpose_add 12
	snd_call_2 Song13_74C8
	snd_transpose_0
	snd_duty75_len_env $83
	snd_call_1 Song13_74A4
	note D#4, 4
	snd_duty75_len_env $63
	note G_5, 2
	snd_length_4
	note A#5
	note C_6
	note A#5
	note G_5
	snd_length_off
	note F_5, 5
	note F#5, 6
	note G_5, 5
	note D#5, 5
	note C_5, 6
	note A#4, 5
	snd_jump Song13_Ch1

Song13_7337:
	snd_duty75_len_env $71
	snd_call_1 Song13_74DB
	note C_4, 10
	note A#3, 6
	snd_ret

Song13_7341:
	snd_duty75_len_env $71
	note C_4, 10
	note C_4, 6
	note D#4, 16
	note D#4, 16
	note F_4, 10
	note D#4, 6
	rest 42
	note G_3, 6
	note A#3, 10
	note B_3, 6
	snd_ret

Song13_Ch2:
	snd_call_1 Song13_749C
	snd_call_4 Song13_73EB
	snd_duty12_env $46
	snd_vibrato_preset2 4
	snd_pan_right
	rest 10
	snd_call_1 Song13_7523
	rest 22
	snd_pan_both
	snd_call_4 Song13_73F6
	snd_call_1 Song13_757A
	note G_3, 38
	rest 16
	note A#3, 16
	note A#3, 16
	note C_4, 10
	note A#3, 70
	rest 16
	note D_4, 16
	note D_4, 16
	note D_4, 10
	note D_4, 70
	snd_call_1 Song13_74F0
	note A#3, 22
	rest 32
	snd_call_1 Song13_757A
	note G_3, 22
	snd_transpose_add 12
	snd_duty75_len_env $63
	note F#4, 5
	note F_4, 6
	note D#4, 5
	note F_4, 16
	snd_transpose_0
	snd_duty75_len_env $83
	note A#3, 16
	note A#3, 16
	note C_4, 10
	note A#3, 25
	snd_duty75_len_env $35
	snd_pan_right
	snd_call_1 Song13_74AF
	note C_4, 11
	snd_pan_both
	snd_transpose_0
	snd_duty75_len_env $83
	note D_4, 16
	note D_4, 16
	note D_4, 10
	note D_4, 11
	snd_duty75_len_env $35
	snd_pan_left
	snd_transpose_add 12
	snd_call_1 Song13_74C8
	snd_call_1 Song13_74CE
	snd_pan_both
	snd_transpose_0
	snd_duty75_len_env $83
	snd_call_1 Song13_74F0
	note A#3, 9
	snd_duty75_len_env $35
	snd_pan_right
	note G_5, 2
	snd_length_4
	note A#5
	note C_6
	note A#5
	note G_5
	snd_length_off
	note F_5, 5
	note F#5, 6
	note G_5, 5
	note D#5, 5
	note C_5, 6
	snd_pan_both
	snd_jump Song13_Ch2

Song13_73EB:
	snd_duty75_len_env $34
	rest 7
	snd_pan_left
	snd_call_1 Song13_74DB
	note C_4, 9
	snd_ret_pan_both

Song13_73F6:
	snd_duty75_len_env $34
	rest 7
	snd_pan_left
	note C_4, 10
	note C_4, 6
	note D#4, 16
	note D#4, 16
	note F_4, 10
	note D#4, 6
	rest 42
	note G_3, 6
	note A#3, 9
	snd_ret_pan_both

Song13_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_preset1 2
	snd_vol_4

Song13_7417:
	note C_3, 10
	rest 48
	note A#2, 5
	rest 1
	note C_3, 10
	rest 6
	note C_3, 10
	rest 16
	note D_3, 20
	rest 2
	note D#3, 10
	rest 48
	note D_3, 5
	rest 1
	note D#3, 10
	rest 6
	note D#3, 10
	rest 16
	note A_2, 20
	rest 2
	note A#2, 10
	rest 48
	note A_2, 5
	rest 1
	note A#2, 10
	rest 6
	note A#2, 10
	rest 16
	note D#3, 20
	rest 2
	note F_3, 10
	rest 48
	note D#3, 5
	rest 1
	note F_3, 10
	rest 6
	note F_3, 10
	rest 16
	note A#2, 6
	note A#3, 9
	rest 1
	note B_2, 5
	rest 1
	snd_jump Song13_7417

Song13_Ch4:
	snd_call_7 Song13_748A
	snd_call_1 Song13_74FB
	note NOISE_12, 6
	snd_duty12_env $32
	note NOISE_12, 10
	snd_call_1 Song13_7516
	snd_duty12_env $82
	note NOISE_12, 10
	snd_duty12_env $81
	note NOISE_12, 6
	snd_jump Song13_Ch4

Song13_748A:
	snd_call_1 Song13_74FB
	snd_call_1 Song13_7588
	snd_call_1 Song13_7516
	snd_duty12_env $32
	note NOISE_2, 10
	snd_duty12_env $31
	note NOISE_3, 6
	snd_ret

Song13_749C:
	snd_pan_both
	snd_length 128
	rest
	rest
	rest
	rest
	snd_ret_length_off

Song13_74A4:
	note F_4, 16
	note C_4, 16
	note C_4, 16
	note A#3, 10
	note C_4, 16
	snd_ret

Song13_74AF:
	snd_transpose_add 12
	note F_4, 2
	snd_length_4
	note F#4
	note G_4
	note A#4
	note C_5
	snd_length_off
	note A#4, 5
	note G_4, 5
	note F_4, 6
	note F#4, 5
	note G_4, 5
	note F_4, 3
	note D#4, 3
	snd_ret

Song13_74C8:
	snd_call_1 Song13_74CE
	note F_4, 5
	snd_ret

Song13_74CE:
	note B_4, 5
	note A#4, 6
	note F_4, 5
	note C_5, 5
	note B_4, 3
	note A#4, 3
	snd_ret

Song13_74DB:
	rest 16
	note C_4, 10
	note C_4, 6
	rest 16
	note C_4, 10
	note C_4, 6
	note A#3, 10
	note C_4, 16
	note D#4, 16
	note D#4, 6
	snd_ret

Song13_74F0:
	note C_4, 16
	note A_3, 16
	note A_3, 16
	note G_3, 10
	note A_3, 16
	snd_ret

Song13_74FB:
	snd_duty12_env $72
	note NOISE_14, 10
	snd_call_1 Song13_7586
	snd_duty12_env $31
	note NOISE_3, 6
	snd_duty12_env $81
	note NOISE_12, 10
	snd_call_1 Song13_7586
	snd_duty12_env $72
	note NOISE_14, 6
	note NOISE_14, 10
	snd_duty12_env $31
	snd_ret

Song13_7516:
	snd_duty12_env $31
	note NOISE_3, 6
	snd_duty12_env $81
	note NOISE_12, 10
	snd_duty12_env $31
	note NOISE_3, 6
	snd_ret

Song13_7523:
	rest 32
	note G_5, 10
	note G_5, 12
	note G_5, 10
	note G_5, 10
	note F#5, 12
	note F#5, 10
	note F#5, 10
	note F_5, 12
	note F_5, 10
	note D#5, 16
	note C_5, 16
	note A#4, 16
	note C_5, 10
	note G_4, 6
	note F_4, 10
	note G_4, 22
	rest 64
	note F_4, 10
	note F#4, 6
	note G_4, 10
	note A#4, 16
	note G_4, 6
	note A#4, 10
	note C_5, 16
	note D#5, 6
	note F_5, 16
	note F#5, 10
	note F#5, 12
	note F#5, 10
	note F_5, 10
	note D#5, 6
	note C_5, 12
	note C#5, 2
	note D_5, 2
	note D#5, 10
	note C_5, 22
	snd_ret

Song13_756E:
	snd_duty75_len_env $83
	snd_vibrato_off
	note D#4, 32
	note C_4, 32
	note A#3, 16
	note C_4, 10
	snd_ret

Song13_757A:
	snd_duty75_len_env $83
	snd_vibrato_off
	note A#3, 32
	note G_3, 32
	note F_3, 16
	note G_3, 10
	snd_ret

Song13_7586:
	snd_duty12_env $31

Song13_7588:
	note NOISE_3, 6
	snd_duty12_env $32
	note NOISE_2, 10
	snd_ret

Song10_Ch1:
	snd_vibrato_off
	snd_duty25_env $51
	snd_length_4
	note F_2
	note D_2
	note F_2
	note F#2
	snd_length_off
	snd_call_2 Song10_779E
	snd_call_2 Song10_762A
	snd_transpose 5
	snd_call_2 Song10_762A
	snd_transpose_0
	snd_call_1 Song10_762A
	snd_call_1 Song10_7609
	snd_duty25_env $51
	snd_call_1 Song10_7793
	snd_call_1 Song10_7788
	snd_call_2 Song10_762A
	snd_transpose 5
	snd_call_2 Song10_762A
	snd_transpose_0
	snd_call_1 Song10_762A
	snd_call_1 Song10_7609
	snd_duty12_env $84
	rest 8
	note C_4, 8
	note A#3, 4
	note C_4, 8
	snd_vibrato_delay 4, 1, 3, 2
	note D#4, 12
	snd_vibrato_off
	note C_4, 8
	note A#3, 4
	note C_4, 12
	rest 8
	note C_4, 8
	note A#3, 4
	note C_4, 20
	note C_4, 8
	note A#3, 4
	note C_4, 12
	snd_call_1 Song10_7838
	rest 8
	note C_4, 12
	note C_4, 12
	snd_call_1 Song10_784A
	note A#3, 4
	snd_duty12_env $84
	snd_call_1 Song10_7838
	snd_call_1 Song10_784A
	note A#3, 8
	snd_length_4
	note G#3
	note C_4
	note D#4
	snd_length_off
	note F_4, 16
	snd_jump Song10_Ch1

Song10_7609:
	snd_duty12_env $84
	snd_vibrato_delay 4, 1, 3, 2
	note C_4, 8
	snd_call_1 Song10_785C
	note G_4, 8
	snd_duty12_env $84
	snd_vibrato_delay 4, 1, 3, 2
	note C_4, 4
	note C#4, 4
	note D_4, 8
	snd_call_1 Song10_785C
	note G_4, 16
	snd_ret

Song10_762A:
	snd_duty12_env $82
	rest 4
	note F_3, 4
	note G_3, 8
	note A#3, 4
	note G_3, 8
	snd_duty12_env $84
	snd_vibrato_delay 4, 1, 3, 2
	note C_4, 12
	snd_duty12_env $82
	snd_vibrato_off
	snd_length_4
	note A#3
	note G_3
	note A#3
	snd_length_off
	note G_3, 12
	snd_ret

Song10_Ch2:
	snd_duty25_env $41
	snd_length_4
	note F_3
	note D_3
	note F_3
	note F#3
	snd_length_off
	snd_transpose_add 12
	snd_call_2 Song10_779E
	snd_call_1 Song10_76B6
	snd_duty25_env $21
	snd_transpose_add 12
	snd_call_1 Song10_7793
	snd_call_1 Song10_7788
	snd_call_1 Song10_76B6
	snd_duty12_env $84
	rest 8
	note G_3, 8
	note F_3, 4
	note G_3, 8
	snd_vibrato_delay 4, 1, 3, 2
	note A#3, 12
	snd_vibrato_off
	note G_3, 8
	note F_3, 4
	note G_3, 12
	rest 8
	note G_3, 8
	note F_3, 4
	note G_3, 20
	note G_3, 8
	note F_3, 4
	note G_3, 12
	snd_call_1 Song10_7870
	rest 8
	note G_3, 12
	note G_3, 12
	snd_pan_right
	snd_call_1 Song10_7882
	note C_4, 1
	snd_pan_both
	snd_duty12_env $84
	snd_call_1 Song10_7870
	snd_pan_left
	snd_call_1 Song10_7882
	note C_4, 4
	note A#3, 8
	snd_length_4
	note G#3
	note C_4
	note D#4
	snd_length_off
	note F_4, 9
	snd_vibrato_off
	snd_pan_both
	snd_jump Song10_Ch2

Song10_76B6:
	snd_transpose_0
	snd_call_2 Song10_76E9
	snd_transpose 5
	snd_call_2 Song10_76E9
	snd_transpose_0
	snd_call_1 Song10_76E9
	snd_duty12_env $84
	snd_vibrato_delay 4, 1, 3, 2
	note G_3, 8
	snd_pan_right
	snd_call_1 Song10_7891
	note G_4, 3
	snd_pan_both
	snd_duty12_env $84
	snd_vibrato_delay 4, 1, 3, 2
	note G_3, 4
	note G_3, 4
	note G#3, 8
	snd_pan_left
	snd_call_1 Song10_7891
	note G_4, 11
	snd_pan_both
	snd_vibrato_off
	snd_ret

Song10_76E9:
	snd_duty12_env $53
	snd_pan_left
	rest 7
	note F_3, 4
	note G_3, 8
	note A#3, 4
	note G_3, 5
	snd_pan_both
	snd_duty12_env $84
	snd_vibrato_delay 4, 1, 3, 2
	note G_3, 12
	snd_duty12_env $82
	snd_vibrato_off
	note F_3, 8
	note F_3, 16
	snd_ret

Song10_Ch3:
	snd_duty_env_len $40, $00, $00
	snd_transpose_12
	snd_wave 2
	snd_vol_4
	snd_call_1 Song05_6650
	note D_2, 2
	rest 2
	snd_call_1 Song10_778B
	snd_call_3 Song10_779E
	snd_call_1 Song10_7757
	snd_call_1 Song10_7793
	snd_call_1 Song10_7788
	snd_call_1 Song10_779E
	snd_call_1 Song10_7757
	snd_call_6 Song10_6DBC
	snd_call_1 Song10_781B
	snd_call_2 Song10_7818
	snd_call_4 Song10_7808
	snd_call_4 Song10_7810
	snd_call_8 Song10_7828
	snd_call_4 Song10_7808
	snd_call_4 Song10_7810
	snd_call_4 Song10_7828
	snd_call_2 Song10_774F
	note A#2, 16
	snd_jump Song10_Ch3

Song10_774F:
	snd_call_1 Song07_6B7F

Song10_7752:
	note A#2, 2
	rest 2
	snd_ret

Song10_7757:
	snd_call_7 Song10_7810
	snd_call_1 Song10_7796
	snd_call_1 Song10_7793
	snd_call_1 Song10_7788
	snd_call_7 Song10_7810
	snd_call_1 Song10_7822
	snd_vol_4
	note G#2, 3
	rest 5
	snd_vol_6
	snd_call 12, Song10_782B
	snd_vol_4
	snd_call_1 Song10_782B
	note A_2, 2
	rest 2
	note A#2, 3
	rest 5
	snd_vol_6
	snd_call 12, Song10_7752
	snd_vol_4
	snd_jump Song10_7796

Song10_7788:
	snd_call_7 Song10_7830

Song10_778B:
	snd_call_1 Song05_6650
	note F#2, 2
	rest 2
	snd_ret

Song10_7793:
	snd_call_7 Song10_7830

Song10_7796:
	snd_call_1 Song07_6B7F
	note B_2, 2
	rest 2
	snd_ret

Song10_779E:
	snd_call_7 Song10_7810
	snd_jump Song10_778B

Song10_Ch4:
	snd_duty12_env $51
	snd_length_4
	note NOISE_7
	note NOISE_14
	note NOISE_7
	note NOISE_9
	snd_length_off
	snd_call_2 Song10_77CB
	snd_call 11, Song10_77DC
	snd_duty12_env $71
	snd_length_4
	note NOISE_7
	note NOISE_13
	note NOISE_7
	note NOISE_13
	snd_length_off
	snd_duty12_env $73
	note NOISE_9, 16
	snd_jump Song10_Ch4

Song10_77C2:
	note NOISE_14, 3
	rest 5
	note NOISE_14, 1
	rest 7
	snd_ret

Song10_77CB:
	snd_call 14, Song10_77DC
	snd_duty50_env $72
	snd_call_7 Song10_77C2
	snd_duty50_env $71
	snd_length_4
	note NOISE_7
	note NOISE_14
	note NOISE_7
	note NOISE_9
	snd_ret_length_off

Song10_77DC:
	snd_duty50_env $72
	note NOISE_14, 3
	rest 1
	snd_call_1 Song10_7801
	snd_duty50_env $62
	note NOISE_7, 3
	rest 1
	snd_duty12_env $31
	note NOISE_3, 2
	rest 2
	snd_duty50_env $72
	note NOISE_14, 3
	rest 1
	note NOISE_14, 2
	rest 2
	snd_duty50_env $62
	note NOISE_7, 3
	rest 1

Song10_7801:
	snd_duty12_env $31
	note NOISE_4, 2
	rest 2
	snd_ret

Song10_7808:
	snd_call_1 Song05_6650
	note F_2, 2
	rest 2
	snd_ret

Song10_7810:
	snd_call_1 Song05_6644

Song10_7813:
	note G_2, 2
	rest 2
	snd_ret

Song10_7818:
	snd_call_2 Song10_6DBC

Song10_781B:
	snd_call_1 Song05_6A90
	note D#2, 2
	rest 2

Song10_7822:
	snd_call_1 Song05_6650
	snd_jump Song10_7813

Song10_7828:
	snd_call_1 Song05_6B88

Song10_782B:
	note G#2, 2
	rest 2
	snd_ret

Song10_7830:
	snd_call_1 Song05_66CE
	note C_3, 2
	rest 2
	snd_ret

Song10_7838:
	snd_vibrato_delay 4, 1, 3, 2
	rest 8
	note D#4, 12
	note D#4, 12
	rest 8
	note A#3, 12
	note A#3, 12
	snd_ret

Song10_784A:
	snd_vibrato_off
	snd_duty50_env $A2
	rest 4
	note G_3, 4
	note C_4, 4
	note D#4, 4
	note F_4, 4
	note D#4, 4
	note C_4, 4
	snd_ret

Song10_785C:
	snd_vibrato_off
	snd_duty12_env $72

Song10_785F:
	note C_5, 4
	note D_5, 4
	note G_4, 8
	note C_5, 4
	note D_5, 4
	note F_5, 8
	note C_5, 4
	note D_5, 4
	snd_ret

Song10_7870:
	snd_vibrato_delay 4, 1, 3, 2
	rest 8
	note G#3, 12
	note G#3, 12
	rest 8
	note F_3, 12
	note F_3, 12
	snd_ret

Song10_7882:
	snd_duty50_env $57
	rest 11
	note G_3, 4
	note C_4, 4
	note D#4, 4
	note F_4, 4
	note D#4, 4
	snd_ret

Song10_7891:
	snd_duty12_env $36
	snd_vibrato_delay 3, 1, 2, 1
	rest 5
	snd_jump Song10_785F

Song14_Ch1:
	snd_duty25_env $92
	snd_vibrato_delay 2, 0, 3, 1
	snd_call_1 Song14_78B1
	rest 64
	snd_call_1 Song14_78AF
	snd_jump Song14_Ch1

Song14_78AF:
	snd_duty25_env $82

Song14_78B1:
	snd_length_4
	note C_3
	note C#3
	note C_3
	snd_length_off
	note D#3, 12
	snd_call_1 Song14_78C2
	snd_length_4
	note C_3
	note C#3
	note C_3
	snd_length_off
	note F#3, 12

Song14_78C2:
	rest 24
	snd_length_4
	note C_3
	note C#3
	note C_3
	note B_2
	snd_ret_length_off

Song14_Ch2:
	rest 5
	snd_duty25_env $35
	snd_pan_right
	snd_vibrato_delay 2, 0, 3, 1
	snd_call_1 Song14_78B1
	rest 59
	snd_pan_both
	snd_transpose_add 7
	snd_call_1 Song14_78AF
	snd_transpose_0
	snd_jump Song14_Ch2

Song14_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_wave 3
	snd_vibrato_preset1 2
	snd_vol_4

Song14_78EC:
	snd_call_8 Song10_6DBF
	snd_jump Song14_78EC

Song14_Ch4:
	snd_duty50_env $71
	snd_vibrato_off

Song14_78F5:
	snd_call_7 Song09_71A0
	snd_length_4
	snd_call_3 Song14_7274
	snd_call_8 Song02_5B3E
	snd_length_off
	snd_jump Song14_78F5
