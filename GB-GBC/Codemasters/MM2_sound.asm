; Micro Machines 2: Turbo Tournament (U) - sound driver and data, ROM bank 12 ($30000)
; Rebuilds byte-identical to $4F54-$7EF9 of the bank (see MicroMachines_SoundDriver.md).

INCLUDE "mm_sound.inc"
INCLUDE "mm2_ram.inc"

SECTION "Sound", ROMX[$4F54], BANK[12]

SoundOff:
	xor a
	ldh [rNR30],a
	ldh [rNR52],a
	ret

MusSfx1Start:
	ld a,$01
	ld [wCh2Sfx],a
	ld hl,MusSfx1Notes
	ld a,l
	ld [wCh2SfxNotes],a
	ld a,h
	ld [wCh2SfxNotes+1],a
	ld hl,MusSfx1Vols
	ld a,l
	ld [wCh2SfxVols],a
	ld a,h
	ld [wCh2SfxVols+1],a
	ret

MusSfx2Start:
	ld a,$01
	ld [wCh2Sfx],a
	ld hl,MusSfx2Notes
	ld a,l
	ld [wCh2SfxNotes],a
	ld a,h
	ld [wCh2SfxNotes+1],a
	ld hl,MusSfx2Vols
	ld a,l
	ld [wCh2SfxVols],a
	ld a,h
	ld [wCh2SfxVols+1],a
	ret

MusStart:
	or a
	jr nz,.l4F97
	ld a,$04	; song 0 -> 4
.l4F97:
	dec a
	push af
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblTranspose
	add hl,bc
	ld a,[hl]	; transposes
	inc hl
	ld [wCh1Transpose],a
	add a,[hl]
	ld [wCh2Transpose],a
	pop af
	add a,a
	add a,a
	add a,a
	ld c,a
	ld hl,TblSong	; TblSong: 8 bytes per song
	add hl,bc
	ld a,[hli]
	ld d,[hl]
	inc hl
	ld e,a
	xor a
	ld [wMusKill],a
	ld a,$06
	ld [wSpeedTimer],a
	ld [wSpeed],a
	ld a,e
	ld [wOrderPtr],a
	ld [wOrderStart],a
	ld a,d
	ld [wOrderPtr+1],a
	ld [wOrderStart+1],a
	ld a,$01
	ld [wRowTimer],a
	ld a,[hli]
	ld [wPatTable],a
	ld a,[hli]
	ld [wPatTable+1],a
	ld a,[hli]
	ld [wPatBase],a
	ld a,[hli]
	ld [wPatBase+1],a
	ld a,[hli]
	ld [wInstTable],a
	ld a,[hli]
	ld [wInstTable+1],a
	xor a
	ldh [rNR30],a
	ldh [rNR52],a
	ld hl,_AUD3WAVERAM
	xor a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld a,$FF
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	xor a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld a,$FF
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	nop	; four NOPs
	nop
	nop
	nop
	ld a,$80
	ldh [rNR52],a
	ld a,$FF
	ldh [rNR51],a
	ld a,$FF
	ldh [rNR50],a
	ret

MusUpdate:
	ld a,[wMusKill]
	bit 7,a	; never taken (wMusKill is never set)
	jp nz,SoundOff
	ld a,[wSpeedTimer]
	dec a
	jp nz,.frame
	ld a,[wRowTimer]
	dec a
	jr nz,.row
.order:
	ld a,[wOrderPtr]
	ld l,a
	ld a,[wOrderPtr+1]
	ld h,a
	inc hl
	ld a,l
	ld [wOrderPtr],a
	ld a,h
	ld [wOrderPtr+1],a
	dec hl
	ld a,[hl]
	cp $FE	; stop
	jr nz,.l5052
	ld a,l
	ld [wOrderPtr],a
	ld a,h
	ld [wOrderPtr+1],a
	ret
.l5052:
	cp $FF	; loop
	jp nz,.l5065
	ld a,[wOrderStart]
	ld [wOrderPtr],a
	ld a,[wOrderStart+1]
	ld [wOrderPtr+1],a
	jr .order
.l5065:
	push af
	rra	; top 3 bits
	rra
	rra
	rra
	rra
	and $07
	jr z,.l5075
	ld [wOrderBits],a
	ld [wCh2SlideMul],a
.l5075:
	pop af
	and $1F	; pattern number
	push af
	ld a,[wPatTable]
	ld l,a
	ld a,[wPatTable+1]
	ld h,a
	pop af
	add a,a
	ld c,a
	ld b,$00
	add hl,bc
	ld a,[hli]
	ld c,a
	ld a,[hli]
	ld b,a
	push af
	ld a,[wPatBase]
	ld l,a
	ld a,[wPatBase+1]
	ld h,a
	pop af
	add hl,bc
	ld a,l
	ld [wPatternPtr],a
	ld a,h
	ld [wPatternPtr+1],a
	ld a,$40	; 64 rows
.row:
	ld [wRowTimer],a
	ld a,[wPatternPtr]
	ld l,a
	ld a,[wPatternPtr+1]
	ld h,a
	ld de,wCh1Env
	ld bc,wCh1Vol
	call MusReadPulse
	ld de,wCh2Env
	ld bc,wCh2Vol
	call MusReadPulse
	ld de,wCh3InstStart
	call MusReadCh3
	ld a,l
	ld [wPatternPtr],a
	ld a,h
	ld [wPatternPtr+1],a
	ld a,[wSpeedLock]	; always 0
	or a
	jr nz,.frame
	ld a,[wSpeed]
.frame:
	ld [wSpeedTimer],a
	ld de,wCh1Macro
	ld bc,wCh1Vol
	ld a,[wCh1Retrig]
	call MusPulseFrame
	ld de,wCh2Macro
	ld bc,wCh2Vol
	ld a,[wCh2Retrig]
	call MusPulseFrame
	ld bc,wCh1SlideAcc
	ld a,[bc]
	ld l,a
	inc bc
	ld a,[bc]
	ld h,a
	dec bc
	ld a,[wCh1Retrig]
	or a
	ld a,[wCh1Slide]
	jr z,.l5110
	xor a
	ld [wCh1SlideAcc],a
	ld [wCh1SlideAcc+1],a
	ld l,a
	ld h,a
	ld a,[wCh1Slide]
	or a
	jr z,.l511F
.l5110:
	cp $80
	ld d,$00
	jr c,.l5118
	ld d,$FF
.l5118:
	ld e,a
	add hl,de
	ld a,l
	ld [bc],a
	inc bc
	ld a,h
	ld [bc],a
.l511F:
	ld a,[wCh1Freq]
	ld c,a
	ld a,[wCh1Freq+1]
	ld b,a
	add hl,bc
	ld a,l
	ld [wCh1Freq],a
	ld a,h
	ld [wCh1Freq+1],a
	ld bc,wCh2SlideAcc
	ld a,[bc]
	ld l,a
	inc bc
	ld a,[bc]
	ld h,a
	dec bc
	ld a,[wCh2Retrig]
	or a
	ld a,[wCh2Slide]
	jr z,.l5151
	xor a
	ld [wCh2SlideAcc],a
	ld [wCh2SlideAcc+1],a
	ld l,a
	ld h,a
	ld a,[wCh2Slide]
	or a
	jr z,.l5166
.l5151:
	cp $80
	ld d,$00
	jr c,.l5159
	ld d,$FF
.l5159:
	ld e,a
	ld a,[wCh2SlideMul]	; ch2 only: slide x wCh2SlideMul
.l515D:
	add hl,de
	dec a
	jr nz,.l515D
	ld a,l
	ld [bc],a
	inc bc
	ld a,h
	ld [bc],a
.l5166:
	ld a,[wCh2Freq]
	ld c,a
	ld a,[wCh2Freq+1]
	ld b,a
	add hl,bc
	ld a,l
	ld [wCh2Freq],a
	ld a,h
	ld [wCh2Freq+1],a
	ld bc,wCh1Duty
	ld de,wCh1Sfx
	ld hl,wCh1Env
	ld a,[hli]
	ld [wSaveEnv1],a
	ld a,[hl]
	ld [wSaveDuty1],a
	ld a,[de]
	or a
	call nz,MusSfxFrame
	ld bc,wCh2Duty
	ld de,wCh2Sfx
	ld hl,wCh2Env
	ld a,[hli]
	ld [wSaveEnv2],a
	ld a,[hl]
	ld [wSaveDuty2],a
	ld a,[de]
	or a
	call nz,MusSfxFrame
	ld de,wCh1Duty
	ld hl,rNR11
	ld bc,wCh1Retrig
	ld a,[wCh1Slide]
	ld [wTmpVol],a
	ld a,[wCh1Sfx]
	ld [wTmpSfx],a
	ld a,[wCh1MacroMode]
	call MusPulseWrite
	ld de,wCh2Duty
	ld hl,rNR21
	ld bc,wCh2Retrig
	ld a,[wCh2Slide]
	ld [wTmpVol],a
	ld a,[wCh2Sfx]
	ld [wTmpSfx],a
	ld a,[wCh2MacroMode]
	call MusPulseWrite
	call MusCh3Frame
	ld hl,wCh1Env
	ld a,[wSaveEnv1]
	ld [hli],a
	ld a,[wSaveDuty1]
	ld [hl],a
	ld hl,wCh2Env
	ld a,[wSaveEnv2]
	ld [hli],a
	ld a,[wSaveDuty2]
	ld [hl],a
	ret

