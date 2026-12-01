; Donkey Kong Land 2 (UE) - sound driver and data (Rare)
; Bank 1 ($4000-$7FFF) and the WRAM music block copied from bank $1F.
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "DKL2_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "DKL2_macros.inc"

SECTION "DKL2 sound driver", ROMX[$4000], BANK[$01]

	db BANK(@)	; every bank starts with its own number (read by the bank-0 wrappers)

SndJumpTable:
	jp SndInitSong	; $4001: a = song
	jp SndUpdate	; $4004: once per frame
	jp SndInitHardware	; $4007
SndStartSfx:
	ld h,b	; b = channel page, a = SFX number (bit 0 is only a flag)
	ld l,CH_SFX_ON
	ld [hl],a	; CH_SFX_ON = number (nonzero = playing)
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
	sub h	; channel 1?
	jr nz,SndStartSfx_Clear
	ldh [rNR10],a	; yes: NR10 = 0

SndStartSfx_Clear:
	xor a
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SFX_VIB_LEN
	ld [hl],a
	ld l,CH_SFX_SPEED	; first byte: speed
	ld a,[de]
	inc de
	ld [hl],a
	jp SfxCmd_DutyEnvLen	; then a sfx_duty_env_len header

SfxUpdate:
	ld l,CH_SFX_SPEED
	ld a,[hli]	; CH_SFX_ACC += CH_SFX_SPEED
	add a,[hl]
	ld [hli],a
	jr nc,SfxEffects	; no overflow: effects only
	dec [hl]	; CH_SFX_LEN -= 1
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
	cp $80	; $00-$7F: command
	jr c,SfxCommand
	and $7F
	jr z,SfxNote_SetVolume	; $80: rest (volume 0)
	add a,a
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

SfxNote_Volume:
	ld l,CH_SFX_VOL_SET
	ld a,[hl]

SfxNote_SetVolume:
	ld l,CH_SFX_VOL
	ld [hl],a

SfxNote_Length:
	ld l,CH_SFX_VIB_LEN
	ld a,[hli]
	srl a
	adc a,$00
	ld [hl],a
	ld l,CH_SFX_FIX_LEN
	ld a,[hl]
	and a
	jr nz,SfxNote_Start	; fixed length?
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

SfxNote_Start:
	ld l,CH_SFX_LEN
	ld [hl],a
	ld l,CH_TRIGGER
	ld [hl],$80	; trigger
	ld l,CH_REG_MASK
	ld [hl],$0F	; write all four registers

SfxWriteRegs:
	ld l,CH_SFX_VOL
	ld c,[hl]
	ld l,CH_SFX_NRX1
	jp WriteRegImage

SfxCommand:
	add a,LOW(TblSfxCmd)
	ld e,a
	ld d,HIGH(TblSfxCmd)
	ld a,[de]
	ld c,a
	inc e
	ld a,[de]
	ld b,a
	push bc	; jump to the handler with de = pointer
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld e,a
	ld d,[hl]
	ret

SfxEffects:
	ld l,CH_SFX_SLIDE_SPEED
	ld a,[hl]
	and a
	jr z,SfxVibrato
	ld l,CH_SFX_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,SfxSlide_Step
	dec [hl]
	jr nz,SfxVibrato

SfxSlide_Step:
	ld l,CH_SFX_SLIDE_TIMER
	dec [hl]
	jr nz,SfxVibrato
	ld l,CH_SFX_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SFX_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SFX_SLIDE_COUNT
	dec [hl]
	jr nz,SfxSlide_Apply
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],$00

SfxSlide_Apply:
	ld l,CH_SFX_SLIDE_REV
	ld a,[hld]
	and a
	ld a,[hli]
	jr z,SfxSlide_Add
	dec [hl]
	cpl
	inc a

SfxSlide_Add:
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
	jp z,SfxWriteRegs
	ld l,CH_SFX_VIB_TIMER
	dec [hl]
	jp nz,SfxWriteRegs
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
	jp nz,SfxWriteRegs
	dec l
	ld a,[hli]
	ld [hli],a
	xor a
	sub [hl]
	ld [hl],a
	jp SfxWriteRegs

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
	inc l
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
	ld [hli],a
	ld a,[de]
	inc de
	ld [hl],a
	ld a,[de]
	inc de
	ld l,CH_SFX_SLIDE_STEP
	ld [hli],a
	ld a,[de]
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

SndInitSong:
	ld c,a	; a = song number
	xor a
	ld b,a
	ld hl,TblSongTempo
	add hl,bc
	ld [wSndSweep],a	; wSndSweep = 0
	ld [wSndTempoAcc],a	; wSndTempoAcc = 0
	ld a,[hl]
	ld [wSndTempo],a	; wSndTempo = TblSongTempo[a]
	ld l,c
	ld h,$00
	add hl,hl	; TblSong + 8 * a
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

SndUpdate:
	ld hl,wSndTempo	; wSndTempoAcc += wSndTempo; wSndTick = carry << 7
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
	call nz,MusUpdate	; music
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call nz,SfxUpdate	; SFX (has priority)
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr nz,SndUpdate_ChLoop

SndUpdate_Output:
	ld de,rNR11	; write the changed registers of each channel
	ld h,HIGH(wSndCh1)

SndUpdate_OutLoop:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_41F2
	ld a,[hl]
	ld [de],a

Snd_41F2:
	inc e
	inc l
	rr c
	jr nc,Snd_41FA
	ld a,[hl]
	ld [de],a

Snd_41FA:
	inc e
	inc l
	rr c
	jr nc,Snd_4202
	ld a,[hl]
	ld [de],a

Snd_4202:
	inc e
	inc l
	rr c
	jr nc,Snd_420D
	ld a,[hli]
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_420D:
	inc e
	inc e
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndUpdate_OutLoop
	ld a,[wSndCh1 + CH_SFX_ON]	; no SFX on channel 1:
	and a
	ret nz
	ld a,[wSndSweep]
	ldh [rNR10],a	; NR10 = music sweep
	ret

MusUpdate:
	ld a,[wSndTick]	; h = channel page
	cp $80
	jp c,MusNoTick	; no tick this frame
	ld l,CH_MUS_LEN
	dec [hl]
	ret nz	; note not over
	ld l,CH_SLIDE_SPEED
	ld [hl],$00
	ld l,CH_REP_COUNT	; repeated note?
	ld a,[hld]
	or a
	jr z,MusReadSeq
	ld a,[hli]
	dec [hl]
	jr MusPlayNote

MusReadSeq:
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]

MusReadLoop:
	ld a,[de]
	inc de
	cp $80
	jr nc,MusNoteOrRest	; $00-$7F: command
	ld b,h
	add a,a
	add a,LOW(TblMusCmd)
	ld l,a
	ld h,HIGH(TblMusCmd)
	ld a,[hli]
	ld h,[hl]
	ld l,a
	call CallHL
	jr MusReadLoop

CallHL:
	jp hl

MusNoteOrRest:
	jr z,MusRest	; $80: rest

MusNote:
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d

MusPlayNote:
	ld l,CH_TRANSPOSE2	; add both transpositions
	add a,[hl]
	ld l,CH_TRANSPOSE
	add a,[hl]
	add a,a
	add a,LOW(TblPeriod)
	ld c,a
	adc a,HIGH(TblPeriod)
	sub c
	ld b,a
	ld a,[bc]
	ld l,CH_FREQ_LO
	ld [hli],a
	inc bc
	ld a,[hl]
	and $40
	ld [hl],a
	ld a,[bc]
	or [hl]
	ld [hl],a
	ld l,CH_VOL_ALT	; volume alternation: swap nibbles
	ld a,[hl]
	swap a
	jr z,MusNote_NoAlt
	ld [hl],a
	ld l,CH_VOL
	and $F0
	ld [hli],a
	jr MusNote_SetVol

MusNote_NoAlt:
	ld l,CH_VOL_SET
	ld a,[hld]

MusNote_SetVol:
	ld [hl],a

MusNote_Trigger:
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call z,MusTriggerRegs	; no SFX: trigger and write
	ld l,CH_VIB_LEN
	ld a,[hl]
	srl a
	adc a,$00
	ld l,CH_VIB_COUNT	; restart the vibrato half-period
	ld [hl],a
	ld l,CH_FIX_LEN
	ld a,[hl]
	and a
	jr nz,MusNote_SetLen	; fixed length?
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

MusNote_SetLen:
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
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	jr MusNote_Trigger

MusSlide:
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	and a
	ret z
	ld c,l
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,MusSlide_Step	; delay
	dec [hl]
	ret nz

MusSlide_Step:
	inc l
	dec [hl]	; timer
	ret nz
	ld b,h
	ld a,[bc]
	ld [hli],a
	dec [hl]	; count
	jr nz,Snd_42D8
	xor a
	ld [bc],a

Snd_42D8:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,MusSlide_Fwd	; reversed steps left?
	dec [hl]
	dec l
	xor a
	sub [hl]
	jr MusSlide_Add

MusSlide_Fwd:
	dec l
	ld a,[hl]

MusSlide_Add:
	bit 7,a
	jr nz,MusSlide_Apply
	inc c

MusSlide_Apply:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hli],a
	ld a,[hl]
	adc a,c
	and $07	; bug? clears the length-enable bit 6
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]
	ret

MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hli]
	and a
	ret z
	dec [hl]
	ret nz
	inc l
	ld a,[hld]
	ld [hli],a
	inc l
	ld a,[hl]
	add a,a	; sign-extend step
	sbc a,a
	ld b,a
	ld a,[hl]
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
	ret nz	; half period over: reverse
	ld d,h
	ld e,CH_VIB_LEN
	ld a,[de]
	ld [hld],a
	xor a
	sub [hl]
	ld [hl],a
	ret

MusNoTick:
	call MusSlide
	call MusVibrato
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	jr z,MusWriteRegs	; no SFX: update the registers (no trigger)

MusNoTick_Ret:
	ret

MusTriggerRegs:
	ld l,CH_TRIGGER
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F

MusWriteRegs:
	ld l,CH_VOL
	ld c,[hl]
	ld l,CH_NRX1

WriteRegImage:
	ld d,h	; copy NRx1-NRx4 image at hl to CH_OUT_NRX1, c = volume
	ld e,CH_OUT_NRX1
	ld a,[hli]
	ld [de],a
	inc e
	ld b,$0F
	ld a,c
	and a
	jr nz,WriteRegImage_NoDacOff	; volume 0: clear bit 3
	res 3,b

WriteRegImage_NoDacOff:
	ld a,[hli]
	and b
	or c
	ld [de],a
	inc e
	ld a,[hli]
	ld [de],a
	inc e
	ld a,[hli]
	ld [de],a
	ret

MusCmd_Sweep:
	ld h,b
	ld a,[de]
	ld [wSndSweep],a
	inc de
	ret

MusCmd_SlideAlt:
	ld h,b
	ld a,[de]
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SLIDE_TIMER
	ld [hli],a
	inc de
	ld a,[de]
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_STEP
	ld [hli],a
	inc de
	ld a,[de]
	ld [hli],a
	inc de
	ld a,[de]
	ld [hl],a
	inc de
	ret

MusCmd_SlideShort:
	ld h,b
	ld l,CH_SLIDE_COUNT
	ld a,[de]
	inc de
	ld [hld],a
	ld [hl],$01
	dec l
	ld a,[de]
	inc de
	ld [hld],a
	xor a
	ld [hld],a
	ld a,[de]
	inc de
	ld [hld],a
	ld [hl],$01
	ret

MusCmd_Wave:
	push bc
	ld a,[de]
	call SndLoadWave
	pop hl
	inc de
	ret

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
	ld h,b
	ld a,h
	sub HIGH(wSndCh1)
	add a,LOW(TblPanMask)
	ld c,a
	adc a,HIGH(TblPanMask)
	sub c
	ld b,a
	ld a,[bc]
	ld b,a
	cpl
	ret

TblPanMask:	; NR51 bits to keep when panning channel 1-4
	db $EE, $DD, $BB, $77
MusCmd_End:
	ld h,b	; END: stop the channel and drop the return to MusReadLoop
	ld l,CH_MUS_ON
	ld [hl],$00
	pop af
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d

SilenceChannel:
	ld l,CH_OUT_NRX2
	ld [hl],$00
	ld l,CH_TRIGGER
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F
	ret

MusCmd_Jump:
	ld h,d	; big-endian address
	ld l,e
	ld a,[hli]
	ld e,[hl]
	ld d,a
	ld h,b
	ret

MusCmd_JumpBack:
	ld h,b	; de += arg - $100
	ld a,[de]
	add a,e
	ld e,a
	ld a,$FF
	adc a,d
	ld d,a
	ret

MusCmd_Duty50Env:
	ld a,$80
	jr SetDutyEnv

MusCmd_Duty25Env:
	ld a,$40
	jr SetDutyEnv

MusCmd_Duty12Env:
	xor a

SetDutyEnv:
	ld h,b
	ld l,CH_NRX1
	ld [hli],a
	ld a,[de]
	inc de
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ret

MusCmd_Env:
	ld h,b
	ld l,CH_NRX2
	ld a,[de]
	inc de
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ret

MusCmd_Duty:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	ld [hl],a
	inc de
	ret

MusCmd_DutyEnvLen:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	inc de
	ld l,CH_FREQ_HI
	ld a,[de]
	and $40
	ld [hl],a
	inc de
	ret

MusCmd_DutyEnv:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	inc de
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ret

MusCmd_Call1:
	ld c,$01
	jr MusCall

MusCmd_Call2:
	ld c,$02
	jr MusCall

MusCmd_Call3:
	ld c,$03
	jr MusCall

MusCmd_Call4:
	ld c,$04
	jr MusCall

MusCmd_Call6:
	ld c,$06
	jr MusCall

MusCmd_Call8:
	ld c,$08
	jr MusCall

MusCmd_Call16:
	ld c,$10
	jr MusCall

MusCmd_Call:
	ld a,[de]
	inc de
	ld c,a

MusCall:
	ld h,b	; push count, return pointer, start
	ld l,CH_STACK
	ld a,[hl]
	add a,$05
	ld [hl],a
	ld l,a
	ld [hl],c
	inc l
	ld a,[de]
	inc de
	ld [hl],e
	inc l
	ld [hl],d
	inc l
	ld c,a
	ld [hli],a
	ld a,[de]
	ld [hl],a
	ld d,a
	ld e,c
	ret

MusCmd_Jsub:
	ld h,b
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	inc de
	ld l,CH_JSUB_RET
	ld [hl],e
	inc l
	ld [hl],d
	ld d,a
	ld e,c
	ret

MusCmd_JretTranspose0:
	ld h,b
	ld l,CH_TRANSPOSE
	ld [hl],$00
	ld l,CH_JSUB_RET
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

MusCmd_JretPanBoth:
	call GetPanMask
	ld c,a
	ldh a,[rNR51]
	and b
	or c
	ldh [rNR51],a
	ld l,CH_JSUB_RET
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

MusCmd_JretReset:
	ld h,b
	ld l,CH_VOL_ALT
	ld [hl],$00

MusCmd_JretLengthOff:
	ld h,b
	ld l,CH_FIX_LEN
	ld [hl],$00

MusCmd_Jret:
	ld h,b
	ld l,CH_JSUB_RET
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

MusCmd_RetTranspose0:
	ld h,b
	ld l,CH_TRANSPOSE
	ld [hl],$00
	jr MusRet

MusCmd_RetPanBoth:
	call GetPanMask
	ld c,a
	ldh a,[rNR51]
	and b
	or c
	ldh [rNR51],a
	jr MusRet

MusCmd_RetReset:
	ld h,b
	ld l,CH_VOL_ALT
	ld [hl],$00

MusCmd_RetLengthOff:
	ld h,b
	ld l,CH_FIX_LEN
	ld [hl],$00

MusCmd_Ret:
	ld h,b

MusRet:
	ld l,CH_STACK	; count down
	ld l,[hl]
	dec [hl]
	jr z,MusRet_Done
	inc l
	inc l
	inc l
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

MusRet_Done:
	inc l
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de	; skip the address high byte
	ld l,CH_STACK
	ld a,[hl]
	sub $05
	ld [hl],a
	ret

MusCmd_Length1:
	ld a,$01
	jr SetFixedLength

MusCmd_Length2:
	ld a,$02
	jr SetFixedLength

MusCmd_Length6:
	ld a,$06
	jr SetFixedLength

MusCmd_Length8:
	ld a,$08
	jr SetFixedLength

MusCmd_Length4:
	ld a,$04
	jr SetFixedLength

MusCmd_Length:
	ld a,[de]
	inc de

SetFixedLength:
	ld h,b
	ld l,CH_FIX_LEN
	ld [hl],a
	ret

MusCmd_Reset:
	ld h,b
	ld l,CH_VOL_ALT
	ld [hl],$00
	ld l,CH_FIX_LEN
	ld [hl],$00
	ret

MusCmd_LengthOff:
	ld h,b
	ld l,CH_FIX_LEN
	ld [hl],$00
	ret

MusCmd_VibratoDelay:
	call MusCmd_Vibrato
	ld a,[de]
	inc de
	ld [bc],a
	ld l,CH_VIB_TIMER
	ld [hl],a
	ret

MusCmd_Vibrato:
	ld h,b
	ld l,CH_VIB_LEN
	ld a,[de]
	ld [hli],a
	ld c,CH_VIB_COUNT
	srl a
	adc a,$00
	ld [bc],a
	inc c
	inc de
	ld a,[de]
	ld [hli],a
	ld [hli],a
	ld [bc],a
	inc de
	ld a,[de]
	ld [hl],a
	ld l,CH_VIB_STEP_INIT
	ld [hl],a
	inc de
	ret

MusCmd_VibratoOff:
	ld h,b
	ld l,CH_VIB_LEN
	ld [hl],$00
	ret

MusCmd_Transpose2:
	ld h,b
	ld a,[de]
	ld l,CH_TRANSPOSE2
	ld [hl],a
	inc de
	ret

MusCmd_LoopA:
	ld l,CH_LOOPA_COUNT
	jr SetLoop

MusCmd_LoopB:
	ld l,CH_LOOPB_COUNT

SetLoop:
	ld h,b
	ld a,[de]
	inc de
	ld [hli],a
	ld [hl],e
	inc l
	ld [hl],d
	ret

MusCmd_LoopAEnd:
	ld l,CH_LOOPA_COUNT
	jr LoopEnd

MusCmd_LoopBEnd:
	ld l,CH_LOOPB_COUNT

LoopEnd:
	ld h,b
	dec [hl]
	ret z
	inc l
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

MusCmd_RepeatNote:
	ld h,b	; note, count
	ld a,[de]
	inc de
	ld l,CH_REP_NOTE
	ld [hli],a
	ld a,[de]
	inc de
	dec a
	ld [hld],a
	ld a,[hli]
	pop bc	; drop the return to MusReadLoop
	jp MusNote

MusCmd_VolAlt48:
	ld a,$48
	jr SetVolAlt

MusCmd_VolAlt5A:
	ld a,$5A
	jr SetVolAlt

MusCmd_VolAlt:
	ld a,[de]
	inc de

SetVolAlt:
	ld h,b
	ld l,CH_VOL_ALT
	ld [hl],a
	ld l,CH_VOL_SET
	swap a
	and $F0
	ld [hl],a
	ret

MusCmd_Vol1:
	ld a,$10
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

MusCmd_Vol13:
	ld a,$D0
	jr SetVolume

MusCmd_Vol14:
	ld a,$E0
	jr SetVolume

MusCmd_Vol15:
	ld a,$F0
	jr SetVolume

MusCmd_Vol2:
	ld a,$20

SetVolume:
	ld h,b
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_VOL_ALT
	ld [hl],$00
	ret

MusCmd_VolAltOff:
	ld h,b
	ld l,CH_VOL_ALT
	ld [hl],$00
	ret

MusCmd_Tempo:
	ld h,b
	ld a,[de]
	ld [wSndTempo],a
	inc de
	ret

MusCmd_TempoAdd:
	ld h,b
	ld a,[wSndTempo]
	ld c,a
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	inc de
	ret

MusCmd_Transpose0:
	ld h,b
	ld l,CH_TRANSPOSE
	ld [hl],$00
	ret

MusCmd_Transpose12:
	ld h,b
	ld l,CH_TRANSPOSE
	ld [hl],$0C
	ret

MusCmd_Transpose:
	ld h,b
	ld a,[de]
	ld l,CH_TRANSPOSE
	ld [hl],a
	inc de
	ret

MusCmd_TransposeAdd:
	ld h,b
	ld l,CH_TRANSPOSE
	ld a,[de]
	add a,[hl]
	ld [hl],a
	inc de
	ret

MusCmd_TransposeAll:
	ld h,b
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
	inc de
	ret

TblPeriod:	; indexed by note - $80; $C1-$CF are noise presets for channel 4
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

SndInitHardware:
	xor a
	ldh [rNR52],a
	ldh [rNR51],a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR50],a
	ld a,$10

SndLoadWave:
	ld l,a
	xor a
	ld h,a
	ld bc,TblWave
	add hl,bc
	ld bc,_AUD3WAVERAM
	ldh [rNR30],a
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	inc c
	ld a,[hli]
	ld [bc],a
	ld a,$80
	ldh [rNR30],a
	ret

TblWave:	; 9 waves, selected by snd_wave (byte offset = 16 * wave)
	db $01, $23, $45, $67, $89, $AB, $CD, $EF, $FE, $DC, $BA, $98, $76, $54, $32, $10	; 0
	db $02, $46, $8A, $CE, $EC, $A8, $64, $20, $02, $46, $8A, $CE, $EC, $A8, $64, $20	; 1
	db $00, $00, $00, $00, $00, $00, $00, $00, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF	; 2
	db $00, $00, $00, $00, $FF, $FF, $FF, $FF, $00, $00, $00, $00, $FF, $FF, $FF, $FF	; 3
	db $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF	; 4
	db $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00	; 5
	db $00, $11, $22, $33, $44, $55, $66, $77, $88, $99, $AA, $BB, $CC, $DD, $EE, $FF	; 6
	db $FF, $EE, $DD, $CC, $BB, $AA, $99, $88, $77, $66, $55, $44, $33, $22, $11, $00	; 7
	db $FF, $00, $EE, $11, $DD, $22, $CC, $33, $BB, $44, $AA, $55, $99, $66, $88, $77	; 8

Orphan_4782:
	sfx_header $80, $80, $F4, $80
	note $D7, 1
	note $D8, 1
	note $D9, 1
	sfx_end

Orphan_478D:
	sfx_header $80, $80, $B4, $80
	note $D5, 1
	note $D6, 1
	sfx_end

Orphan_4796:
	sfx_header $80, $80, $68, $80
	note $E0, 3
	sfx_end

Orphan_479D:
	sfx_header $60, $00, $F0, $80
	note D#3, 1
	note G_3, 1
	note B_3, 1
	note D#4, 1
	sfx_end

Orphan_47AA:
	sfx_header $80, $80, $D1, $80
	note $D5, 2
	sfx_end

Orphan_47B1:
	sfx_header $80, $80, $B1, $80
	note $D5, 4
	sfx_end

Orphan_47B8:
	sfx_header $FF, $80, $F0, $80
	note B_3, 1
	note G_2, 1
	note D#3, 1
	rest 1
	sfx_end

Orphan_47C5:
	sfx_header $90, $00, $F0, $80
	note $E0, 2
	note $D0, 2
	note $E0, 2
	sfx_end

Orphan_47D0:
	sfx_header $80, $00, $F0, $80
	note D#3, 3
	rest 1
	note B_2, 3
	rest 1
	note G_2, 3
	rest 1
	note D#2, 3

SndSeq_Empty:
	snd_end
	; not referenced
	db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
	db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00

TblSfxCmd:	; SFX command bytes $00, $02, $04, $06, $08
	dw SfxCmd_End, SfxCmd_DutyEnvLen, SfxCmd_Vibrato, SfxCmd_Slide, SfxCmd_Sweep

TblMusCmd:	; music command bytes $00-$51
	dw MusCmd_End	; $00 snd_end
	dw MusCmd_Jump	; $01 snd_jump
	dw MusCmd_JumpBack	; $02 snd_jump_back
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
	dw MusCmd_SlideAlt	; $0E snd_slide
	dw MusCmd_SlideAlt	; $0F snd_slide_alt
	dw MusCmd_SlideShort	; $10 snd_slide_short
	dw MusCmd_Tempo	; $11 snd_tempo
	dw MusCmd_TempoAdd	; $12 snd_tempo_add
	dw MusCmd_Transpose	; $13 snd_transpose
	dw MusCmd_TransposeAdd	; $14 snd_transpose_add
	dw MusCmd_TransposeAll	; $15 snd_transpose_all
	dw MusCmd_VibratoDelay	; $16 snd_vibrato_delay
	dw MusCmd_Vol1	; $17 snd_vol_1
	dw MusCmd_Vol2	; $18 snd_vol_2
	dw MusCmd_Vol3	; $19 snd_vol_3
	dw MusCmd_Vol4	; $1A snd_vol_4
	dw MusCmd_Vol5	; $1B snd_vol_5
	dw MusCmd_Vol6	; $1C snd_vol_6
	dw MusCmd_Vol7	; $1D snd_vol_7
	dw MusCmd_Vol8	; $1E snd_vol_8
	dw MusCmd_Vol9	; $1F snd_vol_9
	dw MusCmd_Vol10	; $20 snd_vol_10
	dw MusCmd_Vol11	; $21 snd_vol_11
	dw MusCmd_Vol12	; $22 snd_vol_12
	dw MusCmd_Vol13	; $23 snd_vol_13
	dw MusCmd_Vol14	; $24 snd_vol_14
	dw MusCmd_Vol15	; $25 snd_vol_15
	dw MusCmd_Call1	; $26 snd_call_1
	dw MusCmd_Call2	; $27 snd_call_2
	dw MusCmd_Call4	; $28 snd_call_4
	dw MusCmd_Call6	; $29 snd_call_6
	dw MusCmd_DutyEnv	; $2A snd_duty_env
	dw MusCmd_Length2	; $2B snd_length_2
	dw MusCmd_Length1	; $2C snd_length_1
	dw MusCmd_Call8	; $2D snd_call_8
	dw MusCmd_Length8	; $2E snd_length_8
	dw MusCmd_Call16	; $2F snd_call_16
	dw $0000	; $30 (none) - not valid
	dw MusCmd_Call3	; $31 snd_call_3
	dw MusCmd_RetLengthOff	; $32 snd_ret_length_off
	dw MusCmd_Duty12Env	; $33 snd_duty12_env
	dw MusCmd_Duty25Env	; $34 snd_duty25_env
	dw MusCmd_Duty50Env	; $35 snd_duty50_env
	dw MusCmd_VolAlt	; $36 snd_vol_alt
	dw MusCmd_VolAltOff	; $37 snd_vol_alt_off
	dw MusCmd_Length6	; $38 snd_length_6
	dw MusCmd_RetReset	; $39 snd_ret_reset
	dw MusCmd_LoopAEnd	; $3A snd_loop_a_end
	dw MusCmd_Wave	; $3B snd_wave
	dw MusCmd_VolAlt5A	; $3C snd_vol_alt_5A
	dw MusCmd_VolAlt48	; $3D snd_vol_alt_48
	dw MusCmd_RetPanBoth	; $3E snd_ret_pan_both
	dw MusCmd_Env	; $3F snd_env
	dw MusCmd_Duty	; $40 snd_duty
	dw MusCmd_Length4	; $41 snd_length_4
	dw $0000	; $42 (none) - not valid
	dw MusCmd_Reset	; $43 snd_reset
	dw MusCmd_RepeatNote	; $44 snd_repeat_note
	dw MusCmd_Transpose2	; $45 snd_transpose2
	dw MusCmd_LoopB	; $46 snd_loop_b
	dw MusCmd_LoopBEnd	; $47 snd_loop_b_end
	dw MusCmd_RetTranspose0	; $48 snd_ret_transpose_0
	dw MusCmd_Jsub	; $49 snd_jsub
	dw MusCmd_Jret	; $4A snd_jret
	dw MusCmd_JretLengthOff	; $4B snd_jret_length_off
	dw MusCmd_JretReset	; $4C snd_jret_reset
	dw MusCmd_JretPanBoth	; $4D snd_jret_pan_both
	dw MusCmd_JretTranspose0	; $4E snd_jret_transpose_0
	dw MusCmd_Transpose0	; $4F snd_transpose_0
	dw MusCmd_Transpose12	; $50 snd_transpose_12
	dw MusCmd_LoopA	; $51 snd_loop_a

