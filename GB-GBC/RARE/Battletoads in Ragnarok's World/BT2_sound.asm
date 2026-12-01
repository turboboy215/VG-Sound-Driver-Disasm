; Battletoads in Ragnarok's World (E) - sound driver and data (Rare)
; Bank 3 $4233-$649A, plus 8 SFX stored in bank 0 ($0B89-$0BDC).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "BT2_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "BT2_macros.inc"

SECTION "BT2 SFX in bank 0", ROM0[$0B89]

Sfx08:
	sfx_header $80, $00, $F7, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note C#4, 8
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

SECTION "BT2 sound driver", ROMX[$4233], BANK[$03]

; Once per frame, after SndUpdate: write each channel's changed registers from its output image (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_4238:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_4244
	ld a,[hl]
	ld [de],a

Snd_4244:
	inc de
	inc l
	rr c
	jr nc,Snd_424C
	ld a,[hl]
	ld [de],a

Snd_424C:
	inc de
	inc l
	rr c
	jr nc,Snd_4254
	ld a,[hl]
	ld [de],a

Snd_4254:
	inc de
	inc l
	rr c
	jr nc,Snd_425F
	ld a,[hli]
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_425F:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_4238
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
	jr nz,Snd_4296
	ldh [rNR10],a

Snd_4296:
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
	jr nz,Snd_42F2
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_42F2:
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
	jr z,Snd_4314
	dec [hl]
	jr nz,SfxVibrato

Snd_4314:
	ld l,CH_SFX_SLIDE_TIMER
	dec [hl]
	jr nz,SfxVibrato
	ld l,CH_SFX_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SFX_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SFX_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_4328
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],$00

Snd_4328:
	ld b,h
	ld c,$41
	ld l,CH_SFX_SLIDE_REV
	ld a,[hl]
	and a
	ld a,[bc]
	jr z,Snd_4335
	dec [hl]
	cpl
	inc a

Snd_4335:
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
	jr z,Snd_4375
	ld l,CH_SFX_VIB_TIMER
	dec [hl]
	jr nz,Snd_4375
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
	jr nz,Snd_4375
	ld l,CH_SFX_VIB_LEN
	ld a,[hli]
	ld [hli],a
	xor a
	sub [hl]
	ld [hl],a

Snd_4375:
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
	ld l,CH_FIX_LEN
	ld [hl],a
	ld l,CH_UNUSED_29
	ld [hl],a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_TRANSPOSE
	ld [hl],a
	inc a
	ld l,CH_MUS_ON
	ld [hl],a
	ld l,CH_MUS_LEN
	ld [hl],a
	ld l,CH_STACK
	ld [hl],$00
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndInitSong_Loop
	ret

; Once per frame: add the tempo to the accumulator (a carry = one music tick), then run music and SFX on each channel
SndUpdate:
	ld a,[wSndTempoAcc]
	ld e,a
	ld a,[wSndTempo]
	add a,e
	ld [wSndTempoAcc],a
	rra
	ld [wSndTick],a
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
	jr nc,Snd_448B
	call MusCommand
	jr MusUpdate_Read

Snd_448B:
	jr z,MusRest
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
	jr z,Snd_44B6
	ld [hl],a
	ld l,CH_VOL
	and $F0
	ld [hli],a
	ld [hl],a
	jr MusNote_Trigger

Snd_44B6:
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
	jr nz,Snd_44DB
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_44DB:
	ld l,CH_MUS_LEN
	ld [hl],a
	ret

MusRest:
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
	jr z,Snd_4500
	dec [hl]
	ret nz

Snd_4500:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	ret nz
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_4513
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_4513:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_4522
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_4525

Snd_4522:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_4525:
	bit 7,a
	jr nz,Snd_452A
	inc c

Snd_452A:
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
	jr z,Snd_4550
	dec b

Snd_4550:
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
	jr nz,Snd_4589
	res 3,b

Snd_4589:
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

MusCmd_Sweep:
	ld a,[de]
	ld [wSndSweep],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_4636

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_4636:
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
	jr Snd_46F2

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

Snd_46F2:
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

MusCmd_RetReset:
	ld l,CH_VOL_ALT
	ld [hl],$00

MusCmd_RetLengthOff:
	call MusCmd_LengthOff

MusCmd_Ret:
	ld l,CH_STACK
	ld l,[hl]
	dec [hl]
	jr z,Snd_4748
	inc l
	inc l
	inc l
	ld a,[hli]
	ld c,[hl]
	ld l,CH_MUS_PTR
	ld [hli],a
	ld [hl],c
	ret

Snd_4748:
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
	jr Snd_476C

MusCmd_Length2:
	ld a,$02
	jr Snd_476C

MusCmd_Length6:
	ld a,$06
	jr Snd_476C

MusCmd_Length8:
	ld a,$08
	jr Snd_476C

MusCmd_Length4:
	ld a,$04

Snd_476C:
	dec de
	jr SetFixLen

MusCmd_Length:
	ld a,[de]

SetFixLen:
	ld l,CH_FIX_LEN
	ld [hl],a
	jp MusCmd_Next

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
	jr Snd_4790

TblVibPreset:
	db $02, $00, $02

MusCmd_VibratoDelay:
	call ReadVibratoArgs
	inc de
	ld a,[de]

Snd_4790:
	ld l,CH_VIB_TIMER
	ld [hl],a
	jp MusCmd_Next

MusCmd_Vibrato:
	call ReadVibratoArgs
	jp MusCmd_Next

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

MusCmd_VolAlt48:
	ld a,$48
	jr Snd_47C2

MusCmd_VolAlt5a:
	ld a,$5A
	jr Snd_47C2

MusCmd_VolAlt:
	ld a,[de]
	inc de

Snd_47C2:
	ld l,CH_VOL_ALT
	ld [hl],a
	ld l,CH_VOL_SET
	swap a
	and $F0
	ld [hl],a
	jr Snd_4803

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

SetVolume:
	ld l,CH_VOL_SET
	ld [hl],a

MusCmd_VolAltOff:
	ld l,CH_VOL_ALT
	ld [hl],$00

Snd_4803:
	jp MusCmd_Store

MusCmd_Vol:
	ld l,CH_VOL_SET
	ld a,[de]
	swap a
	ld [hl],a
	ld l,CH_VOL_ALT
	ld [hl],$00
	jp MusCmd_Next

MusCmd_Tempo:
	ld c,$00

Snd_4815:
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	jp MusCmd_Next

MusCmd_TempoAdd:
	ld a,[wSndTempo]
	ld c,a
	jr Snd_4815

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
	jp MusCmd_Next

MusCmd_TransposeAdd:
	ld l,CH_TRANSPOSE
	ld a,[de]
	add a,[hl]
	ld [hl],a
	jp MusCmd_Next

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
	jp MusCmd_Next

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

Snd_48FF:
	ld a,[hli]
	ld [de],a
	inc de
	dec b
	jr nz,Snd_48FF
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

Song16_Ch1:
	snd_call_2 Song16_49A6
	snd_transpose_add 5
	snd_call_2 Song16_49A6
	snd_transpose_add -5
	snd_jump_back Song16_Ch1

Song16_49A6:
	snd_duty25_env $74
	note E_3, 8
	note E_3, 4
	note F#3, 8
	note G_3, 12
	snd_duty50_env $A1
	note E_3, 8
	snd_length_4
	note E_3
	note D_3
	note B_2
	note D_3
	note A_2
	note G_2
	snd_ret_length_off

Song16_Ch2:
	rest 1

Song16_49BE:
	snd_call_2 Song16_49CA
	snd_transpose_add 5
	snd_call_2 Song16_49CA
	snd_transpose_add -5
	snd_jump_back Song16_49BE

Song16_49CA:
	snd_duty25_env $74
	note B_2, 8
	note B_2, 4
	note C#3, 8
	note D_3, 12
	snd_duty50_env $55
	rest 5
	note E_3, 8
	snd_length_4
	note E_3
	note D_3
	note B_2
	note D_3
	snd_length_off
	note A_2, 3
	snd_ret

Song16_Ch3:
	rest 2
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3
	snd_vol_4

Song16_49ED:
	snd_call_2 Song16_49F9
	snd_transpose_add 5
	snd_call_2 Song16_49F9
	snd_transpose_add -5
	snd_jump_back Song16_49ED

Song16_49F9:
	snd_duty_env_len $D0, $40, $40
	note E_2, 8
	snd_duty75_len48
	snd_length_4
	snd_call 13, Song16_4A05

Song16_4A05:
	note E_2
	snd_ret

Song16_Ch4:
	rest 1

Song16_4A09:
	snd_duty50_env $A1
	note NOISE_14, 8
	note NOISE_14, 4
	snd_duty12_env $71
	note NOISE_7, 8
	snd_duty50_env $A1
	note NOISE_14, 8
	snd_duty12_env $71
	note NOISE_7, 8
	snd_duty50_env $A1
	note NOISE_14, 8
	snd_duty12_env $71
	note NOISE_7, 8
	snd_duty50_env $A1
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty12_env $71
	note NOISE_7, 4
	snd_jump_back Song16_4A09

Song15_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3
	snd_duty75_len32
	snd_vol_4

Song15_4A38:
	snd_length_4

Song15_4A39:
	note A_2
	note E_2
	note G_2
	note A_2
	note B_2
	note B_2
	note A_2
	note B_2
	note C_3
	note A_2
	note C_3
	note D_3
	note C_3
	note B_2
	note A_2
	note G_2
	snd_jump_back Song15_4A39

Song15_Ch1:
	snd_duty25_env $91
	snd_jump_back Song15_4A38

Song15_Ch2:
	snd_duty25_env $52
	rest 5
	snd_pan_right
	snd_jump_back Song15_4A38

Song15_Ch4:
	snd_duty50_env $A1
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 8
	snd_duty50_env $A1
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty12_env $72
	note NOISE_7, 8
	snd_jump_back Song15_Ch4

Song09_Ch1:
	snd_transpose_0
	snd_vibrato_preset
	snd_duty12_env $A1
	snd_length_2
	snd_call 14, Song09_4B78
	snd_length_off
	rest 32
	snd_vol_alt_off
	rest 96
	snd_call_1 Song09_4B2C
	snd_call_1 Song09_4B12
	snd_transpose_add -4
	snd_length_2
	snd_call_4 Song09_4B78
	snd_vol_alt_off
	snd_length_off
	snd_transpose_0
	snd_call_1 Song09_4B2C
	snd_call_1 Song09_4B12
	snd_call_1 Song09_4B2C
	snd_length_2
	snd_call_8 Song09_4B78
	snd_length_off
	snd_vol_alt_off
	snd_call_2 Song09_4AF0
	snd_transpose_add 7
	snd_call_16 Song09_4BE1
	snd_call_2 Song09_4AA4
	snd_jump_back Song09_Ch1

Song09_4AA4:
	snd_duty12_env $A1
	snd_length_2
	snd_vol_alt_5A
	note D_3
	note D_3
	note F_3
	note D_3
	note A_3
	note F_3
	note C_4
	note C_4
	snd_vol_alt_48
	note D_3
	note C_4
	note F_3
	note D_3
	note A_3
	note F_3
	note C_4
	note C_4
	snd_vol_alt_5A
	note F_3
	note C_4
	note A_3
	note F_3
	note C_4
	note A_3
	note E_4
	note C_4
	snd_vol_alt_48
	note F_3
	note E_4
	note A_3
	note F_3
	note C_4
	note A_3
	note E_4
	note C_4
	snd_vol_alt_5A
	note A_3
	note E_4
	note C_4
	note A_3
	note E_4
	note C_4
	note G_4
	note E_4
	snd_vol_alt_48
	note A_3
	note G_4
	note C_4
	note A_3
	note E_4
	note C_4
	note G_4
	note E_4
	snd_vol_alt_5A
	note C_4
	note G_4
	note E_4
	note C_4
	note G_4
	note E_4
	note B_4
	note G_4
	snd_vol_alt_48
	note C_4
	note B_4
	note E_4
	note C_4
	note G_4
	note E_4
	note B_4
	note G_4
	snd_ret_reset

Song09_4AF0:
	snd_duty12_env $A1
	snd_length_2
	snd_vol_alt $8E
	note G_3
	note G_3
	snd_call_1 Song09_4B0B
	snd_vol_alt $6C
	snd_call_1 Song09_4B09
	snd_vol_alt_5A
	snd_call_1 Song09_4B09
	snd_vol_alt $47
	snd_call_1 Song09_4B09
	snd_ret_reset

Song09_4B09:
	note G_3
	note C_5

Song09_4B0B:
	note C_4
	note G_3
	note G_4
	note C_4
	note C_5
	note G_4
	snd_ret

