; Monster Max (U) - sound driver and data (Rare)
; Three sections: bank 0 $3BA7-$3CFA (channel loop, register copy, TblPeriod),
; bank 3 $4F23-$51E6 (SFX code and data) and bank 5 $42AC-$7C98 (music code and songs).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "MM_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "MM_macros.inc"

SECTION "MM sound driver (bank 0 part)", ROM0[$3BA7]

; a = song (saved in wSndSong): reset the sound registers, load wave 1, start the song (bank 5)
SndPlaySong:
	ld [wSndSong],a
	push af
	ldh a,[hRomBank]
	ldh [hRomBankSave],a
	ld a,$05
	ldh [hRomBank],a
	ld [rROMB0],a
	ld a,$00
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR50],a
	ldh [rNR51],a
	ldh [rNR52],a
	ld a,$01
	call SndLoadWave
	pop af
	call SndInitSong
	ldh a,[hRomBankSave]
	ldh [hRomBank],a
	ld [rROMB0],a
	ret

; Carry set if any channel still plays music (the game restarts wSndSong when none does)
SndIsMusicOn:
	ld hl,wSndCh1 + CH_MUS_ON
	ld c,$04
	xor a

SndIsMusicOn_Loop:
	cp [hl]
	ret c
	inc h
	dec c
	jr nz,SndIsMusicOn_Loop
	ret

; Called by SndUpdate (bank 5): tempo, then music (bank 5) and SFX (bank 3) for each channel
SndUpdateChannels:
	ld a,[wSndTempoAcc]
	ld e,a
	ld a,[wSndTempo]
	add a,e
	ld [wSndTempoAcc],a
	rra
	ld [wSndTick],a
	ld a,$00
	ld [wSndChIdx],a

SndUpdateChannels_Loop:
	ld a,[wSndChIdx]
	add a,HIGH(wSndCh1)
	ld h,a
	ld l,CH_MUS_ON
	ld a,[hl]
	and a
	call nz,MusUpdate
	ld a,$03
	ld [rROMB0],a
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call nz,SfxUpdate
	ld a,$05
	ld [rROMB0],a
	ld a,[wSndChIdx]
	inc a
	ld [wSndChIdx],a
	cp $04
	jr c,SndUpdateChannels_Loop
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
	jr nz,CopyRegs_Vol
	res 3,b

CopyRegs_Vol:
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

SECTION "MM SFX driver and SFX", ROMX[$4F23], BANK[$03]

; b = channel page, a = SFX number: start the SFX on that channel
SndStartSfx:
	bit 7,a
	jr z,SndStartSfx_One
	add a,a
	add a,LOW(TblSfxPair)
	ld c,a
	adc a,HIGH(TblSfxPair)
	sub c
	ld b,a
	ld a,[bc]
	call SndStartSfx_One
	inc bc
	ld a,[bc]

; a = SFX number: the channel comes from the SFX data; an SFX with a lower number than the one playing is ignored
SndStartSfx_One:
	ld [wSndSfxNum],a
	add a,a
	add a,LOW(TblSfx)
	ld l,a
	adc a,HIGH(TblSfx)
	sub l
	ld h,a
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	add a,HIGH(wSndCh1)
	ld h,a
	ld l,CH_SFX_ON
	ld a,[wSndSfxNum]
	cp [hl]
	ret c
	ld [hl],a
	ld a,HIGH(wSndCh1)
	sub h
	jr nz,Snd_4F56
	ldh [rNR10],a

Snd_4F56:
	xor a
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SFX_VIB_LEN
	ld [hl],a
	ld l,CH_SFX_SPEED
	inc de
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
	add a,a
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
	jr nz,Snd_4FB2
	ld l,CH_SFX_PTR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_4FB2:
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
	jr z,Snd_4FD4
	dec [hl]
	jr nz,SfxVibrato

Snd_4FD4:
	ld l,CH_SFX_SLIDE_TIMER
	dec [hl]
	jr nz,SfxVibrato
	ld l,CH_SFX_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SFX_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SFX_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_4FE8
	ld l,CH_SFX_SLIDE_SPEED
	ld [hl],$00

Snd_4FE8:
	ld b,h
	ld c,$3B
	ld l,CH_SFX_SLIDE_REV
	ld a,[hl]
	and a
	ld a,[bc]
	jr z,Snd_4FF5
	dec [hl]
	cpl
	inc a

Snd_4FF5:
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
	jr z,Snd_5035
	ld l,CH_SFX_VIB_TIMER
	dec [hl]
	jr nz,Snd_5035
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
	jr nz,Snd_5035
	ld l,CH_SFX_VIB_LEN
	ld a,[hli]
	ld [hli],a
	xor a
	sub [hl]
	ld [hl],a

Snd_5035:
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

TblSfx:
	jr SfxCmd_Next
	db $BE, $51, $85, $51, $E3, $50, $F1, $50, $01, $51, $5C, $51, $C6, $51, $09, $51
	db $24, $51, $32, $51, $3A, $51, $D4, $51, $7D, $51, $B1, $51, $6A, $51, $4D, $51
	db $8D, $51, $A3, $51

TblSfxPair:
	db 3, 4	; SFX $80 = SFX 3 + SFX 4

Sfx03:
	db 1	; channel 2
	sfx_header $8A, $00, $F3, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 11, 44, 1
	note D#4, 14
	sfx_end

Sfx04:
	db 0	; channel 1
	sfx_header $8A, $00, $67, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	rest 3
	sfx_slide 0, 0, 11, 44, 1
	note E_4, 14
	sfx_end

Sfx05:
	db 3	; channel 4
	sfx_header $80, $80, $91, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	note NOISE_9, 1
	sfx_end

Sfx08:
	db 3	; channel 4
	sfx_header $8A, $00, $F2, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 11, 22, 0
	note C_4, 8
	sfx_end
	; not referenced
Orphan_Sfx_5117:
	db 1	; channel 2
	sfx_header $7A, $80, $2F, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 11, 7, 1, 1
	note F_5, 63
	sfx_end

Sfx09:
	db 1	; channel 2
	sfx_header $7A, $80, $F2, $00	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 11, 89, 1
	note G_2, 12
	sfx_end

Sfx10:
	db 3	; channel 4
	sfx_header $80, $00, $38, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	note C_5, 56
	sfx_end

Sfx11:
	db 0	; channel 1
	sfx_header $10, $80, $6F, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 1, 88, 1, 1
	sfx_slide 1, 0, 244, 6, 0
	note E_3, 4
	sfx_end

Sfx16:
	db 3	; channel 4
	sfx_header $10, $00, $F5, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 3, 8, 1, 1
	note NOISE_12, 1
	note NOISE_13, 4
	sfx_end

Sfx06:
	db 0	; channel 1
	sfx_header $80, $00, $BF, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 77, 11, 1
	note D#3, 8
	sfx_end

Sfx15:
	db 0	; channel 1
	sfx_header $20, $80, $3F, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 5, 55, 1, 1
	sfx_slide 0, 1, 255, 233, 0
	note C#4, 14
	sfx_end

Sfx13:
	db 3	; channel 4
	sfx_header $40, $00, $58, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	note D#4, 17
	sfx_end

Sfx02:
	db 0	; channel 1
	sfx_header $80, $00, $F1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	note B_6, 1
	sfx_end

Sfx17:
	db 1	; channel 2
	sfx_header $40, $80, $E2, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 2, 88, 20, 0
	note F_5, 3
	sfx_slide 0, 2, 88, 20, 0
	note F_5, 6
	sfx_end

Sfx18:
	db 0	; channel 1
	sfx_header $40, $80, $F2, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 1, 0, 77, 230, 1
	note C_3, 7
	sfx_end

Sfx14:
	db 1	; channel 2
	sfx_header $40, $80, $8F, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 4, 8, 1, 1
	note F_5, 8
	sfx_end

Sfx01:
	db 0	; channel 1
	sfx_header $FF, $80, $F1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	note A_4, 1
	sfx_end

Sfx07:
	db 0	; channel 1
	sfx_header $40, $80, $C1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_slide 0, 0, 77, 5, 0
	note B_3, 6
	sfx_end

Sfx12:
	db 0	; channel 1
	sfx_header $C0, $00, $F1, $80	; speed, NRx1, NRx2, NRx4 bit 6 | fixed length
	sfx_vibrato 2, 2, 1, 1
	note C_4, 4
	note E_4, 4
	note G_4, 4
	note C_5, 4
	sfx_end

SECTION "MM music driver and songs", ROMX[$42AC], BANK[$05]

; Once per frame: add the tempo to the accumulator (a carry = one music tick), then run music and SFX on each channel
SndUpdate:
	call SndUpdateChannels
	call SndWriteRegs
	ret

SndMemCopy:
	ld a,[hli]
	ld [de],a
	inc de
	dec bc
	ld a,b
	or c
	jr nz,SndMemCopy
	ret

; Once per frame, after SndUpdate: write each channel's changed registers from its output image (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_42C1:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_42CD
	ld a,[hl]
	ld [de],a

Snd_42CD:
	inc de
	inc l
	rr c
	jr nc,Snd_42D5
	ld a,[hl]
	ld [de],a

Snd_42D5:
	inc de
	inc l
	rr c
	jr nc,Snd_42DD
	ld a,[hl]
	ld [de],a

Snd_42DD:
	inc de
	inc l
	rr c
	jr nc,Snd_42E9
	ld a,[hl]
	inc l
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_42E9:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_42C1
	ld a,[wSndCh1 + CH_SFX_ON]
	and a
	ret nz
	ld a,[wSndSweep]
	ldh [rNR10],a
	ret

; a = song: set the tempo from TblSongTempo and the four channel pointers from TblSong
SndInitSong:
	ld c,a
	ld b,$00
	ld hl,TblSongTempo
	add hl,bc
	xor a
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
	ld a,$01
	ld l,CH_MUS_ON
	ld [hl],a
	ld l,CH_MUS_LEN
	ld [hl],a
	xor a
	ld l,CH_FIX_LEN
	ld [hl],a
	ld l,CH_UNUSED_23
	ld [hl],a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_TRANSPOSE
	ld [hl],a
	ld l,CH_STACK
	ld [hl],$09
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndInitSong_Loop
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
	jr nc,Snd_4366
	call MusCommand
	jr MusUpdate_Read

Snd_4366:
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
	ld l,CH_VOL_ALT
	ld a,[hli]
	or a
	jr z,Snd_4391
	ld c,[hl]
	ld [hld],a
	ld [hl],c
	ld l,CH_VOL
	ld [hli],a
	ld [hl],a
	jr MusNote_Trigger

Snd_4391:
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
	jr nz,Snd_43B6
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_43B6:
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
	call z,MusCopyRegs
	ret

; Pitch slide: after the delay, add the step every speed frames, count times (the first rev steps negated)
MusSlide:
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	and a
	jr z,Snd_4418
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_43DD
	dec [hl]
	jr nz,Snd_4418

Snd_43DD:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	jr nz,Snd_4418
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_43F1
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_43F1:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_4400
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_4403

Snd_4400:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_4403:
	bit 7,a
	jr nz,Snd_4408
	inc c

Snd_4408:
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

Snd_4418:
	ret

; Vibrato: add the step every speed frames; after len steps the step is negated
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_4451
	ld l,CH_VIB_TIMER
	dec [hl]
	jr nz,Snd_4451
	inc l
	ld a,[hl]
	dec l
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_4432
	dec b

Snd_4432:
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
	jr nz,Snd_4451
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,$00
	sub [hl]
	ld [hl],a

Snd_4451:
	ret

; a = command byte $00-$7F: jump to its handler with de = the pointer after the command
MusCommand:
	ld b,h
	ld l,a
	ld h,$00
	add hl,hl
	ld de,TblMusCmd
	add hl,de
	ld a,[hl]
	inc hl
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
	dw MusCmd_Vol6	; $18 snd_vol_6
	dw MusCmd_Vol3	; $19 snd_vol_3
	dw MusCmd_Vol8	; $1A snd_vol_8
	dw MusCmd_Vol7	; $1B snd_vol_7
	dw MusCmd_Vol2	; $1C snd_vol_2
	dw MusCmd_Call1	; $1D snd_call_1
	dw MusCmd_Call2	; $1E snd_call_2
	dw MusCmd_Call3	; $1F snd_call_3
	dw MusCmd_Call4	; $20 snd_call_4
	dw MusCmd_Call8	; $21 snd_call_8
	dw MusCmd_Call6	; $22 snd_call_6
	dw MusCmd_Call7	; $23 snd_call_7
	dw MusCmd_Call5	; $24 snd_call_5
	dw MusCmd_Duty12Env	; $25 snd_duty12_env
	dw MusCmd_Duty25Env	; $26 snd_duty25_env
	dw MusCmd_DutyLenEnv40	; $27 snd_duty_len_env40
	dw MusCmd_Duty50Env	; $28 snd_duty50_env
	dw MusCmd_Duty12EnvB	; $29 snd_duty12_env_b
	dw MusCmd_RetLengthOff	; $2A snd_ret_length_off
	dw MusCmd_VolAlt	; $2B snd_vol_alt
	dw MusCmd_VolAltOff	; $2C snd_vol_alt_off
	dw MusCmd_RetReset	; $2D snd_ret_reset
	dw MusCmd_Vol9	; $2E snd_vol_9

MusCmd_Sweep:
	ld a,[de]
	ld [wSndSweep],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_44D6

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_44D6:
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

MusCmd_Jump:
	ld a,[de]
	ld [hld],a
	inc de
	ld a,[de]
	ld [hl],a
	ret

MusCmd_Duty50Env:
	ld l,CH_NRX1
	ld [hl],$80
	jr SetDutyEnv

MusCmd_Duty25Env:
	ld l,CH_NRX1
	ld [hl],$40
	jr SetDutyEnv

MusCmd_Duty12Env:
	ld l,CH_NRX1
	ld [hl],$00

SetDutyEnv:
	inc l
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld [hl],$80
	jr MusCmd_Next

MusCmd_Duty12EnvB:
	ld l,CH_NRX1
	ld [hl],$00
	inc l
	ld a,[de]
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld [hl],$00
	jr MusCmd_Next

MusCmd_DutyLenEnv40:
	ld l,CH_NRX1
	ld a,[de]
	ld [hl],a
	inc l
	ld [hl],$40
	ld l,CH_VOL_SET
	ld [hl],$40
	ld l,CH_FREQ_HI
	ld [hl],$40
	jr MusCmd_Next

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
	ld a,$01
	jr MusCall_Push

MusCmd_Call2:
	ld a,$02
	jr MusCall_Push

MusCmd_Call3:
	ld a,$03
	jr MusCall_Push

MusCmd_Call4:
	ld a,$04
	jr MusCall_Push

MusCmd_Call5:
	ld a,$05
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

MusCmd_Call:
	ld a,[de]
	inc de

MusCall_Push:
	ld l,CH_STACK
	inc [hl]
	ld l,[hl]
	ld [hl],a
	ld a,$FE
	add a,l
	add a,l
	ld l,a
	ld [hl],e
	inc l
	ld [hl],d

MusCall_Jump:
	ld l,CH_MUS_PTR
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	ld a,[de]
	ld [hl],a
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
	jr z,Snd_45DE
	ld a,$FE
	add a,l
	add a,l
	ld l,a
	ld e,[hl]
	inc l
	ld d,[hl]
	jr MusCall_Jump

Snd_45DE:
	ld a,$FE
	add a,l
	add a,l
	ld l,a
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
	ld l,CH_STACK
	dec [hl]
	jp MusCmd_Next

MusCmd_Length:
	ld a,[de]
	ld l,CH_FIX_LEN
	ld [hl],a
	jp MusCmd_Next

MusCmd_LengthOff:
	ld l,CH_FIX_LEN
	ld [hl],$00
	ret

MusCmd_VibratoDelay:
	call ReadVibratoArgs
	inc de
	ld a,[de]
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

MusCmd_VolAlt:
	ld l,CH_VOL_SET
	ld a,[de]
	and $F0
	ld [hl],a
	ld l,CH_VOL_ALT
	ld [hli],a
	ld a,[de]
	swap a
	and $F0
	ld [hli],a
	jp MusCmd_Next

MusCmd_Vol9:
	ld a,$90
	jr SetVolume

MusCmd_Vol2:
	ld a,$20
	jr SetVolume

MusCmd_Vol7:
	ld a,$70
	jr SetVolume

MusCmd_Vol8:
	ld a,$80
	jr SetVolume

MusCmd_Vol3:
	ld a,$30
	jr SetVolume

MusCmd_Vol6:
	ld a,$60
	jr SetVolume

MusCmd_Vol4:
	ld a,$40

SetVolume:
	ld l,CH_VOL_SET
	ld [hl],a

MusCmd_VolAltOff:
	ld l,CH_VOL_ALT
	ld [hl],$00
	jp MusCmd_Store

MusCmd_Vol:
	ld l,CH_VOL_SET
	ld a,[de]
	swap a
	and $F0
	ld [hl],a
	ld l,CH_VOL_ALT
	ld [hl],$00
	jp MusCmd_Next

MusCmd_Tempo:
	ld c,$00

Snd_466E:
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	jp MusCmd_Next

MusCmd_TempoAdd:
	ld a,[wSndTempo]
	ld c,a
	jr Snd_466E

MusCmd_Transpose:
	ld l,CH_TRANSPOSE
	ld a,[de]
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

; a = wave number: copy 16 bytes of TblWave to the wave RAM
SndLoadWave:
	ld l,a
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,TblWave
	add hl,de
	ld de,_AUD3WAVERAM
	ld bc,$0010
	xor a
	ldh [rNR30],a
	call SndMemCopy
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

; Tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
TblSongTempo:
	db $58, $7A, $7A, $8A, $80, $6A, $7A, $8A	; 0
	db $72, $8A, $6A, $8A, $8A	; 8

; Channel 1-4 sequences per song
TblSong:
	dw Song00_Ch1, Song00_Ch2, Song00_Ch3, Song00_Ch4	; 0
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

Song01_Ch1:
	snd_call_1 Song01_48D5

Song01_47BE:
	snd_call_2 Song01_48BC
	snd_call_1 Song01_4853
	snd_call_2 Song01_48BC
	snd_call_1 Song01_4853
	snd_call_2 Song01_4800
	snd_call_1 Song01_47D9
	snd_call_2 Song01_4800
	snd_call_1 Song01_47D9
	snd_jump Song01_47BE

Song01_47D9:
	snd_duty12_env $74
	note F_3, 8
	snd_call_3 Song01_47E7
	note F_3, 8
	note G_3, 8
	note G_3, 8
	snd_ret

Song01_47E7:
	snd_duty12_env $73
	note F_3, 5
	snd_duty12_env $73
	note F_3, 3
	snd_duty12_env $73
	note E_3, 5
	snd_duty12_env $73
	note F_3, 3
	snd_duty12_env $73
	note E_3, 5
	snd_duty12_env $75
	note F_3, 11
	snd_ret

Song01_4800:
	snd_duty12_env $74
	note A_3, 8
	snd_duty12_env $73
	note A_3, 5
	snd_duty12_env $72
	note A_3, 3
	snd_duty12_env $73
	note G_3, 5
	snd_duty12_env $72
	note A_3, 3
	snd_duty12_env $73
	note G_3, 5
	snd_duty12_env $75
	note C_4, 11
	snd_duty12_env $73
	note A_3, 5
	snd_duty12_env $72
	note A_3, 3
	snd_duty12_env $73
	note G_3, 5
	snd_duty12_env $72
	note A_3, 3
	snd_duty12_env $73
	note G_3, 5
	snd_duty12_env $75
	note D_4, 11
	snd_duty12_env $73
	note A_3, 5
	snd_duty12_env $72
	note A_3, 3
	snd_duty12_env $73
	note G_3, 5
	snd_duty12_env $72
	note A_3, 3
	snd_duty12_env $73
	note G_3, 5
	snd_duty12_env $75
	note C_4, 11
	note C_4, 8
	note G_3, 8
	note G_3, 8
	snd_ret

Song01_4853:
	snd_duty25_env $74
	note A_3, 8
	snd_duty12_env $81
	note C_4, 8
	note B_3, 5
	note C_4, 8
	snd_duty25_env $74
	note G_3, 11
	snd_duty12_env $81
	note C_4, 8
	note B_3, 5
	note C_4, 8
	snd_duty25_env $74
	note A_3, 11
	snd_duty12_env $81
	note C_4, 8
	note B_3, 5
	note C_4, 8
	note D_4, 11
	note C_4, 8
	note B_3, 5
	note C_4, 8
	snd_duty25_env $74
	note A_3, 11
	snd_duty12_env $81
	note C_4, 8
	note B_3, 5
	note C_4, 8
	snd_duty25_env $74
	note G_3, 11
	snd_duty12_env $81
	note C_4, 8
	note B_3, 5
	note C_4, 8
	snd_duty25_env $74
	note A_3, 11
	snd_call_3 Song01_48B3
	snd_duty12_env $73
	note B_3, 8
	snd_duty12_env $45
	note B_3, 8
	snd_duty12_env $73
	note B_3, 8
	snd_duty12_env $71
	note B_3, 3
	note B_3, 3
	note B_3, 2
	snd_ret

Song01_48B3:
	snd_duty12_env $73
	note A_3, 5
	snd_duty12_env $71
	note A_3, 3
	snd_ret

Song01_48BC:
	snd_duty25_env $73
	note A_3, 8
	note A_3, 13
	note A_3, 8
	snd_duty25_env $75
	note A_3, 35
	snd_duty25_env $73
	note A_3, 8
	note A_3, 13
	note A_3, 8
	snd_duty25_env $75
	note G_3, 35
	snd_ret

Song01_48D5:
	snd_duty25_env $72
	note C_4, 8
	note C_4, 8
	note C_4, 5
	note C_4, 8
	snd_duty25_env $77
	note C_4, 35
	snd_ret

Song01_Ch2:
	snd_call_1 Song01_4A08

Song01_48E7:
	snd_call_2 Song01_49EF
	snd_call_1 Song01_497C
	snd_call_2 Song01_49EF
	snd_call_1 Song01_497C
	snd_call_2 Song01_4929
	snd_call_1 Song01_4902
	snd_call_2 Song01_4929
	snd_call_1 Song01_4902
	snd_jump Song01_48E7

Song01_4902:
	snd_duty12_env $74
	note C_3, 8
	snd_call_3 Song01_4910
	note C_3, 8
	note D_3, 8
	note D_3, 8
	snd_ret

Song01_4910:
	snd_duty12_env $73
	note C_3, 5
	snd_duty12_env $73
	note C_3, 3
	snd_duty12_env $73
	note B_2, 5
	snd_duty12_env $73
	note C_3, 3
	snd_duty12_env $73
	note B_2, 5
	snd_duty12_env $75
	note C_3, 11
	snd_ret

Song01_4929:
	snd_duty12_env $74
	note E_3, 8
	snd_duty12_env $73
	note E_3, 5
	snd_duty12_env $71
	note E_3, 3
	snd_duty12_env $73
	note D_3, 5
	snd_duty12_env $71
	note E_3, 3
	snd_duty12_env $73
	note D_3, 5
	snd_duty12_env $75
	note G_3, 11
	snd_duty12_env $73
	note E_3, 5
	snd_duty12_env $71
	note E_3, 3
	snd_duty12_env $73
	note D_3, 5
	snd_duty12_env $71
	note E_3, 3
	snd_duty12_env $73
	note D_3, 5
	snd_duty12_env $75
	note A_3, 11
	snd_duty12_env $73
	note E_3, 5
	snd_duty12_env $71
	note E_3, 3
	snd_duty12_env $73
	note D_3, 5
	snd_duty12_env $71
	note E_3, 3
	snd_duty12_env $73
	note D_3, 5
	snd_duty12_env $75
	note G_3, 11
	note G_3, 8
	note D_3, 8
	note D_3, 8
	snd_ret

