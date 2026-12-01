; Donkey Kong Land (U) - sound driver and data (Rare)
; Bank $0C: driver, tables, sound effects and the ROM songs.
; Banks $03, $09, $0C and $12: songs that are copied to SRAM $A000 before they play.
; Assembles byte-identical to the ROM.

INCLUDE "DKL_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "DKL_macros.inc"

SECTION "DKL sound driver", ROMX[$4000], BANK[$0C]

	db BANK(@)	; every bank starts with its own number (read by the bank-0 wrappers)

SndJumpTable:
	jp SndInitSong	; $4001: a = song
	jp SndUpdate	; $4004: once per frame (SRAM enabled by the caller)
	jp SndInitHardware	; $4007
SndStartSfx:
	ld h,b	; b = channel page, a = SFX number (bit 0 is only a flag)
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
	jp SfxCmd_LenDutyEnv	; then a sfx_len_duty_env header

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

SfxNote_VibReset:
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
	and $07	; clears the length-enable bit 6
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

SfxCmd_LenDutyEnv:
	ld l,CH_SFX_FIX_LEN
	ld a,[de]
	and $3F
	ld [hl],a
	ld l,CH_SFX_NRX1
	ld a,[de]
	and $C0
	ld [hli],a
	inc de
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_SFX_VOL_SET
	ld [hl],a
	ld l,CH_SFX_FREQ_HI
	xor a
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
	ld [wSndSweep],a
	ld [wSndTempoAcc],a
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
	ld l,CH_FIX_LEN
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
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
	jr nc,Snd_41E7
	ld a,[hl]
	ld [de],a

Snd_41E7:
	inc e
	inc l
	rr c
	jr nc,Snd_41EF
	ld a,[hl]
	ld [de],a

Snd_41EF:
	inc e
	inc l
	rr c
	jr nc,Snd_41F7
	ld a,[hl]
	ld [de],a

Snd_41F7:
	inc e
	inc l
	rr c
	jr nc,Snd_4202
	ld a,[hli]
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_4202:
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
	ldh [rNR10],a	; NR10 = wSndSweep (always 0)
	ret

MusUpdate:
	ld a,[wSndTick]	; h = channel page
	cp $80
	jp c,MusNoTick	; no tick this frame
	ld l,CH_MUS_LEN
	dec [hl]
	ret nz	; note not over
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]

MusReadLoop:
	ld a,[de]
	inc de
	cp $80
	jr nc,MusNoteOrRest	; $80-$FF: note, rest or dictionary note
	cp $50
	jr c,MusCommand	; $00-$4F: command
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	sub $20	; $50-$7F: dictionary pairs 48-95
	jr MusDictNote

MusCommand:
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
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	cp $D0	; $81-$CF: note
	jr c,MusNote

MusDictLow:
	sub $D0	; $D0-$FF: dictionary pairs 0-47

MusDictNote:
	add a,a
	add a,LOW(TblNoteDict + 1)
	ld e,a
	adc a,HIGH(TblNoteDict + 1)
	sub e
	ld d,a
	ld a,[de]	; note from the pair (+ transposition)
	dec de	; de -> length byte of the pair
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
	ld l,CH_VOL_SET
	ld a,[hld]
	ld [hl],a
	ld a,[de]	; length from the pair
	jr MusNote_SetLen

MusNote:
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
	ld l,CH_VOL_SET
	ld a,[hld]
	ld [hl],a

MusNote_Length:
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
	ret

MusRest:
	ld l,CH_VOL
	ld [hl],$00
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	jr MusNote_Length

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
	add a,a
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
	ld l,CH_VIB_COUNT	; half period over: reverse
	dec [hl]
	ret nz
	ld d,h
	ld e,CH_VIB_LEN
	ld a,[de]
	ld [hld],a
	xor a
	sub [hl]
	ld [hl],a
	ret

MusNoTick:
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

MusCmd_Wave:
	push bc
	ld a,[de]
	call SndLoadWave
	pop hl
	inc de
	ret

GetPanMask:
	ld h,b	; not called (left over from a version with panning)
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

TblPanMask:	; not used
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

MusCmd_Env23:
	ld a,$23
	jr SetEnv

MusCmd_Env51:
	ld a,$51
	jr SetEnv

MusCmd_Env71:
	ld a,$71
	jr SetEnv

MusCmd_Env61:
	ld a,$61
	jr SetEnv

MusCmd_Env37:
	ld a,$37
	jr SetEnv

MusCmd_Env38:
	ld a,$38
	jr SetEnv

MusCmd_Env53:
	ld a,$53
	jr SetEnv

MusCmd_Env67:
	ld a,$67
	jr SetEnv

MusCmd_EnvA1:
	ld a,$A1
	jr SetEnv

MusCmd_Env58:
	ld a,$58
	jr SetEnv

MusCmd_Env68:
	ld a,$68
	jr SetEnv

MusCmd_Env32:
	ld a,$32
	jr SetEnv

MusCmd_Env33:
	ld a,$33
	jr SetEnv

MusCmd_Env22:
	ld a,$22
	jr SetEnv

MusCmd_Env:
	ld a,[de]
	inc de

SetEnv:
	ld h,b
	ld l,CH_NRX2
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

MusCmd_DutyEnv40:
	ld h,b	; NRx1 = arg, NRx2 = $40, length enable
	ld l,CH_NRX1
	ld a,[de]
	ld [hli],a
	ld a,$40
	ld [hl],a
	ld l,CH_VOL_SET
	ld [hl],a
	jr SetLenFlag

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
	ld a,[de]
	and $40

SetLenFlag:
	ld l,CH_FREQ_HI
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

MusCmd_Jsub2:
	ld h,b
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	inc de
	ld l,CH_JSUB2_RET
	ld [hl],e
	inc l
	ld [hl],d
	ld d,a
	ld e,c
	ret

MusCmd_Jret2Transpose0:
	ld h,b
	ld l,CH_TRANSPOSE
	ld [hl],$00
	ld l,CH_JSUB2_RET
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

MusCmd_Jret2LengthOff:
	ld h,b
	ld l,CH_FIX_LEN
	ld [hl],$00

MusCmd_Jret2:
	ld h,b
	ld l,CH_JSUB2_RET
	ld e,[hl]
	inc l
	ld d,[hl]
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

MusCmd_Length4:
	ld a,$04
	jr SetFixedLength

MusCmd_Length6:
	ld a,$06
	jr SetFixedLength

MusCmd_Length8:
	ld a,$08
	jr SetFixedLength

MusCmd_Length:
	ld a,[de]
	inc de

SetFixedLength:
	ld h,b
	ld l,CH_FIX_LEN
	ld [hl],a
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

MusCmd_Loop2:
	ld a,$02
	jr SetLoop

MusCmd_Loop3:
	ld a,$03
	jr SetLoop

MusCmd_Loop4:
	ld a,$04
	jr SetLoop

MusCmd_Loop:
	ld a,[de]
	inc de

SetLoop:
	ld l,CH_LOOP_COUNT
	ld h,b
	ld [hli],a
	ld [hl],e
	inc l
	ld [hl],d
	ret

MusCmd_LoopEnd:
	ld l,CH_LOOP_COUNT
	ld h,b
	dec [hl]
	ret z
	inc l
	ld e,[hl]
	inc l
	ld d,[hl]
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

MusCmd_Vol2:
	ld a,$20

SetVolume:
	ld h,b
	ld l,CH_VOL_SET
	ld [hl],a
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

MusCmd_TransposeUp2:
	ld a,$02
	jr AddTranspose

MusCmd_TransposeDown2:
	ld a,$FE
	jr AddTranspose

MusCmd_TransposeUp5:
	ld a,$05
	jr AddTranspose

MusCmd_TransposeDown5:
	ld a,$FB
	jr AddTranspose

MusCmd_TransposeAdd:
	ld a,[de]
	inc de

AddTranspose:
	ld h,b
	ld l,CH_TRANSPOSE
	add a,[hl]
	ld [hl],a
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

TblNoteDict:	; 96 (length, note) pairs for the one-byte notes $D0-$FF (0-47) and $50-$7F (48-95)
	dict_entry 4, A_4	; 0 ($D0)
	dict_entry 4, G_4	; 1 ($D1)
	dict_entry 4, E_4	; 2 ($D2)
	dict_entry 4, F_4	; 3 ($D3)
	dict_entry 4, D_4	; 4 ($D4)
	dict_entry 4, A_3	; 5 ($D5)
	dict_entry 8, D_4	; 6 ($D6)
	dict_entry 8, C_4	; 7 ($D7)
	dict_entry 4, C_5	; 8 ($D8)
	dict_entry 4, C_4	; 9 ($D9)
	dict_entry 8, A_2	; 10 ($DA)
	dict_entry 8, A_3	; 11 ($DB)
	dict_entry 8, A_4	; 12 ($DC)
	dict_entry 4, D_5	; 13 ($DD)
	dict_entry 8, NOISE_5	; 14 ($DE)
	dict_entry 8, G_2	; 15 ($DF)
	dict_entry 8, C_3	; 16 ($E0)
	dict_entry 8, C_5	; 17 ($E1)
	dict_entry 8, G_3	; 18 ($E2)
	dict_entry 8, F_4	; 19 ($E3)
	dict_entry 8, NOISE_13	; 20 ($E4)
	dict_entry 8, G_4	; 21 ($E5)
	dict_entry 4, A#4	; 22 ($E6)
	dict_entry 4, E_5	; 23 ($E7)
	dict_entry 8, D_3	; 24 ($E8)
	dict_entry 8, F_2	; 25 ($E9)
	dict_entry 8, E_5	; 26 ($EA)
	dict_entry 4, B_3	; 27 ($EB)
	dict_entry 8, E_3	; 28 ($EC)
	dict_entry 8, B_4	; 29 ($ED)
	dict_entry 8, E_4	; 30 ($EE)
	dict_entry 8, E_2	; 31 ($EF)
	dict_entry 8, F_3	; 32 ($F0)
	dict_entry 4, NOISE_5	; 33 ($F1)
	dict_entry 4, G_3	; 34 ($F2)
	dict_entry 4, A_2	; 35 ($F3)
	dict_entry 4, F_2	; 36 ($F4)
	dict_entry 8, D_5	; 37 ($F5)
	dict_entry 8, C#4	; 38 ($F6)
	dict_entry 4, $C0	; 39 ($F7)
	dict_entry 4, A_5	; 40 ($F8)
	dict_entry 4, F_5	; 41 ($F9)
	dict_entry 4, C#4	; 42 ($FA)
	dict_entry 3, A_3	; 43 ($FB)
	dict_entry 4, D_2	; 44 ($FC)
	dict_entry 2, A_3	; 45 ($FD)
	dict_entry 4, E_3	; 46 ($FE)
	dict_entry 4, F_3	; 47 ($FF)
	dict_entry 8, F#4	; 48 ($50)
	dict_entry 8, B_3	; 49 ($51)
	dict_entry 4, C#5	; 50 ($52)
	dict_entry 8, F_5	; 51 ($53)
	dict_entry 4, G_5	; 52 ($54)
	dict_entry 5, NOISE_3	; 53 ($55)
	dict_entry 8, C#5	; 54 ($56)
	dict_entry 8, A#4	; 55 ($57)
	dict_entry 5, NOISE_13	; 56 ($58)
	dict_entry 12, A#4	; 57 ($59)
	dict_entry 8, G#2	; 58 ($5A)
	dict_entry 4, B_4	; 59 ($5B)
	dict_entry 5, F_4	; 60 ($5C)
	dict_entry 16, G_3	; 61 ($5D)
	dict_entry 12, G_4	; 62 ($5E)
	dict_entry 12, F_4	; 63 ($5F)
	dict_entry 5, A_3	; 64 ($60)
	dict_entry 4, D_3	; 65 ($61)
	dict_entry 4, C_3	; 66 ($62)
	dict_entry 2, D_4	; 67 ($63)
	dict_entry 1, NOISE_5	; 68 ($64)
	dict_entry 12, A_4	; 69 ($65)
	dict_entry 12, A_3	; 70 ($66)
	dict_entry 8, D#5	; 71 ($67)
	dict_entry 8, D#4	; 72 ($68)
	dict_entry 8, A#3	; 73 ($69)
	dict_entry 8, B_2	; 74 ($6A)
	dict_entry 4, A#3	; 75 ($6B)
	dict_entry 2, G_4	; 76 ($6C)
	dict_entry 16, C_3	; 77 ($6D)
	dict_entry 12, D_5	; 78 ($6E)
	dict_entry 8, A#2	; 79 ($6F)
	dict_entry 6, G_4	; 80 ($70)
	dict_entry 5, A_4	; 81 ($71)
	dict_entry 5, D#4	; 82 ($72)
	dict_entry 16, NOISE_5	; 83 ($73)
	dict_entry 16, C_5	; 84 ($74)
	dict_entry 8, G#3	; 85 ($75)
	dict_entry 5, NOISE_2	; 86 ($76)
	dict_entry 3, D_4	; 87 ($77)
	dict_entry 4, NOISE_1	; 88 ($78)
	dict_entry 16, F_3	; 89 ($79)
	dict_entry 12, C_4	; 90 ($7A)
	dict_entry 12, C_3	; 91 ($7B)
	dict_entry 8, NOISE_1	; 92 ($7C)
	dict_entry 8, G#4	; 93 ($7D)
	dict_entry 8, C_2	; 94 ($7E)
	dict_entry 4, NOISE_13	; 95 ($7F)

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
	db $FF, $EE, $DD, $CC, $BB, $AA, $99, $88, $77, $66, $55, $44, $33, $22, $11	; 7
SndSeq_Empty:	; the last byte of wave 7 doubles as the snd_end of song 0
	db $00
	db $FF, $00, $EE, $11, $DD, $22, $CC, $33, $BB, $44, $AA, $55, $99, $66, $88, $77	; 8

Sfx07:
	sfx_header $C0, $02, $91
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_len_duty_env $02, $61
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_len_duty_env $02, $41
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_len_duty_env $02, $22
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_end

Sfx06:
	sfx_header $C0, $00, $61
	note C_4, 2
	note C_5, 1
	sfx_len_duty_env $01, $32
	note C_4
	sfx_len_duty_env $01, $61
	note C_6
	sfx_len_duty_env $02, $32
	note C_5
	note C_6
	sfx_end

Sfx01:
	sfx_header $FF, $01, $F1
	rest
	note C_2
	note C#2
	note D_2
	note D#2
	note E_2
	note F_2
	note F#2
	note G_2
	note G#2
	note A_2
	note A#2
	note B_2
	note C_3
	note C#3
	note D_3
	note D#3
	note E_3
	note F_3
	note F#3
	note G_3
	note G#3
	note A_3
	note A#3
	note B_3
	note C_4
	note C#4
	note D_4
	note D#4
	note E_4
	note F_4
	note F#4
	note G_4
	note G#4
	note A_4
	note A#4
	note B_4
	note C_5
	note C#5
	note D_5
	note D#5
	note E_5
	note F_5
	note F#5
	note G_5
	note G#5
	note A_5
	note A#5
	note B_5
	note C_6
	note C#6
	note D_6
	note D#6
	note E_6
	note F_6
	note F#6
	note G_6
	sfx_end
	; not referenced
	db $00, $00, $00, $00, $00, $00, $00, $00

TblSfxCmd:	; SFX command bytes $00, $02, $04, $06, $08
	dw SfxCmd_End, SfxCmd_LenDutyEnv, SfxCmd_Vibrato, SfxCmd_Slide, SfxCmd_Sweep

TblMusCmd:	; music command bytes $00-$48
	dw MusCmd_End	; $00 snd_end
	dw MusCmd_Jump	; $01 snd_jump
	dw MusCmd_JumpBack	; $02 snd_jump_back
	dw MusCmd_DutyEnvLen	; $03 snd_duty_env_len
	dw MusCmd_Call	; $04 snd_call
	dw MusCmd_Call1	; $05 snd_call_1
	dw MusCmd_Call2	; $06 snd_call_2
	dw MusCmd_Call3	; $07 snd_call_3
	dw MusCmd_Call4	; $08 snd_call_4
	dw MusCmd_Call6	; $09 snd_call_6
	dw MusCmd_Call8	; $0A snd_call_8
	dw MusCmd_Call16	; $0B snd_call_16
	dw MusCmd_Ret	; $0C snd_ret
	dw MusCmd_Length	; $0D snd_length
	dw MusCmd_Length1	; $0E snd_length_1
	dw MusCmd_Length2	; $0F snd_length_2
	dw MusCmd_Length4	; $10 snd_length_4
	dw MusCmd_Length6	; $11 snd_length_6
	dw MusCmd_Length8	; $12 snd_length_8
	dw MusCmd_LengthOff	; $13 snd_length_off
	dw MusCmd_Vibrato	; $14 snd_vibrato
	dw MusCmd_VibratoOff	; $15 snd_vibrato_off
	dw MusCmd_Transpose0	; $16 snd_transpose_0
	dw MusCmd_Transpose12	; $17 snd_transpose_12
	dw MusCmd_Transpose	; $18 snd_transpose
	dw MusCmd_TransposeAdd	; $19 snd_transpose_add
	dw MusCmd_TransposeUp2	; $1A snd_transpose_up2
	dw MusCmd_TransposeDown2	; $1B snd_transpose_down2
	dw MusCmd_TransposeUp5	; $1C snd_transpose_up5
	dw MusCmd_TransposeDown5	; $1D snd_transpose_down5
	dw MusCmd_VibratoDelay	; $1E snd_vibrato_delay
	dw MusCmd_Vol1	; $1F snd_vol_1
	dw MusCmd_Vol2	; $20 snd_vol_2
	dw MusCmd_Vol3	; $21 snd_vol_3
	dw MusCmd_Vol4	; $22 snd_vol_4
	dw MusCmd_Vol5	; $23 snd_vol_5
	dw MusCmd_Vol6	; $24 snd_vol_6
	dw MusCmd_Vol7	; $25 snd_vol_7
	dw MusCmd_Duty12Env	; $26 snd_duty12_env
	dw MusCmd_Duty25Env	; $27 snd_duty25_env
	dw MusCmd_Duty50Env	; $28 snd_duty50_env
	dw MusCmd_DutyEnv	; $29 snd_duty_env
	dw MusCmd_Jsub	; $2A snd_jsub
	dw MusCmd_RetLengthOff	; $2B snd_ret_length_off
	dw MusCmd_Wave	; $2C snd_wave
	dw MusCmd_Env	; $2D snd_env
	dw MusCmd_Env23	; $2E snd_env_23
	dw MusCmd_Env51	; $2F snd_env_51
	dw MusCmd_Env71	; $30 snd_env_71
	dw MusCmd_Env61	; $31 snd_env_61
	dw MusCmd_Env37	; $32 snd_env_37
	dw MusCmd_Env38	; $33 snd_env_38
	dw MusCmd_Env53	; $34 snd_env_53
	dw MusCmd_Env67	; $35 snd_env_67
	dw MusCmd_EnvA1	; $36 snd_env_A1
	dw MusCmd_Env58	; $37 snd_env_58
	dw MusCmd_Env68	; $38 snd_env_68
	dw MusCmd_Env32	; $39 snd_env_32
	dw MusCmd_Env33	; $3A snd_env_33
	dw MusCmd_Env22	; $3B snd_env_22
	dw MusCmd_Duty	; $3C snd_duty
	dw MusCmd_Jret	; $3D snd_jret
	dw MusCmd_Loop	; $3E snd_loop
	dw MusCmd_Loop2	; $3F snd_loop_2
	dw MusCmd_Loop3	; $40 snd_loop_3
	dw MusCmd_Loop4	; $41 snd_loop_4
	dw MusCmd_LoopEnd	; $42 snd_loop_end
	dw MusCmd_RetTranspose0	; $43 snd_ret_transpose_0
	dw MusCmd_Jsub2	; $44 snd_jsub2
	dw MusCmd_Jret2	; $45 snd_jret2
	dw MusCmd_Jret2LengthOff	; $46 snd_jret2_length_off
	dw MusCmd_Jret2Transpose0	; $47 snd_jret2_transpose_0
	dw MusCmd_DutyEnv40	; $48 snd_duty_env40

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

Sfx22:
	sfx_header $80, $02, $C1
	note F_2
	sfx_len_duty_env $02, $81
	note F_2
	sfx_len_duty_env $02, $51
	note F_2
	sfx_end

Sfx18:
	sfx_header $80, $83, $A1
	note G_5
	sfx_end

Sfx17:
	sfx_header $80, $90, $F2
	note A_5
	sfx_end

Sfx15:
	sfx_header $C0, $81, $F1
	note D_2
	note D_3
	note D#2
	note D#3
	sfx_end

Sfx14:
	sfx_header $C0, $81, $F1
	note C_2
	note C_3
	note C#2
	note C#3
	sfx_end

Sfx13:
	sfx_header $80, $81, $F1
	note E_6
	note C_6
	note A_5
	note C#6
	note A#5
	sfx_len_duty_env $81, $81
	note C_6
	note A_5
	note C#6
	note A#5
	sfx_len_duty_env $81, $51
	note C_6
	note A_5
	note C#6
	note A#5
	sfx_end

Sfx09:
	sfx_header $80, $0F, $F3
	sfx_vibrato 3, 88, 1, 1
	note A_2
	sfx_end

Sfx08:
	sfx_header $90, $02, $91
	note F_5
	note D_5
	note F_5
	note D_5
	sfx_len_duty_env $02, $52
	note F_5
	note D_5
	sfx_len_duty_env $02, $35
	note F_5
	note D_5
	sfx_end

Sfx03:
	sfx_header $80, $01, $F1
	note NOISE_11
	note NOISE_12
	note NOISE_11
	sfx_len_duty_env $0F, $A4
	note NOISE_11
	sfx_end

Sfx02:
	sfx_header $80, $01, $F5
	note NOISE_10
	note NOISE_13
	note NOISE_10
	sfx_len_duty_env $1A, $C5
	note NOISE_10
	sfx_end

Sfx28:
	sfx_header $80, $80, $F6
	sfx_vibrato 1, 88, 1, 1
	sfx_slide 1, 0, 244, 6, 0
	note E_3, 2
	note B_3, 2
	note G_4, 2
	note B_4, 6
	sfx_end

Sfx29:
	sfx_header $80, $01, $F5
	note F#5
	note A#5
	note F#5
	note A#5
	sfx_len_duty_env $1A, $66
	note F#5
	sfx_end

Sfx31:
	sfx_header $80, $01, $F5
	note NOISE_11
	note NOISE_13
	note NOISE_11
	sfx_len_duty_env $5A, $74
	note NOISE_13
	sfx_end

Sfx32:
	sfx_header $80, $01, $F1
	note NOISE_11
	note NOISE_12
	note NOISE_11
	sfx_len_duty_env $0F, $A4
	note NOISE_11
	sfx_end

Sfx36:
	sfx_header $C0, $81, $91
	note C_4
	note G_4
	note C_5
	sfx_len_duty_env $81, $61
	note C_4
	note G_4
	note C_5
	sfx_len_duty_env $81, $41
	note C_4
	note G_4
	note C_5
	sfx_len_duty_env $81, $22
	note C_4
	note G_4
	note C_5
	sfx_end

Sfx37:
	sfx_header $40, $90, $E3
	sfx_vibrato 3, 26, 2, 1
	note C_6
	sfx_end

Sfx35:
	sfx_header $C0, $80, $B2
	note G_4, 2
	note F_4, 2
	note E_4, 2
	note D_4, 2
	note A#3, 3
	note C_4, 3
	sfx_end

Sfx34:
	sfx_header $FF, $42, $F1
	note C_6
	note A#5
	note G_5
	sfx_len_duty_env $02, $D1
	note C_6
	note A#5
	note G_5
	sfx_len_duty_env $42, $A1
	note C_6
	note A#5
	note G_5
	sfx_len_duty_env $02, $71
	note C_6
	note A#5
	note G_5
	sfx_len_duty_env $40, $11
	note C_6, 1
	note A#5, 1
	note G_5, 6
	sfx_end

Sfx33:
	sfx_header $C0, $02, $91
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_len_duty_env $02, $61
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_len_duty_env $02, $41
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_len_duty_env $02, $22
	note D_4
	note A_4
	note D_5
	note A_5
	note D_6
	sfx_end

Sfx30:
	sfx_header $40, $88, $D7
	sfx_slide 0, 1, 77, -12, 1
	sfx_vibrato 3, 55, 4, 1
	note G#6
	sfx_end

Sfx27:
	sfx_header $FF, $81, $F1
	note G_6
	note F_6
	note D#6
	note C#6
	note A#5
	note G#5
	note F#5
	note E_5
	note D_5
	note C_5
	note A#4
	note G#4
	note F#4
	note E_4
	note D_4
	note C_4
	note A#3
	note G#3
	note F#3
	note E_3
	note D_3
	note C_3
	note A#2
	note G#2
	note F#2
	note E_2
	note D_2
	note C_2
	sfx_end

Sfx26:
	sfx_header $FF, $41, $F2
	note G_6
	note D#6
	note A#5
	note F#5
	note D_5
	note A#4
	note F#4
	note D_4
	note A#3
	note F#3
	note D_3
	note A#2
	note F#2
	note D_2
	sfx_end

Sfx25:
	sfx_header $80, $81, $F1
	note C_3
	sfx_len_duty_env $90, $E3
	sfx_vibrato 3, 26, 2, 1
	note D#3
	sfx_end

Sfx24:
	sfx_header $E0, $82, $91
	note G_4
	note C_4
	note C_5
	sfx_len_duty_env $80, $61
	note G_4, 4
	note C_4, 2
	note C_5, 2
	sfx_len_duty_env $80, $41
	note G_4, 4
	note C_4, 2
	note C_5, 2
	sfx_len_duty_env $80, $22
	note G_4, 4
	note C_4, 2
	note C_5, 2
	sfx_end

Sfx23:
	sfx_header $E0, $82, $91
	note C_5
	note C_5
	note C_6
	sfx_len_duty_env $82, $61
	note C_5
	note C_5
	note C#6
	sfx_len_duty_env $82, $41
	note C_5
	note C_5
	note C_6
	sfx_len_duty_env $82, $22
	note C_5
	note C_5
	note C_6
	sfx_end

Sfx21:
	sfx_header $40, $86, $F2
	sfx_slide 1, 0, 127, 17, 2
	note C_3
	sfx_end

Sfx20:
	sfx_header $80, $5A, $F2
	sfx_slide 0, 1, 77, -12, 1
	note E_2
	sfx_end

Sfx19:
	sfx_header $80, $84, $F2
	note C_5
	sfx_len_duty_env $84, $82
	note C_5
	sfx_len_duty_env $82, $42
	note C_5
	sfx_len_duty_env $82, $22
	note C_5
	sfx_end