TblSfx:	; SFX number / 2
	dw Sfx00
	dw Sfx01
	dw Sfx02
	dw Sfx03
	dw Sfx04
	dw Sfx05
	dw Sfx06
	dw Sfx07
	dw Sfx08
	dw Sfx09
	dw Sfx10
	dw Sfx11
	dw Sfx12
	dw Sfx13
	dw Sfx14
	dw Sfx15
	dw Sfx16
	dw Sfx17
	dw Sfx18
	dw Sfx19
	dw Sfx20
	dw Sfx21
	dw Sfx22
	dw Sfx23
	dw Sfx24
	dw Sfx25
	dw Sfx26
	dw Sfx27
	dw Sfx28
	dw Sfx29
	dw Sfx30
	dw Sfx31
	dw Sfx32
	dw Sfx33
	dw Sfx34
	dw Sfx35
	dw Sfx36
	dw Sfx37
	dw Sfx38
	dw Sfx39
	dw Sfx40

Sfx40:
	sfx_header $A2, $80, $1F, $80
	note NOISE_2, 8
	sfx_duty_env_len $80, $A3, $80
	note NOISE_3, 17
	sfx_end

Sfx39:
	sfx_header $A0, $80, $A1, $80
	sfx_slide 1, 1, 111, 111, 0
	note A#2, 2
	note A#2, 2
	note C_3, 2
	note C#3, 4
	note C_3, 5
	note B_2, 6
	sfx_end

Sfx38:
	sfx_header $A0, $00, $A1, $80
	note NOISE_10, 1
	note NOISE_5, 5
	sfx_end

Sfx37:
	sfx_header $80, $40, $F2, $80
	sfx_slide 1, 1, 12, -8, 2
	note D#5, 3
	sfx_slide 1, 1, 12, -10, 1
	note D#5, 10
	sfx_end

Sfx36:
	sfx_header $FA, $80, $41, $80
	note NOISE_7, 1
	sfx_duty_env_len $80, $F7, $80
	note NOISE_7, 5
	sfx_duty_env_len $80, $77, $80
	note NOISE_7, 5
	sfx_duty_env_len $80, $27, $80
	note NOISE_7, 5
	sfx_duty_env_len $80, $17, $80
	note NOISE_7, 5
	sfx_end

Sfx35:
	sfx_header $F0, $80, $C1, $80
	note NOISE_10, 1
	note NOISE_14, 1
	sfx_duty_env_len $80, $D7, $80
	note NOISE_9, 10
	sfx_duty_env_len $80, $87, $80
	note NOISE_9, 11
	sfx_duty_env_len $80, $37, $80
	note NOISE_9, 12
	sfx_end

Sfx34:
	sfx_header $F0, $80, $F1, $80
	note NOISE_1, 1
	note NOISE_5, 1
	sfx_duty_env_len $80, $D7, $80
	note NOISE_10, 16
	sfx_duty_env_len $80, $87, $80
	note NOISE_10, 16
	sfx_duty_env_len $80, $37, $80
	note NOISE_10, 15
	sfx_end

Sfx33:
	sfx_header $80, $80, $73, $80
	rest 4
	sfx_slide 0, 1, 2, 68, 1
	note C_3, 10
	sfx_end

Sfx32:
	sfx_header $80, $80, $D2, $80
	sfx_slide 0, 1, 2, 68, 1
	note C_3, 10
	sfx_end

Sfx31:
	sfx_header $C0, $00, $81, $80
	note NOISE_5, 1
	sfx_duty_env_len $00, $F1, $80
	note NOISE_5, 3
	sfx_duty_env_len $00, $81, $80
	note NOISE_5, 3
	sfx_duty_env_len $00, $41, $80
	note NOISE_5, 3
	sfx_duty_env_len $00, $21, $80
	note NOISE_5, 3
	sfx_end

Sfx30:
	sfx_header $C0, $00, $81, $80
	note NOISE_9, 1
	sfx_duty_env_len $00, $F1, $80
	note NOISE_9, 3
	sfx_duty_env_len $00, $81, $80
	note NOISE_9, 3
	sfx_duty_env_len $00, $41, $80
	note NOISE_9, 3
	sfx_duty_env_len $00, $21, $80
	note NOISE_9, 3
	sfx_end

Sfx29:
	sfx_header $F0, $00, $81, $80
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	note F_2, 2
	rest 2
	note A_2, 2
	rest 2
	note G#2, 2
	rest 2
	note E_2, 2
	rest 2
	sfx_end

Sfx28:
	sfx_header $80, $80, $82, $80
	rest 3
	sfx_slide 1, 1, 231, 28, 2
	note F_3, 5
	sfx_end

Sfx27:
	sfx_header $80, $80, $E1, $80
	sfx_slide 1, 1, 231, 28, 2
	note F_3, 5
	sfx_end

Sfx26:
	sfx_header $80, $80, $82, $80
	rest 3
	sfx_slide 1, 1, 231, 25, 2
	note C#3, 5
	sfx_end

Sfx25:
	sfx_header $80, $80, $F1, $80
	sfx_slide 1, 1, 231, 25, 2
	note C#3, 5
	sfx_end

Sfx24:
	sfx_header $80, $80, $1F, $80
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	sfx_end

Sfx23:
	sfx_header $C0, $00, $F1, $80
	note F_2, 1
	sfx_duty_env_len $00, $92, $80
	note F_2, 1
	sfx_duty_env_len $00, $F1, $80
	note G#2, 1
	sfx_duty_env_len $00, $92, $80
	note G#2, 1
	sfx_end

Sfx22:
	sfx_header $80, $00, $C1, $80
	note F_2, 2
	sfx_duty_env_len $00, $81, $80
	note F_2, 2
	sfx_duty_env_len $00, $51, $80
	note F_2, 2
	sfx_end

Sfx21:
	sfx_header $80, $80, $68, $80
	note D_2, 17
	sfx_end

Sfx20:
	sfx_header $72, $80, $1F, $80
	note G_5, 14
	sfx_duty_env_len $80, $A3, $80
	note G_5, 21
	sfx_end

Sfx19:
	sfx_header $72, $80, $1F, $80
	note C_2, 16
	note C_2, 16
	note C_2, 16
	note C_2, 16
	note C_2, 16
	note C_2, 16
	note C_2, 16
	note C_2, 16
	sfx_end

Sfx18:
	sfx_header $80, $80, $A1, $80
	note G_5, 3
	sfx_end

Sfx17:
	sfx_header $80, $80, $F2, $80
	note A_5, 16
	sfx_end

Sfx16:
	sfx_header $80, $80, $F1, $80
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	note A#5, 2
	sfx_end

Sfx15:
	sfx_header $C0, $80, $F1, $80
	note D_2, 1
	note D_3, 1
	note D#2, 1
	note D#3, 1
	sfx_end

Sfx14:
	sfx_header $C0, $80, $F1, $80
	note C_2, 1
	note C_3, 1
	note C#2, 1
	note C#3, 1
	sfx_end

Sfx13:
	sfx_header $80, $80, $F1, $80
	note E_6, 1
	note C_6, 1
	note A_5, 1
	note C#6, 1
	note A#5, 1
	sfx_duty_env_len $80, $81, $80
	note C_6, 1
	note A_5, 1
	note C#6, 1
	note A#5, 1
	sfx_duty_env_len $80, $51, $80
	note C_6, 1
	note A_5, 1
	note C#6, 1
	note A#5, 1
	sfx_end

Sfx12:
	sfx_header $80, $40, $F1, $80
	note E_6, 2
	sfx_duty_env_len $40, $B1, $80
	note E_6, 2
	sfx_duty_env_len $40, $72, $80
	note E_6, 2
	sfx_end

Sfx11:
	sfx_header $80, $00, $F1, $80
	note C#6, 2
	sfx_duty_env_len $00, $B1, $80
	note C#6, 2
	sfx_duty_env_len $00, $72, $80
	note C#6, 2
	sfx_end

Sfx10:
	sfx_header $80, $80, $F1, $80
	note C#2, 3
	sfx_duty_env_len $80, $B1, $80
	note C#2, 3
	sfx_duty_env_len $80, $72, $80
	note C#2, 3
	sfx_end

Sfx09:
	sfx_header $80, $00, $F3, $80
	sfx_vibrato 3, 88, 1, 1
	note A_2, 15
	sfx_end

Sfx08:
	sfx_header $90, $00, $91, $80
	note F_5, 2
	note D_5, 2
	note F_5, 2
	note D_5, 2
	sfx_duty_env_len $00, $52, $80
	note F_5, 2
	note D_5, 2
	sfx_duty_env_len $00, $35, $80
	note F_5, 2
	note D_5, 2
	sfx_end

Sfx07:
	sfx_header $C0, $00, $91, $80
	note D_4, 2
	note A_4, 2
	note D_5, 2
	note A_5, 2
	note D_6, 2
	sfx_duty_env_len $00, $61, $80
	note D_4, 2
	note A_4, 2
	note D_5, 2
	note A_5, 2
	note D_6, 2
	sfx_duty_env_len $00, $41, $80
	note D_4, 2
	note A_4, 2
	note D_5, 2
	note A_5, 2
	note D_6, 2
	sfx_duty_env_len $00, $22, $80
	note D_4, 2
	note A_4, 2
	note D_5, 2
	note A_5, 2
	note D_6, 2
	sfx_end

Sfx06:
	sfx_header $C0, $00, $61, $80
	note C_4, 2
	note C_5, 1
	sfx_duty_env_len $00, $32, $80
	note C_4, 1
	sfx_duty_env_len $00, $61, $80
	note C_6, 1
	sfx_duty_env_len $00, $32, $80
	note C_5, 2
	note C_6, 2
	sfx_end

Sfx05:
	sfx_header $80, $80, $F1, $80
	note C_3, 1
	sfx_duty_env_len $80, $E3, $80
	sfx_vibrato 3, 26, 2, 1
	note D#3, 16
	sfx_end

Sfx04:
	sfx_header $40, $80, $F2, $80
	sfx_slide 1, 0, 127, 17, 2
	note C_3, 6
	sfx_end

Sfx03:
	sfx_header $80, $00, $F1, $80
	note NOISE_11, 1
	note NOISE_12, 1
	note NOISE_11, 1
	sfx_duty_env_len $00, $A4, $80
	note NOISE_11, 15
	sfx_end

Sfx02:
	sfx_header $80, $00, $F5, $80
	note NOISE_10, 1
	note NOISE_13, 1
	note NOISE_10, 1
	sfx_duty_env_len $00, $C5, $80
	note NOISE_10, 26
	sfx_end

Sfx01:
	sfx_header $FF, $00, $F1, $80
	rest 1
	note C_2, 1
	note C#2, 1
	note D_2, 1
	note D#2, 1
	note E_2, 1
	note F_2, 1
	note F#2, 1
	note G_2, 1
	note G#2, 1
	note A_2, 1
	note A#2, 1
	note B_2, 1
	note C_3, 1
	note C#3, 1
	note D_3, 1
	note D#3, 1
	note E_3, 1
	note F_3, 1
	note F#3, 1
	note G_3, 1
	note G#3, 1
	note A_3, 1
	note A#3, 1
	note B_3, 1
	note C_4, 1
	note C#4, 1
	note D_4, 1
	note D#4, 1
	note E_4, 1
	note F_4, 1
	note F#4, 1
	note G_4, 1
	note G#4, 1
	note A_4, 1
	note A#4, 1
	note B_4, 1
	note C_5, 1
	note C#5, 1
	note D_5, 1
	note D#5, 1
	note E_5, 1
	note F_5, 1
	note F#5, 1
	note G_5, 1
	note G#5, 1
	note A_5, 1
	note A#5, 1
	note B_5, 1
	note C_6, 1
	note C#6, 1
	note D_6, 1
	note D#6, 1
	note E_6, 1
	note F_6, 1
	note F#6, 1
	note G_6, 1
	sfx_end

Sfx00:
	sfx_header $80, $80, $F7, $80
	note E_3, 7
	note B_3, 7
	note G_4, 7
	note B_5, 7
	sfx_end

TblSongTempo:	; tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
	db $60, $BA, $85, $80, $86, $E0, $FF, $E0	; 0
	db $B0, $80, $85, $85, $69, $85, $B0, $65	; 8
	db $85, $90, $75, $70, $60, $70, $77, $90	; 16
	db $98, $E0, $87, $85, $E0, $FC, $90, $85	; 24
	db $98, $87, $80, $90, $A5, $40	; 32

TblSong:	; channel 1-4 sequences
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 0
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 1
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; 2
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; 9
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 10
	dw Song11_Ch1, Song11_Ch2, Song11_Ch3, Song11_Ch4	; 11
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12
	dw Song13_Ch1, Song13_Ch2, Song13_Ch3, Song13_Ch4	; 13
	dw Song14_Ch1, Song14_Ch2, Song14_Ch3, Song14_Ch4	; 14
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 15
	dw Song16_Ch1, Song16_Ch2, Song16_Ch3, Song16_Ch4	; 16
	dw Song17_Ch1, Song17_Ch2, Song17_Ch3, Song17_Ch4	; 17
	dw Song18_Ch1, Song18_Ch2, Song18_Ch3, Song18_Ch4	; 18
	dw Song19_Ch1, Song19_Ch2, Song19_Ch3, Song19_Ch4	; 19
	dw Song20_Ch1, Song20_Ch2, Song20_Ch3, Song20_Ch4	; 20
	dw Song21_Ch1, Song21_Ch2, Song21_Ch3, Song21_Ch4	; 21
	dw Song22_Ch1, Song22_Ch2, Song22_Ch3, Song22_Ch4	; 22
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 23
	dw Song24_Ch1, Song24_Ch2, Song24_Ch3, Song24_Ch4	; 24
	dw Song25_Ch1, Song25_Ch2, Song25_Ch3, Song25_Ch4	; 25
	dw Song26_Ch1, Song26_Ch2, Song26_Ch3, Song26_Ch4	; 26
	dw Song27_Ch1, Song27_Ch2, Song27_Ch3, Song27_Ch4	; 27
	dw Song28_Ch1, Song28_Ch2, Song28_Ch3, Song28_Ch4	; 28
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 29
	dw Song30_Ch1, Song30_Ch2, Song30_Ch3, Song30_Ch4	; 30
	dw Song31_Ch1, Song31_Ch2, Song31_Ch3, Song31_Ch4	; 31
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 32
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 33
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 34
	dw Song35_Ch1, Song35_Ch2, Song35_Ch3, Song35_Ch4	; 35
	dw Song36_Ch1, Song36_Ch2, Song36_Ch3, Song36_Ch4	; 36
	dw Song37_Ch1, Song37_Ch2, Song37_Ch3, Song37_Ch4	; 37

Song37_Ch1:
	snd_duty50_env $77
	rest 5
	note A_5, 3
	note C_6, 8
	note A_5, 5
	note C_6, 11
	rest 5
	note A_5, 3
	note C_6, 5
	note C#6, 3
	note D_6, 5
	note C_6, 3
	note A_5, 5
	note F_5, 3
	rest 5
	note D_5, 3
	note F_5, 8
	note D_5, 5
	note F_5, 7
	note G#5, 12
	note G_5, 8
	note F_5, 5
	note D_5, 11
	rest 4
	note G_5, 1
	note G#5, 1
	note A_5, 2
	note C_6, 8
	note A_5, 5
	note G_5, 3
	note F_5, 5
	note C#5, 3
	note D_5, 6
	note D#5, 1
	note E_5, 1
	note F_5, 8
	note G#5, 5
	note G_5, 11
	note F_5, 16
	snd_end

Song37_Ch2:
	snd_duty25_env $77
	note F_4, 16
	note E_4, 16
	note D#4, 32
	note A#3, 16
	note A_3, 16
	note G#3, 32
	note A_3, 16
	note A_3, 5
	note F_3, 3
	note A_3, 5
	note F_3, 3
	note D_4, 8
	note D_4, 5
	note D#4, 3
	note E_4, 5
	note E_4, 11
	note D#4, 16
	snd_end

Song37_Ch3:
	snd_duty_env_len $A0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	snd_call_2 Song37_4F5A
	snd_call_1 Song37_4F65
	snd_call_1 Song37_4F70
	snd_call_1 Song37_4F5A
	note A#2, 8
	note A#2, 8
	note C_3, 5
	note C_3, 11
	note F_2, 16
	snd_end

Song37_4F5A:
	note F_2, 8
	note F_2, 8
	note F_2, 8
	note F_2, 5
	note F_2, 3
	snd_ret

Song37_4F65:
	note A#2, 8
	note A#2, 8
	note A#2, 8
	note A#2, 5
	note A#2, 3
	snd_ret

Song37_4F70:
	note B_2, 8
	note B_2, 8
	note B_2, 8
	note B_2, 5
	note B_2, 3
	snd_ret

Song37_Ch4:
	snd_env $81
	snd_call 5, Song37_4F8C
	note B_5, 8
	note B_5, 8
	note B_5, 5
	note A#6, 11
	note B_5, 16
	snd_end

Song37_4F8C:
	note B_5, 8
	note B_5, 8
	note B_5, 8
	note B_5, 5
	note B_5, 3
	snd_ret

Song35_Ch1:
	snd_duty25_env $62
	rest 32
	note D_4, 12
	note D#4, 12
	note D#4, 8
	rest 32
	note E_4, 12
	note F_4, 12
	note F_4, 4
	note F#4, 4
	rest 32
	note E_4, 12
	note F_4, 12
	note F#4, 8
	rest 32
	note F#4, 12
	note G_4, 12
	note G#4, 8
	snd_call_2 Song35_506A
	snd_call_2 Song35_5083
	snd_call_2 Song35_506A
	snd_call_2 Song35_5083
	snd_duty12_env $61
	snd_call 32, Song35_509C
	snd_duty50_env $60
	note D_3, 12
	note D_3, 4
	note F_3, 8
	note G_3, 8
	note A_3, 24
	note F_3, 8
	note G_3, 12
	note G_3, 4
	snd_length_8
	note F_3
	note G_3
	note A_3
	note F_3
	snd_length_off
	note D_3, 16
	note D_3, 12
	note D_3, 4
	note F_3, 8
	note G_3, 8
	note A_3, 24
	snd_length_8
	note F_3
	note G_3
	note G_3
	note F_3
	note E_3
	snd_length_off
	note D_3, 16
	rest 24
	snd_duty50_env $50
	snd_call_1 Song35_50A1
	snd_slide_short 2, 0, 4
	note C_6, 4
	snd_vibrato_delay 2, 2, 2, 2
	note D_6, 20
	snd_vibrato_off
	note C_6, 4
	note A#5, 4
	note A_5, 16
	snd_length_8
	note A#5
	note A_5
	note A#5
	note A_5
	snd_length_off
	snd_vibrato_delay 2, 2, 2, 2
	note G_5, 24
	snd_vibrato_off
	snd_call_1 Song35_50A1
	snd_slide_short 2, 0, 4
	note C_6, 4
	snd_vibrato_delay 2, 2, 2, 2
	note D_6, 20
	snd_vibrato_off
	note C_6, 4
	note A#5, 4
	note A_5, 16
	note A#5, 8
	snd_vibrato_delay 2, 2, 2, 2
	note A_5, 24
	snd_vibrato_off
	note C_6, 8
	note A#5, 8
	note A_5, 16
	note A#5, 8
	snd_vibrato_delay 2, 2, 2, 2
	note C_6, 24
	snd_vibrato_off
	snd_slide_short 2, 0, 4
	note C_6, 4
	snd_vibrato_delay 2, 2, 2, 2
	note D_6, 12
	snd_vibrato_off
	snd_duty12_env $61
	snd_call_16 Song35_509C
	snd_jump_back Song35_Ch1
	snd_end	; never reached

Song35_506A:
	note A#4, 4
	note A#4, 4
	note A#4, 8
	note A#4, 8
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 8
	note A#4, 4
	note A#4, 8
	note A#4, 4
	note A#4, 4
	snd_ret

Song35_5083:
	note A_4, 4
	note A_4, 4
	note A_4, 8
	note A_4, 8
	note A_4, 4
	note A_4, 4
	note A_4, 4
	note A_4, 8
	note A_4, 4
	note A_4, 8
	note A_4, 4
	note A_4, 4
	snd_ret

Song35_509C:
	note G_3, 4
	note G_3, 4
	snd_ret

Song35_50A1:
	snd_length_4
	snd_slide_short 2, 0, 4
	note C_6
	note D_6
	snd_slide_short 2, 0, 4
	note C_6
	note D_6
	snd_slide_short 20, 0, 4
	note C_6
	note D_6
	snd_length_off
	snd_ret

Song35_Ch2:
	snd_duty25_env $62
	rest 32
	note A_3, 12
	note A#3, 12
	note B_3, 8
	rest 32
	note C_4, 12
	note C#4, 12
	note C#4, 4
	note D_4, 4
	rest 32
	note B_3, 12
	note C_4, 12
	note C#4, 8
	rest 32
	note D_4, 12
	note D#4, 12
	note E_4, 8
	snd_call_2 Song35_510F
	snd_call_2 Song35_5128
	snd_duty12_env $72
	snd_vol_alt $47
	snd_length_4
	snd_call_2 Song35_5141
	snd_call_2 Song35_5152
	snd_vol_alt_off
	snd_length_off
	rest 128
	rest 128
	snd_duty25_env $62
	snd_call_2 Song35_5163
	snd_call_1 Song35_5186
	note A#4, 8
	note A#4, 16
	note A#4, 8
	note A#4, 4
	note A#4, 4
	note A#4, 16
	note A#4, 8
	snd_call_2 Song35_51A9
	rest 128
	snd_jump_back Song35_Ch2
	snd_end	; never reached

Song35_510F:
	note G_4, 4
	note G_4, 4
	note G_4, 8
	note G_4, 8
	note G_4, 4
	note G_4, 4
	note G_4, 4
	note G_4, 8
	note G_4, 4
	note G_4, 8
	note G_4, 4
	note G_4, 4
	snd_ret

Song35_5128:
	note F#4, 4
	note F#4, 4
	note F#4, 8
	note F#4, 8
	note F#4, 4
	note F#4, 4
	note F#4, 4
	note F#4, 8
	note F#4, 4
	note F#4, 8
	note F#4, 4
	note F#4, 4
	snd_ret

Song35_5141:
	note D#4
	rest
	note D_4
	note D#4
	note A#3
	note D_4
	note D#4
	note A#3
	note D_4
	note D#4
	note A#3
	note A#3
	note D#4
	note D_4
	note D_4
	note D#4
	snd_ret

Song35_5152:
	note D#4
	note D_4
	note D_4
	note D#4
	note A_3
	note D_4
	note D#4
	note A_3
	note D_4
	note D#4
	note A_3
	note A_3
	note D#4
	note D_4
	note D_4
	note D#4
	snd_ret

Song35_5163:
	snd_duty12_env $72
	note A_4, 8
	note A_4, 16
	note A_4, 8
	note A_4, 4
	note A_4, 4
	note A_4, 16
	note A_4, 8
	note A#4, 8
	note A#4, 16
	note A#4, 8
	note A_4, 4
	note A_4, 4
	note A_4, 8
	note A_4, 8
	note A_4, 4
	note A_4, 4
	snd_ret

Song35_5186:
	snd_duty12_env $72
	note A#4, 8
	note A#4, 16
	note A#4, 8
	note A#4, 4
	note A#4, 4
	note A#4, 16
	note A#4, 8
	note A_4, 8
	note A_4, 16
	note A_4, 8
	note A#4, 4
	note A#4, 4
	note A#4, 8
	note A#4, 8
	note A#4, 4
	note A#4, 4
	snd_ret

Song35_51A9:
	note A_4, 8
	note A_4, 16
	note A_4, 8
	note A_4, 4
	note A_4, 4
	note A_4, 8
	note A_4, 8
	note A_4, 8
	snd_ret

Song35_Ch3:
	snd_duty_env_len $C5, $40, $40
	snd_transpose_12
	snd_wave $60	; wave 6
	snd_vol_4

Song35_51C2:
	snd_call_4 Song35_51DE
	snd_call_16 Song35_51EC
	snd_call_1 Song35_51F5
	snd_call_1 Song35_5206
	snd_call_1 Song35_51F5
	snd_call_1 Song35_5217
	snd_call_16 Song35_5228
	snd_call 28, Song35_522D
	snd_jump_back Song35_51C2
	snd_end	; never reached

Song35_51DE:
	note D_3, 4
	note D_3, 4
	snd_length_8
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	snd_length_off
	snd_ret

Song35_51EC:
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 16
	snd_ret

Song35_51F5:
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note A#2, 8
	note G_2, 16
	note G_2, 4
	note G_2, 4
	note A#2, 16
	snd_ret

Song35_5206:
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note A#2, 8
	note G_2, 16
	note G_2, 4
	note G_2, 4
	note F#2, 16
	snd_ret

Song35_5217:
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note A#2, 8
	note G_2, 16
	note G_2, 4
	note G_2, 4
	note A_2, 16
	snd_ret

Song35_5228:
	note D_2, 8
	note D_2, 8
	snd_ret

Song35_522D:
	note G_2, 8
	note G_2, 8
	snd_ret

Song35_Ch4:
	snd_call_2 Song35_528F
	snd_env $81
	note B_5, 4
	note B_5, 4
	snd_length_8
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_4
	snd_env $81
	note B_5
	note B_5
	snd_env $82
	note NOISE_5
	snd_env $81
	note B_5
	note B_5
	note B_5
	snd_env $82
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $82
	note NOISE_5
	snd_env $81
	note B_5
	note B_5
	note B_5
	snd_env $82
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $82
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_call 12, Song35_52A1
	rest 128
	rest 64
	rest 24
	snd_length_4
	snd_env $82
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_env $81
	note B_5
	note B_5
	note B_5
	snd_env $82
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_call 7, Song35_52BC
	snd_jump_back Song35_Ch4
	snd_end	; never reached

Song35_528F:
	snd_env $81
	note B_5, 4
	note B_5, 4
	snd_length_8
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_ret

Song35_52A1:
	snd_env $81
	note B_5, 4
	note B_5, 4
	note B_5, 4
	note B_5, 4
	snd_env $82
	note NOISE_5, 16
	snd_env $81
	note B_5, 4
	note B_5, 8
	note B_5, 4
	snd_env $82
	note NOISE_5, 16
	snd_ret

Song35_52BC:
	snd_length_8
	snd_env $81
	note B_5
	note B_5
	snd_env $82
	note NOISE_5
	snd_env $81
	note B_5
	snd_length_off
	note B_5, 4
	note B_5, 4
	note B_5, 8
	snd_env $82
	note NOISE_5, 8
	snd_env $81
	note B_5, 8
	snd_ret

Song31_Ch1:
	snd_duty50_env $20
	snd_call_1 Song31_536C
	rest 128
	rest 128
	snd_duty50_env $67
	note G_4, 4
	note A#4, 4
	note C#5, 4
	note E_5, 28
	note C#5, 4
	note E_5, 4
	note G_5, 24
	note E_5, 4
	note G_5, 4
	snd_slide_short 3, 0, 5
	note G_5, 4
	note A_5, 12
	snd_slide_short 3, 0, 5
	note G_5, 4
	note A_5, 8
	snd_slide_short 3, 0, 5
	note G_5, 4
	note A_5, 8
	note G_5, 8
	note F#5, 12
	note C#5, 36
	note B_4, 8
	note C#5, 4
	note B_4, 4
	note A#4, 12
	snd_slide_alt 7, 10, -2, 0, 0
	note A#5, 52
	snd_duty50_env $67
	note G_4, 4
	note A#4, 4
	note C#5, 4
	note E_5, 28
	note C#5, 4
	note E_5, 4
	note G_5, 24
	note E_5, 4
	note G_5, 4
	snd_slide_short 3, 0, 5
	note G_5, 4
	note A_5, 12
	snd_slide_short 3, 0, 5
	note G_5, 4
	note A_5, 8
	snd_slide_short 3, 0, 5
	note G_5, 4
	note A_5, 8
	note G_5, 8
	note F#5, 12
	snd_slide_alt 7, 10, -2, 0, 0
	note C#6, 36
	note B_5, 8
	note C#6, 4
	note B_5, 4
	note A#5, 12
	note F#5, 52
	snd_duty12_env $53
	snd_call_4 Song31_5374
	snd_jump_back Song31_Ch1
	snd_end	; never reached

Song31_536C:
	snd_length 64
	note E_5
	note E_5
	note E_5
	note E_5
	snd_length_off
	snd_ret

Song31_5374:
	note G#5, 4
	note G#5, 4
	note G#5, 4
	note G#5, 8
	note G#5, 8
	snd_length_4
	note G#5
	note G#5
	note G#5
	note G#5
	note G#5
	snd_length_off
	note G#5, 8
	note G#5, 4
	note G#5, 4
	snd_ret

Song31_Ch2:
	snd_duty50_env $30
	snd_call_1 Song31_539C
	snd_duty12_env $53
	snd_call_3 Song31_53EC
	snd_call_4 Song31_53D4
	snd_jump_back Song31_Ch2
	snd_end	; never reached