Song01_497C:
	snd_duty25_env $74
	note F_3, 8
	snd_duty12_env $35
	rest 4
	note C_4, 8
	note B_3, 5
	note C_4, 4
	snd_duty25_env $74
	note E_3, 11
	snd_duty12_env $35
	rest 4
	note C_4, 8
	note B_3, 5
	note C_4, 4
	snd_duty25_env $74
	note F#3, 11
	snd_duty12_env $35
	rest 4
	note C_4, 8
	note B_3, 5
	note C_4, 8
	note D_4, 11
	note C_4, 8
	note B_3, 5
	note C_4, 4
	snd_duty25_env $74
	note F_3, 11
	snd_duty12_env $35
	rest 4
	note C_4, 8
	note B_3, 5
	note C_4, 4
	snd_duty25_env $74
	note E_3, 11
	snd_duty12_env $35
	rest 4
	note C_4, 8
	note B_3, 5
	note C_4, 4
	snd_duty25_env $74
	note F#3, 11
	snd_call_3 Song01_49E6
	snd_duty12_env $73
	note G#3, 8
	snd_duty12_env $45
	note G#3, 8
	snd_duty12_env $73
	note G#3, 8
	snd_duty12_env $71
	note G#3, 3
	note G#3, 3
	note G#3, 2
	snd_ret

Song01_49E6:
	snd_duty12_env $73
	note F#3, 5
	snd_duty12_env $71
	note F#3, 3
	snd_ret

Song01_49EF:
	snd_duty25_env $73
	note E_3, 8
	note E_3, 13
	note E_3, 8
	snd_duty25_env $75
	note E_3, 35
	snd_duty25_env $73
	note E_3, 8
	note E_3, 13
	note E_3, 8
	snd_duty25_env $75
	note D_3, 35
	snd_ret

Song01_4A08:
	snd_duty25_env $72
	note A_3, 8
	note A_3, 8
	note G_3, 5
	note G_3, 8
	snd_duty25_env $77
	note F#3, 35
	snd_ret

Song01_Ch3:
	snd_duty_len_env40 $F0
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3
	snd_call_1 Song01_4ADD

Song01_4A23:
	snd_call_4 Song01_4AC3
	snd_call_1 Song01_4A93
	snd_call_4 Song01_4AC3
	snd_call_1 Song01_4A93
	snd_call_2 Song01_4A5D
	snd_call_1 Song01_4A3E
	snd_call_2 Song01_4A5D
	snd_call_1 Song01_4A3E
	snd_jump Song01_4A23

Song01_4A3E:
	snd_duty_len_env40 $E0
	note F_2, 8
	snd_call_3 Song01_4A4E
	snd_duty_len_env40 $E0
	note F_2, 8
	note G_2, 8
	note G_2, 8
	snd_ret

Song01_4A4E:
	snd_duty_len_env40 $E0
	note F_2, 8
	note F_2, 8
	snd_duty_len_env40 $F0
	note F_2, 5
	snd_duty_len_env40 $A0
	note F_2, 11
	snd_ret

Song01_4A5D:
	snd_duty_len_env40 $E0
	snd_vol_4
	note A_2, 8
	note A_2, 8
	note A_2, 8
	snd_duty_len_env40 $F0
	note A_2, 5
	snd_duty_len_env40 $A0
	note C_3, 11
	snd_duty_len_env40 $E0
	note A_2, 8
	note A_2, 8
	snd_duty_len_env40 $F0
	note A_2, 5
	snd_duty_len_env40 $A0
	note D_3, 11
	snd_duty_len_env40 $E0
	note A_2, 8
	note A_2, 8
	snd_duty_len_env40 $F0
	note A_2, 5
	snd_duty_len_env40 $A0
	note C_3, 11
	snd_duty_len_env40 $E0
	note C_3, 8
	note G_2, 8
	note G_2, 8
	snd_ret

Song01_4A93:
	snd_call_1 Song01_4AAA
	note D_2, 8
	note D_2, 8
	note D_2, 8
	note D_2, 8
	snd_call_1 Song01_4AAA
	note E_2, 8
	note E_2, 8
	note E_2, 8
	note E_2, 8
	snd_ret

Song01_4AAA:
	note F_2, 8
	note F_2, 8
	note F_2, 8
	note F_2, 8
	note C_3, 8
	note C_3, 8
	note C_3, 8
	note C_3, 8
	note D_2, 8
	note D_2, 8
	note D_2, 8
	note D_2, 8
	snd_ret

Song01_4AC3:
	snd_duty_len_env40 $E0
	snd_vol_4
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note A_2, 5
	note E_2, 3
	note G_2, 5
	note A_2, 3
	note G_2, 5
	note G#2, 3
	snd_ret

Song01_4ADD:
	snd_duty_len_env40 $E0
	snd_vol_4
	note F_2, 8
	note F_2, 8
	note C_3, 5
	note C_3, 8
	note D_3, 11
	note D_3, 8
	note D_3, 8
	note D_3, 8
	snd_ret

Song01_Ch4:
	snd_call_1 Song01_4BA4

Song01_4AF4:
	snd_call_7 Song01_4B88
	snd_call_1 Song01_4B6C
	snd_call_7 Song01_4B88
	snd_call_1 Song01_4B4D
	snd_call_7 Song01_4B88
	snd_call_1 Song01_4B6C
	snd_call_7 Song01_4B88
	snd_call_1 Song01_4B4D
	snd_call_1 Song01_4B3C
	snd_call_6 Song01_4B3C
	snd_call_1 Song01_4B21
	snd_call_1 Song01_4B3C
	snd_call_6 Song01_4B3C
	snd_call_1 Song01_4B21
	snd_jump Song01_4AF4

Song01_4B21:
	snd_duty12_env $81
	note NOISE_3, 3
	note NOISE_3, 3
	note NOISE_3, 2
	note NOISE_5, 3
	note NOISE_5, 3
	note NOISE_5, 2
	note NOISE_7, 3
	note NOISE_7, 3
	note NOISE_7, 2
	note NOISE_9, 3
	note NOISE_9, 3
	note NOISE_9, 2
	snd_ret

Song01_4B3C:
	snd_duty12_env $91
	note NOISE_14, 5
	snd_duty12_env $31
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $31
	note NOISE_1, 3
	snd_ret

Song01_4B4D:
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $31
	note NOISE_1, 3
	snd_vol_6
	note NOISE_1, 5
	snd_vol_3
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $31
	note NOISE_1, 3
	snd_duty12_env $81
	note NOISE_7, 3
	note NOISE_7, 3
	note NOISE_7, 2
	snd_ret

Song01_4B6C:
	snd_duty12_env $A1
	note NOISE_14, 5
	snd_vol_3
	note NOISE_1, 3
	snd_vol_6
	note NOISE_1, 5
	snd_vol_3
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $31
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	note NOISE_7, 3
	snd_ret

Song01_4B88:
	snd_duty12_env $A1
	note NOISE_14, 5
	snd_vol_3
	note NOISE_1, 3
	snd_vol_6
	note NOISE_1, 5
	snd_vol_3
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $31
	note NOISE_1, 3
	snd_vol_6
	note NOISE_1, 5
	snd_vol_3
	note NOISE_1, 3
	snd_ret

Song01_4BA4:
	snd_duty12_env $71
	snd_vol 10
	note NOISE_14, 5
	snd_vol 5
	note NOISE_1, 3
	snd_vol_8
	note NOISE_1, 5
	snd_vol 5
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $51
	note NOISE_1, 3
	snd_vol_8
	note NOISE_1, 5
	snd_duty12_env $72
	note NOISE_7, 3
	snd_duty12_env $A1
	note NOISE_14, 5
	snd_duty12_env $51
	note NOISE_1, 3
	snd_vol_8
	note NOISE_1, 5
	snd_vol 5
	note NOISE_1, 3
	snd_duty12_env $72
	note NOISE_7, 5
	snd_duty12_env $51
	note NOISE_1, 3
	snd_duty12_env $81
	note NOISE_7, 3
	note NOISE_7, 3
	note NOISE_7, 2
	snd_ret

Song02_Ch1:
	snd_call_1 Song02_4D96

Song02_4BE7:
	snd_call_1 Song02_4CB7
	snd_call_2 Song02_4C92
	snd_call_2 Song02_4C65
	snd_call_1 Song02_4CB7
	snd_call_2 Song02_4C92
	snd_call_2 Song02_4C65
	snd_call_2 Song02_4C2F
	snd_call_1 Song02_4C14
	snd_call_2 Song02_4C2F
	snd_call_1 Song02_4C14
	snd_call_4 Song02_4C0B
	snd_jump Song02_4BE7

Song02_4C0B:
	snd_duty25_env $74
	note E_3, 8
	snd_duty25_env $53
	note E_3, 8
	snd_ret

Song02_4C14:
	snd_call_4 Song02_4C24
	snd_call_2 Song02_4C1B
	snd_ret

Song02_4C1B:
	snd_duty25_env $74
	note D_3, 4
	snd_duty25_env $52
	note D_3, 4
	snd_ret

Song02_4C24:
	snd_duty25_env $74
	note D_3, 4
	snd_duty25_env $52
	note D_3, 4
	note D_3, 4
	snd_ret

Song02_4C2F:
	snd_call_1 Song02_4C4A
	snd_duty25_env $74
	note G_3, 8
	note G_3, 8
	snd_duty25_env $75
	note A_3, 16
	snd_call_1 Song02_4C4A
	snd_duty25_env $74
	note G_3, 8
	note G_3, 8
	snd_duty25_env $75
	note F#3, 16
	snd_ret

Song02_4C4A:
	snd_duty25_env $73
	note E_3, 4
	snd_duty25_env $52
	note E_3, 4
	snd_duty25_env $73
	note E_3, 4
	snd_duty25_env $52
	note E_3, 4
	snd_duty25_env $73
	note E_3, 4
	snd_duty25_env $52
	note E_3, 8
	note E_3, 4
	snd_ret

Song02_4C65:
	snd_duty25_env $72
	note D_3, 4
	note D_3, 8
	note D_3, 8
	note D_3, 4
	note D_3, 8
	note D_3, 10
	snd_duty50_env $72
	note F_3, 2
	note F#3, 2
	note G_3, 2
	snd_duty50_env $75
	note A#3, 16
	snd_duty25_env $72
	note D_3, 4
	note D_3, 8
	note D_3, 8
	note D_3, 4
	note D_3, 8
	snd_duty25_env $77
	note C_3, 16
	note C_3, 16
	snd_ret

Song02_4C92:
	snd_duty12_env $82
	note A_2, 8
	note A_2, 8
	note C_3, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note D_3, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note G_3, 8
	note E_3, 8
	snd_duty25_env $74
	note G_3, 8
	note A_3, 8
	snd_duty25_env $77
	note C_4, 16
	snd_ret

Song02_4CB7:
	snd_call_2 Song02_4D4D
	snd_call_1 Song02_4D04
	snd_call_1 Song02_4CC1
	snd_ret

Song02_4CC1:
	snd_duty25_env $75
	note E_3, 18
	snd_duty25_env $42
	note C#4, 2
	note D_4, 2
	note D#4, 2
	snd_duty25_env $72
	note E_4, 4
	note E_4, 4
	snd_duty25_env $74
	note D_4, 16
	snd_duty25_env $42
	note A#3, 2
	note B_3, 2
	note C_4, 2
	note C#4, 2
	snd_duty25_env $72
	note D_4, 4
	note D_4, 4
	snd_duty25_env $74
	note C_4, 16
	snd_duty25_env $42
	note G#3, 2
	note A_3, 2
	note A#3, 2
	note B_3, 2
	snd_duty25_env $72
	note C_4, 4
	note C_4, 4
	snd_duty25_env $75
	note B_3, 12
	note C_4, 12
	note D_4, 8
	snd_ret

Song02_4D04:
	snd_duty25_env $75
	note A_3, 18
	snd_duty25_env $42
	note C#4, 2
	note D_4, 2
	note D#4, 2
	snd_duty25_env $72
	note E_4, 4
	note E_4, 4
	snd_duty25_env $74
	note D_4, 16
	snd_duty25_env $42
	note A#3, 2
	note B_3, 2
	note C_4, 2
	note C#4, 2
	snd_duty25_env $72
	note D_4, 4
	note D_4, 4
	snd_duty25_env $74
	note C_4, 16
	snd_duty25_env $42
	note F_3, 2
	note F#3, 2
	note G_3, 2
	note G#3, 2
	snd_duty25_env $72
	note A_3, 4
	note A_3, 4
	snd_duty12_env $82
	note F_2, 4
	note A_2, 8
	note F_2, 4
	note B_2, 8
	note C_3, 4
	note B_2, 4
	snd_ret

Song02_4D4D:
	snd_duty25_env $75
	note A_3, 18
	snd_duty25_env $42
	note C#4, 2
	note D_4, 2
	note D#4, 2
	snd_duty25_env $72
	note E_4, 4
	note E_4, 4
	snd_duty25_env $74
	note D_4, 16
	snd_duty25_env $42
	note A#3, 2
	note B_3, 2
	note C_4, 2
	note C#4, 2
	snd_duty25_env $72
	note D_4, 4
	note D_4, 4
	snd_duty25_env $74
	note C_4, 16
	snd_duty25_env $42
	note F_3, 2
	note F#3, 2
	note G_3, 2
	note G#3, 2
	snd_duty25_env $72
	note A_3, 4
	note A_3, 4
	snd_duty12_env $82
	note A_2, 4
	note C_3, 8
	note A_2, 4
	note D_3, 8
	note E_3, 4
	note G_3, 4
	snd_ret

Song02_4D96:
	snd_duty25_env $82
	note E_4, 4
	note A_4, 4
	note D_4, 4
	note G_4, 4
	note C_4, 4
	note E_4, 4
	note B_3, 4
	note E_4, 4
	note A_3, 4
	note C_4, 4
	note G_3, 4
	note B_3, 4
	note E_3, 4
	note A_3, 4
	note D_3, 4
	note D#3, 4
	snd_duty25_env $85
	note E_3, 24
	snd_duty25_env $81
	note E_3, 4
	note E_3, 4
	snd_duty25_env $83
	note G_3, 12
	note G_3, 12
	note G#3, 8
	snd_ret

Song02_Ch2:
	snd_call_1 Song02_4F8B

Song02_4DCE:
	snd_call_1 Song02_4EA8
	snd_call_2 Song02_4E7F
	snd_call_2 Song02_4E4C
	snd_call_1 Song02_4EA8
	snd_call_2 Song02_4E7F
	snd_call_2 Song02_4E4C
	snd_call_2 Song02_4E16
	snd_call_1 Song02_4DFB
	snd_call_2 Song02_4E16
	snd_call_1 Song02_4DFB
	snd_call_4 Song02_4DF2
	snd_jump Song02_4DCE

Song02_4DF2:
	snd_duty25_env $74
	note B_2, 8
	snd_duty25_env $53
	note B_2, 8
	snd_ret

Song02_4DFB:
	snd_call_4 Song02_4E0B
	snd_call_2 Song02_4E02
	snd_ret

Song02_4E02:
	snd_duty25_env $74
	note A_2, 4
	snd_duty25_env $52
	note A_2, 4
	snd_ret

Song02_4E0B:
	snd_duty25_env $74
	note A_2, 4
	snd_duty25_env $52
	note A_2, 4
	note A_2, 4
	snd_ret

Song02_4E16:
	snd_call_1 Song02_4E31
	snd_duty25_env $74
	note D_3, 8
	note D_3, 8
	snd_duty25_env $75
	note E_3, 16
	snd_call_1 Song02_4E31
	snd_duty25_env $74
	note D_3, 8
	note D_3, 8
	snd_duty25_env $75
	note C#3, 16
	snd_ret

Song02_4E31:
	snd_duty25_env $73
	note B_2, 4
	snd_duty25_env $52
	note B_2, 4
	snd_duty25_env $73
	note B_2, 4
	snd_duty25_env $52
	note B_2, 4
	snd_duty25_env $73
	note B_2, 4
	snd_duty25_env $52
	note B_2, 8
	note B_2, 4
	snd_ret

Song02_4E4C:
	snd_duty25_env $72
	snd_pan_left
	note G_2, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	note G_2, 10
	snd_duty50_env $47
	snd_pan_right
	rest 3
	note F_3, 2
	note F#3, 2
	note G_3, 4
	snd_duty50_env $75
	note A#3, 11
	snd_pan_left
	snd_duty25_env $72
	note G_2, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	snd_duty25_env $77
	note F_2, 16
	note F_2, 16
	snd_pan_both
	snd_ret

Song02_4E7F:
	snd_duty12_env $47
	snd_pan_right
	rest 5
	note A_2, 8
	note A_2, 8
	note C_3, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note D_3, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note G_3, 8
	note E_3, 3
	snd_pan_both
	snd_duty25_env $74
	note D_3, 8
	note E_3, 8
	snd_duty25_env $77
	note G_3, 16
	snd_ret

Song02_4EA8:
	snd_call_2 Song02_4F40
	snd_call_1 Song02_4EF5
	snd_call_1 Song02_4EB2
	snd_ret

Song02_4EB2:
	snd_duty25_env $75
	note B_2, 18
	snd_duty25_env $42
	note F_3, 2
	note F#3, 2
	note G_3, 2
	snd_duty25_env $72
	note G#3, 4
	note G#3, 4
	snd_duty25_env $74
	note G#3, 16
	snd_duty25_env $42
	note E_3, 2
	note F_3, 2
	note F#3, 2
	note G_3, 2
	snd_duty25_env $72
	note G#3, 4
	note G#3, 4
	snd_duty25_env $74
	note G#3, 16
	snd_duty25_env $42
	note E_3, 2
	note F_3, 2
	note F#3, 2
	note G_3, 2
	snd_duty25_env $72
	note G#3, 4
	note G#3, 4
	snd_duty25_env $75
	note G#3, 12
	note G#3, 12
	note G#3, 8
	snd_ret

Song02_4EF5:
	snd_duty25_env $75
	note F_3, 18
	snd_duty25_env $42
	note A_3, 2
	note A#3, 2
	note B_3, 2
	snd_duty25_env $72
	note C_4, 4
	note C_4, 4
	snd_duty25_env $74
	note B_3, 16
	snd_duty25_env $42
	note G_3, 2
	note G#3, 2
	note A_3, 2
	note A#3, 2
	snd_duty25_env $72
	note B_3, 4
	note B_3, 4
	snd_duty25_env $74
	note A_3, 16
	snd_duty25_env $42
	note C#3, 2
	note D_3, 2
	note D#3, 2
	note E_3, 2
	snd_duty25_env $72
	note F_3, 4
	note F_3, 4
	snd_duty12_env $37
	snd_pan_left
	rest 5
	note F_2, 4
	note A_2, 8
	note F_2, 4
	note B_2, 8
	note C_3, 3
	snd_pan_both
	snd_ret

Song02_4F40:
	snd_duty25_env $75
	note E_3, 18
	snd_duty25_env $42
	note A_3, 2
	note A#3, 2
	note B_3, 2
	snd_duty25_env $72
	note C_4, 4
	note C_4, 4
	snd_duty25_env $74
	note B_3, 16
	snd_duty25_env $42
	note G_3, 2
	note G#3, 2
	note A_3, 2
	note A#3, 2
	snd_duty25_env $72
	note B_3, 4
	note B_3, 4
	snd_duty25_env $74
	note A_3, 16
	snd_duty25_env $42
	note C_3, 2
	note C#3, 2
	note D_3, 2
	note D#3, 2
	snd_duty25_env $72
	note E_3, 4
	note E_3, 4
	snd_duty12_env $37
	snd_pan_right
	rest 5
	note A_2, 4
	note C_3, 8
	note A_2, 4
	note D_3, 8
	note E_3, 3
	snd_pan_both
	snd_ret

Song02_4F8B:
	snd_pan_both
	snd_duty25_env $47
	rest 5
	note E_4, 4
	note A_4, 4
	note D_4, 4
	note G_4, 4
	note C_4, 4
	note E_4, 4
	note B_3, 4
	note E_4, 4
	note A_3, 4
	note C_4, 4
	note G_3, 4
	note B_3, 4
	note E_3, 4
	note A_3, 4
	note D_3, 3
	snd_pan_both
	snd_duty25_env $85
	note B_2, 24
	snd_duty25_env $81
	note B_2, 4
	note B_2, 4
	snd_duty25_env $83
	note D_3, 12
	note D_3, 12
	note D#3, 8
	snd_ret

Song02_Ch3:
	snd_duty_len_env40 $D0
	snd_vibrato_delay 2, 0, 1, 3
	snd_transpose 12
	snd_wave 2
	snd_call_1 Song02_510B

Song02_4FD0:
	snd_call_1 Song02_50A1
	snd_call_2 Song02_5069
	snd_call_2 Song02_5039
	snd_call_1 Song02_50A1
	snd_call_2 Song02_5069
	snd_call_2 Song02_5039
	snd_call_2 Song02_500B
	snd_call_1 Song02_4FF4
	snd_call_2 Song02_500B
	snd_call_1 Song02_4FF4
	snd_call_4 Song02_50AB
	snd_jump Song02_4FD0

Song02_4FF4:
	snd_call_4 Song02_5002
	snd_call_2 Song02_4FFB
	snd_ret

Song02_4FFB:
	snd_vol_4
	note D_2, 4
	snd_vol_6
	note D_2, 4
	snd_ret

Song02_5002:
	snd_vol_4
	note D_2, 4
	snd_vol_6
	note D_2, 4
	note D_2, 4
	snd_ret

Song02_500B:
	snd_call_1 Song02_501E
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	snd_call_1 Song02_501E
	snd_vol_4
	note F#2, 8
	snd_vol_6
	note F#2, 8
	snd_ret

Song02_501E:
	snd_duty_len_env40 $D0
	snd_vol_4
	note E_2, 8
	snd_vol_6
	note E_2, 8
	snd_vol_4
	note E_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note E_2, 4
	note E_2, 4
	snd_duty_len_env40 $D0
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_2, 8
	snd_ret

Song02_5039:
	snd_transpose 0
	snd_duty_len_env40 $E0
	snd_vol_4
	note G_2, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	note G_2, 10
	snd_duty_len_env40 $F0
	note F_2, 2
	note F#2, 2
	note G_2, 2
	snd_duty_len_env40 $A0
	note A#2, 16
	snd_duty_len_env40 $E0
	note G_2, 4
	note G_2, 8
	note G_2, 8
	note G_2, 4
	note G_2, 8
	snd_duty_len_env40 $A0
	note F_2, 16
	note F_2, 16
	snd_ret

Song02_5069:
	snd_transpose 0
	snd_duty_len_env40 $E0
	snd_vol_4
	note A_2, 8
	note A_2, 8
	snd_duty_len_env40 $C0
	note C_3, 8
	snd_duty_len_env40 $E0
	note A_2, 8
	snd_duty_len_env40 $E0
	note A_2, 8
	note A_2, 8
	snd_duty_len_env40 $C0
	note D_3, 8
	snd_duty_len_env40 $E0
	note A_2, 8
	snd_duty_len_env40 $E0
	note A_2, 8
	note A_2, 8
	snd_duty_len_env40 $C0
	note G_3, 8
	snd_duty_len_env40 $E0
	note E_3, 8
	snd_duty_len_env40 $D0
	note G_2, 8
	note A_2, 8
	snd_duty_len_env40 $A0
	note C_3, 16
	snd_ret

Song02_50A1:
	snd_call_2 Song02_50ED
	snd_call_1 Song02_50C8
	snd_call_1 Song02_50B2
	snd_ret

