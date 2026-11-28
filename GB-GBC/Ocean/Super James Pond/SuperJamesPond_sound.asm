; Super James Pond (E) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 7, $4000-$6C8B. Generated disassembly; rebuilds byte-identical.
; See SuperJamesPond_SoundDriver.md for the documentation.

		INCLUDE	"ocean_v1.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"SuperJamesPond_ram.inc"

SECTION "SuperJamesPondSound",ROMX[$4000],BANK[7]

; ---------------------------------------------------------------------------
; Jump table at the start of the bank; the game calls these vectors
; (same order as Parasol Stars).
; ---------------------------------------------------------------------------
SndKillAllSound::
	jp KillAllSound

SndKillTune::
	jp KillTune

SndKillSfx::
	jp KillSfx

SndInitTune::
	jp InitTune

SndInitSfx::
	jp InitSfx

SndRefresh::
	jp MzRefresh

; ---------------------------------------------------------------------------
; Stop all SFX and music, then switch the sound hardware off (NR30, NR50, NR51, NR52 = 0).
; ---------------------------------------------------------------------------
KillAllSound::
	call KillSfx
	call KillTune
	xor a
	ldh [rNR30],a
	ldh [rNR50],a
	ldh [rNR51],a
	ldh [rNR52],a
	ret

; ---------------------------------------------------------------------------
; Stop the music: clear MZ_STATUS and MZ_VOLUME of the four music channels.
; ---------------------------------------------------------------------------
KillTune::
	push af
	xor a
	ld [wMzChannel1+MZ_STATUS],a
	ld [wMzChannel2+MZ_STATUS],a
	ld [wMzChannel3+MZ_STATUS],a
	ld [wMzChannel4+MZ_STATUS],a
	ld [wMzChannel1+MZ_VOLUME],a
	ld [wMzChannel2+MZ_VOLUME],a
	ld [wMzChannel3+MZ_VOLUME],a
	ld [wMzChannel4+MZ_VOLUME],a
	pop af
	ret

; ---------------------------------------------------------------------------
; Stop all sound effects: clear MZ_STATUS of the four SFX channels.
; ---------------------------------------------------------------------------
KillSfx::
	push af
	xor a
	ld [wFxChannel1+MZ_STATUS],a
	ld [wFxChannel2+MZ_STATUS],a
	ld [wFxChannel3+MZ_STATUS],a
	ld [wFxChannel4+MZ_STATUS],a
	pop af
	ret

; ---------------------------------------------------------------------------
; Start tune A: wMzTune = A, DE = TblMzTune + A*8, then start each music channel whose
; list pointer is nonzero.
; ---------------------------------------------------------------------------
InitTune::
	ld l,a
	ld [wMzTune],a
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	ld a,l
	add a,LOW(TblMzTune)
	ld e,a
	ld a,h
	adc a,HIGH(TblMzTune)
	ld d,a
	ld hl,wMzChannel1+MZ_STATUS
	call InitMzChannel
	ld hl,wMzChannel2+MZ_STATUS
	call InitMzChannel
	ld hl,wMzChannel3+MZ_STATUS
	call InitMzChannel
	ld hl,wMzChannel4+MZ_STATUS
	call InitMzChannel
	ld hl,wMzUnused
	xor a
	ld [hli],a
	ld [hl],a
	ret

; ---------------------------------------------------------------------------
; HL = MZ_STATUS of a music channel, DE -> list pointer in the tune row.
; STATUS=$80, FLAGS=0, SEQ_CURR=DummyMzSeq, LST_CURR=list-1, SEQ_LOOP=1,
; AUTO_LEN=0 (MANUAL), NOTE_LEN=$0101: the first frame reads the first list entry.
; ---------------------------------------------------------------------------
InitMzChannel:
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	inc de
	ld b,a
	or c
	ret z
	ld [hl],$80
	inc hl
	ld [hl],$00
	inc hl
	ld [hl],LOW(DummyMzSeq)
	inc hl
	ld [hl],HIGH(DummyMzSeq)
	inc hl
	dec bc
	ld [hl],c
	inc hl
	ld [hl],b
	inc hl
	ld [hl],$01
	ld a,l
	add a,$0B
	ld l,a
	ld a,h
	adc a,$00
	ld h,a
	ld [hl],$00
	inc hl
	ld [hl],$01
	inc hl
	ld [hl],$01
	ret

DummyMzSeq:
	mz_end

; ---------------------------------------------------------------------------
; Start SFX A (numbered from 0): wMzSfx = A (never read), DE = TblFxList + A*8, then
; start each SFX channel with a nonzero pointer.
; ---------------------------------------------------------------------------
InitSfx::
	ld l,a
	ld [wMzSfx],a
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	ld a,l
	add a,LOW(TblFxList)
	ld e,a
	ld a,h
	adc a,HIGH(TblFxList)
	ld d,a
	ld hl,wFxChannel1+MZ_STATUS
	call InitFxChannel
	ld hl,wFxChannel2+MZ_STATUS
	call InitFxChannel
	ld hl,wFxChannel3+MZ_STATUS
	call InitFxChannel
	ld hl,wFxChannel4+MZ_STATUS

; ---------------------------------------------------------------------------
; As InitMzChannel, but SEQ_CURR = the SFX sequence and LST_CURR = DummyFxLst-1,
; so the sequence's END reads DummyFxLst (END) and the channel stops.
; ---------------------------------------------------------------------------
InitFxChannel:
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	inc de
	ld b,a
	or c
	ret z
	ld [hl],$80
	inc hl
	ld [hl],$00
	inc hl
	ld [hl],c
	inc hl
	ld [hl],b
	inc hl
	ld [hl],LOW(DummyFxLst-1)
	inc hl
	ld [hl],HIGH(DummyFxLst-1)
	inc hl
	ld [hl],$01
	ld a,l
	add a,$0B
	ld l,a
	ld a,h
	adc a,$00
	ld h,a
	ld [hl],$00
	inc hl
	ld [hl],$01
	inc hl
	ld [hl],$01
	ret

DummyFxLst:
	mz_end

; ---------------------------------------------------------------------------
; Once per frame. SP is saved and pointed at each channel block in turn: SFX ch1-4 first,
; then music ch1-4. Afterwards each voice's registers are written from the SFX block if that
; SFX channel is on, otherwise from the music block.
; ---------------------------------------------------------------------------
MzRefresh::
	ld [wMzSP],sp
	ld sp,wFxChannel1+MZ_STATUS
	call Mz60Hz
	ld sp,wFxChannel2+MZ_STATUS
	call Mz60Hz
	ld sp,wFxChannel3+MZ_STATUS
	call Mz60Hz
	ld sp,wFxChannel4+MZ_STATUS
	call Mz60Hz
	xor a
	ld [wMzPlaying],a
	ld sp,wMzChannel1+MZ_STATUS
	call Mz60Hz
	ld sp,wMzChannel2+MZ_STATUS
	call Mz60Hz
	ld sp,wMzChannel3+MZ_STATUS
	call Mz60Hz
	ld sp,wMzChannel4+MZ_STATUS
	call Mz60Hz
	ld hl,wMzSP
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld sp,hl
.ch1:
	ld hl,wFxChannel1+MZ_VOLUME
	ld a,[wFxChannel1+MZ_STATUS]
	or a
	jr nz,MzRefresh.l4147
	ld hl,wMzChannel1+MZ_VOLUME
.l4147:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l414E
	ldh [rNR12],a
.l414E:
	ld a,[hli]
	ldh [rNR13],a
	ld a,[hli]
	ldh [rNR14],a
	ld a,[hli]
	ldh [rNR11],a
.ch2:
	ld hl,wFxChannel2+MZ_VOLUME
	ld a,[wFxChannel2+MZ_STATUS]
	or a
	jr nz,MzRefresh.l4163
	ld hl,wMzChannel2+MZ_VOLUME
.l4163:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l416A
	ldh [rNR22],a
.l416A:
	ld a,[hli]
	ldh [rNR23],a
	ld a,[hli]
	ldh [rNR24],a
	ld a,[hli]
	ldh [rNR21],a
.ch3:
	ld hl,wFxChannel3+MZ_VOLUME
	ld a,[wFxChannel3+MZ_STATUS]
	or a
	jr nz,MzRefresh.l417F
	ld hl,wMzChannel3+MZ_VOLUME
.l417F:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4186
	ldh [rNR32],a
.l4186:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l419A
	ld hl,wMzChannel4+MZ_VOLUME
.l419A:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l41A1
	ldh [rNR42],a
.l41A1:
	ld a,[hli]
	ldh [rNR43],a
	ld a,[hli]
	ldh [rNR44],a
	ret

; ---------------------------------------------------------------------------
; One channel (block at SP+2). Count down MZ_NOTE_LEN; at 0 read the sequence, else do the
; per-frame effect. B holds MZ_FLAGS throughout; MzSaveFlags writes it back.
; ---------------------------------------------------------------------------
Mz60Hz:
	ld hl,sp+MZ_STATUS
	ld a,[hli]
	or a
	ret z
	ld [wMzPlaying],a
	ld b,[hl]
	ld hl,sp+MZ_VOLUME
	ld [hl],$FF
	ld hl,sp+MZ_PERIOD+1
	res 7,[hl]
	ld hl,sp+MZ_NOTE_LEN
	dec [hl]
	jp nz,MzFrame
	inc hl
	dec [hl]
	dec hl
	jp nz,MzFrame
	ld a,b
	and $F0
	ld b,a
	ld hl,sp+MZ_SEQ_CURR
	ld a,[hli]
	ld d,[hl]
	ld e,a

; ---------------------------------------------------------------------------
; Read sequence bytes at DE: notes go to MzNote, commands through TblMzCmd.
; ---------------------------------------------------------------------------
MzReadSeq:
	ld a,[de]
	inc de
	cp CMD_JUMP
	jp c,MzNote
	add a,LOW(TblMzCmd-CMD_JUMP)
	ld l,a
	ld a,HIGH(TblMzCmd-CMD_JUMP)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl

TblMzCmd:
	dw MzCmdJump	; $84 JUMP
	dw MzCmdEnd	; $86 END
	dw MzCmdLength	; $88 LENGTH
	dw MzCmdManual	; $8A MANUAL
	dw MzCmdTie	; $8C TIE
	dw MzCmdRest	; $8E REST
	dw MzCmdGliOn	; $90 GLION
	dw MzCmdGliOff	; $92 GLIOFF
	dw MzCmdEffOn	; $94 EFFON
	dw MzCmdEffOff	; $96 EFFOFF
	dw MzCmdVibOn	; $98 VIBON
	dw MzCmdVibOff	; $9A VIBOFF
	dw MzCmdArpOn	; $9C ARPON
	dw MzCmdArpOff	; $9E ARPOFF
	dw MzCmdEnv	; $A0 ENV
	dw MzCmdDrum	; $A2 DRUM
	dw MzCmdPoke	; $A4 POKE
	dw MzCmdWave	; $A6 WAVE
	dw MzCmdTmpWave	; $A8 TMP_WAVE
	dw MzCmdOldWave	; $AA OLD_WAVE
	dw MzCmdDuty	; $AC DUTY
	dw MzCmdSweep	; $AE SWEEP

MzCmdJump:
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	ld e,c
	ld d,a
	jr MzReadSeq

; ---------------------------------------------------------------------------
; END: repeat the sequence while MZ_SEQ_LOOP > 0, else read the list (LOOP / TRANS / JUMP /
; sequence number). A sequence number n is looked up in the current tune's own table:
; TblMzTuneSeq[wMzTune][n] (8-bit index). Any other list byte stops the channel.
; ---------------------------------------------------------------------------
MzCmdEnd:
	ld hl,sp+MZ_LST_CURR
	ld a,[hli]
	ld d,[hl]
	inc hl
	ld e,a
	ld a,[de]
	dec [hl]
	jr nz,MzCmdEnd.newSeq
	ld a,$01
	ld [hli],a
	xor a
	ld [hld],a
.readList:
	inc de
.readListByte:
	ld a,[de]
	cp CMD_LOOP
	jr c,MzCmdEnd.newSeq
	jr nz,MzCmdEnd.l4231
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l4231:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l423B
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l423B:
	cp CMD_JUMP
	jr nz,MzCmdEnd.stopChannel
	inc de
	ld a,[de]
	ld c,a
	inc de
	ld a,[de]
	ld e,c
	ld d,a
	jr MzCmdEnd.readListByte
.stopChannel:
	ld hl,sp+MZ_VOLUME
	xor a
	ld [hl],a
	ld hl,sp+MZ_STATUS
	ld [hl],a
	ret
.newSeq:
	dec hl
	ld [hl],d
	dec hl
	ld [hl],e
	add a,a
	ld e,a
	ld a,[wMzTune]
	add a,a
	add a,LOW(TblMzTuneSeq)
	ld l,a
	ld a,HIGH(TblMzTuneSeq)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld a,e
	add a,l
	ld l,a
	ld a,h
	adc a,$00
	ld h,a
	ld a,[hli]
	ld d,[hl]
	ld e,a
	jp MzReadSeq

MzCmdLength:
	ld a,[de]
	inc de
	ld hl,sp+MZ_AUTO_LEN
	ld [hl],a
	jp MzReadSeq

MzCmdManual:
	ld hl,sp+MZ_AUTO_LEN
	ld [hl],$00
	jp MzReadSeq

MzCmdTie:
	ld hl,sp+MZ_NOTE_LEN+1
	inc [hl]
	jp MzReadSeq

MzCmdRest:
	set 3,b
	ld hl,sp+MZ_VOLUME
	ld [hl],$00
	jp MzEventLength

MzCmdGliOn:
	set 5,b
	res 4,b
	ld hl,sp+MZ_GLI_TRAN
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	inc de
	ld [hli],a
	jp MzReadSeq

MzCmdGliOff:
	res 5,b
	jp MzReadSeq

MzCmdEffOn:
	set 4,b
	res 5,b
	ld hl,sp+MZ_EFF_TRAN
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	inc de
	ld [hli],a
	jp MzReadSeq

MzCmdEffOff:
	res 4,b
	jp MzReadSeq

MzCmdArpOn:
	set 7,b
	res 6,b
	ld a,[de]
	inc de
	add a,a
	add a,LOW(TblMzArp)
	ld l,a
	ld a,HIGH(TblMzArp)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld c,[hl]
	ld hl,sp+MZ_ARP_BASE
	ld [hli],a
	ld [hl],c
	jp MzReadSeq

MzCmdArpOff:
	res 7,b
	jp MzReadSeq

MzCmdVibOn:
	set 6,b
	res 7,b
	ld hl,sp+MZ_VIB_DEL
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	inc de
	ld [hl],a
	ld hl,sp+MZ_VIB_LEN
	ld a,[de]
	inc de
	ld [hl],a
	jp MzReadSeq

MzCmdVibOff:
	res 6,b
	jp MzReadSeq

MzCmdEnv:
	ld a,[de]
	inc de
	ld hl,sp+MZ_ENVELOPE
	ld [hl],a
	jp MzReadSeq

