; Croc (UE) - sound driver and data (a Rare driver, DKL2 line)
; Bank $0D ($44F0-$77A0) and the bank-0 interface ($3E20-$3E43).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "Croc_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "Croc_macros.inc"

SECTION "Croc sound interface", ROM0[$3E20]


SndStopMusic:
	xor a	; song 0: all channels off
	jr SndPlaySongA

SndPlayLevelSong:
	ld a,[wLevelSong]

SndPlaySongA:
	ld b,a
	ld a,$0D	; rst $18: map bank a, returns the old bank in a
	rst $18
	call SndPlaySong
	rst $18	; map the old bank back
	ret

SndStopAllBank0:
	ld a,$0D
	rst $18
	call SndStopAll
	rst $18
	ret

SndUpdateSfxBank0:
	ld a,[wSfxPaused]	; no SFX while wSfxPaused
	and a
	ret nz
	ld a,$0D
	rst $18
	call SndUpdateSfxRequests
	rst $18
	ret

SECTION "Croc sound driver", ROMX[$44F0], BANK[$0D]

SndBankByte:
	db $01	; the bank byte of the DKL2 driver, kept although the block is in bank $0D

SndJumpTable:
	jp SndInitSong	; a = song
	jp SndUpdate	; once per frame
	jp SndInitHardware	; (not called: SndInitSong calls it)

SndStartSfx:
	ld h,b	; b = channel page, a = SFX number (bit 0 is only a flag)
	ld l,CH_SFX_ON
	ld [hl],a	; CH_SFX_ON = number (nonzero = playing)
	and $FE
	ld l,a
	ld h,$00
	ld de,TblSfx
	add hl,de
	ld a,[hl+]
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
	ld a,[hl+]
	add [hl]
	ld [hl+],a
	jr nc,SfxEffects	; no overflow: effects only
	dec [hl]	; CH_SFX_LEN -= 1
	ret nz
	ld l,CH_SFX_PTR
	ld a,[hl+]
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
	add a
	add LOW(TblPeriod)
	ld e,a
	adc HIGH(TblPeriod)
	sub e
	ld d,a
	ld a,[de]
	ld l,CH_SFX_FREQ_LO
	ld [hl+],a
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
	ld a,[hl+]
	srl a
	adc $00
	ld [hl],a
	ld l,CH_SFX_FIX_LEN
	ld a,[hl]
	and a
	jr nz,SfxNote_Start	; fixed length?
	ld l,CH_SFX_PTR
	ld a,[hl+]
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
	add LOW(TblSfxCmd)
	ld e,a
	ld d,HIGH(TblSfxCmd)
	ld a,[de]
	ld c,a
	inc e
	ld a,[de]
	ld b,a
	push bc	; jump to the handler with de = pointer
	ld l,CH_SFX_PTR
	ld a,[hl+]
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
	ld a,[hl-]
	and a
	ld a,[hl+]
	jr z,SfxSlide_Add
	dec [hl]
	cpl
	inc a

SfxSlide_Add:
	ld e,a
	add a
	sbc a
	ld d,a
	ld l,CH_SFX_FREQ_LO
	ld a,[hl]
	add e
	ld [hl+],a
	ld a,[hl]
	adc d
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
	ld a,[hl-]
	ld [hl-],a
	ld a,[hl]
	add a
	sbc a
	ld b,a
	ld a,[hl]
	ld l,CH_SFX_FREQ_LO
	add [hl]
	ld [hl+],a
	ld a,[hl]
	adc b
	ld [hl],a
	ld l,CH_REG_MASK
	ld a,[hl]
	or $0C
	ld [hl],a
	ld l,CH_SFX_VIB_COUNT
	dec [hl]
	jp nz,SfxWriteRegs
	dec l
	ld a,[hl+]
	ld [hl+],a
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
	ld [hl+],a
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
	ld [hl-],a
	ld a,[hl-]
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
	ld [hl+],a
	ld a,[de]
	inc de
	ld [hl],a
	ld a,[de]
	inc de
	ld l,CH_SFX_SLIDE_STEP
	ld [hl+],a
	ld a,[de]
	ld [hl],a
	jr SfxCmd_Next

SfxCmd_Vibrato:
	ld l,CH_SFX_VIB_LEN
	ld a,[de]
	inc de
	ld [hl+],a
	srl a
	ld [hl+],a
	ld a,[de]
	inc de
	cpl
	inc a
	ld [hl+],a
	ld a,[de]
	inc de
	ld [hl+],a
	ld a,[de]
	ld [hl],a
	jr SfxCmd_Next

SfxCmd_Sweep:
	ld a,[de]
	ldh [rNR10],a
	jr SfxCmd_Next

SndInitSong:
	ld c,a	; a = song number
	ld a,$08	; NR10 for channel 1 music: sweep off
	ld [wSndSweep],a
	call SndInitHardware
	xor a
	ld b,a
	ld hl,TblSongTempo	; TblSongTempo
	add hl,bc
	ld [wSndTempoAcc],a
	ld a,[hl]
	ld [wSndTempo],a	; wSndTempo = TblSongTempo[a]
	ld a,c
	ld l,c
	ld h,$00
	add hl,hl	; TblSong + 8 * a
	add hl,hl
	add hl,hl
	ld bc,TblSong	; TblSong + 8 * song
	add hl,bc
	ld e,l
	ld d,h
	ld b,a
	ld h,HIGH(wSndCh1)

SndInitSong_Loop:
	ld l,$00

SndInitSong_Clear:
	xor a
	ld [hl+],a
	ld a,l	; clear fields $00-$64 (also the SFX fields)
	cp $65
	jr nz,SndInitSong_Clear
	ld l,CH_MUS_PTR
	ld a,[de]
	inc de
	ld [hl+],a
	ld a,[de]
	inc de
	ld [hl+],a
	ld a,b
	ld l,CH_MUS_ON
	ld [hl],a	; CH_MUS_ON = song number (0 = off)
	ld l,CH_MUS_LEN
	ld [hl],a	; CH_MUS_LEN = song number: the first note comes after that many ticks
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndInitSong_Loop
	ret

SndUpdate:
	ld hl,wSndTempo	; wSndTempoAcc += wSndTempo; wSndTick = carry << 7
	ld a,[hl-]
	add [hl]
	ld [hl+],a
	inc hl
	rra
	ld [hl],a
	ld h,HIGH(wSndCh1)

SndUpdate_ChLoop:
	ld l,CH_MUS_ON
	ld a,[hl]
	and a
	jr z,SndUpdate_Sfx
	ld a,[wMusicPaused]	; music paused?
	and a
	call z,MusUpdate

SndUpdate_Sfx:
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	jr z,SndUpdate_Next
	ld a,[wSfxPaused]	; SFX paused?
	and a
	call z,SfxUpdate

SndUpdate_Next:
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndUpdate_ChLoop

SndUpdate_Output:
	ld de,rNR11	; write the changed registers of each channel
	ld h,HIGH(wSndCh1)

SndUpdate_OutLoop:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,SndUpdate_Out2
	ld a,[hl]
	ld [de],a

SndUpdate_Out2:
	inc e
	inc l
	rr c
	jr nc,SndUpdate_Out3
	ld a,[hl]
	ld [de],a

SndUpdate_Out3:
	inc e
	inc l
	rr c
	jr nc,SndUpdate_Out4
	ld a,[hl]
	ld [de],a

SndUpdate_Out4:
	inc e
	inc l
	rr c
	jr nc,SndUpdate_OutNext
	ld a,[hl+]
	or [hl]
	ld [hl],$00
	ld [de],a

SndUpdate_OutNext:
	inc e
	inc e
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndUpdate_OutLoop
	ld a,[wSndCh1+CH_SFX_ON]	; no SFX on channel 1:
	and a
	ret nz
	ld a,[wSndSweep]
	ldh [rNR10],a	; NR10 = music sweep
	ret

MusUpdate:
	ld a,[wSndTick]	; h = channel page
	cp $80	; no tick this frame: effects only
	jp c,MusNoTick	; no tick this frame
	ld l,CH_MUS_LEN
	dec [hl]
	ret nz	; note not over
	ld l,CH_SLIDE_SPEED	; a new note cancels the slide
	ld [hl],$00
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
	add a
	add LOW(TblMusCmd)
	ld l,a
	ld h,HIGH(TblMusCmd)
	ld a,[hl+]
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
	cp $BC	; $BC and up: MusNote_High (only a ret)
	call nc,MusNote_High

MusPlayNote:
	ld l,CH_TRANSPOSE2	; CH_TRANSPOSE2 is never written: always 0
	add [hl]
	ld l,CH_TRANSPOSE
	add [hl]
	add a
	add LOW(TblPeriod)
	ld c,a
	adc HIGH(TblPeriod)
	sub c
	ld b,a
	ld a,[bc]
	ld l,CH_FREQ_LO
	ld [hl+],a
	inc bc
	ld a,[hl]
	and $40
	ld [hl],a
	ld a,[bc]
	or [hl]
	ld [hl],a
	ld l,CH_VOL_ALT	; volume alternation (CH_VOL_ALT is never set, see doc)
	ld a,[hl]
	swap a
	jr z,MusNote_NoAlt
	ld [hl],a
	ld l,CH_VOL
	and $F0
	ld [hl+],a
	jr MusNote_SetVol

MusNote_NoAlt:
	ld l,CH_VOL_SET
	ld a,[hl-]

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
	adc $00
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

MusNote_High:
	ret

MusSlide:
	ld l,CH_VOL
	ld a,[hl]
	and a
	ret z

MusSlide_On:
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
	ld [hl+],a
	dec [hl]	; count
	jr nz,MusSlide_Count
	xor a
	ld [bc],a

MusSlide_Count:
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
	add [hl]
	ld [hl+],a
	ld a,[hl]
	adc c
	and $07	; bug? clears the length-enable bit 6
	ld [hl],a
	ld l,CH_REG_MASK
	ld a,[hl]
	or $0C
	ld [hl],a
	ret

MusVibrato:
	ld l,CH_VOL
	ld a,[hl]
	and a
	ret z

MusVibrato_On:
	ld l,CH_VIB_LEN
	ld a,[hl+]
	and a
	ret z
	dec [hl]
	ret nz
	inc l
	ld a,[hl-]
	ld [hl+],a
	inc l
	ld a,[hl]
	add a	; sign-extend step
	sbc a
	ld b,a
	ld a,[hl]
	ld l,CH_FREQ_LO
	add [hl]
	ld [hl+],a
	ld a,[hl]
	adc b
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
	ld [hl-],a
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
	ld l,CH_LEGATO
	ld a,[hl+]	; legato: only the first note is triggered
	and a
	jr z,MusTriggerRegs_Trigger
	ld a,[hl]
	and a
	jr z,MusTriggerRegs_NoTrigger
	dec [hl]
	jr MusTriggerRegs_Trigger

MusTriggerRegs_NoTrigger:
	ld l,CH_REG_MASK	; later notes: frequency only, no trigger
	ld [hl],$0C
	jr MusWriteRegs

MusTriggerRegs_Trigger:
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
	ld a,[hl+]
	ld [de],a
	inc e
	ld b,$0F
	ld a,c
	and a
	jr nz,WriteRegImage_NoDacOff	; volume 0: clear bit 3
	res 3,b	; volume 0: DAC off

WriteRegImage_NoDacOff:
	ld a,[hl+]
	and b
	or c
	ld [de],a
	inc e
	ld a,[hl+]
	ld [de],a
	inc e
	ld a,[hl+]
	ld [de],a
	ret

MusCmd_Slide:
	ld h,b
	ld a,[de]
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SLIDE_TIMER
	ld [hl+],a
	inc de
	ld a,[de]
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_STEP
	ld [hl+],a
	inc de
	ld a,[de]
	ld [hl+],a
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
	ld [hl-],a
	ld [hl],$01
	dec l
	ld a,[de]
	inc de
	ld [hl-],a
	xor a
	ld [hl-],a
	ld a,[de]
	inc de
	ld [hl-],a
	ld [hl],$01
	ret

MusCmd_Wave:
	push bc
	ld a,[de]
	call SndLoadWave
	pop hl
	inc de
	ret

MusCmd_End:
	ld h,b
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
	ld h,d
	ld l,e
	ld a,[hl+]
	ld e,[hl]
	ld d,a
	ld h,b
	ret

MusCmd_JumpBack:
	ld h,b
	ld a,[de]
	add e
	ld e,a
	ld a,$FF
	adc d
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
	ld [hl+],a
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

MusCmd_Duty40:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	ld [hl+],a
	inc de
	inc l
	ld [hl],$40	; writes CH_FREQ_LO (probably meant CH_FREQ_HI); the next note overwrites it
	ret

MusCmd_DutyEnvB:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	inc de
	ld [hl+],a
	ld a,[de]
	inc de
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI	; leaves l = CH_FREQ_HI (no effect)
	ret

MusCmd_DutyEnv:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	inc de
	ld [hl+],a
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

MusCmd_Call5:
	ld c,$05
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
	ld h,b
	ld l,CH_STACK
	ld a,[hl]
	add $05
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
	ld [hl+],a
	ld a,[de]
	ld [hl],a
	ld d,a
	ld e,c
	ret

MusCmd_Ret:
	ld h,b
	ld l,CH_STACK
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
	inc de
	ld l,CH_STACK
	ld a,[hl]
	sub $05
	ld [hl],a
	ret

MusCmd_LegatoOff:
	ld a,$00
	ld h,b
	ld l,CH_LEGATO
	ld [hl+],a
	ld [hl],a
	jr SetFixedLength	; legato off also sets CH_FIX_LEN = 0

MusCmd_Legato:
	ld h,b
	ld l,CH_LEGATO
	ld a,[hl]
	and a	; already legato: a = CH_LEGATO (1)
	jr nz,SetFixedLength
	ld a,$01
	ld [hl+],a	; CH_LEGATO = CH_LEGATO_FIRST = 1
	ld [hl],a
	jr SetFixedLength	; and a fixed length of 1

MusCmd_Length0:
	ld a,$00
	jr SetFixedLength

MusCmd_Length1:
	ld a,$01
	jr SetFixedLength

MusCmd_Length2:
	ld a,$02
	jr SetFixedLength

MusCmd_Length3:
	ld a,$03
	jr SetFixedLength

MusCmd_Length4:
	ld a,$04
	jr SetFixedLength

MusCmd_Length5:
	ld a,$05
	jr SetFixedLength

MusCmd_Length6:
	ld a,$06
	jr SetFixedLength

MusCmd_Length7:
	ld a,$07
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

MusCmd_VibratoDelay:
	call MusCmd_Vibrato
	ld a,[de]
	inc de
	ld [bc],a
	ld l,CH_VIB_TIMER
	ld [hl],a
	ret

MusCmd_VibratoOff:
	xor a
	jr SetVibrato

MusCmd_Vibrato:
	ld a,[de]
	inc de

SetVibrato:
	ld h,b
	ld l,CH_VIB_LEN
	ld [hl+],a
	and a
	ret z
	ld c,CH_VIB_COUNT
	srl a
	adc $00
	ld [bc],a
	inc c
	ld a,[de]
	inc de
	ld [hl+],a
	ld [hl+],a
	ld [bc],a
	ld a,[de]
	inc de
	ld [hl],a
	ld l,CH_VIB_STEP_INIT
	ld [hl],a
	ret
	ld h,b
	ld a,[de]
	ld l,CH_TRANSPOSE2
	ld [hl],a
	inc de
	ret

MusCmd_Vol0:
	ld a,$00
	jr SetVolume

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

MusCmd_Vol13:
	ld a,$D0
	jr SetVolume

MusCmd_Vol14:
	ld a,$E0
	jr SetVolume

MusCmd_Vol15:
	ld a,$F0

SetVolume:
	ld h,b
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_VOL_ALT
	ld [hl],$00
	ret

MusCmd_Tempo:
	ld h,b
	ld a,[de]
	ld [wSndTempo],a
	inc de
	ret

MusCmd_Transpose:
	ld h,b
	ld a,[de]
	ld l,CH_TRANSPOSE
	ld [hl],a
	inc de
	ret

SndInitHardware:
	xor a
	ldh [rNR52],a
	ldh [rNR51],a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$77
	ldh [rNR50],a
	ld a,$10
	ret

SndLoadWave:
	ld l,a
	xor a
	ld h,a
	ld bc,TblWave
	add hl,bc
	ld bc,_AUD3WAVERAM
	ldh [rNR30],a
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	inc c
	ld a,[hl+]
	ld [bc],a
	ld a,$80
	ldh [rNR30],a
	ret

TblPanMask_Unused:	; DKL2's TblPanMask; no panning command here, nothing reads it
	db $EE, $DD, $BB, $77

TblWave:	; 10 waves of 16 bytes; snd_wave takes 16 * wave
	db $01, $23, $45, $67, $89, $AB, $CD, $EF, $FE, $DC, $BA, $98, $76, $54, $32, $10	; 0
	db $02, $46, $8A, $CE, $EC, $A8, $64, $20, $02, $46, $8A, $CE, $EC, $A8, $64, $20	; 1
	db $00, $00, $00, $00, $00, $00, $00, $00, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF	; 2
	db $10, $27, $33, $35, $27, $23, $28, $27, $EE, $27, $27, $DC, $27, $DD, $28, $F0	; 3
	db $00, $00, $00, $00, $FF, $FF, $FF, $FF, $00, $00, $00, $00, $FF, $FF, $FF, $FF	; 4
	db $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF	; 5
	db $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00	; 6
	db $00, $11, $22, $33, $44, $55, $66, $77, $88, $99, $AA, $BB, $CC, $DD, $EE, $FF	; 7
	db $FF, $EE, $DD, $CC, $BB, $AA, $99, $88, $77, $66, $55, $44, $33, $22, $11, $00	; 8
	db $FF, $00, $EE, $11, $DD, $22, $CC, $33, $BB, $44, $AA, $55, $99, $66, $88, $77	; 9