Song09_4B12:
	snd_duty12_env $A1
	note C_3, 2
	note C_3, 2
	note C_3, 2
	note C_3, 6
	note C_3, 2
	note C_3, 2
	note C_3, 2
	note C_3, 2
	note C_3, 4
	snd_length_2
	note C_3
	note C_3
	note C_3
	note C_3
	snd_ret_length_off

Song09_4B2C:
	snd_duty12_env $A1
	snd_length_2
	snd_vol_alt_5A
	note D_4
	note D_4
	note F_4
	note D_4
	note D_4
	note F_4
	note G_4
	note D_4
	snd_vol_alt_48
	note D_4
	note G_4
	note F_4
	note D_4
	note D_4
	note F_4
	note G_4
	note D_4
	snd_vol_alt_5A
	note D_4
	note G_4
	note A_4
	note D_4
	note D_4
	note A_4
	note A#4
	note D_4
	snd_vol_alt_48
	note D_4
	note A#4
	note F_4
	note D_4
	note D_4
	note A_4
	note A#4
	note D_4
	snd_vol_alt_5A
	note D_5
	note A#4
	note A_4
	note D_5
	note C_5
	note A_4
	note G_4
	note C_5
	snd_vol_alt_48
	note D_5
	note G_4
	note A_4
	note D_5
	note C_5
	note A_4
	note G_4
	note C_5
	snd_vol_alt_5A
	note A#4
	note G_4
	note F_4
	note A#4
	note A_4
	note F_4
	note E_4
	note A_4
	snd_vol_alt_48
	note A#4
	note E_4
	note F_4
	note A#4
	note A_4
	note F_4
	note E_4
	note A_4
	snd_ret_reset

Song09_4B78:
	snd_vol_alt_5A
	note D_3
	note D_3
	note A_2
	note D_3
	note D_3
	note A_2
	note G_2
	note D_3
	snd_vol_alt_48
	note D_3
	note G_2
	note A_2
	note D_3
	note D_3
	note A_2
	note G_2
	note D_3
	snd_ret

Song09_Ch2:
	rest 1
	snd_transpose_0

Song09_4B8E:
	snd_vibrato_preset
	snd_duty50_env $38
	snd_slide_down 0, 2, 88, 2, 0
	snd_pan_left
	note G_6, 128
	snd_pan_both
	snd_transpose -3
	snd_length_2
	snd_duty12_env $A1
	snd_call_2 Song09_4B78
	snd_transpose_12
	snd_call_8 Song09_4B78
	snd_length_off
	snd_vol_alt_off
	snd_call_16 Song09_4BE1
	snd_call_1 Song09_4BCD
	snd_transpose_add -4
	snd_call_16 Song09_4BE1
	snd_transpose_0
	snd_call_1 Song09_4BCD
	snd_transpose_add -12
	snd_call_1 Song09_4B2C
	snd_transpose_0
	snd_call_16 Song09_4BE1
	snd_transpose_add 12
	snd_call_2 Song09_4AF0
	snd_transpose_0
	snd_call 32, Song09_4BE1
	snd_jump_back Song09_4B8E

Song09_4BCD:
	snd_duty12_env $A1
	snd_length_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 6
	snd_length_2
	snd_call_1 Song09_54F4
	snd_length_4
	note G_2
	snd_length_2
	snd_call_1 Song09_54F4
	snd_ret_length_off

Song09_4BE1:
	snd_duty25_env $A1
	snd_length_2
	snd_vol_8
	note D_2
	snd_vol_6
	note D_2
	snd_vol_4
	note D_2
	snd_vol_2
	note D_2
	snd_vol_4
	note D_2
	snd_vol_6
	note D_2
	snd_vol_8
	note D_2
	snd_vol_10
	note D_2
	snd_ret_length_off

Song09_Ch3:
	snd_wave 2

Song09_4BF7:
	snd_transpose_12
	snd_vibrato_delay 1, 0, 1, 2
	snd_duty_env_len $E0, $20, $40
	note D_2, 32
	note D_2, 4
	note D_2, 28
	note D_2, 32
	note D_2, 4
	note D_2, 28
	note D_2, 32
	note D_2, 4
	note D_2, 28
	snd_duty_env_len $F0, $40, $80
	snd_slide_down 0, 2, 88, 4, 0
	note D_3, 128
	rest 128
	snd_call_16 Song09_4C4E
	snd_call_1 Song09_4C58
	snd_transpose_0
	snd_call_16 Song09_4C44
	snd_transpose_12
	snd_call_1 Song09_4C58
	rest 128
	snd_call_16 Song09_4C4E
	snd_duty_env_len $F0, $40, $80
	note C_3, 64
	note C_2, 64
	rest 64
	snd_call 28, Song09_4C4E
	snd_jump_back Song09_4BF7

Song09_4C44:
	snd_duty_env_len $E0, $20, $40
	note A#2, 8
	snd_vol_4
	note A#2, 8
	snd_ret

Song09_4C4E:
	snd_duty_env_len $E0, $20, $40
	note D_2, 8
	snd_vol_4
	note D_2, 8
	snd_ret

Song09_4C58:
	snd_duty75_len48
	snd_length_2
	note C_2
	note C_2
	note C_2
	snd_length_6
	note C_2
	snd_length_2
	note C_2
	note C_2
	note C_2
	note C_2
	snd_length_4
	note C_2
	snd_length_2
	note C_2
	note C_2
	note C_2
	note C_2
	snd_ret_length_off

Song09_Ch4:
	rest 1
	snd_duty12_env $91

Song09_4C70:
	snd_call 5, Song09_4CAF
	rest 128
	snd_call_2 Song09_4C8D
	rest 128
	snd_call 32, Song09_4CA5
	snd_duty12_env $58
	note NOISE_14, 128
	rest 128
	snd_duty12_env $81
	snd_call 48, Song09_4CA5
	snd_jump_back Song09_4C70

Song09_4C8D:
	snd_call 32, Song09_4CA5
	snd_vol_8
	snd_length_2
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_length_6
	note NOISE_14
	snd_length_2
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_length_4
	note NOISE_14
	snd_length_2
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_ret_length_off

Song09_4CA5:
	snd_length_2
	snd_vol_8
	note NOISE_1
	snd_vol_5
	note NOISE_1
	snd_vol_4
	note NOISE_1
	snd_vol_2
	note NOISE_1
	snd_ret_length_off

Song09_4CAF:
	snd_length_8
	snd_vol_6
	snd_call_8 Song09_4CB5
	snd_ret_length_off

Song09_4CB5:
	note NOISE_2
	snd_ret

Song14_Ch1:
	snd_duty50_env $68
	snd_slide 0, 1, 111, 5, 0
	note E_2, 224

Song14_4CC1:
	snd_call_1 Song14_4CF2
	snd_duty25_env $71
	snd_call_6 Song14_4CEC
	snd_call_1 Song14_4CE5
	snd_call_4 Song14_4CEC
	snd_length_4
	snd_vol_12
	note E_2
	note D_2
	note E_2
	note G_2
	note A_2
	note G_2
	note E_2
	note D_2
	snd_length_off
	snd_call_6 Song14_4CEC
	snd_call_1 Song14_4CE5
	snd_call_4 Song14_4CEC
	snd_jump_back Song14_4CC1

Song14_4CE5:
	snd_length_4
	snd_vol_12
	note D_2
	note E_2
	note G_2
	note A_2
	snd_ret_length_off

Song14_4CEC:
	snd_length_4
	snd_vol_12
	note E_2
	snd_vol_8
	note E_2
	snd_ret_length_off

Song14_4CF2:
	snd_duty12_env $92
	note E_3, 2
	snd_length_1
	note G_3
	snd_vol_alt $95
	note E_3
	note A_3
	note G_3
	note B_3
	note A_3
	note D_4
	note B_3
	note B_3
	note D_4
	note D_4
	note B_3
	note E_4
	note D_4
	note D_4
	note E_4
	note E_4
	note D_4
	note G_4
	note E_4
	note A_4
	note G_4
	note B_4
	note A_4
	note D_5
	note B_4
	note E_5
	note D_5
	note G_5
	note E_5
	snd_ret_reset

Song14_Ch2:
	snd_duty50_env $48
	snd_slide 0, 1, 111, 5, 0
	note B_2, 224

Song14_4D22:
	snd_transpose_add 12
	snd_call_1 Song14_4CF2
	snd_transpose_add -12
	snd_duty25_env $71
	rest 5
	snd_call_6 Song14_4D56
	snd_call_1 Song14_4D4F
	snd_call_4 Song14_4D56
	snd_length_4
	snd_vol_7
	note E_2
	note D_2
	note E_2
	note G_2
	note A_2
	note G_2
	note E_2
	note D_2
	snd_length_off
	snd_call_6 Song14_4D56
	snd_call_1 Song14_4D4F
	snd_call_3 Song14_4D56
	snd_vol_7
	note E_2, 3
	snd_jump_back Song14_4D22

Song14_4D4F:
	snd_length_4
	snd_vol_7
	note D_2
	note E_2
	note G_2
	note A_2
	snd_ret_length_off

Song14_4D56:
	snd_length_4
	snd_vol_7
	note E_2
	snd_vol_4
	note E_2
	snd_ret_length_off

Song14_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3
	snd_duty75_len48
	snd_vol_6
	snd_call_1 Song14_4D81
	snd_call_4 Song14_4D97
	snd_call_1 Song14_4D76

Song14_4D6E:
	snd_call_1 Song14_4D81
	snd_call_8 Song14_4D97
	snd_jump_back Song14_4D6E

Song14_4D76:
	snd_length_4
	snd_vol_2
	note E_2
	note D_2
	note E_2
	note G_2
	note A_2
	note G_2
	note E_2
	note D_2
	snd_ret_length_off

Song14_4D81:
	snd_call_6 Song14_4D97
	snd_call_1 Song14_4D90
	snd_call_4 Song14_4D97
	snd_call_1 Song14_4D76
	snd_call_6 Song14_4D97

Song14_4D90:
	snd_length_4
	snd_vol_2
	note D_2
	note E_2
	note G_2
	note A_2
	snd_ret_length_off

Song14_4D97:
	snd_length_4
	snd_vol_2
	note E_2
	snd_vol_4
	note E_2
	snd_ret_length_off

Song14_Ch4:
	snd_duty25_env $71
	snd_call 14, Song14_4DC6

Song14_4DA3:
	snd_call_1 Song14_4DAC
	snd_call 14, Song14_4DBC
	snd_jump_back Song14_4DA3

Song14_4DAC:
	snd_length_4
	snd_vol_9
	note NOISE_14
	snd_vol_7
	note NOISE_7
	snd_vol_5
	note NOISE_7
	snd_vol_2
	note NOISE_7
	snd_vol_7
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_ret_length_off

Song14_4DBC:
	snd_length_4
	snd_vol_9
	note NOISE_14
	snd_vol_5
	note NOISE_1
	snd_vol_7
	note NOISE_7
	snd_vol_3
	note NOISE_7
	snd_ret_length_off

Song14_4DC6:
	snd_length_4
	snd_vol_7
	note NOISE_1
	snd_vol_5
	note NOISE_1
	snd_vol_3
	note NOISE_1
	snd_vol_2
	note NOISE_1
	snd_ret_length_off

Song12_Ch1:
	snd_duty12_env $48
	note C#5, 2
	note D_5, 2
	note D#5, 2
	snd_slide_down 2, 0, 111, 2, 0
	note E_4, 232
	note D_3, 8
	note E_3, 8
	note G_5, 8

Song12_4DE6:
	snd_call_2 Song12_4E8B
	snd_call_1 Song12_4E6B
	snd_call_2 Song12_4E8B
	snd_duty12_env $83
	snd_call_1 Song12_4E0F
	note A_3, 32
	note A_3, 10
	note A_3, 11
	note A#3, 11
	snd_transpose 2
	snd_call_1 Song12_4E7B
	snd_slide_down 4, 0, 127, 2, 0
	note G_4, 248
	rest 16
	snd_transpose_all 0
	snd_jump_back Song12_4DE6

Song12_4E0F:
	snd_call_1 Song12_4E46
	note A_3, 16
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
	snd_duty12_env $83

Song12_4E46:
	note A_3, 13
	rest 3
	note A_3, 16
	rest 8
	note A_3, 16
	rest 8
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

Song12_4E6B:
	snd_duty12_env $83
	snd_call_1 Song12_4E7B
	snd_slide_down 4, 0, 111, 2, 0
	note G_4, 128
	note G_5, 8
	snd_ret