Song02_50AB:
	snd_vol_4
	note E_2, 8
	snd_vol_6
	note E_2, 8
	snd_ret

Song02_50B2:
	snd_transpose 12
	snd_duty_len_env40 $D0
	snd_call_6 Song02_50AB
	snd_vol_4
	note E_2, 12
	note E_2, 12
	note E_2, 8
	snd_ret

Song02_50C1:
	snd_vol_2
	note F_2, 8
	snd_vol_6
	note F_2, 8
	snd_ret

Song02_50C8:
	snd_transpose 0
	snd_duty_len_env40 $D0
	snd_call_6 Song02_50C1
	snd_duty_len_env40 $E0
	note F_2, 4
	snd_duty_len_env40 $D0
	note A_2, 8
	snd_duty_len_env40 $E0
	note F_2, 4
	note B_2, 4
	snd_vol_6
	note F_2, 4
	snd_vol_4
	note C_3, 4
	note B_2, 4
	snd_ret

Song02_50E6:
	snd_vol_2
	note A_2, 8
	snd_vol_6
	note A_2, 8
	snd_ret

Song02_50ED:
	snd_transpose 0
	snd_duty_len_env40 $D0
	snd_call_6 Song02_50E6
	snd_duty_len_env40 $E0
	note A_2, 4
	snd_duty_len_env40 $D0
	note C_3, 8
	snd_duty_len_env40 $E0
	note A_2, 4
	note D_3, 4
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note E_3, 4
	note G_3, 4
	snd_ret

Song02_510B:
	snd_vol_4
	note E_2, 16
	note E_2, 16
	note E_2, 16
	note E_2, 16
	note E_2, 16
	note E_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note E_2, 4
	note E_2, 4
	snd_duty_len_env40 $D0
	snd_vol_4
	note G_2, 12
	note G_2, 12
	note G#2, 8
	snd_ret

Song02_Ch4:
	snd_call_3 Song02_51FA
	snd_call_1 Song02_51DF

Song02_512F:
	snd_call_1 Song02_51D8
	snd_call_8 Song02_51C7
	snd_call_4 Song02_51AA
	snd_call_1 Song02_51D8
	snd_call_8 Song02_51C7
	snd_call_4 Song02_51AA
	snd_call_4 Song02_518C
	snd_call_1 Song02_5173
	snd_call_4 Song02_518C
	snd_call_1 Song02_5173
	snd_call_1 Song02_5153
	snd_jump Song02_512F

Song02_5153:
	snd_duty12_env $81
	note NOISE_14, 8
	snd_duty12_env $32
	note NOISE_1, 8
	snd_vol_7
	note NOISE_7, 8
	snd_vol_3
	note NOISE_1, 8
	snd_vol_7
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song02_5173:
	snd_call_4 Song02_5181
	snd_duty12_env $72
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song02_5181:
	snd_duty12_env $72
	note NOISE_7, 4
	snd_duty12_env $81
	note NOISE_14, 4
	note NOISE_14, 4
	snd_ret

Song02_518C:
	snd_duty12_env $91
	note NOISE_14, 8
	snd_duty12_env $32
	note NOISE_1, 8
	snd_vol_7
	note NOISE_7, 8
	snd_vol_3
	note NOISE_1, 4
	snd_duty12_env $81
	note NOISE_14, 4
	note NOISE_14, 8
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 8
	snd_vol_3
	note NOISE_1, 8
	snd_ret

Song02_51AA:
	snd_duty12_env $81
	note NOISE_14, 4
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 8
	snd_duty12_env $81
	note NOISE_14, 4
	note NOISE_14, 8
	note NOISE_14, 8
	snd_duty12_env $32
	note NOISE_1, 8
	snd_vol_7
	note NOISE_7, 8
	snd_vol_3
	note NOISE_1, 8
	snd_ret

Song02_51C7:
	snd_duty12_env $81
	note NOISE_14, 8
	snd_duty12_env $51
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_7, 8
	snd_duty12_env $22
	note NOISE_7, 8
	snd_ret

Song02_51D8:
	snd_call_1 Song02_51FA
	snd_call_1 Song02_51DF
	snd_ret

Song02_51DF:
	snd_duty12_env $82
	note NOISE_7, 4
	snd_duty12_env $51
	note NOISE_13, 4
	note NOISE_13, 4
	snd_duty12_env $82
	note NOISE_7, 4
	snd_duty12_env $51
	note NOISE_13, 4
	note NOISE_13, 4
	snd_duty12_env $91
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song02_51FA:
	snd_duty12_env $91
	note NOISE_14, 8
	snd_vol_4
	note NOISE_2, 8
	snd_duty12_env $72
	note NOISE_7, 8
	snd_duty12_env $41
	note NOISE_2, 8
	snd_ret

Song08_Ch1:
	snd_vibrato_delay 2, 1, 4, 7
	snd_call_3 Song08_534C
	snd_duty50_env $93
	note A_3, 8
	note G_3, 8
	note F_3, 8
	note E_3, 8

Song08_521C:
	snd_call_1 Song08_52C7
	snd_call_2 Song08_529A
	snd_call_1 Song08_52C7
	snd_call_2 Song08_529A
	snd_duty50_env $71
	snd_call_2 Song08_5230
	snd_jump Song08_521C

Song08_5230:
	snd_vol_9
	note F_4, 4
	note F_4, 2
	snd_length 2
	snd_vol 5
	note F_4
	snd_vol_alt $95
	note G_4
	note F_4
	note F_4
	note G_4
	snd_vol_alt_off
	snd_vol_6
	note F_4
	snd_vol 5
	note F_4
	snd_vol_alt $63
	note F_4
	note F_4
	note G_4
	note F_4
	note F_4
	note G_4
	snd_vol_alt_off
	snd_vol_9
	note A_4
	snd_vol_3
	note F_4
	snd_vol_alt $95
	note A_4
	note A_4
	note A#4
	note A_4
	note A_4
	note A#4
	snd_vol_alt_off
	snd_vol_6
	note A_4
	snd_vol 5
	note A_4
	snd_vol_alt $63
	note A_4
	note A_4
	note A#4
	note A_4
	note A_4
	note A#4
	snd_vol_alt_off
	snd_vol_9
	note E_4
	snd_vol_3
	note A_4
	snd_vol_alt $95
	note E_4
	note E_4
	note F_4
	note E_4
	note G_4
	note F_4
	snd_vol_alt_off
	snd_vol_6
	note E_4
	snd_vol 5
	note G_4
	snd_vol_alt $63
	note E_4
	note E_4
	note F_4
	note E_4
	note G_4
	note F_4
	snd_vol_alt_off
	snd_vol_9
	note D_4
	snd_vol_3
	note G_4
	snd_vol_alt $95
	note D_4
	note D_4
	note E_4
	note D_4
	note E_4
	note E_4
	note F_4
	note E_4
	note F_4
	note F_4
	note G_4
	note F_4
	note G_4
	note G_4
	snd_ret_reset

Song08_529A:
	snd_duty_env_len $00, $81, $80
	snd_call_1 Song08_52A6
	note C#4, 4
	note A_3, 4
	snd_ret

Song08_52A6:
	snd_length 4
	note F_4
	note E_4
	note F_4
	note E_4
	note D_4
	note A_3
	note G_3
	note A_3
	note F_4
	note E_4
	note F_4
	note E_4
	note D_4
	note C_4
	note A_3
	note C_4
	note A_4
	note A#4
	note G_4
	note A_4
	note F_4
	note G_4
	note E_4
	note F_4
	note A_4
	note E_4
	note C#4
	note E_4
	note B_3
	note D_4
	snd_ret_length_off

Song08_52C7:
	snd_duty50_env $81
	snd_call_1 Song08_5339
	snd_transpose_add 5
	snd_call_1 Song08_5339
	snd_transpose_add -5
	snd_call_1 Song08_5339
	snd_call_1 Song08_5326
	snd_call_1 Song08_5339
	snd_transpose_add 5
	snd_call_1 Song08_5339
	snd_transpose_add -5
	snd_call_1 Song08_5313
	snd_call_1 Song08_52EA
	snd_ret

Song08_52EA:
	snd_duty12_env $71
	snd_vibrato_off
	note C_3, 4
	snd_length 2
	note G_3
	snd_vol_4
	note C_3
	snd_vol_alt $74
	note C_4
	note G_3
	note G_3
	note C_4
	note C_4
	note G_3
	note G_4
	note C_4
	note C_4
	note G_4
	note G_4
	note C_4
	note C_5
	note G_4
	note G_4
	note C_5
	note C_5
	note G_4
	note G_5
	note C_5
	note C_5
	note G_5
	note G_5
	note C_5
	note C_6
	note G_5
	note G_5
	note C_6
	snd_ret_reset

Song08_5313:
	snd_length 4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note C_4
	snd_ret_length_off

Song08_5326:
	snd_length 4
	note E_3
	note A_3
	note E_4
	note E_3
	note A_3
	note E_4
	note E_3
	note A_3
	note E_4
	note E_3
	note A_3
	note E_4
	note E_3
	note A_3
	note E_4
	note A_3
	snd_ret_length_off

Song08_5339:
	snd_length 4
	note D_3
	note A_3
	note D_4
	note D_3
	note A_3
	note D_4
	note D_3
	note A_3
	note D_4
	note D_3
	note A_3
	note D_4
	note D_3
	note A_3
	note D_4
	note A_3
	snd_ret_length_off

Song08_534C:
	snd_duty25_env $93
	note A_3, 8
	note A_3, 4
	note A_3, 4
	snd_duty50_env $A1
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note G_3, 4
	snd_ret

Song08_Ch2:
	snd_vibrato_delay 1, 1, 4, 5
	snd_call_3 Song08_5448
	snd_duty25_env $93
	note E_3, 8
	note D_3, 8
	note C_3, 8
	note B_2, 8

Song08_5371:
	snd_call_1 Song08_5403
	snd_call_1 Song08_53EF
	snd_call_1 Song08_5403
	snd_call_1 Song08_53EF
	snd_duty50_env $71
	snd_call_2 Song08_5385
	snd_jump Song08_5371

Song08_5385:
	snd_vol_9
	note D_4, 4
	note D_4, 2
	snd_length 2
	snd_vol 5
	note D_4
	snd_vol_alt $95
	note E_4
	note D_4
	note D_4
	note E_4
	snd_vol_alt_off
	snd_vol_6
	note D_4
	snd_vol 5
	note D_4
	snd_vol_alt $63
	note D_4
	note D_4
	note E_4
	note D_4
	note D_4
	note E_4
	snd_vol_alt_off
	snd_vol_9
	note F_4
	snd_vol_3
	note D_4
	snd_vol_alt $95
	note F_4
	note F_4
	note G_4
	note F_4
	note F_4
	note G_4
	snd_vol_alt_off
	snd_vol_6
	note F_4
	snd_vol 5
	note F_4
	snd_vol_alt $63
	note F_4
	note F_4
	note G_4
	note F_4
	note F_4
	note G_4
	snd_vol_alt_off
	snd_vol_9
	note C_4
	snd_vol_3
	note F_4
	snd_vol_alt $95
	note C_4
	note C_4
	note D_4
	note C_4
	note E_4
	note D_4
	snd_vol_alt_off
	snd_vol_6
	note C_4
	snd_vol 5
	note E_4
	snd_vol_alt $63
	note C_4
	note C_4
	note D_4
	note C_4
	note E_4
	note D_4
	snd_vol_alt_off
	snd_vol_9
	note A#3
	snd_vol_3
	note E_4
	snd_vol_alt $95
	note A#3
	note A#3
	note C_4
	note A#3
	note C_4
	note C_4
	note D_4
	note C_4
	note D_4
	note D_4
	note E_4
	note D_4
	note E_4
	note E_4
	snd_ret_reset

Song08_53EF:
	snd_duty12_env $46
	rest 5
	snd_pan_left
	snd_call_1 Song08_52A6
	note C#4, 3
	rest 5
	snd_pan_right
	snd_call_1 Song08_52A6
	note C#4, 3
	snd_pan_both
	snd_ret

Song08_5403:
	snd_duty50_env $36
	rest 5
	snd_pan_right
	snd_call_1 Song08_5339
	snd_pan_left
	snd_transpose_add 5
	snd_call_1 Song08_5339
	snd_transpose_add -5
	snd_pan_right
	snd_call_1 Song08_5339
	snd_pan_left
	snd_call_1 Song08_5326
	snd_pan_right
	snd_call_1 Song08_5339
	snd_pan_left
	snd_transpose_add 5
	snd_call_1 Song08_5339
	snd_transpose_add -5
	snd_pan_right
	snd_call_1 Song08_5434
	snd_pan_both
	snd_transpose_add 12
	snd_call_1 Song08_52EA
	snd_transpose_add -12
	snd_ret

Song08_5434:
	snd_length 4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	note G_4
	note G_3
	note C_4
	snd_length_off
	note G_4, 3
	snd_ret

Song08_5448:
	snd_duty25_env $93
	note E_3, 8
	note E_3, 4
	note E_3, 4
	note F_3, 3
	snd_duty50_env $65
	snd_pan_right
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note G_3, 1
	snd_pan_both
	snd_ret

Song08_Ch3:
	snd_vibrato_delay 2, 1, 5, 4
	snd_duty_len_env40 $00
	snd_wave 3
	snd_vol_4
	snd_call_3 Song08_5540
	note A_2, 6
	rest 2
	note G_2, 6
	rest 2
	note F_2, 6
	rest 2
	note E_2, 6
	rest 2

Song08_547C:
	snd_duty_len_env40 $00
	snd_wave 3
	snd_vol 4
	snd_call_1 Song08_54DA
	snd_call_2 Song08_54A9
	snd_call_1 Song08_54DA
	snd_call_2 Song08_54A9
	snd_duty_len_env40 $E0
	snd_call_2 Song08_5496
	snd_jump Song08_547C

Song08_5496:
	snd_length 8
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note C_2
	note C_2
	note C_2
	note C_2
	note A#2
	note A#2
	note A#2
	note A#2
	snd_ret_length_off

Song08_54A9:
	note D_2, 10
	rest 2
	note D_2, 3
	rest 1
	note D_2, 12
	rest 4
	note F_2, 10
	rest 2
	note F_2, 3
	rest 1
	note F_2, 12
	rest 4
	note G_2, 10
	rest 2
	note G_2, 3
	rest 1
	note G_2, 12
	rest 4
	note A_2, 10
	rest 2
	note A_2, 3
	rest 1
	note A_2, 12
	rest 4
	snd_ret

Song08_54DA:
	snd_call_1 Song08_552F
	snd_transpose_add 5
	snd_call_1 Song08_552F
	snd_transpose_add -5
	snd_wave 3
	snd_call_1 Song08_552F
	snd_call_1 Song08_5519
	snd_call_1 Song08_552F
	snd_transpose_add 5
	snd_call_1 Song08_552F
	snd_transpose_add -5
	snd_wave 3
	note C_3, 20
	rest 4
	note C_3, 6
	rest 2
	note C_3, 20
	rest 4
	note C_3, 6
	rest 2
	note C_2, 20
	rest 4
	note C_2, 6
	rest 2
	note C_2, 20
	rest 4
	note C_2, 6
	rest 2
	snd_ret

Song08_5519:
	note C#2, 20
	rest 4
	note C#2, 6
	rest 2
	note C#2, 6
	rest 2
	snd_length 4
	note A_2
	note A#2
	note G_2
	note A_2
	note F_2
	note E_2
	snd_length_off
	snd_ret

Song08_552F:
	note D_2, 20
	rest 4
	note E_2, 6
	rest 2
	note F_2, 20
	rest 4
	note D_2, 7
	rest 1
	snd_ret

Song08_5540:
	note A_2, 6
	rest 2
	note A_2, 3
	rest 1
	note A_2, 4
	note A#2, 16
	snd_ret

Song08_Ch4:
	snd_call_3 Song08_559D
	snd_call_1 Song08_558A

Song08_5553:
	snd_call 16, Song08_557A
	snd_call_8 Song08_5567
	snd_call 16, Song08_557A
	snd_call_8 Song08_5567
	snd_call_8 Song08_557A
	snd_jump Song08_5553

Song08_5567:
	snd_duty25_env $71
	note NOISE_14, 8
	snd_vol_3
	note NOISE_2, 4
	snd_vol_7
	note NOISE_14, 4
	snd_duty25_env $63
	note NOISE_7, 8
	snd_duty25_env $31
	note NOISE_2, 8
	snd_ret

Song08_557A:
	snd_duty25_env $71
	note NOISE_14, 8
	snd_vol_3
	note NOISE_2, 8
	snd_duty25_env $63
	note NOISE_7, 8
	snd_duty25_env $31
	note NOISE_2, 8
	snd_ret

Song08_558A:
	snd_duty25_env $71
	note NOISE_14, 8
	snd_duty25_env $62
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song08_559D:
	snd_duty25_env $81
	note NOISE_14, 8
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty25_env $65
	note NOISE_7, 16
	snd_ret

Song09_Ch1:
	snd_call_1 Song09_5647
	snd_call_1 Song09_560A
	snd_call_1 Song09_5647
	snd_call_1 Song09_560A
	snd_call_1 Song09_55FB
	snd_jump Song09_57FB
	; never reached (follows a jump, end or return)
Orphan_55BC:
	snd_duty12_env $91
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	note D#4, 4
	note D_4, 4
	note A#3, 8
	snd_duty12_env $71
	note D#5, 4
	note D_5, 4
	note A#4, 8
	snd_duty12_env $91
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	snd_duty12_env $74
	note F_4, 16
	snd_duty12_env $71
	note D_5, 4
	note D#5, 4
	note F_5, 8
	snd_ret

Song09_55FB:
	snd_duty25_env $72
	note F_4, 4
	note F_4, 8
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note E_4, 32
	snd_ret

Song09_560A:
	snd_duty25_env $73
	note A_4, 12
	note G_4, 12
	note F_4, 16
	snd_duty25_env $92
	note D_4, 4
	note D_4, 4
	note F_4, 8
	note G_4, 8
	snd_duty25_env $73
	note F_4, 12
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note E_4, 8
	snd_duty25_env $92
	note E_4, 4
	note F_4, 4
	note E_4, 4
	note D_4, 4
	note C_4, 8
	snd_duty25_env $73
	note A_4, 12
	note G_4, 12
	note F_4, 16
	snd_duty25_env $92
	note D_4, 4
	note D_4, 4
	note F_4, 8
	note G_4, 8
	snd_ret

Song09_5647:
	snd_duty25_env $72
	note F_4, 4
	note F_4, 8
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note E_4, 8
	snd_duty25_env $92
	note D_4, 4
	note D_4, 4
	note F_4, 8
	note G_4, 8
	snd_ret

Song09_Ch2:
	snd_call_1 Song09_5703
	snd_call_1 Song09_56C0
	snd_call_1 Song09_5703
	snd_call_1 Song09_56C0
	snd_call_1 Song09_56B1
	snd_jump Song09_58F6
	; never reached (follows a jump, end or return)
Orphan_5672:
	snd_duty12_env $46
	rest 5
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	note D#4, 4
	note D_4, 4
	note A#3, 8
	snd_duty12_env $37
	note D#5, 4
	note D_5, 4
	note A#4, 8
	snd_duty12_env $46
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 4
	note D_4, 4
	note A#3, 4
	note D#4, 3
	snd_duty12_env $74
	note D_4, 21
	snd_duty12_env $37
	note D_5, 4
	note D#5, 4
	note F_5, 3
	snd_ret

Song09_56B1:
	snd_duty25_env $72
	note D_4, 4
	note D_4, 8
	note D_4, 8
	note D_4, 8
	note D_4, 4
	note C_4, 32
	snd_ret

Song09_56C0:
	snd_duty25_env $73
	note F_4, 12
	note E_4, 12
	note D_4, 16
	snd_duty25_env $46
	rest 5
	note D_4, 4
	note D_4, 4
	note F_4, 8
	note G_4, 3
	snd_duty25_env $73
	note D_4, 12
	note D_4, 8
	note D_4, 8
	note D_4, 4
	note C_4, 8
	snd_duty25_env $46
	rest 5
	note E_4, 4
	note F_4, 4
	note E_4, 4
	note D_4, 4
	note C_4, 3
	snd_duty25_env $73
	note F_4, 12
	note E_4, 12
	note D_4, 16
	snd_duty25_env $46
	rest 5
	note D_4, 4
	note D_4, 4
	note F_4, 8
	note G_4, 3
	snd_ret

Song09_5703:
	snd_duty25_env $72
	note D_4, 4
	note D_4, 8
	note D_4, 8
	note D_4, 8
	note D_4, 4
	note C_4, 8
	snd_duty25_env $46
	rest 5
	note D_4, 4
	note D_4, 4
	note F_4, 8
	note G_4, 3
	snd_ret

Song09_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 2
	snd_transpose 12
	snd_duty_len_env40 $D0
	snd_call_1 Song09_57B5
	snd_call_1 Song09_5753
	snd_jump Song09_596B
	; never reached (follows a jump, end or return)
Orphan_5732:
	snd_transpose 0
	snd_call_2 Orphan_574C
	snd_call_2 Orphan_5745
	snd_call_4 Orphan_573E
	snd_ret

Orphan_573E:
	snd_vol_4
	note A#2, 8
	snd_vol_6
	note A#3, 8
	snd_ret

Orphan_5745:
	snd_vol_4
	note G#2, 8
	snd_vol_6
	note G#3, 8
	snd_ret

Orphan_574C:
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_ret

Song09_5753:
	snd_transpose 12
	snd_call_4 Song09_57AE
	snd_transpose 0
	snd_call_1 Song09_5795
	snd_transpose 12
	snd_call_4 Song09_57AE
	snd_transpose 0
	snd_call_1 Song09_577C
	snd_transpose 12
	snd_call_4 Song09_57AE
	snd_transpose 0
	snd_call_1 Song09_5795
	snd_transpose 12
	snd_call_4 Song09_57AE
	snd_transpose 0
	snd_call_1 Song09_57B5
	snd_ret

Song09_577C:
	snd_vol_4
	note A#2, 8
	snd_vol_6
	note A#3, 8
	snd_vol_4
	note A#2, 8
	snd_vol_6
	note A#3, 8
	snd_vol_4
	note C_3, 8
	snd_vol_6
	note C_4, 8
	snd_vol_4
	note C_3, 8
	snd_vol_6
	note C_4, 8
	snd_ret

Song09_5795:
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_3, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_3, 8
	snd_ret

Song09_57AE:
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note D_3, 8
	snd_ret

Song09_57B5:
	snd_vol_4
	note A#2, 4
	note A#2, 8
	note A#2, 8
	note A#2, 8
	note A#2, 4
	note C_3, 32
	snd_ret

Song09_Ch4:
	snd_duty25_env $71
	snd_call_1 Song09_57E4
	snd_call_8 Song09_57D4
	snd_call_6 Song09_57D4
	snd_call_1 Song09_57E4
	snd_jump Song09_59CE

Song09_57D4:
	snd_duty25_env $81
	note NOISE_14, 8
	snd_vol_4
	note NOISE_4, 8
	snd_duty25_env $72
	note NOISE_9, 8
	snd_duty25_env $41
	note NOISE_4, 8
	snd_ret

Song09_57E4:
	snd_duty25_env $72
	note NOISE_7, 4
	snd_duty25_env $81
	note NOISE_14, 8
	note NOISE_14, 8
	snd_duty25_env $72
	note NOISE_7, 8
	snd_duty25_env $81
	note NOISE_14, 4
	snd_duty25_env $72
	note NOISE_7, 32
	snd_ret

Song09_57FB:
	snd_call_4 Song09_58EB
	snd_duty50_env $A1
	snd_call_1 Song09_58CA