TblPeriod:	; note $80 + n: NRx3/NRx4 period (n = $41-$4F: channel 4 noise presets)
	dw $0000, $002D, $009C, $0104, $0168, $01C0, $021C, $0270	; $80
	dw $02C1, $030C, $0354, $0395, $03D4, $0414, $044C, $0482	; $88
	dw $04B4, $04E4, $050D, $053A, $0562, $0587, $05AB, $05CD	; $90
	dw $05EC, $060A, $0626, $0641, $0659, $0672, $0687, $069C	; $98
	dw $06B1, $06C4, $06D6, $06E6, $06F6, $0705, $0713, $0720	; $A0
	dw $072D, $0739, $0744, $074F, $0759, $0762, $076B, $0773	; $A8
	dw $077B, $0782, $078A, $0790, $0797, $079C, $07A2, $07A7	; $B0
	dw $07AC, $07B1, $07B5, $07B9, $07BD, $001F, $0000, $0000	; $B8
	dw $0000, $0001, $0005, $0011, $0011, $0051, $0051, $0060	; $C0
	dw $0060, $0061, $0070, $0062, $0079, $007A, $006E, $007D	; $C8

SndPad_4BC8:	; not referenced
	ds 58, $00

TblSfxCmd:	; SFX command bytes $00, $02, $04, $06, $08
	dw SfxCmd_End, SfxCmd_DutyEnvLen, SfxCmd_Vibrato, SfxCmd_Slide, SfxCmd_Sweep

TblMusCmd:	; music commands $00-$38
	dw MusCmd_End	; $00 snd_end
	dw MusCmd_Jump	; $01 snd_jump
	dw MusCmd_JumpBack	; $02 snd_jump_back
	dw MusCmd_DutyEnv	; $03 snd_duty_env
	dw MusCmd_DutyEnvB	; $04 snd_duty_env_b
	dw MusCmd_Wave	; $05 snd_wave
	dw MusCmd_Call	; $06 snd_call
	dw MusCmd_Ret	; $07 snd_ret
	dw MusCmd_Legato	; $08 snd_legato
	dw MusCmd_LegatoOff	; $09 snd_legato_off
	dw MusCmd_Env	; $0A snd_env
	dw MusCmd_Duty	; $0B snd_duty
	dw MusCmd_Duty40	; $0C snd_duty_40
	dw MusCmd_Length	; $0D snd_length
	dw MusCmd_Vibrato	; $0E snd_vibrato
	dw MusCmd_VibratoOff	; $0F snd_vibrato_off
	dw MusCmd_Slide	; $10 snd_slide
	dw MusCmd_SlideShort	; $11 snd_slide_short
	dw MusCmd_Tempo	; $12 snd_tempo
	dw MusCmd_Transpose	; $13 snd_transpose
	dw MusCmd_VibratoDelay	; $14 snd_vibrato_delay
	dw MusCmd_Duty12Env	; $15 snd_duty12_env
	dw MusCmd_Duty25Env	; $16 snd_duty25_env
	dw MusCmd_Duty50Env	; $17 snd_duty50_env
	dw MusCmd_Vol0	; $18 snd_vol_0
	dw MusCmd_Vol1	; $19 snd_vol_1
	dw MusCmd_Vol2	; $1A snd_vol_2
	dw MusCmd_Vol3	; $1B snd_vol_3
	dw MusCmd_Vol4	; $1C snd_vol_4
	dw MusCmd_Vol5	; $1D snd_vol_5
	dw MusCmd_Vol6	; $1E snd_vol_6
	dw MusCmd_Vol7	; $1F snd_vol_7
	dw MusCmd_Vol8	; $20 snd_vol_8
	dw MusCmd_Vol9	; $21 snd_vol_9
	dw MusCmd_Vol10	; $22 snd_vol_10
	dw MusCmd_Vol11	; $23 snd_vol_11
	dw MusCmd_Vol12	; $24 snd_vol_12
	dw MusCmd_Vol13	; $25 snd_vol_13
	dw MusCmd_Vol14	; $26 snd_vol_14
	dw MusCmd_Vol15	; $27 snd_vol_15
	dw MusCmd_Length0	; $28 snd_length_0
	dw MusCmd_Length1	; $29 snd_length_1
	dw MusCmd_Length2	; $2A snd_length_2
	dw MusCmd_Length3	; $2B snd_length_3
	dw MusCmd_Length4	; $2C snd_length_4
	dw MusCmd_Length5	; $2D snd_length_5
	dw MusCmd_Length6	; $2E snd_length_6
	dw MusCmd_Length7	; $2F snd_length_7
	dw MusCmd_Length8	; $30 snd_length_8
	dw MusCmd_Call1	; $31 snd_call_1
	dw MusCmd_Call2	; $32 snd_call_2
	dw MusCmd_Call3	; $33 snd_call_3
	dw MusCmd_Call4	; $34 snd_call_4
	dw MusCmd_Call5	; $35 snd_call_5
	dw MusCmd_Call6	; $36 snd_call_6
	dw MusCmd_Call8	; $37 snd_call_8
	dw MusCmd_Call16	; $38 snd_call_16

TblSfx:	; SFX number / 2 (21 SFX)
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

Sfx01:
	sfx_header $80, $80, $F7, $83
	sfx_vibrato $02, $14, $01, $01
	note C_5
	note G_5
	note C_6
	note G_6
	sfx_end

Sfx02:
	sfx_header $80, $80, $F9, $85
	sfx_vibrato $02, $3C, $01, $01
	note F_6
	note B_6
	sfx_end

Sfx03:
	sfx_header $80, $80, $F7, $83
	sfx_vibrato $02, $14, $01, $01
	note C_5
	sfx_duty_env_len $80, $A7, $83
	note G_5
	sfx_duty_env_len $40, $77, $83
	note C_6
	sfx_duty_env_len $00, $37, $83
	note G_6
	sfx_end

Sfx04:
	sfx_header $80, $80, $F7, $82
	sfx_vibrato $02, $23, $01, $01
	note C_6
	sfx_duty_env_len $80, $F4, $81
	note C_6
	sfx_duty_env_len $80, $A4, $81
	note C_6
	sfx_duty_env_len $80, $C4, $81
	note C_6
	sfx_duty_env_len $80, $64, $81
	note C_6
	sfx_duty_env_len $80, $84, $81
	note C_6
	sfx_duty_env_len $80, $33, $82
	sfx_end

Sfx05:
	sfx_header $80, $80, $F9, $80
	sfx_sweep $5B
	note C_2, 3
	sfx_sweep $4B
	note A_3, 5
	sfx_end

Sfx06:
	sfx_header $80, $00, $F9, $80
	sfx_sweep $2F
	note G#5, 1
	note C_6, 2
	rest 2
	note D#5, 1
	note F_5, 2
	rest 2
	note D_5, 2
	rest 2
	note C_5, 2
	sfx_end

Sfx07:
	sfx_header $80, $00, $F9, $82
	sfx_sweep $2F
	note C_6
	rest
	note F_5
	rest
	note D_5
	rest
	note C_5
	rest
	note F_4
	rest
	note C_4
	sfx_end

Sfx08:
	sfx_header $80, $00, $FF, $80
	sfx_sweep $DB
	note G#2, 1
	note C_3, 3
	rest 2
	note D_2, 1
	note E_2, 2
	rest 2
	note C_2, 1
	note D#2, 2
	rest 2
	note C_2, 1
	note D_2, 2
	rest 2
	note C#2, 3
	rest 3
	note C#2, 2
	rest 2
	note C_2, 4
	sfx_end

Sfx09:
	sfx_header $80, $40, $F9, $83
	sfx_sweep $4B
	sfx_vibrato $07, $14, $01, $02
	note C_5
	note F_4
	note D_4
	note C_4
	note F_3
	sfx_end

Sfx10:
	sfx_header $80, $00, $F9, $83
	sfx_vibrato $02, $44, $01, $01
	note E_3
	note B_3
	note C_3
	note C_2
	sfx_end

Sfx11:
	sfx_header $80, $80, $F9, $87
	sfx_sweep $97
	note F#4
	sfx_end

Sfx12:
	sfx_header $80, $80, $F7, $83
	sfx_vibrato $03, $14, $01, $02
	note D_5
	note A#5
	sfx_end

Sfx13:
	sfx_header $C0, $00, $F1, $81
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

Sfx14:
	sfx_header $C0, $80, $F1, $83
	note C#2
	sfx_duty_env_len $80, $B1, $83
	note C#2
	sfx_duty_env_len $80, $72, $83
	note C#2
	sfx_end

Sfx15:
	sfx_header $C0, $80, $F1, $80
	note C_3, 1
	sfx_duty_env_len $80, $E3, $80
	sfx_vibrato $03, $1A, $02, $01
	note D_3, 64
	sfx_end

Sfx16:
	sfx_header $C0, $80, $F1, $80
	note D#3, 6
	rest 2
	note B_2, 6
	rest 2
	note G_2, 6
	sfx_end

Orphan_4E07:	; not referenced: the tail of Sfx16, cut off by its sfx_end ($80 -> $00)
	db $02, $84, $06, $00	; (rest) 2, note E_2, 6, sfx_end

Sfx17:
	sfx_header $C0, $80, $F1, $85
	note E_6
	note C_6
	note A_5
	note C#6
	note A#5
	sfx_duty_env_len $40, $81, $81
	note C_6
	note A_5
	note C#6
	note A#5
	sfx_duty_env_len $00, $81, $81
	note C_6
	note A_5
	note C#6
	note A#5
	sfx_end

Sfx18:
	sfx_header $D0, $8F, $FC, $8F
	sfx_vibrato $04, $04, $05, $64
	note E_3
	note B_3
	note G_4
	note B_5
	sfx_end

Sfx19:
	sfx_header $C0, $80, $F8, $81
	note F_3
	note F_4
	note F_5
	note C_6
	note F_6
	sfx_end

Sfx20:
	sfx_header $80, $80, $FB, $80
	sfx_sweep $CF
	note G_3, 2
	note B_3, 2
	note E_4, 2
	note C_5, 1
	note A_5, 1
	note F_6, 1
	sfx_end

Sfx21:
	sfx_header $80, $80, $F9, $80
	note A_3, 2
	note E_4, 2
	note A_5, 1
	note F_6, 1
	sfx_end

TblSongTempo:	; tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
	db $00, $80, $88, $AC, $96, $96, $80, $80	; 0
	db $80, $80, $84, $90, $8C	; 8

Sub_4E6A:
	snd_legato
	note D_5
	note E_5
	note G_5
	snd_ret
Sub_4E6F:
	snd_legato
	note C_5
	note D#5
	note G#5
	snd_ret
Sub_4E74:
	snd_legato
	note D_5
	note F_5
	note G#5
	snd_ret
Sub_4E79:
	snd_legato
	note D_5
	note F_5
	note A_5
	note D_6
	snd_ret
Sub_4E7F:
	snd_legato
	note D_5
	note D#5
	note G_5
	snd_ret

TblSong:	; channel 1-4 sequences ($0000 = see doc)
	dw $0000, $0000, $0000, $0000	; 0
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; 1
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, $0000	; 2
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, $0000	; 4
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, $0000	; 6
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, $0000	; 9
	dw Song10_Ch1, Song10_Ch2, Song10_Ch3, $0000	; 10
	dw Song11_Ch1, Song11_Ch2, Song11_Ch3, Song11_Ch4	; 11
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12

Sub_4EEC:
	rest 16
	note F#5, 20
	rest 4
	note F#5, 8
	note E_5, 2
	rest 2
	note F#5, 4
	rest 16
	note G#5, 8
	note A_5, 8
	note C#5, 8
	rest 8
	note C#5, 8
	note B_4, 2
	rest 2
	note C#5, 4
	rest 16
	note C#5, 8
	note E_5, 8
	note F#5, 8
	rest 8
	note F#5, 8
	note E_5, 2
	rest 2
	note F#5, 4
	rest 16
	note G#5, 8
	note A_5, 8
	note C#5, 8
	rest 8
	note C#5, 8
	note B_4, 2
	rest 2
	note C#5, 4
	rest 8
	snd_ret

Sub_4F33:
	note E_6, 12
	note D_6, 12
	note C#6, 8
	note B_5, 12
	note C#6, 12
	note A_5, 8
	note E_6, 12
	note D_6, 12
	note C#6, 8
	note A_5, 16
	note B_5, 16
	note G#5, 40
	note A_5, 16
	note B_5, 8
	note C#6, 56
	rest 8
	snd_ret

Sub_4F54:
	snd_call_4 Sub_515C
	snd_legato_off
	rest 4
	snd_call_1 Sub_5163
	snd_legato_off
	rest 24
	snd_call_2 Sub_515C
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_5 Sub_5169
	snd_legato_off
	rest 4
	snd_call_1 Sub_5169
	snd_legato_off
	rest 24
	snd_call_3 Sub_5169
	snd_legato_off
	snd_call_4 Sub_515C
	snd_legato_off
	rest 4
	snd_call_1 Sub_5163
	snd_legato_off
	rest 24
	snd_call_2 Sub_515C
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_5 Sub_5169
	snd_legato_off
	rest 4
	snd_call_1 Sub_5169
	snd_legato_off
	rest 12
	snd_call_1 Sub_5169
	snd_legato_off
	rest 8
	snd_call_3 Sub_516F
	snd_legato_off
	snd_ret

Sub_4FA1:
	snd_call_5 Sub_515C
	snd_legato_off
	rest 7
	snd_legato_off
	snd_call $07, Sub_5175
	snd_legato_off
	rest 4
	snd_call $0F, Sub_516F
	snd_legato_off
	rest 4
	snd_call $0F, Sub_5150
	snd_legato_off
	rest 4
	snd_call $0F, Sub_5156
	snd_legato_off
	rest 4
	snd_ret

Sub_4FC5:
	note B_2, 8
	note F#3, 8
	note B_3, 8
	rest 4
	note B_3, 4
	rest 4
	note B_3, 4
	note A_3, 8
	note B_3, 8
	note A_3, 8
	note F#3, 8
	note C#4, 8
	note F#4, 8
	rest 4
	note F#4, 4
	rest 4
	note F#4, 4
	note E_4, 8
	note F#4, 8
	note F#3, 8
	note B_2, 8
	note F#3, 8
	note B_3, 8
	rest 4
	note B_3, 4
	rest 4
	note B_3, 4
	note A_3, 8
	note B_3, 8
	note A_3, 8
	note F#3, 8
	note C#4, 8
	note F#4, 8
	rest 4
	note F#4, 4
	rest 4
	note F#4, 4
	note C#4, 8
	note E_3, 8
	note D_3, 8
	snd_ret

Sub_5016:
	note B_2, 12
	note F#3, 12
	note B_3, 8
	note C#3, 12
	note G#3, 12
	note C#4, 8
	note D_3, 12
	note A_3, 12
	note B_3, 8
	note C#4, 12
	note B_3, 12
	note A_3, 8
	note G#3, 24
	note C#3, 16
	note G#3, 16
	note C#3, 8
	note F_3, 24
	note C#3, 16
	note F_3, 16
	note C#3, 8
	snd_ret

Sub_503F:
	note $BE, 8
	rest 8
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 22
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 14
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 22
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 11
	note NOISE_2, 2
	rest 1
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	snd_ret

Sub_5094:
	note $BE, 8
	rest 8
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 22
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 14
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 22
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 11
	note NOISE_2, 2
	rest 1
	note $BE, 2
	rest 3
	note $C0, 2
	rest 1
	note $C0, 3
	rest 2
	snd_call_2 Sub_517B
	snd_legato_off
	rest 7
	snd_ret

Sub_50EF:
	note $BE, 8
	rest 8
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 14
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 14
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 14
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	snd_ret

Orphan_514C:
	snd_legato
	note B_4
	note C#5
	snd_ret

Sub_5150:
	snd_legato
	note C#4
	note F#4
	note G#4
	note B_4
	snd_ret

Sub_5156:
	snd_legato
	note C#4
	note F_4
	note G#4
	note B_4
	snd_ret

Sub_515C:
	snd_legato
	note B_3
	note D_4
	note F#4
	note A_4
	note C#5
	snd_ret

Sub_5163:
	snd_legato
	note B_3
	note D_4
	note F#4
	note A_4
	snd_ret

Sub_5169:
	snd_legato
	note E_4
	note G#4
	note A_4
	note C#5
	snd_ret

Sub_516F:
	snd_legato
	note D_4
	note F#4
	note A_4
	note C#5
	snd_ret

Sub_5175:
	snd_legato
	note C#4
	note E_4
	note G#4
	note C#5
	snd_ret

Sub_517B:
	snd_legato
	note $C0
	note $C0
	snd_ret

Song01_Ch1:
	rest 128
Loop_5181:
	snd_duty50_env $D6
	snd_vibrato $02, $01, $01
	snd_transpose $F4
	note C#5, 56
	note E_5, 8
	note F#5, 64
	note C#5, 56
	note E_5, 8
	note F#5, 32
	note G#5, 12
	note A_5, 12
	note B_5, 8
	note C#6, 56
	note E_6, 8
	note F#6, 56
	note E_6, 8
	note C#6, 56
	note E_6, 8
	note F#6, 32
	note G#6, 12
	note A_6, 12
	note B_6, 8
	note C#6, 32
	note B_5, 32
	note A_5, 48
	note B_5, 16
	note G#5, 64
	note C#6, 64
	snd_call_2 Sub_4EEC
	snd_duty25_env $D6
	snd_call_1 Sub_4EEC
	snd_duty50_env $C7
	snd_call_1 Sub_4F33
	snd_transpose $00
	rest 128
	rest 128
	note C#5, 56
	note B_4, 4
	note C#5, 4
	note A_4, 56
	note G#4, 4
	note A_4, 4
	note F#4, 56
	note E_4, 4
	note F#4, 4
	note C#4, 52
	rest 4
	note B_4, 8
	note C#5, 56
	note E_5, 4
	note F#5, 4
	note E_5, 56
	note D_5, 8
	note C#5, 24
	note B_4, 8
	note A_4, 24
	note B_4, 8
	note G#4, 8
	note A_4, 8
	note F#4, 8
	note G#4, 8
	note E_4, 8
	note F#4, 8
	note D_4, 16
	note C#4, 40
	note C#6, 16
	note B_5, 8
	note A_5, 8
	note B_5, 4
	note G#5, 44
	note F#5, 4
	note G#5, 4
	note A_5, 8
	note F#5, 4
	note G#5, 4
	note A_5, 8
	note F#5, 4
	note G#5, 4
	note C#5, 24
	note F#5, 4
	note G#5, 4
	note A_5, 8
	note F#5, 4
	note G#5, 4
	note A_5, 8
	note F#5, 8
	note C#6, 24
	note B_4, 8
	note A_4, 56
	note G#4, 4
	note A_4, 4
	note B_4, 56
	note A_4, 4
	note B_4, 4
	note C#5, 40
	note F#5, 8
	note G#5, 8
	note A_5, 16
	note G#5, 8
	note A_5, 8
	note B_5, 8
	note G#5, 12
	note A_5, 12
	note B_5, 8
	snd_call_1 Sub_4F33
	snd_jump_back Loop_5181