Song12_4E7B:
	snd_call_1 Song12_4E0F
	note A_3, 13
	rest 3
	note A_3, 16
	rest 8
	note B_3, 16
	snd_duty12_env $48
	snd_ret

Song12_4E8B:
	snd_duty25_env $85
	note E_3, 13
	rest 3
	note F#3, 13
	rest 3
	note G_3, 13
	rest 11
	snd_duty12_env $65
	snd_slide 0, 0, 7, 5, 0
	note G_4, 16
	note A_4, 8
	note A_4, 8
	note A_4, 8
	note A_4, 8
	snd_vibrato_delay 3, 0, 3, 4
	note G_4, 24
	snd_vibrato_off
	snd_duty25_env $85
	note A_3, 13
	rest 3
	note F#3, 13
	rest 3
	note G_3, 13
	rest 11
	snd_duty12_env $64
	note A_2, 16
	note A_2, 8
	note B_2, 8
	note B_2, 8
	note C_3, 8
	note D_3, 8
	note E_3, 8
	snd_duty12_env $62
	note G_5, 8
	snd_ret

Song12_Ch2:
	snd_duty12_env $48
	note G#4, 2
	note A_4, 2
	note A#4, 2
	snd_slide_down 2, 0, 111, 2, 0
	note B_3, 232
	note D_2, 8
	note E_2, 8
	note D_5, 8

Song12_4EEC:
	snd_call_2 Song12_4FA6
	snd_call_1 Song12_4F26
	snd_call_2 Song12_4FA6
	snd_call_1 Song12_4EFA
	snd_jump_back Song12_4EEC

Song12_4EFA:
	snd_call_1 Song12_4F44
	note E_3, 32
	note E_3, 10
	note E_3, 11
	note F_3, 11
	snd_transpose 2
	snd_call_1 Song12_4F50
	note E_3, 16
	snd_transpose 14
	snd_call_1 Song12_4F75
	snd_transpose 2
	snd_call_1 Song12_4F4E
	snd_call_1 Song12_4F37
	snd_slide_down 4, 0, 127, 2, 0
	note E_4, 248
	rest 16
	snd_transpose_all 0
	snd_ret

Song12_4F26:
	snd_call_1 Song12_4F44
	snd_call_1 Song12_4F37
	snd_slide_down 4, 0, 111, 2, 0
	note E_4, 128
	note D_5, 8
	snd_ret

Song12_4F37:
	note E_3, 13
	rest 3
	note E_3, 16
	rest 8
	note F#3, 16
	snd_duty12_env $48
	snd_ret

Song12_4F44:
	snd_call_1 Song12_4F4E
	note E_3, 16
	snd_transpose_12
	snd_call_1 Song12_4F75
	snd_transpose_0

Song12_4F4E:
	snd_duty12_env $83

Song12_4F50:
	note E_3, 13
	rest 3
	note E_3, 16
	rest 8
	note E_3, 16
	rest 8
	note D_3, 13
	rest 3
	note D_3, 16
	rest 8
	note D_3, 16
	rest 8
	note D_3, 13
	rest 3
	note D_3, 16
	rest 8
	note D_3, 16
	rest 8
	snd_ret

Song12_4F75:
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

Song12_4FA6:
	snd_duty25_env $85
	note B_2, 13
	rest 3
	note C#3, 13
	rest 3
	note D_3, 13
	rest 22
	snd_pan_right
	snd_duty12_env $37
	snd_slide 0, 0, 7, 5, 0
	note G_4, 16
	note A_4, 8
	note A_4, 8
	note A_4, 8
	note A_4, 8
	snd_vibrato_delay 4, 0, 4, 2
	note G_4, 13
	snd_vibrato_off
	snd_pan_both
	snd_duty25_env $85
	note E_3, 13
	rest 3
	note C#3, 13
	rest 3
	note D_3, 13
	rest 18
	snd_pan_left
	snd_duty12_env $37
	note A_2, 16
	note A_2, 8
	note B_2, 8
	note B_2, 8
	note C_3, 8
	note D_3, 8
	note E_3, 1
	snd_duty12_env $62
	note D_5, 8
	snd_pan_both
	snd_ret

Song12_Ch3:
	snd_transpose_12
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 2
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol_5
	note E_4, 2
	note F_4, 2
	note F#4, 2
	snd_call 32, Song12_50C0

Song12_5010:
	snd_transpose_12
	snd_call_2 Song12_5061
	snd_call_1 Song12_5044
	snd_call_2 Song12_5061
	snd_call_1 Song12_501F
	snd_jump_back Song12_5010

Song12_501F:
	snd_call_1 Song12_50AE
	snd_call 28, Song12_5201
	note A_2, 8
	rest 2
	note A_2, 9
	rest 2
	note A_2, 9
	rest 2
	snd_transpose_add 2
	snd_call_1 Song12_50AE
	snd_call 31, Song12_5201
	snd_call 32, Song12_503F

Song12_503F:
	note C_3, 5
	rest 3
	snd_ret

Song12_5044:
	snd_call_1 Song12_50AE
	snd_call 31, Song12_5201
	snd_call 17, Song12_503F
	snd_ret

Song12_5050:
	note F#2, 5
	rest 3
	note F#2, 5
	rest 3
	note G_2, 5
	rest 3

Song12_505C:
	note G_2, 5
	rest 3
	snd_ret

Song12_5061:
	snd_call_2 Song12_50C0
	snd_call_1 Song12_5050
	snd_call_1 Song12_5201
	note E_2, 13
	rest 3
	snd_call_1 Song12_50C0
	snd_call_1 Song12_5050
	note B_2, 5
	rest 3
	note G_2, 5
	rest 3
	snd_call_2 Song12_5201
	note F#2, 5
	rest 3
	note F#2, 5
	rest 3
	snd_call_1 Song12_505C
	note D_2, 5
	rest 3
	snd_call_1 Song12_50C0
	note A_2, 13
	rest 3
	snd_call_1 Song12_5201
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
	snd_jump_back Song12_505C

Song12_50AE:
	snd_call 23, Song12_5201
	note A_2, 13
	rest 3
	snd_call_1 Song12_5201
	snd_call_1 Song12_5050
	note D_2, 5
	rest 3

Song12_50C0:
	note E_2, 5
	rest 3
	snd_ret

Song12_Ch4:
	snd_duty12_env $81
	snd_length_1
	note NOISE_4
	rest
	note NOISE_3
	rest
	note NOISE_2
	rest
	snd_length_off

Song12_50CF:
	snd_call_3 Song12_51CC
	snd_call_1 Song12_517F
	snd_call_1 Song12_51BC
	snd_call_1 Song12_511D
	snd_call_1 Song12_51CC
	snd_call_1 Song12_517F
	snd_call_1 Song12_51BC
	snd_call_1 Song12_50F0
	snd_call 7, Song12_51CC
	snd_call_1 Song12_511D
	snd_jump_back Song12_50CF

Song12_50F0:
	snd_duty12_env $B1
	note NOISE_14, 2
	rest 2
	snd_duty12_env $71
	note NOISE_2, 2
	rest 2
	note NOISE_2, 5
	rest 3
	snd_duty12_env $A1
	note NOISE_9, 5
	rest 3
	note NOISE_9, 2
	rest 2
	note NOISE_9, 2
	rest 2
	snd_duty12_env $B1
	note NOISE_14, 8
	rest 2
	note NOISE_9, 9
	rest 2
	note NOISE_9, 9
	rest 2
	snd_ret

Song12_511D:
	snd_duty12_env $B1
	note NOISE_14, 2
	rest 2
	snd_duty12_env $71
	note NOISE_2, 2
	rest 2
	note NOISE_2, 5
	rest 3
	snd_duty12_env $B1
	note NOISE_9, 2
	rest 2
	snd_duty12_env $71
	note NOISE_2, 2
	rest 2
	note NOISE_2, 5
	rest 3
	snd_duty12_env $A1
	note NOISE_14, 5
	rest 3
	snd_duty12_env $71
	note NOISE_2, 5
	rest 3
	snd_duty12_env $A1
	snd_length_2
	note NOISE_9
	rest
	snd_duty12_env $71
	note NOISE_2
	rest
	note NOISE_3
	rest
	note NOISE_2
	rest
	snd_ret_length_off

Song12_5157:
	snd_duty12_env $A1
	snd_length_2
	note NOISE_10
	rest
	note NOISE_9
	rest
	note NOISE_9
	rest
	note NOISE_9
	rest
	note NOISE_9
	rest
	note NOISE_9
	rest
	note NOISE_9
	rest
	snd_length_1
	note NOISE_8
	rest
	note NOISE_8
	rest
	snd_length_2
	note NOISE_10
	rest
	note NOISE_9
	rest
	note NOISE_10
	rest
	note NOISE_9
	rest
	note NOISE_8
	rest
	note NOISE_9
	rest
	note NOISE_8
	rest
	note NOISE_7
	rest
	snd_ret_length_off

Song12_517F:
	snd_duty12_env $B1
	note NOISE_14, 2
	rest 2
	snd_duty12_env $71
	note NOISE_2, 2
	rest 2
	note NOISE_2, 5
	rest 3
	snd_duty12_env $B1
	note NOISE_9, 5
	rest 3
	snd_duty12_env $71
	note NOISE_2, 2
	rest 2
	snd_duty12_env $B1
	note NOISE_9, 1
	rest 1
	note NOISE_9, 1
	rest 1
	note NOISE_9, 5
	rest 3
	note NOISE_9, 5
	rest 3
	note NOISE_9, 2
	rest 2
	note NOISE_9, 2
	rest 2
	snd_duty12_env $F1
	note NOISE_5, 5
	rest 3
	snd_ret

Song12_51BC:
	snd_call_3 Song12_51CC
	snd_call_1 Song12_517F
	snd_call_3 Song12_51CC
	snd_call_1 Song12_5157
	snd_call 6, Song12_51CC

Song12_51CC:
	snd_duty12_env $B1
	note NOISE_14, 2
	rest 2
	snd_duty12_env $71
	note NOISE_2, 2
	rest 2
	note NOISE_2, 5
	rest 3
	snd_duty12_env $A1
	note NOISE_9, 5
	rest 3
	snd_duty12_env $71
	note NOISE_2, 5
	rest 3
	snd_duty12_env $A1
	note NOISE_14, 5
	rest 3
	snd_duty12_env $71
	note NOISE_2, 5
	rest 3
	snd_duty12_env $A1
	note NOISE_9, 5
	rest 3
	snd_duty12_env $71
	note NOISE_2, 5
	rest 3
	snd_ret

Song12_5201:
	note A_2, 5
	rest 3
	snd_ret

Song13_Ch1:
	snd_transpose_0
	snd_call_3 Song13_52DE
	snd_call_4 Song13_52D0
	snd_duty25_env $81
	snd_call_1 Song13_5225
	snd_length_4
	note F_2
	note F_2
	snd_length_off
	snd_call_1 Song13_52A4
	snd_call_3 Song13_52A2
	snd_transpose_0
	snd_call_1 Song13_5238
	snd_call_3 Song13_5236
	snd_jump_back Song13_Ch1

Song13_5225:
	snd_length_4
	note G_2
	note A_2
	note A#2
	note C_3
	snd_length_8
	note D_3
	snd_length_4
	note G_2
	snd_length_8
	note C_3
	snd_length_4
	note A#2
	snd_length_8
	note A#2
	note A_2
	snd_ret

Song13_5236:
	snd_transpose_add 2

Song13_5238:
	snd_duty12_env $71
	snd_length_2
	snd_vol_alt_5A
	note A#2
	rest
	note A_2
	note A#2
	note A#2
	note A_2
	note A_2
	note A#2
	snd_vol_7
	note A#2
	snd_vol_5
	note A_2
	snd_vol_alt $47
	note A_2
	note A#2
	note A#2
	note A_2
	note A_2
	note A#2
	snd_vol_alt_5A
	note D_3
	note A_2
	note C_3
	note D_3
	note D_3
	note C_3
	note C_3
	note D_3
	snd_vol_alt $47
	note D_3
	note C_3
	note C_3
	note D_3
	note D_3
	note C_3
	note C_3
	note D_3
	snd_vol_alt_5A
	note F_3
	note C_3
	note D#3
	note F_3
	note F_3
	note D#3
	note D#3
	note F_3
	note F_3
	snd_vol_alt $74
	note D#3
	note D#3
	note F_3
	note F_3
	note D#3
	note D#3
	note F_3
	snd_vol_alt_5A
	note A_3
	note D#3
	note G_3
	note A_3
	note A_3
	note G_3
	note G_3
	note A_3
	snd_vol_alt $47
	note A_3
	note G_3
	note G_3
	note A_3
	note A_3
	note G_3
	note G_3
	note A_3
	snd_vol_alt_off
	snd_length_off
	snd_duty50_env $92
	snd_transpose_add -12
	note D_4, 4
	note C_4, 8
	note A#3, 8
	note A_3, 12
	note A#3, 4
	note A_3, 8
	note G_3, 8
	note F_3, 12
	snd_transpose_add 12
	snd_ret