MzCmdDrum:
	set 2,b
	ld a,[de]
	inc de
	add a,a
	add a,LOW(TblMzDrum)
	ld l,a
	ld a,$00
	adc a,HIGH(TblMzDrum)
	ld h,a
	push de
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_VOLUME+2
	ld a,[de]
	inc de
	ld [hli],a
	inc hl
	ld a,[de]
	inc de
	ld [hld],a
	ld a,[de]
	inc de
	ld [hl],a
	ld hl,sp+MZ_DRUM_CURR+2
	ld a,e
	ld [hli],a
	ld [hl],d
	pop de
	jp MzEventLength

MzCmdPoke:
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	inc de
	ldh [c],a
	jp MzReadSeq

MzCmdWave:
	ld hl,wMzWavePtr
	ld a,e
	ld [hli],a
	ld [hl],d

MzCmdTmpWave:
	xor a
	ldh [rNR31],a
	ldh [rNR30],a
	ld c,$30
	ld l,e
	ld h,d
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	ld e,l
	ld d,h
	ld a,$80
	ldh [rNR30],a
	ldh [rNR34],a
	jp MzReadSeq

MzCmdOldWave:
	ld hl,wMzWavePtr
	ld a,[hli]
	ld h,[hl]
	ld l,a
	xor a
	ldh [rNR31],a
	ldh [rNR30],a
	ld c,$30
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	inc c
	ld a,[hli]
	ldh [c],a
	ld a,$80
	ldh [rNR30],a
	ldh [rNR34],a
	jp MzReadSeq

MzCmdDuty:
	ld a,[de]
	inc de
	ld hl,sp+MZ_DUTY
	ld [hl],a
	jp MzReadSeq

MzCmdSweep:
	set 1,b
	ld hl,sp+MZ_GLI_DELTA+1
	ld a,[de]
	inc de
	ld [hld],a
	ld a,[de]
	inc de
	ld [hld],a
	ld a,[de]
	inc de
	ld [hld],a
	ld a,[de]
	inc de
	push de
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld c,[hl]
	ld hl,sp+MZ_PERIOD+2
	ld [hli],a
	ld [hl],c
	jp MzNote.setPeriod

; ---------------------------------------------------------------------------
; A = note. Add MZ_SEQ_TRAN, set the period (with EFFON, GLION, VIBON or ARPON set-up),
; MZ_VOLUME = MZ_ENVELOPE (.setPeriod), then fall into MzEventLength.
; ---------------------------------------------------------------------------
MzNote:
	push de
	ld hl,sp+MZ_SEQ_TRAN+2
	add a,[hl]
	inc hl
	ld [hli],a
	bit 4,b
	jr z,MzNote.noEffect
	set 0,b
	add a,[hl]
	inc hl
	ld c,[hl]
	inc hl
	ld [hl],c
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld d,[hl]
	ld hl,sp+MZ_PERIOD+2
	ld [hli],a
	ld [hl],d
	jp MzNote.setPeriod
.noEffect:
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld d,[hl]
	ld hl,sp+MZ_PERIOD+2
	ld [hli],a
	ld [hl],d
	bit 5,b
	jr z,MzNote.noGlide
	set 1,b
	ld e,a
	ld hl,sp+MZ_NOTE+2
	ld a,[hl]
	ld hl,sp+MZ_GLI_TRAN+2
	add a,[hl]
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	sub e
	ld e,a
	ld a,[hli]
	sbc a,d
	ld d,a
	ld hl,sp+MZ_GLI_LEN+2
	ld a,[hli]
	ld [hli],a
	ld c,a
	ld a,e
	ld e,c
.l4432:
	sra d
	rra
	srl c
	jr nc,MzNote.l4432
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l4446
.l4441:
	add hl,hl
	srl e
	jr nc,MzNote.l4441
.l4446:
	ld e,l
	ld d,h
	ld hl,sp+MZ_PERIOD+2
	ld a,[hl]
	add a,e
	ld [hli],a
	ld a,[hl]
	adc a,d
	ld [hli],a
	jp MzNote.setPeriod
.noGlide:
	bit 6,b
	jr z,MzNote.noVibrato
	ld e,a
	ld hl,sp+MZ_NOTE+2
	ld a,[hl]
	ld hl,sp+MZ_VIB_TRAN+2
	add a,[hl]
	dec hl
	ld c,[hl]
	dec hl
	ld [hl],c
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	sub e
	ld e,a
	ld a,[hli]
	sbc a,d
	ld d,a
	ld hl,sp+MZ_VIB_LEN+2
	ld a,[hli]
	ld [hli],a
	ld c,a
	ld a,e
	sla c
.l4479:
	sra d
	rra
	srl c
	jr nc,MzNote.l4479
	ld [hli],a
	ld [hl],d
	jr MzNote.setPeriod
.noVibrato:
	bit 7,b
	jr z,MzNote.setPeriod
	ld hl,sp+MZ_ARP_BASE+2
	ld a,[hli]
	ld c,[hl]
	inc hl
	ld [hli],a
	ld [hl],c
.setPeriod:
	ld hl,sp+MZ_ENVELOPE+2
	ld a,[hli]
	ld [hl],a
	pop de

; ---------------------------------------------------------------------------
; Event duration (also entered by REST and DRUM): the AUTO_LEN value, or the next
; sequence byte in MANUAL mode. NOTE_LEN low += length, high += 1 (+carry);
; save the sequence pointer and set the trigger bit (MZ_PERIOD bit 15).
; ---------------------------------------------------------------------------
MzEventLength:
	ld hl,sp+MZ_AUTO_LEN
	ld a,[hli]
	or a
	jr nz,MzEventLength.l449C
	ld a,[de]
	inc de
.l449C:
	add a,[hl]
	ld [hli],a
	ld a,$01
	adc a,[hl]
	ld [hli],a
	ld hl,sp+MZ_SEQ_CURR
	ld [hl],e
	inc hl
	ld [hl],d
	ld hl,sp+MZ_PERIOD+1
	set 7,[hl]
	jp MzSaveFlags

; ---------------------------------------------------------------------------
; Between events: drum list, rest (nothing), glide, one-shot effect, vibrato, arpeggio.
; ---------------------------------------------------------------------------
MzFrame:
	bit 2,b
	jp nz,MzDrumFrame
	bit 3,b
	jp nz,MzSaveFlags
	bit 1,b
	jr z,MzFrame.noGlide
	ld hl,sp+MZ_GLI_DELTA
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_PERIOD
	ld a,[hl]
	sub e
	ld [hli],a
	ld e,a
	ld a,[hl]
	sbc a,d
	ld [hli],a
	ld hl,sp+MZ_GLI_LEN_V
	dec [hl]
	jp nz,MzSaveFlags
	res 1,b
	ld d,a
	jr MzFrame.startVibArp
.noGlide:
	bit 0,b
	jr z,MzFrame.noEffect
	ld hl,sp+MZ_EFF_LEN_V
	dec [hl]
	jp nz,MzSaveFlags
	res 0,b
	ld hl,sp+MZ_NOTE
	ld a,[hl]
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld d,[hl]
	ld hl,sp+MZ_PERIOD
	ld [hli],a
	ld [hl],d
	ld e,a
.startVibArp:
	bit 6,b
	jr z,MzFrame.startArp
	ld hl,sp+MZ_NOTE
	ld a,[hl]
	ld hl,sp+MZ_VIB_TRAN
	add a,[hl]
	dec hl
	ld c,[hl]
	dec hl
	ld [hl],c
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	sub e
	ld e,a
	ld a,[hli]
	sbc a,d
	ld d,a
	ld hl,sp+MZ_VIB_LEN
	ld a,[hli]
	ld [hli],a
	ld c,a
	ld a,e
	sla c
.l4519:
	sra d
	rra
	srl c
	jr nc,MzFrame.l4519
	ld [hli],a
	ld [hl],d
	jp MzSaveFlags
.startArp:
	bit 7,b
	jp z,MzSaveFlags
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld c,[hl]
	inc hl
	ld [hli],a
	ld [hl],c
	jp MzSaveFlags
.noEffect:
	bit 6,b
	jr z,MzFrame.noVibrato
	ld hl,sp+MZ_VIB_DEL_V
	ld a,[hld]
	or a
	jr nz,MzFrame.l455C
	ld a,[hld]
	ld e,[hl]
	ld d,a
	ld hl,sp+MZ_PERIOD
	ld a,[hl]
	add a,e
	ld [hli],a
	ld a,[hl]
	adc a,d
	ld [hli],a
	ld hl,sp+MZ_VIB_LEN
	ld a,[hli]
	dec [hl]
	jp nz,MzSaveFlags
	add a,a
	ld [hli],a
	xor a
	sub e
	ld [hli],a
	ld a,$00
	sbc a,d
	ld [hli],a
	jp MzSaveFlags
.l455C:
	inc hl
	dec [hl]
	jp MzSaveFlags
.noVibrato:
	bit 7,b
	jr z,MzSaveFlags
	ld hl,sp+MZ_ARP_CURR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	cp $80
	jr nz,MzFrame.l4577
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l4577:
	inc de
	ld [hl],d
	dec hl
	ld [hl],e
	ld hl,sp+MZ_NOTE
	add a,[hl]
	add a,a
	add a,LOW(TblMzFrq)
	ld l,a
	ld a,HIGH(TblMzFrq)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld c,[hl]
	ld hl,sp+MZ_PERIOD
	ld [hli],a
	ld [hl],c

; ---------------------------------------------------------------------------
; Store B back into MZ_FLAGS.
; ---------------------------------------------------------------------------
MzSaveFlags:
	ld hl,sp+MZ_FLAGS
	ld [hl],b
	ret

; ---------------------------------------------------------------------------
; Next (hi, lo) pair of the drum list into MZ_PERIOD; $FF ends the drum (REST flag, volume 0).
; ---------------------------------------------------------------------------
MzDrumFrame:
	ld hl,sp+MZ_DRUM_CURR
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,[de]
	cp $FF
	jr z,MzDrumFrame.end
	ld hl,sp+MZ_PERIOD+1
	ld [hld],a
	inc de
	ld a,[de]
	ld [hl],a
	inc de
	ld hl,sp+MZ_DRUM_CURR
	ld a,e
	ld [hli],a
	ld [hl],d
	jr MzSaveFlags
.end:
	res 2,b
	set 3,b
	ld hl,sp+MZ_VOLUME
	ld [hl],$00
	jr MzSaveFlags

; ---------------------------------------------------------------------------
; Period table: 2048 - 131072/f, C1 upward.
; ---------------------------------------------------------------------------
TblMzFrq:
	dw $002C, $009D, $0107, $016B, $01CA, $0223, $0277, $02C7, $0312, $0358, $039B, $03DA	; C1+
	dw $8416, $844E, $8483, $84B5, $84E5, $8511, $853B, $8563, $8589, $85AC, $85CD, $85ED	; C2+
	dw $460B, $4627, $4641, $465A, $4672, $4688, $469D, $46B1, $46C4, $46D6, $46E6, $46F6	; C3+
	dw $2705, $2713, $2720, $272D, $2739, $2744, $274E, $2758, $2762, $276B, $2773, $277B	; C4+
	dw $1782, $1789, $1790, $1796, $179C, $17A2, $17A7, $17AC, $17B1, $17B5, $17B9, $17BD	; C5+
	dw $0FC1, $0FC4, $0FC8, $0FCB, $0FCE, $0FD1, $0FD3, $0FD6, $0FD8, $0FDA, $0FDC, $0FDE	; C6+
	dw $0BE0, $0BE2, $0BE4, $0BE5, $0BE7, $0BE8, $0BE9, $0BEB, $0BEC, $0BED, $0BEE, $0BEF	; C7+
	dw $09F0, $09F1, $09F2, $09F2, $09F3, $09F4, $09F4, $09F5, $09F6, $09F6, $09F7, $0000	; C8+
	dw $00FF	; $60+

TblMzDrum:
	dw Drum00	; 0
	dw Drum01	; 1
	dw Drum02	; 2
	dw Drum03	; 3
	dw Drum04	; 4
	dw Drum05	; 5
	dw Drum06	; 6
	dw Drum07	; 7
	dw Drum08	; 8
	dw Drum09	; 9
	dw Drum10	; 10
	dw Drum11	; 11
	dw Drum12	; 12
	dw Drum13	; 13
	dw Drum14	; 14
	dw Drum15	; 15
	dw Drum16	; 16
	dw Drum17	; 17

Drum00:
	drum_vol $61
	drum_step $00,$59
	drum_step $00,$5B
	drum_step $00,$5B
	drum_step $00,$5D
	drum_step $00,$5F
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_end

Drum01:
	drum_vol $62
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$59
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$59
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_end

Drum03:
	drum_vol $42
	drum_step $00,$11
	drum_step $00,$12
	drum_step $00,$13
	drum_step $00,$14
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_end

Drum02:
	drum_vol $41
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_step $00,$32
	drum_step $00,$10
	drum_end

Drum04:
	drum_vol $71
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$59
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_end

Drum05:
	drum_vol $65
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$59
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$81
	drum_step $00,$51
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_end

Drum06:
	drum_vol $61
	drum_step $00,$22
	drum_step $00,$12
	drum_step $00,$13
	drum_step $00,$14
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$14
	drum_step $00,$13
	drum_step $00,$12
	drum_end

Drum07:
	drum_vol $62
	drum_step $00,$49
	drum_step $00,$59
	drum_step $00,$69
	drum_step $00,$79
	drum_step $00,$89
	drum_step $00,$89
	drum_end

Drum08:
	drum_vol $42
	drum_step $00,$39
	drum_step $00,$3B
	drum_step $00,$5B
	drum_step $00,$5D
	drum_step $00,$5F
	drum_step $00,$60
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$30
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_end

Drum09:
	drum_vol $71
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$59
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$00
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_end

Drum10:
	drum_vol $A1
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_step $00,$75
	drum_end

Drum11:
	drum_vol $81
	drum_step $00,$79
	drum_step $00,$1B
	drum_step $00,$5B
	drum_step $00,$5D
	drum_step $00,$2F
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$60
	drum_end

Drum12:
	drum_vol $61
	drum_step $00,$69
	drum_step $00,$6A
	drum_step $00,$6B
	drum_step $00,$6C
	drum_step $00,$70
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$50
	drum_step $00,$50
	drum_step $00,$50
	drum_step $00,$50
	drum_step $00,$50
	drum_step $00,$40
	drum_end

Drum13:
	drum_vol $41
	drum_step $00,$11
	drum_step $00,$12
	drum_step $00,$13
	drum_step $00,$14
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$14
	drum_step $00,$13
	drum_step $00,$12
	drum_step $00,$15
	drum_step $00,$14
	drum_step $00,$13
	drum_step $00,$12
	drum_step $00,$15
	drum_step $00,$14
	drum_step $00,$13
	drum_step $00,$12
	drum_end

Drum14:
	drum_vol $B2
	drum_step $00,$50
	drum_step $00,$50
	drum_step $00,$60
	drum_step $00,$60
	drum_step $00,$70
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_end

Drum15:
	drum_vol $42
	drum_step $00,$59
	drum_step $00,$5B
	drum_step $00,$5B
	drum_step $00,$5B
	drum_step $00,$5C
	drum_step $00,$5B
	drum_end