Song01_Ch2:
	snd_duty50_env $97
	snd_transpose $0C
	snd_call_16 Sub_5150
	snd_legato_off
	snd_call_16 Sub_5156
	snd_legato_off
Loop_5267:
	snd_call_2 Sub_4F54
	snd_call_1 Sub_4FA1
	snd_call_3 Sub_4F54
	snd_call_1 Sub_4FA1
	snd_call_5 Sub_4F54
	snd_call_1 Sub_4FA1
	snd_jump_back Loop_5267

Song01_Ch3:
	snd_duty_env_b $10, $40
	snd_wave $70
	snd_transpose $00
	rest 128
Loop_5284:
	snd_call_2 Sub_4FC5
	snd_call_1 Sub_5016
	snd_call_3 Sub_4FC5
	snd_call_1 Sub_5016
	snd_call_5 Sub_4FC5
	snd_call_1 Sub_5016
	snd_jump_back Loop_5284

Song01_Ch4:
	snd_env $A0
	rest 128
Loop_529C:
	snd_call_1 Sub_503F
	snd_call_1 Sub_5094
	snd_call_1 Sub_50EF
	snd_call_2 Sub_503F
	snd_call_1 Sub_5094
	snd_call_1 Sub_50EF
	snd_call_1 Sub_5094
	snd_call_3 Sub_503F
	snd_call_1 Sub_5094
	snd_call_1 Sub_50EF
	snd_jump_back Loop_529C

Sub_52BC:
	snd_length_8
	note G_6
	note D#6
	note C_6
	note G_6
	note F#6
	note D#6
	note C_6
	note F#6
	note G_6
	note D#6
	note C_6
	note G_6
	note G#6
	note D#6
	note C_6
	note G#6
	snd_length_0
	snd_ret

Sub_52CF:
	snd_duty50_env $68
	snd_vibrato_off
	snd_length_8
	note G_6
	note D#6
	note C_6
	note G#6
	note G_6
	note D#6
	note C_6
	note F#6
	note G_6
	note D#6
	note C_6
	note G#6
	note G_6
	note D#6
	note C_6
	note F#6
	snd_length_0
	snd_ret

Sub_52E5:
	snd_length $20
	note G_4
	note A_4
	note C_5
	note B_4
	note D_5
	note C_5
	note G#4
	note B_4
	snd_length_0
	snd_ret

Sub_52F1:
	snd_duty50_env $74
	snd_transpose $00
	snd_length_8
	note G_5
	note D#5
	note C_5
	note G_5
	note F#5
	note D#5
	note C_5
	note F#5
	note G_5
	note D#5
	note C_5
	note G_5
	note G#5
	note D#5
	note C_5
	note G#5
	snd_length_0
	snd_ret

Sub_5308:
	snd_duty12_env $72
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 18
	snd_ret

Sub_5342:
	snd_duty25_env $93
	snd_length_8
	note G_6
	note D#6
	note C_6
	note G_6
	note F#6
	note D#6
	note C_6
	note F#6
	note G_6
	note D#6
	note C_6
	note G_6
	note G#6
	note D#6
	note C_6
	note G#6
	snd_length_0
	snd_ret

Sub_5357:
	note C_3, 24
	note C_4, 12
	rest 4
	note G_3, 12
	rest 4
	note C_3, 8
	note G#2, 24
	note D#4, 8
	note D#4, 16
	note G#3, 16
	snd_ret

Orphan_536C:
	snd_ret

Sub_536D:
	note C_3, 24
	note C_4, 24
	note F#3, 8
	note G_3, 8
	note C_3, 24
	note C_4, 24
	note F#3, 8
	note G_3, 8
	snd_ret

Sub_537E:
	snd_wave $80
	snd_vibrato_off
	note C_3, 24
	note D#4, 16
	note C_4, 16
	note A_3, 8
	note G#3, 16
	note G_3, 16
	note C_3, 24
	rest 8
	note F_3, 24
	note G#4, 16
	note F_4, 16
	note D_4, 8
	note B_3, 16
	note C_4, 16
	note F_3, 32
	snd_ret

Sub_53A0:
	snd_legato
	note C_5
	note D#5
	note F#5
	note A_5
	snd_ret

Sub_53A6:
	snd_legato
	note C_5
	note D_5
	note F_5
	note G_5
	snd_ret

Sub_53AC:
	snd_legato
	note B_4
	note D_5
	note F_5
	note G_5
	snd_ret

Sub_53B2:
	snd_legato
	note C_5
	note G_5
	note G#5
	snd_ret

Sub_53B7:
	snd_legato
	note C_5
	note F_5
	note G_5
	snd_ret

Sub_53BC:
	snd_legato
	note C_5
	note E_5
	note G_5
	snd_ret

Sub_53C1:
	snd_legato
	note A#4
	note E_5
	note G_5
	snd_ret

Sub_53C6:
	snd_legato
	note G#4
	note C_5
	note G_5
	snd_ret

Sub_53CB:
	snd_legato
	note G#4
	note C_5
	note F_5
	snd_ret

Sub_53D0:
	snd_legato
	note C_5
	note F_5
	note G#5
	snd_ret

Sub_53D5:
	snd_duty12_env $B6
	snd_vibrato_delay $02, $01, $01, $08
	note F#4, 24
	note G_4, 24
	rest 160
	note C_4, 16
	note D#4, 16
	note G_4, 16
	note F#4, 24
	note G_4, 24
	rest 160
	note C_4, 16
	note D#4, 16
	note C_4, 16
	snd_ret

Sub_53F5:
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_53A0
	snd_legato_off
	snd_call_2 Sub_53A0
	snd_legato_off
	rest 16
	snd_call_2 Sub_53A6
	snd_legato_off
	snd_call_2 Sub_53A6
	snd_legato_off
	snd_call_2 Sub_53AC
	snd_legato_off
	snd_call_2 Sub_53AC
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_53B2
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53B2
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_4E74
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E74
	snd_legato_off
	rest 18
	snd_legato_off
	snd_call_2 Sub_53B7
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53B7
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53BC
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53C1
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53C6
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53CB
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_53D0
	snd_legato_off
	rest 2
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53A0
	snd_legato_off
	snd_call_2 Sub_53A0
	snd_legato_off
	rest 8
	snd_call_2 Sub_53A0
	snd_legato_off
	snd_call_2 Sub_53A6
	snd_legato_off
	snd_call_2 Sub_53A6
	snd_legato_off
	snd_call_2 Sub_53AC
	snd_legato_off
	snd_call_2 Sub_53AC
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E7F
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_4E6A
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53B2
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53B2
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_53B2
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E74
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E74
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_4E74
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53B7
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53B7
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53BC
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53C1
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53C6
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_53CB
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_53D0
	snd_legato_off
	rest 2
	snd_ret

Sub_551A:
	note C_3, 24
	note C_4, 12
	rest 4
	note G_3, 12
	rest 4
	note C_3, 8
	note G#2, 24
	note D#4, 16
	note G#3, 16
	note D#3, 8
	snd_call_1 Sub_5357
	snd_call_1 Sub_536D
	note C_3, 24
	note C_4, 24
	note F#3, 8
	note G_3, 8
	note C_3, 16
	snd_wave $70
	snd_vibrato_delay $02, $01, $01, $08
	note C_5, 16
	note D#5, 16
	note G_5, 16
	snd_call_2 Sub_537E
	snd_ret

Song02_Ch1:
	snd_duty50_env $78
	rest 128
	rest 128
Loop_5555:
	snd_call_2 Sub_52BC
	snd_call_2 Sub_52CF
	snd_call_1 Sub_53D5
	snd_duty25_env $97
	note G_4, 128
	rest 128
	snd_call_2 Sub_52E5
	snd_call_2 Sub_52CF
	snd_call_1 Sub_53D5
	snd_call_2 Sub_52CF
	snd_jump_back Loop_5555

Song02_Ch2:
	snd_duty50_env $94
	snd_call_2 Sub_52F1
Loop_5577:
	snd_call_2 Sub_52F1
	snd_call_2 Sub_5308
	snd_call_1 Sub_53F5
	snd_call_2 Sub_52F1
	snd_duty50_env $94
	snd_transpose $00
	snd_length_8
	note G_5
	note D#5
	note C_5
	note G_5
	note F#5
	note D#5
	note C_5
	note F#5
	note G_5
	note D#5
	note G_4
	note G_5
	note G#5
	note D#5
	note C_5
	note G#5
	note G_5
	note D#5
	note G_4
	note G_5
	note F#5
	note D#5
	note A_4
	note F#5
	note G_5
	note D#5
	note C_5
	note G_5
	note G#5
	note D#5
	note C_5
	note G#5
	snd_length_0
	snd_call_2 Sub_5342
	snd_call_2 Sub_5308
	snd_call_1 Sub_53F5
	snd_call_2 Sub_5308
	snd_jump_back Loop_5577

Song02_Ch3:
	snd_duty_env_b $D7, $40
	snd_wave $80
	snd_call_2 Sub_5357
Loop_55BF:
	snd_call_1 Sub_551A
	snd_call_4 Sub_5357
	snd_call_1 Sub_551A
	snd_call_2 Sub_536D
	snd_jump_back Loop_55BF

Sub_55CD:
	snd_length_0
	rest 4
	rest 68
	snd_length_8
	note A#5
	note A#5
	note A#5
	note A#5
	note C_6
	snd_length $58
	rest
	snd_length_8
	note A#5
	note A#5
	note A#5
	note A#5
	note A#5
	note C_6
	rest
	snd_ret

Sub_55E4:
	snd_length $48
	rest
	snd_length_8
	note D#6
	note D#6
	note D#6
	note D#6
	note F_6
	snd_length $58
	rest
	snd_length_8
	note D#6
	note D#6
	note D#6
	note D#6
	note D#6
	note C_6
	rest
	snd_ret

Sub_55F9:
	snd_length_0
	note D#5, 16
	note C_5, 8
	rest 16
	note A#4, 8
	note C_5, 4
	rest 4
	note D#5, 20
	rest 4
	note C_5, 8
	rest 16
	note A#4, 4
	rest 4
	note C_5, 8
	note D#5, 4
	rest 4
	note F_5, 4
	rest 4
	note F_5, 4
	rest 4
	note D#5, 8
	rest 8
	note D#5, 4
	rest 4
	note C_5, 4
	rest 4
	note A#4, 4
	rest 4
	note C_5, 24
	note D#5, 8
	note C_5, 16
	note D#5, 8
	note C_5, 8
	note D#5, 4
	rest 4
	note G_5, 16
	note F_5, 8
	rest 16
	note F_5, 4
	rest 4
	note D#5, 4
	rest 4
	note F_5, 24
	note D#5, 4
	rest 20
	note D#5, 8
	note C_5, 4
	rest 4
	note A#4, 4
	rest 4
	note C_5, 8
	note D#5, 4
	rest 4
	note F_5, 4
	rest 4
	note D#5, 4
	rest 4
	note C_5, 4
	rest 4
	note D#5, 4
	rest 4
	note F_5, 4
	rest 4
	note F_5, 16
	note D#5, 4
	rest 4
	note C_5, 4
	rest 4
	note D#5, 4
	rest 4
	note F_5, 4
	rest 4
	note G_5, 4
	rest 4
	note F_5, 16
	snd_ret

Sub_568F:
	note C_4, 8
	note G_3, 8
	note A#3, 8
	snd_call_2 Sub_57B6
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_57BB
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_5 Sub_57BB
	rest
	snd_legato_off
	note A#3, 8
	snd_call_2 Sub_57B6
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_57B6
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_57BB
	snd_legato_off
	rest 18
	snd_ret

Sub_56BF:
	note F_4, 8
	note C_4, 8
	note D#4, 8
	snd_call_2 Sub_57C0
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_57C5
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_5 Sub_57C5
	rest
	snd_legato_off
	note D#4, 8
	snd_call_2 Sub_57C0
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_57C0
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_57C5
	snd_legato_off
	rest 18
	snd_ret

Sub_56EF:
	note F_4, 8
	note C_4, 8
	note D#4, 8
	snd_call_2 Sub_57C0
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_2 Sub_57C5
	snd_legato_off
	rest 10
	snd_legato_off
	snd_call_5 Sub_57C5
	rest
	snd_legato_off
	note D#4, 8
	snd_call_2 Sub_57CA
	snd_legato_off
	rest 8
	snd_call_2 Sub_57CA
	snd_legato_off
	snd_call_6 Sub_57D0
	snd_legato_off
	snd_ret

Sub_5719:
	snd_length_8
	note C_3
	note G_3
	note A#3
	note A_3
	rest
	note G_3
	rest
	note F_3
	rest
	note D#3
	rest
	snd_length $10
	note C_3
	snd_length_8
	note A#2
	note C_3
	note D#3
	snd_ret

Sub_572D:
	snd_length_8
	note F_3
	note C_4
	note D#4
	note D_4
	rest
	note C_4
	rest
	note A#3
	rest
	note G#3
	rest
	snd_length $10
	note F_3
	snd_length_8
	note D#3
	note F_3
	note G#3
	snd_ret

Sub_5741:
	snd_length_8
	note F_3
	note C_4
	note D#4
	note D_4
	rest
	note C_4
	rest
	note A#3
	rest
	note G#3
	note G#3
	rest
	note G#3
	snd_length $18
	note G_3
	snd_ret

Sub_5753:
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 30
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 22
	note $BE, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	snd_ret

Sub_5774:
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 30
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 14
	note NOISE_2, 2
	rest 6
	note $BF, 2
	rest 14
	note NOISE_2, 2
	rest 6
	snd_ret

Sub_5795:
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 30
	note NOISE_2, 2
	rest 14
	note $BE, 2
	rest 14
	note NOISE_2, 2
	rest 22
	note NOISE_2, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note $BE, 2
	rest 6
	snd_ret

Sub_57B6:
	snd_legato
	note E_4
	note A#4
	note D#5
	snd_ret

Sub_57BB:
	snd_legato
	note E_4
	note A_4
	note C_5
	snd_ret

Sub_57C0:
	snd_legato
	note A_4
	note D#5
	note G#5
	snd_ret

Sub_57C5:
	snd_legato
	note A_4
	note D_5
	note F_5
	snd_ret

Sub_57CA:
	snd_legato
	note G#3
	note F#4
	note C_5
	note F_5
	snd_ret

Sub_57D0:
	snd_legato
	note G_3
	note F_4
	note B_4
	note D#5
	snd_ret

Sub_57D6:
	snd_call_1 Sub_55CD
	snd_call_1 Sub_55E4
	snd_ret

Sub_57DD:
	snd_call_2 Sub_568F
	snd_call_1 Sub_56BF
	snd_call_1 Sub_56EF
	snd_ret

Sub_57E7:
	snd_call_2 Sub_5719
	snd_call_1 Sub_572D
	snd_call_1 Sub_5741
	snd_ret

Sub_57F1:
	snd_call_3 Sub_5753
	snd_call_1 Sub_5774
	snd_ret

Sub_57F8:
	snd_call_1 Sub_5753
	snd_call_1 Sub_5795
	snd_call_1 Sub_5753
	snd_call_1 Sub_5774
	snd_ret

Song03_Ch1:
	rest 255
	rest 255
	rest 2
	snd_duty12_env $A5
	snd_vibrato $02, $01, $01
	snd_call_1 Sub_57D6
	snd_duty50_env $A6
	snd_call_1 Sub_55F9
	snd_duty25_env $A5
	snd_call_1 Sub_57D6
	snd_duty12_env $A6
	snd_call_1 Sub_55F9
	snd_jump_back Song03_Ch1

Song03_Ch2:
	snd_transpose $0C
	snd_duty25_env $84
	snd_vibrato $02, $01, $01
	snd_call_5 Sub_57DD
	snd_jump_back Song03_Ch2

Song03_Ch3:
	snd_duty_env_b $10, $20
	snd_wave $70
	snd_call_5 Sub_57E7
	snd_jump_back Song03_Ch3

Song03_Ch4:
	snd_env $F2
	snd_call_1 Sub_57F1
	snd_call_1 Sub_57F8
	snd_call_1 Sub_57F1
	snd_call_1 Sub_57F8
	snd_call_1 Sub_57F1
	snd_jump_back Song03_Ch4

Sub_584F:
	snd_length_4
	note D#5
	rest
	note D#5
	note C#5
	rest
	note C#5
	rest
	note D#5
	rest
	note D#5
	rest
	note C#5
	snd_length_0
	note D#5, 8
	note E_5, 8
	note F#5, 12
	note G#5, 4
	rest 48
	snd_length_4
	note D#5
	rest
	note D#5
	note C#5
	rest
	note C#5
	rest
	note D#5
	rest
	note D#5
	rest
	note C#5
	note D#5
	rest
	note E_5
	rest
	snd_length_0
	note G#5, 12
	note E_5, 4
	rest 24
	note E_5, 8
	note F#5, 8
	note G#5, 8
	snd_ret

Sub_5886:
	snd_length_4
	note A_5
	rest
	note A_5
	note F#5
	rest
	note F#5
	rest
	note E_5
	rest
	note E_5
	rest
	note D#5
	rest
	note D#5
	note E_5
	note F#5
	note G#5
	rest
	note G#5
	note E_5
	rest
	note E_5
	rest
	note D#5
	rest
	note D#5
	rest
	note C#5
	rest
	note C#5
	note D#5
	note E_5
	note F#5
	rest
	note F#5
	note E_5
	rest
	note E_5
	rest
	note D#5
	rest
	note D#5
	rest
	note C_5
	rest
	note C_5
	note C#5
	note C_5
	note D#5
	rest
	note D#5
	rest
	note C#5
	note D#5
	rest
	note G#5
	snd_length_0
	rest 32
	snd_ret

