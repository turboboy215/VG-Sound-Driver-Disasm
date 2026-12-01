; Beetlejuice - sound driver and data (Rare)
; Bank 2 $51BC-$76A6
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "BJ_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "BJ_macros.inc"

SECTION "Beetlejuice sound 1", ROMX[$51BC], BANK[$02]

; Once per frame, after SndUpdate: write each channel's changed registers from its output image
; (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_51C1:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_51CD
	ld a,[hl]
	ld [de],a

Snd_51CD:
	inc de
	inc l
	rr c
	jr nc,Snd_51D5
	ld a,[hl]
	ld [de],a

Snd_51D5:
	inc de
	inc l
	rr c
	jr nc,Snd_51DD
	ld a,[hl]
	ld [de],a

Snd_51DD:
	inc de
	inc l
	rr c
	jr nc,Snd_51E9
	ld a,[hl]
	inc l
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_51E9:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_51C1
	ret

; Sound on: NR10 = 0, NR30 = $80, NR50 = NR51 = NR52 = $FF; returns a = 1.
; Nothing in the ROM calls it.
SndSoundOn:
	xor a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR50],a
	ldh [rNR51],a
	ldh [rNR52],a
	ld a,$01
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
	ld a,$01
	ld l,CH_MUS_ON
	ld [hl],a
	ld l,CH_MUS_LEN
	ld [hl],a
	xor a
	ld l,CH_FIX_LEN
	ld [hl],a
	ld l,CH_UNUSED_0D
	ld [hl],a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_TRANSPOSE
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

; b = channel page, a = SFX number: start the SFX unless the channel plays a higher number
SndStartSfx:
	ld h,b
	ld l,CH_SFX_ON
	cp [hl]
	jr c,Snd_528A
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

Snd_5284:
	inc de
	ld l,CH_SFX_PTR
	ld [hl],e
	inc l
	ld [hl],d

Snd_528A:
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
	jp Snd_5284

; Once per frame: add the tempo to the accumulator (a carry is a music tick), then update the four channels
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

; h = channel page: on a tick, count down the note length and read the next notes and commands;
; between ticks, run the slide and the vibrato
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
	jr nc,Snd_5336
	call MusCommand
	jr MusUpdate_Read

Snd_5336:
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

MusNote_Output:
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
	jr nz,Snd_5378
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_5378:
	ld l,CH_MUS_LEN
	ld [hl],a
	ret

MusRest:
	ld l,CH_VOL
	ld [hl],$00
	jr MusNote_Output

MusEffects:
	call MusSlide
	call MusVibrato
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call z,MusCopyRegs
	ret

; Slide (the one-note pitch bend set by snd_slide)
MusSlide:
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	and a
	jr z,Snd_53DA
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_539F
	dec [hl]
	jr nz,Snd_53DA

Snd_539F:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	jr nz,Snd_53DA
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_53B3
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_53B3:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_53C2
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_53C5

Snd_53C2:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_53C5:
	bit 7,a
	jr nz,Snd_53CA
	inc c

Snd_53CA:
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

Snd_53DA:
	ret

; Vibrato: a triangle of CH_VIB_LEN steps of CH_VIB_STEP, one step every CH_VIB_SPEED frames
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_5412
	ld l,CH_VIB_TIMER
	dec [hl]
	jr nz,Snd_5412
	inc l
	ld a,[hl]
	dec l
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_53F4
	dec b

Snd_53F4:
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
	jr nz,Snd_5412
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	xor a
	sub [hl]
	ld [hl],a

Snd_5412:
	ret

; Mark all four registers for writing and retrigger the channel, then copy the image
MusTrigger:
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F

; Copy NRx1-NRx4 to the output image; NRx2 = (envelope & $0F) | volume, bit 3 cleared at volume 0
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
	jr nz,Snd_542E
	res 3,b

Snd_542E:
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

; a = command: call its handler from TblMusCmd with de = the music pointer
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
	dw MusCmd_Length4	; $17 snd_length_4
	dw MusCmd_Vol4	; $18 snd_vol_4
	dw MusCmd_Vol8	; $19 snd_vol_8
	dw MusCmd_Vol2	; $1A snd_vol_2
	dw MusCmd_Length8	; $1B snd_length_8
	dw MusCmd_Call1	; $1C snd_call_1
	dw MusCmd_Call2	; $1D snd_call_2
	dw MusCmd_VibratoTrill	; $1E snd_vibrato_trill
	dw MusCmd_Vol7	; $1F snd_vol_7
	dw MusCmd_Vol5	; $20 snd_vol_5
	dw MusCmd_Length2	; $21 snd_length_2
	dw MusCmd_Vol3	; $22 snd_vol_3
	dw MusCmd_Vol9	; $23 snd_vol_9
	dw MusCmd_Length1	; $24 snd_length_1

MusCmd_Sweep:
	ld a,[de]
	ldh [rNR10],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_54A9

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_54A9:
	ld l,CH_SLIDE_STEP
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_REV
	ld [hl],a
	jp MusCmd_Next

; Read delay, speed, count of snd_slide; returns a = step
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

; b = the channel's NR51 mask from TblPanMask, a = its complement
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

; NR51 mask per channel (the bits it clears)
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

; Skip one argument byte, then store the music pointer
MusCmd_Next:
	inc de

MusCmd_Store:
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ret

MusCmd_Call2:
	ld a,$02
	jp MusCall_Push

MusCmd_Call1:
	ld a,$01
	jp MusCall_Push

MusCmd_Call:
	ld a,[de]
	inc de

MusCall_Push:
	ld l,CH_CALL_COUNT
	ld [hl],a
	ld l,CH_CALL_PTR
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

MusCmd_Ret:
	ld l,CH_CALL_COUNT
	dec [hl]
	jr z,Snd_5557
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	jp MusCall_Jump

Snd_5557:
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
	jp MusCmd_Next

MusCmd_Length1:
	ld a,$01
	jp SetFixLen

MusCmd_Length2:
	ld a,$02
	jp SetFixLen

MusCmd_Length4:
	ld a,$04
	jp SetFixLen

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
	jp MusCmd_Next

; Read the three snd_vibrato arguments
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

MusCmd_Vol2:
	ld a,$20
	jp SetVol

MusCmd_Vol5:
	ld a,$30
	jp SetVol

MusCmd_Vol3:
	ld a,$50
	jp SetVol

MusCmd_Vol7:
	ld a,$70
	jp SetVol

MusCmd_Vol8:
	ld a,$80
	jp SetVol

MusCmd_Vol9:
	ld a,$90
	jp SetVol

MusCmd_Vol4:
	ld a,$40

SetVol:
	ld l,CH_VOL_SET
	ld [hl],a
	jp MusCmd_Store

MusCmd_Vol:
	ld l,CH_VOL_SET
	ld a,[de]
	add a,a
	add a,a
	add a,a
	add a,a
	ld [hl],a
	jp MusCmd_Next

MusCmd_Tempo:
	ld c,$00

SetTempo:
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	jp MusCmd_Next

MusCmd_TempoAdd:
	ld a,[wSndTempo]
	ld c,a
	jr SetTempo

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

; Copy bc bytes from hl to de
SndMemCopy:
	ld a,[hli]
	ld [de],a
	inc de
	dec bc
	ld a,b
	or c
	jr nz,SndMemCopy
	ret

; SFX pointers, indexed by number / 2
TblSfx:
	dw Sfx00	; SFX number 0
	dw Sfx01	; SFX number 2
	dw Sfx02	; SFX number 4
	dw Sfx03	; SFX number 6
	dw Sfx04	; SFX number 8
	dw Sfx05	; SFX number 10
	dw Sfx06	; SFX number 12

Sfx05:
	sfx_header $B3, $8A, $41	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $769
	sfx_step $F, $777
	sfx_step $F, $769
	sfx_step $F, $7B7
	sfx_end

Sfx02:
	sfx_header $40, $00, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $1, $7C8
	sfx_step $2, $7A8
	sfx_step $3, $788
	sfx_step $4, $7A8
	sfx_step $5, $7C8
	sfx_step $6, $7A8
	sfx_step $7, $788
	sfx_step $8, $768
	sfx_step $9, $788
	sfx_step $A, $7A8
	sfx_step $B, $788
	sfx_step $C, $768
	sfx_step $D, $748
	sfx_step $F, $768
	sfx_step $E, $788
	sfx_step $E, $768
	sfx_step $D, $748
	sfx_step $C, $768
	sfx_step $B, $788
	sfx_step $A, $7A8
	sfx_step $9, $788
	sfx_step $8, $768
	sfx_step $7, $788
	sfx_step $6, $7A8
	sfx_step $5, $7C8
	sfx_step $4, $7A8
	sfx_step $3, $788
	sfx_step $2, $7A8
	sfx_step $1, $7C8
	sfx_end

Sfx03:
	sfx_header $40, $F5, $07	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $200
	sfx_step $F, $1F0
	sfx_step $7, $1E0
	sfx_step $3, $1D0
	sfx_end

Sfx06:
	sfx_header $40, $F5, $04	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $280
	sfx_step $F, $260
	sfx_step $7, $240
	sfx_step $3, $220
	sfx_end

Sfx04:
	sfx_header $F0, $08, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $4A0
	sfx_step $F, $3DC
	sfx_step $F, $4A0
	sfx_step $D, $3DC
	sfx_step $B, $4A0
	sfx_step $9, $3DC
	sfx_step $6, $4A0
	sfx_step $4, $30C
	sfx_step $3, $3A0
	sfx_step $2, $2DC
	sfx_end

Sfx00:
	sfx_header $C0, $F0, $44	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $C, $030
	sfx_step $5, $050
	sfx_step $3, $040
	sfx_end

Sfx01:
	sfx_header $40, $F0, $43	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $080
	sfx_step $F, $070
	sfx_step $F, $060
	sfx_step $F, $050
	sfx_step $F, $040
	sfx_step $E, $030
	sfx_step $D, $020
	sfx_step $9, $010
	sfx_step $5, $000
	sfx_step $3, $000
	sfx_end

Song01_Ch1:
	snd_duty_env_len $40, $86, $80
	snd_vibrato_off
	snd_transpose_add 12
	snd_call_1 Song01_5923
	snd_transpose 0
	snd_call_2 Song01_5914
	snd_call_1 Song01_5845
	snd_call_1 Song01_58C2
	snd_call_2 Song01_58A9
	snd_transpose_add 7
	snd_call_1 Song01_58C2
	snd_transpose 0
	snd_call 3, Song01_58A9
	rest 16
	note C_5, 8
	snd_end

Song01_5845:
	snd_pan_both
	snd_vol_3
	snd_length_2
	note A#4
	snd_pan_right
	snd_vol_2
	rest
	snd_pan_both
	snd_vol_3
	note D_5
	snd_pan_left
	snd_vol_2
	note A#4
	snd_pan_both
	snd_vol_3
	note F_5
	snd_pan_right
	snd_vol_2
	note D_5
	snd_pan_both
	snd_vol_3
	note D_5
	snd_pan_left
	snd_vol_2
	note F_5
	snd_pan_both
	snd_vol_3
	note F_5
	snd_pan_right
	snd_vol_2
	note D_5
	snd_pan_both
	snd_vol_3
	note A#5
	snd_pan_left
	snd_vol_2
	note F_5
	snd_pan_both
	snd_vol_3
	note F_5
	snd_pan_right
	snd_vol_2
	note A#5
	snd_pan_both
	snd_vol_3
	note A#5
	snd_pan_left
	snd_vol_2
	note F_5
	snd_pan_both
	snd_vol_3
	note D_6
	snd_vol_2
	snd_pan_right
	note A#5
	snd_pan_both
	snd_vol_3
	note A#5
	snd_pan_left
	snd_vol_2
	note D_6
	snd_pan_both
	snd_vol_3
	note F_5
	snd_pan_right
	snd_vol_2
	note A#5
	snd_pan_both
	snd_vol_3
	note D_5
	snd_pan_left
	snd_vol_2
	note F_5
	snd_pan_both
	snd_vol_3
	note F_5
	snd_pan_right
	snd_vol_2
	note D_5
	snd_pan_both
	snd_vol_3
	note D_5
	snd_pan_left
	snd_vol_2
	note F_5
	snd_pan_both
	snd_vol_3
	note A#4
	snd_pan_right
	snd_vol_2
	note D_5
	snd_pan_both
	snd_vol_3
	note F_4
	snd_pan_left
	snd_vol_2
	note A#4
	snd_length_off
	snd_pan_both
	snd_ret

Song01_58A9:
	snd_duty_env_len $80, $82, $80
	rest 8
	note D#5, 1
	note E_5, 7
	note C_5, 16
	snd_length_4
	note G#4
	note A_4
	note C_5
	note D_5
	snd_length_off
	note D#5, 8
	note D_5, 4
	note C_5, 4
	snd_ret