Song09_5803:
	snd_duty50_env $A3
	snd_call_2 Song09_589D
	snd_duty12_env $A1
	snd_call_1 Song09_583C
	snd_call_1 Song09_581D
	snd_duty12_env $A1
	snd_call_1 Song09_583C
	snd_duty50_env $A1
	snd_call_1 Song09_58CA
	snd_jump Song09_5803

Song09_581D:
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note G_3, 4
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note G_3, 4
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note G_3, 4
	snd_duty12_env $85
	note D_4, 8
	note D_4, 8
	snd_ret

Song09_583C:
	note F_4, 4
	note D_4, 4
	note A#3, 4
	note F_3, 4
	note F_4, 4
	note D_4, 4
	note A#3, 4
	note F_3, 4
	note F_4, 4
	note D_4, 4
	note A#3, 4
	note F_3, 4
	note F_4, 4
	note A#3, 4
	note G_4, 4
	note F_3, 4
	note F_4, 4
	note C_4, 4
	note A_3, 4
	note F_3, 4
	note F_4, 4
	note C_4, 4
	note A_3, 4
	note F_3, 4
	note F_4, 4
	note C_4, 4
	note A_3, 4
	note F_3, 4
	note F_4, 4
	note C_4, 4
	note G_4, 4
	note A_4, 4
	note G_4, 4
	note E_4, 4
	note C_4, 4
	note G_3, 4
	note G_4, 4
	note E_4, 4
	note C_4, 4
	note G_3, 4
	note G_4, 4
	note E_4, 4
	note C_4, 4
	note G_3, 4
	note G_4, 4
	note C_4, 4
	note G_4, 4
	note A_4, 4
	snd_ret

Song09_589D:
	note G_3, 24
	note G_3, 4
	note G_3, 4
	note B_3, 11
	note C_4, 11
	note D_4, 10
	note D_4, 24
	note E_4, 4
	note D_4, 4
	note C_4, 24
	note G_4, 4
	note G_4, 4
	note G_4, 24
	note F_4, 4
	note F_4, 4
	note F_4, 24
	note E_4, 4
	note E_4, 4
	note E_4, 11
	note F_4, 11
	note G_4, 10
	note D_4, 32
	snd_ret

Song09_58CA:
	note G_3, 4
	note C_4, 4
	note G_4, 4
	note C_4, 4
	note G_4, 4
	note C_5, 4
	note G_4, 4
	note C_5, 4
	note G_5, 4
	note C_5, 4
	note G_5, 4
	note C_6, 4
	note G_5, 4
	note C_6, 4
	note G_6, 4
	note $BD, 4
	snd_ret

Song09_58EB:
	snd_duty12_env $91
	note C_4, 8
	snd_duty12_env $72
	note C_4, 4
	note C_4, 4
	snd_ret

Song09_58F6:
	snd_call_4 Song09_5960
	snd_duty50_env $57
	snd_pan_right
	rest 7
	snd_call_1 Song09_593F

Song09_5901:
	snd_pan_left
	snd_duty50_env $57
	snd_call_2 Song09_589D
	snd_duty12_env $66
	snd_pan_right
	snd_call_1 Song09_583C
	snd_call_1 Song09_591F
	snd_pan_left
	snd_duty50_env $57
	snd_call_1 Song09_583C
	snd_pan_right
	snd_duty50_env $57
	snd_call_1 Song09_593F
	snd_jump Song09_5901

Song09_591F:
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note G_3, 4
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note G_3, 4
	note G_4, 4
	note D_4, 4
	note B_3, 1
	snd_pan_both
	snd_duty12_env $85
	note G_3, 8
	note A_3, 8
	rest 7
	snd_ret

Song09_593F:
	note G_3, 4
	note C_4, 4
	note G_4, 4
	note C_4, 4
	note G_4, 4
	note C_5, 4
	note G_4, 4
	note C_5, 4
	note G_5, 4
	note C_5, 4
	note G_5, 4
	note C_6, 4
	note G_5, 4
	note C_6, 4
	note G_6, 4
	note $BD, 4
	snd_ret

Song09_5960:
	snd_duty12_env $91
	note G_3, 8
	snd_duty12_env $72
	note G_3, 4
	note G_3, 4
	snd_ret

Song09_596B:
	snd_wave 2
	snd_transpose 12
	snd_duty_len_env40 $E0
	snd_call_8 Song09_59C5

Song09_5974:
	snd_call_2 Song09_59A6
	snd_call_4 Song09_599D
	snd_call_4 Song09_5994
	snd_call_4 Song09_59C5
	snd_call_3 Song09_59BC
	snd_vol_4
	note G_2, 8
	note A_2, 8
	snd_call_4 Song09_599D
	snd_call_4 Song09_5994
	snd_call_8 Song09_59C5
	snd_jump Song09_5974

Song09_5994:
	snd_vol_4
	note A_2, 8
	snd_vol_4
	note A_2, 4
	note A_2, 4
	snd_ret

Song09_599D:
	snd_vol_4
	note A#2, 8
	snd_vol_4
	note A#2, 4
	note A#2, 4
	snd_ret

Song09_59A6:
	snd_call_4 Song09_59BC
	snd_call_4 Song09_59C5
	snd_call_4 Song09_59B3
	snd_call_4 Song09_59BC
	snd_ret

Song09_59B3:
	snd_vol_4
	note F_2, 8
	snd_vol_4
	note F_2, 4
	note F_2, 4
	snd_ret

Song09_59BC:
	snd_vol_4
	note G_2, 8
	snd_vol_4
	note G_2, 4
	note G_2, 4
	snd_ret

Song09_59C5:
	snd_vol_4
	note C_3, 8
	snd_vol_4
	note C_3, 4
	note C_3, 4
	snd_ret

Song09_59CE:
	snd_duty12_env $C1

Song09_59D0:
	snd_vol 12
	note NOISE_14, 8
	snd_vol 5
	note NOISE_2, 4
	note NOISE_2, 4
	snd_duty12_env $74
	note NOISE_5, 8
	snd_duty12_env $51
	note NOISE_2, 4
	note NOISE_2, 4
	snd_jump Song09_59D0

Song10_Ch1:
	snd_duty50_env $38
	snd_slide 0, 1, 77, 7, 0
	note A_2, 48
	snd_call_4 Song10_5A84
	snd_call_2 Song10_5A46
	snd_call_1 Song10_59FB
	snd_end

Song10_59FB:
	snd_call_1 Song10_5A15
	snd_call_1 Song10_5A84
	snd_call_2 Song10_5A77
	snd_call_1 Song10_5A84
	snd_call_1 Song10_5A15
	snd_call_1 Song10_5A84
	snd_call_2 Song10_5A77
	snd_duty12_env $92
	note A_3, 6
	snd_ret

Song10_5A15:
	snd_duty12_env $72
	note C_4, 6
	snd_duty12_env $61
	note C_4, 2
	note C_4, 2
	note C_4, 2
	snd_duty12_env $72
	note C_4, 6
	snd_duty12_env $61
	note C_4, 2
	note D_4, 2
	note E_4, 2
	snd_duty12_env $72
	note D_4, 6
	snd_duty12_env $61
	note D_4, 2
	note D_4, 2
	note D_4, 2
	snd_duty12_env $72
	note B_3, 6
	snd_duty12_env $61
	note B_3, 2
	note C_4, 2
	note B_3, 2
	snd_ret

Song10_5A46:
	snd_call_1 Song10_5A84
	snd_duty12_env $72
	note C_4, 6
	snd_duty12_env $61
	note C_4, 2
	note C_4, 2
	note C_4, 2
	snd_duty12_env $72
	note B_3, 6
	snd_duty12_env $61
	note B_3, 2
	note B_3, 2
	note B_3, 2
	snd_duty12_env $72
	note G_3, 6
	snd_duty12_env $61
	note G_3, 2
	note G_3, 2
	note G_3, 2
	snd_call_1 Song10_5A84
	snd_call_1 Song10_5A77
	snd_call_2 Song10_5A84
	snd_ret

Song10_5A77:
	snd_duty12_env $72
	note A_3, 6
	snd_duty12_env $61
	note G_3, 2
	note G_3, 2
	note G_3, 2
	snd_ret

Song10_5A84:
	snd_duty12_env $72
	note A_3, 6
	snd_duty12_env $61
	note A_3, 2
	note A_3, 2
	note A_3, 2
	snd_ret

Song10_Ch2:
	snd_duty50_env $18
	snd_slide 0, 1, 77, 7, 0
	note E_3, 48
	snd_call_4 Song10_5B2E
	snd_call_2 Song10_5AF0
	snd_call_1 Song10_5AA5
	snd_end

Song10_5AA5:
	snd_call_1 Song10_5ABF
	snd_call_1 Song10_5B2E
	snd_call_2 Song10_5B21
	snd_call_1 Song10_5B2E
	snd_call_1 Song10_5ABF
	snd_call_1 Song10_5B2E
	snd_call_2 Song10_5B21
	snd_duty12_env $92
	note E_3, 6
	snd_ret

Song10_5ABF:
	snd_duty12_env $72
	note A_3, 6
	snd_duty12_env $61
	note A_3, 2
	note A_3, 2
	note A_3, 2
	snd_duty12_env $72
	note A_3, 6
	snd_duty12_env $61
	note A_3, 2
	note B_3, 2
	note C_4, 2
	snd_duty12_env $72
	note B_3, 6
	snd_duty12_env $61
	note B_3, 2
	note B_3, 2
	note B_3, 2
	snd_duty12_env $72
	note G_3, 6
	snd_duty12_env $61
	note G_3, 2
	note A_3, 2
	note G_3, 2
	snd_ret

Song10_5AF0:
	snd_call_1 Song10_5B2E
	snd_duty12_env $72
	note A_3, 6
	snd_duty12_env $61
	note A_3, 2
	note A_3, 2
	note A_3, 2
	snd_duty12_env $72
	note G_3, 6
	snd_duty12_env $61
	note G_3, 2
	note G_3, 2
	note G_3, 2
	snd_duty12_env $72
	note D_3, 6
	snd_duty12_env $81
	note D_3, 2
	note D_3, 2
	note D_3, 2
	snd_call_1 Song10_5B2E
	snd_call_1 Song10_5B21
	snd_call_2 Song10_5B2E
	snd_ret

Song10_5B21:
	snd_duty12_env $72
	note E_3, 6
	snd_duty12_env $81
	note D_3, 2
	note D_3, 2
	note D_3, 2
	snd_ret

Song10_5B2E:
	snd_duty12_env $72
	note E_3, 6
	snd_duty12_env $61
	note E_3, 2
	note E_3, 2
	note E_3, 2
	snd_ret

Song10_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 2
	snd_vol_4
	snd_transpose 12
	snd_call_8 Song10_5BBA
	snd_call_2 Song10_5BA1
	snd_call_1 Song10_5B4F
	snd_end

Song10_5B4F:
	snd_call_2 Song10_5B92
	snd_call_2 Song10_5B83
	snd_call_1 Song10_5BBA
	snd_call_2 Song10_5BAB
	snd_call_1 Song10_5B73
	snd_call_1 Song10_5B79
	snd_call_2 Song10_5B92
	snd_call_2 Song10_5B83
	snd_call_1 Song10_5BBA
	snd_call_2 Song10_5BAB
	snd_call_1 Song10_5B73
	rest 6
	snd_ret

Song10_5B73:
	snd_duty_len_env40 $E0
	snd_vol_4
	note A_2, 6
	snd_ret

Song10_5B79:
	snd_duty_len_env40 $F0
	note A_2, 2
	snd_vol_6
	note A_2, 2
	note A_2, 2
	snd_ret

Song10_5B83:
	snd_duty_len_env40 $E0
	snd_vol_4
	note E_2, 6
	snd_duty_len_env40 $F0
	note E_2, 2
	snd_vol_6
	note E_2, 2
	note E_2, 2
	snd_ret

Song10_5B92:
	snd_duty_len_env40 $E0
	snd_vol_4
	note D_2, 6
	snd_duty_len_env40 $F0
	note D_2, 2
	snd_vol_6
	note D_2, 2
	note D_2, 2
	snd_ret

Song10_5BA1:
	snd_call_5 Song10_5BBA
	snd_call_1 Song10_5BAB
	snd_call_2 Song10_5BBA
	snd_ret

Song10_5BAB:
	snd_duty_len_env40 $E0
	snd_vol_4
	note A_2, 6
	snd_duty_len_env40 $F0
	note G_2, 2
	snd_vol_6
	note G_2, 2
	note G_2, 2
	snd_ret

Song10_5BBA:
	snd_duty_len_env40 $E0
	snd_vol_4
	note A_2, 6
	snd_duty_len_env40 $F0
	note A_2, 2
	snd_vol_6
	note A_2, 2
	note A_2, 2
	snd_ret

Song10_Ch4:
	snd_duty12_env $71
	snd_call_3 Song10_5C1B
	snd_call_1 Song10_5BED
	snd_call_7 Song10_5C1B
	snd_call_1 Song10_5BED
	snd_call_7 Song10_5C1B
	snd_call_1 Song10_5BDE
	snd_end

Song10_5BDE:
	snd_vol_8
	note NOISE_13, 6
	snd_vol_6
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 2
	snd_duty12_env $62
	note NOISE_7, 6
	snd_ret

Song10_5BED:
	snd_vol_8
	note NOISE_13, 6
	snd_vol_3
	note NOISE_2, 2
	note NOISE_1, 2
	note NOISE_2, 2
	snd_duty12_env $62
	note NOISE_7, 6
	snd_duty12_env $71
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 2
	snd_ret
	; never reached (follows a jump, end or return)
Orphan_5C04:
	snd_vol_8
	note NOISE_13, 6
	snd_vol_3
	note NOISE_2, 2
	note NOISE_1, 2
	note NOISE_2, 2
	snd_duty12_env $62
	note NOISE_7, 6
	snd_duty12_env $51
	note NOISE_13, 2
	note NOISE_13, 2
	note NOISE_13, 2
	snd_ret

Song10_5C1B:
	snd_vol_8
	note NOISE_13, 6
	snd_vol_3
	note NOISE_2, 2
	note NOISE_1, 2
	note NOISE_2, 2
	snd_duty12_env $62
	note NOISE_7, 6
	snd_duty12_env $31
	note NOISE_2, 2
	note NOISE_1, 2
	note NOISE_2, 2
	snd_ret

Song07_Ch1:
	snd_call 2, Song07_5CD3
	snd_duty25_env $84
	snd_call 2, Song07_5C95
	snd_duty50_env $A2
	snd_vibrato_delay 1, 1, 1, 2
	snd_call 1, Song07_5C7C
	note A_3, 32
	snd_call 1, Song07_5C7C
	note A_3, 24
	note G_3, 4
	note A_3, 4
	snd_call 4, Song07_5C5A
	snd_jump Song07_Ch1

Song07_5C5A:
	snd_length 8
	snd_duty25_env $93
	note B_3
	snd_vol_6
	note B_3
	snd_vol_4
	note B_3
	snd_vol_9
	note G_3
	snd_vol_6
	note G_3
	snd_vol_4
	note G_3
	note G_3
	note G_3
	snd_vol_9
	note A_3
	snd_vol_6
	note A_3
	snd_vol_4
	note A_3
	snd_vol_9
	note D_4
	snd_vol_6
	note D_4
	snd_vol_4
	note D_4
	snd_vol_9
	note C#4
	snd_vol_6
	note C#4
	snd_ret

Song07_5C7C:
	note C_3, 12
	note C_3, 4
	note C_3, 8
	note G_3, 8
	note F#3, 8
	note G_3, 8
	note F#3, 8
	note D_3, 8
	note C_3, 12
	note C_3, 4
	note C_3, 8
	note G_3, 8
	snd_ret

Song07_5C95:
	note E_3, 12
	note E_3, 4
	note E_3, 8
	snd_call 1, Song07_5CBE
	note A_3, 12
	note A_3, 4
	note G_3, 40
	note D_3, 8
	note E_3, 12
	note E_3, 4
	note E_3, 8
	snd_call 1, Song07_5CBE
	note D_3, 12
	note D_3, 4
	note D_3, 8
	note E_3, 8
	note G_3, 16
	note D_3, 16
	snd_ret

Song07_5CBE:
	snd_duty12_env $31
	snd_length 4
	note E_4
	note E_4
	snd_vol_6
	note E_4
	note E_4
	snd_vol_3
	note E_4
	note E_4
	snd_vol_6
	note E_4
	note E_4
	snd_vol_3
	note E_4
	note E_4
	snd_duty25_env $84
	snd_ret_length_off

Song07_5CD3:
	snd_call 1, Song07_5CF6
	snd_call 1, Song07_5CED
	snd_call 1, Song07_5CF6
	snd_call 1, Song07_5CE4
	snd_ret

Song07_5CE4:
	snd_duty25_env $91
	note A_3, 4
	snd_duty25_env $52
	note A_3, 4
	snd_ret

Song07_5CED:
	snd_duty25_env $91
	note D_3, 4
	snd_duty25_env $52
	note D_3, 4
	snd_ret

Song07_5CF6:
	snd_duty25_env $91
	snd_length 4
	note E_3
	snd_duty_env_len $40, $52, $80
	note E_3
	snd_duty25_env $23
	note E_3
	snd_duty25_env $91
	note E_3
	note E_3
	snd_duty25_env $52
	note E_3
	snd_duty25_env $91
	note D_3
	snd_duty25_env $52
	note D_3
	snd_duty25_env $91
	note E_3
	snd_duty25_env $52
	note E_3
	snd_duty25_env $91
	note F#3
	snd_duty25_env $52
	note F#3
	snd_duty25_env $91
	note G_3
	snd_duty25_env $52
	note G_3
	snd_ret_length_off

Song07_Ch2:
	snd_transpose 0
	snd_transpose_add -5
	snd_call 2, Song07_5CD3
	snd_duty25_env $84
	snd_call 2, Song07_5C95
	snd_transpose 0
	snd_duty50_env $67
	snd_vibrato_delay 2, 1, 7, 4
	rest 7
	snd_pan_right
	snd_call 1, Song07_5C7C
	note A_3, 32
	snd_pan_left
	snd_call 1, Song07_5C7C
	note A_3, 24
	note G_3, 1
	snd_pan_both
	snd_call 4, Song07_5D54
	snd_jump Song07_Ch2

Song07_5D54:
	snd_length 8
	snd_duty25_env $93
	note F#3
	snd_vol_6
	note F#3
	snd_vol_4
	note F#3
	snd_vol_9
	note D_3
	snd_vol_6
	note D_3
	snd_vol_4
	note D_3
	note D_3
	note D_3
	snd_vol_9
	note E_3
	snd_vol_6
	note E_3
	snd_vol_4
	note E_3
	snd_vol_9
	note A_3
	snd_vol_6
	note A_3
	snd_vol_4
	note A_3
	snd_vol_9
	note A_3
	snd_vol_6
	note A_3
	snd_ret_length_off

Song07_Ch3:
	snd_vibrato_delay 2, 1, 5, 4
	snd_duty_env_len $D0, $40, $40
	snd_wave 3
	snd_vol_4

Song07_5D82:
	snd_call 2, Song07_5E3A
	snd_call 2, Song07_5DEC
	snd_vol_4
	snd_call 1, Song07_5DBD
	snd_call 2, Song07_5D97
	snd_vol_4
	snd_jump Song07_5D82

Song07_5D97:
	snd_length 8
	snd_call 8, Song07_5DB8
	snd_vol_4
	note B_2
	snd_vol_6
	note E_2
	snd_vol_4
	note F#2
	snd_vol_6
	note G_2
	snd_call 2, Song07_5DAE
	snd_call 4, Song07_5DB3
	snd_ret_length_off

Song07_5DAE:
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	snd_ret

Song07_5DB3:
	snd_vol_4
	note A_2
	snd_vol_6
	note A_2
	snd_ret

Song07_5DB8:
	snd_vol_4
	note B_2
	snd_vol_6
	note B_2
	snd_ret

Song07_5DBD:
	snd_call 1, Song07_5DD3
	snd_length 8
	note F#2
	note F#2
	note G_2
	note F#2
	snd_length_off
	snd_call 1, Song07_5DD3
	snd_length 8
	note D_2
	note D_2
	note D_2
	note D_2
	snd_ret_length_off

Song07_5DD3:
	note C_2, 8
	rest 4
	note C_2, 4
	snd_length 8
	note C_2
	note C_2
	note D_2
	note D_2
	note D_2
	note D_2
	note E_2
	snd_length_off
	rest 4
	note E_2, 4
	note E_2, 8
	note E_2, 8
	snd_ret

Song07_5DEC:
	snd_call 1, Song07_5E25
	snd_call 1, Song07_5E11
	snd_call 1, Song07_5E25
	snd_call 1, Song07_5DFD
	snd_ret

Song07_5DFD:
	snd_vol_4
	note D_2, 8
	rest 4
	note D_2, 4
	snd_length 8
	note D_2
	note E_2
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	snd_vol_4
	note D_2
	snd_vol_6
	note D_2
	snd_ret_length_off

Song07_5E11:
	snd_vol_4
	note E_2, 8
	rest 4
	note E_2, 4
	snd_length 8
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	note D_2
	snd_ret_length_off

Song07_5E25:
	snd_vol_4
	note E_2, 8
	rest 4
	note E_2, 4
	snd_length 8
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	snd_ret_length_off

Song07_5E3A:
	note E_2, 8
	rest 4
	note E_2, 4
	snd_length 8
	note E_2
	note D_2
	note E_2
	note F#2
	note G_2
	note D_2
	note E_2
	snd_pan_both
	snd_length_off
	rest 4
	note E_2, 4
	snd_length 8
	note E_2
	note D_2
	note E_2
	note F#2
	note G_2
	note A_2
	snd_ret_length_off

Song07_Ch4:
	snd_call 4, Song07_5E7B
	snd_call 8, Song07_5E7B
	snd_call 4, Song07_5E7B
	snd_call 16, Song07_5E6B
	snd_jump Song07_Ch4

Song07_5E6B:
	snd_duty25_env $81
	note NOISE_14, 8
	snd_vol_3
	note NOISE_2, 8
	snd_duty25_env $53
	note NOISE_7, 8
	snd_duty25_env $71
	note NOISE_14, 8
	snd_ret

Song07_5E7B:
	snd_duty25_env $81
	note NOISE_14, 8
	snd_vol_3
	note NOISE_2, 4
	snd_vol_8
	note NOISE_14, 4
	snd_length 8
	snd_duty25_env $53
	note NOISE_7
	snd_duty25_env $71
	note NOISE_14
	note NOISE_14
	snd_vol_3
	note NOISE_2
	snd_duty25_env $53
	note NOISE_7
	snd_duty25_env $31
	note NOISE_2
	snd_ret_length_off

Song03_Ch1:
	snd_pan_both
	snd_call_1 Song03_60A2

Song03_5E9B:
	snd_call_2 Song03_608E
	snd_call_1 Song03_607F
	snd_call_1 Song03_600B
	snd_call_1 Song03_5FEF
	snd_call_2 Song03_5FD3
	snd_call_1 Song03_5FB2
	snd_call_3 Song03_5F70
	snd_call_1 Song03_5F3A
	snd_pan_both
	snd_call_2 Song03_5F03
	snd_call_1 Song03_5EF0
	snd_call_1 Song03_5ED3
	snd_call_1 Song03_5EC9
	snd_call_3 Song03_5F70
	snd_call_1 Song03_5F3A
	snd_jump Song03_5E9B

Song03_5EC9:
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5EFA
	snd_call_1 Song03_5FB2
	snd_ret

Song03_5ED3:
	snd_transpose 5
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5EFA
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5F10
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5EFA
	snd_call_1 Song03_5F1B
	snd_transpose 0
	snd_call_1 Song03_5F10
	snd_ret