Sfx16:
	sfx_header $FA, $81, $41
	note NOISE_7
	sfx_len_duty_env $85, $F7
	note NOISE_7
	sfx_len_duty_env $85, $77
	note NOISE_7
	sfx_len_duty_env $85, $27
	note NOISE_7
	sfx_len_duty_env $85, $17
	note NOISE_7
	sfx_end

Sfx12:
	sfx_header $FA, $81, $C1
	note NOISE_10
	note NOISE_14
	sfx_len_duty_env $8A, $D7
	note NOISE_9
	sfx_len_duty_env $8B, $77
	note NOISE_9
	sfx_len_duty_env $8C, $37
	note NOISE_9
	sfx_end

Sfx11:
	sfx_header $C0, $01, $81
	note NOISE_5
	sfx_len_duty_env $03, $71
	note NOISE_5
	sfx_len_duty_env $03, $21
	note NOISE_5
	sfx_end

Sfx10:
	sfx_header $F0, $02, $81
	note F_2
	rest
	note A_2
	rest
	note G#2
	rest
	note E_2
	rest
	sfx_end

Sfx05:
	sfx_header $80, $80, $82
	rest 3
	sfx_slide 1, 1, 231, 28, 2
	note F_3, 5
	sfx_end

Sfx04:
	sfx_header $80, $85, $E1
	sfx_slide 1, 1, 231, 28, 2
	note F_3
	sfx_end

Sfx00:
	sfx_header $80, $88, $1F
	note NOISE_6
	sfx_end

TblSongTempo:	; tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
	db $60, $BA, $C0, $80, $A0, $80, $BA, $58	; 0
	db $D0, $E0, $EA, $80, $A0, $8D, $CC, $C0	; 8
	db $97, $58, $97, $C0, $BA, $80	; 16

TblSong:	; channel 1-4 sequences; songs at $A000 are copied to SRAM first
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 0
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; 1
	dw $0000, $0000, $0000, $0000	; 2: no song
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; 3 (SRAM)
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; 4 (SRAM)
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5 (SRAM)
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; 6 (SRAM)
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7 (SRAM)
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; 9
	dw Song10_Ch1, Song10_Ch2, Song10_Ch3, Song10_Ch4	; 10
	dw Song11_Ch1, Song11_Ch2, Song11_Ch3, Song11_Ch4	; 11 (SRAM)
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12 (SRAM)
	dw Song13_Ch1, Song13_Ch2, Song13_Ch3, Song13_Ch4	; 13 (SRAM)
	dw Song14_Ch1, Song14_Ch2, Song14_Ch3, Song14_Ch4	; 14 (SRAM)
	dw Song15_Ch1, Song15_Ch2, Song15_Ch3, Song15_Ch4	; 15
	dw Song16_Ch1, Song16_Ch2, Song16_Ch3, Song16_Ch4	; 16
	dw Song17_Ch1, Song17_Ch2, Song17_Ch3, Song17_Ch4	; 17 (SRAM)
	dw Song18_Ch1, Song18_Ch2, Song18_Ch3, Song18_Ch4	; 18
	dw Song19_Ch1, Song19_Ch2, Song19_Ch3, Song19_Ch4	; 19 (SRAM)
	dw Song20_Ch1, Song20_Ch2, Song20_Ch3, Song20_Ch4	; 20 (SRAM)
	dw Song21_Ch1, Song21_Ch2, Song21_Ch3, Song21_Ch4	; 21

Song21_Ch1:
	snd_duty25_env $51
	dnote 41	; F_5, 4
	snd_env_32
	dnote 41	; F_5, 4
	snd_env_51
	dnote 8	; C_5, 4
	snd_env_32
	dnote 8	; C_5, 4
	snd_env_51
	dnote 41	; F_5, 4
	snd_env_32
	dnote 41	; F_5, 4
	snd_env_51
	dnote 8	; C_5, 4
	dnote 41	; F_5, 4
	snd_env_32
	dnote 41	; F_5, 4
	snd_env_51
	dnote 41	; F_5, 4
	dnote 8	; C_5, 4
	snd_env_32
	dnote 8	; C_5, 4
	snd_env_51
	dnote 41	; F_5, 4
	snd_env_32
	dnote 41	; F_5, 4
	snd_env_51
	dnote 8	; C_5, 4
	snd_env_32
	dnote 8	; C_5, 4
	snd_jump_back Song21_Ch1

Song21_Ch2:
	snd_duty50_env $73
	snd_vibrato_delay 2, 1, 3, 8

Song21_4C05:
	rest 8
	dnote 19	; F_4, 8
	dnote 30	; E_4, 8
	note C_4, 16
	dnote 19	; F_4, 8
	dnote 30	; E_4, 8
	dnote 19	; F_4, 8
	rest 8
	dnote 19	; F_4, 8
	dnote 30	; E_4, 8
	note C_4, 16
	dnote 19	; F_4, 8
	dnote 21	; G_4, 8
	dnote 19	; F_4, 8
	snd_jump_back Song21_4C05

Song21_Ch3:
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vibrato 2, 1, 2
	snd_duty_env40 $C8

Song21_4C22:
	snd_jsub2 Song21_4C44
	note G_2, 8
	note A_2, 8
	snd_transpose 17
	snd_jsub2 Song21_4C44
	note A_2, 8
	note A#2, 8
	snd_transpose 19
	snd_jsub2 Song21_4C44
	note C_3, 8
	note A#2, 8
	snd_jsub2 Song21_4C44
	note D#2, 8
	note E_2, 8
	snd_jump_back Song21_4C22

Song21_4C44:
	note F_2, 16
	note F_2, 12
	dnote 25	; F_2, 8
	dnote 36	; F_2, 4
	dnote 25	; F_2, 8
	snd_transpose_12
	snd_jret2

Song21_Ch4:
	snd_duty12_env $00
	snd_length_4

Song21_4C50:
	snd_env $72
	dnote 95	; NOISE_13, 4
	snd_env $41
	dnote 88	; NOISE_1, 4
	note NOISE_2
	dnote 88	; NOISE_1, 4
	snd_env $63
	note NOISE_7
	snd_env $41
	dnote 88	; NOISE_1, 4
	note NOISE_2
	snd_env $72
	dnote 95	; NOISE_13, 4
	snd_env $41
	note NOISE_2
	snd_env $72
	dnote 95	; NOISE_13, 4
	snd_env $42
	dnote 95	; NOISE_13, 4
	snd_env $41
	note NOISE_2
	snd_env $63
	note NOISE_7
	snd_env $41
	dnote 88	; NOISE_1, 4
	note NOISE_2
	dnote 88	; NOISE_1, 4
	snd_jump_back Song21_4C50

Song18_Ch1:
	snd_duty12_env $47
	snd_transpose -5
	snd_call_1 Song18_4D5E
	snd_transpose_12
	snd_duty50_env $67
	snd_jsub2 Song18_4CC1
	dnote 13	; D_5, 4
	snd_duty25_env $67
	rest 8
	snd_jsub2 Song18_4CC1
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 8	; C_5, 4
	snd_duty50_env $67
	snd_jsub2 Song18_4CF4
	note G_5
	note F#5
	note F_5
	rest
	note D_5
	rest
	note C_5
	note D_5
	snd_length_off
	rest 32
	snd_jsub2 Song18_4CF4
	snd_vibrato_delay 1, 1, 1, 1
	snd_jsub2 Song18_4D06
	note C_5
	snd_vibrato_off
	snd_duty25_env $67
	snd_jsub2 Song18_4D0D
	snd_jsub2 Song18_4D1E
	snd_length_4
	snd_duty12_env $67
	snd_jsub2 Song18_4D0D
	snd_jsub2 Song18_4D06
	note C_5
	snd_jump_back Song18_Ch1

Song18_4CC1:
	snd_jsub Song18_4CE5
	note F_2
	note G_2
	note F_2
	rest
	note F_4
	rest
	rest
	snd_length_off
	dnote 62	; G_4, 12
	dnote 3	; F_4, 4
	rest 4
	dnote 21	; G_4, 8
	dnote 0	; A_4, 4
	rest 4
	snd_jsub Song18_4CE5
	note G_4
	note A_4
	note G_4
	note F_4
	rest
	note F_4
	rest
	note F_4
	note A_4
	note C_5
	note A_4
	note D_5
	rest
	snd_jret2_length_off

Song18_4CE5:
	dnote 44	; D_2, 4
	snd_length_4
	note C_2
	note D_2
	rest
	note D_4
	rest
	rest
	snd_length_off
	dnote 90	; C_4, 12
	dnote 4	; D_4, 4
	rest 20
	snd_length_4
	snd_jret

Song18_4CF4:
	dnote 13	; D_5, 4
	snd_length_4
	note C_5
	note D_5
	rest
	note D_5
	rest
	note C_5
	note D_5
	rest
	note F_5
	rest
	note D_5
	note F_5
	rest
	note G_5
	rest
	snd_jret2

Song18_4D06:
	snd_loop 5
	note G_5
	note F_5
	note D_5
	snd_loop_end
	snd_jret2

Song18_4D0D:
	note F_5
	snd_jsub Song18_4D29
	note C_5
	note D_5
	note A_4
	rest
	note A_4
	rest
	note A_4
	snd_length_off
	dnote 17	; C_5, 8
	snd_length_4
	note D_5
	rest
	snd_jret2

Song18_4D1E:
	note F_5
	snd_jsub Song18_4D29
	rest
	note D_5
	note D_5
	snd_length_off
	rest 32
	snd_jret2

Song18_4D29:
	note E_5
	note D_5
	rest
	note C_5
	snd_jret

Song18_Ch2:
	snd_duty12_env $47

Song18_4D30:
	snd_call_3 Song18_4D5E
	snd_loop_2
	snd_jsub2 Song18_4D49
	snd_transpose_add -4
	snd_jsub2 Song18_4D49
	snd_transpose_up2
	snd_jsub2 Song18_4D49
	snd_transpose_add 7
	snd_jsub2 Song18_4D49
	snd_transpose_0
	snd_loop_end
	snd_jump_back Song18_4D30

Song18_4D49:
	note D_5
	rest

Song18_4D4B:
	note D_5
	rest
	note D_5
	note D_5
	note D_6
	note D_5
	rest
	note D_5
	note D_6
	snd_env $44
	note D_5
	snd_env $47
	note D_5
	rest
	note D_5
	rest
	snd_jret2

Song18_4D5E:
	dnote 13	; D_5, 4
	snd_length_4
	rest
	snd_jsub2 Song18_4D4B
	snd_transpose_add 3
	snd_jsub2 Song18_4D49
	snd_transpose_add -3
	snd_jsub2 Song18_4D49
	note G_5
	rest
	note G_5
	rest
	note G_5
	note G_5
	note G_6
	note A_5
	rest
	note A_5
	note A_6
	snd_env $44
	note A_5
	snd_env $47
	note A_5
	rest
	note A_5
	note A_5
	snd_ret

Song18_Ch3:
	snd_wave $20	; wave 2
	snd_duty_env40 $ED
	snd_length_4

Song18_4D88:
	snd_loop_3
	note G#3
	snd_transpose_12
	snd_call_1 Song18_4DBF
	snd_call_1 Song18_4DBE
	snd_transpose 15
	snd_call_2 Song18_4DBE
	snd_transpose_12
	snd_call_2 Song18_4DBE
	snd_transpose 17
	snd_call_1 Song18_4DBE
	snd_transpose 19
	snd_call_1 Song18_4DBE
	snd_transpose_0
	snd_loop_end
	snd_loop_2
	snd_transpose_12
	snd_call_2 Song18_4DBE
	snd_transpose 8
	snd_call_2 Song18_4DBE
	snd_transpose 10
	snd_call_2 Song18_4DBE
	snd_transpose 17
	snd_call_2 Song18_4DBE
	snd_loop_end
	snd_transpose_0
	snd_jump_back Song18_4D88

Song18_4DBE:
	note D_2

Song18_4DBF:
	note D_3
	note D_2
	note D_2
	note D_3
	note D_2
	note D_2
	note D_3
	snd_ret

Song18_Ch4:
	snd_duty12_env $61
	snd_loop_3
	dnote 95	; NOISE_13, 4
	dnote 95	; NOISE_13, 4
	snd_env_A1
	dnote 14	; NOISE_5, 8
	snd_env_61
	snd_loop_end
	snd_env_61
	dnote 95	; NOISE_13, 4
	dnote 95	; NOISE_13, 4
	snd_env_A1
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	snd_jump_back Song18_Ch4

Song16_Ch1:
	rest 128
	snd_duty50_env $57
	rest 128
	snd_call_1 Song16_4E18
	snd_duty12_env $66
	snd_call_2 Song16_4E00
	snd_duty50_env $57
	snd_call_2 Song16_4E18
	snd_env_37
	snd_call_2 Song16_4E5E
	snd_transpose 3
	snd_call_2 Song16_4E5E
	snd_duty12_env $66
	snd_call_2 Song16_4E00
	rest 128
	snd_transpose_0
	rest 128
	snd_jump_back Song16_Ch1

Song16_4E00:
	snd_jsub2 Song16_4E4E
	snd_transpose_down5
	snd_jsub2 Song16_4E4E
	snd_transpose_up5
	snd_jsub2 Song16_4E4E
	snd_jsub Song16_4E5A
	dnote 21	; G_4, 8
	snd_jsub Song16_4E5A
	dnote 19	; F_4, 8
	dnote 0	; A_4, 4
	note G#4, 4
	dnote 21	; G_4, 8
	snd_ret

Song16_4E18:
	dnote 37	; D_5, 8
	snd_jsub Song16_4E4B
	dnote 0	; A_4, 4
	dnote 51	; F_5, 8
	snd_env_32
	snd_jsub Song16_4E4A
	dnote 0	; A_4, 4
	dnote 51	; F_5, 8
	snd_env $57
	snd_jsub Song16_4E4A
	dnote 8	; C_5, 4
	note D_5, 6
	rest 2
	dnote 12	; A_4, 8
	dnote 21	; G_4, 8
	dnote 12	; A_4, 8
	dnote 17	; C_5, 8
	snd_jsub Song16_4E4A
	dnote 8	; C_5, 4
	dnote 37	; D_5, 8
	snd_env_37
	snd_jsub Song16_4E4A
	dnote 8	; C_5, 4
	dnote 37	; D_5, 8
	snd_env $57
	snd_jsub Song16_4E4A
	dnote 0	; A_4, 4
	snd_length_8
	note F_5
	note A_5
	note G_5
	note F_5
	note D_5
	snd_ret_length_off

Song16_4E4A:
	dnote 37	; D_5, 8

Song16_4E4B:
	dnote 8	; C_5, 4
	dnote 37	; D_5, 8
	snd_jret

Song16_4E4E:
	dnote 4	; D_4, 4
	snd_jsub Song16_4E5B
	dnote 12	; A_4, 8
	snd_jsub Song16_4E5A
	dnote 19	; F_4, 8
	dnote 21	; G_4, 8
	dnote 19	; F_4, 8
	snd_jret2

Song16_4E5A:
	dnote 4	; D_4, 4

Song16_4E5B:
	dnote 19	; F_4, 8
	dnote 4	; D_4, 4
	snd_jret

Song16_4E5E:
	snd_length_4
	rest
	rest
	note A_5
	rest
	note D_5
	rest
	rest
	rest
	note E_5
	rest
	snd_length_off
	note C_5, 6
	rest 10
	dnote 13	; D_5, 4
	rest 4
	snd_ret

Song16_Ch2:
	snd_duty25_env $46
	snd_call_4 Song16_4EDE
	snd_call_1 Song16_4ED3
	snd_call_2 Song16_4E95
	snd_call_2 Song16_4ED3
	snd_transpose 36
	snd_call_2 Song16_4F17
	snd_transpose 39
	snd_call_2 Song16_4F17
	snd_transpose 3
	snd_call_2 Song16_4E95
	snd_transpose_0
	snd_call_1 Song16_4E95
	snd_jump_back Song16_Ch2

Song16_4E95:
	snd_length_4
	snd_loop_2
	note A_5
	rest
	note D_5
	snd_env $26
	note A_5
	rest
	note D_5
	snd_env $46
	note E_5
	rest
	note C_5
	snd_env $26
	note E_5
	rest
	note C_5
	snd_env $46
	note D_5
	rest
	rest
	snd_env $26
	note D_5
	snd_env $46
	snd_loop_end
	snd_loop_2
	note A_5
	rest
	note D_5
	snd_env $26
	note A_5
	rest
	note D_5
	snd_env $46
	note F_5
	rest
	note C_5
	snd_env $26
	note F_5
	rest
	note C_5
	snd_env $46
	note D_5
	rest
	rest
	snd_env $26
	note D_5
	snd_env $46
	snd_loop_end
	snd_ret_length_off

Song16_4ED3:
	snd_call_1 Song16_4EDE
	snd_transpose_down5
	snd_call_1 Song16_4EDE
	snd_transpose_up5
	snd_call_1 Song16_4EDE

Song16_4EDE:
	dnote 13	; D_5, 4
	rest 4
	note D_5, 2
	rest 2
	dnote 41	; F_5, 4
	rest 4
	note C_5, 2
	rest 2
	dnote 13	; D_5, 4
	rest 4
	dnote 13	; D_5, 4
	rest 16
	note C_5, 2
	rest 2
	dnote 13	; D_5, 4
	rest 4
	snd_ret

Song16_Ch3:
	snd_transpose_12
	snd_wave $20	; wave 2

Song16_4EFD:
	snd_duty_env40 $E8
	snd_call_16 Song16_4F37
	snd_call 5, Song16_4F29
	snd_call_2 Song16_4F17
	snd_transpose 15
	snd_call_2 Song16_4F17
	snd_call_2 Song16_4F29
	snd_transpose_12
	snd_call_1 Song16_4F29
	snd_jump_back Song16_4EFD

Song16_4F17:
	snd_length_4
	note A_2
	rest
	note D_2
	rest
	rest
	rest
	note E_2
	rest
	note C_2
	rest
	rest
	rest
	note D_2
	snd_length_off
	rest 12
	snd_ret

Song16_4F29:
	snd_transpose_add -7
	snd_call_4 Song16_4F37
	snd_transpose_up2
	snd_call_4 Song16_4F37
	snd_transpose_up5
	snd_call 7, Song16_4F37

Song16_4F37:
	note D_2, 3
	rest 1
	dnote 44	; D_2, 4
	note D_3, 3
	rest 1
	dnote 65	; D_3, 4
	snd_ret

Song16_Ch4:
	snd_duty12_env $00

Song16_4F44:
	snd_env $91
	dnote 95	; NOISE_13, 4
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_jump_back Song16_4F44

Song15_Ch1:
	snd_duty50_env $58
	rest 2

Song15_4F51:
	snd_transpose_12
	snd_jsub2 Song15_4FC9
	note E_3, 16
	snd_vibrato_off
	rest 16
	snd_jsub2 Song15_4FC9
	note A_3, 16
	snd_vibrato_off
	rest 16
	snd_duty12_env $57
	note D_4, 16
	snd_jsub2 Song15_4FED
	dnote 7	; C_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	note B_3, 10
	note C_4, 14
	dnote 38	; C#4, 8
	note D_4, 16
	snd_jsub2 Song15_4FED
	dnote 19	; F_4, 8
	dnote 6	; D_4, 8
	note A_3, 16
	note B_3, 10
	rest 6
	snd_duty25_env $54
	snd_jsub2 Song15_4FF5
	snd_vibrato_delay 1, 1, 1, 1
	snd_duty12_env $58
	snd_jsub2 Song15_4FF5
	snd_vibrato_off
	snd_duty50_env $58
	snd_loop_2
	dnote 11	; A_3, 8
	snd_length_8
	note D_4
	rest
	note D_4
	note E_4
	rest
	note F#4
	note F#4
	note A_4
	note G_4
	rest
	note F#4
	note G_4
	note E_4
	note A_3
	note D_4
	rest
	note D_4
	note E_4
	rest
	note F#4
	note F#4
	note A_4
	snd_length_off
	rest 40
	snd_loop_end
	snd_duty12_env $55
	snd_jsub2 Song15_5013
	snd_vibrato_delay 1, 1, 1, 1
	snd_duty25_env $58
	snd_jsub2 Song15_5013
	snd_vibrato_off
	snd_transpose 15
	snd_duty50_env $58
	snd_jsub2 Song15_5013
	snd_jsub2 Song15_5013
	snd_jump_back Song15_4F51

Song15_4FC9:
	note A_3, 16
	dnote 30	; E_4, 8
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	note A_3, 10
	rest 6
	dnote 28	; E_3, 8
	dnote 18	; G_3, 8
	dnote 5	; A_3, 4
	dnote 34	; G_3, 4
	note F#3, 10
	note G_3, 14
	dnote 85	; G#3, 8
	note A_3, 16
	dnote 30	; E_4, 8
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 11	; A_3, 8
	rest 8
	snd_vibrato_delay 1, 1, 6, 8
	dnote 11	; A_3, 8
	dnote 18	; G_3, 8
	dnote 5	; A_3, 4
	dnote 34	; G_3, 4
	snd_jret2

Song15_4FED:
	dnote 12	; A_4, 8
	dnote 21	; G_4, 8
	dnote 48	; F#4, 8
	dnote 6	; D_4, 8
	rest 8
	dnote 6	; D_4, 8
	snd_jret2

Song15_4FF5:
	dnote 30	; E_4, 8
	dnote 30	; E_4, 8
	dnote 6	; D_4, 8
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 38	; C#4, 8
	dnote 6	; D_4, 8
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 6	; D_4, 8
	dnote 11	; A_3, 8
	dnote 49	; B_3, 8
	rest 8
	dnote 18	; G_3, 8
	dnote 30	; E_4, 8
	dnote 30	; E_4, 8
	dnote 6	; D_4, 8
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 38	; C#4, 8
	dnote 6	; D_4, 8
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 11	; A_3, 8
	dnote 49	; B_3, 8
	dnote 49	; B_3, 8
	note G_4, 16
	snd_jret2

Song15_5013:
	snd_jsub Song15_5019
	note E_3, 10
	snd_jret2

Song15_5019:
	dnote 48	; F#4, 8
	dnote 48	; F#4, 8
	dnote 72	; D#4, 8
	dnote 72	; D#4, 8
	dnote 49	; B_3, 8
	dnote 49	; B_3, 8
	dnote 29	; B_4, 8
	dnote 29	; B_4, 8
	dnote 12	; A_4, 8
	dnote 93	; G#4, 8
	dnote 48	; F#4, 8
	note G#4, 14
	note A_4, 10
	dnote 48	; F#4, 8
	dnote 48	; F#4, 8
	dnote 72	; D#4, 8
	dnote 72	; D#4, 8
	dnote 49	; B_3, 8
	dnote 49	; B_3, 8
	dnote 29	; B_4, 8
	dnote 29	; B_4, 8
	note G#3, 6
	dnote 5	; A_3, 4
	note G#3, 6
	note F#3, 8
	note G#3, 14
	snd_jret

Song15_Ch2:
	rest 2

Song15_503C:
	snd_length_4
	snd_duty12_env $46
	snd_call_4 Song15_50A1
	snd_transpose 5
	snd_call_2 Song15_50A1
	snd_transpose_0
	snd_loop_4
	note A_4
	rest
	note E_4
	rest
	note E_4
	rest
	note A_4
	rest
	note C#5
	rest
	note C#5
	rest
	note C#6
	rest
	note A_4
	rest
	note G_4
	rest
	note D_4
	rest
	note D_4
	rest
	note G_4
	rest
	note E_5
	rest
	note E_5
	rest
	snd_loop_end
	snd_loop_4
	note D_4
	rest
	note A_3
	rest
	note A_3
	rest
	note D_4
	rest
	note F#4
	rest
	note F#4
	rest
	note F#5
	rest
	note D_4
	rest
	note A_3
	rest
	note A_3
	rest
	note D_4
	rest
	note A_3
	rest
	note E_4
	rest
	note E_4
	rest
	snd_loop_end
	snd_call_4 Song15_50BD
	snd_transpose 3
	snd_call_2 Song15_50BD
	snd_vibrato_delay 1, 1, 2, 8
	snd_transpose 15
	snd_length_off
	snd_duty50_env $48
	rest 3
	snd_jsub Song15_5019
	snd_transpose_0
	snd_vibrato_off
	note G_4, 7
	snd_jump_back Song15_503C

Song15_50A1:
	snd_jsub Song15_50B4
	note E_4
	rest
	note E_4
	rest
	note E_5
	rest
	note C#4
	rest
	snd_jsub Song15_50B4
	note A_4
	rest
	note A_4
	rest
	snd_ret

Song15_50B4:
	note C#4
	rest
	note A_3
	rest
	note A_3
	rest
	note C#4
	rest
	snd_jret

Song15_50BD:
	note B_3
	rest
	note F#3
	rest
	note F#3
	rest
	note B_3
	rest
	note D#4
	rest
	note D#4
	rest
	note D#5
	rest
	note B_3
	rest
	note A_3
	rest
	note A_3
	snd_length_off
	rest 12
	snd_length_4
	note A_3
	rest
	note E_4
	rest
	note E_4
	rest
	snd_ret

Song15_Ch3:
	rest 2
	snd_duty_env40 $A2
	snd_wave $20	; wave 2

Song15_50E1:
	snd_call_2 Song15_5120
	snd_transpose_up5
	snd_call_1 Song15_5120
	snd_transpose_0
	snd_loop_4
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	dnote 10	; A_2, 8
	dnote 10	; A_2, 8
	note E_3, 6
	rest 2
	dnote 28	; E_3, 8
	note A_2, 12
	rest 4
	dnote 15	; G_2, 8
	dnote 18	; G_3, 8
	rest 8
	dnote 15	; G_2, 8
	dnote 18	; G_3, 8
	dnote 15	; G_2, 8
	snd_loop_end
	snd_loop_4
	dnote 24	; D_3, 8
	dnote 6	; D_4, 8
	rest 8
	dnote 24	; D_3, 8
	note F#3, 6
	rest 2
	note F#3, 8
	dnote 28	; E_3, 8
	dnote 24	; D_3, 8
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	dnote 10	; A_2, 8
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	rest 8
	snd_loop_end
	snd_call_4 Song15_5144
	snd_transpose 3
	snd_call_4 Song15_5144
	snd_transpose_0
	snd_jump_back Song15_50E1

Song15_5120:
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	dnote 10	; A_2, 8
	dnote 10	; A_2, 8
	note C#3, 8
	rest 8
	note C#3, 12
	rest 4
	dnote 24	; D_3, 8
	dnote 6	; D_4, 8
	dnote 24	; D_3, 8
	dnote 28	; E_3, 8
	dnote 30	; E_4, 8
	dnote 28	; E_3, 8
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	rest 8
	dnote 10	; A_2, 8
	dnote 28	; E_3, 8
	dnote 28	; E_3, 8
	note C#3, 12
	rest 4
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	dnote 10	; A_2, 8
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	dnote 10	; A_2, 8
	snd_ret