Song13_52A2:
	snd_transpose_add 2

Song13_52A4:
	snd_duty50_env $92
	snd_length_4
	note D_4
	snd_call_1 Song13_52C0
	snd_duty50_env $92
	note D#4
	snd_duty50_env $81
	snd_call_1 Song13_52C2
	snd_duty50_env $92
	note C_4
	snd_call_1 Song13_52C0
	snd_duty50_env $92
	note B_3
	snd_call_1 Song13_52C0
	snd_ret_length_off

Song13_52C0:
	snd_duty25_env $81

Song13_52C2:
	snd_vol_10
	note G_2
	snd_vol_5
	note G_2
	snd_vol_10
	note G_2
	snd_vol_5
	note G_2
	snd_vol_10
	note G_2
	note G_2
	snd_vol_5
	note G_2
	snd_ret

Song13_52D0:
	snd_duty50_env $61
	snd_length_4
	snd_vol_alt $58
	note D_5
	note D_5
	note D_5
	note D_5
	note D_5
	note D_5
	note D_5
	note D_5
	snd_ret_reset

Song13_52DE:
	snd_duty50_env $A1
	snd_length_4
	snd_call_1 Song13_5309
	snd_call_1 Song13_540D
	snd_call_1 Song13_5308
	snd_call_1 Song13_540D
	snd_vol_10
	note D#3
	note D#3
	note D#3
	note D#3
	snd_vol_5
	note D#3
	note D#3
	note D#3
	note D#3
	snd_call_1 Song13_5308
	snd_vol_10
	note C#3
	note C#3
	note C#3
	note C#3
	snd_vol_5
	note C#3
	note C#3
	note C#3
	note C#3
	snd_call_1 Song13_5308
	snd_ret_length_off

Song13_5308:
	snd_vol_10

Song13_5309:
	note D_3
	note D_3
	note D_3
	note D_3
	snd_vol_5
	note D_3
	note D_3
	note D_3
	note D_3
	snd_ret

Song13_Ch2:
	snd_transpose_0
	snd_call_3 Song13_53E2
	snd_call_2 Song13_53C8
	snd_duty_env_len $04, $57, $80
	snd_pan_left
	rest 5
	snd_call_1 Song13_5225
	snd_length_off
	note F_2, 3
	snd_pan_both
	snd_call_1 Song13_53A3
	snd_call_3 Song13_53A1
	snd_transpose_0
	snd_call_1 Song13_5339
	snd_call_3 Song13_5337
	snd_jump_back Song13_Ch2

Song13_5337:
	snd_transpose_add 2

Song13_5339:
	snd_duty12_env $81
	snd_length_2
	snd_vol_alt_5A
	note G_2
	rest
	note F_2
	note G_2
	note G_2
	note F_2
	note F_2
	note G_2
	snd_vol_alt $47
	note G_2
	note F_2
	note F_2
	note G_2
	note G_2
	note F_2
	note F_2
	note G_2
	snd_vol_alt_5A
	note A#2
	note F_2
	note A_2
	note A#2
	note A#2
	note A_2
	note A_2
	note A#2
	snd_vol_alt $47
	note A#2
	note A_2
	note A_2
	note A#2
	note A#2
	note A_2
	note A_2
	note A#2
	snd_vol_alt_5A
	note D_3
	note A_2
	note C_3
	note D_3
	note D_3
	note C_3
	note C_3
	note D_3
	snd_vol_alt $47
	note D_3
	note C_3
	note C_3
	note D_3
	note D_3
	note C_3
	note C_3
	note D_3
	snd_vol_alt_5A
	note F_3
	note C_3
	note D#3
	note F_3
	note F_3
	note D#3
	note D#3
	note F_3
	snd_vol_alt $47
	note F_3
	note D#3
	note D#3
	note F_3
	note F_3
	note D#3
	note D#3
	note F_3
	snd_vol_alt_off
	snd_length_off
	snd_duty50_env $95
	snd_transpose_add -12
	note A#3, 4
	note A_3, 8
	note G_3, 8
	note F_3, 12
	note G_3, 4
	note F_3, 8
	note D#3, 8
	note D_3, 12
	snd_transpose_add 12
	snd_ret

Song13_53A1:
	snd_transpose_add 2

Song13_53A3:
	snd_duty50_env $92
	note A#3, 4
	snd_call_1 Song13_53BC
	snd_duty50_env $92
	note C_4, 4
	snd_call_1 Song13_53BC
	snd_duty50_env $92
	note A_3, 4
	snd_call_1 Song13_53BC
	snd_duty50_env $92
	note G_3, 4

Song13_53BC:
	snd_duty12_env $51
	snd_length_4
	note G_5
	note G_5
	note G_5
	snd_length_8
	note G_5
	snd_length_4
	note G_5
	note G_5
	snd_ret_length_off

Song13_53C8:
	snd_duty50_env $61
	snd_length_4
	snd_vol_alt $58
	note A#4
	note A#4
	note A_4
	note A_4
	note G_4
	note G_4
	note C_5
	note C_5
	note A#4
	note A#4
	note A_4
	note A_4
	note A#4
	note A#4
	note A_4
	note A_4
	snd_ret_reset

Song05_53DE:
	note A#2
	snd_ret

Song13_53E0:
	note A_2
	snd_ret

Song13_53E2:
	snd_duty50_env $A1
	snd_length_4
	snd_call_1 Song13_5418
	snd_vol_10
	snd_call_4 Song13_53E0
	snd_vol_5
	snd_call_4 Song13_53E0
	snd_call_1 Song13_5418
	snd_vol_10
	snd_call_4 Song13_53E0
	snd_vol_5
	snd_call_4 Song13_53E0
	snd_call_1 Song13_540D
	snd_call_1 Song13_5418
	snd_vol_10
	snd_call_4 Song13_53E0
	snd_vol_5
	snd_call_4 Song13_53E0
	snd_call_1 Song13_5418
	snd_ret_length_off

Song13_540D:
	snd_vol_10
	note C_3
	note C_3
	note C_3
	note C_3
	snd_vol_5
	note C_3
	note C_3
	note C_3
	note C_3
	snd_ret

Song13_5418:
	snd_vol_10
	snd_call_4 Song05_53DE
	snd_vol_5
	snd_call_4 Song05_53DE
	snd_ret

Song13_Ch3:
	snd_wave 2

Song13_5423:
	snd_transpose_12
	snd_vibrato_delay 2, 0, 2, 3
	snd_call_1 Song13_54CE
	rest 128
	rest 128
	snd_call_1 Song13_54CE
	snd_duty75_len48
	snd_length_4
	snd_vol_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_duty75_len32
	snd_length_8
	snd_call_3 Song09_54F4
	note G_2
	note G_2
	snd_length_off
	snd_duty75_len32
	snd_vol_4
	snd_length_4
	snd_call_1 Song13_5225
	snd_length_4
	note F_2
	note F_2
	snd_length_off
	snd_call_1 Song13_54A3
	snd_call_3 Song13_54A1
	snd_transpose_12
	snd_call_1 Song13_545D
	snd_call_3 Song13_545B
	snd_jump_back Song13_5423

Song13_545B:
	snd_transpose_add 2

Song13_545D:
	snd_duty75_len32
	snd_length_4
	snd_vol_4
	note G_2
	note F_2
	note G_2
	note F_2
	snd_vol_6
	note G_2
	note F_2
	note G_2
	note F_2
	snd_vol_4
	note A#2
	note A_2
	note A#2
	note A_2
	snd_vol_6
	note A#2
	note A_2
	note A#2
	note A_2
	snd_vol_4
	note D_3
	note C_3
	note D_3
	note C_3
	snd_vol_6
	note D_3
	note C_3
	note D_3
	note C_3
	snd_vol_4
	note F_3
	note D#3
	note F_3
	note D#3
	snd_vol_6
	note F_3
	note D#3
	note F_3
	note D#3
	snd_transpose_add -12
	snd_duty_env_len $F0, $40, $80
	snd_vol_4
	note G_3
	snd_length_off
	note F_3, 8
	note D#3, 8
	note D_3, 12
	note D#3, 4
	note D_3, 8
	note C_3, 8
	note A#2, 12
	snd_transpose_add 12
	snd_ret

Song13_54A1:
	snd_transpose_add 2

Song13_54A3:
	snd_duty75_len32
	snd_vol_4
	note F_3, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	note G_3, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	note F_3, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	note E_3, 4
	note E_2, 8
	note E_2, 8
	note E_2, 4
	note E_2, 8
	snd_ret

Song13_54CE:
	snd_length_4
	snd_duty75_len32
	snd_call_2 Song13_54F9
	snd_vol_4
	note G#2
	note G#2
	note G#2
	note G#2
	snd_vol_6
	note G#2
	note G#2
	note G#2
	note G#2
	snd_call_1 Song13_54EE
	snd_vol_4
	note F#2
	note F#2
	note F#2
	note F#2
	snd_vol_6
	note F#2
	note F#2
	note F#2
	note F#2
	snd_call_1 Song13_54EE
	snd_ret_length_off

Song13_54EE:
	snd_vol_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_vol_6

Song09_54F4:
	note G_2
	note G_2
	note G_2

Song06_54F7:
	note G_2
	snd_ret

Song13_54F9:
	snd_call_1 Song13_54EE
	snd_vol_4
	note F_2
	note F_2
	note F_2
	note F_2
	snd_vol_6
	note F_2
	note F_2
	note F_2
	note F_2
	snd_ret

Song13_Ch4:
	snd_duty12_env $81
	snd_call_8 Song13_5556
	rest 128
	rest 128
	snd_call_8 Song13_5556
	rest 128
	snd_length_4
	snd_vol_7
	note G_2
	note A_2
	note A#2
	note C_3
	snd_length_off
	note D_3, 8
	note G_2, 4
	note C_3, 8
	note A#2, 4
	note A#2, 8
	note A_2, 8
	note F_2, 4
	note F_2, 4
	snd_call_16 Song13_5545
	snd_call_4 Song13_5534
	snd_jump_back Song13_Ch4

Song13_5534:
	snd_call_4 Song13_5556
	snd_vol_6
	snd_call_1 Song13_553C
	snd_vol_8

Song13_553C:
	note NOISE_14, 4
	note NOISE_14, 8
	note NOISE_13, 8
	note NOISE_10, 12
	snd_ret

Song13_5545:
	snd_length_4
	snd_vol_8
	note NOISE_7
	snd_vol_10
	note NOISE_15
	snd_vol_4
	note NOISE_15
	snd_vol_10
	note NOISE_15
	snd_vol_4
	note NOISE_15
	snd_vol_10
	note NOISE_15
	note NOISE_15
	snd_vol_4
	note NOISE_15
	snd_ret_length_off

Song13_5556:
	snd_length_4
	snd_vol_8
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_vol_3
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_14
	snd_ret_length_off

Song02_Ch1:
	snd_vibrato_preset
	snd_duty25_env $92
	snd_call_2 Song02_55D2
	snd_duty25_env $75
	note A#3, 4
	note A_3, 8
	note G#3, 8
	note G_3, 8
	snd_duty25_env $38
	snd_slide_down 5, 0, 88, 5, 0
	note F#3, 40

SndSeq_Empty:
	snd_end

Song02_Ch2:
	snd_vibrato_preset
	snd_duty25_env $92
	snd_call_2 Song02_5598
	snd_duty25_env $75
	note F#3, 4
	note F_3, 8
	note E_3, 8
	note D#3, 8
	snd_duty25_env $38
	snd_slide_down 5, 0, 88, 5, 0
	note D_3, 40
	snd_end

Song02_5598:
	note F#3, 4
	note F_2, 8
	note F_2, 8
	note F_2, 8
	note F_2, 4
	snd_ret

Song02_Ch3:
	snd_wave 2
	snd_transpose_0
	snd_vibrato_delay 1, 0, 1, 2
	snd_duty75_len48
	snd_vol_4
	snd_call_2 Song02_55C7
	snd_duty_env_len $F0, $40, $80
	snd_vol_4
	snd_transpose_12
	note A#2, 4
	note A_2, 8
	note G#2, 8
	note G_2, 8
	snd_slide_down 5, 0, 88, 5, 0
	note F#2, 40
	snd_end

Song02_55C7:
	note D_4, 4