Song31_539C:
	snd_length 64
	note G_4
	note F#4
	note G_4
	note F#4
	snd_length_off
	snd_ret

Song31_53A4:
	note G_5, 4
	note G_5, 4
	note G_5, 4
	note G_5, 8
	note G_5, 8
	snd_length_4
	note G_5
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	note G_5, 8
	note G_5, 4
	note G_5, 4
	snd_ret

Song31_53BC:
	note F#5, 4
	note F#5, 4
	note F#5, 4
	note F#5, 8
	note F#5, 8
	snd_length_4
	note F#5
	note F#5
	note F#5
	note F#5
	note F#5
	snd_length_off
	note F#5, 8
	note F#5, 4
	note F#5, 4
	snd_ret

Song31_53D4:
	note F_5, 4
	note F_5, 4
	note F_5, 4
	note F_5, 8
	note F_5, 8
	snd_length_4
	note F_5
	note F_5
	note F_5
	note F_5
	note F_5
	snd_length_off
	note F_5, 8
	note F_5, 4
	note F_5, 4
	snd_ret

Song31_53EC:
	snd_call_2 Song31_53A4
	snd_call_2 Song31_53BC
	snd_ret

Song31_Ch3:
	snd_duty_env_len $C0, $40, $40
	snd_transpose_12
	snd_wave $60	; wave 6
	snd_vol_4

Song31_53FB:
	snd_call_1 Song31_5410
	snd_call_1 Song31_5428
	snd_call_1 Song31_5410
	snd_call_1 Song31_5428
	snd_call_3 Song31_5470
	snd_call_2 Song31_5477
	snd_jump_back Song31_53FB
	snd_end	; never reached

Song31_5410:
	note G_2, 4
	note G_2, 4
	note G_2, 4
	note G_2, 8
	note G_2, 8
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 8
	note G_2, 4
	note G_2, 4
	snd_ret

Song31_5428:
	note F#2, 4
	note F#2, 4
	note F#2, 4
	note F#2, 8
	note F#2, 8
	snd_length_4
	note F#2
	note F#2
	note F#2
	note F#2
	note F#2
	snd_length_off
	note F#2, 8
	note F#2, 4
	note F#2, 4
	snd_ret

Song31_5440:
	note B_2, 4
	note B_2, 4
	note B_2, 4
	note B_2, 8
	note B_2, 8
	snd_length_4
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	snd_length_off
	note B_2, 8
	note B_2, 4
	note B_2, 4
	snd_ret

Song31_5458:
	note A#2, 4
	note A#2, 4
	note A#2, 4
	note A#2, 8
	note A#2, 8
	snd_length_4
	note A#2
	note A#2
	note A#2
	note A#2
	note A#2
	snd_length_off
	note A#2, 8
	note A#2, 4
	note A#2, 4
	snd_ret

Song31_5470:
	snd_call_2 Song31_5410
	snd_call_2 Song31_5428
	snd_ret

Song31_5477:
	snd_call_1 Song31_5440
	snd_call_1 Song31_5458
	snd_ret

Song31_Ch4:
	snd_call_16 Song31_5487
	snd_call_4 Song31_54A9
	snd_jump_back Song31_Ch4
	snd_end	; never reached

Song31_5487:
	snd_env $81
	note B_5, 4
	note B_5, 4
	note B_5, 4
	snd_env $82
	note NOISE_5, 8
	snd_env $81
	note B_5, 8
	snd_length_4
	note B_5
	note B_5
	note B_5
	note B_5
	note B_5
	snd_length_off
	snd_env $82
	note NOISE_5, 8
	snd_env $81
	note B_5, 4
	note B_5, 4
	snd_ret

Song31_54A9:
	snd_env $82
	note NOISE_5, 4
	snd_env $81
	note B_5, 4
	note B_5, 4
	snd_env $82
	note NOISE_5, 8
	snd_env $81
	note B_5, 8
	note B_5, 4
	snd_env $82
	note NOISE_5, 4
	snd_env $81
	note B_5, 4
	note B_5, 8
	snd_env $82
	note NOISE_5, 8
	snd_env $81
	note B_5, 4
	note B_5, 4
	snd_ret

Song30_Ch1:
	rest 64

Song30_54D4:
	snd_duty50_env $77
	rest 64
	rest 128
	rest 128
	rest 128
	note A_4, 16
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty25_env $56
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty25_env $46
	note A#4, 8
	note A_4, 8
	snd_duty50_env $77
	note C_5, 12
	note A#4, 12
	note A_4, 8
	note A#4, 16
	note A_4, 8
	note F_4, 16
	snd_duty25_env $56
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty25_env $46
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty25_env $36
	note A#4, 8
	snd_duty50_env $77
	note F_4, 8
	note G_4, 8
	note A_4, 16
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty25_env $56
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty25_env $46
	note A#4, 8
	note A_4, 8
	note F_4, 16
	snd_duty50_env $77
	note F_4, 8
	note G_4, 8
	note A_4, 16
	note A#4, 8
	note A_4, 24
	note A#4, 8
	note G_4, 24
	snd_duty25_env $56
	note A#4, 8
	note G_4, 40
	snd_duty50_env $77
	note A_4, 16
	note A#4, 8
	note C_5, 24
	note D_5, 8
	note C_5, 24
	snd_duty25_env $56
	note D_5, 8
	note C_5, 24
	snd_duty25_env $46
	note D_5, 8
	snd_duty50_env $77
	note A#4, 8
	note A_4, 16
	note A#4, 8
	note C_5, 24
	note D_5, 8
	note F_4, 24
	snd_duty25_env $56
	note D_5, 8
	note F_4, 24
	snd_duty50_env $77
	note A_4, 8
	note A#4, 8
	note C_5, 16
	note F_4, 8
	note F_4, 24
	snd_duty25_env $77
	note A_5, 8
	note A#5, 8
	note C_6, 16
	note F_5, 8
	note F_5, 24
	snd_duty50_env $77
	note A_4, 8
	note A#4, 8
	note C_5, 16
	note G_4, 8
	note C_5, 24
	note D_5, 8
	note C_5, 24
	snd_duty25_env $56
	note D_5, 8
	note C_5, 24
	snd_duty25_env $46
	note D_5, 8
	note C_5, 8
	snd_duty25_env $87
	note A#5, 64
	note A_5, 48
	note F_5, 8
	note G_5, 8
	note G_5, 96
	note G_5, 16
	note A_5, 16
	note A#5, 64
	note A_5, 48
	note G_5, 8
	note F_5, 8
	note F_5, 128
	note A#5, 64
	note A_5, 48
	note F_5, 8
	note G_5, 8
	note G_5, 96
	note G_5, 16
	note A_5, 16
	note A#5, 64
	note A_5, 48
	note F_5, 16
	note C_6, 64
	snd_jump Song30_54D4
	snd_end	; never reached

Song30_Ch2:
	snd_duty12_env $81

Song30_55DE:
	snd_length_4
	snd_vol_alt $58
	snd_call_3 Song30_565B
	snd_call_1 Song30_5668
	snd_call_2 Song30_5639
	snd_call_2 Song30_5628
	snd_call_2 Song30_564A
	snd_vol_alt_off
	snd_length_off
	snd_jump_back Song30_55DE
	snd_end	; never reached

Song30_55F5:
	note F_3
	rest
	note G_3
	note F_3
	note A_3
	note G_3
	note G_3
	note A_3
	note C_4
	note G_3
	note A_3
	note C_4
	note G_3
	note A_3
	note A_3
	note G_3
	snd_ret

Song30_5606:
	note F_3
	note A_3
	note A_3
	note F_3
	note A#3
	note A_3
	note A_3
	note A#3
	note D_4
	note A_3
	note A#3
	note D_4
	note A_3
	note A#3
	note A#3
	note A_3
	snd_ret

Song30_5617:
	note F_3
	note A#3
	note A_3
	note F_3
	note C_4
	note A_3
	note A_3
	note C_4
	note D_4
	note A_3
	note C_4
	note D_4
	note A_3
	note C_4
	note C_4
	note A_3
	snd_ret

Song30_5628:
	note G_3
	note C_4
	note C_4
	note G_3
	note D_4
	note C_4
	note C_4
	note D_4
	note E_4
	note C_4
	note D_4
	note E_4
	note C_4
	note D_4
	note D_4
	note C_4
	snd_ret

Song30_5639:
	note G_3
	note D_4
	note A_3
	note G_3
	note A#3
	note A_3
	note G_3
	note A#3
	note D_4
	note G_3
	note A#3
	note D_4
	note A_3
	note A#3
	note A#3
	note A_3
	snd_ret

Song30_564A:
	note D#3
	note D_4
	note F_3
	note D#3
	note G_3
	note F_3
	note F_3
	note G_3
	note A#3
	note F_3
	note G_3
	note A#3
	note F_3
	note G_3
	note G_3
	note F_3
	snd_ret

Song30_565B:
	snd_call_2 Song30_55F5
	snd_call_2 Song30_5606
	snd_call_2 Song30_5617
	snd_call_2 Song30_5628
	snd_ret

Song30_5668:
	snd_call_2 Song30_5639
	snd_call_2 Song30_5628
	snd_call_2 Song30_564A
	snd_call_2 Song30_55F5
	snd_ret

Song30_Ch3:
	snd_duty_env_len $80, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song30_567D:
	snd_call_3 Song30_5714
	snd_call_1 Song30_5721
	snd_call_1 Song30_56DB
	snd_call_1 Song30_56EE
	snd_call_1 Song30_5701
	snd_jump_back Song30_567D
	snd_end	; never reached

Song30_568F:
	note F_2, 24
	note F_2, 8
	note F_2, 16
	note F_2, 8
	note F_2, 32
	note F_2, 8
	note F_2, 16
	note F_2, 8
	note F_2, 8
	snd_ret

Song30_56A2:
	note A#2, 24
	note A#2, 8
	note A#2, 16
	note A#2, 8
	note A#2, 32
	note A#2, 8
	note A#2, 16
	note A#2, 8
	note A#2, 8
	snd_ret

Song30_56B5:
	note D_2, 24
	note D_2, 8
	note D_2, 16
	note D_2, 8
	note D_2, 32
	note D_2, 8
	note D_2, 16
	note D_2, 8
	note D_2, 8
	snd_ret

Song30_56C8:
	note E_2, 24
	note E_2, 8
	note E_2, 16
	note E_2, 8
	note E_2, 32
	note E_2, 8
	note E_2, 16
	note E_2, 8
	note E_2, 8
	snd_ret

Song30_56DB:
	note G_2, 24
	note G_2, 8
	note G_2, 16
	note G_2, 8
	note G_2, 32
	note G_2, 8
	note G_2, 16
	note G_2, 8
	note G_2, 8
	snd_ret

Song30_56EE:
	note C_3, 24
	note C_3, 8
	note C_3, 16
	note C_3, 8
	note C_3, 32
	note C_3, 8
	note C_3, 16
	note C_3, 8
	note C_3, 8
	snd_ret

Song30_5701:
	note D#2, 24
	note D#2, 8
	note D#2, 16
	note D#2, 8
	note D#2, 32
	note D#2, 8
	note D#2, 16
	note D#2, 8
	note D#2, 8
	snd_ret

Song30_5714:
	snd_call_1 Song30_568F
	snd_call_1 Song30_56A2
	snd_call_1 Song30_56B5
	snd_call_1 Song30_56C8
	snd_ret

Song30_5721:
	snd_call_1 Song30_56DB
	snd_call_1 Song30_56EE
	snd_call_1 Song30_5701
	snd_call_1 Song30_568F
	snd_ret

Song30_Ch4:
	snd_call 12, Song30_5739
	snd_call 7, Song30_575D
	snd_jump_back Song30_Ch4
	snd_end	; never reached

Song30_5739:
	snd_env $82
	note B_5, 8
	snd_env $51
	snd_length_8
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_env $82
	note NOISE_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	note NOISE_2, 4
	note NOISE_2, 8
	snd_length_4
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_8
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_ret

Song30_575D:
	snd_env $82
	note B_5, 8
	snd_env $51
	snd_length_8
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_env $82
	note NOISE_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	note NOISE_2, 4
	note NOISE_2, 8
	snd_length_4
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_length_8
	snd_env $82
	note NOISE_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_ret

Song27_Ch1:
	rest 4

Song27_5788:
	snd_duty25_env $71
	rest 128
	rest 128
	rest 128
	snd_vol_alt $47
	snd_length_4
	snd_call_2 Song27_57DA
	snd_length_off
	snd_vol_alt_off
	snd_duty12_env $86
	note F_4, 24
	note E_4, 8
	note F_4, 24
	note G_4, 4
	note A_4, 4
	note A#4, 16
	note A_4, 8
	note G_4, 8
	note A_4, 8
	note F_4, 8
	note D_4, 16
	snd_duty25_env $50
	note D_4, 32
	note D_4, 32
	note E_4, 64
	snd_duty25_env $53
	snd_call_4 Song27_580B
	snd_call_1 Song27_5824
	snd_transpose_add 12
	snd_call_1 Song27_5824
	snd_transpose_add -12
	rest 64
	snd_duty25_env $71
	snd_call_1 Song27_584D
	note F_4, 64
	snd_call_1 Song27_584D
	snd_call 12, Song27_5866
	snd_jump_back Song27_5788
	snd_end	; never reached

Song27_57DA:
	snd_call_3 Song27_57E7
	snd_call_1 Song27_57F0
	snd_call_3 Song27_57F9
	snd_call_1 Song27_5802
	snd_ret

Song27_57E7:
	note F_5
	note F_5
	note E_5
	note E_5
	note D_5
	note D_5
	note A_4
	note A_4
	snd_ret

Song27_57F0:
	note B_4
	note B_4
	note E_5
	note E_5
	note F#5
	note F#5
	note G#5
	note G#5
	snd_ret

Song27_57F9:
	note A#5
	note A#5
	note A_5
	note A_5
	note G_5
	note G_5
	note D_5
	note D_5
	snd_ret

Song27_5802:
	note E_5
	note E_5
	note A_5
	note A_5
	note B_5
	note B_5
	note C#6
	note C#6
	snd_ret

Song27_580B:
	note D_5, 8
	note A#4, 8
	note D_5, 16
	note D#5, 8
	note A#4, 8
	note D#5, 16
	note D_5, 8
	note A#4, 8
	note D_5, 16
	snd_length_8
	note D_5
	note C_5
	note A_4
	note F_4
	snd_length_off
	snd_ret

Song27_5824:
	snd_duty50_env $87
	rest 8
	note A#3, 16
	note A_3, 8
	note G_3, 24
	note A_3, 4
	note A#3, 4
	note D_4, 24
	note C_4, 8
	note A_3, 32
	rest 8
	note A#3, 16
	note A_3, 8
	note G_3, 24
	note A_3, 4
	note G_3, 4
	note A#3, 24
	note C_4, 4
	note A#3, 4
	note A_3, 32
	snd_ret

Song27_584D:
	note F_4, 8
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 8
	note F_4, 4
	note F_4, 4
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note F_4, 4
	snd_ret

Song27_5866:
	note A#4, 8
	note A#4, 4
	note A#4, 4
	note A#4, 8
	note A#4, 8
	note A#4, 4
	note A#4, 4
	note A#4, 8
	note A#4, 8
	note A#4, 4
	note A#4, 4
	snd_ret

Song27_Ch2:
	snd_duty25_env $63
	rest 4
	snd_length_8
	snd_call_1 Song27_5942
	snd_call_2 Song27_5946
	snd_length_off
	snd_duty50_env $83
	rest 8
	note D_4, 16
	note C_4, 8
	note D_4, 4
	note D_4, 4
	note D_4, 8
	snd_duty25_env $63
	snd_length_8
	snd_call_3 Song27_593C
	note E_4
	snd_length_off
	snd_duty50_env $83
	note E_4, 4
	note E_4, 4
	note E_4, 16
	rest 8
	note G_4, 16
	note F_4, 8
	note G_4, 4
	note G_4, 4
	note G_4, 8
	snd_duty25_env $63
	snd_length_8
	snd_call_3 Song27_593F
	note E_4
	snd_length_off
	snd_duty50_env $83
	note A_4, 4
	note A_4, 4
	note A_4, 16
	snd_duty25_env $63
	snd_length_8
	snd_call_4 Song27_593C
	note G_4
	note D_4
	note G_4
	note D_4
	snd_call_2 Song27_593C
	snd_length_off
	snd_duty50_env $50
	note A#4, 32
	note A_4, 32
	note B_4, 64
	snd_duty25_env $53
	snd_call_4 Song27_5955
	snd_duty25_env $63
	snd_call_2 Song27_596E
	snd_duty50_env $81
	snd_vol_alt $58
	snd_length_4
	snd_call_16 Song27_599D
	snd_length_off
	snd_vol_alt_off
	snd_duty12_env $70
	rest 16
	note G_3, 12
	note A_3, 4
	note A#3, 8
	note D_4, 24
	rest 16
	note G_3, 12
	note A_3, 4
	note A#3, 32
	rest 16
	note G_3, 12
	note A_3, 4
	snd_length_8
	note A#3
	note D_4
	note C_4
	note A#3
	snd_length_off
	note C_4, 64
	rest 16
	note G_3, 12
	note A_3, 4
	note A#3, 8
	note D_4, 16
	note G_3, 8
	note D#4, 16
	note D_4, 12
	note C_4, 4
	note D_4, 24
	note C_4, 4
	note D_4, 4
	note D#4, 16
	note D_4, 12
	note C_4, 4
	note D_4, 16
	note A#3, 16
	note A#3, 24
	note C_4, 4
	note D_4, 4
	note C_4, 28
	snd_jump_back Song27_Ch2
	snd_end	; never reached

Song27_593C:
	note F_4
	note D_4
	snd_ret

Song27_593F:
	note D_4
	note A#3
	snd_ret

Song27_5942:
	snd_call_8 Song27_593C
	snd_ret

Song27_5946:
	snd_call_6 Song27_593C
	note E_4
	note B_3
	note E_4
	note B_3
	snd_call_6 Song27_593F
	note E_4
	note C#4
	note E_4
	note C#4
	snd_ret

Song27_5955:
	note A#4, 8
	note G_4, 8
	note A#4, 16
	note C_5, 8
	note G_4, 8
	note C_5, 16
	note A#4, 8
	note G_4, 8
	note A#4, 16
	snd_length_8
	note A#4
	note A_4
	note F_4
	note D_4
	snd_length_off
	snd_ret

Song27_596E:
	snd_length_8
	rest
	note D_4
	note G_4
	note A#4
	note D_5
	snd_duty12_env $53
	note D_4
	note G_4
	note A#4
	note A_4
	snd_duty25_env $53
	note D_4
	note F#4
	note A_4
	note D_5
	snd_duty12_env $53
	note D_4
	note G_4
	note A_4
	note A#4
	snd_duty25_env $53
	note D#4
	note G_4
	note A#4
	note D#5
	snd_duty12_env $53
	note D#4
	note G_4
	note A_4
	note A#4
	snd_duty25_env $53
	note D_4
	note G_4
	note A#4
	note A_4
	note F#4
	snd_length_off
	note D_4, 16
	snd_ret

Song27_599D:
	note A_3
	note A_3
	note A#3
	note A#3
	note D_4
	note D_4
	note F_4
	note F_4
	snd_ret

Song27_Ch3:
	snd_transpose_12
	snd_vol_4
	rest 4

Song27_59AA:
	snd_duty_env_len $40, $40, $40
	snd_wave $20	; wave 2
	rest 64
	note A#2, 24
	note A_2, 8
	note F_2, 8
	note E_2, 24
	snd_call_3 Song27_5A05
	note D_3, 16
	note C_3, 16
	note A#2, 16
	note A_2, 16
	note G_2, 16
	note F_2, 8
	note E_2, 8
	snd_duty_env_len $40, $40, $80
	note D_2, 32
	note G_2, 32
	note F_2, 32
	note G#2, 64
	snd_wave $60	; wave 6
	note G_2, 32
	note D#3, 32
	note D_3, 64
	note A#2, 32
	note C_3, 32
	note D_3, 64
	note G_2, 32
	note D#2, 32
	note D_2, 64
	note C_2, 32
	note C#2, 32
	note D_2, 64
	snd_length 64
	note G_2
	note F#2
	note D#2
	note D_2
	note G_2
	note F#2
	note D#2
	snd_length_off
	note D_2, 32
	note F#2, 32
	snd_call_4 Song27_5A32
	snd_jump_back Song27_59AA
	snd_end	; never reached

Song27_5A05:
	note D_2, 24
	note E_2, 8
	note F_2, 4
	note E_2, 4
	note F_2, 8
	rest 24
	note G_2, 4
	note A_2, 4
	note A#2, 8
	note A_2, 8
	note G#2, 32
	note G_2, 24
	note A_2, 8
	note A#2, 4
	note A_2, 4
	note A#2, 8
	rest 24
	note C_3, 4
	note D_3, 4
	note D#3, 8
	note D_3, 8
	note C#3, 32
	snd_ret

Song27_5A32:
	note G_2, 48
	note A_2, 16
	note A#2, 64
	note D#2, 48
	note G_2, 16
	note F_2, 64
	snd_ret

Song27_Ch4:
	snd_env $81

Song27_5A41:
	snd_call 9, Song27_5A5D
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 64
	snd_length 128
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	snd_length_off
	rest 60
	snd_call_8 Song27_5A5D
	snd_jump_back Song27_5A41
	snd_end	; never reached

Song27_5A5D:
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 12
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 12
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 16
	snd_length_2
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 8
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 8
	note NOISE_5, 28
	snd_ret

Song26_Ch1:
	rest 64

Song26_5A88:
	snd_duty50_env $77
	snd_length 12
	note A_3
	note F_3
	note A_3
	note F_3
	snd_length_off
	note A_3, 8
	note F_3, 8
	note G_3, 12
	note F_3, 12
	note D_3, 40
	snd_length 12
	note A#3
	note G_3
	note A#3
	note G_3
	snd_length_off
	note A_3, 8
	note A#3, 8
	note C_4, 12
	note A#3, 12
	note A_3, 24
	note A#3, 8
	note A_3, 8
	snd_length 12
	note C_4
	note A_3
	note C_4
	note A_3
	snd_length_off
	note A#3, 8
	note C_4, 8
	note D_4, 12
	note E_4, 12
	note F_4, 40
	note A_3, 12
	note F_3, 12
	note E_3, 24
	note F_3, 8
	note G_3, 8
	snd_length 12
	note F_3
	note E_3
	note F_3
	note E_3
	snd_length_off
	note F_3, 16
	rest 112
	snd_duty50_env $72
	snd_call_1 Song26_5B4B
	snd_length_2
	snd_call 5, Song26_5B33
	snd_length_off
	rest 16
	snd_call_1 Song26_5B52
	snd_length_2
	snd_call 5, Song26_5B36
	snd_length_off
	rest 16
	snd_call_1 Song26_5B4B
	snd_length_2
	snd_call 5, Song26_5B39
	snd_length_off
	rest 16
	snd_call_1 Song26_5B4B
	snd_length_2
	snd_call 5, Song26_5B3C
	snd_length_off
	rest 16
	snd_call_1 Song26_5B59
	snd_length_2
	snd_call 5, Song26_5B3F
	snd_length_off
	rest 16
	snd_call_1 Song26_5B59
	snd_length_2
	snd_call 5, Song26_5B42
	snd_length_off
	rest 16
	snd_call_1 Song26_5B4B
	snd_length_2
	snd_call 5, Song26_5B45
	snd_length_off
	rest 16
	snd_call_1 Song26_5B52
	snd_length_2
	snd_call 5, Song26_5B48
	snd_length_off
	rest 32
	snd_jump_back Song26_5A88
	snd_end	; never reached

Song26_5B33:
	note A_4
	note C_5
	snd_ret

Song26_5B36:
	note F_4
	note D_4
	snd_ret

Song26_5B39:
	note A#4
	note G_4
	snd_ret

Song26_5B3C:
	note C_5
	note E_4
	snd_ret

Song26_5B3F:
	note C_5
	note A_4
	snd_ret

Song26_5B42:
	note D_5
	note F_4
	snd_ret

Song26_5B45:
	note A_4
	note F_4
	snd_ret

Song26_5B48:
	note F_4
	note C_4
	snd_ret

Song26_5B4B:
	note A#4, 8
	note A#4, 8
	note A#4, 12
	snd_ret

Song26_5B52:
	note G_4, 8
	note G_4, 8
	note G_4, 12
	snd_ret

Song26_5B59:
	note C_5, 8
	note C_5, 8
	note C_5, 12
	snd_ret

Song26_Ch2:
	snd_duty50_env $72
	rest 64

Song26_5B64:
	snd_length 128
	rest
	rest
	rest
	rest
	snd_length_off
	rest 64
	rest 48
	snd_call_1 Song26_5B99
	note D_4, 8
	note D_4, 8
	note D_4, 8
	rest 40
	snd_call_1 Song26_5B99
	snd_call_1 Song26_5BA2
	snd_call_1 Song26_5BA2
	note A_4, 8
	note A_4, 8
	note A_4, 8
	rest 40
	snd_call_1 Song26_5B99
	note E_4, 8
	note E_4, 8
	note E_4, 8
	rest 56
	snd_jump_back Song26_5B64
	snd_end	; never reached

Song26_5B99:
	note F_4, 8
	note F_4, 8
	note F_4, 8
	rest 40
	snd_ret

Song26_5BA2:
	note G_4, 8
	note G_4, 8
	note G_4, 8
	rest 40
	snd_ret

Song26_Ch3:
	snd_duty_env_len $D0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	note F_2, 12
	note F_2, 4
	note C_3, 12
	note F_2, 8
	note F_2, 8
	note E_2, 4
	note F_2, 8
	note G_2, 8

Song26_5BC3:
	snd_call_1 Song26_5BCE
	rest 128
	snd_call_1 Song26_5BCE
	snd_jump_back Song26_5BC3
	snd_end	; never reached

Song26_5BCE:
	note F_2, 12
	note C_3, 4
	note C_3, 12
	note F_2, 8
	note F_2, 8
	note C_3, 4
	note C_3, 8
	note F_2, 8
	note A#2, 12
	note F_2, 4
	note F_2, 12
	note A#2, 8
	note A#2, 8
	note F_2, 4
	note F_2, 8
	note F_2, 8
	note G_2, 12
	note D_3, 4
	note D_3, 12
	note G_2, 8
	note G_2, 8
	note D_3, 4
	note D_3, 8
	note G_2, 8
	note C_3, 12
	note G_2, 4
	note G_2, 12
	note C_3, 8
	note C_3, 8
	note G_2, 4
	note C_3, 8
	note A#2, 8
	note A_2, 12
	note E_2, 4
	note E_2, 12
	note A_2, 8
	note A_2, 8
	note E_2, 4
	note E_2, 8
	note A_2, 8
	note A#2, 12
	note F_2, 4
	note F_2, 12
	note A#2, 8
	note A#2, 8
	note F_2, 4
	note F_2, 8
	note F_2, 8
	note F_2, 12
	note C_3, 4
	note C_3, 12
	note C_3, 8
	note C_3, 8
	note F_2, 4
	note C_3, 8
	note C_3, 8
	note F_2, 12
	note C_3, 4
	note C_3, 12
	note F_2, 8
	note F_2, 8
	note E_2, 4
	note F_2, 8
	note G_2, 8
	snd_ret

Song26_Ch4:
	snd_env $82
	note B_5, 12
	note B_5, 4
	note NOISE_5, 12
	note B_5, 8
	note B_5, 8
	note B_5, 4
	note NOISE_5, 16

Song26_5C5F:
	snd_length_4
	snd_call 18, Song26_5C68
	snd_length_off
	snd_jump_back Song26_5C5F
	snd_end	; never reached

Song26_5C68:
	snd_env $82
	note B_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	snd_env $82
	note B_5
	note NOISE_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	snd_env $82
	note B_5
	snd_env $51
	note NOISE_2
	snd_env $82
	note B_5
	snd_env $51
	note NOISE_2
	snd_env $82
	note B_5
	note NOISE_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_ret