Song15_5144:
	dnote 74	; B_2, 8
	dnote 49	; B_3, 8
	rest 8
	note B_2, 6
	rest 2
	note D#3, 6
	rest 2
	note D#3, 8
	note B_2, 10
	rest 6
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	dnote 10	; A_2, 8
	dnote 10	; A_2, 8
	dnote 11	; A_3, 8
	rest 8
	snd_ret

Song15_Ch4:
	snd_duty12_env $71
	rest 2

Song15_5162:
	snd_call_3 Song15_5183
	snd_jsub2 Song15_518E
	snd_call 7, Song15_5183
	snd_jsub2 Song15_518E
	snd_jsub Song15_5198
	snd_jsub Song15_5198
	snd_jsub Song15_5198
	snd_jsub Song15_5198
	snd_call_3 Song15_5183
	snd_jsub2 Song15_518E
	snd_jump_back Song15_5162

Song15_5183:
	snd_jsub Song15_5198
	note $C0, 8
	dnote 83	; NOISE_5, 16
	dnote 14	; NOISE_5, 8
	note $C0, 8
	dnote 14	; NOISE_5, 8
	snd_ret

Song15_518E:
	snd_jsub Song15_5198
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	snd_jret2

Song15_5198:
	dnote 14	; NOISE_5, 8
	dnote 83	; NOISE_5, 16
	note $C0, 8
	dnote 83	; NOISE_5, 16
	note $C0, 8
	dnote 14	; NOISE_5, 8
	snd_jret

Song10_Ch1:
	rest 17
	snd_duty50_env $71
	note A_4, 6
	snd_env_33
	note A_4, 10
	snd_env_71
	note B_4, 6
	snd_env_33
	note B_4, 2
	snd_env_71
	note B_4, 6
	snd_env_33
	note B_4, 10
	snd_env_71
	note C_5, 6
	snd_env_33
	note C_5, 18
	snd_jsub2 Song10_5221

Song10_51BF:
	snd_env_71
	snd_vibrato_delay 1, 1, 1, 1
	rest 16
	snd_jsub2 Song10_51F5
	note C_5, 24
	snd_jsub2 Song10_5221
	snd_duty12_env $82
	snd_jsub2 Song10_523E
	note C_5, 24
	snd_duty50_env $71
	snd_jsub2 Song10_5221
	snd_env $81
	snd_call_3 Song10_5230
	note F_2, 11
	note F_2, 11
	note F#2, 10
	note G_2, 11
	note G_2, 11
	note B_2, 10
	note C_2, 16
	dnote 16	; C_3, 8
	dnote 16	; C_3, 8
	note C_3, 24
	dnote 15	; G_2, 8
	snd_jump_back Song10_51BF

Song10_51F5:
	dnote 21	; G_4, 8
	dnote 21	; G_4, 8
	dnote 29	; B_4, 8
	dnote 84	; C_5, 16
	note D_5, 24
	rest 48
	rest 16
	dnote 26	; E_5, 8
	dnote 26	; E_5, 8
	dnote 51	; F_5, 8
	note E_5, 16
	note C_5, 24
	rest 48
	rest 8
	note E_5, 16
	dnote 26	; E_5, 8
	note E_5, 16
	dnote 37	; D_5, 8
	dnote 84	; C_5, 16
	note D_5, 16
	dnote 37	; D_5, 8
	note D_5, 16
	dnote 17	; C_5, 8
	dnote 29	; B_4, 8
	dnote 84	; C_5, 16
	dnote 17	; C_5, 8
	dnote 17	; C_5, 8
	dnote 37	; D_5, 8
	dnote 26	; E_5, 8
	dnote 37	; D_5, 8
	snd_jret2

Song10_521F:
	snd_transpose_add -4

Song10_5221:
	snd_loop_2
	snd_env_71
	note E_5, 6
	snd_env_33
	note E_5, 2
	snd_loop_end
	snd_env_71
	note E_5, 6
	snd_env_33
	note E_5, 26
	snd_jret2

Song10_5230:
	note C_2, 24
	dnote 94	; C_2, 8
	note G_2, 24
	dnote 15	; G_2, 8
	note C_2, 24
	dnote 94	; C_2, 8
	note G_2, 16
	note G_2, 16
	snd_ret

Song10_523E:
	rest 16
	dnote 72	; D#4, 8
	rest 8
	note E_4, 6
	rest 2
	dnote 21	; G_4, 8
	rest 16
	rest 16
	dnote 93	; G#4, 8
	rest 8
	note A_4, 6
	rest 2
	dnote 29	; B_4, 8
	rest 16
	rest 16
	dnote 17	; C_5, 8
	rest 8
	note D_5, 6
	rest 2
	dnote 17	; C_5, 8
	rest 4
	note C#5, 1
	rest 1
	note D_5, 1
	rest 1
	dnote 71	; D#5, 8
	rest 16
	dnote 37	; D_5, 8
	rest 8
	note C_5, 6
	rest 2
	dnote 12	; A_4, 8
	rest 16
	rest 8
	note D#5, 6
	rest 2
	note E_5, 6
	rest 2
	note G_5, 6
	rest 2
	note E_5, 6
	rest 2
	note D#5, 6
	rest 2
	note D_5, 6
	rest 2
	dnote 17	; C_5, 8
	rest 8
	note A#4, 6
	rest 2
	note B_4, 6
	rest 2
	note D_5, 6
	rest 2
	note B_4, 6
	rest 2
	note A#4, 6
	rest 2
	note A_4, 6
	rest 2
	dnote 80	; G_4, 6
	rest 2
	dnote 12	; A_4, 8
	rest 8
	dnote 17	; C_5, 8
	rest 4
	note C#5, 1
	rest 1
	note D_5, 1
	rest 1
	note D#5, 6
	rest 2
	dnote 37	; D_5, 8
	rest 8
	snd_jret2

Song10_Ch2:
	snd_duty50_env $71
	rest 17
	snd_env_71
	note F_4, 6
	snd_env_33
	note F_4, 10
	snd_env_71
	dnote 80	; G_4, 6
	snd_env_33
	dnote 76	; G_4, 2
	snd_env_71
	dnote 80	; G_4, 6
	snd_env_33
	note G_4, 10
	snd_env_71
	dnote 80	; G_4, 6
	snd_env_33
	note G_4, 18
	snd_jsub2 Song10_521F
	snd_transpose_add 4

Song10_52E2:
	snd_env_37
	rest 11
	snd_vibrato_delay 2, 1, 2, 1
	rest 16
	snd_jsub2 Song10_51F5
	note C_5, 13
	snd_jsub2 Song10_521F
	snd_transpose_add 4
	snd_duty12_env $57
	rest 11
	snd_jsub2 Song10_523E
	note C_5, 13
	snd_duty50_env $71
	snd_jsub2 Song10_521F
	snd_transpose_add 4
	snd_duty50_env $53
	rest 7
	snd_call_3 Song10_5230
	note F_2, 11
	note F_2, 11
	note F#2, 10
	note G_2, 11
	note G_2, 11
	note B_2, 10
	note C_2, 16
	dnote 16	; C_3, 8
	dnote 16	; C_3, 8
	note C_3, 24
	note G_2, 1
	snd_jump_back Song10_52E2

Song10_Ch3:
	rest 1
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vibrato 2, 1, 2
	snd_duty_env40 $E0
	snd_vol_4
	dnote 25	; F_2, 8
	snd_vol_6
	dnote 89	; F_3, 16
	snd_vol_4
	dnote 25	; F_2, 8
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 61	; G_3, 16
	snd_vol_4
	dnote 15	; G_2, 8
	note C_2, 16
	dnote 16	; C_3, 8
	dnote 16	; C_3, 8
	note C_3, 24
	dnote 15	; G_2, 8

Song10_5340:
	snd_vibrato 2, 1, 2
	snd_loop_2
	snd_vol_4
	dnote 94	; C_2, 8
	snd_vol_6
	dnote 77	; C_3, 16
	snd_vol_4
	dnote 94	; C_2, 8
	snd_loop_end
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 61	; G_3, 16
	snd_vol_4
	dnote 15	; G_2, 8
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 18	; G_3, 8
	dnote 85	; G#3, 8
	snd_vol_4
	dnote 58	; G#2, 8
	snd_loop_2
	dnote 10	; A_2, 8
	snd_vol_6
	note A_3, 16
	snd_vol_4
	dnote 10	; A_2, 8
	snd_loop_end
	dnote 25	; F_2, 8
	snd_vol_6
	dnote 89	; F_3, 16
	snd_vol_4
	dnote 25	; F_2, 8
	dnote 25	; F_2, 8
	snd_vol_6
	dnote 32	; F_3, 8
	dnote 18	; G_3, 8
	snd_vol_4
	dnote 15	; G_2, 8
	snd_loop_2
	dnote 94	; C_2, 8
	snd_vol_6
	dnote 77	; C_3, 16
	snd_vol_4
	dnote 94	; C_2, 8
	snd_loop_end
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 61	; G_3, 16
	snd_vol_4
	dnote 15	; G_2, 8
	snd_loop_2
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 18	; G_3, 8
	snd_vol_4
	snd_loop_end
	dnote 25	; F_2, 8
	snd_vol_6
	dnote 89	; F_3, 16
	snd_vol_4
	dnote 25	; F_2, 8
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 61	; G_3, 16
	snd_vol_4
	dnote 15	; G_2, 8
	note C_2, 16
	dnote 16	; C_3, 8
	dnote 16	; C_3, 8
	note C_3, 24
	dnote 15	; G_2, 8
	snd_loop_2
	dnote 94	; C_2, 8
	snd_vol_6
	dnote 77	; C_3, 16
	snd_vol_4
	dnote 94	; C_2, 8
	snd_loop_end
	dnote 31	; E_2, 8
	snd_vol_6
	note E_3, 16
	snd_vol_4
	dnote 31	; E_2, 8
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 28	; E_3, 8
	snd_vol_4
	dnote 31	; E_2, 8
	snd_vol_6
	dnote 28	; E_3, 8
	snd_vol_4
	snd_loop_2
	dnote 25	; F_2, 8
	snd_vol_6
	dnote 89	; F_3, 16
	snd_vol_4
	dnote 25	; F_2, 8
	snd_loop_end
	note F#2, 8
	snd_vol_6
	note F#3, 16
	snd_vol_4
	note F#2, 8
	note F#2, 8
	snd_vol_6
	note F#3, 8
	snd_vol_4
	note F#2, 8
	snd_vol_6
	note F#3, 8
	snd_vol_4
	snd_loop_2
	dnote 94	; C_2, 8
	snd_vol_6
	dnote 77	; C_3, 16
	snd_vol_4
	dnote 94	; C_2, 8
	snd_loop_end
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 61	; G_3, 16
	snd_vol_4
	dnote 15	; G_2, 8
	snd_loop_2
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 18	; G_3, 8
	snd_vol_4
	snd_loop_end
	dnote 25	; F_2, 8
	snd_vol_6
	dnote 89	; F_3, 16
	snd_vol_4
	dnote 25	; F_2, 8
	dnote 15	; G_2, 8
	snd_vol_6
	dnote 61	; G_3, 16
	snd_vol_4
	dnote 15	; G_2, 8
	note C_2, 16
	dnote 16	; C_3, 8
	dnote 16	; C_3, 8
	note C_3, 24
	dnote 15	; G_2, 8
	note C_2, 16
	snd_wave $70	; wave 7
	snd_duty $E8
	snd_transpose 24
	snd_vibrato_delay 2, 1, 2, 1
	snd_jsub2 Song10_5405
	rest 16
	snd_jsub2 Song10_5405
	rest 16
	snd_jsub2 Song10_5405
	rest 16
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_duty $E0
	rest 112
	snd_jump_back Song10_5340

Song10_5405:
	snd_vol_4
	dnote 80	; G_4, 6
	snd_vol_6
	note G_4, 10
	snd_vol_4
	note C#4, 6
	snd_vol_6
	note C#4, 2
	snd_vol_4
	note C#4, 6
	snd_vol_6
	note C#4, 10
	snd_vol_4
	dnote 80	; G_4, 6
	snd_vol_6
	note G_4, 10
	snd_vol_4
	dnote 80	; G_4, 6
	snd_vol_6
	note G_4, 10
	snd_vol_4
	dnote 80	; G_4, 6
	snd_vol_6
	dnote 76	; G_4, 2
	snd_vol_4
	note C#4, 6
	snd_vol_6
	note C#4, 10
	snd_vol_4
	note C#4, 6
	snd_vol_6
	note C#4, 2
	snd_vol_4
	note C#4, 6
	snd_vol_6
	note C#4, 2
	snd_jret2

Song10_Ch4:
	snd_duty50_env $71
	rest 1
	snd_call_1 Song10_547A

Song10_543E:
	snd_jsub2 Song10_5462
	snd_call 7, Song10_5479
	snd_jsub2 Song10_5463
	snd_call 7, Song10_5479
	snd_jsub2 Song10_5463
	snd_call_6 Song10_5479
	snd_env $52
	note NOISE_5, 11
	note NOISE_5, 11
	note NOISE_5, 10
	note NOISE_10, 11
	note NOISE_10, 11
	note NOISE_10, 10
	snd_jump_back Song10_543E

Song10_5462:
	snd_env_71

Song10_5463:
	dnote 20	; NOISE_13, 8
	snd_env $21
	dnote 92	; NOISE_1, 8
	snd_env $52
	note NOISE_7, 8
	note NOISE_7, 8
	note NOISE_7, 8
	snd_env $21
	dnote 92	; NOISE_1, 8
	snd_env $52
	dnote 20	; NOISE_13, 8
	snd_env $25
	dnote 20	; NOISE_13, 8
	snd_jret2

Song10_5479:
	snd_env_71

Song10_547A:
	dnote 20	; NOISE_13, 8
	snd_env $21
	dnote 92	; NOISE_1, 8
	snd_env_32
	dnote 92	; NOISE_1, 8
	snd_env_71
	dnote 20	; NOISE_13, 8
	dnote 20	; NOISE_13, 8
	snd_env $21
	dnote 92	; NOISE_1, 8
	snd_env $52
	note NOISE_7, 8
	snd_env_71
	dnote 20	; NOISE_13, 8
	snd_ret

Song09_Ch1:
	snd_duty25_env $72
	snd_jsub2 Song09_54AB
	snd_env $42
	snd_jsub2 Song09_54C1
	snd_env $72
	dnote 19	; F_4, 8
	snd_end

Song09_Ch2:
	rest 5
	snd_duty25_env $45
	snd_jsub2 Song09_54AB
	snd_env $27
	snd_jsub2 Song09_54C1
	snd_env $45
	dnote 19	; F_4, 8
	snd_end

Song09_54AB:
	note G_4, 3
	note A_4, 3
	note A#4, 9
	note A_4, 7
	note G_4, 9
	note E_4, 7
	note D_4, 9
	note F_4, 7
	note F#4, 9
	note G_4, 23
	dnote 3	; F_4, 4
	snd_jret2

Song09_54C1:
	dnote 87	; D_4, 3
	snd_call 5, Song09_54CA
	note F_4, 2
	dnote 67	; D_4, 2
	snd_jret2

Song09_54CA:
	note F_4, 3
	dnote 87	; D_4, 3
	snd_ret

Song09_Ch3:
	rest 6
	snd_wave $20	; wave 2
	snd_vibrato 2, 1, 2
	snd_duty_env40 $D0
	dnote 77	; C_3, 16
	dnote 77	; C_3, 16
	note D_3, 9
	note F_3, 7
	note F#3, 9
	note G_3, 23
	snd_duty $01
	note G_2, 36
	rest 5
	snd_duty $D0
	note G_2, 3
	note F#2, 2
	note F_2, 2
	note E_2, 2
	note D#2, 2
	note D_2, 2
	note C#2, 2
	note C_2, 2
	snd_end

Song09_Ch4:
	snd_duty12_env $51
	note NOISE_5, 3
	note NOISE_5, 3
	snd_env_71
	note NOISE_13, 9
	snd_env_51
	note NOISE_5, 7
	snd_env $42
	note NOISE_9, 9
	note NOISE_9, 7
	snd_env_51
	note NOISE_5, 9
	snd_env $42
	note NOISE_9, 7
	snd_env_71
	note NOISE_13, 9
	snd_env_51
	note NOISE_5, 2
	note NOISE_5, 21
	snd_env_71
	note NOISE_13, 32
	snd_env_51
	note NOISE_9, 3
	note NOISE_9, 3
	note NOISE_10, 3
	snd_env $72
	note NOISE_13, 16
	snd_end

Song08_Ch1:
	snd_duty12_env $84
	snd_vibrato_delay 1, 1, 2, 1
	dnote 19	; F_4, 8
	dnote 12	; A_4, 8
	dnote 55	; A#4, 8
	dnote 84	; C_5, 16
	dnote 84	; C_5, 16
	note G_4, 16
	dnote 12	; A_4, 8
	dnote 55	; A#4, 8
	dnote 17	; C_5, 8
	dnote 37	; D_5, 8
	dnote 84	; C_5, 16
	rest 8
	dnote 21	; G_4, 8
	dnote 19	; F_4, 8
	dnote 21	; G_4, 8
	dnote 19	; F_4, 8
	dnote 21	; G_4, 8
	note G_4, 24
	dnote 19	; F_4, 8
	snd_env $78
	note F_4, 32
	snd_end

Song08_Ch2:
	snd_duty50_env $43
	rest 8
	snd_transpose_12
	snd_vibrato_delay 1, 1, 1, 1
	snd_length_8
	rest
	note F_5
	note E_5
	note C_5
	note G_5
	dnote 52	; G_5, 4
	dnote 40	; A_5, 4
	note G_5
	note E_5
	rest
	note G_5
	note A_5
	note F_5
	note E_5
	dnote 23	; E_5, 4
	dnote 41	; F_5, 4
	note E_5
	note C_5
	rest
	note A#5
	note A_5
	note G_5
	note E_5
	dnote 23	; E_5, 4
	dnote 41	; F_5, 4
	note G_5
	note E_5
	snd_length 3
	note F_5
	snd_duty50_env $32
	note E_5
	note F_5
	note E_5
	note F_5
	note E_5
	note F_5
	note E_5
	note F_5
	note E_5
	snd_length_off
	note F_5, 2
	snd_env_38
	note F_5, 32
	snd_end

Song08_Ch3:
	snd_wave $A0	; past TblWave: reads $4795 (SFX data) as the wave
	snd_duty_env40 $D0
	rest 8
	snd_vibrato 2, 1, 2
	snd_length 16
	note F_3
	note F_3
	note E_3
	note E_3
	note D_3
	note D_3
	note C_3
	note C_3
	note A#2
	note A#2
	note C_3
	note C_3
	note F_3
	snd_length_off
	dnote 16	; C_3, 8
	dnote 10	; A_2, 8
	snd_duty_env_len $E0, $40, $80
	note F_2, 32
	snd_end

Song08_Ch4:
	snd_duty12_env $51
	dnote 92	; NOISE_1, 8
	snd_loop_3
	dnote 92	; NOISE_1, 8
	dnote 83	; NOISE_5, 16
	dnote 83	; NOISE_5, 16
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	snd_loop_end
	dnote 14	; NOISE_5, 8
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 16
	snd_end

Song01_Ch1:
	rest 4
	snd_duty12_env $52
	dnote 9	; C_4, 4
	dnote 9	; C_4, 4
	dnote 9	; C_4, 4
	snd_jsub2 Song01_56A4
	dnote 63	; F_4, 12
	snd_jsub2 Song01_563A

Song01_55D2:
	snd_jsub2 Song01_566B
	snd_duty25_env $40
	snd_env_53
	dnote 57	; A#4, 12
	note A#4, 5
	note A#4, 7
	dnote 81	; A_4, 5
	dnote 62	; G_4, 12
	snd_jsub Song01_5684
	snd_jsub Song01_565A
	snd_jsub2 Song01_563A
	snd_duty50_env $62
	snd_jsub Song01_5645
	rest 7
	dnote 69	; A_4, 12
	dnote 81	; A_4, 5
	note A_4, 7
	note G_4, 5
	dnote 63	; F_4, 12
	note G_4, 7
	note G_4, 5
	note A_4, 7
	note G_4, 29
	snd_jsub Song01_5645
	rest 7
	dnote 62	; G_4, 12
	dnote 81	; A_4, 5
	note A#4, 7
	dnote 81	; A_4, 5
	dnote 62	; G_4, 12
	dnote 63	; F_4, 12
	snd_jsub2 Song01_563A
	snd_jsub2 Song01_56A4
	rest 7
	dnote 69	; A_4, 12
	note A#4, 5
	note C_5, 7
	note A#4, 5
	dnote 69	; A_4, 12
	snd_jsub2 Song01_56A4
	rest 7
	dnote 62	; G_4, 12
	dnote 81	; A_4, 5
	note A#4, 7
	dnote 81	; A_4, 5
	dnote 62	; G_4, 12
	rest 7
	dnote 57	; A#4, 12
	note C_5, 5
	note D_5, 7
	note C_5, 5
	dnote 57	; A#4, 12
	rest 7
	dnote 78	; D_5, 12
	note E_5, 5
	note F_5, 12
	note G_5, 12
	snd_jump_back Song01_55D2

Song01_563A:
	snd_duty50_env $61
	note F_5, 7
	note F_5, 5
	snd_env $62
	note F_5, 24
	snd_jret2

Song01_5645:
	rest 7
	note C_5, 12
	note C_5, 5
	note C_5, 7
	note A#4, 5
	dnote 69	; A_4, 12
	rest 7
	dnote 57	; A#4, 12
	note A#4, 5
	note A#4, 7
	dnote 81	; A_4, 5
	dnote 62	; G_4, 12
	snd_jret

Song01_565A:
	dnote 57	; A#4, 12
	snd_env $62
	note A#4, 5
	snd_env $64
	note A#4, 7
	snd_env $62
	dnote 81	; A_4, 5
	snd_env $64
	dnote 62	; G_4, 12
	dnote 63	; F_4, 12
	snd_jret

Song01_566B:
	snd_duty12_env $64
	dnote 69	; A_4, 12
	snd_jsub Song01_5687
	dnote 69	; A_4, 12
	snd_env $62
	note A#4, 5
	snd_env $64
	note C_5, 7
	snd_env $62
	note A#4, 5
	snd_env $64
	dnote 69	; A_4, 12
	note G_4, 7
	snd_jret2

Song01_5684:
	snd_duty12_env $64
	dnote 69	; A_4, 12

Song01_5687:
	snd_env $62
	note C_5, 12
	snd_env $64
	dnote 69	; A_4, 12
	snd_env $62
	note C_5, 5
	snd_env $52
	note C#5, 2
	snd_env $62
	dnote 78	; D_5, 12
	dnote 78	; D_5, 12
	note C_5, 5
	snd_env $64
	dnote 78	; D_5, 12
	snd_env $62
	note F_5, 19
	snd_jret

Song01_56A4:
	snd_duty12_env $72
	note F_4, 7
	dnote 63	; F_4, 12
	dnote 63	; F_4, 12
	snd_duty25_env $43
	note D_4, 5
	dnote 63	; F_4, 12
	snd_duty12_env $72
	note F_4, 7
	dnote 63	; F_4, 12
	dnote 63	; F_4, 12
	snd_duty25_env $43
	note C_4, 5
	dnote 63	; F_4, 12
	note C_4, 7
	snd_duty12_env $72
	note E_4, 12
	dnote 60	; F_4, 5
	note G_4, 7
	dnote 60	; F_4, 5
	note E_4, 12
	snd_jret2

Song01_Ch2:
	rest 4
	snd_duty12_env $52
	dnote 5	; A_3, 4
	dnote 5	; A_3, 4
	dnote 5	; A_3, 4
	snd_jsub2 Song01_5764
	dnote 70	; A_3, 12
	snd_jsub2 Song01_5745
	snd_transpose_12

Song01_56D6:
	snd_jsub2 Song01_566B
	snd_transpose_0
	snd_duty25_env $40
	snd_env_53
	dnote 62	; G_4, 12
	note G_4, 5
	note G_4, 7
	dnote 60	; F_4, 5
	note E_4, 12
	snd_transpose_12
	snd_jsub Song01_5684
	snd_jsub Song01_565A
	snd_transpose_0
	snd_jsub2 Song01_5745
	snd_duty50_env $62
	snd_jsub Song01_5750
	rest 7
	dnote 63	; F_4, 12
	dnote 60	; F_4, 5
	note F_4, 7
	note E_4, 5
	note D_4, 12
	note E_4, 7
	note E_4, 5
	note F_4, 7
	note E_4, 29
	snd_jsub Song01_5750
	rest 7
	note E_4, 12
	dnote 60	; F_4, 5
	note G_4, 7
	dnote 60	; F_4, 5
	note E_4, 12
	dnote 70	; A_3, 12
	snd_jsub2 Song01_5745
	snd_jsub2 Song01_5764
	rest 7
	dnote 63	; F_4, 12
	note G_4, 5
	note A_4, 7
	note G_4, 5
	dnote 63	; F_4, 12
	snd_jsub2 Song01_5764
	rest 7
	note E_4, 12
	dnote 60	; F_4, 5
	note G_4, 7
	dnote 60	; F_4, 5
	note E_4, 12
	rest 7
	dnote 62	; G_4, 12
	dnote 81	; A_4, 5
	note A#4, 7
	dnote 81	; A_4, 5
	dnote 62	; G_4, 12
	rest 7
	dnote 57	; A#4, 12
	note C_5, 5
	dnote 78	; D_5, 12
	snd_transpose_12
	note E_4, 12
	snd_jump_back Song01_56D6

Song01_5745:
	snd_duty50_env $61
	note F_3, 7
	note F_3, 5
	snd_env $62
	note F_3, 24
	snd_jret2

Song01_5750:
	rest 7
	dnote 69	; A_4, 12
	dnote 81	; A_4, 5
	note A_4, 7
	note G_4, 5
	dnote 63	; F_4, 12
	rest 7
	dnote 62	; G_4, 12
	note G_4, 5
	note G_4, 7
	dnote 60	; F_4, 5
	note D_4, 12
	snd_jret

Song01_5764:
	snd_duty12_env $72
	note D_4, 7
	note D_4, 12
	note D_4, 12
	snd_duty25_env $43
	note A#3, 5
	note D_4, 12
	snd_duty12_env $72
	note C_4, 7
	dnote 90	; C_4, 12
	dnote 90	; C_4, 12
	snd_duty25_env $43
	dnote 64	; A_3, 5
	dnote 90	; C_4, 12
	note G_3, 7
	snd_duty12_env $72
	dnote 90	; C_4, 12
	note D_4, 5
	note E_4, 7
	note D_4, 5
	dnote 90	; C_4, 12
	snd_jret2