Song01_58C2:
	snd_duty_env_len $00, $82, $80
	snd_length_4
	note C_4
	note D#4
	note E_4
	snd_length_off
	note G_4, 12
	snd_length_4
	note E_4
	note G_4
	snd_length_8
	note C_5
	note G_4
	snd_length_off
	note B_4, 1
	note C_5, 7
	note G_4, 8
	snd_length_4
	note F_4
	note G#4
	note A_4
	snd_length_off
	note C_5, 12
	note A_4, 4
	note C_5, 4
	note D_5, 1
	note D#5, 7
	snd_length_8
	note D_5
	note C_5
	note A_4
	snd_length_4
	note C_4
	note D#4
	note E_4
	snd_length_off
	note G_4, 12
	snd_length_4
	note E_4
	note G_4
	snd_length_8
	note C_5
	note G_4
	snd_length_off
	note B_4, 1
	note C_5, 7
	note G_4, 8
	snd_length_4
	note B_3
	note C_4
	note D_4
	note E_4
	note F_4
	note G_4
	note A_4
	note B_4
	note C_5
	note D_5
	note E_5
	note F_5
	note G_5
	note A_5
	note B_5
	note G_5
	snd_length_off
	snd_ret

Song01_5914:
	snd_duty_env_len $40, $83, $80
	snd_length_8
	note C_5
	note G_4
	note E_5
	note C_5
	note F_5
	note C_5
	note G_5
	note D_5
	snd_length_off
	snd_ret

Song01_5923:
	note G#2, 4
	note A_2, 4
	note A#2, 24
	note A_2, 4
	note A#2, 4
	note B_2, 24
	note A#2, 4
	note B_2, 4
	note C_3, 24
	snd_length_4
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
	snd_length_off
	note G_4, 8
	note G_3, 8
	snd_ret

Song01_Ch2:
	snd_duty_env_len $40, $86, $80
	snd_vibrato_off
	snd_transpose_add 7
	snd_call_1 Song01_5923
	snd_transpose 0
	snd_call_2 Song01_59CC
	snd_transpose 12
	snd_call_1 Song01_5845
	snd_transpose 0
	snd_call_1 Song01_5993
	snd_call_2 Song01_5978
	snd_transpose_add 7
	snd_call_1 Song01_5993
	snd_transpose_add -7
	snd_call 3, Song01_5978
	rest 16
	note E_4, 8
	snd_end

Song01_5978:
	snd_duty_env_len $80, $82, $80
	rest 8
	rest 5
	snd_pan_right
	note D#5, 1
	note E_5, 7
	note C_5, 16
	snd_length_4
	note G#4
	note A_4
	note C_5
	note D_5
	snd_length_off
	note D#5, 8
	note D_5, 3
	snd_pan_both
	snd_ret

Song01_5993:
	snd_duty_env_len $40, $72, $80
	snd_length_8
	note C_3
	note C_4
	note C_3
	note C_4
	note C_3
	note C_4
	note C_3
	note C_4
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	note C_3
	note C_4
	note C_3
	note C_4
	note C_3
	note C_4
	note C_3
	note C_4
	snd_length_off
	note G_2, 7
	snd_duty_env_len $00, $43, $80
	snd_pan_left
	snd_length_4
	note C_4
	note D_4
	note E_4
	note F_4
	note G_4
	note A_4
	note B_4
	note C_5
	note D_5
	note E_5
	note F_5
	note G_5
	note A_5
	note B_5
	snd_length_off
	note G_5, 1
	snd_pan_both
	snd_ret

Song01_59CC:
	snd_duty_env_len $40, $83, $80
	rest 8
	note E_4, 16
	note A_4, 16
	note A_4, 16
	note B_4, 8
	snd_ret

Song01_Ch3:
	snd_duty_env_len $C0, $40, $01
	snd_vibrato_delay 2, 0, 1, 3
	snd_vol_3
	snd_wave 3
	note G#2, 3
	rest 1
	note A_2, 3
	rest 1
	note A#2, 22
	rest 2
	note A_2, 3
	rest 1
	note A#2, 3
	rest 1
	note B_2, 22
	rest 2
	note A#2, 3
	rest 1
	note B_2, 3
	rest 1
	note C_3, 22
	rest 2
	note B_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C#3, 3
	rest 1
	note D_3, 3
	rest 1
	note D#3, 3
	rest 1
	note E_3, 3
	rest 1
	note F_3, 3
	rest 1
	note F#3, 3
	rest 1
	note G_3, 3
	rest 1
	note G#3, 3
	rest 1
	note A_3, 3
	rest 1
	note A#3, 3
	rest 1
	note B_3, 3
	rest 1
	note C_4, 3
	rest 1
	note C#4, 3
	rest 1
	note D_4, 3
	rest 1
	note G_3, 7
	rest 1
	note G_2, 7
	rest 1
	snd_call_2 Song01_5AF5
	note A#2, 64
	snd_call_1 Song01_5A90
	snd_call_2 Song01_5A6F
	snd_transpose_add -5
	snd_call_1 Song01_5A90
	snd_transpose 0
	snd_call_2 Song01_5A6F
	note C_3, 8
	rest 72
	note C_3, 8
	snd_end

Song01_5A6F:
	note C_3, 6
	rest 2
	note C_4, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note F_2, 6
	rest 2
	note C_3, 6
	rest 2
	note F_2, 6
	rest 2
	note F_3, 6
	rest 2
	snd_ret

Song01_5A90:
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note F_2, 6
	rest 2
	note F_3, 6
	rest 2
	note F_2, 6
	rest 2
	note F_3, 6
	rest 2
	note F_2, 6
	rest 2
	note F_3, 6
	rest 2
	note F_2, 6
	rest 2
	note F_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note G_2, 8
	rest 56
	snd_ret

Song01_5AF5:
	note C_3, 6
	rest 2
	note C_4, 6
	rest 2
	note A_2, 6
	rest 2
	note A_3, 6
	rest 2
	note F_2, 6
	rest 2
	note F_3, 6
	rest 2
	note G_2, 6
	rest 2
	note G_3, 6
	rest 2
	snd_ret

Song01_Ch4:
	snd_duty_env_len $80, $41, $80
	snd_vol_7
	note $C0, 4
	note $C0, 4
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_4
	note $C0
	note $C0
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_4
	note $C0
	note $C0
	snd_length_8
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_4
	note $C0
	note $C0
	note NOISE_5
	note NOISE_5
	note NOISE_6
	note NOISE_6
	note NOISE_6
	note NOISE_6
	note NOISE_7
	note NOISE_7
	note NOISE_8
	note NOISE_8
	note NOISE_9
	note NOISE_9
	note NOISE_10
	note NOISE_10
	snd_length_off
	snd_vol 11
	note NOISE_10, 8
	note NOISE_10, 8
	snd_call 4, Song01_5B88
	snd_call_1 Song01_5B7C
	snd_call 6, Song01_5B88
	note NOISE_9, 48
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_3
	note NOISE_3
	snd_length_off
	snd_call 4, Song01_5B88
	snd_call 6, Song01_5B88
	note NOISE_9, 48
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_3
	note NOISE_3
	snd_length_off
	snd_call 4, Song01_5B88
	note NOISE_9, 48
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_3
	snd_length_off
	note NOISE_3, 20
	note NOISE_2, 8
	snd_end

Song01_5B7C:
	snd_vol_3
	snd_length_8
	note NOISE_9
	note NOISE_5
	note NOISE_2
	note NOISE_5
	note NOISE_9
	note NOISE_5
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_ret

Song01_5B88:
	snd_vol_3
	snd_length_4
	note NOISE_9
	note NOISE_5
	note NOISE_2
	note NOISE_5
	note NOISE_9
	note NOISE_5
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_ret

Song02_Ch1:
	snd_vibrato_delay 2, 0, 2, 3
	snd_duty_env_len $00, $82, $80

Song02_5B9D:
	snd_call_2 Song02_5BA3
	snd_jump Song02_5B9D

Song02_5BA3:
	note C_4, 8
	note E_4, 4
	note G_4, 8
	note C_5, 4
	note E_5, 8
	note C_5, 4
	note G_4, 8
	note E_4, 4
	note F_4, 8
	note A_4, 4
	note C_5, 8
	note F_5, 4
	note A_5, 8
	note F_5, 4
	note C_5, 8
	note A_4, 4
	note D_4, 8
	note G_4, 4
	note B_4, 8
	note D_5, 4
	note G_5, 8
	note D_5, 4
	note B_4, 8
	note G_4, 4
	note A#3, 8
	note D_4, 4
	note F_4, 8
	note A#4, 4
	note F_5, 8
	note D_5, 4
	note A#4, 8
	note F_4, 4
	snd_ret

Song02_Ch2:
	snd_vibrato_delay 2, 0, 2, 3
	rest 7
	snd_duty_env_len $00, $45, $80

Song02_5BEF:
	snd_pan_right
	snd_call_1 Song02_5BA3
	snd_pan_left
	snd_call_1 Song02_5BA3
	snd_jump Song02_5BEF

Song02_Ch3:
	snd_duty_env_len $C0, $40, $01
	snd_vibrato_delay 2, 0, 1, 3
	snd_vol_3
	snd_wave 3

Song02_5C06:
	note C_3, 6
	rest 2
	note C_3, 3
	rest 1
	note C_3, 6
	rest 2
	note C_3, 3
	rest 25
	note C_3, 6
	rest 2
	note C_3, 3
	rest 1
	note C_3, 6
	rest 2
	note C_3, 3
	rest 25
	snd_jump Song02_5C06

Song02_Ch4:
	snd_duty_env_len $00, $51, $80

Song02_5C2D:
	snd_vol_7
	snd_length_4
	note NOISE_7
	snd_vol_4
	note NOISE_7
	snd_vol_2
	note NOISE_7
	snd_vol_7
	note NOISE_4
	snd_vol_4
	note NOISE_4
	snd_vol_2
	note NOISE_4
	snd_vol_7
	note NOISE_9
	snd_vol_4
	note NOISE_9
	snd_vol_2
	note NOISE_9
	snd_vol_7
	note NOISE_15
	snd_vol_4
	note NOISE_15
	snd_vol_2
	note NOISE_15
	snd_length_off
	snd_jump Song02_5C2D

Song03_Ch1:
	snd_duty_env_len $D0, $74, $80
	snd_vibrato_delay 2, 0, 2, 3
	note E_4, 16
	note F_4, 16
	note G_4, 32

Song03_5C59:
	snd_duty_env_len $80, $92, $80
	snd_call_1 Song03_5C7B
	note E_5
	note F_5
	note G_5
	note C_5
	note G_4
	note A_4
	note A#4
	note E_4
	snd_call_1 Song03_5C7B
	note C_5
	note D_5
	note D#5
	note A#4
	note A_4
	note G_4
	note F_4
	note C_5
	snd_length_off
	snd_call 4, Song03_5CA8
	snd_jump Song03_5C59

Song03_5C7B:
	snd_length_4
	note A_4
	note A_4
	snd_length_8
	note A_4
	note F_4
	snd_length_4
	note C_5
	note C_5
	snd_length_8
	note C_5
	note A_4
	snd_length_4
	note F_5
	note F_5
	snd_length_off
	note C_5, 8
	note A#4, 16
	note C_5, 16
	snd_length_8
	note D_5
	note A#4
	note G_4
	note F_4
	snd_length_4
	note A#4
	note A#4
	snd_length_8
	note A#4
	note G_4
	snd_length_4
	note D#5
	note D#5
	snd_length_8
	note D#5
	note A#4
	snd_length_4
	note G_5
	note G_5
	snd_length_8
	note D#5
	snd_ret

Song03_5CA8:
	snd_duty_env_len $D0, $71, $80
	snd_vol_7
	snd_length_2
	note A#4
	snd_vol_5
	rest
	snd_vol_7
	note D_5
	snd_vol_5
	note A#4
	snd_vol_7
	note F_5
	snd_vol_5
	note D_5
	snd_vol_7
	note A#5
	snd_vol_5
	note F_5
	snd_vol_7
	note C_6
	snd_vol_5
	note A#5
	snd_vol_7
	note A_5
	snd_vol_5
	note C_6
	snd_vol_7
	note F_5
	snd_vol_5
	note A_5
	snd_vol_7
	note C_5
	snd_vol_5
	note F_5
	snd_vol_7
	note G_4
	snd_vol_5
	note C_5
	snd_vol_7
	note A#4
	snd_vol_5
	note G_4
	snd_vol_7
	note D_5
	snd_vol_5
	note A#4
	snd_vol_7
	note G_5
	snd_vol_5
	note D_5
	snd_vol_7
	note F_5
	snd_vol_5
	note G_5
	snd_vol_7
	note C_5
	snd_vol_5
	note F_5
	snd_vol_7
	note A_4
	snd_vol_5
	note C_5
	snd_vol_7
	note F_4
	snd_vol_5
	note A_4
	snd_length_off
	snd_ret