Song03_5EF0:
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5EFA
	snd_call_1 Song03_605E
	snd_ret

Song03_5EFA:
	snd_duty25_env $73
	note D_3, 8
	snd_duty25_env $53
	note C_3, 8
	snd_ret

Song03_5F03:
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5EFA
	snd_call_1 Song03_5F1B
	snd_call_1 Song03_5F10
	snd_ret

Song03_5F10:
	rest 8
	snd_duty25_env $72
	note C_3, 4
	snd_duty25_env $52
	note C#3, 4
	snd_ret

Song03_5F1B:
	snd_duty25_env $73
	note D_3, 8
	snd_duty_env_len $50, $53, $80
	note D_3, 8
	snd_duty25_env $73
	note F_3, 8
	snd_duty_env_len $50, $53, $80
	note D_3, 8
	snd_duty25_env $73
	note G_3, 8
	snd_duty_env_len $50, $53, $80
	note F_3, 8
	snd_ret

Song03_5F3A:
	snd_pan_both
	snd_duty50_env $72
	note A_3, 8
	note A_3, 8
	snd_pan_left
	snd_duty50_env $44
	note A_3, 8
	snd_pan_right
	snd_duty50_env $26
	note A_3, 8
	snd_pan_both
	snd_duty50_env $72
	note G_3, 8
	note G_3, 8
	snd_pan_left
	snd_duty50_env $44
	note G_3, 8
	snd_pan_both
	snd_duty50_env $72
	note G_3, 8
	snd_pan_left
	snd_duty50_env $44
	note G_3, 8
	snd_pan_right
	snd_duty50_env $26
	note G_3, 8
	rest 40
	snd_pan_both
	snd_duty25_env $72
	note C_3, 4
	note C#3, 4
	snd_ret

Song03_5F70:
	snd_pan_both
	snd_duty50_env $72
	note A_3, 8
	note A_3, 8
	snd_pan_left
	snd_duty50_env $44
	note A_3, 8
	snd_pan_right
	snd_duty50_env $26
	note A_3, 8
	snd_pan_both
	snd_duty50_env $72
	note G_3, 8
	note G_3, 8
	snd_pan_left
	snd_duty50_env $44
	note G_3, 8
	snd_pan_right
	snd_duty50_env $26
	note G_3, 8
	snd_pan_both
	snd_duty50_env $72
	note C_4, 8
	note C_4, 8
	snd_pan_left
	snd_duty50_env $44
	note C_4, 8
	snd_pan_both
	snd_duty50_env $72
	note A_3, 8
	snd_pan_right
	snd_duty50_env $44
	note A_3, 8
	snd_pan_both
	snd_duty50_env $72
	note A_3, 8
	note G_3, 8
	note G#3, 8
	snd_ret

Song03_5FB2:
	snd_duty25_env $72
	note D_3, 8
	snd_duty25_env $52
	note D_3, 8
	snd_duty25_env $72
	note E_3, 8
	snd_duty25_env $52
	note E_3, 8
	snd_duty25_env $72
	note F_3, 8
	snd_duty25_env $52
	note F_3, 8
	snd_duty25_env $72
	note G_3, 8
	snd_duty25_env $52
	note G#3, 8
	snd_ret

Song03_5FD3:
	snd_pan_both
	snd_duty50_env $71
	note D_4, 4
	note D_4, 4
	snd_pan_left
	snd_duty50_env $42
	note D_4, 4
	snd_pan_both
	snd_duty50_env $71
	note D_4, 4
	snd_pan_right
	snd_duty50_env $42
	note D_4, 4
	snd_pan_left
	snd_duty50_env $24
	note D_4, 12
	snd_ret

Song03_5FEF:
	snd_call_1 Song03_604A
	snd_duty50_env $81
	note F_4, 8
	note E_4, 8
	note C_4, 32
	snd_call_1 Song03_604A
	snd_duty50_env $81
	note F_4, 8
	note E_4, 8
	note F_4, 8
	note E_4, 16
	snd_call_1 Song03_60A2
	snd_ret

Song03_600B:
	snd_call_1 Song03_604A
	snd_call_1 Song03_6031
	snd_call_1 Song03_604A
	snd_call_1 Song03_6018
	snd_ret

Song03_6018:
	snd_duty12_env $82
	note A#2, 8
	snd_duty12_env $62
	note G_2, 8
	snd_duty12_env $82
	note C_3, 8
	snd_duty12_env $62
	note A#2, 16
	snd_duty12_env $82
	note F_2, 4
	snd_duty12_env $62
	note F#2, 4
	snd_ret

Song03_6031:
	snd_duty12_env $82
	note A#2, 8
	snd_duty12_env $62
	note G_2, 8
	snd_duty12_env $82
	note C_3, 8
	snd_duty12_env $62
	note A#2, 8
	snd_duty12_env $82
	note G_2, 8
	snd_duty12_env $62
	note F_2, 8
	snd_ret

Song03_604A:
	snd_duty50_env $71
	note G_4, 4
	snd_pan_left
	snd_duty50_env $42
	note G_4, 4
	snd_pan_right
	snd_duty50_env $24
	note G_4, 4
	snd_pan_both
	snd_duty50_env $71
	note G_4, 4
	snd_ret

Song03_605E:
	snd_duty25_env $72
	note D_3, 8
	snd_duty25_env $52
	note D_3, 8
	snd_duty25_env $72
	note E_3, 8
	snd_duty25_env $52
	note E_3, 8
	snd_duty25_env $72
	note F_3, 8
	snd_duty25_env $52
	note F_3, 8
	snd_duty25_env $72
	note F#3, 8
	snd_duty25_env $52
	note F#3, 8
	snd_ret

Song03_607F:
	snd_call_1 Song03_60AB
	snd_duty12_env $82
	note D_2, 8
	snd_duty12_env $62
	note C_2, 8
	snd_call_1 Song03_605E
	snd_ret

Song03_608E:
	snd_call_1 Song03_60AB
	snd_duty12_env $82
	note D_2, 8
	snd_duty12_env $62
	note C_2, 8
	snd_call_1 Song03_60AB
	rest 8
	snd_call_1 Song03_60A2
	snd_ret

Song03_60A2:
	snd_duty12_env $82
	note C_2, 4
	snd_duty12_env $62
	note C#2, 4
	snd_ret

Song03_60AB:
	snd_duty12_env $82
	note D_2, 8
	snd_duty12_env $62
	note D_2, 8
	snd_duty12_env $82
	note F_2, 8
	snd_duty12_env $62
	note D_2, 8
	snd_duty12_env $82
	note G_2, 8
	snd_duty12_env $62
	note F_2, 8
	snd_ret

Song03_Ch2:
	snd_pan_left
	snd_call_1 Song03_62C4

Song03_60C8:
	snd_call_2 Song03_62AE
	snd_pan_both
	snd_call_1 Song03_6271
	snd_call_2 Song03_6241
	snd_call_1 Song03_621D
	snd_call_2 Song03_6201
	snd_call_1 Song03_61E0
	snd_call_3 Song03_619E
	snd_call_1 Song03_6168
	snd_pan_both
	snd_call_2 Song03_6131
	snd_call_1 Song03_611E
	snd_call_1 Song03_6101
	snd_call_1 Song03_60F7
	snd_call_3 Song03_619E
	snd_call_1 Song03_6168
	snd_jump Song03_60C8

Song03_60F7:
	snd_call_1 Song03_6149
	snd_call_1 Song03_6128
	snd_call_1 Song03_61E0
	snd_ret

Song03_6101:
	snd_transpose 5
	snd_call_1 Song03_6149
	snd_call_1 Song03_6128
	snd_call_1 Song03_6149
	snd_call_1 Song03_613E
	snd_call_1 Song03_6149
	snd_call_1 Song03_6128
	snd_call_1 Song03_6149
	snd_transpose 0
	snd_call_1 Song03_613E
	snd_ret

Song03_611E:
	snd_call_1 Song03_6149
	snd_call_1 Song03_6128
	snd_call_1 Song03_627A
	snd_ret

Song03_6128:
	snd_duty25_env $73
	note A_2, 8
	snd_duty25_env $53
	note G_2, 8
	snd_ret

Song03_6131:
	snd_call_1 Song03_6149
	snd_call_1 Song03_6128
	snd_call_1 Song03_6149
	snd_call_1 Song03_613E
	snd_ret

Song03_613E:
	rest 8
	snd_duty25_env $72
	note G_2, 4
	snd_duty25_env $52
	note A_2, 4
	snd_ret

Song03_6149:
	snd_duty25_env $73
	note A_2, 8
	snd_duty_env_len $50, $53, $80
	note A_2, 8
	snd_duty25_env $73
	note C_3, 8
	snd_duty_env_len $50, $53, $80
	note A_2, 8
	snd_duty25_env $73
	note D_3, 8
	snd_duty_env_len $50, $53, $80
	note C_3, 8
	snd_ret

Song03_6168:
	snd_pan_both
	snd_duty50_env $72
	note E_3, 8
	note E_3, 8
	snd_pan_left
	snd_duty50_env $44
	note E_3, 8
	snd_pan_right
	snd_duty50_env $26
	note E_3, 8
	snd_pan_both
	snd_duty50_env $72
	note D_3, 8
	note D_3, 8
	snd_pan_left
	snd_duty50_env $44
	note D_3, 8
	snd_pan_both
	snd_duty50_env $72
	note D_3, 8
	snd_pan_left
	snd_duty50_env $44
	note D_3, 8
	snd_pan_right
	snd_duty50_env $26
	note D_3, 8
	rest 40
	snd_pan_both
	snd_duty25_env $72
	note G_2, 4
	note G#2, 4
	snd_ret

Song03_619E:
	snd_pan_both
	snd_duty50_env $72
	note E_3, 8
	note E_3, 8
	snd_pan_left
	snd_duty50_env $44
	note E_3, 8
	snd_pan_right
	snd_duty50_env $26
	note E_3, 8
	snd_pan_both
	snd_duty50_env $72
	note D_3, 8
	note D_3, 8
	snd_pan_left
	snd_duty50_env $44
	note D_3, 8
	snd_pan_right
	snd_duty50_env $26
	note D_3, 8
	snd_pan_both
	snd_duty50_env $72
	note G_3, 8
	note G_3, 8
	snd_pan_left
	snd_duty50_env $44
	note G_3, 8
	snd_pan_both
	snd_duty50_env $72
	note E_3, 8
	snd_pan_right
	snd_duty50_env $44
	note E_3, 8
	snd_pan_both
	snd_duty50_env $72
	note E_3, 8
	note D_3, 8
	note D#3, 8
	snd_ret

Song03_61E0:
	snd_duty25_env $72
	note A_2, 8
	snd_duty25_env $52
	note A_2, 8
	snd_duty25_env $72
	note B_2, 8
	snd_duty25_env $52
	note B_2, 8
	snd_duty25_env $72
	note C_3, 8
	snd_duty25_env $52
	note C_3, 8
	snd_duty25_env $72
	note D_3, 8
	snd_duty25_env $52
	note D#3, 8
	snd_ret

Song03_6201:
	snd_pan_both
	snd_duty50_env $71
	note A_3, 4
	note A_3, 4
	snd_pan_left
	snd_duty50_env $42
	note A_3, 4
	snd_pan_both
	snd_duty50_env $71
	note A_3, 4
	snd_pan_right
	snd_duty50_env $42
	note A_3, 4
	snd_pan_left
	snd_duty50_env $24
	note A_3, 12
	snd_ret

Song03_621D:
	snd_call_1 Song03_625D
	snd_pan_left
	snd_duty50_env $45
	rest 5
	note F_4, 8
	note E_4, 8
	note C_4, 27
	snd_pan_both
	snd_call_1 Song03_625D
	snd_pan_right
	snd_duty50_env $45
	rest 5
	note F_4, 8
	note E_4, 8
	note F_4, 8
	note E_4, 11
	snd_pan_both
	snd_call_1 Song03_62C4
	snd_ret

Song03_6241:
	snd_call_1 Song03_625D
	snd_pan_right
	snd_call_3 Song03_624A
	snd_pan_both
	snd_ret

Song03_624A:
	snd_duty12_env $41
	note D_3, 4
	snd_duty25_env $41
	note D_3, 4
	snd_duty50_env $41
	note D_3, 4
	snd_duty_env_len $C0, $41, $80
	note D_3, 4
	snd_ret

Song03_625D:
	snd_duty50_env $71
	note D_4, 4
	snd_pan_left
	snd_duty50_env $42
	note D_4, 4
	snd_pan_right
	snd_duty50_env $24
	note D_4, 4
	snd_pan_both
	snd_duty50_env $71
	note D_4, 4
	snd_ret

Song03_6271:
	snd_pan_left
	snd_call_4 Song03_629B
	snd_pan_both
	snd_call_1 Song03_627A
	snd_ret

Song03_627A:
	snd_duty25_env $72
	note A_2, 8
	snd_duty25_env $52
	note A_2, 8
	snd_duty25_env $72
	note B_2, 8
	snd_duty25_env $52
	note B_2, 8
	snd_duty25_env $72
	note C_3, 8
	snd_duty25_env $52
	note C_3, 8
	snd_duty25_env $72
	note C#3, 8
	snd_duty25_env $52
	note C#3, 8
	snd_ret

Song03_629B:
	snd_duty12_env $42
	note D_3, 4
	snd_duty25_env $42
	note D_3, 4
	snd_duty50_env $42
	note D_3, 4
	snd_duty_env_len $C0, $42, $80
	note D_3, 4
	snd_ret

Song03_62AE:
	snd_call_1 Song03_62CF
	snd_duty12_env $44
	rest 3
	note D_2, 8
	snd_duty12_env $35
	note C_2, 5
	snd_call_1 Song03_62CF
	rest 8
	snd_call_1 Song03_62C4
	snd_ret

Song03_62C4:
	snd_duty12_env $44
	rest 3
	note C_2, 4
	snd_duty12_env $35
	note C#2, 1
	snd_ret

Song03_62CF:
	snd_pan_right
	snd_duty12_env $44
	rest 3
	note D_2, 8
	snd_duty12_env $35
	note D_2, 8
	snd_duty12_env $44
	note F_2, 8
	snd_duty12_env $35
	note D_2, 8
	snd_duty12_env $44
	note G_2, 8
	snd_duty12_env $35
	note F_2, 5
	snd_ret

Song03_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 2
	snd_transpose 12
	snd_call_1 Song03_63CC

Song03_62F7:
	snd_call_2 Song03_63B8
	snd_call_1 Song03_638E
	snd_transpose 17
	snd_call_1 Song03_63B8
	snd_call_1 Song03_6378
	snd_call_1 Song03_634E
	snd_call_1 Song03_6322
	snd_call_2 Song03_63B8
	snd_call_1 Song03_638E
	snd_transpose 17
	snd_call_1 Song03_63B8
	snd_call_1 Song03_6378
	snd_call_1 Song03_634E
	snd_call_1 Song03_6322
	snd_jump Song03_62F7

Song03_6322:
	snd_duty_len_env40 $E0
	snd_call_8 Song03_6347
	snd_transpose 10
	snd_call_8 Song03_6347
	snd_transpose 12
	snd_call_8 Song03_6347
	snd_transpose 10
	snd_call_3 Song03_6347
	snd_transpose 12
	snd_vol_4
	note G_2, 8
	snd_vol_2
	note G_2, 64
	snd_duty_len_env40 $E0
	snd_vol_4
	note C_2, 4
	snd_vol_6
	note C#2, 4
	snd_ret

Song03_6347:
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	snd_ret

Song03_634E:
	snd_duty_len_env40 $D0
	snd_call_1 Song03_63D5
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note C_2, 8
	snd_call_1 Song03_635D
	snd_ret

Song03_635D:
	snd_duty_len_env40 $E0
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note D_2, 8
	snd_vol_4
	note E_2, 8
	snd_vol_6
	note E_2, 8
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_2, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G#2, 8
	snd_ret

Song03_6378:
	snd_duty_len_env40 $D0
	snd_call_1 Song03_63D5
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note C_2, 8
	snd_call_1 Song03_63D5
	rest 8
	snd_transpose 12
	snd_call_1 Song03_63CC
	snd_ret

Song03_638E:
	snd_duty_len_env40 $D0
	snd_call_1 Song03_63D5
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note C_2, 8
	snd_call_1 Song03_639D
	snd_ret

Song03_639D:
	snd_duty_len_env40 $E0
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note D_2, 8
	snd_vol_4
	note E_2, 8
	snd_vol_6
	note E_2, 8
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_2, 8
	snd_vol_4
	note F#2, 8
	snd_vol_6
	note F#2, 8
	snd_ret

Song03_63B8:
	snd_duty_len_env40 $D0
	snd_call_1 Song03_63D5
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note C_2, 8
	snd_call_1 Song03_63D5
	rest 8
	snd_call_1 Song03_63CC
	snd_ret

Song03_63CC:
	snd_duty_len_env40 $E0
	snd_vol_4
	note C_2, 4
	snd_vol_6
	note C#2, 4
	snd_ret

Song03_63D5:
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note D_2, 8
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note D_2, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note F_2, 8
	snd_ret

Song03_Ch4:
	snd_duty12_env $71
	note NOISE_7, 4
	note NOISE_7, 4

Song03_63EE:
	snd_call_5 Song03_6468
	snd_call_1 Song03_6441
	snd_call_5 Song03_6468
	snd_call_1 Song03_6441
	snd_call_6 Song03_6468
	snd_call_1 Song03_6415
	snd_call_5 Song03_6468
	snd_call_1 Song03_6441
	snd_call_5 Song03_6468
	snd_call_1 Song03_6441
	snd_call_6 Song03_6468
	snd_call_1 Song03_6415
	snd_jump Song03_63EE

Song03_6415:
	snd_duty12_env $81
	note NOISE_14, 8
	snd_vol_3
	note NOISE_2, 8
	snd_duty12_env $72
	note NOISE_8, 8
	snd_duty12_env $31
	note NOISE_2, 8
	snd_vol_8
	note NOISE_14, 8
	snd_vol_6
	note NOISE_14, 8
	snd_duty12_env $72
	note NOISE_8, 8
	snd_duty12_env $91
	note NOISE_3, 8
	snd_vol_3
	note NOISE_1, 16
	note NOISE_1, 16
	note NOISE_1, 16
	note NOISE_1, 8
	snd_vol_8
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song03_6441:
	snd_duty12_env $81
	snd_length 4
	note NOISE_14
	snd_vol_2
	note NOISE_2
	snd_vol_4
	note NOISE_2
	snd_vol_2
	note NOISE_2
	snd_duty12_env $72
	note NOISE_8
	snd_duty12_env $21
	note NOISE_2
	snd_vol_4
	note NOISE_2
	snd_vol_2
	note NOISE_2
	snd_vol_8
	note NOISE_14
	snd_vol_2
	note NOISE_2
	snd_vol_6
	note NOISE_14
	snd_vol_2
	note NOISE_2
	snd_duty12_env $72
	note NOISE_8
	snd_vol_2
	note NOISE_2
	snd_vol_4
	note NOISE_2
	snd_vol_2
	note NOISE_2
	snd_ret_length_off

Song03_6468:
	snd_duty12_env $81
	snd_length 8
	note NOISE_14
	snd_vol_3
	note NOISE_2
	snd_duty12_env $72
	note NOISE_8
	snd_duty12_env $31
	note NOISE_2
	snd_vol_8
	note NOISE_14
	snd_vol_6
	note NOISE_14
	snd_duty12_env $72
	note NOISE_8
	snd_duty12_env $31
	note NOISE_2
	snd_ret_length_off

Song04_Ch1:
	snd_call_1 Song04_65FA
	snd_call_2 Song04_6593
	snd_call_2 Song04_6543
	snd_call_1 Song04_648F
	snd_jump Song04_Ch1

Song04_648F:
	snd_call_2 Song04_6530
	snd_call_2 Song04_651D
	snd_call_2 Song04_6530
	snd_call_2 Song04_650A
	snd_call_2 Song04_64E7
	snd_call_1 Song04_64BC
	snd_call_1 Song04_64A5
	snd_ret

Song04_64A5:
	snd_duty12_env $A1
	snd_length 4
	note C_5
	snd_duty12_env $71
	note A_4
	note F_4
	note C_4
	note A_4
	note F_4
	note C_4
	note A_3
	note F_4
	note C_4
	note A_3
	note F_3
	note C_4
	note A_3
	note F_3
	note C_3
	snd_ret_length_off

Song04_64BC:
	snd_duty12_env $A1
	snd_length 4
	note C_5
	snd_duty12_env $71
	note G_4
	note D#4
	snd_duty12_env $A1
	note A#4
	snd_duty12_env $71
	note G_4
	note D#4
	snd_duty12_env $A1
	note A_4
	snd_duty12_env $71
	note D#4
	snd_duty12_env $A1
	note A#4
	snd_duty12_env $71
	note G_4
	note D#4
	snd_duty12_env $A1
	note A_4
	snd_duty12_env $71
	note G_4
	note D#4
	snd_duty12_env $A1
	note A#4
	snd_duty12_env $71
	note D#4
	snd_ret_length_off

Song04_64E7:
	snd_duty12_env $A1
	snd_length 4
	note C_5
	snd_duty12_env $71
	note F_4
	note D_4
	snd_duty12_env $A1
	note A#4
	snd_duty12_env $71
	note F_4
	note D_4
	snd_duty12_env $A1
	note A_4
	snd_duty12_env $71
	note D_4
	snd_duty12_env $A1
	note F_4
	snd_duty12_env $71
	note D_4
	note A#3
	note D_4
	note F_4
	note A#3
	note D_4
	note D_4
	snd_ret_length_off

Song04_650A:
	snd_duty12_env $A1
	snd_length 4
	note F_4
	snd_duty12_env $71
	note D_4
	note A#3
	note D_4
	snd_duty12_env $A1
	note A_4
	snd_duty12_env $71
	note D_4
	note A#3
	note D_4
	snd_ret_length_off

Song04_651D:
	snd_duty12_env $A1
	snd_length 4
	note F_4
	snd_duty12_env $71
	note A#3
	note G_3
	note A#3
	snd_duty12_env $A1
	note D_4
	snd_duty12_env $71
	note A#3
	note G_3
	note A#3
	snd_ret_length_off

Song04_6530:
	snd_duty12_env $91
	snd_length 4
	note D_4
	snd_duty12_env $71
	note A#3
	note G_3
	note A#3
	snd_duty12_env $91
	note F_4
	snd_duty12_env $71
	note A#3
	note G_3
	note A#3
	snd_ret_length_off

Song04_6543:
	snd_call_1 Song04_6619
	snd_call_1 Song04_6616
	snd_call_1 Song04_6659
	snd_call_1 Song04_6616
	snd_call_1 Song04_6629
	snd_call_1 Song04_6616
	snd_call_1 Song04_657C
	snd_call_1 Song04_6619
	snd_call_1 Song04_6616
	snd_call_1 Song04_6659
	snd_call_1 Song04_6616
	snd_call_1 Song04_6629
	rest 4
	snd_duty25_env $91
	note D#2, 8
	note D#2, 4
	note G_2, 4
	note A_2, 4
	note A#2, 4
	note A_2, 4
	note G_2, 4
	note F_2, 4
	snd_ret

Song04_657C:
	snd_duty25_env $91
	note D#3, 4
	snd_vol_7
	note D#3, 4
	snd_duty25_env $83
	note D#3, 8
	snd_duty25_env $91
	note F_3, 4
	snd_vol_7
	note F_3, 4
	snd_duty25_env $83
	note F_3, 8
	snd_ret