MusSfxFrame:
	xor a
	ld [wTmpByte],a
	inc de
	ld a,[de]
	inc de
	ld l,a
	ld a,[de]
	ld h,a
	ld a,[hl]
	cp $FF
	jr nz,.l520C
.l5202:
	xor a
	dec de
	dec de
	ld [de],a
	dec bc
	ld [bc],a
	xor a
	ldh [rNR42],a
	ret
.l520C:
	bit 7,a	; noise
	jp nz,.noise
	bit 6,a	; duty
	jp nz,.duty
.note:
	dec de
	dec de
	dec de
	ld a,[de]
	inc de
	inc de
	inc de
	ld [bc],a
	ld a,[hli]
	cp $FF
	jr z,.l5202
	push hl
	push bc
	ld [wTmpNote],a
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	pop bc
	dec bc
	dec bc
	dec bc
	dec bc
	ld a,[hli]
	ld [bc],a
	ld a,[hl]
	or $80
	and $BF
	inc bc
	ld [bc],a
	inc bc
	inc bc
	pop hl
	dec de
	ld a,l
	ld [de],a
	inc de
	ld a,h
	ld [de],a
	inc de
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	ld a,[hli]
	push af
	ld a,h
	ld [de],a
	dec de
	ld a,l
	ld [de],a
	pop af
	swap a	; volume << 4 (no master-volume cap)
	ld h,a
	ld a,[wTmpNote]
	or a
	jr z,.l525F
	ld a,h
.l525F:
	ld [bc],a
	ld a,[wTmpByte]
	or a
	jr z,.l526B
	ld a,$80
	ldh [rNR44],a
	ld a,h
.l526B:
	ldh [rNR42],a
	ld hl,$0007
	add hl,bc
	ld [hl],$01
	ret
.duty:
	swap a
	rla
	rla
	and $C0
	dec de
	dec de
	dec de
	ld [de],a
	inc de
	inc de
	inc de
	inc hl
	jp .note
.noise:
	and $3F
	ld [wTmpByte],a
	push bc
	push hl
	ld c,a
	ld b,$00
	ld hl,TblNoise
	add hl,bc
	ld a,[hl]
	ldh [rNR43],a
	pop hl
	pop bc
	inc hl
	jp .note

MusPulseFrame:
	ld [wTmpRetrig],a
	ld a,[bc]
	ld [wTmpVol],a
	inc bc
	ld a,[bc]
	ld l,a
	inc bc
	ld a,[bc]
	or a
	jr z,.l52AC
	add a,l
.l52AC:
	ld [wTmpByte],a
	ld a,[wTmpRetrig]
	or a
	jr z,.l52B9
	inc de
	inc de
	jr .l52CB
.l52B9:
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	inc de
	ld a,[hl]
	cp $81
	jr nz,.l52C7
	dec hl
	dec hl
	ld a,[hl]
.l52C7:
	cp $80
	jr nz,.l52D2
.l52CB:
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	dec de
	ld a,[hl]
.l52D2:
	dec de
	dec de
	ld [wTmpNote],a
	inc hl
	ld a,[hl]
	ld [wTmpMacroVol],a
	inc hl
	ld a,l
	ld [de],a
	inc de
	ld a,h
	ld [de],a
	inc de
	inc de
	inc de
	ld a,[wTmpNote]
	ld l,a
	ld a,[wTmpByte]
	ld h,a
	ld a,[de]
	cp $01
	ld a,h
	jr nz,.l52F4
	add a,l
.l52F4:
	push bc
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld a,[de]
	cp $02
	ld a,[wTmpNote]
	jr nz,.l530C
	ld c,a
	ld b,$00
	add hl,bc
.l530C:
	pop bc
	inc bc
	ld a,l
	ld [bc],a
	inc bc
	ld a,h
	ld [bc],a
	ld a,[de]
	or a
	ret z
	inc bc
	inc bc
	ld a,[wTmpMacroVol]
	and $0F
	ld e,a
	ld a,[wTmpVol]
	cp e
	jr c,.l5325
	ld a,e
.l5325:
	ld e,a
	ld a,[wMasterVol]
	cp e
	jr nc,.l532D
	ld e,a
.l532D:
	swap e
	ld a,[bc]
	and $0F
	or e
	ld [bc],a
	ret

MusPulseWrite:
	or a
	jr nz,.l5347
	ld a,[wTmpSfx]
	or a
	jr nz,.l5347
	ld a,[wTmpVol]
	or a
	jr nz,.l5347
	ld a,[bc]
	or a
	ret z
.l5347:
	xor a
	ldh [rNR10],a
	ld [bc],a
	ld a,[de]
	ld [hli],a
	dec de
	ld a,[de]
	ld [hli],a
	dec de
	dec de
	dec de
	ld a,[de]
	ld c,a
	inc de
	ld a,[de]
	ld b,a
	push hl
	ld hl,$0800
	ld a,l
	sub c
	ld c,a
	jr nc,.l5362
	dec h
.l5362:
	ld a,h
	sub b
	ld b,a
	pop hl
	ld a,c
	ld [hli],a
	ld a,b
	and $07
	set 7,a
	res 6,a
	ld [hli],a
	ret

MusReadCh3:
	ld a,[hl]
	cp $80
	jr c,Ch3CmdWave.note
	inc hl
	ld bc,MusReadCh3
	push bc
	push hl
	and $07
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblCh3Cmd
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl

TblCh3Cmd:
	dw Ch3CmdWave
	dw CmdSpeed
	dw CmdNone
	dw CmdBreak
	dw CmdJump
	dw CmdNone
	dw CmdNone
	dw CmdNone

Ch3CmdWave:
	pop hl
	ld a,[hl]
	and $0F
	push de
	push hl
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblWaveInst
	add hl,bc
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hl]
	ld [de],a
	inc de
	dec hl
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hl]
	ld [de],a
	pop hl
	pop de
	inc hl
	ret
.note:
	inc hl
	or a
	ret z
	ld a,[wCh3InstStart]
	ld [wCh3InstPtr],a
	ld a,[wCh3InstStart+1]
	ld [wCh3InstPtr+1],a
	ret

MusCh3Frame:
	ld a,[wCh3InstPtr]
	ld l,a
	ld a,[wCh3InstPtr+1]
	ld h,a
	or l
	ret z
	ld a,[hl]
	cp $FF
	jr nz,.l53E3
	xor a
	ldh [rNR30],a
	ldh [rNR42],a
	ld [wCh3InstPtr],a
	ld [wCh3InstPtr+1],a
	ret
.l53E3:
	bit 7,a
	jr z,.l5411
	ld a,[wCh3NoNoise]
	or a
	jr z,.l53F1
	inc hl
	inc hl
	jr .l5411
.l53F1:
	push hl
	and $3F
	ld c,a
	ld b,$00
	ld hl,TblNoise
	add hl,bc
	ld a,[hl]
	ldh [rNR43],a
	pop hl
	inc hl
	ld a,[hli]
	ld c,a
	ld a,[wMasterVol]
	cp c
	jr c,.l5409
	ld a,c
.l5409:
	swap a
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
.l5411:
	ld a,[hl]
	push hl
	and $3F
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	ld a,[hl]
	cpl
	ld c,a
	inc hl
	ld b,[hl]
	cpl
	ld b,a
	ld hl,$0800
	add hl,bc
	ld c,l
	ld b,h
	pop hl
	inc hl
	ld a,[hl]
	ld e,a
	ld a,[wMasterVol]
	cp $04
	jr nc,.l543B
	xor a	; master volume < 4: ch3 off
	ldh [rNR32],a
	jp .l5451
.l543B:
	cpl
	and $0F
	rra
	rra
	and $03
	inc a
	cp e
	jr nc,.l5447
	ld a,e
.l5447:
	inc hl	; skipped on the path above
	rrca
	rrca
	rrca
	and $60
	ldh [rNR32],a
	ld a,$80
.l5451:
	ldh [rNR30],a
	ld a,c
	ldh [rNR33],a
	ld a,b
	and $3F
	or $80
	ldh [rNR34],a
	ld a,l
	ld [wCh3InstPtr],a
	ld a,h
	ld [wCh3InstPtr+1],a
	ret

MusReadPulse:
	dec de
	xor a
	ld [de],a
	dec a
	ld [wTmpVol],a
	inc de
.l546E:
	ld a,[hl]
	cp $80
	jp c,PulseNote
	push bc
	ld bc,.next
	inc hl
	push bc
	push hl
	and $07
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblPulseCmd
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl
.next:
	pop bc
	jp .l546E

TblPulseCmd:
	dw CmdInst
	dw CmdSpeed
	dw CmdVol
	dw CmdBreak
	dw CmdJump
	dw CmdSlideUp
	dw CmdSlideDown
	dw CmdNone

CmdSpeed:
	pop hl
	ld c,[hl]
	inc c
	inc hl
	ld a,[wSpeedLock]
	or a
	ld a,c
	jr nz,.l54AB
	ld [wSpeedTimer],a
.l54AB:
	ld [wSpeed],a
	ret

CmdVol:
	pop hl
	ld a,[hl]
	and $0F
	ld [wTmpVol],a
	inc hl
	ret