Song03_Ch2:
	snd_duty_env_len $D0, $74, $80
	snd_vibrato_delay 2, 0, 2, 3
	note C_4, 16
	note D_4, 16
	note E_4, 32
	snd_length_8
	snd_duty_env_len $40, $72, $80

Song03_5D03:
	snd_call_1 Song03_5D22
	note D#3
	note C_3
	note C_4
	note C_3
	note C_4
	note C_3
	note C_4
	note C_3
	note C_4
	snd_call_1 Song03_5D22
	rest
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	snd_call 4, Song03_5D3A
	snd_jump Song03_5D03

Song03_5D22:
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	note F_2
	note F_3
	note A#2
	note A#3
	note A#2
	note A#3
	note A#2
	note A#3
	note A#2
	note A#3
	note D#2
	note D#3
	note D#2
	note D#3
	note D#2
	note D#3
	note D#2
	snd_ret

Song03_5D3A:
	note A#2
	note A#3
	note A_2
	note A_3
	note G_2
	note G_3
	note F_2
	note F_3
	snd_ret

Song03_Ch3:
	snd_duty_env_len $C0, $40, $01
	snd_vibrato_delay 2, 0, 1, 3
	snd_vol_3
	snd_wave 3
	note C_3, 14
	rest 2
	note C_3, 10
	rest 2
	note A#2, 3
	rest 1
	note C_3, 6
	rest 2
	note A#2, 6
	rest 2
	note A_2, 6
	rest 2
	note G_2, 6
	rest 2

Song03_5D6B:
	snd_call_2 Song03_5DAB
	snd_call_2 Song03_5DBC
	snd_call_2 Song03_5DCD
	snd_call_2 Song03_5DDE
	snd_call_2 Song03_5DAB
	snd_call_2 Song03_5DBC
	snd_call_2 Song03_5DCD
	snd_call_2 Song03_5DAB
	snd_call 4, Song03_5D8A
	snd_jump Song03_5D6B

Song03_5D8A:
	note A#2, 6
	rest 2
	note F_3, 6
	rest 2
	note A_2, 6
	rest 2
	note F_3, 6
	rest 2
	note G_2, 6
	rest 2
	note D_3, 6
	rest 2
	note F_2, 6
	rest 2
	note C_3, 6
	rest 2
	snd_ret

Song03_5DAB:
	note F_2, 6
	rest 2
	note C_3, 6
	rest 2
	note F_2, 6
	rest 2
	note C_3, 6
	rest 2
	snd_ret

Song03_5DBC:
	note A#2, 6
	rest 2
	note F_3, 6
	rest 2
	note A#2, 6
	rest 2
	note F_3, 6
	rest 2
	snd_ret

Song03_5DCD:
	note D#2, 6
	rest 2
	note A#2, 6
	rest 2
	note D#2, 6
	rest 2
	note A#2, 6
	rest 2
	snd_ret

Song03_5DDE:
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	note C_3, 6
	rest 2
	note G_3, 6
	rest 2
	snd_ret

Song03_Ch4:
	snd_duty_env_len $D0, $41, $80
	snd_vol 6
	note NOISE_7, 16
	note NOISE_7, 12
	snd_length 4
	note NOISE_7
	snd_call_2 Song03_5E32

Song03_5DFF:
	snd_call 14, Song03_5E32
	snd_call_1 Song03_5E24
	snd_call 14, Song03_5E32
	snd_call_1 Song03_5E24
	snd_length 8
	snd_call 6, Song03_5E2D
	note NOISE_10
	note NOISE_9
	note NOISE_2
	snd_length_4
	note NOISE_8
	note NOISE_2
	snd_length_8
	note NOISE_4
	note NOISE_4
	snd_length_4
	note NOISE_2
	note NOISE_2
	note NOISE_5
	note NOISE_5
	snd_jump Song03_5DFF

Song03_5E24:
	note NOISE_7
	note NOISE_7
	note NOISE_6
	note NOISE_6
	note NOISE_4
	note NOISE_4
	note NOISE_2
	note NOISE_2
	snd_ret

Song03_5E2D:
	note NOISE_10
	note NOISE_9
	note NOISE_2
	note NOISE_8
	snd_ret

Song03_5E32:
	note NOISE_10
	note NOISE_9
	note NOISE_3
	note NOISE_8
	snd_ret

Song04_Ch1:
	snd_duty_env_len $00, $71, $80
	rest 8
	snd_vol_9
	snd_length_4
	note G_4
	note G_4
	note G_4
	snd_vol_3
	note G_4
	snd_vol_9
	note F_4
	snd_vol_3
	note F_4
	snd_length_off
	snd_vol_2
	note F_4, 8
	snd_vol_9
	snd_length_4
	note D#4
	note D#4
	note D#4
	snd_vol_3
	note D#4
	snd_vol_9
	note D_4
	snd_vol_3
	note D_4
	snd_vol_5
	note D_4
	snd_length_off
	snd_vol 1
	note D_4, 12
	snd_length_4
	snd_vol_9
	note C_5
	snd_vol_3
	note C_5
	snd_vol_9
	note A#4
	snd_vol_3
	note A#4
	snd_vol_9
	note C_5
	snd_vol_3
	note C_5
	snd_vol_2
	note C_5
	snd_end

Song04_Ch2:
	snd_duty_env_len $00, $71, $80
	rest 8
	snd_vol_9
	snd_length_4
	note D#4
	note D#4
	note D#4
	snd_vol_3
	note D#4
	snd_vol_9
	note D_4
	snd_vol_3
	note D_4
	snd_length_off
	snd_vol_2
	note D_4, 8
	snd_vol_9
	snd_length_4
	note C_4
	note C_4
	note C_4
	snd_vol_3
	note C_4
	snd_vol_9
	note A#3
	snd_vol_3
	note A#3
	snd_vol_5
	note A#3
	snd_length_off
	snd_vol 1
	note A#3, 12
	snd_vol_9
	snd_length_4
	note D#4
	snd_vol_3
	note D#4
	snd_vol_9
	note D_4
	snd_vol_3
	note D_4
	snd_vol_9
	note D#4
	snd_vol_3
	note D#4
	snd_vol_2
	note D#4
	snd_end

Song04_Ch3:
	snd_duty_env_len $C0, $40, $01
	snd_vibrato_delay 2, 0, 1, 3
	snd_vol_3
	snd_wave 3
	snd_call 7, Song04_5EC3
	note C_3, 6
	rest 18
	snd_call_1 Song04_5EC3
	note A#2, 6
	rest 2
	note C_2, 8
	snd_end

Song04_5EC3:
	note C_3, 6
	rest 2
	snd_ret

Song04_Ch4:
	snd_duty_env_len $00, $41, $80
	snd_vol_8
	snd_length_8
	snd_call_2 Song04_5ED9
	snd_length_off
	rest 16
	snd_length_8
	note NOISE_10
	note NOISE_7
	note NOISE_2
	snd_end

Song04_5ED9:
	note NOISE_10
	note NOISE_7
	note NOISE_2
	note NOISE_6
	snd_ret

Song06_Ch1:
	snd_call 1, Song06_5F2A

Song06_5EE2:
	snd_call 1, Song06_5FBD
	note D#5, 16
	snd_call 1, Song06_5FBD
	note D#5, 8
	note C#5, 8
	snd_call 1, Song06_5F44
	snd_call 1, Song06_5F09
	note D#5, 16
	snd_call 1, Song06_5F09
	note D#5, 8
	note C#5, 8
	snd_call 1, Song06_5F44
	snd_jump Song06_5EE2

Song06_5F09:
	snd_duty_env_len $00, $54, $80
	rest 8
	snd_length 16
	note A#4
	note A#4
	note C_5
	note C_5
	note D_5
	note D_5
	note D#5
	note D#5
	note G_4
	note G_4
	note G#4
	note G#4
	note F_4
	snd_length_8
	note F_4
	snd_duty_env_len $80, $63, $80
	note D#4
	snd_length_4
	note D#5
	note D#5
	snd_length_off
	snd_ret

Song06_5F2A:
	snd_duty_env_len $80, $63, $80
	snd_vibrato 2, 0, 2
	snd_length_4
	note F_4
	note F_4
	note G_4
	snd_length_8
	note G#4
	snd_length_4
	note G_4
	snd_length_8
	note F_4
	note D#4
	snd_length_4
	note D#5
	note D#5
	snd_length_off
	note D#5, 16
	snd_ret

Song06_5F44:
	snd_duty_env_len $80, $72, $80
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_8
	note C_5
	snd_duty_env_len $00, $82, $80
	snd_length_4
	note C_6
	note D#6
	note C_6
	snd_duty_env_len $80, $72, $80
	note G_4
	note G_4
	note G#4
	snd_length_8
	note A#4
	snd_duty_env_len $00, $82, $80
	snd_length_4
	note G_5
	note A#5
	note G_5
	snd_duty_env_len $80, $72, $80
	note F_4
	note F_4
	note G_4
	snd_length_8
	note G#4
	snd_length_4
	note G_4
	snd_length_8
	note F_4
	snd_duty_env_len $80, $63, $80
	snd_length_4
	note G_4
	note G_4
	note G#4
	snd_length_8
	note A#4
	snd_length_4
	note G#4
	note G_4
	note D#4
	snd_duty_env_len $80, $72, $80
	note C_5
	note C_5
	note D#5
	snd_length_8
	note C_5
	snd_duty_env_len $00, $82, $80
	snd_length_4
	note C_6
	note D#6
	note C_6
	snd_duty_env_len $80, $72, $80
	note G_4
	note G_4
	note G#4
	snd_length_8
	note A#4
	snd_duty_env_len $00, $82, $80
	snd_length_4
	note G_5
	note A#5
	note G_5
	snd_duty_env_len $80, $63, $80
	note A_4
	note A_4
	note A#4
	snd_length_8
	note C_5
	snd_length_4
	note A#4
	snd_length_8
	note A_4
	snd_length_4
	note D_5
	note D_5
	note D#5
	snd_length_8
	note F_5
	snd_length_4
	note G_5
	note G#5
	note A#5
	snd_length_off
	snd_ret

Song06_5FBD:
	snd_duty_env_len $00, $82, $80
	snd_length_8
	note G_4
	note A#4
	snd_length_4
	note G_4
	note G_4
	snd_length_8
	note A#4
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_off
	note C_5, 20
	snd_length_8
	note F_4
	note G#4
	snd_length_4
	note F_4
	note F_4
	snd_length_8
	note G#4
	snd_duty_env_len $80, $63, $80
	snd_length_4
	note G_4
	note G_4
	note G#4
	snd_length_8
	note A#4
	snd_length_4
	note G#4
	snd_length_8
	note G_4
	snd_duty_env_len $00, $82, $80
	note G_4
	note A#4
	snd_length_4
	note G_4
	note G_4
	snd_length_8
	note A#4
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_off
	note C_5, 20
	snd_length_4
	note F_4
	note F_4
	note G_4
	snd_length_8
	note G#4
	snd_length_4
	note G_4
	snd_length_8
	note F_4
	note D#4
	snd_duty_env_len $80, $63, $80
	snd_length_4
	note D#5
	note D#5
	snd_length_off
	snd_ret

Song06_Ch2:
	snd_call 1, Song06_6058

Song06_6010:
	snd_call 1, Song06_60FF
	note G_4, 16
	snd_call 1, Song06_60FF
	note G_4, 8
	note G_4, 8
	snd_call 1, Song06_6072
	snd_call 1, Song06_6037
	note G_4, 16
	snd_call 1, Song06_6037
	note G_4, 8
	note G_4, 8
	snd_call 1, Song06_6072
	snd_jump Song06_6010

Song06_6037:
	snd_duty_env_len $00, $54, $80
	rest 8
	snd_length 16
	note G_4
	note G_4
	note G#4
	note G#4
	note A#4
	note A#4
	note A#4
	note A#4
	note D#4
	note D#4
	note F_4
	note F_4
	note D_4
	snd_length_8
	note D_4
	snd_duty_env_len $80, $63, $80
	note A#3
	snd_length_4
	note G_4
	note G_4
	snd_length_off
	snd_ret