Song01_Ch3:
	rest 2
	snd_transpose_12
	rest 1
	snd_wave $20	; wave 2
	rest 1
	snd_duty_env40 $F0
	dnote 66	; C_3, 4
	dnote 66	; C_3, 4
	dnote 66	; C_3, 4
	snd_vibrato_delay 1, 1, 2, 2
	snd_duty_env40 $DA
	snd_jsub Song01_5808
	snd_jsub Song01_57E6
	snd_duty $D8

Song01_57A6:
	snd_loop_2
	snd_jsub Song01_57F9
	note F_2, 19
	note A_2, 17
	note A#2, 12
	dnote 91	; C_3, 12
	note D_3, 12
	note E_3, 12
	dnote 91	; C_3, 12
	snd_jsub Song01_57F9
	snd_jsub Song01_57E6
	snd_loop_end
	snd_jsub Song01_5808
	dnote 91	; C_3, 12
	note D_3, 12
	note E_3, 12
	dnote 91	; C_3, 12
	note F_2, 12
	note G_2, 12
	note A_2, 12
	note F_2, 12
	snd_jsub Song01_5808
	snd_loop_3
	note C_3, 19
	note C_3, 17
	note C_3, 5
	rest 2
	note C_3, 5
	snd_loop_end
	dnote 91	; C_3, 12
	note A#2, 12
	note A_2, 12
	note G_2, 12
	snd_jump_back Song01_57A6

Song01_57E6:
	note C_3, 7
	dnote 91	; C_3, 12
	note D_3, 5
	note E_3, 7
	note D_3, 5
	dnote 91	; C_3, 12
	note F_2, 12
	note F_3, 7
	note F_3, 5
	note F_3, 24
	snd_jret

Song01_57F9:
	note F_2, 19
	note A_2, 17
	note F_2, 7
	note A_2, 5
	note A#2, 19
	note D_3, 17
	note A#2, 12
	snd_jret

Song01_5808:
	note A#2, 7
	note A#2, 12
	note A#2, 12
	rest 17
	note F_2, 7
	note F_2, 12
	note F_2, 12
	rest 17
	snd_jret

Song01_Ch4:
	rest 4
	snd_duty12_env $31
	note NOISE_2, 4
	snd_vol_4
	note NOISE_2, 4
	snd_vol_5
	note NOISE_2, 4
	snd_loop_2
	note NOISE_3, 7
	dnote 53	; NOISE_3, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_5
	dnote 53	; NOISE_3, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_5
	dnote 53	; NOISE_3, 5
	note NOISE_3, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	snd_vol_5
	snd_loop_end
	note NOISE_3, 7
	dnote 53	; NOISE_3, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_5
	dnote 53	; NOISE_3, 5
	note NOISE_3, 7
	dnote 53	; NOISE_3, 5
	note NOISE_3, 12
	note NOISE_3, 12
	snd_vol_6
	note NOISE_10, 7
	note NOISE_10, 5
	note NOISE_10, 24

Song01_584F:
	snd_loop_2
	snd_call_3 Song01_589F
	snd_call_1 Song01_5889
	snd_call_2 Song01_589F
	snd_vol_7
	note NOISE_13, 7
	dnote 56	; NOISE_13, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_7
	dnote 56	; NOISE_13, 5
	snd_vol_5
	note NOISE_7, 7
	snd_vol_7
	dnote 56	; NOISE_13, 5
	note NOISE_13, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	snd_vol_7
	note NOISE_13, 7
	snd_vol_2
	dnote 86	; NOISE_2, 5
	snd_vol_5
	note NOISE_7, 7
	note NOISE_7, 5
	note NOISE_7, 24
	snd_loop_end
	snd_call_2 Song01_589F
	snd_call_2 Song01_5889
	snd_call_2 Song01_589F
	snd_call_3 Song01_589F
	snd_call_1 Song01_5889
	snd_jump_back Song01_584F

Song01_5889:
	snd_vol_7
	note NOISE_13, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	snd_vol_7
	note NOISE_13, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	snd_vol_5
	note NOISE_7, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	snd_vol_7
	note NOISE_13, 7
	snd_vol_5
	note NOISE_7, 5
	snd_ret

Song01_589F:
	snd_vol_7
	note NOISE_13, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	note NOISE_2, 7
	snd_vol_7
	dnote 56	; NOISE_13, 5
	snd_vol_4
	note NOISE_3, 7
	snd_vol_3
	dnote 86	; NOISE_2, 5
	snd_vol_5
	note NOISE_7, 7
	note NOISE_7, 5
	snd_ret

; tail of the bank-0 song start routine at $1E43
SndInitSong_Hardware:
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR52],a
	ldh [rNR50],a
	ldh [rNR51],a
	jp $1E7D


SECTION "DKL SRAM songs, bank $03", ROMX[$608C], BANK[$03]
; Each song is copied to SRAM $A000 ($4B7 bytes) by the bank-0 routine at $08C8.
; The SRAM bank numbers below only keep the copies apart for the linker.

LOAD "DKL song 07 (SRAM copy)", SRAM[$A000], BANK[0]

Song07_Ch1:
	snd_duty25_env $F0
	snd_env $72
	snd_loop_2
	snd_vol_4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_vol_6
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_vol_4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_vol_2
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_loop_end
	snd_loop_2
	snd_vol_4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_vol_6
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_vol_4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_vol_2
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_loop_end
	snd_duty50_env $40
	snd_vibrato_delay 2, 3, 3, 4
	snd_jsub2 Song07_A0D7
	snd_vol_2
	snd_jsub2 Song07_A0A4
	snd_vibrato_off
	snd_duty25_env $52
	snd_call_2 Song07_A0C6
	snd_jsub2 Song07_A0BD
	snd_jsub2 Song07_A0B4
	snd_jsub2 Song07_A0BD
	snd_jsub2 Song07_A0AB
	snd_length_off
	snd_duty25_env $63
	snd_vibrato_delay 2, 3, 3, 4
	snd_call_2 Song07_A07B
	snd_vibrato_off
	snd_loop_2
	snd_duty12_env $81
	snd_jsub2 Song07_A072
	snd_env_61
	snd_jsub2 Song07_A072
	snd_env $42
	snd_jsub2 Song07_A072
	snd_env_23
	snd_jsub2 Song07_A072
	snd_loop_end
	snd_jump_back Song07_Ch1

Song07_A072:
	dnote 0	; A_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 5	; A_3, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	snd_jret2

Song07_A07B:
	note E_4, 8
	note A_4, 4
	note B_4, 8
	note C_5, 8
	note F_4, 12
	note A_4, 4
	note B_4, 8
	note C_5, 12
	note G_4, 8
	note B_4, 4
	note C_5, 8
	note D_5, 12
	note F_4, 4
	note G_4, 4
	note A_4, 4
	note C_5, 4
	note G_4, 4
	note C_5, 4
	note D_5, 4
	note G_5, 4
	snd_ret

Song07_A0A4:
	note G_4, 11
	note F_4, 11
	note E_4, 10
	snd_length_4

Song07_A0AB:
	note C_4
	note A_3
	note F_3
	note C_4
	note D_4
	note B_3
	note G_3
	note D_4
	snd_jret2

Song07_A0B4:
	note C_4
	note D_4
	note G_3
	note C_4
	note D_4
	note G_3
	note C_4
	note D_4
	snd_jret2

Song07_A0BD:
	note G_4
	note A_3
	note D_4
	note F_4
	note A_3
	note D_4
	note E_4
	note A_3
	snd_jret2

Song07_A0C6:
	note G_4
	note G_3
	note B_3
	note F_4
	note G_3
	note B_3
	note E_4
	note G_3
	note C_4
	note B_3
	note C_4
	note G_4
	note C_5
	note B_4
	note C_5
	note G_5
	snd_ret

Song07_A0D7:
	dnote 29	; B_4, 8
	dnote 17	; C_5, 8
	dnote 29	; B_4, 8
	dnote 17	; C_5, 8
	note B_4, 16
	dnote 21	; G_4, 8
	note E_4, 24
	rest 16
	note E_4, 11
	note F_4, 11
	note G_4, 10
	note G_4, 30
	rest 2
	note F_4, 16
	dnote 30	; E_4, 8
	note C_4, 28
	rest 4
	dnote 27	; B_3, 4
	dnote 9	; C_4, 4
	note D_4, 32
	note C_5, 20
	note D_5, 12
	note B_4, 20
	note C_5, 12
	note A_4, 20
	note B_4, 12
	note G_4, 20
	rest 12
	note G_4, 11
	note F_4, 11
	note E_4, 10
	note G_4, 24
	rest 8
	snd_jret2

Song07_Ch2:
	rest 5

Song07_A114:
	snd_duty25_env $F0
	snd_env $75
	snd_loop_2
	snd_vol_2
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_vol_3
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_vol_2
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_vol_1
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 5	; A_3, 4
	snd_loop_end
	snd_loop_2
	snd_vol_2
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_vol_3
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_vol_2
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_vol_1
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	snd_loop_end
	snd_duty50_env $20
	snd_vibrato_delay 2, 1, 5, 4
	snd_jsub2 Song07_A0D7
	snd_vol_1
	snd_jsub2 Song07_A0A4
	snd_vibrato_off
	snd_duty25_env $26
	snd_call_2 Song07_A0C6
	snd_jsub2 Song07_A0BD
	snd_jsub2 Song07_A0B4
	snd_jsub2 Song07_A0BD
	snd_jsub2 Song07_A0AB
	snd_length_off
	snd_duty25_env $37
	snd_vibrato_delay 2, 3, 3, 4
	snd_call_2 Song07_A07B
	snd_vibrato_off
	snd_loop_2
	snd_duty12_env $44
	snd_jsub2 Song07_A072
	snd_env $34
	snd_jsub2 Song07_A072
	snd_env $25
	snd_jsub2 Song07_A072
	snd_env $17
	snd_jsub2 Song07_A072
	snd_loop_end
	snd_jump_back Song07_A114

Song07_Ch3:
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vibrato 2, 1, 2

Song07_A18F:
	snd_duty_env_len $E0, $60, $80
	note F_2, 64
	snd_duty_env40 $D8
	note F_2, 20
	snd_vol_6
	dnote 36	; F_2, 4
	snd_vol_4
	dnote 36	; F_2, 4
	snd_vol_6
	dnote 36	; F_2, 4
	snd_vol_4
	dnote 36	; F_2, 4
	snd_vol_6
	note F_2, 28
	snd_duty_env_len $E0, $60, $80
	note B_2, 64
	snd_duty_env40 $D8
	note B_2, 20
	snd_vol_6
	note B_2, 4
	snd_vol_4
	note B_2, 4
	snd_vol_6
	note B_2, 4
	snd_vol_4
	note B_2, 4
	snd_vol_6
	note B_2, 28
	snd_length_4
	snd_jsub2 Song07_A21F
	snd_jsub2 Song07_A21F
	snd_length_off
	snd_duty $DA
	snd_call_2 Song07_A20A
	snd_transpose 10
	snd_call_2 Song07_A20A
	snd_transpose_12
	snd_duty $E2
	snd_vol_4
	snd_length_4
	snd_loop_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note F_2
	note F_2
	note F_2
	note F_2
	note G_2
	note G_2
	note G_2
	note G_2
	snd_loop_end
	snd_length_off
	snd_loop_4
	snd_duty_env40 $D8
	note A_2, 20
	snd_vol_6
	dnote 35	; A_2, 4
	snd_vol_4
	dnote 35	; A_2, 4
	snd_vol_6
	dnote 35	; A_2, 4
	snd_vol_4
	dnote 35	; A_2, 4
	snd_vol_6
	note A_2, 28
	snd_loop_end
	snd_jump_back Song07_A18F

Song07_A20A:
	snd_vol_4
	dnote 31	; E_2, 8
	snd_vol_6
	note E_2, 4
	snd_vol_4
	note E_2, 4
	dnote 31	; E_2, 8
	snd_vol_4
	dnote 31	; E_2, 8
	snd_vol_4
	dnote 10	; A_2, 8
	snd_vol_6
	dnote 35	; A_2, 4
	snd_vol_4
	dnote 35	; A_2, 4
	dnote 10	; A_2, 8
	snd_vol_4
	dnote 10	; A_2, 8
	snd_ret

Song07_A21F:
	snd_duty $E8
	snd_loop_4
	snd_vol_4
	note A_2
	note E_3
	note G_3
	snd_vol_6
	note G_3
	note A_2
	note E_3
	note G_3
	note G_3
	snd_loop_end
	snd_loop_2
	snd_vol_4
	note F_2
	note C_3
	note E_3
	snd_vol_6
	note E_3
	note F_2
	note C_3
	note E_3
	note E_3
	snd_loop_end
	snd_loop_2
	snd_vol_4
	note G_2
	note D_3
	note F_3
	snd_vol_6
	note F_3
	note G_2
	note D_3
	note F_3
	note F_3
	snd_loop_end
	snd_jret2

Song07_Ch4:
	snd_duty12_env $62
	snd_call 12, Song07_A261

Song07_A24C:
	snd_loop 16
	snd_env_51
	dnote 20	; NOISE_13, 8
	snd_env_71
	dnote 88	; NOISE_1, 4
	snd_env $52
	note NOISE_13, 4
	dnote 20	; NOISE_13, 8
	snd_env_71
	dnote 88	; NOISE_1, 4
	snd_env_32
	dnote 88	; NOISE_1, 4
	snd_loop_end
	snd_call_16 Song07_A261
	snd_jump_back Song07_A24C

Song07_A261:
	snd_env $54
	note NOISE_13, 16
	snd_env_71
	dnote 88	; NOISE_1, 4
	snd_env $41
	dnote 88	; NOISE_1, 4
	snd_env $52
	dnote 20	; NOISE_13, 8
	snd_env $54
	note NOISE_13, 16
	snd_env_71
	dnote 88	; NOISE_1, 4
	snd_env $41
	dnote 88	; NOISE_1, 4
	snd_env_23
	dnote 88	; NOISE_1, 4
	snd_env $14
	dnote 88	; NOISE_1, 4
	snd_ret
ENDL

LOAD "DKL song 20 (SRAM copy)", SRAM[$A000], BANK[1]

Song20_Ch1:
	snd_length_8

Song20_A001:
	snd_duty50_env $41
	snd_jsub2 Song20_A157
	snd_jsub2 Song20_A156
	snd_env $81
	snd_jsub2 Song20_A157
	snd_jsub2 Song20_A156
	snd_env $41
	snd_jsub2 Song20_A14D
	snd_env_61
	snd_jsub2 Song20_A14D
	snd_env $41
	note D#5
	note D_5
	note G_4
	note A#4
	snd_duty12_env $51
	snd_jsub2 Song20_A1E2
	snd_env $41
	snd_jsub2 Song20_A205
	snd_duty12_env $67
	snd_jsub2 Song20_A183
	snd_duty50_env $67
	snd_jsub2 Song20_A160
	snd_vibrato_off
	snd_jsub2 Song20_A12F
	rest 64
	snd_jsub2 Song20_A12F
	snd_duty50_env $41
	rest 64
	snd_length_8
	snd_jsub2 Song20_A126
	snd_jsub2 Song20_A125
	snd_env $81
	snd_jsub2 Song20_A126
	snd_jsub2 Song20_A125
	snd_env $41
	snd_jsub2 Song20_A11C
	snd_jsub2 Song20_A11B
	snd_env $81
	snd_jsub2 Song20_A11C
	snd_jsub2 Song20_A11B
	snd_env $41
	snd_jsub2 Song20_A126
	snd_jsub2 Song20_A125
	snd_env $81
	snd_jsub2 Song20_A126
	snd_jsub2 Song20_A125
	snd_env $41
	snd_jsub2 Song20_A11C
	snd_jsub2 Song20_A11B
	snd_env $81
	snd_jsub2 Song20_A11C
	snd_jsub2 Song20_A11B
	snd_jump_back Song20_A001

Song20_Ch2:
	rest 12
	snd_length_8

Song20_A085:
	snd_duty50_env $16
	snd_jsub2 Song20_A157
	snd_env $25
	snd_jsub2 Song20_A157
	snd_env $34
	snd_jsub2 Song20_A157
	snd_env $25
	snd_jsub2 Song20_A157
	snd_env $25
	snd_jsub2 Song20_A14D
	snd_env $34
	snd_jsub2 Song20_A14D
	snd_env $25
	note D#5
	note D_5
	note G_4
	note A#4
	snd_duty12_env $33
	snd_jsub2 Song20_A1E2
	snd_env $24
	snd_jsub2 Song20_A205
	snd_duty12_env $28
	snd_jsub2 Song20_A183
	snd_duty50_env $28
	snd_jsub2 Song20_A160
	snd_vibrato_off
	snd_jsub2 Song20_A13E
	rest 64
	snd_jsub2 Song20_A13E
	snd_duty50_env $16
	rest 64
	snd_length_8
	snd_jsub2 Song20_A126
	snd_env $25
	snd_jsub2 Song20_A126
	snd_env $34
	snd_jsub2 Song20_A126
	snd_env $25
	snd_jsub2 Song20_A126
	snd_env $16
	snd_jsub2 Song20_A11C
	snd_env $25
	snd_jsub2 Song20_A11C
	snd_env $34
	snd_jsub2 Song20_A11C
	snd_env $25
	snd_jsub2 Song20_A11C
	snd_env $16
	snd_jsub2 Song20_A126
	snd_env $25
	snd_jsub2 Song20_A126
	snd_env $34
	snd_jsub2 Song20_A126
	snd_env $25
	snd_jsub2 Song20_A126
	snd_env $16
	snd_jsub2 Song20_A11C
	snd_env $25
	snd_jsub2 Song20_A11C
	snd_env $34
	snd_jsub2 Song20_A11C
	snd_env $25
	snd_jsub2 Song20_A11C
	snd_jump_back Song20_A085

Song20_A11B:
	snd_env_61

Song20_A11C:
	note C_5
	note A#4
	note D#4
	note F_4
	note G#4
	note G_4
	note D#4
	note C_4
	snd_jret2

Song20_A125:
	snd_env_61

Song20_A126:
	note D_5
	note D#5
	note A#4
	note G_4
	note D_5
	note D#5
	note A#4
	note G_4
	snd_jret2

Song20_A12F:
	snd_duty25_env $62
	note A#5, 8
	snd_length_8
	note A#4
	note A#5
	note A#4
	snd_env $42
	note A#5
	note A#4
	note A#5
	note A#4
	snd_jret2_length_off

Song20_A13E:
	snd_duty25_env $33
	note A#5, 8
	snd_length_8
	note A#4
	note A#5
	note A#4
	snd_env $24
	note A#5
	note A#4
	note A#5
	note A#4
	snd_jret2_length_off

Song20_A14D:
	note D#5
	note D_5
	note G_4
	note A#4
	note C_5
	note A#4
	note D_4
	note F_4
	snd_jret2

Song20_A156:
	snd_env_61

Song20_A157:
	note G#4
	note G_4
	note C_4
	note D#4
	note G#4
	note G_4
	note A#4
	note F_4
	snd_jret2

Song20_A160:
	rest 16
	note G#4, 8
	note G_4, 8
	note G#4, 16
	note G_4, 8
	note G#4, 24
	note G_4, 8
	note C_4, 48
	rest 8
	note G#4, 8
	note G_4, 8
	note G#4, 16
	note G_4, 8
	note A#4, 24
	note G#4, 8
	note G_4, 24
	note F_4, 16
	snd_jret2

Song20_A183:
	snd_vibrato_delay 2, 1, 3, 6
	snd_transpose_12
	note C#4, 2
	note D_4, 14
	note C_4, 8
	note G_3, 72
	rest 16
	note D_4, 8
	note C_4, 8
	note D_4, 16
	note D#4, 8
	note F_4, 24
	note D#4, 8
	note D_4, 24
	note A#3, 48
	note A#3, 16
	note C_4, 8
	note D#3, 80
	rest 24
	note A#3, 16
	note C_4, 8
	note D#3, 72
	rest 32
	note C#4, 2
	note D_4, 14
	note C_4, 8
	note G_3, 72
	rest 16
	note D_4, 8
	note C_4, 8
	note D_4, 16
	note D#4, 8
	note F_4, 24
	note G_4, 8
	note A#4, 24
	note C_5, 16
	note D#4, 32
	note A#3, 16
	note C_4, 8
	note D#3, 40
	note A#4, 16
	note C_5, 8
	note D#4, 40
	note A#3, 16
	note C_4, 8
	note D#3, 72
	snd_jret2_transpose_0

Song20_A1E2:
	snd_length 3
	note A#2
	note C_3
	note D_3
	note D#3
	note F_3
	note G_3
	note A#3
	note C_4
	note A#3
	note C_4
	note D_4
	note D#4
	note F_4
	note G_4
	note A#4
	note C_5
	note A#4
	note C_5
	note D_5
	note D#5
	note F_5
	note G_5
	note A#5
	note C_6
	note A#5
	note C_6
	note D_6
	note D#6
	note F_6
	note G_6
	note A#6
	note $BD
	snd_jret2

Song20_A205:
	note A#6
	note G_6
	note F_6
	note D#6
	note D_6
	note G_6
	note F_6
	note D#6
	note D_6
	note C_6
	snd_length_off
	note A#5, 2
	snd_jret2

Song20_Ch3:
	snd_duty_env40 $E0
	snd_length_8

Song20_A216:
	snd_call_4 Song20_A235
	snd_transpose 9
	snd_call_4 Song20_A235
	snd_transpose 7
	snd_call_4 Song20_A235
	snd_transpose 3
	snd_call_4 Song20_A235
	snd_transpose 7
	snd_call_4 Song20_A235
	snd_transpose 3
	snd_call_4 Song20_A235
	snd_transpose_0
	snd_jump_back Song20_A216

Song20_A235:
	snd_vol_4
	snd_wave $30	; wave 3
	note F_2
	snd_vol_6
	snd_wave $80	; wave 8
	note F_2
	snd_wave $10	; wave 1
	note F_3
	snd_wave $70	; wave 7
	note F_3
	snd_vol_4
	snd_wave $A0	; past TblWave: reads $4795 (SFX data) as the wave
	note F_2
	snd_vol_6
	snd_wave $E0	; past TblWave: reads $47D5 (SFX data) as the wave
	note F_3
	snd_wave $00	; wave 0
	note F_4
	snd_wave $20	; wave 2
	note F_2
	snd_ret

Song20_Ch4:
	snd_duty12_env $00
	snd_length_8

Song20_A255:
	snd_env $81
	dnote 20	; NOISE_13, 8
	snd_env_61
	dnote 20	; NOISE_13, 8
	snd_env_32
	dnote 20	; NOISE_13, 8
	snd_env $13
	dnote 20	; NOISE_13, 8
	snd_jsub2 Song20_A271
	snd_env_71
	dnote 14	; NOISE_5, 8
	snd_env $41
	dnote 14	; NOISE_5, 8
	snd_env_22
	dnote 14	; NOISE_5, 8
	snd_env $13
	dnote 14	; NOISE_5, 8
	snd_jsub2 Song20_A271
	snd_jump_back Song20_A255

Song20_A271:
	snd_env $81
	note NOISE_2
	snd_env_51
	note NOISE_2
	snd_env_22
	note NOISE_2
	snd_env $13
	note NOISE_2
	snd_jret2
ENDL


SECTION "DKL SRAM songs, bank $09", ROMX[$74BE], BANK[$09]
; Each song is copied to SRAM $A000 ($4B7 bytes) by the bank-0 routine at $08C8.
; The SRAM bank numbers below only keep the copies apart for the linker.

LOAD "DKL song 19 (SRAM copy)", SRAM[$A000], BANK[2]

Song19_Ch1:
	snd_duty50_env $67
	snd_call_2 Song19_A09A
	snd_duty25_env $67
	snd_call_2 Song19_A0CE
	snd_loop_2
	snd_duty25_env $67
	dnote 19	; F_4, 8
	note D#4, 4
	snd_env_37
	dnote 3	; F_4, 4
	snd_env_67
	dnote 9	; C_4, 4
	snd_env_37
	note D#4, 4
	snd_env_67
	dnote 75	; A#3, 4
	snd_env_37
	dnote 9	; C_4, 4
	snd_env_67
	note C_4, 22
	snd_env_37
	note C_4, 2
	snd_env_67
	dnote 89	; F_3, 16
	snd_jsub2 Song19_A075
	snd_env_67
	dnote 91	; C_3, 12
	snd_env_37
	dnote 47	; F_3, 4
	snd_env_67
	note D#3, 12
	snd_env_37
	note D#3, 4
	snd_env_67
	dnote 32	; F_3, 8
	snd_jsub2 Song19_A075
	snd_env_67
	dnote 61	; G_3, 16
	dnote 73	; A#3, 8
	snd_env_37
	dnote 34	; G_3, 4
	dnote 75	; A#3, 4
	snd_env_67
	dnote 7	; C_4, 8
	snd_jsub2 Song19_A0F2
	note A#3, 16
	snd_loop_end
	snd_duty50_env $67
	snd_loop_2
	snd_jsub2 Song19_A0F8
	dnote 73	; A#3, 8
	note C_4, 16
	snd_jsub2 Song19_A0F8
	note F#3, 8
	note D#3, 8
	dnote 16	; C_3, 8
	snd_jsub2 Song19_A0F8
	dnote 73	; A#3, 8
	note C_4, 16
	snd_jsub2 Song19_A0F8
	dnote 73	; A#3, 8
	dnote 18	; G_3, 8
	note F#3, 8
	snd_loop_end
	rest 128
	snd_transpose 5
	snd_duty25_env $67
	rest 128
	snd_call_1 Song19_A09A
	snd_duty50_env $67
	snd_call_2 Song19_A0CE
	snd_transpose_0
	snd_jump_back Song19_Ch1

Song19_A075:
	dnote 34	; G_3, 4
	snd_env_37
	dnote 47	; F_3, 4
	snd_env_67
	note D#3, 4
	snd_env_37
	dnote 34	; G_3, 4
	snd_env_67
	dnote 47	; F_3, 4
	snd_env_37
	note D#3, 4
	snd_jret2

Song19_A083:
	snd_env_67
	dnote 37	; D_5, 8
	dnote 3	; F_4, 4
	snd_env_37
	dnote 75	; A#3, 4
	snd_env_67
	dnote 22	; A#4, 4
	snd_env_37
	dnote 3	; F_4, 4
	snd_env $66
	dnote 17	; C_5, 8
	snd_env_37
	dnote 22	; A#4, 4
	dnote 8	; C_5, 4
	snd_env $66
	dnote 55	; A#4, 8
	dnote 21	; G_4, 8
	snd_env_37
	dnote 22	; A#4, 4
	dnote 1	; G_4, 4
	snd_jret

