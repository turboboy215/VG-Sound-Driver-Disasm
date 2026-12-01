; WWF Superstars - sound driver and data (Rare)
; Bank 2 $6395-$7D60
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "WWF_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "WWF_macros.inc"

SECTION "WWF Superstars sound 1", ROMX[$6395], BANK[$02]

; Once per frame, after SndUpdate: write each channel's changed registers from its output image
; (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_639A:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_63A6
	ld a,[hl]
	ld [de],a

Snd_63A6:
	inc de
	inc l
	rr c
	jr nc,Snd_63AE
	ld a,[hl]
	ld [de],a

Snd_63AE:
	inc de
	inc l
	rr c
	jr nc,Snd_63B6
	ld a,[hl]
	ld [de],a

Snd_63B6:
	inc de
	inc l
	rr c
	jr nc,Snd_63C2
	ld a,[hl]
	inc l
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_63C2:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_639A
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
	jr c,Snd_6463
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

Snd_645D:
	inc de
	ld l,CH_SFX_PTR
	ld [hl],e
	inc l
	ld [hl],d

Snd_6463:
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
	jp Snd_645D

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
	jr nc,Snd_650F
	call MusCommand
	jr MusUpdate_Read

Snd_650F:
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
	jr nz,Snd_6551
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_6551:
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
	jr z,Snd_65B3
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_6578
	dec [hl]
	jr nz,Snd_65B3

Snd_6578:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	jr nz,Snd_65B3
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_658C
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_658C:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_659B
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_659E

Snd_659B:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_659E:
	bit 7,a
	jr nz,Snd_65A3
	inc c

Snd_65A3:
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

Snd_65B3:
	ret

; Vibrato: a triangle of CH_VIB_LEN steps of CH_VIB_STEP, one step every CH_VIB_SPEED frames
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_65EB
	ld l,CH_VIB_TIMER
	dec [hl]
	jr nz,Snd_65EB
	inc l
	ld a,[hl]
	dec l
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_65CD
	dec b

Snd_65CD:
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
	jr nz,Snd_65EB
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	xor a
	sub [hl]
	ld [hl],a

Snd_65EB:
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
	jr nz,Snd_6607
	res 3,b

Snd_6607:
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
	dw MusCmd_Vol3	; $20 snd_vol_3

MusCmd_Sweep:
	ld a,[de]
	ldh [rNR10],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_667A

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_667A:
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
	jr z,Snd_6728
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	jp MusCall_Jump

Snd_6728:
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
	jp MusCmd_Next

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

MusCmd_Vol3:
	ld a,$30
	jp SetVol

MusCmd_Vol2:
	ld a,$20
	jp SetVol

MusCmd_Vol7:
	ld a,$70
	jp SetVol

MusCmd_Vol8:
	ld a,$80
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
	dw Song00_Ch1	; SFX number 0 (not an SFX: song 0's snd_end)
	dw Sfx01	; SFX number 2
	dw Sfx02	; SFX number 4
	dw Sfx03	; SFX number 6
	dw Sfx04	; SFX number 8
	dw Sfx05	; SFX number 10
	dw Sfx06	; SFX number 12
	dw Sfx07	; SFX number 14
	dw Sfx08	; SFX number 16

Sfx07:
	sfx_header $80, $F0, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $3, $400
	sfx_step $5, $480
	sfx_step $7, $500
	sfx_step $9, $580
	sfx_step $B, $600
	sfx_step $D, $680
	sfx_step $F, $700
	sfx_step $3, $420
	sfx_step $5, $4A0
	sfx_step $7, $520
	sfx_step $9, $5A0
	sfx_step $B, $620
	sfx_step $D, $6A0
	sfx_step $F, $720
	sfx_step $3, $440
	sfx_step $5, $4C0
	sfx_step $7, $540
	sfx_step $9, $5C0
	sfx_step $B, $640
	sfx_step $D, $6C0
	sfx_step $F, $740
	sfx_step $2, $460
	sfx_step $3, $4E0
	sfx_step $4, $560
	sfx_step $6, $5E0
	sfx_step $8, $660
	sfx_step $A, $6E0
	sfx_step $C, $760
	sfx_step $2, $480
	sfx_step $3, $500
	sfx_step $4, $580
	sfx_step $5, $600
	sfx_step $6, $680
	sfx_step $7, $700
	sfx_step $8, $780
	sfx_step $1, $4A0
	sfx_step $2, $520
	sfx_step $2, $5A0
	sfx_step $3, $620
	sfx_step $3, $6A0
	sfx_step $4, $720
	sfx_step $4, $7A0
	sfx_step $1, $4C0
	sfx_step $1, $540
	sfx_step $1, $5C0
	sfx_step $1, $640
	sfx_step $1, $6C0
	sfx_step $1, $740
	sfx_step $1, $7C0
	sfx_end

Sfx06:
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

Sfx04:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $760
	sfx_step $C, $760
	sfx_step $8, $760
	sfx_step $6, $760
	sfx_step $5, $760
	sfx_step $4, $760
	sfx_step $3, $760
	sfx_step $2, $760
	sfx_step $2, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_end

Sfx05:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $7A0
	sfx_step $C, $7A0
	sfx_step $8, $7A0
	sfx_step $6, $7A0
	sfx_step $5, $7A0
	sfx_step $4, $7A0
	sfx_step $3, $7A0
	sfx_step $2, $7A0
	sfx_step $2, $7A0
	sfx_step $1, $7A0
	sfx_step $1, $7A0
	sfx_step $1, $7A0
	sfx_step $1, $7A0
	sfx_end

Sfx08:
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

Sfx01:
	sfx_header $CF, $F0, $F1	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $15F
	sfx_step $F, $15F
	sfx_step $F, $165
	sfx_step $F, $160
	sfx_step $F, $15B
	sfx_step $F, $163
	sfx_step $D, $162
	sfx_end

TblSongTempo:
	db $00	; song 0
	db $72	; song 1
	db $6A	; song 2
	db $60	; song 3
	db $6A	; song 4
	db $60	; song 5
	db $60	; song 6
	db $5A	; song 7
	db $70	; song 8
	db $50	; song 9
	db $AA	; song 10

; Four channel pointers per song
TblSong:
	dw Song00_Ch1, Song00_Ch1, Song00_Ch1, Song00_Ch1	; song 0
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; song 1
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; song 2
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; song 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; song 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; song 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; song 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; song 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; song 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song00_Ch1	; song 9
	dw Song0A_Ch1, Song0A_Ch2, Song0A_Ch3, Song0A_Ch4	; song 10

Song09_Ch1:
	snd_duty_env_len $47, $B7, $80
	snd_vibrato 1, 2, 1
	snd_transpose_add 12
	snd_jump Song09_6AD7

Song09_Ch2:
	snd_duty_env_len $51, $40, $48
	snd_vibrato 1, 2, 2
	rest 5
	snd_transpose_add 12
	snd_length_4

Song09_6AB7:
	snd_call_2 Song09_6AF6
	snd_call_1 Song09_6B3E
	snd_transpose_add 2
	snd_call_1 Song09_6AF6
	snd_call_1 Song09_6B3E
	snd_transpose_add -2
	snd_jump Song09_6AB7

Song09_Ch3:
	snd_duty_env_len $82, $42, $10
	snd_vibrato_delay 1, 3, 1, 2
	snd_vol 6
	snd_wave 2

Song09_6AD7:
	snd_call_1 Song09_6BC5
	snd_length_8
	note E_3
	note A_3
	note E_3
	note D_3
	note G_3
	snd_length_off
	note E_3, 24
	snd_call_1 Song09_6BC5
	snd_call_1 Song09_6BCE
	snd_transpose_add 2
	snd_call_1 Song09_6BC5
	snd_call_1 Song09_6BCE
	snd_transpose_add -2
	snd_jump Song09_6AD7

Song09_6AF6:
	snd_vol_7
	note E_3
	snd_vol 5
	note E_3
	snd_vol_7
	note A_3
	snd_vol 5
	note A_3
	snd_vol_3
	note A_3
	snd_vol 1
	note A_3
	snd_vol_4
	note A_3
	snd_vol_2
	note A_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note D_3
	snd_vol 5
	note D_3
	snd_vol_3
	note D_3
	snd_vol 1
	note D_3
	snd_vol_4
	note D_3
	snd_vol_2
	note D_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note A_3
	snd_vol_4
	note A_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note D_3
	snd_vol_4
	note D_3
	snd_vol_7
	note G_3
	snd_vol_4
	note G_3
	snd_vol_7
	note E_3
	snd_vol 5
	note E_3
	snd_vol_3
	note E_3
	snd_vol 1
	note E_3
	snd_vol_4
	note E_3
	snd_vol_2
	note E_3
	snd_ret

Song09_6B3E:
	snd_vol_4
	note E_3
	note G_3
	snd_vol_7
	note A_3
	snd_vol_4
	note A_3
	snd_vol_7
	note G_3
	snd_vol_4
	note G_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note C_3
	snd_vol_4
	note C_3
	snd_vol_7
	note D_3
	snd_vol_4
	note D_3
	snd_vol_7
	note C_3
	snd_vol_4
	note C_3
	snd_vol_7
	note A_2
	snd_vol_4
	note A_2
	snd_vol_4
	note E_3
	note G_3
	snd_vol_7
	note A_3
	snd_vol_4
	note A_3
	snd_vol_7
	note G_3
	snd_vol_4
	note G_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note C_3
	snd_vol_4
	note C_3
	snd_vol_7
	note D_3
	snd_vol_4
	note D_3
	snd_vol_7
	note C_3
	snd_vol_4
	note C_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note A_3
	snd_vol 5
	note A_3
	snd_vol_3
	note A_3
	snd_vol 1
	note A_3
	snd_vol_4
	note A_3
	snd_vol_2
	note A_3
	snd_vol_7
	note E_3
	snd_vol_4
	note E_3
	snd_vol_7
	note D_3
	snd_vol 5
	note D_3
	snd_vol_3
	note D_3
	snd_vol 1
	note D_3
	snd_vol_4
	note D_3
	snd_vol_2
	note D_3
	snd_vol_7
	note C_3
	snd_vol_4
	note C_3
	snd_vol_7
	note A_3
	snd_vol_4
	note A_3
	snd_vol_3
	note A_3
	snd_vol 1
	note A_3
	snd_vol_7
	note A_3
	snd_vol_4
	note A_3
	snd_vol_3
	note A_3
	snd_vol 1
	note A_3
	snd_vol_7
	note A_3
	snd_vol 5
	note A_3
	snd_vol_3
	note A_3
	snd_vol 1
	note A_3
	snd_vol_4
	note A_3
	snd_vol_2
	note A_3
	snd_ret

Song09_6BC5:
	note E_3, 8
	note A_3, 24
	note E_3, 8
	note D_3, 24
	snd_ret

Song09_6BCE:
	snd_length_8
	note E_3
	note A_3
	note E_3
	note D_3
	note G_3
	snd_length_off
	note E_3, 24
	snd_length_4
	note E_3
	note G_3
	snd_length_8
	note A_3
	note G_3
	note E_3
	note C_3
	note D_3
	note C_3
	note A_2
	snd_length_4
	note E_3
	note G_3
	snd_length_8
	note A_3
	note G_3
	note E_3
	note C_3
	note D_3
	note C_3
	note E_3
	note E_3
	snd_length_off
	note A_3, 24
	note E_3, 8
	note D_3, 24
	note C_3, 8
	note A_3, 56
	snd_ret

Song05_Ch1:
	snd_duty_env_len $88, $A2, $00
	snd_vibrato_trill
	snd_length_4
	note D_4
	note E_4
	note D_4
	snd_length_off

Song05_6C04:
	snd_call_2 Song05_6C88
	note E_4, 4
	note C_4, 8
	note C_4, 12
	snd_length_4
	note F#4
	note G_4
	note F#4
	snd_length_off
	note D_4, 8
	note D_4, 12
	note B_3, 8
	snd_call 4, Song05_6C64
	snd_call_2 Song05_6C3F
	snd_duty_env_len $40, $87, $00
	note G_4, 20
	snd_duty_env_len $40, $82, $00
	snd_length_4
	note G_4
	note A_4
	note B_4
	note A_4
	note D_4
	note D_4
	note D_4
	note D_4
	snd_length_off
	snd_duty_env_len $88, $A2, $00
	snd_length_4
	note D_4
	note E_4
	note D_4
	snd_length_off
	snd_jump Song05_6C04

Song05_6C3F:
	snd_duty_env_len $C0, $43, $00
	snd_vol_8
	snd_length_8
	rest
	note D_5
	snd_length_4
	note D_5
	note C_5
	snd_length_off
	note B_4, 8
	note D_5, 4
	note E_5, 28
	snd_length_8
	rest
	note D_5
	snd_length_4
	note D_5
	note C_5
	snd_length_8
	note B_4
	snd_length_4
	note C_5
	snd_length_8
	note D_5
	note C_5
	snd_length_off
	note B_4, 4
	note A_4, 8
	snd_ret

Song05_6C64:
	snd_duty_env_len $00, $43, $00
	snd_length_4
	snd_vol_4
	note G_4
	snd_vol_8
	note G_4
	note G_4
	snd_vol_4
	note G_4
	snd_vol_8
	note G_4
	snd_vol_4
	note G_4
	snd_vol_8
	note G_4
	snd_vol_4
	note G_4
	note G_4
	snd_vol_8
	note G_4
	note G_4
	snd_vol_4
	note G_4
	snd_vol_8
	note G_4
	snd_vol_4
	note G_4
	snd_vol_8
	note F#4
	snd_vol_4
	note F#4
	snd_length_off
	snd_ret

Song05_6C88:
	note G_4, 16
	snd_length_4
	note G_4
	note G_4
	snd_length_8
	note G_4
	snd_length_4
	note A#4
	snd_length_8
	note B_4
	note G_4
	snd_length_4
	note D_4
	note E_4
	note D_4
	snd_length_8
	note G_4
	note G_4
	snd_length_4
	note G_4
	note G_4
	snd_length_8
	note G_4
	snd_length_4
	note A_4
	snd_length_8
	note B_4
	snd_length_off
	note G_4, 12
	note E_4, 4
	note D_4, 4
	snd_ret

Song05_Ch2:
	snd_duty_env_len $88, $57, $00
	snd_vibrato 1, 2, 2
	rest 3
	snd_length_4
	note D_4
	note E_4
	note D_4
	snd_length_off

Song05_6CBB:
	snd_call_2 Song05_6C88
	note E_4, 1
	snd_duty_env_len $88, $A2, $00
	note E_3, 8
	note E_3, 12
	rest 3
	snd_duty_env_len $88, $57, $00
	note F#4, 4
	note G_4, 4
	note F#4, 1
	snd_duty_env_len $88, $A2, $00
	note F#3, 8
	note F#3, 12
	snd_duty_env_len $88, $57, $00
	rest 3
	note B_3, 5
	snd_call 4, Song05_6D32
	snd_call_2 Song05_6D0D
	snd_duty_env_len $40, $87, $00
	note E_4, 20
	snd_duty_env_len $40, $82, $00
	snd_length_4
	note E_4
	note F#4
	note G_4
	note D_4
	note F#3
	note F#3
	note F#3
	note F#3
	snd_length_off
	snd_duty_env_len $88, $57, $00
	rest 3
	snd_length_4
	note D_4
	note E_4
	note D_4
	snd_length_off
	snd_jump Song05_6CBB

Song05_6D0D:
	snd_duty_env_len $C0, $43, $00
	snd_vol_8
	snd_length_8
	rest
	note B_4
	snd_length_4
	note B_4
	note A_4
	snd_length_off
	note G_4, 8
	note B_4, 4
	note C_5, 28
	snd_length_8
	rest
	note B_4
	snd_length_4
	note B_4
	note A_4
	snd_length_8
	note G_4
	snd_length_4
	note A_4
	snd_length_8
	note B_4
	note A_4
	snd_length_off
	note G_4, 4
	note F#4, 8
	snd_ret

Song05_6D32:
	snd_duty_env_len $00, $43, $00
	snd_length_4
	snd_vol_4
	note D_4
	snd_vol_8
	note D_4
	note D_4
	snd_vol_4
	note D_4
	snd_vol_8
	note D_4
	snd_vol_4
	note D_4
	snd_vol_8
	note D_4
	snd_vol_4
	note D_4
	note D_4
	snd_vol_8
	note D_4
	note D_4
	snd_vol_4
	note D_4
	snd_vol_8
	note D_4
	snd_vol_4
	note D_4
	snd_vol_8
	note D_4
	snd_vol_4
	note D_4
	snd_length_off
	snd_ret

Song05_Ch3:
	snd_transpose_add 12
	snd_duty_env_len $F0, $88, $48
	snd_vibrato_trill
	snd_wave 2
	snd_vol_2
	rest 12

Song05_6D62:
	snd_length_4
	snd_call_2 Song05_6DAD
	note C_3
	note C_2
	rest
	note C_2
	rest
	note C_2
	note G_2
	note A_2
	note D_3
	note D_2
	rest
	note D_2
	rest
	note D_2
	note A_2
	note B_2
	snd_call 4, Song05_6D8C
	note C_2
	note C_2
	note G_2
	note A_2
	note C_2
	note C_2
	note D_2
	note E_2
	note F#2
	snd_call_1 Song05_7704
	snd_length_off
	rest 12
	snd_jump Song05_6D62

Song05_6D8C:
	note G_2
	note G_2
	note D_3
	note E_3
	note G_2
	note G_2
	note D_3
	note E_3
	note G_2
	note G_2
	note D_3
	note E_3
	note G_2
	note G_2
	note D_3
	note E_3
	note E_2
	note E_2
	note B_2
	note D_3
	note E_2
	note E_2
	note B_2
	note D_3
	note C_2
	note C_2
	note G_2
	note A_2
	note D_2
	note D_2
	note A_2
	note B_2
	snd_ret

Song05_6DAD:
	note G_2
	note G_2
	note D_3
	note E_3
	note G_2
	note G_2
	note D_3
	note E_3
	note G_2
	note G_2
	note D_3
	note E_3
	note G_2
	note G_2
	note D_3
	note E_3
	note E_2
	note E_2
	note B_2
	note D_3
	note E_2
	note E_2
	note B_2
	note D_3
	note E_2
	note E_2
	note B_2
	note D_3
	note E_2
	note E_2
	note B_2
	note D_3
	snd_ret

Song05_Ch4:
	snd_duty_env_len $C0, $41, $00
	rest 12

Song05_6DD4:
	snd_call 16, Song05_6E05
	snd_call_2 Song05_774B
	snd_call 8, Song05_6DFA
	snd_call 8, Song05_6E05
	snd_call 8, Song05_6DFA
	snd_call 10, Song05_6E05
	snd_vol 9
	note NOISE_5, 4
	note NOISE_13, 4
	note NOISE_13, 4
	note NOISE_13, 4
	note NOISE_13, 16
	snd_jump Song05_6DD4

Song05_6DFA:
	snd_length_4
	snd_vol 9
	note NOISE_13
	note NOISE_13
	snd_vol 6
	note NOISE_5
	note NOISE_5
	snd_length_off
	snd_ret

Song05_6E05:
	snd_length_4
	snd_vol 9
	note NOISE_14
	snd_vol_4
	note NOISE_3
	snd_vol 11
	note NOISE_9
	snd_vol_4
	note NOISE_3
	snd_length_off
	snd_ret

Song07_6E12:
	snd_duty_env_len $01, $76, $80
	snd_vibrato_trill
	snd_call_2 Song07_6EF0
	snd_duty_env_len $F1, $5C, $80
	snd_length_8
	note C#4
	snd_length_4
	note D_4
	note C#4
	snd_length_8
	note E_4
	snd_length_4
	note F#4
	note E_4
	snd_length_8
	note G_4
	snd_length_4
	note F#4
	snd_length_8
	note F#4
	snd_length_off
	note E_4, 12
	snd_duty_env_len $01, $73, $80
	note A_4, 6
	rest 2
	note G_4, 6
	rest 2
	note F#4, 6
	rest 2
	note E_4, 6
	rest 2
	snd_length_4
	note A_4
	note A_4
	note G_4
	snd_length_off
	note A_4, 20
	snd_duty_env_len $F1, $5C, $80
	snd_length_4
	note C#4
	note C#4
	note D_4
	note C#4
	snd_length_8
	note E_4
	snd_length_4
	note F#4
	note E_4
	snd_length_off
	note G_4, 8
	note F#4, 4
	note F#4, 8
	note E_4, 16
	snd_duty_env_len $01, $73, $80
	note A_4, 4
	note G_4, 6
	rest 2
	note F#4, 6
	rest 2
	note E_4, 6
	rest 2
	snd_length_4
	note A_4
	note A_4
	note G_4
	snd_length_off
	note A_4, 20
	snd_duty_env_len $F1, $64, $80
	snd_length_4
	note E_4
	note E_4
	note D_4
	note D_4
	snd_length_8
	note C_4
	note D_4
	snd_length_off
	note C_4, 4
	note D_4, 8
	note D_4, 16
	note E_4, 8
	snd_length_4
	note E_4
	note D_4
	note D_4
	snd_length_8
	note C_4
	note D_4
	note E_4
	snd_length_off
	note G_4, 4
	note G_4, 20

Song07_Ch1:
	snd_call_2 Song07_6EA4
	snd_jump Song07_6E12

Song07_6EA4:
	snd_duty_env_len $F1, $5C, $80
	snd_vibrato_trill
	snd_length_4
	note A_3
	note B_3
	snd_length_8
	note C_4
	note C_4
	note B_3
	note B_3
	snd_length_off
	note A_3, 4
	note A_3, 20
	snd_length_4
	note A_3
	note B_3
	snd_length_8
	note C_4
	note C_4
	note B_3
	note B_3
	snd_length_off
	note B_3, 4
	snd_duty_env_len $81, $3C, $80
	note E_5, 4
	note A_5, 8
	note E_5, 4
	note D_5, 8
	snd_length_4
	note E_5
	note C_5
	note B_3
	snd_length_off
	snd_duty_env_len $F1, $5C, $80
	snd_length_8
	note C_4
	note B_3
	note B_3
	snd_length_off
	note A_3, 4
	note A_3, 20
	snd_length_4
	note A_3
	note B_3
	note C_4
	snd_length_off
	note C_4, 20
	snd_length_4
	note E_4
	note D_4
	note C_4
	snd_length_off
	note E_4, 12
	note D_4, 8
	snd_ret

Song07_6EF0:
	note A_4, 6
	rest 2
	note G_4, 6
	rest 2
	note F#4, 6
	rest 2
	note E_4, 6
	rest 2
	snd_length_4
	note A_4
	note A_4
	note G_4
	snd_length_off
	note A_4, 24
	note A_4, 4
	note G_4, 6
	rest 2
	note F#4, 6
	rest 2
	note E_4, 6
	rest 2
	snd_length_4
	note A_4
	note A_4
	note G_4
	snd_length_off
	note F#4, 20
	snd_ret

Song07_6F1D:
	snd_duty_env_len $31, $76, $80
	snd_vibrato 1, 0, 2
	snd_call_2 Song07_701E
	snd_duty_env_len $F1, $37, $80
	rest 5
	note C#4, 8
	note D_4, 4
	note C#4, 4
	note E_4, 8
	note F#4, 4
	note E_4, 4
	note G_4, 8
	note F#4, 4
	note F#4, 8
	note E_4, 7
	snd_duty_env_len $01, $73, $80
	note E_4, 6
	rest 2
	snd_call_1 Song07_7712
	snd_duty_env_len $F1, $37, $80
	rest 5
	snd_length_4
	note C#4
	note C#4
	note D_4
	note C#4
	snd_length_off
	note E_4, 8
	note F#4, 4
	note E_4, 4
	note G_4, 8
	note F#4, 4
	note F#4, 8
	note E_4, 11
	snd_duty_env_len $01, $73, $80
	note E_4, 4
	snd_call_1 Song07_7712
	snd_duty_env_len $81, $40, $80
	snd_vibrato 1, 3, 2
	note E_5, 12
	note D_5, 20
	note E_5, 12
	note D_5, 20
	note A_5, 12
	note G_5, 20
	note A_5, 12
	note E_5, 20

Song07_Ch2:
	snd_duty_env_len $F1, $37, $80
	snd_vibrato 1, 0, 1
	rest 1
	snd_length_4
	note A_4
	note B_4
	snd_length_8
	note C_5
	note C_5
	note B_4
	note B_4
	snd_length_off
	note A_4, 4
	note A_4, 20
	snd_length_4
	note A_4
	note B_4
	snd_length_8
	note C_5
	note C_5
	note B_4
	note B_4
	note B_4
	snd_length_off
	snd_duty_env_len $81, $37, $80
	note E_5, 4
	note A_5, 8
	note E_5, 4
	note D_5, 8
	note E_5, 4
	note C_5, 4
	snd_duty_env_len $F1, $37, $80
	snd_length_8
	note C_5
	note B_4
	note B_4
	snd_length_off
	note A_4, 4
	note A_4, 20
	snd_length_4
	note A_4
	note B_4
	note C_5
	snd_length_off
	note C_5, 20
	snd_length_4
	note E_5
	note D_5
	note C_5
	snd_length_off
	note E_5, 12
	note D_5, 7
	snd_duty_env_len $F1, $37, $80
	snd_vibrato 1, 0, 1
	rest 6
	snd_call_1 Song07_7726
	note A_3, 4
	note A_3, 20
	snd_call_1 Song07_7726
	note B_3, 4
	snd_duty_env_len $81, $37, $80
	note E_5, 4
	note A_5, 8
	note E_5, 4
	note D_5, 8
	note E_5, 4
	note C_5, 4
	note B_3, 1
	snd_duty_env_len $81, $45, $80
	snd_length_8
	note C_4
	note B_3
	note B_3
	snd_length_off
	note A_3, 4
	note A_3, 20
	snd_length_4
	note A_3
	note B_3
	note C_4
	snd_length_off
	note C_4, 20
	snd_length_4
	note E_5
	note D_5
	note C_5
	snd_length_off
	note E_5, 12
	note D_5, 5
	snd_jump Song07_6F1D

Song07_701E:
	note E_4, 6
	rest 2
	note E_4, 6
	rest 2
	note D_4, 6
	rest 2
	note C#4, 6
	rest 2
	snd_length_4
	note E_4
	note E_4
	note D_4
	snd_length_off
	note E_4, 24
	note E_4, 4
	note E_4, 6
	rest 2
	note D_4, 6
	rest 2
	note C#4, 6
	rest 2
	snd_length_4
	note E_4
	note E_4
	note E_4
	snd_length_off
	note A_3, 20
	snd_ret

Song07_704B:
	snd_call_2 Song07_70B6
	snd_length_4
	snd_call_2 Song07_76EF
	snd_call_1 Song07_76D0
	note E_2
	note G_2
	note G#2
	snd_call_2 Song07_76EF
	snd_call_1 Song03_76CD
	snd_length_off
	snd_call_1 Song07_708F

Song07_Ch3:
	snd_transpose 12
	snd_duty_env_len $F0, $80, $40
	snd_vol_2
	snd_wave 2
	snd_vibrato_trill
	snd_length_4
	snd_call_1 Song07_76F8
	snd_call_1 Song03_76CD
	snd_call_1 Song07_76F8
	snd_call_1 Song03_76E6
	snd_call_1 Song03_7709
	snd_call_1 Song07_76F8
	snd_call_1 Song03_76CD
	snd_call_1 Song07_76F8
	snd_call_1 Song03_76E6
	snd_call_1 Song03_7709
	snd_length_off
	snd_jump Song07_704B

Song07_708F:
	snd_length_4
	note F_2
	note F_2
	snd_length_8
	note F_2
	snd_length_4
	note F_2
	note F_2
	note F_2
	rest
	note G_2
	note G_2
	snd_length_8
	note G_2
	snd_length_4
	note G_2
	note G_2
	note G_2
	rest
	note F_2
	note F_2
	snd_length_8
	note F_2
	snd_length_4
	note F_2
	note F_2
	note F_2
	rest
	note G_2
	note G_2
	snd_length_8
	note G_2
	snd_length_4
	note G_2
	note G_2
	note G_2
	rest
	snd_length_off
	snd_ret

Song07_70B6:
	snd_length_4
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note E_2
	note G_2
	note G#2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note C_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	snd_length_off
	snd_ret

Song07_70D9:
	snd_call_2 Song07_70F5
	snd_call 12, Song03_70EB

Song07_Ch4:
	snd_duty_env_len $41, $71, $40
	snd_call 16, Song03_70EB
	snd_jump Song07_70D9

Song03_70EB:
	snd_length_4
	note NOISE_14
	note $C0
	note NOISE_5
	note $C0
	note NOISE_14
	note NOISE_14
	note NOISE_5
	note $C0
	snd_ret

Song07_70F5:
	snd_length_8
	note NOISE_7
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_7
	note NOISE_1
	note NOISE_2
	note NOISE_7
	note NOISE_2
	note NOISE_1
	note NOISE_7
	snd_length_8
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_length_4
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_7
	note NOISE_1
	note NOISE_2
	note NOISE_3
	note NOISE_2
	snd_ret

Song06_Ch1:
	snd_duty_env_len $D1, $53, $80
	snd_vibrato_trill
	snd_call_1 Song06_7187
	snd_tempo_add -33
	snd_duty_env_len $F1, $5C, $80
	note A_4, 16

Song06_7123:
	snd_duty_env_len $F1, $3C, $80
	snd_vibrato_trill
	note D_5, 16
	note C#5, 4
	note D_5, 4
	note E_5, 8
	note B_4, 16
	note A_4, 16
	note G_4, 16
	note F#4, 4
	note G_4, 4
	note A_4, 8
	note E_4, 32
	note F#4, 16
	note G#4, 4
	note A_4, 8
	note B_4, 4
	note E_4, 16
	note A_4, 16
	note D_5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 4
	note A_4, 32
	note D_5, 16
	note C#5, 4
	note D_5, 4
	note E_5, 8
	note B_4, 16
	note A_4, 16
	note G_4, 16
	note F#4, 4
	note G_4, 4
	note A_4, 8
	note E_4, 32
	note F#4, 16
	note G#4, 4
	note A_4, 8
	note B_4, 4
	note E_5, 16
	note A_4, 16
	note D_5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 4
	note A_4, 32
	snd_jump Song06_7123

Song06_7187:
	note D_3, 3
	snd_length 6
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
	snd_length_off
	note C#4, 7
	note D_4, 8
	note D#4, 9
	note E_4, 10
	snd_ret

Song06_Ch2:
	snd_duty_env_len $01, $53, $80
	snd_vibrato 1, 0, 1
	snd_transpose_add 12
	snd_call_1 Song06_7187
	snd_transpose_add -12
	snd_duty_env_len $01, $5C, $80
	note C#4, 16

Song06_71B4:
	snd_duty_env_len $F1, $30, $80
	snd_vibrato 1, 3, 2
	rest 5
	note D_5, 16
	note C#5, 4
	note D_5, 4
	note E_5, 8
	note B_4, 16
	note A_4, 16
	note G_4, 16
	note F#4, 4
	note G_4, 4
	note A_4, 8
	note E_4, 32
	note F#4, 16
	note G#4, 4
	note A_4, 8
	note B_4, 4
	note E_4, 16
	note A_4, 16
	note D_5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 4
	note A_4, 32
	note D_5, 16
	note C#5, 4
	note D_5, 4
	note E_5, 8
	note B_4, 16
	note A_4, 16
	note G_4, 16
	note F#4, 4
	note G_4, 4
	note A_4, 8
	note E_4, 32
	note F#4, 16
	note G#4, 4
	note A_4, 8
	note B_4, 4
	note E_5, 16
	note A_4, 16
	note D_5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 4
	note A_4, 27
	snd_jump Song06_71B4

Song06_Ch3:
	snd_transpose_add 12
	snd_duty_env_len $F0, $80, $40
	snd_vol_2
	snd_wave 2
	snd_vibrato_trill
	snd_call_1 Song06_7187
	snd_duty_env_len $80, $40, $00
	snd_vol_2
	note A_2, 16

Song06_7231:
	snd_duty_env_len $C0, $80, $40
	snd_vol_2
	snd_length_8
	note D_2
	note D_2
	note E_2
	note E_2
	note F#2
	note B_2
	note F#2
	note A_2
	note G_2
	note G_2
	note D_2
	note D_2
	note E_2
	note E_2
	note A_2
	note A_2
	note D_2
	note D_2
	note E_2
	note E_2
	note C#2
	note C#2
	note F#2
	note F#2
	note B_2
	note B_2
	note E_2
	note E_2
	snd_tempo_add -7
	note A_2
	note A_2
	note G_2
	note G_2
	snd_tempo_add 7
	snd_length_off
	snd_jump Song06_7231

Song06_Ch4:
	snd_duty_env_len $40, $71, $40
	note NOISE_1, 3
	snd_length 6
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_5
	note NOISE_5
	snd_length_off
	note NOISE_5, 7
	note NOISE_5, 8
	note NOISE_7, 9
	note NOISE_7, 10
	snd_duty_env_len $F1, $1C, $80
	note NOISE_5, 16
	snd_duty_env_len $40, $71, $40

Song06_7284:
	snd_length_8
	note NOISE_5
	note NOISE_4
	note NOISE_5
	note NOISE_3
	snd_length_off
	snd_jump Song06_7284

Song08_Ch1:
	snd_call_2 Song08_7366
	snd_call_2 Song08_7331
	snd_call_1 Song08_729F
	snd_call_2 Song08_7331
	snd_call_1 Song08_729F
	snd_jump Song08_Ch1

Song08_729F:
	snd_duty_env_len $01, $71, $80
	note G_3, 4
	note C_4, 12
	note A#3, 8
	snd_length 4
	note F_3
	note F#3
	note G_3
	snd_length_off
	note C_4, 12
	note A#3, 8
	note G_3, 4
	note F#3, 4
	snd_duty_env_len $01, $67, $80
	snd_vibrato 255, 2, 1
	snd_length_8
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	snd_length_off
	snd_vibrato_trill
	note D_4, 2
	note B_3, 2
	note A_3, 4
	note B_3, 8
	snd_duty_env_len $01, $71, $80
	note G_3, 4
	note C_4, 12
	note A#3, 8
	snd_length_4
	note F_3
	note F#3
	note G_3
	snd_length_off
	note C_4, 12
	note A#3, 8
	note G_3, 4
	note F#3, 4
	snd_duty_env_len $01, $63, $80
	note E_5, 8
	snd_length_4
	note D_5
	note B_4
	note D_5
	note B_4
	snd_length_off
	note A_4, 12
	snd_length_4
	note B_4
	note A_4
	note G_4
	note A_4
	note G_4
	note E_4
	note D_4
	snd_length_off
	snd_duty_env_len $01, $71, $80
	note G_3, 4
	note C_4, 12
	note A#3, 8
	snd_length_4
	note F_3
	note F#3
	note G_3
	snd_length_off
	note C_4, 12
	note A#3, 8
	note G_3, 4
	note F#3, 4
	snd_duty_env_len $01, $63, $80
	note D_5, 8
	snd_length_4
	note C_5
	note A_4
	note C_5
	note A_4
	note G_4
	note A_4
	snd_length_8
	note D_5
	snd_length_4
	note C_5
	note A_4
	snd_length_off
	snd_duty_env_len $01, $73, $80
	note D#3, 8
	note D#3, 8
	snd_ret

Song08_7331:
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note G_3, 8
	note A_3, 8
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note A_3, 8
	note G_3, 8
	snd_ret

Song08_7366:
	snd_duty_env_len $01, $77, $80
	snd_vibrato 1, 0, 1
	note E_3, 4
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note G_3, 12
	note A_3, 8
	note G_3, 8
	note E_3, 4
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	note B_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note A_3, 12
	note G_3, 8
	note G_3, 8
	snd_ret

Song08_Ch2:
	snd_call_2 Song08_747D
	snd_call_2 Song08_7448
	snd_call_1 Song08_73B5
	snd_call_2 Song08_7448
	snd_call_1 Song08_73B5
	snd_jump Song08_Ch2

Song08_73B5:
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	rest 6
	snd_duty_env_len $01, $37, $80
	snd_vibrato 255, 2, 1
	snd_length_8
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	note E_4
	snd_length_off
	snd_vibrato_trill
	note D_4, 2
	note B_3, 2
	note A_3, 4
	note B_3, 2
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	rest 6
	snd_duty_env_len $01, $37, $80
	note E_5, 8
	snd_length_4
	note D_5
	note B_4
	note D_5
	note B_4
	snd_length_off
	note A_4, 12
	snd_length_4
	note B_4
	note A_4
	note G_4
	note A_4
	note G_4
	snd_length_off
	note E_4, 2
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	rest 6
	snd_duty_env_len $01, $37, $80
	note D_5, 8
	snd_length_4
	note C_5
	note A_4
	note C_5
	note A_4
	note G_4
	note A_4
	snd_length_off
	note D_5, 8
	note C_5, 2
	snd_duty_env_len $01, $73, $80
	note A#2, 8
	note A#2, 8
	snd_ret

Song08_7448:
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note D_3, 8
	note E_3, 8
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note E_3, 8
	note D_3, 8
	snd_ret

Song08_747D:
	snd_duty_env_len $01, $77, $80
	snd_vibrato 1, 0, 1
	note B_2, 4
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note D_3, 12
	note E_3, 8
	note D_3, 8
	note B_2, 4
	snd_duty_env_len $00, $71, $80
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $01, $77, $80
	note E_3, 12
	note D_3, 8
	note D_3, 8
	snd_ret

Song08_Ch3:
	snd_transpose_add 12

Song08_74BC:
	snd_duty_env_len $80, $40, $00
	snd_vol_4
	snd_wave 2
	snd_vibrato_trill
	snd_call_2 Song08_755E
	snd_call_2 Song08_7525
	snd_call_2 Song08_750B
	snd_call_1 Song08_74DC
	snd_call_2 Song08_7525
	snd_call_2 Song08_750B
	snd_call_1 Song08_74DC
	snd_jump Song08_74BC

Song08_74DC:
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_length_4
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	snd_length_off
	snd_duty_env_len $80, $40, $00
	snd_vol_4
	note D#2, 6
	rest 2
	note D#2, 8
	snd_ret

Song08_750B:
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_length_4
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	note C_2
	snd_length_off
	note E_2, 64
	snd_ret

Song08_7525:
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $80, $40, $00
	snd_vol_4
	note G_2, 8
	note A_2, 8
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_length_4
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_length_off
	snd_duty_env_len $80, $40, $00
	snd_vol_4
	note A_2, 8
	note G_2, 8
	snd_ret

Song08_755E:
	note E_2, 4
	rest 32
	note G_2, 12
	note A_2, 8
	note G_2, 8
	note E_2, 4
	rest 32
	note A_2, 12
	note G_2, 8
	note G_2, 8
	snd_ret

Song08_Ch4:
	snd_duty_env_len $40, $71, $80

Song08_7577:
	snd_call 4, Song08_75C5
	snd_call 4, Song08_75B3
	snd_call 4, Song08_75AC
	note NOISE_9, 64
	snd_call 4, Song08_75AC
	note NOISE_9, 64
	snd_call 4, Song08_75AC
	snd_call_1 Song08_75B3
	snd_call 4, Song08_75B3
	snd_call 4, Song08_75AC
	note NOISE_9, 64
	snd_call 4, Song08_75AC
	note NOISE_9, 64
	snd_call 4, Song08_75AC
	snd_call_1 Song08_75B3
	snd_jump Song08_7577

Song08_75AC:
	snd_length_4
	note NOISE_14
	note NOISE_14
	note NOISE_9
	note NOISE_1
	snd_length_off
	snd_ret

Song08_75B3:
	snd_length_4
	note NOISE_14
	note NOISE_14
	note NOISE_9
	note NOISE_14
	note NOISE_14
	note NOISE_14
	note NOISE_9
	note NOISE_1
	note NOISE_3
	note NOISE_14
	note NOISE_9
	note NOISE_1
	snd_length_8
	note NOISE_12
	note NOISE_12
	snd_length_off
	snd_ret

Song08_75C5:
	note NOISE_9, 36
	note NOISE_9, 12
	note NOISE_9, 8
	note NOISE_9, 8
	snd_ret

Song02_75CE:
	snd_duty_env_len $80, $85, $80
	note C#5, 2
	note C_5, 2
	note C#5, 4
	note C_5, 4
	note C#5, 4
	note E_5, 8
	snd_duty_env_len $00, $82, $80
	snd_ret

Song02_75E3:
	note A_3, 4
	note G_3, 4
	rest 3
	snd_jump Song02_75F5

Song02_75EC:
	snd_duty_env_len $00, $82, $40
	snd_vibrato_trill
	note A_3, 4
	rest 3

Song02_75F5:
	snd_duty_env_len $80, $47, $40
	note C#5, 2
	note C_5, 2
	note C#5, 4
	note C_5, 4
	note C#5, 4
	note E_5, 5
	snd_duty_env_len $00, $82, $40
	snd_ret

Song02_760A:
	note G_3, 4
	note F#3, 4
	snd_duty_env_len $80, $85, $80
	note C#5, 2
	note C_5, 2
	note C#5, 4
	note C_5, 4
	note C#5, 4
	note E_5, 12
	note E_5, 4
	note D_5, 8
	note C#5, 8
	note B_4, 12
	snd_ret

Song02_7627:
	note G_3, 4
	note F#3, 4
	rest 3
	snd_duty_env_len $80, $47, $40
	note C#5, 2
	note C_5, 2
	note C#5, 4
	note C_5, 4
	note C#5, 4
	note E_5, 12
	note E_5, 4
	note D_5, 8
	note C#5, 8
	note B_4, 9
	snd_ret

Song02_7646:
	note A_2, 28
	note A_2, 4
	note G_2, 28
	note G_2, 4
	note F#2, 32
	note E_2, 4
	note E_2, 8
	note E_2, 8
	note E_2, 12
	snd_ret

Song02_7659:
	note NOISE_7, 28
	note NOISE_7, 4
	note NOISE_7, 28
	note NOISE_7, 4
	note NOISE_7, 24
	note NOISE_7, 8
	note NOISE_7, 4
	note NOISE_7, 8
	note NOISE_7, 8
	note NOISE_7, 4
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_7, 4
	snd_ret

Song04_7674:
	snd_vibrato_trill
	snd_length_4
	note D_3
	note E_3
	note C_3
	note C#3
	note D_3
	note E_3
	note C_3
	note C#3
	snd_length_off
	note D_3, 2
	note C_3, 2
	note B_2, 4
	note C_3, 2
	note B_2, 2
	snd_length_4
	note A_2
	note B_2
	note A_2
	note G_2
	note E_2
	snd_ret

Song03_7690:
	snd_duty_env_len $F1, $4C, $80
	note E_4, 16
	note D_4, 8
	note G_4, 4
	note E_4, 28
	snd_duty_env_len $81, $64, $80

Song03_76A0:
	snd_length_4
	note A_5
	note B_5
	note C_6
	note F_5
	note B_5
	note C_5
	note A_5
	note C_5
	note G_5
	note A_5
	note C_6
	snd_ret

Song03_76AD:
	note G_5
	snd_length_off
	note E_5, 8
	snd_duty_env_len $F1, $73, $80
	note E_4, 4
	note D_4, 4
	note C_4, 4
	note D_4, 12
	snd_ret

Song03_76BE:
	note E_4, 16
	note D_4, 8
	note G_4, 4
	note E_4, 28
	snd_duty_env_len $81, $20, $80
	snd_jump Song03_76A0

Song03_76CD:
	note A_2
	note A_2
	note A_2

Song07_76D0:
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	snd_ret

Song03_76DE:
	note C_2
	note C_3
	note C_3
	note C_3
	snd_ret

Song03_76E3:
	note F_2
	note F_2
	note F_2

Song03_76E6:
	note F_2
	note F_2

Song03_76E8:
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	snd_ret

Song07_76EF:
	note A_2
	note A_2
	note A_2
	rest
	note G_2
	note G_2
	note G_2
	rest
	snd_ret

Song07_76F8:
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2
	note D_2

Song05_7704:
	note D_2
	note D_2
	note D_2
	note D_2
	snd_ret

Song03_7709:
	note G_2
	note G_2
	note G_2

Song03_770C:
	note G_2

Song03_770D:
	note G_2
	note G_2
	note G_2
	note G_2
	snd_ret

Song07_7712:
	note E_4, 6
	rest 2
	note D_4, 6
	rest 2
	note C#4, 6
	rest 2
	snd_length_4
	note E_4
	note E_4
	note D_4
	snd_length_off
	note E_4, 20
	snd_ret

Song07_7726:
	snd_length_4
	note A_3
	note B_3
	snd_length_8
	note C_4
	note C_4
	note B_3
	note B_3
	snd_length_off
	snd_ret

Song01_7730:
	note F_3, 14
	note G#3, 11
	note G_3, 7
	note G_3, 3
	snd_ret

Song02_7739:
	note G_3
	note G_3
	note G_3
	note A_3
	note A_3
	note A_3
	note A_3
	note A_3
	snd_ret

Song02_7742:
	note C_3
	note C_3
	note C_3
	note D_3
	note D_3
	note D_3
	note D_3
	note D_3
	snd_ret

Song05_774B:
	snd_vol 9
	note NOISE_9, 4
	note NOISE_13, 8
	note NOISE_13, 4
	snd_jump Song05_6E05

Song01_Ch1:
	snd_duty_env_len $81, $93, $80
	snd_vibrato_trill
	note A#5, 12
	snd_duty_env_len $80, $2F, $80
	note F_5, 42
	note G#5, 3
	rest 1
	note G#5, 3
	rest 1
	snd_duty_env_len $40, $73, $80
	note A#2, 14
	note F_3, 14
	note G#3, 11
	note G_3, 7
	note G_3, 3
	note F_3, 7
	snd_call 7, Song01_77A6
	snd_length 7
	note D#3
	note D#3
	note D#3
	note D#3
	note D#3
	note D#3
	note D#3
	note D#3
	note C_3
	note C_3
	note C_3
	note C_3
	note C_3
	note C_3
	note C_3
	note C_3
	snd_length_off
	note A#2, 14
	snd_call_1 Song01_7730
	note F_3, 7
	rest 7
	note A#2, 7
	snd_call_1 Song01_7730
	note F_3, 14
	snd_vol_3
	note F_4, 14

Song00_Ch1:
	snd_end

Song01_77A6:
	rest 7
	note A#2, 7
	note F_3, 14
	note G#3, 11
	note G_3, 7
	note G_3, 3
	note F_3, 7
	snd_ret

Song01_Ch2:
	snd_duty_env_len $81, $93, $80
	snd_vibrato_trill
	note A#2, 12
	snd_duty_env_len $80, $2F, $80
	note C_4, 42
	note C_5, 3
	rest 1
	note C_5, 3
	rest 1
	snd_duty_env_len $81, $81, $80
	snd_call 8, Song01_77F1
	snd_duty_env_len $81, $50, $80
	note D#5, 56
	note C_5, 56
	note A#5, 7
	snd_duty_env_len $81, $81, $80
	snd_call_1 Song01_77F1
	snd_duty_env_len $81, $84, $80
	snd_length 14
	note A#4
	note A#4
	note A#4
	note A#4
	snd_vol_3
	note A#4
	snd_length_off
	snd_end

Song01_77F1:
	snd_length 7
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	snd_length_off
	snd_ret

Song01_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_wave 2
	snd_vibrato_trill
	note F_5, 12
	snd_duty_env_len $80, $40, $00
	snd_vol_4
	note D#5, 42
	note D#6, 3
	rest 1
	note D#6, 3
	rest 1
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	note A#3, 15
	note F_4, 14
	note G#4, 11
	note G_4, 7
	note G_4, 3
	note F_4, 6
	snd_call 7, Song01_7854
	snd_duty_env_len $80, $40, $00
	snd_vol_4
	note G_5, 56
	note D#5, 56
	note D_6, 6
	rest 1
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	rest 7
	note F_4, 15
	note G#4, 11
	note G_4, 7
	note G_4, 3
	note F_4, 6
	rest 7
	note F_5, 14
	note F_5, 14
	note F_5, 14
	note F_5, 14
	snd_end

Song01_7854:
	rest 7
	note A#3, 7
	note F_4, 14
	note G#4, 11
	note G_4, 7
	note G_4, 3
	note F_4, 7
	snd_ret

Song01_Ch4:
	snd_duty_env_len $80, $2F, $80
	note $FF, 54
	snd_duty_env_len $05, $61, $40
	note NOISE_7, 1
	rest 3
	note NOISE_7, 1
	note $C0, 3
	snd_call 24, Song01_787A
	snd_end

Song01_787A:
	snd_length 7
	note NOISE_4
	note NOISE_2
	note NOISE_5
	note NOISE_1
	snd_length_off
	snd_ret

Song02_Ch1:
	snd_duty_env_len $00, $82, $80
	snd_vibrato_trill
	note A_3, 4
	snd_call_1 Song02_75CE
	note A_3, 4
	note G_3, 4
	snd_call_1 Song02_75CE
	snd_call_1 Song02_760A
	snd_duty_env_len $00, $82, $80
	note A_3, 4
	snd_call_1 Song02_75CE
	note A_3, 4
	note G_3, 4
	snd_call_1 Song02_75CE
	snd_call_1 Song02_760A
	note E_4, 8
	note G_4, 4
	note F#4, 20
	note G_4, 8
	note B_4, 4
	note A_4, 20
	note C_5, 8
	note E_5, 4
	note D_5, 20
	note E_5, 8
	note G_5, 4
	note F#5, 12
	note D_5, 8
	snd_duty_env_len $01, $3F, $80
	note E_5, 32
	snd_duty_env_len $00, $F2, $80
	note E_5, 4
	snd_end

Song02_Ch2:
	snd_call_1 Song02_75EC
	snd_call_1 Song02_75E3
	snd_call_1 Song02_7627
	snd_call_1 Song02_75EC
	snd_call_1 Song02_75E3
	snd_call_1 Song02_7627
	snd_duty_env_len $00, $82, $40
	snd_length_4
	snd_call 4, Song02_7739
	snd_length_off
	snd_duty_env_len $01, $3F, $80
	note G#4, 32
	snd_duty_env_len $00, $F2, $40
	note G#4, 4
	snd_end

Song02_Ch3:
	snd_duty_env_len $C0, $80, $40
	snd_wave 2
	snd_vol_2
	snd_vibrato_trill
	snd_call_2 Song02_7646
	snd_length_4
	snd_call 4, Song02_7742
	note E_3
	note E_3
	note E_3
	note E_3
	note E_3
	note E_3
	note E_3
	note E_3
	note E_3
	snd_length_off
	snd_end

Song02_Ch4:
	snd_duty_env_len $01, $91, $80
	snd_call_2 Song02_7659
	snd_call 8, Song02_792B
	snd_length_4
	note NOISE_1
	note NOISE_1
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_4
	note NOISE_4
	note NOISE_7
	snd_length_off
	snd_end

Song02_792B:
	snd_length_4
	note NOISE_14
	rest
	note NOISE_9
	rest
	snd_length_off
	snd_ret

Song04_Ch1:
	snd_duty_env_len $01, $74, $80
	snd_vibrato_trill
	snd_length_4
	note D_4
	note E_4
	note C_4
	note C#4
	note D_4
	note E_4
	note C_4
	note C#4
	snd_length_off
	note D_4, 2
	note C_4, 2
	note B_3, 4
	note C_4, 2
	note B_3, 2
	snd_length_4
	note A_3
	note B_3
	note A_3
	note G_3
	note E_3
	note A_4
	snd_length_off
	snd_end

Song04_Ch2:
	snd_duty_env_len $01, $74, $80
	snd_call_1 Song04_7674
	note C_4
	snd_length_off
	snd_end

Song04_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_wave 2
	snd_call_1 Song04_7674
	note A_2
	snd_length_off
	snd_end

Song04_Ch4:
	snd_duty_env_len $05, $61, $40
	snd_length_4
	note NOISE_14
	note NOISE_14
	note NOISE_3
	note NOISE_3
	note NOISE_14
	note NOISE_14
	note NOISE_3
	note NOISE_3
	snd_length_off
	note NOISE_14, 2
	note NOISE_5, 2
	note NOISE_7, 4
	note NOISE_14, 2
	note NOISE_5, 2
	snd_length_4
	note NOISE_7
	note NOISE_14
	note NOISE_7
	note NOISE_5
	note NOISE_5
	note NOISE_7
	snd_length_off
	snd_end

Song03_Ch1:
	snd_duty_env_len $01, $73, $80
	snd_vibrato_trill
	snd_length_4
	note D_4
	note E_4
	note C_4
	note D_4
	snd_length_off

Song03_7997:
	snd_call_2 Song03_7A38
	snd_call_2 Song03_7A08
	snd_duty_env_len $F1, $73, $80
	snd_length_4
	note A_3
	note A_3
	snd_length_8
	note A_3
	snd_length_4
	note C_4
	note A_3
	note G_3
	snd_length_off
	note A_3, 8
	snd_duty_env_len $81, $64, $80
	snd_length_4
	note C_5
	note E_5
	note A_5
	note B_4
	snd_call_1 Song03_76AD
	note C_4, 4
	note D_4, 4
	snd_length_8
	note E_4
	note D_4
	note C_4
	note B_3
	note A_3
	note A_3
	snd_length_4
	note C_4
	note A_3
	note G_3
	snd_length_off
	note A_3, 8
	snd_duty_env_len $81, $64, $80
	snd_length_4
	note A_5
	note G_5
	note E_5
	note D_5
	snd_call_1 Song03_76AD
	snd_duty_env_len $01, $73, $80
	note C_4, 2
	note B_3, 2
	snd_length_4
	note G_3
	rest
	note G_4
	rest
	note G_4
	rest
	snd_length_off
	note A_4, 12
	snd_call_1 Song03_7690
	note D_5
	note B_5
	note D_5
	note A_5
	note D_5
	snd_length_off
	note G_5, 8
	snd_call_1 Song03_7690
	note C_6
	note B_5
	rest
	snd_length_off
	snd_duty_env_len $01, $73, $80
	snd_length_4
	note D_4
	note E_4
	note C_4
	note D_4
	snd_length_off
	snd_jump Song03_7997

Song03_7A08:
	snd_vol 5
	note E_4, 8
	snd_vol_7
	note A_2, 4
	rest 12
	note A_2, 4
	rest 12
	note A_2, 4
	rest 12
	note A_2, 4
	rest 4
	snd_vol 5
	note G_4, 8
	snd_vol_7
	note A_2, 4
	rest 12
	note A_2, 4
	rest 4
	snd_vol 5
	note D_4, 8
	snd_vol_7
	note A_2, 4
	rest 12
	note A_2, 4
	rest 4
	snd_ret

Song03_7A38:
	note A_4, 4
	rest 6
	note F_5, 1
	note G_5, 1
	snd_length_4
	note A_5
	rest
	note G_4
	rest
	snd_length_off
	note G_4, 8
	note A_4, 12
	snd_length_4
	note D_4
	note E_4
	note C_4
	note D_4
	note A_4
	snd_length_off
	rest 8
	snd_length_4
	note A_5
	rest
	note G_4
	rest
	snd_length_off
	note G_4, 8
	note F_4, 4
	rest 4
	note F_4, 8
	note E_4, 4
	rest 8
	snd_ret

Song03_Ch2:
	snd_duty_env_len $01, $73, $80
	snd_vibrato_trill
	snd_length_4
	note D_3
	note E_3
	note C_3
	note D_3
	snd_length_off

Song03_7A71:
	snd_call_2 Song03_7B40
	snd_call_2 Song03_7B0A
	snd_duty_env_len $F1, $20, $80
	snd_vibrato 1, 0, 2
	rest 5
	snd_length_4
	note A_3
	note A_3
	snd_length_8
	note A_3
	snd_length_4
	note C_4
	note A_3
	note G_3
	snd_length_off
	note A_3, 8
	snd_duty_env_len $81, $20, $80
	snd_length_4
	note C_5
	note E_5
	note A_5
	note B_4
	note G_5
	snd_length_off
	note E_5, 8
	snd_duty_env_len $F1, $20, $80
	note E_4, 4
	note D_4, 4
	note C_4, 4
	note D_4, 12
	snd_length_4
	note C_4
	note D_4
	snd_length_8
	note E_4
	note D_4
	note C_4
	note B_3
	note A_3
	note A_3
	snd_length_4
	note C_4
	note A_3
	note G_3
	snd_length_off
	note A_3, 8
	snd_duty_env_len $81, $20, $80
	snd_length_4
	note A_5
	note G_5
	note E_5
	note D_5
	note G_5
	snd_length_off
	note E_5, 8
	snd_duty_env_len $F1, $73, $80
	snd_length_4
	note E_4
	note D_4
	note C_4
	snd_length_off
	note D_4, 7
	snd_duty_env_len $01, $73, $80
	note C_3, 2
	note B_2, 2
	snd_length_4
	note G_2
	rest
	note D_4
	rest
	note D_4
	rest
	snd_length_off
	note E_4, 12
	rest 5
	snd_duty_env_len $F1, $30, $80
	snd_call_1 Song03_76BE
	note D_5, 176
	note D_5, 174
	note D_5, 11
	note G_5, 8
	snd_duty_env_len $F1, $20, $80
	snd_call_1 Song03_76BE
	note C_6, 11
	note B_5, 3
	snd_duty_env_len $01, $73, $80
	snd_length_4
	note D_3
	note E_3
	note C_3
	note D_3
	snd_length_off
	snd_jump Song03_7A71

Song03_7B0A:
	snd_vol 5
	note C_4, 8
	snd_vol_3
	rest 3
	note A_2, 4
	rest 12
	note A_2, 4
	rest 12
	note A_2, 4
	rest 12
	note A_2, 4
	rest 1
	snd_vol 5
	note D_4, 8
	snd_vol_3
	rest 3
	note A_2, 4
	rest 12
	note A_2, 4
	rest 1
	snd_vol 5
	note B_3, 8
	snd_vol_3
	rest 3
	note A_2, 4
	rest 12
	note A_2, 4
	rest 1
	snd_ret

Song03_7B40:
	note E_4, 4
	rest 7
	note F_5, 1
	snd_length_4
	note C_5
	rest
	note D_4
	rest
	snd_length_off
	note D_4, 8
	note E_4, 12
	snd_length_4
	note D_3
	note E_3
	note C_3
	note D_3
	note E_4
	snd_length_off
	rest 8
	snd_length_4
	note C_5
	rest
	note D_4
	rest
	snd_length_off
	note C_4, 8
	note C_4, 4
	rest 4
	note B_3, 8
	note B_3, 4
	rest 8
	snd_ret

Song03_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_vol_4
	snd_wave 2
	snd_vibrato_trill
	snd_length_4
	note D_3
	note D_3
	note C_3
	note B_2

Song03_7B79:
	snd_length_4
	snd_call_1 Song03_76CD
	snd_call_1 Song03_76E3
	snd_call_1 Song03_770C
	snd_call_1 Song03_76CD
	snd_call_1 Song03_76E3
	snd_call_1 Song03_770C
	snd_length_off
	snd_call_2 Song03_7BCE
	snd_length_4
	snd_call_1 Song03_76CD
	snd_call_1 Song03_76E6
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	note E_2
	snd_call_1 Song03_76CD
	snd_call_1 Song03_76E8
	snd_length_off
	note C_3, 2
	note B_2, 2
	snd_length_8
	note G_2
	note E_2
	note E_2
	snd_length_4
	note G_2
	note G_2
	note G_2
	snd_call 4, Song03_76DE
	snd_call_1 Song03_76E6
	snd_call_1 Song03_7709
	snd_call 4, Song03_76DE
	snd_call_1 Song03_76E6
	snd_call_1 Song03_770D
	note D_3
	note E_3
	note C_3
	note D_3
	snd_length_off
	snd_jump Song03_7B79

Song03_7BCE:
	note A_2, 4
	note A_2, 4
	snd_length 16
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	note A_2
	snd_length_off
	note A_2, 8
	snd_ret

Song03_Ch4:
	snd_duty_env_len $05, $61, $40
	snd_call_1 Song03_7C08

Song03_7BE6:
	snd_call 8, Song03_70EB
	snd_call 16, Song03_7C2E
	snd_call 6, Song03_70EB
	snd_call_1 Song03_7C0F
	snd_call 7, Song03_70EB
	snd_length_off
	snd_call_1 Song03_7C00
	snd_jump Song03_7BE6

Song03_7C00:
	note NOISE_6, 4
	note NOISE_6, 4
	note NOISE_7, 1
	note NOISE_5, 7

Song03_7C08:
	snd_length_4
	note NOISE_14
	note NOISE_14
	note NOISE_7
	note NOISE_7
	snd_length_off
	snd_ret

Song03_7C0F:
	snd_length_4
	note NOISE_14
	note NOISE_2
	note NOISE_7
	note NOISE_2
	note NOISE_14
	note NOISE_14
	snd_length_off
	note NOISE_7, 2
	note NOISE_7, 2
	note NOISE_7, 8
	note NOISE_7, 1
	note NOISE_6, 7
	note NOISE_7, 1
	note NOISE_6, 7
	note D_5, 1
	note C_5, 3
	note C#5, 4
	note D_5, 4
	snd_ret

Song03_7C2E:
	snd_length_4
	note NOISE_3
	note NOISE_1
	note NOISE_14
	note NOISE_1
	snd_length_off
	snd_ret

Song0A_Ch1:
	snd_call_2 Song0A_7C95
	snd_call_2 Song0A_7C3E
	snd_jump Song0A_Ch1

Song0A_7C3E:
	snd_duty_env_len $00, $93, $80
	snd_length_8
	rest
	note G_4
	note G_4
	snd_length_off
	note G_4, 16
	note G_4, 16
	note F_4, 12
	snd_duty_env_len $80, $71, $80
	snd_pan_left

Song0A_7C52:
	snd_length 2
	snd_vol_7
	note F_3
	snd_vol_3
	rest
	snd_vol_7
	note A#3
	snd_vol_3
	note F_3
	snd_vol_7
	note D_4
	snd_vol_3
	note A#3
	snd_vol_7
	note F_4
	snd_vol_3
	note D_4
	snd_vol_7
	note A#4
	snd_vol_3
	note A_5
	snd_vol_7
	note D_5
	snd_vol_3
	note A#4
	snd_vol_7
	note F_5
	snd_vol_3
	note D_5
	snd_vol_7
	note A#5
	snd_vol_3
	note F_5
	snd_vol_7
	note F_5
	snd_vol_3
	note A#5
	snd_vol_7
	note D_5
	snd_vol_3
	note F_5
	snd_vol_7
	note A#4
	snd_vol_3
	note D_5
	snd_vol_7
	note F_4
	snd_vol_3
	note A#4
	snd_vol_7
	note D_4
	snd_vol_3
	note F_4
	snd_vol_7
	note A#3
	snd_vol_3
	note D_4
	snd_vol_7
	note F_3
	snd_vol_3
	note A#3
	snd_length_off
	snd_pan_both
	snd_transpose 0
	snd_ret

Song0A_7C95:
	snd_duty_env_len $80, $93, $80
	snd_length_8
	rest
	note A_4
	note A_4
	snd_length_off
	note A_4, 16
	note A_4, 16
	note G_4, 12
	snd_duty_env_len $80, $71, $80
	snd_pan_left

Song0A_7CA9:
	snd_length 2
	snd_vol_7
	note G_3
	snd_vol_3
	rest
	snd_vol_7
	note C_4
	snd_vol_3
	note G_3
	snd_vol_7
	note E_4
	snd_vol_3
	note C_4
	snd_vol_7
	note G_4
	snd_vol_3
	note E_4
	snd_vol_7
	note C_5
	snd_vol_3
	note G_4
	snd_vol_7
	note E_5
	snd_vol_3
	note C_5
	snd_vol_7
	note G_5
	snd_vol_3
	note E_5
	snd_vol_7
	note C_6
	snd_vol_3
	note G_5
	snd_vol_7
	note G_5
	snd_vol_3
	note C_6
	snd_vol_7
	note E_5
	snd_vol_3
	note G_5
	snd_vol_7
	note C_5
	snd_vol_3
	note E_5
	snd_vol_7
	note G_4
	snd_vol_3
	note C_5
	snd_vol_7
	note E_4
	snd_vol_3
	note G_4
	snd_vol_7
	note C_4
	snd_vol_3
	note E_4
	snd_vol_7
	note G_3
	snd_vol_3
	note C_4
	snd_length_off
	snd_pan_both
	snd_transpose 0
	snd_ret

Song0A_Ch2:
	snd_call_2 Song0A_7D0E
	snd_call_2 Song0A_7CF5
	snd_jump Song0A_Ch2

Song0A_7CF5:
	snd_duty_env_len $00, $93, $80
	snd_length_8
	rest
	note E_4
	note E_4
	snd_length_off
	note E_4, 16
	note E_4, 16
	note D_4, 12
	snd_duty_env_len $80, $71, $80
	snd_pan_right
	snd_transpose 12
	snd_jump Song0A_7C52

Song0A_7D0E:
	snd_duty_env_len $80, $93, $80
	snd_length_8
	rest
	note F_4
	note F_4
	snd_length_off
	note F_4, 16
	note F_4, 16
	note E_4, 12
	snd_duty_env_len $80, $71, $80
	snd_pan_right
	snd_transpose 12
	snd_jump Song0A_7CA9

Song0A_Ch3:
	snd_transpose 0
	snd_duty_env_len $C0, $40, $01
	snd_vibrato_delay 2, 0, 1, 3
	snd_vol 5
	snd_wave 3
	snd_length_8

Song0A_7D37:
	snd_call 16, Song0A_7D42
	snd_call 16, Song0A_7D45
	snd_jump Song0A_7D37

Song0A_7D42:
	note C_3
	rest
	snd_ret

Song0A_7D45:
	note A#2
	rest
	snd_ret

Song0A_Ch4:
	snd_duty_env_len $40, $81, $80
	snd_length_4

Song0A_7D4D:
	snd_vol_7
	note NOISE_9
	snd_vol_2
	note NOISE_2
	snd_vol_4
	note NOISE_3
	snd_vol_2
	note NOISE_2
	snd_vol 11
	note NOISE_2
	snd_vol_2
	note NOISE_2
	snd_vol_4
	note NOISE_3
	snd_vol_2
	note NOISE_2
	snd_jump Song0A_7D4D