Song06_6058:
	snd_duty_env_len $80, $63, $80
	snd_vibrato 2, 0, 2
	snd_length_4
	note D_4
	note D_4
	note D#4
	snd_length_8
	note F_4
	snd_length_4
	note D#4
	snd_length_8
	note D_4
	note A#3
	snd_length_4
	note G_4
	note G_4
	snd_length_off
	note G_4, 16
	snd_ret

Song06_6072:
	rest 5
	snd_pan_left
	snd_duty_env_len $80, $37, $80
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_8
	note C_5
	snd_pan_right
	snd_duty_env_len $00, $45, $80
	snd_length_4
	note C_6
	note D#6
	note C_6
	snd_pan_left
	snd_duty_env_len $80, $37, $80
	note G_4
	note G_4
	note G#4
	snd_length_8
	note A#4
	snd_pan_right
	snd_duty_env_len $00, $45, $80
	snd_length_4
	note G_5
	note A#5
	note G_5
	snd_pan_left
	snd_duty_env_len $80, $37, $80
	note F_4
	note F_4
	note G_4
	snd_length_off
	note G#4, 8
	note G_4, 4
	note F_4, 3
	snd_pan_both
	snd_duty_env_len $80, $63, $80
	snd_length_4
	note A#3
	note A#3
	note C_4
	snd_length_off
	note D#4, 8
	note C_4, 4
	note A#3, 8
	rest 5
	snd_pan_right
	snd_duty_env_len $80, $37, $80
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_8
	note C_5
	snd_pan_left
	snd_duty_env_len $00, $45, $80
	snd_length_4
	note C_6
	note D#6
	note C_6
	snd_pan_right
	snd_duty_env_len $80, $37, $80
	note G_4
	note G_4
	note G#4
	snd_length_off
	note A#4, 8
	snd_pan_left
	snd_duty_env_len $00, $45, $80
	note G_5, 4
	note A#5, 3
	snd_pan_both
	snd_duty_env_len $80, $63, $80
	snd_length_4
	note C_4
	note C_4
	note D_4
	snd_length_8
	note D#4
	snd_length_4
	note D_4
	snd_length_8
	note C_4
	snd_length_4
	note F_4
	note F_4
	note G_4
	snd_length_8
	note G#4
	snd_length_4
	note A#4
	note C_5
	note D_5
	snd_length_off
	snd_ret

Song06_60FF:
	snd_duty_env_len $00, $35, $80
	rest 5
	snd_pan_left
	snd_length_8
	note G_4
	note A#4
	snd_length_4
	note G_4
	note G_4
	snd_length_8
	note A#4
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_off
	note C_5, 20
	snd_length_8
	note F_4
	note G#4
	snd_length_4
	note F_4
	note F_4
	snd_length_off
	note G#4, 3
	snd_pan_both
	snd_duty_env_len $80, $63, $80
	snd_length_4
	note D#4
	note D#4
	note F_4
	snd_length_off
	note G_4, 8
	note F_4, 4
	note D#4, 8
	snd_duty_env_len $00, $35, $80
	rest 5
	snd_pan_right
	snd_length_8
	note G_4
	note A#4
	snd_length_4
	note G_4
	note G_4
	snd_length_8
	note A#4
	snd_length_4
	note C_5
	note C_5
	note D#5
	snd_length_off
	note C_5, 20
	snd_length_4
	note F_4
	note F_4
	note G_4
	snd_length_off
	note G#4, 8
	note G_4, 4
	note F_4, 8
	note D#4, 3
	snd_pan_both
	snd_duty_env_len $80, $63, $80
	note G_4, 4
	note G_4, 4
	snd_ret

Song06_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_delay 1, 0, 1, 2
	snd_transpose 12
	snd_vol 4
	snd_call 1, Song06_6195

Song06_616E:
	snd_call 1, Song06_6247
	note D#2, 3
	rest 1
	note A#2, 2
	rest 2
	note C_3, 2
	rest 2
	note A#2, 2
	rest 2
	snd_call 1, Song06_6247
	note D#2, 4
	rest 4
	note D#3, 4
	rest 4
	snd_call 1, Song06_61BA
	snd_jump Song06_616E

Song06_6195:
	note A#2, 3
	rest 1
	note A#2, 4
	rest 4
	note A#2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note D#2, 4
	rest 4
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 4
	rest 12
	snd_ret

Song06_61BA:
	note G#2, 4
	rest 8
	note G#2, 3
	rest 1
	note G#2, 4
	rest 8
	note G#2, 3
	rest 1
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note D#3, 3
	rest 1
	note D#3, 3
	rest 1
	note F_3, 3
	rest 1
	note G_3, 4
	rest 4
	note F_3, 3
	rest 1
	note D#3, 4
	rest 4
	note G#2, 4
	rest 8
	note G#2, 3
	rest 1
	note G#2, 4
	rest 8
	note G#2, 3
	rest 1
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note A#2, 4
	rest 4
	note A#2, 3
	rest 1
	note A#2, 3
	rest 1
	snd_ret

Song06_6247:
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note G#2, 4
	rest 8
	note G#2, 3
	rest 1
	note G#2, 4
	rest 12
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note A#2, 4
	rest 12
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 4
	rest 4
	note D#2, 3
	rest 1
	note D#2, 4
	rest 8
	note D#2, 3
	rest 1
	note D#2, 4
	rest 12
	note G#2, 4
	rest 8
	note G#2, 3
	rest 1
	note G#2, 4
	rest 12
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note A#2, 4
	rest 12
	note D#2, 4
	rest 4
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	snd_ret

Song06_Ch4:
	snd_call 1, Song06_62CF

Song06_62B8:
	snd_call 7, Song06_6334
	snd_call 1, Song06_631D
	snd_call 7, Song06_6334
	snd_call 1, Song06_6304
	snd_call 8, Song06_6334
	snd_jump Song06_62B8

Song06_62CF:
	snd_duty_env_len $C0, $91, $80
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty_env_len $C0, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $C0, $91, $80
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty_env_len $C0, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $C0, $42, $80
	note NOISE_7, 4
	snd_duty_env_len $C0, $91, $80
	note NOISE_14, 4
	note NOISE_14, 8
	snd_duty_env_len $C0, $72, $80
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 16
	snd_ret

Song06_6304:
	snd_duty_env_len $C0, $81, $80
	note NOISE_14, 4
	snd_duty_env_len $C0, $32, $80
	note NOISE_2, 4
	snd_duty_env_len $C0, $82, $80
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 8
	note NOISE_7, 8
	snd_ret

Song06_631D:
	snd_duty_env_len $C0, $81, $80
	note NOISE_14, 4
	snd_duty_env_len $C0, $32, $80
	note NOISE_2, 4
	snd_duty_env_len $C0, $82, $80
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 16
	snd_ret

Song06_6334:
	snd_duty_env_len $C0, $81, $80
	note NOISE_14, 4
	snd_duty_env_len $C0, $32, $80
	note NOISE_2, 4
	snd_duty_env_len $C0, $52, $80
	note NOISE_2, 4
	snd_duty_env_len $C0, $81, $80
	note NOISE_14, 4
	note NOISE_14, 4
	snd_duty_env_len $C0, $32, $80
	note NOISE_2, 4
	snd_duty_env_len $C0, $72, $80
	note NOISE_7, 4
	snd_duty_env_len $C0, $32, $80
	note NOISE_2, 4
	snd_ret

Song09_Ch1:
	snd_pan_both
	snd_vibrato 1, 0, 1

Song09_6366:
	snd_call 1, Song09_649E
	snd_duty_env_len $00, $81, $80
	note G_4, 5
	note A_4, 7
	note G_4, 5
	snd_call 1, Song09_649E
	rest 5
	note D_5, 12
	snd_call 1, Song09_6443
	snd_call 1, Song09_6420
	snd_call 1, Song09_6443
	snd_call 1, Song09_6413
	snd_call 1, Song09_63EE
	snd_call 1, Song09_63C7
	snd_call 1, Song09_63EE
	snd_call 1, Song09_6443
	snd_call 1, Song09_6420
	snd_call 1, Song09_6443
	snd_call 1, Song09_6413
	snd_call 1, Song09_63EE
	snd_call 1, Song09_63C7
	snd_call 1, Song09_63EE
	snd_call 1, Song09_6443
	snd_call 1, Song09_6420
	snd_call 1, Song09_6443
	snd_call 1, Song09_6413
	snd_jump Song09_6366

Song09_63C7:
	snd_duty_env_len $80, $72, $80
	rest 7
	note A_4, 17
	note A_4, 19
	note A_4, 17
	note B_4, 12
	note C_5, 12
	note C_5, 7
	note C_5, 5
	rest 7
	note A_4, 17
	note A_4, 19
	note A_4, 12
	note E_5, 12
	note D_5, 5
	note C_5, 7
	note B_4, 5
	note A_4, 12
	snd_ret

Song09_63EE:
	snd_duty_env_len $80, $72, $80
	rest 7
	note B_4, 17
	note B_4, 19
	note B_4, 17
	note C_5, 12
	note D_5, 12
	note G_5, 7
	note G_5, 5
	rest 7
	note B_4, 17
	note B_4, 19
	note B_4, 17
	note C_5, 12
	note D_5, 12
	note C_5, 7
	note B_4, 5
	snd_ret

Song09_6413:
	snd_duty_env_len $D0, $72, $80
	note G_4, 12
	note G_5, 7
	note G_5, 5
	note G_5, 24
	snd_ret

Song09_6420:
	snd_duty_env_len $D0, $72, $80
	rest 7
	note B_4, 12
	note C_5, 5
	note D_5, 7
	note F_5, 2
	snd_duty_env_len $D0, $52, $80
	note F_5, 2
	note D_5, 2
	note F_5, 2
	note D_5, 2
	note F_5, 2
	note D_5, 2
	note F_5, 2
	note D_5, 1
	snd_ret

Song09_6443:
	snd_duty_env_len $D0, $72, $80
	rest 7
	note E_5, 12
	note F#5, 5
	note G_5, 7
	note F#5, 5
	note E_5, 2
	snd_duty_env_len $D0, $52, $80
	note E_5, 2
	note C_5, 2
	note E_5, 2
	note C_5, 2
	note E_5, 2
	snd_duty_env_len $D0, $72, $80
	rest 7
	note B_4, 12
	note C_5, 5
	note D_5, 7
	note C_5, 5
	note B_4, 2
	snd_duty_env_len $D0, $52, $80
	note B_4, 2
	note G_4, 2
	note B_4, 2
	note G_4, 2
	note B_4, 2
	snd_duty_env_len $D0, $72, $80
	rest 7
	note A_4, 12
	note B_4, 5
	note C_5, 7
	note B_4, 5
	note A_4, 2
	snd_duty_env_len $D0, $52, $80
	note A_4, 2
	note F#4, 2
	note A_4, 2
	note F#4, 2
	note A_4, 2
	snd_ret

Song09_649E:
	snd_duty_env_len $40, $73, $80
	note C_5, 19
	note C_5, 12
	snd_duty_env_len $00, $81, $80
	note G_4, 5
	note A_4, 7
	note G_4, 5
	note C_5, 7
	snd_duty_env_len $40, $73, $80
	note C_5, 12
	note C_5, 5
	note C_5, 7
	snd_duty_env_len $00, $81, $80
	note G_4, 5
	note A_4, 7
	note G_4, 5
	snd_duty_env_len $40, $73, $80
	note B_4, 19
	note B_4, 12
	snd_duty_env_len $00, $81, $80
	note G_4, 5
	note A_4, 7
	note G_4, 5
	note B_4, 7
	snd_duty_env_len $40, $73, $80
	note D_5, 12
	note D_5, 5
	note D_5, 7
	snd_ret

Song09_Ch2:
	snd_pan_both
	snd_vibrato 1, 0, 1

Song09_64EA:
	snd_call 1, Song09_6624
	snd_pan_left
	snd_duty_env_len $00, $45, $80
	rest 3
	note G_4, 5
	note A_4, 7
	note G_4, 2
	snd_pan_both
	snd_call 1, Song09_6624
	rest 5
	note B_4, 12
	snd_call 1, Song09_65C9
	snd_call 1, Song09_65A8
	snd_call 1, Song09_65C9
	snd_call 1, Song09_659B
	snd_call 1, Song09_6576
	snd_call 1, Song09_654F
	snd_call 1, Song09_6576
	snd_call 1, Song09_65C9
	snd_call 1, Song09_65A8
	snd_call 1, Song09_65C9
	snd_call 1, Song09_659B
	snd_call 1, Song09_6576
	snd_call 1, Song09_654F
	snd_call 1, Song09_6576
	snd_call 1, Song09_65C9
	snd_call 1, Song09_65A8
	snd_call 1, Song09_65C9
	snd_call 1, Song09_659B
	snd_jump Song09_64EA