Song24_Ch1:
	snd_duty50_env $57
	snd_call_4 Song24_5D2A
	snd_duty12_env $50
	snd_slide 2, 100, 20, 0, 0
	note C_2, 48
	snd_slide_alt 2, 100, -20, 0, 0
	note C_3, 80
	snd_slide 2, 100, 20, 0, 0
	note G_2, 48
	snd_slide_alt 2, 100, -20, 0, 0
	note G_3, 80
	snd_slide 2, 100, 20, 0, 0
	note B_2, 48
	snd_slide_alt 2, 100, -20, 0, 0
	note B_3, 80
	snd_slide 2, 100, 20, 0, 0
	note E_3, 48
	snd_slide_alt 2, 100, -20, 0, 0
	note E_4, 80
	snd_duty25_env $74
	snd_call_4 Song24_5D18
	snd_duty12_env $50
	snd_call_2 Song24_5D1E
	snd_call_1 Song24_5D4D
	snd_duty12_env $50
	snd_call_1 Song24_5D1E
	rest 128
	rest 128
	snd_call_2 Song24_5D4D
	snd_duty12_env $72
	snd_call_4 Song24_5D78
	rest 64
	snd_call_2 Song24_5D24
	snd_call_1 Song24_5DA5
	rest 8
	snd_duty12_env $73
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $53
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 4
	snd_duty12_env $72
	snd_call_1 Song24_5DA5
	snd_jump_back Song24_Ch1
	snd_end	; never reached

Song24_5D18:
	snd_call_1 Song24_5D31
	rest 64
	snd_ret

Song24_5D1E:
	snd_call_1 Song24_5D3C
	rest 96
	snd_ret

Song24_5D24:
	snd_call_1 Song24_5DA5
	rest 64
	snd_ret

Song24_5D2A:
	note F_4, 64
	note F_4, 32
	note E_4, 32
	snd_ret

Song24_5D31:
	note G_3, 16
	note G_3, 16
	note G_3, 8
	note F_3, 8
	note A#3, 16
	snd_ret

Song24_5D3C:
	snd_slide_alt 1, 60, -20, 0, 0
	note G_5, 16
	snd_slide_alt 1, 60, -20, 0, 0
	note F_5, 16
	snd_ret

Song24_5D4D:
	rest 8
	snd_duty12_env $73
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $53
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $43
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $33
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 4
	snd_ret

Song24_5D78:
	note D_4, 8
	rest 8
	snd_vol_alt $57
	snd_length_6
	note A_4
	note D_4
	note F_4
	note A_4
	snd_length_off
	note D_4, 8
	note F_4, 8
	note G_4, 4
	note D_4, 4
	note C_4, 8
	note G_4, 8
	note F_4, 6
	note C_4, 6
	note F_4, 4
	note F_4, 4
	note F_4, 2
	note F_4, 2
	snd_length_4
	note D_4
	note F_4
	note F_4
	note D_4
	note G_4
	note F_4
	snd_length_off
	snd_ret

Song24_5DA5:
	snd_vol_alt $57
	note C_4, 8
	rest 8
	note F_4, 6
	note C_4, 6
	note F_4, 4
	note F_4, 4
	note F_4, 2
	note F_4, 2
	snd_length_4
	note D_4
	note F_4
	note F_4
	note D_4
	note G_4
	note F_4
	snd_length_off
	snd_ret

Song24_Ch2:
	snd_duty50_env $57
	snd_call_4 Song24_5E14
	snd_length_4
	snd_call 40, Song24_5E1B
	snd_length_off
	rest 128
	rest 8
	snd_duty12_env $73
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $53
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $43
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 12
	snd_duty12_env $33
	note G_4, 8
	note G_5, 8
	note G_4, 4
	note G_5, 4
	snd_duty25_env $74
	note G_2, 16
	note G_2, 16
	note G_2, 8
	note F_2, 8
	note A#2, 16
	rest 64
	note G_2, 16
	note G_2, 16
	note G_2, 8
	note F_2, 8
	note A#2, 16
	rest 64
	snd_jump_back Song24_Ch2
	snd_end	; never reached

Song24_5E14:
	note A#3, 64
	note A#3, 32
	note C_4, 32
	snd_ret

Song24_5E1B:
	snd_duty12_env $61
	note G_3
	note G_3
	note G_3
	note G_3
	snd_duty50_env $61
	note G_3
	note G_3
	note G_3
	note G_3
	snd_duty25_env $61
	note G_3
	note G_3
	note G_3
	note G_3
	snd_duty50_env $61
	note G_3
	note G_3
	note G_3
	note G_3
	snd_ret

Song24_Ch3:
	snd_duty_env_len $D0, $40, $40
	snd_transpose_12
	snd_vol_4
	snd_length_8
	snd_call_4 Song24_5E59
	snd_length_off
	snd_length 128
	rest
	rest
	rest
	rest
	snd_length_off
	snd_duty_env_len $A0, $40, $40
	snd_wave $60	; wave 6
	snd_call_8 Song24_5E8A
	snd_length 128
	rest
	rest
	rest
	rest
	snd_length_off
	snd_jump_back Song24_Ch3
	snd_end	; never reached

Song24_5E59:
	snd_wave $20	; wave 2
	note G_2
	snd_wave $60	; wave 6
	note G_2
	snd_wave $80	; wave 8
	note G_2
	snd_wave $10	; wave 1
	note G_2
	snd_wave $20	; wave 2
	note G_2
	snd_wave $80	; wave 8
	note G_2
	snd_wave $60	; wave 6
	note G_2
	snd_wave $10	; wave 1
	note G_2
	snd_wave $80	; wave 8
	note G_2
	snd_wave $20	; wave 2
	note G_2
	snd_wave $60	; wave 6
	note G_2
	snd_wave $10	; wave 1
	note G_2
	snd_wave $20	; wave 2
	note G_2
	snd_wave $80	; wave 8
	note G_2
	snd_wave $10	; wave 1
	note G_2
	snd_wave $60	; wave 6
	note G_2
	snd_ret

Song24_5E8A:
	snd_length_8
	note G_2
	note G_3
	note G_2
	note G_3
	note G_2
	note F_2
	snd_length_off
	note A#2, 16
	snd_length_8
	note A#2
	note A#3
	note A#2
	note A#3
	note C_2
	note C_3
	note C_2
	note D_2
	snd_length_8
	note G_2
	note G_3
	note G_2
	note G_3
	note G_2
	note F_2
	snd_length_off
	note A#2, 16
	snd_length_8
	note A#2
	note A#3
	note A#2
	note A#3
	note F_2
	note F_3
	note C_3
	note A#2
	snd_length_off
	snd_ret

Song24_Ch4:
	rest 128
	rest 128
	snd_length 16
	snd_call_4 Song24_5F04
	snd_length_off
	snd_call 29, Song24_5F0B
	snd_env $81
	note B_5, 4
	snd_env $32
	note NOISE_2, 4
	snd_env $36
	note NOISE_2, 4
	snd_env $81
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_call_16 Song24_5F18
	snd_length 16
	snd_call_8 Song24_5F04
	snd_length_off
	snd_call 29, Song24_5F0B
	snd_env $81
	note B_5, 4
	snd_env $32
	note NOISE_2, 4
	snd_env $36
	note NOISE_2, 4
	snd_env $81
	note B_5, 4
	snd_length_8
	note B_5
	note B_5
	note B_5
	note B_5
	snd_length_off
	snd_call 32, Song24_5F18
	snd_jump_back Song24_Ch4
	snd_end	; never reached

Song24_5F04:
	snd_env $82
	note B_5
	note B_5
	note B_5
	note B_5
	snd_ret

Song24_5F0B:
	snd_env $81
	note B_5, 4
	snd_env $32
	note NOISE_2, 4
	snd_env $36
	note NOISE_2, 8
	snd_ret

Song24_5F18:
	snd_env $81
	note B_5, 4
	snd_env $32
	note NOISE_2, 4
	snd_env $36
	note NOISE_2, 8
	snd_env $81
	note NOISE_5, 4
	snd_env $32
	note NOISE_2, 4
	snd_env $36
	note NOISE_2, 8
	snd_ret

Song22_Ch1:
	snd_length_4
	snd_duty50_env $77
	note F_5
	note A_5
	note C_6
	snd_duty50_env $57
	note F_5
	note A_5
	note C_6
	snd_duty50_env $47
	note F_5
	note A_5
	note C_6
	snd_duty50_env $37
	note F_5
	note A_5
	note C_6
	snd_duty50_env $27
	note F_5
	note A_5
	note C_6
	note F_5
	snd_duty50_env $77
	note D_5
	note G_5
	note B_5
	snd_duty50_env $57
	note D_5
	note G_5
	note B_5
	snd_duty50_env $47
	note D_5
	note G_5
	note B_5
	snd_duty50_env $37
	note D_5
	note G_5
	note B_5
	snd_duty50_env $27
	note D_5
	note G_5
	note B_5
	note D_5
	snd_duty50_env $77
	note E_5
	note G_5
	note B_5
	snd_duty50_env $57
	note E_5
	note G_5
	note B_5
	snd_duty50_env $47
	note E_5
	note G_5
	note B_5
	snd_duty50_env $37
	note E_5
	note G_5
	note B_5
	snd_duty50_env $27
	note E_5
	note G_5
	note B_5
	note E_5
	snd_duty50_env $77
	note E_5
	note A_5
	note C_6
	snd_duty50_env $47
	note E_5
	note A_5
	note C_6
	snd_duty50_env $37
	note E_5
	note A_5
	snd_duty50_env $77
	note D_5
	note G_5
	note B_5
	snd_duty50_env $47
	note D_5
	note G_5
	note B_5
	snd_duty50_env $37
	note D_5
	note G_5
	snd_length_off
	snd_duty25_env $74
	rest 40
	snd_length_8
	snd_call_1 Song22_60F6
	snd_duty25_env $45
	snd_call_1 Song22_60F6
	snd_length_off
	rest 64
	snd_duty25_env $74
	snd_length_8
	note G_5
	note A_5
	note E_5
	note E_5
	snd_length_off
	rest 96
	snd_duty50_env $74
	snd_length_8
	snd_call_1 Song22_60FB
	snd_duty50_env $45
	snd_call_1 Song22_60FB
	snd_length_off
	rest 48
	snd_duty25_env $74
	snd_length_8
	note C_6
	note B_5
	note G_5
	note E_5
	note A_5
	note A_5
	snd_length_off
	rest 112
	snd_duty50_env $67
	snd_slide 3, 5, 8, 0, 1
	note D_5, 4
	note E_5, 4
	note D_5, 56
	snd_duty50_env $64
	snd_slide 3, 5, 8, 0, 1
	note F_5, 4
	note G_5, 4
	snd_duty50_env $67
	note G_5, 32
	note G_5, 12
	note F_5, 12
	note E_5, 8
	note D_5, 24
	note E_5, 4
	note D_5, 4
	note C_5, 12
	note B_4, 12
	note C_5, 8
	snd_slide 3, 5, 8, 0, 1
	note G_5, 4
	note A_5, 36
	snd_call_1 Song22_6100
	snd_duty12_env $57
	snd_call_1 Song22_6100
	rest 16
	snd_duty50_env $64
	snd_slide 3, 5, 8, 0, 1
	note F_5, 4
	note G_5, 4
	snd_duty50_env $67
	note G_5, 32
	note G_5, 12
	note A_5, 12
	note B_5, 8
	note B_5, 16
	note C_6, 8
	note B_5, 16
	note G_5, 16
	note E_5, 8
	note A_5, 32
	snd_duty12_env $67
	note C_5, 12
	note D_5, 12
	note E_5, 8
	note G_5, 24
	snd_duty50_env $67
	note C_5, 8
	note B_4, 12
	note C_5, 12
	note E_5, 8
	note A_5, 24
	snd_duty12_env $67
	note C_5, 8
	note A_4, 12
	note C_5, 12
	note D_5, 8
	note E_5, 16
	note F_5, 8
	note E_5, 16
	note D_5, 16
	note C_5, 8
	note E_5, 16
	snd_length 128
	rest
	rest
	rest
	rest
	snd_length_off
	rest 16
	snd_duty25_env $87
	note D_5, 8
	note E_5, 8
	note D_5, 8
	note C_5, 4
	note D_5, 12
	snd_duty25_env $57
	snd_call_1 Song22_610F
	snd_duty25_env $47
	snd_call_1 Song22_610F
	snd_duty25_env $37
	note E_5, 8
	note D_5, 8
	note C_5, 4
	note D_5, 4
	snd_duty25_env $87
	snd_length_8
	note D_5
	note E_5
	note G_5
	note E_5
	snd_length_off
	note D_5, 24
	note E_5, 4
	note D_5, 4
	note C_5, 16
	note B_4, 8
	note C_5, 8
	note A_5, 40
	note A_5, 16
	note E_5, 8
	note D_5, 40
	note G_4, 8
	note G_4, 8
	note G_5, 8
	note G_5, 32
	note G_5, 12
	note A_5, 12
	note B_5, 8
	note B_5, 16
	note C_6, 8
	note B_5, 16
	note G_5, 8
	note E_5, 8
	note A_5, 40
	snd_call_1 Song22_6140
	snd_duty12_env $87
	note C_5, 8
	note A_4, 12
	note B_4, 12
	note C_5, 8
	note E_5, 16
	note F_5, 8
	note E_5, 16
	note D_5, 16
	note C_5, 8
	note E_5, 32
	snd_call_1 Song22_6140
	snd_duty12_env $87
	note C_5, 8
	note A_4, 12
	note B_4, 12
	note C_5, 8
	note E_5, 16
	note F_5, 8
	note E_5, 16
	note D_5, 16
	note C_5, 8
	snd_jump Song22_Ch1
	snd_end	; never reached

Song22_60F6:
	note B_4
	note C_5
	note G_5
	note G_5
	snd_ret

Song22_60FB:
	note B_5
	note C_6
	note G_6
	note G_6
	snd_ret

Song22_6100:
	snd_slide 3, 5, 8, 0, 1
	note G_5, 4
	note A_5, 12
	note E_5, 8
	note D_5, 8
	snd_ret

Song22_610F:
	note E_5, 8
	note D_5, 8
	note C_5, 4
	note D_5, 12
	snd_ret

Song22_6118:
	snd_duty12_env $87
	note C_5, 12
	note D_5, 12
	note E_5, 8
	snd_slide 3, 5, 8, 0, 1
	note F_5, 4
	note G_5, 20
	snd_ret

Song22_612B:
	snd_duty50_env $87
	note C_5, 8
	note B_4, 12
	note C_5, 12
	note E_5, 8
	snd_slide 3, 5, 8, 0, 1
	note G_5, 4
	note A_5, 20
	snd_ret

Song22_6140:
	snd_call_1 Song22_6118
	snd_call_1 Song22_612B
	snd_ret

Song22_Ch2:
	snd_duty50_env $63

Song22_6149:
	snd_call 48, Song22_6150
	snd_jump_back Song22_6149
	snd_end	; never reached

Song22_6150:
	rest 8
	note B_4, 8
	note C_5, 12
	note B_4, 12
	note C_5, 8
	note G_4, 16
	snd_ret

Song22_Ch3:
	snd_duty_env_len $E0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song22_6165:
	snd_length_4
	snd_call_3 Song22_617C
	snd_call_2 Song22_618C
	snd_call_1 Song22_619C
	snd_call_1 Song22_61A9
	snd_call_2 Song22_617C
	snd_call_2 Song22_619C
	snd_length_off
	snd_jump_back Song22_6165
	snd_end	; never reached

Song22_617C:
	snd_call_4 Song22_61B6
	snd_call_4 Song22_61BB
	snd_call_4 Song22_61C0
	snd_call_2 Song22_61C5
	snd_call_2 Song22_61CA
	snd_ret

Song22_618C:
	snd_call_4 Song22_61B6
	snd_call_4 Song22_61BB
	snd_call_4 Song22_61C0
	snd_call_2 Song22_61C5
	snd_call_2 Song22_61CA
	snd_ret

Song22_619C:
	snd_call_4 Song22_61CF
	snd_call_4 Song22_61C0
	snd_call_4 Song22_61B6
	snd_call_4 Song22_61CA
	snd_ret

Song22_61A9:
	snd_call_8 Song22_61C5
	snd_call_8 Song22_61D4
	snd_call_8 Song22_61C5
	snd_call_8 Song22_61D4
	snd_ret

Song22_61B6:
	note F_2
	note F_2
	note F_2
	note F_2
	snd_ret

Song22_61BB:
	note B_2
	note B_2
	note B_2
	note B_2
	snd_ret

Song22_61C0:
	note E_2
	note E_2
	note E_2
	note E_2
	snd_ret

Song22_61C5:
	note A_2
	note A_2
	note A_2
	note A_2
	snd_ret

Song22_61CA:
	note G_2
	note G_2
	note G_2
	note G_2
	snd_ret

Song22_61CF:
	note D_2
	note D_2
	note D_2
	note D_2
	snd_ret

Song22_61D4:
	note C_2
	note C_2
	note C_2
	note C_2
	snd_ret

Song22_Ch4:
	snd_length 128
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	snd_length_off
	snd_call 20, Song22_61F2
	snd_call_16 Song22_6217
	snd_jump_back Song22_Ch4
	snd_end	; never reached

Song22_61F2:
	snd_env $82
	note B_5, 4
	snd_env $52
	note NOISE_2, 4
	note NOISE_2, 8
	snd_env $82
	note NOISE_5, 4
	snd_env $52
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $82
	note B_5, 8
	note B_5, 4
	note B_5, 8
	note NOISE_5, 4
	snd_env $52
	note NOISE_2, 4
	note NOISE_2, 8
	snd_ret

Song22_6217:
	snd_env $52
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 8
	snd_ret

Song21_Ch1:
	snd_duty25_env $77
	note F_4, 4
	note D_4, 5
	note F_4, 3
	note G_4, 5
	note G#4, 3
	note A_4, 5
	note C_5, 3
	note D_5, 5
	note F_5, 12
	note D#5, 16
	snd_end

Song21_Ch2:
	snd_duty12_env $65
	rest 4
	note D_4, 5
	note C_4, 3
	note A#3, 5
	note A_3, 3
	note G_3, 5
	note F_3, 3
	note G_3, 5
	note A_3, 12
	note A_3, 16
	snd_end

Song21_Ch3:
	snd_duty_env_len $99, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 4
	note A#2, 8
	note A#2, 8
	note C_3, 8
	note C_3, 5
	note F_2, 12
	note F_2, 16
	snd_end

Song21_Ch4:
	snd_env $72
	rest 4
	note B_5, 8
	note NOISE_5, 8
	note B_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 12
	note B_5, 16
	snd_end

Song20_Ch1:
	snd_duty25_env $77
	note D#5, 2
	note E_5, 2
	note F_5, 4
	note E_5, 4
	note D#5, 4
	note C#5, 8
	note C_5, 4
	note A#4, 8
	note G#4, 16
	snd_end

Song20_Ch2:
	snd_duty50_env $77
	note C_4, 2
	note C#4, 2
	note D_4, 4
	note C#4, 4
	note C_4, 4
	note A#3, 8
	note G#3, 4
	note G_3, 8
	note C_3, 16
	snd_end

Song20_Ch3:
	snd_duty_env_len $80, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	note D#3, 2
	note E_3, 2
	note F_3, 4
	note E_3, 4
	note D#3, 4
	note C#3, 8
	note C_3, 4
	note A#2, 8
	note F_2, 16
	snd_end

Song20_Ch4:
	snd_env $72
	note B_5, 2
	note B_5, 2
	note B_5, 4
	note B_5, 4
	note B_5, 4
	note B_5, 8
	note B_5, 4
	note B_5, 8
	note B_5, 16
	snd_end

Song18_Ch1:
	snd_duty50_env $74
	note G_4, 4
	note A_4, 4
	note B_4, 4
	note D_5, 8
	note D_5, 4
	note E_5, 3
	note F_5, 3
	note F#5, 2
	note G_5, 16
	note G_5, 16
	snd_end

Song18_Ch2:
	snd_duty50_env $74
	note D_4, 12
	note D_4, 12
	note C_4, 8
	note B_3, 16
	note B_3, 16
	snd_end

Song18_Ch3:
	snd_duty_env_len $C0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	note B_2, 12
	note C_3, 12
	note D_3, 8
	note G_2, 16
	note G_2, 16
	snd_end

Song18_Ch4:
	snd_env $82
	note NOISE_5, 4
	note B_5, 4
	note B_5, 4
	note NOISE_5, 8
	note NOISE_5, 4
	note B_5, 4
	note NOISE_5, 2
	note NOISE_5, 2
	note B_5, 16
	note B_5, 16
	snd_end

Song17_Ch1:
	snd_call_1 Song17_6352
	snd_call_1 Song17_636B
	snd_call_1 Song17_6352
	snd_call_1 Song17_6378
	snd_call_1 Song17_6352
	snd_call_1 Song17_636B
	snd_call_1 Song17_6352
	snd_call_1 Song17_6385
	snd_duty12_env $70
	note C_4, 16
	note G_4, 48
	snd_length 16
	note C_4
	note G#4
	note C_4
	note A_4
	note C_4
	snd_length_off
	note A#4, 48
	snd_length 16
	note C_4
	note B_4
	note C_4
	note C_5
	snd_length_off
	snd_jump_back Song17_Ch1
	snd_end	; never reached

Song17_6352:
	snd_duty12_env $73
	snd_length_4
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	note G_5, 8
	snd_length_4
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	note G_5, 8
	note G_5, 4
	note G_5, 4
	note G_5, 8
	snd_ret

Song17_636B:
	snd_duty50_env $80
	rest 16
	note D_4, 8
	note D#4, 24
	note F_4, 8
	note D#4, 8
	snd_ret

Song17_6378:
	snd_duty50_env $80
	rest 16
	note D_4, 8
	note D#4, 24
	note G#4, 8
	note G_4, 8
	snd_ret

Song17_6385:
	snd_duty50_env $80
	rest 16
	note D_4, 8
	note D#4, 16
	note G_4, 8
	note G#4, 8
	note A#4, 8
	snd_ret

Song17_Ch2:
	snd_duty25_env $73
	snd_call_4 Song17_63A1
	snd_duty25_env $72
	snd_call_4 Song17_63CA
	snd_jump_back Song17_Ch2
	snd_end	; never reached

Song17_63A1:
	rest 16
	snd_length_4
	snd_vol_alt $47
	note D#5
	rest
	note D_5
	note D#5
	note G_5
	note D_5
	note D_5
	note G_5
	note D#5
	note D_5
	note C_5
	note D#5
	snd_length_off
	snd_vol_alt_off
	rest 8
	snd_vol_alt $47
	snd_length_4
	note C_5
	rest
	note D#5
	note C_5
	note D_5
	note D#5
	note G#5
	note D_5
	note D_5
	note G#5
	note D#5
	note D_5
	note F_5
	note D#5
	snd_length_off
	snd_vol_alt_off
	snd_ret

Song17_63CA:
	snd_length_4
	note C_6
	note C_6
	note C_6
	note C_6
	note C_6
	note C_6
	note C_6
	snd_length_off
	note C_6, 12
	note C_6, 4
	note C_6, 4
	note C_6, 16
	snd_ret

Song17_Ch3:
	snd_duty_env_len $C0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song17_63E4:
	snd_call_4 Song17_63ED
	snd_call_4 Song17_641A
	snd_jump_back Song17_63E4
	snd_end	; never reached

Song17_63ED:
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 8
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note G_2, 8
	snd_length_4
	note G#2
	note G#2
	note G#2
	note G#2
	snd_length_off
	note G#2, 8
	snd_length_4
	note G#2
	note G#2
	note G#2
	note G#2
	snd_length_off
	note G#2, 8
	note G#2, 4
	note G#2, 4
	note G#2, 8
	snd_ret

Song17_641A:
	snd_length_4
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	snd_length_off
	note C_2, 12
	note C_2, 4
	note C_2, 4
	note C_2, 16
	snd_ret

Song17_Ch4:
	snd_call_8 Song17_6435
	snd_call_4 Song17_644E
	snd_jump_back Song17_Ch4
	snd_end	; never reached

Song17_6435:
	snd_env $82
	snd_length_4
	note B_5
	note B_5
	note B_5
	note B_5
	snd_length_off
	note NOISE_5, 8
	snd_length_4
	note B_5
	note B_5
	note B_5
	note B_5
	snd_length_off
	note B_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	note B_5, 8
	snd_ret

Song17_644E:
	snd_length_4
	note NOISE_5
	note NOISE_5
	note B_5
	note B_5
	note NOISE_5
	note B_5
	note B_5
	note NOISE_5
	note B_5
	note NOISE_5
	note NOISE_5
	note B_5
	note NOISE_5
	note B_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_ret

Song16_Ch1:
	snd_duty50_env $20
	snd_length 16
	snd_env $20
	note C_5
	snd_env $40
	note C_5
	snd_env $60
	note C_5
	snd_env $80
	note C_5
	snd_env $60
	note C_5
	snd_env $40
	note C_5
	snd_env $20
	note C_5
	snd_env $10
	note C_5
	snd_env $20
	note B_4
	snd_env $40
	note B_4
	snd_env $60
	note B_4
	snd_env $80
	note B_4
	snd_env $60
	note B_4
	snd_env $40
	note B_4
	snd_env $20
	note B_4
	snd_env $10
	note B_4
	snd_env $20
	note E_5
	snd_env $40
	note E_5
	snd_env $60
	note E_5
	snd_env $80
	note E_5
	snd_env $60
	note E_5
	snd_env $40
	note E_5
	snd_env $20
	note E_5
	snd_env $10
	note E_5
	snd_env $20
	note D_5
	snd_env $40
	note D_5
	snd_env $60
	note D_5
	snd_env $80
	note D_5
	snd_env $60
	note D_5
	snd_env $40
	note D_5
	snd_env $20
	note D_5
	snd_env $10
	note D_5
	snd_length_off
	rest 128
	rest 128
	snd_duty25_env $65
	rest 8
	note C_5, 8
	note B_4, 8
	note C_5, 4
	note B_4, 8
	note A_4, 12
	rest 16
	rest 8
	note C_5, 8
	note B_4, 8
	note C_5, 4
	note D_5, 12
	note C_5, 8
	note B_4, 8
	note C_5, 4
	note B_4, 12
	note A_4, 8
	note A_4, 8
	note G_4, 4
	note A_4, 12
	rest 24
	rest 64
	rest 8
	note C_5, 8
	note B_4, 8
	note C_5, 4
	note B_4, 8
	note A_4, 12
	snd_length 16
	rest
	note D_5
	note C_5
	note B_4
	note C_5
	snd_length_off
	note B_4, 8
	note A_4, 8
	note A_4, 8
	note G_4, 4
	note A_4, 12
	rest 24
	snd_length 128
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	snd_length_off
	snd_duty12_env $77
	snd_length_8
	rest
	note E_5
	note F_5
	note G_5
	snd_length_off
	note C_6, 12
	note G_5, 12
	note F_5, 8
	note E_5, 16
	note C_5, 8
	note C_5, 40
	snd_length_8
	rest
	note E_5
	note F_5
	note G_5
	snd_length_off
	note C_6, 12
	note G_5, 12
	note F_5, 8
	note E_5, 16
	note F_5, 8
	note E_5, 16
	note C_5, 24
	snd_length_8
	rest
	note E_5
	note F_5
	note G_5
	snd_length_off
	note C_6, 12
	note C_6, 12
	note D_6, 8
	note D_6, 64
	rest 128
	snd_duty50_env $77
	snd_length_8
	rest
	note E_5
	note F_5
	note G_5
	snd_length_off
	note G_5, 12
	note F_5, 12
	note E_5, 8
	note E_5, 16
	rest 48
	snd_length_8
	rest
	note E_5
	note F_5
	note G_5
	snd_length_off
	note G_5, 12
	note F_5, 12
	note E_5, 8
	note E_5, 16
	note C_5, 8
	note C_5, 24
	rest 16
	snd_length_8
	rest
	note E_5
	note F_5
	note G_5
	snd_length_off
	note G_5, 12
	note F_5, 12
	note E_5, 8
	note D_5, 64
	snd_length_8
	rest
	note D_5
	note D_5
	note E_5
	note F_5
	note E_5
	note D_5
	rest
	snd_length_off
	snd_jump Song16_Ch1
	snd_end	; never reached

Song16_Ch2:
	snd_duty25_env $77
	snd_length 128
	rest
	rest
	rest
	rest
	snd_length_off
	snd_vol_alt $37
	snd_length_4
	snd_call 12, Song16_65D8
	snd_vol_alt_off
	snd_duty12_env $77
	snd_call_2 Song16_65E9
	snd_duty50_env $77
	snd_call_2 Song16_65E9
	snd_length_off
	rest 128
	rest 128
	snd_duty12_env $77
	snd_length_4
	snd_vol_alt $37
	snd_call_2 Song16_661E
	snd_call_4 Song16_662F
	snd_call_2 Song16_6640
	snd_call_2 Song16_661E
	snd_call_4 Song16_662F
	snd_call_2 Song16_6651
	snd_vol_alt_off
	snd_length_off
	snd_jump_back Song16_Ch2
	snd_end	; never reached

Song16_65D8:
	note A_3
	rest
	note E_4
	note A_3
	note D_4
	note E_4
	note G_4
	note D_4
	note D_4
	note G_4
	note E_4
	note D_4
	note B_3
	note E_4
	note C_4
	note B_3
	snd_ret