Song02_55C9:
	note A#2, 8
	note A#2, 8
	note A#2, 8
	note A#2, 4
	snd_ret

Song02_55D2:
	note A#3, 4
	snd_jump_back Song02_55C9

Song02_Ch4:
	snd_duty25_env $71
	snd_call_2 Song02_55EA
	snd_duty25_env $81
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	snd_duty25_env $28
	note F#2, 40
	snd_end

Song02_55EA:
	snd_vol_9
	note NOISE_7, 4
	snd_length_8
	snd_vol_8
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_4
	note NOISE_13
	snd_ret_length_off

Song03_Ch1:
	snd_vibrato_delay 3, 0, 2, 4
	snd_duty50_env $75
	rest 64
	note C_4, 16
	note G_4, 16
	snd_length_4
	note F_4
	note E_4
	note F_4
	note G_4
	snd_length_8
	note C_5
	note A_4
	snd_length_off
	note C_4, 16
	note G_4, 16
	snd_call_1 Song03_5639
	snd_duty50_env $72
	snd_vibrato_delay 1, 0, 1, 2
	note A_3, 16
	snd_length_4
	note F_4
	note E_4
	note D_4
	note A_3
	snd_length_8
	note C_4
	snd_length_4
	note D_4
	note E_4
	snd_length_off
	note D_4, 16
	note A_3, 16
	snd_length_4
	note F_4
	note E_4
	note D_4
	note F_4
	snd_length_off
	snd_call_1 Song03_569C
	snd_call 7, Song03_56B0
	snd_jump_back Song03_Ch1

Song03_5639:
	snd_duty12_env $51
	snd_length_4
	snd_vol_7
	snd_call_1 Song03_5645
	snd_vol_8
	snd_call_1 Song03_5645
	snd_ret_length_off

Song03_5645:
	note G_3
	snd_vol_3
	note G_3
	snd_length_2
	snd_vol_9
	note G_3
	note G_3
	note G_3
	note G_3
	snd_length_4
	snd_vol_7
	note G_3
	snd_vol_3
	note G_3
	snd_vol_8
	note G_3
	snd_vol_3
	note G_3
	snd_ret

Song03_Ch2:
	snd_vibrato_delay 2, 0, 1, 2
	snd_duty25_env $51
	snd_call_3 Song03_56E4
	snd_transpose_add 5
	snd_call_1 Song03_56E4
	snd_transpose_0
	snd_call_1 Song03_56E4
	snd_call_1 Song03_56BC
	snd_duty50_env $37
	snd_vibrato_preset
	snd_pan_left
	rest 7
	note A_3, 16
	snd_length_4
	note F_4
	note E_4
	note D_4
	note A_3
	snd_length_8
	note C_4
	snd_length_4
	note D_4
	note E_4
	snd_length_off
	note D_4, 16
	note A_3, 16
	note F_4, 4
	note E_4, 4
	note D_4, 1
	snd_pan_both
	snd_transpose_12
	snd_call_1 Song03_569C
	snd_length_off
	snd_call_3 Song03_56AB
	snd_pan_right
	snd_call_1 Song03_56B0
	snd_pan_both
	snd_transpose_0
	snd_jump_back Song03_Ch2

Song03_569C:
	snd_duty12_env $51
	snd_length_2
	snd_vol_alt $37
	note C_4
	note C_4
	note G_4
	note C_4
	note C_5
	note G_4
	note G_5
	note C_5
	snd_vol_alt_off
	snd_ret

Song03_56AB:
	snd_pan_right
	snd_call_1 Song03_56B0
	snd_pan_left

Song03_56B0:
	snd_length_2
	snd_vol_alt $37
	note C_4
	note G_5
	note G_4
	note C_4
	note C_5
	note G_4
	note G_5
	note C_5
	snd_ret_reset

Song03_56BC:
	snd_duty12_env $51
	snd_length_4
	snd_vol_7
	note D_3
	snd_vol_3
	note D_3
	snd_length_2
	snd_vol_7
	note D_3
	note D_3
	note D_3
	note D_3
	snd_length_4
	note D#3
	snd_vol_3
	note D#3
	snd_vol_7
	note D#3
	snd_vol_3
	note D#3
	snd_vol_7
	note E_3
	snd_vol_3
	note E_3
	snd_length_2
	snd_vol_7
	note E_3
	note E_3
	note E_3
	note E_3
	snd_length_4
	note F_3
	snd_vol_3
	note F_3
	snd_vol_7
	note F_3
	snd_vol_3
	note F_3
	snd_ret_length_off

Song03_56E4:
	snd_length_2
	snd_vol_alt $47
	note C_2
	note C_2
	note G_2
	note C_2
	note C_3
	note G_2
	note G_3
	note G_3
	note C_2
	note G_3
	note G_2
	note C_2
	note C_3
	note G_2
	note G_3
	note G_3
	snd_ret_reset

Song03_Ch3:
	snd_wave 2

Song03_56FA:
	snd_transpose_0
	snd_vibrato_delay 1, 0, 1, 2
	snd_duty_env_len $F0, $40, $80
	snd_slide 0, 1, 88, 23, 0
	note C_2, 128
	snd_transpose_12
	snd_duty75_len48
	snd_length_4
	snd_vol_4
	note C_2
	note G_2
	note C_3
	note G_3
	note C_2
	note G_2
	note C_3
	note G_3
	snd_transpose_12
	snd_call_4 Song03_5740
	note D_2
	note G_2
	note D_3
	note G_2
	note D_2
	note G_2
	note D_3
	note G_2
	note F_2
	note C_3
	note F_3
	note C_3
	note G_2
	note D_3
	note G_3
	note D_3
	note D_2
	note G_2
	note D_3
	note G_2
	note D_2
	note G_2
	note D_3
	note G_2
	snd_length_off
	snd_duty_env_len $F0, $40, $80
	snd_vol_4
	note A#2, 64
	note A_2, 64
	snd_jump_back Song03_56FA

Song03_5740:
	note G_2
	note D_3
	note G_3
	note D_3
	snd_ret

Song07_Ch1:
	snd_vibrato_delay 1, 1, 1, 1

Song07_574A:
	rest 64
	snd_duty50_env $81
	rest 32
	snd_transpose_0
	rest 32
	snd_call_2 Song07_57E6
	snd_call_1 Song07_57D0
	snd_transpose_add -7
	snd_call_2 Song07_57E6
	snd_transpose_0
	snd_call_2 Song07_57E6
	snd_call_1 Song07_576C
	snd_transpose_add 7
	snd_call_1 Song07_576C
	snd_jump_back Song07_574A

Song07_576C:
	snd_call_1 Song07_5771
	snd_transpose_add -5

Song07_5771:
	snd_duty12_env $B2
	snd_length_2
	note C#4
	snd_vol_6
	note C#4
	snd_call_1 Song07_57A2
	snd_vol_4
	note D_4
	snd_vol_7
	note D_4
	snd_call_1 Song07_57A2
	snd_vol_11
	note D_4
	snd_vol_6
	note D_4
	snd_call_1 Song07_57BC
	snd_vol_4
	note D#4
	snd_vol_11
	note D#4
	snd_vol_6
	note D#4
	snd_call_1 Song07_57AF
	snd_vol_4
	note E_4
	snd_vol_6
	note E_4
	snd_call_1 Song07_57AF
	snd_vol_11
	note E_4
	snd_vol_6
	note E_4
	snd_call_1 Song07_57BC
	snd_vol_6
	note D#4
	snd_ret_length_off

Song07_57A2:
	snd_vol_9
	note D_4
	snd_vol_6
	note D_4
	snd_vol_4
	note D_4
	snd_vol_6
	note D_4
	snd_vol_9
	note D_4
	snd_vol_6
	note D_4
	snd_ret

Song07_57AF:
	snd_vol_9
	note E_4
	snd_vol_6
	note E_4
	snd_vol_4
	note E_4
	snd_vol_6
	note E_4
	snd_vol_9
	note E_4
	snd_vol_6
	note E_4
	snd_ret

Song07_57BC:
	snd_call_1 Song07_57C5
	snd_vol_6
	note D#4
	snd_vol_4
	note D#4
	snd_vol_6
	note D#4

Song07_57C5:
	snd_vol_9
	note D#4
	snd_vol_6
	note D#4
	snd_vol_4
	note D#4
	snd_vol_6
	note D#4
	snd_vol_9
	note D#4
	snd_ret

Song07_57D0:
	snd_vol_11
	note E_2, 2
	snd_length_2
	snd_vol_alt $B6
	rest
	note F#2
	note E_2
	note G_2
	note F#2
	note A_2
	note G_2
	note B_2
	note A_2
	note C_3
	note B_2
	note D_3
	note C_3
	note E_3
	note D_3
	snd_ret_reset

Song07_57E6:
	snd_length_2
	snd_call_1 Song07_581E
	snd_vol_5
	note B_4
	snd_vol_4
	note B_4
	snd_vol_11
	note D_5
	snd_vol_7
	snd_call_1 Song07_5830
	snd_vol_7
	note E_5
	snd_vol_6
	note E_5
	snd_vol_4
	note E_5
	snd_vol_alt $7B
	note D_5
	note D_5
	note E_5
	note E_5
	note F#5
	note F#5
	snd_call_1 Song07_581E
	snd_vol_6
	note B_4
	snd_vol_4
	note B_4
	snd_vol_11
	note D_5
	snd_vol_8
	snd_call_1 Song07_5830
	snd_vol_8
	note E_5
	snd_vol_11
	note D_5
	snd_vol_8
	note D_5
	snd_vol_alt $46
	note D_5
	note D_5
	note D_5
	note D_5
	note D_5
	note D_5
	snd_ret_reset

Song07_581E:
	snd_vol_alt $6B
	note G_5
	note G_5
	note F#5
	note F#5
	note E_5
	note E_5
	note D_5
	note D_5
	note B_4
	snd_vol_8
	note B_4
	snd_vol_6
	note B_4
	snd_vol_4
	note B_4
	snd_ret

Song07_5830:
	note D_5
	snd_vol_6
	note D_5
	snd_vol_4
	note D_5
	snd_vol_11
	note B_4
	snd_vol_6
	note B_4
	snd_vol_11
	note D_5
	snd_vol_6
	note D_5
	snd_vol_11
	note E_5
	snd_ret

Song07_Ch2:
	rest 1
	snd_vibrato 1, 1, 1

Song07_5846:
	snd_duty12_env $71
	snd_call_6 Song07_5881
	snd_transpose_12
	snd_call_1 Song07_57D0
	snd_transpose_0
	snd_call_4 Song07_586D
	snd_call_4 Song07_5881
	snd_transpose -5
	snd_call_1 Song07_5771
	snd_transpose_add -5
	snd_call_1 Song07_5771
	snd_transpose_add 7
	snd_call_1 Song07_5771
	snd_transpose_add -5
	snd_call_1 Song07_5771
	snd_transpose_0
	snd_jump_back Song07_5846

Song07_586D:
	snd_length_4
	snd_vol_alt $6B
	note A_2
	note A_2
	note A_3
	note A_3
	note C_2
	note C_2
	note C_3
	note C_3
	note D_2
	note D_2
	note D_3
	note D_3
	note E_2
	note E_2
	note E_3
	note E_3
	snd_ret_reset

Song07_5881:
	snd_length_4
	snd_vol_alt $6B
	note E_2
	note E_2
	note E_3
	note E_3
	note G_2
	note G_2
	note G_3
	note G_3
	note A_2
	note A_2
	note A_3
	note A_3
	note B_2
	note B_2
	note B_3
	note B_3
	snd_ret_reset

Song07_Ch3:
	rest 1
	snd_wave 2
	snd_transpose_12
	rest 1
	snd_vibrato 1, 1, 1

Song07_58A0:
	snd_duty75_len32
	snd_call_6 Song07_58DC
	snd_length_4
	note E_2
	note F#2
	note G_2
	note A_2
	note B_2
	note C_3
	note D_3
	note E_3
	snd_length_off
	snd_call_4 Song07_58D2
	snd_call_4 Song07_58DC
	snd_call_1 Song07_58BF
	snd_transpose_add 5
	snd_call_1 Song07_58BF
	snd_transpose_12
	snd_jump_back Song07_58A0

Song07_58BF:
	snd_call_8 Song07_58C8
	snd_transpose_add -5
	snd_call 7, Song07_58C8

Song07_58C8:
	snd_duty75_len48
	note C_3, 8
	snd_duty_env_len $C0, $40, $40
	note C_3, 8
	snd_ret

Song07_58D2:
	snd_length_8
	note A_2
	note A_3
	note C_2
	note C_3
	note D_2
	note D_3
	note E_2
	note E_3
	snd_ret_length_off