Sub_58C3:
	rest 255
	rest 1
	snd_ret

Sub_58C8:
	snd_length_4
	note D#5
	rest
	note D#5
	note C#5
	rest
	note C#5
	rest
	note D#5
	rest
	note D#5
	rest
	note D#5
	snd_length_8
	note C#5
	snd_length_4
	note E_5
	rest
	note G#5
	rest
	note G#5
	note F#5
	rest
	note F#5
	rest
	note G#5
	rest
	note G#5
	rest
	note G#5
	snd_length_0
	note A_5, 8
	note G#5, 4
	rest 4
	note G#5, 2
	rest 6
	note G#5, 2
	rest 2
	note F#5, 2
	rest 6
	note F#5, 2
	rest 6
	note G#5, 2
	rest 6
	note G#5, 2
	rest 6
	note G#5, 2
	rest 2
	note A_5, 8
	note G#5, 2
	rest 6
	note D#5, 2
	rest 6
	note D#5, 2
	rest 2
	note C#5, 2
	rest 6
	note C#5, 2
	rest 6
	note D#5, 2
	rest 6
	note D#5, 2
	rest 2
	note E_5, 8
	note F#5, 8
	note G#5, 8
	snd_ret

Sub_592E:
	snd_length_4
	note D#5
	rest
	note D#5
	note C#5
	rest
	note C#5
	rest
	note D#5
	rest
	note D#5
	rest
	note D#5
	snd_length_8
	note C#5
	snd_length_4
	note E_5
	rest
	note G#5
	rest
	note G#5
	note F#5
	rest
	note F#5
	rest
	note G#5
	rest
	note G#5
	rest
	note G#5
	snd_length_0
	note A_5, 8
	note G#5, 4
	rest 4
	note G#5, 2
	rest 6
	note G#5, 2
	rest 2
	note F#5, 2
	rest 6
	note F#5, 2
	rest 6
	note G#5, 2
	rest 6
	note G#5, 2
	rest 6
	note G#5, 2
	rest 2
	note A_5, 8
	note G#5, 2
	rest 6
	note D#5, 2
	rest 6
	note D#5, 2
	rest 2
	note C#5, 2
	rest 6
	note C#5, 2
	rest 6
	note D#5, 2
	rest 6
	note D#5, 2
	rest 2
	snd_length_8
	note E_5
	note F#5
	note G#5
	snd_length_4
	note D#5
	rest
	note D#5
	note C#5
	rest
	note C#5
	rest
	note D#5
	rest
	note D#5
	rest
	note D#5
	note C#5
	rest
	note E_5
	rest
	note G#5
	rest
	note G#5
	note F#5
	rest
	note F#5
	rest
	note G#5
	rest
	note G#5
	rest
	note G#5
	note A_5
	rest
	note G#5
	rest
	snd_length_0
	note G#5, 2
	rest 6
	note G#5, 2
	rest 2
	note F#5, 2
	rest 6
	note F#5, 2
	rest 6
	note G#5, 2
	rest 6
	note G#5, 2
	rest 6
	note G#5, 2
	rest 2
	note A_5, 8
	note G#5, 2
	rest 6
	note D#5, 2
	rest 6
	note D#5, 2
	rest 2
	note C#5, 2
	rest 6
	note C#5, 2
	rest 6
	note D#5, 2
	rest 6
	note D#5, 2
	rest 2
	note E_5, 8
	note F#5, 8
	note G#5, 8
	snd_ret

Sub_59F4:
	snd_call_2 Sub_5C56
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C56
	rest
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C56
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C56
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C56
	rest
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C60
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C60
	rest
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C60
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C60
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C60
	rest
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C60
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C60
	rest
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C60
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C60
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C60
	rest
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_4E6F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C56
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C56
	rest
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C56
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C56
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_1 Sub_5C56
	rest
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_5C5B
	snd_legato_off
	rest 2
	snd_ret

Sub_5AE0:
	snd_call_1 Sub_5C65
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C6C
	snd_legato_off
	snd_call_1 Sub_5C72
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C72
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C65
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C65
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C6C
	snd_legato_off
	snd_call_1 Sub_5C79
	snd_legato_off
	note F#5, 4
	snd_call_1 Sub_5C72
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C7F
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C86
	snd_legato_off
	snd_call_1 Sub_5C8C
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C8C
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C7F
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C7F
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C86
	snd_legato_off
	snd_call_1 Sub_5C8C
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_1 Sub_5C8C
	snd_legato_off
	rest 3
	snd_legato_off
	snd_call_2 Sub_5C93
	snd_legato_off
	snd_call_1 Sub_5C93
	snd_legato_off
	snd_call_2 Sub_5C99
	snd_legato_off
	snd_call_2 Sub_5C99
	snd_legato_off
	snd_call_2 Sub_5C93
	snd_legato_off
	snd_call_2 Sub_5C93
	snd_legato_off
	snd_call_1 Sub_5C93
	snd_legato_off
	snd_call_1 Sub_5C99
	snd_legato_off
	note G#5, 4
	snd_call_2 Sub_5C99
	snd_legato_off
	snd_call_2 Sub_5C93
	snd_legato_off
	snd_call_2 Sub_5C93
	snd_legato_off
	snd_call_1 Sub_5C9F
	snd_legato_off
	note D#6, 8
	note G#6, 36
	snd_ret

Sub_5B88:
	rest 255
	rest 1
	snd_ret

Sub_5B8D:
	snd_length_0
	rest 255
	rest 1
	snd_ret

Sub_5B93:
	snd_length_4
	note C#4
	rest
	note C#4
	note G#4
	rest
	note G#4
	rest
	note C#5
	rest
	note C#5
	rest
	note C#5
	snd_length_8
	note G#4
	note C#5
	snd_length_4
	note G#3
	rest
	note G#3
	note D#4
	rest
	note D#4
	rest
	note G#4
	rest
	note G#4
	rest
	note G#4
	snd_length_8
	note D#4
	note G#4
	snd_length_4
	note G#3
	rest
	note G#3
	note D#4
	rest
	note D#4
	rest
	note G#4
	rest
	note G#4
	rest
	note G#4
	snd_length_8
	note D#4
	note G#4
	snd_length_4
	note C#4
	rest
	note C#4
	note G#4
	rest
	note G#4
	rest
	note C#5
	rest
	note C#5
	rest
	note C#5
	snd_length_0
	note G#4, 8
	note C#5, 8
	snd_ret

Sub_5BD6:
	snd_length_4
	note F#3
	rest
	note F#3
	note C#4
	rest
	note C#4
	rest
	note F#3
	rest
	note F#3
	rest
	note F#4
	snd_length_8
	note C#5
	note F#5
	snd_length_4
	note C#4
	rest
	note C#4
	note G#4
	rest
	note G#4
	rest
	note C#5
	rest
	note C#5
	rest
	note C#5
	snd_length_8
	note G#4
	note C#5
	snd_length_4
	note G#3
	rest
	note G#3
	note D#4
	rest
	note D#4
	rest
	note G#4
	rest
	note G#4
	rest
	note G#4
	snd_length_8
	note D#4
	note G#4
	snd_length_4
	note D#4
	rest
	note G#3
	rest
	note C#4
	note D#4
	rest
	note G#4
	rest
	snd_ret

Sub_5C11:
	snd_length_4
	note C#4
	rest
	note E_4
	note G#4
	rest
	note C#5
	rest
	note G#4
	rest
	note C#4
	rest
	note E_4
	note C#4
	rest
	note E_4
	rest
	snd_ret

Sub_5C23:
	snd_length_4
	note G#4
	rest
	note C_5
	note D#5
	rest
	note F#5
	rest
	note G#5
	rest
	note G#4
	rest
	note C_5
	note G#4
	rest
	note D#5
	rest
	snd_ret

Orphan_5C35:
	note $C0, 4
	rest 4
	note $C0, 2
	rest 6
	note $C0, 4
	rest 4
	note $C0, 2
	rest 6
	note $C0, 4
	rest 4
	note $C0, 2
	rest 6
	note $C0, 4
	rest 4
	note $C0, 2
	rest 6
	snd_ret

Sub_5C56:
	snd_legato
	note E_5
	note G#5
	note D#6
	snd_ret

Sub_5C5B:
	snd_legato
	note E_5
	note G#5
	note C#6
	snd_ret

Sub_5C60:
	snd_legato
	note D#5
	note G#5
	note C_6
	snd_ret

Sub_5C65:
	snd_legato
	note C#5
	note G#5
	note A_5
	note C#6
	note F#6
	snd_ret

Sub_5C6C:
	snd_legato
	note C#5
	note G#5
	note A_5
	note C#6
	snd_ret

Sub_5C72:
	snd_legato
	note C#5
	note F#5
	note A_5
	note C#6
	note F#6
	snd_ret

Sub_5C79:
	snd_legato
	note C#5
	note A_5
	note C#6
	note F#6
	snd_ret

Sub_5C7F:
	snd_legato
	note G#4
	note D#5
	note E_5
	note G#5
	note C#6
	snd_ret

Sub_5C86:
	snd_legato
	note G#4
	note D#5
	note E_5
	note G#5
	snd_ret

Sub_5C8C:
	snd_legato
	note G#4
	note C#5
	note E_5
	note G#5
	note C#6
	snd_ret

Sub_5C93:
	snd_legato
	note G#4
	note C_5
	note D#5
	note C_6
	snd_ret

Sub_5C99:
	snd_legato
	note G#4
	note C_5
	note D#5
	note G#5
	snd_ret

Sub_5C9F:
	snd_legato
	note G#4
	note C_5
	note D#5
	note C#6
	snd_ret

Sub_5CA5:
	snd_call_1 Sub_584F
	snd_call_1 Sub_5886
	snd_ret

Sub_5CAC:
	snd_call_1 Sub_59F4
	snd_call_1 Sub_5AE0
	snd_ret

Song04_Ch1:
	snd_duty50_env $C5
	snd_vibrato $02, $01, $01
	snd_call_1 Sub_5CA5
	snd_call_2 Sub_58C3
	snd_call_2 Sub_58C8
	snd_call_1 Sub_5886
	snd_call_1 Sub_58C3
	snd_call_1 Sub_58C8
	snd_call_2 Sub_5886
	snd_call_1 Sub_592E
	snd_call_1 Sub_5886
	snd_call_2 Sub_58C3
	snd_jump_back Song04_Ch1

Song04_Ch2:
	snd_duty25_env $94
	snd_call_2 Sub_5CAC
	snd_call_2 Sub_59F4
	snd_call_1 Sub_5AE0
	snd_call_2 Sub_59F4
	snd_call_2 Sub_5AE0
	snd_call_2 Sub_5B88
	snd_call_1 Sub_5AE0
	snd_call_2 Sub_59F4
	snd_jump_back Song04_Ch2

Song04_Ch3:
	snd_duty_env_b $10, $20
	snd_wave $70
	snd_call_2 Sub_5B8D
	snd_call_1 Sub_5B93
	snd_call_1 Sub_5BD6
	snd_call_2 Sub_5B93
	snd_call_1 Sub_5BD6
	snd_call_2 Sub_5B93
	snd_call_2 Sub_5BD6
	snd_call_1 Sub_5C11
	snd_call_2 Sub_5C23
	snd_call_2 Sub_5C11
	snd_call_2 Sub_5C23
	snd_call_1 Sub_5C11
	snd_call_1 Sub_5BD6
	snd_call_2 Sub_5B93
	snd_jump_back Song04_Ch3

Sub_5D26:
	note G_6, 64
	note F_6, 56
	note D#6, 8
	note D_6, 24
	note D#6, 8
	note F_6, 24
	note B_5, 8
	note C_6, 16
	note C_6, 16
	note D#6, 16
	note D_6, 16
	note C_6, 64
	note G_6, 56
	note D#6, 8
	note D_6, 24
	note D#6, 8
	note F_6, 24
	note B_5, 8
	note C_6, 64
	snd_ret

Sub_5D4D:
	snd_call_16 Sub_5E26
	snd_legato_off
	snd_call_16 Sub_5E2C
	snd_legato_off
	snd_call_16 Sub_5E32
	snd_legato_off
	snd_call_16 Sub_5E38
	snd_legato_off
	snd_call_16 Sub_5E26
	snd_legato_off
	snd_call_16 Sub_5E2C
	snd_legato_off
	snd_call_16 Sub_5E32
	snd_legato_off
	snd_call $07, Sub_5E38
	snd_legato_off
	rest 4
	snd_call_1 Sub_5E3E
	snd_legato_off
	rest 4
	snd_call_1 Sub_5E3E
	snd_legato_off
	rest 8
	snd_call_2 Sub_5E3E
	snd_legato_off
	rest 4
	snd_ret

Sub_5D83:
	note C_3, 4
	rest 4
	note C_3, 4
	rest 8
	note D#3, 4
	rest 8
	note F#3, 4
	rest 4
	note G_3, 4
	rest 8
	note G_3, 4
	rest 8
	note F_3, 4
	rest 4
	note F_3, 4
	rest 8
	note G#3, 4
	rest 8
	note G_3, 4
	rest 4
	note G_3, 4
	rest 8
	note D#3, 4
	rest 8
	note C_3, 4
	rest 4
	note C_3, 4
	rest 8
	note D#3, 4
	rest 8
	note F#3, 4
	rest 4
	note G_3, 4
	rest 8
	note G_3, 4
	rest 8
	note F_3, 4
	rest 4
	note F_3, 4
	rest 8
	note G#3, 4
	rest 8
	note A#3, 4
	rest 4
	note F_3, 4
	rest 4
	note G#3, 4
	note G_3, 4
	note D#3, 4
	rest 4
	snd_ret

Sub_5DE8:
	note NOISE_9, 2
	rest 14
	note NOISE_2, 2
	rest 11
	note NOISE_9, 2
	rest 9
	note NOISE_9, 2
	rest 6
	note NOISE_2, 2
	rest 14
	snd_ret

Sub_5DFD:
	note NOISE_9, 2
	rest 14
	note NOISE_2, 2
	rest 11
	note NOISE_9, 2
	rest 9
	note NOISE_9, 2
	rest 6
	note NOISE_2, 2
	rest 6
	note NOISE_9, 1
	rest 7
	snd_ret

Orphan_5E16:
	snd_legato
	note B_6
	note NOISE_2
	snd_ret

Orphan_5E1A:
	snd_legato
	note C_6
	note NOISE_9
	snd_ret

Orphan_5E1E:
	snd_legato
	note G_6
	note NOISE_9
	snd_ret

Orphan_5E22:
	snd_legato
	note B_5
	note F_6
	snd_ret

Sub_5E26:
	snd_legato
	note C_5
	note G_5
	note C_6
	note D#6
	snd_ret

Sub_5E2C:
	snd_legato
	note D_5
	note G_5
	note B_5
	note D_6
	snd_ret

Sub_5E32:
	snd_legato
	note D#5
	note F_5
	note A#5
	note D_6
	snd_ret

Sub_5E38:
	snd_legato
	note F_5
	note A_5
	note C_6
	note F_6
	snd_ret

Sub_5E3E:
	snd_legato
	note F_5
	note B_5
	note D#6
	note G_6
	snd_ret

Sub_5E44:
	snd_call_3 Sub_5DE8
	snd_call_1 Sub_5DFD
	snd_ret

Song05_Ch1:
	snd_duty50_env $C6
	rest 128
Loop_5E4F:
	snd_transpose $00
	snd_duty50_env $C6
	rest 255
	rest 1
	snd_vibrato $02, $01, $01
	note C_5, 64
	note D_5, 64
	note D#5, 64
	note F_5, 40
	note D#5, 12
	note D_5, 12
	rest 8
	note G_4, 8
	note D#5, 12
	note D_5, 4
	note C_5, 8
	note G_4, 8
	note D_5, 12
	note C_5, 4
	note B_4, 48
	note G_4, 16
	rest 8
	note G_4, 8
	note D#5, 12
	note D_5, 4
	note A#4, 8
	note G_4, 8
	note C_5, 12
	note D_5, 4
	note C_5, 32
	note D#5, 16
	note F_5, 8
	note D#5, 8
	rest 8
	note G_5, 8
	note D#6, 12
	note D_6, 4
	note C_6, 8
	note G_5, 8
	note D_6, 12
	note C_6, 4
	note B_5, 48
	note G_5, 12
	rest 12
	note G_5, 8
	note D#6, 12
	note D_6, 4
	note A#5, 8
	note G_5, 8
	note C_6, 12
	note D_6, 4
	note C_6, 32
	note D#6, 16
	note F_6, 16
	snd_duty25_env $C6
	note G_6, 64
	note F_6, 56
	note D#6, 8
	note D_6, 24
	note D#6, 8
	note F_6, 24
	note G_5, 8
	note C_6, 36
	rest 12
	note D_6, 8
	note D#6, 8
	note G_6, 64
	note F_6, 56
	note D#6, 8
	note D_6, 24
	note D#6, 8
	note F_6, 24
	note G_5, 8
	note C_6, 32
	note D#6, 16
	note D_6, 16
	snd_duty12_env $B7
	note C_6, 8
	note G_5, 8
	note D#6, 12
	note D_6, 4
	note C_6, 8
	note G_5, 8
	note D_6, 12
	note C_6, 4
	note B_5, 48
	rest 24
	note G_5, 8
	note D#6, 12
	note D_6, 4
	note A#5, 8
	note G_5, 8
	note C_6, 12
	note D_6, 4
	note C_6, 48
	rest 16
	snd_duty25_env $C7
	snd_transpose $F4
	snd_call_1 Sub_5D26
	snd_duty12_env $C7
	snd_call_1 Sub_5D26
	snd_jump_back Loop_5E4F

Song05_Ch2:
	snd_duty25_env $D7
	rest 128
Loop_5F23:
	snd_call_3 Sub_5D4D
	snd_call_16 Sub_5E26
	snd_legato_off
	snd_call_16 Sub_5E2C
	snd_legato_off
	snd_call_16 Sub_5E32
	snd_legato_off
	snd_call_16 Sub_5E38
	snd_legato_off
	snd_call_2 Sub_5D4D
	snd_jump_back Loop_5F23