CmdBreak:
	pop hl
	inc hl
	ld a,$01
	ld [wRowTimer],a
	ret

CmdJump:
	pop hl
	ld a,[hl]
	push hl
	ld c,a
	ld b,$00
	ld a,[wOrderStart]
	ld l,a
	ld a,[wOrderStart+1]
	ld h,a
	add hl,bc
	ld a,l
	ld [wOrderPtr],a
	ld a,h
	ld [wOrderPtr+1],a
	jr CmdBreak

CmdSlideDown:
	pop hl
	ld a,[hli]
	and $3F
	dec de
	ld [de],a
	inc de
	ret

CmdSlideUp:
	pop hl
	ld a,[hli]
	and $3F
	cpl
	inc a
	dec de
	ld [de],a
	inc de
	ret

CmdInst:
	pop hl
	push hl
	push de
	ld a,[hl]
	add a,a
	ld c,a
	ld b,$00
	push af
	ld a,[wInstTable]
	ld l,a
	ld a,[wInstTable+1]
	ld h,a
	pop af
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld a,[hli]
	ld b,a
	swap a
	and $0F
	ld c,a
	ld a,[wMasterVol]
	cp c
	ld c,a
	ld a,b
	jr nc,.l551A
	ld a,c
	and $0F
	swap a
	ld c,a
	ld a,b
	and $0F
	or c
.l551A:
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld c,a
	ld a,[hli]
	ld [de],a
	ld b,a
	inc de
	ld a,c
	ld [de],a
	inc de
	ld a,b
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	pop de
	pop hl
	inc hl
	ret

PulseNote:
	push hl
	and $7F
	ld h,a
	ld a,[wTmpVol]
	cp $FF
	jr z,.l554D
	ld [bc],a
	ld hl,$0006
	add hl,de
	ld a,[hl]
	or a
	jr .l5555	; always jumps: the MM1 path below is dead
	ld hl,$000B	; unreachable
	add hl,de
	jr .l5560
.l554D:
	ld a,[wMasterVol]
	ld [bc],a
	ld a,h
	or a
	jr z,CmdNone
.l5555:
	dec de
	dec de
	dec de
	dec de
	ld [de],a
	ld hl,$000B
	add hl,de
	ld [hl],$01
.l5560:
	ld a,[bc]
	ld bc,$FFF9
	add hl,bc
	ld c,a
	ld a,[hl]
	and $0F
	swap a
	or c
	swap a
	ld [hl],a

CmdNone:
	pop hl
	inc hl
	ret

SoundOff2:
	xor a
	ldh [rNR52],a
	ret

; ch3 instruments (WAVE n)
TblWaveInst:
	dw WaveInst_5843	; 0
	dw WaveInst_5843	; 1
	dw WaveInst_584E	; 2
	dw WaveInst_5843	; 3
	dw WaveInst_5843	; 4
	dw WaveInst_5843	; 5
	dw WaveInst_5867	; 6
	dw WaveInst_5867	; 7
	dw WaveInst_5867	; 8
	dw WaveInst_5867	; 9
	dw WaveInst_5867	; 10
	dw WaveInst_5867	; 11
	dw WaveInst_5867	; 12
	dw WaveInst_5867	; 13
	dw WaveInst_5867	; 14
	dw WaveInst_5867	; 15

; "frequency values": the driver writes $0800 - value as the period (as MM1).
TblFreq:
	dw $07D2	;  0 C_2
	dw $0762	;  1 Cs2
	dw $06F8	;  2 D_2
	dw $0694	;  3 Ds2
	dw $0635	;  4 E_2
	dw $05DC	;  5 F_2
	dw $0588	;  6 Fs2
	dw $0538	;  7 G_2
	dw $04ED	;  8 Gs2
	dw $04A6	;  9 A_2
	dw $0464	; 10 As2
	dw $0425	; 11 B_2
	dw $03E9	; 12 C_3
	dw $03B1	; 13 Cs3
	dw $037C	; 14 D_3
	dw $034A	; 15 Ds3
	dw $031A	; 16 E_3
	dw $02EE	; 17 F_3
	dw $02C4	; 18 Fs3
	dw $029C	; 19 G_3
	dw $0276	; 20 Gs3
	dw $0253	; 21 A_3
	dw $0232	; 22 As3
	dw $0208	; 23 B_3
	dw $01F4	; 24 C_4
	dw $01D8	; 25 Cs4
	dw $01BE	; 26 D_4
	dw $01A5	; 27 Ds4
	dw $018D	; 28 E_4
	dw $0177	; 29 F_4
	dw $0162	; 30 Fs4
	dw $014E	; 31 G_4
	dw $013B	; 32 Gs4
	dw $0129	; 33 A_4
	dw $0119	; 34 As4
	dw $0109	; 35 B_4
	dw $00FA	; 36 C_5
	dw $00EC	; 37 Cs5
	dw $00DF	; 38 D_5
	dw $00D2	; 39 Ds5
	dw $00C6	; 40 E_5
	dw $00BB	; 41 F_5
	dw $00B1	; 42 Fs5
	dw $00A7	; 43 G_5
	dw $009D	; 44 Gs5
	dw $0094	; 45 A_5
	dw $008C	; 46 As5
	dw $0084	; 47 B_5
	dw $007D	; 48 C_6
	dw $0076	; 49 Cs6
	dw $006F	; 50 D_6
	dw $0069	; 51 Ds6
	dw $0063	; 52 E_6
	dw $005D	; 53 F_6
	dw $0058	; 54 Fs6
	dw $0053	; 55 G_6
	dw $004E	; 56 Gs6
	dw $004A	; 57 A_6
	dw $0046	; 58 As6
	dw $0042	; 59 B_6
	dw $003E	; 60 C_7
	dw $003B	; 61 Cs7
	dw $0037	; 62 D_7
	dw $0034	; 63 Ds7
	dw $0031	; 64 E_7
	dw $002E	; 65 F_7
	dw $002C	; 66 Fs7
	dw $0029	; 67 G_7
	dw $0027	; 68 Gs7
	dw $0025	; 69 A_7
	dw $0023	; 70 As7
	dw $0021	; 71 B_7
	dw $001F	; 72 C_8
	dw $001D	; 73 Cs8
	dw $001B	; 74 D_8
	dw $001A	; 75 Ds8
	dw $0018	; 76 E_8
	dw $0017	; 77 F_8
	dw $0016	; 78 Fs8
	dw $0014	; 79 G_8
	dw $0013	; 80 Gs8
	dw $0012	; 81 A_8
	dw $0011	; 82 As8
	dw $0010	; 83 B_8

; NR43 values for noise numbers 0-59
TblNoise:
	db $00,$01,$02,$03,$04,$05,$06,$07,$14,$15,$16,$17
	db $24,$25,$26,$27,$34,$35,$36,$37,$44,$45,$46,$47
	db $54,$55,$56,$57,$64,$65,$66,$67,$74,$75,$76,$77
	db $84,$85,$86,$87,$94,$95,$96,$97,$A4,$A5,$A6,$A7
	db $B4,$B5,$B6,$B7,$C4,$C5,$C6,$C7,$D4,$D5,$D6,$D7

; per song: ch1 transpose, ch2 transpose relative to ch1
TblTranspose:
	db $00, $0C	; song 1: ch1 +0, ch2 +12
	db $FC, $0C	; song 2: ch1 -4, ch2 +8
	db $FE, $0C	; song 3: ch1 -2, ch2 +10
	db $04, $0C	; song 4: ch1 +4, ch2 +16
	db $00, $0C	; song 5: ch1 +0, ch2 +12
	db $00, $0C	; song 6: ch1 +0, ch2 +12
	db $00, $00	; song 7: ch1 +0, ch2 +0

; instrument tables (one per song; several songs share one)
InstTable_5688:	; songs 1, 6
	dw Inst_5704	; 0
	dw Inst_570A	; 1
	dw Inst_5704	; 2
	dw Inst_5746	; 3
	dw Inst_571C	; 4
	dw Inst_5704	; 5
	dw Inst_5728	; 6
	dw Inst_5722	; 7
	dw Inst_5734	; 8
	dw Inst_5710	; 9
	dw Inst_572E	; 10
	dw Inst_573A	; 11
	dw Inst_5740	; 12
	dw Inst_5704	; 13
InstTable_56A4:	; songs 3, 4, 5
	dw Inst_5704	; 0
	dw Inst_5710	; 1
	dw Inst_5704	; 2
	dw Inst_570A	; 3
	dw Inst_571C	; 4
	dw Inst_5704	; 5
	dw Inst_5704	; 6
	dw Inst_5704	; 7
	dw Inst_5704	; 8
	dw Inst_5704	; 9
	dw Inst_5704	; 10
	dw Inst_5704	; 11
	dw Inst_5704	; 12
	dw Inst_5704	; 13
	dw Inst_5704	; 14
	dw Inst_5704	; 15
InstTable_56C4:	; songs 7
	dw Inst_5704	; 0
	dw Inst_5710	; 1
	dw Inst_5704	; 2
	dw Inst_574C	; 3
	dw Inst_571C	; 4
	dw Inst_5704	; 5
	dw Inst_5704	; 6
	dw Inst_5704	; 7
	dw Inst_5704	; 8
	dw Inst_5704	; 9
	dw Inst_5704	; 10
	dw Inst_5704	; 11
	dw Inst_5704	; 12
	dw Inst_5704	; 13
	dw Inst_5704	; 14
	dw Inst_5704	; 15