Song04_6593:
	snd_call_1 Song04_6619
	snd_duty12_env $81
	note G_3, 4
	note D_4, 4
	snd_call_1 Song04_65DF
	snd_call_1 Song04_6629
	snd_duty12_env $81
	note A#3, 4
	note D#4, 4
	snd_call_1 Song04_65DF
	snd_call_1 Song04_6639
	snd_duty12_env $81
	note A#3, 4
	note D_4, 4
	snd_call_1 Song04_65C4
	snd_call_1 Song04_6649
	snd_duty12_env $81
	note F_3, 4
	note C_4, 4
	snd_call_1 Song04_65C4
	snd_ret

Song04_65C4:
	snd_duty12_env_b $81
	snd_length 4
	note A#4
	snd_duty12_env_b $42
	note A#4
	snd_duty12_env_b $81
	note A_4
	snd_duty12_env_b $42
	note A_4
	snd_duty12_env_b $81
	note F_4
	snd_duty12_env_b $42
	note F_4
	snd_duty12_env_b $81
	note C_4
	snd_duty12_env_b $42
	note D_4
	snd_ret_length_off

Song04_65DF:
	snd_duty12_env_b $81
	snd_length 4
	note A#4
	snd_duty12_env_b $42
	note A#4
	snd_duty12_env_b $81
	note A_4
	snd_duty12_env_b $42
	note A_4
	snd_duty12_env_b $81
	note F_4
	snd_duty12_env_b $42
	note F_4
	snd_duty12_env_b $81
	note G_4
	snd_duty12_env_b $42
	note G_4
	snd_ret_length_off

Song04_65FA:
	snd_call_1 Song04_6619
	snd_call_1 Song04_6613
	snd_call_1 Song04_6629
	snd_call_1 Song04_6613
	snd_call_1 Song04_6639
	snd_call_1 Song04_6613
	snd_call_1 Song04_6649
	snd_call_1 Song04_6613
	snd_ret

Song04_6613:
	rest 40
	snd_ret

Song04_6616:
	rest 8
	snd_ret

Song04_6619:
	snd_duty25_env $91
	note G_3, 4
	snd_vol_7
	note G_3, 4
	note G_3, 4
	note G_3, 4
	snd_duty25_env $83
	note G_3, 8
	snd_ret

Song04_6629:
	snd_duty25_env $91
	note D#3, 4
	snd_vol_7
	note D#3, 4
	note D#3, 4
	note D#3, 4
	snd_duty25_env $83
	note D#3, 8
	snd_ret

Song04_6639:
	snd_duty25_env $91
	note A#3, 4
	snd_vol_7
	note A#3, 4
	note A#3, 4
	note A#3, 4
	snd_duty25_env $83
	note A#3, 8
	snd_ret

Song04_6649:
	snd_duty25_env $91
	note F_3, 4
	snd_vol_7
	note F_3, 4
	note F_3, 4
	note F_3, 4
	snd_duty25_env $83
	note F_3, 8
	snd_ret

Song04_6659:
	snd_duty25_env $91
	note D_3, 4
	snd_vol_7
	note D_3, 4
	note D_3, 4
	note D_3, 4
	snd_duty25_env $83
	note D_3, 8
	snd_ret

Song04_6669:
	snd_duty25_env $91
	note A_2, 4
	snd_vol_7
	note A_2, 4
	note A_2, 4
	note A_2, 4
	snd_duty25_env $83
	note A_2, 8
	snd_ret

Song04_Ch2:
	snd_call_1 Song04_6836
	snd_call_2 Song04_67BD
	snd_call_2 Song04_676B
	snd_call_1 Song04_6688
	snd_jump Song04_Ch2

Song04_6688:
	snd_call_2 Song04_6751
	snd_call_2 Song04_6736
	snd_call_2 Song04_6751
	snd_call_2 Song04_671B
	snd_call_2 Song04_66E8
	snd_call_1 Song04_66BA
	snd_call_1 Song04_669E
	snd_ret

Song04_669E:
	snd_pan_left
	snd_duty12_env $42
	rest 5
	snd_length 4
	note C_5
	snd_duty12_env $24
	note A_4
	note F_4
	note C_4
	note A_4
	note F_4
	note C_4
	note A_3
	note F_4
	note C_4
	note A_3
	note F_3
	note C_4
	note A_3
	snd_length_off
	note F_3, 3
	snd_pan_both
	snd_ret

Song04_66BA:
	snd_pan_right
	snd_duty12_env $42
	rest 5
	snd_length 4
	note C_5
	snd_duty12_env $23
	note G_4
	note D#4
	snd_duty12_env $42
	note A#4
	snd_duty12_env $23
	note G_4
	note D#4
	snd_duty12_env $42
	note A_4
	snd_duty12_env $23
	note D#4
	snd_duty12_env $42
	note A#4
	snd_duty12_env $23
	note G_4
	note D#4
	snd_duty12_env $42
	note A_4
	snd_duty12_env $23
	note G_4
	note D#4
	snd_duty12_env $42
	snd_length_off
	note A#4, 3
	snd_pan_both
	snd_ret

Song04_66E8:
	snd_pan_left
	snd_duty12_env $42
	rest 5
	note C_5, 4
	snd_duty12_env $23
	note F_4, 4
	note D_4, 4
	snd_duty12_env $42
	note A#4, 4
	snd_duty12_env $23
	note F_4, 4
	note D_4, 4
	snd_duty12_env $42
	note A_4, 4
	snd_duty12_env $23
	note D_4, 4
	snd_duty12_env $42
	note F_4, 4
	snd_duty12_env $23
	note D_4, 4
	note A#3, 4
	note D_4, 4
	note F_4, 4
	note A#3, 4
	note D_4, 3
	snd_pan_both
	snd_ret

Song04_671B:
	snd_pan_right
	snd_duty12_env $42
	rest 5
	note F_4, 4
	snd_duty12_env $23
	note D_4, 4
	note A#3, 4
	note D_4, 4
	snd_duty12_env $42
	note A_4, 4
	snd_duty12_env $23
	note D_4, 4
	note A#3, 3
	snd_pan_both
	snd_ret

Song04_6736:
	snd_pan_right
	snd_duty12_env $42
	rest 5
	note F_4, 4
	snd_duty12_env $23
	note A#3, 4
	note G_3, 4
	note A#3, 4
	snd_duty12_env $42
	note D_4, 4
	snd_duty12_env $23
	note A#3, 4
	note G_3, 3
	snd_pan_both
	snd_ret

Song04_6751:
	snd_pan_left
	snd_duty12_env $42
	rest 5
	note D_4, 4
	snd_duty12_env $23
	note A#3, 4
	note G_3, 4
	note A#3, 4
	snd_duty12_env $42
	note F_4, 4
	snd_duty12_env $23
	note A#3, 4
	note G_3, 3
	snd_ret

Song04_676B:
	snd_call_1 Song04_684F
	snd_call_1 Song04_6616
	snd_call_1 Song04_6669
	snd_call_1 Song04_6616
	snd_call_1 Song04_685F
	snd_call_1 Song04_6616
	snd_call_1 Song04_67A6
	snd_call_1 Song04_684F
	snd_call_1 Song04_6616
	snd_call_1 Song04_6669
	snd_call_1 Song04_6616
	snd_call_1 Song04_685F
	rest 4
	snd_duty25_env $46
	snd_pan_left
	rest 5
	note D#2, 8
	note D#2, 4
	note G_2, 4
	note A_2, 4
	note A#2, 4
	note A_2, 4
	note G_2, 3
	snd_pan_both
	snd_ret

Song04_67A6:
	snd_duty25_env $91
	note A#2, 4
	snd_vol_7
	note A#2, 4
	snd_duty25_env $83
	note A#2, 8
	snd_duty25_env $91
	note C_3, 4
	snd_vol_7
	note C_3, 4
	snd_duty25_env $83
	note C_3, 8
	snd_ret

Song04_67BD:
	snd_call_1 Song04_684F
	snd_duty12_env $42
	snd_pan_left
	rest 5
	note G_3, 4
	note D_4, 4
	snd_call_1 Song04_6818
	snd_call_1 Song04_685F
	snd_duty12_env $42
	snd_pan_right
	rest 5
	note A#3, 4
	note D#4, 4
	snd_call_1 Song04_6818
	snd_call_1 Song04_686F
	snd_duty12_env $42
	snd_pan_left
	rest 5
	note A#3, 4
	note D_4, 4
	snd_call_1 Song04_67FB
	snd_call_1 Song04_687F
	snd_duty12_env $42
	snd_pan_right
	rest 5
	note F_3, 4
	note C_4, 4
	snd_call_1 Song04_67FB
	snd_pan_both
	snd_ret

Song04_67FB:
	snd_duty12_env_b $42
	note A#4, 4
	snd_duty12_env_b $25
	note A#4, 4
	snd_duty12_env_b $42
	note A_4, 4
	snd_duty12_env_b $25
	note A_4, 4
	snd_duty12_env_b $42
	note F_4, 4
	snd_duty12_env_b $25
	note F_4, 4
	snd_duty12_env_b $42
	note C_4, 3
	snd_ret

Song04_6818:
	snd_duty12_env_b $42
	note A#4, 4
	snd_duty12_env_b $25
	note A#4, 4
	snd_duty12_env_b $42
	note A_4, 4
	snd_duty12_env_b $25
	note A_4, 4
	snd_duty12_env_b $42
	note F_4, 4
	snd_duty12_env_b $25
	note F_4, 4
	snd_duty12_env_b $42
	note G_4, 3
	snd_pan_both
	snd_ret

Song04_6836:
	snd_call_1 Song04_684F
	snd_call_1 Song04_6613
	snd_call_1 Song04_685F
	snd_call_1 Song04_6613
	snd_call_1 Song04_686F
	snd_call_1 Song04_6613
	snd_call_1 Song04_687F
	snd_call_1 Song04_6613
	snd_ret

Song04_684F:
	snd_duty25_env $91
	note D_3, 4
	snd_vol_7
	note D_3, 4
	note D_3, 4
	note D_3, 4
	snd_duty25_env $83
	note D_3, 8
	snd_ret

Song04_685F:
	snd_duty25_env $91
	note A#2, 4
	snd_vol_7
	note A#2, 4
	note A#2, 4
	note A#2, 4
	snd_duty25_env $83
	note A#2, 8
	snd_ret

Song04_686F:
	snd_duty25_env $91
	note F_3, 4
	snd_vol_7
	note F_3, 4
	note F_3, 4
	note F_3, 4
	snd_duty25_env $83
	note F_3, 8
	snd_ret

Song04_687F:
	snd_duty25_env $91
	note C_3, 4
	snd_vol_7
	note C_3, 4
	note C_3, 4
	note C_3, 4
	snd_duty25_env $83
	note C_3, 8
	snd_ret

Song04_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 2
	snd_transpose 12
	snd_vol_4

Song04_6899:
	snd_call_1 Song04_69C8
	snd_call_2 Song04_6947
	snd_call_2 Song04_68ED
	snd_call_1 Song04_68A8
	snd_jump Song04_6899

Song04_68A8:
	snd_call_4 Song04_68E2
	snd_call_4 Song04_68D7
	snd_call_4 Song04_68E2
	snd_call_4 Song04_68D7
	snd_call_4 Song04_68CC
	snd_call_4 Song04_68D7
	snd_call_4 Song04_68E2
	snd_call_4 Song04_68C1
	snd_ret

Song04_68C1:
	snd_duty_len_env40 $D0
	snd_vol_4
	note F_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note F_2, 8
	snd_ret

Song04_68CC:
	snd_duty_len_env40 $D0
	snd_vol_4
	note A#2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note A#2, 8
	snd_ret

Song04_68D7:
	snd_duty_len_env40 $D0
	snd_vol_4
	note G_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note G_2, 8
	snd_ret

Song04_68E2:
	snd_duty_len_env40 $D0
	snd_vol_4
	note D#2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note D#2, 8
	snd_ret

Song04_68ED:
	snd_call_1 Song04_69E1
	snd_duty_len_env40 $E0
	snd_vol_6
	note G_2, 8
	snd_call_1 Song04_6A25
	snd_duty_len_env40 $E0
	snd_vol_6
	note D_2, 8
	snd_call_1 Song04_69F2
	snd_duty_len_env40 $E0
	snd_vol_6
	note D#2, 8
	snd_duty_len_env40 $F0
	snd_vol_4
	note D#2, 4
	snd_duty_len_env40 $F0
	snd_vol_6
	note D#2, 4
	snd_duty_len_env40 $D0
	snd_vol_4
	note D#2, 8
	snd_duty_len_env40 $F0
	note F_2, 4
	snd_duty_len_env40 $F0
	snd_vol_6
	note F_2, 4
	snd_duty_len_env40 $D0
	snd_vol_4
	note F_2, 8
	snd_call_1 Song04_69E1
	snd_duty_len_env40 $E0
	snd_vol_6
	note G_2, 8
	snd_call_1 Song04_6A25
	snd_duty_len_env40 $E0
	snd_vol_6
	note D_2, 8
	snd_call_1 Song04_69F2
	snd_duty_len_env40 $E0
	snd_vol_6
	note D#2, 8
	snd_vol_4
	note D#2, 8
	snd_vol_6
	note D#2, 8
	snd_vol_4
	note D#2, 8
	snd_vol_6
	note D#2, 8
	snd_ret

Song04_6947:
	snd_call_1 Song04_69E1
	snd_call_1 Song04_6960
	snd_call_1 Song04_69F2
	snd_call_1 Song04_697A
	snd_call_1 Song04_6A03
	snd_call_1 Song04_6994
	snd_call_1 Song04_6A14
	snd_call_1 Song04_69AE
	snd_ret

Song04_6960:
	snd_duty_len_env40 $E0
	snd_vol_6
	note G_2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note G_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note G_2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note G_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note G_2, 8
	snd_ret

Song04_697A:
	snd_duty_len_env40 $E0
	snd_vol_6
	note D#2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note D#2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note D#2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note D#2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note D#2, 8
	snd_ret

Song04_6994:
	snd_duty_len_env40 $E0
	snd_vol_6
	note A#2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note A#2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note A#2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note A#2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note A#2, 8
	snd_ret

Song04_69AE:
	snd_duty_len_env40 $E0
	snd_vol_6
	note F_2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note F_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note F_2, 8
	snd_duty_len_env40 $D0
	snd_vol_4
	note F_2, 8
	snd_duty_len_env40 $E0
	snd_vol_6
	note F_2, 8
	snd_ret

Song04_69C8:
	snd_call_1 Song04_69E1
	snd_call_1 Song04_6613
	snd_call_1 Song04_69F2
	snd_call_1 Song04_6613
	snd_call_1 Song04_6A03
	snd_call_1 Song04_6613
	snd_call_1 Song04_6A14
	snd_call_1 Song04_6613
	snd_ret

Song04_69E1:
	snd_duty_len_env40 $F0
	snd_vol_2
	note G_2, 4
	snd_vol_4
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_duty_len_env40 $C0
	note G_2, 8
	snd_ret

Song04_69F2:
	snd_duty_len_env40 $F0
	snd_vol_2
	note D#2, 4
	snd_vol_4
	note D#2, 4
	note D#2, 4
	note D#2, 4
	snd_duty_len_env40 $C0
	note D#2, 8
	snd_ret

Song04_6A03:
	snd_duty_len_env40 $F0
	snd_vol_2
	note A#2, 4
	snd_vol_4
	note A#2, 4
	note A#2, 4
	note A#2, 4
	snd_duty_len_env40 $C0
	note A#2, 8
	snd_ret

Song04_6A14:
	snd_duty_len_env40 $F0
	snd_vol_2
	note F_2, 4
	snd_vol_4
	note F_2, 4
	note F_2, 4
	note F_2, 4
	snd_duty_len_env40 $C0
	note F_2, 8
	snd_ret

Song04_6A25:
	snd_duty_len_env40 $F0
	snd_vol_2
	note D_2, 4
	snd_vol_4
	note D_2, 4
	note D_2, 4
	note D_2, 4
	snd_duty_len_env40 $C0
	note D_2, 8
	snd_ret

Song04_Ch4:
	snd_call_2 Song04_6AA1
	snd_call_1 Song04_6AA1
	snd_call_1 Song04_6A7E
	snd_call_1 Song04_6A63
	snd_call_1 Song04_6A48
	snd_jump Song04_Ch4

Song04_6A48:
	snd_duty25_env $91
	note NOISE_14, 4
	snd_vol_4
	note NOISE_14, 4
	snd_vol_6
	note NOISE_14, 4
	snd_vol_2
	note NOISE_14, 4
	snd_duty25_env $91
	note NOISE_7, 4
	snd_vol_4
	note NOISE_7, 4
	snd_vol_6
	note NOISE_7, 4
	snd_vol_7
	note NOISE_7, 4
	snd_ret

Song04_6A63:
	snd_duty25_env $91
	note NOISE_14, 4
	snd_vol_4
	note NOISE_14, 4
	snd_vol_6
	note NOISE_14, 4
	snd_vol_2
	note NOISE_14, 4
	snd_duty25_env $91
	note NOISE_7, 4
	snd_vol_4
	note NOISE_7, 4
	snd_vol_6
	note NOISE_7, 4
	snd_vol_2
	note NOISE_7, 4
	snd_ret

Song04_6A7E:
	snd_duty25_env $91
	note NOISE_14, 8
	snd_duty25_env $32
	note NOISE_1, 8
	snd_duty25_env $72
	note NOISE_9, 8
	snd_vol_3
	note NOISE_1, 4
	snd_vol_7
	note NOISE_9, 8
	snd_duty25_env $81
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_9, 4
	note NOISE_9, 4
	snd_ret

Song04_6AA1:
	snd_duty25_env $91
	note NOISE_14, 8
	snd_duty25_env $32
	note NOISE_1, 8
	snd_duty25_env $72
	note NOISE_9, 8
	snd_vol_3
	note NOISE_1, 8
	snd_ret

Song05_Ch1:
	snd_vibrato 1, 2, 1

Song05_6AB5:
	snd_call_2 Song05_6D28
	snd_call_2 Song05_6CF7
	snd_call_2 Song05_6CD4
	snd_call_1 Song05_6BD4
	snd_call_1 Song05_6B8F
	snd_call_2 Song05_6AD1
	snd_transpose 5
	snd_call_1 Song05_6B8F
	snd_transpose 0
	snd_jump Song05_6AB5

Song05_6AD1:
	snd_call_1 Song05_6B32
	snd_call_1 Song05_6B17
	snd_call_1 Song05_6AFC
	snd_call_1 Song05_6B17
	snd_call_1 Song05_6AE1
	snd_ret

Song05_6AE1:
	snd_duty12_env $82
	note D_4, 4
	snd_duty12_env $91
	note G_3, 4
	note B_3, 4
	snd_duty12_env $82
	note D#4, 8
	snd_duty12_env $91
	note G_3, 4
	snd_duty12_env $82
	note F_4, 4
	snd_duty12_env $91
	note G_3, 4
	snd_ret

Song05_6AFC:
	snd_duty12_env $82
	note C_4, 4
	snd_duty12_env $91
	note D#3, 4
	note G#3, 4
	snd_duty12_env $82
	note D_4, 8
	snd_duty12_env $91
	note D#3, 4
	snd_duty12_env $82
	note D#4, 4
	snd_duty12_env $91
	note D#3, 4
	snd_ret

Song05_6B17:
	snd_duty12_env $82
	note C_4, 4
	snd_duty12_env $91
	note F_3, 4
	note G#3, 4
	snd_duty12_env $82
	note D_4, 8
	snd_duty12_env $91
	note F_3, 4
	snd_duty12_env $82
	note D#4, 4
	snd_duty12_env $91
	note F_3, 4
	snd_ret

Song05_6B32:
	snd_duty12_env $82
	note G_4, 4
	snd_duty12_env $91
	note G_3, 4
	note C_4, 4
	snd_duty12_env $82
	note F_4, 8
	snd_duty12_env $91
	note G_3, 4
	snd_duty12_env $82
	note D#4, 4
	snd_duty12_env $91
	note G_3, 4
	snd_duty12_env $82
	note D#4, 4
	snd_duty12_env $81
	note G_4, 4
	note C_5, 4
	note D_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note G_4, 4
	snd_duty12_env $82
	note D#4, 4
	snd_duty12_env $91
	note D#3, 4
	note G#3, 4
	snd_duty12_env $82
	note D_4, 8
	snd_duty12_env $91
	note D#3, 4
	snd_duty12_env $82
	note C_4, 4
	snd_duty12_env $91
	note D#3, 4
	snd_duty12_env $82
	note C_4, 4
	snd_duty12_env $81
	note G#4, 4
	note C_5, 4
	note D_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note G#4, 4
	snd_ret

Song05_6B8F:
	snd_duty50_env $82
	note G_3, 4
	snd_duty50_env $61
	note A#2, 4
	note D_3, 4
	note G_3, 4
	note D_3, 4
	note G_3, 4
	note A#3, 4
	note G_3, 4
	note A#3, 4
	note D_4, 4
	note A#3, 4
	note D_4, 4
	note G_4, 4
	note D_4, 4
	note G_4, 4
	note A#4, 4
	note G_4, 4
	note A#3, 4
	note D_4, 4
	note G_4, 4
	note A#4, 4
	note D_4, 4
	note G_4, 4
	note A#4, 4
	note D_5, 4
	note G_4, 4
	note A#4, 4
	note D_5, 4
	note G_5, 4
	note A#4, 4
	note D_5, 4
	note G_5, 4
	snd_ret

Song05_6BD4:
	snd_call_1 Song05_6C5B
	snd_call_1 Song05_6C86
	snd_call_1 Song05_6C5B
	snd_call_1 Song05_6CAD
	snd_call_1 Song05_6C5B
	snd_call_1 Song05_6C86
	snd_call_1 Song05_6BEA
	snd_ret

Song05_6BEA:
	snd_duty50_env $82
	note G_3, 4
	snd_duty50_env $61
	note D_3, 4
	note G_3, 4
	snd_duty50_env $82
	note A_3, 4
	snd_duty50_env $61
	note D_3, 4
	note G_3, 4
	snd_duty50_env $82
	note A#3, 4
	snd_duty50_env $61
	note D_3, 4
	snd_duty50_env $82
	note A_3, 4
	snd_duty50_env $61
	note D_3, 4
	note F_3, 4
	snd_duty50_env $82
	note A#3, 4
	snd_duty50_env $61
	note D_3, 4
	note F_3, 4
	snd_duty50_env $82
	note C_4, 4
	snd_duty50_env $61
	note D_3, 4
	snd_duty50_env $82
	note A#3, 4
	snd_duty50_env $61
	note D#3, 4
	note G_3, 4
	snd_duty50_env $82
	note C_4, 4
	snd_duty50_env $61
	note D#3, 4
	note G_3, 4
	snd_duty50_env $82
	note D_4, 4
	snd_duty50_env $61
	note D#3, 4
	snd_duty50_env $82
	note A_3, 4
	snd_duty50_env $61
	note C_3, 4
	note F_3, 4
	snd_duty50_env $82
	note A#3, 4
	snd_duty50_env $61
	note C_3, 4
	note F_3, 4
	snd_duty50_env $82
	note A_3, 4
	snd_duty50_env $61
	note F_3, 4
	snd_ret

Song05_6C5B:
	snd_duty50_env $82
	note G_3, 4
	snd_duty50_env $61
	note D_3, 4
	note G_3, 4
	note D_3, 4
	note G_3, 4
	note D_3, 4
	snd_duty50_env $82
	note D_4, 4
	note A#3, 4
	note C_4, 4
	snd_duty50_env $61
	note D_3, 4
	note F_3, 4
	note D_3, 4
	note F_3, 4
	note D_3, 4
	snd_duty50_env $82
	note A#3, 4
	note A_3, 4
	snd_ret