Song19_A09A:
	rest 16
	snd_env_67
	dnote 17	; C_5, 8
	dnote 1	; G_4, 4
	snd_env_37
	dnote 8	; C_5, 4
	snd_env_67
	dnote 22	; A#4, 4
	snd_env_37
	dnote 1	; G_4, 4
	snd_env_67
	dnote 17	; C_5, 8
	snd_env_37
	dnote 22	; A#4, 4
	note C_5, 12
	snd_jsub Song19_A083
	snd_transpose_add -7
	snd_jsub Song19_A083
	snd_transpose_add 7
	snd_env $66
	dnote 19	; F_4, 8
	dnote 8	; C_5, 4
	snd_env_37
	dnote 3	; F_4, 4
	snd_env $66
	dnote 3	; F_4, 4
	snd_env_37
	dnote 8	; C_5, 4
	snd_env $66
	dnote 12	; A_4, 8
	snd_env_37
	dnote 3	; F_4, 4
	dnote 0	; A_4, 4
	snd_env $66
	dnote 55	; A#4, 8
	dnote 17	; C_5, 8
	snd_env_37
	dnote 22	; A#4, 4
	dnote 8	; C_5, 4
	snd_ret

Song19_A0CE:
	dnote 73	; A#3, 8
	snd_length_8
	note C_4
	rest
	rest
	note F_4
	note F#4
	note G_4
	note D#4
	note D#4
	note F_4
	rest
	rest
	note G_4
	note A#4
	note C_5
	rest
	note C_5
	rest
	rest
	note A#4
	rest
	rest
	note G_4
	rest
	note F#4
	rest
	rest
	note F_4
	rest
	note D#4
	note C_4
	snd_duty50_env $67
	rest
	snd_ret_length_off

Song19_A0F2:
	dnote 73	; A#3, 8
	dnote 7	; C_4, 8
	dnote 72	; D#4, 8
	note C_4, 16
	snd_jret2

Song19_A0F8:
	dnote 18	; G_3, 8
	snd_length_8
	note F#3
	note G_3
	note F#3
	note G_3
	snd_jret2_length_off

Song19_Ch2:
	snd_duty12_env $44
	snd_call 23, Song19_A123
	note C_4, 13
	snd_duty50_env $37
	snd_vibrato_delay 1, 1, 1, 1
	snd_jsub2 Song19_A0F2
	snd_duty12_env $47
	snd_vibrato_off
	note A#3, 11
	snd_call 10, Song19_A123
	snd_transpose 5
	snd_call 14, Song19_A123
	snd_transpose_0
	snd_jump_back Song19_Ch2

Song19_A123:
	note C_6, 8
	snd_length_8
	note C_5
	note G_5
	note C_6
	note C_4
	note G_4
	note C_5
	note G_5
	snd_ret_length_off

Song19_Ch3:
	snd_wave $20	; wave 2
	snd_duty_env40 $DC
	snd_call_8 Song19_A160

Song19_A135:
	snd_jsub2 Song19_A14F
	snd_transpose -2
	snd_jsub2 Song19_A14F
	snd_transpose 8
	snd_jsub2 Song19_A14F
	snd_transpose 10
	snd_jsub2 Song19_A14F
	snd_transpose 5
	snd_call 11, Song19_A160
	snd_jump_back Song19_A135

Song19_A14F:
	dnote 66	; C_3, 4

Song19_A150:
	rest 4
	dnote 66	; C_3, 4
	rest 12
	dnote 15	; G_2, 8
	dnote 66	; C_3, 4
	rest 4
	dnote 66	; C_3, 4
	rest 12
	dnote 66	; C_3, 4
	rest 4
	snd_jret2

Song19_A160:
	dnote 66	; C_3, 4
	snd_jsub2 Song19_A150
	snd_transpose_down2
	snd_jsub2 Song19_A14F
	snd_transpose_up5
	snd_jsub2 Song19_A14F
	snd_transpose_up2
	snd_jsub2 Song19_A14F
	snd_ret_transpose_0

Song19_Ch4:
	snd_duty12_env $61
	snd_length_8

Song19_A174:
	snd_jsub2 Song19_A18B
	rest
	snd_jsub2 Song19_A197
	snd_jsub2 Song19_A192
	note NOISE_5
	snd_jsub2 Song19_A18B
	rest
	snd_jsub2 Song19_A197
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_jump_back Song19_A174

Song19_A18B:
	snd_env_61
	note NOISE_13
	note NOISE_13
	snd_env_A1
	note NOISE_5
	rest
	rest

Song19_A192:
	snd_env_61
	note NOISE_13
	snd_env_A1
	note NOISE_5
	snd_jret2

Song19_A197:
	snd_env_61
	note NOISE_13
	note NOISE_13
	snd_env_A1
	note NOISE_5
	note NOISE_5
	rest
	snd_jret2
ENDL

LOAD "DKL song 12 (SRAM copy)", SRAM[$A000], BANK[3]

Song12_Ch1:
	snd_duty25_env $57
	snd_transpose_12
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_duty_env $20, $58
	snd_loop_2
	dnote 30	; E_4, 8
	dnote 5	; A_3, 4
	dnote 42	; C#4, 4
	rest 4
	note C#4, 6
	rest 2
	dnote 42	; C#4, 4
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 30	; E_4, 8
	dnote 38	; C#4, 8
	dnote 30	; E_4, 8
	dnote 5	; A_3, 4
	note C#4, 6
	rest 2
	dnote 42	; C#4, 4
	rest 4
	dnote 42	; C#4, 4
	dnote 6	; D_4, 8
	dnote 38	; C#4, 8
	dnote 11	; A_3, 8
	dnote 18	; G_3, 8
	dnote 7	; C_4, 8
	dnote 27	; B_3, 4
	dnote 7	; C_4, 8
	dnote 27	; B_3, 4
	dnote 9	; C_4, 4
	dnote 27	; B_3, 4
	dnote 9	; C_4, 4
	dnote 27	; B_3, 4
	dnote 34	; G_3, 4
	dnote 32	; F_3, 8
	rest 12
	dnote 6	; D_4, 8
	dnote 42	; C#4, 4
	dnote 6	; D_4, 8
	dnote 42	; C#4, 4
	dnote 4	; D_4, 4
	dnote 42	; C#4, 4
	dnote 4	; D_4, 4
	dnote 42	; C#4, 4
	dnote 5	; A_3, 4
	dnote 18	; G_3, 8
	dnote 46	; E_3, 4
	dnote 34	; G_3, 4
	rest 4
	snd_loop_end
	snd_duty25_env $57
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_duty50_env $57
	snd_jsub Song12_A08F
	dnote 38	; C#4, 8
	dnote 11	; A_3, 8
	snd_jsub2 Song12_A0B6
	snd_transpose 17
	snd_jsub2 Song12_A0B7
	snd_jsub2 Song12_A0B7
	snd_transpose 10
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jsub2 Song12_A07A
	snd_jump_back Song12_Ch1

Song12_A07A:
	dnote 5	; A_3, 4
	rest 4
	dnote 35	; A_2, 4
	dnote 46	; E_3, 4
	rest 4
	dnote 35	; A_2, 4
	dnote 5	; A_3, 4
	rest 8
	dnote 35	; A_2, 4
	dnote 5	; A_3, 4
	rest 4
	dnote 5	; A_3, 4
	dnote 46	; E_3, 4
	dnote 35	; A_2, 4
	rest 4
	snd_jret2

Song12_A08F:
	dnote 11	; A_3, 8
	dnote 38	; C#4, 8
	dnote 30	; E_4, 8
	dnote 50	; C#5, 4
	rest 12
	dnote 29	; B_4, 8
	dnote 12	; A_4, 8
	rest 8
	dnote 11	; A_3, 8
	dnote 6	; D_4, 8
	dnote 48	; F#4, 8
	note E_4, 6
	rest 10
	dnote 38	; C#4, 8
	dnote 11	; A_3, 8
	rest 8
	dnote 32	; F_3, 8
	dnote 11	; A_3, 8
	dnote 7	; C_4, 8
	note B_3, 6
	rest 10
	dnote 11	; A_3, 8
	dnote 49	; B_3, 8
	dnote 18	; G_3, 8
	dnote 18	; G_3, 8
	dnote 49	; B_3, 8
	dnote 6	; D_4, 8
	dnote 42	; C#4, 4
	rest 12
	dnote 49	; B_3, 8
	snd_jret

Song12_A0B6:
	snd_env_58

Song12_A0B7:
	dnote 11	; A_3, 8
	dnote 42	; C#4, 4
	snd_env_38
	dnote 5	; A_3, 4
	snd_env_58
	dnote 2	; E_4, 4
	snd_env_38
	dnote 42	; C#4, 4
	snd_env_58
	dnote 50	; C#5, 4
	snd_env_38
	dnote 30	; E_4, 8
	dnote 50	; C#5, 4
	snd_env_58
	dnote 29	; B_4, 8
	dnote 0	; A_4, 4
	snd_env_38
	dnote 29	; B_4, 8
	dnote 0	; A_4, 4
	snd_env_58
	dnote 11	; A_3, 8
	dnote 4	; D_4, 4
	snd_env_38
	dnote 5	; A_3, 4
	snd_env_58
	note F#4, 4
	snd_env_38
	dnote 4	; D_4, 4
	snd_env_58
	dnote 2	; E_4, 4
	snd_env_38
	dnote 48	; F#4, 8
	dnote 2	; E_4, 4
	snd_env_58
	dnote 38	; C#4, 8
	dnote 5	; A_3, 4
	snd_env_38
	dnote 38	; C#4, 8
	dnote 5	; A_3, 4
	snd_env_58
	dnote 32	; F_3, 8
	dnote 5	; A_3, 4
	snd_env_38
	dnote 47	; F_3, 4
	snd_env_58
	dnote 9	; C_4, 4
	snd_env_38
	dnote 5	; A_3, 4
	snd_env_58
	dnote 27	; B_3, 4
	snd_env_38
	dnote 7	; C_4, 8
	dnote 27	; B_3, 4
	snd_env_58
	dnote 11	; A_3, 8
	dnote 27	; B_3, 4
	snd_env_38
	dnote 5	; A_3, 4
	snd_env_58
	dnote 34	; G_3, 4
	snd_env_38
	dnote 27	; B_3, 4
	snd_env_58
	dnote 34	; G_3, 4
	snd_env_38
	dnote 34	; G_3, 4
	snd_env_58
	dnote 27	; B_3, 4
	snd_env_38
	dnote 34	; G_3, 4
	snd_env_58
	dnote 4	; D_4, 4
	snd_env_38
	dnote 27	; B_3, 4
	snd_env_58
	dnote 42	; C#4, 4
	snd_env_38
	dnote 6	; D_4, 8
	dnote 42	; C#4, 4
	snd_env_58
	dnote 49	; B_3, 8
	dnote 42	; C#4, 4
	snd_env_38
	dnote 27	; B_3, 4
	snd_env_58
	dnote 5	; A_3, 4
	snd_env_38
	dnote 42	; C#4, 4
	snd_env_58
	snd_jret2

Song12_Ch2:
	snd_length_8

Song12_A113:
	snd_duty12_env $44
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_transpose_12
	snd_jsub2 Song12_A1B2
	snd_jsub2 Song12_A1B2
	snd_transpose_0
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_length_off
	snd_transpose_12
	rest 12
	snd_duty50_env $37
	snd_vibrato_delay 2, 1, 2, 2
	snd_jsub Song12_A08F
	dnote 42	; C#4, 4
	snd_vibrato_off
	snd_transpose_0
	snd_duty12_env $45
	snd_jsub2 Song12_A165
	snd_transpose_add 3
	snd_jsub2 Song12_A165
	snd_transpose_down2
	snd_jsub2 Song12_A165
	snd_transpose_down2
	snd_length_8
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_jsub2 Song12_A1A9
	snd_transpose_0
	snd_jump_back Song12_A113

Song12_A165:
	rest 8
	snd_jsub Song12_A177
	snd_jsub Song12_A175
	snd_jsub Song12_A18E
	snd_transpose_up2
	snd_jsub Song12_A18E
	snd_jret2

Song12_A175:
	rest 8

Song12_A177:
	dnote 59	; B_4, 4
	note A_4, 3
	rest 5
	dnote 59	; B_4, 4
	note A_4, 3
	rest 13
	note A_4, 2
	rest 2
	note A_4, 3
	rest 1
	note A_4, 3
	rest 13
	snd_jret

Song12_A18E:
	note C_5, 3
	rest 5
	dnote 13	; D_5, 4
	note C_5, 3
	rest 5
	dnote 13	; D_5, 4
	note C_5, 3
	rest 13
	note C_5, 2
	rest 2
	note C_5, 2
	rest 2
	note C_5, 3
	rest 13
	snd_jret

Song12_A1A9:
	note G_5
	note A_5
	rest
	note A_5
	rest
	note A_5
	rest
	note A_5
	snd_jret2

Song12_A1B2:
	snd_loop_2
	rest
	note A_4
	rest
	note A_4
	note A_5
	note A_4
	rest
	note A_4
	snd_loop_end
	rest
	note A_4
	rest
	note A_4
	note F_5
	note A_4
	rest
	note A_4
	note G_4
	note A_4
	rest
	note A_4
	note G_5
	note A_4
	note C_5
	note A_4
	snd_jret2

Song12_Ch3:
	snd_wave $20	; wave 2
	snd_duty_env40 $E8

Song12_A1D1:
	snd_call_3 Song12_A1EF
	snd_call_8 Song12_A201
	snd_call_2 Song12_A1EF
	snd_transpose_up5
	snd_call_2 Song12_A1EF
	snd_transpose_add -7
	snd_call_4 Song12_A201
	snd_transpose_add 3
	snd_call_2 Song12_A201
	snd_transpose_down5
	snd_call_2 Song12_A201
	snd_transpose_0
	snd_jump_back Song12_A1D1

Song12_A1EF:
	dnote 10	; A_2, 8
	snd_call_1 Song12_A202
	snd_call_3 Song12_A201
	snd_transpose_add -4
	snd_call_2 Song12_A201
	snd_transpose_up2
	snd_call_2 Song12_A201
	snd_transpose_up2
	snd_ret

Song12_A201:
	dnote 10	; A_2, 8

Song12_A202:
	dnote 43	; A_3, 3
	rest 1
	dnote 5	; A_3, 4
	rest 8
	dnote 43	; A_3, 3
	rest 1
	dnote 5	; A_3, 4
	snd_ret

Song12_Ch4:
	snd_duty12_env $00

Song12_A20F:
	snd_call_3 Song12_A232
	snd_jsub2 Song12_A242
	snd_call 11, Song12_A232
	snd_jsub2 Song12_A242
	snd_call 7, Song12_A232
	snd_jsub2 Song12_A242
	snd_call 7, Song12_A232
	snd_jsub2 Song12_A242
	snd_call_3 Song12_A232
	snd_jsub2 Song12_A242
	snd_jump_back Song12_A20F

Song12_A232:
	snd_env_A1
	dnote 20	; NOISE_13, 8
	snd_jsub Song12_A255
	dnote 20	; NOISE_13, 8
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_env $91
	dnote 14	; NOISE_5, 8
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_ret

Song12_A242:
	snd_env_A1
	dnote 20	; NOISE_13, 8
	snd_jsub Song12_A255
	snd_env $91
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	snd_env_61
	dnote 39	; $C0, 4
	snd_env $91
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	snd_jret2

Song12_A255:
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_env $91
	dnote 14	; NOISE_5, 8
	snd_env_A1
	dnote 20	; NOISE_13, 8
	snd_jret
ENDL

LOAD "DKL song 11 (SRAM copy)", SRAM[$A000], BANK[4]

Song11_Ch1:
	snd_transpose_12

Song11_A001:
	snd_duty50_env $68
	snd_jsub2 Song11_A03D
	snd_env_68
	dnote 30	; E_4, 8
	snd_env_38
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	snd_env_68
	dnote 90	; C_4, 12
	snd_env_38
	dnote 90	; C_4, 12
	rest 24
	snd_jsub2 Song11_A03C
	snd_env_68
	dnote 90	; C_4, 12
	snd_env_38
	dnote 7	; C_4, 8
	snd_duty12_env $68
	rest 44
	snd_jsub2 Song11_A03D
	snd_jsub2 Song11_A050
	snd_jsub2 Song11_A03C
	snd_jsub2 Song11_A050
	snd_transpose_0
	snd_duty50_env $68
	snd_jsub2 Song11_A061
	snd_transpose 3
	snd_duty25_env $68
	rest 4
	snd_jsub2 Song11_A061
	snd_transpose_12
	rest 4
	snd_jump_back Song11_A001

Song11_A03C:
	snd_env_68

Song11_A03D:
	dnote 21	; G_4, 8
	dnote 3	; F_4, 4
	snd_env_38
	dnote 1	; G_4, 4
	snd_env_68
	dnote 2	; E_4, 4
	snd_env_38
	dnote 3	; F_4, 4
	snd_env_68
	dnote 6	; D_4, 8
	snd_env_38
	dnote 30	; E_4, 8
	dnote 6	; D_4, 8
	snd_env_68
	dnote 30	; E_4, 8
	dnote 3	; F_4, 4
	snd_env_38
	dnote 2	; E_4, 4
	snd_jret2

Song11_A050:
	snd_env_68
	dnote 75	; A#3, 4
	snd_env_38
	dnote 19	; F_4, 8
	dnote 73	; A#3, 8
	rest 20
	snd_env_68
	dnote 73	; A#3, 8
	dnote 5	; A_3, 4
	snd_env_38
	dnote 75	; A#3, 4
	snd_env_68
	dnote 47	; F_3, 4
	snd_env_38
	dnote 5	; A_3, 4
	snd_jret2

Song11_A061:
	snd_jsub Song11_A06A
	snd_call_1 Song11_A091
	dnote 52	; G_5, 4
	snd_jret2

Song11_A069:
	snd_env_68

Song11_A06A:
	dnote 26	; E_5, 8
	snd_env_38
	dnote 26	; E_5, 8
	snd_env_68
	dnote 8	; C_5, 4
	rest 20
	dnote 37	; D_5, 8
	snd_env_38
	dnote 37	; D_5, 8
	snd_env_68
	dnote 26	; E_5, 8
	dnote 26	; E_5, 8
	snd_env_38
	dnote 26	; E_5, 8
	snd_env_68
	dnote 8	; C_5, 4
	rest 20
	note G_5, 8
	dnote 51	; F_5, 8
	dnote 37	; D_5, 8
	dnote 26	; E_5, 8
	snd_env_38
	dnote 26	; E_5, 8
	snd_env_68
	dnote 8	; C_5, 4
	rest 20
	dnote 37	; D_5, 8
	dnote 26	; E_5, 8
	dnote 17	; C_5, 8
	rest 40
	dnote 17	; C_5, 8
	dnote 55	; A#4, 8
	dnote 12	; A_4, 8
	snd_jret

Song11_A091:
	snd_call_1 Song11_A0AF
	snd_jsub Song11_A0BC
	dnote 69	; A_4, 12
	snd_length_4
	rest
	note A#4
	rest
	note A_4
	rest
	note G_4
	rest
	snd_length_off
	snd_call_1 Song11_A0AF
	snd_jsub Song11_A0BC
	dnote 78	; D_5, 12
	snd_length_4
	rest
	note E_5
	rest
	note F_5
	rest
	snd_ret_length_off

Song11_A0AF:
	snd_jsub Song11_A0BC
	dnote 62	; G_4, 12
	snd_length_4
	rest
	note A_4
	rest
	note A#4
	rest
	note G_4
	rest
	snd_ret_length_off

Song11_A0BC:
	dnote 57	; A#4, 12
	rest 4
	dnote 8	; C_5, 4
	rest 4
	snd_jret

Song11_Ch2:
	snd_duty25_env $53
	snd_jsub2 Song11_A131
	dnote 52	; G_5, 4
	snd_env_23
	note A_5, 8
	dnote 52	; G_5, 4
	snd_env_53
	dnote 51	; F_5, 8
	snd_length_4
	note E_5
	snd_env_23
	note F_5
	snd_env_53
	note C_5
	snd_env_23
	note E_5
	snd_env_53
	note G_4
	snd_env_23
	note C_5
	snd_env_53
	note F_4
	snd_env_23
	note C_5
	snd_env_53
	note E_4
	snd_env_23
	note F_4
	snd_length_off
	snd_jsub2 Song11_A130
	note A#5, 8
	rest 56
	snd_jsub2 Song11_A150
	snd_transpose_12
	snd_jsub2 Song11_A150
	snd_transpose_0
	snd_length_4
	snd_call_4 Song11_A116
	snd_transpose -2
	snd_call_4 Song11_A116
	snd_length_off
	snd_vibrato_delay 1, 2, 2, 2
	rest 2
	snd_transpose 3
	snd_duty25_env $48
	snd_jsub Song11_A069
	snd_call_1 Song11_A091
	rest 1
	snd_transpose_0
	note A#5, 5
	snd_vibrato_off
	snd_jump_back Song11_Ch2

Song11_A116:
	snd_env $63
	note C_5
	rest
	note G_4
	snd_env_33
	note C_5
	rest
	note G_4
	snd_env $63
	note C_5
	rest
	rest
	snd_env_33
	note C_5
	snd_env $63
	note G_4
	rest
	note C_5
	snd_env_33
	note G_4
	rest
	note C_4
	snd_ret

Song11_A130:
	snd_env_53

Song11_A131:
	dnote 17	; C_5, 8
	snd_length_4
	note A#4
	snd_env_23
	note C_5
	snd_env_53
	note C_5
	snd_env_23
	note A#4
	snd_env_53
	note D_5
	snd_env_23
	note C_5
	snd_env_53
	note E_5
	snd_env_23
	note D_5
	snd_env_53
	note F_5
	snd_env_23
	note E_5
	snd_env_53
	note G_5
	snd_env_23
	note F_5
	snd_env_53
	note A_5
	snd_env_23
	note G_5
	snd_env_53
	snd_jret2_length_off

Song11_A150:
	snd_env_53
	dnote 17	; C_5, 8
	snd_length_4
	note A_4
	snd_env_23
	note C_5
	snd_env_53
	note A#4
	snd_env_23
	note A_4
	snd_env_53
	note G_4
	snd_env_23
	note A#4
	snd_env_53
	note A_4
	snd_env_23
	note G_4
	snd_env_53
	note F_4
	snd_env_23
	note A_4
	snd_env_53
	note G_4
	snd_env_23
	note F_4
	snd_env_53
	note E_4
	snd_env_23
	note G_4
	snd_env_53
	note F_4
	snd_env_23
	note E_4
	snd_env_53
	note D_4
	snd_env_23
	note F_4
	snd_env_53
	note E_4
	snd_env_23
	note D_4
	snd_env_53
	note C_4
	snd_env_23
	note E_4
	snd_env_53
	note D_4
	snd_env_23
	note C_4
	snd_env_53
	note A#3
	snd_env_23
	note D_4
	snd_env_53
	note C_4
	snd_env_23
	note A#3
	snd_env_53
	note A_3
	snd_env_23
	note C_4
	snd_env_53
	snd_jret2_length_off

Song11_Ch3:
	snd_duty_env40 $A2
	snd_wave $20	; wave 2

Song11_A194:
	snd_jsub2 Song11_A1B2
	snd_transpose -2
	snd_jsub2 Song11_A1B2
	snd_transpose_0
	snd_jsub2 Song11_A1B2
	snd_transpose -2
	snd_jsub2 Song11_A1B2
	snd_transpose 3
	snd_jsub2 Song11_A1B2
	snd_transpose 1
	snd_jsub2 Song11_A1B2
	snd_transpose_0
	snd_jump_back Song11_A194

Song11_A1B2:
	snd_loop_4
	dnote 16	; C_3, 8
	dnote 18	; G_3, 8
	dnote 7	; C_4, 8
	dnote 18	; G_3, 8
	dnote 16	; C_3, 8
	dnote 18	; G_3, 8
	dnote 6	; D_4, 8
	dnote 7	; C_4, 8
	snd_loop_end
	snd_jret2

Song11_Ch4:
	snd_duty12_env $A1
	dnote 20	; NOISE_13, 8
	dnote 20	; NOISE_13, 8
	snd_env $91
	dnote 33	; NOISE_5, 4
	snd_env_71
	dnote 33	; NOISE_5, 4
	snd_env_51
	dnote 33	; NOISE_5, 4
	snd_env $31
	dnote 33	; NOISE_5, 4
	snd_jump_back Song11_Ch4
ENDL


SECTION "DKL SRAM songs, bank $0C", ROMX[$71D9], BANK[$0C]
; Each song is copied to SRAM $A000 ($4B7 bytes) by the bank-0 routine at $08C8.
; The SRAM bank numbers below only keep the copies apart for the linker.

LOAD "DKL song 03 (SRAM copy)", SRAM[$A000], BANK[5]

Song03_Ch1:
	rest 1
	snd_transpose_0
	rest 3

Song03_A005:
	snd_duty12_env $33
	snd_call_4 Song03_A18E
	snd_transpose_down2
	snd_call_2 Song03_A18E
	snd_transpose_0
	snd_call_2 Song03_A18E
	snd_transpose_down2
	snd_call_2 Song03_A18E
	snd_transpose_0
	snd_duty12_env $62
	dnote 64	; A_3, 5
	snd_env_22
	dnote 43	; A_3, 3
	snd_jsub Song03_A188
	snd_transpose_up2
	snd_jsub Song03_A183
	snd_transpose_add 1
	snd_jsub Song03_A183
	snd_transpose_add -1
	snd_jsub Song03_A183
	snd_transpose_down2
	snd_jsub Song03_A183
	snd_transpose_up2
	snd_jsub Song03_A188
	snd_transpose_0
	snd_env $62
	note B_3, 5
	snd_duty25_env $82
	note D#4, 3
	note D_4, 5
	snd_env_32
	dnote 87	; D_4, 3
	snd_env $82
	note D_4, 5
	snd_env_32
	dnote 87	; D_4, 3
	snd_env $82
	note D_4, 5
	dnote 7	; C_4, 8
	dnote 43	; A_3, 3
	snd_duty12_env $62
	dnote 81	; A_4, 5
	snd_env_22
	note A_4, 3
	snd_transpose_add 12
	snd_jsub Song03_A188
	snd_transpose_up2
	snd_jsub Song03_A183
	snd_transpose_add 1
	snd_jsub Song03_A183
	snd_transpose_add -1
	snd_jsub Song03_A183
	snd_transpose_down2
	snd_jsub Song03_A188
	snd_transpose_0
	snd_duty25_env $81
	note C_5, 2
	note D_5, 3
	note D#5, 3
	note E_5, 5
	snd_length_2
	note G_5
	note E_5
	note G_5
	note E_5
	note G_5
	note E_5
	note G_5
	note E_5
	note G_5
	snd_length_off
	note D_5, 1
	note D#5, 5
	dnote 37	; D_5, 8
	note C_5, 3
	dnote 12	; A_4, 8
	snd_transpose_12
	snd_vibrato_delay 1, 1, 2, 8
	snd_duty12_env $78
	snd_jsub Song03_A110
	snd_duty50_env $68
	snd_jsub Song03_A0FC
	snd_vibrato_delay 1, 1, 2, 8
	snd_duty12_env $78
	snd_jsub Song03_A0F1
	snd_duty50_env $68
	snd_jsub Song03_A0DF
	snd_vibrato_delay 1, 1, 2, 8
	snd_duty12_env $78
	snd_jsub Song03_A0CE
	snd_duty50_env $68
	snd_jsub Song03_A0C4
	rest 92
	dnote 85	; G#3, 8
	dnote 11	; A_3, 8
	dnote 49	; B_3, 8
	dnote 6	; D_4, 8
	dnote 7	; C_4, 8
	dnote 49	; B_3, 8
	snd_transpose_0
	note C_5, 64
	snd_jump_back Song03_A005