Song16_65E9:
	snd_env $77
	note E_5
	note C_5
	note A_4
	snd_env $47
	note E_5
	note C_5
	note A_4
	snd_env $37
	note E_5
	note C_5
	note A_4
	snd_env $27
	note E_5
	note C_5
	note A_4
	snd_env $57
	note F_5
	note C_5
	note A_4
	note F_5
	snd_env $87
	note G_5
	note D_5
	note B_4
	snd_env $67
	note G_5
	note D_5
	note B_4
	snd_env $57
	note G_5
	note D_5
	note B_4
	snd_env $37
	note G_5
	note D_5
	note B_4
	snd_env $27
	note G_5
	note D_5
	note B_4
	note G_5
	snd_ret

Song16_661E:
	note E_4
	rest
	note C_4
	note E_4
	note E_4
	note C_4
	note F_4
	note E_4
	note E_4
	note F_4
	note G_3
	note E_4
	note E_4
	note G_3
	note C_4
	note E_4
	snd_ret

Song16_662F:
	note E_4
	rest
	note C_4
	note E_4
	note E_4
	note C_4
	note F_4
	note E_4
	note E_4
	note F_4
	note A_3
	note E_4
	note E_4
	note A_3
	note C_4
	note E_4
	snd_ret

Song16_6640:
	note D_4
	rest
	note B_3
	note D_4
	note D_4
	note B_3
	note D_4
	note E_4
	note D_4
	note E_4
	note G_3
	note D_4
	note D_4
	note G_3
	note B_3
	note D_4
	snd_ret

Song16_6651:
	note D_4
	rest
	note G#3
	note D_4
	note D_4
	note G#3
	note E_4
	note D_4
	note D_4
	note E_4
	note B_3
	note D_4
	note D_4
	note B_3
	note B_3
	note D_4
	snd_ret

Song16_Ch3:
	snd_duty_env_len $C0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song16_666A:
	snd_call_1 Song16_670B
	snd_call_1 Song16_671A
	snd_call_1 Song16_670B
	snd_call_1 Song16_671A
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_674B
	snd_call_1 Song16_6758
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_wave $60	; wave 6
	snd_duty_env_len $B0, $40, $80
	note A_2, 48
	note A_2, 16
	note A_2, 48
	note A_2, 16
	snd_wave $20	; wave 2
	snd_duty_env_len $C0, $40, $80
	snd_call_1 Song16_674B
	snd_call_1 Song16_6769
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_674B
	snd_call_1 Song16_6769
	snd_call_1 Song16_672D
	snd_call_1 Song16_673A
	snd_call_1 Song16_672D
	snd_call_1 Song16_677A
	snd_call_1 Song16_678B
	snd_call_1 Song16_6798
	snd_call_1 Song16_67A9
	snd_call_1 Song16_67B6
	snd_call_1 Song16_67C7
	snd_call_1 Song16_67D4
	snd_call_1 Song16_67E5
	snd_call_1 Song16_67F2
	snd_call_1 Song16_678B
	snd_call_1 Song16_6798
	snd_call_1 Song16_67A9
	snd_call_1 Song16_67B6
	snd_call_1 Song16_67C7
	snd_call_1 Song16_67D4
	snd_call_1 Song16_6803
	snd_call_1 Song16_6810
	snd_jump_back Song16_666A
	snd_end	; never reached

Song16_670B:
	note A_2, 5
	note A_2, 3
	rest 16
	note A_2, 5
	note A_2, 3
	rest 29
	note A_2, 3
	snd_ret

Song16_671A:
	note A_2, 5
	note A_2, 3
	rest 13
	note A_2, 3
	note A_2, 5
	note A_2, 3
	snd_length_8
	rest
	note E_2
	note G_2
	note G#2
	snd_length_off
	snd_ret

Song16_672D:
	note A_2, 5
	note A_2, 3
	rest 16
	note A_2, 5
	note A_2, 3
	rest 32
	snd_ret

Song16_673A:
	note A_2, 5
	note A_2, 3
	rest 16
	note A_2, 5
	note A_2, 3
	snd_length_8
	rest
	note E_2
	note G_2
	note G#2
	snd_length_off
	snd_ret

Song16_674B:
	note F_2, 5
	note F_2, 3
	rest 16
	note F_2, 5
	note F_2, 3
	rest 32
	snd_ret

Song16_6758:
	note D_2, 5
	note D_2, 3
	rest 16
	note D_2, 5
	note D_2, 3
	snd_length_8
	rest
	note E_2
	note G_2
	note G#2
	snd_length_off
	snd_ret

Song16_6769:
	note G_2, 5
	note G_2, 3
	rest 16
	note G_2, 5
	note G_2, 3
	snd_length_8
	rest
	note E_2
	note G_2
	note G#2
	snd_length_off
	snd_ret

Song16_677A:
	note A_2, 5
	note A_2, 3
	rest 16
	note A_2, 5
	note A_2, 3
	snd_length_8
	rest
	note A_2
	note A#2
	note B_2
	snd_length_off
	snd_ret

Song16_678B:
	note C_3, 5
	note C_3, 3
	rest 16
	note C_3, 5
	note C_3, 3
	rest 32
	snd_ret

Song16_6798:
	note C_3, 5
	note C_3, 3
	rest 16
	note C_3, 5
	note C_3, 3
	snd_length_8
	rest
	note A_2
	note G_2
	note F#2
	snd_length_off
	snd_ret

Song16_67A9:
	note F_2, 5
	note F_2, 3
	rest 16
	note F_2, 5
	note F_2, 3
	rest 32
	snd_ret

Song16_67B6:
	note F_2, 5
	note F_2, 3
	rest 16
	note F_2, 5
	note F_2, 3
	snd_length_8
	rest
	note F_2
	note E_2
	note D#2
	snd_length_off
	snd_ret

Song16_67C7:
	note D_2, 5
	note D_2, 3
	rest 16
	note D_2, 5
	note D_2, 3
	rest 32
	snd_ret

Song16_67D4:
	note D_2, 5
	note D_2, 3
	rest 16
	note D_2, 5
	note D_2, 3
	snd_length_8
	rest
	note D_2
	note E_2
	note F_2
	snd_length_off
	snd_ret

Song16_67E5:
	note G_2, 5
	note G_2, 3
	rest 16
	note G_2, 5
	note G_2, 3
	rest 32
	snd_ret

Song16_67F2:
	note G_2, 5
	note G_2, 3
	rest 16
	note G_2, 5
	note G_2, 3
	snd_length_8
	rest
	note G_2
	note G_2
	note G#2
	snd_length_off
	snd_ret

Song16_6803:
	note E_2, 5
	note E_2, 3
	rest 16
	note E_2, 5
	note E_2, 3
	rest 32
	snd_ret

Song16_6810:
	note E_2, 5
	note E_2, 3
	rest 16
	note E_2, 5
	note E_2, 3
	snd_length_8
	rest
	note E_2
	note G_2
	note G#2
	snd_length_off
	snd_ret

Song16_Ch4:
	snd_env $51
	snd_length_8
	snd_call_6 Song16_68C2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	note NOISE_2, 4
	snd_call_1 Song16_690D
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	rest 128
	rest 92
	snd_call_1 Song16_690D
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_env $82
	note B_5, 5
	note B_5, 7
	note B_5, 4
	snd_env $72
	note NOISE_5, 8
	snd_env $82
	note B_5, 4
	snd_call_1 Song16_690D
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_call_1 Song16_68C7
	snd_call_1 Song16_68EA
	snd_jump_back Song16_Ch4
	snd_end	; never reached

Song16_68C2:
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_ret

Song16_68C7:
	snd_env $81
	note B_5, 5
	note B_5, 7
	note B_5, 4
	snd_env $72
	note NOISE_5, 8
	snd_env $81
	note B_5, 5
	note B_5, 7
	snd_env $72
	note NOISE_5, 4
	snd_env $81
	note B_5, 8
	snd_env $72
	note NOISE_5, 4
	snd_env $81
	note B_5, 12
	snd_ret

Song16_68EA:
	snd_env $81
	note B_5, 5
	note B_5, 7
	note B_5, 4
	snd_env $72
	note NOISE_5, 8
	snd_env $81
	note B_5, 5
	note B_5, 7
	snd_env $72
	note NOISE_5, 4
	snd_env $81
	note B_5, 8
	snd_env $72
	note NOISE_5, 8
	note NOISE_5, 5
	note NOISE_5, 3
	snd_ret

Song16_690D:
	snd_env $81
	note NOISE_5, 2
	note NOISE_5, 2
	snd_env $82
	note NOISE_5, 5
	note NOISE_5, 7
	snd_env $81
	note NOISE_5, 2
	note NOISE_5, 2
	snd_env $82
	note NOISE_5, 5
	note NOISE_5, 3
	note NOISE_5, 8
	snd_ret

Song14_Ch1:
	snd_duty50_env $67
	rest 128
	rest 128
	snd_call_1 Song14_69F7
	snd_call_1 Song14_6A0F
	snd_call_1 Song14_6A27
	snd_call_1 Song14_6A0F
	rest 128
	rest 128
	snd_duty25_env $30
	snd_slide 2, 12, 4, 0, 0
	note F#5, 8
	note G_5, 120
	snd_slide_alt 2, 12, -4, 0, 0
	note G_5, 8
	note F#5, 120
	snd_slide 2, 12, 4, 0, 0
	note C#5, 8
	note D_5, 120
	snd_slide 2, 12, 4, 0, 0
	note D#5, 8
	note E_5, 120
	rest 128
	rest 128
	rest 48
	note F#4, 16
	note C_5, 64
	snd_duty12_env $50
	snd_length_8
	rest
	note B_4
	note E_5
	note F#5
	snd_length_off
	note G_5, 32
	snd_length_8
	rest
	note B_4
	note E_5
	note F#5
	snd_length_off
	note G_5, 24
	note F#5, 4
	note E_5, 4
	note F#5, 48
	note D_5, 16
	note A_4, 64
	snd_length_8
	rest
	note C_5
	note E_5
	note F#5
	snd_length_off
	note G_5, 32
	snd_length_8
	rest
	note C_5
	note E_5
	note F#5
	snd_length_off
	note G_5, 24
	note F#5, 4
	note E_5, 4
	note F#5, 48
	note G_5, 16
	note A_5, 64
	note B_5, 16
	note G_5, 8
	note E_5, 48
	note B_5, 14
	rest 2
	note B_5, 6
	rest 2
	note B_5, 12
	note A_5, 10
	note G_5, 10
	note A_5, 16
	note F#5, 8
	note D_5, 48
	note A_5, 14
	rest 2
	note A_5, 6
	rest 2
	note A_5, 12
	note G_5, 10
	note F#5, 10
	note G_5, 16
	note E_6, 56
	note G_5, 14
	rest 2
	note G_5, 6
	rest 2
	note G_5, 12
	note A_5, 10
	note G_5, 10
	note F#5, 16
	note D#6, 56
	note F#5, 14
	rest 2
	note F#5, 6
	rest 2
	note F#5, 12
	note G_5, 10
	note F#5, 10
	snd_jump_back Song14_Ch1
	snd_end	; never reached

Song14_69F7:
	snd_length 16
	snd_env $66
	note B_4
	snd_env $56
	note B_4
	snd_env $46
	note B_4
	snd_env $36
	note B_4
	snd_env $26
	note B_4
	snd_env $16
	note B_4
	snd_length_off
	rest 32
	snd_ret

Song14_6A0F:
	snd_length 16
	snd_env $66
	note A_4
	snd_env $56
	note A_4
	snd_env $46
	note A_4
	snd_env $36
	note A_4
	snd_env $26
	note A_4
	snd_env $16
	note A_4
	snd_length_off
	rest 32
	snd_ret

Song14_6A27:
	snd_length 16
	snd_env $66
	note G_4
	snd_env $56
	note G_4
	snd_env $46
	note G_4
	snd_env $36
	note G_4
	snd_env $26
	note G_4
	snd_env $16
	note G_4
	snd_length_off
	rest 32
	snd_ret

Song14_Ch2:
	snd_duty50_env $66
	rest 128
	rest 128
	snd_call_1 Song14_6AAF
	snd_call_1 Song14_6AC5
	snd_call_1 Song14_6ADD
	snd_call_1 Song14_6AC5
	snd_duty50_env $87
	snd_call_8 Song14_6AA4
	rest 32
	snd_duty50_env $50
	note D#4, 96
	snd_duty25_env $75
	snd_length 16
	snd_call_2 Song14_6A86
	snd_call_2 Song14_6A8B
	snd_call_2 Song14_6A90
	note B_2
	note B_2
	note B_2
	note B_2
	note D#3
	note D#3
	note D#3
	note D#3
	snd_call_2 Song14_6A95
	snd_call_2 Song14_6A9A
	snd_call_2 Song14_6A9F
	note B_3
	note B_3
	note B_3
	note B_3
	note D#4
	note D#4
	note D#4
	note D#4
	snd_length_off
	snd_jump_back Song14_Ch2
	snd_end	; never reached

Song14_6A86:
	note E_2
	note E_2
	note E_2
	note E_2
	snd_ret

Song14_6A8B:
	note F#2
	note F#2
	note F#2
	note F#2
	snd_ret

Song14_6A90:
	note A_2
	note A_2
	note A_2
	note A_2
	snd_ret

Song14_6A95:
	note E_3
	note E_3
	note E_3
	note E_3
	snd_ret

Song14_6A9A:
	note F#3
	note F#3
	note F#3
	note F#3
	snd_ret

Song14_6A9F:
	note A_3
	note A_3
	note A_3
	note A_3
	snd_ret

Song14_6AA4:
	note E_2, 48
	rest 16
	note E_2, 8
	note E_2, 40
	rest 16
	snd_ret

Song14_6AAF:
	snd_length 16
	note G_4
	snd_env $56
	note G_4
	snd_env $46
	note G_4
	snd_env $36
	note G_4
	snd_env $26
	note G_4
	snd_env $16
	note G_4
	snd_length_off
	rest 32
	snd_ret

Song14_6AC5:
	snd_length 16
	snd_env $66
	note F#4
	snd_env $56
	note F#4
	snd_env $46
	note F#4
	snd_env $36
	note F#4
	snd_env $26
	note F#4
	snd_env $16
	note F#4
	snd_length_off
	rest 32
	snd_ret

Song14_6ADD:
	snd_length 16
	snd_env $66
	note E_4
	snd_env $56
	note E_4
	snd_env $46
	note E_4
	snd_env $36
	note E_4
	snd_env $26
	note E_4
	snd_env $16
	note E_4
	snd_length_off
	rest 32
	snd_ret

Song14_Ch3:
	snd_duty_env_len $E0, $40, $40
	snd_transpose_12
	snd_wave $60	; wave 6
	snd_vol_alt $42
	snd_length_4
	snd_call_1 Song14_6B1D
	snd_call 27, Song14_6B2E
	snd_length_off
	snd_vol_alt_off
	snd_duty_env_len $C0, $40, $80
	note B_2, 128
	snd_vol_alt $42
	snd_length_4
	snd_call_1 Song14_6B1D
	snd_call 15, Song14_6B2E
	snd_vol_alt_off
	snd_length_off
	snd_jump_back Song14_Ch3
	snd_end	; never reached

Song14_6B1D:
	note E_2
	rest
	note B_2
	note E_2
	note A_2
	note B_2
	note B_2
	note A_2
	note E_3
	note B_2
	note D_3
	note E_3
	note E_3
	note D_3
	note B_2
	note E_3
	snd_ret

Song14_6B2E:
	note E_2
	note B_2
	note B_2
	note E_2
	note A_2
	note B_2
	note B_2
	note A_2
	note E_3
	note B_2
	note D_3
	note E_3
	note E_3
	note D_3
	note B_2
	note E_3
	snd_ret

Song14_Ch4:
	rest 64
	rest 56
	snd_env $82
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 56
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 24
	note B_5, 4
	note B_5, 4
	note B_5, 32
	snd_length 128
	rest
	rest
	rest
	rest
	snd_length_off
	snd_call_6 Song14_6B6C
	snd_call_2 Song14_6B77
	rest 128
	snd_call_8 Song14_6B6C
	snd_jump_back Song14_Ch4
	snd_end	; never reached

Song14_6B6C:
	note B_5, 16
	rest 48
	note B_5, 8
	note B_5, 8
	rest 48
	snd_ret

Song14_6B77:
	note B_5, 32
	note NOISE_5, 32
	note B_5, 8
	note B_5, 24
	note NOISE_5, 16
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_ret

Song13_Ch1:
	snd_duty25_env $84
	note E_5, 16
	note C_5, 2
	note B_4, 14
	note A_4, 16
	rest 16
	snd_call_1 Song13_6BFF
	rest 48
	snd_duty25_env $84
	note E_5, 16
	note C_5, 2
	note B_4, 14
	note A_4, 16
	rest 16
	note B_4, 16
	note B_4, 16
	note B_4, 16
	note G_4, 8
	note G#4, 8
	note A_4, 16
	rest 112
	snd_call_2 Song13_6BFF
	rest 96
	snd_call_1 Song13_6BFF
	rest 112
	snd_call_2 Song13_6BFF
	rest 96
	snd_vol_alt $58
	snd_call_1 Song13_6C0C
	snd_vol_alt_off
	rest 28
	snd_duty50_env $82
	snd_vol_alt $58
	note E_4, 2
	rest 2
	snd_length_4
	note G_4
	note E_4
	note G_4
	note G_4
	snd_length_off
	note G_4, 2
	note G_4, 2
	note A_4, 6
	note G_4, 6
	snd_vol_alt_off
	snd_call_2 Song13_6BFF
	rest 96
	snd_call_1 Song13_6BFF
	rest 48
	snd_vol_alt $38
	snd_call_1 Song13_6C0C
	snd_vol_alt_off
	snd_call_2 Song13_6BFF
	rest 32
	snd_vol_alt $38
	snd_call_1 Song13_6C0C
	snd_vol_alt_off
	snd_jump_back Song13_Ch1
	snd_end	; never reached

Song13_6BFF:
	snd_duty50_env $84
	note E_5, 4
	snd_env $54
	snd_duty12_env $54
	note E_5, 4
	rest 8
	snd_ret

Song13_6C0C:
	snd_duty12_env $82
	snd_length_2
	note D_4
	rest
	note D#4
	note D_4
	note E_4
	note D#4
	snd_length_off
	note G_4, 4
	note E_4, 4
	snd_length_2
	note G_4
	note G_4
	note E_4
	note G_4
	note D#4
	note E_4
	snd_length_4
	note G_4
	note D#4
	note G_4
	note G_4
	snd_length_off
	note G_4, 2
	note G_4, 2
	note A_4, 6
	note G_4, 6
	snd_ret

Song13_Ch2:
	snd_duty12_env $83
	note G_3, 16
	rest 48
	snd_call_1 Song13_6C96
	rest 16
	snd_duty12_env $83
	rest 8
	note F_3, 12
	note F#3, 12
	note G_3, 16
	rest 48
	note F_3, 16
	note F_3, 16
	note F_3, 16
	note F_3, 8
	note F#3, 8
	note G_3, 16
	rest 112
	snd_call_2 Song13_6C96
	rest 96
	snd_call_1 Song13_6C96
	rest 112
	snd_call_2 Song13_6C96
	rest 128
	rest 32
	snd_duty25_env $84
	rest 8
	note G_5, 12
	note E_5, 12
	rest 32
	snd_call_2 Song13_6C96
	rest 32
	snd_duty50_env $83
	snd_length_8
	rest
	note D_3
	rest
	note E_3
	rest
	note F_3
	note G_3
	note G#3
	snd_length_off
	snd_call_1 Song13_6C96
	snd_duty25_env $83
	snd_length_8
	rest
	note G_5
	note A_5
	rest
	snd_length_off
	rest 80
	snd_call_2 Song13_6C96
	rest 96
	snd_jump_back Song13_Ch2
	snd_end	; never reached

Song13_6C96:
	snd_duty50_env $84
	note C_5, 4
	snd_duty12_env $54
	note C_5, 4
	rest 8
	snd_ret

Song13_Ch3:
	snd_duty_env_len $B0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song13_6CA9:
	snd_call_1 Song13_6CB2
	snd_call_4 Song13_6CCB
	snd_jump_back Song13_6CA9
	snd_end	; never reached

Song13_6CB2:
	note A_2, 16
	rest 80
	rest 8
	note G_2, 12
	note G#2, 12
	note A_2, 16
	rest 48
	note G_2, 16
	note G_2, 16
	note G_2, 16
	note G_2, 8
	note G#2, 8
	snd_ret

Song13_6CCB:
	note A_2, 16
	rest 12
	note A_2, 4
	note A_2, 16
	rest 12
	note A_2, 4
	note A_2, 16
	rest 12
	note A_2, 4
	note A_2, 8
	note A_2, 8
	rest 4
	note G_2, 12
	note F_2, 16
	rest 12
	note F_2, 4
	note F_2, 16
	rest 12
	note F_2, 4
	note D_2, 6
	rest 2
	note D_2, 6
	rest 2
	note E_2, 6
	rest 2
	note E_2, 6
	rest 2
	note F_2, 6
	rest 2
	note F_2, 6
	rest 2
	note G_2, 6
	rest 2
	note G_2, 6
	rest 2
	snd_ret

Song13_Ch4:
	snd_env $82
	snd_call_1 Song13_6D48
	note B_5, 16
	note NOISE_5, 16
	rest 16
	note NOISE_5, 12
	note B_5, 4
	snd_length_8
	note NOISE_5
	note B_5
	note NOISE_5
	note B_5
	note NOISE_5
	note B_5
	snd_length_off
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_call_2 Song13_6D35
	snd_jump_back Song13_Ch4
	snd_end	; never reached

Song13_6D35:
	snd_call_3 Song13_6D5A
	snd_call_1 Song13_6D61
	snd_call_4 Song13_6D5A
	snd_call_3 Song13_6D5A
	snd_call_1 Song13_6D61
	snd_call_4 Song13_6D5A
	snd_ret

Song13_6D48:
	snd_length 16
	note B_5
	note NOISE_5
	rest
	note NOISE_5
	rest
	note NOISE_5
	snd_length_off
	rest 8
	note B_5, 8
	note NOISE_5, 4
	note B_5, 12
	snd_ret

Song13_6D5A:
	note B_5, 16
	note NOISE_5, 12
	note B_5, 4
	snd_ret

Song13_6D61:
	note B_5, 8
	note B_5, 8
	note NOISE_5, 4
	note B_5, 12
	snd_ret

Song12_Ch1:
	rest 16

Song12_6D6C:
	snd_duty50_env $83
	rest 112
	rest 128
	rest 8
	note F_4, 4
	note F_4, 4
	note A_4, 4
	note A_4, 8
	note G_4, 8
	note F_4, 12
	rest 16
	rest 8
	note D#4, 4
	note D#4, 4
	note G_4, 4
	note G_4, 8
	note F_4, 8
	note D_4, 8
	snd_length_4
	note D_4
	note F_4
	note D_4
	note F_4
	note G_4
	snd_length_off
	note F_4, 8
	note G_4, 4
	note A_4, 4
	rest 48
	snd_duty12_env $86
	rest 8
	note D#4, 8
	note G_4, 16
	note F_4, 8
	note D_4, 24
	rest 128
	snd_duty50_env $83
	rest 8
	note A_4, 4
	note A_4, 4
	note C_5, 4
	note C_5, 8
	note A#4, 8
	note A_4, 12
	rest 16
	rest 8
	note G_4, 4
	note G_4, 4
	note A#4, 4
	note A#4, 8
	note A_4, 8
	note F_4, 8
	snd_length_4
	note F_4
	note G_4
	note F_4
	note G_4
	note A#4
	snd_length_off
	note A_4, 8
	note A#4, 4
	note C_5, 4
	rest 48
	snd_duty12_env $86
	rest 8
	note D#4, 8
	note G_4, 16
	note F_4, 8
	note D_4, 24
	snd_duty25_env $85
	snd_length_8
	rest
	note C_5
	note E_5
	note C_5
	note F_5
	snd_length_off
	note E_5, 4
	note F_5, 20
	snd_length_8
	rest
	note D_5
	note F_5
	note D_5
	note F_5
	snd_length_off
	note E_5, 4
	note F_5, 12
	note G_5, 8
	note E_5, 4
	note D_5, 4
	snd_length_8
	note C_5
	note E_5
	note C_5
	note F_5
	snd_length_off
	note E_5, 4
	note F_5, 20
	snd_length_8
	rest
	note D_5
	note F_5
	note D_5
	note F_5
	snd_length_off
	note E_5, 4
	note F_5, 12
	note G_5, 8
	note F_5, 8
	rest 8
	snd_jump_back Song12_6D6C
	snd_end	; never reached

Song12_Ch2:
	snd_duty12_env $84
	rest 64
	rest 64
	snd_length_8
	snd_call_3 Song12_6E5B
	snd_call_1 Song12_6E54
	snd_call_1 Song12_6E64
	snd_call_3 Song12_6E5B
	snd_call_1 Song12_6E54
	snd_call_1 Song12_6E64
	snd_vol_alt $58
	snd_length_4
	snd_call_2 Song12_6E47
	snd_length_off
	snd_jump_back Song12_Ch2
	snd_end	; never reached

Song12_6E47:
	snd_call_1 Song12_6E6D
	snd_call_1 Song12_6E76
	snd_call_1 Song12_6E7F
	snd_call_1 Song12_6E76
	snd_ret

Song12_6E54:
	snd_call_1 Song12_6E64
	snd_call_1 Song12_6E5B
	snd_ret

Song12_6E5B:
	rest
	note F_3
	note A_3
	note F_3
	note A#3
	note A_3
	note F_3
	note G_3
	snd_ret

Song12_6E64:
	rest
	note D#3
	note G_3
	note D#3
	note A#3
	note F_3
	note D_3
	note F_3
	snd_ret

Song12_6E6D:
	note C_4
	rest
	note G_3
	note C_4
	note C_4
	note G_3
	note E_4
	note C_4
	snd_ret

Song12_6E76:
	note C_4
	rest
	note A_3
	note C_4
	note C_4
	note A_3
	note F_4
	note C_4
	snd_ret

Song12_6E7F:
	note D_4
	rest
	note A#3
	note D_4
	note D_4
	note A#3
	note F_4
	note D_4
	snd_ret

Song12_Ch3:
	snd_duty_env_len $B0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song12_6E90:
	snd_call 5, Song12_6EAF
	snd_call_1 Song12_6EC4
	snd_call_1 Song12_6EAF
	snd_call_1 Song12_6EC4
	snd_call_3 Song12_6EAF
	snd_call_1 Song12_6EC4
	snd_call_1 Song12_6EAF
	snd_call_1 Song12_6EC4
	snd_call_4 Song12_6ED9
	snd_jump_back Song12_6E90
	snd_end	; never reached

Song12_6EAF:
	note F_2, 8
	rest 4
	note F_2, 4
	note F_2, 8
	snd_length_4
	rest
	note F_2
	rest
	note F_2
	rest
	note F_2
	note D#2
	note C_2
	note D#2
	note E_2
	snd_length_off
	snd_ret

Song12_6EC4:
	note D#2, 8
	rest 4
	note D#2, 4
	note G_2, 8
	snd_length_4
	rest
	note D#2
	rest
	note A#2
	rest
	note A#2
	note A#2
	note A#2
	note A#2
	note D_2
	snd_length_off
	snd_ret

Song12_6ED9:
	note C_3, 8
	rest 4
	note C_3, 4
	note C_3, 8
	snd_length_4
	rest
	note C_3
	rest
	note C_3
	rest
	note C_3
	note A#2
	note G_2
	note A#2
	note B_2
	snd_length_off
	snd_ret

Song12_Ch4:
	snd_call 7, Song12_6F04
	snd_env $81
	note NOISE_5, 4
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 4
	note NOISE_5, 4
	snd_call_16 Song12_6F0B
	snd_jump_back Song12_Ch4
	snd_end	; never reached

Song12_6F04:
	snd_env $82
	rest 8
	note NOISE_5, 8
	snd_ret

Song12_6F0B:
	snd_env $91
	note B_5, 8
	snd_env $82
	note NOISE_5, 4
	snd_env $91
	note B_5, 4
	note B_5, 8
	snd_env $82
	note NOISE_5, 4
	snd_env $91
	note B_5, 8
	note B_5, 4
	snd_env $82
	note NOISE_5, 4
	snd_env $91
	note B_5, 4
	note B_5, 8
	snd_env $82
	note NOISE_5, 8
	snd_ret

Song11_Ch1:
	snd_duty50_env $67
	rest 128