Drum16:
	drum_vol $62
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$20
	drum_step $00,$40
	drum_step $00,$31
	drum_step $00,$51
	drum_step $00,$41
	drum_step $00,$59
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$00
	drum_step $00,$90
	drum_step $00,$00
	drum_step $00,$00
	drum_step $00,$51
	drum_step $00,$11
	drum_step $00,$81
	drum_step $00,$73
	drum_step $00,$80
	drum_step $00,$00
	drum_step $00,$51
	drum_step $00,$11
	drum_step $00,$11
	drum_step $00,$31
	drum_step $00,$31
	drum_step $00,$21
	drum_step $00,$21
	drum_step $00,$11
	drum_end

Drum17:
	drum_vol $C3
	drum_step $00,$39
	drum_step $00,$3B
	drum_step $00,$3B
	drum_step $00,$3B
	drum_step $00,$5C
	drum_step $00,$5B
	drum_step $00,$AD
	drum_step $00,$5D
	drum_step $00,$3D
	drum_step $00,$3D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$AD
	drum_step $00,$7D
	drum_step $00,$7D
	drum_step $00,$7D
	drum_end

TblMzArp:
	dw Arp00	; 0
	dw Arp01	; 1
	dw Arp02	; 2
	dw Arp03	; 3
	dw Arp04	; 4
	dw Arp05	; 5

Arp00:
	db 1, 0
	arp_end

Arp01:
	db 1, 19, 24, 28
	arp_end

Arp02:
	db 1, 24, 30, 32
	arp_end

Arp03:
	db 1, 23, 29, 31
	arp_end

Arp04:
	db 1, 31, 36, 40
	arp_end

Arp05:
	db 1, 15, 2, 5, 13, 11, 2, 24
	arp_end

TblFxList:
	dw 0, Fx00_Ch2, 0, 0	; sfx 0
	dw Fx01_Ch1, 0, 0, 0	; sfx 1
	dw 0, 0, 0, Fx02_Ch4	; sfx 2
	dw Fx03_Ch1, 0, 0, 0	; sfx 3
	dw 0, Fx04_Ch2, 0, 0	; sfx 4
	dw 0, Fx05_Ch2, 0, 0	; sfx 5
	dw 0, 0, 0, Fx06_Ch4	; sfx 6
	dw 0, Fx07_Ch2, 0, 0	; sfx 7
	dw Fx08_Ch1, 0, 0, 0	; sfx 8
	dw 0, Fx09_Ch2, 0, 0	; sfx 9
	dw 0, 0, 0, Fx10_Ch4	; sfx 10

Fx00_Ch2:
	mz_duty $80
	mz_glion -8, 6
	mz_env $D6
	mz_note C4, 8
	mz_env $96
	mz_note C4, 3
	mz_env $76
	mz_note C4, 8
	mz_glioff
	mz_end

Fx01_Ch1:
	mz_duty $80
	mz_length 4
	mz_env $D2
	mz_note C5
	mz_env $D2
	mz_note E5
	mz_env $D2
	mz_note G5
	mz_env $C2
	mz_note C6
	mz_env $C2
	mz_note C5
	mz_env $C2
	mz_note E5
	mz_env $A2
	mz_note G5
	mz_env $A2
	mz_note C6
	mz_env $A2
	mz_note C5
	mz_env $92
	mz_note E5
	mz_env $92
	mz_note G5
	mz_env $92
	mz_note C6
	mz_env $82
	mz_note C5
	mz_env $83
	mz_note E5
	mz_env $73
	mz_note G5
	mz_env $63
	mz_note C6
	mz_env $52
	mz_note C5
	mz_env $52
	mz_note E5
	mz_env $52
	mz_note G5
	mz_env $51
	mz_note C6
	mz_end

Fx02_Ch4:
	mz_length 12
	mz_drum 14
	mz_end

Fx03_Ch1:
	mz_duty $80
	mz_env $D3
	mz_glion -2, 18
	mz_length 18
	mz_note C2
	mz_rest
	mz_manual
	mz_end

Fx04_Ch2:
	mz_env $98
	mz_duty $80
	mz_length 24
	mz_glion 3, 24
	mz_note C4
	mz_rest
	mz_glioff
	mz_manual
	mz_end

Fx05_Ch2:
	mz_env $D6
	mz_duty $80
	mz_length 4
	mz_env $D5
	mz_note C4
	mz_env $C5
	mz_note G4
	mz_env $B5
	mz_note C5
	mz_env $D5
	mz_note DS4
	mz_env $C5
	mz_note GS4
	mz_env $B4
	mz_note DS5
	mz_env $D4
	mz_note F4
	mz_env $C4
	mz_note C5
	mz_env $B4
	mz_note F5
	mz_env $A4
	mz_note C6
	mz_env $93
	mz_note AS4
	mz_env $83
	mz_note F5
	mz_env $73
	mz_note C6
	mz_env $73
	mz_note C5
	mz_env $73
	mz_note C6
	mz_env $63
	mz_note F5
	mz_env $62
	mz_note C5
	mz_env $62
	mz_note C6
	mz_env $61
	mz_note F5
	mz_manual
	mz_arpoff
	mz_end

Fx06_Ch4:
	mz_length 8
	mz_drum 16
	mz_end

Fx07_Ch2:
	mz_env $B6
	mz_duty $80
	mz_arpon 2
	mz_note C4, 12
	mz_env $55
	mz_note C4, 13
	mz_arpoff
	mz_end

Fx08_Ch1:
	mz_env $A3
	mz_duty $40
	mz_glion 5, 18
	mz_note C4, 18
	mz_glioff
	mz_end

Fx09_Ch2:
	mz_env $E6
	mz_duty $80
	mz_arpon 5
	mz_note C2, 12
	mz_env $73
	mz_note C2, 18
	mz_arpoff
	mz_end

Fx10_Ch4:
	mz_drum 17, 24
	mz_end

TblMzTune:
	dw Tune00_Ch1, Tune00_Ch2, Tune00_Ch3, Tune00_Ch4	; tune 0
	dw Tune01_Ch1, Tune01_Ch2, Tune01_Ch3, Tune01_Ch4	; tune 1
	dw Tune02_Ch1, Tune02_Ch2, Tune02_Ch3, Tune02_Ch4	; tune 2
	dw Tune03_Ch1, Tune03_Ch2, Tune03_Ch3, Tune03_Ch4	; tune 3
	dw Tune04_Ch1, Tune04_Ch2, Tune04_Ch3, Tune04_Ch4	; tune 4
	dw Tune05_Ch1, Tune05_Ch2, Tune05_Ch3, Tune05_Ch4	; tune 5
	dw Tune06_Ch1, Tune06_Ch2, Tune06_Ch3, Tune06_Ch4	; tune 6
	dw Tune07_Ch1, Tune07_Ch2, Tune07_Ch3, Tune07_Ch4	; tune 7

TblMzTuneSeq:
	dw TblMzSeqA	; tune 0
	dw TblMzSeqA	; tune 1
	dw TblMzSeqA	; tune 2
	dw TblMzSeqA	; tune 3
	dw TblMzSeqA	; tune 4
	dw TblMzSeqA	; tune 5
	dw TblMzSeqB	; tune 6
	dw TblMzSeqB	; tune 7
	dw TblMzSeqB	; tune 8 (no such tune)
	dw TblMzSeqB	; tune 9 (no such tune)
	dw TblMzSeqB	; tune 10 (no such tune)

TblMzSeqA:
	dw SeqA000	; 0
	dw SeqA001	; 1
	dw SeqA002	; 2
	dw SeqA003	; 3
	dw SeqA004	; 4
	dw SeqA005	; 5
	dw SeqA006	; 6
	dw SeqA007	; 7
	dw SeqA008	; 8
	dw SeqA009	; 9
	dw SeqA010	; 10
	dw SeqA011	; 11
	dw SeqA012	; 12
	dw SeqA013	; 13
	dw SeqA014	; 14
	dw SeqA015	; 15
	dw SeqA016	; 16
	dw SeqA017	; 17
	dw SeqA018	; 18
	dw SeqA019	; 19
	dw SeqA020	; 20
	dw SeqA021	; 21
	dw SeqA022	; 22
	dw SeqA023	; 23
	dw SeqA024	; 24
	dw SeqA025	; 25
	dw SeqA026	; 26
	dw SeqA027	; 27
	dw SeqA028	; 28
	dw SeqA029	; 29
	dw SeqA030	; 30
	dw SeqA031	; 31
	dw SeqA032	; 32
	dw SeqA033	; 33
	dw SeqA034	; 34
	dw SeqA035	; 35
	dw SeqA036	; 36
	dw SeqA037	; 37
	dw SeqA038	; 38
	dw SeqA039	; 39
	dw SeqA040	; 40
	dw SeqA041	; 41
	dw SeqA042	; 42
	dw SeqA043	; 43
	dw SeqA044	; 44
	dw SeqA045	; 45
	dw SeqA046	; 46
	dw SeqA046	; 47
	dw SeqA048	; 48
	dw SeqA049	; 49
	dw SeqA050	; 50
	dw SeqA051	; 51
	dw SeqA052	; 52
	dw SeqA053	; 53
	dw SeqA054	; 54
	dw SeqA055	; 55
	dw SeqA056	; 56
	dw SeqA057	; 57
	dw SeqA058	; 58
	dw SeqA059	; 59
	dw SeqA060	; 60
	dw SeqA061	; 61
	dw SeqA062	; 62
	dw SeqA063	; 63
	dw SeqA064	; 64
	dw SeqA065	; 65
	dw SeqA066	; 66
	dw SeqA067	; 67
	dw SeqA068	; 68
	dw SeqA069	; 69
	dw SeqA070	; 70
	dw SeqA071	; 71
	dw SeqA072	; 72
	dw SeqA073	; 73
	dw SeqA074	; 74
	dw SeqA075	; 75
	dw SeqA076	; 76
	dw SeqA077	; 77
	dw SeqA078	; 78
	dw SeqA079	; 79
	dw SeqA080	; 80
	dw SeqA081	; 81
	dw SeqA082	; 82
	dw SeqA083	; 83
	dw SeqA084	; 84
	dw SeqA085	; 85
	dw SeqA086	; 86
	dw SeqA087	; 87
	dw SeqA088	; 88
	dw SeqA089	; 89
	dw SeqA090	; 90
	dw SeqA091	; 91
	dw SeqA092	; 92
	dw SeqA093	; 93
	dw SeqA094	; 94
	dw SeqA095	; 95
	dw SeqA096	; 96
	dw SeqA097	; 97
	dw SeqA098	; 98
	dw SeqA099	; 99
	dw SeqA100	; 100
	dw SeqA101	; 101
	dw SeqA102	; 102
	dw SeqA103	; 103
	dw SeqA104	; 104
	dw SeqA105	; 105
	dw SeqA106	; 106
	dw SeqA107	; 107
	dw SeqA108	; 108
	dw SeqA109	; 109
	dw SeqA110	; 110
	dw SeqA111	; 111
	dw SeqA112	; 112
	dw SeqA113	; 113
	dw SeqA114	; 114
	dw SeqA115	; 115
	dw SeqA116	; 116
	dw SeqA117	; 117

TblMzSeqB:
	dw SeqB000	; 0
	dw SeqB001	; 1
	dw SeqB002	; 2
	dw SeqB003	; 3
	dw SeqB004	; 4
	dw SeqB005	; 5
	dw SeqB006	; 6
	dw SeqB007	; 7
	dw SeqB008	; 8
	dw SeqB009	; 9
	dw SeqB010	; 10
	dw SeqB011	; 11
	dw SeqB012	; 12
	dw SeqB013	; 13
	dw SeqB014	; 14
	dw SeqB015	; 15
	dw SeqB016	; 16
	dw SeqB017	; 17
	dw SeqB018	; 18
	dw SeqB019	; 19
	dw SeqB020	; 20
	dw SeqB021	; 21
	dw SeqB022	; 22
	dw SeqB023	; 23
	dw SeqB024	; 24
	dw SeqB025	; 25
	dw SeqB026	; 26
	dw SeqB027	; 27
	dw SeqB028	; 28
	dw SeqB029	; 29
	dw SeqB030	; 30
	dw SeqB031	; 31
	dw SeqB032	; 32
	dw SeqB033	; 33
	dw SeqB034	; 34
	dw SeqB035	; 35
	dw SeqB036	; 36
	dw SeqB037	; 37
	dw SeqB038	; 38
	dw SeqB039	; 39
	dw SeqB040	; 40
	dw SeqB041	; 41
	dw SeqB042	; 42
	dw SeqB043	; 43
	dw SeqB044	; 44
	dw SeqB045	; 45
	dw SeqB046	; 46
	dw SeqB047	; 47
	dw SeqB048	; 48
	dw SeqB049	; 49
	dw SeqB050	; 50
	dw SeqB051	; 51
	dw SeqB052	; 52
	dw SeqB053	; 53
	dw SeqB054	; 54
	dw SeqB055	; 55
	dw SeqB056	; 56
	dw SeqB057	; 57
	dw SeqB058	; 58
	dw SeqB059	; 59
	dw SeqB060	; 60
	dw SeqB061	; 61
	dw SeqB062	; 62
	dw SeqB063	; 63
	dw SeqB064	; 64
	dw SeqB065	; 65
	dw SeqB066	; 66
	dw SeqB067	; 67
	dw SeqB068	; 68
	dw SeqB069	; 69
	dw SeqB070	; 70
	dw SeqB071	; 71
	dw SeqB072	; 72
	dw SeqB073	; 73
	dw SeqB074	; 74
	dw SeqB075	; 75
	dw SeqB076	; 76
	dw SeqB077	; 77
	dw SeqB078	; 78
	dw SeqB079	; 79

Tune00_Ch3:
	mz_seq 21
	mz_trans -2
	mz_seq 9
	mz_trans -2
	mz_seq 3
	mz_trans -2
	mz_seq 0
	mz_trans -2
	mz_seq 12
	mz_trans -2
	mz_seq 15
	mz_trans -2
	mz_seq 18
	mz_jump Tune00_Ch3

Tune00_Ch2:
	mz_seq 21
	mz_trans -2
	mz_seq 10
	mz_trans -2
	mz_seq 4
	mz_trans -2
	mz_seq 1
	mz_trans -2
	mz_seq 13
	mz_trans -2
	mz_seq 16
	mz_trans -2
	mz_seq 19
	mz_jump Tune00_Ch2

Tune00_Ch1:
	mz_seq 21
	mz_trans 10
	mz_seq 11
	mz_trans 10
	mz_seq 5
	mz_trans 10
	mz_seq 2
	mz_trans 10
	mz_seq 14
	mz_trans 10
	mz_seq 17
	mz_trans 10
	mz_seq 20
	mz_jump Tune00_Ch1

Tune00_Ch4:
	mz_seq 22
	mz_jump Tune00_Ch4

SeqA021:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_end

SeqA022:
	mz_length 12
	mz_drum 0
	mz_drum 2
	mz_end

SeqA000:
	mz_env $21
	mz_length 12
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note B2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_end

SeqA001:
	mz_env $82
	mz_duty $C0
	mz_length 12
	mz_note C3
	mz_note C3
	mz_note E3
	mz_note E3
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note F3
	mz_note F3
	mz_length 24
	mz_note D3
	mz_length 12
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_end