InstTable_56E4:	; songs 2
	dw Inst_5704	; 0
	dw Inst_5710	; 1
	dw Inst_5704	; 2
	dw Inst_5716	; 3
	dw Inst_571C	; 4
	dw Inst_5704	; 5
	dw Inst_5704	; 6
	dw Inst_5704	; 7
	dw Inst_5704	; 8
	dw Inst_5704	; 9
	dw Inst_5704	; 10
	dw Inst_5704	; 11
	dw Inst_5704	; 12
	dw Inst_5704	; 13
	dw Inst_5704	; 14
	dw Inst_5704	; 15


Inst_5704:	INSTRUMENT $00, $00, Macro_5752, 0, $00
Inst_570A:	INSTRUMENT $F0, $C0, Macro_575A, 1, $64
Inst_5710:	INSTRUMENT $F0, $40, Macro_5755, 0, $64
Inst_5716:	INSTRUMENT $F0, $40, Macro_57A7, 1, $00
Inst_571C:	INSTRUMENT $F3, $40, Macro_5755, 0, $00
Inst_5722:	INSTRUMENT $F0, $C0, Macro_5781, 1, $64
Inst_5728:	INSTRUMENT $F0, $C0, Macro_5794, 1, $64
Inst_572E:	INSTRUMENT $F0, $C0, Macro_57A7, 1, $64
Inst_5734:	INSTRUMENT $F0, $C0, Macro_57BA, 1, $64
Inst_573A:	INSTRUMENT $F0, $C0, Macro_57CD, 1, $64
Inst_5740:	INSTRUMENT $F0, $C0, Macro_57E0, 1, $64
Inst_5746:	INSTRUMENT $F0, $C0, Macro_5781, 1, $64
Inst_574C:	INSTRUMENT $F0, $C0, Macro_57A7, 1, $64

; instrument macros: (offset, volume) per frame
Macro_5752:
	MSTEP 0, 0
	MHOLD
Macro_5755:
	MSTEP 0, 15
	MSTEP 0, 0
	MLOOP
Macro_575A:
	MSTEP 0, 15
	MSTEP 0, 15
	MSTEP 0, 14
	MSTEP 0, 14
	MSTEP 0, 13
	MSTEP 0, 13
	MSTEP 0, 12
	MSTEP 0, 12
	MSTEP 0, 11
	MSTEP 0, 12
	MSTEP 0, 10
	MSTEP 0, 10
	MSTEP 0, 9
	MSTEP 0, 8
	MSTEP 0, 7
	MSTEP 0, 5
	MSTEP 0, 3
	MSTEP 0, 1
	MSTEP 0, 0
	MHOLD
Macro_5781:
	MSTEP 0, 15
	MSTEP 3, 15
	MSTEP 0, 14
	MSTEP 3, 14
	MSTEP 0, 13
	MSTEP 3, 13
	MSTEP 0, 12
	MSTEP 3, 12
	MSTEP 0, 0
	MHOLD
Macro_5794:
	MSTEP 0, 15
	MSTEP 4, 15
	MSTEP 0, 14
	MSTEP 4, 14
	MSTEP 0, 13
	MSTEP 4, 13
	MSTEP 0, 12
	MSTEP 4, 12
	MSTEP 0, 0
	MHOLD
Macro_57A7:
	MSTEP 0, 15
	MSTEP 5, 15
	MSTEP 0, 14
	MSTEP 5, 14
	MSTEP 0, 13
	MSTEP 5, 13
	MSTEP 0, 12
	MSTEP 5, 12
	MSTEP 0, 0
	MHOLD
Macro_57BA:
	MSTEP 0, 15
	MSTEP 7, 15
	MSTEP 0, 14
	MSTEP 7, 14
	MSTEP 0, 13
	MSTEP 7, 13
	MSTEP 0, 12
	MSTEP 7, 12
	MSTEP 0, 0
	MHOLD
Macro_57CD:
	MSTEP 0, 15
	MSTEP 8, 15
	MSTEP 0, 14
	MSTEP 8, 14
	MSTEP 0, 13
	MSTEP 8, 13
	MSTEP 0, 12
	MSTEP 8, 12
	MSTEP 0, 0
	MHOLD
Macro_57E0:
	MSTEP 0, 15
	MSTEP 4, 15
	MSTEP 7, 14
	MSTEP 0, 14
	MSTEP 4, 13
	MSTEP 7, 13
	MSTEP 0, 12
	MSTEP 4, 12
	MSTEP 7, 10
	MSTEP 0, 0
	MHOLD

; unreferenced: MM1-style list of the two SFX stream pairs (no channel byte)
UnusedSfxTable:
	dw MusSfx1Notes, MusSfx1Vols, MusSfx2Notes, MusSfx2Vols

; music-mode SFX: started by MusSfx1Start / MusSfx2Start (always the ch2 slot)
MusSfx1Notes:
	SFX_DUTY 0
	SFX_NOTE C_7
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE D_6
	SFX_NOISE 60
	SFX_NOTE 0
	SFX_NOISE 50
	SFX_NOTE E_5
	SFX_NOISE 40
	SFX_NOTE Gs5
	SFX_NOISE 30
	SFX_NOTE C_6
	SFX_NOISE 20
	SFX_NOTE E_6
	SFX_NOISE 10
	SFX_NOTE Gs6
	SFX_NOISE 0
	SFX_NOTE C_7
	SFX_END
MusSfx1Vols:
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$00,$00
MusSfx2Notes:
	SFX_DUTY 0
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE E_5
	SFX_NOTE Fs4
	SFX_NOTE Gs3
	SFX_NOTE As2
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE E_5
	SFX_NOTE Fs4
	SFX_NOTE Gs3
	SFX_NOTE As2
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE E_5
	SFX_NOTE Fs4
	SFX_NOTE Gs3
	SFX_NOTE As2
	SFX_END
MusSfx2Vols:
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$00,$00

; ch3 instruments
WaveInst_5843:
	W_NOTE Ds2, 1
	W_NOTE F_2, 1
	W_NOTE As2, 1
	W_NOTE Ds3, 2
	W_NOTE Gs3, 3
	W_END
WaveInst_584E:
	W_NOISE 8, 14
	W_NOTE D_4, 1
	W_NOISE 6, 12
	W_NOTE E_4, 1
	W_NOISE 4, 10
	W_NOTE Fs4, 1
	W_NOISE 2, 8
	W_NOTE Gs4, 2
	W_NOISE 0, 0
	W_NOTE As4, 2
	W_NOISE 0, 0
	W_NOTE C_5, 3
	W_END
WaveInst_5867:
	W_NOISE 8, 14
	W_NOTE C_2, 0
	W_NOISE 6, 12
	W_NOTE C_2, 0
	W_NOISE 4, 10
	W_NOTE C_2, 0
	W_NOISE 2, 8
	W_NOTE C_2, 0
	W_NOISE 0, 0
	W_NOTE C_2, 0
	W_END

; order lists. JUMP n in a pattern continues at the song's order list + n.
Order1:
	ORDER 0, 3
	ORDER 1, 0
	ORDER 2, 0
	ORDER 3, 0
	ORDER 4, 0
	ORDER 5, 0
	ORDER 6, 0
	ORDER 7, 0
	ORDER 8, 0
	ORDER 9, 0
	ORDER 10, 0
	ORDER 11, 0
	ORDER 12, 0
	ORDER 20, 0
	ORDER 21, 0
	ORDER 13, 6
	ORDER 14, 0
	ORDER 13, 0
	ORDER 15, 0
	ORDER 16, 0
	ORDER 17, 0
	ORDER 18, 0
	ORDER 19, 0
	ORDER_LOOP
Order2:
	ORDER 0, 6
	ORDER 1, 0
	ORDER 2, 5
	ORDER 0, 6
	ORDER 3, 7
	ORDER 4, 6
	ORDER_LOOP
Order3:
	ORDER 0, 4
	ORDER_STOP
Order4:
	ORDER 0, 4
	ORDER 1, 0
	ORDER 0, 0
	ORDER 1, 0
	ORDER 2, 0
	ORDER 3, 0
	ORDER_LOOP
Order5:
	ORDER 0, 7
	ORDER_STOP
Order7:
	ORDER 0, 4
	ORDER_STOP
Order6:
	ORDER 0, 4
	ORDER_STOP

; songs: order list, pattern offset table, pattern data, instrument table
TblSong:
	dw Order1, Song1PatTable, Song1Patterns, InstTable_5688
	dw Order2, Song2PatTable, Song2Patterns, InstTable_56E4
	dw Order3, Song3PatTable, Song3Patterns, InstTable_56A4
	dw Order4, Song4PatTable, Song4Patterns, InstTable_56A4
	dw Order5, Song5PatTable, Song5Patterns, InstTable_56A4
	dw Order6, Song6PatTable, Song6Patterns, InstTable_5688
	dw Order7, Song7PatTable, Song7Patterns, InstTable_56C4

; ---------------- song 1 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song1Header:
	dw Song1PatTable - Song1Header, Song1Patterns - Song1Header
	db 0,1,2,3,4,5,6,7,8,9,10,11,12,20,21,13,14,13,15,16,17,18,19