Song07_58DC:
	snd_length_8
	note E_2
	note E_3
	note G_2
	note G_3
	note A_2
	note A_3
	note B_2
	note B_3
	snd_ret_length_off

Song07_Ch4:
	rest 3
	snd_duty12_env $91

Song07_58EA:
	snd_call 29, Song07_5900
	snd_call_16 Song07_58F3
	snd_jump_back Song07_58EA

Song07_58F3:
	snd_length_4
	snd_vol_11
	note NOISE_10
	snd_vol_alt $37
	note NOISE_14
	note NOISE_15
	note NOISE_14
	note NOISE_7
	note NOISE_14
	note NOISE_15
	note NOISE_14
	snd_ret_reset

Song07_5900:
	snd_length_4
	snd_vol_9
	note NOISE_14
	snd_vol_5
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_2
	note NOISE_14
	snd_vol_9
	note NOISE_9
	snd_vol_5
	note NOISE_9
	snd_vol_3
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_ret_length_off

Song08_Ch1:
	snd_transpose_0
	snd_vibrato_preset
	snd_call_2 Song08_591E
	snd_call_2 Song08_591C
	snd_jump_back Song08_Ch1

Song08_591C:
	snd_transpose_add -1

Song08_591E:
	snd_duty25_env $A1
	snd_length_4
	note D_3
	snd_vol_5
	note A_2
	snd_vol_10
	note D_3
	snd_vol_5
	note A_2
	snd_vol_10
	note D_3
	snd_vol_5
	note A_2
	snd_duty50_env $53
	note A_2
	snd_duty_env_len $C0, $53, $80
	note A_2
	snd_duty25_env $53
	note A_2
	snd_duty12_env $53
	note A_2
	snd_duty_env_len $C0, $53, $80
	note A_2
	snd_duty50_env $53
	note A_2
	snd_duty25_env $53
	note A_2
	snd_duty12_env $53
	note A_2
	snd_duty_env_len $C0, $53, $80
	note A_2
	snd_duty50_env $53
	note A_2
	snd_ret_length_off

Song08_Ch2:
	snd_transpose_0
	snd_vibrato_preset
	snd_call_2 Song08_595D
	snd_call_2 Song08_595B
	snd_jump_back Song08_Ch2

Song08_595B:
	snd_transpose_add -1

Song08_595D:
	snd_duty25_env $A1
	snd_length_4
	note A_2
	snd_vol_5
	note D_2
	snd_vol_10
	note A_2
	snd_vol_5
	note D_2
	snd_vol_10
	note A_2
	snd_vol_5
	note D_2
	snd_duty50_env $53
	note D_2
	snd_duty_env_len $C0, $53, $80
	note D_2
	snd_duty25_env $53
	note D_2
	snd_duty12_env $53
	note D_2
	snd_duty_env_len $C0, $53, $80
	note D_2
	snd_duty50_env $53
	note D_2
	snd_duty25_env $53
	note D_2
	snd_duty12_env $53
	note D_2
	snd_duty_env_len $C0, $53, $80
	note D_2
	snd_duty50_env $53
	note D_2
	snd_ret_length_off

Song08_Ch3:
	snd_wave 2

Song08_5992:
	snd_transpose_12
	snd_vibrato_delay 1, 0, 1, 2
	snd_call_2 Song08_59A7
	snd_transpose 11
	snd_call_1 Song08_59A7
	snd_transpose 10
	snd_call_1 Song08_59A7
	snd_jump_back Song08_5992

Song08_59A7:
	snd_duty75_len32
	snd_vol_4
	snd_call_3 Song08_59B1
	snd_call 5, Song08_59B7
	snd_ret

Song08_59B1:
	snd_length_4
	snd_vol_4
	note D_3
	snd_vol_4
	note D_2
	snd_ret_length_off

Song08_59B7:
	snd_length_4
	snd_vol_4
	note D_2
	snd_vol_6
	note D_2
	snd_ret_length_off

Song08_Ch4:
	snd_duty12_env $71

Song08_59BF:
	snd_length_4
	snd_vol_alt $28
	note NOISE_14
	note NOISE_2
	note NOISE_14
	note NOISE_2
	snd_vol_9
	note NOISE_7
	snd_vol_2
	note NOISE_2
	snd_vol 1
	note NOISE_2
	snd_vol_2
	note NOISE_2
	snd_vol_3
	note NOISE_14
	snd_vol 1
	note NOISE_2
	note NOISE_1
	note NOISE_2
	snd_vol_9
	note NOISE_7
	snd_vol 1
	note NOISE_2
	note NOISE_1
	note NOISE_2
	snd_jump_back Song08_59BF

Song06_Ch1:
	snd_vibrato_preset
	snd_duty25_env $84
	note F_3, 28
	note E_3, 2
	note F_3, 2
	note G_3, 32

Song06_59EA:
	rest 128
	snd_call_2 Song06_5AFD
	snd_call_1 Song06_5AB4
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	snd_duty25_env $71
	note D#4, 4
	snd_duty25_env $52
	note D#4, 4
	snd_duty25_env $33
	note D#4, 4
	snd_call_4 Song06_5AAD
	snd_call_2 Song06_5AFD
	snd_call_1 Song06_5AB4
	snd_call_3 Song06_5A7D
	snd_vibrato_delay 7, 1, 5, 6
	snd_pan_left
	snd_duty50_env $68
	rest 9
	note D_6, 64
	note E_6, 55
	snd_pan_both
	snd_vibrato_preset
	snd_transpose_add 7
	snd_call_4 Song06_5AAD
	snd_transpose_0
	snd_call_2 Song06_5A37
	snd_jump_back Song06_59EA

Song06_5A37:
	snd_duty12_env $91
	snd_length_2
	note D_2
	snd_vol_alt $85
	note D_2
	note D_3
	note D_2
	note F#3
	note D_3
	note A_3
	note F#3
	note C_4
	note A_3
	note B_3
	note C_4
	note A_3
	note B_3
	note F#3
	note A_3
	note D_2
	note F#3
	note F#3
	note D_2
	note A_3
	note F#3
	note C_4
	note A_3
	note E_4
	note C_4
	note D_4
	note E_4
	note C_4
	note D_4
	note A_3
	note C_4
	note D_2
	note A_3
	note A_3
	note D_2
	note C_4
	note A_3
	note E_4
	note C_4
	note G_4
	note E_4
	note F#4
	note G_4
	note E_4
	note F#4
	note C_4
	note E_4
	note D_2
	note C_4
	note C_4
	note D_2
	note E_4
	note C_4
	note G_4
	note E_4
	note B_4
	note G_4
	note A_4
	note B_4
	note G_4
	note A_4
	note E_4
	note G_4
	snd_ret_reset

Song06_5A7D:
	snd_duty25_env $91
	note G#3, 4
	note G#3, 8
	note D#4, 8
	note D#4, 8
	snd_duty25_env $95
	note D_4, 12
	snd_duty25_env $91
	note D_4, 12
	note D_4, 8
	snd_length_4
	note D_4
	note G#3
	snd_length_8
	note G#3
	note D#4
	note D#4
	note D_4

Song06_5A99:
	snd_duty12_env $91
	snd_length_2
	snd_vol_alt $58
	note F_3
	note F_3
	note A#3
	note F_3
	note D_4
	note A#3
	note F_4
	note A#3
	note G#4
	note F_4
	note G_4
	note G#4
	note D#4
	note G_4
	snd_ret_reset

Song06_5AAD:
	snd_duty12_env $81
	snd_length_4
	snd_call_16 Song06_54F7
	snd_ret_length_off

Song06_5AB4:
	snd_duty50_env $91
	snd_call_1 Song06_5AE7
	note G_4, 8
	note G_4, 4
	note G_4, 8
	note F_4, 8
	snd_duty12_env $91
	note F_3, 4
	snd_length_2
	note G#3
	snd_vol_alt $95
	note F_3
	note A_3
	note G#3
	note D#4
	note A_3
	note D_4
	note D#4
	note C_4
	note D_4
	note A_3
	note C_4
	snd_vol_alt_off
	snd_length_off
	snd_duty25_env $91
	snd_call_1 Song06_5AE7
	snd_duty25_env $65
	note D#4, 24
	snd_duty12_env $91
	snd_transpose_12
	snd_call_1 Song06_5BEA
	snd_transpose_0
	snd_ret

Song06_5AE7:
	note G_3, 4
	note G_3, 4
	note G_4, 8
	note G_4, 4
	note G_4, 12
	note F_4, 4
	snd_length_8
	note F_4
	note A_4
	snd_length_4
	note A_4
	note F_4
	note F_4
	note G_3
	note G_3
	snd_ret_length_off

Song06_5AFD:
	snd_duty25_env $91
	snd_call_1 Song06_5B10
	note F_4, 4
	note D_4, 4
	note D_4, 4
	snd_call_1 Song06_5B10
	snd_length_4
	note F_4
	note G_4
	note G_4
	snd_ret_length_off

Song06_5B10:
	note D_3, 4
	note D_3, 4
	note F_4, 8
	note F_4, 4
	note F_4, 12
	note F_4, 4
	note F_4, 8
	note F_4, 8
	snd_ret

Song06_Ch2:
	snd_vibrato_preset
	snd_duty25_env $95
	note C_3, 28
	note B_2, 2
	note C_3, 2
	note D_3, 32

Song06_5B2C:
	rest 128
	snd_call_2 Song06_5C1B
	snd_call_1 Song06_5BC0
	snd_call_4 Song06_5B6E
	snd_length_4
	note G#3
	snd_duty25_env $71
	note G#3
	snd_duty25_env $52
	note G#3
	snd_duty25_env $33
	note G#3
	snd_length_off
	snd_call_4 Song06_5BB4
	snd_call_2 Song06_5C1B
	snd_call_1 Song06_5BC0
	snd_call_1 Song06_5B81
	snd_vibrato_delay 7, 1, 5, 6
	snd_duty50_env $68
	note D_6, 64
	note E_6, 64
	rest 128
	snd_vibrato_preset
	snd_transpose_add 7
	snd_call_2 Song06_5BB4
	snd_transpose_0
	snd_call_8 Song06_5B73
	snd_transpose_add 12
	snd_call_1 Song06_5A37
	snd_transpose_0
	snd_jump_back Song06_5B2C

Song06_5B6E:
	note G#3, 4
	note G#3, 8
	snd_ret

Song06_5B73:
	snd_length_4
	snd_duty50_env $81
	note D_5
	snd_duty50_env $61
	note D_5
	snd_duty50_env $42
	note D_5
	snd_duty50_env $24
	note D_5
	snd_ret_length_off

Song06_5B81:
	snd_call_1 Song06_5B97
	snd_transpose_add 5
	snd_call_1 Song06_5B94
	snd_transpose 7
	snd_call_1 Song06_5B94
	snd_transpose_12

Song06_5B8F:
	snd_call_1 Song06_5A99
	snd_transpose_0
	snd_ret

Song06_5B94:
	snd_call_1 Song06_5B8F

Song06_5B97:
	snd_duty25_env $91
	note D#3, 4
	note D#3, 8
	note C_4, 8
	note C_4, 8
	snd_duty25_env $95
	note A#3, 12
	snd_duty25_env $91
	note A#3, 12
	note A#3, 8
	snd_length_4
	note A#3
	note D#3
	snd_length_8
	note D#3
	note C_4
	note C_4
	note A#3
	snd_ret_length_off

Song06_5BB4:
	snd_duty12_env $52
	rest 3
	snd_length_4
	snd_call 15, Song06_54F7
	snd_length_1
	note G_2
	snd_ret_length_off

Song06_5BC0:
	snd_call_1 Song06_5C03
	note E_4, 8
	note E_4, 4
	note E_4, 8
	note D_4, 8
	snd_duty12_env $91
	snd_vol_8
	note F_2, 4
	snd_length_2
	note G#2
	snd_vol_alt $85
	note F_2
	note A_2
	note G#2
	note D#3
	note A_2
	note D_3
	note D#3
	note C_3
	note D_3
	note A_2
	note C_3
	snd_vol_alt_off
	snd_length_off
	snd_call_1 Song06_5C03
	snd_duty12_env $95
	note A#3, 24
	snd_duty12_env $81

Song06_5BEA:
	note C_3, 2
	note A#2, 2
	note G_2, 4
	note A#2, 2
	note G_2, 2
	note F_2, 4
	note G_2, 2
	note F_2, 2
	note D#2, 4
	note F_2, 2
	note D#2, 2
	note C_2, 4
	snd_ret