Song05_Ch3:
	snd_duty_env_b $10, $20
	snd_wave $70
	note C_3, 4
	rest 4
	note C_3, 4
	rest 8
	note D#3, 4
	rest 8
	note F#3, 4
	rest 4
	note F#3, 4
	rest 8
	note G_3, 4
	rest 8
	note F_3, 4
	rest 4
	note F_3, 4
	rest 8
	note G#3, 4
	rest 8
	note A#3, 4
	rest 4
	note F_3, 4
	rest 4
	note G#3, 4
	note G_3, 4
	note D#3, 4
	rest 4
Loop_5F74:
	snd_call_6 Sub_5D83
	note C_3, 4
	rest 4
	note C_3, 8
	rest 24
	note C_3, 4
	rest 8
	note G_3, 12
	note D_3, 4
	rest 4
	note D_3, 8
	rest 24
	note D_3, 4
	rest 8
	note A#3, 12
	note D#3, 4
	rest 4
	note D#3, 8
	rest 24
	note D#3, 4
	rest 8
	note D#4, 12
	note F_3, 4
	rest 4
	note F_3, 8
	rest 4
	note F_3, 4
	rest 8
	note A#3, 4
	rest 4
	note F_3, 4
	rest 4
	note G#3, 4
	note G_3, 4
	note D#3, 4
	rest 4
	snd_call_4 Sub_5D83
	snd_jump_back Loop_5F74

Song05_Ch4:
	snd_env $F2
	rest 128
Loop_5FC6:
	snd_call $0B, Sub_5E44
	snd_jump_back Loop_5FC6

Sub_5FCC:
	note D#5, 96
	note F#6, 32
	note D#6, 112
	note C#6, 16
	note B_5, 48
	note A#5, 16
	note A_5, 64
	note A#5, 64
	note D_6, 64
	snd_ret

Sub_5FDF:
	note D#5, 96
	note F#6, 32
	note B_6, 112
	note C#6, 16
	note B_5, 48
	note A#5, 16
	note A_5, 64
	note A#5, 64
	note D_6, 64
	snd_ret

Sub_5FF2:
	snd_call $15, Sub_602B
	rest
	snd_legato_off
	snd_call $15, Sub_6030
	rest
	snd_legato_off
	snd_call_16 Sub_6035
	snd_legato_off
	snd_call $15, Sub_603B
	rest
	snd_legato_off
	snd_call $15, Sub_6040
	rest
	snd_legato_off
	snd_call_16 Sub_6045
	snd_legato_off
	snd_call $2A, Sub_604B
	snd_legato_off
	rest 2
	snd_ret

Sub_601A:
	note D#5
	note A#5
	note D#6
	note F_6
	note F#6
	note F_6
	note D#6
	note F#6
	note D#5
	note A#5
	note D#6
	note F_6
	note F#6
	note F_6
	note D#6
	note A#5
	snd_ret

Sub_602B:
	snd_legato
	note D#5
	note F#5
	note A#5
	snd_ret

Sub_6030:
	snd_legato
	note D#6
	note F#6
	note A#6
	snd_ret

Sub_6035:
	snd_legato
	note B_4
	note B_5
	note D#6
	note F#6
	snd_ret

Sub_603B:
	snd_legato
	note D#6
	note F#6
	note B_6
	snd_ret

Sub_6040:
	snd_legato
	note G#5
	note B_5
	note D#6
	snd_ret

Sub_6045:
	snd_legato
	note F_5
	note A_5
	note C_6
	note D#6
	snd_ret

Sub_604B:
	snd_legato
	note A#5
	note D_6
	note F_6
	snd_ret

Sub_6050:
	snd_length_8
	snd_call_2 Sub_601A
	note D#5
	note A#5
	note D#6
	note F_6
	note F#6
	note F_6
	note D#6
	note F#6
	note F_5
	note C_6
	note F_6
	note A_6
	note F_6
	note F#6
	note D#6
	note A_5
	note A#4
	note F_5
	note A#5
	note F_6
	note F#6
	note F_6
	note D_6
	note F_6
	note A#4
	note F_5
	note A#5
	note F_6
	note F#6
	note F_6
	note D_6
	note A#5
	snd_length_0
	snd_ret

Song06_Ch1:
	snd_duty50_env $E7
	snd_vibrato $02, $01, $01
	snd_transpose $F4
	snd_call_1 Sub_5FCC
	snd_transpose $00
	snd_call_1 Sub_5FDF
	snd_transpose $F4
	snd_duty25_env $E7
	snd_vibrato $02, $01, $03
	snd_call_1 Sub_5FCC
	snd_duty12_env $E7
	snd_call_1 Sub_5FDF
	snd_jump_back Song06_Ch1

Song06_Ch2:
	snd_duty50_env $E7
	snd_call_4 Sub_5FF2
	snd_jump_back Song06_Ch2

Song06_Ch3:
	snd_duty_env_b $10, $40
	snd_wave $10
	snd_transpose $00
	snd_call_4 Sub_6050
	snd_jump_back Song06_Ch3

Sub_60AB:
	snd_call_6 Sub_6343
	snd_legato_off
	snd_call_2 Sub_6347
	snd_legato_off
	rest 24
	snd_call_4 Sub_6347
	snd_legato_off
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_2 Sub_634B
	snd_legato_off
	rest 4
	snd_call_2 Sub_634F
	snd_legato_off
	rest 8
	snd_call_2 Sub_634F
	snd_legato_off
	rest 8
	snd_call_2 Sub_634B
	snd_legato_off
	rest 4
	snd_call_2 Sub_6343
	snd_legato_off
	rest 8
	snd_call_2 Sub_634B
	snd_legato_off
	rest 8
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_6 Sub_6343
	snd_legato_off
	snd_call_2 Sub_6347
	snd_legato_off
	rest 24
	snd_call_4 Sub_6347
	snd_legato_off
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_2 Sub_634B
	snd_legato_off
	rest 4
	snd_call_2 Sub_634F
	snd_legato_off
	rest 8
	snd_call_2 Sub_6353
	snd_legato_off
	rest 8
	snd_call_2 Sub_634F
	snd_legato_off
	rest 4
	snd_call_2 Sub_634B
	snd_legato_off
	rest 8
	snd_call_2 Sub_6357
	snd_legato_off
	rest 8
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_6 Sub_6343
	snd_legato_off
	snd_call_2 Sub_6347
	snd_legato_off
	rest 24
	snd_call_4 Sub_6347
	snd_legato_off
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_2 Sub_634B
	snd_legato_off
	rest 4
	snd_call_2 Sub_634F
	snd_legato_off
	rest 8
	snd_call_2 Sub_634F
	snd_legato_off
	rest 8
	snd_call_2 Sub_634B
	snd_legato_off
	rest 4
	snd_call_2 Sub_6343
	snd_legato_off
	rest 8
	snd_call_2 Sub_634B
	snd_legato_off
	rest 8
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_6 Sub_6343
	snd_legato_off
	snd_call_2 Sub_6347
	snd_legato_off
	rest 24
	snd_call_4 Sub_6347
	snd_legato_off
	snd_call_2 Sub_6343
	snd_legato_off
	rest 4
	snd_call_2 Sub_634B
	snd_legato_off
	rest 4
	snd_call $20, Sub_6357
	snd_legato_off
	snd_ret

Sub_6185:
	snd_call_2 Sub_635B
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_5 Sub_635B
	snd_legato_off
	rest 29
	snd_legato_off
	snd_call_2 Sub_635B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_6365
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6365
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_635B
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_5 Sub_635B
	snd_legato_off
	rest 29
	snd_legato_off
	snd_call_2 Sub_635B
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_6365
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6365
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6360
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_635B
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_5 Sub_635B
	snd_legato_off
	rest 29
	snd_legato_off
	snd_call_2 Sub_636A
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_636F
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_636F
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_636F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_6374
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6374
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6374
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_635B
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_5 Sub_635B
	snd_legato_off
	rest 29
	snd_legato_off
	snd_call_2 Sub_636A
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_636F
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_636F
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_636F
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_2 Sub_6374
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6374
	snd_legato_off
	rest 6
	snd_legato_off
	snd_call_2 Sub_6374
	snd_legato_off
	rest 2
	snd_ret

Sub_6281:
	rest 8
	snd_call_2 Sub_6379
	snd_legato_off
	rest 8
	snd_call_2 Sub_6379
	snd_legato_off
	rest 8
	snd_call_2 Sub_6379
	snd_legato_off
	rest 8
	snd_call_2 Sub_6379
	snd_legato_off
	rest 8
	snd_call_2 Sub_637F
	snd_legato_off
	rest 8
	snd_call_2 Sub_637F
	snd_legato_off
	rest 8
	snd_call_2 Sub_637F
	snd_legato_off
	rest 8
	snd_call_2 Sub_6385
	snd_legato_off
	snd_ret

Sub_62B2:
	note C_4, 8
	rest 8
	note E_4, 12
	note E_3, 4
	rest 8
	note E_3, 8
	note F_3, 4
	rest 4
	note F_3, 4
	rest 4
	note G_3, 12
	rest 4
	note D_4, 12
	note G_3, 4
	rest 8
	note G_3, 8
	note B_3, 4
	rest 4
	note B_3, 8
	snd_ret

Sub_62D9:
	rest 24
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 16
	rest 88
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 16
	note D_6, 64
	rest 24
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 16
	rest 88
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 16
	note B_6, 32
	note G_6, 32
	snd_ret

Sub_6308:
	rest 8
	note NOISE_2, 4
	rest 12
	note NOISE_2, 4
	rest 12
	note NOISE_2, 4
	rest 12
	note NOISE_2, 4
	rest 4
	snd_ret

Sub_631B:
	rest 8
	note NOISE_2, 4
	rest 12
	note NOISE_2, 4
	rest 12
	note NOISE_2, 4
	rest 12
	note NOISE_2, 4
	rest 4
	snd_ret

Sub_632E:
	rest 8
	note NOISE_2, 13
	note $BD, 3
	note NOISE_2, 5
	note $BD, 8
	note $BD, 3
	note NOISE_2, 5
	note $BD, 3
	note $BD, 8
	note $BD, 8
	snd_ret

Sub_6343:
	snd_legato
	note G_5
	note E_6
	snd_ret

Sub_6347:
	snd_legato
	note E_5
	note C_6
	snd_ret

Sub_634B:
	snd_legato
	note A_5
	note F_6
	snd_ret

Sub_634F:
	snd_legato
	note B_5
	note G_6
	snd_ret

Sub_6353:
	snd_legato
	note C_6
	note A_6
	snd_ret

Sub_6357:
	snd_legato
	note G_5
	note D_6
	snd_ret

Sub_635B:
	snd_legato
	note C_6
	note E_6
	note G_6
	snd_ret

Sub_6360:
	snd_legato
	note D_6
	note F_6
	note G_6
	snd_ret

Sub_6365:
	snd_legato
	note D_6
	note F_6
	note A_6
	snd_ret

Sub_636A:
	snd_legato
	note G_5
	note C_6
	note E_6
	snd_ret

Sub_636F:
	snd_legato
	note A_5
	note D_6
	note F_6
	snd_ret

Sub_6374:
	snd_legato
	note B_5
	note E_6
	note G_6
	snd_ret

Sub_6379:
	snd_legato
	note C_5
	note G_5
	note C_6
	note E_6
	snd_ret

Sub_637F:
	snd_legato
	note G_4
	note G_5
	note B_5
	note D_6
	snd_ret

Sub_6385:
	snd_legato
	note D_5
	note G_5
	note B_5
	note D_6
	snd_ret

Orphan_638B:
	snd_legato
	note NOISE_2
	note $C0
	snd_ret

Sub_638F:
	rest 255
	rest 255
	rest 2
	snd_ret

Sub_6396:
	snd_call_4 Sub_6281
	snd_call_1 Sub_6185
	snd_ret

Sub_639D:
	snd_call_1 Sub_6308
	snd_call_1 Sub_631B
	snd_ret

Sub_63A4:
	snd_call_3 Sub_639D
	snd_call_1 Sub_6308
	snd_call_1 Sub_632E
	snd_ret

Sub_63AE:
	snd_call_4 Sub_639D
	snd_ret

Song07_Ch1:
	snd_call_1 Sub_638F
Loop_63B5:
	snd_duty50_env $E4
	snd_vibrato $02, $01, $01
	snd_transpose $F4
	note E_6, 8
	rest 4
	note C_6, 4
	rest 24
	note C_6, 8
	note E_6, 4
	rest 4
	note F_6, 4
	rest 4
	note G_6, 4
	rest 8
	note G_6, 4
	rest 8
	note F_6, 4
	rest 4
	note E_6, 4
	rest 8
	note F_6, 4
	rest 8
	note E_6, 4
	rest 4
	note E_6, 8
	rest 4
	note C_6, 4
	rest 24
	note C_6, 8
	note E_6, 4
	rest 4
	note F_6, 4
	rest 4
	note G_6, 4
	rest 8
	note A_6, 4
	rest 8
	note G_6, 4
	rest 4
	note F_6, 4
	rest 8
	note D_6, 4
	rest 8
	note E_6, 4
	rest 4
	note E_6, 8
	rest 4
	note C_6, 4
	rest 24
	note C_6, 8
	note E_6, 4
	rest 4
	note F_6, 4
	rest 4
	note G_6, 4
	rest 8
	note G_6, 4
	rest 8
	note F_6, 4
	rest 4
	note E_6, 4
	rest 8
	note F_6, 4
	rest 8
	note E_6, 4
	rest 4
	note E_6, 8
	rest 4
	note C_6, 4
	rest 24
	note C_6, 8
	note E_6, 4
	rest 4
	note F_6, 4
	rest 4
	note D_6, 32
	rest 32
	snd_call_1 Sub_638F
	snd_duty25_env $C6
	note G_5, 8
	rest 4
	note E_5, 4
	rest 24
	note E_5, 4
	rest 4
	note G_5, 4
	rest 4
	note A_5, 4
	rest 4
	note B_5, 4
	rest 8
	note B_5, 4
	rest 8
	note A_5, 4
	rest 4
	note G_5, 4
	rest 8
	note A_5, 4
	rest 8
	note G_5, 4
	rest 4
	note G_5, 8
	rest 4
	note E_5, 4
	rest 24
	note E_5, 4
	rest 4
	note G_5, 4
	rest 4
	note A_5, 4
	rest 4
	note B_5, 4
	rest 8
	note C_6, 4
	rest 8
	note B_5, 4
	rest 4
	note A_5, 4
	rest 8
	note G_5, 4
	rest 8
	note G_5, 4
	rest 4
	note G_5, 8
	rest 4
	note E_5, 4
	rest 24
	note E_5, 4
	rest 4
	note G_5, 4
	rest 4
	note A_5, 4
	rest 4
	note B_5, 4
	rest 8
	note B_5, 4
	rest 8
	note A_5, 4
	rest 4
	note G_5, 4
	rest 8
	note A_5, 4
	rest 8
	note G_5, 4
	rest 4
	note G_5, 8
	rest 4
	note E_5, 4
	rest 24
	note E_5, 4
	rest 4
	note G_5, 4
	rest 4
	note A_5, 4
	rest 4
	note G_5, 32
	rest 32
	rest 24
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 32
	rest 72
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 16
	note D_6, 64
	rest 24
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 32
	rest 72
	note G_6, 4
	rest 4
	note A_6, 16
	note G_6, 16
	note B_6, 32
	note G_6, 32
	snd_call_1 Sub_60AB
	snd_call_1 Sub_638F
	snd_call_1 Sub_60AB
	snd_jump Loop_63B5

Song07_Ch2:
	snd_duty12_env $C4
	snd_call_1 Sub_6185
Loop_6531:
	snd_call_3 Sub_6396
	snd_call_4 Sub_6281
	snd_jump_back Loop_6531

Song07_Ch3:
	snd_duty_env_b $10, $20
	snd_wave $70
	snd_call_4 Sub_62B2
Loop_6541:
	snd_duty_env_b $10, $20
	snd_wave $70
	snd_transpose $00
	snd_call $18, Sub_62B2
	snd_transpose $F4
	snd_wave $10
	snd_vibrato $02, $01, $01
	snd_call_1 Sub_62D9
	snd_jump_back Loop_6541

Song07_Ch4:
	snd_env $81
	snd_call_1 Sub_63A4
Loop_655E:
	snd_call_1 Sub_63AE
	snd_call_6 Sub_63A4
	snd_jump_back Loop_655E

Sub_6566:
	rest 8
	snd_call_1 Sub_666D
	snd_legato_off
	rest 9
	snd_legato_off
	snd_call_1 Sub_6672
	snd_legato_off
	rest 8
	snd_call_1 Sub_6678
	snd_legato_off
	rest 8
	snd_call_1 Sub_667E
	snd_legato_off
	rest 16
	snd_ret

Sub_6582:
	rest 8
	snd_call_1 Sub_6678
	snd_legato_off
	rest 8
	snd_call_1 Sub_6678
	snd_legato_off
	rest 8
	snd_call_1 Sub_6672
	snd_legato_off
	rest 8
	snd_call_1 Sub_6672
	snd_legato_off
	rest 4
	note D_5, 4
	snd_call_1 Sub_6672
	snd_legato_off
	rest 12
	snd_call_1 Sub_6684
	snd_legato_off
	rest 8
	snd_call_1 Sub_6684
	snd_legato_off
	rest 8
	snd_call_1 Sub_4E79
	snd_legato_off
	rest 8
	snd_call_1 Sub_4E79
	snd_legato_off
	rest 8
	snd_call_1 Sub_668A
	snd_legato_off
	rest 12
	snd_call_1 Sub_6690
	snd_legato_off
	rest 8
	snd_call_1 Sub_6690
	snd_legato_off
	rest 8
	snd_call_1 Sub_6690
	snd_legato_off
	rest 8
	snd_call_1 Sub_6690
	snd_legato_off
	rest 4
	note G_4, 4
	snd_call_1 Sub_6690
	snd_legato_off
	rest 4
	snd_call_1 Sub_6696
	snd_legato_off
	rest 4
	snd_call_1 Sub_6696
	snd_legato_off
	rest 4
	snd_call_2 Sub_6696
	snd_legato_off
	note D_6, 4
	snd_call_1 Sub_6696
	snd_legato_off
	rest 32
	snd_ret