Song09_654F:
	snd_duty_env_len $80, $72, $80
	rest 7
	note F#4, 17
	note F#4, 19
	note F#4, 17
	note G_4, 12
	note A_4, 12
	note F#4, 7
	note F#4, 5
	rest 7
	note F#4, 17
	note F#4, 19
	note F#4, 12
	note C_5, 12
	note B_4, 5
	note A_4, 7
	note G_4, 5
	note F#4, 12
	snd_ret

Song09_6576:
	snd_duty_env_len $80, $72, $80
	rest 7
	note G_4, 17
	note G_4, 19
	note G_4, 17
	note A_4, 12
	note B_4, 12
	note B_4, 7
	note B_4, 5
	rest 7
	note G_4, 17
	note G_4, 19
	note G_4, 17
	note A_4, 12
	note B_4, 12
	note A_4, 7
	note G_4, 5
	snd_ret

Song09_659B:
	snd_duty_env_len $D0, $72, $80
	note B_3, 12
	note B_4, 7
	note B_4, 5
	note B_4, 24
	snd_ret

Song09_65A8:
	snd_duty_env_len $D0, $72, $80
	rest 7
	note G_4, 12
	note A_4, 5
	note B_4, 7
	note D_5, 5
	snd_duty_env_len $D0, $35, $80
	snd_pan_left
	note F_5, 2
	note D_5, 2
	note F_5, 2
	note D_5, 2
	note F_5, 2
	note D_5, 2
	snd_pan_both
	snd_ret

Song09_65C9:
	snd_duty_env_len $D0, $72, $80
	rest 7
	note C_5, 12
	note D_5, 5
	note E_5, 7
	note D_5, 5
	note C_5, 5
	snd_duty_env_len $D0, $35, $80
	snd_pan_right
	note E_5, 2
	note C_5, 2
	note E_5, 2
	note C_5, 1
	snd_pan_both
	snd_duty_env_len $D0, $72, $80
	rest 7
	note G_4, 12
	note A_4, 5
	note B_4, 7
	note A_4, 5
	note G_4, 5
	snd_duty_env_len $D0, $35, $80
	snd_pan_left
	note B_4, 2
	note G_4, 2
	note B_4, 2
	note G_4, 1
	snd_pan_both
	snd_duty_env_len $D0, $72, $80
	rest 7
	note F#4, 12
	note G_4, 5
	note A_4, 7
	note G_4, 5
	note F#4, 5
	snd_duty_env_len $D0, $35, $80
	snd_pan_left
	note A_4, 2
	note F#4, 2
	note A_4, 2
	note F#4, 1
	snd_pan_both
	snd_ret

Song09_6624:
	snd_duty_env_len $40, $73, $80
	note E_4, 19
	note E_4, 12
	snd_pan_right
	snd_duty_env_len $00, $45, $80
	rest 3
	note G_4, 5
	note A_4, 7
	note G_4, 5
	note C_5, 4
	snd_pan_both
	snd_duty_env_len $40, $73, $80
	note E_4, 12
	note E_4, 5
	note E_4, 7
	snd_pan_left
	snd_duty_env_len $00, $45, $80
	rest 3
	note G_4, 5
	note A_4, 7
	note G_4, 2
	snd_pan_both
	snd_duty_env_len $40, $73, $80
	note D_4, 19
	note D_4, 12
	snd_pan_right
	snd_duty_env_len $00, $45, $80
	rest 3
	note G_4, 5
	note A_4, 7
	note G_4, 5
	note B_4, 4
	snd_pan_both
	snd_duty_env_len $40, $73, $80
	note B_4, 12
	note B_4, 5
	note B_4, 7
	snd_ret

Song09_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_delay 1, 0, 1, 2
	snd_transpose 12
	snd_vol 4
	snd_vibrato_off

Song09_6687:
	snd_call 1, Song09_6741
	snd_call 1, Song09_66DC
	snd_call 2, Song09_66C7
	snd_call 2, Song09_66B2
	snd_call 2, Song09_66C7
	snd_call 1, Song09_66DC
	snd_call 2, Song09_66C7
	snd_call 2, Song09_66B2
	snd_call 2, Song09_66C7
	snd_call 1, Song09_66DC
	snd_jump Song09_6687

Song09_66B2:
	note D_2, 7
	rest 12
	note A_2, 5
	rest 12
	note D_2, 7
	rest 12
	note D_2, 5
	rest 12
	note A_2, 7
	rest 17
	snd_ret

Song09_66C7:
	note G_2, 7
	rest 12
	note D_3, 5
	rest 12
	note G_2, 7
	rest 12
	note G_2, 5
	rest 12
	note D_3, 7
	rest 17
	snd_ret

Song09_66DC:
	note C_2, 7
	rest 12
	note G_2, 5
	rest 12
	note C_2, 7
	rest 5
	note G_2, 7
	rest 12
	note D_3, 5
	rest 12
	note G_2, 7
	rest 5
	note D_2, 7
	rest 12
	note A_2, 5
	rest 12
	note D_2, 7
	rest 5
	note G_2, 7
	rest 12
	note D_3, 5
	rest 12
	note G_2, 7
	rest 5
	note C_2, 7
	rest 12
	note G_2, 5
	rest 12
	note C_2, 7
	rest 5
	note G_2, 7
	rest 12
	note D_3, 5
	rest 12
	note G_2, 7
	rest 5
	note D_2, 7
	rest 12
	note A_2, 5
	rest 12
	note D_2, 7
	rest 5
	note G_2, 7
	rest 5
	note G_2, 5
	rest 2
	note G_2, 4
	rest 1
	note G_2, 7
	rest 17
	snd_ret

Song09_6741:
	note C_3, 7
	rest 12
	note C_3, 5
	rest 31
	note C_3, 5
	rest 7
	note C_3, 4
	rest 1
	note C_3, 7
	rest 17
	note G_2, 7
	rest 12
	note G_2, 5
	rest 31
	note G_2, 5
	rest 7
	note G_2, 4
	rest 1
	note G_2, 7
	rest 17
	note C_3, 7
	rest 12
	note C_3, 5
	rest 31
	note C_3, 5
	rest 7
	note C_3, 4
	rest 1
	note C_3, 7
	rest 17
	note G_2, 7
	rest 12
	note G_2, 5
	rest 31
	note G_2, 5
	rest 7
	note G_2, 4
	rest 1
	note G_2, 7
	rest 5
	note G_2, 7
	rest 5
	snd_ret

Song09_Ch4:
	snd_duty_env_len $40, $71, $80

Song09_679A:
	snd_call 3, Song09_685D
	snd_call 1, Song09_682A
	snd_call 7, Song09_680D
	snd_call 1, Song09_67FA
	snd_call 6, Song09_67C5
	snd_call 7, Song09_680D
	snd_call 1, Song09_67FA
	snd_call 6, Song09_67C5
	snd_call 7, Song09_680D
	snd_call 1, Song09_67FA
	snd_jump Song09_679A

Song09_67C5:
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_14, 5
	note NOISE_7, 7
	snd_vol 5
	note NOISE_4, 5
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_14, 5
	snd_vol 5
	note NOISE_2, 7
	note NOISE_4, 5
	snd_vol 9
	note NOISE_7, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	note NOISE_4, 5
	snd_ret

Song09_67FA:
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_2, 5
	snd_vol 9
	note NOISE_9, 7
	note NOISE_9, 5
	note NOISE_9, 7
	rest 17
	snd_ret

Song09_680D:
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_14, 5
	note NOISE_7, 7
	snd_vol 5
	note NOISE_4, 5
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_4, 5
	snd_ret

Song09_682A:
	snd_vol 9
	note NOISE_9, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_9, 5
	snd_vol 5
	note NOISE_2, 7
	note NOISE_4, 5
	note NOISE_2, 7
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_9, 5
	snd_vol 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_9, 5
	note NOISE_9, 7
	snd_vol 5
	note NOISE_4, 5
	snd_vol 9
	note NOISE_2, 7
	note NOISE_4, 5
	snd_ret

Song09_685D:
	snd_vol 9
	note NOISE_9, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_9, 5
	snd_vol 5
	note NOISE_2, 7
	note NOISE_4, 5
	note NOISE_2, 7
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_9, 5
	snd_vol 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_9, 5
	note NOISE_9, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	note NOISE_4, 5
	snd_ret

Song05_Ch1:
	snd_call 1, Song05_68D4
	snd_call 2, Song05_6899
	snd_jump Song05_Ch1

Song05_6899:
	snd_duty_env_len $D0, $63, $80
	note G_5, 19
	note D_5, 17
	rest 12
	note G_5, 7
	note F#5, 5
	note E_5, 7
	note D_5, 17
	rest 12
	note G_4, 7
	note G_4, 12
	note B_4, 17
	note B_4, 7
	note G_4, 5
	note A_4, 7
	note A_4, 5
	note A_4, 12
	note B_4, 12
	note D_5, 12
	note G_4, 7
	note G_4, 12
	note B_4, 17
	note B_4, 7
	note G_4, 5
	note A_4, 7
	note A_4, 5
	note A_4, 12
	note G_4, 24
	snd_ret

Song05_68D4:
	snd_duty_env_len $80, $53, $80
	note B_4, 12
	note D_5, 7
	note D_5, 5
	note B_4, 12
	note D_5, 7
	note D_5, 5
	note E_5, 7
	note E_5, 5
	note G_5, 7
	note E_5, 5
	rest 24
	note A_4, 7
	note C_5, 12
	note C_5, 5
	note C_5, 7
	note C_5, 5
	note B_4, 7
	note A_4, 5
	note B_4, 7
	note B_4, 5
	note C_5, 7
	note D_5, 12
	note E_5, 5
	note F_5, 12
	note E_5, 12
	note G_5, 7
	note G_5, 12
	note F#5, 5
	note E_5, 12
	note B_4, 7
	note B_4, 5
	note C_5, 7
	note D_5, 5
	rest 24
	note A_4, 7
	note A_4, 5
	note B_4, 7
	note C_5, 12
	note B_4, 5
	note A_4, 19
	note A_4, 5
	note B_4, 7
	note C_5, 12
	note D_5, 5
	note E_5, 7
	note F#5, 5
	snd_ret

Song05_Ch2:
	snd_call 1, Song05_697B
	snd_call 2, Song05_6940
	snd_jump Song05_Ch2

Song05_6940:
	snd_duty_env_len $D0, $63, $80
	note D_5, 19
	note B_4, 17
	rest 12
	note E_5, 7
	note D_5, 5
	note C_5, 7
	note B_4, 17
	rest 12
	note D_4, 7
	note D_4, 12
	note G_4, 17
	note G_4, 7
	note D_4, 5
	note F#4, 7
	note F#4, 5
	note F#4, 12
	note G_4, 12
	note B_4, 12
	note D_4, 7
	note D_4, 12
	note G_4, 17
	note G_4, 7
	note D_4, 5
	note F#4, 7
	note F#4, 5
	note F#4, 12
	note B_3, 24
	snd_ret

Song05_697B:
	snd_duty_env_len $80, $53, $80
	note G_4, 12
	note B_4, 7
	note B_4, 5
	note G_4, 12
	note B_4, 7
	note B_4, 5
	note C_5, 7
	note C_5, 5
	note E_5, 7
	note C_5, 5
	rest 24
	note F#4, 7
	note A_4, 12
	note A_4, 5
	note A_4, 7
	note A_4, 5
	note G_4, 7
	note F#4, 5
	note G_4, 7
	note G_4, 5
	note A_4, 7
	note B_4, 12
	note C_5, 5
	note D_5, 12
	note C_5, 12
	note E_5, 7
	note E_5, 12
	note D_5, 5
	note C_5, 12
	note G_4, 7
	note G_4, 5
	note A_4, 7
	note B_4, 5
	rest 24
	note F#4, 7
	note F#4, 5
	note G_4, 7
	note A_4, 12
	note G_4, 5
	note F#4, 19
	note F#4, 5
	note G_4, 7
	note A_4, 12
	note B_4, 5
	note C_5, 7
	note D_5, 5
	snd_ret

Song05_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_vibrato_delay 1, 0, 1, 2
	snd_transpose 12
	snd_vol 4
	snd_vibrato_off

Song05_69EC:
	snd_call 1, Song05_6A50
	snd_call 2, Song05_69F7
	snd_jump Song05_69EC