Song06_5C03:
	snd_duty25_env $91
	note C_3, 4
	note C_3, 4
	note E_4, 8
	note E_4, 4
	note E_4, 12
	note D_4, 4
	snd_length_8
	note D_4
	note F_4
	snd_length_4
	note F_4
	note D_4
	note D_4
	note C_3
	note C_3
	snd_ret_length_off

Song06_5C1B:
	snd_duty25_env $81
	snd_call_1 Song06_5C2E
	note C_4, 4
	note G_3, 4
	note G_3, 4
	snd_call_1 Song06_5C2E
	snd_length_4
	note C_4
	note D_4
	note D_4
	snd_ret_length_off

Song06_5C2E:
	note G_2, 4
	note G_2, 4
	note C_4, 8
	note C_4, 4
	note C_4, 12
	note C_4, 4
	snd_length_8
	note C_4
	note C_4
	snd_ret_length_off

Song06_Ch3:
	snd_duty75_len48
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3
	snd_duty_env_len $E0, $40, $80
	snd_vol_6
	note F_2, 28
	note E_2, 2
	note F_2, 2
	note G_2, 32

Song06_5C53:
	snd_call 48, Song06_5CC3
	snd_call_1 Song06_5C89
	note F_2, 4
	note F_2, 8
	note F_2, 4
	note F_2, 8
	note F_2, 4
	note F_2, 8
	note F_2, 4
	note F_2, 8
	note F_2, 16
	snd_call 64, Song06_5CC3
	snd_call_1 Song06_5C89
	snd_call_1 Song06_5C7F
	snd_transpose_add 7
	snd_call 80, Song06_5CC3
	snd_transpose_0
	snd_jump_back Song06_5C53

Song06_5C7F:
	snd_call_16 Song06_5CA8
	snd_call_16 Song06_5C9F
	snd_call_16 Song06_5CBA
	snd_ret

Song06_5C89:
	snd_call 12, Song06_5CBA
	snd_duty75_len48
	snd_vol_4
	note C_3, 4
	snd_duty75_len48
	snd_vol_6
	note F_2, 4
	snd_call_3 Song06_5CB1
	snd_call 12, Song06_5CBA
	snd_vol_4
	snd_jump_back Song06_5BEA

Song06_5C9F:
	snd_duty75_len48
	snd_vol_4
	note A#2, 4
	snd_duty75_len48
	snd_vol_6
	note A#2, 4
	snd_ret

Song06_5CA8:
	snd_duty75_len48
	snd_vol_4
	note G#2, 4
	snd_duty75_len48
	snd_vol_6
	note G#2, 4
	snd_ret

Song06_5CB1:
	snd_duty75_len48
	snd_vol_4
	note F_2, 4
	snd_duty75_len48
	snd_vol_6
	note F_2, 4
	snd_ret

Song06_5CBA:
	snd_duty75_len48
	snd_vol_4
	note C_3, 4
	snd_duty75_len48
	snd_vol_6
	note C_3, 4
	snd_ret

Song06_5CC3:
	snd_duty75_len48
	snd_vol_4
	note G_2, 4
	snd_duty75_len48
	snd_vol_6
	note G_2, 4
	snd_ret

Song06_Ch4:
	snd_duty12_env $51
	snd_length_8
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2

Song06_5CD5:
	snd_length_4
	snd_vol_7
	note NOISE_9
	note NOISE_9
	snd_length_2
	note NOISE_8
	note NOISE_7
	note NOISE_8
	note NOISE_9
	snd_call 38, Song06_5D1B
	snd_call_1 Song06_5D0B
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 8
	snd_length_4
	note NOISE_5
	snd_vol_4
	note NOISE_5
	snd_vol_2
	note NOISE_5
	snd_vol 1
	note NOISE_5
	snd_call 46, Song06_5D1B
	snd_call_1 Song06_5D0B
	snd_call 63, Song06_5D1B
	snd_jump_back Song06_5CD5

Song06_5D0B:
	snd_vol_7
	snd_call_3 Song06_5D15
	snd_length_2
	note NOISE_7
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_ret_length_off

Song06_5D15:
	snd_length_2
	note NOISE_7
	note NOISE_7
	snd_length_4
	note NOISE_9
	snd_ret

Song06_5D1B:
	snd_length_4
	snd_vol_6
	note NOISE_14
	snd_vol_2
	note NOISE_14
	snd_vol_7
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_ret_length_off

Song04_Ch1:
	snd_vibrato_preset

Song04_5D26:
	rest 96
	snd_duty12_env $A2
	rest 28
	snd_length_4
	rest
	snd_call_8 Song04_5E44
	snd_duty50_env $A1
	note E_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_2
	note E_3
	snd_vol_4
	note E_3
	note D_3
	snd_vol_2
	note D_3
	snd_vol_7
	note D_3
	snd_length_off
	snd_vol_12
	note E_3, 8
	snd_duty50_env $4F
	snd_slide 3, 0, 22, 3, 0
	note D#4, 24
	snd_vibrato_preset
	snd_call_1 Song04_5E2E
	snd_duty25_env $71
	snd_transpose 7
	snd_call_2 Song04_5EFD
	snd_transpose_0
	snd_call_1 Song04_5E2E
	snd_duty12_env $A1
	snd_length_4
	note B_3
	snd_vol_7
	note B_3
	snd_vol_10
	note F#4
	note F#4
	snd_vol_7
	note F#4
	snd_vol_10
	note G_4
	snd_vol_7
	note G_4
	snd_vol_10
	note A_4
	snd_vol_7
	note A_4
	snd_vol_4
	note A_4
	snd_vol_10
	note A_4
	note A_4
	snd_vol_7
	note A_4
	snd_vol_10
	note A_4
	snd_vol_7
	note A_4
	snd_vol_4
	note A_4
	snd_length_off
	rest 128
	rest 128
	rest 120
	snd_length_4
	rest
	snd_duty12_env $A1
	rest
	snd_call_8 Song04_5E44
	snd_transpose 7
	snd_call_8 Song04_5E44
	snd_length_off
	snd_transpose_0
	snd_call_4 Song04_5E04
	snd_call_4 Song04_5DE5
	snd_call_1 Song04_5D9F
	snd_jump_back Song04_5D26

Song04_5D9F:
	snd_duty50_env $91
	note A_2, 4
	snd_length_2
	note C_3
	snd_vol_alt $85
	note A_2
	note E_3
	note C_3
	note G_3
	note E_3
	note E_3
	note G_3
	note C_3
	note E_3
	note E_3
	note C_3
	note G_3
	note E_3
	note A_3
	note G_3
	note C_4
	note A_3
	note E_4
	note C_4
	note G_4
	note E_4
	note A_4
	note G_4
	note C_5
	note A_4
	note E_5
	note C_5
	note G_5
	note E_5
	note B_2
	note G_5
	note D#3
	note B_2
	note F#3
	note D#3
	note A_3
	note F#3
	note F#3
	note A_3
	note D#3
	note F#3
	note F#3
	note D#3
	note A_3
	note F#3
	note B_3
	note F_2
	note D#4
	note B_3
	note F#4
	note D#4
	note A_4
	note F#4
	note B_4
	note A_4
	note D#5
	note B_4
	note F#5
	note D#5
	note A_5
	note F#5
	snd_ret_reset

Song04_5DE5:
	snd_length_4
	snd_duty50_env $B1
	note D_3
	note E_3
	snd_duty12_env $91
	note F#4
	note G_4
	snd_vol_alt $A7
	note G_4
	note G_4
	note G_4
	note G_4
	note G_4
	snd_vol_4
	note G_4
	snd_vol_10
	note G_4
	note G_4
	snd_vol_7
	note G_4
	snd_vol_10
	note G_4
	snd_vol_7
	note G_4
	snd_duty50_env $A1
	note E_3
	snd_ret_length_off

Song04_5E04:
	snd_duty50_env $81
	note B_4, 4
	snd_length_2
	note G_5
	snd_vol_alt $85
	note B_4
	note F#5
	note G_5
	note D_5
	note F#5
	note A_4
	note D_5
	note D_5
	note A_4
	note B_4
	note D_5
	note E_5
	note B_4
	note E_5
	note E_5
	snd_vol_4
	note E_5
	snd_vol_2
	note E_5
	snd_vol_alt $58
	note D_5
	note E_5
	note B_4
	note D_5
	note A_4
	note B_4
	note B_4
	note A_4
	note D_5
	note B_4
	note E_5
	note D_5
	snd_ret_reset

Song04_5E2E:
	snd_duty_env_len $C0, $81, $80
	snd_length_4
	note A_3
	note G_4
	note G_4
	note A_3
	note E_4
	note A_3
	note E_4
	note E_4
	note A_3
	note G_4
	note G_4
	note A_3
	note E_4
	note A_3
	note E_4
	note E_4
	snd_ret_length_off

Song04_5E44:
	snd_vol_6
	note E_4
	snd_vol_4
	note E_4
	snd_vol_3
	note E_4
	snd_vol_2
	note E_4
	snd_ret

Song04_Ch2:
	rest 1
	snd_vibrato_preset

Song04_5E50:
	snd_call_4 Song04_5EFD
	snd_length_4
	snd_duty50_env $A1
	note B_2
	snd_duty50_env $71
	note B_2
	snd_duty50_env $42
	note B_2
	snd_duty50_env $23
	note B_2
	snd_duty50_env $A1
	note B_2
	note A_2
	snd_duty50_env $71
	note A_2
	snd_duty50_env $42
	note A_2
	snd_length_off
	snd_duty_env_len $80, $E1, $90
	note B_2, 8
	snd_duty50_env $4F
	snd_slide 3, 0, 22, 3, 0
	note A_3, 24
	snd_vibrato_preset
	snd_call_1 Song04_5EE7
	snd_duty25_env $71
	snd_call_2 Song04_5EFD
	snd_call_1 Song04_5EE7
	snd_duty12_env $A1
	snd_length_4
	note B_2
	snd_vol_7
	note B_2
	snd_vol_10
	note D#4
	note D#4
	snd_vol_7
	note D#4
	snd_vol_10
	note F#4
	snd_vol_7
	note F#4
	snd_vol_10
	note F#4
	snd_vol_7
	note F#4
	snd_vol_4
	note F#4
	snd_vol_10
	note F#4
	note F#4
	snd_vol_2
	note F#4
	snd_vol_10
	note F#4
	snd_vol_7
	note F#4
	snd_vol_4
	note F#4
	snd_length_off
	snd_duty25_env $A1
	snd_call_8 Song04_5EFD
	snd_transpose 7
	snd_call_2 Song04_5EFD
	snd_transpose_0
	snd_call_2 Song04_5EFD
	snd_duty25_env $68
	note G_2, 64
	note B_2, 64
	snd_call_4 Song04_5EC7
	snd_transpose_add 12
	snd_call_1 Song04_5D9F
	snd_transpose_0
	snd_jump_back Song04_5E50

Song04_5EC7:
	snd_length_4
	snd_duty50_env $A1
	note D_2
	note E_2
	snd_duty12_env $91
	snd_vol_10
	note D#4
	note E_4
	snd_vol_alt $A7
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	snd_vol_4
	note E_4
	snd_vol_10
	note E_4
	note E_4
	snd_vol_7
	note E_4
	snd_vol_10
	note E_4
	snd_vol_7
	note E_4
	snd_duty50_env $C1
	note E_2
	snd_ret_length_off

Song04_5EE7:
	snd_duty_env_len $F0, $91, $80
	snd_length_4
	note A_2
	note E_4
	note E_4
	note A_2
	note C_4
	note A_2
	note C_4
	note C_4
	note A_2
	note E_4
	note E_4
	note A_2
	note C_4
	note A_2
	note C_4
	note C_4
	snd_ret_length_off

Song04_5EFD:
	snd_duty25_env $C1
	note E_2, 8
	note E_2, 8
	note E_2, 4
	snd_duty25_env $93
	note D_2, 8
	snd_duty25_env $C1
	note E_2, 8
	note E_2, 4
	note E_2, 8
	note E_2, 4
	snd_duty25_env $93
	note G_2, 12
	snd_ret

Song04_Ch3:
	rest 2
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3