Sub_65FB:
	snd_length_8
	note F_3
	snd_length_4
	rest
	note F_3
	note G#3
	note G#3
	rest
	note G_3
	rest
	note G_3
	rest
	note C_4
	rest
	note C_4
	note D#4
	note E_4
	snd_length_8
	note F_3
	snd_length_4
	rest
	note F_3
	note A_3
	note A_3
	rest
	note G_3
	rest
	note G_3
	rest
	note C_4
	rest
	note C_4
	snd_length_0
	note G#4, 8
	snd_ret

Sub_661F:
	note A#3, 12
	note A#4, 12
	note F_4, 8
	note B_3, 12
	note B_4, 12
	note F#4, 8
	note C_4, 12
	note C_5, 12
	note C_4, 8
	note D_5, 12
	note A_4, 12
	note D_5, 8
	note G_4, 12
	note G_3, 12
	note G_4, 4
	rest 4
	note G_4, 12
	note G_3, 8
	rest 4
	note G_4, 8
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note D_4, 4
	note C_4, 4
	rest 32
	snd_ret

Sub_665A:
	rest 8
	note $C0, 2
	rest 14
	note $C0, 2
	rest 14
	note $C0, 2
	rest 14
	note $C0, 2
	rest 6
	snd_ret

Sub_666D:
	snd_legato
	note F_5
	note A_5
	note C_6
	snd_ret

Sub_6672:
	snd_legato
	note F_5
	note G#5
	note B_5
	note D_6
	snd_ret

Sub_6678:
	snd_legato
	note F_5
	note G_5
	note A#5
	note D_6
	snd_ret

Sub_667E:
	snd_legato
	note C_5
	note E_5
	note A_5
	note C_6
	snd_ret

Sub_6684:
	snd_legato
	note F_5
	note A_5
	note C_6
	note D_6
	snd_ret

Sub_668A:
	snd_legato
	note D_5
	note F_5
	note A_5
	note C_6
	snd_ret

Sub_6690:
	snd_legato
	note G_5
	note B_5
	note D_6
	note E_6
	snd_ret

Sub_6696:
	snd_legato
	note C_5
	note G_5
	note C_6
	note E_6
	snd_ret

Song08_Ch1:
	snd_duty50_env $92
	snd_vibrato $02, $01, $01
	snd_duty50_env $92
	note D_5, 12
	note C_5, 28
	note F_4, 8
	note A_4, 8
	note C_5, 8
	note D_5, 12
	note C_5, 28
	note C_5, 8
	note A_4, 8
	note C_5, 8
	note A_5, 4
	rest 4
	note A_5, 4
	rest 4
	note A_5, 4
	rest 4
	note A_5, 4
	rest 4
	note A_5, 4
	note F_5, 8
	note F_5, 8
	note C_5, 8
	note D_5, 12
	note C_5, 56
	note D_5, 12
	note C_5, 28
	note F_4, 8
	note A_4, 8
	note C_5, 8
	note D_5, 12
	note C_5, 28
	note C_5, 8
	note A_4, 8
	note C_5, 8
	note A_5, 4
	rest 4
	note C_6, 4
	rest 4
	note G#5, 4
	note G_5, 8
	note F_5, 4
	rest 4
	note G#5, 4
	rest 4
	note G_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 56
	snd_duty50_env $94
	note D_5, 12
	note A#4, 44
	snd_duty50_env $92
	note D_5, 8
	note C_5, 8
	note D_5, 8
	note C_5, 4
	note D_5, 8
	snd_duty50_env $94
	note A_4, 28
	snd_duty50_env $92
	note A_4, 8
	note G_4, 8
	note F#4, 4
	note G_4, 8
	note F#4, 8
	note G_4, 8
	note A_4, 4
	note B_4, 16
	note B_4, 4
	rest 4
	note C_5, 4
	rest 4
	snd_duty50_env $92
	note B_4, 4
	rest 4
	note C_5, 4
	rest 4
	note C_5, 4
	note C_5, 36
	snd_duty50_env $92
	note D_5, 12
	note C_5, 36
	note F_5, 8
	note C_5, 8
	note D_5, 12
	note C_5, 32
	note F_5, 4
	note D_5, 8
	note F_5, 8
	note A_5, 4
	rest 4
	note A_5, 4
	rest 4
	note A_5, 4
	note G#5, 4
	rest 4
	note A_5, 4
	rest 4
	note F_5, 4
	rest 4
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 40
	note A_4, 8
	note C_5, 8
	note D_5, 12
	note C_5, 36
	note F_5, 8
	note C_5, 8
	note D_5, 12
	note C_5, 32
	note F_5, 4
	note D_5, 8
	note F_5, 8
	note A_5, 4
	rest 4
	note C_6, 4
	rest 4
	note G#5, 4
	note G_5, 8
	note F_5, 4
	rest 4
	note G#5, 4
	rest 4
	note G_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 56
	snd_duty50_env $94
	note D_5, 12
	note A#4, 44
	snd_duty50_env $92
	note D_5, 8
	note C_5, 8
	note D_5, 8
	note C_5, 4
	note D_5, 8
	snd_duty50_env $94
	note F_5, 28
	snd_duty50_env $92
	note D_5, 8
	note B_4, 8
	note A_4, 4
	note G_4, 8
	note F#4, 8
	note G_4, 8
	note A_4, 4
	note B_4, 16
	note B_4, 8
	note C_5, 8
	note B_4, 8
	note C_5, 4
	rest 4
	note C_5, 4
	note C_5, 36
	snd_jump Song08_Ch1

Song08_Ch2:
	snd_duty50_env $72
	snd_call_8 Sub_6566
	snd_call_1 Sub_6582
	snd_call_8 Sub_6566
	snd_call_1 Sub_6582
	snd_jump_back Song08_Ch2

Song08_Ch3:
	snd_duty_env_b $D7, $40
	snd_wave $70
	snd_call_4 Sub_65FB
	snd_call_1 Sub_661F
	snd_call_4 Sub_65FB
	snd_call_1 Sub_661F
	snd_jump_back Song08_Ch3

Song08_Ch4:
	snd_env $F2
	snd_transpose $FF
	snd_call $18, Sub_665A
	snd_jump_back Song08_Ch4

Sub_6818:
	note E_5, 40
	note G_5, 8
	note B_5, 8
	note E_6, 8
	note A#5, 32
	note B_5, 32
	note C#6, 64
	note A_5, 32
	note E_5, 32
	snd_ret

Sub_682B:
	note C#5, 40
	note E_5, 8
	note G#5, 8
	note C#6, 8
	note G_5, 32
	note G#5, 24
	note C#6, 8
	note C_6, 64
	note E_5, 32
	note D_5, 32
	snd_ret

Sub_6840:
	snd_duty50_env $37
	snd_transpose $00
	snd_vibrato $03, $01, $01
	rest 4
	snd_length_8
	note E_3
	note B_3
	note C_4
	note E_4
	note B_4
	note E_4
	note C_4
	note B_3
	note E_3
	note B_3
	note C_4
	note E_4
	note B_4
	note E_4
	note C_4
	note B_3
	note A_3
	note E_4
	note F_4
	note A_4
	note E_5
	note A_4
	note F_4
	note E_4
	note A_3
	note E_4
	note F_4
	note A_4
	note D_5
	note A_4
	note F_4
	snd_length_0
	note E_4, 4
	snd_ret

Sub_686E:
	snd_transpose $F4
	rest 4
	snd_length_8
	note C#4
	note G#4
	note A_4
	note C#5
	note G#5
	note C#5
	note A_4
	note G#4
	note C#4
	note G#4
	note A_4
	note C#5
	note G#5
	note C#5
	note A_4
	note G#4
	note E_4
	note B_4
	note C_5
	note E_5
	note C_6
	note B_5
	note E_5
	note C_5
	note E_4
	note B_4
	note C_5
	note E_5
	note C_6
	note B_5
	note E_5
	snd_length_0
	note C_5, 4
	snd_ret

Sub_6896:
	snd_duty50_env $38
	snd_transpose $E8
	snd_call $15, Sub_6914
	rest
	snd_legato_off
	snd_call_8 Sub_6919
	snd_legato_off
	snd_call_8 Sub_691E
	snd_legato_off
	snd_call_4 Sub_6923
	snd_legato_off
	snd_call $15, Sub_6927
	rest
	snd_legato_off
	snd_call $18, Sub_692C
	snd_legato_off
	snd_call $15, Sub_6914
	rest
	snd_legato_off
	snd_call $15, Sub_6919
	rest
	snd_legato_off
	snd_call $15, Sub_692C
	rest
	snd_legato_off
	snd_call_16 Sub_6931
	snd_legato_off
	snd_ret

Sub_68CE:
	snd_transpose $00
	note E_3
	note B_3
	note C_4
	note E_4
	note B_4
	note E_4
	note C_4
	note B_3
	note E_3
	note B_3
	note C_4
	note E_4
	note B_4
	note E_4
	note C_4
	note B_3
	note A_3
	note E_4
	note F_4
	note A_4
	note E_5
	note A_4
	note F_4
	note E_4
	note A_3
	note E_4
	note F_4
	note A_4
	note D_5
	note A_4
	note F_4
	note E_4
	snd_ret

Sub_68F1:
	snd_transpose $F4
	note C#4
	note G#4
	note A_4
	note C#5
	note G#5
	note C#5
	note A_4
	note G#4
	note C#4
	note G#4
	note A_4
	note C#5
	note G#5
	note C#5
	note A_4
	note G#4
	note E_4
	note B_4
	note C_5
	note E_5
	note C_6
	note B_5
	note E_5
	note C_5
	note E_4
	note B_4
	note C_5
	note E_5
	note C_6
	note B_5
	note E_5
	note C_5
	snd_ret

Sub_6914:
	snd_legato
	note C#6
	note E_6
	note G#6
	snd_ret

Sub_6919:
	snd_legato
	note D#6
	note G#6
	note B_6
	snd_ret

Sub_691E:
	snd_legato
	note E_6
	note A_6
	note B_6
	snd_ret

Sub_6923:
	snd_legato
	note D#6
	note G#6
	snd_ret

Sub_6927:
	snd_legato
	note D#6
	note F#6
	note B_6
	snd_ret

Sub_692C:
	snd_legato
	note C#6
	note F#6
	note A_6
	snd_ret

Sub_6931:
	snd_legato
	note B_5
	note D#6
	note F#6
	note B_6
	snd_ret

Song09_Ch1:
	snd_duty50_env $4E
	rest 255
	rest 1
	snd_vibrato_delay $02, $01, $01, $08
	snd_call_2 Sub_6818
Loop_6945:
	snd_call_1 Sub_682B
	snd_duty50_env $98
	snd_vibrato_off
	snd_call_1 Sub_6818
	snd_vibrato_delay $02, $01, $01, $08
	snd_call_1 Sub_6818
	snd_duty50_env $98
	snd_vibrato_off
	snd_call_1 Sub_682B
	note C#5, 40
	note C#5, 8
	note E_5, 8
	note G#5, 8
	note B_5, 16
	note C#6, 8
	note B_5, 24
	note G#5, 8
	note F#5, 8
	note B_5, 48
	note C#6, 8
	note A_5, 72
	note G#5, 40
	note C#5, 8
	note E_5, 8
	note G#5, 8
	note B_5, 16
	note C#6, 8
	note B_5, 24
	note G#5, 8
	note F#5, 8
	note A_5, 48
	note G#5, 8
	note F#5, 72
	snd_duty50_env $4E
	snd_vibrato_delay $02, $01, $01, $08
	snd_call_2 Sub_6818
	snd_jump_back Loop_6945

Song09_Ch2:
	snd_duty50_env $37
	snd_vibrato $03, $01, $01
	snd_call_3 Sub_6840
Loop_69A1:
	snd_call_1 Sub_686E
	snd_call_2 Sub_6840
	snd_call_1 Sub_686E
	snd_call_1 Sub_6896
	snd_call_2 Sub_6840
	snd_jump_back Loop_69A1

Song09_Ch3:
	snd_duty_env_b $D7, $20
	snd_wave $10
	snd_length_8
	snd_call_3 Sub_68CE
Loop_69BB:
	snd_call_1 Sub_68F1
	snd_call_2 Sub_68CE
	snd_call_1 Sub_68F1
	note C#4
	note G#4
	note A_4
	note C#5
	note G#5
	note C#5
	note A_4
	note G#4
	note G#4
	note D#5
	note E_5
	note G#5
	note B_5
	note G#5
	note E_5
	note D#5
	note B_3
	note F#4
	note B_4
	note C#5
	note F#5
	note B_4
	note G_4
	note F#4
	note F#4
	note C#5
	note E_5
	note F#5
	note C#6
	note F#5
	note E_5
	note C#5
	note C#4
	note G#4
	note A_4
	note C#5
	note G#5
	note C#5
	note A_4
	note G#4
	note G#4
	note D#5
	note E_5
	note G#5
	note B_5
	note G#5
	note E_5
	note D#5
	note F#4
	note C#5
	note E_5
	note F#5
	note C#6
	note F#5
	note E_5
	note C#5
	note B_3
	note F#4
	note G_4
	note B_4
	note F#5
	note B_4
	note G_4
	note F#4
	snd_call_2 Sub_68CE
	snd_jump_back Loop_69BB

Sub_6A09:
	note F_4, 16
	note G#4, 8
	note G_4, 8
	note F_4, 8
	note C_5, 8
	note G_5, 12
	note F_5, 4
	note E_5, 64
	note F_4, 16
	note G#4, 8
	note G_4, 8
	note F_4, 8
	note C_5, 8
	note G_5, 12
	note F_5, 4
	note C#5, 64
	note F_4, 16
	note G#4, 8
	note G_4, 8
	note F_4, 8
	note C_5, 8
	note F_5, 8
	note G_5, 8
	note G#5, 64
	note G_5, 24
	note F_5, 40
	note G_5, 64
	snd_ret

Sub_6A40:
	note G#4, 16
	note C_4, 12
	note C_5, 4
	note G#5, 32
	snd_ret

Sub_6A49:
	note G_4, 16
	note C_4, 8
	rest 4
	note C_5, 4
	note G_5, 32
	snd_ret

Sub_6A54:
	note F_4, 16
	note C_4, 8
	rest 4
	note C_5, 4
	note F_5, 32
	snd_ret

Sub_6A5F:
	note G#4, 16
	note C#4, 12
	note C#5, 4
	note G#5, 32
	snd_ret

Sub_6A68:
	note G#4, 16
	note D#4, 12
	note D#5, 4
	note G#5, 32
	snd_ret

Sub_6A71:
	note F_5, 16
	note C_5, 8
	note F_5, 12
	rest 4
	note C_6, 8
	note G#5, 8
	note F_5, 8
	snd_ret

Sub_6A80:
	note E_5, 16
	note C_5, 8
	note E_5, 16
	note C_6, 8
	note G_5, 8
	note E_5, 8
	snd_ret

Sub_6A8D:
	note E_5, 16
	note C#5, 8
	note E_5, 16
	note C#6, 8
	note G#5, 8
	note E_5, 8
	snd_ret

Sub_6A9A:
	note F_5, 20
	rest 4
	note F_5, 12
	rest 4
	note C_6, 8
	note C_6, 8
	note A#5, 8
	note G#5, 16
	rest 8
	note D#5, 16
	note B_5, 8
	note B_5, 8
	note D#5, 8
	note G_5, 20
	rest 4
	note F_5, 12
	rest 4
	note C_5, 8
	note C_5, 8
	note G#4, 8
	note G_4, 32
	note G_3, 8
	note G_5, 8
	note F_5, 8
	note C_5, 8
	snd_ret

Sub_6ACD:
	note B_3, 8
	note D#4, 8
	note G#4, 16
	rest 8
	note B_3, 8
	note D#4, 8
	note E_4, 8
	note G_3, 8
	note A#3, 8
	note C#4, 8
	note E_4, 16
	note A#3, 8
	note D#4, 8
	note G_4, 8
	snd_ret

Sub_6AEA:
	note B_3, 8
	note D#4, 8
	note G#3, 16
	rest 8
	note B_3, 8
	note D#4, 8
	note E_4, 8
	note B_3, 8
	note C#4, 8
	note E_4, 8
	note G_4, 16
	note B_3, 8
	note E_4, 8
	note G_4, 8
	snd_ret

Sub_6B07:
	note B_3, 8
	note D#4, 8
	note G#4, 16
	rest 8
	note B_3, 8
	note D#4, 8
	note E_4, 8
	note F#4, 8
	note B_3, 8
	note D_4, 8
	note F#4, 16
	note F#3, 8
	note B_3, 8
	note D_4, 8
	snd_ret

Sub_6B24:
	note B_4, 16
	note D#4, 12
	note D#5, 4
	note B_5, 32
	snd_ret

Sub_6B2D:
	note A#4, 16
	note D#4, 12
	note D#5, 4
	note A#5, 32
	snd_ret

Sub_6B36:
	note G#4, 16
	note D#4, 12
	note D#5, 4
	note G#5, 32
	snd_ret

Sub_6B3F:
	note B_4, 16
	note E_4, 12
	note E_5, 4
	note B_5, 32
	snd_ret

Sub_6B48:
	note B_4, 16
	note F#4, 12
	note F#5, 4
	note B_5, 32
	snd_ret

Sub_6B51:
	note A#4, 16
	note D#4, 12
	note D#5, 4
	note A#5, 32
	snd_ret

Sub_6B5A:
	note B_4, 28
	note D#5, 4
	note G#5, 8
	note D#4, 8
	note D#5, 8
	note D#4, 8
	snd_ret

Sub_6B67:
	note A#4, 28
	note D#5, 4
	note A#5, 8
	note D#5, 8
	note A#4, 8
	note D#4, 8
	snd_ret

Sub_6B74:
	note G_4, 16
	note B_4, 12
	note E_5, 4
	note G_5, 8
	note E_4, 8
	note B_4, 8
	note G_4, 8
	snd_ret

