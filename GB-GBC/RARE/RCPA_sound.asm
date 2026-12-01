; Super R.C. Pro-Am - sound driver and data (Rare)
; Bank 3 $5E00-$7E02
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "RCPA_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "RCPA_macros.inc"

SECTION "Super R.C. Pro-Am sound 1", ROMX[$5E00], BANK[$03]

; Entry points (called from bank 0)
SndJumpTable:
	jp SndLoadWave
	jp SndInitSong
	jp SndUpdate
	jp SndWriteRegs
	jp SndStartSfx_Ch1
	jp SndStartSfx_Ch2
	jp SndStartSfx_Ch3
	jp SndStartSfx_Ch4

; Once per frame, after SndUpdate: write each channel's changed registers from its output image
; (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_5E1D:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_5E29
	ld a,[hl]
	ld [de],a

Snd_5E29:
	inc de
	inc l
	rr c
	jr nc,Snd_5E31
	ld a,[hl]
	ld [de],a

Snd_5E31:
	inc de
	inc l
	rr c
	jr nc,Snd_5E39
	ld a,[hl]
	ld [de],a

Snd_5E39:
	inc de
	inc l
	rr c
	jr nc,Snd_5E45
	ld a,[hl]
	inc l
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_5E45:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_5E1D
	ret

; a = song: set the tempo from TblSongTempo and the four channel pointers from TblSong
SndInitSong:
	ld c,a
	ld b,$00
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
	jr c,Snd_5ECC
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

Snd_5EC6:
	inc de
	ld l,CH_SFX_PTR
	ld [hl],e
	inc l
	ld [hl],d

Snd_5ECC:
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
	jp Snd_5EC6

; Once per frame: add the tempo to the accumulator (a carry is a music tick), then update the four channels
SndUpdate:
	ld a,[wSndTempoAcc]
	ld e,a
	ld a,[wSndTempo]
	add a,e
	ld [wSndTempoAcc],a
	rra
	ld [wSndTick],a
	ld a,$00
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
	jr nc,Snd_5F79
	call MusCommand
	jr MusUpdate_Read

Snd_5F79:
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
	jr nz,Snd_5FBB
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_5FBB:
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
	jr z,Snd_601D
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_5FE2
	dec [hl]
	jr nz,Snd_601D

Snd_5FE2:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	jr nz,Snd_601D
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_5FF6
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_5FF6:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_6005
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_6008

Snd_6005:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_6008:
	bit 7,a
	jr nz,Snd_600D
	inc c

Snd_600D:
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

Snd_601D:
	ret

; Vibrato: a triangle of CH_VIB_LEN steps of CH_VIB_STEP, one step every CH_VIB_SPEED frames
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_6056
	ld l,CH_VIB_TIMER
	dec [hl]
	jr nz,Snd_6056
	inc l
	ld a,[hl]
	dec l
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_6037
	dec b

Snd_6037:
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
	jr nz,Snd_6056
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,$00
	sub [hl]
	ld [hl],a

Snd_6056:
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
	jr nz,Snd_6072
	res 3,b

Snd_6072:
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

MusCmd_Sweep:
	ld a,[de]
	ld [rNR10],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_60D2

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_60D2:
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
	ld a,[rNR51]
	and b
	or c
	ld [rNR51],a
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

MusCmd_Call:
	ld l,CH_CALL_COUNT
	ld a,[de]
	ld [hl],a
	inc de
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
	jr z,Snd_6178
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	jp MusCall_Jump

Snd_6178:
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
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
	ld [rNR30],a

Snd_62A9:
	ld a,[hli]
	ld [de],a
	inc de
	dec bc
	ld a,b
	or c
	jr nz,Snd_62A9
	ld a,$80
	ld [rNR30],a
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

; SFX pointers, indexed by number / 2
TblSfx:
	dw $0000	; SFX number 0 (not a ROM pointer)
	dw $D7AA	; SFX number 2 (not a ROM pointer)
	dw Sfx02	; SFX number 4
	dw Sfx03	; SFX number 6
	dw Sfx04	; SFX number 8
	dw Sfx05	; SFX number 10
	dw Sfx06	; SFX number 12
	dw Sfx07	; SFX number 14
	dw Sfx08	; SFX number 16
	dw Sfx09	; SFX number 18
	dw Sfx0A	; SFX number 20
	dw $D79E	; SFX number 22 (not a ROM pointer)
	dw Sfx0C	; SFX number 24
	dw Sfx0D	; SFX number 26
	dw Sfx0E	; SFX number 28
	dw Sfx0F	; SFX number 30
	dw Sfx10	; SFX number 32
	dw $0000	; SFX number 34 (not a ROM pointer)

TblSongTempo:
	db $00	; song 0
	db $9A	; song 1
	db $8A	; song 2
	db $9A	; song 3
	db $90	; song 4
	db $7A	; song 5
	db $8A	; song 6
	db $A0	; song 7
	db $8A	; song 8
	db $7A	; song 9
	db $8A	; song 10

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
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; song 9
	dw Song0A_Ch1, Song0A_Ch2, Song0A_Ch3, Song0A_Ch4	; song 10

Song00_Ch1:
	snd_end

Song01_Ch1:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty_env_len $00, $32, $80
	snd_call 1, Song01_65D7
	snd_duty_env_len $00, $51, $80
	snd_call 1, Song01_65D7
	snd_duty_env_len $00, $71, $80
	snd_call 1, Song01_65D7
	snd_duty_env_len $00, $A1, $80
	snd_call 1, Song01_65D7
	snd_call 1, Song01_65BD
	snd_call 2, Song01_64E5
	snd_duty_env_len $80, $A1, $80
	note G_4, 4
	note G_4, 4
	note G_4, 8
	note G_4, 8
	note F_4, 4
	snd_length 8
	note G_4
	note G_4
	snd_duty_env_len $80, $62, $80
	note G_4
	snd_duty_env_len $80, $33, $80
	note G_4
	snd_duty_env_len $80, $14, $80
	snd_length_off
	note G_4, 4
	snd_tempo_add -18
	snd_call 8, Song01_64CD
	snd_call 1, Song01_6476
	snd_duty_env_len $80, $A1, $80
	note C_5, 4
	note C_5, 8
	note C_5, 4
	note C_5, 8
	note C_5, 4
	note C_5, 8
	note C_5, 4
	note C_5, 8
	snd_tempo_add 12
	snd_length 4
	note C_5
	note D_5
	note D#5
	note F_5
	snd_length_off
	snd_call 1, Song01_65BD
	snd_call 3, Song01_64E5
	snd_duty_env_len $80, $A1, $80
	note G_4, 4
	note G_4, 4
	note G_4, 8
	note G_4, 8
	note F_4, 4
	snd_length 8
	note G_4
	note G_4
	snd_duty_env_len $80, $62, $80
	note G_4
	snd_duty_env_len $80, $33, $80
	note G_4
	snd_duty_env_len $80, $14, $80
	snd_length_off
	note G_4, 4
	snd_vol 11
	note G_4, 8
	snd_end

Song01_6476:
	snd_duty_env_len $00, $66, $80
	rest 4
	note C_4, 8
	note C_4, 8
	note C_4, 8
	note C_4, 4
	note C_4, 32
	rest 4
	note D#4, 8
	note D#4, 8
	note D#4, 8
	note D#4, 4
	note D#4, 32
	rest 4
	note F_4, 8
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note F_4, 32
	rest 4
	note D#4, 8
	note D#4, 8
	note D#4, 8
	note D#4, 4
	note D#4, 32
	snd_duty_env_len $80, $57, $80
	rest 8
	note D#5, 8
	note D_5, 8
	note A#4, 4
	note C_5, 44
	note D#5, 8
	note D_5, 8
	note A#4, 4
	note G_4, 44
	note D#5, 8
	note D_5, 8
	note A#4, 4
	note C_5, 32
	note D_5, 32
	note A#4, 36
	snd_ret

Song01_64CD:
	snd_duty_env_len $00, $B1, $80
	snd_length 4
	note C_2
	note C_2
	note C_3
	note G_2
	note A#2
	note G_2
	note A#2
	note C_3
	note C_2
	note C_2
	note C_3
	note G_2
	note A#2
	note G_2
	note F_2
	note D#2
	snd_length_off
	snd_ret

Song01_64E5:
	snd_duty_env_len $00, $A1, $80
	snd_length 4
	note G_2
	note G_2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $80, $A1, $80
	note A_4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $80, $A1, $80
	note F_4
	note G_4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $D0, $82, $80
	note A_4
	note A#4
	note C_5
	note D_5
	snd_duty_env_len $00, $A1, $80
	note G_2
	note G_2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $80, $A1, $80
	note A_4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $80, $A1, $80
	note F_4
	note G_4
	snd_duty_env_len $00, $A1, $80
	note G_2
	snd_duty_env_len $D0, $A1, $80
	note D_4
	note F_4
	note C_4
	note D_4
	note A#3
	note C_4
	note A_3
	snd_duty_env_len $00, $A1, $80
	note D#2
	note D#2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $00, $A1, $80
	note D#2
	snd_duty_env_len $80, $A1, $80
	note A_4
	snd_duty_env_len $00, $A1, $80
	note D#2
	snd_duty_env_len $80, $A1, $80
	note F_4
	note G_4
	snd_duty_env_len $00, $A1, $80
	note D#2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $00, $A1, $80
	note D#2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $D0, $82, $80
	note A_4
	note A#4
	note C_5
	note D_5
	snd_duty_env_len $00, $A1, $80
	note F_2
	note F_2
	snd_duty_env_len $80, $A1, $80
	note A#4
	snd_duty_env_len $00, $A1, $80
	note F_2
	snd_duty_env_len $80, $A1, $80
	note A_4
	snd_duty_env_len $00, $A1, $80
	note F_2
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $D0, $71, $80
	note F_5
	note G_5
	note D_5
	note F_5
	note C_5
	note D_5
	note F_5
	note G_5
	note A_5
	snd_length_off
	snd_ret

Song01_65BD:
	snd_duty_env_len $40, $97, $80
	note F_3, 28
	snd_duty_env_len $00, $61, $80
	snd_length 3
	note A_5
	note D#5
	note F_5
	note C_5
	note D#5
	note A_4
	note C_5
	note F_4
	note A_4
	note D#4
	note F_4
	note C_4
	snd_length_off
	snd_ret

Song01_65D7:
	snd_length 4
	note D_4
	note G_4
	note A#4
	note D_4
	note F_4
	note A_4
	note C_4
	note F_4
	note G_4
	note D_4
	note F_4
	note C_4
	note A_3
	note A#3
	note F_4
	note G_4
	snd_length_off
	snd_ret

Song01_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty_env_len $00, $24, $80
	snd_pan_right
	snd_call 1, Song01_680C
	snd_duty_env_len $00, $33, $80
	snd_pan_left
	snd_call 1, Song01_680C
	snd_duty_env_len $00, $42, $80
	snd_pan_right
	snd_call 1, Song01_680C
	snd_duty_env_len $00, $62, $80
	snd_pan_left
	snd_call 1, Song01_680C
	snd_pan_both
	snd_call 1, Song01_67F1
	snd_pan_both
	snd_call 2, Song01_6708
	snd_duty_env_len $80, $A1, $80
	note D_4, 4
	note D_4, 4
	note D_4, 8
	note D_4, 8
	note A_3, 4
	snd_length 8
	note B_3
	note B_3
	snd_duty_env_len $80, $62, $80
	note B_3
	snd_duty_env_len $80, $33, $80
	note B_3
	snd_length_off
	snd_duty_env_len $80, $14, $80
	note B_3, 4
	snd_call 8, Song01_66EC
	snd_call 1, Song01_6695
	snd_duty_env_len $80, $A1, $80
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	snd_length 4
	note A_4
	note A#4
	note C_5
	note D_5
	snd_length_off
	snd_call 1, Song01_67F1
	snd_pan_both
	snd_call 3, Song01_6708
	snd_duty_env_len $80, $A1, $80
	note D_4, 4
	note D_4, 4
	note D_4, 8
	note D_4, 8
	note A_3, 4
	snd_length 8
	note B_3
	note B_3
	snd_duty_env_len $80, $62, $80
	note B_3
	snd_duty_env_len $80, $33, $80
	note B_3
	snd_length_off
	snd_duty_env_len $80, $14, $80
	note B_3, 4
	snd_vol 11
	note B_3, 8
	snd_end

Song01_6695:
	snd_duty_env_len $00, $66, $80
	rest 4
	note G_3, 8
	note G_3, 8
	note G_3, 8
	note G_3, 4
	note G_3, 32
	rest 4
	note A#3, 8
	note A#3, 8
	note A#3, 8
	note A#3, 4
	note A#3, 32
	rest 4
	note C_4, 8
	note C_4, 8
	note C_4, 8
	note C_4, 4
	note C_4, 32
	rest 4
	note A#3, 8
	note A#3, 8
	note A#3, 8
	note A#3, 4
	note A#3, 32
	snd_duty_env_len $80, $57, $80
	rest 8
	note G_4, 8
	note F_4, 8
	note D_4, 4
	note D#4, 44
	note G_4, 8
	note F_4, 8
	note D_4, 4
	note A#3, 44
	note G_4, 8
	note F_4, 8
	note D_4, 4
	note D#4, 32
	note F_4, 32
	note D_4, 36
	snd_ret

Song01_66EC:
	snd_duty_env_len $00, $62, $80
	snd_pan_right
	rest 5
	snd_length 4
	note C_2
	note C_2
	note C_3
	note G_2
	note A#2
	note G_2
	note A#2
	note C_3
	note C_2
	note C_2
	note C_3
	note G_2
	note A#2
	note G_2
	snd_length_off
	note F_2, 3
	snd_pan_both
	snd_ret

Song01_6708:
	snd_duty_env_len $00, $81, $80
	snd_length 4
	note G_3
	note G_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_duty_env_len $80, $A1, $80
	note C_4
	note D_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $D0, $82, $80
	note F_4
	note G_4
	note A_4
	note A#4
	snd_duty_env_len $00, $81, $80
	note G_3
	note G_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_duty_env_len $80, $A1, $80
	note C_4
	note D_4
	snd_duty_env_len $00, $81, $80
	note G_3
	snd_length_off
	snd_duty_env_len $D0, $62, $80
	rest 5
	snd_pan_left
	snd_length 4
	note D_4
	note F_4
	note C_4
	note D_4
	note A#3
	snd_length_off
	note C_4, 3
	snd_pan_both
	snd_duty_env_len $00, $81, $80
	snd_length 4
	note D#3
	note D#3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note D#3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note D#3
	snd_duty_env_len $80, $A1, $80
	note C_4
	note D_4
	snd_duty_env_len $00, $81, $80
	note D#3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note D#3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $D0, $82, $80
	note F_4
	note G_4
	note A_4
	note A#4
	snd_duty_env_len $00, $81, $80
	note F_3
	note F_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note F_3
	snd_duty_env_len $80, $A1, $80
	note F_4
	snd_duty_env_len $00, $81, $80
	note F_3
	snd_duty_env_len $80, $A1, $80
	note C_4
	snd_length_off
	snd_duty_env_len $D0, $42, $80
	snd_pan_right
	rest 7
	snd_length 4
	note F_5
	note G_5
	note D_5
	note F_5
	note C_5
	note D_5
	note F_5
	snd_length_off
	note G_5, 1
	snd_pan_both
	snd_ret

Song01_67F1:
	snd_duty_env_len $40, $97, $80
	note C_3, 32
	snd_pan_right
	snd_duty_env_len $00, $33, $80
	snd_length 3
	note A_5
	note D#5
	note F_5
	note C_5
	note D#5
	note A_4
	note C_5
	note F_4
	note A_4
	note D#4
	snd_length_off
	note F_4, 2
	snd_ret

Song01_680C:
	rest 5
	snd_length 4
	note D_4
	note G_4
	note A#4
	note D_4
	note F_4
	note A_4
	note C_4
	note F_4
	note G_4
	note D_4
	note F_4
	note C_4
	note A_3
	note A#3
	snd_length_off
	note F_4, 3
	snd_ret

Song01_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	rest 64
	snd_vol 6
	snd_length 8
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	snd_vol 4
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	snd_vol 2
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note F_2
	rest
	note F_2
	rest
	note F_2
	rest
	note F_2
	rest
	snd_length_off
	snd_vol 4
	snd_call 2, Song01_6967
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 5
	note G_2, 3
	rest 5
	note F_2, 3
	rest 1
	note G_2, 3
	rest 5
	snd_vol 4
	note G_2, 3
	rest 5
	note G_2, 3
	rest 5
	snd_vol 6
	note G_2, 3
	rest 5
	note G_2, 3
	rest 1
	snd_wave 2
	snd_call 2, Song01_6951
	snd_wave 3
	snd_call 4, Song01_690E
	snd_call 8, Song01_690E
	snd_wave 2
	note G#2, 3
	rest 1
	note G#2, 5
	rest 3
	note G#2, 3
	rest 1
	note G#2, 5
	rest 3
	note G#2, 3
	rest 1
	note G#2, 5
	rest 3
	note G#2, 3
	rest 1
	note G#2, 5
	rest 3
	note G#2, 5
	rest 3
	note G#2, 5
	rest 3
	snd_length 8
	note F_2
	rest
	note F_2
	rest
	note F_2
	rest
	note F_2
	rest
	snd_length_off
	snd_wave 3
	snd_vol 4
	snd_call 3, Song01_6967
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 5
	note G_2, 3
	rest 5
	note F_2, 3
	rest 1
	note G_2, 3
	rest 5
	snd_vol 4
	note G_2, 3
	rest 5
	note G_2, 3
	rest 5
	snd_vol 6
	note G_2, 3
	rest 5
	note G_2, 3
	rest 1
	snd_vol 2
	note G_2, 8
	snd_end

Song01_690E:
	snd_vol 4
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note G_2, 3
	rest 1
	note A#2, 3
	rest 1
	note G_2, 3
	rest 1
	note A#2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note G_2, 3
	rest 1
	note A#2, 3
	rest 1
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note D#2, 3
	rest 1
	snd_ret

Song01_6951:
	snd_vol 4
	snd_length 8
	note C_2
	rest
	note C_2
	rest
	note C_2
	rest
	note C_2
	rest
	note C_2
	rest
	note C_2
	rest
	note C_2
	rest
	note C_2
	rest
	snd_length_off
	snd_ret

Song01_6967:
	snd_vol 4
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note D_4, 3
	rest 1
	note G_2, 3
	rest 1
	note C_4, 3
	rest 1
	note G_2, 3
	rest 1
	note A_3, 3
	rest 1
	note A#3, 3
	rest 1
	note G_2, 3
	rest 1
	note D_4, 3
	rest 1
	note G_2, 3
	rest 1
	note D_4, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note D_4, 3
	rest 1
	note G_2, 3
	rest 1
	note C_4, 3
	rest 1
	note G_2, 3
	rest 1
	note A_3, 3
	rest 1
	note A#3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D_4, 3
	rest 1
	note D#2, 3
	rest 1
	note C_4, 3
	rest 1
	note D#2, 3
	rest 1
	note A_3, 3
	rest 1
	note A#3, 3
	rest 1
	note D#2, 3
	rest 1
	note D_4, 3
	rest 1
	note D#2, 3
	rest 1
	note D_4, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note D_4, 3
	rest 1
	note F_2, 3
	rest 1
	note C_4, 3
	rest 1
	note F_2, 3
	rest 1
	note A_3, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	snd_ret

Song01_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_call 1, Song01_6B44
	snd_duty_env_len $50, $74, $80
	note NOISE_7, 28
	snd_duty_env_len $50, $71, $80
	snd_length 3
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_4
	note NOISE_4
	note NOISE_4
	note NOISE_4
	snd_length_off
	snd_call 8, Song01_6B1B
	snd_duty_env_len $50, $71, $80
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 4
	note NOISE_2, 36
	snd_call 16, Song01_6B1B
	snd_duty_env_len $50, $71, $80
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_3, 4
	note NOISE_4, 8
	snd_length 4
	note NOISE_5
	note NOISE_3
	note NOISE_2
	note NOISE_1
	snd_length_off
	snd_duty_env_len $50, $74, $80
	note NOISE_7, 28
	snd_duty_env_len $50, $71, $80
	snd_length 3
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_4
	note NOISE_4
	note NOISE_4
	note NOISE_4
	snd_length_off
	snd_call 24, Song01_6AF0
	snd_duty_env_len $50, $71, $80
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 4
	note NOISE_2, 36
	snd_vol 11
	note NOISE_7, 8
	snd_end

Song01_6AF0:
	snd_duty_env_len $50, $71, $80
	snd_vol 9
	snd_length 2
	note NOISE_11
	rest
	note NOISE_11
	rest
	snd_length_off
	snd_duty_env_len $50, $73, $80
	snd_vol 7
	note NOISE_2, 8
	snd_duty_env_len $50, $71, $80
	snd_vol 9
	snd_length 2
	note NOISE_11
	rest
	note NOISE_11
	rest
	snd_length_off
	snd_duty_env_len $50, $73, $80
	snd_vol 8
	note NOISE_2, 8
	snd_ret

Song01_6B1B:
	snd_duty_env_len $50, $71, $80
	snd_vol 11
	note NOISE_11, 2
	rest 6
	note NOISE_11, 2
	rest 6
	snd_duty_env_len $50, $73, $80
	snd_vol 7
	note NOISE_2, 16
	snd_duty_env_len $50, $71, $80
	snd_vol 11
	note NOISE_11, 2
	rest 14
	snd_duty_env_len $50, $73, $80
	snd_vol 7
	note NOISE_2, 16
	snd_ret

Song01_6B44:
	snd_vol 3
	snd_length 10
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_vol 4
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_vol 5
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_vol 6
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_vol 11
	note NOISE_9, 2
	rest 2
	note NOISE_9, 2
	rest 10
	snd_length 2
	note NOISE_7
	rest
	note NOISE_7
	rest
	note NOISE_10
	snd_length_off
	rest 6
	snd_ret

Song02_Ch1:
	snd_vibrato_delay 2, 0, 2, 3
	snd_duty_env_len $00, $A1, $80
	snd_length 4
	note A#3
	note A_3
	note A#3
	note C_4
	note D_4
	note C_4
	note D_4
	note E_4
	snd_length_off

Song02_6B86:
	snd_call 2, Song02_6BC1
	snd_duty_env_len $00, $87, $80
	note A_4, 36
	note A_4, 8
	note A_4, 20
	note A_4, 36
	note A_4, 8
	note A_4, 20
	note C_5, 36
	note C_5, 8
	note C_5, 20
	note C_5, 36
	note C_5, 8
	note C_5, 20
	note A_4, 36
	note A_4, 8
	note A_4, 20
	note A_4, 36
	note A_4, 8
	note A_4, 20
	note C_5, 36
	note C_5, 8
	note C_5, 20
	note C_5, 36
	note C_5, 8
	note C_5, 20
	snd_jump Song02_6B86

Song02_6BC1:
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note F_4
	note G_3
	note G_3
	note F_4
	note G_3
	note G_3
	note F_4
	note G_3
	note E_4
	note G_3
	note G_3
	note E_4
	note G_3
	note G_3
	note E_4
	note G_3
	note F_4
	note G_3
	note G_3
	note F_4
	note G_3
	note G_3
	note F_4
	note G_3
	note E_4
	note G_3
	note G_3
	note E_4
	note G_3
	note G_3
	note E_4
	note G_3
	note F_4
	note C_3
	note C_3
	note F_4
	note C_3
	note C_3
	note F_4
	note C_3
	note E_4
	note C_3
	note C_3
	note E_4
	note C_3
	note C_3
	note E_4
	note C_3
	note F_4
	note C_3
	note C_3
	note F_4
	note C_3
	note C_3
	note F_4
	note C_3
	note G_4
	note C_3
	note C_3
	note G_4
	note C_3
	note C_3
	note G_4
	note C_3
	snd_length_off
	snd_ret

Song02_Ch2:
	snd_vibrato_delay 2, 0, 2, 3
	snd_duty_env_len $00, $52, $80
	snd_pan_right
	rest 3
	snd_length 4
	note A#3
	note A_3
	note A#3
	note C_4
	note D_4
	note C_4
	note D_4
	snd_length_off
	note E_4, 1
	snd_pan_both

Song02_6C22:
	snd_call 2, Song02_6C5D
	snd_duty_env_len $00, $87, $80
	note C#4, 36
	note C#4, 8
	note C#4, 20
	note C#4, 36
	note C#4, 8
	note C#4, 20
	note G_4, 36
	note G_4, 8
	note G_4, 20
	note G_4, 36
	note G_4, 8
	note G_4, 20
	note C#4, 36
	note C#4, 8
	note C#4, 20
	note C#4, 36
	note C#4, 8
	note C#4, 20
	note G_4, 36
	note G_4, 8
	note G_4, 20
	note G_4, 36
	note G_4, 8
	note G_4, 20
	snd_jump Song02_6C22

Song02_6C5D:
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note D_4
	note G_2
	note G_2
	note D_4
	note G_2
	note G_2
	note D_4
	note G_2
	note C_4
	note G_2
	note G_2
	note C_4
	note G_2
	note G_2
	note C_4
	note G_2
	note D_4
	note G_2
	note G_2
	note D_4
	note G_2
	note G_2
	note D_4
	note G_2
	note C_4
	note G_2
	note G_2
	note C_4
	note G_2
	note G_2
	note C_4
	note G_2
	note D_4
	note C_2
	note C_2
	note D_4
	note C_2
	note C_2
	note D_4
	note C_2
	note C_4
	note C_2
	note C_2
	note C_4
	note C_2
	note C_2
	note C_4
	note C_2
	note D_4
	note C_2
	note C_2
	note D_4
	note C_2
	note C_2
	note D_4
	note C_2
	note E_4
	note C_2
	note C_2
	note E_4
	note C_2
	note C_2
	note E_4
	note C_2
	snd_length_off
	snd_ret

Song02_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	note A#2, 3
	rest 1
	note A_2, 3
	rest 1
	note A#2, 3
	rest 1
	note C_3, 3
	rest 1
	note D_3, 3
	rest 1
	note C_3, 3
	rest 1
	note D_3, 3
	rest 1
	note E_3, 3
	rest 1

Song02_6CD6:
	snd_call 2, Song02_6DAF
	snd_call 1, Song02_6D2E
	snd_call 2, Song02_6DAF
	snd_call 1, Song02_6D2E
	snd_call 8, Song02_6CED
	snd_jump Song02_6CD6

Song02_6CED:
	note A_2, 3
	rest 1
	note A_2, 3
	rest 1
	note A_3, 3
	rest 1
	note E_3, 3
	rest 1
	note G_3, 3
	rest 1
	note E_3, 3
	rest 1
	note G_3, 3
	rest 1
	note A_3, 3
	rest 1
	note A_2, 3
	rest 1
	note A_2, 3
	rest 1
	note A_3, 3
	rest 1
	note E_3, 3
	rest 1
	note G_3, 3
	rest 1
	note E_3, 3
	rest 1
	note D_3, 3
	rest 1
	note C_3, 3
	rest 1
	snd_ret

Song02_6D2E:
	note A#3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note A#3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note A#3, 3
	rest 1
	note C_2, 3
	rest 1
	note G_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note G_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note G_3, 3
	rest 1
	note C_2, 3
	rest 1
	note A#3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note A#3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note A#3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_4, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_4, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_4, 3
	rest 1
	note C_2, 3
	rest 1
	snd_ret

Song02_6DAF:
	note A#3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A#3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A#3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_3, 3
	rest 1
	note G_2, 3
	rest 1
	snd_ret

Song02_Ch4:
	snd_duty_env_len $50, $81, $80
	snd_length 4
	note NOISE_2
	note NOISE_3
	note NOISE_2
	note NOISE_3
	note NOISE_2
	note NOISE_4
	note NOISE_3
	note NOISE_2
	snd_length_off

Song02_6DFF:
	snd_call 15, Song02_6E39
	snd_vol 7
	snd_length 2
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_4
	note NOISE_4
	note NOISE_3
	note NOISE_2
	snd_length_off
	snd_call 15, Song02_6E39
	snd_vol 9
	snd_length 2
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_4
	note NOISE_4
	note NOISE_1
	note NOISE_1
	snd_length_off
	snd_call 16, Song02_6E39
	snd_call 15, Song02_6E39
	snd_vol 9
	snd_length 2
	note NOISE_2
	note NOISE_2
	note NOISE_3
	note NOISE_3
	note NOISE_4
	note NOISE_4
	note NOISE_1
	note NOISE_1
	snd_length_off
	snd_jump Song02_6DFF

Song02_6E39:
	snd_vol 8
	snd_length 4
	note NOISE_10
	snd_vol 3
	note NOISE_3
	snd_vol 15
	note NOISE_1
	snd_vol 3
	note NOISE_3
	snd_length_off
	snd_ret

Song03_Ch1:
	snd_vibrato_delay 2, 0, 2, 4
	snd_call 8, Song03_6ED5
	snd_transpose_add -4
	snd_call 8, Song03_6ED5
	snd_transpose 0
	snd_duty_env_len $00, $B1, $80
	snd_length 4
	note D#5
	note B_4
	note A_4
	note B_4
	note A_4
	note F#4
	note A_4
	note F#4
	note E_4
	note F#4
	note E_4
	note D#4
	note B_3
	snd_duty_env_len $80, $A1, $80
	note F#4
	note G#4
	note A_4
	snd_length_off
	snd_call 8, Song03_6ED5
	snd_transpose_add -4
	snd_call 8, Song03_6ED5
	snd_transpose 0
	snd_duty_env_len $00, $B1, $80
	snd_length 4
	note D#5
	note B_4
	note A_4
	note B_4
	note A_4
	note F#4
	note A_4
	note F#4
	note E_4
	note F#4
	note E_4
	note D#4
	note B_3
	snd_duty_env_len $80, $A1, $80
	note F#4
	note G#4
	note A_4
	snd_duty_env_len $00, $B1, $80
	note D#5
	note B_4
	note A_4
	note B_4
	note A_4
	note F#4
	note A_4
	note F#4
	note E_4
	note F#4
	note E_4
	note D#4
	note B_3
	snd_duty_env_len $80, $A1, $80
	note F#4
	note G#4
	note A_4
	snd_length_off
	snd_duty_env_len $40, $83, $80
	note E_3, 4
	note E_3, 4
	note D_3, 8
	note E_3, 8
	note D_3, 4
	note E_3, 8
	snd_duty_env_len $D0, $A1, $80
	snd_length 4
	note A_3
	note B_3
	note D_4
	note E_4
	note G_4
	note A_4
	note B_4
	snd_length_off
	snd_jump Song03_Ch1

Song03_6ED5:
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note E_5
	snd_duty_env_len $80, $71, $80
	note E_5
	snd_duty_env_len $80, $42, $80
	note E_5
	snd_duty_env_len $80, $23, $80
	note E_5
	snd_length_off
	snd_ret

Song03_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_transpose_add -5
	snd_call 8, Song03_6ED5
	snd_transpose_add -2
	snd_call 8, Song03_6ED5
	snd_transpose 0
	snd_duty_env_len $00, $62, $80
	snd_pan_left
	rest 5
	snd_length 4
	note D#5
	note B_4
	note A_4
	note B_4
	note A_4
	note F#4
	note A_4
	note F#4
	note E_4
	note F#4
	note E_4
	snd_length_off
	note D#4, 3
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note D#4, 4
	note E_4, 4
	note F#4, 4
	snd_transpose_add -5
	snd_call 8, Song03_6ED5
	snd_transpose_add -2
	snd_call 8, Song03_6ED5
	snd_transpose 0
	snd_duty_env_len $00, $62, $80
	snd_pan_right
	rest 5
	snd_length 4
	note D#5
	note B_4
	note A_4
	note B_4
	note A_4
	note F#4
	note A_4
	note F#4
	note E_4
	note F#4
	note E_4
	snd_length_off
	note D#4, 3
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note D#4, 4
	note E_4, 4
	note F#4, 4
	snd_duty_env_len $00, $62, $80
	snd_pan_left
	rest 5
	snd_length 4
	note D#5
	note B_4
	note A_4
	note B_4
	note A_4
	note F#4
	note A_4
	note F#4
	note E_4
	note F#4
	note E_4
	snd_length_off
	note D#4, 3
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note D#4
	note E_4
	note F#4
	snd_duty_env_len $40, $83, $80
	note B_2
	note B_2
	snd_length_off
	note A_2, 8
	note B_2, 8
	note A_2, 4
	note B_2, 8
	snd_duty_env_len $D0, $63, $80
	snd_pan_right
	rest 5
	snd_length 4
	note A_3
	note B_3
	note D_4
	note E_4
	note G_4
	snd_length_off
	note A_4, 3
	snd_pan_both
	snd_jump Song03_Ch2

Song03_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 2
	snd_call 1, Song03_6FE4
	snd_call 2, Song03_6FD3
	snd_call 1, Song03_6FE4
	snd_call 4, Song03_6FD3
	note E_2, 3
	rest 1
	note E_2, 3
	rest 1
	note D_2, 7
	rest 1
	note E_2, 7
	rest 1
	note D_2, 3
	rest 1
	note E_2, 8
	rest 28
	snd_jump Song03_Ch3

Song03_6FD3:
	note B_2, 3
	rest 5
	note B_2, 3
	rest 5
	note B_2, 3
	rest 5
	note B_2, 3
	rest 5
	snd_ret

Song03_6FE4:
	note E_2, 3
	rest 1
	note G_2, 3
	rest 1
	note B_2, 3
	rest 1
	note E_3, 3
	rest 5
	note E_3, 3
	rest 1
	note D_3, 3
	rest 9
	note E_3, 3
	rest 1
	note D_3, 3
	rest 1
	note B_2, 3
	rest 1
	note D_3, 3
	rest 1
	note B_2, 3
	rest 1
	note A_2, 3
	rest 5
	note E_2, 3
	rest 1
	note G_2, 3
	rest 1
	note B_2, 3
	rest 1
	note E_3, 3
	rest 5
	note E_3, 3
	rest 1
	note D_3, 3
	rest 9
	note E_3, 3
	rest 1
	note D_3, 3
	rest 1
	note B_2, 3
	rest 1
	note D_3, 3
	rest 1
	note B_2, 3
	rest 1
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A_2, 3
	rest 1
	note C_3, 3
	rest 1
	note E_3, 3
	rest 1
	note A_3, 3
	rest 5
	note A_3, 3
	rest 1
	note G_3, 3
	rest 9
	note A_3, 3
	rest 1
	note G_3, 3
	rest 1
	note E_3, 3
	rest 1
	note G_3, 3
	rest 1
	note E_3, 3
	rest 1
	note D_3, 3
	rest 5
	note A_2, 3
	rest 1
	note C_3, 3
	rest 1
	note E_3, 3
	rest 1
	note A_3, 3
	rest 5
	note A_3, 3
	rest 1
	note G_3, 3
	rest 9
	note A_3, 3
	rest 1
	note G_3, 3
	rest 1
	note E_3, 3
	rest 1
	note G_3, 3
	rest 1
	note E_3, 3
	rest 1
	note D_3, 3
	rest 1
	note C_3, 3
	rest 1
	snd_ret

Song03_Ch4:
	snd_duty_env_len $50, $81, $80

Song03_70B1:
	snd_vol 9
	snd_length 4
	note NOISE_13
	snd_vol 3
	note NOISE_4
	note NOISE_3
	note NOISE_2
	snd_vol 12
	note NOISE_2
	snd_vol 3
	note NOISE_4
	note NOISE_3
	note NOISE_2
	snd_length_off
	snd_jump Song03_70B1

Song04_Ch1:
	snd_vibrato_delay 2, 0, 2, 2
	snd_call 1, Song04_718B
	snd_call 1, Song04_7106
	snd_transpose_add 5
	snd_call 1, Song04_7106
	snd_transpose_all 0
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note D#3
	note D#3
	note D_4
	note D#3
	note D#4
	note D#3
	note D_4
	note D#3
	note D#3
	note D#5
	note D_5
	note A#4
	note C_5
	note G_4
	note A#4
	note F_4
	note F_3
	note F_3
	note F_4
	note F_3
	note G_4
	note F_3
	note F_4
	note F_3
	note F_3
	note F_5
	note C_5
	note D_5
	note D#5
	note D_5
	note C_5
	note A_4
	snd_length_off
	snd_jump Song04_Ch1

Song04_7106:
	snd_duty_env_len $80, $A1, $80
	note G_4, 4
	note G_3, 8
	note G_3, 8
	note G_3, 8
	note G_3, 4
	note G_4, 7
	snd_pan_right
	snd_duty_env_len $80, $62, $80
	snd_length 4
	note D_3
	note F_3
	note G_3
	note A#3
	note A_3
	note G_3
	snd_length_off
	note F_3, 1
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note G_4, 4
	note G_3, 8
	note G_3, 8
	note G_3, 8
	note G_3, 4
	note G_4, 7
	snd_pan_left
	snd_duty_env_len $80, $62, $80
	snd_length 4
	note D_3
	note F_3
	note G_3
	note A#3
	note A_3
	note G_3
	snd_length_off
	note F_3, 1
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note G_4, 4
	note D#3, 8
	note D#3, 8
	note D#3, 8
	note D#3, 4
	note F_4, 7
	snd_pan_right
	snd_duty_env_len $80, $62, $80
	snd_length 4
	note D_3
	note F_3
	note D_3
	note G_3
	note F_3
	note D_3
	snd_length_off
	note C_3, 1
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note G_4, 4
	note D#3, 8
	note D#3, 8
	note D#3, 8
	note D#3, 4
	note F_4, 7
	snd_pan_left
	snd_duty_env_len $80, $62, $80
	snd_length 4
	note D_3
	note F_3
	note D_3
	note G_3
	note F_3
	note D_3
	snd_length_off
	note C_3, 1
	snd_pan_both
	snd_ret

Song04_718B:
	snd_duty_env_len $80, $A1, $80
	note C_4, 4
	note C_4, 8
	note C_4, 8
	note C_4, 8
	note C_4, 4
	note F_4, 4
	note F_4, 8
	note F_4, 8
	note F_4, 8
	note F_4, 4
	snd_ret

Song04_Ch2:
	snd_vibrato_delay 2, 0, 2, 2
	snd_call 1, Song04_7250
	snd_call 1, Song04_71FE
	snd_transpose_add 5
	snd_call 1, Song04_71FE
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note D#2
	note D#2
	note A#3
	note D#2
	note A#3
	note D#2
	note A#3
	note D#2
	note D#2
	snd_length_off
	snd_duty_env_len $80, $53, $80
	snd_pan_left
	rest 5
	snd_length 4
	note D#5
	note D_5
	note A#4
	note C_5
	note G_4
	snd_length_off
	note A#4, 3
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note F_2
	note F_2
	note C_4
	note F_2
	note C_4
	note F_2
	note C_4
	note F_2
	note F_2
	snd_length_off
	snd_duty_env_len $80, $53, $80
	snd_pan_right
	rest 5
	snd_length 4
	note F_5
	note C_5
	note D_5
	note D#5
	note D_5
	snd_length_off
	note C_5, 3
	snd_pan_both
	snd_jump Song04_Ch2

Song04_71FE:
	snd_duty_env_len $80, $A1, $80
	note D_4, 4
	note G_2, 8
	note G_2, 8
	note G_2, 8
	snd_length 4
	note G_2
	note C_4
	note D_3
	note F_3
	note G_3
	note A#3
	note A_3
	note G_3
	note F_3
	note D_4
	snd_length_off
	note G_2, 8
	note G_2, 8
	note G_2, 8
	snd_length 4
	note G_2
	note C_4
	note D_3
	note F_3
	note G_3
	note A#3
	note A_3
	note G_3
	note F_3
	note D_4
	snd_length_off
	note D#2, 8
	note D#2, 8
	note D#2, 8
	snd_length 4
	note D#2
	note C_4
	note D_3
	note F_3
	note D_3
	note G_3
	note F_3
	note D_3
	note C_3
	note D_4
	snd_length_off
	note D#2, 8
	note D#2, 8
	note D#2, 8
	snd_length 4
	note D#2
	note C_4
	note D_3
	note F_3
	note D_3
	note G_3
	note F_3
	note D_3
	note C_3
	snd_length_off
	snd_ret

Song04_7250:
	snd_duty_env_len $80, $A1, $80
	note A_3, 4
	note A_3, 8
	note A_3, 8
	note A_3, 8
	note A_3, 4
	note C_4, 4
	note C_4, 8
	note C_4, 8
	note C_4, 8
	note C_4, 4
	snd_ret

Song04_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 2
	snd_call 2, Song04_737D
	snd_call 2, Song04_7313
	snd_call 2, Song04_7348
	snd_transpose_add 5
	snd_call 2, Song04_7313
	snd_call 2, Song04_7348
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note G_3, 3
	rest 1
	note D#2, 3
	rest 1
	note G_3, 3
	rest 1
	note D#2, 3
	rest 1
	note G_3, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note A_3, 3
	rest 1
	note F_2, 3
	rest 1
	note A_3, 3
	rest 1
	note F_2, 3
	rest 1
	note A_3, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	snd_jump Song04_Ch3

Song04_7313:
	note A#3, 3
	rest 1
	note G_2, 3
	rest 5
	note G_2, 3
	rest 5
	note G_2, 3
	rest 5
	note G_2, 3
	rest 1
	note A_3, 3
	rest 1
	note D_2, 3
	rest 1
	note F_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A#2, 3
	rest 1
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	snd_ret

Song04_7348:
	note A#3, 3
	rest 1
	note D#2, 3
	rest 5
	note D#2, 3
	rest 5
	note D#2, 3
	rest 5
	note D#2, 3
	rest 1
	note A_3, 3
	rest 1
	note D_2, 3
	rest 1
	note F_2, 3
	rest 1
	note D_2, 3
	rest 1
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note D_2, 3
	rest 1
	note C_2, 3
	rest 1
	snd_ret

Song04_737D:
	note D_2, 3
	rest 1
	note D_2, 3
	rest 5
	note D_2, 3
	rest 5
	note D_2, 3
	rest 5
	note D_2, 3
	rest 1
	snd_ret

Song04_Ch4:
	snd_duty_env_len $50, $81, $80
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	snd_length 4
	note NOISE_2
	note NOISE_4
	note NOISE_4
	note NOISE_4
	note NOISE_3
	note NOISE_3
	note NOISE_3
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_call 16, Song04_7C40
	snd_call 2, Song01_6B1B
	snd_jump Song04_Ch4

Song05_Ch1:
	snd_transpose_all 1
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $40, $A2, $80
	snd_call 2, Song05_73CB
	snd_duty_env_len $40, $A7, $80
	note E_4, 32
	snd_end

Song05_73CB:
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note E_4, 8
	note C_3, 4
	note C_3, 8
	note D_4, 4
	note D_4, 4
	note D_4, 4
	note D_4, 8
	note C_3, 4
	note C_3, 8
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 4
	note E_4, 8
	note D_4, 8
	snd_length 4
	note G_3
	note G_3
	note G_3
	note G_3
	note A_3
	note G_3
	note F_3
	snd_length_off
	snd_ret

Song05_Ch2:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $40, $A2, $80
	snd_call 2, Song05_740E
	snd_duty_env_len $40, $A7, $80
	note G_3, 32
	snd_end

Song05_740E:
	note C_4, 4
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_2, 4
	note C_2, 8
	note B_3, 4
	note B_3, 4
	note B_3, 4
	note B_3, 8
	note C_2, 4
	note C_2, 8
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note C_4, 8
	note B_3, 8
	snd_length 4
	note G_2
	note G_2
	note G_2
	note G_2
	note A_2
	note G_2
	note F_2
	snd_length_off
	snd_ret

Song05_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	snd_call 2, Song05_7457
	snd_vol 2
	note C_2, 32
	snd_end

Song05_7457:
	note G_3, 3
	rest 1
	note G_3, 3
	rest 1
	note G_3, 3
	rest 1
	note G_3, 7
	rest 1
	note C_2, 3
	rest 1
	note C_2, 7
	rest 1
	note G_3, 3
	rest 1
	note G_3, 3
	rest 1
	note G_3, 3
	rest 1
	note G_3, 7
	rest 1
	note C_2, 3
	rest 1
	note C_2, 7
	rest 1
	note F_3, 7
	rest 1
	note F_3, 3
	rest 1
	note F_3, 3
	rest 1
	note F_3, 3
	rest 1
	note A_3, 7
	rest 1
	note G_3, 7
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	snd_ret

Song05_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_call 4, Song05_74CB
	snd_duty_env_len $50, $77, $80
	note NOISE_2, 32
	snd_end

Song05_74CB:
	snd_length 8
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_ret

Song06_Ch1:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $00, $C1, $80
	note G_4, 4
	note G_4, 4
	note F_4, 4
	note G_4, 12
	note F_4, 4
	note G_4, 4
	snd_duty_env_len $80, $A2, $80
	snd_length 8
	note C_5
	note A#4
	note A_4
	note A#4
	snd_length 4
	note G_4
	snd_duty_env_len $D0, $A1, $80
	note G_3
	note A#3
	note D_4
	note F_3
	note A_3
	note C_4
	snd_length_off
	note F_4, 8
	snd_length 4
	note D#3
	note G_3
	note A#3
	note F_3
	note A_3
	note C_4
	note F_4
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $40, $C1, $80
	note G_4
	note G_4
	note F_4
	snd_length_off
	note G_4, 12
	note F_4, 4
	note G_4, 4
	snd_duty_env_len $80, $A2, $80
	snd_length 8
	note C_5
	note A#4
	note A_4
	note A#4
	snd_length 4
	note G_4
	snd_duty_env_len $D0, $A1, $80
	note G_3
	note A#3
	note D_4
	note F_3
	note A_3
	note C_4
	snd_length_off
	note F_4, 8
	snd_length 4
	note D#3
	note G_3
	note A#3
	note F_3
	note A_3
	note C_4
	note F_4
	snd_duty_env_len $40, $D1, $80
	note G_4
	note G_4
	note G_4
	snd_length_off
	note G_4, 8
	snd_duty_env_len $40, $82, $80
	note G_4, 4
	note G_4, 4
	note G_4, 8
	snd_duty_env_len $40, $43, $80
	note G_4, 4
	note G_4, 4
	note G_4, 8
	snd_duty_env_len $40, $24, $80
	snd_length 4
	note G_4
	note G_4
	note G_4
	note G_4
	snd_length_off
	snd_end

Song06_Ch2:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $00, $C1, $80
	note A#3, 4
	note A#3, 4
	note A_3, 4
	note A#3, 12
	note A_3, 4
	note A#3, 4
	snd_duty_env_len $80, $A2, $80
	snd_length 8
	note D#4
	note D_4
	note C_4
	note D_4
	snd_length_off
	note A#3, 4
	snd_duty_env_len $D0, $53, $80
	rest 5
	snd_pan_left
	snd_length 4
	note G_3
	note A#3
	note D_4
	note F_3
	note A_3
	note C_4
	snd_length_off
	note F_4, 8
	snd_length 4
	note D#3
	note G_3
	note A#3
	note F_3
	note A_3
	snd_length_off
	note C_4, 3
	snd_pan_both
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $40, $C1, $80
	note A#3, 4
	note A#3, 4
	note A_3, 4
	note A#3, 12
	note A_3, 4
	note A#3, 4
	snd_duty_env_len $80, $A2, $80
	snd_length 8
	note D#4
	note D_4
	note C_4
	note D_4
	snd_length_off
	note A#3, 4
	snd_duty_env_len $D0, $53, $80
	rest 5
	snd_pan_right
	snd_length 4
	note G_3
	note A#3
	note D_4
	note F_3
	note A_3
	note C_4
	snd_length_off
	note F_4, 8
	snd_length 4
	note D#3
	note G_3
	note A#3
	note F_3
	note A_3
	snd_length_off
	note C_4, 3
	snd_pan_both
	snd_duty_env_len $40, $D1, $80
	note A#3, 4
	note A#3, 4
	note A#3, 4
	note A#3, 8
	snd_duty_env_len $40, $82, $80
	note A#3, 4
	note A#3, 4
	note A#3, 8
	snd_duty_env_len $40, $43, $80
	note A#3, 4
	note A#3, 4
	note A#3, 8
	snd_duty_env_len $40, $24, $80
	snd_length 4
	note A#3
	note A#3
	note A#3
	note A#3
	snd_length_off
	snd_end

Song06_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	snd_transpose_add 7
	snd_call 16, Song06_7C01
	snd_transpose 0
	snd_vol 2
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 5
	snd_vol 4
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 5
	snd_vol 4
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 5
	snd_vol 6
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 4
	snd_end

Song06_Ch4:
	snd_duty_env_len $50, $81, $80
	snd_call 16, Song06_7C2F
	snd_duty_env_len $50, $D1, $80
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 8
	snd_duty_env_len $50, $81, $80
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 8
	snd_duty_env_len $50, $41, $80
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 8
	snd_duty_env_len $50, $22, $80
	snd_length 4
	note NOISE_2
	note NOISE_2
	note NOISE_2
	note NOISE_2
	snd_length_off
	snd_end

Song07_Ch1:
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note D_4
	note G_3
	note G_3
	note E_4
	note G_3
	note G_3
	note F_4
	note G_3
	note G_4
	note G_3
	note G_3
	note A_4
	note G_3
	note G_3
	note C_5
	note G_3
	note D_5
	note G_3
	note G_3
	note D_5
	note G_3
	note G_3
	note D_5
	note G_3
	snd_length_off
	snd_duty_env_len $80, $A1, $80
	note D_5, 4
	snd_duty_env_len $80, $62, $80
	note D_5, 4
	snd_duty_env_len $80, $33, $80
	note D_5, 4
	snd_duty_env_len $80, $A1, $80
	note D_5, 4
	snd_duty_env_len $80, $62, $80
	note D_5, 4
	snd_duty_env_len $80, $33, $80
	note D_5, 4
	snd_duty_env_len $80, $A1, $80
	note D_5, 4
	snd_duty_env_len $80, $62, $80
	note D_5, 4
	snd_duty_env_len $80, $33, $80
	note D_5, 4
	snd_end

Song07_Ch2:
	snd_duty_env_len $80, $A1, $80
	snd_length 4
	note A#3
	note G_2
	note G_2
	note C_4
	note G_2
	note G_2
	note C_4
	note G_2
	note D_4
	note G_2
	note G_2
	note F_4
	note G_2
	note G_2
	note G_4
	note G_2
	note B_4
	note G_2
	note G_2
	note B_4
	note G_2
	note G_2
	note B_4
	note G_2
	snd_length_off
	snd_duty_env_len $80, $A1, $80
	note B_4, 4
	snd_duty_env_len $80, $62, $80
	note B_4, 4
	snd_duty_env_len $80, $33, $80
	note B_4, 4
	snd_duty_env_len $80, $A1, $80
	note B_4, 4
	snd_duty_env_len $80, $62, $80
	note B_4, 4
	snd_duty_env_len $80, $33, $80
	note B_4, 4
	snd_duty_env_len $80, $A1, $80
	note B_4, 4
	snd_duty_env_len $80, $62, $80
	note B_4, 4
	snd_duty_env_len $80, $33, $80
	note B_4, 4
	snd_end

Song07_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	note F_3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note A_3, 3
	rest 1
	note G_2, 3
	rest 1
	note A#3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_4, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note E_4, 3
	rest 1
	note G_2, 3
	rest 1
	note G_4, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_4, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_4, 3
	rest 1
	note G_2, 3
	rest 1
	snd_vol 2
	note G_4, 3
	rest 1
	snd_vol 4
	note G_4, 3
	rest 1
	snd_vol 6
	note G_4, 3
	rest 1
	snd_vol 2
	note G_4, 3
	rest 1
	snd_vol 4
	note G_4, 3
	rest 1
	snd_vol 6
	note G_4, 3
	rest 1
	snd_vol 2
	note G_4, 3
	rest 1
	snd_vol 4
	note G_4, 3
	rest 1
	snd_vol 6
	note G_4, 3
	rest 1
	snd_end

Song07_Ch4:
	snd_duty_env_len $50, $81, $40
	snd_call 5, Song02_6E39
	snd_vol 9
	note NOISE_2, 2
	note NOISE_2, 2
	note NOISE_3, 2
	note NOISE_3, 2
	note NOISE_4, 2
	note NOISE_4, 2
	note NOISE_1, 2
	note NOISE_1, 2
	snd_duty_env_len $50, $87, $40
	note NOISE_2, 32
	snd_end

Song08_Ch1:
	snd_duty_env_len $40, $A1, $80
	snd_vibrato_delay 2, 0, 2, 4
	snd_call 2, Song08_7836
	snd_transpose_add -2
	snd_call 2, Song08_7836
	snd_transpose 0
	snd_duty_env_len $40, $5F, $80
	note A_3, 32
	snd_end

Song08_7836:
	snd_duty_env_len $00, $A1, $80
	note C_4, 4
	snd_duty_env_len $00, $62, $80
	note C_4, 4
	snd_duty_env_len $00, $33, $80
	note C_4, 4
	snd_duty_env_len $00, $A1, $80
	note C_4, 4
	snd_duty_env_len $00, $62, $80
	note C_4, 4
	snd_duty_env_len $00, $33, $80
	note C_4, 4
	snd_duty_env_len $00, $A1, $80
	note C_4, 4
	snd_duty_env_len $00, $62, $80
	note C_4, 4
	snd_ret

Song08_Ch2:
	snd_duty_env_len $40, $A1, $80
	snd_vibrato_delay 2, 0, 2, 4
	snd_call 2, Song08_78B0
	snd_call 2, Song08_787F
	snd_duty_env_len $40, $5F, $80
	note C_3, 32
	snd_end

Song08_787F:
	snd_duty_env_len $00, $A1, $80
	note D#3, 4
	snd_duty_env_len $00, $62, $80
	note D#3, 4
	snd_duty_env_len $00, $33, $80
	note D#3, 4
	snd_duty_env_len $00, $A1, $80
	note D_3, 4
	snd_duty_env_len $00, $62, $80
	note D_3, 4
	snd_duty_env_len $00, $33, $80
	note D_3, 4
	snd_duty_env_len $00, $A1, $80
	note C#3, 4
	snd_duty_env_len $00, $62, $80
	note C#3, 4
	snd_ret

Song08_78B0:
	snd_duty_env_len $00, $A1, $80
	note F#3, 4
	snd_duty_env_len $00, $62, $80
	note F#3, 4
	snd_duty_env_len $00, $33, $80
	note F#3, 4
	snd_duty_env_len $00, $A1, $80
	note F_3, 4
	snd_duty_env_len $00, $62, $80
	note F_3, 4
	snd_duty_env_len $00, $33, $80
	note F_3, 4
	snd_duty_env_len $00, $A1, $80
	note E_3, 4
	snd_duty_env_len $00, $62, $80
	note E_3, 4
	snd_ret

Song08_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_3, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	snd_vol 4
	note F#2, 32
	snd_end

Song08_Ch4:
	snd_duty_env_len $50, $81, $80
	snd_call 7, Song02_6E39
	snd_vol 9
	note NOISE_2, 2
	note NOISE_2, 2
	note NOISE_3, 2
	note NOISE_3, 2
	note NOISE_4, 2
	note NOISE_4, 2
	note NOISE_1, 2
	note NOISE_1, 2
	snd_duty_env_len $50, $87, $40
	note NOISE_2, 32
	snd_end

Song09_Ch1:
	snd_vibrato_delay 2, 0, 2, 3
	snd_duty_env_len $00, $A1, $80
	note G_3, 4
	note A#3, 4
	note C_4, 4
	snd_call 2, Song09_79CB
	snd_call 1, Song09_79BA
	snd_call 1, Song09_79CB
	snd_duty_env_len $00, $97, $80
	note C_4, 32
	snd_end

Song09_79BA:
	snd_duty_env_len $00, $74, $80
	note C_4, 12
	note C_4, 12
	note C_4, 12
	note F_4, 12
	note F_4, 8
	note D#4, 8
	snd_ret

Song09_79CB:
	snd_duty_env_len $00, $72, $80
	note D#4, 4
	note D#4, 4
	note D#4, 4
	snd_duty_env_len $00, $75, $80
	note D#4, 24
	snd_duty_env_len $00, $72, $80
	note D_4, 4
	snd_duty_env_len $00, $75, $80
	note D_4, 12
	snd_duty_env_len $00, $72, $80
	note A#3, 4
	snd_duty_env_len $00, $75, $80
	note A#3, 8
	snd_ret

Song09_Ch2:
	snd_vibrato_delay 2, 0, 2, 3
	snd_duty_env_len $00, $63, $80
	snd_pan_right
	rest 3
	note G_3, 4
	note A#3, 4
	note C_4, 1
	snd_pan_both
	snd_call 2, Song09_7A2B
	snd_call 1, Song09_7A1A
	snd_call 1, Song09_7A2B
	snd_duty_env_len $00, $97, $80
	note G_3, 32
	snd_end

Song09_7A1A:
	snd_duty_env_len $00, $74, $80
	note G_3, 12
	note G_3, 12
	note G_3, 12
	note C_4, 12
	note C_4, 8
	note C_4, 8
	snd_ret

Song09_7A2B:
	snd_duty_env_len $00, $72, $80
	note A#3, 4
	note A#3, 4
	note A#3, 4
	snd_duty_env_len $00, $75, $80
	note A#3, 24
	snd_duty_env_len $00, $72, $80
	note G_3, 4
	snd_duty_env_len $00, $75, $80
	note G_3, 12
	snd_duty_env_len $00, $72, $80
	note F_3, 4
	snd_duty_env_len $00, $75, $80
	note F_3, 8
	snd_ret

Song09_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	rest 12
	snd_call 2, Song09_7A87
	snd_call 4, Song09_7A76
	snd_call 1, Song09_7A87
	note G#2, 32
	snd_end

Song09_7A76:
	note G#2, 3
	rest 1
	note G#2, 3
	rest 1
	note G#2, 3
	rest 1
	note G#2, 3
	rest 1
	snd_ret

Song09_7A87:
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note A#2, 3
	rest 1
	note A#2, 3
	rest 1
	note A#2, 3
	rest 1
	note A#2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	snd_ret

Song09_Ch4:
	snd_duty_env_len $80, $71, $80
	snd_vol 1
	rest 12
	snd_call 8, Song09_7ADB
	snd_duty_env_len $80, $77, $80
	note NOISE_2, 32
	snd_end

Song09_7ADB:
	snd_vol 7
	note NOISE_8, 4
	note NOISE_8, 4
	snd_vol 9
	note NOISE_2, 4
	snd_vol 7
	note NOISE_8, 4
	snd_vol 3
	note NOISE_3, 4
	snd_vol 7
	note NOISE_8, 4
	snd_vol 9
	note NOISE_2, 4
	snd_vol 3
	note NOISE_3, 4
	snd_ret

Song0A_Ch1:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $80, $B1, $80
	note E_5, 12
	note E_5, 4
	note D_5, 12
	note D_5, 4
	note C_5, 12
	snd_duty_env_len $80, $C4, $80
	note E_5, 8
	note D_5, 12
	snd_call 3, Song0A_7B30
	snd_duty_env_len $40, $A1, $80
	note C_2, 4
	note G_2, 4
	note C_3, 4
	note G_3, 4
	note C_2, 4
	note G_2, 4
	note C_3, 4
	note G_3, 4
	note C_2, 4
	snd_end

Song0A_7B30:
	snd_duty_env_len $00, $C1, $80
	note E_4, 12
	note E_4, 4
	note D_4, 12
	note D_4, 4
	note C_4, 12
	note E_4, 8
	snd_duty_env_len $80, $82, $80
	note C_5, 4
	note D_5, 4
	note E_5, 4
	snd_ret

Song0A_Ch2:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $80, $B1, $80
	note C_5, 12
	note C_5, 4
	note B_4, 12
	note B_4, 4
	note A_4, 12
	snd_duty_env_len $80, $C4, $80
	note C_5, 8
	note B_4, 12
	snd_call 3, Song0A_7B86
	snd_duty_env_len $40, $53, $80
	snd_pan_right
	rest 3
	note C_2, 4
	note G_2, 4
	note C_3, 4
	note G_3, 4
	snd_pan_left
	note C_2, 4
	note G_2, 4
	note C_3, 4
	note G_3, 4
	snd_pan_both
	note C_2, 4
	snd_end

Song0A_7B86:
	snd_duty_env_len $00, $C1, $80
	note G_3, 12
	note G_3, 4
	note B_3, 12
	note B_3, 4
	note A_3, 12
	note C_4, 8
	snd_duty_env_len $80, $82, $80
	note A_4, 4
	note B_4, 4
	note C_5, 4
	snd_ret

Song0A_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 4
	note G_4, 4
	rest 8
	note G_4, 3
	rest 1
	note G_4, 4
	rest 8
	note G_4, 3
	rest 1
	note F_4, 4
	rest 8
	note G_4, 7
	rest 1
	note G_4, 12
	snd_call 4, Song06_7C01
	snd_transpose_add 9
	snd_call 4, Song06_7C01
	snd_transpose_add -4
	snd_call 4, Song06_7C01
	snd_transpose_all 0
	note C_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_3, 3
	rest 1
	note G_3, 3
	rest 1
	note C_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_3, 3
	rest 1
	note G_3, 3
	rest 1
	note C_2, 4
	snd_end

Song06_7C01:
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_2, 3
	rest 1
	snd_ret

Song0A_Ch4:
	snd_duty_env_len $50, $81, $80
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	note NOISE_2, 8
	snd_call 14, Song06_7C2F
	snd_vol 11
	note NOISE_2, 4
	snd_end

Song06_7C2F:
	snd_vol 9
	note NOISE_8, 4
	snd_vol 5
	note NOISE_8, 4
	snd_vol 11
	note NOISE_2, 4
	snd_vol 6
	note NOISE_3, 4
	snd_ret

Song04_7C40:
	snd_duty_env_len $50, $81, $80
	note NOISE_10, 4
	snd_duty_env_len $50, $51, $80
	note NOISE_3, 4
	note NOISE_2, 4
	note NOISE_1, 4
	snd_duty_env_len $50, $72, $80
	note NOISE_5, 4
	snd_duty_env_len $50, $51, $80
	note NOISE_3, 4
	note NOISE_2, 4
	note NOISE_1, 4
	snd_ret

Sfx0F:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $730
	sfx_step $C, $730
	sfx_step $8, $730
	sfx_step $6, $730
	sfx_step $5, $730
	sfx_step $4, $730
	sfx_step $3, $730
	sfx_step $2, $730
	sfx_step $2, $730
	sfx_step $1, $730
	sfx_step $1, $730
	sfx_step $1, $730
	sfx_step $1, $730
	sfx_step $1, $730
	sfx_step $1, $730
	sfx_end

Sfx10:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $750
	sfx_step $F, $750
	sfx_step $E, $750
	sfx_step $E, $750
	sfx_step $D, $750
	sfx_step $C, $750
	sfx_step $B, $750
	sfx_step $A, $750
	sfx_step $8, $750
	sfx_step $4, $750
	sfx_step $2, $750
	sfx_end

SfxUnused_7C9D:
	sfx_header $F0, $08, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $5, $5A0
	sfx_step $5, $3DC
	sfx_step $4, $5A0
	sfx_step $4, $3DC
	sfx_step $3, $5A0
	sfx_step $3, $3DC
	sfx_step $2, $5A0
	sfx_step $2, $3DC
	sfx_step $1, $5A0
	sfx_step $1, $3DC
	sfx_end

Sfx03:
	sfx_header $C0, $07, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $78E
	sfx_step $F, $77F
	sfx_step $F, $787
	sfx_step $F, $78C
	sfx_step $F, $782
	sfx_step $F, $77F
	sfx_step $F, $786
	sfx_step $F, $78E
	sfx_step $F, $783
	sfx_end

Sfx04:
	sfx_header $B3, $8A, $46	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $771
	sfx_step $C, $771
	sfx_step $F, $771
	sfx_step $C, $771
	sfx_step $A, $7B7
	sfx_end

Sfx0D:
	sfx_header $40, $0F, $02	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $2, $700
	sfx_step $7, $700
	sfx_step $F, $740
	sfx_step $F, $780
	sfx_end

Sfx07:
	sfx_header $40, $F0, $44	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $090
	sfx_step $F, $090
	sfx_step $F, $160
	sfx_step $F, $150
	sfx_step $F, $140
	sfx_step $E, $130
	sfx_step $D, $120
	sfx_step $B, $110
	sfx_step $9, $100
	sfx_step $5, $100
	sfx_step $1, $100
	sfx_end

Sfx08:
	sfx_header $32, $08, $06	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $16E
	sfx_step $E, $17A
	sfx_step $D, $17A
	sfx_step $C, $17A
	sfx_step $B, $17A
	sfx_step $A, $17A
	sfx_step $9, $16E
	sfx_step $8, $17A
	sfx_step $7, $17A
	sfx_step $6, $16E
	sfx_step $5, $17A
	sfx_step $4, $16E
	sfx_step $3, $17A
	sfx_end

Sfx09:
	sfx_header $71, $08, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $600
	sfx_step $F, $620
	sfx_step $F, $640
	sfx_step $F, $660
	sfx_step $E, $680
	sfx_step $E, $6A0
	sfx_step $D, $6C0
	sfx_step $D, $6E0
	sfx_step $C, $700
	sfx_step $C, $740
	sfx_step $B, $780
	sfx_step $B, $7C0
	sfx_end

Sfx0E:
	sfx_header $A2, $08, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_end

Sfx0A:
	sfx_header $50, $F3, $08	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $C, $080
	sfx_step $C, $271
	sfx_end

Sfx06:
	sfx_header $80, $60, $8F	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $B, $033
	sfx_step $B, $031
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

SfxUnused_7D75:
	sfx_header $40, $50, $83	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $8, $001
	sfx_step $8, $002
	sfx_step $8, $003
	sfx_step $8, $004
	sfx_end

Sfx05:
	sfx_header $B4, $AF, $16	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $C, $702
	sfx_step $9, $201
	sfx_step $6, $100
	sfx_end

Sfx0C:
	sfx_header $00, $F0, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $6FF
	sfx_step $F, $6DD
	sfx_step $F, $6BB
	sfx_step $F, $699
	sfx_step $F, $677
	sfx_step $F, $655
	sfx_step $F, $633
	sfx_step $F, $611
	sfx_step $E, $5FF
	sfx_step $E, $5DD
	sfx_step $D, $5BB
	sfx_step $D, $599
	sfx_step $C, $577
	sfx_step $C, $555
	sfx_step $B, $533
	sfx_step $B, $511
	sfx_step $A, $4FF
	sfx_step $A, $4DD
	sfx_step $9, $4BB
	sfx_step $9, $499
	sfx_step $8, $477
	sfx_step $8, $455
	sfx_step $7, $433
	sfx_step $7, $411
	sfx_step $6, $3FF
	sfx_step $6, $3DD
	sfx_step $5, $3BB
	sfx_step $5, $399
	sfx_step $4, $377
	sfx_step $4, $355
	sfx_step $3, $333
	sfx_step $3, $311
	sfx_step $2, $2FF
	sfx_step $2, $2DD
	sfx_step $2, $2BB
	sfx_step $1, $299
	sfx_step $1, $277
	sfx_step $0, $255
	sfx_step $1, $233
	sfx_step $0, $211
	sfx_step $1, $1FF
	sfx_end

Sfx02:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $760
	sfx_step $6, $760
	sfx_step $5, $760
	sfx_step $5, $760
	sfx_step $4, $760
	sfx_step $3, $760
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