Song1PatTable:
	dw Song1Pat_00 - Song1Patterns	; 0
	dw Song1Pat_01 - Song1Patterns	; 1
	dw Song1Pat_02 - Song1Patterns	; 2
	dw Song1Pat_03 - Song1Patterns	; 3
	dw Song1Pat_04 - Song1Patterns	; 4
	dw Song1Pat_05 - Song1Patterns	; 5
	dw Song1Pat_06 - Song1Patterns	; 6
	dw Song1Pat_07 - Song1Patterns	; 7
	dw Song1Pat_08 - Song1Patterns	; 8
	dw Song1Pat_09 - Song1Patterns	; 9
	dw Song1Pat_10 - Song1Patterns	; 10
	dw Song1Pat_11 - Song1Patterns	; 11
	dw Song1Pat_12 - Song1Patterns	; 12
	dw Song1Pat_13 - Song1Patterns	; 13
	dw Song1Pat_14 - Song1Patterns	; 14
	dw Song1Pat_15 - Song1Patterns	; 15
	dw Song1Pat_16 - Song1Patterns	; 16
	dw Song1Pat_17 - Song1Patterns	; 17
	dw Song1Pat_18 - Song1Patterns	; 18
	dw Song1Pat_19 - Song1Patterns	; 19
	dw Song1Pat_20 - Song1Patterns	; 20
	dw Song1Pat_21 - Song1Patterns	; 21
	dw Song1Pat_00 - Song1Patterns	; 22
Song1Patterns:
Song1Pat_00:	; pattern 0/22, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 9
	SLIDE_UP 1
	NOTE Gs3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	INST 9
	SLIDE_UP 1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	INST 9
	NOTE Gs3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE As2		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_01:	; pattern 1, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 9
	NOTE As2		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE As2		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 28
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE C_3		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE C_3		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs3		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Cs3		; ch1
	INST 9
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE D_3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE D_3		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_02:	; pattern 2, 48 rows
; row 00
	INST 4
	NOTE Ds3		; ch1
	INST 9
	SLIDE_UP 1
	NOTE Gs3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE Ds3		; ch1
	INST 9
	SLIDE_UP 1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Ds3		; ch1
	INST 9
	NOTE Gs3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE Ds3		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_03:	; pattern 3, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 9
	NOTE C_3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $38
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $28
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	VOL $18
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE D_3		; ch1
	VOL $08
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE D_3		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE E_3		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_04:	; pattern 4, 48 rows
; row 00
	INST 4
	NOTE F_3		; ch1
	INST 9
	SLIDE_UP 1
	NOTE Gs3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE Ds3		; ch1
	INST 3
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE Ds3		; ch1
	INST 9
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 2
	IGNORED $82, $20
	NOTE As4		; ch3
; row 36
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_05:	; pattern 5, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 9
	NOTE As2		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $38
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $28
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	VOL $18
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	VOL $08
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE As2		; ch1
	INST 1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE C_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE As2		; ch1
	NOTE Cs4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_06:	; pattern 6, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	INST 7
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_07:	; pattern 7, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	INST 8
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	INST 1
	NOTE As4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE C_3		; ch1
	NOTE As4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 33
	NOTE C_3		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs3		; ch1
	NOTE As4		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE D_3		; ch1
	NOTE As4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 45
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_08:	; pattern 8, 48 rows
; row 00
	INST 4
	NOTE Ds3		; ch1
	INST 10
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Ds3		; ch1
	INST 8
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE Ds3		; ch1
	INST 11
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	INST 1
	NOTE G_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE G_4		; ch2
	NOTE ___		; ch3
; row 27
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE G_4		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Ds3		; ch1
	NOTE G_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE G_4		; ch2
	NOTE ___		; ch3
; row 33
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE G_4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	INST 6
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Cs3		; ch1
	INST 10
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE Gs3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE Cs3		; ch1
	NOTE G_3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_09:	; pattern 9, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	INST 10
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	INST 8
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE D_3		; ch1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE D_3		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	INST 6
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	INST 8
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE E_3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_10:	; pattern 10, 48 rows
; row 00
	INST 4
	NOTE F_3		; ch1
	INST 1
	NOTE F_3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE F_3		; ch1
	INST 10
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE F_3		; ch1
	NOTE C_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE F_3		; ch1
	INST 1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_3		; ch1
	INST 10
	NOTE C_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE F_3		; ch1
	NOTE C_4		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE F_3		; ch1
	INST 1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE Ds3		; ch1
	INST 6
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE Ds3		; ch1
	INST 7
	NOTE D_4		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	NOTE C_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	INST 7
	NOTE A_3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Cs3		; ch1
	INST 6
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	INST 7
	NOTE C_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE Cs3		; ch1
	NOTE D_4		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_11:	; pattern 11, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_12:	; pattern 12, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 39
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_13:	; pattern 13, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	INST 9
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_14:	; pattern 14, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	INST 9
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE D_3		; ch2
	NOTE As4		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_15:	; pattern 15, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 9
	NOTE As2		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE F_2		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE G_2		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE As2		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE As2		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE F_2		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE As2		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 2
	IGNORED $82, $20
	NOTE As4		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_16:	; pattern 16, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	INST 9
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_17:	; pattern 17, 48 rows
; row 00
	INST 4
	NOTE Gs2		; ch1
	INST 8
	NOTE Gs3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE Gs2		; ch1
	INST 9
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE Gs2		; ch1
	NOTE D_3		; ch2
	NOTE As4		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Gs2		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE Gs2		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_18:	; pattern 18, 48 rows
; row 00
	INST 4
	NOTE G_2		; ch1
	INST 8
	NOTE G_3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE G_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE G_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE G_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE G_2		; ch1
	INST 9
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE G_2		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE G_2		; ch1
	VOL $20
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE G_2		; ch1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE G_2		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_19:	; pattern 19, 48 rows
; row 00
	INST 4
	NOTE F_2		; ch1
	INST 12
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE F_3		; ch1
	INST 1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE A_3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_20:	; pattern 20, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song1Pat_21:	; pattern 21, 48 rows
; row 00
	INST 4
	NOTE As2		; ch1
	INST 6
	NOTE As3		; ch2
	WAVE 5
	SPEED 4
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 2
	IGNORED $82, $20
	NOTE As4		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_2		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	PAT_BREAK 0
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

; ---------------- song 2 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song2Header:
	dw Song2PatTable - Song2Header, Song2Patterns - Song2Header
	db 0,1,2,0,3,4
Song2PatTable:
	dw Song2Pat_00 - Song2Patterns	; 0
	dw Song2Pat_01 - Song2Patterns	; 1
	dw Song2Pat_02 - Song2Patterns	; 2
	dw Song2Pat_03 - Song2Patterns	; 3
	dw Song2Pat_04 - Song2Patterns	; 4
	dw Song2Pat_00 - Song2Patterns	; 5
Song2Patterns:
Song2Pat_00:	; pattern 0/5, 64 rows
; row 00
	INST 4
	SPEED 4
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	INST 3
	NOTE F_3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE D_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE F_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE D_3		; ch1
	INST 1
	SLIDE_UP 1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE D_3		; ch1
	NOTE F_3		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	INST 3
	NOTE F_3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE D_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE F_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE D_3		; ch1
	INST 1
	SLIDE_UP 1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE D_3		; ch1
	NOTE As3		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song2Pat_01:	; pattern 1, 64 rows
; row 00
	INST 4
	SPEED 4
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	INST 3
	NOTE F_3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE D_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE F_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE D_3		; ch1
	INST 1
	SLIDE_UP 1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE D_3		; ch1
	NOTE F_3		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	INST 3
	NOTE F_3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE D_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE F_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE D_3		; ch1
	INST 1
	SLIDE_UP 1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE D_3		; ch1
	NOTE As3		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song2Pat_02:	; pattern 2, 64 rows
; row 00
	INST 4
	SPEED 4
	NOTE Ds3		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Ds3		; ch1
	INST 3
	NOTE As3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE G_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE G_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As3		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE As3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE G_3		; ch1
	INST 1
	SLIDE_UP 1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE G_3		; ch1
	NOTE As3		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE Ds3		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	INST 3
	NOTE As3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE G_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE G_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE As3		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE As3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE G_3		; ch1
	INST 1
	SLIDE_UP 1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE G_3		; ch1
	NOTE Ds4		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song2Pat_03:	; pattern 3, 64 rows
; row 00
	INST 4
	SPEED 4
	NOTE F_3		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE F_3		; ch1
	INST 3
	NOTE C_4		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE A_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE A_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE C_4		; ch1
	NOTE C_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE C_4		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE A_3		; ch1
	INST 1
	NOTE C_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE D_4		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE A_3		; ch1
	NOTE C_4		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE Ds3		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	INST 3
	NOTE As3		; ch2
	WAVE 2
	NOTE As3		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE G_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE G_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Ds3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE A_2		; ch1
	INST 1
	NOTE As3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE A_2		; ch1
	NOTE As3		; ch2
	WAVE 3
	NOTE As3		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song2Pat_04:	; pattern 4, 64 rows
; row 00
	INST 4
	SPEED 4
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	INST 3
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE D_3		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	IGNORED $82, $10
	NOTE As4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	IGNORED $82, $20
	NOTE As4		; ch3