Song11_6F36:
	snd_duty50_env $67
	rest 128
	rest 128
	rest 128
	snd_length_8
	note A_4
	note G_4
	note F_4
	note E_4
	snd_length_off
	note F_4, 24
	note F_4, 4
	note G_4, 4
	note A_4, 8
	note G_4, 8
	note F_4, 8
	note E_4, 16
	note C_5, 8
	note G_4, 8
	note A_4, 136
	rest 128
	rest 128
	snd_duty25_env $77
	note E_5, 8
	note A_5, 4
	note G_5, 12
	note A_5, 4
	note E_5, 28
	note D_5, 4
	note C_5, 4
	note D_5, 4
	note E_5, 60
	note E_5, 8
	note A_5, 4
	note G_5, 12
	note A_5, 4
	note E_5, 36
	rest 8
	note A_5, 4
	note G_5, 12
	note A_5, 4
	note C_6, 12
	note B_5, 4
	note A_5, 20
	snd_duty12_env $77
	note F_5, 8
	note E_5, 4
	note D_5, 12
	note C_5, 4
	note A_4, 28
	note D_5, 4
	note E_5, 4
	note F_5, 8
	note E_5, 4
	note D_5, 12
	note C_5, 16
	note G_5, 8
	note C_5, 8
	note C_5, 24
	rest 48
	snd_duty50_env $77
	note A_3, 4
	note B_3, 4
	note C_4, 8
	note C_4, 4
	note D_4, 4
	note E_4, 8
	note E_4, 16
	note D_4, 8
	note E_4, 24
	rest 112
	snd_jump_back Song11_6F36
	snd_end	; never reached

Song11_Ch2:
	snd_duty25_env $67
	rest 128

Song11_6FC5:
	snd_duty25_env $67
	rest 128
	snd_call_2 Song11_700D
	snd_call_2 Song11_701C
	snd_length_8
	note F_5
	note E_5
	note D_5
	note C_5
	snd_length_off
	note A_4, 24
	note D_5, 4
	note E_5, 4
	note F_5, 8
	note E_5, 8
	note D_5, 8
	note C_5, 16
	note G_5, 8
	note C_5, 8
	note C_5, 24
	note G_4, 8
	note B_4, 16
	snd_length_8
	note C_5
	note E_4
	note A_4
	note B_4
	note C_5
	note G_4
	snd_length_off
	note B_4, 16
	note C_5, 8
	note E_4, 8
	note A_4, 8
	rest 128
	snd_duty50_env $65
	snd_length_4
	snd_vol_alt $36
	snd_call 12, Song11_702B
	snd_length_off
	snd_vol_alt_off
	snd_jump_back Song11_6FC5
	snd_end	; never reached

Song11_700D:
	note B_4, 8
	note C_5, 8
	note G_5, 8
	note B_4, 16
	note C_5, 8
	note E_4, 8
	note A_4, 8
	snd_ret

Song11_701C:
	note B_4, 8
	note C_5, 8
	note A_5, 8
	note E_5, 16
	note G_5, 8
	note D_5, 8
	note E_5, 8
	snd_ret

Song11_702B:
	note E_4
	rest
	note A_4
	note E_4
	note B_4
	note A_4
	note C_5
	note B_4
	note B_4
	note C_5
	note A_4
	note B_4
	note E_4
	note A_4
	note F_4
	note E_4
	snd_ret

Song11_Ch3:
	snd_duty_env_len $B0, $40, $40
	snd_transpose_12
	snd_wave $60	; wave 6
	snd_vol_4
	rest 64
	rest 64

Song11_7048:
	snd_length_8
	snd_call 7, Song11_7094
	snd_call_1 Song11_7097
	snd_call 7, Song11_7094
	snd_call_1 Song11_709A
	snd_call_8 Song11_709D
	snd_call_6 Song11_70A0
	note D_3
	snd_call_1 Song11_70AA
	snd_call 7, Song11_70AE
	snd_call_1 Song11_70B1
	snd_call 7, Song11_7094
	snd_call_1 Song11_7097
	snd_call 7, Song11_7094
	snd_call_1 Song11_7097
	snd_call 7, Song11_7094
	snd_call_1 Song11_709A
	snd_call_8 Song11_709D
	snd_call 7, Song11_70A0
	snd_call_1 Song11_70A7
	snd_call 7, Song11_70AE
	snd_call_1 Song11_70B1
	snd_length_off
	rest 128
	snd_jump_back Song11_7048
	snd_end	; never reached

Song11_7094:
	note A_2
	note A_2
	snd_ret

Song11_7097:
	note G_2
	note G_2
	snd_ret

Song11_709A:
	note B_2
	note B_2
	snd_ret

Song11_709D:
	note C_3
	note C_3
	snd_ret

Song11_70A0:
	note D_3
	note D_3
	snd_ret

Orphan_70A3:
	note D_3
	note D_3
	note D_3
	snd_ret

Song11_70A7:
	note E_3
	note E_3
	snd_ret

Song11_70AA:
	note E_3
	note E_3
	note E_3
	snd_ret

Song11_70AE:
	note F_3
	note F_3
	snd_ret

Song11_70B1:
	note G_3
	note G_3
	snd_ret

Song11_Ch4:
	snd_call_2 Song11_70C5

Song11_70B7:
	snd_call 10, Song11_70C5
	snd_call 12, Song11_70DE
	snd_call_2 Song11_70C5
	snd_jump_back Song11_70B7
	snd_end	; never reached

Song11_70C5:
	snd_env $54
	note NOISE_2, 8
	note NOISE_2, 8
	snd_env $82
	note B_5, 8
	snd_env $54
	note NOISE_2, 16
	note NOISE_2, 8
	snd_env $82
	note B_5, 8
	snd_env $54
	note NOISE_2, 8
	snd_ret

Song11_70DE:
	snd_env $82
	note B_5, 8
	snd_env $54
	note NOISE_2, 8
	snd_env $82
	note NOISE_5, 8
	snd_env $54
	note NOISE_2, 16
	note NOISE_2, 8
	snd_env $82
	note NOISE_5, 8
	note B_5, 8
	snd_ret

Song09_Ch1:
	snd_duty50_env $75
	snd_length_2
	note F_5
	rest
	note E_5
	rest
	note D_5
	rest
	note C_5
	snd_env $35
	note D_5
	snd_vol_alt $37
	note D_5
	note C_5
	note E_5
	note D_5
	note F_5
	note E_5
	note E_5
	note F_5
	note D_5
	note E_5
	note E_5
	note D_5
	snd_length_4
	note F_5
	note E_5
	note A_5
	note F_5
	note F_5
	note A_5
	snd_length_2
	note F_5
	note F_5
	note E_5
	note F_5
	note D_5
	note E_5
	note C_5
	note D_5
	note D_5
	note C_5
	note E_5
	note D_5
	note F_5
	note E_5
	note E_5
	note F_5
	note D_5
	note E_5
	note E_5
	note D_5
	snd_length_off
	note F_5, 4
	note E_5, 20
	snd_length_2
	note C_6
	note F_5
	note A#5
	note C_6
	snd_length_4
	note A_5
	note A#5
	snd_length_2
	note A_5
	note A_5
	note G_5
	note A_5
	snd_length_4
	note A_5
	note G_5
	snd_length_2
	note A_5
	note A_5
	note G_5
	note A_5
	snd_env $75
	note A_5
	note G_5
	note G_5
	note A_5
	note A_5
	note G_5
	note A#5
	note A_5
	snd_length_4
	note C_6
	note A#5
	note A_5
	note C_6
	note F_5
	note A_5
	snd_length_2
	note F_5
	note F_5
	note E_5
	note F_5
	snd_length_4
	note F_5
	note E_5
	snd_length_2
	note F_5
	note F_5
	note E_5
	note F_5
	note F_5
	note E_5
	note E_5
	note F_5
	note F_5
	note E_5
	note G_5
	note F_5
	snd_length_4
	note A_5
	note G_5
	snd_env $75
	snd_length_2
	note F_5
	note A_5
	note G_5
	note F_5
	snd_length_off
	snd_vol_alt_off
	snd_vol_alt $37
	note A_5, 4
	note G_5, 4
	snd_length_2
	note A_5
	note A_5
	note G_5
	note A_5
	snd_length_off
	note A_5, 4
	note G_5, 4
	snd_length_2
	note A_5
	note A_5
	note G_5
	note A_5
	note A_5
	note G_5
	note G_5
	note A_5
	note A_5
	note G_5
	note A#5
	note A_5
	note C_6
	note A#5
	note A#5
	note C_6
	note A_5
	note A#5
	note G_5
	note A_5
	note F_5
	note G_5
	note E_5
	note F_5
	note F_5
	note E_5
	note G_5
	note F_5
	note A_5
	note G_5
	note G_5
	note A_5
	note F_5
	note G_5
	note E_5
	note F_5
	snd_length_4
	note F_5
	note E_5
	note A_5
	note F_5
	note F_5
	note A_5
	snd_length_2
	note F_5
	note F_5
	note E_5
	note F_5
	note D_5
	note E_5
	note C_5
	note D_5
	note D_5
	note C_5
	note E_5
	note D_5
	note F_5
	note E_5
	note E_5
	note F_5
	note D_5
	note E_5
	note E_5
	note D_5
	snd_length_4
	note F_5
	note E_5
	note A_5
	note F_5
	note F_5
	note A_5
	snd_length_off
	snd_vol_alt_off
	rest 8
	rest 60

Song09_71D8:
	snd_duty50_env $73
	note G_5, 2
	note G#5, 2
	snd_call_1 Song09_72B9
	snd_call_1 Song09_72CB
	snd_call_1 Song09_72B9
	snd_call_1 Song09_72E6
	snd_duty25_env $76
	snd_slide 6, 15, 8, 0, 0
	note G_5, 12
	snd_env $73
	snd_call_2 Song09_72B2
	note A_5, 5
	note G_5, 3
	note G#5, 4
	note A_5, 8
	note G_5, 4
	note F_5, 8
	snd_call_2 Song09_72AB
	note D_5, 5
	note C_5, 3
	note C#5, 4
	note D_5, 8
	note F_5, 4
	note D_5, 8
	note F_5, 8
	note F_5, 5
	note G_5, 3
	note A_5, 8
	note A_5, 5
	note G_5, 3
	note A_5, 5
	note G_5, 3
	note G#5, 4
	note A_5, 8
	note G_5, 4
	note F_5, 8
	snd_call_2 Song09_72F3
	snd_duty12_env $83
	snd_call_1 Song09_729F
	note G_5, 4
	note F_5, 4
	note C_5, 4
	rest 64
	snd_call_1 Song09_729F
	note G_5, 4
	note F_5, 4
	note G_5, 4
	rest 20
	snd_env $86
	snd_slide 6, 15, 9, 0, 0
	note G_5, 12
	snd_env $83
	note A_5, 8
	note A_5, 8
	note G_5, 5
	note F_5, 3
	rest 8
	note D_5, 8
	note F_5, 8
	note D_5, 4
	note F_5, 8
	note D_5, 4
	rest 30
	note G#5, 2
	note A_5, 8
	note A_5, 8
	note A_5, 4
	note G_5, 8
	note F_5, 4
	rest 24
	snd_call_2 Song09_7304
	note E_5, 4
	note F_5, 4
	note G_5, 8
	note G_5, 8
	note G_5, 8
	note G_5, 4
	snd_env $86
	snd_slide 3, 5, 8, 0, 0
	note G_5, 4
	snd_env $83
	note A_5, 8
	note A_5, 8
	note G#5, 5
	note G_5, 3
	rest 4
	snd_jump_back Song09_71D8
	snd_end	; never reached

Song09_729F:
	snd_length_8
	note D_5
	note F_5
	note D_5
	note F_5
	note D_5
	snd_length_off
	note F_5, 4
	note G#5, 8
	snd_ret

Song09_72AB:
	note D_5, 8
	note D_5, 5
	note C_5, 3
	snd_ret

Song09_72B2:
	note A_5, 8
	note A_5, 5
	note G_5, 3
	snd_ret

Song09_72B9:
	snd_call_2 Song09_72B2
	note A_5, 5
	note C_6, 3
	note C#6, 4
	note D_6, 8
	note C_6, 4
	note A_5, 5
	note G#5, 3
	snd_ret

Song09_72CB:
	note F_5, 8
	note F_5, 5
	note D_5, 3
	note F_5, 8
	note F_5, 5
	note C#5, 3
	note D_5, 5
	note F_5, 3
	note G_5, 4
	note G#5, 8
	note G_5, 4
	note F_5, 4
	rest 4
	snd_ret

Song09_72E6:
	note F_5, 8
	note F_5, 8
	note F_5, 4
	note F_5, 8
	note F_5, 12
	rest 12
	snd_ret

Song09_72F3:
	note C_5, 5
	note D_5, 3
	note F_5, 5
	note G_5, 3
	note G#5, 4
	note G_5, 8
	note F_5, 4
	rest 32
	snd_ret

Song09_7304:
	note E_5, 4
	note F_5, 4
	note G_5, 6
	note G#5, 2
	note A_5, 4
	note G_5, 4
	rest 8
	snd_ret

Song09_Ch2:
	snd_duty25_env $73
	rest 8
	snd_length_8
	snd_call_1 Song09_7433
	snd_call_2 Song09_742D
	snd_call_1 Song09_7433
	snd_length_off
	note A_3, 8
	note C_4, 4
	rest 4
	note C_4, 10
	rest 6
	snd_length_8
	snd_call_4 Song09_742D
	snd_call_4 Song09_7430
	snd_call_4 Song09_742D
	snd_call_1 Song09_7433
	snd_call_2 Song09_742D
	snd_call_1 Song09_7433
	snd_length_off
	note A_3, 8
	note C_4, 4
	rest 4
	note C_4, 10
	rest 6
	rest 64

Song09_734C:
	snd_duty50_env $72
	snd_call_2 Song09_73E0
	rest 5
	note D_4, 11
	note C_4, 5
	note C_4, 3
	note C_4, 5
	note F_3, 11
	rest 24
	rest 5
	note C_4, 11
	note A#3, 8
	note A#3, 8
	note A_3, 5
	note A_3, 3
	note A_3, 5
	note A#3, 3
	rest 16
	rest 5
	note E_4, 11
	note D_4, 8
	note D_4, 8
	note C_4, 5
	note C_4, 3
	note C_4, 5
	note D_4, 3
	rest 16
	rest 5
	note C_4, 11
	note A#3, 8
	note A#3, 8
	note A_3, 5
	note A_3, 3
	note A_3, 5
	note A#3, 3
	rest 16
	snd_length_8
	note G_4
	note G_4
	note G_4
	note G_4
	note A_4
	note A_4
	note G_4
	note G_4
	note F_4
	note F_4
	snd_length_off
	note F_4, 5
	note F_4, 7
	note F_4, 8
	rest 4
	note F_4, 8
	note F_4, 5
	note F_4, 3
	rest 8
	note C#4, 8
	note C#4, 8
	note C#4, 5
	note C#4, 7
	note D_4, 8
	rest 4
	note D_4, 8
	note D_4, 5
	note D_4, 3
	rest 8
	note G_4, 12
	note G_4, 12
	note G_2, 8
	note G_4, 12
	note G_4, 12
	rest 8
	note C_4, 12
	note C_4, 12
	rest 8
	snd_length_8
	note C_4
	note C_4
	note D_4
	note E_4
	snd_length_off
	snd_jump_back Song09_734C
	snd_end	; never reached

Song09_73E0:
	rest 5
	note E_4, 11
	note D_4, 8
	note D_4, 8
	note C_4, 5
	note C_4, 3
	note C_4, 5
	note D_4, 3
	rest 16
	rest 5
	note C_4, 11
	note A#3, 8
	note A#3, 8
	note A_3, 5
	note A_3, 3
	note A_3, 5
	note A#3, 3
	rest 16
	rest 5
	note E_4, 11
	note D_4, 8
	note D_4, 8
	note C_4, 5
	note C_4, 3
	note C_4, 5
	note D_4, 3
	rest 16
	rest 5
	note D_4, 11
	note C_4, 5
	note C_4, 3
	note C_4, 5
	note F_3, 11
	note G#4, 4
	note G_4, 9
	note F_4, 3
	note D_4, 5
	note C_4, 3
	snd_ret

Song09_742D:
	note A_3
	note C_4
	snd_ret

Song09_7430:
	note D_4
	note D_4
	snd_ret

Song09_7433:
	note D_4
	note D_4
	note E_4
	note E_4
	snd_ret

Song09_Ch3:
	snd_duty_env_len $B0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 8
	snd_length_8
	snd_call_1 Song09_7522
	snd_call_2 Song09_751C
	snd_call_1 Song09_7522
	snd_length_off
	note F_3, 8
	note F_4, 4
	rest 4
	note F_4, 10
	rest 6
	snd_length_8
	snd_call_4 Song09_751C
	snd_call_4 Song09_751F
	snd_call_4 Song09_751C
	snd_call_1 Song09_7522
	snd_call_2 Song09_751C
	snd_call_1 Song09_7522
	snd_length_off
	note F_3, 8
	note F_4, 4
	rest 4
	note F_4, 10
	rest 6
	snd_duty_env_len $D0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 64

Song09_747F:
	snd_call_2 Song09_74EC
	snd_length_8
	note A#2
	note A#2
	note C_3
	note C_3
	note F_2
	note F_2
	note G_2
	note A_2
	snd_call_3 Song09_7527
	snd_length_off
	note A#2, 5
	note A_2, 3
	snd_length_8
	note G_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note G_2
	note A_2
	snd_call_3 Song09_7527
	snd_length_off
	note A#2, 5
	note A_2, 3
	note A#2, 5
	note B_2, 3
	snd_length_8
	note C_3
	note C_3
	note C_3
	note C_3
	note F_2
	note F_2
	note G_2
	note A_2
	snd_call_3 Song09_7527
	note B_2
	note C_3
	note C#3
	note C#3
	note A_2
	note A_2
	note D_2
	note D_2
	note F_2
	note F#2
	note G_2
	snd_length_off
	note G_2, 4
	note G_2, 8
	note D_2, 4
	note F_2, 4
	note F#2, 4
	note G_2, 8
	note G_2, 4
	note G_2, 8
	note G_2, 4
	note A#2, 4
	note B_2, 4
	note C_3, 8
	note C_3, 4
	note C_3, 8
	note G_2, 4
	note A#2, 4
	note B_2, 4
	snd_length_8
	note C_3
	note C_3
	note D_3
	note E_3
	snd_length_off
	snd_jump_back Song09_747F
	snd_end	; never reached

Song09_74EC:
	snd_length_8
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note G_2
	note A_2
	snd_call_3 Song09_7527
	snd_length_off
	note A#2, 5
	note A_2, 3
	snd_length_8
	note G_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	snd_length_off
	note F_2, 5
	note F_2, 3
	note G_2, 5
	note A_2, 3
	snd_length_8
	note A#2
	note A#2
	note C_3
	note C_3
	note F_2
	note C_3
	note C_3
	snd_length_off
	note C_3, 5
	note C_3, 3
	snd_ret

Song09_751C:
	note F_3
	note F_4
	snd_ret

Song09_751F:
	note A#3
	note A#4
	snd_ret

Song09_7522:
	note A#3
	note A#4
	note C_4
	note C_5
	snd_ret

Song09_7527:
	note A#2
	note A#2
	snd_ret

Song09_Ch4:
	rest 8
	rest 128
	rest 128
	rest 128
	rest 60
	note NOISE_5, 2
	snd_env $62
	note NOISE_5, 2
	snd_call_1 Song09_75F0
	snd_env $81
	note B_5, 5
	snd_call_1 Song09_75F7
	snd_env $81
	note B_5, 3
	snd_call_1 Song09_75F0
	snd_env $81
	note B_5, 5
	snd_call_1 Song09_75F7
	snd_env $81
	note B_5, 3
	snd_env $82
	note NOISE_5, 5
	snd_env $81
	note B_5, 3
	note B_5, 4
	rest 4

Song09_7562:
	snd_call_2 Song09_75D0
	snd_call_1 Song09_7595
	snd_call_1 Song09_7595
	snd_call_6 Song09_75E9
	snd_call_3 Song09_75B9
	snd_env $82
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3
	snd_jump_back Song09_7562
	snd_end	; never reached

Song09_7582:
	snd_env $81
	note B_5, 8
	snd_env $82
	note NOISE_5, 5
	snd_env $81
	note B_5, 3
	note B_5, 8
	snd_env $82
	note NOISE_5, 8
	snd_ret

Song09_7595:
	snd_env $81
	note B_5, 8
	snd_env $82
	note NOISE_5, 5
	snd_env $81
	note B_5, 3
	note B_5, 5
	snd_env $82
	note NOISE_5, 3
	note NOISE_5, 8
	snd_ret

Song09_75AA:
	snd_env $81
	note B_5, 4
	snd_env $82
	note NOISE_5, 12
	note NOISE_5, 8
	note NOISE_5, 5
	note NOISE_5, 3
	snd_ret

Song09_75B9:
	snd_env $82
	note NOISE_5, 5
	snd_env $81
	note B_5, 3
	note B_5, 4
	snd_env $82
	note NOISE_5, 8
	note NOISE_5, 5
	snd_env $81
	note B_5, 3
	note B_5, 4
	snd_ret

Song09_75D0:
	snd_call_1 Song09_7582
	snd_call_1 Song09_7595
	snd_call_1 Song09_7582
	snd_call_1 Song09_75AA
	snd_call_1 Song09_7582
	snd_call_1 Song09_7595
	snd_call_1 Song09_7582
	snd_call_1 Song09_7595
	snd_ret

Song09_75E9:
	snd_call_1 Song09_7582
	snd_call_1 Song09_7595
	snd_ret

Song09_75F0:
	snd_env $82
	note NOISE_5, 5
	note NOISE_5, 3
	snd_ret

Song09_75F7:
	snd_env $82
	note NOISE_5, 3
	note NOISE_5, 5
	snd_ret

Song07_Ch1:
	rest 8
	rest 64

Song07_7602:
	snd_duty12_env $87
	snd_length 64
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	rest
	snd_length_off
	snd_length_8
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	rest 32
	snd_length_8
	note G#5
	note G#5
	note G#5
	note G#5
	snd_length_off
	rest 32
	snd_length_8
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	rest 32
	snd_length_8
	note D#5
	note D#5
	rest
	note D#5
	note F_5
	note F_5
	note F_5
	note F_5
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	rest 32
	snd_length_8
	note G#5
	note G#5
	note G#5
	note G#5
	snd_length_off
	rest 32
	snd_length_8
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	rest 32
	snd_length_8
	note G#5
	note G#5
	rest
	note G#5
	note G_5
	note G_5
	note G_5
	note G_5
	snd_length_off
	snd_duty25_env $80
	rest 40
	note C_3, 8
	note D#3, 8
	note G_3, 8
	note G#3, 48
	note G_3, 8
	note F_3, 8
	note G_3, 16
	note D#3, 8
	note C_3, 104
	rest 40
	note C_3, 8
	note D#3, 8
	note G_3, 8
	note G#3, 48
	note G_3, 8
	note F_3, 8
	note G_3, 128
	rest 40
	note C_3, 8
	note D#3, 8
	note G_3, 8
	note G#3, 48
	note G_3, 8
	note F_3, 8
	note G_3, 16
	note C_4, 8
	note C_3, 88
	snd_duty50_env $80
	note C_4, 8
	note D_4, 8
	note D#4, 48
	note F_4, 16
	note D_4, 48
	note A#3, 16
	note G_4, 48
	note F_4, 8
	note D#4, 8
	note D_4, 32
	note A#3, 32
	note C_4, 64
	snd_jump_back Song07_7602
	snd_end	; never reached

Song07_Ch2:
	snd_duty50_env $62
	rest 8

Song07_76AF:
	snd_length 64
	rest
	rest
	rest
	rest
	snd_vol_alt $58
	snd_length_4
	snd_call_3 Song07_76D6
	snd_call_2 Song07_76CF
	snd_call_1 Song07_7758
	snd_call_1 Song07_7769
	snd_call_1 Song07_777A
	snd_call_1 Song07_778B
	snd_length_off
	snd_vol_alt_off
	snd_jump_back Song07_76AF
	snd_end	; never reached

Song07_76CF:
	snd_call_1 Song07_7717
	snd_call_1 Song07_76D6
	snd_ret

Song07_76D6:
	note C_5
	rest
	note G_5
	note C_5
	note G_5
	note G_5
	note D#5
	note G_5
	note G_5
	note D#5
	note D#5
	note G_5
	note G_5
	note D#5
	note D#5
	note G_5
	note C_5
	note D#5
	note G#5
	note C_5
	note G#5
	note G#5
	note D#5
	note G#5
	note G#5
	note D#5
	note D#5
	note G#5
	note G#5
	note D#5
	note D#5
	note G#5
	note C_5
	note D#5
	note G_5
	note C_5
	note G_5
	note G_5
	note D#5
	note G_5
	note G_5
	note D#5
	note D#5
	note G_5
	note G_5
	note D#5
	note D#5
	note G_5
	note C_5
	note G_5
	note G#4
	note C_5
	note C_5
	note G#4
	note D#5
	note C_5
	note D_5
	note D#5
	note A#4
	note D_5
	note F_4
	note A#4
	note A#4
	note F_4
	snd_ret

Song07_7717:
	note C_5
	note A#4
	note G_5
	note C_5
	note G_5
	note G_5
	note D#5
	note G_5
	note G_5
	note D#5
	note D#5
	note G_5
	note G_5
	note D#5
	note D#5
	note G_5
	note C_5
	note D#5
	note G#5
	note C_5
	note G#5
	note G#5
	note D#5
	note G#5
	note G#5
	note D#5
	note D#5
	note G#5
	note G#5
	note D#5
	note D#5
	note G#5
	note B_4
	note D#5
	note G_5
	note B_4
	note G_5
	note G_5
	note D_5
	note G_5
	note G_5
	note D_5
	note D_5
	note G_5
	note G_5
	note D_5
	note D_5
	note G_5
	note B_4
	note D_5
	note G#5
	note B_4
	note G#5
	note G#5
	note D_5
	note G#5
	note B_4
	note D_5
	note G_5
	note B_4
	note G_5
	note G_5
	note D_5
	note G_5
	snd_ret

Song07_7758:
	note C_5
	note A#4
	note F_5
	note C_5
	note F_5
	note F_5
	note D#5
	note F_5
	note G#5
	note D#5
	note F_5
	note G#5
	note C_6
	note F_5
	note G#5
	note C_6
	snd_ret

Song07_7769:
	note D_5
	note G#5
	note G_5
	note D_5
	note G_5
	note G_5
	note F_5
	note G_5
	note A#5
	note F_5
	note G_5
	note A#5
	note D_6
	note G_5
	note A#5
	note D_6
	snd_ret

Song07_777A:
	note C_5
	note A#5
	note G_5
	note C_5
	note G_5
	note G_5
	note D#5
	note G_5
	note G#5
	note D#5
	note G_5
	note G#5
	note C_6
	note G_5
	note G#5
	note C_6
	snd_ret

Song07_778B:
	note D_5
	note G#5
	note A#5
	note D_5
	note A#5
	note A#5
	note F_5
	note A#5
	note C_6
	note F_5
	note A#5
	note C_6
	note D_6
	note A#5
	note C_6
	note D_6
	snd_ret

Song07_Ch3:
	snd_duty_env_len $01, $40, $80
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 8

Song07_77A6:
	snd_length_8
	snd_call_6 Song07_780B
	snd_length_off
	snd_wave $20	; wave 2
	snd_length_8
	note D#5
	note D#5
	note D#5
	note D#5
	snd_length_off
	rest 32
	snd_length_8
	note D#5
	note D#5
	note D#5
	note D#5
	snd_length_off
	rest 32
	snd_length_8
	note D#5
	note D#5
	note D#5
	note D#5
	snd_length_off
	rest 32
	snd_length_8
	note C_5
	note C_5
	rest
	note C_5
	note D_5
	note D_5
	note D_5
	note D_5
	snd_wave $60	; wave 6
	note D#5
	note D#5
	note D#5
	note D#5
	snd_length_off
	rest 32
	snd_length_8
	note D#5
	note D#5
	note D#5
	note D#5
	snd_length_off
	rest 32
	snd_length_8
	note B_4
	note B_4
	note B_4
	note B_4
	snd_length_off
	rest 32
	snd_length_8
	note B_4
	note B_4
	rest
	note B_4
	note B_4
	note B_4
	note B_4
	note B_4
	snd_length_off
	snd_wave $20	; wave 2
	note C_2, 128
	note C_2, 128
	note C_2, 128
	note C_2, 64
	note G_2, 64
	note C_2, 128
	note C_2, 128
	snd_length 64
	note F_2
	note G_2
	note G#2
	note A#2
	snd_length_off
	snd_jump_back Song07_77A6
	snd_end	; never reached