Sub_6B83:
	note D_4, 24
	note F#4, 16
	note D_5, 8
	note D_5, 8
	note F#4, 8
	snd_ret

Sub_6B8E:
	note B_4, 28
	note D#5, 4
	note G#5, 8
	note D#5, 8
	note A#4, 8
	note D#4, 8
	snd_ret

Sub_6B9B:
	note A#4, 28
	note D#5, 4
	note A#5, 32
	snd_ret

Sub_6BA2:
	note F_3, 48
	note G_3, 12
	note G#3, 4
	note C_4, 64
	snd_ret

Sub_6BAB:
	note F_4, 48
	note G_4, 12
	note G#4, 4
	note C_5, 64
	snd_ret

Sub_6BB4:
	note F_3, 48
	note G_3, 12
	note F_3, 4
	note C#4, 64
	snd_ret

Sub_6BBD:
	note F_3, 48
	note F_3, 8
	note G_3, 8
	note G#3, 64
	snd_ret

Sub_6BC6:
	note G#4, 48
	note A#4, 12
	note B_4, 4
	note D#4, 64
	note G#3, 48
	note A#3, 12
	note B_3, 4
	note E_4, 64
	note G#3, 48
	note A#3, 12
	note G#3, 4
	note B_3, 64
	note G#4, 48
	note A#4, 12
	note B_4, 4
	note D#4, 64
	snd_ret

Sub_6BE7:
	note G#4, 28
	note C_5, 4
	note F_5, 32
	note G_4, 28
	note C_5, 4
	note G_5, 32
	snd_ret

Sub_6BF4:
	note F_4, 20
	rest 4
	note F_4, 12
	rest 4
	note C_5, 8
	note G#4, 8
	note F_4, 8
	note E_4, 20
	rest 4
	note E_4, 16
	note C_5, 8
	note G_4, 8
	note E_4, 8
	snd_ret

Sub_6C0F:
	note G#4, 28
	note C_5, 4
	note F_5, 8
	note C_5, 8
	note C_5, 12
	note G#4, 4
	note G_4, 28
	note C_5, 4
	note G_5, 8
	note C_5, 8
	note G_4, 8
	note C_4, 8
	note G#4, 28
	note C_5, 4
	note F_5, 8
	note C_5, 8
	note C_5, 12
	note C_4, 4
	note E_4, 8
	note G#4, 16
	note E_4, 4
	note C#5, 4
	note E_5, 8
	note C#5, 8
	note G#4, 8
	note E_4, 8
	note G#4, 28
	note C_5, 4
	note F_5, 8
	note C_5, 8
	note C_5, 8
	note A#4, 8
	note B_3, 8
	note D#4, 16
	note D#4, 4
	note B_4, 4
	note D#5, 8
	note B_4, 8
	note B_4, 8
	note D#4, 8
	note C_5, 28
	note F_5, 4
	note G#5, 8
	note C_6, 8
	note G#5, 8
	note C_5, 8
	note E_4, 28
	note C_5, 4
	note G_5, 8
	note C_5, 8
	note G_4, 8
	note C_4, 8
	snd_ret

Sub_6C78:
	snd_call_1 Sub_6BA2
	snd_call_1 Sub_6BB4
	snd_call_1 Sub_6BBD
	snd_call_1 Sub_6BA2
	snd_ret

Song10_Ch1:
	snd_duty25_env $57
	snd_call_2 Sub_6BE7
	snd_duty25_env $78
	snd_vibrato $03, $01, $01
	note F_3, 16
	note G#3, 8
	note G_3, 8
	note F_3, 8
	note C_4, 8
	note G_4, 12
	note F_4, 4
	note E_4, 64
	note F_3, 16
	note G#3, 8
	note G_3, 8
	note F_3, 8
	note C_4, 8
	note G_4, 12
	note F_4, 4
	note C#4, 64
	note F_3, 16
	note G#3, 8
	note G_3, 8
	note F_3, 8
	note C_4, 8
	note F_4, 8
	note G_4, 8
	note G#4, 64
	note G_4, 24
	note F_4, 40
	note G_4, 64
Loop_6CC6:
	snd_duty25_env $97
	note C#5, 12
	note C_5, 4
	rest 32
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note C#5, 12
	note C_5, 8
	rest 20
	note C_5, 4
	rest 4
	note C#5, 4
	rest 4
	note C_5, 8
	note G#4, 24
	note F_4, 4
	note G#4, 4
	note C#5, 8
	note C_5, 8
	note G#4, 8
	note F_4, 8
	note E_4, 28
	rest 16
	note F_5, 4
	note G#4, 4
	rest 4
	note A#4, 4
	rest 4
	note C#5, 12
	note C_5, 4
	rest 32
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note B_4, 28
	note A#4, 4
	note G#4, 16
	note A#4, 8
	note G#4, 8
	note C_5, 36
	rest 8
	note G#5, 4
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note E_5, 28
	note C#5, 4
	note C_5, 32
	snd_duty25_env $78
	note F_3, 16
	note G#3, 8
	note G_3, 8
	note F_3, 8
	note C_4, 8
	note G_4, 12
	note F_4, 4
	note E_4, 64
	note F_3, 16
	note G#3, 8
	note G_3, 8
	note F_3, 8
	note C_4, 8
	note G_4, 12
	note F_4, 4
	note C#4, 64
	note F_3, 16
	note G#3, 8
	note G_3, 8
	note F_3, 8
	note C_4, 8
	note F_4, 8
	note G_4, 8
	note G#4, 16
	note B_3, 8
	note A#3, 8
	note G#3, 8
	note D#4, 8
	note G#4, 8
	note A#4, 8
	note C_5, 24
	note G#4, 12
	rest 8
	note G#5, 4
	note F_5, 8
	note C_5, 8
	note E_5, 8
	note C#5, 8
	note C_5, 8
	rest 4
	note C#5, 4
	note C_5, 8
	note A#4, 8
	note G#4, 8
	note G_4, 8
	snd_duty50_env $78
	snd_vibrato $02, $01, $01
	note G#4, 16
	note B_4, 8
	note A#4, 8
	note G#4, 8
	note D#5, 8
	note A#5, 12
	note G#5, 4
	note G_5, 64
	note G#4, 16
	note B_4, 8
	note A#4, 8
	note G#4, 8
	note D#5, 8
	note A#5, 12
	note G#5, 4
	note E_5, 64
	note G#4, 16
	note B_4, 8
	note A#4, 8
	note G#4, 8
	note D#5, 8
	note G#5, 8
	note A#5, 8
	note B_5, 64
	note A#5, 24
	note G#5, 40
	note A#5, 64
	snd_duty25_env $97
	snd_vibrato $03, $01, $01
	note E_5, 12
	note D#5, 4
	rest 32
	note G#5, 4
	rest 4
	note D#5, 4
	rest 4
	note E_5, 12
	note D#5, 8
	rest 20
	note D#5, 4
	rest 4
	note E_5, 4
	rest 4
	note D#5, 8
	note B_4, 24
	note G#4, 4
	note B_4, 4
	note E_5, 8
	note D#5, 8
	note B_4, 8
	note G#4, 8
	note G_4, 28
	rest 16
	note G#5, 4
	note B_4, 4
	rest 4
	note C#5, 4
	rest 4
	note E_5, 12
	note D#5, 4
	rest 32
	note G#5, 4
	rest 4
	note D#5, 4
	rest 4
	note D_5, 28
	note C#5, 4
	note B_4, 16
	note C#5, 8
	note B_4, 8
	note D#5, 36
	rest 8
	note B_5, 4
	note G#5, 4
	rest 4
	note D#5, 4
	rest 4
	note G_5, 28
	note E_5, 4
	note D#5, 32
	snd_duty50_env $78
	snd_vibrato $02, $01, $01
	note G#4, 16
	note B_4, 8
	note A#4, 8
	note G#4, 8
	note D#5, 8
	note A#5, 12
	note G#5, 4
	note G_5, 64
	note G#4, 16
	note B_4, 8
	note A#4, 8
	note G#4, 8
	note D#5, 8
	note A#5, 12
	note G#5, 4
	note E_5, 64
	note G#4, 16
	note B_4, 8
	note A#4, 8
	note G#4, 8
	note D#5, 8
	note G#5, 8
	note A#5, 8
	note B_5, 16
	note D_5, 8
	note C#5, 8
	note B_4, 8
	note F#5, 8
	note B_5, 8
	note C#6, 8
	note D#6, 24
	note B_5, 12
	rest 8
	note B_5, 4
	note G#5, 8
	note D#5, 8
	note G_5, 8
	note E_5, 8
	note D#5, 8
	rest 4
	note E_5, 4
	note D#5, 8
	note C#5, 8
	note B_4, 8
	note A#4, 8
	snd_call_2 Sub_6A09
	snd_jump Loop_6CC6

Song10_Ch2:
	snd_duty25_env $57
	snd_call_2 Sub_6BF4
	snd_call_1 Sub_6C0F
Loop_6EA0:
	snd_call_1 Sub_6A40
	snd_call_1 Sub_6A49
	snd_call_1 Sub_6A54
	snd_call_1 Sub_6A5F
	snd_call_1 Sub_6A40
	snd_call_1 Sub_6A68
	snd_call_1 Sub_6A54
	snd_call_1 Sub_6A49
	snd_call_1 Sub_6A71
	snd_call_1 Sub_6A80
	snd_call_1 Sub_6A71
	snd_call_1 Sub_6A8D
	snd_call_1 Sub_6A9A
	snd_call_1 Sub_6ACD
	snd_call_1 Sub_6AEA
	snd_call_1 Sub_6B07
	snd_call_1 Sub_6ACD
	snd_call_1 Sub_6B24
	snd_call_1 Sub_6B2D
	snd_call_1 Sub_6B36
	snd_call_1 Sub_6B3F
	snd_call_1 Sub_6B24
	snd_call_1 Sub_6B48
	snd_call_1 Sub_6B36
	snd_call_1 Sub_6B51
	snd_call_1 Sub_6B5A
	snd_call_1 Sub_6B67
	snd_call_1 Sub_6B5A
	snd_call_1 Sub_6B74
	snd_call_1 Sub_6B5A
	snd_call_1 Sub_6B83
	snd_call_1 Sub_6B8E
	snd_call_1 Sub_6B9B
	snd_call_2 Sub_6C0F
	snd_jump_back Loop_6EA0

Song10_Ch3:
	snd_duty_env_b $D7, $40
	snd_wave $70
	snd_call_1 Sub_6BA2
	snd_call_1 Sub_6BAB
	snd_call_1 Sub_6C78
Loop_6F16:
	snd_call_1 Sub_6C78
	snd_call_1 Sub_6BA2
	snd_call_1 Sub_6BB4
	snd_call_1 Sub_6BBD
	note F_3, 48
	note G_3, 12
	note G#3, 4
	note C_4, 32
	note G_4, 32
	snd_call_3 Sub_6BC6
	snd_call_2 Sub_6C78
	snd_jump_back Loop_6F16

Sub_6F34:
	snd_duty50_env $66
	note G#3, 8
	note B_3, 16
	snd_length_8
	note G#3
	note B_3
	note E_4
	note G#3
	note B_3
	note C#4
	snd_length $10
	note E_4
	note C#4
	snd_length_8
	note C#4
	note E_4
	note C#4
	snd_length_0
	snd_ret

Sub_6F4B:
	note E_3, 8
	note G#3, 16
	snd_length_8
	note E_3
	note G#3
	note E_4
	note G#3
	note C#3
	note G_3
	note C_4
	note B_3
	note G_3
	note E_4
	note D_4
	note E_4
	note C_4
	snd_length_0
	snd_ret

Sub_6F5F:
	note E_3, 8
	note G#3, 16
	note E_3, 16
	note E_3, 8
	note C#4, 8
	note E_3, 8
	note B_3, 8
	note G#3, 8
	note A_3, 8
	note D#4, 24
	note F#3, 16
	snd_ret

Sub_6F76:
	snd_wave $80
	note E_3, 16
	snd_wave $20
	note E_5, 8
	snd_wave $80
	note E_3, 8
	rest 8
	note B_3, 8
	note E_4, 8
	note B_3, 8
	note A_3, 16
	snd_wave $20
	note A_5, 8
	snd_wave $80
	note A_3, 8
	snd_wave $20
	note E_5, 8
	snd_wave $80
	note G#3, 8
	note A_3, 8
	note B_3, 8
	snd_ret

Sub_6FA1:
	note C#4, 16
	note E_5, 8
	note C#4, 8
	rest 8
	note G#3, 8
	note C#4, 8
	note G#3, 8
	note C_4, 16
	rest 8
	note C_4, 8
	rest 8
	note G_3, 8
	note C_4, 8
	note D_4, 8
	snd_ret

Sub_6FBE:
	note C#4, 16
	snd_wave $20
	note E_5, 8
	snd_wave $80
	note C#4, 8
	snd_wave $20
	note C#5, 8
	snd_wave $80
	note G#3, 8
	note C#4, 8
	note G#3, 8
	note B_3, 16
	snd_wave $20
	note F#4, 8
	snd_wave $80
	note B_3, 8
	rest 8
	note F#3, 8
	note B_3, 8
	note D#4, 8
	snd_ret

Sub_6FE7:
	note E_3, 16
	snd_wave $20
	note E_5, 8
	snd_wave $80
	note E_3, 8
	rest 8
	note B_3, 8
	note E_4, 8
	note B_3, 8
	note A_3, 16
	snd_wave $20
	note A_4, 8
	snd_wave $80
	note A_3, 8
	snd_wave $20
	note E_5, 8
	snd_wave $80
	note G#3, 8
	note A_3, 8
	note B_3, 8
	snd_ret

Sub_7010:
	note C#3, 16
	rest 8
	note C#3, 8
	snd_wave $20
	note G#4, 8
	snd_wave $80
	note C#3, 8
	note D#3, 8
	note E_3, 8
	note G#3, 16
	rest 8
	note G#3, 8
	note G#4, 8
	snd_wave $20
	note B_4, 16
	snd_wave $80
	note G#3, 8
	snd_ret

Sub_7033:
	note B_2, 16
	snd_wave $20
	note D#5, 8
	snd_wave $80
	note B_2, 8
	rest 8
	note B_2, 8
	note C#3, 8
	note E_3, 8
	note F#3, 8
	note E_3, 8
	snd_wave $20
	note F#4, 8
	snd_wave $80
	note F#3, 8
	snd_wave $20
	note A_4, 8
	snd_wave $80
	note E_3, 8
	note F#3, 8
	note A_3, 8
	snd_ret

Sub_705E:
	note C#3, 48
	note D#3, 8
	note E_3, 8
	note G#3, 16
	rest 8
	snd_wave $20
	note D#5, 8
	snd_wave $80
	note G#3, 8
	snd_wave $20
	note B_4, 16
	snd_wave $80
	note G#3, 8
	snd_ret

Sub_7079:
	note F#3, 32
	note F#3, 8
	note C#5, 24
	note B_3, 8
	note C#4, 8
	snd_wave $20
	note F#5, 8
	snd_wave $80
	note B_3, 40
	snd_ret

Sub_708C:
	note B_2, 16
	snd_wave $20
	note D#5, 8
	snd_wave $80
	note B_2, 8
	rest 8
	note B_2, 8
	note C#3, 8
	note E_3, 8
	note F#3, 8
	note E_3, 8
	snd_wave $20
	rest 8
	note C#5, 16
	snd_wave $80
	note E_3, 8
	note F#3, 8
	note A_3, 8
	snd_ret

Sub_70B1:
	note C#3, 48
	note D#3, 8
	note E_3, 8
	note G#3, 16
	rest 16
	note G#3, 8
	rest 8
	snd_wave $20
	note F#4, 8
	snd_wave $80
	note G#3, 8
	snd_ret

Sub_70C8:
	note F#3, 32
	note F#3, 8
	snd_wave $20
	note C#5, 8
	snd_wave $80
	note F#4, 8
	note F#3, 8
	note B_3, 8
	note C#4, 8
	rest 8
	note B_2, 40
	snd_ret

Sub_70DF:
	note $BE, 4
	rest 12
	note $C0, 4
	rest 4
	note $BE, 4
	rest 12
	note $BE, 4
	rest 4
	note $C0, 4
	rest 12
	snd_ret

Sub_70F4:
	snd_call_1 Sub_6F34
	snd_call_1 Sub_6F4B
	snd_call_1 Sub_6F34
	note E_3, 8
	note G#3, 16
	note A_3, 16
	note E_4, 8
	note A_3, 8
	note C#4, 8
	note D#4, 8
	note B_3, 16
	note B_3, 8
	note D#4, 8
	note B_3, 8
	note F#4, 8
	note B_3, 8
	snd_ret

Sub_7118:
	snd_call_1 Sub_6F76
	snd_call_1 Sub_6FA1
	snd_call_1 Sub_6F76
	snd_call_1 Sub_6FBE
	snd_ret

Sub_7125:
	snd_call_1 Sub_70DF
	note $BE, 4
	rest 12
	note $C0, 4
	rest 4
	note $BE, 4
	note $C0, 4
	rest 8
	note $BE, 4
	rest 4
	note $C0, 4
	rest 12
	snd_call_1 Sub_70DF
	note $BE, 4
	rest 12
	note $C0, 4
	rest 4
	note $BE, 4
	rest 12
	note $C0, 4
	rest 4
	note $C0, 4
	rest 4
	note $C0, 4
	rest 4
	snd_ret

Song11_Ch1:
	snd_duty50_env $96
	snd_transpose $0C
	snd_vibrato $02, $01, $01
	note B_3, 48
	note E_4, 16
	note E_4, 32
	note E_4, 16
	note E_4, 16
	note E_3, 16
	note G#3, 48
	note G_3, 24
	rest 40