; row 16
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE F_3		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE D_3		; ch1
	INST 1
	NOTE As3		; ch2
	NOTE Fs4		; ch3
; row 25
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE G_3		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE D_3		; ch1
	NOTE F_3		; ch2
	NOTE Ds4		; ch3
; row 29
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	NOTE As2		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	INST 1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	WAVE 2
	IGNORED $82, $10
	NOTE As4		; ch3
; row 47
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	IGNORED $82, $20
	NOTE As4		; ch3
; row 48
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 59
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 61
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3

; ---------------- song 3 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song3Header:
	dw Song3PatTable - Song3Header, Song3Patterns - Song3Header
	db 0,1
Song3PatTable:
	dw Song3Pat_00 - Song3Patterns	; 0
	dw Song3Pat_01 - Song3Patterns	; 1
Song3Patterns:
Song3Pat_00:	; pattern 0, 64 rows
; row 00
	INST 4
	SPEED 4
	NOTE F_3		; ch1
	INST 1
	NOTE A_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE F_3		; ch1
	NOTE A_3		; ch2
	WAVE 13
	NOTE As3		; ch3
; row 06
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE E_3		; ch1
	NOTE G_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 14
	NOTE As3		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE D_3		; ch1
	NOTE F_3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE D_3		; ch1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 22
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE C_3		; ch1
	NOTE E_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE C_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	IGNORED $82, $10
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	IGNORED $82, $20
	NOTE As4		; ch3
; row 32
	NOTE C_3		; ch1
	SLIDE_UP 1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE D_3		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE E_3		; ch1
	NOTE A_3		; ch2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	NOTE As4		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	VOL $00
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE F_2		; ch1
	NOTE F_3		; ch2
	NOTE As3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song3Pat_01:	; pattern 1, 50 rows
; row 00
	NOTE ___		; ch1
	INST 1
	SLIDE_UP 1
	NOTE G_3		; ch2
	NOTE ___		; ch3
; row 01
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	INST 4
	NOTE F_3		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	WAVE 15
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	SLIDE_DOWN 2
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	SLIDE_DOWN 2
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	SLIDE_DOWN 2
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	SLIDE_DOWN 2
	NOTE ___		; ch1
	SLIDE_DOWN 2
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	VOL $00
	NOTE ___		; ch1
	VOL $38
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	PAT_BREAK 0
	NOTE ___		; ch2
	NOTE ___		; ch3

; ---------------- song 4 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song4Header:
	dw Song4PatTable - Song4Header, Song4Patterns - Song4Header
	db 0,1,0,1,2,3
Song4PatTable:
	dw Song4Pat_00 - Song4Patterns	; 0
	dw Song4Pat_01 - Song4Patterns	; 1
	dw Song4Pat_02 - Song4Patterns	; 2
	dw Song4Pat_03 - Song4Patterns	; 3
	dw Song4Pat_00 - Song4Patterns	; 4
	dw Song4Pat_00 - Song4Patterns	; 5
Song4Patterns:
Song4Pat_00:	; pattern 0/4/5, 64 rows
; row 00
	INST 4
	SPEED 5
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	INST 1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 7
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	VOL $10
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 15
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 29
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 7
	NOTE As3		; ch3
; row 37
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE As2		; ch1
	VOL $10
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 45
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 47
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE Cs3		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 63
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
Song4Pat_01:	; pattern 1, 64 rows
; row 00
	INST 4
	SPEED 5
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	INST 1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 7
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	VOL $10
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 15
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 29
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	NOTE Gs3		; ch2
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 34
	VOL $00
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 48
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE As4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
Song4Pat_02:	; pattern 2, 64 rows
; row 00
	INST 4
	SPEED 5
	NOTE Gs2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs2		; ch1
	INST 1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 7
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs2		; ch1
	VOL $10
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 15
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Gs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Gs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Gs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 29
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE Fs2		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 7
	NOTE As3		; ch3
; row 37
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs2		; ch1
	VOL $10
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 45
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 47
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Fs2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE Cs3		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 63
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
Song4Pat_03:	; pattern 3, 64 rows
; row 00
	INST 4
	SPEED 5
	NOTE As2		; ch1
	VOL $00
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	INST 1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 7
	NOTE As3		; ch3
; row 05
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	VOL $10
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 15
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE As2		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs3		; ch1
	SLIDE_UP 1
	NOTE Ds3		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 29
	NOTE ___		; ch1
	SLIDE_UP 1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	INST 1
	NOTE C_4		; ch1
	NOTE Gs3		; ch2
	NOTE As4		; ch3
; row 33
	NOTE Cs4		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 34
	NOTE C_4		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE As3		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE C_4		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 41
	NOTE As3		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 48
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	NOTE As4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	NOTE As4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 57
	NOTE As3		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE As4		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	NOTE As4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE Cs3		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

; ---------------- song 5 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song5Header:
	dw Song5PatTable - Song5Header, Song5Patterns - Song5Header
	db 0
Song5PatTable:
	dw Song5Pat_00 - Song5Patterns	; 0
Song5Patterns:
Song5Pat_00:	; pattern 0, 37 rows
; row 00
	INST 1
	NOTE Gs3		; ch1
	INST 1
	NOTE C_4		; ch2
	WAVE 5
	SPEED 5
	NOTE As4		; ch3
; row 01
	NOTE As3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs3		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE F_3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	NOTE As4		; ch3
; row 09
	NOTE F_3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Cs3		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	INST 4
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE As4		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 3
	NOTE As4		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	VOL $00
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	IGNORED $82, $00
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	NOTE ___		; ch2
	PAT_BREAK 0
	NOTE ___		; ch3

; ---------------- song 6 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song6Header:
	dw Song6PatTable - Song6Header, Song6Patterns - Song6Header
	db 0
Song6PatTable:
	dw Song6Pat_00 - Song6Patterns	; 0
Song6Patterns:
Song6Pat_00:	; pattern 0, 49 rows
; row 00
	INST 4
	SPEED 4
	NOTE F_3		; ch1
	INST 1
	NOTE F_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	NOTE As4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	NOTE As4		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE D_3		; ch1
	NOTE D_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE G_2		; ch1
	NOTE E_4		; ch2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE F_2		; ch1
	NOTE F_4		; ch2
	WAVE 6
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	VOL $00
	NOTE ___		; ch1
	NOTE ___		; ch2
	IGNORED $82, $00
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	NOTE ___		; ch2
	PAT_BREAK 0
	NOTE ___		; ch3

; ---------------- song 7 ----------------
; Unused header left from the converted song file: offsets to the
; pattern table and the patterns, then the original order list.
Song7Header:
	dw Song7PatTable - Song7Header, Song7Patterns - Song7Header
	db 0
Song7PatTable:
	dw Song7Pat_00 - Song7Patterns	; 0
Song7Patterns:
Song7Pat_00:	; pattern 0, 64 rows
; row 00
	INST 4
	SPEED 5
	NOTE As2		; ch1
	INST 1
	SLIDE_UP 1
	NOTE Ds4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 01
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE F_4		; ch2
	WAVE 12
	NOTE As3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE As2		; ch1
	NOTE As4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE F_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE As4		; ch2
	NOTE As4		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 13
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 17
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE As2		; ch1
	NOTE As4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE As2		; ch1
	NOTE F_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 26
	NOTE As2		; ch1
	NOTE As4		; ch2
	NOTE As4		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE As2		; ch1
	SLIDE_UP 1
	NOTE Ds4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 29
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE F_4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	INST 3
	NOTE F_4		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Gs2		; ch1
	NOTE Ds4		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE F_2		; ch1
	NOTE C_4		; ch2
	NOTE As4		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE As4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 2
	NOTE As4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 5
	NOTE As4		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE As4		; ch3
; row 56
	NOTE ___		; ch1
	VOL $38
	NOTE ___		; ch2
	WAVE 13
	NOTE As4		; ch3
; row 57
	NOTE ___		; ch1
	VOL $30
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	VOL $28
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	VOL $20
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	VOL $18
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 61
	NOTE ___		; ch1
	VOL $10
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	VOL $08
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	VOL $00
	NOTE ___		; ch2
	NOTE ___		; ch3

RaceUpdate:
	ld a,[wRaceFrame]
	ld c,a
	inc a
	and $07
	ld [wRaceFrame],a
	ld a,c
	and $03
	ld [wRacePhase],a
	ld a,[wRacePan]
	ldh [rNR51],a
	ld hl,wRaceSfx1
	ld de,rNR11
	ld a,[wRaceSfx1Ret]
	call RaceSfxSlot
	ld [wRaceSfx1Ret],a
	ld hl,wRaceSfx2
	ld de,rNR21
	ld a,[wRaceSfx2Ret]
	call RaceSfxSlot
	ld [wRaceSfx2Ret],a
	ld a,[wRaceNoiseEngine]
	or a
	jr nz,.noiseEngine
	ld a,[wRaceWaveEngine]
	cp $01
	call z,RaceWaveEngine1
	cp $02
	call z,RaceWaveEngine2
	ld hl,wEngine1
	ld de,rNR11
	ld a,[wRaceSfx1On]
	call RaceEngine
	ld hl,wEngine2
	ld de,rNR21
	ld a,[wRaceSfx2On]
	call RaceEngine
	ret