Song07_780B:
	snd_wave $20	; wave 2
	note C_4
	note C_3
	note C_4
	note C_4
	snd_wave $60	; wave 6
	note C_3
	note C_4
	note C_4
	note C_3
	snd_wave $20	; wave 2
	note C_4
	note C_4
	note C_3
	note C_4
	snd_wave $60	; wave 6
	note C_4
	note C_3
	note C_4
	note C_3
	snd_ret

Song07_Ch4:
	snd_env $62
	note NOISE_5, 4
	note NOISE_5, 4

Song07_782A:
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	rest 32
	rest 128
	snd_call_1 Song07_7855
	rest 128
	snd_call_1 Song07_7855
	snd_call_2 Song07_7891
	rest 8
	note NOISE_5, 2
	note NOISE_5, 14
	snd_length_8
	note NOISE_5
	note NOISE_5
	rest
	rest
	snd_length_off
	snd_call_6 Song07_788A
	note NOISE_5, 4
	note NOISE_5, 4
	snd_jump_back Song07_782A
	snd_end	; never reached

Song07_7855:
	rest 56
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	rest 32
	snd_ret

Song07_7866:
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	rest 24
	snd_ret

Song07_7875:
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	rest 8
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	snd_ret

Song07_788A:
	snd_call_3 Song07_7866
	snd_call_1 Song07_7875
	snd_ret

Song07_7891:
	rest 8
	note NOISE_5, 2
	note NOISE_5, 14
	note NOISE_5, 8
	note NOISE_5, 8
	rest 8
	rest 16
	snd_ret

Song06_Ch1:
	snd_duty12_env $87
	note F_5, 4
	note G_5, 4
	note G#5, 16
	note G_5, 8
	note F_5, 16
	note D#5, 8
	note A#4, 16
	note C#5, 8
	note D_5, 16
	note D#5, 32
	note C#5, 48
	snd_end

Song06_Ch2:
	snd_duty50_env $77
	rest 8
	note D_5, 48
	note F_4, 24
	note G#4, 16
	note G_4, 32
	note G_4, 48
	snd_end

Song06_Ch3:
	snd_duty_env_len $01, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 8
	note A#2, 72
	note A#2, 16
	note D#3, 30
	rest 2
	note D#3, 36
	rest 12
	snd_end

Song06_Ch4:
	snd_env $62
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $72
	note B_5, 40
	note B_5, 8
	snd_env $62
	note NOISE_5, 40
	snd_env $72
	note B_5, 32
	note B_5, 48
	snd_end

Song05_Ch1:
	snd_duty12_env $50
	rest 7
	snd_length_8
	snd_call_1 Song05_79AF
	snd_call_1 Song05_79B3
	snd_call_2 Song05_79B7
	snd_call_1 Song05_79AF
	snd_call_1 Song05_79B3
	snd_call_1 Song05_79B7
	snd_length_off
	note A_5, 8
	note F_5, 8
	note A_5, 1
	snd_duty12_env $80
	note D_4, 40
	note E_4, 8
	note F_4, 24
	note D_4, 24
	note G_4, 24
	note F_4, 16
	note E_4, 8
	note F_4, 24
	note D_4, 24
	note G_4, 24
	note A_4, 16
	note A#4, 8
	note A_4, 24
	note F_4, 24
	note E_4, 20
	rest 4
	note E_4, 20
	rest 4
	note A_4, 48
	note D_3, 40
	note E_3, 8
	note F_3, 24
	note D_3, 24
	note G_3, 24
	note F_3, 16
	note E_3, 8
	note F_3, 24
	note D_3, 24
	note G_3, 24
	note A_3, 16
	note A#3, 8
	note A_3, 24
	note F_3, 24
	note G#3, 24
	note A_3, 16
	note B_3, 8
	note C#4, 48
	note A#5, 24
	note A_5, 16
	note G_5, 8
	note A_5, 24
	note F_5, 24
	note G_5, 24
	note F_5, 16
	note D#5, 8
	note D_5, 48
	note D#5, 20
	rest 4
	note D_5, 14
	rest 2
	note C_5, 8
	note D_5, 10
	rest 2
	note A#4, 10
	rest 2
	note G_4, 24
	note G#4, 24
	note A_4, 12
	note B_4, 12
	note C#5, 24
	note E_5, 24
	snd_call_6 Song05_79C5
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A#5, 12
	rest 12
	snd_call_1 Song05_79C5
	snd_duty12_env $60
	note A#5, 48
	note A_5, 48
	note G_5, 48
	note A#5, 24
	note A_5, 24
	snd_end

Song05_79AF:
	note A_5
	note F_5
	note A#5
	snd_ret

Song05_79B3:
	note A#5
	note F_5
	note A_5
	snd_ret

Song05_79B7:
	note A_5
	note F_5
	note A_5
	snd_ret

Orphan_79BB:
	snd_call_1 Song05_79AF
	snd_call_1 Song05_79B3
	snd_call_2 Song05_79B7
	snd_ret

Song05_79C5:
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A_5, 12
	rest 12
	snd_ret

Song05_Ch2:
	snd_duty25_env $73
	snd_call_2 Song05_7A4D
	snd_call_1 Song05_7A5C
	snd_call_1 Song05_7AC8
	snd_call_1 Song05_7A5C
	snd_call_1 Song05_7AAA
	snd_duty50_env $73
	snd_length_8
	rest
	note D_5
	note G_5
	note A_5
	snd_length_off
	rest 16
	snd_length_8
	rest
	note G_5
	note A#5
	note A_5
	note F_5
	note D_5
	rest
	note A#4
	note D_5
	note G_5
	snd_length_off
	rest 16
	snd_length_8
	rest
	note D_5
	note D#5
	note D_5
	note C_5
	note A#4
	rest
	note C_5
	note D_5
	note D#5
	snd_length_off
	rest 16
	snd_length_8
	rest
	note C_5
	note D#5
	note D_5
	note A#4
	note G_4
	rest
	note G#5
	note A_5
	note B_5
	note C_6
	note D_6
	rest
	note E_6
	note F_6
	snd_length_4
	note E_6
	note D_6
	note C_6
	note A#5
	note A_5
	rest
	snd_length_off
	snd_env $53
	rest 7
	snd_call_6 Song05_7AE6
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A#5, 12
	rest 12
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A_5, 12
	rest 5
	snd_duty50_env $50
	note G_5, 48
	note F_5, 48
	note E_5, 48
	note C#5, 24
	note C#5, 24
	snd_end

Song05_7A4D:
	snd_length_8
	note A_5
	note F_5
	note A#5
	note A#5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	snd_length_off
	snd_ret

Song05_7A5C:
	snd_length_4
	note A_5
	rest
	snd_vol_alt $37
	note F_5
	note A_5
	note A#5
	note F_5
	note A#5
	note A#5
	note F_5
	note A#5
	note A_5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	note A_5
	note F_5
	note A#5
	note A_5
	note G_5
	note A#5
	note A#5
	note G_5
	note A#5
	note A_5
	note G_5
	note A#5
	note A#5
	note G_5
	note A_5
	note A#5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	note A#5
	note F_5
	note A_5
	note A_5
	note F_5
	note A#5
	note A_5
	note G_5
	note A#5
	note A#5
	note G_5
	note A#5
	note A_5
	note G_5
	note A#5
	note A#5
	note G_5
	note A_5
	note A#5
	note F_5
	note A_5
	note A_5
	note F_5
	note A_5
	note A#5
	note F_5
	note A_5
	note A_5
	note F_5
	snd_length_off
	snd_vol_alt_off
	snd_ret

Song05_7AAA:
	snd_length_4
	snd_vol_alt $37
	note G#5
	note A_5
	note E_5
	note G#5
	note G#5
	note E_5
	note B_5
	note G#5
	note G#5
	note B_5
	note B_5
	note G#5
	note C#6
	note B_5
	note A_5
	note C#6
	note C#6
	note A_5
	note C#6
	note C#6
	note A_5
	note C#6
	note C#6
	note A_5
	snd_length_off
	snd_vol_alt_off
	snd_ret

Song05_7AC8:
	snd_length_4
	snd_vol_alt $37
	note G#5
	note A_5
	note E_5
	note G#5
	note G#5
	note G#5
	note G#5
	note G#5
	note E_5
	note G#5
	note G#5
	note G#5
	note A_5
	note G#5
	note E_5
	note A_5
	note A_5
	note E_5
	note A_5
	note G#5
	note E_5
	note A_5
	note A_5
	note E_5
	snd_length_off
	snd_vol_alt_off
	snd_ret

Song05_7AE6:
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A_5, 12
	rest 12
	snd_ret

Song05_Ch3:
	snd_length 96
	rest
	rest
	rest
	rest
	rest
	rest
	snd_length_off
	snd_duty_env_len $80, $40, $80
	snd_wave $20	; wave 2
	snd_vol_4
	snd_transpose_12
	note D_2, 96
	note G_2, 72
	note F_2, 12
	note D_2, 12
	note G_2, 18
	rest 6
	note G_2, 18
	rest 6
	note D_2, 20
	rest 4
	note F_2, 20
	rest 4
	note G#2, 24
	note B_2, 24
	note C#3, 24
	note A_2, 24
	note G_2, 20
	rest 4
	note G_2, 20
	note G_2, 4
	note D_3, 20
	rest 4
	note D_3, 20
	rest 4
	note D#2, 20
	rest 4
	note D#2, 20
	rest 4
	note A#2, 20
	rest 4
	note A#2, 20
	rest 4
	note C_3, 20
	rest 4
	note C_3, 20
	rest 4
	note G_2, 20
	rest 4
	note G_2, 20
	rest 4
	note E_2, 20
	rest 4
	note E_2, 20
	rest 4
	note A_2, 20
	rest 4
	note A_2, 20
	rest 4
	snd_wave $30	; wave 3
	note D_2, 48
	note F_2, 48
	note D_2, 40
	note A#2, 8
	note A_2, 48
	note D_2, 40
	note E_2, 8
	note F_2, 48
	note G_2, 24
	note F_2, 16
	note E_2, 8
	note F_2, 24
	note D_2, 24
	rest 12
	note G_2, 12
	note A_2, 12
	note A#2, 12
	note A_2, 16
	note F_2, 8
	note D_2, 24
	note E_2, 24
	note F_2, 12
	note G_2, 12
	note A#2, 24
	note A_2, 24
	snd_end

Song05_Ch4:
	snd_call 14, Song05_7BB9
	snd_call_8 Song05_7BA1
	snd_end

Song05_7BA1:
	snd_length_4
	snd_env $82
	note B_5
	rest
	snd_env $21
	note NOISE_5
	snd_env $31
	note NOISE_5
	snd_env $41
	note NOISE_5
	snd_env $51
	note NOISE_5
	snd_env $72
	note NOISE_5
	snd_length_off
	rest 20
	snd_ret

Song05_7BB9:
	rest 96
	snd_ret

Song04_Ch1:
	rest 8

Song04_7BBE:
	snd_duty12_env $82
	snd_length_2
	snd_call_2 Song04_7C0F
	snd_call_1 Song04_7C30
	snd_call_1 Song04_7C30
	snd_call_1 Song04_7C46
	snd_call_1 Song04_7C51
	snd_length_off
	snd_vol_alt_off
	snd_duty25_env $63
	snd_length_8
	snd_call_4 Song04_7C16
	snd_call_2 Song04_7C19
	snd_call_6 Song04_7C16
	snd_call_2 Song04_7C19
	snd_call_2 Song04_7C16
	snd_call_4 Song04_7C1C
	note D_5
	note D_5
	note C_5
	note D_5
	note E_5
	note C_5
	note A_4
	note C_5
	snd_call_4 Song04_7C1C
	note D_5
	note D_5
	note C_5
	note D_5
	snd_call_4 Song04_7C1F
	note E_5
	note B_4
	note E_5
	note B_4
	snd_length_off
	snd_duty50_env $63
	snd_length_2
	snd_call_2 Song04_7C22
	snd_call_2 Song04_7C29
	snd_call_2 Song04_7C22
	snd_length_off
	snd_vol_alt_off
	snd_jump_back Song04_7BBE
	snd_end	; never reached

Song04_7C0F:
	snd_call_1 Song04_7C30
	snd_call_1 Song04_7C3B
	snd_ret

Song04_7C16:
	note C_5
	note A_4
	snd_ret

Song04_7C19:
	note B_4
	note G#4
	snd_ret

Song04_7C1C:
	note E_5
	note C_5
	snd_ret

Song04_7C1F:
	note D_5
	note B_4
	snd_ret

Song04_7C22:
	snd_call_1 Song04_7C5C
	snd_call_1 Song04_7C67
	snd_ret

Song04_7C29:
	snd_call_1 Song04_7C72
	snd_call_1 Song04_7C7D
	snd_ret

Song04_7C30:
	note B_4
	rest
	snd_vol_alt $38
	note E_4
	note B_4
	note C_5
	note E_4
	note E_4
	note A_4
	snd_ret

Song04_7C3B:
	snd_vol_alt $38
	note B_4
	note E_4
	note E_4
	note B_4
	note A_4
	note E_4
	note E_4
	note A_4
	snd_ret

Song04_7C46:
	snd_vol_alt $38
	note D_5
	note E_4
	note E_4
	note D_5
	note C_5
	note E_4
	note E_4
	note C_5
	snd_ret

Song04_7C51:
	snd_vol_alt $38
	note D_5
	note E_4
	note E_4
	note D_5
	note E_5
	note E_4
	note E_4
	note E_5
	snd_ret

Song04_7C5C:
	note F_5
	rest
	snd_vol_alt $36
	note D_5
	note F_5
	note A_4
	note D_5
	note F_4
	note A_4
	snd_ret

Song04_7C67:
	snd_vol_alt $38
	note F_5
	note F_4
	note C_5
	note F_5
	note A_4
	note C_5
	note F_4
	note A_4
	snd_ret

Song04_7C72:
	snd_vol_alt $38
	note B_4
	note F_4
	note E_4
	note B_4
	note C_5
	note E_4
	note E_4
	note C_5
	snd_ret

Song04_7C7D:
	snd_vol_alt $38
	note B_4
	note F_4
	note E_4
	note B_4
	note A_4
	note E_4
	note E_4
	note A_4
	snd_ret

Song04_Ch2:
	rest 8

Song04_7C8A:
	snd_duty50_env $70
	rest 64
	rest 64
	snd_call_1 Song04_7D11
	note G#3, 10
	rest 2
	note G#3, 4
	note A_3, 8
	note B_3, 8
	note A_3, 16
	note E_3, 16
	snd_call_1 Song04_7D11
	note G#3, 10
	rest 2
	note G#3, 4
	note A_3, 8
	note B_3, 8
	note A_3, 32
	snd_duty12_env $70
	snd_call_1 Song04_7D20
	note G#4, 10
	rest 2
	note G#4, 4
	snd_length_8
	note A_4
	note B_4
	note A_4
	note E_4
	note A_4
	rest
	snd_length_off
	snd_call_1 Song04_7D20
	note G#4, 10
	rest 2
	note G#4, 4
	snd_length_8
	note A_4
	note G#4
	rest
	note A_4
	note B_4
	note A_4
	snd_length_off
	note G#4, 10
	rest 2
	note G#4, 4
	snd_length_8
	note A_4
	note B_4
	rest
	note C_5
	note D_5
	note E_5
	snd_length_off
	snd_duty25_env $70
	rest 8
	snd_length_2
	note D_4
	rest
	note A#2
	rest
	snd_length_off
	note D_4, 16
	rest 8
	snd_length_2
	note C_4
	rest
	note C_4
	rest
	snd_length_off
	note C_4, 16
	rest 64
	rest 8
	snd_length_2
	note D_4
	rest
	note D_4
	rest
	snd_length_off
	note D_4, 16
	rest 8
	snd_length_2
	note C_4
	rest
	note C_4
	rest
	snd_length_off
	note C_4, 16
	snd_jump_back Song04_7C8A
	snd_end	; never reached

Song04_7D11:
	note A_3, 10
	rest 2
	note A_3, 4
	note C_4, 8
	note A_3, 8
	note C_4, 24
	note A_3, 8
	snd_ret

Song04_7D20:
	note A_4, 10
	rest 2
	note A_4, 4
	note C_5, 8
	note A_4, 8
	note C_5, 24
	note A_4, 8
	snd_ret

Song04_Ch3:
	snd_duty_env_len $01, $40, $80
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 8

Song04_7D39:
	note E_2, 14
	rest 2
	note E_2, 30
	rest 2
	note E_2, 30
	rest 2
	note E_2, 14
	rest 2
	note E_2, 10
	rest 2
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	note E_2, 4
	note A_2, 96
	note A_2, 96
	note E_2, 32
	note A_2, 22
	rest 2
	note A_2, 4
	note A_2, 4
	note A_2, 8
	note A_2, 8
	rest 8
	snd_length_4
	note A_2
	note A_2
	note A_2
	note A_2
	snd_length_off
	note A_2, 6
	rest 18
	note A_2, 8
	note A_2, 8
	rest 8
	snd_length_4
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	rest
	note A_2
	note A_2
	note A_2
	rest
	snd_length_off
	note A_2, 8
	note A_2, 8
	rest 8
	snd_length_4
	note A_2
	note A_2
	note A_2
	note A_2
	snd_length_off
	note A_2, 6
	rest 18
	note E_2, 8
	note E_2, 8
	rest 8
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	rest
	snd_length_off
	note E_2, 8
	note E_2, 4
	note E_2, 4
	note E_2, 8
	note E_2, 8
	rest 8
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	rest
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	note D_2, 32
	note F_2, 32
	note E_2, 46
	rest 2
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	note D_2, 32
	note F_2, 26
	rest 2
	note F_2, 4
	snd_jump_back Song04_7D39
	snd_end	; never reached

Song04_Ch4:
	snd_env $81
	note NOISE_13, 4
	note NOISE_13, 4

Song04_7DDA:
	note NOISE_13, 16
	note NOISE_13, 32
	note NOISE_13, 32
	note NOISE_13, 16
	note NOISE_13, 12
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_off
	note NOISE_13, 8
	rest 8
	rest 48
	rest 128
	rest 56
	note NOISE_13, 4
	note NOISE_13, 4
	note NOISE_13, 8
	note NOISE_13, 8
	rest 8
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_off
	rest 20
	note NOISE_13, 8
	note NOISE_13, 8
	rest 8
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	rest
	note NOISE_13
	note NOISE_13
	note NOISE_13
	rest
	snd_length_off
	note NOISE_13, 8
	note NOISE_13, 8
	rest 8
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_off
	rest 20
	note NOISE_13, 8
	note NOISE_13, 8
	rest 8
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	rest
	snd_length_off
	note NOISE_13, 8
	note NOISE_13, 4
	note NOISE_13, 4
	note NOISE_13, 8
	note NOISE_13, 8
	rest 8
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	rest
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_off
	note NOISE_13, 32
	note NOISE_13, 32
	note NOISE_13, 48
	snd_length_4
	note NOISE_13
	note NOISE_13
	note NOISE_13
	note NOISE_13
	snd_length_off
	note NOISE_13, 32
	note NOISE_13, 28
	note NOISE_13, 4
	snd_jump_back Song04_7DDA
	snd_end	; never reached

Song02_Ch1:
	snd_duty12_env $52
	snd_length_2
	snd_call_1 Song02_7E83
	snd_call 7, Song02_7E90
	snd_call_1 Song02_7E9B
	snd_call_3 Song02_7EA6
	snd_call_2 Song02_7EB1
	snd_call_1 Song02_7EBC
	snd_call_1 Song02_7EC7
	snd_length_off
	snd_env $87
	note F_6, 20
	snd_end

Song02_7E83:
	snd_env $82
	note C_6
	rest
	snd_vol_alt $37
	note G_5
	note C_6
	note F_5
	note G_5
	note G_5
	note F_5
	snd_ret

Song02_7E90:
	snd_vol_alt $37
	note C_6
	note G_5
	note G_5
	note C_6
	note F_5
	note G_5
	note G_5
	note F_5
	snd_ret

Song02_7E9B:
	snd_vol_alt $37
	note C_6
	note G_5
	note G#5
	note C_6
	note G_5
	note G#5
	note G#5
	note G_5
	snd_ret

Song02_7EA6:
	snd_vol_alt $37
	note C_6
	note G#5
	note G#5
	note C_6
	note G_5
	note G#5
	note G#5
	note G_5
	snd_ret

Song02_7EB1:
	snd_vol_alt $37
	note C_6
	note G#5
	note F_5
	note C_6
	note G_5
	note F_5
	note F_5
	note G_5
	snd_ret

Song02_7EBC:
	snd_vol_alt $37
	note C_6
	note F_5
	note F_5
	note C_6
	note G_5
	note F_5
	note F_5
	note G_5
	snd_ret

Song02_7EC7:
	snd_vol_alt $37
	note A_5
	note F_5
	note F_5
	note A_5
	note A_5
	note F_5
	note C_6
	note A_5
	snd_ret

Song02_Ch2:
	snd_duty50_env $70
	note G_3, 64
	note A#3, 64
	note G#3, 32
	note A#3, 10
	note G#3, 10
	note A#3, 10
	rest 2
	note A_3, 62
	rest 2
	note A_3, 20
	snd_end

Song02_Ch3:
	snd_duty_env_len $00, $40, $80
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	note C_2, 64
	note C_3, 64
	note C#2, 32
	note D#2, 32
	snd_call_4 Song02_7EFF
	note F_2, 20
	snd_end

Song02_7EFF:
	note F_2, 8
	note C_2, 8
	snd_ret

Song02_Ch4:
	snd_env $81
	snd_call_3 Song02_7F0E
	snd_call 5, Song02_7F25
	snd_end

Song02_7F0E:
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	rest 8
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	rest
	snd_length_off
	snd_ret

Song02_7F25:
	snd_env $82
	note G_3, 16
	snd_ret

	; $7F2A-$7FFF: not referenced (old data and fill)
	db $80, $83, $00, $06, $00, $BD, $65, $87, $02, $56, $45, $00, $A1, $48, $40, $44
	db $00, $A7, $08, $21, $08, $3E, $61, $89, $00, $20, $82, $06, $50, $80, $08, $00
	db $02, $C0, $10, $16, $08, $6B, $09, $50, $A0, $00, $10, $BF, $00, $3D, $00, $06
	db $58, $01, $10, $07, $80, $8D, $06, $59, $00, $48, $00, $13, $04, $A4, $0A, $07
	db $00, $1E, $A4, $20, $34, $A8, $87, $24, $10, $B2, $00, $08, $00, $40, $0C, $2C
	db $00, $1F, $00, $40, $60, $B9, $FD, $DF, $8F, $FF, $9A, $7E, $59, $EF, $B7, $FD
	db $8E, $FF, $2B, $FF, $73, $FF, $FE, $FF, $BC, $FF, $EE, $FF, $3F, $FE, $5E, $FF
	db $46, $7F, $6C, $FF, $B8, $FF, $C1, $FE, $A5, $5F, $FE, $FB, $AA, $8F, $FB, $FF
	db $7E, $DF, $ED, $FF, $05, $FF, $DF, $BE, $FA, $FD, $FC, $FE, $74, $F7, $7A, $57
	db $55, $FF, $ED, $BF, $76, $FF, $FF, $3B, $BF, $F7, $FD, $FF, $0B, $EF, $AA, $FF
	db $FD, $DF, $FA, $BB, $AF, $DF, $7B, $D7, $7E, $FF, $3D, $AE, $4B, $FF, $DF, $FB
	db $59, $FB, $31, $F7, $CF, $FF, $5D, $EF, $1A, $FE, $E3, $D9, $A9, $ED, $F2, $FF
	db $56, $9D, $ED, $FF, $D2, $DF, $FE, $FB, $F5, $FF, $6F, $F9, $4E, $7E, $C6, $FF
	db $7E, $BF, $36, $DE, $62, $FF


SECTION "DKL2 WRAM music", ROMX[$754E], BANK[$1F]
; Copied to $D000 ($A80 bytes) by the bank-0 routine at $3747 before these songs play.

LOAD "DKL2 WRAM music copy", WRAMX[$D000], BANK[1]

Song19_Ch1:
	snd_duty50_env $73
	note C_5, 4
	note D#5, 5
	note E_5, 3
	note D#5, 5
	note E_5, 3
	note D_5, 5
	note C_5, 3
	note B_4, 5
	note G#4, 3
	note A_4, 5
	note A_5, 8
	note G_5, 4
	note A_5, 15

Song19_D01C:
	snd_duty50_env $72
	rest 8
	note A_4, 5
	note C_5, 3
	note D#5, 5
	note E_5, 3
	rest 5
	note G#4, 3
	note A_4, 5
	note C_5, 3
	note D#5, 5
	note E_5, 19
	note G_2, 8
	note A_4, 5
	note C_5, 3
	note D#5, 5
	note E_5, 3
	note D_5, 5
	note C_5, 3
	note D_5, 5
	snd_duty12_env $73
	note A#4, 3
	note B_4, 5
	note D_5, 3
	note B_4, 5
	note A_4, 3
	note G#4, 8
	snd_duty50_env $72
	rest 8
	note G#4, 5
	note A_4, 3
	note B_4, 5
	note D_5, 3
	rest 5
	note E_4, 3
	note G#4, 5
	note A_4, 3
	note B_4, 5
	note D_5, 16
	note C_5, 3
	note D#5, 5
	note E_5, 3
	note D#5, 5
	note E_5, 3
	note D#5, 5
	note D_5, 3
	note C_5, 5
	note B_4, 3
	note C_5, 5
	snd_duty50_env $83
	note E_3, 3
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 3
	note D#4, 5
	note E_4, 3
	note C_4, 8
	snd_duty25_env $83
	note A_5, 5
	note C_6, 3
	note D#6, 5
	note E_6, 3
	rest 4
	note G_6, 2
	note G#6, 2
	note A_6, 8
	note D_6, 8
	note C_6, 5
	note A_5, 3
	rest 4
	note C_6, 2
	note D#6, 2
	note E_6, 3
	note C_6, 3
	note D#6, 2
	note E_6, 3
	note C_6, 3
	note D#6, 2
	note A_6, 3
	note D#6, 3
	note C_6, 2
	note A_6, 3
	note D_6, 3
	note C_6, 2
	note D_6, 5
	snd_duty50_env $72
	note A#4, 3
	note B_4, 5
	note D_5, 3
	note B_4, 5
	note A_4, 3
	note G#4, 8
	snd_duty25_env $83
	rest 8
	note G#5, 3
	note A_5, 3
	note A#5, 2
	note B_5, 5
	note D_6, 3
	note D#6, 5
	note E_6, 3
	note G#6, 5
	note E_6, 3
	note D#6, 5
	note E_6, 3
	note D_6, 5
	note B_5, 3
	note A_5, 5
	snd_duty50_env $72
	note C_5, 3
	note D#5, 5
	note E_5, 3
	note D#5, 5
	note E_5, 3
	note D#5, 5
	note D_5, 3
	note C_5, 5
	note B_4, 3
	note C_5, 5
	snd_duty25_env $83
	note E_5, 3
	note G_5, 3
	note G#5, 3
	note A_5, 2
	note E_5, 5
	note D#5, 3
	note D_5, 5
	snd_duty50_env $72
	note C_5, 3
	note D#5, 5
	note E_5, 3
	note D#5, 5
	note E_5, 3
	note D_5, 5
	note C_5, 3
	note B_4, 5
	note G#4, 3
	note A_4, 5
	note A_5, 8
	note G_5, 4
	note A_5, 15
	snd_jump Song19_D01C
	snd_end	; never reached

Song19_Ch2:
	snd_duty25_env $73
	note A_3, 8
	note C_4, 12
	note C_4, 8
	note B_3, 8
	rest 5
	note C_4, 11
	note C_4, 16

Song19_D14C:
	snd_call_2 Song19_D16C
	snd_call_1 Song19_D173
	snd_length_8
	note C_4
	note C_4
	note B_3
	note B_3
	snd_length_off
	note A_3, 5
	note C_4, 11
	note C_4, 8
	note B_3, 8
	snd_call_2 Song19_D16C
	snd_call_1 Song19_D173
	snd_call_2 Song19_D18E
	snd_jump_back Song19_D14C
	snd_end	; never reached

Song19_D16C:
	rest 5
	note C_4, 11
	note C_4, 16
	snd_ret

Song19_D173:
	snd_duty25_env $60
	note C_4, 32
	snd_duty25_env $73
	rest 5
	note B_3, 11
	note B_3, 8
	note B_3, 8
	rest 5
	note C_4, 11
	note B_3, 16
	rest 5
	note B_3, 11
	note C_4, 16
	snd_ret

Song19_D18E:
	snd_length_8
	note C_4
	note C_4
	note B_3
	note B_3
	snd_length_off
	note A_3, 32
	snd_ret

