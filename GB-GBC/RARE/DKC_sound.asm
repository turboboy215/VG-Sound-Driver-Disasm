; Donkey Kong Country (UE) (M5) - sound driver, music/SFX data and the raw PCM player (Rare)
; Sections: the driver in bank 0, its command tables (bank 0, $3F00), the songs in banks 1 and 2,
; the SFX in bank 2, and the raw PCM code and sample table in banks $50-$52.
; The sample data itself is not included (see DKC_SoundDriver.md and dkc_samples.py).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "DKC_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "DKC_macros.inc"

SECTION "DKC sound driver", ROM0[$2F0E]


SndInit:
	ld a,$04	; driver pages are in WRAM bank 4
	ldh [rSVBK],a
	xor a
	ld hl,wSndCh1
	ld bc,$0400
	call FillMemory	; clear $D000-$D3FF
	xor a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$8F
	ldh [rNR52],a
	ld a,$77
	ldh [rNR50],a
	ld a,$FF
	ldh [rNR51],a
	xor a
	ld [wSfxRequest1],a
	ld [wSfxRequest2],a
	ld [wSfxRequest3],a
	ld [wSfxRequest4],a
	ret

SndIsMusicOn:
	ld a,$04	; returns a = 0 if no channel plays music
	ldh [rSVBK],a
	xor a
	ld hl,wSndCh1 + CH_MUS_ON
	or [hl]
	inc h
	or [hl]
	inc h
	or [hl]
	inc h
	or [hl]
	ret

SndIsSfxOn:
	ld a,$04	; d = channel (1-4), e = SFX number: z if it plays
	ldh [rSVBK],a
	ld a,$CF
	add d
	ld h,a
	ld l,CH_SFX_ON
	ld a,[hl]
	cp e
	ret

SndStartSfx:
	ld h,b	; b = page, a = SFX number; bit 0 = may not be interrupted by an SFX without bit 0
	ld l,CH_SFX_ON
	bit 0,a
	jr nz,SndStartSfx_Go
	bit 0,[hl]
	ret nz

SndStartSfx_Go:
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

TblSongBank:	; ROM bank of each song's sequences
	db $00, $02, $02, $02, $02, $02, $02, $02, $02, $02, $02, $02, $02, $02, $02, $01	; 0
	db $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01, $01	; 16
	db $01, $01, $00	; 32

SndPlaySong:
	ld hl,wSndSong	; a = song; bit 7 = start it again even if it is already playing
	cp [hl]
	ret z
	and $7F
	ld [hl],a
	push af
	ld a,$04
	ldh [rSVBK],a
	xor a
	ld hl,wSndCh1
	ld bc,$0400
	call FillMemory
	pop af

SndInitSong:
	ld c,a	; a = song number
	xor a
	ld b,a
	ld hl,TblSongTempo
	add hl,bc
	ld [wSndSweep],a	; wSndSweep = 0
	ld [wSndTempoAcc],a	; wSndTempoAcc = 0
	ld a,[hl]
	ld [wSndTempo],a
	ld a,[$4000]	; every bank starts with its own number: save the current bank
	push af
	ld hl,TblSongBank
	add hl,bc
	ld a,[hl]
	ld [wSndMusicBank],a	; TblSongBank: the bank with the song's data
	ld [$2000],a	; map it for the table reads below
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

SndPlaySong_Loop:
	ld l,CH_MUS_PTR
	ld a,[de]
	inc de
	ld [hl+],a
	ld a,[de]
	inc de
	ld [hl+],a
	xor a
	ld l,CH_TRANSPOSE2
	ld [hl-],a
	ld [hl-],a
	ld [hl-],a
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
	jr c,SndPlaySong_Loop
	pop af
	ld [$2000],a
	ret

SndFrame:
	ld a,$04	; once per frame
	ldh [rSVBK],a
	call SndUpdate
	call SndDoSfxRequests
	ret

SndDoSfxRequests:
	ld a,[sOptions]	; bit 2 of sOptions: no SFX
	bit 2,a
	ret nz
	ld a,$02
	ld [$2000],a	; TblSfx and the SFX are in bank 2
	ld a,[wSfxRequest1]
	or a
	jr z,SndDoSfxRequests_2
	ld b,$D0
	call SndStartSfx

SndDoSfxRequests_2:
	ld a,[wSfxRequest2]
	or a
	jr z,SndDoSfxRequests_3
	ld b,$D1
	call SndStartSfx

SndDoSfxRequests_3:
	ld a,[wSfxRequest3]
	or a
	jr z,SndDoSfxRequests_4
	ld b,$D2
	call SndStartSfx

SndDoSfxRequests_4:
	ld a,[wSfxRequest4]
	or a
	jr z,SndDoSfxRequests_Clear
	ld b,$D3
	call SndStartSfx

SndDoSfxRequests_Clear:
	xor a
	ld [wSfxRequest1],a
	ld [wSfxRequest2],a
	ld [wSfxRequest3],a
	ld [wSfxRequest4],a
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
	ld a,[wSndMusicBank]
	ld [$2000],a	; map the song's bank for MusUpdate
	ld l,CH_MUS_ON
	ld a,[hl]
	and a
	call nz,MusUpdate	; music
	ld a,$02
	ld [$2000],a	; map bank 2 for SfxUpdate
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
	ld a,[hl+]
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
	ld a,[hl-]
	or a
	jr z,MusReadSeq
	ld a,[hl+]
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

MusPlayNote:
	ld l,CH_TRANSPOSE2	; add both transpositions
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
	ld l,CH_VOL_ALT	; volume alternation: swap nibbles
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
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_DELAY
	ld a,[hl]
	ld l,CH_VIB_TIMER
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
	ld [hl+],a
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
	add [hl]
	ld [hl+],a
	ld a,[hl]
	adc c
	and $07	; bug? clears the length-enable bit 6
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]
	ret

MusVibrato:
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
	res 3,b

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
	call Snd_36B8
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
	add LOW(TblPanMask)
	ld c,a
	adc HIGH(TblPanMask)
	sub c
	ld b,a
	ld a,[bc]
	ld b,a
	cpl
	ret


TblPanMask:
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
	ld a,[hl+]
	ld e,[hl]
	ld d,a
	ld h,b
	ret

MusCmd_JumpBack:
	ld h,b	; de += arg - $100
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

MusCmd_DutyEnvLen:
	ld h,b
	ld l,CH_NRX1
	ld a,[de]
	inc de
	ld [hl+],a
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
	ld [hl+],a
	ld c,CH_VIB_COUNT
	srl a
	adc $00
	ld [bc],a
	inc c
	inc de
	ld a,[de]
	ld [hl+],a
	ld [hl+],a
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
	ld [hl+],a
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
	ld [hl+],a
	ld a,[de]
	inc de
	dec a
	ld [hl-],a
	ld a,[hl+]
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
	add c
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
	add [hl]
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

TblPeriod:	; note $80 + n: NRx3/NRx4 period (n = $41-$4F: channel 4 noise presets)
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

	xor a
	ldh [rNR52],a
	ldh [rNR51],a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$77
	ldh [rNR50],a
	ld a,$10
Snd_36B8:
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

TblWave:	; 9 waves of 16 bytes; snd_wave takes 16 * wave
	db $01, $23, $45, $67, $89, $AB, $CD, $EF, $FE, $DC, $BA, $98, $76, $54, $32, $10	; 0
	db $02, $46, $8A, $CE, $EC, $A8, $64, $20, $02, $46, $8A, $CE, $EC, $A8, $64, $20	; 1
	db $00, $00, $00, $00, $00, $00, $00, $00, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF	; 2
	db $00, $00, $00, $00, $FF, $FF, $FF, $FF, $00, $00, $00, $00, $FF, $FF, $FF, $FF	; 3
	db $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF	; 4
	db $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00	; 5
	db $00, $11, $22, $33, $44, $55, $66, $77, $88, $99, $AA, $BB, $CC, $DD, $EE, $FF	; 6
	db $FF, $EE, $DD, $CC, $BB, $AA, $99, $88, $77, $66, $55, $44, $33, $22, $11, $00	; 7
	db $FF, $00, $EE, $11, $DD, $22, $CC, $33, $BB, $44, $AA, $55, $99, $66, $88, $77	; 8

SndSeq_Empty:	; songs 0, 33, 34
	snd_end

TblSongTempo:	; tempo per song (added to wSndTempoAcc every frame; a carry = one tick)
	db $60, $BA, $80, $BA, $A0, $D0, $80, $BA	; 0
	db $7A, $D0, $E0, $EA, $80, $58, $A0, $80	; 8
	db $F0, $B8, $9C, $A0, $A0, $80, $A8, $70	; 16
	db $6C, $98, $AC, $E0, $A0, $E6, $D8, $E4	; 24
	db $DC, $80, $70	; 32

TblSong:	; channel 1-4 sequences, in the bank given by TblSongBank
	dw SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 0 (bank 0)
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; 1 (bank 2)
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; 2 (bank 2)
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; 3 (bank 2)
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; 4 (bank 2)
	dw Song05_Ch1, Song05_Ch2, Song05_Ch3, Song05_Ch4	; 5 (bank 2)
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; 6 (bank 2)
	dw Song07_Ch1, Song07_Ch2, Song07_Ch3, Song07_Ch4	; 7 (bank 2)
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; 8 (bank 2)
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; 9 (bank 2)
	dw Song10_Ch1, Song10_Ch2, Song10_Ch3, Song10_Ch4	; 10 (bank 2)
	dw Song11_Ch1, Song11_Ch2, Song11_Ch3, Song11_Ch4	; 11 (bank 2)
	dw Song12_Ch1, Song12_Ch2, Song12_Ch3, Song12_Ch4	; 12 (bank 2)
	dw Song13_Ch1, Song13_Ch2, Song13_Ch3, Song13_Ch4	; 13 (bank 2)
	dw Song14_Ch1, Song14_Ch2, Song14_Ch3, Song14_Ch4	; 14 (bank 2)
	dw Song15_Ch1, Song15_Ch2, Song15_Ch3, Song15_Ch4	; 15 (bank 1)
	dw Song16_Ch1, Song16_Ch2, Song16_Ch3, Song16_Ch4	; 16 (bank 1)
	dw Song17_Ch1, Song17_Ch2, Song17_Ch3, Song17_Ch4	; 17 (bank 1)
	dw Song18_Ch1, Song18_Ch2, Song18_Ch3, Song18_Ch4	; 18 (bank 1)
	dw Song19_Ch1, Song19_Ch2, Song19_Ch3, Song19_Ch4	; 19 (bank 1)
	dw Song20_Ch1, Song20_Ch2, Song20_Ch3, Song20_Ch4	; 20 (bank 1)
	dw Song21_Ch1, Song21_Ch2, Song21_Ch3, Song21_Ch4	; 21 (bank 1)
	dw Song22_Ch1, Song22_Ch2, Song22_Ch3, Song22_Ch4	; 22 (bank 1)
	dw Song23_Ch1, Song23_Ch2, Song23_Ch3, Song23_Ch4	; 23 (bank 1)
	dw Song24_Ch1, Song24_Ch2, Song24_Ch3, Song24_Ch4	; 24 (bank 1)
	dw Song25_Ch1, Song25_Ch2, Song25_Ch3, Song25_Ch4	; 25 (bank 1)
	dw Song26_Ch1, Song26_Ch2, Song26_Ch3, Song26_Ch4	; 26 (bank 1)
	dw Song27_Ch1, Song27_Ch2, Song27_Ch3, Song27_Ch4	; 27 (bank 1)
	dw Song28_Ch1, Song28_Ch2, Song28_Ch3, Song28_Ch4	; 28 (bank 1)
	dw Song29_Ch1, Song29_Ch2, Song29_Ch3, Song29_Ch4	; 29 (bank 1)
	dw Song30_Ch1, Song30_Ch2, Song30_Ch3, Song30_Ch4	; 30 (bank 1)
	dw Song31_Ch1, Song31_Ch2, Song31_Ch3, Song31_Ch4	; 31 (bank 1)
	dw Song32_Ch1, Song32_Ch2, Song32_Ch3, Song32_Ch4	; 32 (bank 1)
	dw Song33_Ch1, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 33 (bank 1)
	dw Song34_Ch1, Song34_Ch2, SndSeq_Empty, Song34_Ch4	; 34 (bank 0)

Song34_Ch1:
	snd_end
Song34_Ch2:
	snd_end
Song34_Ch4:
	snd_end

SECTION "DKC sound command tables", ROM0[$3F00]

TblSfxCmd:	; SFX command bytes $00, $02, $04, $06, $08
	dw SfxCmd_End, SfxCmd_DutyEnvLen, SfxCmd_Vibrato, SfxCmd_Slide, SfxCmd_Sweep

TblMusCmd:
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
	dw $0000	; $30 (none: jumps to $0000)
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
	dw $0000	; $42 (none: jumps to $0000)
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

SECTION "DKC songs (bank 1)", ROMX[$4000], BANK[1]

Song33_Ch1:
	snd_duty50_env $F2
	note F#4, 2
	note A#4, 2
	note C#5, 2
	note D#5, 2
	note F#5, 2
	snd_duty50_env $55
	note C#5, 2
	note D#5, 2
	note F#5, 2
	snd_duty50_env $36
	note C#5, 2
	note D#5, 2
	note F#5, 2
	snd_duty50_env $73
	note A_4, 2
	note C#5, 2
	note E_5, 2
	note F#5, 2
	note A_5, 2
	snd_duty50_env $55
	note E_5, 2
	note F#5, 2
	note A_5, 2
	snd_duty50_env $36
	note E_5, 2
	note F#5, 2
	note A_5, 2
	snd_duty50_env $17
	note E_5, 2
	note F#5, 2
	note A_5, 2
	snd_end

Song32_Ch1:
	rest 16

B1_Loop_4043:
	snd_transpose_0
	rest 128
	rest 128
	rest 16
	snd_duty25_env $B3
	note A#4, 16
	snd_duty25_env $92
	note B_4, 42
	snd_duty25_env $B3
	note A#4, 22
	snd_duty25_env $92
	note B_4, 48
	snd_duty25_env $B3
	note A#4, 16
	snd_duty25_env $92
	note B_4, 26
	note E_5, 6
	note D_5, 16
	note B_4, 16
	note A_4, 16
	note G_4, 16
	snd_call_2 B1_Sub_4133
	snd_call_1 B1_Sub_40FC
	snd_duty25_env $B6
	snd_call_1 B1_Sub_4168
	rest 102
	snd_call_1 B1_Sub_407F
	snd_jump_back B1_Loop_4043
	snd_end	; never reached

B1_Sub_407F:
	snd_duty50_env $B4
	note F#5, 26
	snd_duty50_env $B2
	note F#5, 80
	snd_duty50_env $B3
	note E_5, 22
	snd_duty50_env $B4
	note F#5, 26
	snd_duty50_env $B2
	note F#5, 48
	snd_duty50_env $B4
	note A_5, 3
	note A#5, 3
	note B_5, 10
	note A_5, 16
	note F#5, 6
	snd_duty50_env $B2
	note E_5, 16
	snd_duty50_env $B6
	note F#5, 26
	snd_duty50_env $B2
	note F#5, 80
	note E_5, 16
	snd_duty25_env $B6
	note A_3, 3
	note A#3, 3
	note B_3, 16
	note A_3, 16
	note F#3, 26
	note E_3, 16
	note F#3, 6
	note B_2, 48
	snd_duty50_env $B4
	note F#5, 26
	snd_duty50_env $B2
	note F#5, 48
	snd_duty50_env $B4
	note A_5, 3
	note A#5, 3
	note B_5, 10
	note A_5, 16
	note F#5, 6
	snd_duty50_env $B2
	note E_5, 16
	snd_duty50_env $B4
	note F#5, 26
	snd_duty50_env $B2
	note F#5, 102
	snd_duty50_env $B6
	note F#5, 26
	snd_duty50_env $B2
	note F#5, 80
	note E_5, 16
	snd_duty25_env $B6
	note A_3, 3
	note A#3, 3
	note B_3, 16
	note A_3, 16
	note F#3, 26
	note E_3, 16
	note F#3, 6
	note B_2, 48
	snd_ret

B1_Sub_40FC:
	snd_vibrato_delay $01, $01, $01, $02
	snd_duty25_env $B7
	note B_4, 10
	snd_duty25_env $92
	note C_5, 16
	snd_duty25_env $95
	note B_4, 38
	snd_duty25_env $B7
	note B_4, 10
	snd_duty25_env $92
	note C_5, 16
	snd_duty25_env $94
	note A_4, 38
	snd_duty25_env $86
	note B_4, 10
	snd_duty25_env $62
	note C_5, 16
	snd_duty25_env $66
	note B_4, 38
	snd_duty25_env $86
	note B_4, 10
	snd_duty25_env $62
	note C_5, 16
	snd_duty25_env $66
	note A_4, 38
	snd_vibrato_off
	snd_ret

B1_Sub_4133:
	snd_duty50_env $B7
	note A#4, 10
	snd_duty50_env $B2
	note B_4, 80
	snd_duty50_env $B7
	note A#4, 2
	note B_4, 4
	note A_4, 10
	note G_4, 6
	snd_duty50_env $B2
	note E_4, 16
	snd_duty50_env $B7
	note A#4, 10
	snd_duty50_env $B2
	note B_4, 14
	snd_duty25_env $17
	note E_5, 2
	snd_duty25_env $81
	note E_5, 14
	snd_duty25_env $17
	note E_5, 8
	snd_duty25_env $81
	note E_5, 11
	snd_duty25_env $17
	note E_5, 11
	rest 58
	snd_ret

B1_Sub_4168:
	snd_duty50_env $B7
	note A#4, 10
	snd_duty50_env $B2
	note B_4, 16
	rest 64
	snd_duty50_env $B7
	note A#4, 2
	note B_4, 4
	note A_4, 10
	note G_4, 6
	snd_duty50_env $B2
	note E_4, 16
	snd_duty50_env $B7
	note D_4, 10
	snd_duty50_env $B2
	note E_4, 14
	snd_duty25_env $17
	note E_5, 2
	snd_duty25_env $81
	note E_5, 14
	snd_duty25_env $17
	note E_5, 8
	snd_duty25_env $81
	note E_5, 11
	snd_duty25_env $17
	note E_5, 11
	rest 36
	snd_duty50_env $B6
	note C_5, 3
	note C#5, 3
	note D_5, 16
	snd_duty50_env $B4
	snd_duty50_env $B3
	note B_4, 16
	note A#4, 10
	note B_4, 64
	snd_duty50_env $B6
	note A#4, 2
	note B_4, 4
	note A_4, 10
	note G_4, 6
	snd_duty50_env $B2
	note E_4, 16
	snd_duty50_env $B7
	note D_4, 10
	snd_duty50_env $B2
	note E_4, 14
	snd_duty25_env $17
	note E_5, 2
	snd_duty25_env $81
	note E_5, 14
	snd_duty25_env $17
	note E_5, 8
	snd_duty25_env $81
	note E_5, 11
	snd_duty25_env $17
	note E_5, 11
	rest 36
	rest 6
	snd_duty50_env $B6
	note C_4, 10
	note B_3, 6
	snd_duty50_env $B3
	note D#4, 16
	snd_duty50_env $A2
	note F#4, 16
	snd_duty50_env $B3
	note A_4, 32
	snd_duty50_env $B2
	note D#4, 10
	snd_duty50_env $92
	note F#4, 16
	snd_duty50_env $B3
	note A_4, 38
	note D#4, 16
	snd_duty50_env $A2
	note F#4, 16
	snd_duty50_env $B3
	note A_4, 32
	snd_duty50_env $B2
	note D#4, 10
	snd_duty50_env $92
	note F#4, 16
	snd_duty50_env $B3
	note A_4, 16
	note B_4, 6
	snd_duty50_env $B2
	note D_5, 16
	snd_duty50_env $B4
	note E_5, 32
	rest 58
	snd_duty50_env $B7
	note A#4, 2
	note B_4, 4
	snd_duty50_env $B3
	note G_5, 10
	note E_5, 16
	snd_duty50_env $B4
	note E_5, 30
	snd_duty25_env $17
	note E_5, 2
	snd_duty25_env $81
	note E_5, 14
	snd_duty25_env $17
	note E_5, 8
	snd_duty25_env $81
	note E_5, 11
	snd_duty25_env $17
	note E_5, 11
	rest 36
	snd_duty50_env $B2
	note B_4, 6
	note D_5, 16
	snd_duty50_env $B4
	note E_5, 32
	rest 58
	note F_5, 3
	note F#5, 3
	note G_5, 10
	note E_5, 16
	note E_5, 30
	rest 2
	snd_ret

Song32_Ch2:
	rest 16

B1_Loop_425F:
	snd_transpose_0
	rest 128
	rest 128
	rest 16
	snd_duty12_env $93
	note E_4, 16
	snd_duty12_env $82
	note G_4, 42
	snd_duty12_env $93
	note E_4, 22
	snd_duty12_env $82
	note G_4, 48
	snd_duty12_env $93
	note E_4, 16
	snd_duty12_env $82
	note G_4, 26
	note A#4, 6
	note B_4, 16
	note G_4, 16
	snd_duty12_env $82
	note E_4, 16
	note E_4, 16
	snd_call_2 B1_Sub_4325
	snd_call_1 B1_Sub_4304
	snd_call_1 B1_Sub_4342
	rest 102
	snd_call_1 B1_Sub_429B
	snd_jump_back B1_Loop_425F
	snd_end	; never reached

B1_Sub_429B:
	snd_duty50_env $94
	note D_5, 26
	snd_duty50_env $92
	note D_5, 80
	snd_duty50_env $93
	note D_5, 22
	snd_duty50_env $94
	note D_5, 26
	snd_duty50_env $92
	note D_5, 102
	snd_duty50_env $94
	note D_5, 26
	snd_duty50_env $92
	note D_5, 80
	snd_duty50_env $93
	note D_5, 16
	snd_transpose_add $0C
	snd_duty50_env $96
	note A_3, 3
	note A#3, 3
	note B_3, 16
	note A_3, 16
	note F#3, 26
	note E_3, 16
	note F#3, 6
	note B_2, 48
	snd_transpose_add $F4
	snd_duty50_env $94
	note D_5, 26
	snd_duty50_env $92
	note D_5, 102
	snd_duty50_env $94
	note D_5, 26
	snd_duty50_env $92
	note D_5, 102
	snd_duty50_env $94
	note D_5, 26
	snd_duty50_env $92
	note D_5, 80
	snd_duty50_env $93
	note D_5, 16
	snd_transpose_add $0C
	snd_duty50_env $96
	note A_3, 3
	note A#3, 3
	note B_3, 16
	note A_3, 16
	note F#3, 26
	note E_3, 16
	note F#3, 6
	note B_2, 48
	snd_transpose_add $F4
	snd_ret

B1_Sub_4304:
	snd_vibrato_delay $01, $01, $01, $02
	snd_duty12_env $93
	note A_4, 26
	snd_duty12_env $95
	note D#5, 38
	snd_duty12_env $93
	note A_4, 26
	snd_duty12_env $94
	note D#4, 38
	snd_duty25_env $65
	note A_4, 26
	note D#5, 38
	note A_4, 26
	note D#4, 38
	snd_vibrato_off
	snd_ret

B1_Sub_4325:
	snd_duty50_env $85
	note G_4, 128
	note G_4, 25
	snd_duty12_env $17
	note A#4, 2
	snd_duty12_env $81
	note A#4, 14
	snd_duty12_env $17
	note A#4, 8
	snd_duty12_env $81
	note A#4, 11
	snd_duty12_env $17
	note A#4, 11
	rest 57
	snd_ret

B1_Sub_4342:
	snd_duty50_env $67
	note G_4, 26
	rest 126
	snd_duty12_env $17
	note A#4, 2
	snd_duty12_env $81
	note A#4, 14
	snd_duty12_env $17
	note A#4, 8
	snd_duty12_env $81
	note A#4, 11
	snd_duty12_env $17
	note A#4, 11
	rest 58
	snd_duty50_env $87
	rest 152
	snd_duty12_env $17
	note A#4, 2
	snd_duty12_env $81
	note A#4, 14
	snd_duty12_env $17
	note A#4, 8
	snd_duty12_env $81
	note A#4, 11
	snd_duty12_env $17
	note A#4, 11
	rest 58
	snd_vibrato_delay $01, $01, $01, $02
	snd_duty25_env $55
	note A_4, 32
	snd_duty25_env $57
	note D#5, 32
	snd_duty25_env $55
	note A_4, 26
	snd_duty25_env $56
	note D#4, 38
	snd_duty25_env $55
	note A_4, 32
	snd_duty25_env $57
	note D#5, 32
	snd_duty25_env $55
	note A_4, 26
	snd_duty25_env $56
	note D#4, 38
	snd_vibrato_off
	rest 152
	snd_duty12_env $17
	note A#4, 2
	snd_duty12_env $81
	note A#4, 14
	snd_duty12_env $17
	note A#4, 8
	snd_duty12_env $81
	note A#4, 11
	snd_duty12_env $17
	note A#4, 11
	rest 36
	rest 176
	snd_ret

Song32_Ch3:
	rest 16

B1_Loop_43BB:
	snd_duty_env_len $B0, $40, $40
	snd_wave $60
	snd_transpose_0
	snd_call_2 B1_Sub_44A2
	snd_call_1 B1_Sub_445B
	snd_call_1 B1_Sub_44A2
	snd_call_1 B1_Sub_445B
	snd_call_3 B1_Sub_442C
	note A_2, 16
	note A_3, 16
	note B_2, 16
	note B_2, 10
	note E_2, 70
	snd_call_2 B1_Sub_43E1
	snd_jump_back B1_Loop_43BB
	snd_end	; never reached

B1_Sub_43E1:
	snd_duty_env_len $D0, $40, $40
	note B_2, 16
	note B_2, 16
	note D_2, 16
	note D_3, 26
	note E_2, 6
	note E_3, 16
	note F#2, 16
	note F#3, 16
	note B_2, 16
	note B_2, 16
	note D_2, 16
	note D_3, 16
	note E_2, 16
	note E_3, 10
	snd_duty_env_len $B0, $40, $40
	note F#2, 38
	snd_duty_env_len $D0, $40, $40
	note B_2, 16
	note B_2, 16
	note D_2, 16
	note D_3, 26
	note E_2, 6
	note E_3, 16
	note F#2, 16
	note F#3, 16
	note B_2, 16
	note A_2, 16
	note F#2, 26
	note E_2, 16
	note F#2, 6
	snd_duty_env_len $B0, $40, $40
	note B_2, 48
	snd_ret

B1_Sub_442C:
	snd_duty_env_len $D0, $40, $40
	note E_2, 16
	snd_duty_env_len $C8, $40, $40
	note E_3, 16
	snd_duty_env_len $D0, $40, $40
	note D_2, 16
	snd_duty_env_len $C8, $40, $40
	note D_3, 16
	snd_duty_env_len $A0, $50, $40
	note C_3, 16
	note C_3, 16
	snd_duty_env_len $D0, $40, $40
	note B_2, 16
	snd_duty_env_len $B0, $50, $40
	note B_2, 10
	note G#2, 6
	snd_ret

B1_Sub_445B:
	snd_duty_env_len $B0, $40, $40
	note C_3, 32
	note C_3, 26
	note A_2, 6
	snd_duty_env_len $D0, $40, $40
	note D_3, 10
	snd_duty_env_len $E0, $60, $40
	note A_2, 6
	snd_duty_env_len $D0, $40, $40
	note D#3, 16
	snd_duty_env_len $A0, $40, $40
	note E_3, 32
	snd_duty_env_len $B0, $40, $40
	note C_3, 32
	note C_3, 26
	note A_2, 6
	snd_duty_env_len $D0, $40, $40
	note D_3, 10
	snd_duty_env_len $D0, $60, $40
	note A_2, 6
	snd_duty_env_len $D0, $40, $40
	note C_3, 16
	note A_2, 16
	snd_duty_env_len $D0, $50, $40
	note G_2, 16
	snd_ret

B1_Sub_44A2:
	snd_duty_env_len $B0, $40, $40
	note E_2, 32
	note G_2, 26
	note E_2, 6
	snd_duty_env_len $D0, $40, $40
	note A_2, 10
	snd_duty_env_len $E0, $60, $40
	note E_2, 6
	snd_duty_env_len $D0, $40, $40
	note A#2, 16
	snd_duty_env_len $A0, $40, $40
	note B_2, 32
	snd_duty_env_len $B0, $40, $40
	note E_2, 32
	note G_2, 26
	note E_2, 6
	snd_duty_env_len $D0, $40, $40
	note A_2, 10
	snd_duty_env_len $D0, $60, $40
	note B_2, 6
	snd_duty_env_len $D0, $40, $40
	note G_2, 16
	note E_2, 16
	snd_duty_env_len $D0, $50, $40
	note D_2, 16
	snd_duty_env_len $B0, $40, $40
	note E_2, 32
	note G_2, 26
	note E_2, 6
	snd_duty_env_len $D0, $40, $40
	note A_2, 10
	snd_duty_env_len $E0, $60, $40
	note E_2, 6
	snd_duty_env_len $D0, $40, $40
	note A#2, 16
	snd_duty_env_len $A0, $40, $40
	note B_2, 32
	snd_duty_env_len $D0, $40, $40
	note D_3, 16
	note B_2, 16
	snd_duty_env_len $A0, $40, $40
	note A_2, 26
	snd_duty_env_len $D0, $50, $40
	note B_2, 6
	snd_duty_env_len $D0, $40, $40
	note A_2, 16
	note G_2, 16
	note E_2, 16
	note G_2, 10
	snd_duty_env_len $D0, $60, $40
	note G#2, 6
	snd_ret

Song32_Ch4:
	snd_transpose_0
	snd_call_1 B1_Sub_455E

B1_Loop_4535:
	snd_call 78, B1_Sub_4569
	snd_call_1 B1_Sub_4546
	snd_call 30, B1_Sub_4569
	snd_call_1 B1_Sub_4546
	snd_jump_back B1_Loop_4535
	snd_end	; never reached

B1_Sub_4546:
	snd_env $41
	note $BF, 10
	snd_env $48
	note $BF, 7
	snd_env $21
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 3
	snd_env $31
	note $BF, 6
	snd_env $48
	note $BF, 16

B1_Sub_455E:
	snd_env $22
	note NOISE_2, 1
	note NOISE_2, 4
	note NOISE_2, 5
	note NOISE_2, 6
	snd_ret

B1_Sub_4569:
	snd_env $18
	note NOISE_2, 10
	snd_env $16
	note NOISE_2, 6
	snd_env $25
	note $BF, 10
	snd_env $22
	note $BF, 6
	snd_ret

Song31_Ch1:
	snd_transpose $F4
	snd_duty50_env $B3
	snd_call_1 B1_Sub_4582
	snd_end

B1_Sub_4582:
	note F_4, 3
	note F#4, 3
	note G_4, 6
	note A#4, 24
	note B_4, 12
	note C_5, 36
	note F#4, 3
	note G_4, 9
	note C_5, 12
	note G_4, 12
	note F_4, 3
	note F#4, 9
	note C_5, 12
	note F#4, 12
	note E_4, 3
	note F_4, 9
	note C_5, 12
	note D#4, 12
	note E_4, 24
	note F_4, 12
	note F_4, 3
	note F#4, 21
	note G_4, 120
	snd_ret

Song31_Ch2:
	snd_transpose $F4
	snd_duty50_env $46
	rest 18
	snd_call_1 B1_Sub_4582
	snd_end

Song31_Ch3:
	snd_transpose_0
	snd_duty_env_len $80, $40, $40
	snd_wave $60
	rest 48
	note C_3, 12
	snd_vol_5
	note C_3, 42
	snd_vol_4
	note C_3, 18
	note A#2, 12
	snd_vol_5
	note A#2, 42
	snd_vol_4
	note D#2, 18
	note E_2, 24
	note F_2, 12
	note F#2, 24
	note C_2, 12
	snd_vol_5
	note C_2, 108
	snd_end

Song31_Ch4:
	rest 12
	snd_transpose_0
	snd_env $64
	note $BF, 12
	note $BF, 12
	note $BF, 12
	note $BF, 36
	snd_call_1 B1_Sub_460F
	note NOISE_2, 24
	snd_env $64
	note $BF, 12
	note $BF, 36
	snd_call_1 B1_Sub_460F
	note NOISE_2, 24
	snd_env $64
	note $BF, 12
	note $BF, 24
	snd_call_1 B1_Sub_460F
	note NOISE_2, 12
	snd_env $64
	note $BF, 24
	note $BF, 120
	snd_end

B1_Sub_460F:
	snd_transpose_0
	snd_env $33
	snd_ret

Song30_Ch1:
	snd_transpose_0
	snd_duty25_env $A1
	note A#4, 6
	note C_4, 9
	snd_duty25_env $37
	note C_4, 3
	snd_duty25_env $A1
	note D#4, 9
	snd_duty25_env $37
	note D#4, 3
	snd_duty25_env $A1
	note F_4, 9
	snd_duty25_env $37
	note F_4, 3
	snd_duty25_env $A1
	note F#4, 9
	snd_duty25_env $37
	note F#4, 3
	snd_duty25_env $A1
	note G_4, 9
	snd_duty25_env $37
	note G_4, 3
	snd_duty25_env $A1
	note A#4, 6
	note C_5, 9
	snd_duty25_env $37
	note C_5, 3
	snd_duty25_env $A1
	note A#4, 6
	note C_5, 9
	snd_duty25_env $37
	note C_5, 3
	snd_duty25_env $A1
	note D#5, 9
	snd_duty25_env $24
	note D#5, 9
	snd_duty25_env $72
	note C_5, 6
	note F_4, 8
	note F#4, 4
	note G_4, 8
	snd_duty25_env $63
	note D#4, 9
	snd_duty25_env $26
	note D#4, 15
	snd_duty25_env $26
	note F_4, 8
	note F#4, 4
	note G_4, 8
	note D#4, 9
	snd_duty25_env $15
	note D#4, 95
	snd_end

Song30_Ch2:
	snd_transpose_0
	snd_duty50_env $A1
	note A#2, 6
	snd_call_1 B1_Sub_4691
	snd_end

Song30_Ch3:
	snd_transpose_0
	snd_duty_env_len $CC, $50, $40
	snd_wave $20
	rest 6
	snd_call_1 B1_Sub_4691
	snd_end

B1_Sub_4691:
	snd_length 12
	note C_3
	note D#3
	note F_3
	note F#3
	note G_3
	snd_length_off
	note A#3, 6
	note G_3, 12
	note A#3, 6
	note G_3, 12
	note D#3, 18
	note C_4, 6
	note C_3, 8
	note A#2, 4
	note C_3, 8
	note D#2, 24
	note C_3, 8
	note A#2, 4
	note C_3, 8
	note D#2, 104
	snd_ret

Song30_Ch4:
	snd_transpose_0
	rest 18
	snd_env $61
	note NOISE_2, 24
	note NOISE_2, 24
	note NOISE_2, 24
	note NOISE_2, 30
	note NOISE_2, 6
	note NOISE_2, 8
	note NOISE_2, 4
	note NOISE_2, 8
	snd_env $86
	note $BF, 24
	snd_env $41
	note NOISE_2, 8
	note NOISE_2, 4
	note NOISE_2, 8
	note NOISE_2, 4
	snd_env $46
	note $BF, 148
	snd_end

Song29_Ch1:
	snd_transpose_0
	snd_duty25_env $B3
	snd_call_1 B1_Sub_46E5
	snd_end

B1_Sub_46E5:
	note D#4, 4
	note E_4, 4
	note F_4, 16
	note E_4, 8
	note D#4, 16
	note C#4, 24
	note C_4, 8
	note A#3, 24
	note G#3, 96
	snd_ret

Song29_Ch2:
	snd_transpose_0
	snd_duty25_env $57
	rest 18
	snd_call_1 B1_Sub_46E5
	snd_end

Song29_Ch3:
	snd_transpose $F4
	snd_duty_env_len $81, $60, $40
	snd_wave $30
	rest 8
	note G#3, 40
	note A#3, 32
	note C#4, 24
	note C_4, 96
	snd_end

Song29_Ch4:
	rest 8
	snd_call_1 B1_Sub_4B16
	note $BF, 24
	note $BF, 16
	note $BF, 8
	note $BF, 16
	note $BF, 8
	note $BF, 24
	note $BF, 96
	snd_end

Song28_Ch1:
	snd_duty50_env $B4
	snd_call_1 B1_Sub_4734
	note F_5, 15
	note D_5, 3
	note D#5, 165
	snd_end

B1_Sub_4734:
	note F_4, 3
	note D_4, 9
	note F_4, 3
	note G_4, 9
	note G#4, 3
	note A_4, 9
	note C_5, 3
	note D_5, 9
	snd_ret

Song28_Ch2:
	snd_duty50_env $67
	rest 9
	snd_call_1 B1_Sub_4734
	note F_5, 9
	snd_length_2
	snd_call 7, B1_Sub_4757
	snd_length_off
	note C_4, 126
	snd_end

B1_Sub_4757:
	note C_4
	note A_3
	snd_ret

Song28_Ch3:
	rest 3
	snd_transpose_0
	snd_duty_env_len $81, $40, $40
	snd_wave $60
	note A#2, 12
	note A#2, 12
	note C_3, 12
	note C_3, 9
	note F_2, 27
	snd_duty_env_len $81, $60, $40
	note F_2, 24
	note F_2, 152
	snd_end

Song28_Ch4:
	snd_call_1 B1_Sub_4B16
	note $BF, 3
	snd_env $71
	note B_5, 12
	snd_call_1 B1_Sub_4B16
	note $BF, 12
	snd_env $71
	note B_5, 9
	snd_call_1 B1_Sub_4B16
	note $BF, 3
	note $BF, 9
	note $BF, 15
	note $BF, 9
	note $BF, 9
	snd_env $51
	snd_length_2
	snd_call_8 B1_Sub_4B1A
	snd_length_off
	snd_env $91
	note $BF, 126
	snd_end

Song27_Ch1:
	rest 8

B1_Loop_47A3:
	snd_transpose_0
	snd_duty25_env $A2
	note B_4, 10
	note B_4, 16
	snd_duty12_env $A5
	note D_3, 22
	snd_duty25_env $A2
	note B_4, 10
	note B_4, 16
	snd_duty12_env $A7
	note D_3, 32
	snd_duty25_env $A3
	note D_4, 6
	note E_4, 10
	note G_4, 48
	note D_4, 6
	note D#4, 10
	note E_4, 16
	note G_4, 32
	note E_4, 6
	note G_4, 10
	note A_4, 2
	note A#4, 14
	note A_4, 2
	note A#4, 14
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note E_4, 16
	note G_4, 10
	snd_duty50_env $94
	note A_3, 6
	note A#3, 10
	note B_3, 16
	snd_duty25_env $A3
	note D_4, 6
	note E_4, 10
	note G_4, 32
	note G_4, 16
	note D_4, 6
	note D#4, 10
	note E_4, 32
	note G_4, 16
	note E_4, 6
	note G_4, 10
	note A_4, 2
	note A#4, 14
	note A_4, 2
	note A#4, 14
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note E_4, 10
	snd_duty12_env $82
	note A_4, 2
	note A#4, 14
	note A#4, 16
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note E_4, 10
	snd_duty25_env $A3
	note A_4, 2
	note A#4, 14
	note A_4, 2
	note A#4, 14
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note A_4, 10
	note A#4, 6
	note B_4, 10
	note D_5, 6
	note D#5, 10
	note E_5, 32
	snd_duty50_env $A3
	note A#3, 6
	note B_3, 10
	note D_4, 16
	note A#3, 6
	note B_3, 10
	note D_4, 6
	note G_3, 10
	note G#3, 6
	note A_3, 10
	note G_3, 6
	note E_3, 10
	note G_3, 32
	note A_3, 6
	note A#3, 10
	note A#3, 6
	note A_3, 5
	note G_3, 6
	note E_3, 5
	note G_3, 10
	note D_3, 6
	note E_3, 10
	note G_3, 16
	snd_duty25_env $A3
	note A_3, 6
	note A#3, 10
	note B_3, 6
	note D_4, 10
	note D#4, 6
	note E_4, 10
	note G_4, 32
	snd_duty25_env $A3
	note G_4, 16
	note D_4, 6
	note D#4, 10
	note E_4, 32
	note G_4, 16
	note E_4, 6
	note G_4, 10
	note A_4, 2
	note A#4, 14
	note A_4, 2
	note A#4, 14
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note E_4, 10
	snd_duty12_env $82
	note A_4, 2
	note A#4, 14
	note A#4, 16
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note E_4, 10
	snd_duty25_env $A3
	note A_4, 2
	note A#4, 14
	note A_4, 2
	note A#4, 14
	note A#4, 6
	note A_4, 10
	note G_4, 6
	note A_4, 10
	note A#4, 6
	note B_4, 10
	note D_5, 6
	note D#5, 10
	note E_5, 16
	snd_duty12_env $B3
	note D_5, 6
	note E_5, 10
	note G_5, 32
	note G_4, 16
	note D_5, 6
	note E_5, 10
	note G_5, 32
	note G_4, 16
	note D_5, 6
	note E_5, 16
	note G_5, 16
	note G_5, 16
	note G_5, 10
	note G_5, 16
	note G_5, 54
	snd_duty12_env $B4
	note D_4, 10
	note D#4, 6
	note E_4, 10
	note G_4, 16
	note E_4, 6
	note G_4, 16
	note E_4, 10
	note G_4, 16
	note E_4, 6
	note G_4, 16
	note E_4, 10
	note G_4, 6
	note A_4, 10
	note A#4, 6
	note B_4, 16
	note A_4, 16
	note G_4, 10
	note E_4, 16
	note D_4, 54
	note D_4, 10
	note D#4, 6
	note E_4, 10
	note G_4, 16
	note E_4, 6
	note G_4, 16
	note E_4, 10
	note G_4, 16
	note E_4, 6
	note G_4, 16
	note E_4, 10
	note G_4, 6
	note G#4, 5
	note A_4, 6
	note A#4, 5
	snd_jump B1_Loop_47A3

Song27_Ch2:
	rest 8

B1_Loop_492D:
	snd_transpose_0
	snd_duty12_env $94
	note C_4, 10
	note C_4, 38
	note C_4, 10
	note C_4, 38
	rest 234
	snd_duty50_env $84
	note F#3, 6
	note F#3, 10
	note G_3, 16
	note A#3, 6
	note B_3, 10
	note D_4, 32
	snd_duty12_env $94
	note D_4, 64
	note C_4, 214
	snd_duty50_env $84
	note F_4, 10
	note F#4, 6
	note G_4, 10
	note A_4, 6
	note A#4, 10
	note B_4, 214
	snd_duty12_env $94
	rest 106
	note D_4, 64
	note C_4, 214
	snd_duty50_env $87
	note A_3, 10
	note A#3, 6
	note B_3, 10
	note D_4, 6
	note D#4, 10
	note E_4, 16
	rest 48
	snd_duty12_env $94
	note D_4, 64
	note E_4, 38
	note D_4, 16
	note D_4, 16
	note E_4, 10
	note E_4, 16
	note D_4, 214
	rest 240
	snd_jump_back B1_Loop_492D

Song27_Ch3:
	rest 8

B1_Loop_498A:
	snd_transpose_0
	snd_wave $30
	snd_duty_env_len $C0, $40, $40
	note F#3, 10
	note F#3, 16
	snd_duty_env_len $90, $40, $40
	note D_2, 22
	snd_duty_env_len $C0, $40, $40
	note F#3, 10
	note F#3, 16
	snd_duty_env_len $81, $40, $40
	note D_2, 54
	snd_duty_env_len $BC, $50, $40
	snd_call_2 B1_Sub_49D8
	note G_2
	note G_2
	note A_2
	note B_2
	snd_call_3 B1_Sub_49FB
	note F#2
	note G_2
	note G_2
	snd_length_off
	note C_3, 10
	note C_3, 16
	note G_2, 16
	note G_2, 6
	snd_length 16
	note G_2
	note A_2
	note B_2
	snd_call_8 B1_Sub_49FB
	snd_transpose_add $FB
	snd_call_8 B1_Sub_49FB
	snd_transpose_add $05
	snd_call_8 B1_Sub_49FB
	snd_length_off
	snd_jump_back B1_Loop_498A

B1_Sub_49D8:
	snd_length 16
	snd_call_1 B1_Sub_49FD
	note A_2
	snd_call_1 B1_Sub_49FE
	note D_2
	note D_2
	note E_2
	note F#2
	snd_call_2 B1_Sub_49FD
	note A_2
	note D_2
	note A_2
	note B_2
	snd_call_8 B1_Sub_49FB
	snd_transpose_add $02
	snd_call 5, B1_Sub_49FB
	snd_transpose_add $FE
	note D_2
	note E_2
	note F#2
	snd_ret

B1_Sub_49FB:
	note C_3
	snd_ret

B1_Sub_49FD:
	note G_2

B1_Sub_49FE:
	note E_2
	note D_2
	note E_2
	snd_ret

Song27_Ch4:
	snd_call_1 B1_Sub_4B16
	note $BF, 4
	note $BF, 4

B1_Loop_4A09:
	snd_call_1 B1_Sub_4B16
	note $BF, 10
	note $BF, 16
	snd_env $71
	note B_5, 14
	snd_call_1 B1_Sub_4A22
	note B_5, 32
	snd_call_1 B1_Sub_4A37
	snd_call 15, B1_Sub_4A30
	snd_jump_back B1_Loop_4A09

B1_Sub_4A22:
	snd_call_1 B1_Sub_4B16
	note $BF, 4
	note $BF, 4
	note $BF, 10
	note $BF, 16
	snd_env $71
	snd_ret

B1_Sub_4A30:
	snd_call_3 B1_Sub_4A43
	snd_env $71
	note B_5, 10

B1_Sub_4A37:
	snd_call_1 B1_Sub_4B16
	note $BF, 6
	note $BF, 10
	snd_env $23
	note NOISE_2, 6
	snd_ret

B1_Sub_4A43:
	snd_env $71
	note B_5, 10
	snd_env $25
	note NOISE_2, 6
	snd_call_1 B1_Sub_4B16
	note $BF, 10
	snd_env $23
	note NOISE_2, 6
	snd_ret

Song26_Ch1:
	snd_transpose_0
	rest 15
	snd_duty12_env $73
	snd_call_1 B1_Sub_4A7B
	note F#4, 20
	note G_4, 16
	snd_duty50_env $93
	note A_3, 12
	note A_3, 24
	snd_duty12_env $73
	snd_call_1 B1_Sub_4A7B
	note F#4, 24
	snd_length_8
	note G_4
	note F#4
	note G_4
	note G#4
	note A_4
	note A#4
	snd_length_off
	snd_tempo $E0
	snd_jump B1_Loop_47A3

B1_Sub_4A7B:
	rest 8
	note E_4, 16
	note F#4, 20
	note G_4, 16
	note F#4, 12
	note E_4, 8
	note F#4, 24
	note E_4, 16
	snd_ret

Song26_Ch2:
	snd_transpose_0
	rest 15
	snd_duty25_env $64
	snd_call_1 B1_Sub_4AAA
	note D_4, 20
	note E_4, 16
	rest 36
	snd_call_1 B1_Sub_4AAA
	note D_4, 24
	snd_length_8
	note C#4
	note G_3
	note G#3
	note A_3
	note A#3
	note B_3
	snd_length_off
	snd_jump B1_Loop_492D

B1_Sub_4AAA:
	rest 8
	note C#4, 16
	note D_4, 20
	note E_4, 16
	note D_4, 12
	note C#4, 8
	note D_4, 24
	note C#4, 16
	snd_ret

Song26_Ch3:
	snd_transpose_0
	snd_wave $30
	snd_duty_env_len $C0, $40, $40
	note E_2, 3
	note G_2, 8
	note G#2, 4
	snd_call_3 B1_Sub_4ADB
	snd_length 12
	snd_call_4 B1_Sub_4AEA
	snd_length_8
	note A_2
	note A_2
	note A#2
	note B_2
	note C_3
	note C#3
	snd_length_off
	snd_jump B1_Loop_498A

B1_Sub_4ADB:
	snd_length 12
	snd_call_6 B1_Sub_4AEA
	snd_length_off
	note A_2, 8
	note E_2, 4
	note G_2, 8
	note G#2, 4
	snd_ret

B1_Sub_4AEA:
	note A_2
	snd_ret

Song26_Ch4:
	snd_call_1 B1_Sub_4B16
	note $BF, 3
	snd_length_4
	snd_call_3 B1_Sub_4B1A
	snd_length_off
	snd_call 14, B1_Sub_4B04
	snd_call_1 B1_Sub_4B16
	snd_length_8
	snd_call_6 B1_Sub_4B1A
	snd_length_off
	snd_jump_back B1_Loop_4A09

B1_Sub_4B04:
	snd_env $71
	note B_5, 9
	snd_env $15
	note NOISE_2, 3
	snd_call_1 B1_Sub_4B16
	note $BF, 9
	snd_env $13
	note NOISE_2, 3
	snd_ret

B1_Sub_4B16:
	snd_transpose_0
	snd_env $82
	snd_ret

B1_Sub_4B1A:
	note $BF
	snd_ret

Song25_Ch1:
	snd_transpose_0
	snd_vibrato_delay $01, $02, $02, $0A
	snd_duty50_env $97
	note G_4, 26
	snd_duty50_env $B7
	note D_5, 24
	note G_4, 12
	note A_4, 12
	note A#4, 12
	note D_5, 36
	note G_4, 12
	note A_4, 12
	note A#4, 12
	note D_5, 84
	note G_4, 12
	note A_4, 12
	note A#4, 12
	note D_5, 12
	note C_5, 12
	note A#4, 12
	note C_5, 24
	note G_4, 12
	note A_4, 12
	note A#4, 26
	note A_4, 25
	note G_4, 25
	snd_duty25_env $45
	note G_3, 12
	note A#3, 12
	note D_4, 13
	note G_4, 14
	note A#4, 15
	note D_5, 16
	snd_duty50_env $77
	note G_5, 48
	snd_end

Song25_Ch2:
	snd_vibrato_delay $01, $02, $02, $0D
	rest 16
	snd_duty50_env $18
	note G_4, 26
	snd_duty50_env $37
	note D_5, 24
	note G_4, 12
	note A_4, 12
	note A#4, 12
	note D_5, 36
	note G_4, 12
	note A_4, 12
	note A#4, 12
	note D_5, 84
	note G_4, 12
	note A_4, 12
	note A#4, 12
	note D_5, 12
	note C_5, 12
	note A#4, 12
	note C_5, 24
	note G_4, 8
	snd_duty50_env $67
	note D_4, 26
	note F#4, 25
	note A#3, 41
	snd_duty25_env $17
	note G_3, 12
	note A#3, 12
	note D_4, 13
	note G_4, 14
	note A#4, 15
	snd_duty50_env $67
	note A#4, 48
	snd_end

Song25_Ch3:
	snd_wave $30
	rest 26
	snd_length 12
	snd_duty_env_len $C0, $60, $40
	note G_3
	snd_duty_env_len $D0, $60, $40
	note A#3
	note D_4
	note A#3
	snd_duty_env_len $C0, $60, $40
	note G_3
	snd_duty_env_len $D0, $60, $40
	note A#3
	note D_4
	note A#3
	snd_duty_env_len $C0, $60, $40
	note F_3
	snd_duty_env_len $D0, $60, $40
	note A#3
	note D_4
	note A#3
	snd_duty_env_len $C0, $60, $40
	note F_3
	snd_duty_env_len $D0, $60, $40
	note A#3
	note D_4
	note A#3
	snd_duty_env_len $C0, $60, $40
	note D#3
	snd_duty_env_len $D0, $60, $40
	note A#3
	note D_4
	note A#3
	snd_duty_env_len $C0, $60, $40
	note D#3
	snd_duty_env_len $D0, $60, $40
	note A#3
	note D_4
	note A#3
	snd_duty_env_len $C0, $60, $40
	note C_3
	snd_duty_env_len $D0, $60, $40
	note G_3
	note A#3
	note A_3
	snd_length_off
	snd_duty_env_len $A0, $60, $40
	note F#3, 26
	note C_4, 25
	note G_2, 25
	snd_duty_env_len $D0, $70, $40
	note G_2, 12
	note A#2, 12
	note D_3, 13
	note G_3, 14
	note A#2, 15
	note D_3, 16
	snd_duty_env_len $91, $60, $40
	note G_2, 48
	snd_end

Song25_Ch4:
	snd_end

Song24_Ch1:
	snd_transpose $F4
	snd_transpose_add $0C
	snd_duty50_env $28
	snd_call_1 B1_Sub_4D5C
	snd_duty50_env $46

B1_Loop_4C35:
	snd_call_1 B1_Sub_4D65
	note D_5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 32
	note A_4, 4
	snd_call_1 B1_Sub_4D65
	note D_5, 8
	note E_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 28
	note A_4, 8
	note C#5, 24
	note B_4, 28
	note A_4, 4
	note D_5, 8
	note C#5, 24
	note B_4, 24
	note A_4, 8
	note G_4, 8
	note A_4, 56
	note C#5, 8
	note B_4, 56
	snd_duty25_env $36
	snd_call_1 B1_Sub_4D5C
	snd_duty25_env $47
	snd_call_1 B1_Sub_4D65
	note C#5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 32
	note A_4, 4
	snd_call_1 B1_Sub_4D65
	snd_transpose_add $F4
	note E_6, 8
	note D_6, 8
	note C#6, 4
	note B_5, 8
	note B_5, 28
	note D_6, 8
	note C#6, 24
	note B_5, 32
	note A_5, 8
	note C#6, 24
	note B_5, 24
	note A_5, 8
	note G_5, 8
	note A_5, 64
	snd_transpose_add $0C
	snd_duty50_env $34
	snd_transpose_add $0C
	snd_call_1 B1_Sub_4DA2
	snd_call_1 B1_Sub_4DD5
	note B_3, 8
	note A_3, 8
	snd_call_1 B1_Sub_4DD5
	rest 8
	note E_3, 4
	note E_4, 4
	snd_call_1 B1_Sub_4DD5
	note B_3, 8
	note A_3, 8
	snd_call_1 B1_Sub_4DD5
	note E_3, 8
	note A_3, 8
	snd_call_1 B1_Sub_4DDE
	rest 8
	note D_4, 8
	snd_call_1 B1_Sub_4DDE
	note A_3, 8
	note G_3, 8
	snd_duty25_env $27
	note A_3, 12
	rest 104
	snd_transpose_add $F4
	snd_duty50_env $28
	note D_3, 4
	note E_3, 2
	note F_3, 2
	note G_3, 1
	note A_3, 1
	note B_3, 1
	note C_4, 1
	snd_call_1 B1_Sub_4DC3
	rest 8
	note E_4, 8
	snd_duty50_env $28
	note D_4, 24
	snd_duty50_env $37
	note B_3, 24
	note B_3, 8
	note A_3, 8
	snd_call_1 B1_Sub_4DC3
	rest 8
	note B_3, 8
	snd_call_1 B1_Sub_4DC3
	note E_4, 8
	note A_3, 8
	snd_call_1 B1_Sub_4DCC
	rest 8
	note D_4, 8
	snd_call_1 B1_Sub_4DCC
	note A_3, 8
	note G_3, 8
	note A_3, 64
	snd_duty50_env $24
	snd_transpose_12
	snd_call_1 B1_Sub_4D78
	rest 12
	snd_transpose $F4
	snd_transpose_add $0C
	snd_duty50_env $46
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 116
	snd_transpose_add $0C
	snd_call_1 B1_Sub_4DA5
	snd_transpose_add $F4
	snd_jump B1_Loop_4C35

B1_Sub_4D5C:
	rest 2
	note A_4, 2
	note B_4, 2
	note C#5, 2
	snd_ret

B1_Sub_4D65:
	note D_5, 8
	note D_5, 8
	note D_5, 4
	note C#5, 8
	note B_4, 12
	rest 4
	note A_4, 4
	note B_4, 8
	note C#5, 8
	snd_ret

B1_Sub_4D78:
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $FF
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $FF
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $01
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $01
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $FF
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $FF
	snd_call_1 B1_Sub_4DB8
	snd_transpose_add $02
	note E_3, 8
	note E_3, 4
	note E_3, 8
	snd_ret

B1_Sub_4DA2:
	snd_call_1 B1_Sub_4D78

B1_Sub_4DA5:
	snd_duty50_env $28
	note D_3, 2
	note E_3, 2
	note F_3, 2
	note G_3, 2
	note A_3, 2
	note B_3, 1
	note C_4, 1
	snd_duty50_env $47
	snd_ret

B1_Sub_4DB8:
	note F_3, 8
	note F_3, 4
	note F_3, 8
	note F_3, 8
	note F_3, 4
	snd_ret

B1_Sub_4DC3:
	snd_duty50_env $28
	note D_4, 24
	snd_duty50_env $37
	note C#4, 24
	snd_ret

B1_Sub_4DCC:
	snd_duty50_env $28
	note C#4, 24
	snd_duty50_env $37
	note B_3, 24
	snd_ret

B1_Sub_4DD5:
	snd_duty25_env $28
	note D_4, 24
	snd_duty25_env $37
	note C#4, 24
	snd_ret

B1_Sub_4DDE:
	snd_duty25_env $28
	note C#4, 24
	snd_duty25_env $37
	note B_3, 24
	snd_ret

Song24_Ch2:
	rest 8

B1_Loop_4DE9:
	snd_duty25_env $25
	snd_call_1 B1_Sub_4FC6
	snd_call_1 B1_Sub_500F
	snd_call_1 B1_Sub_4FC6
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 3
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 3
	snd_call_1 B1_Sub_4EC8
	snd_duty25_env $25
	snd_call_1 B1_Sub_4FB6
	snd_call_1 B1_Sub_515B
	snd_transpose_add $F4
	snd_vibrato_delay $02, $02, $05, $14
	snd_duty12_env $18
	note A_3, 32
	snd_vibrato_off
	snd_vibrato $02, $02, $05
	snd_duty12_env $28
	note A_3, 96
	snd_vibrato_off
	snd_vibrato_delay $02, $02, $05, $14
	note A_4, 96
	snd_vibrato_off
	snd_vibrato $02, $02, $05
	snd_duty12_env $18
	note A_4, 32
	snd_vibrato_off
	snd_transpose_add $0C
	snd_duty25_env $25
	snd_call_1 B1_Sub_4FC6
	snd_call_1 B1_Sub_500F
	snd_call_1 B1_Sub_4FC6
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 3
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $23
	note E_4, 3
	snd_call_1 B1_Sub_4EC8
	snd_duty25_env $25
	snd_call_1 B1_Sub_4FB6
	snd_call_1 B1_Sub_515B
	snd_transpose_add $F4
	snd_vibrato_delay $02, $02, $05, $14
	snd_duty12_env $18
	note A_3, 32
	snd_vibrato_off
	snd_vibrato $02, $02, $05
	snd_duty12_env $28
	note A_3, 96
	snd_vibrato_off
	snd_vibrato_delay $02, $02, $05, $14
	note A_4, 96
	snd_vibrato_off
	snd_vibrato $02, $02, $05
	snd_duty12_env $18
	note A_4, 32
	snd_vibrato_off
	snd_transpose_add $0C
	snd_jump_back B1_Loop_4DE9
	snd_end	; never reached

B1_Sub_4EC8:
	snd_transpose_add $F4
	snd_duty25_env $56
	note E_4, 8
	note D_4, 4
	note C#4, 12
	note D_4, 8
	snd_transpose_add $0C
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note C#4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_transpose_add $F4
	snd_duty25_env $56
	note E_4, 8
	note D_4, 4
	note C#4, 12
	note B_3, 8
	snd_transpose_add $0C
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note C#4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_transpose_add $F4
	snd_duty25_env $56
	note A_3, 8
	note D_4, 4
	note C#4, 12
	note D_4, 8
	snd_transpose_add $0C
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_transpose_add $F4
	snd_duty25_env $56
	note A_3, 8
	note D_4, 4
	note C#4, 12
	note B_3, 8
	snd_transpose_add $0C
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 3
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $24
	note B_3, 11
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 3
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $24
	note B_3, 11
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $24
	note B_3, 15
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 7
	snd_ret

B1_Orphan_4FA9:
	snd_call_1 B1_Sub_4FB6
	snd_call_1 B1_Sub_50E2
	snd_call_1 B1_Sub_4FB6
	snd_call_1 B1_Sub_515B
	snd_ret

B1_Sub_4FB6:
	snd_call_1 B1_Sub_4FC6
	snd_call_1 B1_Sub_500F
	snd_call_2 B1_Sub_4FC6
	snd_call_1 B1_Sub_5050
	snd_call_1 B1_Sub_5099
	snd_ret

B1_Sub_4FC6:
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 3
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 3
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_ret

B1_Sub_500F:
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 3
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $24
	note E_4, 11
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_ret

B1_Sub_5050:
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note C#4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note C#4, 3
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note E_4, 7
	snd_ret

B1_Sub_5099:
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note C#4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 7
	snd_duty25_env $17
	note G_3, 1
	snd_duty25_env $15
	note D_4, 3
	snd_duty25_env $17
	note A_3, 1
	snd_duty25_env $15
	note C#4, 7
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 7
	snd_ret

B1_Sub_50E2:
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $24
	note A_3, 15
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note C#4, 7
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 7
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 3
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $24
	note B_3, 11
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 3
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $24
	note B_3, 11
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $24
	note B_3, 15
	snd_duty25_env $17
	note E_3, 1
	snd_duty25_env $15
	note B_3, 7
	snd_ret

B1_Sub_515B:
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note B_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 7
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $24
	note A_3, 11
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_duty25_env $17
	note D_3, 1
	snd_duty25_env $15
	note A_3, 3
	snd_ret

Song24_Ch3:
	snd_call_1 B1_Sub_5554
	snd_call_1 B1_Sub_554B
	note E_3, 4
	snd_call_1 B1_Sub_5554
	note F#5

B1_Loop_51C0:
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note F#5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note F#5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_5572
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_5586
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_558E
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_5582
	snd_call_1 B1_Sub_554B
	note E_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note E_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	snd_call_2 B1_Sub_556D
	note A_4
	note F#5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note F#5
	snd_call_3 B1_Sub_556D
	snd_call_1 B1_Sub_554B
	note D_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note E_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	snd_call_2 B1_Sub_556D
	note A_4
	note F#5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note F#5
	snd_call_1 B1_Sub_554B
	note G_3, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	snd_call_2 B1_Sub_556D
	snd_call_1 B1_Sub_554B
	note D_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note E_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_557D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_557D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_5572
	snd_transpose_add $0C
	snd_call_2 B1_Sub_55A8
	snd_transpose_add $F4
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note F#5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note F#5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_5572
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_5586
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note G_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_558E
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_5582
	snd_call_1 B1_Sub_554B
	note E_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note E_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_556D
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	snd_call_2 B1_Sub_556D
	note A_4
	note F#5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note F#5
	snd_call_3 B1_Sub_556D
	snd_call_1 B1_Sub_554B
	note D_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note E_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	snd_call_2 B1_Sub_556D
	note A_4
	note F#5
	snd_call_1 B1_Sub_554B
	note A_3, 4
	snd_call_1 B1_Sub_5554
	note F#5
	snd_call_1 B1_Sub_554B
	note G_3, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	snd_call_2 B1_Sub_556D
	snd_call_1 B1_Sub_554B
	note D_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note E_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_557D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	note C#5
	note D_5
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_2, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_557D
	note A_4
	note D_5
	snd_call_1 B1_Sub_554B
	note B_3, 4
	snd_call_1 B1_Sub_5554
	note D_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	note D_5
	note E_5
	note A_4
	note E_5
	snd_call_1 B1_Sub_554B
	note A_2, 4
	snd_call_1 B1_Sub_5554
	note E_5
	snd_call_1 B1_Sub_5572
	snd_transpose_add $0C
	snd_call_2 B1_Sub_55A8
	snd_transpose_add $F4
	snd_length_off
	snd_jump B1_Loop_51C0
	snd_end	; never reached

B1_Sub_554B:
	snd_length_off
	snd_transpose_0
	snd_duty_env_len $D0, $50, $40
	snd_wave $60
	snd_ret

B1_Sub_5554:
	snd_transpose $F4
	snd_duty_env_len $F2, $70, $40
	snd_wave $30
	snd_length_4
	snd_transpose_add $F4
	snd_ret

B1_Sub_5560:
	snd_call_2 B1_Sub_556D
	snd_call_1 B1_Sub_5572
	snd_call_2 B1_Sub_556D
	snd_call_1 B1_Sub_557A
	snd_ret

B1_Sub_556D:
	note A_4
	note E_5
	note D_5
	note E_5
	snd_ret

B1_Sub_5572:
	snd_call_1 B1_Sub_556D

B1_Sub_5575:
	note A_4
	note F#5
	note G_5
	note F#5
	snd_ret

B1_Sub_557A:
	snd_call_1 B1_Sub_556D

B1_Sub_557D:
	note A_4
	note D_5
	note C#5
	note D_5
	snd_ret

B1_Sub_5582:
	snd_call_2 B1_Sub_557D
	snd_ret

B1_Sub_5586:
	snd_call_1 B1_Sub_557D
	note A_4
	note C#5
	note B_4
	note C#5
	snd_ret

B1_Sub_558E:
	snd_call_1 B1_Sub_557D
	snd_call_1 B1_Sub_5575
	snd_ret

B1_Orphan_5595:
	snd_call_2 B1_Sub_5582
	snd_call_4 B1_Sub_556D
	snd_call_2 B1_Sub_5560
	snd_call_4 B1_Sub_5582
	snd_call_2 B1_Sub_556D
	snd_call_1 B1_Sub_5572
	snd_ret

B1_Sub_55A8:
	snd_call_3 B1_Sub_55B5
	snd_call_1 B1_Sub_55BA
	snd_call_3 B1_Sub_55B5
	snd_call_1 B1_Sub_55BF
	snd_ret

B1_Sub_55B5:
	note A_3
	note F_4
	note E_4
	note F_4
	snd_ret

B1_Sub_55BA:
	note A_3
	note E_4
	note D#4
	note E_4
	snd_ret

B1_Sub_55BF:
	note A_3
	note G_4
	note G#4
	note G_4
	snd_ret

Song24_Ch4:
	rest 8

B1_Loop_55C6:
	snd_call_3 B1_Sub_55E9
	snd_call_1 B1_Sub_55F6
	snd_call_1 B1_Sub_55FE
	snd_call_1 B1_Sub_560C
	rest 128
	rest 128
	snd_call_3 B1_Sub_55E9
	snd_call_1 B1_Sub_55F6
	snd_call_1 B1_Sub_55FE
	snd_call_1 B1_Sub_560C
	rest 128
	rest 128
	snd_jump_back B1_Loop_55C6
	snd_end	; never reached

B1_Sub_55E9:
	snd_call_1 B1_Sub_55F6
	snd_call_1 B1_Sub_55FE
	snd_call_1 B1_Sub_55F6
	snd_call_1 B1_Sub_560C
	snd_ret

B1_Sub_55F6:
	snd_call_1 B1_Sub_5618
	snd_env $65
	note $BF, 16
	snd_ret

B1_Sub_55FE:
	snd_call_1 B1_Sub_5618
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $65
	note $BF, 8
	snd_ret

B1_Sub_560C:
	snd_call_1 B1_Sub_5618
	snd_env $65
	note $BF, 8
	snd_env $56
	note $BF, 8
	snd_ret

B1_Sub_5618:
	snd_env $81
	note B_5, 8
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $65
	note $BF, 8
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $81
	note B_5, 8
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

Song22_Ch1:
	rest 32

B1_Loop_5639:
	snd_transpose_add $02
	snd_duty25_env $52
	snd_length_4
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5A28
	snd_call_1 B1_Sub_5A0D
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A28
	snd_call_1 B1_Sub_5A0D
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A28
	snd_call_1 B1_Sub_5A0D
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A06
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5A06
	snd_transpose_add $FF
	note E_4
	note E_4
	snd_length_off
	snd_transpose_0
	snd_vibrato_delay $02, $02, $02, $07
	snd_call_1 B1_Sub_57BC
	snd_duty50_env $97
	note G_4, 22
	rest 2
	note F#4, 22
	rest 2
	note F_4, 7
	rest 1
	snd_vibrato_off
	snd_duty25_env $52
	snd_transpose_add $FF
	snd_call_1 B1_Sub_59E3
	snd_call_1 B1_Sub_59C6
	snd_transpose_add $01
	snd_call_1 B1_Sub_59E3
	snd_call_1 B1_Sub_59C6
	snd_call_1 B1_Sub_593A
	snd_call_1 B1_Sub_5976
	snd_call_1 B1_Sub_58E6
	snd_call_1 B1_Sub_5915
	rest 128
	rest 128
	snd_jump_back B1_Loop_5639
	snd_end	; never reached

B1_Sub_56A2:
	snd_duty50_env $57
	note E_5, 4
	snd_duty25_env $32
	note C_4, 4
	snd_duty50_env $27
	note E_5, 16
	snd_duty50_env $57
	note D#5, 4
	snd_duty25_env $32
	note B_3, 4
	snd_duty50_env $27
	note D#5, 40
	snd_duty25_env $32
	note C_4, 4
	note C_4, 20
	snd_duty50_env $57
	note F_5, 4
	snd_duty25_env $32
	note D_4, 4
	snd_duty50_env $27
	note F_5, 8
	snd_duty25_env $32
	note D_4, 4
	note D_4, 12
	snd_ret

B1_Sub_56D3:
	snd_duty50_env $57
	note E_5, 4
	snd_duty25_env $32
	note C_4, 4
	snd_duty50_env $27
	note E_5, 16
	snd_duty50_env $57
	note D#5, 4
	snd_duty25_env $32
	note B_3, 4
	snd_duty50_env $27
	note D#5, 40
	snd_duty25_env $32
	note C_4, 4
	note C_4, 20
	note D_4, 4
	note D_4, 4
	snd_ret

B1_Sub_56F6:
	snd_transpose_0
	snd_duty50_env $57
	note E_5, 4
	snd_transpose_add $FF
	snd_duty25_env $32
	note C_4, 4
	snd_transpose_add $01
	snd_duty50_env $27
	note E_5, 16
	snd_duty50_env $57
	note D#5, 4
	snd_transpose_add $FF
	snd_duty25_env $32
	note B_3, 4
	snd_transpose_add $01
	snd_duty50_env $27
	note D#5, 40
	snd_duty25_env $32
	snd_transpose_add $FF
	note C_4, 4
	note C_4, 20
	snd_transpose_add $01
	snd_duty50_env $57
	note F_5, 4
	snd_transpose_add $FF
	snd_duty25_env $32
	note D_4, 4
	snd_transpose_add $01
	snd_duty50_env $27
	note F_5, 8
	snd_duty25_env $32
	snd_transpose_add $FF
	note D_4, 4
	note D_4, 12
	snd_transpose_add $01
	snd_ret

B1_Sub_573C:
	snd_duty50_env $57
	note E_5, 4
	snd_duty25_env $32
	snd_transpose_add $FF
	note C_4, 4
	snd_transpose_add $01
	snd_duty50_env $27
	note E_5, 16
	snd_duty50_env $57
	note D#5, 4
	snd_transpose_add $FF
	snd_duty25_env $32
	note B_3, 4
	snd_transpose_add $01
	snd_duty50_env $27
	note D#5, 40
	snd_duty25_env $32
	snd_transpose_add $FF
	note C_4, 4
	note C_4, 20
	note D_4, 4
	note D_4, 4
	snd_transpose_add $01
	snd_ret

B1_Sub_576B:
	note C_4, 4
	note C_4, 20
	snd_ret

B1_Sub_5770:
	note C_4, 4
	note C_4, 20
	note B_3, 4
	note B_3, 44
	note C_4, 4
	note C_4, 20
	note D_4, 4
	note D_4, 4
	snd_ret

B1_Sub_5781:
	note C_4, 4
	note C_4, 20
	note B_3, 4
	note B_3, 44
	note C_4, 4
	note C_4, 20
	note D_4, 4
	note D_4, 12
	note D_4, 4
	note D_4, 12
	snd_ret

B1_Sub_5796:
	note C_4, 4
	note C_4, 20
	note B_3, 4
	note B_3, 44
	note C_4, 4
	note C_4, 20
	note D_4, 4
	note D_4, 4
	snd_ret

B1_Sub_57A7:
	note C_4, 4
	note C_4, 20
	note B_3, 4
	note B_3, 44
	note C_4, 4
	note C_4, 20
	note D_4, 4
	note D_4, 12
	note D_4, 4
	note D_4, 12
	snd_ret

B1_Sub_57BC:
	snd_duty50_env $97
	note F_4, 16
	note G#4, 2
	note A#4, 6
	note G#4, 23
	note G#4, 1
	note A_4, 1
	note A#4, 7
	note F_4, 40
	note F#4, 16
	note F#4, 7
	snd_duty50_env $57
	note F#4, 2
	note G_4, 2
	snd_duty50_env $97
	note G#4, 5
	note F_4, 16
	note G#4, 2
	note A#4, 6
	note G#4, 23
	note G#4, 2
	note A#4, 7
	note F_4, 40
	rest 8
	note F#4, 16
	note A_4, 2
	note B_4, 6
	note A_4, 23
	note A_4, 1
	note A#4, 1
	note B_4, 7
	note F#4, 40
	note G_4, 16
	note G_4, 7
	snd_duty50_env $57
	note G_4, 2
	note G#4, 2
	snd_duty50_env $97
	note A_4, 5
	note F#4, 16
	note A_4, 2
	note B_4, 6
	note A_4, 23
	note A_4, 2
	note B_4, 7
	note F#4, 40
	rest 8
	note G_4, 16
	note A#4, 2
	note C_5, 6
	note A#4, 23
	note A#4, 1
	note B_4, 1
	note C_5, 7
	note G_4, 40
	note G#4, 16
	note G#4, 7
	snd_duty50_env $57
	note G#4, 2
	note A_4, 2
	snd_duty50_env $97
	note A#4, 5
	note G_4, 16
	note A#4, 2
	note C_5, 6
	note A#4, 23
	note A#4, 1
	note B_4, 1
	note C_5, 7
	note G_4, 40
	rest 8
	note G#4, 22
	rest 2
	note G_4, 22
	rest 2
	note F#4, 7
	rest 1
	snd_ret

Song22_Ch2:
	rest 32

B1_Loop_5859:
	snd_duty25_env $42
	snd_transpose_add $01
	snd_call_1 B1_Sub_5781
	snd_call_1 B1_Sub_5770
	snd_transpose_add $01
	snd_call_1 B1_Sub_5781
	snd_call_1 B1_Sub_5770
	snd_transpose_add $01
	snd_call_1 B1_Sub_5781
	snd_call_1 B1_Sub_5770
	snd_transpose_add $01
	snd_call_1 B1_Sub_576B
	snd_transpose_add $FF
	snd_call_1 B1_Sub_576B
	snd_transpose_add $FF
	note C_4, 4
	note C_4, 4
	snd_transpose_add $FF
	snd_transpose_add $01
	snd_length_4
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5A28
	snd_call_1 B1_Sub_5A0D
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A28
	snd_call_1 B1_Sub_5A0D
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A28
	snd_call_1 B1_Sub_5A0D
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A06
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5A06
	snd_transpose_add $FF
	note E_4
	note E_4
	snd_transpose_add $01
	snd_call_1 B1_Sub_5A06
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5A06
	snd_transpose_add $FF
	note E_4
	note E_4
	snd_length_off
	snd_transpose_0
	snd_duty25_env $32
	snd_transpose_add $FF
	snd_call_1 B1_Sub_57A7
	snd_call_1 B1_Sub_5796
	snd_transpose_add $01
	snd_call_1 B1_Sub_57A7
	snd_call_1 B1_Sub_5796
	snd_call_1 B1_Sub_56F6
	snd_call_1 B1_Sub_573C
	snd_call_1 B1_Sub_56A2
	snd_call_1 B1_Sub_56D3
	snd_transpose_0
	snd_duty12_env $72
	snd_call_2 B1_Sub_59A3
	snd_transpose_0
	snd_jump_back B1_Loop_5859
	snd_end	; never reached

B1_Sub_58E6:
	snd_length_4
	snd_duty50_env $37
	note C_5
	snd_duty25_env $32
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_duty50_env $37
	note B_4
	snd_duty25_env $32
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_duty50_env $37
	note D_5
	snd_duty25_env $32
	note F_4
	note A_3
	note A_3
	note F_4
	note F_4
	note A_3
	note A_3
	snd_length_off
	snd_ret

B1_Sub_5915:
	snd_length_4
	snd_duty50_env $37
	note C_5
	snd_duty25_env $32
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_duty50_env $37
	note B_4
	snd_duty25_env $32
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note F_4
	note F_4
	snd_length_off
	snd_ret

B1_Sub_593A:
	snd_transpose_0
	snd_length_4
	snd_duty50_env $37
	note C_5
	snd_transpose_add $FF
	snd_duty25_env $32
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_transpose_add $01
	snd_duty50_env $37
	note B_4
	snd_transpose_add $FF
	snd_duty25_env $32
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_transpose_add $01
	snd_duty50_env $37
	note D_5
	snd_transpose_add $FF
	snd_duty25_env $32
	note F_4
	note A_3
	note A_3
	note F_4
	note F_4
	note A_3
	note A_3
	snd_length_off
	snd_transpose_add $01
	snd_ret

B1_Sub_5976:
	snd_length_4
	snd_duty50_env $37
	note C_5
	snd_transpose_add $FF
	snd_duty25_env $32
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_transpose_add $01
	snd_duty50_env $37
	note B_4
	snd_transpose_add $FF
	snd_duty25_env $32
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note F_4
	note F_4
	snd_length_off
	snd_transpose_add $01
	snd_ret

B1_Sub_59A3:
	snd_length_4
	note F#4
	note F#4
	note B_3
	note B_3
	note B_3
	note B_3
	note F#4
	note F#4
	note B_3
	note B_3
	note B_3
	note B_3
	note A_3
	note A#3
	note B_3
	note B_3
	note B_3
	note B_3
	note F#4
	note F#4
	note B_3
	note B_3
	note B_3
	note B_3
	note G_4
	note G_4
	note B_3
	note B_3
	note F#4
	note F#4
	note B_3
	note B_3
	snd_length_off
	snd_ret

B1_Sub_59C6:
	snd_length_4
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note D#4
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note F_4
	note F_4
	snd_length_off
	snd_ret

B1_Sub_59E3:
	snd_length_4
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note D#4
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note F_4
	note F_4
	note A_3
	note A_3
	note F_4
	note F_4
	note A_3
	note A_3
	snd_length_off
	snd_ret

B1_Sub_5A06:
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	snd_ret

B1_Sub_5A0D:
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note D#4
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note F_4
	note F_4
	snd_ret

B1_Sub_5A28:
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note D#4
	note D#4
	note A_3
	note A_3
	note A_3
	note A_3
	note G_3
	note G#3
	note A_3
	note A_3
	note A_2
	note A_2
	note E_4
	note E_4
	note A_3
	note A_3
	note A_3
	note A_3
	note F_4
	note F_4
	note A_3
	note A_3
	note F_4
	note F_4
	note A_3
	note A_3
	snd_ret

B1_Sub_5A49:
	note B_3, 152
	note B_3, 152
	note B_3, 152
	snd_ret

B1_Orphan_5A50:
	snd_call_2 B1_Sub_5A49
	note A_3, 151
	note B_3, 152
	note B_3, 152
	snd_call_1 B1_Sub_5A49
	note B_3, 152
	snd_ret

B1_Orphan_5A5F:
	snd_call_2 B1_Sub_5A49
	note A_3, 151
	note B_3, 152
	note B_3, 152
	snd_call_1 B1_Sub_5A49
	note B_3, 152
	note B_3, 152
	note B_3, 152
	note B_3, 152
	snd_ret

Song22_Ch3:
	rest 16

B1_Loop_5A76:
	snd_transpose_0
	snd_wave $30
	rest 16
	snd_duty_env_len $E0, $40, $40
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5B64
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B64
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B64
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B5B
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5B5B
	snd_transpose_add $FF
	snd_duty_env_len $D0, $40, $40
	note B_2, 8
	snd_duty_env_len $E0, $40, $40
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5B64
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B64
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B64
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B5B
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5B5B
	snd_transpose_add $FF
	snd_duty_env_len $D0, $40, $40
	note B_2, 8
	snd_duty_env_len $E0, $40, $40
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B5B
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5B5B
	snd_transpose_add $FF
	snd_duty_env_len $D0, $40, $40
	note B_2, 8
	snd_call_1 B1_Sub_5B10
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B10
	snd_transpose_add $FF
	snd_call_1 B1_Sub_5B10
	snd_transpose_add $01
	snd_call_1 B1_Sub_5B10
	snd_transpose_add $02
	snd_call_1 B1_Sub_5B42
	snd_call_1 B1_Sub_5B2B
	snd_call_1 B1_Sub_5B42
	snd_call_1 B1_Sub_5AFF
	snd_transpose_0
	snd_jump_back B1_Loop_5A76
	snd_end	; never reached

B1_Sub_5AFF:
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	snd_ret

B1_Sub_5B10:
	snd_call_1 B1_Sub_5B42
	snd_call_1 B1_Sub_5B2B
	snd_call_1 B1_Sub_5B42
	snd_call_1 B1_Sub_5B1D
	snd_ret

B1_Sub_5B1D:
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_ret

B1_Sub_5B2B:
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	snd_ret

B1_Sub_5B42:
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 8
	note A_2, 8
	snd_vol_5
	note A_2, 4
	snd_vol_6
	note A_2, 4
	note A_2, 8
	snd_ret

B1_Sub_5B5B:
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	note B_2, 8
	snd_ret

B1_Sub_5B64:
	snd_call_1 B1_Sub_5B96
	snd_call_1 B1_Sub_5B7F
	snd_call_1 B1_Sub_5B96
	snd_call_1 B1_Sub_5B71
	snd_ret

B1_Sub_5B71:
	note B_2, 8
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	note B_2, 8
	snd_vol_4
	note B_2, 8
	snd_ret

B1_Sub_5B7F:
	note B_2, 8
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	note B_2, 8
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	snd_ret

B1_Sub_5B96:
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	note B_2, 8
	snd_vol_4
	note B_2, 8
	snd_vol_6
	note B_2, 8
	note B_2, 8
	snd_vol_5
	note A_2, 4
	note A#2, 4
	note B_2, 8
	snd_ret

Song22_Ch4:
	snd_length_4
	snd_env $34
	note NOISE_5
	note NOISE_5
	snd_env $26
	note NOISE_5
	note NOISE_5
	snd_env $34
	note NOISE_5
	note NOISE_5
	snd_env $42
	note NOISE_5
	note NOISE_5
	snd_length_off

B1_Loop_5BC0:
	snd_length_4
	snd_call_1 B1_Sub_5CCC
	snd_call_1 B1_Sub_5C3A
	snd_call_1 B1_Sub_5C7B
	snd_call_1 B1_Sub_5C3A
	snd_call_1 B1_Sub_5C7B
	snd_call_1 B1_Sub_5C3A
	snd_call_1 B1_Sub_5C11
	snd_call_1 B1_Sub_5CCC
	snd_call_1 B1_Sub_5C3A
	snd_call_1 B1_Sub_5C7B
	snd_call_1 B1_Sub_5C3A
	snd_call_1 B1_Sub_5C7B
	snd_call_1 B1_Sub_5C3A
	snd_call_2 B1_Sub_5C11
	snd_length_off
	rest 232
	rest 232
	rest 128
	rest 128
	rest 128
	rest 80
	snd_env $65
	note NOISE_5, 24
	note NOISE_5, 48
	note NOISE_5, 24
	note NOISE_5, 16
	note NOISE_5, 16
	note NOISE_5, 24
	note NOISE_5, 48
	note NOISE_5, 24
	note NOISE_5, 16
	note NOISE_5, 16
	snd_jump_back B1_Loop_5BC0
	snd_end	; never reached

B1_Sub_5C11:
	snd_env $65
	note NOISE_5
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $17
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	snd_env $27
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $17
	note NOISE_5
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_ret

B1_Sub_5C3A:
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $81
	note B_5
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $17
	note NOISE_5
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_ret

B1_Sub_5C7B:
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $81
	note B_5
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $17
	note NOISE_5
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $26
	note NOISE_5
	snd_env $17
	note NOISE_5
	note NOISE_5
	snd_ret

B1_Sub_5CCC:
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $36
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $81
	note B_5
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $36
	note NOISE_5
	snd_env $27
	note NOISE_5
	snd_env $17
	note NOISE_5
	snd_env $81
	note B_5
	snd_env $25
	note B_5
	snd_env $16
	note B_5
	note B_5
	snd_env $65
	note NOISE_5
	snd_env $36
	note NOISE_5
	snd_env $27
	note NOISE_5
	snd_env $17
	note NOISE_5
	snd_ret

Song23_Ch1:
	snd_transpose_0

B1_Loop_5D20:
	snd_call_4 B1_Sub_5E14
	snd_duty12_env $92
	snd_call_1 B1_Sub_5DAD
	note F_4, 8
	note C_4, 4
	snd_call_1 B1_Sub_5DDE
	snd_call_1 B1_Sub_5DE3
	snd_call_1 B1_Sub_5DDE
	rest 36
	snd_duty12_env $63
	snd_call_1 B1_Sub_5DDE
	snd_call_1 B1_Sub_5DE3
	note C_4, 12
	snd_call_1 B1_Sub_5DE3
	note C_4, 8
	rest 100
	snd_duty25_env $82
	snd_transpose_add $05
	snd_call_1 B1_Sub_5DAD
	note F_4, 8
	note C_4, 4
	snd_call_1 B1_Sub_5DDE
	snd_call_1 B1_Sub_5DE3
	snd_call_1 B1_Sub_5DDE
	snd_duty50_env $68
	snd_vibrato_delay $02, $02, $05, $0F
	snd_transpose_0
	note G_4, 36
	note F#4, 12
	note F_4, 12
	note C#4, 12
	note E_4, 12
	note C_4, 12
	note D#4, 18
	note F_4, 6
	note D_4, 68
	rest 4
	snd_vibrato_off
	snd_duty25_env $38
	snd_vibrato_delay $02, $02, $05, $0F
	snd_transpose_0
	note C_3, 36
	note D_3, 12
	note D#3, 24
	note G_3, 24
	note F#3, 92
	rest 4
	note C_3, 36
	note D_3, 12
	note D#3, 24
	note G_3, 24
	note A_3, 96
	snd_vibrato_off
	snd_call_2 B1_Sub_5E14
	snd_call_2 B1_Sub_5E14
	snd_transpose_add $05
	snd_call_1 B1_Sub_5E14
	snd_transpose_add $02
	snd_call_1 B1_Sub_5E14
	snd_transpose_add $F9
	snd_transpose_0
	snd_jump_back B1_Loop_5D20

B1_Sub_5DAD:
	snd_call_1 B1_Sub_5DC4
	snd_call_1 B1_Sub_5DC4
	snd_call_1 B1_Sub_5DC4
	snd_call_1 B1_Sub_5DC4
	snd_call_1 B1_Sub_5DCB
	snd_transpose_add $FD
	snd_call_1 B1_Sub_5DCB
	snd_transpose_add $03
	snd_ret

B1_Sub_5DC4:
	note C_5, 4
	note C_5, 4
	note C_5, 4
	snd_ret

B1_Sub_5DCB:
	note C_5, 8
	note B_4, 4
	note F#4, 8
	note B_4, 4
	note A#4, 8
	note F_4, 4
	note A#4, 4
	note A_4, 4
	note E_4, 4
	snd_ret

B1_Sub_5DDE:
	note C_4, 8
	note C_4, 4
	snd_ret

B1_Sub_5DE3:
	note C_4, 4
	note D_4, 4
	note C#4, 4
	snd_ret

Song23_Ch2:
	snd_transpose_0
	rest 192
	rest 192
	rest 192
	rest 192
	snd_call_2 B1_Sub_5E14
	snd_transpose_add $05
	snd_call_1 B1_Sub_5E14
	snd_transpose_add $02
	snd_call_1 B1_Sub_5E14
	snd_transpose_add $F9
	snd_transpose_0
	snd_call_2 B1_Sub_5E14
	rest 192
	rest 192
	rest 192
	rest 192
	rest 192
	rest 192
	snd_jump_back Song23_Ch2

B1_Sub_5E14:
	snd_call_1 B1_Sub_5E21
	snd_call_1 B1_Sub_5E48
	snd_call_1 B1_Sub_5E21
	snd_call_1 B1_Sub_5E73
	snd_ret

B1_Sub_5E21:
	snd_duty50_env $91
	note C_3, 8
	snd_duty50_env $81
	note G_3, 4
	note C_4, 4
	snd_duty50_env $26
	note C_3, 4
	snd_duty50_env $81
	note G_3, 4
	note C_3, 4
	snd_duty50_env $16
	note C_4, 4
	snd_duty50_env $81
	note G_3, 4
	note C_4, 4
	snd_duty50_env $16
	note C_3, 4
	snd_duty50_env $81
	note G_3, 4
	snd_ret

B1_Sub_5E48:
	snd_duty50_env $73
	note D_3, 4
	note C#3, 4
	snd_duty50_env $63
	note C_3, 4
	snd_duty50_env $81
	note C_4, 4
	snd_duty50_env $26
	note D_3, 4
	snd_duty50_env $81
	note G_3, 4
	note C_3, 4
	snd_duty50_env $16
	note C_4, 4
	snd_duty50_env $81
	note C#4, 4
	note C_4, 4
	snd_duty50_env $16
	note C_3, 4
	snd_duty50_env $81
	note F#4, 4
	snd_ret

B1_Sub_5E73:
	snd_duty50_env $73
	note D_3, 4
	note C#3, 4
	note C_3, 4
	snd_duty50_env $81
	note C_4, 4
	snd_duty50_env $26
	note C_3, 4
	snd_duty50_env $81
	note C#3, 4
	note C_3, 4
	snd_duty50_env $16
	note C_4, 4
	snd_duty50_env $81
	note C#3, 4
	note C_4, 4
	snd_duty50_env $16
	note C_3, 4
	snd_duty50_env $81
	note C#3, 4
	snd_ret

Song23_Ch3:
	snd_transpose_0
	snd_duty_env_len $E0, $40, $40
	rest 192
	rest 192
	snd_wave $60
	snd_call_3 B1_Sub_5EC4
	snd_call_1 B1_Sub_5EEB
	snd_call_3 B1_Sub_5EC4
	snd_call_1 B1_Sub_5EEB
	snd_call_1 B1_Sub_5EF1
	snd_call_1 B1_Sub_5F16
	snd_transpose_add $02
	snd_call_1 B1_Sub_5EF1
	snd_call_1 B1_Sub_5F16
	snd_transpose_0
	snd_jump_back Song23_Ch3

B1_Sub_5EC4:
	snd_call_1 B1_Sub_5ECC
	note C_3, 12
	note G_2, 12
	snd_ret

B1_Sub_5ECC:
	snd_duty_env_len $E8, $30, $40
	note C_3, 12
	note G_2, 12
	note C_3, 12
	snd_duty_env_len $B0, $30, $40
	note G_2, 8
	note A_2, 2
	note A#2, 1
	note B_2, 1
	snd_duty_env_len $E8, $30, $40
	note C_3, 12
	note G_2, 12
	snd_ret

B1_Sub_5EEB:
	snd_call_1 B1_Sub_5ECC
	note C_3, 24
	snd_ret

B1_Sub_5EF1:
	snd_call_1 B1_Sub_5EF9
	note F_3, 12
	note C_3, 12
	snd_ret

B1_Sub_5EF9:
	snd_duty_env_len $E8, $30, $40
	note F_3, 12
	note C_3, 12
	note F_3, 12
	snd_duty_env_len $B0, $30, $40
	note C_3, 8
	note D_3, 2
	note E_3, 2
	snd_duty_env_len $E8, $30, $40
	note F_3, 12
	note C_3, 12
	snd_ret

B1_Sub_5F16:
	snd_call_1 B1_Sub_5EF9
	note F_3, 24
	snd_ret

Song23_Ch4:
	rest 192
	rest 192

B1_Loop_5F20:
	snd_call_6 B1_Sub_5F35
	rest 8
	snd_call_16 B1_Sub_5F30
	snd_call 15, B1_Sub_5F30
	note NOISE_2, 4
	snd_jump_back B1_Loop_5F20

B1_Sub_5F30:
	snd_env $13
	note NOISE_2, 12
	snd_ret

B1_Sub_5F35:
	snd_call_1 B1_Sub_5F50
	snd_env $65
	note $BF, 12
	snd_env $55
	note $BF, 12
	snd_call_1 B1_Sub_5F50
	snd_env $65
	note $BF, 12
	snd_env $36
	note $BF, 8
	snd_env $61
	note B_5, 4
	snd_ret

B1_Sub_5F50:
	snd_env $81
	note B_5, 12
	snd_env $32
	note $BF, 4
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $65
	note $BF, 12
	snd_env $32
	note NOISE_5, 4
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $81
	note B_5, 12
	snd_env $45
	note $BF, 4
	snd_env $22
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

Song21_Ch1:
	snd_duty50_env $22
	snd_length_4
	snd_call 28, B1_Sub_614D
	snd_length_off
	snd_transpose $F4
	snd_call_1 B1_Sub_5FAA
	snd_transpose_0
	snd_length_4
	snd_call_8 B1_Sub_614D
	snd_call_8 B1_Sub_614D
	snd_call_8 B1_Sub_614D
	snd_length_off
	snd_transpose $F4
	snd_call_1 B1_Sub_5FAA
	snd_transpose_0
	snd_vibrato_delay $01, $02, $05, $0A
	snd_duty50_env $28
	note G_4, 64
	note F_4, 32
	note E_4, 32
	snd_jump_back Song21_Ch1
	snd_end	; never reached

B1_Sub_5FAA:
	snd_vibrato_delay $02, $02, $04, $06
	snd_duty50_env $A5
	note A#3, 12
	snd_duty50_env $48
	note A#3, 4
	snd_duty50_env $A7
	note C_4, 8
	note D_4, 4
	snd_duty50_env $37
	note C_4, 8
	snd_duty50_env $27
	note D_4, 12
	snd_duty50_env $17
	note D_4, 16
	snd_duty25_env $73
	note A#4, 12
	snd_duty25_env $34
	note A#4, 4
	snd_duty25_env $73
	note C_5, 6
	rest 2
	note D_5, 4
	snd_duty25_env $24
	note C_5, 8
	note D_5, 28
	snd_duty50_env $A5
	note D_4, 12
	snd_duty50_env $48
	note D_4, 4
	snd_duty50_env $A7
	note E_4, 8
	note F_4, 4
	snd_duty50_env $37
	note E_4, 8
	snd_duty50_env $27
	note F_4, 12
	snd_duty50_env $17
	note F_4, 16
	snd_duty25_env $73
	note D_5, 12
	snd_duty25_env $34
	note D_5, 4
	snd_duty25_env $73
	note E_5, 6
	rest 2
	note F_5, 4
	snd_duty25_env $24
	note E_5, 8
	note F_5, 28
	snd_duty50_env $A7
	note E_4, 12
	snd_duty50_env $47
	note E_4, 4
	snd_duty50_env $A7
	note F_4, 8
	note E_4, 4
	snd_duty50_env $47
	note F_4, 8
	note E_4, 4
	snd_duty50_env $A7
	note C_4, 12
	snd_duty50_env $47
	note C_4, 12
	snd_duty25_env $73
	note E_5, 12
	snd_duty25_env $34
	note E_5, 4
	snd_duty25_env $73
	note F_5, 8
	note E_5, 4
	snd_duty25_env $24
	note F_5, 8
	note E_5, 12
	snd_duty50_env $A7
	note C_4, 8
	note D_4, 4
	snd_duty50_env $47
	note C_4, 8
	note D_4, 124
	snd_duty50_env $A7
	note A#3, 12
	snd_duty50_env $47
	note A#3, 4
	snd_duty50_env $A7
	note C_4, 8
	note D_4, 4
	snd_duty50_env $37
	note C_4, 8
	snd_duty50_env $27
	note D_4, 12
	snd_duty50_env $17
	note D_4, 16
	snd_duty25_env $73
	note A#4, 12
	snd_duty25_env $34
	note A#4, 4
	snd_duty25_env $73
	note C_5, 8
	note D_5, 4
	snd_duty25_env $24
	note C_5, 8
	note D_5, 28
	snd_duty50_env $A5
	note D_4, 12
	snd_duty50_env $48
	note D_4, 4
	snd_duty50_env $A7
	note E_4, 8
	note F_4, 4
	snd_duty50_env $37
	note E_4, 8
	snd_duty50_env $27
	note F_4, 12
	snd_duty50_env $17
	note F_4, 16
	snd_duty25_env $73
	note D_5, 12
	snd_duty25_env $34
	note D_5, 4
	snd_duty25_env $73
	note E_5, 8
	note F_5, 4
	snd_duty25_env $24
	note E_5, 8
	note F_5, 28
	snd_duty50_env $A5
	note E_4, 12
	snd_duty50_env $48
	note E_4, 4
	snd_duty50_env $A7
	note F_4, 8
	note E_4, 4
	snd_duty50_env $47
	note F_4, 8
	note E_4, 4
	snd_duty50_env $A7
	note C_4, 12
	snd_duty50_env $47
	note C_4, 36
	snd_duty50_env $A7
	note F_4, 8
	note E_4, 4
	snd_duty50_env $47
	note F_4, 6
	snd_duty50_env $A7
	note D_4, 3
	snd_duty50_env $47
	note E_4, 8
	snd_duty50_env $A7
	note C_4, 3
	snd_duty50_env $47
	note D_4, 8
	snd_duty50_env $A7
	note A_4, 3
	snd_duty50_env $47
	note C_4, 9
	note A_4, 36
	snd_duty50_env $A7
	note G_4, 8
	note A_4, 4
	snd_duty50_env $47
	note G_4, 8
	snd_duty50_env $37
	note A_4, 188
	snd_transpose_0
	snd_vibrato_off
	snd_ret

Song21_Ch2:
	snd_transpose $F4
	rest 128
	rest 128
	rest 128
	snd_duty12_env $28
	note D_4, 127
	rest 1
	note D_4, 128
	note E_4, 128
	note D_4, 127
	rest 1
	note D_4, 127
	rest 1
	note D_4, 128
	note E_4, 128
	note D_4, 127
	rest 1
	note D_4, 127
	rest 1
	note D_4, 128
	note E_4, 128
	snd_transpose_12
	snd_length_4
	snd_duty50_env $22
	snd_call_1 B1_Sub_61B0
	snd_duty50_env $22
	snd_call_1 B1_Sub_616F
	snd_length_off
	rest 128
	rest 128
	snd_length_4
	snd_call 56, B1_Sub_614D
	snd_length_off
	snd_jump_back Song21_Ch2

B1_Orphan_613B:
	snd_end

B1_Orphan_613C:
	snd_duty50_env $22
	note C_4
	snd_duty25_env $22
	note C_4
	note C_5
	snd_duty12_env $22
	note C_4
	note C_3
	snd_duty50_env $22
	note C_5
	note C_3
	note C_4
	snd_ret

B1_Sub_614D:
	snd_duty50_env $22
	note D_4
	snd_duty25_env $22
	note D_4
	note D_5
	snd_duty12_env $22
	note D_4
	note D_3
	snd_duty50_env $22
	note D_5
	note D_3
	note D_4
	snd_ret

B1_Orphan_615E:
	snd_duty50_env $22
	note C_4
	snd_duty25_env $22
	note C_4
	note C_5
	snd_duty12_env $22
	note C_4
	note C_3
	snd_duty50_env $22
	note C_5
	note C_3
	note C_4
	snd_ret

B1_Sub_616F:
	snd_vol_5
	note A_3
	snd_vol_2
	note C_4
	snd_vol_5
	note F_4
	snd_vol_2
	note A_3
	snd_vol_5
	note E_4
	snd_vol_2
	note F_4
	snd_vol_5
	note F_4
	snd_vol_2
	note E_4
	snd_vol_5
	note E_4
	snd_vol_2
	note F_4
	snd_vol_5
	note D_4
	snd_vol_2
	note E_4
	snd_vol_5
	note A_3
	snd_vol_2
	note D_4
	snd_vol_5
	note D_4
	snd_vol_2
	note A_3
	snd_vol_5
	note A#3
	snd_vol_2
	note D_4
	snd_vol_5
	note F_4
	snd_vol_2
	note A#3
	snd_vol_5
	note E_4
	snd_vol_2
	note F_4
	snd_vol_5
	note F_4
	snd_vol_2
	note E_4
	snd_vol_5
	note E_4
	snd_vol_2
	note F_4
	snd_vol_5
	note D_4
	snd_vol_2
	note E_4
	snd_vol_5
	note A#3
	snd_vol_2
	note D_4
	snd_vol_5
	note C_4
	snd_vol_2
	note A#3
	snd_ret

B1_Sub_61B0:
	snd_vol_7
	note A_3
	snd_vol_3
	note C_4
	snd_vol_7
	note F_4
	snd_vol_3
	note A_3
	snd_vol_7
	note E_4
	snd_vol_3
	note F_4
	snd_vol_7
	note F_4
	snd_vol_3
	note E_4
	snd_vol_7
	note E_4
	snd_vol_3
	note F_4
	snd_vol_7
	note D_4
	snd_vol_3
	note E_4
	snd_vol_7
	note A_3
	snd_vol_3
	note D_4
	snd_vol_7
	note D_4
	snd_vol_3
	note A_3
	snd_vol_7
	note A#3
	snd_vol_3
	note D_4
	snd_vol_7
	note F_4
	snd_vol_3
	note A#3
	snd_vol_7
	note E_4
	snd_vol_3
	note F_4
	snd_vol_7
	note F_4
	snd_vol_3
	note E_4
	snd_vol_7
	note E_4
	snd_vol_3
	note F_4
	snd_vol_7
	note D_4
	snd_vol_3
	note E_4
	snd_vol_7
	note A#3
	snd_vol_3
	note D_4
	snd_vol_7
	note C_4
	snd_vol_3
	note A#3
	snd_ret

Song21_Ch3:
	snd_duty_env_len $F1, $70, $40
	snd_wave $30
	snd_transpose_0
	snd_duty_env_len $D5, $40, $40
	snd_wave $60
	snd_call 48, B1_Sub_627E
	snd_length_8
	snd_call_1 B1_Sub_6281
	snd_transpose_add $03
	snd_call_1 B1_Sub_6281
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_transpose_add $FB
	snd_call_1 B1_Sub_6281
	snd_call_1 B1_Sub_6281
	snd_transpose_add $03
	snd_call_1 B1_Sub_6281
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_transpose_add $FB
	snd_call_2 B1_Sub_6281
	snd_transpose_add $03
	snd_call_1 B1_Sub_6281
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_length_off
	snd_transpose_0
	snd_transpose_add $07
	snd_call 32, B1_Sub_627E
	snd_transpose_add $F9
	snd_call 32, B1_Sub_627E
	snd_transpose_0
	snd_length_8
	snd_call_1 B1_Sub_6281
	snd_transpose_add $03
	snd_call_1 B1_Sub_6281
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_transpose_add $FB
	snd_call_1 B1_Sub_6281
	snd_call_1 B1_Sub_6281
	snd_transpose_add $03
	snd_call_1 B1_Sub_6281
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_transpose_add $FB
	snd_call_2 B1_Sub_6281
	snd_transpose_add $03
	snd_call_1 B1_Sub_6281
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_transpose_0
	snd_transpose_add $02
	snd_call_1 B1_Sub_6281
	snd_transpose_add $FE
	snd_call_2 B1_Sub_6281
	snd_length_off
	snd_jump_back Song21_Ch3
	snd_end	; never reached

B1_Sub_627E:
	note D_2, 8
	snd_ret

B1_Sub_6281:
	snd_vol_3
	note G_2
	snd_vol_5
	note G_2
	note G_2
	note G_2
	snd_vol_3
	note G_2
	snd_vol_5
	note G_2
	note G_2
	note G_2
	note G_2
	snd_vol_3
	note G_2
	snd_vol_5
	note G_2
	note G_2
	snd_vol_3
	note G_2
	snd_vol_5
	note G_2
	note G_2
	note G_2
	snd_ret

Song21_Ch4:
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128

B1_Loop_62BA:
	snd_call_1 B1_Sub_62BF
	snd_jump_back B1_Loop_62BA

B1_Sub_62BF:
	snd_env $65
	note B_5, 8
	snd_env $12
	note NOISE_2, 4
	note NOISE_2, 12
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $47
	note NOISE_5, 8
	snd_env $12
	note NOISE_2, 4
	note NOISE_2, 12
	note NOISE_2, 4
	note NOISE_2, 12
	snd_env $65
	note B_5, 8
	snd_env $13
	note NOISE_2, 4
	note NOISE_2, 4
	snd_env $67
	note NOISE_14, 8
	snd_env $47
	note NOISE_5, 8
	snd_env $12
	note NOISE_2, 4
	note NOISE_2, 12
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

Song20_Ch1:
	snd_call_1 B1_Sub_633B
	snd_call_3 B1_Sub_6371
	snd_call_1 B1_Sub_6341
	rest 28

B1_Loop_6303:
	snd_call_1 B1_Sub_64B6
	snd_call_1 B1_Sub_65B8
	snd_call_1 B1_Sub_64B6
	rest 32
	snd_duty50_env $A2
	snd_call_1 B1_Sub_6402
	note F#4, 20
	snd_transpose_add $04
	snd_call_1 B1_Sub_63B9
	snd_vibrato_delay $01, $02, $02, $09
	snd_duty50_env $55
	snd_call_1 B1_Sub_6402
	note F#4, 72
	snd_transpose_add $04
	snd_vibrato_off
	snd_transpose_0
	snd_call_1 B1_Sub_633B
	snd_call_1 B1_Sub_6371
	snd_call_1 B1_Sub_6341
	rest 28
	snd_jump_back B1_Loop_6303
	snd_end	; never reached

B1_Sub_6338:
	snd_duty12_env $91
	snd_ret

B1_Sub_633B:
	snd_duty25_env $91
	snd_ret

B1_Sub_633E:
	snd_duty50_env $91
	snd_ret

B1_Sub_6341:
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note G_4, 4
	note A_4, 4
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note E_4, 4
	note G_4, 4
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note E_4, 4
	note G_4, 4
	rest 8
	snd_vol_8
	note A_4, 4
	snd_vol_6
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_8
	note G_4, 4
	snd_vol_6
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_vol_8
	note A_4, 4
	snd_ret

B1_Sub_6371:
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note G_4, 4
	note A_4, 4
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note E_4, 4
	note G_4, 4
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note E_4, 4
	note G_4, 4
	snd_call_1 B1_Sub_6392
	snd_vol_8
	note A_4, 4
	note C_5, 4
	snd_ret

B1_Sub_6392:
	rest 8
	snd_vol_8
	note A_4, 4
	snd_vol_6
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_8
	note G_4, 4
	snd_vol_6
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_vol_8
	note A_4, 4
	snd_vol_6
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_8
	note G_4, 4
	snd_vol_6
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_ret

B1_Sub_63B9:
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note D_4, 4
	snd_vol_4
	note D_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note D_4, 4
	snd_vol_4
	note D_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note D_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note D_4, 4
	snd_ret

B1_Sub_6402:
	snd_transpose_add $FC
	note C#5, 24
	note C#5, 16
	note B_4, 16
	note C#5, 16
	note C#5, 16
	note B_4, 8
	note C#5, 16
	note B_4, 16
	note A_4, 24
	note A_4, 16
	note G#4, 16
	note A_4, 16
	note A_4, 16
	note G#4, 8
	note F#4, 16
	note G#4, 16
	note C#5, 24
	note C#5, 16
	note B_4, 16
	note C#5, 16
	note C#5, 16
	note B_4, 8
	note C#5, 16
	note B_4, 16
	note A_4, 24
	note A_4, 16
	note G#4, 16
	snd_ret

Song20_Ch2:
	snd_call_1 B1_Sub_6338
	snd_call_2 B1_Sub_6473

B1_Loop_6441:
	snd_call_1 B1_Sub_64B6
	snd_call_1 B1_Sub_65B8
	snd_call_1 B1_Sub_64B6
	rest 32
	snd_call_1 B1_Sub_65E1
	snd_call_1 B1_Sub_66E3
	snd_call_1 B1_Sub_65E1
	rest 32
	rest 7
	snd_duty50_env $57
	snd_call_1 B1_Sub_6402
	note F#4, 13
	snd_transpose_add $04
	snd_transpose_add $07
	snd_call_1 B1_Sub_63B9
	snd_transpose_add $F9
	snd_call_2 B1_Sub_6473
	snd_call_1 B1_Sub_6338
	snd_transpose_0
	snd_jump_back B1_Loop_6441
	snd_end	; never reached

B1_Sub_6473:
	snd_length_4
	note A_2
	note A_2
	note A_3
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
	note C_3
	note C_3
	note C_3
	note C_3
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note F_2
	note E_2
	note E_2
	note E_2
	note E_2
	note G_2
	note G_2
	note G_2
	note G_2
	snd_length_off
	snd_ret

B1_Sub_64B6:
	snd_vol_6
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_call_1 B1_Sub_6338
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_call_1 B1_Sub_6338
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_6338
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_call_1 B1_Sub_6338
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_6338
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_ret

B1_Sub_65B8:
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note E_4, 4
	snd_call_1 B1_Sub_633E
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_call_1 B1_Sub_633B
	note E_4, 4
	snd_call_1 B1_Sub_6338
	note E_4, 4
	snd_ret

B1_Sub_65E1:
	snd_vol_6
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_call_1 B1_Sub_6338
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_6
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633E
	note A_4, 4
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note A_4, 4
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633E
	note A_4, 4
	snd_call_1 B1_Sub_6338
	note A_4, 4
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_6338
	note A_4, 4
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_call_1 B1_Sub_633E
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note A_4, 4
	snd_vol_4
	note A_4, 4
	snd_vol_6
	snd_call_1 B1_Sub_633E
	note A_4, 4
	snd_call_1 B1_Sub_633B
	note A_4, 4
	snd_call_1 B1_Sub_6338
	note C_5, 4
	snd_vol_4
	note C_5, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note C_5, 4
	snd_vol_4
	note C_5, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note C_5, 4
	snd_vol_4
	note C_5, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633E
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633B
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633E
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633B
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633E
	note G_4, 4
	snd_call_1 B1_Sub_633B
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_633B
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_6338
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_ret

B1_Sub_66E3:
	snd_call_1 B1_Sub_6338
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633E
	note G_4, 4
	snd_vol_4
	note G_4, 4
	snd_call_1 B1_Sub_633E
	snd_vol_6
	note G_4, 4
	snd_call_1 B1_Sub_633E
	note G_4, 4
	snd_call_1 B1_Sub_633B
	note G_4, 4
	snd_call_1 B1_Sub_633B
	note G_4, 4
	snd_call_1 B1_Sub_6338
	note G_4, 4
	snd_ret

Song20_Ch3:
	rest 128
	rest 128
	rest 128
	rest 128

B1_Loop_6714:
	snd_transpose_0
	snd_wave $60
	snd_call_3 B1_Sub_6744
	snd_call_1 B1_Sub_672A
	rest 32
	snd_call_3 B1_Sub_6744
	snd_call_1 B1_Sub_672A
	rest 32
	snd_jump_back B1_Loop_6714
	snd_end	; never reached

B1_Sub_672A:
	snd_call 7, B1_Sub_677C
	snd_duty_env_len $C0, $40, $40
	note A_2, 8
	snd_duty_env_len $EF, $50, $40
	note C_3, 4
	note C_3, 4
	snd_transpose_add $FC
	snd_call_6 B1_Sub_677C
	snd_transpose_add $04
	snd_ret

B1_Sub_6744:
	snd_call 7, B1_Sub_677C
	snd_duty_env_len $C0, $40, $40
	note A_2, 8
	snd_duty_env_len $EF, $50, $40
	note C_3, 4
	note C_3, 4
	snd_transpose_add $FC
	snd_call_6 B1_Sub_677C
	snd_transpose_add $04
	snd_duty_env_len $C0, $40, $40
	note E_2, 8
	snd_duty_env_len $EF, $50, $40
	note E_2, 4
	note E_2, 4
	snd_duty_env_len $C0, $40, $40
	note G_2, 4
	snd_duty_env_len $EF, $50, $40
	note G_2, 4
	note G_2, 4
	note G_2, 4
	snd_ret

B1_Sub_677C:
	snd_duty_env_len $C0, $40, $40
	note A_2, 8
	snd_duty_env_len $EF, $50, $40
	note A_2, 4
	note A_2, 4
	snd_ret

Song20_Ch4:
	rest 128
	rest 128
	snd_call 14, B1_Sub_680D
	note $BF, 22
	snd_env $96
	note F#2, 10

B1_Loop_6799:
	snd_call 30, B1_Sub_67F3
	snd_call_1 B1_Sub_67BF
	rest 16
	snd_call 15, B1_Sub_67E3
	snd_call_1 B1_Sub_67C8
	snd_call 15, B1_Sub_67E3
	snd_call_1 B1_Sub_67C8
	snd_call_16 B1_Sub_67E3
	snd_jump_back B1_Loop_6799

B1_Orphan_67B5:
	note B_5, 8
	rest 56
	snd_ret

B1_Orphan_67BA:
	note B_5, 8
	rest 40
	snd_ret

B1_Sub_67BF:
	snd_env $B1
	note B_5, 8
	snd_env $17
	note B_5, 8
	snd_ret

B1_Sub_67C8:
	snd_env $63
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $36
	note NOISE_5, 4
	snd_env $63
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $36
	note NOISE_5, 4
	snd_env $63
	note NOISE_5, 4
	note NOISE_5, 4
	snd_ret

B1_Sub_67E3:
	snd_call_1 B1_Sub_67F3
	snd_env $65
	note NOISE_5, 4
	snd_env $35
	note NOISE_5, 4
	snd_env $65
	note $BF, 8
	snd_ret

B1_Sub_67F3:
	snd_env $B1
	note B_5, 4
	snd_env $31
	note NOISE_2, 4
	snd_env $65
	note $BF, 8
	snd_ret

B1_Orphan_6800:
	snd_env $B1
	note B_5, 4
	snd_env $51
	note NOISE_2, 4
	snd_env $65
	note NOISE_5, 8
	snd_ret

B1_Sub_680D:
	snd_env $51
	note NOISE_2, 4
	snd_env $31
	note NOISE_2, 4
	snd_env $65
	note $BF, 8
	snd_ret

Song19_Ch1:
	snd_duty25_env $18
	snd_vibrato_delay $01, $02, $05, $12
	note D_4, 126
	rest 2
	note D_4, 128
	note E_4, 127
	rest 1
	note D_4, 128
	snd_vibrato_off
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_6980
	snd_call_2 B1_Sub_694D
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_6980
	snd_call_2 B1_Sub_694D
	snd_call_2 B1_Sub_691A
	rest 128
	rest 128
	snd_duty50_env $95
	snd_vibrato_delay $01, $01, $03, $0A
	snd_call_1 B1_Sub_68B8
	note B_4, 56
	snd_transpose_add $0C
	snd_duty12_env $66
	snd_call_1 B1_Sub_6889
	snd_duty25_env $18
	snd_vibrato_delay $01, $02, $05, $12
	note D_4, 126
	rest 2
	note D_4, 128
	note E_4, 127
	rest 1
	note D_4, 128
	snd_vibrato_off
	snd_duty50_env $95
	snd_vibrato_delay $01, $01, $03, $0A
	snd_call_1 B1_Sub_68B8
	note B_4, 56
	snd_transpose_add $18
	snd_duty50_env $63
	snd_call_1 B1_Sub_68EB
	note D_5, 72
	snd_jump_back Song19_Ch1
	snd_end	; never reached

B1_Sub_6889:
	rest 16
	note G_4, 16
	note B_4, 40
	note G_4, 24
	note B_4, 16
	note A_4, 8
	note G_4, 16
	note A_4, 24
	note D_5, 40
	note A_4, 24
	note D_5, 16
	note C_5, 8
	note B_4, 16
	note G_4, 24
	note C_5, 48
	note C_5, 24
	note C_5, 24
	note C_5, 8
	note B_4, 40
	note C_5, 8
	note B_4, 40
	note C_5, 8
	note B_4, 24
	snd_ret

B1_Sub_68B8:
	snd_transpose_add $F4
	rest 16
	note G_4, 16
	note B_4, 40
	note G_4, 24
	note B_4, 16
	note A_4, 8
	note G_4, 8
	note A_4, 8
	note D_4, 24
	note D_5, 40
	note A_4, 24
	note D_5, 16
	note C_5, 8
	note B_4, 16
	note C_5, 16
	note G_4, 8
	note C_5, 48
	note C_5, 24
	note C_5, 24
	note C_5, 8
	note B_4, 40
	note C_5, 8
	note B_4, 8
	note C_5, 8
	snd_ret

B1_Sub_68EB:
	snd_transpose_add $F4
	rest 16
	note G_4, 16
	note B_4, 40
	note G_4, 24
	note B_4, 16
	note A_4, 8
	note G_4, 8
	note A_4, 8
	note D_4, 24
	note D_5, 40
	note A_4, 24
	note D_5, 16
	note C_5, 8
	note B_4, 8
	note C_5, 8
	note G_4, 24
	note E_5, 48
	note E_5, 24
	note E_5, 24
	note E_5, 8
	note D_5, 40
	note E_5, 8
	snd_ret

B1_Sub_691A:
	snd_transpose_12
	snd_duty50_env $52
	note G_5, 4
	note D_5, 4
	snd_duty25_env $42
	note G_5, 4
	note D_5, 4
	snd_duty12_env $32
	note G_5, 4
	note D_5, 4
	snd_duty12_env $23
	note G_5, 4
	note D_5, 4
	snd_duty25_env $13
	note G_5, 4
	note D_5, 4
	snd_transpose_0
	snd_duty50_env $13
	note G_5, 4
	note D_5, 4
	snd_duty25_env $14
	note G_5, 4
	note D_5, 4
	snd_duty25_env $22
	note G_5, 4
	note D_5, 4
	snd_ret

B1_Sub_694D:
	snd_transpose_12
	snd_duty50_env $52
	note G_5, 4
	note E_5, 4
	snd_duty25_env $42
	note G_5, 4
	note E_5, 4
	snd_duty12_env $32
	note G_5, 4
	note E_5, 4
	snd_duty12_env $23
	note G_5, 4
	note E_5, 4
	snd_duty25_env $13
	note G_5, 4
	note E_5, 4
	snd_transpose_0
	snd_duty50_env $13
	note G_5, 4
	note E_5, 4
	snd_duty25_env $14
	note G_5, 4
	note E_5, 4
	snd_duty25_env $22
	note G_5, 4
	note E_5, 4
	snd_ret

B1_Sub_6980:
	snd_transpose_12
	snd_duty50_env $52
	note A_5, 4
	note F#5, 4
	snd_duty25_env $42
	note A_5, 4
	note F#5, 4
	snd_duty12_env $32
	note A_5, 4
	note F#5, 4
	snd_duty12_env $23
	note A_5, 4
	note F#5, 4
	snd_duty25_env $13
	note A_5, 4
	note F#5, 4
	snd_transpose_0
	snd_duty50_env $13
	note A_5, 4
	note F#5, 4
	snd_duty25_env $14
	note A_5, 4
	note F#5, 4
	snd_duty25_env $22
	note A_5, 4
	note F#5, 4
	snd_ret

Song19_Ch2:
	snd_duty50_env $28
	snd_vibrato_delay $01, $02, $05, $09
	note G_3, 128
	note F#3, 128
	note G_3, 126
	rest 2
	note G_3, 128
	snd_vibrato_off
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_6980
	snd_call_2 B1_Sub_694D
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_6980
	snd_call_2 B1_Sub_694D
	snd_call_2 B1_Sub_691A
	snd_duty50_env $28
	snd_vibrato_delay $01, $02, $05, $09
	note G_3, 128
	note F#3, 128
	note G_3, 126
	rest 2
	note G_3, 128
	snd_vibrato_off
	snd_duty50_env $18
	snd_vibrato_delay $01, $02, $05, $09
	note G_3, 128
	note F#3, 128
	note G_3, 126
	rest 2
	note G_3, 128
	snd_vibrato_off
	snd_call_2 B1_Sub_691A
	snd_call_2 B1_Sub_6980
	snd_call_2 B1_Sub_694D
	snd_call_2 B1_Sub_691A
	snd_jump_back Song19_Ch2
	snd_end	; never reached

Song19_Ch3:
	snd_duty_env_len $E0, $50, $40
	snd_transpose_0
	snd_wave $60

B1_Loop_6A2B:
	snd_length_8
	snd_call_16 B1_Sub_6A33
	snd_length_off
	snd_jump_back B1_Loop_6A2B
	snd_end	; never reached

B1_Sub_6A33:
	snd_call_1 B1_Sub_6A44
	snd_call_1 B1_Sub_6A44
	note G_2
	snd_vol_3
	note G_2
	snd_vol_5
	note G_2
	snd_vol_3
	note G_2
	snd_call_1 B1_Sub_6A44
	snd_ret

B1_Sub_6A44:
	snd_vol_3
	note G_2
	snd_vol_5
	note G_2
	note G_2
	note G_2
	snd_ret

Song19_Ch4:
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	rest 128
	snd_transpose_12
	snd_length_8
	snd_call 5, B1_Sub_6AA7
	snd_call_1 B1_Sub_6A7C
	snd_call_3 B1_Sub_6AA7
	snd_call_1 B1_Sub_6A7C
	snd_call 7, B1_Sub_6AA7
	snd_call_1 B1_Sub_6A7C
	snd_call 7, B1_Sub_6AA7
	snd_call_1 B1_Sub_6A7C
	snd_length_off
	snd_jump_back Song19_Ch4
	snd_end	; never reached

B1_Sub_6A7C:
	snd_env $B1
	note NOISE_14
	snd_env $43
	note NOISE_14
	snd_env $34
	note NOISE_14
	snd_env $25
	note NOISE_14
	snd_env $62
	note NOISE_5
	snd_env $25
	note NOISE_5
	snd_env $16
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_env $62
	note NOISE_5
	snd_env $25
	note NOISE_5
	snd_env $16
	note NOISE_5
	snd_env $61
	note NOISE_5
	note NOISE_5
	snd_env $91
	note NOISE_14
	snd_env $43
	note NOISE_14
	snd_ret

B1_Sub_6AA7:
	snd_env $B1
	note NOISE_14
	snd_env $34
	note NOISE_14
	snd_env $23
	note NOISE_14
	snd_env $14
	note NOISE_14
	snd_env $62
	note NOISE_5
	snd_env $25
	note NOISE_5
	snd_env $16
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_env $B1
	note NOISE_14
	snd_env $34
	note NOISE_14
	snd_env $91
	note NOISE_14
	snd_env $62
	note NOISE_5
	snd_env $25
	note NOISE_5
	snd_env $16
	note NOISE_5
	note NOISE_5
	snd_ret

Song18_Ch1:
	rest 128
	snd_duty50_env $38
	snd_vibrato_delay $01, $02, $05, $02
	note E_3, 128
	note G_3, 128
	note D_3, 128
	note E_3, 128
	snd_vibrato_off

B1_Loop_6AE4:
	snd_duty12_env $91
	snd_call_2 B1_Sub_6C07
	snd_call_2 B1_Sub_6BF0
	snd_call_1 B1_Sub_6BCF
	snd_duty50_env $A5
	snd_vibrato_delay $01, $02, $02, $09
	note F#3, 24
	note G_3, 24
	note D_4, 16
	note F#4, 24
	note G_4, 24
	note D_4, 16
	snd_vibrato_delay $01, $02, $05, $06
	snd_duty50_env $A7
	note E_4, 88
	snd_vibrato_delay $01, $02, $02, $09
	snd_duty50_env $A5
	note G_4, 8
	note F#4, 16
	note D_4, 8
	note C_4, 56
	note F#4, 8
	note G_4, 8
	note A_4, 16
	note G_4, 8
	note F#4, 24
	snd_vibrato_delay $01, $02, $05, $06
	snd_duty50_env $A7
	note G_4, 8
	note E_4, 136
	snd_vibrato_off
	snd_transpose_12
	rest 24
	snd_call_1 B1_Sub_6B63
	snd_duty50_env $62
	snd_transpose_0
	note F#4, 8
	note G_4, 8
	note D_5, 8
	note B_4, 8
	snd_transpose_12
	note F#4, 8
	note G_4, 8
	note D_5, 8
	note B_4, 8
	snd_transpose $18
	note F#4, 8
	note G_4, 8
	note A_4, 8
	note F#4, 8
	note G_4, 8
	note F#4, 8
	note D_4, 8
	snd_transpose_12
	snd_call_1 B1_Sub_6B63
	rest 96
	snd_transpose_0
	snd_jump_back B1_Loop_6AE4

B1_Sub_6B63:
	snd_duty25_env $81
	snd_transpose_0
	snd_vol_4
	note B_3, 1
	snd_vol_8
	note B_3, 7
	snd_vol_4
	note G_4, 1
	snd_vol_8
	note G_4, 3
	snd_vol_3
	note B_3, 1
	snd_vol_4
	note B_3, 3
	rest 4
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_4
	note A_4, 1
	snd_vol_8
	note A_4, 7
	snd_vol_4
	note E_4, 1
	snd_vol_8
	note E_4, 3
	snd_vol_3
	note A_4, 1
	snd_vol_4
	note A_4, 7
	snd_vol_3
	note E_4, 1
	snd_vol_4
	note E_4, 3
	rest 16
	snd_vol_4
	note B_3, 1
	snd_vol_8
	note B_3, 7
	snd_vol_4
	note G_4, 1
	snd_vol_8
	note G_4, 3
	snd_vol_3
	note B_3, 1
	snd_vol_4
	note B_3, 3
	rest 4
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_4
	note D_4, 1
	snd_vol_8
	note D_4, 7
	snd_vol_4
	note E_4, 1
	snd_vol_8
	note E_4, 3
	snd_vol_3
	note D_4, 1
	snd_vol_4
	note D_4, 7
	snd_vol_3
	note E_4, 1
	snd_vol_4
	note E_4, 3
	rest 24
	snd_ret

B1_Sub_6BCF:
	rest 24
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note G_4, 4
	note F#4, 4
	note F#4, 4
	note G_4, 4
	note A_4, 4
	note B_4, 4
	note D_5, 4
	snd_duty12_env $38
	snd_vibrato_delay $01, $03, $01, $08
	note F#5, 64
	snd_vibrato_off
	snd_ret

B1_Sub_6BF0:
	rest 24
	note E_4, 4
	note F#4, 4
	note G_4, 4
	note G_4, 4
	note F#4, 4
	note F#4, 4
	note D_4, 4
	note D_4, 4
	note E_4, 4
	note E_4, 4
	snd_ret

B1_Sub_6C07:
	rest 24
	note A_3, 4
	note A_3, 4
	note B_3, 4
	note B_3, 4
	note D_4, 4
	note D_4, 4
	note E_4, 4
	note E_4, 4
	note G_4, 4
	note G_4, 4
	rest 24
	note E_4, 4
	note E_4, 4
	note G_4, 4
	note G_4, 4
	note G_4, 4
	note G_4, 4
	note F#4, 4
	note F#4, 4
	note D_4, 4
	note D_4, 4
	snd_ret

Song18_Ch2:
	rest 128
	snd_call_1 B1_Sub_6D72
	rest 128
	rest 128
	snd_call_1 B1_Sub_6D72

B1_Loop_6C40:
	snd_duty12_env $81
	snd_transpose_add $F4
	snd_call_2 B1_Sub_6D45
	snd_call_2 B1_Sub_6D2E
	snd_call_1 B1_Sub_6D0D
	snd_transpose_0
	snd_duty50_env $45
	snd_vibrato_delay $01, $02, $02, $09
	rest 20
	note F#3, 24
	note G_3, 24
	note D_4, 16
	note F#4, 24
	note G_4, 24
	note D_4, 16
	snd_vibrato_delay $01, $02, $05, $06
	snd_duty50_env $47
	note E_4, 88
	snd_vibrato_delay $01, $02, $02, $09
	snd_duty50_env $45
	note G_4, 8
	note F#4, 16
	note D_4, 8
	note C_4, 56
	note F#4, 8
	note G_4, 8
	note A_4, 16
	note G_4, 8
	note F#4, 24
	snd_vibrato_delay $01, $02, $05, $06
	snd_duty50_env $47
	note G_4, 8
	note E_4, 116
	snd_vibrato_off
	rest 72
	snd_transpose_0
	snd_duty25_env $92
	note B_4, 8
	note G_5, 8
	snd_vol_6
	note B_4, 8
	note G_5, 8
	snd_vol_3
	note B_4, 8
	note G_5, 8
	snd_vol_1
	note B_4, 8
	note G_5, 8
	snd_vol_9
	note B_4, 8
	note G_5, 8
	snd_vol_6
	note B_4, 8
	note G_5, 8
	snd_vol_3
	note B_4, 8
	note G_5, 4
	snd_duty50_env $24
	snd_transpose_0
	note F#4, 8
	note G_4, 8
	note D_5, 8
	note B_4, 8
	snd_transpose_12
	note F#4, 8
	note G_4, 8
	note D_5, 8
	note B_4, 8
	snd_transpose $18
	note F#4, 8
	note G_4, 8
	note A_4, 8
	note F#4, 8
	note G_4, 8
	note F#4, 8
	note D_4, 8
	rest 28
	snd_transpose_0
	snd_duty25_env $92
	note B_4, 8
	note G_5, 8
	snd_vol_6
	note B_4, 8
	note G_5, 8
	snd_vol_3
	note B_4, 8
	note G_5, 8
	snd_vol_1
	note B_4, 8
	note G_5, 8
	snd_vol_9
	note B_4, 8
	note G_5, 8
	snd_vol_6
	note B_4, 8
	note G_5, 8
	snd_vol_3
	note B_4, 8
	note G_5, 8
	snd_vol_1
	note B_4, 8
	note G_5, 8
	rest 56
	snd_transpose_12
	snd_jump_back B1_Loop_6C40

B1_Sub_6D0D:
	rest 24
	note A_3, 4
	note B_3, 4
	note E_4, 4
	note E_4, 4
	note D_4, 4
	note D_4, 4
	note E_4, 4
	note F#4, 4
	note G_4, 4
	note A_4, 4
	snd_duty12_env $28
	snd_vibrato_delay $01, $02, $01, $09
	note B_4, 64
	snd_vibrato_off
	snd_ret

B1_Sub_6D2E:
	rest 24
	note B_3, 4
	note D_4, 4
	note E_4, 4
	note E_4, 4
	note D_4, 4
	note D_4, 4
	note A_3, 4
	note A_3, 4
	note B_3, 4
	note B_3, 4
	snd_ret

B1_Sub_6D45:
	rest 24
	note F#3, 4
	note F#3, 4
	note G_3, 4
	note G_3, 4
	note A_3, 4
	note A_3, 4
	note B_3, 4
	note B_3, 4
	note D_4, 4
	note D_4, 4
	rest 24
	note B_3, 4
	note B_3, 4
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note D_4, 4
	note D_4, 4
	note A_3, 4
	note A_3, 4
	snd_ret

B1_Sub_6D72:
	snd_duty50_env $81
	snd_transpose_12
	rest 8
	snd_vol_4
	note F#4, 1
	snd_vol_8
	note F#4, 7
	snd_vol_4
	note G_4, 1
	snd_vol_8
	note G_4, 3
	snd_vol_3
	note F#4, 1
	snd_vol_4
	note F#4, 3
	snd_vol_4
	note D_5, 1
	snd_vol_8
	note D_5, 3
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_4
	note B_4, 1
	snd_vol_8
	note B_4, 3
	snd_vol_3
	note D_5, 1
	snd_vol_4
	note D_5, 3
	snd_vol_3
	note F#4, 1
	snd_vol_4
	note F#4, 3
	snd_vol_3
	note B_4, 1
	snd_vol_4
	note B_4, 3
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_3
	note F#4, 1
	snd_vol_4
	note F#4, 3
	snd_vol_3
	note D_5, 1
	snd_vol_4
	note D_5, 3
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_3
	note B_4, 1
	snd_vol_4
	note B_4, 3
	snd_vol_3
	note D_5, 1
	snd_vol_4
	note D_5, 3
	snd_vol_4
	note E_4, 1
	snd_vol_8
	note E_4, 3
	snd_vol_3
	note B_4, 1
	snd_vol_4
	note B_4, 3
	snd_vol_4
	note F#4, 1
	snd_vol_8
	note F#4, 3
	snd_vol_3
	note E_4, 1
	snd_vol_4
	note E_4, 3
	snd_vol_4
	note G_4, 1
	snd_vol_8
	note G_4, 3
	snd_vol_3
	note F#4, 1
	snd_vol_4
	note F#4, 3
	snd_vol_4
	note F#4, 1
	snd_vol_8
	note F#4, 3
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_4
	note G_4, 1
	snd_vol_8
	note G_4, 3
	snd_vol_3
	note F#4, 1
	snd_vol_4
	note F#4, 3
	snd_vol_4
	note F#4, 1
	snd_vol_8
	note F#4, 3
	snd_vol_3
	note G_4, 1
	snd_vol_4
	note G_4, 3
	snd_vol_4
	note D_4, 1
	snd_vol_8
	note D_4, 3
	snd_vol_3
	note F#4, 1
	snd_vol_4
	note F#4, 3
	snd_ret

Song18_Ch3:
	snd_call 10, B1_Sub_6EEB

B1_Loop_6E2A:
	snd_call_4 B1_Sub_6EEB
	snd_call_2 B1_Sub_6EB2
	snd_call_1 B1_Sub_6EEB
	snd_call_1 B1_Sub_6F24
	snd_call_1 B1_Sub_6F3D
	snd_duty_env_len $81, $50, $40
	snd_call_1 B1_Sub_6F34
	snd_length_4
	note E_3
	snd_call_1 B1_Sub_6F34
	note E_3
	note E_3
	note E_3
	snd_call_1 B1_Sub_6F34
	note E_3
	snd_call_1 B1_Sub_6EFA
	snd_call_4 B1_Sub_6EEB
	snd_call_2 B1_Sub_6EB2
	snd_call_2 B1_Sub_6EEB
	snd_call_1 B1_Sub_6F3D
	snd_vibrato_delay $01, $02, $05, $02
	snd_duty_env_len $81, $50, $40
	note G_3, 16
	snd_vol_6
	note G_3, 16
	snd_vol_7
	note G_3, 16
	snd_vol_8
	note G_3, 16
	snd_vol_5
	note E_3, 16
	snd_vol_6
	note E_3, 16
	snd_vol_7
	note E_3, 16
	snd_vol_8
	note E_3, 16
	snd_vol_5
	note E_2, 16
	snd_vol_6
	note E_2, 16
	snd_vol_7
	note E_2, 16
	snd_vol_8
	note E_2, 16
	snd_vol_8
	note E_2, 16
	note E_2, 16
	note E_2, 16
	note E_2, 16
	snd_vol_5
	note G_3, 16
	snd_vol_6
	note G_3, 16
	snd_vol_7
	note G_3, 16
	snd_vol_8
	note G_3, 16
	snd_vol_5
	note E_3, 16
	snd_vol_6
	note E_3, 16
	snd_vol_7
	note E_3, 16
	snd_vol_8
	note E_3, 16
	snd_vibrato_off
	snd_duty_env_len $81, $70, $40
	snd_call_2 B1_Sub_6EEB
	snd_jump_back B1_Loop_6E2A

B1_Sub_6EB2:
	snd_call_1 B1_Sub_6F3D
	snd_length_4
	note A_2
	snd_call_1 B1_Sub_6F34
	note A_3
	note A_3
	note A_3
	snd_call_1 B1_Sub_6F3D
	note A_2
	snd_call_1 B1_Sub_6F34
	note A_3
	snd_call_1 B1_Sub_6F2C
	note A_3
	note A_3
	snd_call_1 B1_Sub_6F24
	note A_2
	snd_call_1 B1_Sub_6F2C
	note A_3
	snd_call_1 B1_Sub_6F34
	note A_3
	snd_call_1 B1_Sub_6F2C
	note A_3
	snd_call_1 B1_Sub_6F24
	note A_2
	snd_call_1 B1_Sub_6F2C
	note A_3
	note A_3
	snd_env $AF
	snd_call_1 B1_Sub_6F34
	note A_3
	snd_length_off
	snd_ret

B1_Sub_6EEB:
	snd_call_1 B1_Sub_6F3D
	snd_length_4
	note E_3
	snd_call_1 B1_Sub_6F34
	note E_3
	note E_3
	note E_3
	snd_call_1 B1_Sub_6F3D
	note E_3

B1_Sub_6EFA:
	snd_call_1 B1_Sub_6F34
	note E_3
	snd_call_1 B1_Sub_6F2C
	note E_3
	note E_3
	snd_call_1 B1_Sub_6F24
	note E_2
	snd_call_1 B1_Sub_6F2C
	note E_3
	snd_call_1 B1_Sub_6F34
	note E_3
	snd_call_1 B1_Sub_6F2C
	note E_3
	snd_call_1 B1_Sub_6F24
	note E_2
	snd_call_1 B1_Sub_6F2C
	note E_3
	note E_3
	snd_env $AF
	snd_call_1 B1_Sub_6F34
	note E_3
	snd_length_off
	snd_ret

B1_Sub_6F24:
	snd_transpose_12
	snd_duty_env_len $EF, $60, $40
	snd_wave $60
	snd_ret

B1_Sub_6F2C:
	snd_transpose_0
	snd_duty_env_len $F0, $60, $40
	snd_wave $10
	snd_ret

B1_Sub_6F34:
	snd_transpose $F4
	snd_duty_env_len $F2, $50, $40
	snd_wave $30
	snd_ret

B1_Sub_6F3D:
	snd_transpose_0
	snd_duty_env_len $DF, $30, $40
	snd_wave $60
	snd_ret

B1_Orphan_6F45:
	snd_transpose_0
	snd_vol_4
	snd_wave $60
	snd_ret

B1_Orphan_6F4A:
	snd_transpose_0
	snd_vol_4
	snd_wave $20
	snd_ret

B1_Orphan_6F4F:
	snd_transpose_0
	snd_vol_4
	snd_wave $30
	snd_ret

B1_Orphan_6F54:
	snd_transpose_0
	snd_vol_4
	snd_wave $40
	snd_ret

Song18_Ch4:
	snd_transpose_0
	snd_call_1 B1_Sub_6FF6
	snd_call_1 B1_Sub_6FFF
	snd_call_1 B1_Sub_6FF6
	snd_call_1 B1_Sub_6FCF
	snd_call_1 B1_Sub_6FB0
	snd_call_2 B1_Sub_6F87

B1_Loop_6F6C:
	snd_call 7, B1_Sub_6F87
	rest 64
	snd_call 7, B1_Sub_6F87
	snd_call_1 B1_Sub_6FB0
	rest 128
	rest 128
	rest 128
	snd_call_1 B1_Sub_6FCF
	snd_call_1 B1_Sub_6FB0
	snd_jump_back B1_Loop_6F6C

B1_Sub_6F87:
	snd_env $51
	rest 8
	note NOISE_5, 4
	snd_env $24
	note NOISE_5, 4
	snd_env $42
	rest 8
	note NOISE_5, 4
	snd_env $24
	note NOISE_5, 4
	snd_env $42
	rest 8
	note NOISE_5, 4
	snd_env $24
	note NOISE_5, 4
	snd_env $42
	rest 8
	note NOISE_5, 4
	snd_env $24
	note NOISE_5, 4
	snd_ret

B1_Sub_6FB0:
	snd_env $63
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $42
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $63
	note NOISE_14, 4
	snd_env $42
	note NOISE_5, 12
	snd_env $55
	note NOISE_5, 16
	snd_ret

B1_Sub_6FCF:
	snd_env $63
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $42
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $46
	note NOISE_5, 8
	snd_env $42
	note NOISE_5, 4
	note NOISE_5, 4
	rest 8
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $46
	note NOISE_5, 8
	snd_env $42
	note NOISE_5, 4
	note NOISE_5, 4
	snd_ret

B1_Sub_6FF6:
	snd_call_1 B1_Sub_700B
	snd_vol_4
	note NOISE_14, 40
	rest 64
	snd_ret

B1_Sub_6FFF:
	snd_call_1 B1_Sub_700B
	snd_env $42
	note NOISE_5, 4
	note NOISE_5, 4
	rest 96
	snd_ret

B1_Sub_700B:
	snd_env $63
	note NOISE_14, 4
	note NOISE_14, 4
	snd_env $42
	note NOISE_5, 4
	note NOISE_5, 4
	snd_env $63
	note NOISE_14, 4
	note NOISE_14, 4
	snd_ret

Song17_Ch1:
	rest 20

B1_Loop_7020:
	snd_transpose_0
	snd_duty50_env $B6
	rest 128
	rest 112
	snd_call_1 B1_Sub_708E
	snd_transpose_add $F4
	snd_duty25_env $C4
	snd_call_1 B1_Sub_7039
	rest 128
	rest 128
	snd_transpose_add $0C
	snd_jump_back B1_Loop_7020

B1_Sub_7039:
	snd_vibrato_delay $01, $02, $03, $02
	rest 8
	note A_4, 16
	note A_4, 8
	note A_4, 16
	note G_4, 8
	note F_4, 8
	note F_4, 8
	note D_4, 56
	rest 8
	note A#4, 16
	note A#4, 8
	note A#4, 16
	note A_4, 8
	note G_4, 8
	note E_4, 8
	note E_4, 8
	note F_4, 8
	note G_4, 16
	note E_4, 8
	note D_4, 8
	note C_4, 8
	rest 8
	note C_5, 16
	note C_5, 8
	note C_5, 16
	note A#4, 8
	note A_4, 8
	note A#4, 8
	note A#4, 8
	note C_5, 8
	note D_5, 24
	note F_4, 8
	note G_4, 8
	note A_4, 8
	note F_4, 32
	note E_4, 8
	note F_4, 8
	note G_4, 8
	note F_4, 64
	snd_vibrato_off
	snd_ret

B1_Sub_708E:
	snd_vibrato_delay $01, $02, $02, $02
	snd_duty50_env $B2
	note C_4, 8
	note C_4, 8
	snd_duty50_env $B6
	note A_4, 32
	rest 8
	note F_4, 8
	note G_4, 8
	note F_4, 8
	note D_4, 40
	rest 8
	snd_duty50_env $B2
	note D_4, 8
	note D_4, 8
	snd_duty50_env $B6
	note A#4, 32
	rest 8
	note G_4, 8
	note A_4, 8
	note G_4, 8
	note E_4, 40
	rest 8
	snd_duty50_env $B2
	note E_4, 8
	note E_4, 8
	snd_duty50_env $B6
	note C_5, 32
	rest 8
	note A_4, 8
	note A#4, 8
	note C_5, 8
	note D_5, 40
	rest 8
	note F_4, 8
	note G_4, 8
	note A_4, 32
	rest 8
	note E_4, 8
	note F_4, 8
	note G_4, 8
	note F_4, 32
	rest 32
	snd_vibrato_off
	snd_ret

Song17_Ch2:
	rest 20
	snd_duty12_env $82
	snd_transpose_12
	snd_call_1 B1_Sub_71B8
	snd_call_1 B1_Sub_712A

B1_Loop_70F4:
	snd_duty12_env $82
	rest 2
	snd_call_1 B1_Sub_712A
	rest 2
	snd_call_1 B1_Sub_7140
	rest 48
	snd_transpose_add $F4
	snd_duty12_env $67
	snd_vibrato_delay $01, $01, $01, $02
	note A_4, 32
	note G_4, 32
	note F_4, 64
	note A#4, 32
	note A_4, 32
	note G_4, 64
	note C_5, 32
	note E_5, 32
	note F_5, 64
	note A_4, 16
	note F_4, 32
	note G_4, 16
	note F_4, 64
	snd_vibrato_off
	snd_transpose_add $0C
	snd_jump_back B1_Loop_70F4

B1_Sub_712A:
	snd_call_1 B1_Sub_7140
	snd_vol_5
	note A_4, 2
	snd_vol_10
	note F_5, 6
	snd_vol_5
	note A_4, 2
	snd_vol_10
	note F_5, 6
	snd_vol_5
	note A_4, 2
	snd_vol_10
	note F_5, 30
	snd_ret

B1_Sub_7140:
	rest 6
	snd_call_1 B1_Sub_7217
	rest 6
	snd_call_1 B1_Sub_71F2
	rest 6
	snd_call_1 B1_Sub_71F2
	rest 6
	snd_vol_5
	note C_4, 2
	snd_vol_10
	note E_4, 6
	snd_vol_5
	note D_4, 2
	snd_vol_10
	note F_4, 6
	snd_vol_10
	note G_4, 3
	snd_vol_6
	note E_4, 3
	snd_vol_10
	note G_4, 3
	snd_vol_6
	note E_4, 3
	snd_vol_10
	note G_4, 4
	snd_vol_5
	note D_4, 2
	snd_vol_10
	note F_4, 6
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	rest 6
	snd_call_1 B1_Sub_723C
	rest 6
	snd_call_1 B1_Sub_71F2
	rest 6
	snd_vol_5
	note C_4, 2
	snd_vol_10
	note F_4, 14
	snd_vol_5
	note C_4, 2
	snd_vol_10
	note F_4, 14
	snd_vol_5
	note C_4, 2
	snd_vol_10
	note F_4, 6
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_vol_10
	note E_4, 4
	snd_vol_5
	note A_3, 2
	snd_vol_10
	note F_4, 14
	snd_ret

B1_Sub_71B8:
	rest 8
	snd_call_1 B1_Sub_7217
	rest 6
	snd_call_1 B1_Sub_71F2
	rest 6
	snd_call_1 B1_Sub_7217
	rest 6
	snd_call_1 B1_Sub_71CD
	snd_ret

B1_Sub_71CD:
	snd_vol_5
	note E_4, 2
	snd_vol_8
	note G_4, 14
	snd_vol_5
	note E_4, 2
	snd_vol_8
	note G_4, 14
	snd_vol_5
	note E_4, 2
	snd_vol_8
	note G_4, 6
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_vol_10
	note E_4, 3
	snd_vol_6
	note C_4, 3
	snd_ret

B1_Sub_71F2:
	snd_vol_5
	note D_4, 2
	snd_vol_8
	note F_4, 14
	snd_vol_5
	note D_4, 2
	snd_vol_8
	note F_4, 14
	snd_vol_5
	note D_4, 2
	snd_vol_8
	note F_4, 6
	snd_vol_10
	note D_4, 3
	snd_vol_6
	note A#3, 3
	snd_vol_10
	note D_4, 3
	snd_vol_6
	note A#3, 3
	snd_vol_10
	note D_4, 3
	snd_vol_6
	note A#3, 3
	snd_ret

B1_Sub_7217:
	snd_vol_5
	note C_4, 2
	snd_vol_8
	note F_4, 14
	snd_vol_5
	note C_4, 2
	snd_vol_8
	note F_4, 14
	snd_vol_5
	note C_4, 2
	snd_vol_8
	note F_4, 6
	snd_vol_10
	note C_4, 3
	snd_vol_6
	note A_3, 3
	snd_vol_10
	note C_4, 3
	snd_vol_6
	note A_3, 3
	snd_vol_10
	note C_4, 3
	snd_vol_6
	note A_3, 3
	snd_ret

B1_Sub_723C:
	snd_vol_5
	note C_4, 2
	snd_vol_8
	note E_4, 14
	snd_vol_5
	note C_4, 2
	snd_vol_8
	note E_4, 14
	snd_vol_5
	note C_4, 2
	snd_vol_8
	note E_4, 6
	snd_vol_10
	note C_4, 3
	snd_vol_6
	note A_3, 3
	snd_vol_10
	note C_4, 3
	snd_vol_6
	note A_3, 3
	snd_vol_10
	note C_4, 3
	snd_vol_6
	note A_3, 3
	snd_ret

Song17_Ch3:
	snd_transpose_0
	snd_duty_env_len $A8, $40, $40
	snd_wave $30
	note C_3, 8
	snd_length_2
	snd_vol_6
	note B_2
	note A#2
	note A_2
	note G#2
	note G_2
	note F#2
	snd_length_off
	snd_vol_4
	snd_call_1 B1_Sub_72D5

B1_Loop_7277:
	note F_2, 24
	note F_2, 8
	note A_2, 16
	note F_2, 16
	note A#2, 24
	note A#2, 8
	note D_3, 16
	note A#2, 16
	note G_2, 24
	note G_2, 8
	note A#2, 16
	note G_2, 16
	note C_3, 24
	note C_3, 8
	note E_3, 16
	note C_3, 16
	note A_2, 24
	note A_2, 8
	note C_3, 16
	note A_2, 16
	note A#2, 24
	note A#2, 8
	note D_3, 16
	note A#2, 16
	note F_2, 24
	note F_2, 8
	note C_3, 16
	note C_3, 16
	note F_2, 10
	rest 2
	note F_2, 3
	rest 1
	note F_3, 6
	rest 2
	note F_3, 6
	rest 2
	note F_3, 12
	rest 4
	note C_3, 6
	snd_vol_6
	note B_2, 2
	note A#2, 2
	note A_2, 2
	note G#2, 2
	note G_2, 1
	note F#2, 1
	snd_vol_4
	snd_jump_back B1_Loop_7277

B1_Sub_72D5:
	note F_2, 24
	note F_2, 8
	note A_2, 16
	note F_2, 16
	note A#2, 24
	note A#2, 8
	note D_3, 16
	note A#2, 16
	note F_2, 24
	note F_2, 8
	note A_2, 16
	note F_2, 8
	note A_2, 4
	note B_2, 4
	note C_3, 8
	note C_3, 8
	note A#2, 8
	note A#2, 8
	note A_2, 8
	note A_2, 8
	note G_2, 16
	snd_ret

Song17_Ch4:
	rest 20

B1_Loop_7302:
	snd_env $52
	note NOISE_5, 16
	snd_env $91
	note NOISE_14, 8
	snd_env $52
	note NOISE_5, 8
	note NOISE_5, 8
	snd_env $91
	note NOISE_14, 16
	note NOISE_14, 8
	snd_env $52
	note NOISE_5, 16
	snd_env $91
	note NOISE_14, 8
	snd_env $52
	note NOISE_5, 8
	note NOISE_5, 8
	snd_env $91
	note NOISE_14, 8
	note NOISE_14, 16
	snd_jump_back B1_Loop_7302

Song16_Ch1:
	rest 192
	rest 192

B1_Loop_7330:
	snd_duty12_env $81
	snd_vol_7
	note A#3, 13
	snd_vol_4
	note A#3, 11
	snd_vol_7
	note A#3, 13
	snd_vol_4
	note A#3, 11
	snd_vol_7
	note A#3, 13
	snd_vol_4
	note A#3, 11
	snd_vol_7
	note A#3, 13
	snd_vol_4
	note A#3, 11
	snd_duty50_env $84
	snd_call_1 B1_Sub_74D5
	snd_call_1 B1_Sub_746A
	snd_call_1 B1_Sub_741E
	rest 8
	snd_duty25_env $51
	snd_transpose_add $0C
	snd_call_1 B1_Sub_737A
	snd_call_1 B1_Sub_7378
	snd_vibrato_off
	snd_transpose_0
	rest 192
	snd_duty12_env $A6
	snd_call_1 B1_Sub_7683
	snd_duty25_env $86
	snd_call_1 B1_Sub_7600
	snd_call_1 B1_Sub_75E7
	rest 24
	rest 96
	snd_jump_back B1_Loop_7330

B1_Sub_7378:
	rest 8

B1_Sub_737A:
	note G#4, 8
	note G_4, 8
	snd_vol_4
	note G_4, 8
	snd_vol_5
	note G_4, 8
	snd_vol_7
	note F#4, 8
	snd_vol_4
	note F#4, 8
	snd_vol_5
	note F#4, 8
	snd_vol_7
	note F_4, 8
	note D#4, 4
	snd_vol_4
	note D#4, 4
	snd_vol_7
	note E_4, 4
	snd_vol_4
	note E_4, 4
	snd_vol_7
	note F#4, 4
	snd_vol_4
	note F#4, 4
	snd_vol_7
	snd_ret

B1_Sub_73A3:
	snd_call_1 B1_Sub_73EE
	snd_call_1 B1_Sub_73FB
	snd_transpose_add $0C
	snd_call_1 B1_Sub_73EE
	snd_call_1 B1_Sub_7408
	snd_transpose_add $F4
	snd_call_1 B1_Sub_73B9
	snd_transpose_add $0C
	snd_ret

B1_Sub_73B9:
	rest 8
	note F_3, 8
	note A_3, 8
	note C_4, 8
	note A_3, 8
	note F_3, 8
	note A_3, 8
	note C_4, 8
	note A_3, 8
	note C#4, 8
	note C_4, 8
	note A_3, 8
	snd_ret

B1_Sub_73D2:
	snd_transpose_add $F4
	snd_call_3 B1_Sub_7561
	snd_call_1 B1_Sub_756E
	snd_transpose_add $0C
	snd_call_1 B1_Sub_7561
	snd_call_1 B1_Sub_752D
	snd_call_1 B1_Sub_7561
	snd_call_1 B1_Sub_7520
	snd_transpose_add $F4
	snd_call_1 B1_Sub_7507
	snd_ret

B1_Sub_73EE:
	rest 8
	note F_3, 8
	note A_3, 8
	note A#3, 8
	note A_3, 8
	note F_3, 8
	snd_ret

B1_Sub_73FB:
	rest 8
	note A_3, 8
	note A#3, 8
	note C_4, 8
	note A#3, 8
	note A_3, 8
	snd_ret

B1_Sub_7408:
	note A_3, 8
	note A#3, 8
	note C_4, 8
	note D#4, 8
	note C_4, 8
	note A#3, 8
	snd_ret

B1_Orphan_7415:
	note E_4, 24
	note E_4, 24
	note D#4, 24
	note D#4, 24
	snd_ret

B1_Sub_741E:
	note A_2, 8
	note C_3, 8
	note D_3, 8
	note D#3, 8
	note D_3, 8
	note C_3, 8
	snd_duty50_env $83
	note G_3, 16
	snd_duty12_env $81
	snd_vol_5
	note C_5, 4
	snd_vol_3
	note C_5, 4
	snd_vol_5
	note C_5, 4
	snd_vol_3
	note C_5, 4
	snd_vol_5
	note C_5, 4
	snd_vol_3
	note C_5, 12
	snd_duty50_env $84
	note A_3, 8
	note C_4, 8
	note D_4, 8
	note D#4, 8
	note D_4, 8
	note C_4, 8
	snd_duty50_env $83
	note G_4, 16
	snd_duty12_env $81
	snd_vol_5
	note C_5, 4
	snd_vol_3
	note C_5, 4
	snd_vol_5
	note C_5, 4
	snd_vol_3
	note C_5, 4
	snd_vol_5
	note C_5, 4
	rest 12
	snd_duty50_env $84
	snd_ret

B1_Sub_746A:
	snd_transpose_add $0C
	note C_4, 96
	snd_transpose_0
	snd_call_1 B1_Sub_74B1
	snd_call_1 B1_Sub_7493
	snd_vol_4
	note G#3, 8
	snd_vol_7
	snd_duty50_env $84
	note D#4, 8
	note D_4, 8
	note C_4, 8
	note D#4, 8
	note D_4, 8
	note C_4, 8
	snd_duty12_env $81
	snd_call_1 B1_Sub_74A1
	snd_vol_4
	note G#3, 8
	snd_vol_7
	snd_duty50_env $84
	snd_ret

B1_Sub_7493:
	note G#2, 8
	note G#2, 4
	note G#2, 4
	note G#2, 8
	note G#2, 8
	note G#2, 8
	note G#2, 8

B1_Sub_74A1:
	snd_vol_7
	note G#3, 8
	snd_vol_4
	note G#3, 8
	snd_vol_7
	note G#3, 8
	snd_vol_4
	note G#3, 8
	snd_vol_7
	note G#3, 8
	snd_ret

B1_Sub_74B1:
	snd_duty12_env $81
	note F#4, 8
	note F#4, 4
	note F#4, 4
	note F#4, 8
	note F#4, 8
	note F#4, 8
	note F#4, 8
	snd_vol_10
	note G_4, 8
	snd_vol_5
	note G_4, 8
	snd_vol_10
	note G#4, 8
	snd_vol_5
	note G#4, 8
	snd_vol_10
	note A_4, 8
	snd_vol_5
	note A_4, 8
	snd_vol_10
	snd_ret

B1_Sub_74D5:
	snd_transpose_add $F4
	snd_call_1 B1_Sub_7561
	snd_call_1 B1_Sub_756E
	snd_transpose_add $0C
	snd_call_1 B1_Sub_7547
	snd_call_1 B1_Sub_7554
	snd_transpose_add $F7
	snd_call_1 B1_Sub_7561
	snd_call_1 B1_Sub_756E
	snd_call_1 B1_Sub_7561
	snd_transpose $F4
	snd_call_1 B1_Sub_757B
	snd_transpose_add $03
	snd_call_1 B1_Sub_7561
	snd_call_1 B1_Sub_756E
	snd_transpose_add $0C
	snd_call_1 B1_Sub_7547
	snd_call_1 B1_Sub_753A
	snd_length_off
	snd_ret

B1_Sub_7507:
	note A_4, 8
	note A#4, 8
	note A_4, 8
	note F_4, 8
	note A_4, 8
	note F_4, 8
	note D#4, 8
	note F_4, 8
	note D#4, 8
	note C_4, 8
	note A#3, 8
	note A_3, 8
	snd_ret

B1_Sub_7520:
	note F#3, 8
	note C#4, 8
	note C_4, 8
	note F_3, 8
	note C_4, 8
	note A#3, 8
	snd_ret

B1_Sub_752D:
	note F_3, 8
	note D#4, 8
	note F_4, 8
	note F#4, 8
	note F_4, 8
	note C#4, 8
	snd_ret

B1_Sub_753A:
	note A_3, 8
	note D#4, 8
	note F_4, 8
	note F#4, 8
	note F_4, 8
	note D#4, 8
	snd_ret

B1_Sub_7547:
	rest 8
	note A#3, 8
	note C_4, 8
	note C#4, 8
	note C_4, 8
	note A#3, 8
	snd_ret

B1_Sub_7554:
	rest 8
	note D#4, 8
	note F_4, 8
	note F#4, 8
	note F_4, 8
	note C#4, 8
	snd_ret

B1_Sub_7561:
	rest 8
	note A#3, 8
	note C_4, 8
	note C#4, 8
	note C_4, 8
	note A#3, 8
	snd_ret

B1_Sub_756E:
	rest 8
	note D#4, 8
	note F_4, 8
	note F#4, 8
	note F_4, 8
	note C#4, 8
	snd_ret

B1_Sub_757B:
	note G_3, 8
	note D#4, 8
	note C#4, 8
	note F#3, 8
	note C#4, 8
	note C_4, 8
	snd_ret

Song16_Ch2:
	snd_duty12_env $81
	rest 192
	rest 192

B1_Loop_758E:
	snd_duty12_env $81
	snd_call_3 B1_Sub_7742
	rest 192
	snd_transpose_add $03
	snd_call_2 B1_Sub_7742
	snd_transpose_add $FD
	snd_vol_10
	note D#4, 12
	snd_vol_4
	note D#4, 12
	snd_duty50_env $88
	snd_vol_7
	rest 48
	snd_vol_3
	rest 24
	snd_duty12_env $81
	snd_call_1 B1_Sub_7661
	snd_call_1 B1_Sub_7724
	snd_vol_4
	note D#4, 8
	snd_call_1 B1_Sub_7724
	snd_vol_4
	note D#4, 8
	snd_call_1 B1_Sub_7702
	snd_vol_4
	note F#5, 12
	snd_call_1 B1_Sub_7702
	rest 4
	rest 8
	snd_call_2 B1_Sub_76D6
	snd_duty50_env $54
	rest 96
	snd_transpose_0
	snd_vol_5
	snd_call_1 B1_Sub_73D2
	snd_call_1 B1_Sub_73A3
	snd_call_1 B1_Sub_73D2
	snd_call_1 B1_Sub_73A3
	snd_duty50_env $77
	note F_3, 192
	note F_3, 96
	note A#2, 192
	snd_jump_back B1_Loop_758E

B1_Sub_75E7:
	note C_5, 8
	note C#5, 8
	note D#5, 8
	note E_5, 16
	note F_5, 8
	note E_5, 16
	note F_5, 8
	note E_5, 16
	note D#5, 8
	note C#5, 16
	note C_5, 8
	note A#4, 72
	snd_ret

B1_Sub_7600:
	rest 24
	note A#3, 16
	note C_4, 8
	note C#4, 16
	note F_4, 40
	rest 16
	note A#3, 16
	note C_4, 8
	note C#4, 48
	rest 24
	note A#3, 16
	note C_4, 8
	note C#4, 16
	note F_4, 8
	note D#4, 16
	note C#4, 8
	note D#4, 80
	rest 16
	rest 24
	note A_3, 16
	note A#3, 8
	note C_4, 16
	note D#4, 24
	note G#3, 8
	note A_3, 16
	note A#3, 8
	note C_4, 16
	note D#4, 32
	rest 16
	note C_4, 8
	note E_4, 16
	note F_4, 8
	note D#4, 16
	note F_4, 8
	note F#4, 16
	note F_4, 8
	note D#4, 16
	note C_4, 8
	note C#4, 84
	note C_4, 12
	note F_3, 12
	note A#3, 12
	note C_4, 12
	note C#4, 12
	note C_4, 6
	note C#4, 6
	note F_4, 6
	note A#4, 6
	snd_ret

B1_Sub_7661:
	note B_4, 8
	note B_4, 4
	note B_4, 4
	note B_4, 8
	note B_4, 8
	note B_4, 8
	note B_4, 8
	snd_vol_7
	note C_5, 8
	snd_vol_4
	note C_5, 8
	snd_vol_7
	note C_5, 8
	snd_vol_4
	note C_5, 8
	snd_vol_7
	note C_5, 8
	snd_vol_4
	note C_5, 8
	snd_vol_7
	snd_ret

B1_Sub_7683:
	rest 24
	note A#3, 16
	note C_4, 8
	note C#4, 16
	note F_4, 32
	rest 24
	note A#3, 16
	note C_4, 8
	note C#4, 32
	rest 16
	rest 24
	note A#3, 16
	note C_4, 8
	note C#4, 16
	note F_4, 8
	note D#4, 16
	note C#4, 8
	note D#4, 48
	rest 48
	rest 24
	note A_3, 16
	note A#3, 8
	note C_4, 16
	note D#4, 24
	note G#3, 8
	note A_3, 16
	note A#3, 8
	note C_4, 16
	note D#4, 32
	rest 16
	note C_4, 8
	note E_4, 16
	note F_4, 8
	note E_4, 16
	note F_4, 8
	note E_4, 16
	note D#4, 8
	note C#4, 16
	note C_4, 8
	note C#4, 48
	rest 48
	snd_ret

B1_Sub_76D6:
	rest 8
	note G#4, 8
	note G_4, 8
	snd_vol_5
	note G_4, 8
	snd_vol_7
	note G_4, 8
	snd_vol_10
	note F#4, 8
	snd_vol_5
	note F#4, 8
	snd_vol_7
	note F#4, 8
	snd_vol_10
	note F_4, 8
	snd_vol_10
	note D#4, 4
	snd_vol_5
	note D#4, 4
	snd_vol_10
	note E_4, 4
	snd_vol_5
	note E_4, 4
	snd_vol_10
	note F#4, 4
	snd_vol_5
	note F#4, 4
	snd_vol_10
	snd_ret

B1_Sub_7702:
	snd_vol_10
	note E_4, 12
	snd_vol_4
	note E_4, 12
	snd_vol_10
	note D#4, 12
	snd_vol_4
	note D#4, 12
	snd_vol_10
	note E_4, 8
	snd_vol_4
	note E_4, 8
	snd_vol_10
	note E_5, 4
	snd_vol_4
	note E_5, 4
	snd_vol_10
	note F_5, 4
	snd_vol_4
	note F_5, 4
	snd_vol_10
	note F#5, 4
	snd_ret

B1_Sub_7724:
	note C_3, 8
	note C_3, 4
	note C_3, 4
	note C_3, 8
	note C_3, 8
	note C_3, 8
	note C_3, 8
	snd_vol_10
	note C_4, 8
	snd_vol_4
	note C_4, 8
	snd_vol_10
	note D_4, 8
	snd_vol_4
	note D_4, 8
	snd_vol_10
	note D#4, 8
	snd_ret

B1_Sub_7742:
	snd_vol_10
	note C#4, 13
	snd_vol_4
	note C#4, 11
	snd_vol_10
	note C_4, 13
	snd_vol_4
	note C_4, 11
	snd_vol_10
	note C#4, 13
	snd_vol_4
	note C#4, 11
	snd_vol_10
	note D#4, 13
	snd_vol_4
	note D#4, 11
	snd_vol_10
	snd_ret

Song16_Ch3:
	snd_transpose_0
	snd_duty_env_len $E8, $40, $40
	snd_call_4 B1_Sub_7936

B1_Loop_7764:
	snd_call_3 B1_Sub_7936
	snd_call_4 B1_Sub_78FB
	snd_call_2 B1_Sub_78C0
	snd_call_2 B1_Sub_7885
	snd_call_2 B1_Sub_784A
	snd_call_2 B1_Sub_780F
	snd_call_3 B1_Sub_7936
	snd_call_2 B1_Sub_7936
	snd_call_1 B1_Sub_77D4
	snd_call_3 B1_Sub_77D4
	snd_call_1 B1_Sub_7936
	snd_call_3 B1_Sub_7936
	snd_call_1 B1_Sub_77D4
	snd_call_3 B1_Sub_77D4
	snd_call_2 B1_Sub_7799
	snd_call_1 B1_Sub_77D4
	snd_call_2 B1_Sub_7936
	snd_jump_back B1_Loop_7764

B1_Sub_7799:
	snd_call_1 B1_Sub_7971
	note F#2, 8
	snd_call_1 B1_Sub_7975
	note F#2, 8
	snd_call_1 B1_Sub_7979
	note F#2, 4
	snd_call_1 B1_Sub_7975
	note F#2, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note F#2
	snd_call_1 B1_Sub_7979
	note F#2
	snd_call_1 B1_Sub_7975
	note F#2
	snd_call_1 B1_Sub_7971
	note F#2
	snd_call_1 B1_Sub_7975
	note F#2
	snd_call_1 B1_Sub_7971
	note F#2
	snd_call_1 B1_Sub_7971
	note F#2
	snd_call_1 B1_Sub_7975
	note F#2
	snd_call_1 B1_Sub_7979
	note F#2
	snd_length_off
	snd_ret

B1_Sub_77D4:
	snd_call_1 B1_Sub_7971
	note F_2, 8
	snd_call_1 B1_Sub_7975
	note F_2, 8
	snd_call_1 B1_Sub_7979
	note F_2, 4
	snd_call_1 B1_Sub_7975
	note F_2, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note F_2
	snd_call_1 B1_Sub_7979
	note F_2
	snd_call_1 B1_Sub_7975
	note F_2
	snd_call_1 B1_Sub_7971
	note F_2
	snd_call_1 B1_Sub_7975
	note F_2
	snd_call_1 B1_Sub_7971
	note F_2
	snd_call_1 B1_Sub_7971
	note F_2
	snd_call_1 B1_Sub_7975
	note F_2
	snd_call_1 B1_Sub_7979
	note F_2
	snd_length_off
	snd_ret

B1_Sub_780F:
	snd_call_1 B1_Sub_7971
	note A#2, 8
	snd_call_1 B1_Sub_7975
	note A#2, 8
	snd_call_1 B1_Sub_7979
	note A#2, 4
	snd_call_1 B1_Sub_7975
	note A#2, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note A_2
	snd_call_1 B1_Sub_7979
	note A_2
	snd_call_1 B1_Sub_7975
	note A_2
	snd_call_1 B1_Sub_7971
	note G#2
	snd_call_1 B1_Sub_7975
	note G#2
	snd_call_1 B1_Sub_7971
	note G#2
	snd_call_1 B1_Sub_7971
	note G_2
	snd_call_1 B1_Sub_7975
	note G_2
	snd_call_1 B1_Sub_7979
	note G_2
	snd_length_off
	snd_ret

B1_Sub_784A:
	snd_call_1 B1_Sub_7971
	note A_2, 8
	snd_call_1 B1_Sub_7975
	note A_2, 8
	snd_call_1 B1_Sub_7979
	note A_2, 4
	snd_call_1 B1_Sub_7975
	note A_2, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note A_2
	snd_call_1 B1_Sub_7979
	note A_2
	snd_call_1 B1_Sub_7975
	note A_2
	snd_call_1 B1_Sub_7971
	note A_2
	snd_call_1 B1_Sub_7975
	note A_2
	snd_call_1 B1_Sub_7971
	note A_2
	snd_call_1 B1_Sub_7971
	note A_2
	snd_call_1 B1_Sub_7975
	note A_2
	snd_call_1 B1_Sub_7979
	note A_2
	snd_length_off
	snd_ret

B1_Sub_7885:
	snd_call_1 B1_Sub_7971
	note G#2, 8
	snd_call_1 B1_Sub_7975
	note G#2, 8
	snd_call_1 B1_Sub_7979
	note G#2, 4
	snd_call_1 B1_Sub_7975
	note G#2, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note G#2
	snd_call_1 B1_Sub_7979
	note G#2
	snd_call_1 B1_Sub_7975
	note G#2
	snd_call_1 B1_Sub_7971
	note G#2
	snd_call_1 B1_Sub_7975
	note G#2
	snd_call_1 B1_Sub_7971
	note G#2
	snd_call_1 B1_Sub_7971
	note G#2
	snd_call_1 B1_Sub_7975
	note G#2
	snd_call_1 B1_Sub_7979
	note G#2
	snd_length_off
	snd_ret

B1_Sub_78C0:
	snd_call_1 B1_Sub_7971
	note C_3, 8
	snd_call_1 B1_Sub_7975
	note C_3, 8
	snd_call_1 B1_Sub_7979
	note C_3, 4
	snd_call_1 B1_Sub_7975
	note C_3, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note C_3
	snd_call_1 B1_Sub_7979
	note C_3
	snd_call_1 B1_Sub_7975
	note C_3
	snd_call_1 B1_Sub_7971
	note C_3
	snd_call_1 B1_Sub_7975
	note C_3
	snd_call_1 B1_Sub_7971
	note C_3
	snd_call_1 B1_Sub_7971
	note C_3
	snd_call_1 B1_Sub_7975
	note C_3
	snd_call_1 B1_Sub_7979
	note C_3
	snd_length_off
	snd_ret

B1_Sub_78FB:
	snd_call_1 B1_Sub_7971
	note C#3, 8
	snd_call_1 B1_Sub_7975
	note C#3, 8
	snd_call_1 B1_Sub_7979
	note C#3, 4
	snd_call_1 B1_Sub_7975
	note C#3, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note C#3
	snd_call_1 B1_Sub_7979
	note C#3
	snd_call_1 B1_Sub_7975
	note C#3
	snd_call_1 B1_Sub_7971
	note C#3
	snd_call_1 B1_Sub_7975
	note C#3
	snd_call_1 B1_Sub_7971
	note C#3
	snd_call_1 B1_Sub_7971
	note C#3
	snd_call_1 B1_Sub_7975
	note C#3
	snd_call_1 B1_Sub_7979
	note C#3
	snd_length_off
	snd_ret

B1_Sub_7936:
	snd_call_1 B1_Sub_7971
	note A#2, 8
	snd_call_1 B1_Sub_7975
	note A#2, 8
	snd_call_1 B1_Sub_7979
	note A#2, 4
	snd_call_1 B1_Sub_7975
	note A#2, 4
	snd_length_8
	snd_call_1 B1_Sub_7971
	note A#2
	snd_call_1 B1_Sub_7979
	note A#2
	snd_call_1 B1_Sub_7975
	note A#2
	snd_call_1 B1_Sub_7971
	note A#2
	snd_call_1 B1_Sub_7975
	note A#2
	snd_call_1 B1_Sub_7971
	note A#2
	snd_call_1 B1_Sub_7971
	note A#2
	snd_call_1 B1_Sub_7975
	note A#2
	snd_call_1 B1_Sub_7979
	note A#2
	snd_length_off
	snd_ret

B1_Sub_7971:
	snd_vol_3
	snd_wave $60
	snd_ret

B1_Sub_7975:
	snd_vol_6
	snd_wave $20
	snd_ret

B1_Sub_7979:
	snd_vol_5
	snd_wave $60
	snd_ret

Song16_Ch4:
	snd_call_8 B1_Sub_7A84

B1_Loop_7980:
	snd_call 14, B1_Sub_7A93
	snd_call_1 B1_Sub_7A84
	snd_env $63
	note NOISE_14, 8
	snd_env $35
	note NOISE_14, 8
	snd_env $26
	note NOISE_14, 32
	snd_env $42
	rest 8
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	snd_env $23
	note NOISE_5, 8
	snd_env $42
	note NOISE_5, 8
	snd_env $23
	note NOISE_5, 8
	snd_env $42
	note NOISE_5, 8
	snd_env $23
	note NOISE_5, 8
	snd_env $42
	snd_call_2 B1_Sub_7A6C
	snd_call_1 B1_Sub_7A9F
	rest 40
	snd_env $52
	note NOISE_5, 16
	snd_env $62
	note NOISE_5, 16
	snd_call_1 B1_Sub_7A9F
	rest 40
	snd_env $52
	note NOISE_5, 16
	snd_env $62
	note NOISE_5, 16
	rest 192
	snd_call 19, B1_Sub_7A84
	snd_env $83
	note NOISE_14, 8
	snd_env $45
	note NOISE_14, 8
	snd_env $52
	note NOISE_5, 16
	snd_env $62
	note NOISE_5, 16
	snd_call_6 B1_Sub_7A93
	snd_env $42
	rest 8
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	snd_env $23
	note NOISE_5, 8
	snd_env $42
	note NOISE_5, 8
	snd_env $23
	note NOISE_5, 8
	snd_env $42
	note NOISE_5, 8
	snd_env $23
	note NOISE_5, 8
	snd_env $42
	snd_call_1 B1_Sub_7A9F
	rest 40
	snd_env $52
	note NOISE_5, 16
	snd_env $62
	note NOISE_5, 16
	snd_call_1 B1_Sub_7A9F
	rest 40
	snd_env $52
	note NOISE_5, 16
	snd_env $62
	note NOISE_5, 16
	rest 96
	snd_call_4 B1_Sub_7A84
	snd_env $83
	note NOISE_14, 8
	snd_env $45
	note NOISE_14, 8
	snd_env $36
	note NOISE_14, 80
	rest 192
	snd_jump_back B1_Loop_7980

B1_Orphan_7A48:
	rest 48
	snd_ret

B1_Orphan_7A4B:
	rest 96
	snd_ret

B1_Orphan_7A4E:
	note NOISE_5, 8
	note NOISE_5, 8
	snd_ret

B1_Orphan_7A53:
	rest 96
	snd_ret

B1_Sub_7A56:
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	note NOISE_5
	snd_ret

B1_Orphan_7A5C:
	note NOISE_5, 8
	note NOISE_5, 1
	note NOISE_5, 3
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 4
	snd_ret

B1_Orphan_7A69:
	rest 96
	snd_ret

B1_Sub_7A6C:
	snd_env $42
	rest 8
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	snd_length_8
	snd_call_1 B1_Sub_7A56
	snd_length_off
	snd_ret

B1_Sub_7A84:
	snd_env $83
	note NOISE_14, 8
	snd_env $45
	note NOISE_14, 8
	snd_env $36
	note NOISE_14, 8
	rest 24
	snd_ret

B1_Sub_7A93:
	snd_env $83
	note NOISE_14, 8
	snd_env $45
	note NOISE_14, 8
	snd_env $36
	note NOISE_14, 8

B1_Sub_7A9F:
	snd_env $63
	note NOISE_5, 8
	snd_env $45
	note NOISE_5, 8
	snd_env $36
	note NOISE_5, 8
	snd_ret

Song15_Ch1:
	snd_duty50_env $81
	note E_4, 3
	note F#4, 3
	note G#4, 2
	snd_duty50_env $82
	note A_4, 13
	snd_duty25_env $72
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 8
	note E_4, 3
	note E_4, 8
	rest 32
	rest 34

B1_Loop_7AD6:
	snd_duty50_env $86
	snd_vibrato_delay $01, $02, $03, $08
	note A_4, 24
	note B_4, 3
	snd_duty50_env $83
	note C_5, 5
	snd_duty50_env $86
	note A_4, 24
	note B_4, 3
	snd_duty50_env $82
	note C_5, 5
	snd_duty50_env $83
	note A_4, 8
	note G_4, 8
	note E_4, 5
	note D_4, 8
	note E_4, 3
	snd_duty25_env $72
	note G_4, 13
	note G_4, 11
	note F#4, 8
	snd_duty50_env $72
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note D_4, 8
	snd_duty12_env $62
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note D_4, 8
	snd_duty25_env $A2
	snd_vibrato_delay $01, $02, $05, $08
	note E_3, 5
	note A_3, 3
	note B_3, 5
	snd_duty25_env $A6
	note C#4, 24
	note B_3, 8
	note A_3, 3
	snd_duty25_env $A2
	note B_3, 5
	note C#4, 8
	note A_3, 16
	snd_duty25_env $72
	note A_4, 11
	note B_4, 8
	note C_5, 13
	note C_5, 11
	note B_4, 8
	snd_duty25_env $A2
	note E_3, 5
	note A_3, 3
	note B_3, 5
	snd_duty25_env $A6
	note C#4, 24
	note B_3, 8
	note A_3, 3
	snd_duty25_env $A2
	note B_3, 5
	note C#4, 8
	note A_3, 3
	note G_4, 8
	note F#4, 8
	note E_4, 5
	note D_4, 8
	note C_4, 3
	snd_duty12_env $83
	note G_4, 8
	note F#4, 8
	note E_4, 5
	note D_4, 8
	note C_4, 3
	snd_duty25_env $A2
	note E_4, 8
	note D_4, 8
	note C_4, 5
	note B_3, 8
	note A_3, 3
	snd_duty12_env $83
	note E_4, 8
	note D_4, 8
	note C_4, 5
	note B_3, 8
	snd_duty12_env $83
	note A_3, 3
	snd_vibrato_off
	snd_duty25_env $72
	note G_4, 13
	note G_4, 11
	note A_4, 8
	note G_4, 13
	note G_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note D_4, 8
	snd_duty12_env $62
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note E_4, 8
	note F#4, 5
	note D_4, 8
	note D_4, 8
	note D_4, 3
	note D_4, 8
	note C#4, 8
	snd_duty25_env $62
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 8
	note D_4, 5
	note B_3, 8
	note B_3, 8
	note B_3, 3
	note B_3, 8
	note C#4, 8
	snd_transpose_add $0C
	snd_duty12_env $62
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note E_4, 4
	note E_4, 8
	note F#4, 5
	note D_4, 8
	note D_4, 8
	note D_4, 3
	note D_4, 8
	note C#4, 8
	snd_transpose_add $F4
	snd_duty25_env $82
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 8
	note D_4, 5
	note B_3, 8
	note B_3, 8
	note B_3, 3
	note B_3, 8
	note A_3, 8
	snd_duty25_env $72
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note E_4, 13
	note E_4, 8
	note E_4, 3
	note E_4, 8
	snd_jump B1_Loop_7AD6

Song15_Ch2:
	rest 8
	snd_duty25_env $72
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note G#3, 8
	note A_3, 3
	note B_3, 8
	rest 32
	rest 34

B1_Loop_7C50:
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note G_4, 8
	note F#4, 5
	note C#4, 3
	note E_4, 5
	note D_4, 11
	note G_4, 13
	note G_4, 11
	note A_4, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	snd_duty25_env $52
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	snd_duty25_env $72
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note G_4, 8
	note F#4, 5
	note C#4, 3
	note E_4, 5
	note D_4, 11
	note F#4, 13
	note F#4, 11
	note D_4, 8
	note F#4, 13
	note F#4, 11
	note D_4, 8
	note E_4, 13
	note E_4, 11
	note F#4, 8
	note G_4, 8
	note F#4, 5
	note C#4, 3
	note E_4, 5
	note D_4, 11
	note A_4, 13
	note A_4, 11
	note B_4, 8
	note C_5, 13
	note C_5, 11
	note B_4, 8
	note A_4, 13
	note A_4, 11
	note B_4, 8
	note A_4, 13
	note G_4, 3
	note G_3, 5
	note A_3, 3
	note F#4, 8
	snd_duty25_env $72
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	snd_duty12_env $62
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 8
	note C#4, 5
	note C#4, 8
	note C#4, 8
	note C#4, 3
	note C#4, 8
	note A_3, 8
	snd_duty25_env $42
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 8
	note A_3, 5
	note A_3, 8
	note A_3, 8
	note A_3, 3
	note A_3, 8
	note A_3, 8
	snd_transpose_add $0C
	snd_duty12_env $62
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 4
	note C#4, 8
	note C#4, 5
	note C#4, 8
	note C#4, 8
	note C#4, 3
	note C#4, 8
	note A_3, 8
	snd_transpose_add $F4
	snd_duty25_env $42
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 8
	note A_3, 5
	note A_3, 8
	note A_3, 8
	note A_3, 3
	note A_3, 8
	note E_3, 8
	snd_duty25_env $72
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note C#4, 11
	note A_3, 8
	note C#4, 13
	note G#3, 8
	note A_3, 3
	snd_duty50_env $81
	note E_4, 3
	note F#4, 3
	note G#4, 2
	snd_duty25_env $72
	snd_jump B1_Loop_7C50

Song15_Ch3:
	snd_duty_env_len $C8, $40, $40
	snd_wave $30
	snd_transpose_0
	snd_vol_4
	rest 8
	snd_call_1 B1_Sub_7E16
	rest 32
	rest 34

B1_Loop_7D86:
	snd_call_2 B1_Sub_7E16
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 16
	note E_2, 16
	note D_3, 16
	note A_2, 8
	snd_vol_6
	note F#4, 8
	snd_vol_4
	note D_3, 13
	note A_2, 8
	note B_2, 3
	note C#3, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 16
	note E_2, 16
	note D_3, 16
	note A_2, 8
	snd_vol_6
	note F#4, 8
	snd_vol_4
	note D_3, 13
	note A_2, 8
	note B_2, 3
	note C#3, 8
	note D_3, 16
	note A_2, 8
	snd_vol_6
	note F#4, 8
	snd_vol_4
	note D_3, 13
	note D_3, 8
	note C#3, 3
	note B_2, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_call_1 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_call_1 B1_Sub_7E16
	snd_jump_back B1_Loop_7D86

B1_Sub_7E16:
	snd_call_3 B1_Sub_7E23
	snd_vol_4
	note A_2, 13
	note E_2, 8
	note F#2, 3
	note G#2, 8
	snd_ret

B1_Sub_7E23:
	snd_vol_4
	note A_2, 16
	note E_2, 8
	snd_vol_6
	note C#4, 8
	snd_ret

B1_Orphan_7E2C:
	snd_vol_4
	note A_2, 16
	note E_2, 8
	snd_vol_6
	rest 8
	snd_ret

Song15_Ch4:
	snd_duty12_env $00
	snd_env $61
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 2
	snd_call_1 B1_Sub_7EB9
	snd_call_1 B1_Sub_7EF3
	snd_env $61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_env $62
	note NOISE_14, 8
	snd_env $21
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 3
	snd_env $64
	note NOISE_5, 8

B1_Loop_7E61:
	snd_call 5, B1_Sub_7EB9
	snd_call_1 B1_Sub_7EC9
	snd_call_1 B1_Sub_7EB9
	snd_call_1 B1_Sub_7EC9
	snd_call_1 B1_Sub_7EF3
	snd_env $61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_env $71
	note NOISE_14, 5
	snd_env $21
	note NOISE_2, 3
	snd_env $61
	note NOISE_5, 5
	snd_env $62
	note NOISE_5, 8
	snd_env $71
	note NOISE_14, 3
	snd_env $62
	note NOISE_5, 8
	snd_call_1 B1_Sub_7EC9
	snd_call_1 B1_Sub_7EF3
	snd_env $61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_env $71
	note NOISE_14, 5
	snd_env $21
	note NOISE_2, 3
	snd_env $61
	note NOISE_5, 5
	snd_env $62
	note NOISE_5, 8
	snd_env $71
	note NOISE_14, 3
	snd_env $61
	note NOISE_2, 3
	note NOISE_2, 3
	note NOISE_2, 2
	snd_jump_back B1_Loop_7E61

B1_Sub_7EB9:
	snd_call_1 B1_Sub_7EC9
	snd_call_1 B1_Sub_7EF3
	snd_env $61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_call_1 B1_Sub_7EDA
	snd_ret

B1_Sub_7EC9:
	snd_call_1 B1_Sub_7EF3
	snd_env $61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_call_1 B1_Sub_7EF3
	snd_env $62
	note NOISE_5, 8
	snd_ret

B1_Sub_7EDA:
	snd_env $71
	note NOISE_14, 5
	snd_env $21
	note NOISE_2, 3
	snd_env $61
	note NOISE_5, 5
	snd_env $62
	note NOISE_5, 8
	snd_env $71
	note NOISE_14, 3
	snd_env $62
	note NOISE_5, 8
	snd_ret

B1_Sub_7EF3:
	snd_env $71
	note NOISE_14, 5
	snd_env $21
	note NOISE_2, 3
	note NOISE_3, 5
	snd_env $71
	note NOISE_14, 3
	snd_env $21
	note NOISE_2, 5
	snd_env $71
	note NOISE_14, 3
	snd_ret

SECTION "DKC songs and SFX (bank 2)", ROMX[$4000], BANK[2]

Song14_Ch1:
	snd_duty50_env $92
	note C_4, 8
	note C_4, 8
	snd_env $94
	note A_4, 40
	snd_env $92
	note F_4, 8
	note G_4, 8
	note F_4, 8
	snd_env $94
	note D_4, 48
	snd_env $92
	note D_4, 8
	note D_4, 8
	snd_env $94
	note A#4, 40
	snd_env $92
	note G_4, 8
	note A_4, 8
	note G_4, 8
	snd_env $94
	note E_4, 48
	snd_env $92
	note E_4, 8
	note E_4, 8
	snd_env $94
	note C_5, 40
	snd_env $92
	note A_4, 8
	note A#4, 8
	note C_5, 8
	snd_env $94
	note D_5, 48
	snd_env $92
	note F_4, 8
	note G_4, 8
	snd_env $94
	note A_4, 40
	snd_env $92
	note E_4, 8
	note F_4, 8
	note G_4, 8

B2_Loop_4054:
	snd_duty25_env $91
	snd_call_1 B2_Sub_40FC
	note F_4, 8
	note G_4, 8
	snd_call_1 B2_Sub_40FC
	snd_duty50_env $92
	note D_4, 8
	note D_4, 8
	snd_env $96
	note A_4, 40
	snd_env $92
	note F_4, 8
	note G_4, 8
	note F_4, 8
	snd_env $96
	note D_4, 48
	snd_env $92
	note D_4, 8
	note D_4, 8
	snd_env $96
	note A#4, 40
	snd_env $92
	note G_4, 8
	note A_4, 8
	note G_4, 8
	snd_env $96
	note E_4, 48
	snd_env $92
	note E_4, 8
	note E_4, 8
	snd_env $96
	note C_5, 40
	snd_env $92
	note A_4, 8
	note A#4, 8
	note C_5, 8
	snd_env $96
	note D_5, 48
	snd_env $92
	note F_4, 8
	note G_4, 8
	snd_env $96
	note A_4, 40
	snd_env $92
	note E_4, 8
	note F_4, 8
	note G_4, 8
	snd_env $97
	note F_4, 64
	snd_duty25_env $91
	snd_call_1 B2_Sub_410C
	note F_4, 8
	note G_4, 8
	snd_call_1 B2_Sub_40FC
	note F_4, 8
	note G_4, 8
	snd_duty50_env $60
	snd_call_1 B2_Sub_40D7
	note A#4, 16
	snd_call_1 B2_Sub_40D7
	note A#4, 16
	snd_jump_back B2_Loop_4054
	snd_end	; never reached

B2_Sub_40D7:
	note A_4, 16
	note D_4, 8
	note A_4, 16
	note F_4, 8
	note G_4, 8
	note A_4, 8
	note G_4, 16
	note F_4, 8
	note D_4, 40
	note A#4, 16
	note G_4, 8
	note A#4, 16
	note G_4, 8
	note A_4, 8
	note A#4, 8
	note C_5, 16
	note A#4, 8
	note A_4, 24
	snd_ret

B2_Sub_40FC:
	rest 8
	note D_4, 8
	note F_4, 4
	note F_4, 4
	note D_4, 4
	note F_4, 8
	note F_4, 4
	note D_4, 24

B2_Sub_410C:
	rest 8
	note D_4, 8
	note F_4, 4
	note F_4, 4
	note D_4, 4
	note F_4, 8
	note F_4, 4
	note D_4, 8
	snd_ret

Song14_Ch2:
	snd_duty25_env $82
	rest 16
	note F_3, 8
	note F_3, 8
	note A_3, 8
	note F_3, 8
	snd_env $84
	note A_3, 32
	snd_env $82
	note D_3, 8
	note F_3, 8
	note G_3, 8
	note F_3, 8
	note G_3, 8
	note F_3, 8
	snd_env $84
	note G_3, 16
	snd_env $82
	note A#3, 8
	note G_3, 8
	note A#3, 8
	note G_3, 8
	snd_env $84
	note A#3, 32
	snd_env $82
	note E_3, 8
	note G_3, 8
	note A_3, 8
	note G_3, 8
	note A_3, 8
	note G_3, 8
	snd_env $84
	note C_4, 16
	snd_env $82
	note E_4, 8
	note C_4, 8
	note A_3, 8
	note C_4, 8
	note E_4, 8
	note C_4, 8
	note A_3, 8
	note C_4, 8
	note F_4, 8
	note D_4, 8
	note A#3, 8
	note D_4, 8
	note F_4, 8
	note D_4, 8
	note A#3, 8
	note D_4, 8
	note C_4, 8
	note A_3, 8
	note C_4, 4
	note A_3, 4
	note F_3, 4
	note A_3, 4
	snd_env $84
	note C_4, 32

B2_Loop_4191:
	snd_call_1 B2_Sub_423B
	snd_call_2 B2_Sub_4206
	rest 7
	snd_vibrato_delay $01, $01, $01, $01
	snd_duty50_env $54
	note A_4, 40
	snd_env $57
	note F_4, 8
	note G_4, 8
	note F_4, 8
	snd_env $54
	note D_4, 48
	snd_env $57
	note D_4, 8
	note D_4, 8
	snd_env $54
	note A#4, 40
	snd_env $57
	note G_4, 8
	note A_4, 8
	note G_4, 8
	snd_env $54
	note E_4, 48
	snd_env $57
	note E_4, 8
	note E_4, 8
	snd_env $54
	note C_5, 40
	snd_env $57
	note A_4, 8
	note A#4, 8
	note C_5, 8
	snd_env $54
	note D_5, 48
	snd_env $57
	note F_4, 8
	note G_4, 8
	snd_env $54
	note A_4, 40
	snd_env $57
	note E_4, 8
	note F_4, 8
	note G_4, 1
	snd_vibrato_off
	snd_call_4 B2_Sub_4206
	snd_duty50_env $30
	snd_vibrato_delay $02, $01, $02, $04
	rest 7
	snd_call_1 B2_Sub_40D7
	note A#4, 16
	snd_call_1 B2_Sub_40D7
	note A#4, 9
	snd_jump_back B2_Loop_4191
	snd_end	; never reached

B2_Sub_4206:
	snd_duty25_env $71
	note D_4, 4
	snd_duty12_env $71
	note D_4, 4
	snd_duty50_env $71
	note D_4, 4
	snd_duty25_env $71
	note D_5, 8
	snd_duty50_env $71
	note D_4, 8
	snd_duty25_env $71
	note D_4, 4
	snd_duty12_env $71
	note D_4, 4
	snd_duty50_env $71
	note D_4, 4
	snd_duty25_env $71
	note D_4, 4
	snd_duty12_env $71
	note D_5, 8
	snd_duty25_env $71
	note D_4, 4
	snd_duty50_env $71
	note D_5, 4
	snd_duty12_env $71
	note D_4, 4
	snd_ret

B2_Sub_423B:
	snd_duty25_env $54
	rest 5
	rest 8
	note D_4, 8
	note F_4, 4
	note F_4, 4
	note D_4, 4
	note F_4, 8
	note F_4, 4
	note D_4, 24
	rest 8
	note D_4, 8
	note F_4, 4
	note F_4, 4
	note D_4, 4
	note F_4, 8
	note F_4, 4
	note D_4, 8
	note F_4, 8
	note G_4, 3
	snd_ret

Song14_Ch3:
	snd_duty_env_len $C8, $40, $40
	snd_wave $10
	snd_transpose_0
	snd_vol_2
	rest 16
	note F_3, 24
	note F_3, 8
	note F_3, 32
	note D_3, 24
	note G_3, 8
	note G_3, 32
	note A#3, 24
	note A#3, 8
	note A#3, 32
	note C_4, 24
	note C_4, 8
	note C_4, 32
	note C_5, 16
	note A_4, 16
	note F_4, 16
	note C_4, 16
	note D_5, 16
	note A#4, 16
	note G_4, 16
	note D_4, 16
	note A_3, 64
	snd_wave $20
	snd_duty $D0
	snd_transpose_12
	snd_vol_4

B2_Loop_429E:
	snd_call_2 B2_Sub_4306
	snd_call_1 B2_Sub_42B0
	snd_call_1 B2_Sub_42E1
	snd_call_2 B2_Sub_4306
	snd_call_2 B2_Sub_42B0
	snd_jump_back B2_Loop_429E
	snd_end	; never reached

B2_Sub_42B0:
	note D_3, 12
	note D_3, 12
	note D_3, 12
	note D_3, 12
	note C_3, 8
	note D_3, 8
	note A#2, 12
	note A#2, 12
	note A#2, 12
	note A#2, 12
	note A_2, 8
	note A#2, 8
	note G_2, 12
	note G_2, 12
	note G_2, 12
	note G_2, 12
	note F_2, 8
	note G_2, 8
	note C_3, 12
	note C_3, 12
	note C_3, 12
	note C_3, 12
	note A#2, 8
	note C_3, 8
	snd_ret

B2_Sub_42E1:
	note A_2, 12
	note A_2, 12
	note A_2, 12
	note A_2, 12
	note G_2, 8
	note A_2, 8
	note A#2, 12
	note A#2, 12
	note A#2, 12
	note A#2, 12
	note A_2, 8
	note A#2, 8
	note F_2, 12
	note F_2, 12
	note C_3, 12
	note C_3, 12
	note A#2, 8
	note C_3, 8
	snd_ret

B2_Sub_4306:
	note D_2, 12
	note D_2, 12
	note D_2, 12
	note D_2, 12
	note C_2, 8
	note C#2, 8
	note D_2, 12
	note D_2, 12
	note D_2, 12
	note D_2, 12
	note G_2, 8
	note F_2, 8
	snd_ret

Song14_Ch4:
	snd_duty12_env $00
	rest 16
	rest 128
	rest 128
	rest 128
	rest 64
	snd_env $A5
	note NOISE_14, 16

B2_Loop_432F:
	snd_env $72
	note NOISE_5, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $41
	note NOISE_2, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $72
	note NOISE_5, 8
	snd_env $42
	note NOISE_2, 4
	snd_env $61
	note NOISE_5, 4
	snd_env $81
	note NOISE_14, 8
	note NOISE_14, 8
	snd_env $72
	note NOISE_5, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $41
	note NOISE_2, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $72
	note NOISE_5, 8
	snd_env $44
	note NOISE_2, 8
	snd_env $81
	note NOISE_14, 8
	note NOISE_14, 8
	snd_jump_back B2_Loop_432F
	snd_end	; never reached

Song13_Ch1:
	snd_duty25_env $F0
	snd_env $72
	snd_call_2 B2_Sub_4497
	snd_call_2 B2_Sub_4472
	snd_duty50_env $40
	snd_vibrato_delay $02, $03, $03, $04
	snd_call_1 B2_Sub_442F
	snd_vol_2
	note G_4, 11
	note F_4, 11
	note E_4, 10
	snd_length_4
	snd_call_1 B2_Sub_4403
	snd_vibrato_off
	snd_duty25_env $52
	snd_call_2 B2_Sub_441E
	snd_call_1 B2_Sub_4415
	snd_call_1 B2_Sub_440C
	snd_call_1 B2_Sub_4415
	snd_call_1 B2_Sub_4403
	snd_length_off
	snd_duty25_env $63
	snd_vibrato_delay $02, $03, $03, $04
	snd_call_2 B2_Sub_43DA
	snd_vibrato_off
	snd_call_2 B2_Sub_43B4
	snd_jump_back Song13_Ch1

B2_Sub_43B4:
	snd_duty12_env $81
	snd_call_1 B2_Sub_43C9
	snd_env $61
	snd_call_1 B2_Sub_43C9
	snd_env $42
	snd_call_1 B2_Sub_43C9
	snd_env $23
	snd_call_1 B2_Sub_43C9
	snd_ret

B2_Sub_43C9:
	note A_4, 4
	note E_4, 4
	note D_4, 4
	note C_4, 4
	note A_3, 4
	note D_4, 4
	note E_4, 4
	note G_4, 4
	snd_ret

B2_Sub_43DA:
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

B2_Sub_4403:
	note C_4
	note A_3
	note F_3
	note C_4
	note D_4
	note B_3
	note G_3
	note D_4
	snd_ret

B2_Sub_440C:
	note C_4
	note D_4
	note G_3
	note C_4
	note D_4
	note G_3
	note C_4
	note D_4
	snd_ret

B2_Sub_4415:
	note G_4
	note A_3
	note D_4
	note F_4
	note A_3
	note D_4
	note E_4
	note A_3
	snd_ret

B2_Sub_441E:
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

B2_Sub_442F:
	note B_4, 8
	note C_5, 8
	note B_4, 8
	note C_5, 8
	note B_4, 16
	note G_4, 8
	note E_4, 24
	rest 16
	note E_4, 11
	note F_4, 11
	note G_4, 10
	note G_4, 30
	rest 2
	note F_4, 16
	note E_4, 8
	note C_4, 28
	rest 4
	note B_3, 4
	note C_4, 4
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
	snd_ret

B2_Sub_4472:
	snd_vol_4
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_vol_6
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_vol_4
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_vol_2
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_ret

B2_Sub_4497:
	snd_vol_4
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_vol_6
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_vol_4
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_vol_2
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_ret

Song13_Ch2:
	rest 5

B2_Loop_44BE:
	snd_duty25_env $F0
	snd_env $75
	snd_call_2 B2_Sub_453A
	snd_call_2 B2_Sub_4515
	snd_duty50_env $20
	snd_vibrato_delay $02, $01, $05, $04
	snd_call_1 B2_Sub_442F
	snd_vol_1
	note G_4, 11
	note F_4, 11
	note E_4, 10
	snd_length_4
	snd_call_1 B2_Sub_4403
	snd_vibrato_off
	snd_duty25_env $26
	snd_call_2 B2_Sub_441E
	snd_call_1 B2_Sub_4415
	snd_call_1 B2_Sub_440C
	snd_call_1 B2_Sub_4415
	snd_call_1 B2_Sub_4403
	snd_length_off
	snd_duty25_env $37
	snd_vibrato_delay $02, $03, $03, $04
	snd_call_2 B2_Sub_43DA
	snd_vibrato_off
	snd_call_2 B2_Sub_4500
	snd_jump_back B2_Loop_44BE

B2_Sub_4500:
	snd_duty12_env $44
	snd_call_1 B2_Sub_43C9
	snd_env $34
	snd_call_1 B2_Sub_43C9
	snd_env $25
	snd_call_1 B2_Sub_43C9
	snd_env $17
	snd_call_1 B2_Sub_43C9
	snd_ret

B2_Sub_4515:
	snd_vol_2
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_vol_3
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_vol_2
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_vol_1
	note D_4, 4
	note E_4, 4
	note G_4, 4
	note E_4, 4
	snd_ret

B2_Sub_453A:
	snd_vol_2
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_vol_3
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_vol_2
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_vol_1
	note D_4, 4
	note E_4, 4
	note D_4, 4
	note A_3, 4
	snd_ret

Song13_Ch3:
	snd_transpose_12
	snd_wave $20
	snd_vibrato $02, $01, $02

B2_Loop_4566:
	snd_call_1 B2_Sub_4638
	snd_call_2 B2_Sub_45F3
	snd_vol_4
	snd_duty $DA
	snd_call_2 B2_Sub_45D6
	snd_call_2 B2_Sub_45B9
	snd_duty $E2
	snd_vol_4
	snd_call_2 B2_Sub_4596
	snd_call_4 B2_Sub_4580
	snd_jump_back B2_Loop_4566

B2_Sub_4580:
	snd_duty_env_len $D8, $40, $40
	note A_2, 20
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note A_2, 4
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note A_2, 4
	snd_vol_6
	note A_2, 28
	snd_ret

B2_Sub_4596:
	snd_length_4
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
	snd_length_off
	snd_ret

B2_Sub_45B9:
	snd_vol_4
	note D_2, 8
	snd_vol_6
	note D_2, 4
	snd_vol_4
	note D_2, 4
	note D_2, 8
	snd_vol_4
	note D_2, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_2, 4
	snd_vol_4
	note G_2, 4
	note G_2, 8
	snd_vol_4
	note G_2, 8
	snd_ret

B2_Sub_45D6:
	snd_vol_4
	note E_2, 8
	snd_vol_6
	note E_2, 4
	snd_vol_4
	note E_2, 4
	note E_2, 8
	snd_vol_4
	note E_2, 8
	snd_vol_4
	note A_2, 8
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note A_2, 4
	note A_2, 8
	snd_vol_4
	note A_2, 8
	snd_ret

B2_Sub_45F3:
	snd_duty $E8
	snd_call_4 B2_Sub_4625
	snd_call_2 B2_Sub_4612
	snd_call_2 B2_Sub_45FF
	snd_ret

B2_Sub_45FF:
	snd_vol_4
	note G_2, 4
	note D_3, 4
	note F_3, 4
	snd_vol_6
	note F_3, 4
	note G_2, 4
	note D_3, 4
	note F_3, 4
	note F_3, 4
	snd_ret

B2_Sub_4612:
	snd_vol_4
	note F_2, 4
	note C_3, 4
	note E_3, 4
	snd_vol_6
	note E_3, 4
	note F_2, 4
	note C_3, 4
	note E_3, 4
	note E_3, 4
	snd_ret

B2_Sub_4625:
	snd_vol_4
	note A_2, 4
	note E_3, 4
	note G_3, 4
	snd_vol_6
	note G_3, 4
	note A_2, 4
	note E_3, 4
	note G_3, 4
	note G_3, 4
	snd_ret

B2_Sub_4638:
	snd_duty_env_len $E0, $60, $80
	note F_2, 64
	snd_duty_env_len $D8, $40, $40
	note F_2, 20
	snd_vol_6
	note F_2, 4
	snd_vol_4
	note F_2, 4
	snd_vol_6
	note F_2, 4
	snd_vol_4
	note F_2, 4
	snd_vol_6
	note F_2, 28
	snd_duty_env_len $E0, $60, $80
	note B_2, 64
	snd_duty_env_len $D8, $40, $40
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
	snd_ret

Song13_Ch4:
	snd_duty12_env $62

B2_Loop_4671:
	snd_call 12, B2_Sub_4694
	snd_call_16 B2_Sub_467D
	snd_call_4 B2_Sub_4694
	snd_jump_back B2_Loop_4671

B2_Sub_467D:
	snd_env $51
	note NOISE_13, 8
	snd_env $71
	note NOISE_1, 4
	snd_env $52
	note NOISE_13, 4
	note NOISE_13, 8
	snd_env $71
	note NOISE_1, 4
	snd_env $32
	note NOISE_1, 4
	snd_ret

B2_Sub_4694:
	snd_env $54
	note NOISE_13, 16
	snd_env $71
	note NOISE_1, 4
	snd_env $41
	note NOISE_1, 4
	snd_env $52
	note NOISE_13, 8
	snd_env $54
	note NOISE_13, 16
	snd_env $71
	note NOISE_1, 4
	snd_env $41
	note NOISE_1, 4
	snd_env $23
	note NOISE_1, 4
	snd_env $14
	note NOISE_1, 4
	snd_ret

Song12_Ch1:
	snd_duty25_env $51
	note F_5, 4
	snd_env $32
	note F_5, 4
	snd_env $51
	note C_5, 4
	snd_env $32
	note C_5, 4
	snd_env $51
	note F_5, 4
	snd_env $32
	note F_5, 4
	snd_env $51
	note C_5, 4
	note F_5, 4
	snd_env $32
	note F_5, 4
	snd_env $51
	note F_5, 4
	note C_5, 4
	snd_env $32
	note C_5, 4
	snd_env $51
	note F_5, 4
	snd_env $32
	note F_5, 4
	snd_env $51
	note C_5, 4
	snd_env $32
	note C_5, 4
	snd_jump_back Song12_Ch1
	snd_end	; never reached

Song12_Ch2:
	snd_duty50_env $73
	snd_vibrato_delay $02, $01, $03, $08

B2_Loop_46FF:
	rest 8
	note F_4, 8
	note E_4, 8
	note C_4, 16
	note F_4, 8
	note E_4, 8
	note F_4, 8
	rest 8
	note F_4, 8
	note E_4, 8
	note C_4, 16
	note F_4, 8
	note G_4, 8
	note F_4, 8
	snd_jump_back B2_Loop_46FF
	snd_end	; never reached

Song12_Ch3:
	snd_transpose_12
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_duty_env_len $C8, $40, $40

B2_Loop_4729:
	note F_2, 16
	note F_2, 12
	note F_2, 8
	note F_2, 4
	note F_2, 8
	note G_2, 8
	note A_2, 8
	note A#2, 16
	note A#2, 12
	note A#2, 8
	note A#2, 4
	note A#2, 8
	note A_2, 8
	note A#2, 8
	note C_3, 16
	note C_3, 12
	note C_3, 8
	note C_3, 4
	note C_3, 8
	note C_3, 8
	note A#2, 8
	note F_2, 16
	note F_2, 12
	note F_2, 8
	note F_2, 4
	note F_2, 8
	note D#2, 8
	note E_2, 8
	snd_jump_back B2_Loop_4729
	snd_end	; never reached

Song12_Ch4:
	snd_duty12_env $00

B2_Loop_4766:
	snd_env $72
	note NOISE_13, 4
	snd_env $41
	note NOISE_1, 4
	note NOISE_2, 4
	note NOISE_1, 4
	snd_env $63
	note NOISE_7, 4
	snd_env $41
	note NOISE_1, 4
	note NOISE_2, 4
	snd_env $72
	note NOISE_13, 4
	snd_env $41
	note NOISE_2, 4
	snd_env $72
	note NOISE_13, 4
	snd_env $42
	note NOISE_13, 4
	snd_env $41
	note NOISE_2, 4
	snd_env $63
	note NOISE_7, 4
	snd_env $41
	note NOISE_1, 4
	note NOISE_2, 4
	note NOISE_1, 4
	snd_jump_back B2_Loop_4766
	snd_end	; never reached

Song11_Ch1:
	snd_duty50_env $71
	snd_call_1 B2_Sub_48E9

B2_Loop_47A4:
	snd_call_1 B2_Sub_48A1
	snd_duty50_env $71
	note E_5, 6
	snd_env $33
	note E_5, 2
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 2
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 26
	snd_duty12_env $82
	snd_call_1 B2_Sub_480C
	note C_5, 24
	snd_duty50_env $71
	note E_5, 6
	snd_env $33
	note E_5, 2
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 2
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 26
	snd_duty50_env $81
	snd_call_3 B2_Sub_47FB
	note F_2, 11
	note F_2, 11
	note F#2, 10
	note G_2, 11
	note G_2, 11
	note B_2, 10
	note C_2, 16
	note C_3, 8
	note C_3, 8
	note C_3, 24
	note G_2, 8
	snd_jump_back B2_Loop_47A4

B2_Sub_47FB:
	note C_2, 24
	note C_2, 8
	note G_2, 24
	note G_2, 8
	note C_2, 24
	note C_2, 8
	note G_2, 16
	note G_2, 16
	snd_ret

B2_Sub_480C:
	rest 16
	note D#4, 8
	rest 8
	note E_4, 6
	rest 2
	note G_4, 8
	rest 16
	rest 16
	note G#4, 8
	rest 8
	note A_4, 6
	rest 2
	note B_4, 8
	rest 16
	rest 16
	note C_5, 8
	rest 8
	note D_5, 6
	rest 2
	note C_5, 8
	rest 4
	note C#5, 1
	rest 1
	note D_5, 1
	rest 1
	note D#5, 8
	rest 16
	note D_5, 8
	rest 8
	note C_5, 6
	rest 2
	note A_4, 8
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
	note C_5, 8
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
	note G_4, 6
	rest 2
	note A_4, 8
	rest 8
	note C_5, 8
	rest 4
	note C#5, 1
	rest 1
	note D_5, 1
	rest 1
	note D#5, 6
	rest 2
	note D_5, 8
	rest 8
	snd_ret

B2_Sub_48A1:
	snd_duty50_env $72
	snd_vibrato_delay $01, $01, $01, $01
	rest 16
	note G_4, 8
	note G_4, 8
	note B_4, 8
	note C_5, 16
	note D_5, 24
	rest 48
	rest 16
	note E_5, 8
	note E_5, 8
	note F_5, 8
	note E_5, 16
	note C_5, 24
	rest 48
	rest 8
	note E_5, 16
	note E_5, 8
	note E_5, 16
	note D_5, 8
	note C_5, 16
	note D_5, 16
	note D_5, 8
	note D_5, 16
	note C_5, 8
	note B_4, 8
	note C_5, 16
	note C_5, 8
	note C_5, 8
	note D_5, 8
	note E_5, 8
	note D_5, 8
	note C_5, 24
	snd_ret

B2_Sub_48E9:
	rest 16
	snd_env $71
	note A_4, 6
	snd_env $33
	note A_4, 10
	snd_env $71
	note B_4, 6
	snd_env $33
	note B_4, 2
	snd_env $71
	note B_4, 6
	snd_env $33
	note B_4, 10
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 18
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 2
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 2
	snd_env $71
	note E_5, 6
	snd_env $33
	note E_5, 26
	snd_ret

Song11_Ch2:
	snd_duty50_env $71
	snd_call_1 B2_Sub_49CE

B2_Loop_4929:
	snd_call_1 B2_Sub_4984
	snd_duty50_env $71
	note C_5, 6
	snd_env $33
	note C_5, 2
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 2
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 26
	snd_duty12_env $57
	rest 11
	snd_call_1 B2_Sub_480C
	note C_5, 13
	snd_duty50_env $71
	note C_5, 6
	snd_env $33
	note C_5, 2
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 2
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 26
	snd_duty50_env $53
	rest 7
	snd_call_3 B2_Sub_47FB
	note F_2, 11
	note F_2, 11
	note F#2, 10
	note G_2, 11
	note G_2, 11
	note B_2, 10
	note C_2, 16
	note C_3, 8
	note C_3, 8
	note C_3, 24
	note G_2, 1
	snd_jump_back B2_Loop_4929

B2_Sub_4984:
	snd_duty50_env $37
	rest 11
	snd_vibrato_delay $02, $01, $02, $01
	rest 16
	note G_4, 8
	note G_4, 8
	note B_4, 8
	note C_5, 16
	note D_5, 24
	rest 48
	rest 16
	note E_5, 8
	note E_5, 8
	note F_5, 8
	note E_5, 16
	note C_5, 24
	rest 48
	rest 8
	note E_5, 16
	note E_5, 8
	note E_5, 16
	note D_5, 8
	note C_5, 16
	note D_5, 16
	note D_5, 8
	note D_5, 16
	note C_5, 8
	note B_4, 8
	note C_5, 16
	note C_5, 8
	note C_5, 8
	note D_5, 8
	note E_5, 8
	note D_5, 8
	note C_5, 13
	snd_ret

B2_Sub_49CE:
	rest 16
	snd_env $71
	note F_4, 6
	snd_env $33
	note F_4, 10
	snd_env $71
	note G_4, 6
	snd_env $33
	note G_4, 2
	snd_env $71
	note G_4, 6
	snd_env $33
	note G_4, 10
	snd_env $71
	note G_4, 6
	snd_env $33
	note G_4, 18
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 2
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 2
	snd_env $71
	note C_5, 6
	snd_env $33
	note C_5, 26
	snd_ret

Song11_Ch3:
	snd_transpose_12
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_duty_env_len $E0, $40, $40
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_3, 16
	snd_vol_4
	note F_2, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_3, 16
	snd_vol_4
	note G_2, 8
	note C_2, 16
	note C_3, 8
	note C_3, 8
	note C_3, 24
	note G_2, 8

B2_Loop_4A30:
	snd_vol_4
	snd_duty $E0
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_vol_4
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 16
	snd_vol_4
	note G_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 8
	note G#3, 8
	snd_vol_4
	note G#2, 8
	note A_2, 8
	snd_vol_6
	note A_3, 16
	snd_vol_4
	note A_2, 8
	note A_2, 8
	snd_vol_6
	note A_3, 16
	snd_vol_4
	note A_2, 8
	note F_2, 8
	snd_vol_6
	note F_3, 16
	snd_vol_4
	note F_2, 8
	note F_2, 8
	snd_vol_6
	note F_3, 8
	note G_3, 8
	snd_vol_4
	note G_2, 8
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 16
	snd_vol_4
	note G_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_3, 16
	snd_vol_4
	note F_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 16
	snd_vol_4
	note G_2, 8
	note C_2, 16
	note C_3, 8
	note C_3, 8
	note C_3, 24
	note G_2, 8
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note E_2, 8
	snd_vol_6
	note E_3, 16
	snd_vol_4
	note E_2, 8
	note G_2, 8
	snd_vol_6
	note E_3, 8
	snd_vol_4
	note E_2, 8
	snd_vol_6
	note E_3, 8
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_3, 16
	snd_vol_4
	note F_2, 8
	note F_2, 8
	snd_vol_6
	note F_3, 16
	snd_vol_4
	note F_2, 8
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
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note C_2, 8
	snd_vol_6
	note C_3, 16
	snd_vol_4
	note C_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 16
	snd_vol_4
	note G_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_vol_4
	note G_2, 8
	snd_vol_6
	note G_3, 8
	snd_vol_4
	note F_2, 8
	snd_vol_6
	note F_3, 16
	snd_vol_4
	note F_2, 8
	note G_2, 8
	snd_vol_6
	note G_3, 16
	snd_vol_4
	note G_2, 8
	note C_2, 16
	note C_3, 8
	note C_3, 8
	note C_3, 24
	note G_2, 8
	note C_2, 16
	snd_call_1 B2_Sub_4B4B
	snd_jump B2_Loop_4A30
	snd_end	; never reached

B2_Sub_4B4B:
	snd_wave $70
	snd_duty $E8
	snd_transpose $18
	snd_vibrato_delay $02, $01, $02, $01
	snd_call_1 B2_Sub_4B67
	rest 16
	snd_call_1 B2_Sub_4B67
	rest 16
	snd_call_1 B2_Sub_4B67
	snd_transpose_12
	rest 128
	snd_ret

B2_Sub_4B67:
	snd_vol_4
	note G_4, 6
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
	note G_4, 6
	snd_vol_6
	note G_4, 10
	snd_vol_4
	note G_4, 6
	snd_vol_6
	note G_4, 10
	snd_vol_4
	note G_4, 6
	snd_vol_6
	note G_4, 2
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
	snd_ret

Song11_Ch4:
	snd_duty50_env $71
	snd_length_8
	snd_call_1 B2_Sub_4BE2
	snd_call_1 B2_Sub_4BCD

B2_Loop_4BA7:
	snd_call 7, B2_Sub_4BE2
	snd_call_1 B2_Sub_4BCD
	snd_call 7, B2_Sub_4BE2
	snd_call_1 B2_Sub_4BCD
	snd_call_6 B2_Sub_4BE2
	snd_length_off
	snd_env $52
	note NOISE_5, 11
	note NOISE_5, 11
	note NOISE_5, 10
	note NOISE_10, 11
	note NOISE_10, 11
	note NOISE_10, 10
	snd_length_8
	snd_call_1 B2_Sub_4BCD
	snd_jump_back B2_Loop_4BA7

B2_Sub_4BCD:
	snd_env $71
	note NOISE_13
	snd_env $21
	note NOISE_1
	snd_env $52
	note NOISE_7
	note NOISE_7
	note NOISE_7
	snd_env $21
	note NOISE_1
	snd_env $52
	note NOISE_13
	snd_env $25
	note NOISE_13
	snd_ret

B2_Sub_4BE2:
	snd_env $71
	note NOISE_13
	snd_env $21
	note NOISE_1
	snd_env $32
	note NOISE_1
	snd_env $71
	note NOISE_13
	note NOISE_13
	snd_env $21
	note NOISE_1
	snd_env $52
	note NOISE_7
	snd_env $71
	note NOISE_13
	snd_ret

Song10_Ch1:
	snd_duty25_env $72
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
	note F_4, 4
	snd_env $42
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 2
	note D_4, 2
	snd_env $72
	note F_4, 8
	snd_end

Song10_Ch2:
	rest 5
	snd_duty25_env $45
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
	note F_4, 4
	snd_env $27
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 3
	note D_4, 3
	note F_4, 2
	note D_4, 2
	snd_env $45
	note F_4, 8
	snd_end

Song10_Ch3:
	snd_transpose_0
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_duty_env_len $D0, $40, $40
	rest 6
	note C_3, 16
	note C_3, 16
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

Song10_Ch4:
	snd_duty12_env $51
	note NOISE_5, 3
	note NOISE_5, 3
	snd_env $71
	note NOISE_13, 9
	snd_env $51
	note NOISE_5, 7
	snd_env $42
	note NOISE_9, 9
	note NOISE_9, 7
	snd_env $51
	note NOISE_5, 9
	snd_env $42
	note NOISE_9, 7
	snd_env $71
	note NOISE_13, 9
	snd_env $51
	note NOISE_5, 2
	note NOISE_5, 21
	snd_env $71
	note NOISE_13, 32
	snd_env $51
	note NOISE_9, 3
	note NOISE_9, 3
	note NOISE_10, 3
	snd_env $72
	note NOISE_13, 16
	snd_end

Song09_Ch1:
	snd_duty12_env $84
	snd_vibrato_delay $01, $01, $02, $01
	note F_4, 8
	note A_4, 8
	note A#4, 8
	note C_5, 16
	note C_5, 16
	note G_4, 16
	note A_4, 8
	note A#4, 8
	note C_5, 8
	note D_5, 8
	note C_5, 16
	rest 8
	note G_4, 8
	note F_4, 8
	note G_4, 8
	note F_4, 8
	note G_4, 8
	note G_4, 24
	note F_4, 8
	snd_env $78
	note F_4, 32
	snd_end

Song09_Ch2:
	snd_duty50_env $43
	snd_transpose_12
	snd_vibrato_delay $01, $01, $01, $01
	rest 8
	rest 8
	note F_5, 8
	note E_5, 8
	note C_5, 8
	note G_5, 8
	note G_5, 4
	note A_5, 4
	note G_5, 8
	note E_5, 8
	rest 8
	note G_5, 8
	note A_5, 8
	note F_5, 8
	note E_5, 8
	note E_5, 4
	note F_5, 4
	note E_5, 8
	note C_5, 8
	rest 8
	note A#5, 8
	note A_5, 8
	note G_5, 8
	note E_5, 8
	note E_5, 4
	note F_5, 4
	note G_5, 8
	note E_5, 8
	note F_5, 3
	snd_duty50_env $32
	note E_5, 3
	note F_5, 3
	note E_5, 3
	note F_5, 3
	note E_5, 3
	note F_5, 3
	note E_5, 3
	note F_5, 3
	note E_5, 3
	note F_5, 2
	snd_env $38
	note F_5, 32
	snd_end

Song09_Ch3:
	snd_transpose_12
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_vol_4
	snd_duty_env_len $D0, $40, $40
	rest 8
	note F_3, 16
	note F_3, 16
	note E_3, 16
	note E_3, 16
	note D_3, 16
	note D_3, 16
	note C_3, 16
	note C_3, 16
	note A#2, 16
	note A#2, 16
	note C_3, 16
	note C_3, 16
	note F_3, 16
	note C_3, 8
	note A_2, 8
	snd_duty_env_len $E0, $40, $80
	note F_2, 32
	snd_end

Song09_Ch4:
	snd_duty12_env $51
	note NOISE_1, 8
	note NOISE_1, 8
	note NOISE_5, 16
	note NOISE_5, 16
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_1, 8
	note NOISE_5, 16
	note NOISE_5, 16
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_1, 8
	note NOISE_5, 16
	note NOISE_5, 16
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 4
	note NOISE_5, 4
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 16
	snd_end

Song08_Ch1:
	snd_call_4 B2_Sub_505A
	snd_vibrato_delay $01, $01, $01, $01
	snd_call_1 B2_Sub_4FDB
	snd_call_2 B2_Sub_4F25
	snd_vibrato_off
	snd_transpose $02
	snd_call_2 B2_Sub_505A
	snd_transpose_0
	snd_call_1 B2_Sub_4E77
	snd_transpose $02
	snd_call_4 B2_Sub_505A
	snd_transpose_0
	snd_call_1 B2_Sub_4EAF
	snd_transpose $05
	snd_call_1 B2_Sub_4EAF
	snd_call_1 B2_Sub_4EAF
	snd_transpose_0
	snd_call_2 B2_Sub_4E08
	snd_jump_back Song08_Ch1

B2_Sub_4E08:
	snd_duty50_env $63
	note D_4, 4
	note E_4, 4
	note F_4, 8
	note F_4, 4
	note G_4, 4
	note A_4, 4
	note D_4, 16
	snd_duty12_env $53
	note F_5, 4
	note E_5, 4
	note C_5, 4
	note A_4, 8
	snd_duty50_env $63
	note A#3, 4
	note C_4, 4
	note D_4, 8
	note D_4, 4
	note E_4, 4
	note F_4, 4
	note D_4, 16
	snd_duty12_env $53
	note A#4, 4
	note C_5, 4
	note D_5, 4
	note F_5, 8
	snd_duty50_env $63
	note E_4, 4
	note F_4, 4
	note G_4, 8
	note G_4, 4
	note A_4, 4
	note A#4, 4
	note G_4, 16
	snd_duty12_env $53
	note F_5, 4
	note E_5, 4
	note C_5, 4
	note G_4, 8
	snd_duty50_env $63
	note A_4, 4
	note A#4, 4
	note A_4, 8
	note A_4, 4
	note A#4, 4
	note A_4, 4
	note F_4, 4
	snd_duty12_env $53
	note A_4, 4
	note A#4, 4
	note A_4, 8
	note A_4, 4
	note A#4, 4
	note A_4, 4
	note F_4, 4
	snd_ret

B2_Sub_4E77:
	snd_duty12_env $54
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note G_3, 8
	note E_3, 12
	note A_3, 12
	note G_3, 16
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note G_3, 8
	note E_3, 8
	note A_3, 32
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note G_3, 8
	note E_3, 12
	note A_3, 12
	note G_3, 16
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note G_3, 8
	note A_3, 8
	snd_call_1 B2_Sub_4EEA
	snd_ret

B2_Sub_4EAF:
	snd_duty25_env $51
	note E_3, 4
	note G_3, 2
	snd_env $23
	note E_3, 2
	snd_env $51
	note B_3, 2
	snd_env $23
	note G_3, 2
	snd_env $51
	note D_4, 2
	snd_env $23
	note B_3, 2
	snd_env $51
	note E_4, 2
	snd_env $23
	note D_4, 2
	snd_env $51
	note B_3, 2
	snd_env $23
	note E_4, 2
	snd_env $51
	note G#3, 2
	snd_env $23
	note B_3, 2
	snd_env $51
	note E_3, 2
	snd_env $23
	note G#3, 2
	snd_ret

B2_Sub_4EEA:
	snd_duty25_env $51
	note E_3, 4
	note G_3, 2
	snd_env $23
	note E_3, 2
	snd_env $51
	note B_3, 2
	snd_env $23
	note G_3, 2
	snd_env $51
	note D_4, 2
	snd_env $23
	note B_3, 2
	snd_env $51
	note E_4, 2
	snd_env $23
	note D_4, 2
	snd_env $51
	note C_4, 2
	snd_env $23
	note E_4, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note C_4, 2
	snd_env $51
	note F_3, 2
	snd_env $23
	note A_3, 2
	snd_ret

B2_Sub_4F25:
	snd_length_4
	snd_duty25_env $62
	note E_4
	snd_duty12_env $42
	note E_4
	snd_duty25_env $23
	note E_4
	snd_duty25_env $62
	note E_4
	snd_duty12_env $42
	note E_4
	snd_duty25_env $23
	note E_4
	snd_duty25_env $62
	note E_4
	snd_duty12_env $42
	note E_4
	snd_duty25_env $62
	note E_4
	snd_duty12_env $42
	note E_4
	snd_duty25_env $23
	note E_4
	snd_duty25_env $62
	note D_4
	snd_duty12_env $42
	note D_4
	snd_duty25_env $23
	note D_4
	snd_duty25_env $62
	note C_4
	snd_duty12_env $42
	note C_4
	snd_duty25_env $62
	note C_4
	snd_duty12_env $42
	note C_4
	snd_length_off
	snd_duty25_env $23
	note C_4, 24
	snd_length_4
	snd_duty25_env $62
	note A_3
	snd_duty12_env $42
	note A_3
	snd_duty25_env $23
	note A_3
	snd_duty25_env $62
	note B_3
	snd_duty12_env $42
	note B_3
	snd_duty25_env $23
	note B_3
	snd_duty25_env $62
	note C_4
	snd_duty12_env $42
	note C_4
	snd_duty25_env $62
	note D_4
	snd_duty12_env $42
	note D_4
	snd_duty25_env $23
	note D_4
	snd_duty25_env $62
	note D_4
	snd_duty12_env $42
	note D_4
	snd_duty25_env $23
	note D_4
	snd_duty25_env $62
	note D_4
	snd_duty12_env $42
	note D_4
	snd_duty25_env $62
	note D_4
	snd_duty12_env $42
	note D_4
	snd_duty25_env $23
	note D_4
	snd_duty25_env $62
	note C_4
	snd_duty12_env $42
	note C_4
	snd_duty25_env $23
	note C_4
	snd_duty25_env $62
	note A#3
	snd_duty12_env $42
	note A#3
	snd_duty25_env $62
	note A_3
	snd_duty12_env $42
	note A_3
	snd_duty25_env $23
	note A_3
	snd_duty25_env $62
	note A#3
	snd_duty12_env $42
	note A#3
	snd_duty25_env $23
	note A#3
	snd_duty25_env $62
	note A_3
	snd_duty12_env $42
	note A_3
	snd_duty25_env $23
	note A_3
	snd_duty25_env $62
	note B_3
	snd_duty12_env $42
	note B_3
	snd_duty25_env $23
	note B_3
	snd_duty25_env $62
	note C_4
	snd_duty12_env $42
	note C_4
	snd_duty25_env $62
	note D_4
	snd_duty12_env $42
	note D_4
	snd_ret_length_off

B2_Sub_4FDB:
	snd_duty50_env $72
	rest 8
	note B_4, 8
	note D_5, 20
	note B_4, 8
	note B_4, 4
	note D_5, 8
	note B_4, 4
	note D_5, 4
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $43
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $72
	rest 8
	note B_4, 8
	note D_5, 20
	note B_4, 8
	note B_4, 4
	note D_5, 8
	note B_4, 4
	note D_5, 4
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $43
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $72
	rest 8
	note A_4, 8
	note C_5, 20
	note A_4, 8
	note A_4, 4
	note C_5, 8
	note A_4, 4
	note C_5, 4
	note D_5, 8
	note F_4, 4
	note F_4, 20
	snd_duty50_env $43
	note D_5, 8
	note F_4, 4
	note F_4, 20
	snd_duty50_env $72
	rest 8
	note A_4, 8
	note C_5, 20
	note A_4, 8
	note A_4, 4
	note C_5, 8
	note A_4, 8
	rest 8
	note B_4, 8
	note D_5, 12
	note B_4, 8
	note B_4, 4
	note C_5, 8
	note D_5, 16
	snd_ret

B2_Sub_505A:
	snd_length_4
	snd_duty50_env $32
	note G_4
	note G_4
	snd_duty25_env $32
	note G_4
	snd_duty50_env $32
	note G_4
	note G_4
	snd_duty25_env $32
	note G_4
	snd_duty50_env $32
	note G_4
	snd_duty25_env $32
	note G_4
	snd_duty12_env $32
	note G_4
	snd_duty50_env $32
	note G_4
	snd_duty12_env $32
	note G_4
	snd_duty50_env $32
	note G_4
	note G_4
	snd_duty25_env $32
	note G_4
	snd_duty50_env $32
	note G_4
	snd_duty12_env $32
	note G_4
	snd_ret_length_off

Song08_Ch2:
	snd_transpose_add $FB
	snd_call_1 B2_Sub_505A
	snd_transpose_add $02
	snd_call_1 B2_Sub_505A
	snd_transpose_add $FE
	snd_call_1 B2_Sub_505A
	snd_transpose_add $02
	snd_call_1 B2_Sub_505A
	snd_transpose_0
	snd_vibrato_delay $02, $01, $03, $01
	snd_call_1 B2_Sub_52F8
	snd_vibrato_off
	snd_transpose $02
	snd_call_2 B2_Sub_505A
	snd_transpose $03
	snd_call_2 B2_Sub_505A
	snd_duty50_env $51
	snd_transpose_12
	snd_call_1 B2_Sub_52A6
	snd_call_1 B2_Sub_5254
	snd_call_1 B2_Sub_5202
	snd_call_1 B2_Sub_5187
	snd_transpose $FD
	snd_call_2 B2_Sub_505A
	snd_transpose_0
	snd_call_2 B2_Sub_514D
	snd_transpose_12
	snd_call_1 B2_Sub_4EAF
	snd_transpose_0
	snd_transpose $11
	snd_call_1 B2_Sub_4EAF
	snd_call_1 B2_Sub_4EAF
	snd_transpose_0
	snd_call_2 B2_Sub_50D9
	snd_jump_back Song08_Ch2

B2_Sub_50D9:
	snd_vibrato_delay $02, $01, $02, $01
	rest 5
	snd_duty50_env $45
	note D_4, 4
	note E_4, 4
	note F_4, 8
	note F_4, 4
	note G_4, 4
	note A_4, 4
	note D_4, 16
	snd_duty12_env $37
	note F_5, 4
	note E_5, 4
	note C_5, 4
	note A_4, 8
	snd_duty50_env $45
	note A#3, 4
	note C_4, 4
	note D_4, 8
	note D_4, 4
	note E_4, 4
	note F_4, 4
	note D_4, 16
	snd_duty12_env $37
	note A#4, 4
	note C_5, 4
	note D_5, 4
	note F_5, 8
	snd_duty50_env $45
	note E_4, 4
	note F_4, 4
	note G_4, 8
	note G_4, 4
	note A_4, 4
	note A#4, 4
	note G_4, 16
	snd_duty12_env $37
	note F_5, 4
	note E_5, 4
	note C_5, 4
	note G_4, 8
	snd_duty50_env $45
	note A_4, 4
	note A#4, 4
	note A_4, 8
	note A_4, 4
	note A#4, 4
	note A_4, 4
	note F_4, 4
	snd_duty12_env $37
	note A_4, 4
	note A#4, 4
	note A_4, 8
	note A_4, 4
	note A#4, 4
	note A_4, 3
	snd_ret

B2_Sub_514D:
	snd_duty12_env $54
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note D_3, 8
	note B_2, 12
	note E_3, 12
	note D_3, 16
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note D_3, 8
	note B_2, 8
	note E_3, 32
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note D_3, 8
	note B_2, 12
	note E_3, 12
	note D_3, 16
	note E_3, 4
	note E_3, 8
	note E_3, 4
	note D_3, 8
	note E_3, 8
	snd_transpose_12
	snd_call_1 B2_Sub_4EEA
	snd_transpose_0
	snd_ret

B2_Sub_5187:
	snd_env $51
	note D_3, 4
	note F_3, 2
	snd_env $23
	note D_3, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note F_3, 2
	snd_env $51
	note F_3, 2
	snd_env $23
	note A_3, 2
	snd_env $51
	note C_4, 2
	snd_env $23
	note F_3, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note C_4, 2
	snd_env $51
	note F_3, 2
	snd_env $23
	note A_3, 2
	snd_env $51
	note D_3, 2
	snd_env $23
	note F_3, 2
	snd_env $51
	note E_3, 2
	snd_env $23
	note D_3, 2
	snd_env $51
	note G#3, 2
	snd_env $23
	note E_3, 2
	snd_env $51
	note B_3, 2
	snd_env $23
	note G#3, 2
	snd_env $51
	note C_4, 2
	snd_env $23
	note B_3, 2
	snd_env $51
	note D_4, 2
	snd_env $23
	note C_4, 2
	snd_env $51
	note C_4, 2
	snd_env $23
	note D_4, 2
	snd_env $51
	note B_3, 2
	snd_env $23
	note C_4, 2
	snd_env $51
	note G#3, 2
	snd_env $23
	note G_2, 2
	snd_ret

B2_Sub_5202:
	snd_env $51
	note D_3, 4
	note F_3, 2
	snd_env $23
	note D_3, 2
	snd_call_1 B2_Sub_5223
	snd_env $51
	note D_3, 2
	snd_env $23
	note F_3, 2
	snd_env $51
	note F_3, 2
	snd_env $23
	note D_3, 2
	snd_call_1 B2_Sub_5223
	snd_ret

B2_Sub_5223:
	snd_env $51
	note A#3, 2
	snd_env $23
	note F_3, 2
	snd_env $51
	note D_4, 2
	snd_env $23
	note A#3, 2
	snd_env $51
	note F_4, 2
	snd_env $23
	note D_4, 2
	snd_env $51
	note D_4, 2
	snd_env $23
	note F_4, 2
	snd_env $51
	note A#3, 2
	snd_env $23
	note D_4, 2
	snd_env $51
	note F_3, 2
	snd_env $23
	note A#3, 2
	snd_ret

B2_Sub_5254:
	snd_env $51
	note F_3, 4
	note A_3, 2
	snd_env $23
	note F_3, 2
	snd_call_1 B2_Sub_5275
	snd_env $51
	note F_3, 2
	snd_env $23
	note A_3, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note F_3, 2
	snd_call_1 B2_Sub_5275
	snd_ret

B2_Sub_5275:
	snd_env $51
	note C_4, 2
	snd_env $23
	note A_3, 2
	snd_env $51
	note F_4, 2
	snd_env $23
	note C_4, 2
	snd_env $51
	note A_4, 2
	snd_env $23
	note F_4, 2
	snd_env $51
	note F_4, 2
	snd_env $23
	note A_4, 2
	snd_env $51
	note C_4, 2
	snd_env $23
	note F_4, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note C_4, 2
	snd_ret

B2_Sub_52A6:
	snd_env $51
	note E_3, 4
	note A_3, 2
	snd_env $23
	note E_3, 2
	snd_call_1 B2_Sub_52C7
	snd_env $51
	note E_3, 2
	snd_env $23
	note A_3, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note E_3, 2
	snd_call_1 B2_Sub_52C7
	snd_ret

B2_Sub_52C7:
	snd_env $51
	note C_4, 2
	snd_env $23
	note A_3, 2
	snd_env $51
	note E_4, 2
	snd_env $23
	note C_4, 2
	snd_env $51
	note A_4, 2
	snd_env $23
	note E_4, 2
	snd_env $51
	note E_4, 2
	snd_env $23
	note A_4, 2
	snd_env $51
	note C_4, 2
	snd_env $23
	note E_4, 2
	snd_env $51
	note A_3, 2
	snd_env $23
	note C_4, 2
	snd_ret

B2_Sub_52F8:
	rest 7
	snd_duty50_env $45
	rest 8
	note B_4, 8
	note D_5, 20
	note B_4, 8
	note B_4, 4
	note D_5, 8
	note B_4, 4
	note D_5, 4
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $27
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $45
	rest 8
	note B_4, 8
	note D_5, 20
	note B_4, 8
	note B_4, 4
	note D_5, 8
	note B_4, 4
	note D_5, 4
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $27
	note E_5, 8
	note G_4, 4
	note G_4, 20
	snd_duty50_env $45
	rest 8
	note A_4, 8
	note C_5, 20
	note A_4, 8
	note A_4, 4
	note C_5, 8
	note A_4, 4
	note C_5, 4
	note D_5, 8
	note F_4, 4
	note F_4, 20
	snd_duty50_env $27
	note D_5, 8
	note F_4, 4
	note F_4, 20
	snd_duty50_env $45
	rest 8
	note A_4, 8
	note C_5, 20
	note A_4, 8
	note A_4, 4
	note C_5, 8
	note A_4, 8
	rest 8
	note B_4, 8
	note D_5, 12
	note B_4, 8
	note B_4, 4
	note C_5, 8
	note D_5, 9
	snd_ret

Song08_Ch3:
	snd_transpose_12
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_duty_env_len $E0, $40, $40
	snd_call_2 B2_Sub_5460
	snd_call_1 B2_Sub_5447
	snd_call_2 B2_Sub_543A
	snd_transpose_0
	snd_vol_4
	snd_duty $EA
	snd_call_2 B2_Sub_542D
	snd_call_2 B2_Sub_53C2
	note G_2, 15
	rest 1
	note G#2, 15
	rest 1
	note A_2, 15
	rest 1
	note A#2, 15
	rest 1
	note C_3, 15
	rest 1
	note C#3, 15
	rest 1
	snd_transpose_12
	snd_call_2 B2_Sub_53B5
	snd_jump_back Song08_Ch3

B2_Sub_53B5:
	snd_call_1 B2_Sub_54DF
	snd_call_1 B2_Sub_5467
	snd_call_1 B2_Sub_5539
	snd_call_1 B2_Sub_551B
	snd_ret

B2_Sub_53C2:
	snd_call_1 B2_Sub_5406
	snd_vol_4
	note A_2, 4
	note A_2, 4
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note A_2, 4
	note G_2, 4
	snd_vol_6
	note G_2, 4
	snd_vol_4
	note E_2, 4
	snd_vol_6
	note E_2, 4
	snd_vol_4
	note A_2, 4
	snd_vol_6
	note A_2, 28
	snd_call_1 B2_Sub_5406
	snd_vol_4
	note A_2, 4
	note A_2, 4
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note A_2, 4
	note G_2, 4
	snd_vol_6
	note G_2, 4
	snd_vol_4
	note A_2, 4
	snd_vol_6
	note A_2, 4
	snd_vol_4
	snd_duty $01
	note E_2, 15
	rest 1
	note F_2, 15
	rest 1
	snd_ret

B2_Sub_5406:
	snd_duty $C0
	snd_vol_4
	note A_2, 4
	note A_2, 4
	snd_vol_6
	note A_2, 4
	snd_vol_4
	note A_2, 4
	snd_vol_4
	note G_2, 4
	snd_vol_6
	note G_2, 4
	snd_vol_4
	note E_2, 4
	snd_vol_6
	note E_2, 8
	snd_vol_4
	snd_duty $A0
	note A_2, 12
	snd_duty $C0
	snd_vol_4
	note G_2, 4
	snd_vol_6
	note G_2, 12
	snd_ret

B2_Sub_542D:
	note A_2, 8
	note A_2, 16
	note A_2, 12
	note A_2, 8
	note A_2, 4
	rest 16
	snd_ret

B2_Sub_543A:
	snd_call_1 B2_Sub_54A3
	snd_call_1 B2_Sub_551B
	snd_call_1 B2_Sub_54FD
	snd_call_1 B2_Sub_5485
	snd_ret

B2_Sub_5447:
	snd_call_1 B2_Sub_5557
	snd_call_1 B2_Sub_5539
	snd_call_1 B2_Sub_5557
	snd_call_1 B2_Sub_5539
	snd_call_1 B2_Sub_551B
	snd_call_1 B2_Sub_54FD
	snd_call_1 B2_Sub_54DF
	snd_call_1 B2_Sub_54C1
	snd_ret

B2_Sub_5460:
	snd_call_1 B2_Sub_5557
	snd_call_1 B2_Sub_5539
	snd_ret

B2_Sub_5467:
	snd_length_4
	snd_vol_4
	note G_2
	note G_2
	snd_vol_6
	note G_2
	snd_vol_4
	note G_2
	note A#2
	snd_vol_6
	note A#2
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	rest
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	snd_vol_4
	note G_2
	note A#2
	snd_vol_6
	note A#2
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	snd_ret_length_off

B2_Sub_5485:
	snd_length_4
	snd_vol_4
	note E_2
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	note G#2
	snd_vol_6
	note G#2
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	note F_2
	snd_vol_4
	note F_2
	snd_vol_6
	note F_2
	snd_vol_4
	note F_2
	note A_2
	snd_vol_6
	note A_2
	snd_vol_4
	note F_2
	snd_vol_6
	note F_2
	snd_ret_length_off

B2_Sub_54A3:
	snd_length_4
	snd_vol_4
	note A_2
	note A_2
	snd_vol_6
	note A_2
	snd_vol_4
	note A_2
	note C_3
	snd_vol_6
	note C_3
	snd_vol_4
	note A_2
	snd_vol_6
	note A_2
	rest
	snd_vol_4
	note A_2
	snd_vol_6
	note A_2
	snd_vol_4
	note A_2
	note C_3
	snd_vol_6
	note C_3
	snd_vol_4
	note A_2
	snd_vol_6
	note A_2
	snd_ret_length_off

B2_Sub_54C1:
	snd_length_4
	snd_vol_4
	note E_2
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	note G#2
	snd_vol_6
	note G#2
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	rest
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	snd_vol_4
	note E_2
	note G#2
	snd_vol_6
	note G#2
	snd_vol_4
	note E_2
	snd_vol_6
	note E_2
	snd_ret_length_off

B2_Sub_54DF:
	snd_length_4
	snd_vol_4
	note D_2
	note D_2
	snd_vol_6
	note D_2
	snd_vol_4
	note D_2
	note F_2
	snd_vol_6
	note F_2
	snd_vol_4
	note D_2
	snd_vol_6
	note D_2
	rest
	snd_vol_4
	note D_2
	snd_vol_6
	note D_2
	snd_vol_4
	note D_2
	note F_2
	snd_vol_6
	note F_2
	snd_vol_4
	note D_2
	snd_vol_6
	note D_2
	snd_ret_length_off

B2_Sub_54FD:
	snd_length_4
	snd_vol_4
	note A#2
	note A#2
	snd_vol_6
	note A#2
	snd_vol_4
	note A#2
	note D_3
	snd_vol_6
	note D_3
	snd_vol_4
	note A#2
	snd_vol_6
	note A#2
	rest
	snd_vol_4
	note A#2
	snd_vol_6
	note A#2
	snd_vol_4
	note A#2
	note D_3
	snd_vol_6
	note D_3
	snd_vol_4
	note A#2
	snd_vol_6
	note A#2
	snd_ret_length_off

B2_Sub_551B:
	snd_length_4
	snd_vol_4
	note F_2
	note F_2
	snd_vol_6
	note F_2
	snd_vol_4
	note F_2
	note A_2
	snd_vol_6
	note A_2
	snd_vol_4
	note F_2
	snd_vol_6
	note F_2
	rest
	snd_vol_4
	note F_2
	snd_vol_6
	note F_2
	snd_vol_4
	note F_2
	note A_2
	snd_vol_6
	note A_2
	snd_vol_4
	note F_2
	snd_vol_6
	note F_2
	snd_ret_length_off

B2_Sub_5539:
	snd_length_4
	snd_vol_4
	note C_3
	note C_3
	snd_vol_6
	note C_3
	snd_vol_4
	note C_3
	note E_3
	snd_vol_6
	note E_3
	snd_vol_4
	note C_3
	snd_vol_6
	note C_3
	rest
	snd_vol_4
	note C_3
	snd_vol_6
	note C_3
	snd_vol_4
	note C_3
	note E_3
	snd_vol_6
	note E_3
	snd_vol_4
	note C_3
	snd_vol_6
	note C_3
	snd_ret_length_off

B2_Sub_5557:
	snd_length_4
	snd_vol_4
	note G_2
	note G_2
	snd_vol_6
	note G_2
	snd_vol_4
	note G_2
	note B_2
	snd_vol_6
	note B_2
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	rest
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	snd_vol_4
	note G_2
	note B_2
	snd_vol_6
	note B_2
	snd_vol_4
	note G_2
	snd_vol_6
	note G_2
	snd_ret_length_off

Song08_Ch4:
	snd_duty12_env $71
	snd_call_4 B2_Sub_559B
	snd_call_8 B2_Sub_559B
	snd_call 10, B2_Sub_559B
	snd_call 38, B2_Sub_558A
	snd_call_8 B2_Sub_559B
	snd_jump_back Song08_Ch4

B2_Sub_558A:
	snd_env $61
	note NOISE_1, 4
	snd_env $21
	note NOISE_1, 4
	snd_env $41
	note NOISE_1, 4
	snd_env $21
	note NOISE_1, 4
	snd_ret

B2_Sub_559B:
	snd_env $61
	note NOISE_13, 4
	note NOISE_13, 8
	note NOISE_13, 4
	snd_env $44
	note NOISE_5, 8
	snd_env $61
	note NOISE_13, 4
	snd_env $51
	note NOISE_1, 4
	snd_env $53
	note NOISE_1, 4
	snd_env $61
	note NOISE_13, 8
	note NOISE_13, 4
	snd_env $44
	note NOISE_5, 16
	snd_ret

Song07_Ch1:
	rest 192
	rest 192
	snd_duty12_env $61
	snd_call_6 B2_Sub_5698
	snd_vibrato $01, $01, $01
	snd_duty50_env $37
	rest 9
	note E_4, 7
	snd_call_1 B2_Sub_57C6
	rest 12
	snd_duty25_env $72
	note A_3, 6
	snd_duty25_env $32
	note A_3, 6
	snd_duty25_env $23
	note A_3, 6
	snd_duty25_env $14
	note A_3, 6
	snd_duty25_env $72
	note G_3, 6
	snd_duty25_env $32
	note G_3, 6
	snd_duty25_env $23
	note G_3, 6
	snd_duty25_env $14
	note G_3, 6
	snd_duty25_env $72
	note F_3, 6
	snd_duty25_env $32
	note F_3, 6
	snd_duty25_env $23
	note F_3, 6
	snd_duty25_env $14
	note F_3, 6
	snd_duty25_env $72
	note E_3, 6
	snd_duty25_env $32
	note E_3, 6
	snd_duty25_env $23
	note E_3, 6
	snd_duty25_env $14
	note E_3, 6
	snd_duty25_env $72
	note D_3, 6
	snd_duty25_env $32
	note D_3, 6
	snd_duty25_env $72
	note F_3, 12
	note G_3, 8
	note A_3, 28
	note A_3, 24
	rest 192
	snd_call_2 B2_Sub_567B
	snd_call_1 B2_Sub_566A
	snd_duty50_env $82
	snd_call_1 B2_Sub_5647
	note F_4, 24
	snd_call_1 B2_Sub_566A
	snd_duty50_env $82
	snd_call_1 B2_Sub_5647
	note F_4, 24
	snd_call_1 B2_Sub_566A
	snd_jump_back Song07_Ch1
	snd_end	; never reached

B2_Sub_5647:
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
	note G_4, 12
	note D_4, 24
	rest 12
	note C_4, 12
	note F_4, 20
	note F_4, 16
	note C_4, 12
	snd_ret

B2_Sub_566A:
	snd_duty25_env $53
	note A#3, 12
	note A#3, 20
	note A_3, 16
	note A#3, 12
	note A#3, 12
	snd_duty25_env $55
	note C_4, 24
	snd_ret

B2_Sub_567B:
	snd_duty25_env $53
	note A_3, 12
	note A_3, 20
	note G_3, 16
	note F_3, 12
	note F_3, 20
	note D_3, 16
	note A_3, 12
	note A_3, 20
	note G_3, 16
	note F_3, 12
	note F_3, 12
	snd_duty25_env $55
	note D_3, 24
	snd_ret

B2_Sub_5698:
	snd_env $41
	note D_4, 2
	snd_env $22
	note C_4, 4
	note D_4, 6
	snd_env $41
	note A_4, 6
	snd_env $22
	note A_4, 6
	snd_env $41
	note G_4, 6
	snd_env $22
	note G_4, 2
	snd_env $41
	note A_4, 6
	snd_env $22
	note A_4, 6
	snd_env $41
	note E_4, 4
	snd_env $41
	note F_4, 2
	snd_env $22
	note E_4, 4
	note F_4, 6
	snd_env $41
	note F_4, 6
	snd_env $22
	note F_4, 6
	snd_env $41
	note F_4, 6
	snd_env $22
	note F_4, 2
	snd_env $41
	note G_4, 6
	snd_env $22
	note G_4, 6
	snd_env $41
	note C_4, 4
	snd_ret

Song07_Ch2:
	rest 192
	rest 192
	rest 192
	snd_duty50_env $72
	snd_vibrato_delay $01, $01, $02, $01
	snd_call_1 B2_Sub_57DD
	note D_3, 8
	note D_3, 4
	note C_3, 8
	note C_3, 4
	snd_call_1 B2_Sub_57DD
	note D_3, 8
	snd_duty50_env $62
	note D_4, 4
	note F#4, 4
	note A_4, 4
	note C_5, 4
	snd_duty50_env $63
	snd_call_1 B2_Sub_57C6
	note E_4, 16
	snd_duty25_env $72
	rest 12
	snd_duty25_env $72
	note D_4, 6
	snd_duty25_env $32
	note D_4, 6
	snd_duty25_env $23
	note D_4, 6
	snd_duty25_env $14
	note D_4, 6
	snd_duty25_env $72
	note C_4, 6
	snd_duty25_env $32
	note C_4, 6
	snd_duty25_env $23
	note C_4, 6
	snd_duty25_env $14
	note C_4, 6
	snd_duty25_env $72
	note A#3, 6
	snd_duty25_env $32
	note A#3, 6
	snd_duty25_env $23
	note A#3, 6
	snd_duty25_env $14
	note A#3, 6
	snd_duty25_env $72
	note A_3, 6
	snd_duty25_env $32
	note A_3, 6
	snd_duty25_env $23
	note A_3, 6
	snd_duty25_env $14
	note A_3, 6
	snd_duty25_env $72
	note G_3, 6
	snd_duty25_env $32
	note G_3, 6
	snd_duty25_env $72
	note A_3, 12
	note C_4, 8
	note D_4, 28
	note D_4, 24
	rest 192
	snd_call_2 B2_Sub_57A9
	snd_call_1 B2_Sub_5798
	snd_duty50_env $45
	snd_vibrato_delay $02, $01, $08, $03
	rest 9
	snd_call_1 B2_Sub_5647
	note F_4, 15
	snd_vibrato_off
	snd_call_1 B2_Sub_5798
	snd_duty50_env $45
	snd_vibrato_delay $02, $01, $08, $03
	rest 9
	snd_call_1 B2_Sub_5647
	note F_4, 15
	snd_vibrato_off
	snd_call_1 B2_Sub_5798
	snd_jump_back Song07_Ch2
	snd_end	; never reached

B2_Sub_5798:
	snd_duty25_env $53
	note G_3, 12
	note G_3, 20
	note F_3, 16
	note G_3, 12
	note G_3, 12
	snd_duty25_env $55
	note A_3, 24
	snd_ret

B2_Sub_57A9:
	snd_duty25_env $53
	note D_4, 12
	note D_4, 20
	note A#3, 16
	note A_3, 12
	note A_3, 20
	note G_3, 16
	note D_4, 12
	note D_4, 20
	note A#3, 16
	note A_3, 12
	note A_3, 12
	snd_duty25_env $55
	note G_3, 24
	snd_ret

B2_Sub_57C6:
	note A#4, 44
	note A_4, 4
	note A#4, 12
	note A_4, 12
	note F_4, 8
	note G_4, 16
	note A#4, 44
	note A_4, 4
	note A#4, 12
	note A_4, 12
	note F_4, 8
	snd_ret

B2_Sub_57DD:
	snd_env $72
	note D_3, 6
	snd_env $54
	note D_3, 6
	snd_env $72
	note D_3, 6
	snd_env $54
	note D_3, 6
	rest 72
	snd_env $72
	note D_3, 8
	note D_3, 4
	note F_3, 8
	note F_3, 4
	note D_3, 8
	note D_3, 4
	note G_3, 8
	note G_3, 4
	note D_3, 8
	note D_3, 4
	note F_3, 8
	note F_3, 4
	snd_ret

Song07_Ch3:
	snd_transpose_12
	snd_wave $20
	snd_vibrato $02, $01, $02
	snd_duty_env_len $E0, $40, $40
	snd_call_4 B2_Sub_58B5
	snd_call 5, B2_Sub_58B5
	snd_call_1 B2_Sub_58A4
	snd_call_2 B2_Sub_5893
	snd_call_1 B2_Sub_5876
	snd_call_6 B2_Sub_58B5
	snd_call_1 B2_Sub_5865
	snd_call_2 B2_Sub_5831
	snd_jump_back Song07_Ch3
	snd_end	; never reached

B2_Sub_5831:
	note A#2, 12
	note A#2, 12
	note A#2, 12
	note A#2, 8
	note A#2, 16
	note A#2, 12
	note A#2, 12
	note A_2, 12
	note G_2, 12
	note G_2, 12
	note G_2, 12
	note G_2, 8
	note G_2, 16
	note G_2, 12
	note G_2, 12
	note F#2, 12
	note F_2, 12
	note F_2, 12
	note F_2, 12
	note F_2, 8
	note F_2, 16
	note F_2, 12
	note F_2, 12
	note F_2, 12
	snd_call_1 B2_Sub_5865
	snd_ret

B2_Sub_5865:
	note D#2, 12
	note D#2, 12
	note F_2, 12
	note F_2, 12
	note G_2, 12
	note G_2, 12
	note A_2, 12
	note A_2, 12
	snd_ret

B2_Sub_5876:
	note D_3, 12
	note D_3, 12
	note C_3, 12
	note C_3, 12
	note A#2, 12
	note A#2, 12
	note A_2, 12
	note A_2, 12
	note G_2, 12
	note G_2, 12
	note A_2, 12
	note C_3, 8
	note D_2, 28
	note D_2, 24
	snd_ret

B2_Sub_5893:
	note G_2, 12
	note G_2, 12
	note A_2, 12
	note A_2, 12
	note A#2, 12
	note A#2, 12
	note C_3, 12
	note C_3, 12
	snd_ret

B2_Sub_58A4:
	note D_2, 12
	note D_2, 12
	note E_2, 12
	note E_2, 12
	note F_2, 12
	note F_2, 12
	note G_2, 12
	note F#2, 12
	snd_ret

B2_Sub_58B5:
	note D_2, 12
	note D_2, 12
	note E_2, 12
	note E_2, 12
	note F_2, 12
	note F_2, 12
	note G_2, 12
	note G_2, 12
	snd_ret

Song07_Ch4:
	snd_duty12_env $31
	snd_call_16 B2_Sub_596A
	snd_call 24, B2_Sub_596A
	snd_call_6 B2_Sub_5955
	snd_call_1 B2_Sub_593C
	snd_call 24, B2_Sub_596A
	snd_call_1 B2_Sub_591F
	snd_call 7, B2_Sub_58E6
	snd_call_1 B2_Sub_591F
	snd_jump_back Song07_Ch4
	snd_end	; never reached

B2_Sub_58E6:
	snd_env $72
	note NOISE_13, 8
	snd_env $41
	note NOISE_1, 4
	snd_env $72
	note NOISE_13, 8
	snd_env $41
	note NOISE_1, 4
	snd_env $63
	note NOISE_7, 8
	snd_env $41
	note NOISE_1, 4
	note NOISE_1, 8
	snd_env $72
	note NOISE_13, 4
	snd_env $41
	note NOISE_1, 8
	note NOISE_1, 4
	snd_env $72
	note NOISE_13, 8
	snd_env $41
	note NOISE_1, 4
	snd_env $63
	note NOISE_7, 8
	snd_env $41
	note NOISE_1, 4
	note NOISE_1, 8
	note NOISE_1, 4
	snd_ret

B2_Sub_591F:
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
	snd_env $61
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

B2_Sub_593C:
	snd_env $72
	note NOISE_13, 12
	note NOISE_13, 12
	snd_env $63
	note NOISE_7, 12
	note NOISE_7, 8
	note NOISE_7, 28
	note NOISE_7, 12
	snd_env $51
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_ret

B2_Sub_5955:
	snd_env $72
	note NOISE_13, 12
	snd_env $51
	note NOISE_1, 8
	note NOISE_1, 4
	snd_env $63
	note NOISE_7, 12
	snd_env $51
	note NOISE_1, 8
	note NOISE_1, 4
	snd_ret

B2_Sub_596A:
	snd_env $52
	note NOISE_1, 12
	snd_env $51
	note NOISE_1, 8
	note NOISE_1, 4
	snd_ret

Song06_Ch1:
	snd_duty25_env $72
	snd_vibrato $02, $01, $02
	snd_length_4
	note F_4
	note E_4
	snd_call_1 B2_Sub_5B78
	snd_env $73
	snd_call_6 B2_Sub_5B73
	snd_call_2 B2_Sub_5B6E

B2_Loop_5989:
	snd_vibrato $02, $01, $02
	snd_env $72
	snd_call_1 B2_Sub_5B22
	snd_env $73
	snd_call_8 B2_Sub_5B73
	snd_call_4 B2_Sub_5B6E
	snd_duty50_env $63
	snd_call_1 B2_Sub_5ACF
	snd_env $73
	snd_call_8 B2_Sub_5B69
	snd_call_1 B2_Sub_5A5E
	snd_duty50_env $63
	snd_call_1 B2_Sub_5A37
	note G_3, 16
	snd_call_1 B2_Sub_5A37
	note G_3, 16
	snd_vibrato_delay $01, $01, $01, $01
	snd_duty25_env $62
	snd_call_1 B2_Sub_5A0C
	snd_transpose_12
	snd_duty25_env $53
	snd_call_1 B2_Sub_5A0C
	snd_transpose $02
	snd_duty25_env $62
	snd_call_1 B2_Sub_5A0C
	snd_transpose_add $0C
	snd_duty25_env $53
	snd_call_1 B2_Sub_5A0C
	snd_transpose_0
	snd_duty50_env $63
	note A#4, 8
	note A#4, 4
	note A_4, 4
	note A#4, 4
	note A_4, 4
	note A#4, 4
	note C_5, 4
	note G_4, 8
	snd_duty25_env $52
	note E_5, 4
	note F_5, 4
	note E_5, 4
	note F_5, 4
	note E_5, 4
	note C_5, 4
	snd_duty50_env $63
	note B_4, 8
	note B_4, 4
	note C_5, 4
	note D_5, 4
	note B_4, 4
	note A_4, 4
	note G_4, 4
	note C_5, 16
	snd_duty25_env $73
	snd_call_4 B2_Sub_5B6E
	snd_jump_back B2_Loop_5989
	snd_end	; never reached

B2_Sub_5A0C:
	note G_4, 8
	note G_4, 4
	note E_4, 4
	note F#4, 8
	note B_4, 8
	note G_4, 8
	note G_4, 4
	note E_4, 4
	note F#4, 8
	note D_4, 8
	note G_4, 8
	note G_4, 4
	note E_4, 4
	note F#4, 4
	note A_4, 4
	note G_4, 4
	note F#4, 4
	note G_4, 8
	note G_4, 4
	note A_4, 4
	note F#4, 16
	snd_ret

B2_Sub_5A37:
	note D_3, 8
	note D_4, 4
	note C_4, 4
	note D_4, 8
	note A_3, 4
	note G_3, 4
	note A_3, 8
	note F_3, 4
	note E_3, 4
	note F_3, 8
	note G_3, 8
	note D_3, 8
	note D_4, 4
	note C_4, 4
	note D_4, 8
	note A_3, 4
	note G_3, 4
	note A_3, 8
	note C_4, 8
	snd_ret

B2_Sub_5A5E:
	snd_duty50_env $63
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note E_4, 4
	note F_4, 8
	note D_4, 8
	note C_4, 8
	note C_4, 4
	note A#3, 4
	note C_4, 4
	note A#3, 4
	note A_3, 4
	note A#3, 4
	note C_4, 8
	snd_duty12_env $63
	note A_4, 4
	note A#4, 4
	note A_4, 4
	note G_4, 4
	note F_4, 4
	note E_4, 4
	snd_duty50_env $63
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note E_4, 4
	note F_4, 8
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note E_4, 4
	note F_4, 8
	note D_4, 8
	note G_4, 4
	note E_4, 4
	note D#4, 4
	note E_4, 2
	note G_4, 2
	note A_4, 4
	note G_4, 4
	note F_4, 4
	note E_4, 4
	snd_ret

B2_Sub_5ACF:
	note A_4, 8
	note A_4, 4
	note G_4, 4
	note A_4, 8
	note A_4, 4
	note G_4, 4
	note A_4, 4
	note G_4, 4
	note A_4, 4
	note A#4, 4
	note C_5, 8
	note A_4, 8
	note F_4, 8
	note F_4, 4
	note E_4, 4
	note F_4, 8
	note F_4, 4
	note E_4, 4
	note F_4, 4
	note E_4, 4
	note F_4, 4
	note G_4, 4
	note A_4, 8
	note F_4, 8
	note A_4, 8
	note A_4, 4
	note G_4, 4
	note A_4, 8
	snd_length_4
	note A_4
	note G_4
	note A_4
	note G_4
	note A_4
	note A#4
	note C_5
	note A#4
	note A_4
	note G_4
	note F_4
	note E_4
	note F_4
	note G_4
	note A_4
	note G_4
	note F_4
	note G_4
	snd_length_off
	note A_4, 8
	note C_5, 8
	note A_4, 16
	snd_ret

B2_Sub_5B22:
	note F_4, 8
	note F_4, 4
	note E_4, 4
	note F_4, 8
	note F_4, 4
	note E_4, 4
	note F_4, 4
	note E_4, 4
	note F_4, 4
	note G_4, 4
	note A_4, 8
	note F_4, 8
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 8
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note C_4, 4
	note D_4, 4
	note E_4, 4
	note F_4, 8
	note D_4, 8
	note F_4, 8
	note F_4, 4
	note E_4, 4
	note F_4, 8
	snd_length_4
	note F_4
	note E_4
	note F_4
	note E_4
	note F_4
	note G_4
	note A_4
	note G_4
	note F_4
	note E_4
	snd_call_1 B2_Sub_5B78
	snd_ret

B2_Sub_5B69:
	note F_4, 2
	note C#4, 2
	snd_ret

B2_Sub_5B6E:
	note A#4, 2
	note G_4, 2
	snd_ret

B2_Sub_5B73:
	note C_5, 2
	note G_4, 2
	snd_ret

B2_Sub_5B78:
	note D_4
	note C_4
	note D_4
	note E_4
	note F_4
	note E_4
	note D_4
	note E_4
	snd_length_off
	note F_4, 8
	note A_4, 8
	note F_4, 16
	snd_ret

Song06_Ch2:
	snd_duty25_env $72
	snd_vibrato $01, $02, $02
	rest 8
	snd_length_8
	snd_call_1 B2_Sub_5CA5
	snd_env $30
	note E_4, 32

B2_Loop_5B98:
	snd_length_8
	snd_call_1 B2_Sub_5C98
	snd_length_off
	snd_env $30
	note E_4, 48
	snd_length_8
	snd_call_1 B2_Sub_5C98
	snd_length_off
	snd_env $30
	note A_3, 32
	snd_length_8
	snd_call_1 B2_Sub_5C76
	snd_length_off
	snd_duty50_env $37
	rest 9
	snd_call_1 B2_Sub_5A37
	note G_3, 16
	snd_call_1 B2_Sub_5A37
	note G_3, 7
	snd_duty12_env $41
	snd_length_2
	snd_call_4 B2_Sub_5C17
	snd_transpose $02
	snd_call_4 B2_Sub_5C17
	snd_transpose_0
	snd_length_off
	snd_duty25_env $51
	note G_3, 8
	snd_env $71
	note G_3, 4
	note G_3, 4
	snd_env $51
	note G_3, 8
	snd_env $71
	note G_3, 4
	note G_3, 4
	snd_env $51
	note C_4, 8
	snd_env $71
	note C_4, 4
	note C_4, 4
	snd_env $51
	note C_4, 8
	snd_env $71
	note C_4, 4
	note C_4, 4
	snd_env $51
	note G_3, 8
	snd_env $71
	note G_3, 4
	note G_3, 4
	snd_env $51
	note G_3, 8
	snd_env $71
	note G_3, 4
	note G_3, 4
	snd_env $51
	note C_4, 8
	snd_env $71
	note C_4, 4
	note C_4, 4
	snd_env $30
	note E_4, 16
	snd_jump_back B2_Loop_5B98
	snd_end	; never reached

B2_Sub_5C17:
	rest
	snd_env $23
	note G_3
	snd_env $61
	note B_3
	snd_env $23
	rest
	snd_env $61
	note E_4
	snd_env $23
	note B_3
	snd_env $61
	note G_4
	snd_env $23
	note E_4
	snd_env $61
	note F#4
	snd_env $23
	note G_4
	snd_env $61
	note G_4
	snd_env $23
	note F#4
	snd_env $61
	note F#4
	snd_env $23
	note G_4
	snd_env $61
	note D_4
	snd_env $23
	note F#4
	snd_env $61
	note B_3
	snd_env $23
	note D_4
	snd_env $61
	note E_4
	snd_env $23
	note B_3
	snd_env $61
	note D_4
	snd_env $23
	note E_4
	snd_env $61
	note B_3
	snd_env $23
	note D_4
	snd_env $61
	note A_3
	snd_env $23
	note B_3
	snd_env $61
	note B_3
	snd_env $23
	note A_3
	snd_env $61
	note A_3
	snd_env $23
	note B_3
	snd_env $61
	note G_3
	snd_env $23
	note A_3
	snd_ret

B2_Sub_5C76:
	snd_call_4 B2_Sub_5CC0
	snd_call_4 B2_Sub_5CB2
	snd_call_4 B2_Sub_5CC0
	snd_env $51
	note B_3
	snd_env $72
	note B_3
	snd_env $51
	note B_3
	snd_env $72
	note B_3
	snd_env $51
	note C_4
	snd_env $72
	note C_4
	snd_env $51
	note C#4
	snd_env $72
	note C#4
	snd_ret

B2_Sub_5C98:
	snd_call_4 B2_Sub_5CB2
	snd_call_4 B2_Sub_5CC0
	snd_call_4 B2_Sub_5CB2
	snd_call_1 B2_Sub_5CA5
	snd_ret

B2_Sub_5CA5:
	snd_call_1 B2_Sub_5CC0
	snd_call_1 B2_Sub_5CB9
	snd_call_1 B2_Sub_5CB2
	snd_length_off
	note F_3, 16
	snd_ret

B2_Sub_5CB2:
	snd_env $51
	note F_3
	snd_env $72
	note F_3
	snd_ret

B2_Sub_5CB9:
	snd_env $51
	note C_4
	snd_env $72
	note C_4
	snd_ret

B2_Sub_5CC0:
	snd_env $51
	note A#3
	snd_env $72
	note A#3
	snd_ret

Song06_Ch3:
	snd_transpose_12
	snd_wave $70
	snd_vibrato $02, $01, $02
	snd_vol_4
	snd_duty_env_len $D8, $40, $40
	snd_length_8
	rest
	snd_call_1 B2_Sub_5D75
	snd_duty_env_len $40, $40, $80
	note C_3, 32

B2_Loop_5CDE:
	snd_duty_env_len $D8, $40, $40
	snd_length_8
	snd_call_1 B2_Sub_5D68
	snd_length_off
	snd_duty_env_len $40, $40, $80
	note C_3, 48
	snd_duty_env_len $D8, $40, $40
	snd_length_8
	snd_call_1 B2_Sub_5D68
	snd_length_off
	snd_duty_env_len $40, $40, $80
	note F_2, 32
	snd_duty_env_len $D8, $40, $40
	snd_length_8
	snd_call_1 B2_Sub_5D56
	snd_length_off
	snd_duty_env_len $40, $40, $80
	note D_2, 128
	note D_2, 128
	snd_duty_env_len $D0, $40, $40
	snd_call 32, B2_Sub_5D53
	snd_call 32, B2_Sub_5D50
	snd_duty_env_len $DA, $40, $40
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note C_3, 8
	note C_3, 4
	note C_3, 4
	note C_3, 8
	note C_3, 4
	note C_3, 4
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note G_2, 8
	note G_2, 4
	note G_2, 4
	note C_3, 8
	note C_3, 4
	note C_3, 4
	snd_duty_env_len $40, $40, $80
	note C_3, 16
	snd_jump_back B2_Loop_5CDE
	snd_end	; never reached

B2_Sub_5D50:
	note F#2, 8
	snd_ret

B2_Sub_5D53:
	note E_2, 8
	snd_ret

B2_Sub_5D56:
	snd_call_4 B2_Sub_5D82
	snd_call_4 B2_Sub_5D88
	snd_call_4 B2_Sub_5D82
	note B_2
	note G_3
	note B_2
	note G_3
	note C_3
	note G_3
	note C#3
	note A_3
	snd_ret

B2_Sub_5D68:
	snd_call_4 B2_Sub_5D88
	snd_call_4 B2_Sub_5D82
	snd_call_4 B2_Sub_5D88
	snd_call_1 B2_Sub_5D75
	snd_ret

B2_Sub_5D75:
	snd_call_1 B2_Sub_5D82
	snd_call_1 B2_Sub_5D85
	snd_call_1 B2_Sub_5D88
	snd_length_off
	note C_3, 16
	snd_ret

B2_Sub_5D82:
	note A#2
	note F_3
	snd_ret

B2_Sub_5D85:
	note C_3
	note G_3
	snd_ret

B2_Sub_5D88:
	note F_2
	note C_3
	snd_ret

Song06_Ch4:
	snd_duty12_env $00
	rest 8
	snd_call_1 B2_Sub_5DDF
	snd_env $31
	snd_call 32, B2_Sub_5DFE

B2_Loop_5D98:
	snd_call_3 B2_Sub_5DBF
	snd_call_1 B2_Sub_5DDF
	snd_env $31
	snd_call 48, B2_Sub_5DFE
	snd_call_3 B2_Sub_5DBF
	snd_call_1 B2_Sub_5DDF
	snd_env $31
	snd_call 32, B2_Sub_5DFE
	snd_call_4 B2_Sub_5DBF
	snd_call_4 B2_Sub_5DBF
	snd_call_8 B2_Sub_5DBF
	snd_call_2 B2_Sub_5DBF
	snd_jump_back B2_Loop_5D98
	snd_end	; never reached

B2_Sub_5DBF:
	snd_env $51
	note NOISE_8, 8
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 8
	snd_env $31
	snd_call_8 B2_Sub_5DFE
	snd_env $51
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 8
	note NOISE_8, 4
	note NOISE_8, 4
	snd_ret

B2_Sub_5DDF:
	snd_env $51
	note NOISE_8, 8
	note NOISE_8, 4
	note NOISE_8, 4
	note NOISE_8, 8
	note NOISE_8, 4
	snd_env $41
	note NOISE_5, 1
	note NOISE_5, 1
	note NOISE_5, 1
	note NOISE_5, 1
	snd_env $51
	note NOISE_8, 8
	note NOISE_8, 8
	note NOISE_8, 16
	snd_ret

B2_Sub_5DFE:
	note NOISE_5, 1
	snd_ret

Song05_Ch1:
	snd_vibrato_delay $01, $01, $01, $02
	snd_duty25_env $92
	note F_4, 8
	note G_4, 8
	note F_4, 8
	note D_4, 8
	note D#4, 8
	note G_4, 8
	note F_4, 8
	note C_4, 8
	note A#3, 8
	snd_duty50_env $92
	note D_5, 4
	note D#5, 4
	note F_5, 4
	note G_5, 4
	note A#5, 4
	note C_6, 4
	snd_duty50_env $94
	note D_6, 22
	snd_duty50_env $1F
	note D_6, 89
	rest 4
	snd_tempo $A0
	snd_call_1 B2_Sub_5E38
	snd_end

B2_Sub_5E38:
	snd_duty25_env $31
	snd_call_1 B2_Sub_40FC
	note F_4, 8
	note G_4, 8
	snd_ret

Song05_Ch2:
	snd_vibrato_delay $01, $01, $02, $02
	rest 7
	snd_duty25_env $53
	note F_4, 8
	note G_4, 8
	note F_4, 8
	note D_4, 8
	note D#4, 8
	note G_4, 8
	note F_4, 8
	note C_4, 8
	note A#3, 8
	snd_duty50_env $45
	note D_5, 4
	note D#5, 4
	note F_5, 4
	note G_5, 4
	note A#5, 1
	snd_duty50_env $94
	note A#5, 22
	snd_duty50_env $1F
	note A#5, 89
	rest 4
	snd_transpose_add $F4
	snd_call_1 B2_Sub_5E79
	snd_end

B2_Sub_5E79:
	snd_call_2 B2_Sub_5E7D
	snd_ret

B2_Sub_5E7D:
	snd_duty25_env $41
	note D_4, 4
	snd_duty12_env $41
	note D_4, 4
	snd_duty50_env $41
	note D_4, 4
	snd_duty25_env $41
	note D_5, 8
	snd_duty50_env $41
	note D_4, 8
	snd_duty25_env $41
	note D_4, 4
	snd_duty12_env $41
	note D_4, 4
	snd_duty50_env $41
	note D_4, 4
	snd_duty25_env $41
	note D_4, 4
	snd_duty12_env $41
	note D_5, 8
	snd_duty25_env $41
	note D_4, 4
	snd_duty50_env $41
	note D_5, 4
	snd_duty12_env $41
	note D_4, 4
	snd_ret

Song05_Ch3:
	snd_duty_env_len $E8, $40, $80
	snd_transpose_12
	snd_wave $20
	snd_vibrato_delay $01, $01, $02, $02
	note D_4, 8
	note D#4, 8
	note D_4, 8
	note A#3, 8
	note C_4, 8
	note D#4, 8
	note D_4, 8
	note A_3, 8
	snd_duty_env_len $E0, $40, $80
	note D_4, 32
	snd_duty_env_len $C0, $30, $80
	note A#2, 12
	note F_2, 13
	note A#2, 14
	note F_2, 15
	note A#2, 16
	note F_2, 17
	note A#2, 24
	rest 4
	snd_wave $20
	snd_duty_env_len $E0, $40, $40
	snd_transpose_12
	snd_call_1 B2_Sub_5EF5
	note D_2, 24
	snd_end

B2_Sub_5EF5:
	snd_call_1 B2_Sub_5EF9
	snd_ret

B2_Sub_5EF9:
	note D_2, 4
	note D_2, 20
	rest 16
	note D_2, 8
	note C_2, 8
	note C#2, 8
	note C_2, 16
	note D_2, 8
	rest 24
	note G_2, 8
	note F_2, 8
	snd_ret

Song05_Ch4:
	rest 118
	rest 89
	rest 4
	snd_env $A5
	note NOISE_14, 16
	snd_call_1 B2_Sub_5F1E
	snd_end

B2_Sub_5F1E:
	snd_call_1 B2_Sub_5F35
	snd_call_1 B2_Sub_5F64
	snd_env $A3
	note NOISE_14, 16
	snd_env $37
	note NOISE_14, 16
	snd_env $27
	note NOISE_14, 16
	snd_env $17
	note NOISE_14, 16
	snd_ret

B2_Sub_5F35:
	snd_env $72
	note NOISE_5, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $41
	note NOISE_2, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $72
	note NOISE_5, 8
	snd_env $42
	note NOISE_2, 4
	snd_env $61
	note NOISE_5, 4
	snd_env $81
	note NOISE_14, 8
	note NOISE_14, 8
	snd_env $72
	note NOISE_5, 8
	snd_env $81
	note NOISE_14, 8
	snd_env $41
	note NOISE_2, 8
	snd_ret

B2_Sub_5F64:
	snd_env $81
	note NOISE_14, 8
	snd_env $72
	note NOISE_5, 8
	snd_env $44
	note NOISE_2, 8
	snd_ret

Song04_Ch1:
	rest 1
	snd_vibrato_delay $01, $01, $05, $02
	rest 3

B2_Loop_5F7A:
	snd_call_1 B2_Sub_6068
	snd_vibrato_delay $01, $02, $03, $01
	snd_call_1 B2_Sub_6025
	snd_vibrato_off
	snd_duty25_env $72
	snd_call_1 B2_Sub_5FC2
	snd_duty50_env $72
	snd_vibrato_delay $01, $01, $05, $02
	snd_call_1 B2_Sub_5F9B
	note C_5, 8
	note B_4, 8
	snd_jump_back B2_Loop_5F7A

B2_Sub_5F9B:
	note F_4, 4
	note F_4, 4
	note A_4, 10
	note G_4, 11
	note F_4, 11
	note F_4, 24
	note F_4, 4
	note F_4, 4
	note F_4, 10
	note G_4, 11
	note A_4, 11
	note G_4, 16
	note G_4, 48
	note G#4, 8
	note E_4, 8
	note B_4, 8
	note G#4, 8
	note E_5, 8
	note D_5, 8
	snd_ret

B2_Sub_5FC2:
	rest 24
	note F_4, 4
	note F_4, 4
	note A_4, 10
	note G_4, 11
	note F_4, 11
	note F_4, 24
	note F_4, 4
	note F_4, 4
	note F_4, 10
	note G_4, 11
	note A_4, 11
	note G_4, 24
	note G_4, 4
	note G_4, 4
	note G_4, 10
	note F_4, 11
	note E_4, 11
	note E_4, 24
	note E_4, 4
	note E_4, 4
	note E_4, 10
	note F_4, 11
	note G_4, 11
	note A_4, 24
	note F_4, 4
	note E_4, 4
	note F_4, 10
	note G_4, 11
	note A_4, 11
	note D_4, 24
	note D_4, 4
	note D_4, 4
	note A#4, 10
	note A_4, 11
	note F_4, 11
	note G_4, 24
	note G_4, 4
	note G_4, 4
	note G_4, 10
	note A_4, 11
	note A#4, 11
	note A_4, 24
	note A_4, 4
	note A_4, 4
	note C#5, 10
	note D_5, 11
	note E_5, 11
	note F_5, 24
	snd_ret

B2_Sub_6025:
	snd_duty50_env $72
	note E_5, 4
	note F_5, 4
	snd_duty50_env $67
	note E_5, 88
	snd_duty50_env $72
	note E_5, 4
	note F_5, 4
	snd_duty50_env $64
	note E_5, 10
	note D_5, 11
	note G_4, 11
	snd_duty50_env $67
	note A_4, 120
	snd_duty50_env $72
	note E_5, 4
	note F_5, 4
	snd_duty50_env $67
	note D_5, 56
	snd_duty50_env $72
	note D_5, 4
	note E_5, 4
	snd_duty50_env $67
	note C_5, 24
	snd_duty50_env $72
	note C_5, 4
	note B_4, 4
	snd_duty50_env $64
	note C_5, 10
	note D_5, 11
	note E_5, 11
	snd_duty50_env $67
	note E_5, 128
	snd_ret

B2_Sub_6068:
	snd_call_1 B2_Sub_60BE
	snd_transpose_add $FF
	snd_call_1 B2_Sub_60BE
	snd_transpose_add $01
	snd_call_1 B2_Sub_60BE
	snd_transpose_add $FF
	snd_call_1 B2_Sub_60DD
	snd_transpose_0
	snd_duty50_env $72
	note E_4, 4
	note F_4, 4
	snd_duty50_env $67
	note E_4, 88
	snd_duty50_env $72
	note E_4, 4
	note F_4, 4
	snd_duty50_env $64
	note E_4, 10
	note D_4, 11
	note G_3, 11
	snd_duty50_env $67
	note A_3, 120
	snd_duty50_env $72
	note E_4, 4
	note F_4, 4
	snd_duty50_env $67
	note D_4, 56
	snd_duty50_env $72
	note D_4, 4
	note E_4, 4
	snd_duty50_env $67
	note C_4, 24
	snd_duty50_env $72
	note C_4, 4
	note B_3, 4
	snd_duty50_env $64
	note C_4, 10
	note D_4, 11
	note E_4, 11
	snd_duty50_env $67
	note E_4, 120
	snd_ret

B2_Sub_60BE:
	snd_duty25_env $71
	note C_4, 8
	note C_4, 8
	snd_duty25_env $33
	note C_4, 8
	snd_duty25_env $71
	note C_4, 8
	snd_duty25_env $33
	note C_4, 8
	snd_duty25_env $71
	note C_4, 8
	snd_duty25_env $33
	note C_4, 8
	snd_duty25_env $71
	note C_4, 8
	snd_ret

B2_Sub_60DD:
	snd_duty25_env $71
	note C_4, 8
	note C_4, 8
	snd_duty25_env $33
	note C_4, 8
	snd_duty25_env $71
	note C_4, 8
	snd_duty25_env $33
	note C_4, 8
	snd_duty25_env $71
	note C_4, 8
	snd_duty25_env $33
	note C_4, 8
	snd_ret

Song04_Ch2:
	rest 2
	snd_vibrato_delay $01, $02, $06, $02
	rest 2

B2_Loop_6101:
	snd_call_1 B2_Sub_622A
	snd_vibrato_off
	snd_call_4 B2_Sub_61E9
	snd_call_1 B2_Sub_6168
	snd_call_1 B2_Sub_61E9
	snd_call_1 B2_Sub_6127
	snd_vibrato_off
	snd_duty25_env $44
	rest 11
	snd_call_1 B2_Sub_5FC2
	snd_duty50_env $44
	snd_vibrato_delay $01, $02, $06, $02
	snd_call_1 B2_Sub_5F9B
	note C_5, 5
	snd_jump_back B2_Loop_6101

B2_Sub_6127:
	snd_env $71
	note E_4, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note C_4, 4
	snd_env $32
	note E_4, 4
	snd_env $71
	note B_3, 4
	snd_env $32
	note C_4, 4
	snd_env $61
	note D_4, 4
	snd_env $22
	note B_3, 4
	snd_env $61
	note G_4, 4
	snd_env $22
	note D_4, 4
	snd_env $51
	note B_4, 4
	snd_env $22
	note G_4, 4
	snd_env $51
	note D_5, 4
	snd_env $22
	note B_4, 4
	snd_env $41
	note G_5, 4
	snd_env $12
	note D_5, 4
	snd_ret

B2_Sub_6168:
	snd_env $71
	note D_4, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note B_3, 4
	snd_env $32
	note D_4, 4
	snd_env $71
	note G#3, 4
	snd_env $32
	note B_3, 4
	snd_env $71
	note B_3, 4
	snd_env $32
	note G#3, 4
	snd_env $71
	note G#3, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note E_3, 4
	snd_env $32
	note G#3, 4
	snd_env $71
	note D_3, 4
	snd_env $32
	note E_3, 4
	snd_env $71
	note E_3, 4
	snd_env $32
	note D_3, 4
	snd_env $71
	note A_3, 4
	snd_env $32
	note E_3, 4
	snd_env $71
	note F_3, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note A_3, 4
	snd_env $32
	note F_3, 4
	snd_env $71
	note C_4, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note A_3, 4
	snd_env $32
	note C_4, 4
	snd_env $71
	note C_4, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note D_4, 4
	snd_env $32
	note C_4, 4
	snd_env $71
	note C_4, 4
	snd_env $32
	note D_4, 4
	snd_ret

B2_Sub_61E9:
	snd_duty12_env $71
	note E_4, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note C_4, 4
	snd_env $32
	note E_4, 4
	snd_env $71
	note B_3, 4
	snd_env $32
	note C_4, 4
	snd_env $71
	note C_4, 4
	snd_env $32
	note B_3, 4
	snd_env $71
	note B_3, 4
	snd_env $32
	note C_4, 4
	snd_env $71
	note A_3, 4
	snd_env $32
	note B_3, 4
	snd_env $71
	note E_3, 4
	snd_env $32
	note A_3, 4
	snd_env $71
	note A_3, 4
	snd_env $32
	note E_3, 4
	snd_ret

B2_Sub_622A:
	snd_transpose_add $FD
	snd_call_3 B2_Sub_60BE
	snd_call_1 B2_Sub_60DD
	snd_transpose_0
	rest 9
	snd_duty50_env $33
	note E_4, 4
	note F_4, 4
	snd_duty50_env $37
	note E_4, 88
	snd_duty50_env $33
	note E_4, 4
	note F_4, 4
	snd_duty50_env $33
	note E_4, 10
	note D_4, 11
	note G_3, 11
	snd_duty50_env $37
	note A_3, 120
	snd_duty50_env $33
	note E_4, 4
	note F_4, 4
	snd_duty50_env $37
	note D_4, 56
	snd_duty50_env $33
	note D_4, 4
	note E_4, 4
	snd_duty50_env $37
	note C_4, 24
	snd_duty50_env $33
	note C_4, 4
	note B_3, 4
	snd_duty50_env $35
	note C_4, 10
	note D_4, 11
	note E_4, 11
	snd_duty50_env $37
	note E_4, 119
	snd_ret

Song04_Ch3:
	rest 1
	snd_duty_env_len $E2, $40, $40
	rest 1
	snd_transpose_0
	rest 1
	snd_wave $30
	rest 1

B2_Loop_6287:
	snd_call_8 B2_Sub_63E9
	snd_call_1 B2_Sub_63A8
	snd_call_1 B2_Sub_63E9
	snd_call_1 B2_Sub_638B
	snd_call_4 B2_Sub_63E9
	snd_call_1 B2_Sub_63A8
	snd_call_1 B2_Sub_63E9
	snd_call_1 B2_Sub_638B
	snd_call_1 B2_Sub_6334
	snd_call_1 B2_Sub_6309
	snd_call_1 B2_Sub_6334
	snd_call_1 B2_Sub_62DE
	snd_call_1 B2_Sub_6334
	snd_call_1 B2_Sub_62B3
	snd_jump_back B2_Loop_6287

B2_Sub_62B3:
	snd_duty_env_len $E2, $40, $40
	note C_3, 8
	note C#3, 8
	note D_3, 8
	snd_duty_env_len $E2, $40, $40
	note E_3, 8
	note E_3, 8
	note B_2, 8
	snd_duty_env_len $D8, $40, $40
	note E_3, 8
	snd_duty_env_len $D8, $60, $40
	note E_3, 8
	snd_duty_env_len $E2, $40, $40
	note E_3, 8
	note B_2, 8
	note G#2, 8
	snd_ret

B2_Sub_62DE:
	snd_duty_env_len $E2, $40, $40
	note C_3, 8
	note E_3, 8
	note C_3, 8
	snd_duty_env_len $E2, $40, $40
	note C#3, 8
	note C#3, 8
	note E_3, 8
	snd_duty_env_len $D8, $40, $40
	note C#3, 8
	snd_duty_env_len $D8, $60, $40
	note C#3, 8
	snd_duty_env_len $E2, $40, $40
	note C#3, 8
	note E_3, 8
	note C#3, 8
	snd_ret

B2_Sub_6309:
	snd_duty_env_len $E2, $40, $40
	note C_3, 8
	note E_3, 8
	note G_2, 8
	snd_duty_env_len $E2, $40, $40
	note A_2, 8
	note A_2, 8
	note C#3, 8
	snd_duty_env_len $D8, $40, $40
	note A_2, 8
	snd_duty_env_len $D8, $60, $40
	note A_2, 8
	snd_duty_env_len $E2, $40, $40
	note A_2, 8
	note C#3, 8
	note A_2, 8
	snd_ret

B2_Sub_6334:
	snd_duty_env_len $E2, $40, $40
	note D_3, 8
	note D_3, 8
	note F_3, 8
	snd_duty_env_len $D8, $40, $40
	note D_3, 8
	snd_duty_env_len $D8, $60, $40
	note D_3, 8
	snd_duty_env_len $E2, $40, $40
	note D_3, 8
	note F_3, 8
	note A_2, 8
	snd_duty_env_len $E2, $40, $40
	note A#2, 8
	note A#2, 8
	note D_3, 8
	snd_duty_env_len $D8, $40, $40
	note A#2, 8
	snd_duty_env_len $D8, $60, $40
	note A#2, 8
	snd_duty_env_len $E2, $40, $40
	note A#2, 8
	note D_3, 8
	note A#2, 8
	snd_duty_env_len $E2, $40, $40
	note C_3, 8
	note C_3, 8
	note E_3, 8
	snd_duty_env_len $D8, $40, $40
	note C_3, 8
	snd_duty_env_len $D8, $60, $40
	note C_3, 8
	snd_ret

B2_Sub_638B:
	snd_duty_env_len $E2, $40, $40
	note A_2, 8
	snd_duty_env_len $E2, $60, $40
	note A_2, 8
	snd_duty_env_len $E2, $40, $40
	note G_2, 8
	snd_duty_env_len $E2, $60, $40
	note G_2, 8
	note G_2, 16
	note G_2, 16
	snd_ret

B2_Sub_63A8:
	snd_duty_env_len $E2, $40, $40
	note E_2, 8
	note E_2, 8
	note E_2, 8
	snd_duty_env_len $D8, $40, $40
	note E_2, 8
	snd_duty_env_len $D8, $60, $40
	note E_2, 8
	snd_duty_env_len $E2, $40, $40
	note E_2, 8
	note D_2, 8
	note E_2, 8
	snd_duty_env_len $E2, $40, $40
	note F_2, 8
	note F_2, 8
	note F_2, 8
	snd_duty_env_len $D8, $40, $40
	note F_2, 8
	snd_duty_env_len $D8, $60, $40
	note F_2, 8
	snd_duty_env_len $E2, $40, $40
	note E_2, 8
	note F_2, 8
	note G_2, 8
	snd_ret

B2_Sub_63E9:
	snd_duty_env_len $E2, $40, $40
	note A_2, 8
	note A_2, 8
	note C_3, 8
	snd_duty_env_len $D8, $40, $40
	note A_2, 8
	snd_duty_env_len $D8, $60, $40
	note A_2, 8
	snd_duty_env_len $E2, $40, $40
	note A_2, 8
	note C_3, 8
	note G_2, 8
	snd_ret

Song04_Ch4:
	rest 3
	snd_duty12_env $71
	rest 1

B2_Loop_6410:
	snd_call 11, B2_Sub_643F
	snd_call_1 B2_Sub_6424
	snd_call 7, B2_Sub_643F
	snd_call_1 B2_Sub_6424
	snd_call 12, B2_Sub_643F
	snd_jump_back B2_Loop_6410

B2_Sub_6424:
	snd_env $71
	note NOISE_13, 8
	snd_env $32
	note NOISE_13, 8
	snd_env $53
	note NOISE_7, 16
	snd_env $33
	note NOISE_7, 16
	snd_env $23
	note NOISE_7, 8
	snd_env $51
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

B2_Sub_643F:
	snd_env $71
	note NOISE_13, 8
	note NOISE_13, 8
	snd_env $53
	note NOISE_7, 8
	snd_env $71
	note NOISE_13, 16
	note NOISE_13, 8
	snd_env $53
	note NOISE_7, 8
	snd_env $35
	note NOISE_2, 8
	snd_ret

Song03_Ch1:
	snd_duty50_env $41
	snd_call_1 B2_Sub_6599
	snd_env $61
	snd_call_1 B2_Sub_6599
	snd_env $81
	snd_call_1 B2_Sub_6599
	snd_env $61
	snd_call_1 B2_Sub_6599
	snd_env $41
	snd_call_1 B2_Sub_6588
	snd_env $61
	snd_call_1 B2_Sub_6588
	snd_env $41
	note D#5, 8
	note D_5, 8
	note G_4, 8
	note A#4, 8
	snd_duty12_env $51
	note A#2, 3
	note C_3, 3
	note D_3, 3
	note D#3, 3
	note F_3, 3
	note G_3, 3
	note A#3, 3
	note C_4, 3
	note A#3, 3
	note C_4, 3
	note D_4, 3
	note D#4, 3
	note F_4, 3
	note G_4, 3
	note A#4, 3
	note C_5, 3
	note A#4, 3
	note C_5, 3
	note D_5, 3
	note D#5, 3
	note F_5, 3
	note G_5, 3
	note A#5, 3
	note C_6, 3
	note A#5, 3
	note C_6, 3
	note D_6, 3
	note D#6, 3
	note F_6, 3
	note G_6, 3
	note A#6, 3
	note $BD, 3
	snd_duty12_env $41
	note A#6, 3
	note G_6, 3
	note F_6, 3
	note D#6, 3
	note D_6, 3
	note G_6, 3
	note F_6, 3
	note D#6, 3
	note D_6, 3
	note C_6, 3
	note A#5, 2
	snd_duty12_env $67
	snd_transpose_12
	snd_call_1 B2_Sub_65CF
	snd_duty50_env $67
	snd_call_1 B2_Sub_65AA
	snd_vibrato_off
	snd_duty25_env $62
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	snd_duty25_env $42
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	rest 64
	snd_duty25_env $62
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	snd_duty25_env $42
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	rest 64
	snd_duty50_env $41
	snd_call_1 B2_Sub_6577
	snd_env $61
	snd_call_1 B2_Sub_6577
	snd_env $81
	snd_call_1 B2_Sub_6577
	snd_env $61
	snd_call_1 B2_Sub_6577
	snd_env $41
	snd_call_1 B2_Sub_6566
	snd_env $61
	snd_call_1 B2_Sub_6566
	snd_env $81
	snd_call_1 B2_Sub_6566
	snd_env $61
	snd_call_1 B2_Sub_6566
	snd_env $41
	snd_call_1 B2_Sub_6577
	snd_env $61
	snd_call_1 B2_Sub_6577
	snd_env $81
	snd_call_1 B2_Sub_6577
	snd_env $61
	snd_call_1 B2_Sub_6577
	snd_env $41
	snd_call_1 B2_Sub_6566
	snd_env $61
	snd_call_1 B2_Sub_6566
	snd_env $81
	snd_call_1 B2_Sub_6566
	snd_env $61
	snd_call_1 B2_Sub_6566
	snd_jump Song03_Ch1
	snd_end	; never reached

B2_Sub_6566:
	note C_5, 8
	note A#4, 8
	note D#4, 8
	note F_4, 8
	note G#4, 8
	note G_4, 8
	note D#4, 8
	note C_4, 8
	snd_ret

B2_Sub_6577:
	note D_5, 8
	note D#5, 8
	note A#4, 8
	note G_4, 8
	note D_5, 8
	note D#5, 8
	note A#4, 8
	note G_4, 8
	snd_ret

B2_Sub_6588:
	note D#5, 8
	note D_5, 8
	note G_4, 8
	note A#4, 8
	note C_5, 8
	note A#4, 8
	note D_4, 8
	note F_4, 8
	snd_ret

B2_Sub_6599:
	note G#4, 8
	note G_4, 8
	note C_4, 8
	note D#4, 8
	note G#4, 8
	note G_4, 8
	note A#4, 8
	note F_4, 8
	snd_ret

B2_Sub_65AA:
	snd_transpose_add $F4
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
	snd_ret

B2_Sub_65CF:
	snd_vibrato_delay $02, $01, $03, $06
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
	snd_ret

Song03_Ch2:
	rest 12

B2_Loop_662F:
	snd_duty50_env $16
	snd_call_1 B2_Sub_6599
	snd_env $25
	snd_call_1 B2_Sub_6599
	snd_env $34
	snd_call_1 B2_Sub_6599
	snd_env $25
	snd_call_1 B2_Sub_6599
	snd_env $25
	snd_call_1 B2_Sub_6588
	snd_env $34
	snd_call_1 B2_Sub_6588
	snd_env $25
	note D#5, 8
	note D_5, 8
	note G_4, 8
	note A#4, 8
	snd_duty12_env $33
	note A#2, 3
	note C_3, 3
	note D_3, 3
	note D#3, 3
	note F_3, 3
	note G_3, 3
	note A#3, 3
	note C_4, 3
	note A#3, 3
	note C_4, 3
	note D_4, 3
	note D#4, 3
	note F_4, 3
	note G_4, 3
	note A#4, 3
	note C_5, 3
	note A#4, 3
	note C_5, 3
	note D_5, 3
	note D#5, 3
	note F_5, 3
	note G_5, 3
	note A#5, 3
	note C_6, 3
	note A#5, 3
	note C_6, 3
	note D_6, 3
	note D#6, 3
	note F_6, 3
	note G_6, 3
	note A#6, 3
	note $BD, 3
	snd_duty12_env $24
	note A#6, 3
	note G_6, 3
	note F_6, 3
	note D#6, 3
	note D_6, 3
	note G_6, 3
	note F_6, 3
	note D#6, 3
	note D_6, 3
	note C_6, 3
	note A#5, 2
	snd_duty12_env $28
	snd_transpose_12
	snd_call_1 B2_Sub_65CF
	snd_duty50_env $28
	snd_call_1 B2_Sub_65AA
	snd_vibrato_off
	snd_duty25_env $33
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	snd_duty25_env $24
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	rest 64
	snd_duty25_env $33
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	snd_duty25_env $24
	note A#5, 8
	note A#4, 8
	note A#5, 8
	note A#4, 8
	rest 64
	snd_duty50_env $16
	snd_call_1 B2_Sub_6577
	snd_env $25
	snd_call_1 B2_Sub_6577
	snd_env $34
	snd_call_1 B2_Sub_6577
	snd_env $25
	snd_call_1 B2_Sub_6577
	snd_env $16
	snd_call_1 B2_Sub_6566
	snd_env $25
	snd_call_1 B2_Sub_6566
	snd_env $34
	snd_call_1 B2_Sub_6566
	snd_env $25
	snd_call_1 B2_Sub_6566
	snd_env $16
	snd_call_1 B2_Sub_6577
	snd_env $25
	snd_call_1 B2_Sub_6577
	snd_env $34
	snd_call_1 B2_Sub_6577
	snd_env $25
	snd_call_1 B2_Sub_6577
	snd_env $16
	snd_call_1 B2_Sub_6566
	snd_env $25
	snd_call_1 B2_Sub_6566
	snd_env $34
	snd_call_1 B2_Sub_6566
	snd_env $25
	snd_call_1 B2_Sub_6566
	snd_jump B2_Loop_662F

Song03_Ch3:
	snd_duty_env_len $E0, $40, $40
	snd_transpose_0
	snd_vol_4
	snd_call_4 B2_Sub_678A
	snd_call_4 B2_Sub_675C

B2_Loop_6748:
	snd_call_4 B2_Sub_67E6
	snd_call_4 B2_Sub_67B8
	snd_call_4 B2_Sub_67E6
	snd_call_4 B2_Sub_67B8
	snd_call_4 B2_Sub_678A
	snd_call_4 B2_Sub_675C
	snd_jump_back B2_Loop_6748

B2_Sub_675C:
	snd_vol_4
	snd_wave $30
	snd_transpose_0
	note D_3, 8
	snd_vol_6
	snd_wave $80
	snd_transpose_0
	note D_3, 8
	snd_wave $10
	snd_transpose_12
	note D_3, 8
	snd_wave $70
	snd_transpose_12
	note D_3, 8
	snd_vol_4
	snd_wave $A0
	snd_transpose_0
	note D_3, 8
	snd_vol_6
	snd_wave $E0
	snd_transpose_12
	note D_3, 8
	snd_wave $00
	snd_transpose $18
	note D_3, 8
	snd_wave $20
	snd_transpose_0
	note D_3, 8
	snd_ret

B2_Sub_678A:
	snd_vol_4
	snd_wave $30
	snd_transpose_0
	note F_2, 8
	snd_vol_6
	snd_wave $80
	snd_transpose_0
	note F_2, 8
	snd_wave $10
	snd_transpose_12
	note F_2, 8
	snd_wave $70
	snd_transpose_12
	note F_2, 8
	snd_vol_4
	snd_wave $A0
	snd_transpose_0
	note F_2, 8
	snd_vol_6
	snd_wave $E0
	snd_transpose_12
	note F_2, 8
	snd_wave $00
	snd_transpose $18
	note F_2, 8
	snd_wave $20
	snd_transpose_0
	note F_2, 8
	snd_ret

B2_Sub_67B8:
	snd_vol_4
	snd_wave $30
	snd_transpose_0
	note G#2, 8
	snd_vol_6
	snd_wave $80
	snd_transpose_0
	note G#2, 8
	snd_wave $10
	snd_transpose_12
	note G#2, 8
	snd_wave $70
	snd_transpose_12
	note G#2, 8
	snd_vol_4
	snd_wave $A0
	snd_transpose_0
	note G#2, 8
	snd_vol_6
	snd_wave $E0
	snd_transpose_12
	note G#2, 8
	snd_wave $00
	snd_transpose $18
	note G#2, 8
	snd_wave $20
	snd_transpose_0
	note G#2, 8
	snd_ret

B2_Sub_67E6:
	snd_vol_4
	snd_wave $30
	snd_transpose_0
	note C_3, 8
	snd_vol_6
	snd_wave $80
	snd_transpose_0
	note C_3, 8
	snd_wave $10
	snd_transpose_12
	note C_3, 8
	snd_wave $70
	snd_transpose_12
	note C_3, 8
	snd_vol_4
	snd_wave $A0
	snd_transpose_0
	note C_3, 8
	snd_vol_6
	snd_wave $E0
	snd_transpose_12
	note C_3, 8
	snd_wave $00
	snd_transpose $18
	note C_3, 8
	snd_wave $20
	snd_transpose_0
	note C_3, 8
	snd_ret

Song03_Ch4:
	snd_duty12_env $00

B2_Loop_6816:
	snd_env $81
	note NOISE_13, 8
	snd_env $61
	note NOISE_13, 8
	snd_env $32
	note NOISE_13, 8
	snd_env $13
	note NOISE_13, 8
	snd_env $81
	note NOISE_2, 8
	snd_env $51
	note NOISE_2, 8
	snd_env $22
	note NOISE_2, 8
	snd_env $13
	note NOISE_2, 8
	snd_env $71
	note NOISE_5, 8
	snd_env $41
	note NOISE_5, 8
	snd_env $22
	note NOISE_5, 8
	snd_env $13
	note NOISE_5, 8
	snd_env $81
	note NOISE_2, 8
	snd_env $51
	note NOISE_2, 8
	snd_env $22
	note NOISE_2, 8
	snd_env $13
	note NOISE_2, 8
	snd_jump_back B2_Loop_6816

Song02_Ch1:
	snd_transpose_0
	snd_duty12_env $81
	snd_call_4 B2_Sub_6A26
	snd_transpose_add $FE
	snd_call_2 B2_Sub_6A26
	snd_transpose_add $02
	snd_call_2 B2_Sub_6A26
	snd_transpose_add $FE
	snd_call_2 B2_Sub_6A26
	snd_transpose_0
	snd_call_1 B2_Sub_69E2
	snd_call_1 B2_Sub_6990
	snd_transpose_12
	snd_vibrato_delay $01, $01, $02, $08
	snd_duty12_env $78
	snd_call_1 B2_Sub_6907
	snd_vibrato_off
	snd_duty50_env $48
	snd_call_1 B2_Sub_68F2
	snd_vibrato_delay $01, $01, $02, $08
	snd_duty12_env $78
	snd_call_1 B2_Sub_68E7
	snd_vibrato_off
	snd_duty50_env $48
	snd_call_1 B2_Sub_68D4
	snd_vibrato_delay $01, $01, $02, $08
	snd_duty12_env $78
	snd_call_1 B2_Sub_68C3
	snd_vibrato_off
	snd_duty50_env $48
	snd_call_1 B2_Sub_68BC
	rest 12
	rest 64
	rest 16
	note G#3, 8
	note A_3, 8
	note B_3, 8
	note D_4, 8
	note C_4, 8
	note B_3, 8
	note C_4, 64
	snd_jump_back Song02_Ch1
	snd_end	; never reached

B2_Sub_68BC:
	note G_4, 2
	note G#4, 2
	note A_4, 4
	snd_ret

B2_Sub_68C3:
	rest 8
	note D#3, 5
	note E_3, 3
	note F_3, 5
	note F#3, 3
	note G_3, 5
	note G#3, 3
	note A_3, 12
	snd_ret

B2_Sub_68D4:
	snd_transpose_add $F4
	note F#4, 5
	note G_4, 3
	note G#4, 5
	note B_4, 3
	note G#4, 5
	note E_4, 8
	rest 11
	snd_transpose_add $0C
	snd_ret

B2_Sub_68E7:
	rest 8
	note G#3, 5
	note B_3, 3
	note C_4, 5
	note D_4, 3
	snd_ret

B2_Sub_68F2:
	snd_transpose_add $F4
	note A_4, 1
	note A#4, 3
	note B_4, 5
	note D_5, 3
	note A#4, 1
	note B_4, 5
	note A_4, 3
	note G#4, 8
	snd_transpose_add $0C
	snd_ret

B2_Sub_6907:
	rest 7
	note G#3, 1
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 6
	rest 2
	note G#3, 3
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 8
	rest 11
	rest 7
	note G#3, 1
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 3
	note D_4, 5
	note C_4, 3
	note D_4, 8
	rest 24
	rest 7
	note G_3, 1
	note G#3, 5
	note A_3, 3
	note B_3, 5
	note D_4, 6
	rest 2
	note E_3, 3
	note G#3, 5
	note B_3, 3
	note C_4, 5
	note D_4, 8
	rest 11
	note D#4, 5
	note E_4, 3
	note D#4, 5
	note E_4, 3
	note D#4, 5
	note D_4, 3
	note C_4, 5
	note B_3, 3
	note C_4, 8
	rest 24
	rest 7
	note G#3, 1
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 6
	rest 2
	note G#3, 3
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 8
	rest 11
	rest 7
	note G#3, 1
	note A_3, 5
	note C_4, 3
	note D#4, 5
	note E_4, 3
	note D_4, 5
	note C_4, 3
	note D_4, 3
	snd_ret

B2_Sub_6990:
	snd_duty12_env $62
	note A_4, 5
	snd_env $22
	note A_4, 3
	snd_transpose_add $0C
	snd_call_1 B2_Sub_69D9
	snd_transpose_add $02
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $01
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FF
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FE
	snd_call_1 B2_Sub_69D9
	snd_transpose_0
	snd_duty25_env $81
	note C_5, 2
	note D_5, 3
	note D#5, 3
	note E_5, 5
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note D_5, 1
	note D#5, 5
	note D_5, 8
	note C_5, 3
	note A_4, 8
	snd_ret

B2_Sub_69D9:
	snd_env $62
	note A_3, 5
	snd_env $22
	note A_3, 3
	snd_ret

B2_Sub_69E2:
	snd_duty12_env $62
	note A_3, 5
	snd_env $22
	note A_3, 3
	snd_call_1 B2_Sub_69D9
	snd_transpose_add $02
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $01
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FF
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FE
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $02
	snd_call_1 B2_Sub_69D9
	snd_transpose_0
	snd_env $62
	note B_3, 5
	snd_duty25_env $82
	note D#4, 3
	note D_4, 5
	snd_env $32
	note D_4, 3
	snd_env $82
	note D_4, 5
	snd_env $32
	note D_4, 3
	snd_env $82
	note D_4, 5
	note C_4, 8
	note A_3, 3
	snd_ret

B2_Sub_6A26:
	snd_env $33
	note A_3, 8
	snd_env $31
	note A_3, 5
	note A_3, 3
	snd_env $33
	note A_3, 8
	snd_env $31
	note A_3, 5
	note A_3, 3
	snd_env $33
	note A_3, 5
	snd_env $31
	note A_3, 3
	note A_3, 5
	snd_env $35
	note G_3, 8
	snd_env $31
	note G_3, 3
	snd_env $33
	note G_3, 8
	snd_ret

Song02_Ch2:
	snd_transpose_0
	snd_duty12_env $61
	snd_transpose_add $FB
	snd_call_4 B2_Sub_6A26
	snd_transpose_add $FE
	snd_call_2 B2_Sub_6A26
	snd_transpose_add $02
	snd_call_2 B2_Sub_6A26
	snd_transpose_add $FE
	snd_call_2 B2_Sub_6A26
	snd_transpose_0
	snd_call_1 B2_Sub_6B32
	snd_call_1 B2_Sub_6AE7
	snd_transpose_12
	rest 9
	snd_vibrato_delay $02, $01, $03, $08
	snd_duty12_env $38
	snd_call_1 B2_Sub_6907
	snd_vibrato_off
	snd_duty50_env $38
	snd_call_1 B2_Sub_68F2
	snd_vibrato_delay $02, $01, $03, $08
	snd_duty12_env $38
	snd_call_1 B2_Sub_68E7
	snd_vibrato_off
	snd_duty50_env $38
	snd_call_1 B2_Sub_68D4
	snd_vibrato_delay $02, $01, $03, $08
	snd_duty12_env $38
	snd_call_1 B2_Sub_68C3
	snd_vibrato_off
	snd_duty50_env $38
	snd_call_1 B2_Sub_68BC
	rest 12
	rest 55
	snd_duty25_env $41
	note B_3, 2
	note G#3, 1
	snd_env $22
	note B_3, 1
	snd_call 15, B2_Sub_6AD6
	snd_env $41
	note A_3, 2
	note E_3, 1
	snd_env $22
	note A_3, 1
	snd_call 15, B2_Sub_6AC5
	snd_jump_back Song02_Ch2
	snd_end	; never reached

B2_Sub_6AC5:
	snd_env $41
	note A_3, 1
	snd_env $22
	note E_3, 1
	snd_env $41
	note E_3, 1
	snd_env $22
	note A_3, 1
	snd_ret

B2_Sub_6AD6:
	snd_env $41
	note B_3, 1
	snd_env $22
	note G#3, 1
	snd_env $41
	note G#3, 1
	snd_env $22
	note B_3, 1
	snd_ret

B2_Sub_6AE7:
	snd_duty12_env $62
	note E_4, 5
	snd_env $22
	note E_4, 3
	snd_transpose_add $07
	snd_call_1 B2_Sub_69D9
	snd_transpose_add $03
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $02
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FE
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FD
	snd_call_1 B2_Sub_69D9
	snd_transpose_0
	snd_duty25_env $32
	rest 7
	note C_5, 2
	note D_5, 3
	note D#5, 3
	note E_5, 5
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note E_5, 2
	note G_5, 2
	note D_5, 1
	note D#5, 5
	note D_5, 8
	note C_5, 3
	note A_4, 1
	snd_ret

B2_Sub_6B32:
	snd_duty12_env $62
	note E_3, 5
	snd_env $22
	note E_3, 3
	snd_transpose_add $FB
	snd_call_1 B2_Sub_69D9
	snd_transpose_add $03
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $02
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FE
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $FD
	snd_call_2 B2_Sub_69D9
	snd_transpose_add $03
	snd_call_1 B2_Sub_69D9
	snd_env $62
	note G_3, 5
	snd_transpose_0
	snd_duty25_env $72
	note F#3, 3
	note F_3, 5
	snd_env $32
	note F_3, 3
	snd_env $72
	note E_3, 5
	snd_env $32
	note E_3, 3
	snd_env $72
	note G#3, 13
	note E_3, 3
	snd_ret

Song02_Ch3:
	snd_duty_env_len $E8, $40, $40
	snd_transpose_12
	snd_wave $20
	snd_call_1 B2_Sub_6C6B
	snd_call_2 B2_Sub_6C66
	snd_call_1 B2_Sub_6C51
	snd_duty $DA
	snd_call_2 B2_Sub_6C40
	snd_call_2 B2_Sub_6C2F
	snd_call_2 B2_Sub_6C06
	snd_call_1 B2_Sub_6BE1
	snd_call_1 B2_Sub_6BC0
	note F_2, 8
	note G_2, 8
	snd_call_1 B2_Sub_6BE1
	snd_call_1 B2_Sub_6BC0
	note A_2, 16
	rest 64
	snd_duty_env_len $80, $40, $80
	note E_2, 32
	snd_duty_env_len $E0, $40, $40
	note F_2, 8
	note F#2, 8
	note G_2, 8
	note G#2, 8
	snd_duty_env_len $80, $40, $80
	note A_2, 64
	snd_jump_back Song02_Ch3
	snd_end	; never reached

B2_Sub_6BC0:
	note E_2, 8
	note E_2, 8
	note G#2, 8
	note G#2, 8
	note E_2, 5
	note E_2, 3
	note G#2, 8
	note A_2, 8
	note B_2, 8
	note E_2, 8
	note G#2, 8
	note A_2, 8
	note B_2, 8
	note A_2, 5
	note A_2, 3
	note E_2, 8
	snd_ret

B2_Sub_6BE1:
	note A_2, 8
	note A_2, 8
	note E_2, 8
	note E_2, 8
	note A_2, 5
	note A_2, 3
	note E_2, 8
	note F_2, 8
	note G_2, 8
	note A_2, 8
	note A_2, 8
	note C_3, 8
	note C_3, 8
	note B_2, 5
	note E_2, 3
	note G#2, 8
	note A_2, 8
	note B_2, 8
	snd_ret

B2_Sub_6C06:
	note A_2, 8
	note A_2, 8
	note E_2, 8
	note E_2, 8
	note F_2, 8
	note F_2, 5
	note G_2, 8
	note F_2, 3
	note G_2, 8
	note A_2, 8
	note A_2, 8
	note E_2, 8
	note E_2, 8
	note F_2, 5
	note F_2, 2
	rest 1
	note C_3, 5
	note B_2, 8
	note A_2, 3
	note G_2, 8
	snd_ret

B2_Sub_6C2F:
	note G_2, 8
	note D_3, 8
	note C_3, 8
	note G_2, 8
	note B_2, 8
	note G_2, 8
	note F_2, 8
	note B_2, 8
	snd_ret

B2_Sub_6C40:
	note A_2, 8
	note G_2, 8
	note A_2, 8
	note E_2, 8
	note D_2, 8
	note G_2, 8
	note E_2, 8
	note D_2, 8
	snd_ret

B2_Sub_6C51:
	note G_2, 16
	note G_2, 48
	note G_2, 16
	note G_2, 32
	note F_2, 5
	note G_2, 3
	snd_vibrato_delay $02, $01, $03, $02
	note A#2, 8
	snd_vibrato_off
	snd_ret

B2_Sub_6C66:
	note A_2, 16
	note A_2, 48
	snd_ret

B2_Sub_6C6B:
	snd_duty $D8
	note A_2, 16
	note A_2, 48
	note A_2, 16
	note A_2, 32
	note G_2, 5
	note A_2, 3
	snd_vibrato_delay $02, $01, $03, $02
	snd_duty $C8
	note A#2, 8
	snd_vibrato_off
	snd_ret

Song02_Ch4:
	snd_duty12_env $00
	snd_call 18, B2_Sub_6D66
	snd_call_1 B2_Sub_6D43
	snd_call_16 B2_Sub_6D36
	snd_call_6 B2_Sub_6D36
	snd_call_1 B2_Sub_6D2B
	snd_call 7, B2_Sub_6D36
	snd_call_1 B2_Sub_6D2B
	snd_call_1 B2_Sub_6D0B
	snd_call_6 B2_Sub_6D36
	snd_call_1 B2_Sub_6D2B
	snd_call 7, B2_Sub_6D36
	snd_call_1 B2_Sub_6CEE
	snd_call_1 B2_Sub_6CCB
	rest 64
	rest 44
	snd_env $41
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 2
	snd_env $51
	note NOISE_5, 2
	note NOISE_5, 2
	note NOISE_5, 2
	snd_env $81
	note NOISE_5, 8
	snd_jump_back Song02_Ch4
	snd_end	; never reached

B2_Sub_6CCB:
	snd_call_2 B2_Sub_6CD9
	snd_env $61
	note NOISE_3, 5
	note NOISE_7, 3
	snd_env $71
	note NOISE_13, 8
	snd_ret

B2_Sub_6CD9:
	snd_env $61
	note NOISE_3, 5
	note NOISE_7, 3
	snd_env $71
	note NOISE_13, 5
	snd_env $61
	note NOISE_3, 3
	note NOISE_7, 5
	snd_env $71
	note NOISE_13, 3
	snd_ret

B2_Sub_6CEE:
	snd_env $71
	note NOISE_13, 5
	snd_env $61
	note NOISE_5, 3
	snd_env $71
	note NOISE_13, 8
	snd_env $61
	note NOISE_5, 5
	snd_env $51
	note NOISE_5, 1
	note NOISE_5, 1
	note NOISE_5, 1
	snd_env $61
	note NOISE_5, 8
	snd_ret

B2_Sub_6D0B:
	snd_env $71
	note NOISE_13, 5
	snd_env $51
	note NOISE_5, 1
	note NOISE_5, 1
	note NOISE_5, 1
	snd_env $61
	note NOISE_5, 5
	note NOISE_5, 3
	snd_ret

B2_Orphan_6D1E:
	snd_env $71
	note NOISE_13, 5
	snd_env $61
	note NOISE_5, 3
	note NOISE_5, 5
	note NOISE_5, 3
	snd_ret

B2_Sub_6D2B:
	snd_env $71
	note NOISE_13, 5
	snd_env $61
	note NOISE_5, 3
	note NOISE_5, 8
	snd_ret

B2_Sub_6D36:
	snd_env $71
	note NOISE_13, 8
	snd_env $61
	note NOISE_5, 5
	snd_env $31
	note NOISE_2, 3
	snd_ret

B2_Sub_6D43:
	snd_env $33
	note NOISE_2, 8
	snd_env $31
	note NOISE_2, 5
	note NOISE_2, 3
	snd_env $34
	note NOISE_2, 8
	snd_env $31
	note NOISE_5, 2
	note NOISE_5, 3
	note NOISE_5, 3
	snd_env $51
	note NOISE_5, 5
	note NOISE_5, 8
	note NOISE_5, 8
	note NOISE_5, 3
	note NOISE_5, 8
	snd_ret

B2_Sub_6D66:
	snd_env $33
	note NOISE_2, 8
	snd_env $31
	note NOISE_2, 5
	note NOISE_2, 3
	snd_env $34
	note NOISE_2, 8
	snd_env $31
	note NOISE_2, 5
	note NOISE_2, 3
	snd_ret

Song01_Ch1:
	rest 4
	snd_duty12_env $52
	note C_4, 4
	note C_4, 4
	note C_4, 4
	snd_call_1 B2_Sub_6E84
	note F_4, 12
	snd_call_1 B2_Sub_6E0A

B2_Loop_6D8D:
	snd_call_1 B2_Sub_6E43
	snd_duty25_env $40
	snd_env $53
	note A#4, 12
	note A#4, 5
	note A#4, 7
	note A_4, 5
	note G_4, 12
	snd_call_1 B2_Sub_6E5F
	snd_call_1 B2_Sub_6E2E
	snd_call_1 B2_Sub_6E0A
	snd_duty50_env $62
	snd_call_1 B2_Sub_6E15
	rest 7
	note A_4, 12
	note A_4, 5
	note A_4, 7
	note G_4, 5
	note F_4, 12
	note G_4, 7
	note G_4, 5
	note A_4, 7
	note G_4, 29
	snd_call_1 B2_Sub_6E15
	rest 7
	note G_4, 12
	note A_4, 5
	note A#4, 7
	note A_4, 5
	note G_4, 12
	note F_4, 12
	snd_call_1 B2_Sub_6E0A
	snd_call_1 B2_Sub_6E84
	rest 7
	note A_4, 12
	note A#4, 5
	note C_5, 7
	note A#4, 5
	note A_4, 12
	snd_call_1 B2_Sub_6E84
	rest 7
	note G_4, 12
	note A_4, 5
	note A#4, 7
	note A_4, 5
	note G_4, 12
	rest 7
	note A#4, 12
	note C_5, 5
	note D_5, 7
	note C_5, 5
	note A#4, 12
	rest 7
	note D_5, 12
	note E_5, 5
	note F_5, 12
	note G_5, 12
	snd_jump_back B2_Loop_6D8D

B2_Sub_6E0A:
	snd_duty50_env $61
	note F_5, 7
	note F_5, 5
	snd_env $62
	note F_5, 24
	snd_ret

B2_Sub_6E15:
	rest 7
	note C_5, 12
	note C_5, 5
	note C_5, 7
	note A#4, 5
	note A_4, 12
	rest 7
	note A#4, 12
	note A#4, 5
	note A#4, 7
	note A_4, 5
	note G_4, 12
	snd_ret

B2_Sub_6E2E:
	note A#4, 12
	snd_env $62
	note A#4, 5
	snd_env $64
	note A#4, 7
	snd_env $62
	note A_4, 5
	snd_env $64
	note G_4, 12
	note F_4, 12
	snd_ret

B2_Sub_6E43:
	snd_duty12_env $64
	note A_4, 12
	snd_call_1 B2_Sub_6E63
	note A_4, 12
	snd_env $62
	note A#4, 5
	snd_env $64
	note C_5, 7
	snd_env $62
	note A#4, 5
	snd_env $64
	note A_4, 12
	note G_4, 7
	snd_ret

B2_Sub_6E5F:
	snd_duty12_env $64
	note A_4, 12

B2_Sub_6E63:
	snd_env $62
	note C_5, 12
	snd_env $64
	note A_4, 12
	snd_env $62
	note C_5, 5
	snd_env $52
	note C#5, 2
	snd_env $62
	note D_5, 12
	note D_5, 12
	note C_5, 5
	snd_env $64
	note D_5, 12
	snd_env $62
	note F_5, 19
	snd_ret

B2_Sub_6E84:
	snd_duty12_env $72
	note F_4, 7
	note F_4, 12
	note F_4, 12
	snd_duty25_env $43
	note D_4, 5
	note F_4, 12
	snd_duty12_env $72
	note F_4, 7
	note F_4, 12
	note F_4, 12
	snd_duty25_env $43
	note C_4, 5
	note F_4, 12
	note C_4, 7
	snd_duty12_env $72
	note E_4, 12
	note F_4, 5
	note G_4, 7
	note F_4, 5
	note E_4, 12
	snd_ret

Song01_Ch2:
	rest 4
	snd_duty12_env $52
	note A_3, 4
	note A_3, 4
	note A_3, 4
	snd_call_1 B2_Sub_6F67
	note A_3, 12
	snd_call_1 B2_Sub_6F43
	snd_transpose_12

B2_Loop_6EC2:
	snd_call_1 B2_Sub_6E43
	snd_transpose_0
	snd_duty25_env $40
	snd_env $53
	note G_4, 12
	note G_4, 5
	note G_4, 7
	note F_4, 5
	note E_4, 12
	snd_transpose_12
	snd_call_1 B2_Sub_6E5F
	snd_call_1 B2_Sub_6E2E
	snd_transpose_0
	snd_call_1 B2_Sub_6F43
	snd_duty50_env $62
	snd_call_1 B2_Sub_6F4E
	rest 7
	note F_4, 12
	note F_4, 5
	note F_4, 7
	note E_4, 5
	note D_4, 12
	note E_4, 7
	note E_4, 5
	note F_4, 7
	note E_4, 29
	snd_call_1 B2_Sub_6F4E
	rest 7
	note E_4, 12
	note F_4, 5
	note G_4, 7
	note F_4, 5
	note E_4, 12
	note A_3, 12
	snd_call_1 B2_Sub_6F43
	snd_call_1 B2_Sub_6F67
	rest 7
	note F_4, 12
	note G_4, 5
	note A_4, 7
	note G_4, 5
	note F_4, 12
	snd_call_1 B2_Sub_6F67
	rest 7
	note E_4, 12
	note F_4, 5
	note G_4, 7
	note F_4, 5
	note E_4, 12
	rest 7
	note G_4, 12
	note A_4, 5
	note A#4, 7
	note A_4, 5
	note G_4, 12
	rest 7
	note A#4, 12
	note C_5, 5
	note D_5, 12
	snd_transpose_12
	note E_4, 12
	snd_jump_back B2_Loop_6EC2

B2_Sub_6F43:
	snd_duty50_env $61
	note F_3, 7
	note F_3, 5
	snd_env $62
	note F_3, 24
	snd_ret

B2_Sub_6F4E:
	rest 7
	note A_4, 12
	note A_4, 5
	note A_4, 7
	note G_4, 5
	note F_4, 12
	rest 7
	note G_4, 12
	note G_4, 5
	note G_4, 7
	note F_4, 5
	note D_4, 12
	snd_ret

B2_Sub_6F67:
	snd_duty12_env $72
	note D_4, 7
	note D_4, 12
	note D_4, 12
	snd_duty25_env $43
	note A#3, 5
	note D_4, 12
	snd_duty12_env $72
	note C_4, 7
	note C_4, 12
	note C_4, 12
	snd_duty25_env $43
	note A_3, 5
	note C_4, 12
	note G_3, 7
	snd_duty12_env $72
	note C_4, 12
	note D_4, 5
	note E_4, 7
	note D_4, 5
	note C_4, 12
	snd_ret

Song01_Ch3:
	rest 2
	snd_transpose_12
	rest 1
	snd_wave $20
	rest 1
	snd_duty_env_len $F0, $40, $40
	note C_3, 4
	note C_3, 4
	note C_3, 4
	snd_vibrato_delay $01, $01, $02, $02
	snd_duty_env_len $DA, $40, $40
	snd_call_1 B2_Sub_7023
	snd_call_1 B2_Sub_6FFF
	snd_duty $D8

B2_Loop_6FB6:
	snd_call_2 B2_Sub_6FE7
	snd_call_1 B2_Sub_7023
	note C_3, 12
	note D_3, 12
	note E_3, 12
	note C_3, 12
	note F_2, 12
	note G_2, 12
	note A_2, 12
	note F_2, 12
	snd_call_1 B2_Sub_7023
	snd_call_3 B2_Sub_6FDC
	note C_3, 12
	note A#2, 12
	note A_2, 12
	note G_2, 12
	snd_jump_back B2_Loop_6FB6

B2_Sub_6FDC:
	note C_3, 19
	note C_3, 17
	note C_3, 5
	rest 2
	note C_3, 5
	snd_ret

B2_Sub_6FE7:
	snd_call_1 B2_Sub_7014
	note F_2, 19
	note A_2, 17
	note A#2, 12
	note C_3, 12
	note D_3, 12
	note E_3, 12
	note C_3, 12
	snd_call_1 B2_Sub_7014
	snd_call_1 B2_Sub_6FFF
	snd_ret

B2_Sub_6FFF:
	note C_3, 7
	note C_3, 12
	note D_3, 5
	note E_3, 7
	note D_3, 5
	note C_3, 12
	note F_2, 12
	note F_3, 7
	note F_3, 5
	note F_3, 24
	snd_ret

B2_Sub_7014:
	note F_2, 19
	note A_2, 17
	note F_2, 7
	note A_2, 5
	note A#2, 19
	note D_3, 17
	note A#2, 12
	snd_ret

B2_Sub_7023:
	note A#2, 7
	note A#2, 12
	note A#2, 12
	rest 17
	note F_2, 7
	note F_2, 12
	note F_2, 12
	rest 17
	snd_ret

Song01_Ch4:
	rest 4
	snd_duty12_env $31
	note NOISE_2, 4
	snd_vol_4
	note NOISE_2, 4
	snd_vol_5
	note NOISE_2, 4
	snd_call_2 B2_Sub_709D
	note NOISE_3, 7
	note NOISE_3, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_5
	note NOISE_3, 5
	note NOISE_3, 7
	note NOISE_3, 5
	note NOISE_3, 12
	note NOISE_3, 12
	snd_vol_6
	note NOISE_10, 7
	note NOISE_10, 5
	note NOISE_10, 24

B2_Loop_705C:
	snd_call_2 B2_Sub_7070
	snd_call_2 B2_Sub_70CD
	snd_call_2 B2_Sub_70B4
	snd_call_2 B2_Sub_70CD
	snd_call_3 B2_Sub_70CD
	snd_call_1 B2_Sub_70B4
	snd_jump_back B2_Loop_705C

B2_Sub_7070:
	snd_call_3 B2_Sub_70CD
	snd_call_1 B2_Sub_70B4
	snd_call_2 B2_Sub_70CD
	snd_vol_7
	note NOISE_13, 7
	note NOISE_13, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_7
	note NOISE_13, 5
	snd_vol_5
	note NOISE_7, 7
	snd_vol_7
	note NOISE_13, 5
	note NOISE_13, 7
	snd_vol_3
	note NOISE_2, 5
	snd_vol_7
	note NOISE_13, 7
	snd_vol_2
	note NOISE_2, 5
	snd_vol_5
	note NOISE_7, 7
	note NOISE_7, 5
	note NOISE_7, 24
	snd_ret

B2_Sub_709D:
	note NOISE_3, 7
	note NOISE_3, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_5
	note NOISE_3, 5
	snd_vol_3
	note NOISE_2, 7
	snd_vol_5
	note NOISE_3, 5
	note NOISE_3, 7
	snd_vol_3
	note NOISE_2, 5
	snd_vol_5
	snd_ret

B2_Sub_70B4:
	snd_vol_7
	note NOISE_13, 7
	snd_vol_3
	note NOISE_2, 5
	snd_vol_7
	note NOISE_13, 7
	snd_vol_3
	note NOISE_2, 5
	snd_vol_5
	note NOISE_7, 7
	snd_vol_3
	note NOISE_2, 5
	snd_vol_7
	note NOISE_13, 7
	snd_vol_5
	note NOISE_7, 5
	snd_ret

B2_Sub_70CD:
	snd_vol_7
	note NOISE_13, 7
	snd_vol_3
	note NOISE_2, 5
	note NOISE_2, 7
	snd_vol_7
	note NOISE_13, 5
	snd_vol_4
	note NOISE_3, 7
	snd_vol_3
	note NOISE_2, 5
	snd_vol_5
	note NOISE_7, 7
	note NOISE_7, 5
	snd_ret

TblSfx:	; 79 SFX; the request byte is 2 * n (+ 1 = may not be interrupted)
	dw Sfx00	; $00
	dw Sfx01	; $02
	dw Sfx02	; $04
	dw Sfx03	; $06
	dw Sfx04	; $08
	dw Sfx05	; $0A
	dw Sfx06	; $0C
	dw Sfx07	; $0E
	dw Sfx08	; $10
	dw Sfx09	; $12
	dw Sfx10	; $14
	dw Sfx11	; $16
	dw Sfx12	; $18
	dw Sfx13	; $1A
	dw Sfx14	; $1C
	dw Sfx15	; $1E
	dw Sfx16	; $20
	dw Sfx17	; $22
	dw Sfx18	; $24
	dw Sfx19	; $26
	dw Sfx20	; $28
	dw Sfx21	; $2A
	dw Sfx22	; $2C
	dw Sfx23	; $2E
	dw Sfx24	; $30
	dw Sfx25	; $32
	dw Sfx26	; $34
	dw Sfx27	; $36
	dw Sfx28	; $38
	dw Sfx29	; $3A
	dw Sfx30	; $3C
	dw Sfx31	; $3E
	dw Sfx32	; $40
	dw Sfx33	; $42
	dw Sfx34	; $44
	dw Sfx35	; $46
	dw Sfx36	; $48
	dw Sfx37	; $4A
	dw Sfx38	; $4C
	dw Sfx39	; $4E
	dw Sfx40	; $50
	dw Sfx41	; $52
	dw Sfx42	; $54
	dw Sfx43	; $56
	dw Sfx44	; $58
	dw Sfx45	; $5A
	dw Sfx46	; $5C
	dw Sfx47	; $5E
	dw Sfx48	; $60
	dw Sfx49	; $62
	dw Sfx50	; $64
	dw Sfx51	; $66
	dw Sfx52	; $68
	dw Sfx53	; $6A
	dw Sfx54	; $6C
	dw Sfx55	; $6E
	dw Sfx56	; $70
	dw Sfx57	; $72
	dw Sfx58	; $74
	dw Sfx59	; $76
	dw Sfx60	; $78
	dw Sfx61	; $7A
	dw Sfx62	; $7C
	dw Sfx63	; $7E
	dw Sfx64	; $80
	dw Sfx65	; $82
	dw Sfx66	; $84
	dw Sfx67	; $86
	dw Sfx68	; $88
	dw Sfx69	; $8A
	dw Sfx70	; $8C
	dw Sfx71	; $8E
	dw Sfx72	; $90
	dw Sfx73	; $92
	dw Sfx74	; $94
	dw Sfx75	; $96
	dw Sfx76	; $98
	dw Sfx77	; $9A
	dw Sfx78	; $9C

Sfx78:
	sfx_header $D8, $80, $71, $80
	note C_3, 2
	sfx_duty_env_len $80, $17, $80
	note C_2, 4
	sfx_duty_env_len $80, $17, $80
	note C_3, 5
	sfx_end

Sfx77:
	sfx_header $80, $80, $A2, $80
	note A_2, 1
	sfx_duty_env_len $00, $28, $80
	note A_2, 3
	sfx_duty_env_len $00, $18, $80
	note C_5, 2
	sfx_duty_env_len $00, $38, $80
	note A_2, 2
	sfx_duty_env_len $00, $18, $80
	note A_2, 3
	sfx_duty_env_len $00, $28, $80
	note A_2, 2
	sfx_duty_env_len $00, $18, $80
	note A_2, 1
	sfx_duty_env_len $00, $28, $80
	note A_2, 12
	sfx_duty_env_len $00, $17, $80
	note A_2, 8
	sfx_end

Sfx76:
	sfx_header $F0, $40, $98, $80
	note C_5, 2
	sfx_duty_env_len $40, $38, $80
	note B_4, 1
	note A#4, 1
	note A_4, 1
	note G#4, 1
	sfx_duty_env_len $40, $28, $80
	note G_4, 1
	note F#4, 1
	note F_4, 1
	note E_4, 1
	sfx_duty_env_len $40, $18, $80
	note D#4, 1
	note D_4, 1
	note C#4, 1
	note C_4, 1
	sfx_duty_env_len $40, $16, $80
	note B_3, 1
	note A#3, 1
	note A_3, 1
	note G#3, 1
	sfx_duty_env_len $40, $14, $80
	note G_3, 1
	note F#3, 1
	note F_3, 1
	note E_3, 1
	sfx_duty_env_len $40, $12, $80
	note D#3, 1
	note D_3, 1
	note C#3, 1
	note C_3, 1
	note B_2, 1
	note A#2, 1
	note A_2, 1
	note G#2, 1
	sfx_end

Sfx75:
	sfx_header $A0, $00, $71, $80
	note G#5, 1
	note A_5, 5
	sfx_end

Sfx74:
	sfx_header $80, $80, $82, $80
	note A_2, 1
	sfx_duty_env_len $00, $28, $80
	note A_2, 3
	sfx_duty_env_len $00, $17, $80
	note D_2, 3
	note C_5, 8
	sfx_end

Sfx73:
	sfx_header $40, $80, $A2, $80
	sfx_slide $01, $00, $7F, $11, $02
	note C_3, 4
	sfx_end

Sfx72:
	sfx_header $90, $80, $F1, $80
	note G_5, 1
	sfx_duty_env_len $80, $17, $80
	note G_5, 3
	sfx_end

Sfx71:
	sfx_header $60, $80, $92, $80
	sfx_slide $01, $00, $7F, $04, $02
	note C_4, 6
	sfx_end

Sfx70:
	sfx_header $E0, $00, $A1, $80
	note F_5, 2
	rest 4
	sfx_duty_env_len $00, $F7, $80
	note F#5, 4
	sfx_end

Sfx69:
	sfx_header $E0, $40, $92, $80
	note C#2, 4
	sfx_duty_env_len $40, $34, $80
	note C_2, 4
	sfx_end

Sfx68:
	sfx_header $E0, $00, $F1, $80
	note F_5, 2
	sfx_end

Sfx67:
	sfx_header $60, $80, $D2, $80
	note A_4, 8
	sfx_duty_env_len $80, $B1, $80
	note E_4, 2
	note E_4, 2
	sfx_duty_env_len $80, $D2, $80
	note A_4, 8
	sfx_duty_env_len $80, $B1, $80
	note E_4, 2
	note E_4, 2
	sfx_duty_env_len $80, $D1, $80
	note A_5, 8
	note E_5, 8
	sfx_duty_env_len $80, $D3, $80
	note A_5, 16
	sfx_end

Sfx66:
	sfx_header $60, $80, $F2, $80
	note C#5, 8
	sfx_duty_env_len $80, $D1, $80
	note A_4, 2
	note C#5, 2
	sfx_duty_env_len $80, $F2, $80
	note E_5, 8
	sfx_duty_env_len $80, $D1, $80
	note C#5, 2
	note C#5, 2
	sfx_duty_env_len $80, $F1, $80
	note C#6, 8
	note B_5, 8
	sfx_duty_env_len $80, $F3, $80
	note C#6, 16
	sfx_end

Sfx65:
	sfx_header $60, $80, $F3, $80
	sfx_vibrato $01, $1A, $04, $03
	note G#2, 12
	sfx_duty_env_len $80, $34, $80
	note G#2, 8
	sfx_end

Sfx64:
	sfx_header $D8, $80, $F1, $80
	note C_3, 2
	sfx_duty_env_len $80, $27, $80
	note C_3, 5
	sfx_end

Sfx63:
	sfx_header $D8, $40, $F2, $80
	note A#5, 3
	sfx_duty_env_len $00, $82, $80
	note F_5, 2
	sfx_duty_env_len $40, $72, $80
	note F#5, 9
	sfx_end

Sfx62:
	sfx_header $D8, $80, $82, $80
	note G_5, 2
	sfx_duty_env_len $80, $72, $80
	note G#5, 2
	sfx_duty_env_len $80, $62, $80
	note G_5, 2
	sfx_duty_env_len $80, $52, $80
	note G#5, 2
	sfx_duty_env_len $80, $44, $80
	note G_5, 8
	sfx_end

Sfx61:
	sfx_header $D8, $80, $F2, $80
	note C_6, 2
	sfx_duty_env_len $80, $A2, $80
	note C#6, 2
	sfx_duty_env_len $80, $92, $80
	note C_6, 2
	sfx_duty_env_len $80, $82, $80
	note C#6, 2
	sfx_duty_env_len $80, $71, $80
	note C_6, 8
	sfx_end

Sfx60:
	sfx_header $D8, $80, $F1, $80
	note C_6, 8
	sfx_duty_env_len $80, $27, $80
	note C_6, 16
	sfx_end

Sfx59:
	sfx_header $98, $80, $F2, $80
	note C_5, 2
	note C#5, 2
	note C_5, 2
	note C#5, 2
	sfx_duty_env_len $80, $B1, $80
	note C_5, 2
	sfx_duty_env_len $80, $82, $80
	note A#4, 2
	note G_4, 2
	note A#4, 2
	sfx_duty_env_len $80, $A1, $80
	note E_5, 2
	note G_5, 3
	sfx_duty_env_len $80, $53, $80
	note C_6, 8
	sfx_end

Sfx58:
	sfx_header $98, $40, $B2, $80
	note C#3, 8
	note C_3, 8
	note B_2, 2
	sfx_duty_env_len $40, $78, $80
	note C_3, 2
	note B_2, 2
	note C_3, 2
	note B_2, 2
	note C_3, 2
	note B_2, 2
	note C_3, 2
	note B_2, 2
	note C_3, 2
	note B_2, 2
	note C_3, 2
	sfx_duty_env_len $40, $27, $80
	note B_2, 4
	sfx_end

Sfx57:
	sfx_header $98, $80, $F1, $80
	note G_3, 8
	note F#3, 8
	note F_3, 2
	sfx_duty_env_len $80, $A8, $80
	note F#3, 2
	note F_3, 2
	note F#3, 2
	note F_3, 2
	note F#3, 2
	note F_3, 2
	note F#3, 2
	note F_3, 2
	note F#3, 2
	note F_3, 2
	note F#3, 2
	sfx_duty_env_len $80, $47, $80
	note F_3, 4
	sfx_end

Sfx56:
	sfx_header $80, $00, $C3, $80
	note NOISE_5, 14
	sfx_duty_env_len $00, $47, $80
	note NOISE_5, 10
	sfx_duty_env_len $00, $18, $80
	note NOISE_5, 8
	sfx_duty_env_len $00, $17, $80
	note NOISE_5, 3
	sfx_end

Sfx55:
	sfx_header $F0, $40, $F7, $80
	note C_6, 2
	sfx_duty_env_len $00, $58, $80
	note B_5, 1
	note A#5, 1
	note A_5, 1
	note G#5, 1
	sfx_duty_env_len $80, $48, $80
	note G_5, 1
	note F#5, 1
	note F_5, 1
	note E_5, 1
	sfx_duty_env_len $80, $38, $80
	note D#5, 1
	note D_5, 1
	note C#5, 1
	note C_5, 1
	sfx_duty_env_len $80, $28, $80
	note B_4, 1
	note A#4, 1
	note A_4, 1
	note G#4, 1
	sfx_duty_env_len $80, $17, $80
	note G_4, 1
	note F#4, 1
	note F_4, 1
	note E_4, 1
	note D#4, 1
	note D_4, 1
	note C#4, 1
	note C_4, 1
	note B_3, 1
	note A#3, 1
	note A_3, 1
	note G#3, 1
	note G_3, 1
	note F#3, 1
	note F_3, 1
	note E_3, 1
	note D#3, 1
	note D_3, 1
	note C#3, 1
	note C_3, 1
	sfx_end

Sfx54:
	sfx_header $80, $00, $F5, $80
	note NOISE_10, 2
	note NOISE_13, 2
	note NOISE_10, 1
	sfx_duty_env_len $00, $78, $80
	note NOISE_13, 4
	sfx_duty_env_len $00, $48, $80
	note NOISE_13, 8
	sfx_duty_env_len $00, $68, $80
	note NOISE_10, 2
	sfx_duty_env_len $00, $88, $80
	note NOISE_10, 2
	sfx_duty_env_len $00, $A8, $80
	note NOISE_10, 4
	sfx_duty_env_len $00, $B8, $80
	note NOISE_10, 4
	sfx_duty_env_len $00, $C8, $80
	note NOISE_10, 22
	sfx_duty_env_len $00, $37, $80
	note NOISE_10, 22
	sfx_end

Sfx53:
	sfx_header $F0, $80, $98, $80
	note B_5, 1
	note A#5, 1
	sfx_duty_env_len $80, $A8, $80
	note A_5, 1
	note G#5, 1
	sfx_duty_env_len $80, $C8, $80
	note G_5, 1
	note F#5, 1
	sfx_duty_env_len $80, $64, $80
	note F_5, 1
	sfx_duty_env_len $80, $35, $80
	note E_5, 1
	sfx_duty_env_len $80, $26, $80
	note D_5, 1
	sfx_duty_env_len $80, $17, $80
	note C_5, 1
	sfx_duty_env_len $80, $58, $80
	note D_5, 1
	sfx_duty_env_len $80, $88, $80
	note E_5, 1
	note F_5, 1
	sfx_duty_env_len $80, $76, $80
	note F#5, 1
	note G_5, 1
	sfx_duty_env_len $80, $64, $80
	note G#5, 1
	sfx_duty_env_len $80, $35, $80
	note A_5, 1
	sfx_duty_env_len $80, $26, $80
	note A#5, 1
	sfx_duty_env_len $80, $17, $80
	note B_5, 1
	sfx_end

Sfx52:
	sfx_header $F0, $80, $98, $80
	note C_3, 1
	note D_3, 1
	sfx_duty_env_len $80, $A8, $80
	note E_3, 1
	note F_3, 1
	sfx_duty_env_len $80, $C8, $80
	note F#3, 1
	note G_3, 1
	note G#3, 1
	note A_3, 1
	note A#3, 1
	note B_3, 1
	sfx_duty_env_len $80, $48, $80
	note A#3, 1
	note A_3, 1
	sfx_duty_env_len $80, $38, $80
	note G#3, 1
	note G_3, 1
	sfx_duty_env_len $80, $28, $80
	note F#3, 1
	note F_3, 1
	sfx_duty_env_len $80, $16, $80
	note E_3, 1
	note D#3, 1
	note D_3, 1
	note C#3, 1
	note C_3, 2
	sfx_end

Sfx51:
	sfx_header $80, $00, $61, $80
	note NOISE_2, 3
	note NOISE_2, 3
	sfx_duty_env_len $00, $42, $80
	note NOISE_2, 2
	sfx_duty_env_len $00, $24, $80
	note NOISE_2, 2
	note NOISE_2, 1
	sfx_end

Sfx50:
	sfx_header $30, $40, $F1, $80
	sfx_slide $01, $02, $7F, $1F, $00
	note C_3, 4
	sfx_end

Sfx49:
	sfx_header $24, $80, $F1, $80
	sfx_slide $01, $01, $7F, $4D, $02
	note C_3, 1
	sfx_duty_env_len $80, $83, $80
	sfx_slide $01, $01, $7F, $7F, $02
	note C_3, 1
	sfx_duty_env_len $80, $26, $80
	sfx_slide $01, $01, $7F, $7F, $01
	note C_3, 1
	sfx_slide $01, $01, $7F, $7F, $02
	note C_3, 1
	sfx_duty_env_len $80, $17, $80
	sfx_slide $01, $01, $7F, $7F, $01
	note C_3, 2
	sfx_end

Sfx48:
	sfx_header $F0, $80, $A1, $80
	note A_5, 2
	rest 2
	sfx_duty_env_len $80, $24, $80
	note A_5, 2
	sfx_end

Sfx47:
	sfx_header $C0, $80, $F8, $80
	sfx_vibrato $01, $01, $01, $01
	note NOISE_14, 4
	sfx_duty_env_len $80, $36, $80
	note NOISE_15, 10
	sfx_end

Sfx46:
	sfx_header $98, $80, $F7, $80
	note C_3, 3
	sfx_duty_env_len $80, $96, $80
	note C#3, 1
	sfx_duty_env_len $80, $C5, $80
	note D_3, 1
	sfx_duty_env_len $80, $66, $80
	note D#3, 2
	sfx_duty_env_len $80, $36, $80
	note E_3, 2
	note F_3, 2
	sfx_end

Sfx45:
	sfx_header $F0, $00, $A1, $80
	note G_3, 3
	sfx_duty_env_len $00, $21, $80
	note G_3, 5
	sfx_duty_env_len $00, $A1, $80
	note G_3, 3
	sfx_duty_env_len $00, $12, $80
	note G_3, 5
	sfx_duty_env_len $00, $B1, $80
	note G_3, 3
	sfx_duty_env_len $00, $21, $80
	note G_3, 5
	sfx_end

Sfx44:
	sfx_header $F0, $80, $A2, $80
	note G_2, 3
	sfx_duty_env_len $80, $51, $80
	note G_2, 5
	sfx_duty_env_len $80, $A2, $80
	note G_2, 3
	sfx_duty_env_len $80, $51, $80
	note G_2, 5
	sfx_duty_env_len $80, $A2, $80
	note G_2, 3
	sfx_duty_env_len $80, $51, $80
	note A_2, 5
	sfx_duty_env_len $40, $A1, $80
	note G_4, 4
	sfx_duty_env_len $40, $42, $80
	note G#4, 3
	sfx_duty_env_len $40, $24, $80
	note A_4, 3
	sfx_duty_env_len $40, $A1, $80
	note F#4, 4
	sfx_duty_env_len $40, $42, $80
	note G_4, 3
	sfx_duty_env_len $40, $24, $80
	note G#4, 3
	sfx_duty_env_len $40, $A1, $80
	note F#4, 4
	sfx_duty_env_len $40, $42, $80
	note G_4, 3
	sfx_duty_env_len $40, $24, $80
	note G#4, 3
	sfx_duty_env_len $40, $A1, $80
	note F_4, 4
	sfx_duty_env_len $40, $42, $80
	note F#4, 3
	sfx_duty_env_len $40, $24, $80
	note G_4, 3
	sfx_end

Sfx43:
	sfx_header $A0, $40, $71, $80
	note G#5, 1
	note A_5, 5
	sfx_duty_env_len $00, $42, $80
	note C#6, 1
	note D_6, 5
	sfx_duty_env_len $40, $61, $80
	note G#5, 1
	note A_5, 5
	sfx_duty_env_len $00, $33, $80
	note C#6, 1
	note D_6, 15
	sfx_end

Sfx42:
	sfx_header $C0, $80, $81, $80
	sfx_vibrato $01, $01, $01, $01
	note NOISE_15, 5
	sfx_duty_env_len $80, $F2, $80
	note NOISE_15, 4
	sfx_duty_env_len $80, $26, $80
	note NOISE_15, 10
	sfx_end

Sfx41:
	sfx_header $98, $80, $1F, $80
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	note NOISE_6, 8
	sfx_end

Sfx40:
	sfx_header $A0, $00, $F2, $80
	note $BD, 2
	sfx_duty_env_len $40, $F2, $80
	note $BE, 2
	sfx_duty_env_len $80, $F1, $80
	sfx_slide $01, $00, $43, $81, $06
	note $BF, 8
	sfx_end

Sfx39:
	sfx_header $40, $80, $B2, $80
	sfx_vibrato $01, $7E, $06, $03
	sfx_slide $01, $00, $7F, $EF, $02
	note D_2, 2
	sfx_duty_env_len $80, $F4, $80
	sfx_slide $01, $00, $7F, $11, $02
	note C_2, 16
	sfx_end

Sfx38:
	sfx_header $A0, $00, $F1, $80
	note NOISE_11, 1
	sfx_duty_env_len $00, $81, $80
	note D#2, 2
	sfx_duty_env_len $00, $16, $80
	note D#2, 3
	sfx_end

Sfx37:
	sfx_header $A0, $00, $71, $80
	note $BE, 1
	sfx_duty_env_len $00, $C1, $80
	note $BE, 3
	sfx_duty_env_len $00, $51, $80
	note $BF, 3
	sfx_duty_env_len $00, $31, $80
	note $C0, 3
	sfx_duty_env_len $00, $21, $80
	note NOISE_1, 3
	sfx_end

Sfx36:
	sfx_header $A0, $00, $81, $80
	note NOISE_10, 1
	note NOISE_5, 5
	sfx_end

Sfx35:
	sfx_header $A0, $80, $F1, $80
	sfx_slide $01, $01, $6F, $6F, $00
	note A#2, 2
	note A#2, 2
	note C_3, 2
	note C#3, 4
	note C_3, 5
	note B_2, 6
	sfx_end

Sfx34:
	sfx_header $90, $80, $F4, $80
	sfx_slide $01, $01, $07, $11, $01
	note C_3, 12
	sfx_end

Sfx33:
	sfx_header $80, $40, $F2, $80
	sfx_slide $01, $01, $0C, $F8, $02
	note D#5, 3
	sfx_slide $01, $01, $0C, $F6, $01
	note D#5, 10
	sfx_end

Sfx32:
	sfx_header $80, $80, $88, $80
	note D_2, 3
	sfx_duty_env_len $00, $27, $80
	note C_5, 3
	sfx_duty_env_len $00, $17, $80
	note C_5, 8
	sfx_end

Sfx31:
	sfx_header $70, $80, $F2, $80
	sfx_slide $01, $00, $7F, $EF, $02
	sfx_vibrato $02, $1A, $02, $01
	note C_3, 6
	sfx_end

Sfx30:
	sfx_header $80, $80, $F1, $80
	note C_3, 1
	sfx_duty_env_len $80, $E3, $80
	sfx_vibrato $03, $1A, $02, $01
	note D#3, 16
	sfx_end

Sfx29:
	sfx_header $A0, $00, $A1, $80
	note NOISE_11, 1
	sfx_duty_env_len $00, $E1, $80
	note C#3, 3
	sfx_duty_env_len $00, $17, $80
	note C_5, 3
	note C_5, 8
	sfx_end

Sfx28:
	sfx_header $80, $80, $82, $80
	note C_3, 1
	sfx_duty_env_len $00, $48, $80
	note D_2, 3
	sfx_duty_env_len $00, $17, $80
	note C_5, 3
	note C_5, 8
	sfx_end

Sfx27:
	sfx_header $A0, $80, $D1, $80
	note NOISE_8, 10
	sfx_end

Sfx26:
	sfx_header $A0, $80, $B1, $80
	sfx_vibrato $01, $01, $01, $01
	note F_2, 10
	sfx_end

Sfx25:
	sfx_header $80, $00, $67, $80
	sfx_slide $01, $00, $7F, $11, $02
	note B_5, 1
	sfx_duty_env_len $00, $17, $80
	note B_5, 1
	sfx_end

Sfx24:
	sfx_header $80, $80, $F1, $80
	note C_5, 1
	note G_5, 1
	note C_6, 1
	note G_6, 1
	note C_5, 1
	note G_5, 1
	sfx_duty_env_len $80, $82, $80
	note C_6, 1
	sfx_duty_env_len $80, $63, $80
	note G_6, 1
	sfx_duty_env_len $80, $74, $80
	note C_5, 1
	note G_5, 1
	note C_6, 1
	note G_6, 1
	note C_5, 1
	note G_5, 1
	sfx_duty_env_len $80, $45, $80
	note C_6, 1
	note G_6, 1
	note C_5, 1
	note G_5, 1
	sfx_duty_env_len $80, $36, $80
	note C_6, 1
	note G_6, 1
	sfx_duty_env_len $80, $27, $80
	note C_5, 1
	note G_5, 1
	note C_6, 1
	note G_6, 1
	sfx_duty_env_len $80, $17, $80
	note C_5, 1
	note G_5, 1
	note C_6, 1
	note G_6, 1
	sfx_end

Sfx23:
	sfx_header $88, $80, $F1, $80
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
	sfx_duty_env_len $80, $53, $80
	note C_6, 1
	note A_5, 1
	note C#6, 1
	note A#5, 1
	sfx_duty_env_len $80, $35, $80
	note C_6, 1
	note A_5, 1
	note C#6, 1
	note A#5, 1
	sfx_duty_env_len $80, $17, $80
	note C_6, 1
	note A_5, 1
	note C#6, 1
	note A#5, 1
	sfx_end

Sfx22:
	sfx_header $90, $80, $F1, $80
	note F_5, 1
	note D_5, 1
	sfx_duty_env_len $80, $91, $80
	note F_5, 1
	note D_5, 1
	sfx_duty_env_len $80, $54, $80
	note F_5, 1
	note D_5, 1
	sfx_duty_env_len $80, $35, $80
	note F_5, 1
	note D_5, 1
	sfx_duty_env_len $80, $17, $80
	note F_5, 1
	note D_5, 1
	sfx_end

Sfx21:
	sfx_header $A0, $80, $F2, $80
	note F#4, 2
	note A#4, 2
	note C#5, 2
	note D#5, 2
	note F#5, 2
	sfx_duty_env_len $80, $45, $80
	note C#5, 2
	note D#5, 1
	note F#5, 1
	sfx_duty_env_len $80, $73, $80
	note A_4, 2
	note C#5, 2
	note E_5, 2
	note F#5, 2
	note A_5, 2
	sfx_duty_env_len $80, $55, $80
	note E_5, 2
	note F#5, 2
	note A_5, 2
	sfx_duty_env_len $80, $36, $80
	note E_5, 2
	note F#5, 2
	note A_5, 2
	sfx_duty_env_len $80, $17, $80
	note E_5, 1
	note F#5, 1
	note A_5, 1
	sfx_end

Sfx20:
	sfx_header $80, $40, $F2, $80
	note E_2, 4
	sfx_duty_env_len $40, $74, $80
	note E_2, 2
	sfx_duty_env_len $40, $F2, $80
	note C_2, 4
	sfx_duty_env_len $40, $74, $80
	note C_2, 4
	sfx_end

Sfx19:
	sfx_header $B0, $80, $A1, $80
	note C#5, 1
	note F#5, 1
	note A#5, 2
	sfx_duty_env_len $80, $F1, $80
	note C#6, 2
	note A#5, 2
	note F#5, 2
	sfx_duty_env_len $80, $55, $80
	note C#5, 2
	note F#5, 2
	note A#5, 2
	note C#6, 2
	note A#5, 2
	note F#5, 2
	sfx_duty_env_len $80, $35, $80
	note C#5, 2
	note F#5, 2
	note A#5, 2
	sfx_duty_env_len $80, $26, $80
	note C#6, 2
	note A#5, 2
	note F#5, 2
	sfx_duty_env_len $80, $17, $80
	note C#5, 2
	note F#5, 2
	note A#5, 2
	note C#6, 2
	note A#5, 2
	note F#5, 2
	note C#5, 2
	sfx_end

Sfx18:
	sfx_header $80, $80, $F1, $80
	note G_4, 1
	note D_5, 1
	note G_5, 1
	sfx_end

Sfx17:
	sfx_header $80, $00, $A5, $80
	note G_5, 6
	sfx_duty_env_len $00, $72, $80
	note D#4, 3
	sfx_end

Sfx16:
	sfx_header $80, $00, $A1, $80
	note G_5, 3
	sfx_end

Sfx15:
	sfx_header $E0, $80, $F1, $80
	note G_5, 2
	note C_6, 2
	note G_5, 2
	note C_6, 3
	note G_5, 3
	note C_6, 4
	sfx_end

Sfx14:
	sfx_header $B8, $80, $F1, $80
	note G_5, 3
	note G_6, 3
	sfx_duty_env_len $80, $73, $80
	note G_5, 3
	note G_6, 3
	sfx_duty_env_len $80, $35, $80
	note G_5, 3
	note G_6, 3
	sfx_duty_env_len $80, $17, $80
	note G_5, 3
	note G_6, 3
	sfx_end

Sfx13:
	sfx_header $B8, $80, $F1, $80
	note D_5, 3
	note D_6, 3
	sfx_duty_env_len $80, $73, $80
	note D_5, 3
	note D_6, 3
	sfx_duty_env_len $80, $35, $80
	note D_5, 3
	note D_6, 3
	sfx_duty_env_len $80, $17, $80
	note D_5, 3
	note D_6, 3
	sfx_end

Sfx12:
	sfx_header $CA, $80, $21, $80
	note NOISE_7, 1
	sfx_duty_env_len $80, $F7, $80
	note NOISE_7, 3
	sfx_duty_env_len $80, $77, $80
	note NOISE_7, 3
	sfx_duty_env_len $80, $27, $80
	note NOISE_7, 5
	sfx_duty_env_len $80, $17, $80
	note NOISE_7, 5
	sfx_end

Sfx11:
	sfx_header $80, $80, $F2, $80
	note A_5, 12
	sfx_duty_env_len $00, $17, $80
	note A_5, 16
	sfx_end

Sfx10:
	sfx_header $80, $00, $F5, $80
	note NOISE_10, 1
	note NOISE_13, 1
	note NOISE_10, 1
	sfx_duty_env_len $00, $C5, $80
	note NOISE_10, 22
	sfx_duty_env_len $00, $37, $80
	note NOISE_10, 22
	sfx_end

Sfx09:
	sfx_header $F0, $00, $F7, $80
	note D_3, 2
	note D_3, 1
	note A_2, 1
	sfx_duty_env_len $00, $F3, $80
	note NOISE_11, 30
	sfx_duty_env_len $00, $36, $80
	note NOISE_11, 16
	sfx_duty_env_len $00, $17, $80
	note NOISE_11, 30
	sfx_end

Sfx08:
	sfx_header $40, $80, $F2, $80
	sfx_slide $01, $00, $7F, $04, $02
	note C_4, 6
	sfx_end

Sfx07:
	sfx_header $40, $80, $F2, $80
	sfx_slide $01, $00, $7F, $11, $02
	note C_3, 6
	sfx_end

Sfx06:
	sfx_header $DC, $80, $82, $80
	note G#3, 2
	note D#4, 2
	note G#4, 2
	note D#5, 2
	note D#6, 2
	note D#5, 2
	note G#4, 2
	note D#4, 2
	note G#3, 2
	sfx_duty_env_len $80, $26, $80
	note D#4, 2
	note G#4, 2
	note D#5, 2
	note D#6, 2
	sfx_duty_env_len $80, $17, $80
	note D#5, 2
	note G#4, 2
	note D#4, 2
	note G#3, 2
	sfx_end

Sfx05:
	sfx_header $C0, $00, $F1, $80
	note D_4, 2
	note A_4, 2
	note D_5, 2
	note A_5, 2
	note D_6, 2
	sfx_duty_env_len $00, $A1, $80
	note D_4, 2
	note A_4, 2
	note D_5, 2
	note A_5, 2
	note D_6, 2
	sfx_duty_env_len $00, $51, $80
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

Sfx04:
	sfx_header $C0, $00, $A1, $80
	note C_4, 2
	note C_5, 1
	sfx_duty_env_len $00, $66, $80
	note C_4, 1
	sfx_duty_env_len $00, $A1, $80
	note C_6, 1
	sfx_duty_env_len $00, $62, $80
	note C_5, 2
	note C_6, 2
	sfx_end

Sfx03:
	sfx_header $A0, $00, $F1, $80
	note B_5, 2
	sfx_duty_env_len $40, $F1, $80
	note D#6, 1
	sfx_duty_env_len $00, $52, $80
	note B_5, 1
	sfx_duty_env_len $80, $F1, $80
	note F#6, 1
	sfx_duty_env_len $40, $52, $80
	note D#6, 1
	sfx_duty_env_len $00, $F1, $80
	note G#6, 1
	sfx_duty_env_len $80, $52, $80
	note F#6, 1
	sfx_duty_env_len $40, $F1, $80
	note B_5, 1
	sfx_duty_env_len $00, $52, $80
	note G#6, 1
	sfx_duty_env_len $80, $F1, $80
	note D#6, 1
	sfx_duty_env_len $40, $52, $80
	note B_5, 1
	sfx_duty_env_len $00, $F1, $80
	note F#6, 1
	sfx_duty_env_len $80, $52, $80
	note D#6, 1
	sfx_duty_env_len $40, $F1, $80
	note B_6, 1
	sfx_duty_env_len $00, $52, $80
	note F#6, 1
	sfx_duty_env_len $40, $62, $80
	note B_5, 1
	sfx_duty_env_len $00, $33, $80
	note B_6, 1
	sfx_duty_env_len $80, $62, $80
	note D#6, 1
	sfx_duty_env_len $40, $33, $80
	note B_5, 1
	sfx_duty_env_len $00, $62, $80
	note F#6, 1
	sfx_duty_env_len $80, $33, $80
	note D#6, 1
	sfx_duty_env_len $40, $62, $80
	note B_6, 1
	sfx_duty_env_len $00, $36, $80
	note F#6, 2
	sfx_duty_env_len $00, $35, $80
	note B_6, 2
	sfx_end

Sfx02:
	sfx_header $A0, $00, $F1, $80
	note G#5, 2
	sfx_duty_env_len $40, $F1, $80
	note C_6, 1
	sfx_duty_env_len $00, $52, $80
	note G#5, 1
	sfx_duty_env_len $80, $F1, $80
	note D#6, 1
	sfx_duty_env_len $40, $52, $80
	note C_6, 1
	sfx_duty_env_len $00, $F1, $80
	note F_6, 1
	sfx_duty_env_len $80, $52, $80
	note D#6, 1
	sfx_duty_env_len $40, $F1, $80
	note G#5, 1
	sfx_duty_env_len $00, $52, $80
	note F_6, 1
	sfx_duty_env_len $80, $F1, $80
	note C_6, 1
	sfx_duty_env_len $40, $52, $80
	note G#5, 1
	sfx_duty_env_len $00, $F1, $80
	note D#6, 1
	sfx_duty_env_len $80, $52, $80
	note C_6, 1
	sfx_duty_env_len $40, $F1, $80
	note G#6, 1
	sfx_duty_env_len $00, $52, $80
	note D#6, 1
	sfx_duty_env_len $40, $62, $80
	note G#5, 1
	sfx_duty_env_len $00, $33, $80
	note G#6, 1
	sfx_duty_env_len $80, $62, $80
	note C_6, 1
	sfx_duty_env_len $40, $33, $80
	note G#5, 1
	sfx_duty_env_len $00, $62, $80
	note D#6, 1
	sfx_duty_env_len $80, $33, $80
	note C_6, 1
	sfx_duty_env_len $40, $62, $80
	note G#6, 1
	sfx_duty_env_len $00, $36, $80
	note D#6, 2
	sfx_duty_env_len $00, $35, $80
	note G#6, 2
	sfx_end

Sfx01:
	sfx_header $A0, $00, $F1, $80
	note F_5, 2
	sfx_duty_env_len $40, $F1, $80
	note A_5, 1
	sfx_duty_env_len $00, $52, $80
	note F_5, 1
	sfx_duty_env_len $80, $F1, $80
	note C_6, 1
	sfx_duty_env_len $40, $52, $80
	note A_5, 1
	sfx_duty_env_len $00, $F1, $80
	note D_6, 1
	sfx_duty_env_len $80, $52, $80
	note C_6, 1
	sfx_duty_env_len $40, $F1, $80
	note F_5, 1
	sfx_duty_env_len $00, $52, $80
	note D_6, 1
	sfx_duty_env_len $80, $F1, $80
	note A_5, 1
	sfx_duty_env_len $40, $52, $80
	note F_5, 1
	sfx_duty_env_len $00, $F1, $80
	note C_6, 1
	sfx_duty_env_len $80, $52, $80
	note A_5, 1
	sfx_duty_env_len $40, $F1, $80
	note F_6, 1
	sfx_duty_env_len $00, $52, $80
	note C_6, 1
	sfx_duty_env_len $40, $62, $80
	note F_5, 1
	sfx_duty_env_len $00, $33, $80
	note F_6, 1
	sfx_duty_env_len $80, $62, $80
	note A_5, 1
	sfx_duty_env_len $40, $33, $80
	note F_5, 1
	sfx_duty_env_len $00, $62, $80
	note C_6, 1
	sfx_duty_env_len $80, $33, $80
	note A_5, 1
	sfx_duty_env_len $40, $62, $80
	note F_6, 1
	sfx_duty_env_len $00, $36, $80
	note C_6, 2
	sfx_duty_env_len $00, $35, $80
	note F_6, 2
	sfx_end

Sfx00:
	sfx_header $A0, $00, $F1, $80
	note D_5, 2
	sfx_duty_env_len $40, $F1, $80
	note F#5, 1
	sfx_duty_env_len $00, $52, $80
	note D_5, 1
	sfx_duty_env_len $80, $F1, $80
	note A_5, 1
	sfx_duty_env_len $40, $52, $80
	note F#5, 1
	sfx_duty_env_len $00, $F1, $80
	note B_5, 1
	sfx_duty_env_len $80, $52, $80
	note A_5, 1
	sfx_duty_env_len $40, $F1, $80
	note D_5, 1
	sfx_duty_env_len $00, $52, $80
	note B_5, 1
	sfx_duty_env_len $80, $F1, $80
	note F#5, 1
	sfx_duty_env_len $40, $52, $80
	note D_5, 1
	sfx_duty_env_len $00, $F1, $80
	note A_5, 1
	sfx_duty_env_len $80, $52, $80
	note F#5, 1
	sfx_duty_env_len $40, $F1, $80
	note D_6, 1
	sfx_duty_env_len $00, $52, $80
	note A_5, 1
	sfx_duty_env_len $40, $62, $80
	note D_5, 1
	sfx_duty_env_len $00, $33, $80
	note D_6, 1
	sfx_duty_env_len $80, $62, $80
	note F#5, 1
	sfx_duty_env_len $40, $33, $80
	note D_5, 1
	sfx_duty_env_len $00, $62, $80
	note A_5, 1
	sfx_duty_env_len $80, $33, $80
	note F#5, 1
	sfx_duty_env_len $40, $62, $80
	note D_6, 1
	sfx_duty_env_len $00, $36, $80
	note A_5, 2
	sfx_duty_env_len $00, $35, $80
	note D_6, 2
	sfx_end


SECTION "DKC raw PCM set-up", ROMX[$4571], BANK[$50]

PcmInitHardware:
	ld a,$8F	; all channel DACs on, nothing triggered: NR50 then scales a constant level (as in Perfect Dark)
	ldh [rNR52],a
	xor a
	ldh [rNR50],a
	ld a,$FF
	ldh [rNR51],a
	xor a
	ldh [rNR14],a
	ldh [rNR10],a
	ldh [rNR11],a
	ldh [rNR12],a
	ldh [rNR13],a
	ldh [rNR24],a
	ldh [rNR21],a
	ldh [rNR22],a
	ldh [rNR23],a
	ldh [rNR30],a
	ldh [rNR43],a
	ldh [rNR42],a
	ldh [rNR41],a
	ldh [rNR34],a
	ldh [rNR30],a
	ldh [rNR31],a
	ldh [rNR33],a
	ld a,$FF
	ld hl,_AUD3WAVERAM
PcmInitHardware_Wave:
	ld [hl+],a
	bit 4,l
	jr nz,PcmInitHardware_Wave
	ld a,$20
	ldh [rNR32],a
	ld a,$FF
	ldh [rNR33],a
	ld a,$07
	ldh [rNR34],a
	ld a,$80
	ldh [rNR30],a
	ld a,$08
	ldh [rNR10],a
	ld a,$C7
	ldh [rNR11],a
	ld a,$F8
	ldh [rNR12],a
	ld a,$FF
	ldh [rNR13],a
	ld a,$07
	ldh [rNR14],a
	ld a,$FF
	ldh [rNR21],a
	ld a,$F8
	ldh [rNR22],a
	ld a,$FF
	ldh [rNR23],a
	ld a,$07
	ldh [rNR24],a
	ld a,$FF
	ldh [rNR41],a
	ldh [rNR43],a
	ld a,$F8
	ldh [rNR42],a
	xor a	; channel 3 DAC off again
	ldh [rNR30],a
	ld a,BANK(TblRawPcm)	; hRawPcmTable = TblRawPcm ($52:41C2)
	ldh [hRawPcmTableBank],a
	ld bc,TblRawPcm
	ld a,c
	ldh [hRawPcmTable],a
	ld a,b
	ldh [hRawPcmTable + 1],a
	ret

PcmSetStatVector:
	di	; the STAT vector ($0048: jp $C330) now jumps to RawPcmStatIsr
	ld a,[StatVector + 1]
	ld l,a
	ld a,[StatVector + 2]
	ld h,a
	inc hl
	ld bc,RawPcmStatIsr
	ld a,c
	ld [hl+],a
	ld [hl],b
	ei
	ret

SECTION "DKC raw PCM player", ROMX[$4442], BANK[$51]

RawPcmPlay:
	ld a,[$C8AA]	; c = raw sample number
	or a
	ret nz	; not while [$C8AA] is set
	push bc
	push hl
	ldh a,[hRomBank]
	push af
	ldh a,[hRawPcmTableBank]	; hRawPcmTable: bank, address
	ldh [hRomBank],a
	ld [$2000],a
	ld hl,hRawPcmTable
	ld a,[hl+]
	ld h,[hl]
	ld l,a
	ld b,$00
	sla c
	rl b
	sla c
	rl b
	add hl,bc
	ld a,[hl+]
	ld [wRawPcmBank],a	; bank
	ld a,[hl+]
	ld [wRawPcmAddr],a	; address
	ld a,[hl+]
	ld [wRawPcmAddr + 1],a
	ld a,[hl+]
	ldh [hRawPcmFrames],a	; length in frames
	ld hl,RawPcmStatIsr_Gate	; RawPcmStatIsr_Gate = jr z,+2: the ISR plays a byte on even lines
	ld a,$28
	ld [hl+],a
	ld a,$02
	ld [hl+],a
	pop af
	ldh [hRomBank],a
	ld [$2000],a
	pop hl
	pop bc
	ret

SECTION "DKC raw PCM ISR template", ROMX[$44B4], BANK[$51]

RawPcmStatIsrTemplate:	; copied to RawPcmStatIsr ($CCC0) by the module; the STAT vector jumps there
LOAD "DKC raw PCM STAT ISR", WRAM0[$CCC0]
RawPcmStatIsr:
	push af
	ldh a,[rLY]	; raster effects of the module at lines $2A and $3F
	cp $2A
	jr nz,RawPcmStatIsr_CCD1
	ldh a,[$FFE1]
	ldh [$FF43],a
	ldh a,[$FFE2]
	ldh [$FF42],a
	jr RawPcmStatIsr_CCDA
RawPcmStatIsr_CCD1:
	cp $3F
	jr nz,RawPcmStatIsr_CCDA
	xor a
	ldh [$FF43],a
	ldh [$FF42],a
RawPcmStatIsr_CCDA:
	ldh a,[rLY]
	and $01
RawPcmStatIsr_Gate:
	nop	; nop, nop while off; jr z,+2 while on
	nop
	pop af	; odd line (or off): nothing to play
	reti
RawPcmStatIsr_Play:
	ld a,$FF	; self-modified bank (RawPcmPlay)
	ld [$2000],a
	ld a,[$4000]	; self-modified address
	ldh [rNR50],a	; NR50 = sample byte
	push hl
	ld hl,wRawPcmAddr	; next byte (no bank change)
	inc [hl]
	jr nz,RawPcmStatIsr_CCF5
	inc l
	inc [hl]
RawPcmStatIsr_CCF5:
	ldh a,[hRomBank]
	ld [$2000],a
	pop hl
	pop af
	reti
ENDL

SECTION "DKC raw sample table", ROMX[$41C2], BANK[$52]

TblRawPcm:	; bank, address, length in frames (77 samples per frame)
	db $53
	dw $4000
	db 6	; 0
	db $53
	dw $41F1
	db 28	; 1
	db $53
	dw $4A45
	db 45	; 2
	db $53
	dw $57DF
	db 76	; 3
	db $53
	dw $6EAE
	db 57	; 4
	db $54
	dw $4000
	db 44	; 5
	db $54
	dw $4D33
	db 53	; 6
	db $54
	dw $5D12
	db 19	; 7
	db $54
	dw $62C9
	db 26	; 8
	db $55
	dw $6130
	db 58	; 9
	db $56
	dw $4000
	db 178	; 10