Song05_69F7:
	note G_2, 7
	rest 17
	note D_3, 7
	rest 5
	note D_2, 5
	rest 2
	note E_2, 3
	rest 2
	note C_2, 7
	rest 17
	note G_2, 7
	rest 5
	note D_2, 5
	rest 2
	note E_2, 3
	rest 2
	note G_2, 7
	rest 17
	note D_3, 7
	rest 5
	note G_2, 7
	rest 5
	note D_2, 7
	rest 17
	note G_2, 7
	rest 5
	note D_2, 5
	rest 2
	note E_2, 3
	rest 2
	note G_2, 7
	rest 17
	note D_3, 7
	rest 5
	note G_2, 7
	rest 5
	note D_2, 5
	rest 2
	note E_2, 3
	rest 2
	note F#2, 7
	rest 5
	note G_2, 7
	rest 17
	snd_ret

Song05_6A50:
	note G_2, 7
	rest 12
	note G_2, 4
	rest 1
	note D_3, 7
	rest 5
	note G_2, 7
	rest 5
	note C_2, 7
	rest 12
	note C_2, 4
	rest 1
	note G_2, 7
	rest 5
	note C_2, 7
	rest 5
	note D_2, 7
	rest 12
	note D_2, 4
	rest 1
	note A_2, 7
	rest 5
	note D_2, 7
	rest 5
	note G_2, 7
	rest 12
	note G_2, 4
	rest 1
	note D_3, 7
	rest 5
	note G_2, 7
	rest 5
	note C_2, 7
	rest 12
	note C_2, 4
	rest 1
	note G_2, 7
	rest 5
	note C_2, 7
	rest 5
	note G_2, 7
	rest 12
	note G_2, 4
	rest 1
	note D_3, 7
	rest 5
	note G_2, 7
	rest 5
	note D_2, 7
	rest 12
	note D_2, 4
	rest 1
	note A_2, 7
	rest 5
	note D_2, 7
	rest 5
	note D_2, 7
	rest 12
	note D_2, 4
	rest 1
	note E_2, 7
	rest 5
	note F#2, 7
	rest 5
	snd_ret

Song05_Ch4:
	snd_duty_env_len $D0, $41, $80
	snd_call 8, Song05_6B6A
	snd_duty_env_len $D0, $42, $80
	snd_call 5, Song05_6B1F
	snd_call 1, Song05_6AE8
	snd_jump Song05_Ch4

Song05_6AE8:
	snd_vol 8
	note NOISE_14, 7
	snd_vol 4
	note NOISE_4, 3
	rest 2
	note NOISE_2, 5
	rest 2
	snd_vol 8
	note NOISE_14, 3
	rest 2
	snd_vol 7
	note NOISE_7, 7
	snd_vol 4
	note NOISE_4, 3
	rest 2
	note NOISE_2, 5
	rest 2
	note NOISE_4, 3
	rest 2
	snd_vol 9
	note NOISE_14, 5
	rest 2
	note NOISE_14, 3
	rest 2
	note NOISE_14, 7
	rest 5
	note NOISE_7, 24
	snd_ret

Song05_6B1F:
	snd_vol 8
	note NOISE_14, 7
	snd_vol 4
	note NOISE_4, 3
	rest 2
	note NOISE_2, 5
	rest 2
	snd_vol 8
	note NOISE_14, 3
	rest 2
	snd_vol 7
	note NOISE_7, 7
	snd_vol 4
	note NOISE_4, 3
	rest 2
	note NOISE_2, 5
	rest 2
	note NOISE_4, 3
	rest 2
	snd_vol 8
	note NOISE_14, 7
	note NOISE_14, 5
	snd_vol 4
	note NOISE_2, 5
	rest 2
	snd_vol 8
	note NOISE_14, 3
	rest 2
	snd_vol 7
	note NOISE_7, 7
	snd_vol 4
	note NOISE_4, 3
	rest 2
	note NOISE_2, 5
	rest 2
	note NOISE_4, 3
	rest 2
	snd_ret

Song05_6B6A:
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_4, 5
	note NOISE_2, 7
	snd_vol 9
	note NOISE_14, 5
	snd_vol 8
	note NOISE_7, 7
	snd_vol 5
	note NOISE_4, 5
	snd_vol 9
	note NOISE_14, 7
	snd_vol 5
	note NOISE_4, 5
	snd_ret

Song08_Ch1:
	snd_vibrato_delay 3, 1, 2, 5
	snd_call_1 Song08_6D3E
	snd_call_1 Song08_6CD3
	snd_call_1 Song08_6D3E
	snd_call_1 Song08_6CD3
	snd_call_2 Song08_6D3E
	snd_call_2 Song08_6C9D
	snd_transpose_add 5
	snd_call_1 Song08_6C9D
	snd_transpose_add -5
	snd_call_1 Song08_6C9D
	snd_call_1 Song08_6C35
	snd_call_2 Song08_6BBA
	snd_transpose_add 5
	snd_call_1 Song08_6BBA
	snd_transpose 0
	snd_jump Song08_Ch1

Song08_6BBA:
	snd_duty_env_len $00, $91, $80
	snd_length_4
	rest
	note B_3
	note B_3
	snd_duty_env_len $00, $41, $80
	note B_3
	snd_duty_env_len $00, $91, $80
	note D_4
	snd_duty_env_len $00, $41, $80
	note D_4
	snd_duty_env_len $00, $91, $80
	note E_4
	snd_duty_env_len $00, $41, $80
	note E_4
	snd_duty_env_len $00, $91, $80
	rest
	note B_3
	note B_3
	snd_duty_env_len $00, $41, $80
	note B_3
	snd_duty_env_len $00, $91, $80
	note D_4
	snd_duty_env_len $00, $41, $80
	note D_4
	snd_duty_env_len $00, $91, $80
	note A_3
	snd_duty_env_len $00, $41, $80
	note A_3
	snd_duty_env_len $00, $91, $80
	rest
	note B_3
	note B_3
	snd_duty_env_len $00, $41, $80
	note B_3
	snd_duty_env_len $00, $91, $80
	note D_4
	snd_duty_env_len $00, $41, $80
	note D_4
	snd_duty_env_len $00, $91, $80
	note E_4
	snd_duty_env_len $00, $41, $80
	note E_4
	snd_length_off
	snd_duty_env_len $00, $28, $80
	note E_4, 32
	note E_4, 32
	note E_4, 32
	snd_duty_env_len $00, $62, $80
	snd_length_8
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	snd_length_off
	snd_ret

Song08_6C35:
	snd_duty_env_len $00, $91, $80
	snd_length_2
	snd_pan_both
	snd_vol_9
	note F#3
	snd_pan_right
	snd_vol_4
	rest
	snd_pan_both
	snd_vol_9
	note A_3
	snd_pan_left
	snd_vol_4
	note F#3
	snd_pan_both
	snd_vol_9
	note B_3
	snd_pan_right
	snd_vol_4
	note A_3
	snd_pan_both
	snd_vol_9
	note A_3
	snd_pan_left
	snd_vol_4
	note B_3
	snd_pan_both
	snd_vol_9
	note B_3
	snd_pan_right
	snd_vol_4
	note A_3
	snd_pan_both
	snd_vol_9
	note D#4
	snd_pan_left
	snd_vol_4
	note B_3
	snd_pan_both
	snd_vol_9
	note B_3
	snd_pan_right
	snd_vol_4
	note D#4
	snd_pan_both
	snd_vol_9
	note D#4
	snd_pan_left
	snd_vol_4
	note B_3
	snd_pan_both
	snd_vol_9
	note E_4
	snd_pan_right
	snd_vol_4
	note D#4
	snd_pan_both
	snd_vol_9
	note F#4
	snd_pan_left
	snd_vol_4
	note E_4
	snd_pan_both
	snd_vol_9
	note A_4
	snd_pan_right
	snd_vol_4
	note F#4
	snd_pan_both
	snd_vol_9
	note F#4
	snd_pan_left
	snd_vol_4
	note A_4
	snd_pan_both
	snd_vol_9
	note A_4
	snd_pan_right
	snd_vol_4
	note F#4
	snd_pan_both
	snd_vol_9
	note B_4
	snd_pan_left
	snd_vol_4
	note A_4
	snd_pan_both
	snd_vol_9
	note D#5
	snd_pan_right
	snd_vol_4
	note B_4
	snd_pan_both
	snd_vol_9
	note B_4
	snd_pan_left
	snd_vol_4
	note D#5
	snd_length_off
	snd_pan_both
	snd_ret

Song08_6C9D:
	snd_duty_env_len $D0, $92, $80
	snd_vol_9
	snd_length_4
	rest
	note E_3
	note G_3
	snd_length_off
	note A_3, 8
	snd_length_4
	note E_3
	note G_3
	note A_3
	snd_length_off
	note C_4, 8
	note B_3, 8
	note G_3, 4
	note A_3, 12
	snd_duty_env_len $80, $71, $80
	snd_length_4
	rest
	note C_5
	note B_4
	snd_length_off
	note C_5, 8
	note C_5, 4
	note B_4, 4
	note C_5, 8
	note A_4, 4
	note G_4, 4
	note A_4, 8
	snd_length_4
	note A_4
	note G_4
	note E_4
	snd_length_off
	snd_ret

Song08_6CD3:
	snd_duty_env_len $40, $92, $80
	snd_length_4
	note E_2
	note E_3
	note D#3
	snd_length_off
	note D_3, 8
	snd_length_4
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note D_2
	snd_length_off
	note E_2, 8
	snd_length_4
	note E_2
	note D_2
	note D#2
	note E_2
	note E_3
	note D#3
	snd_length_off
	note D_3, 8
	snd_length_4
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note D_2
	snd_length_off
	note E_2, 8
	snd_length_4
	note E_2
	note D_2
	note D#2
	note A_2
	note A_3
	note G#3
	snd_length_off
	note G_3, 8
	snd_length_4
	note C#3
	note D_3
	note E_3
	note A_2
	note A_2
	note G_2
	snd_length_off
	note A_2, 8
	snd_length_4
	note A_2
	note G_2
	note G#2
	note E_2
	note E_3
	note D#3
	snd_length_off
	note D_3, 8
	snd_length_4
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note D_2
	snd_length_off
	note E_2, 8
	snd_length_4
	note E_2
	note D_2
	note D#2
	note B_2
	note F#3
	note A_3
	snd_length_off
	note B_3, 8
	snd_length_4
	note F#3
	note A_3
	note B_3
	note A_2
	note E_3
	note G_3
	snd_length_off
	note A_3, 8
	snd_length_4
	note E_3
	note G_3
	note A_3
	snd_length_off
	snd_ret

Song08_6D3E:
	snd_duty_env_len $80, $82, $80
	snd_length_4
	note E_3
	note E_4
	note D#4
	snd_length_off
	note D_4, 8
	snd_length_4
	note G#3
	note A_3
	note B_3
	snd_duty_env_len $D0, $72, $80
	note E_5
	note E_5
	note C#5
	snd_length_off
	note E_5, 20
	snd_ret

Song08_Ch2:
	snd_vibrato_delay 3, 1, 2, 5
	snd_call_1 Song08_6F54
	snd_call_1 Song08_6EE3
	snd_call_1 Song08_6F54
	snd_call_1 Song08_6EE3
	snd_call_2 Song08_6F54
	snd_call_1 Song08_6DFE
	snd_transpose_add 12
	snd_call_1 Song08_6C35
	snd_transpose 0
	snd_call_2 Song08_6D83
	snd_transpose_add 5
	snd_call_1 Song08_6D83
	snd_transpose 0
	snd_jump Song08_Ch2

Song08_6D83:
	snd_duty_env_len $00, $91, $80
	snd_length_4
	rest
	note E_3
	note E_3
	snd_duty_env_len $00, $41, $80
	note E_3
	snd_duty_env_len $00, $91, $80
	note F#3
	snd_duty_env_len $00, $41, $80
	note F#3
	snd_duty_env_len $00, $91, $80
	note G_3
	snd_duty_env_len $00, $41, $80
	note G_3
	snd_duty_env_len $00, $91, $80
	rest
	note E_3
	note E_3
	snd_duty_env_len $00, $41, $80
	note E_3
	snd_duty_env_len $00, $91, $80
	note F#3
	snd_duty_env_len $00, $41, $80
	note F#3
	snd_duty_env_len $00, $91, $80
	note D_3
	snd_duty_env_len $00, $41, $80
	note D_3
	snd_duty_env_len $00, $91, $80
	rest
	note E_3
	note E_3
	snd_duty_env_len $00, $41, $80
	note E_3
	snd_duty_env_len $00, $91, $80
	note F#3
	snd_duty_env_len $00, $41, $80
	note F#3
	snd_duty_env_len $00, $91, $80
	note G_3
	snd_duty_env_len $00, $41, $80
	note G_3
	snd_length_off
	snd_duty_env_len $00, $28, $80
	note C_4, 32
	note B_3, 32
	note A_3, 32
	snd_duty_env_len $00, $62, $80
	snd_length_8
	note B_3
	note C_4
	note A_3
	note B_3
	note A_3
	note B_3
	note C_4
	note A_3
	snd_length_off
	snd_ret