SeqA002:
	mz_env $74
	mz_effon 12, 1
	mz_duty $C0
	mz_length 12
	mz_note C4
	mz_note G3
	mz_note E3
	mz_note C3
	mz_note C4
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note B3
	mz_note G3
	mz_note D3
	mz_note B3
	mz_note C4
	mz_note G3
	mz_length 24
	mz_note E3
	mz_effoff
	mz_end

SeqA003:
	mz_manual
	mz_arpoff
	mz_env $21
	mz_length 12
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note B2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_end

SeqA004:
	mz_env $82
	mz_length 12
	mz_note C3
	mz_note C3
	mz_note E3
	mz_note E3
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note F3
	mz_note F3
	mz_note D3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_note C3
	mz_end

SeqA005:
	mz_env $72
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note C3
	mz_note C3
	mz_note E3
	mz_note E3
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note D3
	mz_note D3
	mz_length 24
	mz_note B2
	mz_note C3
	mz_note C3
	mz_end

SeqA006:	; not used by any tune list
	mz_env $21
	mz_length 8
	mz_note F2
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note F2
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G1
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G1
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note F2
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note F2
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note D2
	mz_env $31
	mz_arpon 3
	mz_note G2
	mz_arpoff
	mz_env $21
	mz_note FS1
	mz_env $31
	mz_arpon 3
	mz_note G2
	mz_arpoff
	mz_env $21
	mz_note G1
	mz_env $31
	mz_arpon 3
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note B1
	mz_env $31
	mz_arpon 3
	mz_note F3
	mz_arpoff
	mz_end

SeqA007:	; not used by any tune list
	mz_env $72
	mz_length 8
	mz_note A3
	mz_note A3
	mz_length 16
	mz_note F3
	mz_length 8
	mz_note G3
	mz_note G3
	mz_length 16
	mz_note E3
	mz_length 8
	mz_note F3
	mz_note F3
	mz_note D3
	mz_note D3
	mz_note G3
	mz_note G3
	mz_length 16
	mz_note E3
	mz_length 8
	mz_note A3
	mz_note A3
	mz_length 16
	mz_note F3
	mz_length 8
	mz_note G3
	mz_note G3
	mz_length 16
	mz_note E3
	mz_length 8
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_note D3
	mz_note G3
	mz_note A3
	mz_note B3
	mz_note G3
	mz_end

SeqA008:	; not used by any tune list
	mz_env $74
	mz_length 8
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note C4
	mz_note C4
	mz_note G3
	mz_note E3
	mz_note C4
	mz_note B3
	mz_note G3
	mz_note D3
	mz_note B3
	mz_note C4
	mz_note G3
	mz_note E3
	mz_note C4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note C4
	mz_note C4
	mz_note G3
	mz_note E3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note C4
	mz_note D4
	mz_note B3
	mz_end

SeqA009:
	mz_manual
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$44,$44,$44,$44,$44,$44,$66,$88
	mz_env $21
	mz_length 12
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note B2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_end

SeqA010:
	mz_manual
	mz_env $82
	mz_length 12
	mz_note C3
	mz_note C3
	mz_note E3
	mz_note E3
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note F3
	mz_note F3
	mz_length 24
	mz_note D3
	mz_length 12
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_end

SeqA011:
	mz_manual
	mz_env $72
	mz_vibon 6, 1, 2
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note C3
	mz_note C3
	mz_note E3
	mz_note E3
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note D3
	mz_note D3
	mz_length 24
	mz_note B2
	mz_length 12
	mz_note E3
	mz_note E3
	mz_length 24
	mz_note C3
	mz_end

SeqA012:
	mz_env $21
	mz_length 12
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note B2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G2
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C3
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_end

SeqA013:
	mz_env $82
	mz_length 12
	mz_note C3
	mz_note C3
	mz_note E3
	mz_note E3
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note F3
	mz_note F3
	mz_note D3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_note C3
	mz_end

SeqA014:
	mz_env $74
	mz_effon 12, 1
	mz_length 12
	mz_note C4
	mz_note G3
	mz_note E3
	mz_note C3
	mz_note C4
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note B3
	mz_note G3
	mz_note D3
	mz_note B3
	mz_length 24
	mz_note C4
	mz_env $75
	mz_length 12
	mz_note C3
	mz_note AS2
	mz_effoff
	mz_end

SeqA015:
	mz_env $21
	mz_length 12
	mz_note F2
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note A1
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note E1
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note B1
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note G1
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note E1
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_end

SeqA016:
	mz_env $74
	mz_length 12
	mz_note A3
	mz_note A3
	mz_length 24
	mz_note F3
	mz_length 12
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note F3
	mz_note F3
	mz_note D3
	mz_note D3
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_end

SeqA017:
	mz_env $75
	mz_length 24
	mz_note C3
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_end

SeqA018:
	mz_env $21
	mz_length 12
	mz_note F2
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note A1
	mz_env $31
	mz_arpon 1
	mz_note F3
	mz_arpoff
	mz_env $21
	mz_note C2
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note E1
	mz_arpon 1
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note D2
	mz_env $31
	mz_arpon 3
	mz_note G2
	mz_arpoff
	mz_env $21
	mz_note FS1
	mz_env $31
	mz_arpon 3
	mz_note G2
	mz_arpoff
	mz_env $21
	mz_note G1
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_env $21
	mz_note B1
	mz_arpon 3
	mz_env $31
	mz_note C3
	mz_arpoff
	mz_end

SeqA019:
	mz_env $74
	mz_length 12
	mz_note A3
	mz_note A3
	mz_length 24
	mz_note F3
	mz_length 12
	mz_note G3
	mz_note G3
	mz_length 24
	mz_note E3
	mz_length 12
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_note D3
	mz_note G3
	mz_note A3
	mz_note B3
	mz_note G3
	mz_end

SeqA020:
	mz_env $75
	mz_length 24
	mz_note C3
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note D3
	mz_note A2
	mz_note D3
	mz_note G2
	mz_end

Tune01_Ch3:
	mz_seq 21
	mz_trans -14
	mz_seq 23
	mz_trans -14
	mz_seq 23
	mz_trans -14
	mz_seq 23
	mz_trans -14
	mz_seq 23
	mz_trans -14
	mz_seq 26
	mz_trans -14
	mz_seq 26
	mz_trans -14
	mz_seq 26
	mz_trans -14
	mz_seq 26
	mz_trans -14
	mz_seq 29
	mz_trans -14
	mz_seq 32
	mz_trans -14
	mz_seq 29
	mz_trans -14
	mz_seq 32
	mz_trans -14
	mz_seq 35
	mz_trans -14
	mz_seq 38
	mz_trans -14
	mz_seq 35
	mz_trans -14
	mz_seq 38
	mz_trans -14
	mz_seq 29
	mz_trans -14
	mz_seq 32
	mz_trans -14
	mz_seq 29
	mz_trans -14
	mz_seq 32
	mz_trans -14
	mz_seq 35
	mz_trans -14
	mz_seq 38
	mz_trans -14
	mz_seq 35
	mz_trans -14
	mz_seq 38
	mz_jump Tune01_Ch3

Tune01_Ch2:
	mz_trans -14
	mz_seq 24
	mz_trans -14
	mz_seq 24
	mz_trans -14
	mz_seq 24
	mz_trans -14
	mz_seq 24
	mz_trans 10
	mz_seq 27
	mz_trans 10
	mz_seq 27
	mz_trans 10
	mz_seq 27
	mz_trans 10
	mz_seq 27
	mz_trans 10
	mz_seq 30
	mz_trans 10
	mz_seq 33
	mz_trans 10
	mz_seq 30
	mz_trans 10
	mz_seq 33
	mz_trans 10
	mz_seq 36
	mz_trans 10
	mz_seq 39
	mz_trans 10
	mz_seq 36
	mz_trans 10
	mz_seq 39
	mz_trans 10
	mz_seq 30
	mz_trans 10
	mz_seq 33
	mz_trans 10
	mz_seq 30
	mz_trans 10
	mz_seq 33
	mz_trans 10
	mz_seq 36
	mz_trans 10
	mz_seq 39
	mz_trans 10
	mz_seq 36
	mz_trans 10
	mz_seq 39
	mz_jump Tune01_Ch2

Tune01_Ch1:
	mz_trans -14
	mz_seq 25
	mz_trans -14
	mz_seq 25
	mz_trans -14
	mz_seq 25
	mz_trans -14
	mz_seq 25
	mz_trans 10
	mz_seq 28
	mz_trans 10
	mz_seq 28
	mz_trans 10
	mz_seq 28
	mz_trans 10
	mz_seq 28
	mz_trans 10
	mz_seq 31
	mz_trans 10
	mz_seq 34
	mz_trans 10
	mz_seq 31
	mz_trans 10
	mz_seq 34
	mz_trans 10
	mz_seq 37
	mz_trans 10
	mz_seq 40
	mz_trans 10
	mz_seq 37
	mz_trans 10
	mz_seq 40
	mz_trans 10
	mz_seq 31
	mz_trans 10
	mz_seq 34
	mz_trans 10
	mz_seq 31
	mz_trans 10
	mz_seq 34
	mz_trans 10
	mz_seq 37
	mz_trans 10
	mz_seq 40
	mz_trans 10
	mz_seq 41
	mz_trans 10
	mz_seq 40
	mz_jump Tune01_Ch1

Tune01_Ch4:
	mz_loop 7
	mz_seq 43
	mz_seq 44
.loop:
	mz_seq 42
	mz_jump Tune01_Ch4.loop

SeqA023:
	mz_wave $55,$55,$55,$58,$00,$00,$00,$00,$55,$55,$55,$55,$00,$00,$00,$00
	mz_manual
	mz_env $21
	mz_length 4
	mz_note G2
	mz_rest
	mz_rest
	mz_note G2
	mz_rest
	mz_rest
	mz_note AS2
	mz_rest
	mz_rest
	mz_note F2
	mz_rest
	mz_rest
	mz_note G2
	mz_rest
	mz_rest
	mz_note G2
	mz_rest
	mz_rest
	mz_note AS2
	mz_rest
	mz_rest
	mz_length 12
	mz_note F2
	mz_end

SeqA024:
	mz_env $52
	mz_duty $40
	mz_manual
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_end

SeqA025:
	mz_manual
	mz_duty $00
	mz_glion 2, 1
	mz_env $72
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_glioff
	mz_duty $C0
	mz_effon 12, 2
	mz_env $67
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_effoff
	mz_end

SeqA026:
	mz_env $21
	mz_length 12
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_end

SeqA027:
	mz_env $71
	mz_length 12
	mz_note E2
	mz_note E2
	mz_note G2
	mz_note D2
	mz_note E2
	mz_note E2
	mz_note G2
	mz_note D2
	mz_end

SeqA028:
	mz_env $71
	mz_length 12
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_env $72
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_end

SeqA029:
	mz_env $21
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_end

SeqA030:
	mz_effon 12, 1
	mz_env $71
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_end

SeqA031:
	mz_env $77
	mz_duty $80
	mz_vibon 18, 1, 2
	mz_length 36
	mz_glion -2, 2
	mz_note G2
	mz_glioff
	mz_note F2
	mz_length 72
	mz_note G2
	mz_end

SeqA032:
	mz_env $21
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_end

SeqA033:
	mz_env $71
	mz_length 12
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note AS2
	mz_note F2
	mz_end

SeqA034:
	mz_env $77
	mz_length 24
	mz_note D2
	mz_note F2
	mz_end

SeqA035:
	mz_env $21
	mz_length 12
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_end

SeqA036:
	mz_env $71
	mz_length 12
	mz_note E2
	mz_note E2
	mz_note G2
	mz_note D2
	mz_note E2
	mz_note E2
	mz_note G2
	mz_note D2
	mz_end

SeqA037:
	mz_env $74
	mz_duty $C1
	mz_effon 12, 1
	mz_length 12
	mz_env $83
	mz_note A2
	mz_length 24
	mz_note A2
	mz_length 12
	mz_env $72
	mz_note G2
	mz_length 24
	mz_note G2
	mz_length 24
	mz_env $73
	mz_note A2
	mz_effoff
	mz_end

SeqA041:
	mz_env $74
	mz_duty $C1
	mz_effon 12, 1
	mz_length 12
	mz_env $83
	mz_note A2
	mz_length 24
	mz_note A2
	mz_length 12
	mz_env $72
	mz_note C3
	mz_length 24
	mz_note C3
	mz_length 24
	mz_env $73
	mz_note A2
	mz_effoff
	mz_end

SeqA038:
	mz_env $21
	mz_length 12
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_end

SeqA039:
	mz_env $71
	mz_length 12
	mz_note E2
	mz_note E2
	mz_note G2
	mz_note D2
	mz_note E2
	mz_note E2
	mz_note G2
	mz_note D2
	mz_end

SeqA040:
	mz_length 48
	mz_rest
	mz_env $21
	mz_length 24
	mz_note E2
	mz_note G2
	mz_end

SeqA042:
	mz_length 12
	mz_env $72
	mz_drum 0
	mz_env $72
	mz_drum 10
	mz_env $72
	mz_drum 1
	mz_env $72
	mz_drum 10
	mz_env $72
	mz_drum 0
	mz_drum 0
	mz_env $72
	mz_drum 1
	mz_env $72
	mz_drum 10
	mz_end

SeqA043:
	mz_length 12
	mz_env $72
	mz_rest
	mz_env $72
	mz_drum 10
	mz_env $72
	mz_drum 1
	mz_env $72
	mz_drum 10
	mz_env $72
	mz_rest
	mz_rest
	mz_env $72
	mz_drum 1
	mz_env $72
	mz_drum 10
	mz_end

SeqA044:
	mz_length 12
	mz_env $72
	mz_rest
	mz_env $72
	mz_drum 10
	mz_env $72
	mz_drum 1
	mz_env $72
	mz_drum 9
	mz_drum 9
	mz_drum 9
	mz_drum 9
	mz_drum 9
	mz_end

Tune02_Ch1:
	mz_trans -14
	mz_seq 45
	mz_end

Tune02_Ch2:
	mz_trans -19
	mz_seq 45
	mz_end

Tune02_Ch3:
	mz_trans -2
	mz_seq 47
	mz_end

Tune02_Ch4:
	mz_seq 21
	mz_seq 48
	mz_end

SeqA045:
	mz_duty $40
	mz_vibon 8, 1, 2
	mz_env $73
	mz_length 16
	mz_note E4
	mz_length 8
	mz_note E4
	mz_note E4
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 8
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 8
	mz_note GS4
	mz_note GS4
	mz_vibon 18, 1, 3
	mz_env $46
	mz_length 40
	mz_note GS4
	mz_end

SeqA046:
	mz_env $21
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$66,$66,$66,$66,$66,$66,$66,$66
	mz_vibon 12, 1, 4
	mz_length 8
	mz_note E4
	mz_rest
	mz_length 4
	mz_note E4
	mz_rest
	mz_note E4
	mz_rest
	mz_note E4
	mz_rest
	mz_length 12
	mz_note FS4
	mz_length 8
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 24
	mz_note GS4
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$11,$11,$11,$11,$11,$11,$11,$11
	mz_length 32
	mz_note GS4
	mz_end

SeqA048:
	mz_length 128
	mz_rest
	mz_end

Tune03_Ch1:
	mz_trans -8
	mz_seq 49
	mz_end

Tune03_Ch2:
	mz_trans -8
	mz_seq 50
	mz_end