Song19_Ch3:
	snd_duty_env_len $D0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	note A_2, 4
	snd_length_8
	snd_call_1 Song19_D1C4

Song19_D1A5:
	snd_length_8
	snd_call_1 Song19_D1CD
	snd_call_1 Song19_D1D6
	snd_call_3 Song19_D1DF
	snd_length_off
	snd_call_1 Song19_D1E4
	snd_length_8
	snd_call_1 Song19_D1CD
	snd_call_1 Song19_D1D6
	snd_call_2 Song19_D1DF
	snd_call_2 Song19_D1EF
	snd_length_off
	snd_jump_back Song19_D1A5
	snd_end	; never reached

Song19_D1C4:
	note E_2
	note E_2
	note F#2
	note G#2
	note A_2
	note E_2
	note F#2
	note G#2
	snd_ret

Song19_D1CD:
	note A_2
	note A_2
	note E_2
	note E_2
	note A_2
	note E_2
	note F#2
	note G#2
	snd_ret

Song19_D1D6:
	note A_2
	note A_2
	note C_3
	note C_3
	note B_2
	note G#2
	note A_2
	note B_2
	snd_ret

Song19_D1DF:
	note E_2
	note G#2
	note A_2
	note B_2
	snd_ret

Song19_D1E4:
	note A_2, 5
	note A_2, 3
	note E_2, 8
	note F#2, 8
	note G#2, 8
	snd_ret

Song19_D1EF:
	note F_2
	note F_2
	note G#2
	note G#2
	note A_2
	note E_2
	note F#2
	note G#2
	snd_ret

Song19_Ch4:
	snd_env $82
	note NOISE_5, 4
	note NOISE_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3
	note B_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3
	note B_5, 8
	note NOISE_5, 5
	note NOISE_5, 3
	snd_env $82
	note NOISE_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3

Song19_D21C:
	snd_call 34, Song19_D233
	snd_env $81
	note B_5, 8
	note NOISE_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3
	snd_jump_back Song19_D21C
	snd_end	; never reached

Song19_D233:
	snd_env $82
	note B_5, 8
	snd_env $52
	note NOISE_2, 5
	snd_env $51
	note NOISE_2, 3
	snd_ret

Song25_Ch1:
	rest 32

Song25_D242:
	snd_call_2 Song25_D2AE
	snd_duty12_env $56
	snd_call_1 Song25_D2DE
	snd_length_8
	snd_call_1 Song25_D2E7
	snd_length_off
	rest 16
	note A#4, 8
	rest 16
	note A#4, 8
	snd_length_8
	snd_call_1 Song25_D2E7
	snd_length_off
	snd_call_1 Song25_D2DE
	snd_length_8
	snd_call_1 Song25_D2E7
	snd_length_off
	snd_length_8
	snd_duty25_env $55
	note C_4
	note E_4
	note G_4
	note A#4
	note G_4
	note E_4
	note E_4
	note G_4
	note A#4
	note C_5
	note A#4
	note G_4
	note G_4
	note A#4
	note C_5
	note E_5
	note C_5
	note A#4
	note A#4
	note C_5
	note E_5
	note G_5
	note A#5
	note C_6
	snd_length_off
	snd_call_2 Song25_D2AE
	snd_duty12_env $85
	snd_call_2 Song25_D2EE
	snd_call_2 Song25_D2F3
	note F_5, 8
	note G_5, 8
	note G#5, 8
	note G_5, 24
	snd_call_2 Song25_D2EE
	snd_call_1 Song25_D2F3
	note C#6, 8
	note C_6, 8
	note A#5, 8
	note C_6, 16
	note G#5, 8
	note G#5, 8
	note A#5, 8
	note C_6, 8
	note A#5, 24
	snd_jump_back Song25_D242
	snd_end	; never reached

Song25_D2AE:
	snd_duty25_env $76
	snd_length_8
	note C_4
	note F_4
	note G#4
	note C_5
	note G#4
	note F_4
	note C#5
	snd_length_4
	snd_duty50_env $77
	note G_5
	note G#5
	note A#5
	note C_6
	note C#6
	note C_6
	note A#5
	note G#5
	snd_length_8
	note G_5
	snd_duty25_env $67
	note C_4
	note F_4
	note G#4
	note C_5
	note G#4
	note F_4
	note A#4
	snd_length_4
	snd_duty50_env $77
	note E_5
	note F_5
	note G_5
	note G#5
	note A#5
	note G#5
	note G_5
	note F_5
	snd_length_8
	note E_5
	snd_pan_both
	snd_length_off
	snd_ret

Song25_D2DE:
	rest 16
	note C_5, 8
	rest 16
	note C_5, 8
	snd_ret

Song25_D2E7:
	rest
	note C_5
	note C_5
	note C_5
	note C_5
	note C_5
	snd_ret

Song25_D2EE:
	note G#5, 16
	note F_5, 8
	snd_ret

Song25_D2F3:
	note A#5, 8
	note G#5, 8
	note G_5, 8
	note G#5, 16
	note F_5, 8
	snd_ret

Song25_Ch2:
	snd_duty50_env $87
	rest 32

Song25_D302:
	snd_call_2 Song25_D33C
	snd_duty50_env $85
	snd_call_1 Song25_D36C
	note E_3, 16
	note E_3, 8
	note F_3, 16
	note G_3, 8
	note F_3, 24
	note C_3, 24
	snd_call_1 Song25_D36C
	note E_3, 16
	note E_3, 8
	note F_3, 16
	note E_3, 24
	note F_3, 8
	note G_3, 16
	note F_3, 8
	note E_3, 16
	note E_3, 8
	note F_3, 16
	note G_3, 32
	note G#3, 24
	snd_duty50_env $87
	snd_call_2 Song25_D33C
	snd_call_2 Song25_D349
	snd_jump_back Song25_D302
	snd_end	; never reached

Song25_D33C:
	rest 24
	note C_4, 24
	note C#4, 48
	rest 24
	note C_4, 24
	note A#3, 48
	snd_ret

Song25_D349:
	snd_duty12_env $85
	note C_4, 16
	note C_4, 8
	note C_4, 16
	note C_4, 8
	note C#4, 16
	note C#4, 8
	note C_4, 16
	note C_4, 8
	note C#4, 16
	note C#4, 8
	note C_4, 16
	note C_4, 8
	note G#3, 16
	note G#3, 8
	note G_3, 16
	note G_3, 8
	snd_ret

Song25_D36C:
	note F_3, 16
	note F_3, 8
	note G#3, 16
	note F_3, 8
	note G#3, 40
	note F_3, 8
	snd_ret

Song25_Ch3:
	snd_duty_env_len $A0, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 32

Song25_D383:
	snd_call_8 Song25_D3BF
	snd_call_1 Song25_D402
	snd_call_1 Song25_D3F9
	snd_length_8
	snd_call_1 Song25_D3F2
	snd_length_off
	snd_call_1 Song25_D402
	rest 192
	snd_call_8 Song25_D3BF
	snd_call_1 Song25_D3C8
	note G#3, 16
	note G#3, 8
	note G#3, 16
	note G#3, 8
	note A#3, 16
	note A#3, 8
	note G#3, 16
	note G#3, 8
	note C#3, 8
	note C_3, 8
	note A#2, 8
	note G#2, 24
	note F_2, 24
	note G_2, 8
	note E_2, 8
	note G_2, 8
	snd_jump_back Song25_D383
	snd_end	; never reached

Song25_D3BF:
	note F_2, 24
	note F_2, 8
	note F_2, 8
	note F_2, 8
	snd_ret

Song25_D3C8:
	note G#3, 16
	note G#3, 8
	note G#3, 16
	note G#3, 8
	note A#3, 16
	note A#3, 8
	note G#3, 16
	note G#3, 8
	note A#3, 16
	note A#3, 8
	note G#3, 16
	note G#3, 8
	note F_3, 16
	note F_3, 8
	note E_3, 16
	note E_3, 8
	snd_ret

Song25_D3E9:
	rest 16
	note G#4, 8
	rest 16
	note G#4, 8
	snd_ret

Song25_D3F2:
	rest
	note G#4
	note G#4
	note G#4
	note G#4
	note G#4
	snd_ret

Song25_D3F9:
	rest 16
	note G_4, 8
	rest 16
	note G_4, 8
	snd_ret

Song25_D402:
	snd_call_1 Song25_D3E9
	snd_length_8
	snd_call_1 Song25_D3F2
	snd_length_off
	snd_ret

Song25_Ch4:
	snd_call_2 Song25_D450
	snd_env $82
	snd_length_2
	note B_5
	note B_5
	note B_5
	note B_5
	snd_length_8
	note B_5
	note B_5
	note B_5
	snd_length_off
	note B_5, 16
	snd_env $72
	snd_call_3 Song25_D479
	note NOISE_5, 24
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 8
	snd_call_1 Song25_D48A
	note NOISE_5, 8
	snd_env $82
	snd_length_2
	note B_5
	note B_5
	note B_5
	note B_5
	snd_call_2 Song25_D450
	snd_env $82
	snd_call_1 Song25_D45B
	rest 80
	rest 96
	rest 96
	rest 64
	snd_jump_back Song25_Ch4
	snd_end	; never reached

Song25_D450:
	snd_env $82
	snd_call_1 Song25_D45B
	snd_env $72
	snd_call_3 Song25_D46A
	snd_ret

Song25_D45B:
	snd_length_2
	note B_5
	note B_5
	note B_5
	note B_5
	snd_length_off
	note B_5, 8
	note B_5, 8
	note B_5, 8
	note B_5, 16
	snd_ret

Song25_D46A:
	snd_length_2
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 16
	snd_ret

Song25_D479:
	note NOISE_5, 24
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 24
	snd_ret

Song25_D48A:
	note NOISE_5, 4
	note NOISE_5, 4
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 8
	snd_ret

Song28_Ch1:
	snd_duty25_env $46
	rest 4
	snd_call_3 Song28_D4F6
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A_5, 20
	rest 192
	rest 192
	snd_duty50_env $56
	snd_call_2 Song28_D4F6
	snd_call_1 Song28_D501
	snd_call_1 Song28_D4F6
	snd_call_1 Song28_D501
	snd_call_1 Song28_D4F6
	snd_call_1 Song28_D50C
	snd_call_1 Song28_D4F6
	snd_duty12_env $85
	rest 32
	note A#5, 8
	note A#5, 8
	note A#5, 32
	note A_5, 8
	note G_5, 8
	note A_5, 96
	rest 32
	note A#5, 8
	note A#5, 8
	note A#5, 32
	note A_5, 8
	note G_5, 8
	note A_5, 32
	note A_5, 8
	note A_5, 8
	note A_5, 32
	note A_5, 8
	note A_5, 8
	note A_5, 24
	note G_5, 24
	note F_5, 24
	note E_5, 24
	snd_jump_back Song28_Ch1
	snd_end	; never reached

Song28_D4F6:
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A_5, 24
	snd_ret

Song28_D501:
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A#5, 24
	snd_ret

Song28_D50C:
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note G#5, 24
	snd_ret

Song28_Ch2:
	snd_duty12_env $76
	snd_call_4 Song28_D543
	snd_duty25_env $55
	snd_call_2 Song28_D537
	snd_duty50_env $55
	snd_length_8
	snd_call_2 Song28_D581
	note A_4
	note C#5
	note E_5
	note G_5
	note E_5
	note C#5
	note A_4
	note C#5
	note E_5
	note G_5
	note E_5
	note C#5
	snd_length_off
	snd_jump_back Song28_Ch2
	snd_end	; never reached

Song28_D537:
	snd_duty25_env $55
	snd_call_1 Song28_D54E
	snd_call_2 Song28_D55F
	snd_call_1 Song28_D570
	snd_ret

Song28_D543:
	rest 8
	snd_length_4
	note D_5
	note E_5
	note F_5
	note G_5
	snd_length_off
	note A_5, 24
	snd_ret

Song28_D54E:
	note D_4, 16
	note F_4, 8
	note A_4, 16
	note D_5, 8
	note F_5, 16
	note D_5, 8
	note A_4, 16
	note F_4, 8
	snd_ret

Song28_D55F:
	note G_4, 16
	note A#4, 8
	note D_5, 16
	note G_5, 8
	note F_5, 16
	note D_5, 8
	note A_4, 16
	note F_4, 8
	snd_ret

Song28_D570:
	note E_4, 16
	note G#4, 8
	note B_4, 16
	note E_5, 8
	note A_5, 16
	note G_5, 8
	note E_5, 16
	note C#5, 8
	snd_ret

Song28_D581:
	note A#4
	note D_5
	note F_5
	note A#5
	note F_5
	note D_5
	note A#4
	note D_5
	note G_5
	note A#5
	note G_5
	note D_5
	note A_4
	note C#5
	note E_5
	note G_5
	note E_5
	note C#5
	note A_4
	note C#5
	note E_5
	note G_5
	note E_5
	note C#5
	snd_ret

Song28_Ch3:
	snd_duty_env_len $20, $40, $40
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4

Song28_D5A2:
	note D_2, 48
	note F_2, 48
	note D_2, 40
	note A#2, 8
	note A_2, 48
	note D_2, 40
	note E_2, 8
	note F_2, 48
	note G_2, 24
	note F_2, 16
	note E_2, 8
	note F_2, 24
	note D_2, 24
	note G_2, 24
	note A_2, 16
	note A#2, 8
	note A_2, 24
	note F_2, 24
	note E_2, 24
	note F_2, 12
	note D_2, 12
	note E_2, 48
	note D_2, 40
	note E_2, 8
	note F_2, 48
	note G_2, 24
	note F_2, 16
	note E_2, 8
	note F_2, 24
	note D_2, 24
	note G_2, 24
	note A_2, 16
	note A#2, 8
	note A_2, 24
	note F_2, 24
	note E_2, 24
	note F_2, 12
	note G_2, 12
	note A_2, 48
	snd_duty_env_len $20, $40, $80
	snd_vol_6
	note D_4, 48
	note D_4, 48
	note C#4, 96
	note D_4, 48
	note D_4, 48
	snd_duty_env_len $20, $40, $40
	snd_vol_4
	snd_length 24
	note A_2
	note A#2
	note A_2
	note G_2
	note A_2
	note G_2
	note F_2
	note E_2
	snd_length_off
	snd_jump_back Song28_D5A2
	snd_end	; never reached

Song28_Ch4:
	snd_call_4 Song28_D63A
	rest 192
	rest 192
	snd_call_4 Song28_D63A
	snd_env $81
	note B_5, 8
	snd_env $61
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 16
	snd_env $81
	note B_5, 8
	snd_call_3 Song28_D63A
	rest 192
	rest 192
	rest 96
	snd_jump_back Song28_Ch4
	snd_end	; never reached

Song28_D63A:
	snd_env $81
	note B_5, 8
	snd_env $61
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 24
	snd_ret

Song36_Ch1:
	snd_length_8
	snd_call_16 Song36_D6D1
	snd_length_off
	snd_duty50_env $60
	note F_5, 12
	note E_5, 12
	note D_5, 8
	snd_vibrato_delay 4, 1, 1, 2
	note D_5, 24
	snd_vibrato_off
	note D_5, 4
	note E_5, 4
	note F_5, 12
	note E_5, 12
	note D_5, 8
	note E_5, 12
	note F_5, 12
	note A_5, 8
	snd_vibrato_delay 4, 1, 1, 2
	note A_5, 24
	snd_vibrato_off
	note F#5, 2
	note G_5, 2
	note F#5, 4
	snd_vibrato_delay 4, 1, 1, 2
	note D_5, 32
	snd_vibrato_off
	snd_call_1 Song36_D6EA
	snd_duty50_env $60
	note F_5, 12
	note E_5, 12
	note D_5, 8
	snd_vibrato_delay 4, 1, 1, 2
	note D_5, 24
	snd_vibrato_off
	note D_5, 4
	note E_5, 4
	note F_5, 12
	note G_5, 12
	note F_5, 8
	note G_5, 16
	note F_5, 8
	note G_5, 8
	snd_vibrato_delay 4, 1, 1, 8
	note A_5, 64
	snd_vibrato_off
	snd_call_1 Song36_D6EA
	snd_duty50_env $50
	snd_call_1 Song36_D700
	note C_5, 8
	snd_vibrato_delay 4, 1, 1, 8
	note D_5, 64
	snd_vibrato_off
	snd_call_1 Song36_D700
	note C_6, 8
	snd_vibrato_delay 4, 1, 1, 8
	note D_6, 64
	snd_vibrato_off
	snd_jump_back Song36_Ch1
	snd_end	; never reached

Song36_D6D1:
	snd_duty12_env $47
	note D_5
	snd_duty25_env $47
	note A_5
	snd_duty50_env $47
	note D_6
	snd_duty12_env $47
	note D_5
	snd_duty25_env $47
	note A_5
	snd_duty50_env $47
	note D_6
	snd_duty12_env $47
	note D_5
	snd_duty25_env $47
	note A_5
	snd_ret

Song36_D6EA:
	snd_duty25_env $73
	snd_length_8
	note F#6
	note G_6
	note F#6
	note D_6
	note F#5
	note G_5
	note A_5
	note D_6
	snd_length_off
	snd_ret

Song36_D6F7:
	snd_slide 3, 5, 8, 0, 0
	note G#5
	note A_5
	snd_ret

Song36_D700:
	rest 8
	snd_length_4
	snd_call_3 Song36_D6F7
	snd_slide 3, 5, 8, 0, 0
	note G#5
	snd_length_off
	snd_vibrato_delay 4, 1, 1, 8
	note A_5, 20
	snd_vibrato_off
	note G_5, 4
	note F_5, 4
	snd_vibrato_delay 4, 1, 1, 8
	note G_5, 24
	snd_vibrato_off
	note F_5, 8
	snd_vibrato_delay 4, 1, 1, 8
	note G_5, 32
	snd_vibrato_off
	snd_vibrato_delay 4, 1, 1, 8
	note F_5, 24
	snd_vibrato_off
	note G_5, 4
	note F_5, 4
	snd_vibrato_delay 4, 1, 1, 8
	note E_5, 24
	snd_vibrato_off
	snd_ret

Song36_Ch2:
	snd_duty50_env $75
	rest 128
	rest 128
	snd_vol_alt $47
	snd_length_4
	snd_call_1 Song36_D763
	snd_length_off
	snd_duty12_env $52
	snd_call 32, Song36_D7A4
	snd_duty50_env $75
	snd_vol_alt $47
	snd_length_4
	snd_call_2 Song36_D7C4
	snd_call_2 Song36_D763
	snd_length_off
	snd_jump_back Song36_Ch2
	snd_end	; never reached

Song36_D763:
	note A_4
	rest
	note F#4
	note A_4
	note D_4
	note F#4
	note A_4
	note D_4
	note F_4
	note A_4
	note C_4
	note F_4
	note F_4
	note C_4
	note G_4
	note F_4
	note G_4
	note G_4
	note E_4
	note G_4
	note C_4
	note E_4
	note G_4
	note C_4
	note D_4
	note G_4
	note B_3
	note D_4
	note D_4
	note B_3
	note G_4
	note D_4
	note F_4
	note G_4
	note D_4
	note F_4
	note A#3
	note D_4
	note F_4
	note A#3
	note E_4
	note F_4
	note C_4
	note E_4
	note E_4
	note C_4
	note G_4
	note E_4
	note A_4
	note G_4
	note F#4
	note A_4
	note D_4
	note F#4
	note A_4
	note D_4
	note F#4
	note A_4
	note D_4
	note F#4
	note F#4
	note D_4
	note D_4
	note F#4
	snd_ret

Song36_D7A4:
	note D_5, 8
	note D_5, 8
	snd_ret

Song36_D7A9:
	note D_4
	rest
	note A#3
	note D_4
	note D_4
	note A#3
	note F_4
	note D_4
	snd_ret

Song36_D7B2:
	note E_4
	rest
	note C_4
	note E_4
	note E_4
	note C_4
	note G_4
	note E_4
	snd_ret

Song36_D7BB:
	note F#4
	rest
	note D_4
	note F#4
	note F#4
	note D_4
	note A_4
	note F#4
	snd_ret

Song36_D7C4:
	snd_call_2 Song36_D7A9
	snd_call_2 Song36_D7B2
	snd_call_4 Song36_D7BB
	snd_ret

Song36_Ch3:
	snd_duty_env_len $A0, $40, $40
	snd_transpose_12
	snd_vol_4

Song36_D7D4:
	snd_length_8
	snd_call_8 Song36_D7E7
	snd_duty_env_len $C0, $40, $40
	snd_call_2 Song36_D821
	snd_call 32, Song36_D81E
	snd_length_off
	snd_jump_back Song36_D7D4
	snd_end	; never reached

Song36_D7E7:
	snd_wave $20	; wave 2
	note D_2
	snd_wave $60	; wave 6
	note D_2
	snd_wave $80	; wave 8
	note D_2
	snd_wave $10	; wave 1
	note D_2
	snd_wave $20	; wave 2
	note D_2
	snd_wave $80	; wave 8
	note D_2
	snd_wave $60	; wave 6
	note D_2
	snd_wave $10	; wave 1
	note D_2
	snd_wave $80	; wave 8
	note D_2
	snd_wave $20	; wave 2
	note D_2
	snd_wave $60	; wave 6
	note D_2
	snd_wave $10	; wave 1
	note D_2
	snd_wave $20	; wave 2
	note D_2
	snd_wave $80	; wave 8
	note D_2
	snd_wave $10	; wave 1
	note D_2
	snd_wave $60	; wave 6
	note D_2
	snd_ret

Song36_D818:
	note A#2
	note A#2
	snd_ret

Song36_D81B:
	note C_2
	note C_2
	snd_ret

Song36_D81E:
	note D_2
	note D_2
	snd_ret

Song36_D821:
	snd_call_4 Song36_D818
	snd_call_4 Song36_D81B
	snd_call_8 Song36_D81E
	snd_ret

Song36_Ch4:
	snd_call 32, Song36_D83B
	snd_length_8
	snd_call_4 Song36_D842
	snd_call 20, Song36_D853
	snd_length_off
	snd_jump_back Song36_Ch4
	snd_end	; never reached

Song36_D83B:
	snd_env $51
	note NOISE_2, 8
	note NOISE_2, 8
	snd_ret

Song36_D842:
	snd_env $82
	note B_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	snd_env $82
	note B_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_ret

Song36_D853:
	snd_env $82
	note B_5
	note NOISE_5
	note NOISE_5
	note B_5
	snd_env $51
	note NOISE_2
	note NOISE_2
	snd_env $82
	note NOISE_5
	snd_env $51
	note NOISE_2
	snd_ret

Song08_Ch1:
	snd_duty12_env $70
	snd_call_2 Song08_D8BC
	note F#4, 4
	note C_5, 8
	note C#5, 4
	note C_5, 8
	note G#4, 16
	note F#4, 12
	note A#4, 8
	note G#4, 12
	note D#4, 16
	note G#4, 8
	note A#4, 4
	note C_5, 8
	note C#5, 4
	note C_5, 8
	note G#4, 12
	note F#4, 12
	snd_call_1 Song08_D8BC
	note F#4, 4
	note C_5, 8
	note C#5, 4
	note C_5, 8
	note G#4, 16
	note F#4, 12
	note A#4, 8
	note G#4, 12
	note D#4, 16
	note C_4, 8
	note C#4, 4
	note D#4, 8
	rest 4
	snd_duty25_env $83
	snd_call_2 Song08_D8C9
	snd_duty50_env $80
	note E_5, 36
	note D#5, 12
	note C#5, 36
	note B_4, 12
	note A_4, 72
	rest 8
	snd_jump_back Song08_Ch1
	snd_end	; never reached

Song08_D8BC:
	note F#4, 4
	note C_5, 8
	note C#5, 4
	note C_5, 8
	note G#4, 12
	note F#4, 12
	snd_ret

Song08_D8C9:
	rest 12
	note C#5, 12
	note E_5, 8
	note C#5, 16
	note E_5, 12
	note C#5, 8
	note E_5, 14
	rest 2
	note E_5, 8
	note E_5, 4
	rest 12
	note C#5, 12
	note E_5, 8
	note C#5, 12
	note E_5, 4
	rest 8
	note E_5, 4
	note F#5, 8
	note G#5, 4
	note F#5, 8
	note D#5, 16
	snd_ret

Song08_Ch2:
	snd_duty50_env $74
	rest 16

Song08_D8F8:
	snd_call_1 Song08_D912
	snd_call_1 Song08_D926
	snd_duty12_env $74
	snd_call_2 Song08_D93E
	snd_env $50
	note E_4, 164
	rest 4
	snd_duty50_env $74
	note E_4, 8
	note E_4, 16
	snd_jump_back Song08_D8F8
	snd_end	; never reached

Song08_D912:
	snd_call_2 Song08_D959
	rest 8
	note C_5, 16
	note C#5, 12
	rest 8
	note D#5, 16
	note C#5, 12
	note C_5, 12
	rest 12
	snd_ret

Song08_D926:
	snd_call_2 Song08_D959
	rest 8
	note C_5, 16
	note C#5, 12
	rest 8
	note D#5, 16
	note C#5, 12
	note C_5, 8
	note C#5, 4
	note C_5, 8
	rest 4
	snd_ret

Song08_D93E:
	note G#4, 20
	note G#4, 4
	rest 24
	note A_4, 20
	note A_4, 4
	rest 24
	note A#4, 20
	note A#4, 4
	rest 24
	snd_length_8
	rest
	note C#5
	rest
	rest
	note C_5
	rest
	snd_length_off
	snd_ret

Song08_D959:
	rest 8
	note C_5, 16
	note C#5, 12
	rest 12
	snd_ret

Song08_Ch3:
	snd_duty_env_len $E0, $40, $80
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vol_4
	rest 16

Song08_D96C:
	snd_call_2 Song08_D983
	snd_call_2 Song08_D9B0
	snd_length 12
	snd_call 7, Song08_D980
	snd_length_off
	note B_2, 8
	note B_2, 16
	snd_jump_back Song08_D96C
	snd_end	; never reached

Song08_D980:
	note F#2
	note F#2
	snd_ret

Song08_D983:
	note G#2, 12
	note G#2, 12
	note G#2, 12
	note F_2, 4
	note F#2, 4
	note G_2, 4
	note G#2, 8
	note G#2, 4
	note G#2, 12
	note G#2, 12
	rest 12
	note G#2, 12
	note G#2, 12
	note G#2, 12
	note G#2, 8
	note G#2, 12
	note G#2, 4
	note G#2, 12
	note G#2, 12
	note F_2, 4
	note F#2, 4
	note G_2, 4
	snd_ret

Song08_D9B0:
	note C#3, 12
	note C#3, 12
	note C#3, 12
	note C#3, 8
	note C#3, 12
	note C#3, 4
	note C#3, 12
	note C#3, 12
	note C#3, 8
	note C#3, 4
	note C#3, 12
	note C#3, 12
	note C#3, 12
	note C#3, 8
	note A_2, 12
	note A_2, 4
	note A_2, 12
	note G#2, 12
	note G#2, 8
	note G#2, 4
	snd_ret

Orphan_D9D9:
	note G#2, 12
	note G#2, 12
	note G#2, 12
	note F_2, 4
	note F#2, 4
	note G_2, 4
	note G#2, 8
	note G#2, 4
	note G#2, 12
	note G#2, 12
	rest 12
	snd_ret

Orphan_D9F0:
	note G#2, 12
	note G#2, 12
	note G#2, 12
	note G#2, 8
	note G#2, 12
	note G#2, 4
	note G#2, 12
	note G#2, 12
	note F_2, 4
	note F#2, 4
	note G_2, 4
	snd_ret

Song08_Ch4:
	rest 16

Song08_DA09:
	snd_call_4 Song08_DA29
	snd_call 11, Song08_DA5C
	snd_env $82
	note NOISE_13, 8
	snd_env $51
	note NOISE_2, 4
	snd_env $51
	note NOISE_2, 8
	snd_env $51
	note NOISE_2, 4
	snd_env $82
	note NOISE_5, 8
	note NOISE_5, 16
	snd_jump_back Song08_DA09
	snd_end	; never reached

Song08_DA29:
	snd_env $82
	note NOISE_13, 8
	snd_env $51
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	snd_env $82
	note NOISE_5, 8
	snd_env $51
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	snd_env $82
	note NOISE_13, 8
	snd_env $51
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	snd_env $82
	note NOISE_5, 8
	snd_length_4
	snd_env $51
	note NOISE_2
	snd_env $61
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_ret

Song08_DA5C:
	snd_env $82
	note NOISE_13, 8
	snd_env $51
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	snd_env $82
	note NOISE_5, 8
	snd_env $51
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	snd_ret
	snd_end	; never reached
	; not referenced
	db $2C, $FF, $1D, $FF, $1E, $FF, $1B, $FF, $1F, $7F
ENDL