Song08_6DFE:
	snd_duty_env_len $D0, $95, $80
	snd_vol_4
	snd_pan_right
	rest 7
	note E_3, 4
	note G_3, 4
	note A_3, 8
	snd_length_4
	note E_3
	note G_3
	note A_3
	snd_length_off
	note C_4, 8
	note B_3, 8
	note G_3, 4
	note A_3, 9
	snd_pan_both
	snd_duty_env_len $80, $71, $80
	snd_length_4
	rest
	note E_4
	note D_4
	snd_length_off
	note E_4, 8
	note E_4, 4
	note D_4, 4
	note E_4, 8
	note C_4, 4
	note B_3, 4
	note C_4, 8
	snd_length_4
	note C_4
	note B_3
	note G_3
	snd_length_off
	snd_duty_env_len $D0, $95, $80
	snd_vol_4
	snd_pan_left
	rest 7
	note E_3, 4
	note G_3, 4
	note A_3, 8
	snd_length_4
	note E_3
	note G_3
	note A_3
	snd_length_off
	note C_4, 8
	note B_3, 8
	note G_3, 4
	note A_3, 9
	snd_pan_both
	snd_duty_env_len $80, $71, $80
	snd_length_4
	rest
	note E_4
	note D_4
	snd_length_off
	note E_4, 8
	note E_4, 4
	note D_4, 4
	note E_4, 8
	note C_4, 4
	note B_3, 4
	note C_4, 8
	snd_length_4
	note C_4
	note B_3
	note G_3
	snd_length_off
	snd_transpose_add 5
	snd_duty_env_len $D0, $95, $80
	snd_vol_4
	snd_pan_right
	rest 7
	note E_3, 4
	note G_3, 4
	note A_3, 8
	snd_length_4
	note E_3
	note G_3
	note A_3
	snd_length_off
	note C_4, 8
	note B_3, 8
	note G_3, 4
	note A_3, 9
	snd_pan_both
	snd_duty_env_len $80, $71, $80
	snd_length_4
	rest
	note E_4
	note D_4
	snd_length_off
	note E_4, 8
	note E_4, 4
	note D_4, 4
	note E_4, 8
	note C_4, 4
	note B_3, 4
	note C_4, 8
	snd_length_4
	note C_4
	note B_3
	note G_3
	snd_length_off
	snd_transpose_add -5
	snd_duty_env_len $D0, $95, $80
	snd_vol_4
	snd_pan_left
	rest 7
	note E_3, 4
	note G_3, 4
	note A_3, 8
	snd_length_4
	note E_3
	note G_3
	note A_3
	snd_length_off
	note C_4, 8
	note B_3, 8
	note G_3, 4
	note A_3, 9
	snd_pan_both
	snd_duty_env_len $80, $71, $80
	snd_length_4
	rest
	note E_4
	note D_4
	snd_length_off
	note E_4, 8
	note E_4, 4
	note D_4, 4
	note E_4, 8
	note C_4, 4
	note B_3, 4
	note C_4, 8
	snd_length_4
	note C_4
	note B_3
	note G_3
	snd_length_off
	snd_ret

Song08_6EE3:
	snd_duty_env_len $40, $45, $80
	rest 3
	snd_pan_left
	note E_2, 4
	note E_3, 4
	note D#3, 4
	note D_3, 8
	snd_length_4
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note D_2
	snd_length_off
	note E_2, 8
	snd_length_4
	note E_2
	note D_2
	note D#2
	note E_2
	note E_3
	note D#3
	snd_length_off
	note D_3, 8
	snd_length_4
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note D_2
	snd_length_off
	note E_2, 8
	snd_length_4
	note E_2
	note D_2
	note D#2
	note A_2
	note A_3
	note G#3
	snd_length_off
	note G_3, 8
	snd_length_4
	note C#3
	note D_3
	note E_3
	note A_2
	note A_2
	note G_2
	snd_length_off
	note A_2, 8
	snd_length_4
	note A_2
	note G_2
	note G#2
	note E_2
	note E_3
	note D#3
	snd_length_off
	note D_3, 8
	snd_length_4
	note G#2
	note A_2
	note B_2
	note E_2
	note E_2
	note D_2
	snd_length_off
	note E_2, 8
	snd_length_4
	note E_2
	note D_2
	note D#2
	note B_2
	note F#3
	note A_3
	snd_length_off
	note B_3, 8
	snd_length_4
	note F#3
	note A_3
	note B_3
	note A_2
	note E_3
	note G_3
	snd_length_off
	note A_3, 8
	note E_3, 4
	note G_3, 4
	note A_3, 1
	snd_pan_both
	snd_ret

Song08_6F54:
	snd_duty_env_len $80, $45, $80
	snd_pan_right
	rest 3
	snd_length_4
	note E_3
	note E_4
	note D#4
	snd_length_off
	note D_4, 8
	note G#3, 4
	note A_3, 4
	note B_3, 1
	snd_pan_both
	snd_duty_env_len $D0, $72, $80
	snd_length_4
	note B_4
	note B_4
	note A_4
	snd_length_off
	note G#4, 20
	snd_ret

Song08_Ch3:
	snd_transpose 0
	snd_duty_env_len $C0, $40, $01
	snd_vibrato_delay 2, 0, 1, 3
	snd_vol_3
	snd_wave 2
	snd_call_1 Song08_704F
	rest 128
	rest 192
	snd_call_1 Song08_704F
	rest 128
	rest 192
	snd_call_2 Song08_704F
	snd_call 8, Song08_703E
	snd_transpose_add 5
	snd_call 4, Song08_703E
	snd_transpose_add -5
	snd_call 4, Song08_703E
	snd_transpose_add 2
	snd_call_2 Song08_703E
	snd_transpose_add -2
	snd_vol_3
	snd_wave 3
	snd_call 24, Song08_6FEE
	snd_call 8, Song08_6FF3
	snd_call 8, Song08_6FF8
	snd_call 8, Song08_7039
	snd_call_1 Song08_6FFD
	snd_call 24, Song08_6FEE
	snd_call 8, Song08_6FF3
	snd_call 8, Song08_6FF8
	snd_call 8, Song08_7039
	snd_call_1 Song08_6FFD
	snd_transpose_add 5
	snd_call 24, Song08_6FEE
	snd_call 8, Song08_6FF3
	snd_call 8, Song08_6FF8
	snd_call 8, Song08_7039
	snd_call_1 Song08_6FFD
	snd_transpose -5
	snd_jump Song08_Ch3

Song08_6FEE:
	note E_2, 3
	rest 1
	snd_ret

Song08_6FF3:
	note A_2, 3
	rest 1
	snd_ret

Song08_6FF8:
	note G_2, 3
	rest 1
	snd_ret

Song08_6FFD:
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A_2, 3
	rest 1
	note A_2, 3
	rest 1
	note F#2, 3
	rest 1
	note F#2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note F#2, 3
	rest 1
	note F#2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A_2, 3
	rest 1
	note A_2, 3
	rest 1
	note F#2, 3
	rest 1

Song08_7039:
	note F#2, 3
	rest 1
	snd_ret

Song08_703E:
	note A_2, 6
	rest 2
	note A_2, 6
	rest 2
	note A_2, 6
	rest 2
	note A_2, 6
	rest 2
	snd_ret

Song08_704F:
	note E_2, 3
	rest 1
	note E_3, 3
	rest 1
	note D#3, 3
	rest 1
	note D_3, 6
	rest 2
	note G#2, 3
	rest 1
	note A_2, 3
	rest 1
	note B_2, 3
	rest 1
	note E_2, 3
	rest 1
	note E_2, 3
	rest 1
	note A_2, 3
	rest 1
	note E_2, 4
	rest 16
	snd_ret

Song08_Ch4:
	snd_duty_env_len $D0, $71, $80
	snd_call_1 Song08_70F3
	snd_call 5, Song08_70D4
	snd_call_1 Song08_70F3
	snd_call 5, Song08_70D4
	snd_call_1 Song08_70F3
	snd_vol_7
	snd_length_4
	note NOISE_11
	note NOISE_11
	snd_vol_9
	note NOISE_2
	snd_length_off
	snd_vol_7
	note NOISE_11, 8
	snd_length_4
	note NOISE_11
	snd_vol_9
	note NOISE_2
	snd_vol_7
	note NOISE_11
	note NOISE_11
	note NOISE_11
	snd_vol_9
	note NOISE_2
	snd_length_off
	note NOISE_3, 20
	snd_call 16, Song08_70C9
	snd_call 16, Song08_70C9
	snd_call 4, Song08_70C9
	snd_call 32, Song08_70BF
	snd_call 16, Song08_70BF
	snd_jump Song08_Ch4

Song08_70BF:
	snd_vol_9
	note NOISE_14, 4
	snd_vol_3
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_ret

Song08_70C9:
	snd_vol_7
	snd_length_4
	note NOISE_11
	snd_vol_5
	note NOISE_5
	snd_vol_9
	note NOISE_2
	snd_vol_5
	note NOISE_5
	snd_length_off
	snd_ret

Song08_70D4:
	snd_vol_7
	snd_length_4
	note NOISE_11
	note NOISE_11
	snd_vol_9
	note NOISE_2
	snd_length_off
	snd_vol_7
	note NOISE_11, 8
	snd_length_4
	note NOISE_11
	snd_vol_9
	note NOISE_2
	snd_vol_7
	note NOISE_11
	note NOISE_11
	note NOISE_11
	snd_vol_9
	note NOISE_2
	snd_length_off
	snd_vol_7
	note NOISE_11, 8
	snd_length_4
	note NOISE_11
	snd_vol_9
	note NOISE_2
	note NOISE_3
	snd_length_off
	snd_ret

Song08_70F3:
	snd_vol_7
	snd_length_4
	note NOISE_10
	note NOISE_10
	snd_vol_9
	note NOISE_2
	snd_length_off
	snd_vol_7
	note NOISE_10, 8
	snd_length_4
	note NOISE_10
	snd_vol_9
	note NOISE_2
	snd_vol_7
	note NOISE_10
	note NOISE_10
	note NOISE_10
	snd_vol_9
	note NOISE_2
	snd_length_off
	note NOISE_2, 8
	snd_vol_7
	snd_length_4
	note NOISE_10
	snd_vol_9
	note NOISE_2
	note NOISE_3
	snd_length_off
	snd_ret

Song07_Ch1:
	snd_call_1 Song07_72A4
	snd_transpose 5
	snd_call_1 Song07_72A4
	snd_transpose 0
	snd_call_1 Song07_72A4
	snd_duty_env_len $80, $72, $80
	snd_vibrato_delay 2, 1, 2, 2
	note D#5, 12
	note D#5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	note B_4
	snd_duty_env_len $80, $72, $80
	snd_length_8
	note E_5
	note F#5
	snd_length_4
	note B_5
	note B_5
	snd_length_off
	snd_duty_env_len $80, $73, $80
	note B_5, 16
	snd_call_1 Song07_720D
	snd_duty_env_len $80, $72, $80
	rest 4
	note B_4, 12
	note B_4, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note B_4
	note G#4
	note B_4
	note G#4
	note B_4
	note G#4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note A_4, 8
	note G#4, 12
	note G#4, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note G#4
	note E_4
	note G#4
	note E_4
	note G#4
	note E_4
	note G#4
	note E_4
	note G#4
	note E_4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note G#4, 8
	snd_call_1 Song07_720D
	snd_duty_env_len $80, $72, $80
	snd_vibrato_delay 2, 1, 2, 2
	note B_4, 12
	note C#5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note C#5
	note A#4
	note C#5
	note A#4
	note C#5
	note A#4
	note C#5
	note A#4
	note C#5
	note A#4
	snd_duty_env_len $80, $72, $80
	snd_length_8
	note D#5
	note E_5
	snd_length_4
	note E_6
	note E_6
	snd_length_off
	snd_duty_env_len $80, $73, $80
	note E_6, 16
	snd_call_1 Song07_71D5
	note F#5, 4
	snd_duty_env_len $D0, $71, $80
	snd_length_4
	note B_3
	note F#4
	note G#4
	note A_4
	note G#4
	note F#4
	note D#4
	snd_length_off
	snd_call_1 Song07_71D5
	note F#5, 8
	note B_5, 4
	note B_5, 4
	note B_5, 16
	snd_jump Song07_Ch1