Tune03_Ch3:
	mz_trans -20
	mz_seq 51
	mz_end

Tune03_Ch4:
	mz_seq 21
	mz_end

SeqA049:
	mz_env $72
	mz_vibon 6, 1, 2
	mz_duty $80
	mz_length 8
	mz_note A4
	mz_note FS4
	mz_note DS4
	mz_note C4
	mz_note FS4
	mz_note DS4
	mz_note C4
	mz_note A3
	mz_note DS4
	mz_note C4
	mz_note A3
	mz_note FS3
	mz_length 8
	mz_env $73
	mz_note GS3
	mz_length 8
	mz_env $63
	mz_note GS3
	mz_length 8
	mz_env $63
	mz_note GS3
	mz_length 8
	mz_env $53
	mz_note GS3
	mz_length 8
	mz_env $43
	mz_note GS3
	mz_length 8
	mz_env $33
	mz_note GS3
	mz_length 8
	mz_env $23
	mz_note GS3
	mz_end

SeqA050:
	mz_env $72
	mz_vibon 8, 1, 2
	mz_duty $80
	mz_length 4
	mz_rest
	mz_length 8
	mz_note A4
	mz_note FS4
	mz_note DS4
	mz_note C4
	mz_note FS4
	mz_note DS4
	mz_note C4
	mz_note A3
	mz_note DS4
	mz_note C4
	mz_note A3
	mz_length 4
	mz_note FS3
	mz_length 8
	mz_env $63
	mz_note A3
	mz_length 8
	mz_env $63
	mz_note A3
	mz_length 8
	mz_env $53
	mz_note A3
	mz_length 8
	mz_env $43
	mz_note A3
	mz_length 8
	mz_env $33
	mz_note A3
	mz_length 8
	mz_env $23
	mz_note A3
	mz_length 8
	mz_rest
	mz_end

SeqA051:
	mz_env $21
	mz_wave $88,$88,$88,$88,$00,$00,$00,$00,$88,$88,$88,$88,$00,$00,$00,$00
	mz_vibon 6, 1, 2
	mz_length 32
	mz_note CS4
	mz_note AS3
	mz_note G3
	mz_length 64
	mz_note E3
	mz_end

Tune04_Ch1:
	mz_trans -5
	mz_seq 52
	mz_end

Tune04_Ch2:
	mz_trans -5
	mz_seq 53
	mz_end

Tune04_Ch3:
	mz_trans 7
	mz_seq 54
	mz_end

Tune04_Ch4:
	mz_seq 21
	mz_end

SeqA052:
	mz_env $53
	mz_length 8
	mz_duty $80
	mz_note G3
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_note G3
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_note G3
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_length 16
	mz_note G3
	mz_length 16
	mz_note G4
	mz_length 8
	mz_env $85
	mz_vibon 4, 1, 2
	mz_note B3
	mz_note B3
	mz_length 8
	mz_env $72
	mz_note B3
	mz_length 8
	mz_env $72
	mz_note B3
	mz_length 8
	mz_env $62
	mz_note B3
	mz_length 8
	mz_env $42
	mz_note B3
	mz_length 8
	mz_env $02
	mz_note B3
	mz_end

SeqA053:
	mz_env $73
	mz_duty $80
	mz_effon 12, 1
	mz_length 4
	mz_note A2
	mz_note GS2
	mz_note A2
	mz_note AS2
	mz_note B2
	mz_note C3
	mz_note CS3
	mz_note D3
	mz_note DS3
	mz_note E3
	mz_note F3
	mz_note FS3
	mz_note G3
	mz_note GS3
	mz_note A3
	mz_note AS3
	mz_note B3
	mz_note C4
	mz_note CS4
	mz_note D4
	mz_note DS4
	mz_note E4
	mz_note F4
	mz_note FS4
	mz_glioff
	mz_env $85
	mz_vibon 4, 1, 2
	mz_length 16
	mz_note G4
	mz_length 8
	mz_note G4
	mz_note G4
	mz_length 8
	mz_env $72
	mz_note G4
	mz_length 8
	mz_env $72
	mz_note G4
	mz_length 8
	mz_env $62
	mz_note G4
	mz_length 8
	mz_env $42
	mz_note G4
	mz_length 8
	mz_env $02
	mz_note G4
	mz_end

SeqA054:
	mz_env $21
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$55,$55,$55,$55,$55,$55,$55,$55
	mz_length 4
	mz_note B3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note G3
	mz_rest
	mz_note A3
	mz_rest
	mz_note B3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note G3
	mz_rest
	mz_note A3
	mz_rest
	mz_note B3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note G3
	mz_rest
	mz_note A3
	mz_rest
	mz_length 8
	mz_note B3
	mz_rest
	mz_length 4
	mz_note G4
	mz_rest
	mz_note D4
	mz_rest
	mz_note G4
	mz_rest
	mz_note B4
	mz_rest
	mz_length 4
	mz_note B4
	mz_rest
	mz_note B4
	mz_rest
	mz_note B4
	mz_rest
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$44,$44,$44,$44,$44,$44,$44,$44
	mz_note B4
	mz_rest
	mz_note B4
	mz_rest
	mz_end

Tune05_Ch1:
	mz_seq 21
	mz_trans -10
	mz_seq 103
	mz_trans -10
	mz_seq 83
	mz_trans 2
	mz_seq 55
	mz_trans 2
	mz_seq 79
	mz_trans 2
	mz_seq 59
	mz_trans 2
	mz_seq 67
	mz_trans 2
	mz_seq 63
	mz_trans 2
	mz_seq 71
	mz_trans 2
	mz_seq 115
	mz_trans 2
	mz_seq 95
	mz_trans 2
	mz_seq 75
	mz_trans 2
	mz_seq 107
	mz_trans 2
	mz_seq 99
	mz_trans 2
	mz_seq 111
	mz_trans 2
	mz_seq 91
	mz_trans 2
	mz_seq 87
	mz_trans 2
	mz_seq 91
	mz_jump Tune05_Ch1

Tune05_Ch2:
	mz_trans -10
	mz_seq 104
	mz_trans -10
	mz_seq 84
	mz_trans 2
	mz_seq 56
	mz_trans 14
	mz_seq 80
	mz_trans 14
	mz_seq 60
	mz_trans 14
	mz_seq 68
	mz_trans 14
	mz_seq 64
	mz_trans 14
	mz_seq 72
	mz_trans 2
	mz_seq 116
	mz_trans 2
	mz_seq 96
	mz_trans 2
	mz_seq 76
	mz_trans 2
	mz_seq 108
	mz_trans 2
	mz_seq 100
	mz_trans 2
	mz_seq 112
	mz_trans 2
	mz_seq 92
	mz_trans 2
	mz_seq 88
	mz_trans 2
	mz_seq 92
	mz_jump Tune05_Ch2

Tune05_Ch3:
	mz_trans 2
	mz_seq 105
	mz_trans -10
	mz_seq 85
	mz_trans -10
	mz_seq 57
	mz_trans -10
	mz_seq 81
	mz_trans -10
	mz_seq 61
	mz_trans -10
	mz_seq 69
	mz_trans -10
	mz_seq 65
	mz_trans -10
	mz_seq 73
	mz_trans -10
	mz_seq 117
	mz_trans -10
	mz_seq 97
	mz_trans -10
	mz_seq 77
	mz_trans -10
	mz_seq 109
	mz_trans -10
	mz_seq 101
	mz_trans 2
	mz_seq 113
	mz_trans -10
	mz_seq 93
	mz_trans -10
	mz_seq 89
	mz_trans -10
	mz_seq 93
	mz_jump Tune05_Ch3

Tune05_Ch4:
	mz_seq 106
.loop:
	mz_loop 9
	mz_seq 58
	mz_loop 3
	mz_seq 94
	mz_seq 98
	mz_jump Tune05_Ch4.loop

SeqA055:
	mz_vibon 14, 1, 2
	mz_duty $80
	mz_length 12
	mz_rest
	mz_env $68
	mz_note GS2
	mz_note B2
	mz_note GS2
	mz_length 24
	mz_note AS2
	mz_length 36
	mz_note FS2
	mz_length 12
	mz_note GS2
	mz_note B2
	mz_note GS2
	mz_length 24
	mz_note AS2
	mz_length 36
	mz_note CS3
	mz_length 12
	mz_note GS2
	mz_note B2
	mz_note GS2
	mz_length 24
	mz_note AS2
	mz_note FS2
	mz_length 36
	mz_note DS2
	mz_env $71
	mz_length 6
	mz_note FS3
	mz_note FS3
	mz_length 12
	mz_note FS3
	mz_length 6
	mz_note FS3
	mz_note FS3
	mz_length 12
	mz_note FS3
	mz_note FS3
	mz_viboff
	mz_end

SeqA056:
	mz_vibon 24, 1, 2
	mz_duty $80
	mz_length 12
	mz_rest
	mz_env $77
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_vibon 26, 1, 2
	mz_length 36
	mz_note FS3
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_vibon 24, 1, 2
	mz_length 24
	mz_note AS3
	mz_vibon 30, 1, 2
	mz_length 36
	mz_note CS4
	mz_vibon 24, 1, 2
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_note FS3
	mz_vibon 30, 1, 2
	mz_length 36
	mz_note DS3
	mz_env $71
	mz_length 6
	mz_note DS3
	mz_note DS3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note DS3
	mz_note DS3
	mz_length 12
	mz_note DS3
	mz_note DS3
	mz_end

SeqA057:
	mz_env $21
	mz_length 12
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_end

SeqA058:
	mz_length 12
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_drum 8
	mz_drum 13
	mz_end

SeqA059:
	mz_duty $80
	mz_vibon 18, 1, 2
	mz_env $78
	mz_length 48
	mz_note GS3
	mz_length 24
	mz_note FS3
	mz_note DS3
	mz_length 48
	mz_note GS3
	mz_length 24
	mz_note FS3
	mz_note AS3
	mz_length 48
	mz_note GS3
	mz_length 24
	mz_note FS3
	mz_note AS3
	mz_length 36
	mz_note B3
	mz_env $71
	mz_length 6
	mz_note B3
	mz_note B3
	mz_length 12
	mz_note B3
	mz_length 6
	mz_note B3
	mz_note B3
	mz_length 12
	mz_note B3
	mz_note B3
	mz_effoff
	mz_end

SeqA060:
	mz_vibon 12, 1, 3
	mz_env $77
	mz_length 12
	mz_rest
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_vibon 18, 1, 2
	mz_length 24
	mz_note AS3
	mz_length 36
	mz_note FS3
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_vibon 12, 1, 2
	mz_length 24
	mz_note AS3
	mz_vibon 18, 1, 2
	mz_length 36
	mz_note CS4
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_vibon 12, 1, 2
	mz_length 24
	mz_note AS3
	mz_note CS4
	mz_vibon 18, 1, 3
	mz_length 36
	mz_note DS4
	mz_vibon 12, 1, 2
	mz_env $71
	mz_length 6
	mz_note DS2
	mz_note DS2
	mz_length 12
	mz_note DS2
	mz_length 6
	mz_note DS2
	mz_note DS2
	mz_length 12
	mz_note DS2
	mz_note DS2
	mz_effoff
	mz_env $86
	mz_end

SeqA061:
	mz_env $21
	mz_length 12
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_length 6
	mz_note B2
	mz_rest
	mz_note AS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note C3
	mz_rest
	mz_end

SeqA062:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA063:
	mz_env $77
	mz_vibon 18, 1, 2
	mz_duty $40
	mz_length 48
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_note B3
	mz_note E4
	mz_note GS3
	mz_length 36
	mz_note DS4
	mz_env $71
	mz_length 6
	mz_note DS3
	mz_note DS3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note DS3
	mz_note DS3
	mz_length 12
	mz_note DS3
	mz_note DS3
	mz_effoff
	mz_end

SeqA064:
	mz_length 12
	mz_rest
	mz_env $78
	mz_note CS3
	mz_note E3
	mz_note CS3
	mz_length 24
	mz_note DS3
	mz_length 36
	mz_note GS2
	mz_length 12
	mz_note FS2
	mz_note AS2
	mz_note FS2
	mz_length 24
	mz_note GS2
	mz_length 12
	mz_note GS2
	mz_note AS2
	mz_length 24
	mz_note B2
	mz_length 12
	mz_note B2
	mz_note B2
	mz_length 24
	mz_note B2
	mz_length 12
	mz_note AS2
	mz_note GS2
	mz_length 36
	mz_note AS2
	mz_env $71
	mz_length 6
	mz_note AS1
	mz_note AS1
	mz_length 12
	mz_note AS1
	mz_length 6
	mz_note AS1
	mz_note AS1
	mz_length 12
	mz_note AS1
	mz_note AS1
	mz_end

SeqA065:
	mz_env $21
	mz_length 12
	mz_note CS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note FS2
	mz_rest
	mz_note FS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note E3
	mz_rest
	mz_note E3
	mz_rest
	mz_note E3
	mz_rest
	mz_note E3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note G2
	mz_rest
	mz_note AS2
	mz_rest
	mz_note CS3
	mz_rest
	mz_end

SeqA066:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA067:
	mz_env $67
	mz_duty $C0
	mz_vibon 18, 1, 2
	mz_length 48
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_note B3
	mz_note CS4
	mz_note B3
	mz_length 36
	mz_note AS3
	mz_env $71
	mz_length 6
	mz_note AS3
	mz_note AS3
	mz_length 12
	mz_note AS3
	mz_length 6
	mz_note AS3
	mz_note AS3
	mz_length 12
	mz_note AS3
	mz_note AS3
	mz_effoff
	mz_end

SeqA068:
	mz_duty $80
	mz_length 12
	mz_rest
	mz_vibon 16, 1, 2
	mz_env $68
	mz_note CS3
	mz_note E3
	mz_note CS3
	mz_length 24
	mz_note DS3
	mz_length 36
	mz_note GS2
	mz_length 12
	mz_note FS2
	mz_note AS2
	mz_note FS2
	mz_length 60
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note E3
	mz_note CS3
	mz_length 24
	mz_note DS3
	mz_note GS2
	mz_length 36
	mz_note FS2
	mz_env $71
	mz_length 6
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_end

SeqA069:
	mz_env $21
	mz_length 12
	mz_note CS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS2
	mz_rest
	mz_note FS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note CS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_duty $80
	mz_end

SeqA070:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA071:
	mz_env $71
	mz_length 36
	mz_note DS4
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_note DS4
	mz_end

SeqA072:
	mz_env $71
	mz_length 36
	mz_note AS1
	mz_length 6
	mz_note AS1
	mz_note AS1
	mz_length 12
	mz_note AS1
	mz_length 6
	mz_note AS1
	mz_note AS1
	mz_length 12
	mz_note AS1
	mz_note AS1
	mz_end

SeqA073:
	mz_env $21
	mz_length 12
	mz_note DS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note B2
	mz_rest
	mz_length 6
	mz_note AS2
	mz_rest
	mz_note AS2
	mz_rest
	mz_end

SeqA074:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA075:
	mz_length 12
	mz_rest
	mz_env $68
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_length 36
	mz_note FS3
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_length 36
	mz_note CS4
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_note CS4
	mz_length 36
	mz_note DS4
	mz_duty $00
	mz_env $61
	mz_length 6
	mz_note FS3
	mz_note FS3
	mz_length 12
	mz_note FS3
	mz_length 6
	mz_note FS3
	mz_note FS3
	mz_length 12
	mz_note FS3
	mz_note FS3
	mz_duty $80
	mz_end