Song03_A0C4:
	snd_transpose_add -12
	note G_5, 2
	note G#5, 2
	dnote 40	; A_5, 4
	snd_transpose_add 12
	snd_jret

Song03_A0CE:
	rest 8
	note D#3, 5
	note E_3, 3
	note F_3, 5
	note F#3, 3
	note G_3, 5
	note G#3, 3
	dnote 70	; A_3, 12
	snd_vibrato_off
	snd_jret

Song03_A0DF:
	snd_transpose_add -12
	note F#4, 5
	note G_4, 3
	note G#4, 5
	note B_4, 3
	note G#4, 5
	dnote 30	; E_4, 8
	rest 11
	snd_transpose_add 12
	snd_jret

Song03_A0F1:
	rest 8
	note G#3, 5
	note B_3, 3
	note C_4, 5
	dnote 87	; D_4, 3
	snd_vibrato_off
	snd_jret

Song03_A0FC:
	snd_transpose_add -12
	note A_4, 1
	note A#4, 3
	note B_4, 5
	note D_5, 3
	note A#4, 1
	note B_4, 5
	note A_4, 3
	dnote 93	; G#4, 8
	snd_transpose_add 12
	snd_jret

Song03_A110:
	rest 7
	note G#3, 1
	dnote 64	; A_3, 5
	note C_4, 3
	dnote 82	; D#4, 5
	note E_4, 6
	rest 2
	note G#3, 3
	dnote 64	; A_3, 5
	note C_4, 3
	dnote 82	; D#4, 5
	dnote 30	; E_4, 8
	rest 11
	rest 7
	note G#3, 1
	dnote 64	; A_3, 5
	note C_4, 3
	dnote 82	; D#4, 5
	note E_4, 3
	note D_4, 5
	note C_4, 3
	dnote 6	; D_4, 8
	rest 24
	rest 7
	note G_3, 1
	note G#3, 5
	dnote 43	; A_3, 3
	note B_3, 5
	note D_4, 6
	rest 2
	note E_3, 3
	note G#3, 5
	note B_3, 3
	note C_4, 5
	dnote 6	; D_4, 8
	rest 11
	dnote 82	; D#4, 5
	note E_4, 3
	dnote 82	; D#4, 5
	note E_4, 3
	dnote 82	; D#4, 5
	dnote 87	; D_4, 3
	note C_4, 5
	note B_3, 3
	dnote 7	; C_4, 8
	rest 24
	rest 7
	note G#3, 1
	dnote 64	; A_3, 5
	note C_4, 3
	dnote 82	; D#4, 5
	note E_4, 6
	rest 2
	note G#3, 3
	dnote 64	; A_3, 5
	note C_4, 3
	dnote 82	; D#4, 5
	dnote 30	; E_4, 8
	rest 11
	rest 7
	note G#3, 1
	dnote 64	; A_3, 5
	note C_4, 3
	dnote 82	; D#4, 5
	note E_4, 3
	note D_4, 5
	note C_4, 3
	dnote 87	; D_4, 3
	snd_vibrato_off
	snd_jret

Song03_A183:
	snd_env $62
	dnote 64	; A_3, 5
	snd_env_22
	dnote 43	; A_3, 3

Song03_A188:
	snd_env $62
	dnote 64	; A_3, 5
	snd_env_22
	dnote 43	; A_3, 3
	snd_jret

Song03_A18E:
	dnote 11	; A_3, 8
	snd_env $31
	dnote 64	; A_3, 5
	dnote 43	; A_3, 3
	snd_env_33
	dnote 11	; A_3, 8
	snd_env $31
	dnote 64	; A_3, 5
	dnote 43	; A_3, 3
	snd_env_33
	dnote 64	; A_3, 5
	snd_env $31
	dnote 43	; A_3, 3
	dnote 64	; A_3, 5
	snd_env $35
	dnote 18	; G_3, 8
	snd_env $31
	note G_3, 3
	snd_env_33
	dnote 18	; G_3, 8
	snd_ret

Song03_Ch2:
	rest 4
	snd_transpose_0

Song03_A1AC:
	snd_duty12_env $33
	snd_transpose_down5
	snd_call_4 Song03_A18E
	snd_transpose_down2
	snd_call_2 Song03_A18E
	snd_transpose_up2
	snd_call_2 Song03_A18E
	snd_transpose_down2
	snd_call_2 Song03_A18E
	snd_transpose_0
	snd_duty12_env $62
	note E_3, 5
	snd_env_22
	note E_3, 3
	snd_transpose_down5
	snd_jsub Song03_A188
	snd_transpose_add 3
	snd_jsub Song03_A183
	snd_transpose_up2
	snd_jsub Song03_A183
	snd_transpose_down2
	snd_jsub Song03_A183
	snd_transpose_add -3
	snd_jsub Song03_A183
	snd_transpose_add 3
	snd_jsub Song03_A188
	snd_env $62
	note G_3, 5
	snd_transpose_0
	snd_duty25_env $72
	note F#3, 3
	note F_3, 5
	snd_env_32
	note F_3, 3
	snd_env $72
	note E_3, 5
	snd_env_32
	note E_3, 3
	snd_env $72
	note G#3, 13
	note E_3, 3
	snd_duty12_env $62
	note E_4, 5
	snd_env_22
	note E_4, 3
	snd_transpose_add 7
	snd_jsub Song03_A188
	snd_transpose_add 3
	snd_jsub Song03_A183
	snd_transpose_up2
	snd_jsub Song03_A183
	snd_transpose_down2
	snd_jsub Song03_A183
	snd_transpose_add -3
	snd_jsub Song03_A188
	snd_transpose_0
	snd_duty25_env $32
	rest 7
	note C_5, 2
	note D_5, 3
	note D#5, 3
	note E_5, 5
	snd_length_2
	note G_5
	note E_5
	note G_5
	note E_5
	note G_5
	note E_5
	note G_5
	note E_5
	note G_5
	snd_length_off
	note D_5, 1
	note D#5, 5
	dnote 37	; D_5, 8
	note C_5, 3
	note A_4, 1
	snd_transpose_12
	snd_duty12_env $38
	rest 9
	snd_vibrato_delay 2, 1, 3, 8
	snd_jsub Song03_A110
	snd_duty50_env $38
	snd_jsub Song03_A0FC
	snd_vibrato_delay 2, 1, 3, 8
	snd_duty12_env $38
	snd_jsub Song03_A0F1
	snd_duty50_env $38
	snd_jsub Song03_A0DF
	snd_vibrato_delay 2, 1, 3, 8
	snd_duty12_env $38
	snd_jsub Song03_A0CE
	snd_duty50_env $38
	snd_jsub Song03_A0C4
	rest 12
	rest 55
	snd_duty25_env $41
	note B_3, 2
	note G#3, 1
	snd_env_22
	note B_3, 1
	snd_length_1
	snd_loop 15
	snd_env $41
	note B_3
	snd_env_22
	note G#3
	snd_env $41
	note G#3
	snd_env_22
	note B_3
	snd_loop_end
	snd_env $41
	dnote 45	; A_3, 2
	snd_transpose_0
	note E_4
	snd_env_22
	note A_4
	snd_loop 15
	snd_env $41
	note A_4
	snd_env_22
	note E_4
	snd_env $41
	note E_4
	snd_env_22
	note A_4
	snd_loop_end
	snd_length_off
	snd_jump_back Song03_A1AC

Song03_Ch3:
	snd_transpose_12
	snd_wave $20	; wave 2
	rest 4

Song03_A2A2:
	snd_duty_env40 $D8
	snd_jsub Song03_A344
	snd_duty $C8
	dnote 79	; A#2, 8
	snd_vibrato_off
	note A_2, 16
	note A_2, 48
	note A_2, 16
	note A_2, 48
	snd_transpose_down2
	snd_jsub Song03_A344
	snd_transpose_up2
	dnote 79	; A#2, 8
	snd_vibrato_off
	snd_duty $DA
	snd_length_8
	snd_loop_2
	note A_2
	note G_2
	note A_2
	note E_2
	note D_2
	note G_2
	note E_2
	note D_2
	snd_loop_end
	snd_loop_2
	note G_2
	note D_3
	note C_3
	note G_2
	note B_2
	note G_2
	note F_2
	note B_2
	snd_loop_end
	snd_loop_2
	snd_length_8
	note A_2
	note A_2
	note E_2
	note E_2
	note F_2
	snd_length_off
	note F_2, 5
	dnote 15	; G_2, 8
	note F_2, 3
	dnote 15	; G_2, 8
	snd_length_8
	note A_2
	note A_2
	note E_2
	note E_2
	snd_length_off
	note F_2, 5
	note F_2, 2
	rest 1
	note C_3, 5
	dnote 74	; B_2, 8
	note A_2, 3
	dnote 15	; G_2, 8
	snd_loop_end
	snd_jsub2 Song03_A313
	dnote 25	; F_2, 8
	dnote 15	; G_2, 8
	snd_jsub2 Song03_A313
	note A_2, 16
	rest 64
	snd_duty_env_len $80, $40, $80
	note E_2, 32
	snd_duty_env40 $E0
	dnote 25	; F_2, 8
	note F#2, 8
	dnote 15	; G_2, 8
	dnote 58	; G#2, 8
	snd_duty_env_len $80, $40, $80
	note A_2, 64
	snd_jump_back Song03_A2A2

Song03_A313:
	dnote 10	; A_2, 8
	dnote 10	; A_2, 8
	dnote 31	; E_2, 8
	dnote 31	; E_2, 8
	note A_2, 5
	note A_2, 3
	snd_length_8
	note E_2
	note F_2
	note G_2
	note A_2
	note A_2
	note C_3
	note C_3
	snd_length_off
	note B_2, 5
	note E_2, 3
	snd_length_8
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note G#2
	note G#2
	snd_length_off
	note E_2, 5
	note E_2, 3
	snd_length_8
	note G#2
	note A_2
	note B_2
	note E_2
	note G#2
	note A_2
	note B_2
	snd_length_off
	note A_2, 5
	note A_2, 3
	dnote 31	; E_2, 8
	snd_jret2

Song03_A344:
	note A_2, 16
	note A_2, 48
	note A_2, 16
	note A_2, 32
	note G_2, 5
	note A_2, 3
	snd_vibrato_delay 2, 1, 3, 2
	snd_jret

Song03_Ch4:
	rest 2
	snd_duty12_env $00
	rest 2

Song03_A35C:
	snd_loop 18
	snd_env_33
	note NOISE_2, 8
	snd_env $31
	dnote 86	; NOISE_2, 5
	note NOISE_2, 3
	snd_env $34
	note NOISE_2, 8
	snd_env $31
	dnote 86	; NOISE_2, 5
	note NOISE_2, 3
	snd_loop_end
	snd_env_33
	note NOISE_2, 8
	snd_env $31
	dnote 86	; NOISE_2, 5
	note NOISE_2, 3
	snd_env $34
	note NOISE_2, 8
	snd_env $31
	note NOISE_5, 2
	note NOISE_5, 3
	note NOISE_5, 3
	snd_env_51
	note NOISE_5, 5
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	note NOISE_5, 3
	dnote 14	; NOISE_5, 8
	snd_call 22, Song03_A3EE
	snd_jsub2 Song03_A3E7
	snd_call 7, Song03_A3EE
	snd_jsub2 Song03_A3E7
	snd_env_71
	dnote 56	; NOISE_13, 5
	snd_env_51
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	snd_env_61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_call_6 Song03_A3EE
	snd_jsub2 Song03_A3E7
	snd_call 7, Song03_A3EE
	snd_env_71
	dnote 56	; NOISE_13, 5
	snd_env_61
	note NOISE_5, 3
	snd_env_71
	dnote 20	; NOISE_13, 8
	snd_env_61
	note NOISE_5, 5
	snd_env_51
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	snd_env_61
	dnote 14	; NOISE_5, 8
	snd_loop_2
	snd_env_61
	dnote 53	; NOISE_3, 5
	note NOISE_7, 3
	snd_env_71
	dnote 56	; NOISE_13, 5
	snd_env_61
	note NOISE_3, 3
	note NOISE_7, 5
	snd_env_71
	note NOISE_13, 3
	snd_loop_end
	snd_env_61
	dnote 53	; NOISE_3, 5
	note NOISE_7, 3
	snd_env_71
	dnote 20	; NOISE_13, 8
	rest 108
	snd_env $41
	snd_length_2
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_env_51
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_env $81
	dnote 14	; NOISE_5, 8
	snd_jump_back Song03_A35C

Song03_A3E7:
	snd_env_71
	dnote 56	; NOISE_13, 5
	snd_env_61
	note NOISE_5, 3
	dnote 14	; NOISE_5, 8
	snd_jret2

Song03_A3EE:
	snd_env_71
	dnote 20	; NOISE_13, 8
	snd_env_61
	note NOISE_5, 5
	snd_env $31
	note NOISE_2, 3
	snd_ret
ENDL

LOAD "DKL song 04 (SRAM copy)", SRAM[$A000], BANK[6]

Song04_Ch1:
	rest 1
	snd_vibrato_delay 1, 1, 5, 2
	rest 3
	snd_length_8

Song04_A00A:
	snd_jsub2 Song04_A0DB
	snd_transpose -1
	snd_jsub2 Song04_A0DD
	snd_transpose_0
	snd_jsub2 Song04_A0DD
	snd_transpose -1
	snd_jsub2 Song04_A0EC
	snd_transpose_0
	snd_duty50_env $72
	snd_jsub2 Song04_A046
	note E_4, 120
	snd_vibrato_delay 1, 2, 3, 1
	snd_transpose_12
	snd_jsub2 Song04_A044
	snd_transpose_0
	note E_5, 128
	snd_vibrato_off
	snd_duty25_env $72
	snd_jsub2 Song04_A097
	snd_duty50_env $72
	snd_vibrato_delay 1, 1, 5, 2
	snd_jsub2 Song04_A076
	snd_length_8
	dnote 17	; C_5, 8
	dnote 29	; B_4, 8
	snd_jump_back Song04_A00A

Song04_A044:
	snd_env $72

Song04_A046:
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	snd_env_67
	note E_4, 88
	snd_env $72
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	snd_env $64
	note E_4, 10
	note D_4, 11
	note G_3, 11
	snd_env_67
	note A_3, 120
	snd_env $72
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	snd_env_67
	note D_4, 56
	snd_env $72
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	snd_env_67
	note C_4, 24
	snd_env $72
	dnote 9	; C_4, 4
	dnote 27	; B_3, 4
	snd_env $64
	note C_4, 10
	note D_4, 11
	note E_4, 11
	snd_env_67
	snd_jret2

Song04_A076:
	snd_jsub Song04_A084
	note G_4, 16
	note G_4, 48
	dnote 93	; G#4, 8
	dnote 30	; E_4, 8
	dnote 29	; B_4, 8
	dnote 93	; G#4, 8
	dnote 26	; E_5, 8
	dnote 37	; D_5, 8
	snd_jret2

Song04_A084:
	dnote 3	; F_4, 4
	dnote 3	; F_4, 4
	note A_4, 10
	note G_4, 11
	note F_4, 11
	note F_4, 24
	dnote 3	; F_4, 4
	dnote 3	; F_4, 4
	note F_4, 10
	note G_4, 11
	note A_4, 11
	snd_jret

Song04_A097:
	rest 24
	snd_jsub Song04_A084
	note G_4, 24
	dnote 1	; G_4, 4
	dnote 1	; G_4, 4
	note G_4, 10
	note F_4, 11
	note E_4, 11
	note E_4, 24
	dnote 2	; E_4, 4
	dnote 2	; E_4, 4
	note E_4, 10
	note F_4, 11
	note G_4, 11
	note A_4, 24
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	note F_4, 10
	note G_4, 11
	note A_4, 11
	note D_4, 24
	dnote 4	; D_4, 4
	dnote 4	; D_4, 4
	note A#4, 10
	note A_4, 11
	note F_4, 11
	note G_4, 24
	dnote 1	; G_4, 4
	dnote 1	; G_4, 4
	note G_4, 10
	note A_4, 11
	note A#4, 11
	note A_4, 24
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	note C#5, 10
	note D_5, 11
	note E_5, 11
	note F_5, 24
	snd_jret2

Song04_A0DB:
	snd_duty25_env $51

Song04_A0DD:
	note C_4
	note C_4
	snd_env_23
	note C_4
	snd_env_51
	note C_4
	snd_env_23
	note C_4
	snd_env_51
	note C_4
	snd_env_23
	note C_4
	snd_env_51
	note C_4
	snd_jret2

Song04_A0EC:
	snd_env_51
	note C_4
	note C_4
	snd_env_23
	note C_4
	snd_env_51
	note C_4
	snd_env_23
	note C_4
	snd_env_51
	note C_4
	snd_env_23
	note C_4
	snd_jret2_length_off

Song04_Ch2:
	rest 2
	snd_vibrato_delay 1, 2, 6, 2
	snd_transpose -3
	rest 2

Song04_A105:
	snd_length_8
	snd_loop_3
	snd_jsub2 Song04_A0DB
	snd_loop_end
	snd_jsub2 Song04_A0EC
	rest 9
	snd_transpose_0
	snd_duty50_env $33
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	snd_env_37
	note E_4, 88
	snd_env_33
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	note E_4, 10
	note D_4, 11
	note G_3, 11
	snd_env_37
	note A_3, 120
	snd_env_33
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	snd_env_37
	note D_4, 56
	snd_env_33
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	snd_env_37
	note C_4, 24
	snd_env_33
	dnote 9	; C_4, 4
	dnote 27	; B_3, 4
	snd_env $35
	note C_4, 10
	note D_4, 11
	note E_4, 11
	snd_env_37
	note E_4, 119
	snd_vibrato_off
	snd_length_4
	snd_call_4 Song04_A1C0
	snd_env_71
	note D_4
	snd_env_32
	note A_3
	snd_env_71
	note B_3
	snd_env_32
	note D_4
	snd_env_71
	note G#3
	snd_env_32
	note B_3
	snd_env_71
	note B_3
	snd_env_32
	note G#3
	snd_env_71
	note G#3
	snd_env_32
	note A_3
	snd_env_71
	note E_3
	snd_env_32
	note G#3
	snd_env_71
	note D_3
	snd_env_32
	note E_3
	snd_env_71
	note E_3
	snd_env_32
	note D_3
	snd_env_71
	note A_3
	snd_env_32
	note E_3
	snd_env_71
	note F_3
	snd_env_32
	note A_3
	snd_env_71
	note A_3
	snd_env_32
	note F_3
	snd_env_71
	note C_4
	snd_env_32
	note A_3
	snd_env_71
	note A_3
	snd_env_32
	note C_4
	snd_env_71
	note C_4
	snd_env_32
	note A_3
	snd_env_71
	note D_4
	snd_env_32
	note C_4
	snd_env_71
	note C_4
	snd_env_32
	note D_4
	snd_call_1 Song04_A1C0
	snd_env_71
	note E_4
	snd_env_32
	note A_3
	snd_env_71
	note C_4
	snd_env_32
	note E_4
	snd_env_71
	note B_3
	snd_env_32
	note C_4
	snd_env_61
	note D_4
	snd_env_22
	note B_3
	snd_env_61
	note G_4
	snd_env_22
	note D_4
	snd_env_51
	note B_4
	snd_env_22
	note G_4
	snd_env_51
	note D_5
	snd_env_22
	note B_4
	snd_env $41
	note G_5
	snd_env $12
	note D_5
	snd_length_off
	snd_vibrato_off
	rest 11
	snd_duty25_env $44
	snd_jsub2 Song04_A097
	snd_duty50_env $44
	snd_vibrato_delay 1, 2, 6, 2
	snd_jsub2 Song04_A076
	snd_transpose -3
	dnote 81	; A_4, 5
	snd_jump_back Song04_A105

Song04_A1C0:
	snd_duty12_env $71
	note E_4
	snd_env_32
	note A_3
	snd_env_71
	note C_4
	snd_env_32
	note E_4
	snd_env_71
	note B_3
	snd_env_32
	note C_4
	snd_env_71
	note C_4
	snd_env_32
	note B_3
	snd_env_71
	note B_3
	snd_env_32
	note C_4
	snd_env_71
	note A_3
	snd_env_32
	note B_3
	snd_env_71
	note E_3
	snd_env_32
	note A_3
	snd_env_71
	note A_3
	snd_env_32
	note E_3
	snd_ret

Song04_Ch3:
	rest 1
	snd_duty_env40 $E2
	rest 2
	snd_wave $30	; wave 3
	rest 1
	snd_length_8

Song04_A1ED:
	snd_call_8 Song04_A28D
	snd_jsub2 Song04_A25F
	snd_call_4 Song04_A28D
	snd_jsub2 Song04_A25F
	snd_jsub2 Song04_A23A
	snd_duty_env40 $E2
	note C_3
	note E_3
	note G_2
	note A_2
	note A_2
	note C#3
	snd_duty $D8
	note A_2
	snd_vol_6
	note A_2
	snd_duty_env40 $E2
	note A_2
	note C#3
	note A_2
	snd_jsub2 Song04_A23A
	snd_duty_env40 $E2
	note C_3
	note E_3
	note C_3
	note C#3
	note C#3
	note E_3
	snd_duty $D8
	note C#3
	snd_vol_6
	note C#3
	snd_duty_env40 $E2
	note C#3
	note E_3
	note C#3
	snd_jsub2 Song04_A23A
	snd_duty_env40 $E2
	note C_3
	note C#3
	note D_3
	note E_3
	note E_3
	note B_2
	snd_duty $D8
	note E_3
	snd_vol_6
	note E_3
	snd_duty_env40 $E2
	note E_3
	note B_2
	note G#2
	snd_jump_back Song04_A1ED

Song04_A23A:
	snd_duty_env40 $E2
	note D_3
	note D_3
	note F_3
	snd_duty $D8
	note D_3
	snd_vol_6
	note D_3
	snd_duty_env40 $E2
	note D_3
	note F_3
	note A_2
	note A#2
	note A#2
	note D_3
	snd_duty $D8
	note A#2
	snd_vol_6
	note A#2
	snd_duty_env40 $E2
	note A#2
	note D_3
	note A#2
	note C_3
	note C_3
	note E_3
	snd_duty $D8
	note C_3
	snd_vol_6
	note C_3
	snd_jret2

Song04_A25F:
	snd_duty_env40 $E2
	note E_2
	note E_2
	note E_2
	snd_duty $D8
	note E_2
	snd_vol_6
	note E_2
	snd_duty_env40 $E2
	note E_2
	note D_2
	note E_2
	note F_2
	note F_2
	note F_2
	snd_duty $D8
	note F_2
	snd_vol_6
	note F_2
	snd_duty_env40 $E2
	note E_2
	note F_2
	note G_2
	snd_call_1 Song04_A28F
	note A_2
	snd_vol_6
	note A_2
	snd_duty_env40 $E2
	note G_2
	snd_vol_6
	note G_2
	snd_length_off
	note G_2, 16
	note G_2, 16
	snd_length_8
	snd_jret2

Song04_A28D:
	snd_duty_env40 $E2

Song04_A28F:
	note A_2
	note A_2
	note C_3
	snd_duty $D8
	note A_2
	snd_vol_6
	note A_2
	snd_duty_env40 $E2
	note A_2
	note C_3
	note G_2
	snd_ret

Song04_Ch4:
	rest 3
	snd_duty12_env $71
	rest 1

Song04_A2A3:
	snd_call 11, Song04_A2CA
	snd_call_1 Song04_A2B7
	snd_call 7, Song04_A2CA
	snd_call_1 Song04_A2B7
	snd_call 12, Song04_A2CA
	snd_jump_back Song04_A2A3

Song04_A2B7:
	snd_env_71
	dnote 20	; NOISE_13, 8
	snd_env_32
	dnote 20	; NOISE_13, 8
	snd_env_53
	note NOISE_7, 16
	snd_env_33
	note NOISE_7, 16
	snd_env_23
	note NOISE_7, 8
	snd_env_51
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

Song04_A2CA:
	snd_env_71
	dnote 20	; NOISE_13, 8
	dnote 20	; NOISE_13, 8
	snd_env_53
	note NOISE_7, 8
	snd_env_71
	note NOISE_13, 16
	dnote 20	; NOISE_13, 8
	snd_env_53
	note NOISE_7, 8
	snd_env $35
	note NOISE_2, 8
	snd_ret
ENDL

LOAD "DKL song 06 (SRAM copy)", SRAM[$A000], BANK[7]

Song06_Ch1:
	rest 192
	snd_duty12_env $41
	rest 192
	snd_loop 6
	dnote 67	; D_4, 2
	snd_env_22
	dnote 9	; C_4, 4
	note D_4, 6
	snd_env $41
	note A_4, 6
	snd_env_22
	note A_4, 6
	snd_env $41
	dnote 80	; G_4, 6
	snd_env_22
	dnote 76	; G_4, 2
	snd_env $41
	note A_4, 6
	snd_env_22
	note A_4, 6
	snd_env $41
	dnote 2	; E_4, 4
	note F_4, 2
	snd_env_22
	dnote 2	; E_4, 4
	note F_4, 6
	snd_env $41
	note F_4, 6
	snd_env_22
	note F_4, 6
	snd_env $41
	note F_4, 6
	snd_env_22
	note F_4, 2
	snd_env $41
	dnote 80	; G_4, 6
	snd_env_22
	dnote 80	; G_4, 6
	snd_env $41
	dnote 9	; C_4, 4
	snd_loop_end
	snd_vibrato 1, 1, 1
	rest 9
	snd_duty50_env $37
	note E_4, 7
	snd_jsub2 Song06_A181
	rest 12
	snd_duty25_env $72
	snd_length_6
	snd_jsub2 Song06_A0D8
	snd_jsub2 Song06_A0D6
	snd_jsub2 Song06_A0D6
	snd_transpose_add 1
	snd_jsub2 Song06_A0D6
	snd_transpose_0
	snd_env $72
	note D_3
	snd_env_32
	note D_3
	snd_length_off
	snd_duty25_env $72
	note F_3, 12
	dnote 18	; G_3, 8
	note A_3, 28
	note A_3, 24
	rest 192
	snd_loop_2
	snd_env_53
	snd_jsub2 Song06_A0CF
	note F_3, 20
	note D_3, 16
	snd_jsub2 Song06_A0CF
	note F_3, 12
	snd_env $55
	note D_3, 24
	snd_loop_end
	snd_jsub2 Song06_A0BE
	snd_duty50_env $82
	snd_jsub2 Song06_A09E
	note F_4, 24
	snd_jsub2 Song06_A0BE
	snd_duty50_env $82
	snd_jsub2 Song06_A09E
	note F_4, 24
	snd_jsub2 Song06_A0BE
	snd_jump_back Song06_Ch1