.noiseEngine:
	ld a,[wRaceSfx1Noise]
	ld c,a
	ld a,[wRaceSfx2Noise]
	or c
	jr z,.l7718
	ret
.l7718:
	xor a
	ldh [rNR41],a
	ld a,[wRaceFrame]
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblRaceNoiseEngine
	add hl,bc
	ld a,[hli]
	ldh [rNR43],a
	ld a,[hl]
	swap a
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
	ret

RaceEngine:
	or a
	ret nz
	ld c,[hl]
	inc hl
	ld b,[hl]
	inc hl
	ld a,[hli]
	rla
	rla
	swap a
	and $C0
	ld [de],a
	inc de
	ld a,[hli]
	and $0F
	swap a
	ld [de],a
	inc de
	ld a,[wRacePhase]
	push bc
	ld c,a
	ld b,$00
	ld h,d	; reads the sound registers after NRx2 as random offsets
	ld l,e
	add hl,bc
	ld l,[hl]
	ld h,$00
	pop bc
	add hl,bc
	ld a,l
	ld [de],a
	inc de
	ld a,h
	or $80
	and $BF
	ld [de],a
	ret

RaceWaveEngine1:
	ld a,[wRaceFrame]
	ld b,a
	ld a,[wRaceWaveVol]
	rrca
	rrca
	rrca
	ldh [rNR32],a
	ld a,$80
	ldh [rNR30],a
	ld a,c	; c = left over from RaceSfxSlot
	add a,a
	add a,a
	add a,a
	add a,a
	add a,a
	add a,a
	ldh [rNR33],a
	ld a,b
	and $08
	or $80
	xor $0E
	add a,$05
	ldh [rNR34],a
	xor a
	ret

RaceWaveEngine2:
	ld a,[wRaceFrame]
	ld b,a
	ld a,[wRaceWaveVol]
	rrca
	rrca
	rrca
	ldh [rNR32],a
	ld a,$80
	ldh [rNR30],a
	ld a,b
	add a,a
	add a,a
	add a,a
	add a,a
	ldh [rNR33],a
	ld a,c	; c = left over from RaceSfxSlot
	and $10
	or $80
	add a,$02
	ldh [rNR34],a
	xor a
	ret

TblRaceNoiseEngine:	; per wRaceFrame: NR43, volume
	db $44, $0D
	db $64, $09
	db $01, $06
	db $00, $01
	db $44, $0A
	db $64, $08
	db $01, $04
	db $00, $01

RaceSfxSlot:
	xor a
	ld [wRaceNoteOverride],a
	ld a,[hli]
	or a
	jr z,.l77EA
	ld c,a
	dec hl
	xor a
	ld [hli],a
	inc a
	push hl
	ld [hli],a
	ld a,c
	dec a
	add a,a
	ld c,a
	add a,a
	add a,c
	ld c,a
	ld b,$00
	push hl
	ld hl,TblRaceSfx
	add hl,bc
	pop bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	pop hl
.l77EA:
	ld a,[hli]
	or a
	ret z
	ld a,[hli]
	ld c,a
	ld b,[hl]
	ld a,[bc]
	and $0F
	swap a
	inc de
	ld [de],a
	ld [wRaceNoiseVol],a
	dec de
	dec hl
	inc bc
	ld a,c
	ld [hli],a
	ld a,b
	ld [hli],a
	ld a,[hli]
	ld c,a
	ld b,[hl]
	dec hl
	push hl
.l7806:
	ld a,[bc]
	bit 7,a
	jr z,.l782D
	cp $FF
	jr nz,.l7825
	inc de
	xor a
	dec hl
	dec hl
	dec hl
	ld [hli],a
	ld [de],a
	inc de
	inc de
	ld a,$80
	ld [de],a
	pop hl
	inc hl
	inc hl
	xor a
	ld [wRaceNoteOverride],a
	jp .noise
.l7825:
	rrca
	rrca
	and $C0
	ld [de],a
	inc bc
	jr .l7806
.l782D:
	push bc
	ld c,a
	ld a,[wRaceNoteOverride]
	or a
	jr nz,.l7836
	ld a,c
.l7836:
	add a,a
	or a
	jr nz,.l783F
	ld bc,$F800
	jr .l784C
.l783F:
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	ld a,[hli]
	cpl
	ld c,a
	ld a,[hl]
	cpl
	ld b,a
.l784C:
	ld hl,$0800
	add hl,bc
	inc de
	inc de
	ld a,l
	ld [de],a
	inc de
	ld a,h
	or $80
	and $BF
	ld [de],a
	dec de
	dec de
	pop bc
	pop hl
	inc bc
	ld a,c
	ld [hli],a
	ld a,b
	ld [hli],a
.noise:
	ld a,[hli]
	ld c,a
	ld b,[hl]
	dec hl
	push hl
	ld a,[bc]
	cp $FF
	jr nz,.l7884
	inc hl
	inc hl
	ld a,[hl]
	or a
	jr z,.l787F
	xor a
	ld [hl],a
	ld [wRaceNoteOverride],a
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
.l787F:
	pop hl
	ld a,[wRaceNoteOverride]
	ret
.l7884:
	inc hl
	inc hl
	push af
	ld a,$01
	ld [hl],a
	pop af
	push bc
	or a
	jr nz,.l7898
	ld a,[wRaceNoiseVol]
	ldh [rNR42],a
	ld a,$01
	jr .l78AD
.l7898:
	ld c,a
	ld b,$00
	ld hl,TblNoise
	add hl,bc
	ld a,[hl]
	or $08
	ldh [rNR43],a
	ld a,[wRaceNoiseVol]
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
.l78AD:
	pop bc
	pop hl
	inc bc
	ld a,c
	ld [hli],a
	ld [hl],b
	ld a,[wRaceNoteOverride]
	ret

; unreferenced (18 bytes)
Unused78B7:
	db $00,$0F,$AF,$0F,$FF,$0F,$AF,$0F,$00,$0F,$AF,$0F,$FF,$0F,$00,$0F
	db $FF,$0F

; race SFX 1-26 (wRaceSfx1/2): volume stream, note stream, noise stream.
; Formats as in Micro Machines 1. wRaceNullStream (RAM, $FF) is used as
; an empty stream.
TblRaceSfx:
	dw RaceStream_7965, RaceStream_796D, wRaceNullStream	; 1
	dw RaceStream_7977, RaceStream_797D, RaceStream_7984	; 2
	dw RaceStream_7986, RaceStream_798E, RaceStream_7997	; 3
	dw RaceStream_799F, RaceStream_79A9, RaceStream_79B3	; 4
	dw RaceStream_79BC, RaceStream_79D2, RaceStream_79E8	; 5
	dw RaceStream_79FC, RaceStream_7A06, RaceStream_7A11	; 6
	dw RaceStream_7A1A, RaceStream_7A24, RaceStream_7A2F	; 7
	dw RaceStream_7A38, RaceStream_7A48, RaceStream_7A5A	; 8
	dw RaceStream_7A6B, RaceStream_7A98, wRaceNullStream	; 9
	dw RaceStream_7ABC, RaceStream_7AC4, RaceStream_7ACC	; 10
	dw RaceStream_7AD3, RaceStream_7ADC, RaceStream_7AE6	; 11
	dw RaceStream_7AEF, RaceStream_7AFF, wRaceNullStream	; 12
	dw RaceStream_7B11, RaceStream_7B1A, RaceStream_7B24	; 13
	dw RaceStream_7B2D, RaceStream_7B5A, wRaceNullStream	; 14
	dw RaceStream_7B89, RaceStream_7B91, wRaceNullStream	; 15
	dw RaceStream_7B9A, RaceStream_7BA1, RaceStream_7BA9	; 16
	dw RaceStream_7BB0, RaceStream_7BB9, RaceStream_7BC3	; 17
	dw RaceStream_7BCC, RaceStream_7C5D, wRaceNullStream	; 18
	dw RaceStream_7CF1, RaceStream_7D42, wRaceNullStream	; 19
	dw RaceStream_7D94, RaceStream_7DD5, wRaceNullStream	; 20
	dw RaceStream_7E1E, RaceStream_7E25, RaceStream_7E2C	; 21
	dw RaceStream_7E33, RaceStream_7E41, RaceStream_7E4F	; 22
	dw RaceStream_7E5D, RaceStream_7E6F, wRaceNullStream	; 23
	dw RaceStream_7E5D, RaceStream_7E82, wRaceNullStream	; 24
	dw RaceStream_7E94, RaceStream_7EA5, wRaceNullStream	; 25
	dw RaceStream_7EB7, RaceStream_7ED8, wRaceNullStream	; 26


RaceStream_7965:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$00
RaceStream_796D:	; Note
	db $82,$2C,$2C,$2C,$2C,$2C,$2C,$2C,$2C,$FF
RaceStream_7977:	; Vol
	db $0F,$0C,$09,$06,$03,$00
RaceStream_797D:	; Note
	db $82,$14,$0F,$0A,$05,$00,$FF
RaceStream_7984:	; Noise
	db $0F,$FF
RaceStream_7986:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$09,$00
RaceStream_798E:	; Note
	db $83,$14,$13,$12,$11,$10,$0F,$0E,$FF