SeqA076:
	mz_duty $00
	mz_env $73
	mz_length 12
	mz_note GS4
	mz_note B4
	mz_note DS4
	mz_note GS4
	mz_note FS4
	mz_note AS4
	mz_note DS4
	mz_note FS4
	mz_note GS4
	mz_note B4
	mz_note DS4
	mz_note GS4
	mz_note FS4
	mz_note AS4
	mz_note DS4
	mz_note FS4
	mz_note GS4
	mz_note B4
	mz_note DS4
	mz_note GS4
	mz_note AS4
	mz_note CS4
	mz_note FS4
	mz_note AS4
	mz_note B4
	mz_note B3
	mz_note DS4
	mz_note FS4
	mz_note B4
	mz_length 6
	mz_note DS4
	mz_note E4
	mz_note FS4
	mz_note GS4
	mz_note AS4
	mz_note B4
	mz_end

SeqA077:
	mz_env $21
	mz_length 12
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS2
	mz_rest
	mz_length 6
	mz_note B2
	mz_rest
	mz_note AS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note C3
	mz_rest
	mz_end

SeqA078:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA079:
	mz_env $71
	mz_length 36
	mz_note G3
	mz_length 6
	mz_note G3
	mz_note G3
	mz_length 12
	mz_note G3
	mz_length 6
	mz_note G3
	mz_note G3
	mz_length 12
	mz_note G3
	mz_note G3
	mz_end

SeqA080:
	mz_env $71
	mz_length 36
	mz_note DS2
	mz_length 6
	mz_note DS2
	mz_note DS2
	mz_length 12
	mz_note DS2
	mz_length 6
	mz_note DS2
	mz_note DS2
	mz_length 12
	mz_note DS2
	mz_note DS2
	mz_end

SeqA081:
	mz_env $21
	mz_length 12
	mz_note DS3
	mz_rest
	mz_note AS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note AS2
	mz_rest
	mz_end

SeqA082:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA083:
	mz_env $72
	mz_duty $00
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note DS3
	mz_note DS3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note DS3
	mz_note DS3
	mz_length 48
	mz_note DS3
	mz_end

SeqA084:
	mz_env $72
	mz_duty $00
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 48
	mz_note DS4
	mz_end

SeqA085:
	mz_vibon 28, 1, 2
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$33,$55,$55,$55,$55,$55,$55,$55
	mz_length 96
	mz_note DS3
	mz_viboff
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$77,$77,$77,$77,$77,$77,$00,$00
	mz_vibon 8, 1, 2
	mz_end

SeqA086:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA087:
	mz_duty $40
	mz_env $82
	mz_length 6
	mz_note E2
	mz_note E2
	mz_note GS2
	mz_note GS2
	mz_note B2
	mz_note B2
	mz_note DS3
	mz_note DS3
	mz_note E3
	mz_note E3
	mz_note GS3
	mz_note GS3
	mz_note B3
	mz_note B3
	mz_note C4
	mz_note C4
	mz_duty $00
	mz_env $62
	mz_note E3
	mz_note E3
	mz_note GS3
	mz_note GS3
	mz_note B3
	mz_note B3
	mz_note DS4
	mz_note DS4
	mz_note E4
	mz_note E4
	mz_note GS4
	mz_note GS4
	mz_note B4
	mz_note B4
	mz_note C5
	mz_note C5
	mz_duty $80
	mz_env $71
	mz_note DS2
	mz_note DS2
	mz_note GS2
	mz_note GS2
	mz_note C3
	mz_note C3
	mz_note DS3
	mz_note DS3
	mz_note E3
	mz_note E3
	mz_note DS3
	mz_note DS3
	mz_note C3
	mz_note C3
	mz_note GS2
	mz_note GS2
	mz_note DS2
	mz_note DS2
	mz_note GS2
	mz_note GS2
	mz_note C3
	mz_note C3
	mz_note DS3
	mz_note DS3
	mz_note E3
	mz_note E3
	mz_note DS3
	mz_note DS3
	mz_note C3
	mz_note C3
	mz_note GS2
	mz_note GS2
	mz_end

SeqA088:
	mz_vibon 12, 1, 2
	mz_length 192
	mz_note E2
	mz_length 36
	mz_rest
	mz_duty $C1
	mz_length 6
	mz_env $83
	mz_note DS3
	mz_note DS3
	mz_note GS3
	mz_env $73
	mz_note GS3
	mz_env $73
	mz_note GS3
	mz_env $63
	mz_note GS3
	mz_env $53
	mz_note GS3
	mz_env $43
	mz_note GS3
	mz_env $33
	mz_note GS3
	mz_env $23
	mz_note GS3
	mz_env $13
	mz_length 36
	mz_note GS3
	mz_length 6
	mz_env $83
	mz_note DS3
	mz_note DS3
	mz_env $73
	mz_note GS3
	mz_env $53
	mz_note GS3
	mz_env $83
	mz_note DS3
	mz_note DS3
	mz_env $73
	mz_note GS3
	mz_env $63
	mz_note GS3
	mz_env $53
	mz_note GS3
	mz_env $43
	mz_note GS3
	mz_end

SeqA089:
	mz_env $21
	mz_length 192
	mz_note GS3
	mz_note GS3
	mz_end

SeqA090:	; not used by any tune list
	mz_length 192
	mz_rest
	mz_rest
	mz_end

SeqA091:
	mz_env $38
	mz_duty $80
	mz_vibon 24, 1, 2
	mz_length 192
	mz_note E3
	mz_note DS3
	mz_end

SeqA092:
	mz_env $82
	mz_duty $40
	mz_length 6
	mz_note E2
	mz_note E2
	mz_note GS2
	mz_note GS2
	mz_note B2
	mz_note B2
	mz_note DS3
	mz_note DS3
	mz_note E3
	mz_note E3
	mz_note GS3
	mz_note GS3
	mz_note B3
	mz_note B3
	mz_note C4
	mz_note C4
	mz_duty $00
	mz_env $62
	mz_note E3
	mz_note E3
	mz_note GS3
	mz_note GS3
	mz_note B3
	mz_note B3
	mz_note DS4
	mz_note DS4
	mz_note E4
	mz_note E4
	mz_note GS4
	mz_note GS4
	mz_note B4
	mz_note B4
	mz_note C5
	mz_note C5
	mz_duty $80
	mz_env $71
	mz_note DS2
	mz_note DS2
	mz_note GS2
	mz_note GS2
	mz_note C3
	mz_note C3
	mz_note DS3
	mz_note DS3
	mz_note E3
	mz_note E3
	mz_note DS3
	mz_note DS3
	mz_note C3
	mz_note C3
	mz_note GS2
	mz_note GS2
	mz_note DS2
	mz_note DS2
	mz_note GS2
	mz_note GS2
	mz_note C3
	mz_note C3
	mz_note DS3
	mz_note DS3
	mz_note E3
	mz_note E3
	mz_note DS3
	mz_note DS3
	mz_note C3
	mz_note C3
	mz_note GS2
	mz_note GS2
	mz_end

SeqA093:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$33,$33,$33,$33,$33,$33,$33,$33
	mz_env $21
	mz_length 192
	mz_note GS3
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$44,$44,$44,$44,$44,$44,$44,$44
	mz_note GS3
	mz_end

SeqA094:
	mz_length 192
	mz_rest
	mz_rest
	mz_end

SeqA095:
	mz_env $81
	mz_length 36
	mz_note G4
	mz_length 6
	mz_note G4
	mz_note G4
	mz_length 12
	mz_note G4
	mz_length 6
	mz_note G4
	mz_note G4
	mz_length 12
	mz_note G4
	mz_note G4
	mz_end

SeqA096:
	mz_duty $00
	mz_env $73
	mz_length 12
	mz_note AS3
	mz_note AS2
	mz_note DS3
	mz_length 6
	mz_note G3
	mz_note GS3
	mz_note AS3
	mz_note B3
	mz_note CS4
	mz_note DS4
	mz_note E4
	mz_note F4
	mz_note FS4
	mz_note G4
	mz_end

SeqA097:
	mz_env $21
	mz_length 12
	mz_note DS3
	mz_rest
	mz_note AS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note B2
	mz_rest
	mz_end

SeqA098:
	mz_length 192
	mz_rest
	mz_end

SeqA099:
	mz_length 12
	mz_rest
	mz_env $84
	mz_note CS4
	mz_note E4
	mz_note CS4
	mz_length 24
	mz_note DS4
	mz_length 36
	mz_note GS3
	mz_length 12
	mz_note FS4
	mz_note AS4
	mz_note FS4
	mz_length 24
	mz_note GS4
	mz_env $77
	mz_length 12
	mz_note GS3
	mz_note AS3
	mz_length 24
	mz_note B3
	mz_length 12
	mz_note B3
	mz_note B3
	mz_length 24
	mz_note B3
	mz_length 12
	mz_note AS3
	mz_note GS3
	mz_length 96
	mz_note AS3
	mz_end

SeqA100:
	mz_env $86
	mz_length 48
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_length 24
	mz_note B3
	mz_length 12
	mz_note B3
	mz_note CS4
	mz_length 24
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_note DS4
	mz_length 24
	mz_note DS4
	mz_length 12
	mz_note CS4
	mz_note B3
	mz_length 36
	mz_note DS4
	mz_env $81
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_note DS4
	mz_end

SeqA101:
	mz_env $21
	mz_length 12
	mz_note CS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note E3
	mz_rest
	mz_note B2
	mz_rest
	mz_note E3
	mz_rest
	mz_note B2
	mz_rest
	mz_length 18
	mz_note DS3
	mz_rest
	mz_length 6
	mz_note GS2
	mz_note GS2
	mz_length 12
	mz_note GS2
	mz_length 6
	mz_note GS2
	mz_note GS2
	mz_length 6
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_end

SeqA102:	; not used by any tune list
	mz_env $73
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA103:
	mz_vibon 12, 1, 2
	mz_effon 12, 1
	mz_duty $80
	mz_env $52
	mz_length 6
	mz_note B4
	mz_note AS4
	mz_note A4
	mz_note GS4
	mz_note G4
	mz_note FS4
	mz_note F4
	mz_note E4
	mz_note DS4
	mz_note D4
	mz_note CS4
	mz_note C4
	mz_note B3
	mz_note AS3
	mz_note A3
	mz_note GS3
	mz_effoff
	mz_end

SeqA104:
	mz_vibon 23, 2, 2
	mz_duty $80
	mz_effon 12, 1
	mz_length 12
	mz_rest
	mz_env $62
	mz_length 6
	mz_note G4
	mz_note E4
	mz_note DS4
	mz_note CS4
	mz_note E4
	mz_note DS4
	mz_note CS4
	mz_note B3
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_note GS3
	mz_note B3
	mz_note AS3
	mz_effoff
	mz_end

SeqA105:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$66,$66,$66,$66,$66,$66,$66,$66
	mz_env $21
	mz_length 6
	mz_note G4
	mz_note E4
	mz_note DS4
	mz_note CS4
	mz_note E4
	mz_note DS4
	mz_note CS4
	mz_note B3
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_note GS3
	mz_note B3
	mz_note AS3
	mz_note GS3
	mz_note G3
	mz_end

SeqA106:
	mz_length 72
	mz_rest
	mz_length 24
	mz_drum 8
	mz_end

SeqA107:
	mz_duty $80
	mz_vibon 10, 1, 2
	mz_length 12
	mz_rest
	mz_env $68
	mz_note CS4
	mz_note E4
	mz_note CS4
	mz_length 24
	mz_note DS4
	mz_length 36
	mz_note GS3
	mz_length 12
	mz_note FS3
	mz_note AS3
	mz_note FS3
	mz_length 60
	mz_note GS3
	mz_length 12
	mz_note CS4
	mz_note E4
	mz_note CS4
	mz_length 24
	mz_note DS4
	mz_note GS3
	mz_length 96
	mz_note FS3
	mz_end

SeqA108:
	mz_env $86
	mz_length 48
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_note B3
	mz_note CS4
	mz_note B3
	mz_length 36
	mz_note AS3
	mz_env $73
	mz_env $81
	mz_length 6
	mz_note AS3
	mz_note AS3
	mz_length 12
	mz_note AS3
	mz_length 6
	mz_note AS3
	mz_note AS3
	mz_length 12
	mz_note AS3
	mz_note AS3
	mz_end

SeqA109:
	mz_env $21
	mz_length 12
	mz_note CS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note CS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_length 6
	mz_note CS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_end

SeqA110:	; not used by any tune list
	mz_env $83
	mz_length 24
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_note D2
	mz_end

SeqA111:
	mz_effon 12, 2
	mz_env $72
	mz_length 6
	mz_note B4
	mz_note AS4
	mz_note A4
	mz_note GS4
	mz_note G4
	mz_note FS4
	mz_note F4
	mz_note E4
	mz_note DS4
	mz_note D4
	mz_note CS4
	mz_note C4
	mz_note B3
	mz_note AS3
	mz_note A3
	mz_note GS3
	mz_effoff
	mz_end

SeqA112:
	mz_env $72
	mz_length 18
	mz_note DS4
	mz_effon 12, 2
	mz_length 6
	mz_note B4
	mz_note AS4
	mz_note A4
	mz_note GS4
	mz_note G4
	mz_note FS4
	mz_note F4
	mz_note E4
	mz_note DS4
	mz_note D4
	mz_note CS4
	mz_note C4
	mz_note B3
	mz_effoff
	mz_end

SeqA113:
	mz_vibon 12, 1, 2
	mz_wave $00,$00,$00,$00,$00,$22,$00,$00,$77,$99,$01,$00,$02,$00,$44,$00
	mz_env $21
	mz_length 6
	mz_note G4
	mz_note E4
	mz_note DS4
	mz_note CS4
	mz_note E4
	mz_note DS4
	mz_note CS4
	mz_note B3
	mz_note CS4
	mz_note B3
	mz_note AS3
	mz_note GS3
	mz_note G3
	mz_note E3
	mz_note DS3
	mz_note CS3
	mz_end

SeqA114:	; not used by any tune list
	mz_length 96
	mz_rest
	mz_end

SeqA115:
	mz_duty $80
	mz_length 12
	mz_rest
	mz_env $77
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_length 36
	mz_note FS3
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_length 36
	mz_note CS4
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note GS3
	mz_length 24
	mz_note AS3
	mz_note FS3
	mz_length 36
	mz_note DS3
	mz_env $81
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS4
	mz_note DS4
	mz_length 12
	mz_note DS4
	mz_note DS4
	mz_end

SeqA116:
	mz_duty $00
	mz_env $73
	mz_length 12
	mz_note GS3
	mz_note B3
	mz_note DS3
	mz_note GS3
	mz_note FS3
	mz_note AS3
	mz_note DS3
	mz_note FS3
	mz_note GS3
	mz_note B3
	mz_note DS3
	mz_note GS3
	mz_note FS3
	mz_note AS3
	mz_note DS3
	mz_note FS3
	mz_note GS3
	mz_note B3
	mz_note DS3
	mz_note GS3
	mz_note FS3
	mz_note CS3
	mz_note FS3
	mz_note AS3
	mz_note B3
	mz_note B2
	mz_note DS3
	mz_note FS3
	mz_note B3
	mz_note DS3
	mz_note FS3
	mz_note B3
	mz_end