Song06_A09E:
	rest 12
	note D_4, 12
	note F_4, 20
	note F_4, 16
	note D_4, 12
	note F_4, 24
	rest 12
	note D_4, 12
	note F_4, 20
	note F_4, 16
	dnote 62	; G_4, 12
	note D_4, 24
	rest 12
	dnote 90	; C_4, 12
	note F_4, 20
	note F_4, 16
	dnote 90	; C_4, 12
	snd_jret2

Song06_A0BE:
	snd_duty25_env $53
	note A#3, 12
	note A#3, 20
	note A_3, 16
	note A#3, 12
	note A#3, 12
	snd_env $55
	note C_4, 24
	snd_jret2

Song06_A0CF:
	dnote 70	; A_3, 12
	note A_3, 20
	dnote 61	; G_3, 16
	note F_3, 12
	snd_jret2

Song06_A0D6:
	snd_env $72

Song06_A0D8:
	note A_3
	snd_env_32
	note A_3
	snd_env_23
	note A_3
	snd_env $14
	note A_3
	snd_transpose_down2
	snd_jret2

Song06_Ch2:
	rest 192
	rest 192
	snd_duty50_env $72
	rest 192
	snd_vibrato_delay 1, 1, 2, 1
	snd_jsub2 Song06_A190
	dnote 24	; D_3, 8
	dnote 65	; D_3, 4
	dnote 16	; C_3, 8
	dnote 66	; C_3, 4
	snd_jsub2 Song06_A190
	dnote 24	; D_3, 8
	snd_duty50_env $62
	dnote 4	; D_4, 4
	note F#4, 4
	dnote 0	; A_4, 4
	dnote 8	; C_5, 4
	snd_duty50_env $63
	snd_jsub2 Song06_A181
	note E_4, 16
	snd_duty25_env $72
	rest 12
	snd_length_6
	snd_transpose_up5
	snd_jsub2 Song06_A0D8
	snd_jsub2 Song06_A0D6
	snd_jsub2 Song06_A0D6
	snd_transpose_add 1
	snd_jsub2 Song06_A0D6
	snd_transpose_0
	snd_env $72
	note G_3
	snd_env_32
	note G_3
	snd_length_off
	snd_duty25_env $72
	dnote 70	; A_3, 12
	dnote 7	; C_4, 8
	note D_4, 28
	note D_4, 24
	rest 192
	snd_loop_2
	snd_duty25_env $53
	snd_jsub2 Song06_A179
	note A_3, 20
	dnote 61	; G_3, 16
	snd_jsub2 Song06_A179
	dnote 70	; A_3, 12
	snd_duty25_env $55
	note G_3, 24
	snd_loop_end
	snd_jsub2 Song06_A168
	snd_duty50_env $45
	snd_vibrato_delay 2, 1, 8, 3
	rest 9
	snd_jsub2 Song06_A09E
	note F_4, 15
	snd_vibrato_off
	snd_jsub2 Song06_A168
	snd_duty50_env $45
	snd_vibrato_delay 2, 1, 8, 3
	rest 9
	snd_jsub2 Song06_A09E
	note F_4, 15
	snd_vibrato_off
	snd_jsub2 Song06_A168
	snd_jump_back Song06_Ch2

Song06_A168:
	snd_duty25_env $53
	note G_3, 12
	note G_3, 20
	note F_3, 16
	note G_3, 12
	note G_3, 12
	snd_env $55
	note A_3, 24
	snd_jret2

Song06_A179:
	note D_4, 12
	note D_4, 20
	note A#3, 16
	dnote 70	; A_3, 12
	snd_jret2

Song06_A181:
	note A#4, 44
	dnote 0	; A_4, 4
	dnote 57	; A#4, 12
	dnote 69	; A_4, 12
	dnote 19	; F_4, 8
	note G_4, 16
	note A#4, 44
	dnote 0	; A_4, 4
	dnote 57	; A#4, 12
	dnote 69	; A_4, 12
	dnote 19	; F_4, 8
	snd_jret2

Song06_A190:
	snd_loop_2
	snd_env $72
	note D_3, 6
	snd_env $54
	note D_3, 6
	snd_loop_end
	rest 72
	snd_env $72
	dnote 24	; D_3, 8
	dnote 65	; D_3, 4
	dnote 32	; F_3, 8
	dnote 47	; F_3, 4
	dnote 24	; D_3, 8
	dnote 65	; D_3, 4
	dnote 18	; G_3, 8
	dnote 34	; G_3, 4
	dnote 24	; D_3, 8
	dnote 65	; D_3, 4
	dnote 32	; F_3, 8
	dnote 47	; F_3, 4
	snd_jret2

Song06_Ch3:
	snd_length 12

Song06_A1AD:
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vibrato 2, 1, 2
	snd_duty_env40 $E0
	snd_call 9, Song06_A218
	note D_2
	note D_2
	note E_2
	note E_2
	note F_2
	note F_2
	note G_2
	note F#2
	snd_transpose_up5
	snd_call_2 Song06_A218
	snd_transpose_down5
	note D_3
	note D_3
	note C_3
	note C_3
	note A#2
	note A#2
	note A_2
	note A_2
	note G_2
	note G_2
	note A_2
	snd_length_off
	dnote 16	; C_3, 8
	note D_2, 28
	note D_2, 24
	snd_length 12
	snd_call_6 Song06_A218
	snd_jsub2 Song06_A20F
	snd_jsub2 Song06_A1E8
	snd_jsub2 Song06_A1E8
	snd_jump_back Song06_A1AD

Song06_A1E8:
	note A#2
	note A#2
	note A#2
	snd_length_off
	note A#2, 8
	note A#2, 16
	snd_length 12
	note A#2
	note A#2
	note A_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	note G_2, 8
	note G_2, 16
	snd_length 12
	note G_2
	note G_2
	note F#2
	note F_2
	note F_2
	note F_2
	snd_length_off
	note F_2, 8
	note F_2, 16
	snd_length 12
	note F_2
	note F_2
	note F_2

Song06_A20F:
	note D#2
	note D#2
	note F_2
	note F_2
	note G_2
	note G_2
	note A_2
	note A_2
	snd_jret2

Song06_A218:
	note D_2
	note D_2
	note E_2
	note E_2
	note F_2
	note F_2
	note G_2
	note G_2
	snd_ret

Song06_Ch4:
	snd_duty12_env $31
	snd_call 40, Song06_A2A6
	snd_loop 6
	snd_env $72
	note NOISE_13, 12
	snd_env_51
	dnote 92	; NOISE_1, 8
	dnote 88	; NOISE_1, 4
	snd_env $63
	note NOISE_7, 12
	snd_env_51
	dnote 92	; NOISE_1, 8
	dnote 88	; NOISE_1, 4
	snd_loop_end
	snd_env $72
	note NOISE_13, 12
	note NOISE_13, 12
	snd_env $63
	note NOISE_7, 12
	note NOISE_7, 8
	note NOISE_7, 28
	note NOISE_7, 12
	snd_env_51
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_call 24, Song06_A2A6
	snd_jsub2 Song06_A28A
	snd_call 7, Song06_A25F
	snd_jsub2 Song06_A28A
	snd_jump_back Song06_Ch4

Song06_A25F:
	snd_env $72
	dnote 20	; NOISE_13, 8
	snd_env $41
	dnote 88	; NOISE_1, 4
	snd_env $72
	dnote 20	; NOISE_13, 8
	snd_env $41
	dnote 88	; NOISE_1, 4
	snd_env $63
	note NOISE_7, 8
	snd_env $41
	dnote 88	; NOISE_1, 4
	dnote 92	; NOISE_1, 8
	snd_env $72
	dnote 95	; NOISE_13, 4
	snd_env $41
	dnote 92	; NOISE_1, 8
	dnote 88	; NOISE_1, 4
	snd_env $72
	dnote 20	; NOISE_13, 8
	snd_env $41
	dnote 88	; NOISE_1, 4
	snd_env $63
	note NOISE_7, 8
	snd_env $41
	dnote 88	; NOISE_1, 4
	dnote 92	; NOISE_1, 8
	dnote 88	; NOISE_1, 4
	snd_ret

Song06_A28A:
	snd_env $72
	note NOISE_13, 12
	note NOISE_13, 12
	snd_env $63
	note NOISE_7, 20
	snd_env $72
	note NOISE_13, 16
	note NOISE_13, 12
	snd_env $63
	note NOISE_7, 12
	snd_env_61
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_jret2

Song06_A2A6:
	snd_env $52
	note NOISE_1, 12
	snd_env_51
	dnote 92	; NOISE_1, 8
	dnote 88	; NOISE_1, 4
	snd_ret
ENDL

LOAD "DKL song 05 (SRAM copy)", SRAM[$A000], BANK[8]

Song05_Ch1:
	snd_duty25_env $72
	snd_vibrato 2, 1, 2
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	snd_jsub2 Song05_A149
	snd_env $73
	snd_loop 6
	note C_5, 2
	dnote 76	; G_4, 2
	snd_loop_end
	note A#4, 2
	dnote 76	; G_4, 2
	note A#4, 2
	note A#4, 2

Song05_A01A:
	snd_vibrato 2, 1, 2
	snd_env $72
	snd_jsub2 Song05_A123
	snd_env $73
	snd_loop 8
	note C_5, 2
	dnote 76	; G_4, 2
	snd_loop_end
	snd_loop_4
	note A#4, 2
	dnote 76	; G_4, 2
	snd_loop_end
	snd_duty50_env $63
	dnote 12	; A_4, 8
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 12	; A_4, 8
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 22	; A#4, 4
	dnote 17	; C_5, 8
	dnote 12	; A_4, 8
	dnote 19	; F_4, 8
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 1	; G_4, 4
	dnote 12	; A_4, 8
	dnote 19	; F_4, 8
	dnote 12	; A_4, 8
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 12	; A_4, 8
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 22	; A#4, 4
	dnote 8	; C_5, 4
	dnote 22	; A#4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 3	; F_4, 4
	dnote 1	; G_4, 4
	dnote 12	; A_4, 8
	dnote 17	; C_5, 8
	note A_4, 16
	snd_env $73
	snd_loop 8
	note F_4, 2
	note C#4, 2
	snd_loop_end
	snd_duty50_env $63
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 6	; D_4, 8
	dnote 7	; C_4, 8
	dnote 9	; C_4, 4
	dnote 75	; A#3, 4
	dnote 9	; C_4, 4
	dnote 75	; A#3, 4
	dnote 5	; A_3, 4
	dnote 75	; A#3, 4
	dnote 7	; C_4, 8
	snd_duty12_env $63
	dnote 0	; A_4, 4
	dnote 22	; A#4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	snd_duty50_env $63
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 6	; D_4, 8
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	note D#4, 4
	note E_4, 2
	dnote 76	; G_4, 2
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	snd_duty50_env $63
	snd_jsub2 Song05_A10F
	dnote 61	; G_3, 16
	snd_jsub2 Song05_A10F
	dnote 61	; G_3, 16
	snd_vibrato_delay 1, 1, 1, 1
	snd_duty25_env $62
	snd_jsub2 Song05_A0F6
	snd_transpose_12
	snd_env_53
	snd_jsub2 Song05_A0F6
	snd_transpose 2
	snd_env $62
	snd_jsub2 Song05_A0F6
	snd_transpose 14
	snd_env_53
	snd_jsub2 Song05_A0F6
	snd_transpose_0
	snd_duty50_env $63
	dnote 55	; A#4, 8
	dnote 22	; A#4, 4
	dnote 0	; A_4, 4
	dnote 22	; A#4, 4
	dnote 0	; A_4, 4
	dnote 22	; A#4, 4
	dnote 8	; C_5, 4
	dnote 21	; G_4, 8
	snd_duty25_env $52
	dnote 23	; E_5, 4
	dnote 41	; F_5, 4
	dnote 23	; E_5, 4
	dnote 41	; F_5, 4
	dnote 23	; E_5, 4
	dnote 8	; C_5, 4
	snd_duty50_env $63
	dnote 29	; B_4, 8
	dnote 59	; B_4, 4
	dnote 8	; C_5, 4
	dnote 13	; D_5, 4
	dnote 59	; B_4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 84	; C_5, 16
	snd_duty25_env $73
	snd_loop_4
	note A#4, 2
	dnote 76	; G_4, 2
	snd_loop_end
	snd_jump_back Song05_A01A

Song05_A0F6:
	dnote 21	; G_4, 8
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	dnote 48	; F#4, 8
	dnote 29	; B_4, 8
	dnote 21	; G_4, 8
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	dnote 48	; F#4, 8
	dnote 6	; D_4, 8
	dnote 21	; G_4, 8
	dnote 1	; G_4, 4
	dnote 2	; E_4, 4
	note F#4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	note F#4, 4
	dnote 21	; G_4, 8
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	note F#4, 16
	snd_jret2

Song05_A10F:
	dnote 24	; D_3, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 6	; D_4, 8
	dnote 5	; A_3, 4
	dnote 34	; G_3, 4
	dnote 11	; A_3, 8
	dnote 47	; F_3, 4
	dnote 46	; E_3, 4
	dnote 32	; F_3, 8
	dnote 18	; G_3, 8
	dnote 24	; D_3, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 6	; D_4, 8
	dnote 5	; A_3, 4
	dnote 34	; G_3, 4
	dnote 11	; A_3, 8
	dnote 7	; C_4, 8
	snd_jret2

Song05_A123:
	dnote 19	; F_4, 8
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 1	; G_4, 4
	dnote 12	; A_4, 8
	dnote 19	; F_4, 8
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 6	; D_4, 8
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 6	; D_4, 8
	dnote 19	; F_4, 8
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	dnote 1	; G_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4

Song05_A149:
	dnote 4	; D_4, 4
	dnote 9	; C_4, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 3	; F_4, 4
	dnote 2	; E_4, 4
	dnote 4	; D_4, 4
	dnote 2	; E_4, 4
	dnote 19	; F_4, 8
	dnote 12	; A_4, 8
	note F_4, 16
	snd_jret2

Song05_Ch2:
	snd_duty25_env $72
	snd_vibrato 1, 2, 2
	rest 8
	snd_jsub2 Song05_A21F
	snd_env $30
	note E_4, 32

Song05_A165:
	snd_call_4 Song05_A22C
	snd_jsub2 Song05_A219
	snd_env $30
	note E_4, 48
	snd_jsub2 Song05_A216
	snd_env $30
	note A_3, 32
	snd_call_4 Song05_A232
	snd_call_4 Song05_A22C
	snd_call_4 Song05_A232
	snd_env_51
	dnote 49	; B_3, 8
	snd_env $72
	dnote 49	; B_3, 8
	snd_env_51
	dnote 49	; B_3, 8
	snd_env $72
	dnote 49	; B_3, 8
	snd_env_51
	dnote 7	; C_4, 8
	snd_env $72
	dnote 7	; C_4, 8
	snd_env_51
	dnote 38	; C#4, 8
	snd_env $72
	dnote 38	; C#4, 8
	snd_duty50_env $37
	rest 9
	snd_jsub2 Song05_A10F
	dnote 61	; G_3, 16
	snd_jsub2 Song05_A10F
	note G_3, 7
	snd_duty12_env $41
	snd_length_2
	snd_call_4 Song05_A1D6
	snd_transpose 2
	snd_call_4 Song05_A1D6
	snd_transpose_0
	snd_length_off
	snd_duty25_env $51
	snd_jsub2 Song05_A1D1
	snd_jsub2 Song05_A1D0
	snd_transpose 5
	snd_jsub2 Song05_A1D0
	snd_jsub2 Song05_A1D0
	snd_transpose_0
	snd_jsub2 Song05_A1D0
	snd_jsub2 Song05_A1D0
	snd_transpose 5
	snd_jsub2 Song05_A1D0
	snd_transpose_0
	snd_env $30
	note E_4, 16
	snd_jump_back Song05_A165

Song05_A1D0:
	snd_env_51

Song05_A1D1:
	dnote 18	; G_3, 8
	snd_env_71
	dnote 34	; G_3, 4
	dnote 34	; G_3, 4
	snd_jret2

Song05_A1D6:
	rest
	snd_env_23
	note G_3
	snd_env_61
	note B_3
	snd_env_23
	rest
	snd_env_61
	note E_4
	snd_env_23
	note B_3
	snd_env_61
	note G_4
	snd_env_23
	note E_4
	snd_env_61
	note F#4
	snd_env_23
	note G_4
	snd_env_61
	note G_4
	snd_env_23
	note F#4
	snd_env_61
	note F#4
	snd_env_23
	note G_4
	snd_env_61
	note D_4
	snd_env_23
	note F#4
	snd_env_61
	note B_3
	snd_env_23
	note D_4
	snd_env_61
	note E_4
	snd_env_23
	note B_3
	snd_env_61
	note D_4
	snd_env_23
	note E_4
	snd_env_61
	note B_3
	snd_env_23
	note D_4
	snd_env_61
	note A_3
	snd_env_23
	note B_3
	snd_env_61
	note B_3
	snd_env_23
	note A_3
	snd_env_61
	note A_3
	snd_env_23
	note B_3
	snd_env_61
	note G_3
	snd_env_23
	note A_3
	snd_ret

Song05_A216:
	snd_call_4 Song05_A22C

Song05_A219:
	snd_call_4 Song05_A232
	snd_call_4 Song05_A22C

Song05_A21F:
	snd_call_1 Song05_A232
	snd_env_51
	dnote 7	; C_4, 8
	snd_env $72
	dnote 7	; C_4, 8
	snd_call_1 Song05_A22C
	dnote 89	; F_3, 16
	snd_jret2

Song05_A22C:
	snd_env_51
	dnote 32	; F_3, 8
	snd_env $72
	dnote 32	; F_3, 8
	snd_ret

Song05_A232:
	snd_env_51
	dnote 73	; A#3, 8
	snd_env $72
	dnote 73	; A#3, 8
	snd_ret

Song05_Ch3:
	snd_transpose_12
	snd_wave $70	; wave 7
	snd_vibrato 2, 1, 2
	snd_duty_env40 $D8
	rest 8
	snd_jsub2 Song05_A2B4
	snd_duty_env_len $40, $40, $80
	note C_3, 32

Song05_A24C:
	snd_duty_env40 $D8
	snd_jsub2 Song05_A2AB
	snd_duty_env_len $40, $40, $80
	note C_3, 48
	snd_duty_env40 $D8
	snd_jsub2 Song05_A2AB
	snd_duty_env_len $40, $40, $80
	note F_2, 32
	snd_duty_env40 $D8
	snd_call_4 Song05_A2BC
	snd_call_4 Song05_A2BF
	snd_call_4 Song05_A2BC
	dnote 74	; B_2, 8
	dnote 18	; G_3, 8
	dnote 74	; B_2, 8
	dnote 18	; G_3, 8
	dnote 16	; C_3, 8
	dnote 18	; G_3, 8
	note C#3, 8
	dnote 11	; A_3, 8
	snd_duty_env_len $40, $40, $80
	note D_2, 128
	note D_2, 128
	snd_duty_env40 $D0
	snd_loop 32
	dnote 31	; E_2, 8
	snd_loop_end
	snd_loop 32
	note F#2, 8
	snd_loop_end
	snd_duty_env40 $DA
	snd_jsub2 Song05_A2A0
	snd_transpose_up5
	snd_jsub2 Song05_A2A0
	snd_transpose_down5
	snd_jsub2 Song05_A2A0
	dnote 16	; C_3, 8
	dnote 66	; C_3, 4
	dnote 66	; C_3, 4
	snd_duty_env_len $40, $40, $80
	dnote 77	; C_3, 16
	snd_jump_back Song05_A24C

Song05_A2A0:
	dnote 15	; G_2, 8
	note G_2, 4
	note G_2, 4
	dnote 15	; G_2, 8
	note G_2, 4
	note G_2, 4
	snd_jret2

Song05_A2AB:
	snd_call_4 Song05_A2BF
	snd_call_4 Song05_A2BC
	snd_call_4 Song05_A2BF

Song05_A2B4:
	dnote 79	; A#2, 8
	dnote 32	; F_3, 8
	dnote 16	; C_3, 8
	dnote 18	; G_3, 8
	dnote 25	; F_2, 8
	dnote 16	; C_3, 8
	dnote 77	; C_3, 16
	snd_jret2

Song05_A2BC:
	dnote 79	; A#2, 8
	dnote 32	; F_3, 8
	snd_ret

Song05_A2BF:
	dnote 25	; F_2, 8
	dnote 16	; C_3, 8
	snd_ret

Song05_Ch4:
	snd_duty12_env $51
	rest 8
	snd_jsub2 Song05_A308
	snd_env $31
	snd_loop 32
	dnote 68	; NOISE_5, 1
	snd_loop_end
	snd_call_3 Song05_A2ED

Song05_A2D2:
	snd_jsub2 Song05_A308
	snd_env $31
	snd_loop 48
	dnote 68	; NOISE_5, 1
	snd_loop_end
	snd_call_3 Song05_A2ED
	snd_jsub2 Song05_A308
	snd_env $31
	snd_loop 32
	dnote 68	; NOISE_5, 1
	snd_loop_end
	snd_call 21, Song05_A2ED
	snd_jump_back Song05_A2D2

Song05_A2ED:
	snd_env_51
	note NOISE_8, 8
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 8
	snd_env $31
	snd_loop 8
	dnote 68	; NOISE_5, 1
	snd_loop_end
	snd_env_51
	snd_loop_4
	note NOISE_8, 4
	snd_loop_end
	note NOISE_8, 8
	note NOISE_8, 4
	note NOISE_8, 4
	snd_ret

Song05_A308:
	note NOISE_8, 8
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 8
	note NOISE_8, 4
	snd_env $41
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	dnote 68	; NOISE_5, 1
	snd_env_51
	note NOISE_8, 8
	note NOISE_8, 8
	note NOISE_8, 16
	snd_jret2
ENDL


SECTION "DKL SRAM songs, bank $12", ROMX[$4001], BANK[$12]
; Each song is copied to SRAM $A000 ($4B7 bytes) by the bank-0 routine at $08C8.
; The SRAM bank numbers below only keep the copies apart for the linker.

LOAD "DKL song 13 (SRAM copy)", SRAM[$A000], BANK[9]

Song13_Ch1:
	snd_vibrato_delay 8, 8, 1, 1
	rest 128
	snd_duty50_env $58
	snd_transpose -12
	dnote 8	; C_5, 4
	dnote 50	; C#5, 4
	dnote 40	; A_5, 4
	note F#5, 4
	rest 4
	dnote 26	; E_5, 8
	snd_env $55
	note F#5, 4
	snd_env_58
	note F#5, 8
	dnote 23	; E_5, 4
	rest 20
	dnote 8	; C_5, 4
	dnote 50	; C#5, 4
	dnote 23	; E_5, 4
	dnote 40	; A_5, 4
	rest 4
	note F#5, 8
	dnote 52	; G_5, 4
	dnote 23	; E_5, 4
	rest 28
	snd_jsub2 Song13_A097
	snd_vibrato_off
	snd_transpose_0
	rest 16
	snd_duty12_env $5F
	dnote 8	; C_5, 4
	dnote 50	; C#5, 4
	dnote 23	; E_5, 4
	dnote 40	; A_5, 4
	rest 4
	note F#5, 4
	dnote 26	; E_5, 8
	note F#5, 4
	note D#5, 4
	dnote 23	; E_5, 4
	rest 20
	dnote 8	; C_5, 4
	dnote 50	; C#5, 4
	dnote 40	; A_5, 4
	note F#5, 4
	rest 4
	dnote 26	; E_5, 8
	snd_length_4
	note F#5
	note F#5
	rest
	note E_5
	rest
	snd_length_off
	dnote 71	; D#5, 8
	dnote 23	; E_5, 4
	rest 4
	snd_jsub2 Song13_A097
	rest 144
	snd_jsub2 Song13_A0BE
	rest 144
	snd_duty50_env $58
	rest 128
	snd_vibrato_delay 2, 1, 1, 2
	snd_jsub2 Song13_A0E8
	rest 16
	snd_jsub Song13_A22C
	dnote 81	; A_4, 5
	snd_jsub2 Song13_A0E8
	rest 16
	snd_jsub Song13_A237
	note G_2, 5
	snd_vibrato_off
	snd_jsub2 Song13_A0BE
	snd_vibrato_delay 1, 1, 1, 1
	rest 16
	snd_transpose_add 3
	snd_jsub2 Song13_A0BE
	snd_transpose_add -3
	rest 16
	snd_vibrato_off
	snd_jsub2 Song13_A0BE
	rest 16
	snd_jump_back Song13_Ch1

Song13_A097:
	dnote 8	; C_5, 4
	dnote 50	; C#5, 4
	dnote 23	; E_5, 4
	note A_5, 6
	rest 2
	note F#5, 6
	rest 2
	dnote 23	; E_5, 4
	note F#5, 6
	rest 2
	dnote 26	; E_5, 8
	dnote 54	; C#5, 8
	note B_4, 6
	rest 2
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 80	; G_4, 6
	rest 2
	dnote 0	; A_4, 4
	rest 4
	dnote 1	; G_4, 4
	dnote 0	; A_4, 4
	rest 4
	dnote 3	; F_4, 4
	note F#4, 4
	dnote 0	; A_4, 4
	snd_jret2

Song13_A0BE:
	snd_duty25_env $57
	dnote 54	; C#5, 8
	snd_jsub Song13_A0D6
	dnote 29	; B_4, 8
	dnote 12	; A_4, 8
	dnote 21	; G_4, 8
	dnote 12	; A_4, 8
	snd_jsub Song13_A0D3
	dnote 40	; A_5, 4
	snd_env $55
	dnote 40	; A_5, 4
	snd_env_58
	dnote 52	; G_5, 4
	dnote 40	; A_5, 4
	snd_jret2

Song13_A0D3:
	snd_duty25_env $57
	dnote 54	; C#5, 8