Song05_6C86:
	note A#3, 4
	snd_duty50_env $61
	note D#3, 4
	note G_3, 4
	note D#3, 4
	note G_3, 4
	note D#3, 4
	snd_duty50_env $82
	note A_3, 4
	note G_3, 4
	note A_3, 4
	snd_duty50_env $61
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 4
	note C_3, 4
	snd_ret

Song05_6CAD:
	note A#3, 4
	snd_duty50_env $61
	note D#3, 4
	note G_3, 4
	note D#3, 4
	note G_3, 4
	note D#3, 4
	snd_duty50_env $82
	note A_3, 4
	note A#3, 4
	note C_4, 4
	snd_duty50_env $61
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 4
	note C_3, 4
	snd_ret

Song05_6CD4:
	snd_duty50_env $81
	note G_3, 4
	note D_4, 4
	note C#4, 4
	note F#3, 4
	note C#4, 4
	note C_4, 4
	note F_3, 4
	note C_4, 4
	note B_3, 4
	note E_3, 4
	note B_3, 4
	note A#3, 4
	note D#3, 4
	note G_3, 4
	note A_3, 4
	note A#3, 4
	snd_ret

Song05_6CF7:
	snd_duty12_env $91
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $92
	note B_3, 20
	snd_duty12_env $91
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $92
	note B_3, 20
	snd_duty12_env $91
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $92
	note B_3, 20
	snd_duty12_env $91
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $92
	note E_3, 20
	snd_ret

Song05_6D28:
	snd_duty25_env $1F
	note B_3, 28
	snd_duty25_env $77
	note B_3, 36
	snd_ret

Song05_Ch2:
	snd_vibrato 2, 1, 1

Song05_6D35:
	snd_call_2 Song05_701A
	snd_call_2 Song05_6FD9
	snd_call_2 Song05_6FB4
	snd_call_1 Song05_6E96
	snd_call_1 Song05_6E4F
	snd_call_2 Song05_6D51
	snd_transpose 5
	snd_call_1 Song05_6E4F
	snd_transpose 0
	snd_jump Song05_6D35

Song05_6D51:
	snd_call_1 Song05_6DD6
	snd_call_1 Song05_6DAF
	snd_call_1 Song05_6D88
	snd_call_1 Song05_6DAF
	snd_call_1 Song05_6D61
	snd_ret

Song05_6D61:
	snd_pan_both
	snd_duty12_env $82
	note B_3, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note G_3, 4
	note B_3, 1
	snd_pan_both
	snd_duty12_env $82
	note C_4, 8
	snd_pan_left
	snd_duty12_env $35
	rest 3
	note G_3, 1
	snd_pan_both
	snd_duty12_env $82
	note D_4, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note G_3, 1
	snd_ret

Song05_6D88:
	snd_pan_both
	snd_duty12_env $82
	note G#3, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note D#3, 4
	note G#3, 1
	snd_pan_both
	snd_duty12_env $82
	note A#3, 8
	snd_pan_left
	snd_duty12_env $35
	rest 3
	note D#3, 1
	snd_pan_both
	snd_duty12_env $82
	note C_4, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note D#3, 1
	snd_ret

Song05_6DAF:
	snd_pan_both
	snd_duty12_env $82
	note G#3, 4
	snd_pan_right
	snd_duty12_env $33
	rest 3
	note F_3, 4
	note G#3, 1
	snd_pan_both
	snd_duty12_env $82
	note A#3, 8
	snd_pan_right
	snd_duty12_env $35
	rest 3
	note F_3, 1
	snd_pan_both
	snd_duty12_env $82
	note C_4, 4
	snd_pan_right
	snd_duty12_env $33
	rest 3
	note F_3, 1
	snd_ret

Song05_6DD6:
	snd_pan_both
	snd_duty12_env $82
	note D#4, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note G_3, 4
	note C_4, 1
	snd_pan_both
	snd_duty12_env $82
	note D_4, 8
	snd_pan_left
	snd_duty12_env $35
	rest 3
	note G_3, 1
	snd_pan_both
	snd_duty12_env $82
	note C_4, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note G_3, 1
	snd_pan_both
	snd_duty12_env $82
	note C_4, 4
	snd_duty12_env $37
	snd_pan_right
	rest 5
	note G_4, 4
	note C_5, 4
	note D_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 3
	snd_pan_both
	snd_duty12_env $82
	note C_4, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note D#3, 4
	note G#3, 1
	snd_pan_both
	snd_duty12_env $82
	note A#3, 8
	snd_pan_left
	snd_duty12_env $35
	rest 3
	note D#3, 1
	snd_pan_both
	snd_duty12_env $82
	note G#3, 4
	snd_pan_left
	snd_duty12_env $33
	rest 3
	note D#3, 1
	snd_pan_both
	snd_duty12_env $82
	note G#3, 4
	snd_duty12_env $37
	snd_pan_right
	rest 5
	note G#4, 4
	note C_5, 4
	note D_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 3
	snd_ret

Song05_6E4F:
	snd_duty50_env $33
	snd_pan_left
	rest 5
	note G_3, 4
	snd_duty50_env $25
	note A#2, 4
	note D_3, 4
	note G_3, 4
	note D_3, 4
	note G_3, 4
	note A#3, 4
	note G_3, 4
	note A#3, 4
	note D_4, 4
	note A#3, 4
	note D_4, 4
	note G_4, 4
	note D_4, 4
	note G_4, 4
	note A#4, 4
	note G_4, 4
	note A#3, 4
	note D_4, 4
	note G_4, 4
	note A#4, 4
	note D_4, 4
	note G_4, 4
	note A#4, 4
	note D_5, 4
	note G_4, 4
	note A#4, 4
	note D_5, 4
	note G_5, 4
	note A#4, 4
	note D_5, 3
	snd_pan_both
	snd_ret

Song05_6E96:
	snd_call_1 Song05_6F32
	snd_call_1 Song05_6F64
	snd_call_1 Song05_6F32
	snd_call_1 Song05_6F8C
	snd_call_1 Song05_6F32
	snd_call_1 Song05_6F64
	snd_call_1 Song05_6EAC
	snd_ret

Song05_6EAC:
	snd_duty50_env $33
	snd_pan_right
	rest 5
	note G_3, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	note G_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A_3, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	note G_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A#3, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A_3, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	note F_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A#3, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	note F_3, 4
	snd_duty50_env $33
	snd_pan_right
	note C_4, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A#3, 4
	snd_duty50_env $25
	snd_pan_left
	note D#3, 4
	note G_3, 4
	snd_duty50_env $33
	snd_pan_right
	note C_4, 4
	snd_duty50_env $25
	snd_pan_left
	note D#3, 4
	note G_3, 4
	snd_duty50_env $33
	snd_pan_right
	note D_4, 4
	snd_duty50_env $25
	snd_pan_left
	note D#3, 4
	snd_duty50_env $33
	snd_pan_right
	note A_3, 4
	snd_duty50_env $25
	snd_pan_left
	note C_3, 4
	note F_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A#3, 4
	snd_duty50_env $25
	snd_pan_left
	note C_3, 4
	note F_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A_3, 3
	snd_ret

Song05_6F32:
	snd_duty50_env $33
	rest 5
	snd_pan_right
	note G_3, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	note G_3, 4
	note D_3, 4
	note G_3, 4
	note D_3, 4
	snd_duty50_env $33
	snd_pan_right
	note D_4, 4
	note A#3, 4
	note C_4, 4
	snd_duty50_env $25
	snd_pan_left
	note D_3, 4
	note F_3, 4
	note D_3, 4
	note F_3, 4
	note D_3, 4
	snd_duty50_env $33
	snd_pan_right
	note A#3, 4
	note A_3, 4
	snd_ret

Song05_6F64:
	note A#3, 4
	snd_duty50_env $25
	snd_pan_left
	note D#3, 4
	note G_3, 4
	note D#3, 4
	note G_3, 4
	note D#3, 4
	snd_duty50_env $33
	snd_pan_right
	note A_3, 4
	note G_3, 4
	note A_3, 4
	snd_duty50_env $25
	snd_pan_left
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 3
	snd_ret

Song05_6F8C:
	note A#3, 4
	snd_duty50_env $25
	snd_pan_left
	note D#3, 4
	note G_3, 4
	note D#3, 4
	note G_3, 4
	note D#3, 4
	snd_duty50_env $33
	snd_pan_right
	note A_3, 4
	note A#3, 4
	note C_4, 4
	snd_duty50_env $25
	snd_pan_left
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 4
	note C_3, 4
	note F_3, 3
	snd_ret

Song05_6FB4:
	snd_duty50_env $37
	snd_pan_right
	rest 5
	note G_3, 4
	note D_4, 4
	note C#4, 4
	note F#3, 4
	note C#4, 4
	note C_4, 4
	note F_3, 4
	note C_4, 4
	note B_3, 4
	note E_3, 4
	note B_3, 4
	note A#3, 4
	note D#3, 4
	note G_3, 4
	note A_3, 3
	snd_pan_both
	snd_ret

Song05_6FD9:
	snd_pan_left
	snd_duty12_env $43
	rest 5
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $46
	note B_3, 15
	snd_pan_both
	snd_pan_right
	snd_duty12_env $43
	rest 5
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $46
	note B_3, 15
	snd_pan_both
	snd_pan_left
	snd_duty12_env $43
	rest 5
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $46
	note B_3, 15
	snd_pan_both
	snd_pan_right
	snd_duty12_env $43
	rest 5
	note F#3, 4
	note B_3, 4
	note A_3, 4
	snd_duty12_env $46
	note E_3, 15
	snd_pan_both
	snd_ret

Song05_701A:
	snd_duty25_env $1F
	note F#3, 28
	snd_duty25_env $77
	note F#3, 36
	snd_ret

Song05_Ch3:
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 2
	snd_vol_4

Song05_702B:
	snd_transpose 0
	snd_duty_len_env40 $E0
	snd_call_3 Song05_7117
	snd_transpose 12
	snd_call_2 Song05_710A
	snd_duty_len_env40 $E0
	snd_call_4 Song05_70D9
	snd_call_8 Song05_70D2
	snd_call_2 Song05_7048
	snd_call_8 Song05_70CB
	snd_jump Song05_702B

Song05_7048:
	snd_duty_len_env40 $E0
	snd_vol_4
	note C_3, 8
	snd_vol_6
	note C_3, 4
	snd_vol_4
	note C_3, 4
	note C_3, 8
	note C_3, 4
	snd_vol_6
	note C_3, 4
	snd_vol_4
	note C_3, 8
	snd_vol_6
	note C_3, 4
	snd_vol_4
	note C_3, 4
	note C_3, 8
	note C_3, 4
	snd_vol_6
	note C_3, 4
	snd_vol_4
	note G#2, 8
	snd_vol_6
	note G#2, 4
	snd_vol_4
	note G#2, 4
	note G#2, 8
	note G#2, 4
	snd_vol_6
	note G#2, 4
	snd_vol_4
	note G#2, 8
	snd_vol_6
	note G#2, 4
	snd_vol_4
	note G#2, 4
	note G#2, 8
	note G#2, 4
	snd_vol_6
	note G#2, 4
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_2, 4
	snd_vol_4
	note F_2, 4
	note F_2, 8
	note F_2, 4
	snd_vol_6
	note F_2, 4
	snd_vol_4
	note G#2, 8
	snd_vol_6
	note G#2, 4
	snd_vol_4
	note G#2, 4
	note G#2, 8
	note G#2, 4
	snd_vol_6
	note G#2, 4
	snd_vol_4
	note A#2, 8
	snd_vol_6
	note A#2, 4
	snd_vol_4
	note A#2, 4
	note A#2, 8
	note A#2, 4
	snd_vol_6
	note A#2, 4
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 4
	snd_vol_4
	note B_2, 4
	note B_2, 8
	note B_2, 4
	snd_vol_6
	note B_2, 4
	snd_ret

Song05_70CB:
	note C_2, 8
	note C_2, 4
	note C_2, 4
	snd_ret

Song05_70D2:
	note G_2, 8
	note G_2, 4
	note G_2, 4
	snd_ret

Song05_70D9:
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note D_2, 8
	note D_2, 4
	note D_2, 4
	note D_2, 8
	note D_2, 4
	note D_2, 4
	note D#2, 8
	note D#2, 4
	note D#2, 4
	note D#2, 8
	note D#2, 4
	note D#2, 4
	note F_2, 8
	note F_2, 4
	note F_2, 4
	note F_2, 8
	note F_2, 4
	note F_2, 4
	snd_ret

Song05_710A:
	snd_duty_len_env40 $B0
	note G_2, 12
	note F#2, 12
	note F_2, 12
	note E_2, 12
	note D#2, 16
	snd_ret

Song05_7117:
	note B_2, 8
	note B_2, 4
	note B_2, 4
	note B_2, 8
	note B_2, 4
	note C#3, 4
	note D_3, 8
	note D_3, 4
	note D_3, 4
	note E_3, 8
	note E_3, 4
	note E_3, 4
	note B_2, 8
	note B_2, 4
	note B_2, 4
	note B_2, 8
	note B_2, 4
	note C#3, 4
	note D_3, 8
	note D_3, 4
	note D_3, 4
	note A_2, 8
	note A_2, 4
	note A_2, 4
	snd_ret

Song05_Ch4:
	snd_call_6 Song05_7198
	snd_call_2 Song05_7185
	snd_call_2 Song05_7171
	snd_call_1 Song05_715A
	snd_call_4 Song05_7171
	snd_jump Song05_Ch4

Song05_715A:
	snd_duty25_env $91
	note NOISE_14, 8
	snd_vol_3
	note NOISE_1, 4
	snd_vol 9
	note NOISE_14, 4
	snd_duty25_env $72
	note NOISE_9, 8
	snd_duty25_env $91
	note NOISE_14, 4
	snd_vol_3
	note NOISE_2, 4
	snd_ret

Song05_7171:
	snd_duty25_env $91
	note NOISE_14, 8
	snd_vol_3
	note NOISE_1, 4
	note NOISE_2, 4
	snd_duty25_env $72
	note NOISE_9, 8
	snd_duty25_env $31
	note NOISE_1, 4
	note NOISE_2, 4
	snd_ret

Song05_7185:
	snd_duty25_env $92
	note NOISE_14, 12
	note NOISE_14, 4
	snd_vol_8
	note NOISE_9, 8
	snd_vol 9
	note NOISE_14, 12
	note NOISE_14, 12
	snd_vol_8
	note NOISE_9, 16
	snd_ret

Song05_7198:
	snd_duty25_env $71
	note NOISE_14, 8
	snd_vol_3
	note NOISE_1, 4
	note NOISE_2, 4
	snd_duty25_env $32
	note NOISE_1, 8
	snd_duty25_env $32
	note NOISE_1, 4
	note NOISE_2, 4
	snd_duty25_env $71
	note NOISE_14, 8
	snd_vol_3
	note NOISE_1, 4
	note NOISE_2, 4
	snd_vol_7
	note NOISE_3, 8
	snd_vol_3
	note NOISE_1, 4
	note NOISE_2, 4
	snd_ret

Song00_Ch1:
	snd_end

Song00_Ch2:
	snd_end

Song00_Ch3:
	snd_end

Song00_Ch4:
	snd_end

Song06_Ch1:
	snd_call_1 Song06_7384
	snd_pan_left
	note B_3, 4
	note C_4, 4
	note B_3, 4
	note G_3, 4
	snd_call_1 Song06_7384
	snd_pan_left
	note B_3, 4
	note C_4, 4
	snd_pan_both
	snd_duty_env_len $80, $73, $80
	note D_4, 4
	note E_4, 4
	snd_call_2 Song06_7333
	snd_call_1 Song06_72B8
	snd_duty50_env $91
	note F_4, 4
	note G_4, 4
	snd_call_1 Song06_72B8
	note B_3, 8
	snd_call_2 Song06_727F
	snd_call_1 Song06_7246
	snd_call_1 Song06_720D
	snd_call_4 Song06_71FE
	snd_jump Song06_Ch1

Song06_71FE:
	snd_duty25_env $72
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	snd_ret

Song06_720D:
	snd_duty50_env $91
	note E_4, 4
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $91
	note G_4, 4
	note A_4, 4
	note E_4, 4
	snd_duty25_env $72
	note F_3, 8
	note F_3, 4
	note F_3, 8
	snd_duty50_env $91
	note G_4, 4
	note A_4, 4
	note E_4, 4
	snd_duty25_env $72
	note G#3, 8
	note G#3, 4
	note G#3, 8
	note G#3, 4
	note G#3, 8
	note G#3, 8
	note G#3, 4
	note A_3, 8
	note B_3, 8
	snd_ret

Song06_7246:
	snd_duty50_env $91
	note E_4, 4
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $91
	note C_4, 4
	note D_4, 4
	note E_4, 4
	snd_duty25_env $72
	note F_3, 8
	note F_3, 4
	note F_3, 8
	snd_duty50_env $91
	note D_4, 4
	note C_4, 4
	note D_4, 4
	snd_duty25_env $72
	note G#3, 8
	note G#3, 4
	note G#3, 8
	note G#3, 4
	note G#3, 8
	note G#3, 8
	note G#3, 4
	note A_3, 8
	note B_3, 8
	snd_ret

Song06_727F:
	snd_duty50_env $91
	note C_4, 4
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $91
	note A_3, 4
	note B_3, 4
	note C_4, 4
	snd_duty25_env $72
	note F_3, 8
	note F_3, 4
	note F_3, 8
	snd_duty50_env $91
	note B_3, 4
	note A_3, 4
	note B_3, 4
	snd_duty25_env $72
	note G#3, 8
	note G#3, 4
	note G#3, 8
	note G#3, 4
	note G#3, 8
	note G#3, 8
	note G#3, 4
	note A_3, 8
	note B_3, 8
	snd_ret

Song06_72B8:
	snd_duty50_env $91
	note A_4, 4
	snd_duty25_env $72
	note F_4, 8
	note F_4, 4
	note F_4, 8
	snd_duty50_env $91
	note G_4, 4
	note F_4, 4
	note G_4, 4
	snd_duty25_env $72
	note D_4, 8
	note D_4, 4
	note D_4, 8
	snd_duty50_env $91
	note F_4, 4
	note E_4, 4
	note F_4, 4
	snd_duty25_env $72
	note C_4, 8
	note C_4, 4
	note C_4, 8
	snd_duty50_env $91
	note D_4, 4
	note C_4, 4
	note D_4, 4
	snd_duty25_env $72
	note B_3, 8
	note B_3, 4
	note B_3, 8
	snd_duty50_env $91
	note C_4, 4
	note D_4, 4
	note E_4, 4
	snd_duty25_env $72
	note C_4, 8
	note C_4, 4
	note C_4, 8
	snd_duty50_env $91
	note D_4, 4
	note C_4, 4
	note D_4, 4
	snd_duty25_env $72
	note B_3, 8
	note B_3, 4
	note B_3, 8
	snd_duty50_env $91
	note C_4, 4
	note B_3, 4
	note C_4, 4
	snd_duty25_env $33
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty25_env $62
	note A_3, 4
	note A_3, 8
	note A_3, 8
	snd_duty25_env $81
	note A_3, 4
	note A_3, 8
	snd_ret

Song06_7333:
	note F_4, 4
	snd_duty_env_len $40, $62, $80
	note D_4, 8
	note D_4, 4
	note D_4, 8
	snd_duty_env_len $80, $73, $80
	note E_4, 4
	note C_4, 4
	note D_4, 4
	snd_duty_env_len $40, $62, $80
	note B_3, 8
	note B_3, 4
	note B_3, 8
	snd_duty_env_len $80, $73, $80
	note E_4, 4
	note C_4, 4
	note D_4, 4
	snd_duty_env_len $40, $62, $80
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty_env_len $80, $73, $80
	note E_4, 4
	note C_4, 4
	note D_4, 4
	snd_duty_env_len $40, $62, $80
	note B_3, 8
	note B_3, 4
	note B_3, 8
	snd_duty_env_len $80, $73, $80
	note D_4, 4
	note E_4, 4
	snd_ret

Song06_7384:
	rest 8
	snd_pan_both
	snd_duty_env_len $40, $73, $80
	note A_3, 8
	note D_4, 24
	note G_3, 8
	note D_4, 24
	note A_3, 8
	note D_4, 16
	snd_pan_right
	snd_duty_env_len $00, $71, $80
	note B_3, 4
	note C_4, 4
	note B_3, 4
	note G_3, 4
	snd_ret

Song06_Ch2:
	snd_call_1 Song06_7593
	snd_pan_left
	note B_3, 4
	note C_4, 4
	note B_3, 4
	note G_3, 1
	snd_call_1 Song06_7593
	snd_pan_left
	note B_3, 4
	note C_4, 4
	snd_duty_env_len $80, $57, $80
	snd_pan_right
	note D_4, 4
	note E_4, 4
	snd_call_2 Song06_753A
	snd_call_1 Song06_74B2
	snd_duty50_env $62
	rest 2
	note F_4, 4
	note G_4, 2
	rest 3
	snd_call_1 Song06_74B2
	note G_3, 8
	snd_call_2 Song06_7473
	snd_call_1 Song06_7434
	snd_call_1 Song06_73F5
	snd_call_4 Song06_73E6
	snd_jump Song06_Ch2

Song06_73E6:
	snd_duty25_env $72
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note E_3, 4
	snd_ret

Song06_73F5:
	snd_duty50_env $62
	rest 2
	note E_4, 2
	snd_duty25_env $72
	note C_4, 8
	note C_4, 4
	note C_4, 8
	snd_duty50_env $62
	rest 2
	note G_4, 4
	note A_4, 4
	note E_4, 2
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $62
	rest 2
	note G_4, 4
	note A_4, 4
	note E_4, 2
	snd_duty25_env $72
	note B_3, 8
	note B_3, 4
	note B_3, 8
	note B_3, 4
	note B_3, 8
	note B_3, 8
	note B_3, 4
	note C_4, 8
	note D_4, 8
	snd_ret

Song06_7434:
	snd_duty50_env $62
	rest 2
	note E_4, 2
	snd_duty25_env $72
	note C_4, 8
	note C_4, 4
	note C_4, 8
	snd_duty50_env $62
	rest 2
	note C_4, 4
	note D_4, 4
	note E_4, 2
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $62
	rest 2
	note D_4, 4
	note C_4, 4
	note D_4, 2
	snd_duty25_env $72
	note B_3, 8
	note B_3, 4
	note B_3, 8
	note B_3, 4
	note B_3, 8
	note B_3, 8
	note B_3, 4
	note C_4, 8
	note D_4, 8
	snd_ret

Song06_7473:
	snd_duty50_env $62
	rest 2
	note C_4, 2
	snd_duty25_env $72
	note E_3, 8
	note E_3, 4
	note E_3, 8
	snd_duty50_env $62
	rest 2
	note A_3, 4
	note B_3, 4
	note C_4, 2
	snd_duty25_env $72
	note D_3, 8
	note D_3, 4
	note D_3, 8
	snd_duty50_env $62
	rest 2
	note B_3, 4
	note A_3, 4
	note B_3, 2
	snd_duty25_env $72
	note E_3, 8
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note E_3, 8
	note E_3, 8
	note E_3, 4
	note F#3, 8
	note G#3, 8
	snd_ret