SeqA117:
	mz_env $21
	mz_length 12
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note B2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_rest
	mz_note FS3
	mz_rest
	mz_end

Tune06_Ch1:
	mz_trans 13
	mz_seq 1
	mz_trans 25
	mz_seq 4
	mz_trans 13
	mz_seq 7
	mz_trans 13
	mz_seq 10
	mz_trans 13
	mz_seq 13
	mz_trans 13
	mz_seq 16
	mz_trans 13
	mz_seq 19
	mz_trans 13
	mz_seq 22
	mz_trans 13
	mz_seq 25
	mz_trans 13
	mz_seq 28
	mz_trans 13
	mz_seq 31
	mz_trans 13
	mz_seq 10
	mz_jump Tune06_Ch1

Tune06_Ch2:
	mz_trans 13
	mz_seq 2
	mz_trans 13
	mz_seq 5
	mz_trans 13
	mz_seq 8
	mz_trans 13
	mz_seq 11
	mz_trans 13
	mz_seq 14
	mz_trans 13
	mz_seq 17
	mz_trans 13
	mz_seq 20
	mz_trans 13
	mz_seq 23
	mz_trans 13
	mz_seq 26
	mz_trans 13
	mz_seq 29
	mz_trans 13
	mz_seq 32
	mz_trans 13
	mz_seq 11
	mz_jump Tune06_Ch2

Tune06_Ch3:
	mz_trans -11
	mz_seq 3
	mz_trans -11
	mz_seq 6
	mz_trans -11
	mz_seq 9
	mz_trans -11
	mz_seq 12
	mz_trans -11
	mz_seq 15
	mz_trans -11
	mz_seq 18
	mz_trans -11
	mz_seq 21
	mz_trans -11
	mz_seq 24
	mz_trans -11
	mz_seq 27
	mz_trans -11
	mz_seq 30
	mz_trans -11
	mz_seq 33
	mz_trans -11
	mz_seq 12
	mz_jump Tune06_Ch3

Tune06_Ch4:
	mz_seq 0
	mz_jump Tune06_Ch4

SeqB000:
	mz_length 14
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 0
	mz_drum 0
	mz_drum 0
	mz_drum 3
	mz_end

SeqB001:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_duty $80
	mz_vibon 13, 1, 2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_note E3
	mz_vibon 23, 1, 2
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note E3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note B2
	mz_note D3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note B2
	mz_note D3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note E3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note F3
	mz_length 28
	mz_note A2
	mz_length 14
	mz_note G2
	mz_note E3
	mz_note D3
	mz_note B2
	mz_length 28
	mz_note C3
	mz_env $73
	mz_note C2
	mz_end

SeqB002:
	mz_duty $80
	mz_vibon 8, 1, 2
	mz_env $72
	mz_length 7
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note E1
	mz_note G1
	mz_note C2
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note E1
	mz_note G1
	mz_note C2
	mz_note D2
	mz_note B1
	mz_note G1
	mz_note D1
	mz_note B1
	mz_note D1
	mz_note G1
	mz_note B1
	mz_note D2
	mz_note B1
	mz_note G1
	mz_note D1
	mz_note B1
	mz_note D1
	mz_note G1
	mz_note D2
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note E1
	mz_note G1
	mz_note C2
	mz_note F2
	mz_note C2
	mz_note A1
	mz_note F1
	mz_note C2
	mz_note F1
	mz_note A1
	mz_note C2
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note D2
	mz_note B1
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note A1
	mz_note G1
	mz_note E1
	mz_length 28
	mz_note C2
	mz_end

SeqB003:
	mz_wave $77,$77,$77,$77,$00,$00,$00,$00,$77,$77,$77,$77,$00,$00,$00,$00
	mz_env $21
	mz_length 28
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note C3
	mz_note C2
	mz_end

SeqB004:
	mz_vibon 23, 1, 2
	mz_effon 12, 1
	mz_env $74
	mz_length 14
	mz_note G1
	mz_note G1
	mz_length 28
	mz_note E1
	mz_length 14
	mz_note G1
	mz_note G1
	mz_length 28
	mz_note E1
	mz_length 14
	mz_note G1
	mz_note G1
	mz_length 28
	mz_note D1
	mz_length 14
	mz_note G1
	mz_note G1
	mz_length 28
	mz_note D1
	mz_length 14
	mz_note G1
	mz_note G1
	mz_length 28
	mz_note E1
	mz_length 14
	mz_note A1
	mz_note A1
	mz_length 28
	mz_note F1
	mz_note G1
	mz_note G1
	mz_length 56
	mz_note C2
	mz_effoff
	mz_end

SeqB005:
	mz_env $73
	mz_length 7
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note E1
	mz_note G1
	mz_note C2
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note E1
	mz_note G1
	mz_note C2
	mz_note D2
	mz_note B1
	mz_note G1
	mz_note D1
	mz_note B1
	mz_note D1
	mz_note G1
	mz_note B1
	mz_note D2
	mz_note B1
	mz_note G1
	mz_note D1
	mz_note B1
	mz_note D1
	mz_note G1
	mz_note D2
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note C2
	mz_note E1
	mz_note G1
	mz_note C2
	mz_note F2
	mz_note C2
	mz_note A1
	mz_note F1
	mz_note C2
	mz_note F1
	mz_note A1
	mz_note C2
	mz_note E2
	mz_note C2
	mz_note G1
	mz_note E1
	mz_note D2
	mz_note B1
	mz_note G1
	mz_note E1
	mz_vibon 18, 1, 2
	mz_length 56
	mz_note C2
	mz_end

SeqB006:
	mz_env $21
	mz_length 28
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note C2
	mz_note D2
	mz_note E2
	mz_end

SeqB007:
	mz_glion 12, 2
	mz_vibon 12, 1, 2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_length 14
	mz_note A2
	mz_note A2
	mz_length 28
	mz_note F2
	mz_env $72
	mz_note G2
	mz_note G2
	mz_note C3
	mz_glioff
	mz_env $73
	mz_note C3
	mz_end

SeqB008:
	mz_env $74
	mz_length 7
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note D2
	mz_note B1
	mz_note D2
	mz_note G2
	mz_note B2
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note D2
	mz_note B1
	mz_note D2
	mz_note G2
	mz_note D3
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_note F3
	mz_note C3
	mz_note A2
	mz_note F2
	mz_note C2
	mz_note F2
	mz_note A2
	mz_note C3
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note E2
	mz_note C3
	mz_note A2
	mz_note G2
	mz_note E2
	mz_length 28
	mz_note C2
	mz_end

SeqB009:
	mz_env $21
	mz_length 28
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note C3
	mz_note C2
	mz_end

SeqB010:
	mz_duty $80
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_env $71
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_env $71
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_length 14
	mz_note A2
	mz_note A2
	mz_length 28
	mz_note F2
	mz_env $72
	mz_note G2
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note A2
	mz_note G2
	mz_note E2
	mz_end

SeqB011:
	mz_viboff
	mz_env $74
	mz_length 7
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_env $74
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note D2
	mz_note B1
	mz_note D2
	mz_note G2
	mz_note B2
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note D2
	mz_note B1
	mz_note D2
	mz_note G2
	mz_note D3
	mz_env $74
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_note F3
	mz_note C3
	mz_note A2
	mz_note F2
	mz_note C2
	mz_note F2
	mz_note A2
	mz_note C3
	mz_env $74
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note E2
	mz_length 14
	mz_note C2
	mz_note A1
	mz_note G1
	mz_note E1
	mz_end

SeqB012:
	mz_env $21
	mz_length 28
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note C2
	mz_note D2
	mz_note E2
	mz_end

SeqB013:
	mz_duty $00
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_duty $80
	mz_env $73
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_duty $80
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_duty $80
	mz_env $83
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_duty $80
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_length 14
	mz_note A2
	mz_note A2
	mz_length 28
	mz_note F2
	mz_duty $80
	mz_env $73
	mz_note G2
	mz_note G2
	mz_note C3
	mz_env $73
	mz_note C3
	mz_end

SeqB014:
	mz_duty $40
	mz_vibon 18, 1, 2
	mz_env $73
	mz_length 14
	mz_note C2
	mz_note C2
	mz_length 84
	mz_note G1
	mz_length 14
	mz_note B1
	mz_note B1
	mz_vibon 32, 1, 2
	mz_length 84
	mz_note G1
	mz_vibon 18, 1, 2
	mz_length 14
	mz_note C2
	mz_note C2
	mz_length 28
	mz_note G1
	mz_length 14
	mz_note C2
	mz_note C2
	mz_length 28
	mz_note A1
	mz_note C2
	mz_note B1
	mz_note C2
	mz_env $73
	mz_note C2
	mz_duty $80
	mz_end

SeqB015:
	mz_env $21
	mz_length 28
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_note C3
	mz_note C2
	mz_end

SeqB016:
	mz_duty $00
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_duty $80
	mz_env $73
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_duty $00
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_duty $80
	mz_env $83
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note D2
	mz_duty $00
	mz_env $72
	mz_length 14
	mz_note G2
	mz_note G2
	mz_length 28
	mz_note E2
	mz_length 14
	mz_note A2
	mz_note A2
	mz_length 28
	mz_note F2
	mz_duty $80
	mz_env $73
	mz_note G2
	mz_note G2
	mz_length 56
	mz_note C3
	mz_duty $80
	mz_end

SeqB017:
	mz_duty $40
	mz_env $73
	mz_length 7
	mz_note C4
	mz_env $74
	mz_note C3
	mz_env $73
	mz_note C4
	mz_env $74
	mz_note E2
	mz_env $73
	mz_note G3
	mz_env $74
	mz_note E2
	mz_note G2
	mz_note C3
	mz_note E3
	mz_note C3
	mz_note G2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note G2
	mz_note C3
	mz_env $73
	mz_note B3
	mz_env $74
	mz_note B2
	mz_env $73
	mz_note B3
	mz_env $74
	mz_note D2
	mz_env $73
	mz_note G3
	mz_env $74
	mz_note D2
	mz_note G2
	mz_note B2
	mz_note D3
	mz_note B2
	mz_note G2
	mz_note D2
	mz_note B1
	mz_note D2
	mz_note G2
	mz_note D3
	mz_env $73
	mz_note C4
	mz_env $74
	mz_note C3
	mz_env $73
	mz_note C4
	mz_env $74
	mz_note E2
	mz_env $73
	mz_note G3
	mz_env $74
	mz_note E2
	mz_note G2
	mz_note C3
	mz_env $73
	mz_note C4
	mz_env $74
	mz_note C3
	mz_env $73
	mz_note C4
	mz_env $74
	mz_note F2
	mz_env $73
	mz_note A3
	mz_env $74
	mz_note F2
	mz_note A2
	mz_note C3
	mz_env $73
	mz_note C4
	mz_env $74
	mz_note C3
	mz_note G2
	mz_note E2
	mz_env $73
	mz_note B3
	mz_env $74
	mz_note B2
	mz_note G2
	mz_note E2
	mz_env $73
	mz_length 56
	mz_note C4
	mz_end

SeqB018:
	mz_env $21
	mz_length 28
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note F2
	mz_note G2
	mz_note G2
	mz_length 14
	mz_note C3
	mz_note C2
	mz_note D2
	mz_note E2
	mz_end

SeqB019:
	mz_vibon 18, 1, 2
	mz_env $75
	mz_length 14
	mz_note C3
	mz_note F3
	mz_length 21
	mz_note A3
	mz_length 7
	mz_note B3
	mz_length 14
	mz_note A3
	mz_note G3
	mz_length 28
	mz_note E3
	mz_length 14
	mz_note F3
	mz_note D3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note C3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note A2
	mz_note C3
	mz_length 21
	mz_note F3
	mz_length 7
	mz_note G3
	mz_length 14
	mz_note E3
	mz_note G3
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note FS3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note G2
	mz_note A2
	mz_note G2
	mz_end

SeqB020:
	mz_duty $80
	mz_length 14
	mz_rest
	mz_env $72
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note B1
	mz_length 21
	mz_note B1
	mz_length 7
	mz_note B1
	mz_length 21
	mz_note B1
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 14
	mz_note C2
	mz_length 7
	mz_note G2
	mz_note G2
	mz_note A2
	mz_note A2
	mz_note G2
	mz_note G2
	mz_note G2
	mz_end

SeqB021:
	mz_env $21
	mz_length 28
	mz_note F3
	mz_note C3
	mz_note C3
	mz_note G2
	mz_note G2
	mz_note B2
	mz_note C3
	mz_note E2
	mz_note F2
	mz_note D2
	mz_note E2
	mz_note A2
	mz_note D3
	mz_note FS3
	mz_length 14
	mz_note G2
	mz_note G3
	mz_note A3
	mz_note G3
	mz_end

SeqB022:
	mz_env $72
	mz_length 14
	mz_note C3
	mz_note F3
	mz_length 21
	mz_note A3
	mz_length 7
	mz_note B3
	mz_length 14
	mz_note A3
	mz_note G3
	mz_length 28
	mz_note E3
	mz_length 14
	mz_note F3
	mz_note D3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note C3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note A2
	mz_note C3
	mz_length 21
	mz_note F3
	mz_length 7
	mz_note G3
	mz_length 14
	mz_note E3
	mz_note G3
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note FS3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note G3
	mz_note A3
	mz_note B3
	mz_end

SeqB023:
	mz_length 14
	mz_rest
	mz_env $73
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note B1
	mz_length 21
	mz_note B1
	mz_length 7
	mz_note B1
	mz_length 21
	mz_note B1
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_length 21
	mz_note C2
	mz_length 7
	mz_note C2
	mz_vibon 18, 1, 2
	mz_length 63
	mz_note C2
	mz_end

SeqB024:
	mz_env $21
	mz_length 28
	mz_note F2
	mz_note C3
	mz_note C3
	mz_note G2
	mz_note G2
	mz_note B2
	mz_note C3
	mz_note E2
	mz_note F2
	mz_note D2
	mz_note E2
	mz_note A2
	mz_note D2
	mz_note FS2
	mz_length 14
	mz_note G1
	mz_note G2
	mz_note A2
	mz_note B2
	mz_end

SeqB025:
	mz_duty $80
	mz_vibon 12, 2, 2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_note F3
	mz_length 21
	mz_note A3
	mz_length 7
	mz_note B3
	mz_length 14
	mz_note A3
	mz_note G3
	mz_length 28
	mz_note E3
	mz_length 14
	mz_note F3
	mz_note D3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note C3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note A2
	mz_note C3
	mz_length 21
	mz_note F3
	mz_length 7
	mz_note G3
	mz_length 14
	mz_note E3
	mz_note G3
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note FS3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note G3
	mz_note A3
	mz_note G3
	mz_end

SeqB026:
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note A2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note B2
	mz_env $73
	mz_length 7
	mz_note B1
	mz_note B1
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note B1
	mz_note B1
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note A2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note A2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_length 14
	mz_note C2
	mz_length 7
	mz_note B1
	mz_length 21
	mz_note B1
	mz_length 7
	mz_note B1
	mz_length 14
	mz_note B1
	mz_end