Song13_A0D6:
	dnote 0	; A_4, 4
	dnote 54	; C#5, 8
	dnote 26	; E_5, 8
	dnote 50	; C#5, 4
	note F#5, 8
	dnote 51	; F_5, 8
	dnote 23	; E_5, 4
	rest 12
	snd_duty50_env $58
	dnote 54	; C#5, 8
	dnote 0	; A_4, 4
	dnote 54	; C#5, 8
	dnote 23	; E_5, 4
	dnote 54	; C#5, 8
	snd_jret

Song13_A0E8:
	rest 19
	snd_jsub Song13_A215
	rest 16
	snd_jsub Song13_A221
	rest 16
	snd_jump Song13_A20C

Song13_Ch2:
	snd_transpose_12
	snd_duty12_env $36
	snd_call_16 Song13_A13C

Song13_A0FD:
	snd_jsub Song13_A153
	snd_jsub Song13_A154
	snd_transpose -2
	snd_jsub Song13_A154
	snd_loop_2
	snd_transpose_0
	snd_jsub Song13_A167
	snd_transpose 2
	snd_jsub Song13_A167
	snd_jsub Song13_A153
	snd_jsub Song13_A154
	snd_transpose -2
	snd_jsub Song13_A154
	snd_loop_end
	snd_transpose_0
	snd_jsub Song13_A167
	snd_transpose -3
	snd_jsub Song13_A167
	snd_env_38
	snd_transpose_12
	snd_call_4 Song13_A13C
	snd_transpose 3
	snd_call_4 Song13_A13C
	snd_transpose_12
	snd_call_4 Song13_A13C
	snd_env $36
	snd_call_16 Song13_A13C
	snd_jump_back Song13_A0FD

Song13_A13C:
	dnote 50	; C#5, 4
	dnote 0	; A_4, 4
	dnote 5	; A_3, 4
	dnote 0	; A_4, 4
	dnote 50	; C#5, 4
	rest 4
	dnote 50	; C#5, 4
	dnote 0	; A_4, 4
	rest 4
	dnote 50	; C#5, 4
	dnote 0	; A_4, 4
	rest 4
	note C#5, 6
	rest 2
	dnote 0	; A_4, 4
	rest 4
	snd_ret

Song13_A153:
	snd_transpose_0

Song13_A154:
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	note G#4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 50	; C#5, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	note G#4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	dnote 0	; A_4, 4
	snd_jret

Song13_A167:
	dnote 8	; C_5, 4
	dnote 8	; C_5, 4
	dnote 59	; B_4, 4
	dnote 8	; C_5, 4
	dnote 8	; C_5, 4
	dnote 8	; C_5, 4
	dnote 23	; E_5, 4
	dnote 8	; C_5, 4
	snd_jret

Song13_Ch3:
	snd_wave $20	; wave 2
	snd_duty_env40 $80
	snd_transpose_12
	snd_call_1 Song13_A1D3
	snd_call_2 Song13_A1D0
	snd_call_1 Song13_A1D3
	snd_call_1 Song13_A1D0
	snd_jsub2 Song13_A1EF
	snd_jsub2 Song13_A1EF
	snd_transpose_down2
	snd_jsub2 Song13_A1EF
	snd_transpose_up2
	note C_3, 5
	rest 3
	dnote 16	; C_3, 8
	rest 16
	note D_3, 5
	rest 3
	dnote 24	; D_3, 8
	rest 16
	snd_jsub2 Song13_A1F7
	note C_3, 5
	rest 3
	dnote 16	; C_3, 8
	snd_jsub Song13_A22C
	dnote 12	; A_4, 8
	snd_jsub2 Song13_A1F7
	note C_3, 6
	rest 2
	dnote 16	; C_3, 8
	snd_jsub Song13_A237
	dnote 15	; G_2, 8
	snd_call_1 Song13_A1D0
	snd_transpose_add 3
	snd_call_1 Song13_A1D0
	snd_transpose_add -3
	snd_call_1 Song13_A1D0
	snd_jump_back Song13_Ch3

Song13_A1C1:
	snd_jsub Song13_A1E1
	note E_3, 6
	rest 2
	note F#3, 4
	rest 12
	dnote 36	; F_2, 4
	note F#2, 4
	snd_ret

Song13_A1D0:
	snd_call_2 Song13_A1C1

Song13_A1D3:
	snd_call_1 Song13_A1C1
	snd_jsub Song13_A1E1
	dnote 74	; B_2, 8
	dnote 35	; A_2, 4
	rest 12
	dnote 36	; F_2, 4
	note F#2, 4
	snd_ret

Song13_A1E1:
	note A_2, 6
	rest 2
	note A_2, 6
	rest 6
	dnote 66	; C_3, 4
	note C#3, 6
	rest 2
	snd_jret

Song13_A1EF:
	note A_2, 5
	rest 3
	dnote 10	; A_2, 8
	rest 48
	snd_jret2

Song13_A1F7:
	note A_2, 5
	rest 3
	dnote 10	; A_2, 8
	snd_jsub Song13_A215
	note A_2, 5
	rest 3
	dnote 10	; A_2, 8
	snd_jsub Song13_A221
	note G_2, 5
	rest 3
	dnote 15	; G_2, 8

Song13_A20C:
	dnote 27	; B_3, 4
	dnote 75	; A#3, 4
	dnote 27	; B_3, 4
	dnote 6	; D_4, 8
	dnote 30	; E_4, 8
	dnote 48	; F#4, 8
	dnote 4	; D_4, 4
	dnote 30	; E_4, 8
	snd_jret2

Song13_A215:
	dnote 2	; E_4, 4
	snd_length_4
	note F#4
	note E_4
	note D#4
	rest
	note D#4
	snd_length_off
	dnote 30	; E_4, 8
	dnote 54	; C#5, 8
	dnote 12	; A_4, 8
	snd_jret

Song13_A221:
	dnote 42	; C#4, 4
	dnote 4	; D_4, 4
	dnote 42	; C#4, 4
	dnote 9	; C_4, 4
	rest 4
	dnote 9	; C_4, 4
	dnote 38	; C#4, 8
	dnote 6	; D_4, 8
	dnote 11	; A_3, 8
	snd_jret

Song13_A22C:
	dnote 0	; A_4, 4
	snd_length_4
	note F#4
	note G_4
	note A_4
	note D_3
	rest
	snd_length_off
	dnote 24	; D_3, 8
	dnote 55	; A#4, 8
	snd_jret

Song13_A237:
	note B_2, 6
	rest 2
	dnote 74	; B_2, 8
	note A#2, 6
	rest 2
	dnote 79	; A#2, 8
	note G_2, 6
	rest 2
	snd_jret

Song13_Ch4:
	snd_duty12_env $B1
	snd_jsub2 Song13_A278
	snd_call_1 Song13_A264
	snd_jsub Song13_A26D
	snd_call 25, Song13_A261
	snd_jsub Song13_A26D
	snd_call 11, Song13_A261
	snd_jsub Song13_A26D
	snd_jump_back Song13_Ch4

Song13_A261:
	snd_jsub2 Song13_A276

Song13_A264:
	snd_env_A1
	dnote 14	; NOISE_5, 8
	snd_env $B1
	note B_5, 4
	snd_env_A1
	dnote 33	; NOISE_5, 4
	snd_ret

Song13_A26D:
	snd_jsub2 Song13_A276
	snd_env_A1
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	dnote 33	; NOISE_5, 4
	snd_jret

Song13_A276:
	snd_env $B1

Song13_A278:
	note B_5, 8
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_env_A1
	dnote 14	; NOISE_5, 8
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_env $B1
	note B_5, 8
	snd_env_61
	dnote 39	; $C0, 4
	dnote 39	; $C0, 4
	snd_jret2
ENDL

LOAD "DKL song 17 (SRAM copy)", SRAM[$A000], BANK[10]

Song17_Ch1:
	snd_call_4 Song17_A0B2
	snd_transpose -7
	snd_call_4 Song17_A0B2
	snd_transpose_0
	snd_duty50_env $20
	rest 192
	snd_vibrato_delay 1, 3, 3, 8
	note C_5, 16
	note D_5, 8
	note D#5, 8
	note D_5, 8
	note A#4, 8
	note C_5, 24
	snd_vol_1
	note C_5, 24
	snd_vol_2
	note C_5, 16
	note D_5, 8
	note D#5, 8
	note F_5, 8
	note G_5, 8
	note F_5, 16
	snd_vol_1
	note F_5, 8
	snd_vol_2
	note G_5, 16
	snd_vol_1
	note G_5, 8
	snd_vibrato_off
	snd_call_2 Song17_A0B2
	snd_duty12_env $40
	snd_jsub Song17_A06C
	snd_call_3 Song17_A060
	snd_jsub2 Song17_A051
	snd_jsub Song17_A06C
	snd_call_3 Song17_A060
	snd_jsub2 Song17_A051
	snd_jump_back Song17_Ch1

Song17_A051:
	snd_vibrato_delay 1, 3, 3, 8
	snd_env $30
	snd_length_8
	note C_4
	snd_vol_2
	note C_4
	snd_vol_1
	note C_4
	snd_vibrato_off
	snd_jret2_length_off

Song17_A060:
	snd_env_61
	note D_4
	snd_env_32
	note D_4
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env_61
	note C_4
	note A#3
	snd_ret

Song17_A06C:
	snd_length_4
	snd_jsub2 Song17_A0A6
	snd_jsub2 Song17_A09A
	snd_jsub2 Song17_A0A6
	snd_jsub2 Song17_A08E
	snd_jsub2 Song17_A0A6
	snd_jsub2 Song17_A09A
	snd_env_61
	note D#4
	snd_env_32
	note D#4
	snd_env_61
	note F_4
	snd_env_32
	note F_4
	snd_env_61
	note D#4
	note D_4
	snd_jsub2 Song17_A08E
	snd_jret

Song17_A08E:
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env $14
	note C_4
	snd_env_51
	note F_4
	note C_4
	note D#4
	snd_jret2

Song17_A09A:
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env_61
	note C_4
	note D_4
	snd_jret2

Song17_A0A6:
	snd_env_61
	note D#4
	snd_env_32
	note D#4
	snd_env_61
	note D#4
	snd_env_32
	note D#4
	snd_env_61
	note D#4
	note D_4
	snd_jret2

Song17_A0B2:
	snd_duty50_env $41
	note D#5, 2
	snd_length_2
	snd_env_22
	note A#5
	snd_env $41
	note D_5
	snd_env_22
	note D#5
	snd_env $41
	note C_5
	snd_env_22
	note D_5
	snd_env $41
	note G_5
	snd_env_22
	note C_5
	snd_env $41
	note D#5
	snd_env_22
	note G_5
	snd_env $41
	note D_5
	snd_env_22
	note D#5
	snd_env $41
	note A#5
	snd_env_22
	note D_5
	snd_env $41
	note G_5
	snd_env_22
	note A#5
	snd_env $41
	note D_6
	snd_env_22
	note A#5
	snd_env $41
	note D#6
	snd_env_22
	note D_6
	snd_env $41
	note D_6
	snd_env_22
	note D#6
	snd_env $41
	note A#5
	snd_env_22
	note D_6
	snd_ret_length_off

Song17_Ch2:
	snd_duty12_env $52

Song17_A0F3:
	snd_call_4 Song17_A1AE
	snd_transpose -7
	snd_call_4 Song17_A1AE
	snd_transpose_0
	snd_duty25_env $52
	snd_length_2
	snd_call_8 Song17_A17D
	snd_length_off
	snd_call_2 Song17_A1AE
	snd_duty12_env $40
	snd_jsub Song17_A137
	snd_call_3 Song17_A12B
	snd_jsub2 Song17_A11C
	snd_jsub Song17_A137
	snd_call_3 Song17_A12B
	snd_jsub2 Song17_A11C
	snd_jump_back Song17_A0F3

Song17_A11C:
	snd_vibrato_delay 1, 3, 3, 8
	snd_env $30
	snd_length_8
	note A_3
	snd_vol_2
	note A_3
	snd_vol_1
	note A_3
	snd_vibrato_off
	snd_jret2_length_off

Song17_A12B:
	snd_env_61
	note A#3
	snd_env_32
	note A#3
	snd_env_61
	note A_3
	snd_env_32
	note A_3
	snd_env_61
	note A_3
	note G_3
	snd_ret

Song17_A137:
	snd_length_4
	snd_jsub2 Song17_A165
	snd_jsub2 Song17_A171
	snd_jsub2 Song17_A165
	snd_jsub2 Song17_A159
	snd_jsub2 Song17_A165
	snd_jsub2 Song17_A171
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env_61
	note D_4
	snd_env_32
	note D_4
	snd_env_61
	note C_4
	note A#3
	snd_jsub2 Song17_A159
	snd_jret

Song17_A159:
	snd_env_61
	note A_3
	snd_env_32
	note A_3
	snd_env $14
	note A_3
	snd_env_51
	note F_5
	note C_5
	note D#5
	snd_jret2

Song17_A165:
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env_61
	note C_4
	snd_env_32
	note C_4
	snd_env_61
	note C_4
	note A#3
	snd_jret2

Song17_A171:
	snd_env_61
	note A_3
	snd_env_32
	note A_3
	snd_env_61
	note A_3
	snd_env_32
	note A_3
	snd_env_61
	note A_3
	note A#3
	snd_jret2

Song17_A17D:
	snd_env_51
	note C_4
	snd_env_23
	note G_4
	snd_env_51
	note D#4
	snd_env_23
	note C_4
	snd_env_51
	note D_4
	snd_env_23
	note D#4
	snd_env_51
	note C_4
	snd_env_23
	note D_4
	snd_env_51
	note D#4
	snd_env_23
	note C_4
	snd_env_51
	note D_4
	snd_env_23
	note D#4
	snd_env_51
	note C_4
	snd_env_23
	note D_4
	snd_env_51
	note G_4
	snd_env_23
	note C_4
	snd_env_51
	note A#4
	snd_env_23
	note G_4
	snd_env_51
	note C_5
	snd_env_23
	note A#4
	snd_env_51
	note A#4
	snd_env_23
	note C_5
	snd_env_51
	note G_4
	snd_env_23
	note A#4
	snd_ret

Song17_A1AE:
	snd_env_51
	note C_4, 2
	snd_length_2
	snd_env_23
	note C_4
	snd_env_51
	note D#4
	snd_env_23
	note C_4
	snd_env_51
	note D_4
	snd_env_23
	note D#4
	snd_env_51
	note C_4
	snd_env_23
	note D_4
	snd_env_51
	note D#4
	snd_env_23
	note C_4
	snd_env_51
	note D_4
	snd_env_23
	note D#4
	snd_length_off
	snd_env $20
	note C_4, 8
	snd_env $10
	note C_4, 16
	snd_ret

Song17_Ch3:
	snd_transpose_12
	snd_wave $20	; wave 2
	snd_vibrato 2, 1, 2

Song17_A1D9:
	snd_duty_env_len $E0, $60, $80
	snd_vibrato_delay 3, 2, 5, 5
	snd_length 48
	note C_2
	note D#2
	note F_2
	note G_2
	note F_2
	note G#2
	note A#2
	note C_3
	snd_duty_env40 $E8
	snd_vibrato_delay 2, 1, 2, 1
	snd_length_4
	snd_loop_2
	snd_jsub2 Song17_A241
	snd_transpose_add 3
	snd_jsub2 Song17_A241
	snd_transpose_up2
	snd_jsub2 Song17_A241
	snd_transpose_up2
	snd_jsub2 Song17_A241
	snd_transpose_12
	snd_loop_end
	snd_length_off
	snd_duty_env_len $E0, $60, $80
	snd_vibrato_delay 3, 2, 7, 5
	note C_2, 96
	snd_duty_env40 $E8
	snd_vibrato_delay 2, 1, 2, 1
	snd_length_4
	snd_call_16 Song17_A23B
	snd_transpose_down2
	snd_call_4 Song17_A23B
	snd_transpose_add 4
	snd_call_2 Song17_A23B
	snd_transpose_down2
	snd_call 18, Song17_A23B
	snd_transpose_down2
	snd_call_4 Song17_A23B
	snd_transpose_add 4
	snd_call_2 Song17_A23B
	snd_transpose_down2
	snd_call_2 Song17_A23B
	snd_jump_back Song17_A1D9

Song17_A23B:
	note F_2
	snd_vol_6
	note F_2
	snd_vol_4
	note F_2
	snd_ret

Song17_A241:
	snd_vol_4
	note C_2
	snd_vol_6
	note C_2
	note C_2
	snd_vol_4
	note C_2
	snd_vol_6
	note C_2
	note C_2
	snd_vol_4
	note C_2
	snd_vol_6
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	snd_jret2

Song17_Ch4:
	snd_duty12_env $71
	snd_length_4

Song17_A257:
	snd_call 18, Song17_A26F
	snd_loop 24
	snd_env_51
	note NOISE_13
	snd_env $31
	note NOISE_2
	snd_env_51
	note NOISE_13
	snd_env $72
	note NOISE_1
	snd_env $31
	note NOISE_2
	snd_env_51
	note NOISE_13
	snd_loop_end
	snd_jump_back Song17_A257

Song17_A26F:
	snd_env_51
	note NOISE_13
	snd_env $31
	note NOISE_2
	snd_env_51
	note NOISE_13
	note NOISE_13
	snd_env $31
	note NOISE_2
	snd_env_51
	note NOISE_13
	note NOISE_13
	snd_env $31
	note NOISE_2
	note NOISE_1
	snd_env $52
	note NOISE_3
	snd_env $31
	note NOISE_2
	note NOISE_1
	snd_ret
ENDL

LOAD "DKL song 14 (SRAM copy)", SRAM[$A000], BANK[11]

Song14_Ch1:
	rest 128

Song14_A002:
	snd_duty50_env $58
	rest 128
	snd_jsub2 Song14_A081
	snd_duty12_env $57
	snd_jsub2 Song14_A094
	snd_duty50_env $58
	snd_jsub2 Song14_A081
	snd_duty12_env $57
	snd_jsub2 Song14_A09C
	snd_jsub2 Song14_A0A6
	snd_jsub2 Song14_A0A6
	snd_duty50_env $58
	snd_vibrato_delay 1, 1, 1, 8
	snd_jsub2 Song14_A081
	snd_duty12_env $56
	snd_vibrato_off
	snd_jsub2 Song14_A094
	snd_duty50_env $58
	snd_vibrato_delay 1, 1, 1, 8
	snd_jsub2 Song14_A081
	snd_vibrato_off
	snd_duty50_env $58
	snd_jsub2 Song14_A09C
	snd_jsub2 Song14_A0A6
	snd_jsub2 Song14_A0A6
	snd_duty50_env $58
	snd_jsub Song14_A175
	note A#4, 16
	snd_jsub Song14_A175
	note A#4, 16
	snd_duty12_env $56
	snd_jsub2 Song14_A0F9
	snd_duty25_env $57
	snd_jsub2 Song14_A0F9
	snd_duty50_env $58
	snd_loop_2
	dnote 17	; C_5, 8
	note A#4, 16
	dnote 84	; C_5, 16
	dnote 55	; A#4, 8
	dnote 84	; C_5, 16
	dnote 71	; D#5, 8
	dnote 84	; C_5, 16
	note D#5, 16
	snd_length_8
	note C_5
	note D#5
	note C_5
	note G#5
	note F_5
	note D#5
	note F_5
	note G#5
	note F_5
	note D#5
	note F_5
	snd_length_off
	note G#5, 16
	note C_6, 16
	note A#5, 16
	note G#5, 16
	snd_loop_end
	rest 128
	snd_jump_back Song14_A002

Song14_A081:
	dnote 93	; G#4, 8
	dnote 72	; D#4, 8
	dnote 48	; F#4, 8
	dnote 93	; G#4, 8
	dnote 29	; B_4, 8
	dnote 55	; A#4, 8
	dnote 93	; G#4, 8
	dnote 55	; A#4, 8
	rest 64
	dnote 54	; C#5, 8
	dnote 29	; B_4, 8
	dnote 54	; C#5, 8
	dnote 71	; D#5, 8
	dnote 26	; E_5, 8
	dnote 71	; D#5, 8
	dnote 54	; C#5, 8
	dnote 71	; D#5, 8
	snd_jret2

Song14_A094:
	rest 24
	dnote 71	; D#5, 8
	dnote 54	; C#5, 8
	dnote 29	; B_4, 8
	note A#4, 16
	snd_jret2

Song14_A09C:
	rest 24
	dnote 71	; D#5, 8
	note G_5, 8
	note G#5, 8
	note A#5, 16
	snd_jret2

Song14_A0A6:
	snd_duty25_env $68
	dnote 93	; G#4, 8
	dnote 22	; A#4, 4
	snd_env_38
	note G#4, 4
	snd_env_68
	dnote 59	; B_4, 4
	snd_env_38
	dnote 22	; A#4, 4
	snd_env_68
	note B_4, 10
	rest 2
	snd_env_38
	dnote 59	; B_4, 4
	snd_env_68
	dnote 54	; C#5, 8
	dnote 71	; D#5, 8
	snd_env_38
	dnote 50	; C#5, 4
	note D#5, 4
	snd_env_68
	dnote 55	; A#4, 8
	rest 56
	snd_env_68
	note C#5, 12
	snd_env_38
	note C#5, 12
	snd_env_68
	dnote 54	; C#5, 8
	snd_length_4
	note G#4
	snd_env_38
	note C#5
	snd_env_68
	note F#4
	snd_env_38
	note G#4
	snd_env_68
	snd_length_off
	dnote 19	; F_4, 8
	snd_env_38
	note F#4, 4
	dnote 3	; F_4, 4
	snd_env_68
	note D#4, 12
	snd_env_38
	note D#4, 12
	snd_duty12_env $65
	snd_length_4
	note D#4
	rest
	note G_4
	snd_env $35
	note D#4
	snd_env $65
	note G#4
	snd_env $35
	note G_4
	snd_env $65
	snd_length_off
	dnote 55	; A#4, 8
	snd_env $35
	note G#4, 4
	dnote 22	; A#4, 4
	snd_jret2

Song14_A0F9:
	note G#5, 24
	note F_5, 24
	note D#5, 16
	note C_5, 48
	rest 16
	dnote 17	; C_5, 8
	dnote 55	; A#4, 8
	dnote 93	; G#4, 8
	note F_4, 24
	note G#4, 16
	note F_4, 24
	note D#4, 24
	note F_4, 16
	snd_jret2

Song14_Ch2:
	snd_transpose_12
	snd_call_1 Song14_A15A

Song14_A115:
	rest 133
	snd_transpose_0
	rest 64
	snd_duty12_env $47
	snd_vibrato_delay 2, 1, 3, 4
	snd_jsub2 Song14_A094
	rest 192
	snd_jsub2 Song14_A09C
	rest 192
	snd_vibrato_off
	rest 192
	snd_transpose_12
	rest 123
	snd_call_4 Song14_A15A
	snd_vibrato_delay 2, 1, 3, 8
	snd_transpose_0
	rest 5
	snd_duty50_env $48
	snd_jsub Song14_A175
	note A#4, 11
	rest 5
	snd_jsub Song14_A175
	snd_transpose_12
	note A#3, 11
	snd_vibrato_off
	snd_call 5, Song14_A15A
	snd_jump_back Song14_A115

Song14_A152:
	note D#3
	rest
	note D#3
	note G#3
	note D#3
	rest
	note D#3
	snd_jret2

Song14_A15A:
	snd_duty50_env $43
	dnote 85	; G#3, 8
	snd_length_8
	snd_jsub2 Song14_A152
	snd_transpose 10
	dnote 85	; G#3, 8
	snd_jsub2 Song14_A152
	snd_transpose_12
	note G#3
	note C#3
	rest
	note C#3
	note G#3
	note C#3
	rest
	note C#3
	dnote 85	; G#3, 8
	snd_jsub2 Song14_A152
	snd_ret_length_off

Song14_A175:
	snd_length 16
	note G#4
	note D#4
	note C_4
	note D#4
	note D_4
	note F_4
	note A#4
	note G#4
	dnote 55	; A#4, 8
	dnote 17	; C_5, 8
	dnote 55	; A#4, 8
	dnote 17	; C_5, 8
	dnote 54	; C#5, 8
	dnote 17	; C_5, 8
	note A#4
	snd_length_off
	dnote 71	; D#5, 8
	dnote 54	; C#5, 8
	dnote 17	; C_5, 8
	dnote 54	; C#5, 8
	dnote 84	; C_5, 16
	snd_jret

Song14_Ch3:
	snd_duty_env40 $E8
	snd_wave $20	; wave 2
	snd_vol_4
	snd_loop 15
	snd_jsub2 Song14_A1AA
	snd_transpose 2
	snd_jsub2 Song14_A1AA
	snd_transpose 5
	snd_jsub2 Song14_A1AA
	snd_transpose 7
	snd_jsub2 Song14_A1AA
	snd_transpose_0
	snd_loop_end
	snd_jump_back Song14_Ch3

Song14_A1AA:
	note G#3, 6
	rest 2
	snd_length_4
	note G#2
	rest
	note G#4
	rest
	note G#3
	rest
	note G#2
	rest
	note G#2
	rest
	note G#4
	rest
	note G#2
	rest
	snd_jret2_length_off

Song14_Ch4:
	snd_duty12_env $00
	snd_call_1 Song14_A1EF
	snd_loop_4
	snd_length_8
	snd_env $B1
	note NOISE_13
	snd_env $81
	note $C0
	snd_env_A1
	note NOISE_5
	snd_env $B1
	note NOISE_13
	snd_length_off
	snd_env $81
	note $C0, 16
	snd_env_A1
	dnote 83	; NOISE_5, 16
	snd_env $B1
	dnote 20	; NOISE_13, 8
	snd_env $81
	note $C0, 8
	snd_env_A1
	dnote 14	; NOISE_5, 8
	snd_env $B1
	note NOISE_13, 16
	dnote 20	; NOISE_13, 8
	snd_env_A1
	dnote 14	; NOISE_5, 8
	dnote 14	; NOISE_5, 8
	snd_loop_end
	snd_call 12, Song14_A1EF
	snd_jump_back Song14_Ch4

Song14_A1EF:
	snd_loop_3
	snd_env_A1
	dnote 83	; NOISE_5, 16
	snd_env $B1
	dnote 20	; NOISE_13, 8
	snd_env_A1
	dnote 83	; NOISE_5, 16
	snd_env $B1
	dnote 20	; NOISE_13, 8
	snd_env_A1
	dnote 83	; NOISE_5, 16
	snd_loop_end
	snd_env_A1
	dnote 83	; NOISE_5, 16
	snd_length_8
	snd_env $B1
	note NOISE_13
	snd_env_A1
	note NOISE_5
	snd_env $B1
	note NOISE_13
	snd_env_A1
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_ret_length_off
ENDL