RaceStream_7997:	; Noise
	db $14,$12,$10,$0E,$0C,$0A,$08,$FF
RaceStream_799F:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$09,$08,$07,$00
RaceStream_79A9:	; Note
	db $80,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_79B3:	; Noise
	db $14,$00,$00,$00,$1C,$00,$00,$00,$FF
RaceStream_79BC:	; Vol
	db $0F,$0F,$0F,$0E,$0E,$0D,$0D,$0D,$0C,$0C,$0B,$0B,$0B,$0A,$0A,$09
	db $09,$09,$08,$08,$08,$00
RaceStream_79D2:	; Note
	db $80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	db $00,$00,$00,$00,$00,$FF
RaceStream_79E8:	; Noise
	db $14,$14,$00,$00,$1A,$00,$00,$00,$00,$1C,$00,$00,$00,$00,$1E,$00
	db $00,$00,$00,$FF
RaceStream_79FC:	; Vol
	db $0F,$0F,$0E,$0E,$0C,$0C,$0A,$0A,$08,$00
RaceStream_7A06:	; Note
	db $82,$1E,$0A,$0A,$0C,$0E,$10,$12,$14,$00,$FF
RaceStream_7A11:	; Noise
	db $18,$00,$16,$00,$14,$00,$12,$00,$FF
RaceStream_7A1A:	; Vol
	db $0F,$0F,$0E,$0E,$0C,$0C,$0A,$0A,$08,$00
RaceStream_7A24:	; Note
	db $82,$0A,$0B,$0C,$0D,$0E,$00,$00,$00,$00,$FF
RaceStream_7A2F:	; Noise
	db $1A,$00,$18,$00,$16,$00,$14,$00,$FF
RaceStream_7A38:	; Vol
	db $0F,$0F,$0E,$0E,$0C,$0C,$0A,$0A,$08,$08,$07,$07,$06,$06,$05,$00
RaceStream_7A48:	; Note
	db $82,$01,$00,$02,$00,$03,$00,$04,$00,$05,$00,$06,$00,$07,$00,$08
	db $00,$FF
RaceStream_7A5A:	; Noise
	db $1E,$00,$19,$00,$14,$00,$12,$00,$11,$00,$10,$00,$0F,$00,$0E,$00
	db $FF
RaceStream_7A6B:	; Vol
	db $0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0D,$0D,$0D,$0D,$0C,$0C,$0C,$0C
	db $0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$08,$08,$08,$08,$06,$06,$06,$06
	db $04,$04,$04,$04,$03,$03,$03,$03,$02,$02,$02,$02,$00
RaceStream_7A98:	; Note
	db $81,$32,$31,$30,$2F,$2E,$2D,$2C,$2B,$2A,$29,$28,$27,$26,$25,$24
	db $23,$22,$21,$20,$1F,$1E,$1D,$1C,$1B,$1A,$19,$18,$17,$16,$15,$0A
	db $09,$08,$07,$FF
RaceStream_7ABC:	; Vol
	db $0F,$0D,$0B,$09,$07,$05,$03,$00
RaceStream_7AC4:	; Note
	db $82,$0F,$0E,$0D,$0C,$0B,$0A,$FF
RaceStream_7ACC:	; Noise
	db $14,$13,$12,$11,$00,$00,$FF
RaceStream_7AD3:	; Vol
	db $0F,$0D,$0B,$09,$07,$05,$03,$01,$00
RaceStream_7ADC:	; Note
	db $82,$14,$12,$10,$0E,$0C,$0A,$08,$06,$FF
RaceStream_7AE6:	; Noise
	db $1A,$00,$00,$18,$00,$00,$16,$00,$FF
RaceStream_7AEF:	; Vol
	db $00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F
RaceStream_7AFF:	; Note
	db $83,$28,$2A,$2C,$2E,$30,$32,$0A,$0F,$14,$19,$1E,$23,$28,$2D,$32
	db $37,$FF
RaceStream_7B11:	; Vol
	db $0F,$0E,$0C,$0A,$08,$06,$04,$02,$00
RaceStream_7B1A:	; Note
	db $82,$0A,$09,$08,$07,$06,$05,$00,$00,$FF
RaceStream_7B24:	; Noise
	db $14,$14,$14,$12,$10,$0E,$0A,$00,$FF
RaceStream_7B2D:	; Vol
	db $0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0D,$0D,$0D,$0D,$0C,$0C,$0C,$0C
	db $0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$08,$08,$08,$08,$06,$06,$06,$06
	db $04,$04,$04,$04,$03,$03,$03,$03,$02,$02,$02,$02,$00
RaceStream_7B5A:	; Note
	db $83,$22,$22,$22,$21,$21,$21,$20,$20,$20,$1F,$1F,$1F,$1E,$1E,$1E
	db $1D,$1D,$1D,$1C,$1C,$1C,$1B,$1B,$1B,$1A,$1A,$1A,$19,$19,$19,$18
	db $18,$18,$17,$17,$17,$16,$16,$16,$15,$15,$15,$14,$14,$14,$FF
RaceStream_7B89:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$00
RaceStream_7B91:	; Note
	db $83,$32,$31,$32,$33,$32,$31,$32,$FF
RaceStream_7B9A:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$00
RaceStream_7BA1:	; Note
	db $83,$1E,$1D,$1E,$1F,$1E,$1D,$FF
RaceStream_7BA9:	; Noise
	db $12,$00,$00,$00,$00,$00,$FF
RaceStream_7BB0:	; Vol
	db $0F,$0F,$0E,$0D,$0C,$0A,$08,$06,$00
RaceStream_7BB9:	; Note
	db $81,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_7BC3:	; Noise
	db $16,$00,$14,$00,$12,$00,$10,$00,$FF
RaceStream_7BCC:	; Vol
	db $01,$01,$02,$02,$03,$03,$04,$04,$05,$05,$06,$06,$07,$07,$08,$08
	db $09,$09,$0A,$0A,$0B,$0B,$0C,$0C,$0D,$0D,$0E,$0E,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0E,$0E,$0D,$0D,$0C,$0C,$0B,$0B,$0A,$0A,$09,$09
	db $08,$08,$07,$07,$06,$06,$05,$05,$04,$04,$03,$03,$02,$02,$01,$01
	db $00
RaceStream_7C5D:	; Note
	db $83,$0A,$0B,$0C,$0D,$0E,$0F,$10,$11,$12,$13,$14,$15,$16,$17,$18
	db $19,$1A,$1B,$1C,$1D,$1E,$1F,$20,$21,$22,$23,$24,$25,$26,$27,$28
	db $29,$2A,$2B,$2C,$2D,$2E,$2F,$30,$31,$32,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$31,$30,$2F,$2E,$2D
	db $2C,$2B,$2A,$29,$28,$27,$26,$25,$24,$23,$22,$21,$20,$1F,$1E,$1D
	db $1C,$1B,$1A,$19,$18,$17,$16,$15,$14,$13,$12,$11,$10,$0F,$0E,$0D
	db $0C,$0B,$0A,$FF
RaceStream_7CF1:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E
	db $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
	db $0B,$0B,$0B,$0B,$0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
	db $08,$08,$08,$08,$08,$08,$08,$08,$06,$06,$06,$06,$06,$06,$06,$06
	db $04,$04,$04,$04,$04,$04,$04,$04,$02,$02,$02,$02,$02,$02,$02,$02
	db $00
RaceStream_7D42:	; Note
	db $81,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$FF
RaceStream_7D94:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $00
RaceStream_7DD5:	; Note
	db $83,$28,$28,$28,$28,$20,$20,$20,$20,$82,$28,$28,$28,$28,$20,$20
	db $20,$20,$83,$28,$28,$28,$28,$20,$20,$20,$20,$82,$28,$28,$28,$28
	db $20,$20,$20,$20,$83,$28,$28,$28,$28,$20,$20,$20,$20,$82,$28,$28
	db $28,$28,$20,$20,$20,$20,$83,$28,$28,$28,$28,$20,$20,$20,$20,$82
	db $28,$28,$28,$28,$20,$20,$20,$20,$FF
RaceStream_7E1E:	; Vol
	db $00,$04,$08,$0C,$0F,$0F,$00
RaceStream_7E25:	; Note
	db $00,$00,$00,$00,$00,$00,$FF
RaceStream_7E2C:	; Noise
	db $14,$13,$12,$11,$00,$00,$FF
RaceStream_7E33:	; Vol
	db $07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$0F,$0F,$0F,$0F,$00
RaceStream_7E41:	; Note
	db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_7E4F:	; Noise
	db $00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$FF
RaceStream_7E5D:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0E,$0E,$0E,$0C,$0A,$08,$06,$04,$04,$03,$02
	db $01,$00
RaceStream_7E6F:	; Note
	db $81,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	db $00,$00,$FF
RaceStream_7E82:	; Note
	db $82,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	db $00,$FF
RaceStream_7E94:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$09,$08,$07,$06,$05,$04,$03,$02,$01,$00
	db $FF
RaceStream_7EA5:	; Note
	db $83,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18,$18
	db $18,$FF
RaceStream_7EB7:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0E,$0D,$0C,$0B,$0A,$09,$08,$07,$06,$05,$04,$03,$02,$01,$00
	db $FF
RaceStream_7ED8:	; Note
	db $83,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24
	db $24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24,$24
	db $24,$FF