SeqB027:
	mz_env $21
	mz_length 28
	mz_note F3
	mz_note C3
	mz_note C3
	mz_note G2
	mz_note G2
	mz_note B2
	mz_note C3
	mz_note E2
	mz_note F2
	mz_note D2
	mz_note E2
	mz_note A2
	mz_note D3
	mz_note FS3
	mz_length 14
	mz_note G2
	mz_note G2
	mz_note A2
	mz_note G2
	mz_end

SeqB028:
	mz_env $73
	mz_length 14
	mz_note C3
	mz_note F3
	mz_length 21
	mz_note A3
	mz_length 7
	mz_note B3
	mz_length 14
	mz_note A3
	mz_note G3
	mz_length 28
	mz_note E3
	mz_length 14
	mz_note F3
	mz_note D3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note C3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note A2
	mz_note C3
	mz_length 21
	mz_note F3
	mz_length 7
	mz_note G3
	mz_length 14
	mz_note E3
	mz_note G3
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note FS3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note G3
	mz_note F3
	mz_note D3
	mz_glioff
	mz_end

SeqB029:
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note A2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note B2
	mz_env $73
	mz_length 7
	mz_note B1
	mz_note B1
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note B1
	mz_note B1
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note A2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note G2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note A2
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_env $73
	mz_length 14
	mz_note C3
	mz_env $73
	mz_length 7
	mz_note C2
	mz_note C2
	mz_note B1
	mz_note G1
	mz_note A1
	mz_note F1
	mz_note G1
	mz_note E1
	mz_note F1
	mz_note D1
	mz_end

SeqB030:
	mz_env $21
	mz_length 28
	mz_note F3
	mz_note C3
	mz_note C3
	mz_note G2
	mz_note G2
	mz_note B2
	mz_note C3
	mz_note E2
	mz_note F2
	mz_note D2
	mz_note E2
	mz_note A2
	mz_note D3
	mz_note FS3
	mz_length 14
	mz_note G3
	mz_note G2
	mz_note A2
	mz_note G2
	mz_end

SeqB031:
	mz_glion 12, 1
	mz_vibon 12, 1, 2
	mz_env $75
	mz_length 14
	mz_note C3
	mz_note F3
	mz_length 21
	mz_note A3
	mz_length 7
	mz_note B3
	mz_length 14
	mz_note A3
	mz_note G3
	mz_length 28
	mz_note E3
	mz_length 14
	mz_note F3
	mz_note D3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note C3
	mz_length 28
	mz_note G2
	mz_length 14
	mz_note A2
	mz_note C3
	mz_length 21
	mz_note F3
	mz_length 7
	mz_note G3
	mz_length 14
	mz_note E3
	mz_note G3
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note FS3
	mz_note C4
	mz_note A3
	mz_note B3
	mz_note G2
	mz_note A2
	mz_note G2
	mz_glioff
	mz_end

SeqB032:
	mz_env $73
	mz_length 28
	mz_note C3
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note B2
	mz_note G2
	mz_note C3
	mz_note G2
	mz_note A2
	mz_note C3
	mz_note G2
	mz_note C3
	mz_note D3
	mz_note A2
	mz_length 14
	mz_note D3
	mz_note G1
	mz_note A1
	mz_note G1
	mz_end

SeqB033:
	mz_env $21
	mz_length 28
	mz_note F3
	mz_note C3
	mz_note C3
	mz_note G2
	mz_note G2
	mz_note B2
	mz_note C3
	mz_note E2
	mz_note F2
	mz_note D2
	mz_note E2
	mz_note A2
	mz_note D3
	mz_note FS3
	mz_length 14
	mz_note G3
	mz_note G2
	mz_note A2
	mz_note G2
	mz_end

Tune07_Ch3:
	mz_trans -5
	mz_seq 34
	mz_trans -5
	mz_seq 37
	mz_trans -5
	mz_seq 34
	mz_trans -5
	mz_seq 40
	mz_trans -5
	mz_seq 43
	mz_trans -5
	mz_seq 46
	mz_trans -5
	mz_seq 43
	mz_trans -5
	mz_seq 49
	mz_trans -5
	mz_seq 52
	mz_trans -5
	mz_seq 55
	mz_trans -5
	mz_seq 52
	mz_trans -5
	mz_seq 58
	mz_trans -5
	mz_seq 61
	mz_trans -5
	mz_seq 64
	mz_trans -5
	mz_seq 61
	mz_trans -5
	mz_seq 67
	mz_trans -5
	mz_seq 52
	mz_trans -5
	mz_seq 55
	mz_trans -5
	mz_seq 52
	mz_trans -5
	mz_seq 58
	mz_trans -5
	mz_seq 70
	mz_trans -5
	mz_seq 73
	mz_trans -5
	mz_seq 70
	mz_trans -5
	mz_seq 76
	mz_jump Tune07_Ch3

Tune07_Ch2:
	mz_trans 7
	mz_seq 35
	mz_trans 7
	mz_seq 38
	mz_trans 7
	mz_seq 35
	mz_trans 7
	mz_seq 41
	mz_trans 7
	mz_seq 44
	mz_trans 7
	mz_seq 47
	mz_trans 7
	mz_seq 44
	mz_trans 7
	mz_seq 50
	mz_trans 7
	mz_seq 53
	mz_trans 7
	mz_seq 56
	mz_trans 7
	mz_seq 53
	mz_trans 7
	mz_seq 59
	mz_trans 7
	mz_seq 62
	mz_trans 7
	mz_seq 65
	mz_trans 7
	mz_seq 62
	mz_trans 7
	mz_seq 68
	mz_trans 7
	mz_seq 53
	mz_trans 7
	mz_seq 56
	mz_trans 7
	mz_seq 53
	mz_trans 7
	mz_seq 59
	mz_trans 7
	mz_seq 71
	mz_trans 7
	mz_seq 74
	mz_trans 7
	mz_seq 71
	mz_trans 7
	mz_seq 77
	mz_jump Tune07_Ch2

Tune07_Ch1:
	mz_trans 7
	mz_seq 36
	mz_trans 7
	mz_seq 39
	mz_trans 7
	mz_seq 36
	mz_trans 7
	mz_seq 42
	mz_trans 7
	mz_seq 45
	mz_trans 7
	mz_seq 48
	mz_trans 7
	mz_seq 45
	mz_trans 7
	mz_seq 51
	mz_trans 7
	mz_seq 54
	mz_trans 7
	mz_seq 57
	mz_trans 7
	mz_seq 54
	mz_trans 7
	mz_seq 60
	mz_trans 7
	mz_seq 63
	mz_trans 7
	mz_seq 66
	mz_trans 7
	mz_seq 63
	mz_trans 7
	mz_seq 69
	mz_trans 7
	mz_seq 54
	mz_trans 7
	mz_seq 57
	mz_trans 7
	mz_seq 54
	mz_trans 7
	mz_seq 60
	mz_trans 7
	mz_seq 72
	mz_trans 7
	mz_seq 75
	mz_trans 7
	mz_seq 72
	mz_trans 7
	mz_seq 78
	mz_jump Tune07_Ch1

Tune07_Ch4:
	mz_seq 79
	mz_jump Tune07_Ch4

SeqB034:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_viboff
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$66,$66,$66,$66,$66,$66,$66,$66
	mz_env $21
	mz_length 24
	mz_note CS3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_end

SeqB035:
	mz_duty $80
	mz_vibon 17, 1, 2
	mz_env $57
	mz_length 24
	mz_note F2
	mz_env $65
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_end

SeqB036:
	mz_duty $40
	mz_glion 5, 1
	mz_viboff
	mz_env $57
	mz_length 24
	mz_note F2
	mz_env $54
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_end

SeqB037:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_end

SeqB038:
	mz_env $65
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_note F2
	mz_note C2
	mz_note CS2
	mz_note DS2
	mz_end

SeqB039:
	mz_env $54
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_note F2
	mz_note C2
	mz_note CS2
	mz_note DS2
	mz_end

SeqB040:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 24
	mz_note CS2
	mz_note CS2
	mz_end

SeqB041:
	mz_env $65
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_note CS2
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 48
	mz_note CS2
	mz_duty $40
	mz_vibon 23, 1, 2
	mz_end

SeqB042:
	mz_env $54
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_note CS2
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 48
	mz_note CS2
	mz_glioff
	mz_end

SeqB043:
	mz_length 24
	mz_note CS3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_end

SeqB044:
	mz_env $75
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_end

SeqB045:
	mz_env $81
	mz_length 6
	mz_note CS3
	mz_note C3
	mz_note CS3
	mz_note C3
	mz_length 24
	mz_note CS3
	mz_length 12
	mz_note CS3
	mz_note CS3
	mz_length 24
	mz_note CS3
	mz_length 6
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note C3
	mz_note C3
	mz_length 24
	mz_note C3
	mz_end

SeqB046:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_end

SeqB047:
	mz_env $75
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_note F2
	mz_note C2
	mz_note CS2
	mz_note DS2
	mz_end

SeqB048:
	mz_env $81
	mz_length 6
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note C3
	mz_note C3
	mz_length 24
	mz_note C3
	mz_length 6
	mz_note CS3
	mz_note C3
	mz_note CS3
	mz_note C3
	mz_length 24
	mz_note CS3
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_end

SeqB049:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 24
	mz_note CS2
	mz_note CS2
	mz_end

SeqB050:
	mz_env $75
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_note CS2
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 24
	mz_note CS2
	mz_note CS1
	mz_end

SeqB051:
	mz_env $81
	mz_length 6
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note C3
	mz_note C3
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 48
	mz_note CS2
	mz_end

SeqB052:
	mz_length 24
	mz_note CS3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_end

SeqB053:
	mz_duty $80
	mz_vibon 24, 1, 3
	mz_env $74
	mz_length 24
	mz_note F3
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_length 24
	mz_note F3
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_length 24
	mz_note DS3
	mz_length 12
	mz_note C3
	mz_note GS2
	mz_length 24
	mz_note DS3
	mz_length 12
	mz_note C3
	mz_note GS2
	mz_end

SeqB054:
	mz_duty $80
	mz_vibon 24, 1, 3
	mz_env $72
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note F3
	mz_note CS3
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note F3
	mz_note CS3
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_note C3
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_note C3
	mz_end

SeqB055:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_end

SeqB056:
	mz_env $74
	mz_length 24
	mz_note DS3
	mz_length 12
	mz_note C3
	mz_note GS2
	mz_length 24
	mz_note DS3
	mz_length 12
	mz_note C3
	mz_note GS2
	mz_length 24
	mz_note F3
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note F3
	mz_note C3
	mz_note CS3
	mz_note DS3
	mz_end

SeqB057:
	mz_env $72
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_note C3
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_note C3
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note F3
	mz_note CS3
	mz_note GS3
	mz_note DS3
	mz_note F3
	mz_note FS3
	mz_end

SeqB058:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 24
	mz_note CS2
	mz_note CS2
	mz_end

SeqB059:
	mz_env $74
	mz_length 24
	mz_note DS3
	mz_length 12
	mz_note C3
	mz_note GS2
	mz_length 24
	mz_note DS3
	mz_length 12
	mz_note C3
	mz_note GS2
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 48
	mz_note CS2
	mz_end

SeqB060:
	mz_env $72
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_note C3
	mz_length 24
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_note C3
	mz_note CS3
	mz_note AS3
	mz_note GS3
	mz_note F3
	mz_length 48
	mz_note CS3
	mz_end

SeqB061:
	mz_length 24
	mz_note CS3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_end

SeqB062:
	mz_env $73
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_end

SeqB063:
	mz_duty $40
	mz_env $81
	mz_length 6
	mz_note CS3
	mz_note C3
	mz_note CS3
	mz_note C3
	mz_length 24
	mz_note CS3
	mz_length 12
	mz_note CS3
	mz_note CS3
	mz_length 24
	mz_note CS3
	mz_length 6
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note C3
	mz_note C3
	mz_length 24
	mz_note C3
	mz_end

SeqB064:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_end

SeqB065:
	mz_env $73
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_length 12
	mz_note CS2
	mz_note GS2
	mz_note F2
	mz_note C2
	mz_note CS2
	mz_note DS2
	mz_end

SeqB066:
	mz_env $81
	mz_length 6
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note C3
	mz_note C3
	mz_length 24
	mz_note C3
	mz_length 6
	mz_note CS3
	mz_note C3
	mz_note CS3
	mz_note C3
	mz_length 24
	mz_note CS3
	mz_length 12
	mz_note CS3
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_end

SeqB067:
	mz_length 24
	mz_note C3
	mz_note GS2
	mz_note C3
	mz_note GS2
	mz_length 12
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 24
	mz_note CS2
	mz_note CS2
	mz_end

SeqB068:
	mz_env $73
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_length 24
	mz_note FS2
	mz_length 12
	mz_note DS2
	mz_note GS2
	mz_note CS2
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 24
	mz_note CS2
	mz_env $21
	mz_note CS2
	mz_end

SeqB069:
	mz_env $81
	mz_length 6
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note C3
	mz_note C3
	mz_length 24
	mz_note C3
	mz_length 12
	mz_note CS3
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_length 48
	mz_note CS2
	mz_end

SeqB070:
	mz_length 24
	mz_note FS2
	mz_note CS3
	mz_note FS2
	mz_note CS3
	mz_note CS3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_end

SeqB071:
	mz_vibon 24, 1, 2
	mz_env $48
	mz_length 72
	mz_note CS3
	mz_length 24
	mz_note AS2
	mz_length 72
	mz_note GS2
	mz_length 24
	mz_note F2
	mz_end

SeqB072:
	mz_vibon 24, 1, 2
	mz_env $48
	mz_length 72
	mz_note AS3
	mz_length 24
	mz_note FS3
	mz_length 72
	mz_note F3
	mz_length 24
	mz_note CS3
	mz_end

SeqB073:
	mz_length 24
	mz_note GS2
	mz_note DS3
	mz_note GS2
	mz_note DS3
	mz_note CS3
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_end

SeqB074:
	mz_duty $80
	mz_env $48
	mz_length 72
	mz_note FS2
	mz_length 24
	mz_note DS2
	mz_note F2
	mz_note FS2
	mz_note G2
	mz_note GS2
	mz_end

SeqB075:
	mz_duty $80
	mz_env $48
	mz_length 72
	mz_note DS3
	mz_length 24
	mz_note GS2
	mz_note CS3
	mz_note DS3
	mz_note E3
	mz_note F3
	mz_end

SeqB076:
	mz_length 24
	mz_note DS2
	mz_note AS2
	mz_note DS2
	mz_note G2
	mz_note GS2
	mz_note DS2
	mz_note GS2
	mz_note GS2
	mz_end

SeqB077:
	mz_env $48
	mz_length 72
	mz_note G2
	mz_length 24
	mz_note DS2
	mz_note GS2
	mz_note AS2
	mz_note B2
	mz_note C3
	mz_end

SeqB078:
	mz_env $48
	mz_length 72
	mz_note DS3
	mz_length 24
	mz_note CS3
	mz_note C3
	mz_note CS3
	mz_note D3
	mz_note DS3
	mz_end

SeqB079:
	mz_length 12
	mz_drum 0
	mz_drum 2
	mz_drum 8
	mz_drum 2
	mz_end