Song04_5F21:
	rest 128
	snd_duty75_len32
	rest 128
	note E_2, 16
	note E_2, 4
	snd_duty_env_len $A0, $40, $40
	note D_2, 12
	snd_duty75_len32
	note E_2, 32
	snd_duty75_len48
	snd_call_1 Song04_5FBC
	rest 128
	snd_call_1 Song04_5FBC
	note B_2, 8
	snd_duty75_len48
	note B_3, 4
	note B_3, 8
	note D#4, 8
	note D#4, 12
	note D#4, 4
	note D#4, 8
	note D#4, 12
	rest 128
	rest 128
	snd_call_4 Song04_5F9C
	snd_transpose 7
	snd_call_2 Song04_5F9C
	snd_transpose_0
	snd_call_2 Song04_5F9C
	snd_duty_env_len $F0, $40, $80
	note C_2, 64
	note F#2, 64
	snd_call_4 Song04_5F84
	snd_duty_env_len $E0, $20, $40
	note A_2, 8
	snd_length_8
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	snd_length_off
	note B_2, 8
	snd_jump_back Song04_5F21
	; never reached (follows a jump, end or return)
	db $8C, $05

Song04_5F84:
	snd_duty75_len32
	note D_2, 4
	note E_2, 4
	snd_duty75_len48
	note C#4, 4
	note D_4, 8
	note D_4, 8
	note D_4, 12
	note D_4, 4
	note D_4, 8
	note D_4, 8
	snd_duty75_len32
	note E_2, 4
	snd_ret

Song04_5F9C:
	snd_duty_env_len $A0, $60, $40
	snd_slide_down 5, 0, 17, 11, 0
	note E_3, 16
	rest 4
	snd_duty_env_len $E0, $60, $40
	note D_3, 8
	note E_3, 8
	note E_2, 4
	note E_2, 8
	snd_length_4
	note E_2
	note G_2
	note A_2
	note B_2
	snd_ret_length_off

Song04_5FBC:
	snd_length_4
	note A_2
	note C_4
	note C_4
	note A_2
	note A_3
	note A_2
	note A_3
	note A_3
	note A_2
	note C_4
	note C_4
	note A_2
	note A_3
	note A_2
	note A_3
	note A_3
	snd_ret_length_off

Song04_Ch4:
	rest 1
	snd_duty12_env $81

Song04_5FD2:
	rest 32
	snd_vol_8
	rest 224
	snd_length_4
	note NOISE_14
	snd_vol_5
	note NOISE_14
	snd_vol_4
	note NOISE_14
	snd_vol_2
	note NOISE_14
	snd_vol_8
	note NOISE_9
	note NOISE_9
	snd_vol_4
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_length_off
	snd_vol_10
	note NOISE_7, 32
	snd_vol_8
	note NOISE_14, 8
	snd_length_8
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	snd_length_off
	note NOISE_1, 8
	snd_vol_12
	note NOISE_14, 64
	snd_length_4
	snd_call 48, Song04_6051
	snd_vol_8
	note NOISE_14
	snd_pan_both
	snd_length_8
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	note NOISE_14
	note NOISE_1
	note NOISE_9
	note NOISE_1
	snd_length_4
	snd_call_8 Song04_6051
	snd_length_off
	snd_jump_back Song04_5FD2

Song04_6051:
	snd_vol_8
	note NOISE_4
	snd_vol_6
	note NOISE_4
	snd_vol_4
	note NOISE_4
	snd_vol_1
	note NOISE_4
	snd_ret

Song05_Ch1:
	rest 128
	rest 128
	snd_call_1 Song05_60E8
	snd_call_1 Song05_60D2
	rest 36
	snd_call_1 Song05_60D2
	snd_vibrato_delay 2, 0, 3, 4
	snd_duty25_env $48
	note A_3, 20
	note G_3, 16
	snd_call_8 Song05_60B2
	snd_call_2 Song05_607C
	snd_jump_back Song05_Ch1

Song05_607C:
	snd_duty12_env $62
	snd_vibrato_delay 2, 0, 3, 1
	note C_4, 4
	note C_4, 8
	note C_4, 8
	note C_4, 44
	note F_4, 4
	note F_4, 8
	note F_4, 8
	note F_4, 44
	note C_4, 4
	note C_4, 8
	note C_4, 8
	note C_4, 44
	note D_4, 12
	note C_4, 12
	note A#3, 12
	note F_4, 12
	note E_4, 8
	note C_4, 12
	note C_4, 12
	note C_4, 12
	note C_4, 12
	snd_length_8
	note C_4
	note C_4
	note C_4
	snd_ret_length_off

Song05_60B2:
	snd_duty12_env $51
	snd_length_4
	note A_2
	note A_2
	note C_3
	note G_2
	snd_ret_length_off

Song05_60BA:
	snd_duty50_env $61
	snd_length_2
	snd_vol_alt $36
	note B_2
	rest
	note C_3
	note B_2
	note A_2
	note C_3
	note B_2
	note A_2
	note C_3
	note B_2
	note A_2
	note C_3
	note B_2
	note A_2
	note C_3
	note B_2
	note A_2
	note C_3
	snd_ret_reset

Song05_60D2:
	snd_call_1 Song05_60D8
	snd_call_1 Song05_60BA

Song05_60D8:
	snd_duty25_env $61
	snd_length_4
	note E_3
	note E_3
	snd_vol_3
	note E_3
	snd_vol_6
	note E_3
	snd_vol_3
	note E_3
	snd_vol_6
	note E_3
	snd_vol_3
	note E_3
	snd_ret_length_off

Song05_60E8:
	snd_duty25_env $62
	snd_call_3 Song05_60FC
	note E_3, 4
	note E_3, 8
	note E_3, 8
	note E_3, 8
	snd_duty25_env $48
	note A_3, 20
	note G_3, 16
	snd_ret

Song05_60FC:
	note E_3, 4
	note E_3, 8
	note E_3, 8
	note E_3, 44
	snd_ret

Song05_Ch2:
	rest 128
	rest 128
	snd_call_1 Song05_6185
	snd_call_1 Song05_616C
	rest 36
	snd_call_1 Song05_616C
	snd_vibrato_delay 2, 0, 3, 4
	snd_duty25_env $48
	note E_3, 20
	note D_3, 16
	snd_call_8 Song05_615D
	snd_call_2 Song05_6127
	snd_jump_back Song05_Ch2

Song05_6127:
	snd_duty12_env $62
	snd_vibrato_delay 2, 0, 3, 1
	note G_3, 4
	note G_3, 8
	note G_3, 8
	note G_3, 44
	note C_4, 4
	note C_4, 8
	note C_4, 8
	note C_4, 44
	note G_3, 4
	note G_3, 8
	note G_3, 8
	note G_3, 44
	note G_3, 12
	note F_3, 12
	note D_3, 12
	note A_3, 12
	note G_3, 8
	note F_3, 12
	note F_3, 12
	note F_3, 12
	note F_3, 12
	snd_length_8
	note F_3
	note F_3
	note F_3
	snd_ret_length_off

Song05_615D:
	snd_duty12_env $31
	snd_pan_left
	rest 3
	note A_2, 4
	note A_2, 4
	note C_3, 4
	note G_2, 1
	snd_pan_both
	snd_ret

Song05_616C:
	snd_call_1 Song05_6174
	snd_transpose_12
	snd_call_1 Song05_60BA
	snd_transpose_0

Song05_6174:
	snd_duty25_env $61
	snd_length_4
	snd_vol_6
	note B_2
	note B_2
	snd_vol_3
	note B_2
	snd_vol_6
	note B_2
	snd_vol_3
	note B_2
	snd_vol_6
	note B_2
	snd_vol_3
	note B_2
	snd_ret_length_off

Song05_6185:
	snd_duty25_env $62
	snd_call_3 Song05_6199
	note B_2, 4
	note B_2, 8
	note B_2, 8
	note B_2, 8
	snd_duty25_env $48
	note E_3, 20
	note D_3, 16
	snd_ret

Song05_6199:
	note B_2, 4
	note B_2, 8
	note B_2, 8
	note B_2, 44
	snd_ret

Song05_Ch3:
	snd_wave 2

Song05_61A4:
	snd_vibrato_delay 2, 0, 2, 3
	snd_transpose_12
	snd_call_3 Song05_61EF
	snd_duty75_len32
	snd_vol_4
	snd_call_2 Song05_61DD
	snd_call_2 Song05_61B7
	snd_jump_back Song05_61A4

Song05_61B7:
	snd_call_1 Song05_61DD
	snd_transpose_add 5
	snd_call_1 Song05_61DD
	snd_transpose_12
	snd_call_1 Song05_61DD
	snd_duty_env_len $F0, $40, $80
	snd_vol_4
	note A#2, 12
	note A_2, 12
	note G_2, 12
	note D_3, 12
	note C_3, 8
	snd_duty75_len32
	snd_vol_4
	note A#2, 4
	note A#2, 4
	snd_length_4
	snd_call_16 Song05_53DE
	snd_ret_length_off

Song05_61DD:
	snd_length_4
	note A_2
	note A_2
	note C_3
	note G_2
	note A_2
	note A_2
	note C_3
	note G_2
	note A_2
	note A_2
	note C_3
	note G_2
	note A_2
	note C_3
	note D_3
	note E_3
	snd_ret_length_off

Song05_61EF:
	snd_duty75_len32
	snd_vol_4
	snd_call_3 Song05_6205
	note E_2, 4
	snd_length_8
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $F0, $40, $80
	snd_vol_4
	note A_2, 20
	note G_2, 16
	snd_ret

Song05_6205:
	note E_2, 4
	note E_2, 8
	note E_2, 8
	note E_2, 44
	snd_ret

Song05_Ch4:
	snd_vibrato_off

Song05_620F:
	snd_pan_both
	snd_call_3 Song05_626A
	snd_call_1 Song05_6253
	snd_call_3 Song05_626A
	snd_call_1 Song05_6253
	snd_call_4 Song05_626A
	snd_call 28, Song05_6229
	snd_call 20, Song05_6229
	snd_jump_back Song05_620F

Song05_6229:
	snd_duty12_env $71
	snd_vol_8
	note NOISE_15, 4
	note NOISE_15, 4
	snd_vol_9
	note NOISE_9, 1
	snd_vol_5
	note NOISE_7, 3
	snd_vol_2
	note NOISE_3, 4
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_623A:
	snd_duty12_env $91
	note $C0, 4
	note $C0, 8
	note $C0, 4
	note NOISE_7, 4
	note $C0, 12
	note $C0, 4
	note NOISE_1, 4
	note NOISE_2, 8
	note NOISE_7, 4
	note NOISE_1, 4
	note NOISE_2, 8
	snd_ret

Song05_6253:
	snd_duty12_env $91
	snd_length_4
	note $C0
	note $C0
	snd_vol_6
	note $C0
	snd_vol_9
	note $C0
	snd_vol_6
	note $C0
	snd_vol_9
	note $C0
	snd_vol_5
	note $C0
	snd_length_off
	snd_duty12_env $57
	note NOISE_7, 20
	note NOISE_7, 16
	snd_ret

Song05_626A:
	snd_duty12_env $91
	snd_length_4
	note $C0
	note $C0
	snd_vol_5
	note $C0
	snd_vol_9
	note $C0
	snd_vol_5
	note $C0
	snd_vol_5
	note $C0
	snd_vol_9
	note $C0
	snd_vol_5
	note $C0
	snd_vol_3
	note $C0
	snd_vol_5
	note $C0
	snd_vol_9
	note $C0
	snd_vol_5
	note $C0
	snd_vol_3
	note $C0
	snd_vol_5
	note $C0
	snd_vol_9
	note $C0
	snd_vol_5
	note $C0
	snd_ret_length_off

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
	sfx_note F#5, 2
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
	; its sfx_end is the first byte of TblSongTempo

; Tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
TblSongTempo:
	db $00, $7A, $88, $80, $7A, $7A, $8A, $7A	; 0
	db $8A, $60, $4A, $6A, $AA, $80, $8A, $5A	; 8
	db $7A	; 16

; Channel 1-4 sequences per song
TblSong:
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 0
	; song 1 (bytes $63C9-$63D0 of TblSong) is SFX data
Sfx44:
	sfx_header $80, $80, $68, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_note B_5, 3
	sfx_end
	; not referenced
	db $00
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; 2
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, SndSeq_Empty	; 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; 9
	; song 10 (bytes $6411-$6418 of TblSong) is SFX data
	; song 11 (bytes $6419-$6420 of TblSong) is SFX data
Sfx54:
	sfx_header $50, $80, $88, $40	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 255, 5, 0
	sfx_note F#3, 18
	sfx_end
	; not referenced
	db $00, $00, $00
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12
	dw Song13_Ch1, Song13_Ch2, Song13_Ch3, Song13_Ch4	; 13
	dw Song14_Ch1, Song14_Ch2, Song14_Ch3, Song14_Ch4	; 14
	dw Song15_Ch1, Song15_Ch2, Song15_Ch3, Song15_Ch4	; 15
	dw Song16_Ch1, Song16_Ch2, Song16_Ch3, Song16_Ch4	; 16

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