Loop_7174:
	snd_duty50_env $98
	snd_transpose $00
	note E_5, 40
	note G#5, 8
	note D#6, 8
	note E_6, 8
	note A_5, 40
	note G#5, 24
	note C#5, 56
	note D#5, 8
	note E_5, 32
	note B_4, 8
	note C_5, 8
	note E_5, 8
	note G_5, 8
	note G#5, 40
	note E_5, 8
	note D#6, 8
	note E_6, 8
	note A_5, 40
	note G#5, 24
	note C#5, 64
	note B_4, 64
	snd_duty25_env $9D
	snd_vibrato $03, $01, $01
	note E_5, 40
	note G#4, 8
	note D#5, 8
	note E_5, 8
	note A_4, 40
	note G#4, 24
	note C#4, 56
	note D#4, 8
	note E_4, 32
	note B_4, 8
	note C_5, 8
	note E_5, 8
	note G_5, 8
	note G#5, 40
	note E_5, 8
	note D#5, 8
	note E_5, 8
	note A_4, 40
	note B_4, 24
	note C#5, 64
	note B_4, 64
	snd_duty12_env $D5
	snd_vibrato $02, $01, $01
	note E_5, 40
	note G#4, 8
	note D#5, 8
	note E_5, 8
	note A_4, 40
	note G#4, 24
	note C#4, 56
	note D#4, 8
	note E_4, 32
	note B_4, 8
	note C_5, 8
	note E_5, 8
	note G_5, 8
	note G#5, 40
	note E_5, 8
	note D#5, 8
	note E_5, 8
	note A_4, 48
	note B_4, 16
	note C#5, 64
	note B_4, 48
	snd_duty50_env $76
	snd_vibrato_off
	note C#4, 8
	note D#4, 8
	note C#4, 16
	note C#4, 16
	rest 8
	snd_duty50_env $9E
	snd_vibrato $02, $01, $01
	note C#5, 8
	note E_5, 8
	note G#5, 8
	note B_5, 16
	note C#6, 8
	note B_5, 24
	note G#5, 8
	note F#5, 8
	note B_5, 48
	note C#6, 8
	note A_5, 72
	snd_duty50_env $76
	snd_vibrato_off
	note G#4, 24
	note E_4, 24
	snd_duty50_env $9E
	snd_vibrato $02, $01, $01
	note E_5, 8
	note G#5, 8
	note B_5, 16
	note C#6, 8
	note B_5, 24
	note G#5, 8
	note F#5, 8
	note A_5, 48
	note G#5, 8
	note F#5, 64
	rest 8
	snd_duty50_env $76
	snd_vibrato_off
	note C#4, 16
	note C#4, 16
	snd_duty50_env $96
	snd_vibrato $02, $01, $01
	rest 8
	note C#5, 8
	note E_5, 8
	note G#5, 8
	note B_5, 16
	note C#6, 8
	note B_5, 24
	note G#5, 8
	note F#5, 8
	note B_5, 48
	note C#6, 8
	note A_5, 72
	note G#5, 48
	note E_5, 8
	note G#5, 8
	note B_5, 16
	note C#6, 8
	note B_5, 24
	note G#5, 8
	note F#5, 8
	note A_5, 48
	note G#5, 8
	note F#5, 72
	snd_jump Loop_7174

Song11_Ch2:
	snd_duty50_env $96
	snd_transpose $0C
	note G#3, 40
	rest 8
	note G#3, 16
	note C#4, 32
	note C#4, 16
	note C#4, 8
	note G#3, 8
	note C#3, 24
	snd_length_8
	note G#2
	note C#3
	note E_3
	note C#3
	note E_3
	rest
	note G_2
	note C_3
	note G_3
	note B_2
	note G_3
	note C_3
	note G_3
	snd_length_0
Loop_72AF:
	snd_call_2 Sub_70F4
	snd_call_1 Sub_6F34
	snd_call_1 Sub_6F4B
	snd_call_1 Sub_6F34
	note E_3, 8
	note G#3, 16
	note A_3, 16
	note E_4, 8
	note A_3, 8
	note C#4, 8
	note D#4, 8
	note B_3, 16
	note B_3, 8
	note D#4, 8
	note B_3, 8
	note F#3, 8
	note B_2, 8
	snd_call_1 Sub_6F5F
	note B_2, 16
	note B_3, 8
	note F#3, 16
	note B_2, 8
	note D#4, 8
	note B_2, 8
	note C#4, 8
	note A_3, 16
	note C#4, 16
	note G#3, 8
	note A_3, 8
	note C#4, 8
	note E_4, 24
	note C#5, 16
	note G#2, 8
	note G#4, 8
	note C#4, 8
	note B_3, 8
	note G#3, 8
	note A_3, 16
	note G#3, 16
	note F#3, 8
	note B_3, 8
	snd_length_8
	note F#3
	note A_3
	note C#4
	note E_4
	note A_4
	note G#4
	note F#3
	note F#2
	snd_length $18
	note B_2
	snd_length_8
	note D#4
	note B_3
	note F#4
	note E_4
	note D#4
	snd_length_0
	snd_call_1 Sub_6F5F
	note B_2, 16
	note B_3, 8
	note F#3, 16
	snd_length_8
	note B_2
	note D#4
	note B_2
	note C#4
	note A_3
	note F#3
	note F#2
	note A_3
	note G#3
	note A_3
	note C#4
	snd_length_0
	note E_4, 24
	note C#5, 16
	snd_length_8
	note G#2
	note G#4
	note C#4
	note B_3
	note G#3
	note A_3
	note D#4
	note G#3
	snd_length $10
	note B_3
	snd_length_8
	note B_3
	note F#3
	note A_3
	note C#4
	note E_4
	note A_4
	snd_length_0
	note G#4, 24
	note B_2, 16
	snd_length_8
	note F#4
	note D#4
	note B_3
	note F#4
	note E_4
	note D#4
	snd_length_0
	snd_jump_back Loop_72AF

Song11_Ch3:
	snd_duty_env_b $D7, $40
	snd_wave $70
	note E_3, 40
	note B_3, 8
	note B_4, 8
	note B_3, 8
	note A_3, 24
	note A_3, 8
	note A_4, 8
	note A_3, 8
	note G#3, 16
	note C#3, 64
	note C_3, 64
Loop_7370:
	snd_call_2 Sub_7118
	snd_call_1 Sub_6F76
	snd_call_1 Sub_6FA1
	snd_call_1 Sub_6FE7
	snd_call_1 Sub_6FBE
	snd_call_1 Sub_7010
	snd_call_1 Sub_7033
	snd_call_1 Sub_705E
	snd_call_1 Sub_7079
	snd_call_1 Sub_7010
	snd_call_1 Sub_708C
	snd_call_1 Sub_70B1
	snd_call_1 Sub_70C8
	snd_jump_back Loop_7370

Song11_Ch4:
	snd_env $A1
	snd_transpose $03
	rest 192
	rest 16
	note $C0, 4
	rest 20
	note $C0, 4
	rest 4
	note $C0, 4
	rest 4
	note $C0, 4
	rest 4
Loop_73B1:
	snd_call $0A, Sub_7125
	snd_jump_back Loop_73B1

Sub_73B7:
	snd_call_1 Sub_749C
	snd_legato_off
	rest 5
	snd_legato_off
	snd_call_1 Sub_749C
	snd_legato_off
	rest 5
	snd_legato_off
	snd_call_2 Sub_74A1
	snd_legato_off
	rest 4
	snd_call_1 Sub_74A7
	snd_legato_off
	rest 4
	snd_call_1 Sub_74A7
	snd_legato_off
	rest 4
	note A#3, 4
	snd_call_2 Sub_74AD
	snd_legato_off
	rest 8
	snd_call_1 Sub_749C
	snd_legato_off
	rest 5
	snd_legato_off
	snd_call_1 Sub_749C
	snd_legato_off
	rest 5
	snd_legato_off
	snd_call_1 Sub_74A1
	snd_legato_off
	rest 8
	snd_call_1 Sub_74A7
	snd_legato_off
	rest 4
	snd_call_1 Sub_74A7
	snd_legato_off
	rest 4
	note A#3, 4
	snd_call_1 Sub_74B3
	snd_legato_off
	rest 3
	note G_3, 8
	snd_ret

Sub_740A:
	snd_call_8 Sub_74BA
	snd_legato_off
	snd_call_8 Sub_74C0
	snd_legato_off
	snd_call_6 Sub_74C6
	snd_legato_off
	rest 2
	snd_legato_off
	snd_call_4 Sub_4E79
	snd_legato_off
	snd_call_4 Sub_74CD
	snd_legato_off
	snd_call_8 Sub_74D3
	snd_legato_off
	snd_call_6 Sub_74D3
	snd_legato_off
	snd_call_2 Sub_74D3
	snd_legato_off
	snd_call_2 Sub_74D9
	snd_legato_off
	snd_call_2 Sub_74D9
	snd_legato_off
	snd_call_2 Sub_74D9
	snd_legato_off
	snd_call_2 Sub_74DF
	snd_legato_off
	snd_call_1 Sub_74D9
	snd_legato_off
	rest 32
	snd_ret

Sub_7444:
	note F_3, 8
	rest 8
	note G#3, 8
	rest 8
	note G_3, 8
	rest 4
	note C_4, 4
	rest 8
	note E_3, 8
	note F_3, 8
	rest 8
	note G#3, 8
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	note C_4, 4
	rest 4
	note F_4, 4
	rest 4
	note C_4, 8
	snd_ret

Sub_746F:
	note NOISE_9, 2
	rest 14
	note $BD, 2
	rest 10
	note NOISE_9, 2
	rest 10
	note NOISE_9, 2
	rest 6
	note $BD, 2
	rest 14
	note NOISE_9, 2
	rest 14
	note $BD, 2
	rest 10
	note NOISE_9, 2
	rest 10
	note NOISE_9, 2
	rest 6
	note $BD, 2
	rest 6
	note NOISE_9, 2
	rest 6
	snd_ret

Sub_749C:
	snd_legato
	note F_4
	note A_4
	note C_5
	snd_ret

Sub_74A1:
	snd_legato
	note F_4
	note G#4
	note B_4
	note D_5
	snd_ret

Sub_74A7:
	snd_legato
	note F_4
	note G_4
	note A#4
	note D_5
	snd_ret

Sub_74AD:
	snd_legato
	note E_4
	note G_4
	note C_5
	note E_5
	snd_ret

Sub_74B3:
	snd_legato
	note C_4
	note G_4
	note A_4
	note C_5
	note E_5
	snd_ret

Sub_74BA:
	snd_legato
	note A#4
	note F_5
	note G_5
	note A#5
	snd_ret

Sub_74C0:
	snd_legato
	note B_4
	note F_5
	note G#5
	note B_5
	snd_ret

Sub_74C6:
	snd_legato
	note C_5
	note F_5
	note A_5
	note C_6
	note D_6
	snd_ret

Sub_74CD:
	snd_legato
	note C_5
	note F_5
	note A_5
	note C_6
	snd_ret

Sub_74D3:
	snd_legato
	note G_5
	note B_5
	note D_6
	note E_6
	snd_ret

Sub_74D9:
	snd_legato
	note C_5
	note G_5
	note C_6
	note E_6
	snd_ret

Sub_74DF:
	snd_legato
	note D_5
	note D_6
	snd_ret

Song12_Ch1:
	rest 128
Loop_74E5:
	snd_duty50_env $D7
	snd_vibrato $02, $01, $01
	note D_5, 12
	note C_5, 4
	rest 32
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 4
	rest 28
	note F_5, 4
	note D_5, 4
	rest 4
	note F_5, 8
	note A_5, 4
	rest 4
	note A_5, 4
	rest 4
	note A_5, 4
	note G#5, 4
	rest 4
	note A_5, 4
	rest 4
	note F_5, 4
	rest 4
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 4
	rest 36
	note A_4, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 4
	rest 32
	note F_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 4
	rest 28
	note F_5, 4
	note D_5, 4
	rest 4
	note F_5, 8
	note A_5, 4
	rest 4
	note C_6, 4
	rest 4
	note G#5, 4
	note G_5, 4
	rest 4
	note F_5, 4
	rest 4
	note G#5, 4
	rest 4
	note G_5, 4
	rest 4
	note C_5, 4
	rest 4
	note D_5, 12
	note C_5, 4
	rest 52
	note D_5, 12
	note A#4, 8
	rest 36
	note D_5, 8
	note C_5, 4
	rest 4
	note D_5, 4
	rest 4
	note C_5, 4
	note D_5, 4
	rest 4
	note A_4, 24
	rest 4
	note A_4, 8
	note G_4, 8
	note F#4, 4
	note G_4, 4
	rest 4
	note F#4, 4
	rest 4
	note G_4, 4
	rest 4
	note A_4, 4
	note B_4, 4
	rest 12
	note B_4, 8
	note C_5, 4
	rest 4
	note B_4, 4
	rest 4
	note C_5, 4
	rest 4
	note B_4, 4
	note C_5, 4
	rest 32
	snd_jump_back Loop_74E5

Song12_Ch2:
	snd_duty25_env $B6
	snd_call_1 Sub_73B7
Loop_75C0:
	snd_duty25_env $B6
	snd_call_4 Sub_73B7
	snd_duty25_env $88
	snd_call_1 Sub_740A
	snd_jump_back Loop_75C0

Song12_Ch3:
	snd_duty_env_b $10, $20
	snd_wave $70
	rest 128
Loop_75D3:
	snd_call_4 Sub_7444
	note A#3, 8
	rest 4
	note A#3, 8
	rest 4
	note A#3, 8
	note B_3, 8
	rest 4
	note B_3, 8
	rest 4
	note B_3, 8
	note C_4, 8
	rest 4
	note C_4, 8
	rest 4
	note C_4, 8
	note D_4, 8
	rest 4
	note A_3, 8
	rest 4
	note D_4, 8
	note G_3, 8
	rest 4
	note G_3, 8
	rest 4
	note G_3, 4
	rest 4
	note G_3, 8
	rest 4
	note G_3, 8
	rest 4
	note B_3, 8
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note D_4, 4
	note C_4, 4
	rest 8
	note G_3, 4
	note G_3, 4
	snd_slide $01, $18, $E8, $00, $00
	note C_5, 16
	snd_jump_back Loop_75D3

Song12_Ch4:
	snd_env $F2
	rest 128
Loop_7638:
	snd_call_3 Sub_746F
	note NOISE_9, 2
	rest 14
	note $BD, 2
	rest 10
	note NOISE_9, 2
	rest 10
	note NOISE_9, 2
	rest 6
	note $BD, 2
	rest 14
	note NOISE_9, 2
	rest 14
	note $BD, 2
	rest 10
	note NOISE_9, 2
	rest 10
	note NOISE_9, 2
	rest 6
	note $BD, 2
	rest 6
	note $BD, 1
	rest 3
	note $BD, 2
	rest 2
	snd_call_1 Sub_746F
	note NOISE_9, 2
	rest 14
	note $BD, 2
	rest 10
	note NOISE_9, 2
	rest 10
	note NOISE_9, 2
	rest 6
	note $BD, 2
	rest 14
	note $BD, 2
	rest 6
	note $BD, 2
	rest 6
	note $BD, 2
	rest 6
	note $BD, 1
	rest 3
	note $BD, 2
	rest 34
	snd_jump_back Loop_7638

ClearPage:
	xor a

ClearPage_Loop:
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	dec d
	jr nz,ClearPage_Loop
	ret

SndPlaySong:
	push af
	ld a,b
	call SndInitSong
	xor a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR52],a
	ldh [rNR51],a
	ld a,$77
	ldh [rNR50],a
	pop af
	ret

SndStopAll:
	push af
	xor a	; overwritten at once: NR52 = l, [$FF27] = h
	ld a,l
	ldh [rNR52],a
	ld a,h
	ldh [$FF27],a
	ld hl,wSndCh1
	ld d,$0F
	call ClearPage
	ld hl,wSndCh2
	ld d,$0F
	call ClearPage
	ld hl,wSndCh3
	ld d,$0F
	call ClearPage
	ld hl,wSndCh4
	ld d,$0F
	call ClearPage
	pop af
	ret

StartSfxRequest:
	and a	; a = request n: SFX number 2(n - 1) + 1
	jr z,StartSfxRequest_Go
	dec a
	rla
	set 0,a

StartSfxRequest_Go:
	jp SndStartSfx

SndUpdateSfxRequests:
	push af
	ld a,[wSfxRequest1]
	and a
	jr z,SndUpdateSfxRequests_2
	ld b,$DA
	call StartSfxRequest

SndUpdateSfxRequests_2:
	ld a,[wSfxRequest2]
	and a
	jr z,SndUpdateSfxRequests_3
	ld b,$DB
	call StartSfxRequest

SndUpdateSfxRequests_3:
	ld a,[wSfxRequest3]
	and a
	jr z,SndUpdateSfxRequests_4
	ld b,$DC
	call StartSfxRequest

SndUpdateSfxRequests_4:
	ld a,[wSfxRequest4]
	and a
	jr z,SndClearSfxRequests_Do
	ld b,$DD
	call StartSfxRequest

SndClearSfxRequests_Do:
	xor a
	ld hl,wSfxRequest1
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl],a
	pop af
	ret

SndClearSfxRequests:
	push af
	jr SndClearSfxRequests_Do

SndSetLevelSong:
	push af
	ld a,[wLevel]
	cp $5F	; levels $5F and up use entry $5E
	jr c,SndSetLevelSong_Get
	ld a,$5E

SndSetLevelSong_Get:
	ld c,a
	ld b,$00
	ld hl,TblLevelSong
	add hl,bc
	ld a,[hl]
	ld [wLevelSong],a
	pop af
	ret

TblLevelSong:	; song per level ($5F entries)
	db 11, 4, 11, 4, 3, 3, 11, 4, 11, 3, 7, 4, 7, 3, 11, 4	; $00
	db 7, 3, 3, 4, 4, 4, 11, 4, 11, 5, 11, 4, 3, 5, 11, 3	; $10
	db 3, 5, 11, 5, 4, 11, 3, 5, 11, 3, 5, 11, 5, 4, 5, 4	; $20
	db 3, 1, 5, 4, 3, 9, 9, 3, 4, 5, 4, 5, 3, 4, 5, 4	; $30
	db 9, 2, 2, 3, 2, 2, 2, 3, 2, 2, 2, 2, 3, 2, 2, 3	; $40
	db 2, 2, 2, 10, 10, 1, 4, 11, 5, 4, 2, 11, 5, 4, 2	; $50