Song06_74B2:
	snd_duty50_env $62
	rest 1
	snd_pan_both
	snd_duty25_env $72
	note C_4, 8
	note C_4, 4
	note C_4, 8
	snd_duty50_env $62
	rest 2
	note G_4, 4
	note F_4, 4
	note G_4, 2
	snd_duty25_env $72
	note B_3, 8
	note B_3, 4
	note B_3, 8
	snd_duty50_env $62
	rest 2
	note F_4, 4
	note E_4, 4
	note F_4, 2
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $62
	rest 2
	note D_4, 4
	note C_4, 4
	note D_4, 2
	snd_duty25_env $72
	note F_3, 8
	note F_3, 4
	note F_3, 8
	snd_duty50_env $62
	rest 2
	note C_4, 4
	note D_4, 4
	note E_4, 2
	snd_duty25_env $72
	note A_3, 8
	note A_3, 4
	note A_3, 8
	snd_duty50_env $62
	rest 2
	note D_4, 4
	note C_4, 4
	note D_4, 2
	snd_duty25_env $72
	note G_3, 8
	note G_3, 4
	note G_3, 8
	snd_duty50_env $62
	rest 2
	note C_4, 4
	note B_3, 4
	note C_4, 2
	snd_duty25_env $33
	note F_3, 8
	note F_3, 4
	note F_3, 8
	snd_duty25_env $62
	note F_3, 4
	note F_3, 8
	note F_3, 8
	snd_duty25_env $81
	note F_3, 4
	note F_3, 8
	snd_ret

Song06_753A:
	note F_4, 1
	snd_duty_env_len $40, $62, $80
	snd_pan_both
	note A_3, 8
	note A_3, 4
	note A_3, 11
	snd_duty_env_len $80, $57, $80
	snd_pan_left
	note E_4, 4
	note C_4, 4
	note D_4, 1
	snd_duty_env_len $40, $62, $80
	snd_pan_both
	note G_3, 8
	note G_3, 4
	note G_3, 11
	snd_duty_env_len $80, $57, $80
	snd_pan_right
	note E_4, 4
	note C_4, 4
	note D_4, 1
	snd_duty_env_len $40, $62, $80
	snd_pan_both
	note F_3, 8
	note F_3, 4
	note F_3, 11
	snd_duty_env_len $80, $57, $80
	snd_pan_left
	note E_4, 4
	note C_4, 4
	note D_4, 1
	snd_duty_env_len $40, $62, $80
	snd_pan_both
	note G_3, 8
	note G_3, 4
	note G_3, 11
	snd_duty_env_len $80, $57, $80
	snd_pan_right
	note D_4, 4
	note E_4, 4
	snd_ret

Song06_7593:
	rest 8
	snd_vibrato_delay 2, 1, 2, 1
	rest 5
	snd_duty_env_len $40, $57, $80
	snd_pan_left
	note A_3, 8
	note D_4, 24
	snd_pan_right
	note G_3, 8
	note D_4, 24
	snd_pan_left
	note A_3, 8
	note D_4, 14
	snd_pan_right
	snd_duty_env_len $00, $36, $80
	note B_3, 4
	note C_4, 4
	note B_3, 4
	note G_3, 4
	snd_ret

Song06_Ch3:
	snd_duty_len_env40 $F0
	snd_vibrato_delay 2, 0, 1, 3
	snd_wave 3
	snd_transpose 12
	snd_wave 2

Song06_75CA:
	snd_call_4 Song06_7677
	snd_transpose 12
	snd_call_2 Song06_75E5
	snd_call_4 Song06_75DB
	snd_call_4 Song06_7618
	snd_jump Song06_75CA

Song06_75DB:
	snd_call_1 Song06_7618
	snd_call_1 Song06_7664
	snd_call_2 Song06_7651
	snd_ret

Song06_75E5:
	snd_call_1 Song06_7664
	snd_call_1 Song06_7651
	snd_call_1 Song06_763E
	snd_call_1 Song06_762B
	snd_call_1 Song06_7618
	snd_call_1 Song06_762B
	snd_call_1 Song06_75FB
	snd_ret

Song06_75FB:
	snd_duty_len_env40 $F0
	snd_vol_2
	note F_2, 4
	snd_vol_6
	note F_2, 8
	note F_2, 4
	note F_2, 8
	snd_vol_4
	note F_2, 4
	note F_2, 8
	note F_2, 8
	snd_vol_2
	note F_2, 4
	note F_2, 8
	note G_2, 4
	note G_2, 4
	snd_ret

Song06_7618:
	snd_duty_len_env40 $F0
	snd_vol_2
	note A_2, 4
	snd_vol_4
	note A_2, 8
	note A_2, 4
	snd_vol_2
	note A_2, 8
	snd_vol_4
	note A_2, 4
	note A_2, 4
	snd_ret

Song06_762B:
	snd_duty_len_env40 $F0
	snd_vol_2
	note G_2, 4
	snd_vol_4
	note G_2, 8
	note G_2, 4
	snd_vol_2
	note G_2, 8
	snd_vol_4
	note G_2, 4
	note G_2, 4
	snd_ret

Song06_763E:
	snd_duty_len_env40 $F0
	snd_vol_2
	note F_2, 4
	snd_vol_4
	note F_2, 8
	note F_2, 4
	snd_vol_2
	note F_2, 8
	snd_vol_4
	note F_2, 4
	note F_2, 4
	snd_ret

Song06_7651:
	snd_duty_len_env40 $F0
	snd_vol_2
	note E_2, 4
	snd_vol_4
	note E_2, 8
	note E_2, 4
	snd_vol_2
	note E_2, 8
	snd_vol_4
	note E_2, 4
	note E_2, 4
	snd_ret

Song06_7664:
	snd_duty_len_env40 $F0
	snd_vol_2
	note D_2, 4
	snd_vol_4
	note D_2, 8
	note D_2, 4
	snd_vol_2
	note D_2, 8
	snd_vol_4
	note D_2, 4
	note D_2, 4
	snd_ret

Song06_7677:
	snd_transpose 12
	snd_call_1 Song06_768C
	snd_transpose 14
	snd_call_1 Song06_768C
	snd_transpose 15
	snd_call_1 Song06_768C
	snd_transpose 17
	snd_call_1 Song06_768C
	snd_ret

Song06_768C:
	snd_duty_env_len $F0, $40, $40
	snd_vol_4
	note D_2, 4
	note D_2, 8
	note D_2, 4
	note D_2, 8
	note D_2, 4
	snd_duty_env_len $F0, $40, $40
	snd_vol_6
	note D_2, 4
	snd_ret

Song06_Ch4:
	snd_duty_env_len $00, $71, $80

Song06_76A7:
	snd_call_7 Song06_7743
	snd_call_1 Song06_771C
	snd_call_7 Song06_7743
	snd_call_1 Song06_771C
	snd_call_6 Song06_7703
	snd_call_1 Song06_76CF
	snd_call_6 Song06_7703
	snd_call_1 Song06_76CF
	snd_call_4 Song06_76CB
	snd_call_3 Song06_7703
	snd_call_1 Song06_76EC
	snd_jump Song06_76A7

Song06_76CB:
	snd_call_4 Song06_7703
	snd_ret

Song06_76CF:
	snd_duty12_env $91
	note NOISE_14, 4
	snd_vol_3
	note NOISE_7, 8
	note NOISE_7, 4
	note NOISE_7, 8
	snd_vol_6
	note NOISE_7, 4
	note NOISE_7, 8
	note NOISE_7, 8
	snd_vol 9
	note NOISE_7, 4
	note NOISE_7, 8
	note NOISE_9, 4
	note NOISE_9, 4
	snd_ret

Song06_76EC:
	snd_duty12_env $91
	note NOISE_14, 4
	snd_vol_4
	note NOISE_14, 4
	snd_vol_4
	note NOISE_2, 4
	snd_vol 9
	note NOISE_14, 4
	snd_duty12_env $72
	note NOISE_9, 8
	note NOISE_9, 4
	note NOISE_9, 4
	snd_ret

Song06_7703:
	snd_duty12_env $91
	note NOISE_14, 4
	snd_vol_4
	note NOISE_14, 4
	snd_vol_4
	note NOISE_2, 4
	snd_vol 9
	note NOISE_14, 4
	snd_duty12_env $72
	note NOISE_9, 8
	snd_duty12_env $31
	note NOISE_2, 4
	note NOISE_3, 4
	snd_ret

Song06_771C:
	snd_duty_env_len $80, $91, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $61, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $41, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $91, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $63, $80
	note NOISE_2, 8
	snd_duty_env_len $80, $61, $80
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

Song06_7743:
	snd_duty_env_len $80, $91, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $61, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $41, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $21, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $63, $80
	note NOISE_2, 8
	snd_duty_env_len $80, $41, $80
	note NOISE_14, 4
	snd_duty_env_len $80, $21, $80
	note NOISE_14, 4
	snd_ret

Song11_Ch1:
	snd_duty12_env $82
	note G_3, 4
	note A#3, 4
	snd_call_1 Song11_77BC

Song11_7777:
	snd_call_2 Song11_77BC
	snd_call_1 Song11_778B
	rest 8
	snd_call_1 Song11_778B
	snd_duty12_env $82
	note G_3, 4
	note A#3, 4
	snd_jump Song11_7777

Song11_778B:
	snd_duty12_env $74
	note G#3, 4
	note G#3, 4
	note G#3, 4
	note A#3, 12
	snd_duty50_env $81
	snd_length 4
	note D#4
	note D#4
	note D_4
	note D_4
	note A#3
	note A#3
	note D#4
	note D#4
	note D_4
	note A#3
	snd_duty12_env $74
	note G#3
	note G#3
	note G#3
	snd_length_off
	note A#3, 12
	snd_duty50_env $91
	note D#4, 4
	note D#4, 4
	note D_4, 4
	note D_4, 4
	note A#3, 4
	note A#3, 4
	note F_4, 8
	snd_ret

Song11_77BC:
	note C_4, 4
	note A#3, 4
	note G_3, 4
	snd_duty12_env $74
	note D#4, 12
	snd_duty12_env $82
	note G_3, 4
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note G_3, 4
	snd_duty12_env $74
	note A#3, 12
	snd_duty12_env $82
	note G_3, 4
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note G_3, 4
	snd_duty12_env $74
	note D#4, 12
	snd_duty12_env $82
	note C_4, 4
	note A#3, 4
	snd_duty12_env $74
	note G#3, 8
	note G#3, 8
	note A#3, 8
	snd_duty12_env $82
	note G_3, 4
	note A#3, 4
	snd_ret

Song11_Ch2:
	snd_duty12_env $45
	rest 3
	note G_3, 4
	note A#3, 4
	snd_call_1 Song11_7857

Song11_7806:
	snd_call_2 Song11_7857
	snd_call_1 Song11_781A
	rest 8
	snd_call_1 Song11_781A
	snd_duty12_env $45
	note G_3, 4
	note A#3, 4
	snd_jump Song11_7806

Song11_781A:
	snd_duty12_env $74
	note D#3, 4
	note D#3, 4
	note D#3, 4
	note F_3, 12
	snd_duty50_env $42
	snd_pan_right
	rest 3
	snd_length 4
	note D#4
	note D#4
	note D_4
	note D_4
	note A#3
	note A#3
	note D#4
	note D#4
	note D_4
	snd_length_off
	note A#3, 1
	snd_pan_both
	snd_duty12_env $74
	note D#3, 4
	note D#3, 4
	note D#3, 4
	note F_3, 12
	snd_duty50_env $42
	snd_pan_left
	rest 3
	note D#4, 4
	note D#4, 4
	note D_4, 4
	note D_4, 4
	note A#3, 4
	note A#3, 4
	note F_4, 5
	snd_pan_both
	snd_ret

Song11_7857:
	note C_4, 4
	note A#3, 4
	note G_3, 1
	snd_duty12_env $74
	note A#3, 12
	snd_duty12_env $45
	rest 3
	note G_3, 4
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note G_3, 1
	snd_duty12_env $74
	note F_3, 12
	snd_duty12_env $45
	rest 3
	note G_3, 4
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note G_3, 1
	snd_duty12_env $74
	note A#3, 12
	snd_duty12_env $45
	rest 3
	note C_4, 4
	note A#3, 1
	snd_duty12_env $74
	note D#3, 8
	note D#3, 8
	note F_3, 8
	snd_duty12_env $45
	rest 3
	note G_3, 4
	note A#3, 4
	snd_ret

Song11_Ch3:
	rest 8
	rest 128
	snd_wave 2
	snd_transpose 12
	snd_duty_len_env40 $E0

Song11_78A8:
	snd_call_6 Song11_78E6
	snd_call_1 Song11_78D9
	snd_call_6 Song11_78E6
	snd_call_1 Song11_78D9
	snd_call_4 Song11_78BA
	snd_jump Song11_78A8

Song11_78BA:
	snd_vol_2
	note G#2, 3
	rest 1
	note G#2, 3
	rest 1
	note G#2, 3
	rest 1
	note A#2, 12
	snd_vol_4
	note A#2, 8
	snd_vol_2
	note A#2, 8
	snd_vol_4
	note A#2, 8
	snd_vol_2
	note A#2, 8
	snd_vol_4
	note A#2, 8
	snd_ret

Song11_78D9:
	snd_vol_2
	note G#2, 8
	snd_vol_4
	note G#2, 8
	snd_vol_2
	note A#2, 8
	snd_vol_4
	note A#2, 8
	snd_ret

Song11_78E6:
	snd_vol_2
	note C_2, 8
	snd_vol_4
	note C_3, 8
	snd_ret

Song11_Ch4:
	rest 8
	rest 128
	snd_duty12_env $81

Song11_78F3:
	snd_call_8 Song11_78FC
	snd_call_8 Song11_78FC
	snd_jump Song11_78F3

Song11_78FC:
	snd_vol_8
	note NOISE_14, 8
	snd_vol 5
	note NOISE_2, 8
	snd_duty12_env $74
	note NOISE_5, 8
	snd_duty12_env $51
	note NOISE_2, 8
	snd_ret

Song12_Ch1:
	snd_call 1, Song12_79CA
	snd_call 1, Song12_79AB

Song12_7914:
	snd_call 3, Song12_79CA
	snd_call 1, Song12_798E
	snd_call 3, Song12_79CA
	snd_call 1, Song12_798E
	snd_call 1, Song12_7969
	snd_call 1, Song12_795E
	snd_call 1, Song12_7969
	snd_call 1, Song12_794F
	snd_call 3, Song12_79CA
	snd_call 1, Song12_798E
	snd_call 1, Song12_7969
	snd_call 1, Song12_795E
	snd_call 1, Song12_7969
	snd_call 1, Song12_794F
	snd_jump Song12_7914

Song12_794F:
	snd_duty25_env $A4
	note D_3, 12
	note E_3, 12
	note G_3, 12
	note E_3, 12
	note G_3, 8
	note E_3, 8
	snd_ret

Song12_795E:
	snd_duty25_env $A3
	note F_3, 8
	note F_3, 8
	snd_duty25_env $A5
	note G_3, 16
	snd_ret

Song12_7969:
	snd_duty25_env $A1
	note G_3, 4
	note A_3, 8
	note A_3, 4
	snd_duty25_env $A5
	note C_4, 16
	snd_duty25_env $A1
	note G_3, 4
	note A_3, 8
	note A_3, 4
	snd_duty25_env $A5
	note D_4, 16
	snd_duty25_env $A1
	note G_3, 4
	note A_3, 8
	note A_3, 4
	snd_duty25_env $A5
	note C_4, 16
	snd_ret

Song12_798E:
	snd_duty25_env $A1
	note F_3, 4
	note F_3, 4
	note F_3, 4
	note F_3, 4
	snd_duty25_env $A2
	note G_3, 8
	snd_duty25_env $A1
	note G_3, 4
	note G_3, 4
	snd_duty25_env $A3
	note E_3, 12
	note G_3, 12
	note E_3, 8
	snd_ret

Song12_79AB:
	snd_duty25_env $91
	note G_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	snd_duty25_env $92
	note C_4, 8
	snd_duty25_env $91
	note A_3, 4
	note G_3, 4
	snd_duty25_env $92
	note F_3, 8
	note F_3, 8
	snd_duty25_env $94
	note G_3, 16
	snd_ret

Song12_79CA:
	snd_duty25_env $91
	note G_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	snd_duty25_env $92
	note C_4, 8
	snd_duty25_env $91
	note A_3, 4
	note G_3, 4
	snd_duty25_env $92
	note D_4, 8
	snd_duty25_env $91
	note C_4, 4
	note A_3, 4
	note C_4, 4
	snd_duty25_env $82
	note A_3, 8
	snd_duty25_env $91
	note A_3, 4
	snd_ret

Song12_Ch2:
	snd_call 1, Song12_7A6D
	snd_call 1, Song12_7A4A

Song12_79FB:
	snd_call 3, Song12_7A6D
	snd_transpose -5
	snd_call 1, Song12_798E
	snd_transpose 0
	snd_call 3, Song12_7A6D
	snd_transpose -5
	snd_call 1, Song12_798E
	snd_transpose 0
	snd_transpose -5
	snd_call 1, Song12_7969
	snd_call 1, Song12_795E
	snd_call 1, Song12_7969
	snd_call 1, Song12_794F
	snd_transpose 0
	snd_call 3, Song12_7A6D
	snd_transpose -5
	snd_call 1, Song12_798E
	snd_transpose 0
	snd_transpose -5
	snd_call 1, Song12_7969
	snd_call 1, Song12_795E
	snd_call 1, Song12_7969
	snd_call 1, Song12_794F
	snd_transpose 0
	snd_jump Song12_79FB

Song12_7A4A:
	snd_duty25_env $53
	rest 3
	note G_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 1
	snd_duty25_env $92
	note G_3, 8
	snd_duty25_env $53
	rest 3
	note A_3, 4
	note G_3, 1
	snd_duty25_env $92
	note C_3, 8
	note C_3, 8
	snd_duty25_env $94
	note D_3, 16
	snd_ret

Song12_7A6D:
	snd_duty25_env $53
	rest 3
	note G_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 1
	snd_duty25_env $92
	note G_3, 8
	snd_duty25_env $53
	rest 3
	note A_3, 4
	note G_3, 1
	snd_duty25_env $92
	note A_3, 8
	snd_duty25_env $53
	rest 3
	note C_4, 4
	note A_3, 1
	snd_duty25_env $91
	note G_3, 4
	snd_duty25_env $82
	note E_3, 8
	snd_duty25_env $91
	note E_3, 4
	snd_ret

Song12_Ch3:
	snd_wave 2
	snd_transpose 12
	snd_vibrato_delay 1, 0, 1, 2
	snd_duty_env_len $F0, $40, $40
	snd_vol_4
	rest 96
	note F_2, 4
	note F_2, 4
	note F_2, 4
	note F_2, 4
	note G_2, 4
	note G_2, 4
	note G_2, 4
	note G_2, 4

Song12_7ABE:
	snd_duty_env_len $E0, $40, $40
	snd_call 2, Song12_7B97
	snd_call 2, Song12_7B8E
	snd_call 2, Song12_7B97
	snd_call 1, Song12_7B73
	snd_duty_env_len $E0, $40, $40
	snd_call 2, Song12_7B97
	snd_call 2, Song12_7B8E
	snd_call 2, Song12_7B97
	snd_call 1, Song12_7B73
	snd_call 1, Song12_7B42
	snd_duty_env_len $E0, $40, $40
	note F_2, 8
	note F_2, 8
	snd_duty_env_len $90, $40, $40
	note G_2, 16
	snd_call 1, Song12_7B42
	snd_call 1, Song12_7B31
	snd_duty_env_len $E0, $40, $40
	snd_call 2, Song12_7B97
	snd_call 2, Song12_7B8E
	snd_call 2, Song12_7B97
	snd_call 1, Song12_7B73
	snd_call 1, Song12_7B42
	snd_duty_env_len $E0, $40, $40
	note F_2, 8
	note F_2, 8
	snd_duty_env_len $90, $40, $40
	note G_2, 16
	snd_call 1, Song12_7B42
	snd_call 1, Song12_7B31
	snd_jump Song12_7ABE

Song12_7B31:
	snd_duty_env_len $B0, $40, $40
	note D_2, 12
	note E_2, 12
	note G_2, 12
	note E_2, 12
	note G_2, 8
	note E_2, 8
	snd_ret

Song12_7B42:
	snd_duty_env_len $E0, $40, $40
	note G_2, 4
	note A_2, 8
	note A_2, 4
	snd_duty_env_len $90, $40, $40
	note C_3, 16
	snd_duty_env_len $E0, $40, $40
	note G_2, 4
	note A_2, 8
	note A_2, 4
	snd_duty_env_len $90, $40, $40
	note D_3, 16
	snd_duty_env_len $E0, $40, $40
	note G_2, 4
	note A_2, 8
	note A_2, 4
	snd_duty_env_len $90, $40, $40
	note C_3, 16
	snd_ret

Song12_7B73:
	snd_duty_env_len $F0, $40, $40
	note F_2, 4
	note F_2, 4
	note F_2, 4
	note F_2, 3
	rest 1
	snd_duty_env_len $D0, $40, $40
	note G_2, 16
	note E_2, 12
	note G_2, 12
	note E_2, 8
	snd_ret

Song12_7B8E:
	note G_2, 8
	note G_2, 8
	note G_2, 8
	note G_2, 8
	snd_ret

Song12_7B97:
	note A_2, 8
	note A_2, 8
	note A_2, 8
	note A_2, 8
	snd_ret

Song12_Ch4:
	rest 96
	snd_duty_env_len $00, $81, $80
	snd_vol 5
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4
	snd_vol_6
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4

Song12_7BB9:
	snd_call 7, Song12_7C75
	snd_call 1, Song12_7C31
	snd_call 7, Song12_7C75
	snd_call 1, Song12_7C31
	snd_call 3, Song12_7C20
	snd_call 1, Song12_7C11
	snd_call 3, Song12_7C20
	snd_call 4, Song12_7C04
	snd_duty_env_len $00, $83, $80
	note NOISE_7, 8
	note NOISE_7, 8
	snd_call 7, Song12_7C4A
	snd_call 1, Song12_7C31
	snd_call 3, Song12_7C20
	snd_call 1, Song12_7C11
	snd_call 3, Song12_7C20
	snd_call 4, Song12_7C04
	snd_duty_env_len $00, $83, $80
	note NOISE_7, 8
	note NOISE_7, 8
	snd_jump Song12_7BB9

Song12_7C04:
	snd_duty_env_len $00, $81, $80
	snd_vol_7
	note NOISE_7, 4
	snd_vol_4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song12_7C11:
	snd_duty_env_len $00, $81, $80
	note NOISE_13, 8
	note NOISE_13, 8
	snd_duty_env_len $00, $74, $80
	note NOISE_7, 16
	snd_ret

Song12_7C20:
	snd_duty_env_len $00, $81, $80
	note NOISE_13, 4
	note NOISE_13, 8
	note NOISE_13, 4
	snd_duty_env_len $00, $74, $80
	note NOISE_7, 16
	snd_ret

Song12_7C31:
	snd_duty_env_len $00, $71, $80
	note NOISE_7, 4
	snd_vol_4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_vol_7
	note NOISE_7, 4
	snd_vol_4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_vol_7
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

Song12_7C4A:
	snd_duty_env_len $00, $91, $80
	note NOISE_13, 4
	snd_vol_3
	note NOISE_2, 4
	snd_duty_env_len $00, $91, $80
	note NOISE_7, 4
	snd_duty_env_len $00, $31, $80
	note NOISE_2, 4
	snd_duty_env_len $00, $91, $80
	note NOISE_13, 4
	snd_vol_3
	note NOISE_2, 4
	snd_duty_env_len $00, $91, $80
	note NOISE_7, 4
	snd_duty_env_len $00, $31, $80
	note NOISE_2, 4
	snd_ret

Song12_7C75:
	snd_duty_env_len $00, $A1, $80
	note NOISE_13, 4
	snd_vol_3
	note NOISE_2, 4
	snd_vol 5
	note NOISE_2, 4
	snd_vol_3
	note NOISE_2, 4
	snd_duty_env_len $00, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $00, $31, $80
	note NOISE_2, 4
	snd_vol 5
	note NOISE_2, 4
	snd_vol_3
	note NOISE_2, 4
	snd_ret