Song07_71D5:
	snd_duty_env_len $40, $63, $80
	snd_length 12
	note E_5
	note C#5
	note E_5
	note C#5
	snd_length_8
	note E_5
	note C#5
	snd_length 12
	note B_4
	note E_5
	snd_length_8
	note G#5
	snd_length_4
	note F#5
	snd_duty_env_len $D0, $91, $80
	note B_3
	note F#4
	note G#4
	note A_4
	note G#4
	note F#4
	note D#4
	snd_duty_env_len $40, $63, $80
	snd_length 12
	note E_5
	note C#5
	note E_5
	note C#5
	snd_length_8
	note E_5
	note C#5
	snd_length_4
	note G#5
	snd_length_8
	note G#5
	note G#5
	snd_length_off
	note A_5, 4
	note G#5, 8
	snd_ret

Song07_720D:
	snd_duty_env_len $80, $72, $80
	rest 4
	note G#5, 12
	note G#5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note G#5
	note E_5
	note G#5
	note E_5
	note G#5
	note E_5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note F#5, 8
	rest 4
	note E_5, 12
	note E_5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note E_5
	note C#5
	note E_5
	note C#5
	note E_5
	note C#5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note D#5, 8
	rest 4
	note C#5, 12
	note C#5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note C#5
	note A_4
	note C#5
	note A_4
	note C#5
	note A_4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note B_4, 8
	note A_4, 12
	note A_4, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note A_4
	note F#4
	note A_4
	note F#4
	note A_4
	note F#4
	note A_4
	note F#4
	note A_4
	note F#4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note A_4, 8
	rest 4
	note F#5, 12
	note F#5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note F#5
	note D#5
	note F#5
	note D#5
	note F#5
	note D#5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note E_5, 8
	rest 4
	note D#5, 12
	note D#5, 2
	snd_duty_env_len $80, $61, $80
	snd_length_1
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	note B_4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note C#5, 8
	snd_ret

Song07_72A4:
	snd_duty_env_len $80, $92, $80
	snd_vibrato_off
	note E_2, 12
	note G#2, 12
	snd_duty_env_len $80, $77, $80
	snd_vibrato_delay 3, 4, 8, 2
	note B_2, 12
	snd_duty_env_len $80, $92, $80
	snd_vibrato_off
	note E_2, 8
	note E_2, 4
	note G#2, 8
	snd_duty_env_len $80, $77, $80
	snd_vibrato_delay 3, 4, 8, 2
	note B_2, 8
	snd_ret

Song07_Ch2:
	snd_duty_env_len $80, $37, $80
	snd_pan_both
	snd_call_1 Song07_746F
	snd_transpose 5
	snd_call_1 Song07_746F
	snd_transpose 0
	snd_call_1 Song07_746F
	snd_duty_env_len $80, $72, $80
	snd_vibrato_delay 2, 1, 2, 2
	note B_4, 12
	snd_duty_env_len $80, $61, $80
	note B_4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	note B_4
	note D#5
	snd_duty_env_len $80, $72, $80
	snd_length_8
	note C#5
	note D#5
	snd_length_4
	note D#5
	note D#5
	snd_length_off
	snd_duty_env_len $80, $73, $80
	note D#5, 16
	snd_call_1 Song07_73DE
	snd_duty_env_len $80, $72, $80
	rest 4
	note G#4, 12
	note G#4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note B_4
	note G#4
	note B_4
	note G#4
	note B_4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note D#4, 8
	note E_4, 12
	note E_4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note G#4
	note E_4
	note G#4
	note E_4
	note G#4
	note E_4
	note G#4
	note E_4
	note G#4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note E_4, 8
	snd_call_1 Song07_73DE
	snd_duty_env_len $80, $72, $80
	snd_vibrato_delay 2, 1, 2, 2
	note F#4, 12
	snd_duty_env_len $80, $61, $80
	note F#4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note B_4
	note F#4
	note B_4
	note F#4
	note B_4
	note F#4
	note B_4
	note F#4
	note B_4
	snd_duty_env_len $80, $72, $80
	snd_length_8
	note B_4
	note G#4
	snd_length_4
	note G#5
	note G#5
	snd_length_off
	snd_duty_env_len $80, $73, $80
	note G#5, 16
	snd_call_1 Song07_739F
	note D#5, 4
	snd_duty_env_len $D0, $45, $80
	snd_pan_left
	rest 5
	snd_length_4
	note B_3
	note F#4
	note G#4
	note A_4
	note G#4
	snd_length_off
	note F#4, 3
	snd_pan_both
	snd_call_1 Song07_739F
	note D#5, 8
	note D#5, 4
	note D#5, 4
	note D#5, 16
	snd_jump Song07_Ch2

Song07_739F:
	snd_duty_env_len $40, $63, $80
	snd_length 12
	note C#5
	note G#4
	note C#5
	note A_4
	snd_length_8
	note C#5
	note A_4
	snd_length_off
	note G#4, 12
	note B_4, 12
	note E_5, 8
	note D#5, 4
	snd_duty_env_len $D0, $45, $80
	snd_pan_right
	rest 5
	snd_length_4
	note B_3
	note F#4
	note G#4
	note A_4
	note G#4
	snd_length_off
	note F#4, 3
	snd_pan_both
	snd_duty_env_len $40, $63, $80
	snd_length 12
	note C#5
	note G#4
	note C#5
	note A_4
	snd_length_8
	note C#5
	note A_4
	snd_length_4
	note E_5
	snd_length_8
	note E_5
	note E_5
	snd_length_off
	note E_5, 4
	note E_5, 8
	snd_ret

Song07_73DE:
	snd_duty_env_len $80, $72, $80
	rest 4
	note E_5, 12
	note E_5, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note G#5
	note E_5
	note G#5
	note E_5
	note G#5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note D#5, 8
	rest 4
	note C#5, 12
	note C#5, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note E_5
	note C#5
	note E_5
	note C#5
	note E_5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note B_4, 8
	rest 4
	note A_4, 12
	note A_4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note A_4
	note A_4
	note C#5
	note A_4
	note C#5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note G#4, 8
	note F#4, 12
	note F#4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note A_4
	note F#4
	note A_4
	note F#4
	note A_4
	note F#4
	note A_4
	note F#4
	note A_4
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note F#4, 8
	rest 4
	note D#5, 12
	note D#5, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note D#5
	note D#5
	note F#5
	note D#5
	note F#5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note C#5, 8
	rest 4
	note B_4, 12
	note B_4, 3
	snd_duty_env_len $80, $33, $80
	snd_length_1
	note B_4
	note B_4
	note D#5
	note B_4
	note D#5
	snd_length_off
	snd_duty_env_len $80, $72, $80
	note A_4, 8
	snd_ret

Song07_746F:
	rest 3
	snd_pan_right
	snd_duty_env_len $80, $44, $80
	snd_vibrato_off
	note E_2, 12
	note G#2, 12
	snd_duty_env_len $80, $37, $80
	snd_vibrato_delay 3, 4, 8, 2
	note B_2, 12
	snd_pan_left
	snd_duty_env_len $80, $44, $80
	snd_vibrato_off
	note E_2, 8
	note E_2, 4
	note G#2, 8
	snd_duty_env_len $80, $37, $80
	snd_vibrato_delay 3, 4, 8, 2
	note B_2, 5
	snd_pan_both
	snd_ret

Song07_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_wave 2
	snd_transpose 12
	snd_vol_4
	snd_vibrato_delay 3, 2, 2, 6

Song07_74AD:
	rest 192
	note B_2, 8
	rest 4
	note D#3, 8
	rest 4
	note F#3, 6
	rest 2
	note B_2, 4
	rest 4
	note B_2, 3
	rest 1
	note B_2, 3
	rest 1
	snd_slide_down 5, 2, 14, 11, 0
	note B_2, 16
	snd_call_1 Song07_7593
	note B_2, 4
	rest 8
	note D#3, 4
	rest 8
	snd_length_4
	note F#3
	rest
	note E_2
	snd_length_8
	rest
	snd_length_4
	note G#2
	snd_length_8
	rest
	snd_length_4
	note B_2
	rest
	snd_length_off
	snd_call_1 Song07_7593
	note B_2, 8
	rest 4
	note B_2, 8
	rest 4
	note B_2, 6
	rest 2
	note E_2, 4
	rest 4
	note E_3, 3
	rest 1
	note E_3, 3
	rest 1
	snd_slide_down 5, 2, 14, 11, 0
	note E_3, 16
	snd_call 3, Song07_7552
	snd_length_4
	note C#3
	rest
	note C#3
	rest
	note C#3
	rest
	snd_length_off
	note C#3, 3
	rest 1
	note G#2, 3
	rest 1
	snd_length_4
	note A_2
	rest
	note A_2
	rest
	note A_2
	rest
	snd_length_off
	note A_2, 3
	rest 1
	note D#2, 3
	rest 1
	snd_length_4
	note E_2
	rest
	note E_2
	rest
	note E_2
	rest
	snd_length_off
	note E_2, 3
	rest 1
	note A#2, 3
	rest 1
	note B_2, 4
	rest 4
	note B_2, 3
	rest 1
	note B_2, 3
	rest 1
	note B_2, 4
	rest 12
	snd_jump Song07_74AD

Song07_7552:
	snd_length_4
	note C#3
	rest
	note C#3
	rest
	note C#3
	rest
	snd_length_off
	note C#3, 3
	rest 1
	note G#2, 3
	rest 1
	snd_length_4
	note A_2
	rest
	note A_2
	rest
	note A_2
	rest
	snd_length_off
	note A_2, 3
	rest 1
	note D#2, 3
	rest 1
	snd_length_4
	note E_2
	rest
	note E_2
	rest
	note E_2
	rest
	snd_length_off
	note E_2, 3
	rest 1
	note A#2, 3
	rest 1
	snd_length_4
	note B_2
	rest
	note B_2
	rest
	note B_2
	rest
	snd_length_off
	note B_2, 3
	rest 1
	note C_3, 3
	rest 1
	snd_ret

Song07_7593:
	note E_2, 4
	rest 8
	note G#2, 4
	rest 8
	note B_2, 4
	rest 4
	note A_2, 4
	rest 8
	note C#3, 4
	rest 8
	note E_3, 4
	rest 4
	note F#2, 4
	rest 8
	note A_2, 4
	rest 8
	note C#3, 4
	rest 4
	note F#2, 4
	rest 8
	note A_2, 4
	rest 8
	note C#3, 4
	rest 4
	note B_2, 4
	rest 8
	note D#3, 4
	rest 8
	note F#3, 4
	rest 4
	note B_2, 4
	rest 8
	note D#3, 4
	rest 8
	note F#3, 4
	rest 4
	snd_ret

Song07_Ch4:
	snd_length_4

Song07_75DD:
	snd_call 3, Song07_762C
	snd_call_1 Song07_760A
	snd_call 7, Song07_762C
	snd_call_1 Song07_760A
	snd_call 14, Song07_75F5
	snd_call_1 Song07_760A
	snd_jump Song07_75DD

Song07_75F5:
	snd_duty_env_len $40, $61, $80
	note NOISE_14
	note NOISE_2
	note NOISE_14
	note NOISE_2
	snd_duty_env_len $40, $52, $80
	note NOISE_7
	note NOISE_2
	snd_duty_env_len $40, $61, $80
	note NOISE_14
	note NOISE_2
	snd_ret

Song07_760A:
	snd_duty_env_len $40, $61, $80
	note NOISE_14
	note NOISE_2
	note NOISE_2
	note NOISE_14
	note NOISE_2
	note NOISE_2
	snd_duty_env_len $40, $52, $80
	note NOISE_7
	note NOISE_1
	snd_duty_env_len $40, $61, $80
	snd_length_8
	note NOISE_2
	snd_duty_env_len $40, $52, $80
	snd_length_4
	note NOISE_7
	note NOISE_7
	snd_length_off
	note NOISE_7, 16
	snd_length_4
	snd_ret

Song07_762C:
	snd_duty_env_len $40, $61, $80
	note NOISE_14
	note NOISE_2
	note NOISE_2
	note NOISE_14
	note NOISE_2
	note NOISE_2
	snd_duty_env_len $40, $52, $80
	note NOISE_7
	note NOISE_1
	snd_duty_env_len $40, $61, $80
	note NOISE_2
	note NOISE_14
	note NOISE_2
	note NOISE_14
	note NOISE_14
	note NOISE_2
	snd_duty_env_len $40, $52, $80
	note NOISE_7
	note NOISE_1
	snd_ret

TblSongTempo:
	db $58	; song 0
	db $9A	; song 1
	db $8A	; song 2
	db $94	; song 3
	db $8A	; song 4
	db $AA	; song 5
	db $6E	; song 6
	db $7A	; song 7
	db $70	; song 8
	db $AA	; song 9

; Four channel pointers per song
TblSong:
	dw $0000, $0000, $0000, $0000	; song 0
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; song 1
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; song 2
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; song 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; song 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; song 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; song 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; song 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; song 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; song 9
