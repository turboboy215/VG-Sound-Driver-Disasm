; Hook (E) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 2, $4000-$6174. Generated disassembly; rebuilds byte-identical.
; See Hook_SoundDriver.md for the documentation.

		INCLUDE	"ocean_v1.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"Hook_ram.inc"

SECTION "HookSound",ROMX[$4000],BANK[2]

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
; Start tune A: DE = TblMzTune + A*8, then start each music channel whose list pointer is nonzero.
; ---------------------------------------------------------------------------
InitTune::
	ld l,a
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
; Start SFX A (numbered from 0): DE = TblFxList + A*8, then start each SFX channel with a nonzero pointer.
; ---------------------------------------------------------------------------
InitSfx::
	ld l,a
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
	ld hl,wMzFrameCycle
	dec [hl]
	jr nz,MzRefresh.l40EE
.l40EE:
	ld a,[hl]
	cp $05
	jr c,MzRefresh.l40F5
	ld [hl],$05
.l40F5:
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
	jr nz,MzRefresh.l413C
	ld hl,wMzChannel1+MZ_VOLUME
.l413C:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4143
	ldh [rNR12],a
.l4143:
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
	jr nz,MzRefresh.l4158
	ld hl,wMzChannel2+MZ_VOLUME
.l4158:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l415F
	ldh [rNR22],a
.l415F:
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
	jr nz,MzRefresh.l4174
	ld hl,wMzChannel3+MZ_VOLUME
.l4174:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l417B
	ldh [rNR32],a
.l417B:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l418F
	ld hl,wMzChannel4+MZ_VOLUME
.l418F:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4196
	ldh [rNR42],a
.l4196:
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
; sequence number). Any other list byte stops the channel (MZ_VOLUME = 0, MZ_STATUS = 0).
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
	jr nz,MzCmdEnd.l4226
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l4226:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l4230
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l4230:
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
	add a,LOW(TblMzSeq)
	ld l,a
	ld a,HIGH(TblMzSeq)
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
.l4418:
	sra d
	rra
	srl c
	jr nc,MzNote.l4418
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l442C
.l4427:
	add hl,hl
	srl e
	jr nc,MzNote.l4427
.l442C:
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
.l445F:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzNote.l445F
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
	jr nz,MzEventLength.l4485
	ld a,[de]
	inc de
.l4485:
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
.l4502:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzFrame.l4502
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
	jr nz,MzFrame.l4548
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
.l4548:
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
	jr nz,MzFrame.l4563
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l4563:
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
	dw $0416, $044F, $0484, $04B6, $04E5, $0512, $053C, $0564, $0589, $05AC, $05CE, $05ED	; C2+
	dw $060B, $0628, $0642, $065B, $0673, $0689, $069E, $06B2, $06C5, $06D6, $06E7, $06F7	; C3+
	dw $0706, $0714, $0721, $072E, $073A, $0745, $074F, $0759, $0763, $076B, $0774, $077C	; C4+
	dw $0783, $078A, $0791, $0797, $079D, $07A3, $07A8, $07AD, $07B2, $07B6, $07BA, $07BE	; C5+
	dw $07C2, $07C5, $07C9, $07CC, $07CF, $07D2, $07D4, $07D7, $07D9, $07DB, $07DD, $07DF	; C6+
	dw $07E1, $07E3, $07E5, $07E6, $07E8, $07E9, $07EA, $07EC, $07ED, $07EE, $07EF, $07F0	; C7+
	dw $07F1, $07F2, $07F3, $07F3, $07F4, $07F5, $07F5, $07F6, $07F7, $07F7, $07F8, $0000	; C8+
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
	dw Drum18	; 18

Drum00:
	drum_vol $81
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
	drum_vol $F1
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

Drum02:
	drum_vol $21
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

Drum03:
	drum_vol $41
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

Drum04:
	drum_vol $B0
	drum_step $00,$1F
	drum_step $00,$1E
	drum_step $00,$2F
	drum_step $00,$1E
	drum_step $00,$1F
	drum_step $00,$1F
	drum_step $00,$1F
	drum_step $00,$1E
	drum_step $00,$2F
	drum_step $00,$1E
	drum_step $00,$1F
	drum_step $00,$1F
	drum_step $00,$1F
	drum_step $00,$1E
	drum_step $00,$2F
	drum_step $00,$1E
	drum_step $00,$1F
	drum_step $00,$1F
	drum_end

Drum05:
	drum_vol $F0
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_step $00,$12
	drum_end

Drum06:
	drum_vol $F1
	drum_step $00,$31
	drum_step $00,$42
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
	drum_end

Drum07:
	drum_vol $A1
	drum_step $00,$11
	drum_step $00,$52
	drum_step $00,$A3
	drum_step $00,$14
	drum_step $00,$15
	drum_step $00,$45
	drum_step $00,$24
	drum_step $00,$13
	drum_step $00,$22
	drum_step $00,$41
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$45
	drum_step $00,$14
	drum_step $00,$13
	drum_step $00,$12
	drum_step $00,$89
	drum_end

Drum08:
	drum_vol $F1
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$68
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_end

Drum09:
	drum_vol $A1
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$68
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_end

Drum10:
	drum_vol $81
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$68
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_step $00,$6F
	drum_end

Drum11:
	drum_vol $F0
	drum_step $00,$C7
	drum_step $00,$51
	drum_step $00,$C7
	drum_step $00,$53
	drum_step $00,$C7
	drum_step $00,$54
	drum_step $00,$C7
	drum_step $00,$55
	drum_step $00,$C7
	drum_step $00,$57
	drum_step $00,$87
	drum_step $00,$56
	drum_step $00,$47
	drum_step $00,$53
	drum_step $00,$57
	drum_step $00,$52
	drum_step $00,$17
	drum_step $00,$51
	drum_end

Drum12:
	drum_vol $D1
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
	drum_vol $3F
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$15
	drum_step $00,$12
	drum_step $00,$3D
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
	drum_step $00,$15
	drum_step $00,$14
	drum_step $00,$13
	drum_step $00,$12
	drum_end

Drum14:
	drum_vol $F2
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
	drum_vol $90
	drum_step $00,$59
	drum_step $00,$5B
	drum_step $00,$5B
	drum_step $00,$5B
	drum_step $00,$5C
	drum_step $00,$5B
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_step $00,$5D
	drum_end

Drum16:
	drum_vol $19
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

Drum17:
	drum_vol $8A
	drum_step $00,$12
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$10
	drum_end

Drum18:
	drum_vol $49
	drum_step $00,$7F
	drum_step $00,$3F
	drum_step $00,$7F
	drum_step $00,$3F
	drum_step $00,$6D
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
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_step $00,$90
	drum_end

TblMzArp:
	dw Arp00	; 0
	dw Arp01	; 1
	dw Arp02	; 2
	dw Arp03	; 3
	dw Arp04	; 4
	dw Arp05	; 5
	dw Arp06	; 6
	dw Arp07	; 7
	dw Arp08	; 8
	dw Arp09	; 9
	dw Arp10	; 10
	dw Arp11	; 11
	dw Arp12	; 12
	dw Arp13	; 13
	dw Arp14	; 14
	dw Arp15	; 15
	dw Arp16	; 16
	dw Arp17	; 17
	dw Arp18	; 18
	dw Arp19	; 19
	dw Arp20	; 20
	dw Arp21	; 21
	dw Arp22	; 22
	dw Arp23	; 23
	dw Arp24	; 24
	dw Arp25	; 25
	dw Arp26	; 26
	dw Arp27	; 27
	dw Arp28	; 28
	dw Arp29	; 29
	dw Arp30	; 30
	dw Arp31	; 31

Arp00:
	db 7, 7, 4, 4, 0, 0
	arp_end

Arp01:
	db 7, 7, 3, 3, 0, 0
	arp_end

Arp02:
	db 12, 12, 7, 7, 4
	arp_end

Arp03:
	db 12, 12, 7, 7, 3, 3
	arp_end

Arp04:
	db 16, 16, 12, 12, 7, 7
	arp_end

Arp05:
	db 15, 15, 12, 12, 7, 7
	arp_end

Arp06:
	db 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	arp_end

Arp07:
	db 12, 12, 7, 7, 0, 0
	arp_end

Arp08:
	db 14, 14, 12, 12, 7, 7
	arp_end

Arp09:
	db 5, 5, 4, 4, 0, 0
	arp_end

Arp10:
	db 17, 12, 7, 3
	arp_end

Arp11:
	db 15, 12, 7, 3
	arp_end

Arp12:
	db 16, 16, 12, 12, 7, 7, 4, 4
	arp_end

Arp13:
	db 14, 14, 12, 12, 7, 7, 2, 2
	arp_end

Arp14:
	db 0, 1
	arp_end

Arp15:
	db 5, 5, 5, 0, 0, 0
	arp_end

Arp16:
	db 5, 5, 0, 0
	arp_end

Arp17:
	db 0, 2, 4, 7
	arp_end

Arp18:
	db 0, 2, 4, 9
	arp_end

Arp19:
	db 0, 2, 5, 7
	arp_end

Arp20:
	db 16, 16, 12, 12, 11, 11, 7, 7
	arp_end

Arp21:
	db 19, 19, 16, 16, 14, 14, 10, 10
	arp_end

Arp22:
	db 16, 16, 12, 12, 7, 7, 4, 4
	arp_end

Arp23:
	db 12, 12, 7, 7, 4, 4, 0, 0
	arp_end

Arp24:
	db 10, 10, 7, 7, 4, 4
	arp_end

Arp25:
	db 10, 10, 7, 7, 4, 4, 0, 0
	arp_end

Arp26:
	db 0, 4, 12, 16
	arp_end

Arp27:
	db 0, 3, 12, 15
	arp_end

Arp28:	; no $80: runs on into the next list
	db 2, 6, 24, 12, 0, 0, 0, 0

Arp29:
	db 0, 0, 2, 2, 8, 8
	arp_end

Arp30:
	db 0, 0, 6, 6, 10, 10
	arp_end

Arp31:
	db 17, 17, 12, 12, 7, 7
	arp_end

TblFxList:
	dw 0, Fx00_Ch2, 0, 0	; sfx 0
	dw 0, Fx01_Ch2, 0, 0	; sfx 1
	dw 0, Fx02_Ch2, 0, 0	; sfx 2
	dw 0, Fx03_Ch2, 0, 0	; sfx 3
	dw 0, Fx04_Ch2, 0, 0	; sfx 4
	dw 0, 0, 0, Fx05_Ch4	; sfx 5
	dw 0, Fx06_Ch2, 0, 0	; sfx 6
	dw 0, Fx07_Ch2, 0, 0	; sfx 7
	dw 0, Fx08_Ch2, 0, 0	; sfx 8
	dw 0, 0, 0, Fx09_Ch4	; sfx 9
	dw 0, 0, 0, Fx10_Ch4	; sfx 10
	dw 0, Fx11_Ch2, 0, 0	; sfx 11
	dw 0, Fx12_Ch2, 0, 0	; sfx 12
	dw 0, Fx13_Ch2, 0, 0	; sfx 13
	dw 0, Fx14_Ch2, 0, 0	; sfx 14
	dw 0, Fx15_Ch2, 0, 0	; sfx 15
	dw 0, 0, 0, Fx16_Ch4	; sfx 16
	dw 0, 0, 0, Fx17_Ch4	; sfx 17
	dw 0, 0, 0, Fx18_Ch4	; sfx 18
	dw 0, Fx19_Ch2, 0, 0	; sfx 19
	dw 0, Fx20_Ch2, 0, 0	; sfx 20
	dw Fx21_Ch1, Fx21_Ch2, 0, 0	; sfx 21
	dw 0, 0, 0, Fx22_Ch4	; sfx 22
	dw 0, 0, 0, Fx23_Ch4	; sfx 23
	dw 0, 0, 0, Fx24_Ch4	; sfx 24
	dw 0, 0, 0, Fx25_Ch4	; sfx 25
	dw 0, 0, 0, Fx26_Ch4	; sfx 26
	dw 0, Fx27_Ch2, 0, 0	; sfx 27
	dw 0, 0, 0, Fx28_Ch4	; sfx 28
	dw Fx29_Ch1, Fx29_Ch2, 0, 0	; sfx 29
	dw 0, 0, 0, Fx30_Ch4	; sfx 30

Fx00_Ch2:
	mz_env $F2
	mz_duty $80
	mz_sweep $00, $64, $0A, G3, 10
	mz_rest 1
	mz_end

Orphan4BFE:	; SFX-style sequence not referenced by any table
	mz_env $F1
	mz_duty $80
	mz_sweep $00, $66, $0A, C3, 10
	mz_rest 1
	mz_end

Fx01_Ch2:
	mz_duty $00
	mz_env $F1
	mz_effon -12, 2
	mz_length 5
	mz_note C3
	mz_note G3
	mz_note C4
	mz_length 10
	mz_note D4
	mz_end

Fx02_Ch2:
	mz_env $F1
	mz_vibon 2, 24, 2
	mz_duty $80
	mz_effon -12, 1
	mz_note C5, 10
	mz_note C6, 12
	mz_end

Fx03_Ch2:
	mz_env $F1
	mz_vibon 3, 12, 2
	mz_duty $40
	mz_effon -12, 1
	mz_note C3, 2
	mz_note C4, 4
	mz_note C5, 8
	mz_note D6, 12
	mz_end

Fx04_Ch2:
	mz_env $A0
	mz_duty $80
	mz_length 2
	mz_note CS2
	mz_note DS2
	mz_note F2
	mz_note G2
	mz_note A2
	mz_note B2
	mz_note CS3
	mz_note DS3
	mz_note F3
	mz_length 7
	mz_env $71
	mz_note G3
	mz_end

Fx05_Ch4:
	mz_drum 12, 6
	mz_end

Fx06_Ch2:
	mz_env $F1
	mz_duty $80
	mz_sweep $00, $E3, $08, G3, 8
	mz_end

Fx07_Ch2:
	mz_env $A0
	mz_effon 24, 1
	mz_duty $80
	mz_length 3
	mz_note CS4
	mz_note B3
	mz_note A3
	mz_note G3
	mz_note B3
	mz_note A3
	mz_note G3
	mz_note F3
	mz_note A3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_note B2
	mz_note D3
	mz_note CS3
	mz_note B2
	mz_length 7
	mz_env $51
	mz_note A2
	mz_end

Fx08_Ch2:
	mz_env $A0
	mz_duty $80
	mz_length 3
	mz_note CS2
	mz_note DS2
	mz_note F2
	mz_note G2
	mz_note A2
	mz_note B2
	mz_note CS3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note A3
	mz_note B3
	mz_note CS4
	mz_length 7
	mz_env $71
	mz_note DS4
	mz_end

Fx09_Ch4:
	mz_drum 11, 30
	mz_rest 1
	mz_end

Fx10_Ch4:
	mz_drum 13, 14
	mz_rest 2
	mz_end

Fx11_Ch2:
	mz_env $70
	mz_duty $80
	mz_length 1
	mz_note C4
	mz_note D4
	mz_note E4
	mz_note F4
	mz_note D4
	mz_note E4
	mz_note F4
	mz_note G4
	mz_note E4
	mz_note F4
	mz_note G4
	mz_note A4
	mz_note F4
	mz_note G4
	mz_note A4
	mz_note B4
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_length 7
	mz_env $51
	mz_note C4
	mz_end

Fx12_Ch2:
	mz_env $F1
	mz_duty $80
	mz_sweep $FF, $4B, $09, G1, 9
	mz_end

Fx13_Ch2:
	mz_duty $00
	mz_effon -12, 1
	mz_vibon 3, 3, 2
	mz_length 6
	mz_env $F4
	mz_note F2
	mz_note B2
	mz_note C3
	mz_env $84
	mz_note F3
	mz_note B3
	mz_note C4
	mz_env $44
	mz_note F4
	mz_note B4
	mz_note C5
	mz_env $24
	mz_note F5
	mz_note B5
	mz_note C6
	mz_end

Fx14_Ch2:
	mz_env $F1
	mz_effon 12, 1
	mz_duty $80
	mz_note C5, 10
	mz_end

Fx15_Ch2:
	mz_env $F3
	mz_duty $80
	mz_sweep $FF, $9B, $0C, C1, 12
	mz_rest 1
	mz_end

Fx16_Ch4:
	mz_env $F5
	mz_note C2, 60
	mz_end

Fx17_Ch4:
	mz_env $F4
	mz_note G2, 50
	mz_end

Fx18_Ch4:
	mz_env $F5
	mz_arpon 1
	mz_note C2, 60
	mz_end

Fx19_Ch2:
	mz_env $F1
	mz_duty $00
	mz_sweep $00, $C8, $0F, G1, 15
	mz_end

Fx20_Ch2:
	mz_env $F2
	mz_duty $80
	mz_sweep $FF, $AF, $0E, G1, 14
	mz_rest 1
	mz_end

Fx21_Ch1:
	mz_env $80
	mz_effon 12, 1
	mz_duty $80
	mz_note C3, 12
	mz_note F3, 6
	mz_note E3, 6
	mz_note F3, 6
	mz_env $86
	mz_note G3, 24
	mz_rest 1
	mz_end

Fx21_Ch2:
	mz_env $80
	mz_effon 12, 1
	mz_duty $80
	mz_note A2, 12
	mz_note D3, 6
	mz_note C3, 6
	mz_note D3, 6
	mz_env $86
	mz_note E3, 24
	mz_rest 1
	mz_end

Fx22_Ch4:
	mz_drum 4, 6
	mz_rest 1
	mz_end

Fx23_Ch4:
	mz_env $29
	mz_note C2, 8
	mz_rest 1
	mz_end

Fx24_Ch4:
	mz_drum 5, 6
	mz_rest 1
	mz_end

Fx25_Ch4:
	mz_env $F0
	mz_note G2, 20
	mz_rest 1
	mz_end

Fx26_Ch4:
	mz_drum 6, 10
	mz_rest 1
	mz_end

Fx27_Ch2:
	mz_env $60
	mz_duty $00
	mz_length 2
	mz_note C5
	mz_note B4
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note B2
	mz_note A2
	mz_note F2
	mz_note D2
	mz_note E2
	mz_manual
	mz_rest 1
	mz_end

Fx28_Ch4:
	mz_env $D0
	mz_length 1
	mz_note C5
	mz_note G2
	mz_note C4
	mz_note G2
	mz_rest
	mz_end

Fx29_Ch1:
	mz_duty $00
	mz_env $F1
	mz_effon -11, 2
	mz_note C6, 10
	mz_end

Fx29_Ch2:
	mz_duty $00
	mz_env $F1
	mz_effon -10, 2
	mz_note D6, 10
	mz_end

Fx30_Ch4:
	mz_drum 1, 10
	mz_rest 1
	mz_end

TblMzTune:
	dw Tune00_Ch1, Tune00_Ch2, Tune00_Ch3, Tune00_Ch4	; tune 0
	dw Tune01_Ch1, Tune01_Ch2, Tune01_Ch3, Tune01_Ch4	; tune 1
	dw Tune02_Ch1, Tune02_Ch2, Tune02_Ch3, Tune02_Ch4	; tune 2
	dw Tune03_Ch1, Tune03_Ch2, Tune03_Ch3, Tune03_Ch4	; tune 3
	dw Tune04_Ch1, Tune04_Ch2, Tune04_Ch3, Tune04_Ch4	; tune 4
	dw Tune05_Ch1, Tune05_Ch2, Tune05_Ch3, Tune05_Ch4	; tune 5
	dw Tune06_Ch1, Tune06_Ch2, Tune06_Ch3, Tune06_Ch4	; tune 6
	dw Tune07_Ch1, Seq100, Tune07_Ch3, Tune07_Ch4	; tune 7
	dw Tune08_Ch1, Tune08_Ch2, Tune08_Ch3, Tune08_Ch4	; tune 8

TblMzSeq:
	dw Seq000	; 0
	dw Seq001	; 1
	dw Seq002	; 2
	dw Seq003	; 3
	dw Seq004	; 4
	dw Seq005	; 5
	dw Seq006	; 6
	dw Seq007	; 7
	dw Seq008	; 8
	dw Seq009	; 9
	dw Seq010	; 10
	dw Seq011	; 11
	dw Seq012	; 12
	dw Seq013	; 13
	dw Seq014	; 14
	dw Seq015	; 15
	dw Seq016	; 16
	dw Seq017	; 17
	dw Seq018	; 18
	dw Seq019	; 19
	dw Seq020	; 20
	dw Seq021	; 21
	dw Seq022	; 22
	dw Seq023	; 23
	dw Seq024	; 24
	dw Seq025	; 25
	dw Seq026	; 26
	dw Seq027	; 27
	dw Seq028	; 28
	dw Seq029	; 29
	dw Seq030	; 30
	dw Seq031	; 31
	dw Seq032	; 32
	dw Seq033	; 33
	dw Seq034	; 34
	dw Seq035	; 35
	dw Seq036	; 36
	dw Seq037	; 37
	dw Seq038	; 38
	dw Seq039	; 39
	dw Seq040	; 40
	dw Seq041	; 41
	dw Seq042	; 42
	dw Seq043	; 43
	dw Seq044	; 44
	dw Seq045	; 45
	dw Seq046	; 46
	dw Seq047	; 47
	dw Seq048	; 48
	dw Seq049	; 49
	dw Seq050	; 50
	dw Seq051	; 51
	dw Seq052	; 52
	dw Seq053	; 53
	dw Seq054	; 54
	dw Seq055	; 55
	dw Seq056	; 56
	dw Seq057	; 57
	dw Seq058	; 58
	dw Seq059	; 59
	dw Seq060	; 60
	dw Seq061	; 61
	dw Seq062	; 62
	dw Seq063	; 63
	dw Seq064	; 64
	dw Seq065	; 65
	dw Seq066	; 66
	dw Seq067	; 67
	dw Seq068	; 68
	dw Seq069	; 69
	dw Seq070	; 70
	dw Seq071	; 71
	dw Seq072	; 72
	dw Seq073	; 73
	dw Seq074	; 74
	dw Seq075	; 75
	dw Seq076	; 76
	dw Seq077	; 77
	dw Seq078	; 78
	dw Seq079	; 79
	dw Seq080	; 80
	dw Seq081	; 81
	dw Seq082	; 82
	dw Seq083	; 83
	dw Seq084	; 84
	dw Seq085	; 85
	dw Seq086	; 86
	dw Seq087	; 87
	dw Seq088	; 88
	dw Seq089	; 89
	dw Seq090	; 90
	dw Seq091	; 91
	dw Seq092	; 92
	dw Seq093	; 93
	dw Seq094	; 94
	dw Seq095	; 95
	dw Seq096	; 96
	dw Seq097	; 97
	dw Seq098	; 98
	dw Seq099	; 99
	dw Seq100	; 100
	dw Seq100	; 101
	dw Seq100	; 102
	dw Seq100	; 103
	dw Seq100	; 104
	dw Seq100	; 105
	dw Seq106	; 106
	dw Seq107	; 107
	dw Seq108	; 108
	dw Seq109	; 109
	dw Seq110	; 110
	dw Seq111	; 111
	dw Seq112	; 112
	dw Seq113	; 113
	dw Seq114	; 114
	dw Seq115	; 115
	dw Seq115	; 116
	dw Seq115	; 117
	dw Seq115	; 118
	dw Seq115	; 119

Seq087:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_end

Tune00_Ch1:
	mz_seq 87
	mz_seq 3
	mz_seq 5
	mz_loop 3
	mz_seq 7
	mz_seq 8
	mz_seq 3
	mz_seq 5
	mz_loop 3
	mz_seq 7
	mz_seq 8
	mz_seq 9
	mz_seq 12
	mz_jump Tune00_Ch1

Tune00_Ch2:
	mz_seq 87
	mz_loop 8
	mz_seq 2
	mz_trans 0
	mz_seq 6
	mz_loop 8
	mz_seq 2
	mz_trans 0
	mz_seq 6
	mz_loop 3
	mz_trans -12
	mz_seq 2
	mz_seq 10
	mz_loop 16
	mz_seq 11
	mz_jump Tune00_Ch2

Tune00_Ch3:
	mz_seq 87
	mz_loop 16
	mz_seq 1
	mz_loop 8
	mz_seq 1
	mz_loop 16
	mz_seq 1
	mz_loop 8
	mz_seq 1
	mz_loop 6
	mz_seq 1
	mz_loop 2
	mz_trans 2
	mz_seq 1
	mz_loop 16
	mz_seq 1
	mz_jump Tune00_Ch3

Tune00_Ch4:
	mz_seq 4
	mz_jump Tune00_Ch4

Seq000:
	mz_manual
	mz_rest 60
	mz_end

Seq001:
	mz_manual
	mz_wave $AA,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$CC,$88
	mz_vibon 6, 2, 3
	mz_effon 12, 2
	mz_env $20
	mz_note D2, 10
	mz_env $40
	mz_note D2, 10
	mz_env $20
	mz_note A2, 7
	mz_env $40
	mz_note A2, 3
	mz_env $20
	mz_note D3, 7
	mz_env $40
	mz_note D3, 3
	mz_env $20
	mz_note A2, 10
	mz_env $40
	mz_note A2, 10
	mz_end

Seq002:
	mz_length 10
	mz_vibon 10, 8, 2
	mz_env $47
	mz_effon -12, 1
	mz_duty $00
	mz_note D3
	mz_note A3
	mz_note D4
	mz_duty $40
	mz_note A3
	mz_note D3
	mz_note A3
	mz_duty $80
	mz_note D4
	mz_note A3
	mz_note D3
	mz_duty $C0
	mz_note A3
	mz_note D4
	mz_note A3
	mz_end

Seq003:
	mz_manual
	mz_duty $80
	mz_env $50
	mz_vibon 10, 2, 3
	mz_note D4, 40
	mz_note E4, 20
	mz_note F4, 40
	mz_note E4, 20
	mz_note D4, 40
	mz_note B3, 20
	mz_note A3, 40
	mz_note B3, 20
	mz_note G3, 40
	mz_note A3, 20
	mz_note F3, 40
	mz_note G3, 20
	mz_note E3, 40
	mz_note F3, 20
	mz_glion 3, 2
	mz_note D3, 40
	mz_glioff
	mz_note A3, 20
	mz_end

Seq004:
	mz_drum 3, 20
	mz_end

Seq005:
	mz_note D4, 40
	mz_note E4, 20
	mz_note F4, 40
	mz_note A4, 10
	mz_note G4, 10
	mz_note E4, 40
	mz_note F4, 20
	mz_note D4, 40
	mz_note A3, 10
	mz_note D4, 5
	mz_note E4, 5
	mz_note F4, 40
	mz_note A4, 20
	mz_note G4, 10
	mz_note D4, 10
	mz_note F4, 20
	mz_note E4, 10
	mz_note F4, 5
	mz_note E4, 5
	mz_note D4, 40
	mz_note C4, 20
	mz_glion -2, 16
	mz_note D4, 60
	mz_glioff
	mz_end

Seq006:
	mz_vibon 3, 2, 3
	mz_env $57
	mz_length 10
	mz_duty $00
	mz_note D5
	mz_note A5
	mz_note D6
	mz_note A5
	mz_note D5
	mz_note A5
	mz_manual
	mz_note C6, 20
	mz_note B5, 10
	mz_note A5, 10
	mz_note B5, 20
	mz_length 10
	mz_note D5
	mz_note G5
	mz_note B5
	mz_note G5
	mz_note D5
	mz_note E5
	mz_manual
	mz_note F5, 20
	mz_note E5, 10
	mz_note D5, 10
	mz_note E5, 20
	mz_length 10
	mz_note F4
	mz_note A4
	mz_note D5
	mz_note A4
	mz_note F4
	mz_note A4
	mz_manual
	mz_note C5, 20
	mz_note B4, 10
	mz_note A4, 10
	mz_note B4, 20
	mz_length 10
	mz_note D4
	mz_note G4
	mz_note B4
	mz_note G4
	mz_note D4
	mz_note G4
	mz_manual
	mz_note A4, 20
	mz_note G4, 10
	mz_note F4, 10
	mz_note E4, 20
	mz_end

Seq007:
	mz_env $67
	mz_duty $40
	mz_arpon 1
	mz_note D4, 30
	mz_note D4, 30
	mz_note D4, 20
	mz_note D4, 20
	mz_note D4, 20
	mz_end

Seq008:
	mz_arpon 4
	mz_note G3, 30
	mz_note G3, 30
	mz_arpon 1
	mz_note D4, 20
	mz_note D4, 20
	mz_note D4, 20
	mz_end

Seq009:
	mz_env $67
	mz_arpon 3
	mz_note A3, 30
	mz_note A3, 30
	mz_note A3, 20
	mz_note A3, 20
	mz_note A3, 20
	mz_arpon 4
	mz_note F3, 30
	mz_note F3, 30
	mz_note F3, 20
	mz_arpon 8
	mz_note F3, 20
	mz_arpon 4
	mz_note F3, 20
	mz_note G3, 30
	mz_note G3, 30
	mz_note G3, 20
	mz_note G3, 20
	mz_note G3, 20
	mz_arpon 0
	mz_note E4, 30
	mz_note E4, 30
	mz_note E4, 20
	mz_arpon 9
	mz_note E4, 20
	mz_arpon 0
	mz_note E4, 20
	mz_end

Seq010:
	mz_note E4
	mz_note GS4
	mz_note E5
	mz_note GS4
	mz_note E4
	mz_note GS4
	mz_note E5
	mz_note GS4
	mz_note E4
	mz_note GS4
	mz_note E5
	mz_note GS4
	mz_end

Seq011:
	mz_manual
	mz_env $67
	mz_arpon 4
	mz_note D3, 30
	mz_note D3, 30
	mz_end

Seq012:
	mz_env $60
	mz_vibon 8, 8, 2
	mz_note D4, 40
	mz_note E4, 20
	mz_note FS4, 40
	mz_note E4, 20
	mz_note D4, 40
	mz_note B3, 10
	mz_note CS4, 5
	mz_note B3, 5
	mz_note A3, 40
	mz_note B3, 20
	mz_note G3, 40
	mz_note A3, 20
	mz_note FS3, 40
	mz_note G3, 20
	mz_note E3, 40
	mz_note FS3, 20
	mz_note D3, 40
	mz_note A3, 20
	mz_note D4, 40
	mz_note E4, 20
	mz_note FS4, 40
	mz_note A4, 10
	mz_note G4, 5
	mz_note FS4, 5
	mz_note E4, 40
	mz_note FS4, 20
	mz_note D4, 40
	mz_note A3, 10
	mz_note D4, 5
	mz_note E4, 5
	mz_note FS4, 40
	mz_note A4, 20
	mz_note G4, 10
	mz_note D4, 10
	mz_note FS4, 20
	mz_note E4, 10
	mz_note FS4, 5
	mz_note E4, 5
	mz_note D4, 40
	mz_note CS4, 20
	mz_note D4, 40
	mz_rest 20
	mz_end

Tune01_Ch1:
	mz_seq 87
	mz_seq 20
.loop:
	mz_seq 13
	mz_seq 15
	mz_seq 16
	mz_seq 16
	mz_seq 22
	mz_loop 3
	mz_seq 23
	mz_loop 6
	mz_seq 24
	mz_seq 25
	mz_loop 4
	mz_seq 26
	mz_loop 4
	mz_seq 27
	mz_loop 4
	mz_seq 26
	mz_loop 4
	mz_seq 27
	mz_loop 2
	mz_seq 37
	mz_loop 4
	mz_seq 38
	mz_loop 4
	mz_seq 40
	mz_jump Tune01_Ch1.loop

Tune01_Ch3:
	mz_seq 87
	mz_loop 3
	mz_seq 14
.loop:
	mz_loop 23
	mz_seq 14
	mz_loop 6
	mz_trans -1
	mz_seq 14
	mz_loop 4
	mz_seq 14
	mz_loop 3
	mz_seq 14
	mz_loop 3
	mz_trans -6
	mz_seq 14
	mz_loop 3
	mz_seq 14
	mz_loop 2
	mz_trans -6
	mz_seq 14
	mz_loop 4
	mz_seq 14
	mz_loop 4
	mz_trans -4
	mz_seq 14
	mz_loop 4
	mz_seq 14
	mz_loop 4
	mz_trans -4
	mz_seq 14
	mz_loop 6
	mz_trans -1
	mz_seq 14
	mz_loop 4
	mz_seq 14
	mz_jump Tune01_Ch3.loop

Tune01_Ch2:
	mz_seq 87
	mz_seq 19
	mz_seq 21
	mz_seq 17
.loop:
	mz_loop 23
	mz_seq 17
	mz_loop 6
	mz_trans -1
	mz_seq 17
	mz_loop 4
	mz_seq 17
	mz_loop 3
	mz_seq 17
	mz_loop 3
	mz_trans -1
	mz_seq 17
	mz_loop 3
	mz_seq 17
	mz_loop 2
	mz_trans -1
	mz_seq 17
	mz_loop 8
	mz_seq 28
	mz_loop 8
	mz_trans 1
	mz_seq 28
	mz_seq 29
	mz_seq 30
	mz_seq 31
	mz_seq 33
	mz_loop 4
	mz_seq 34
	mz_loop 2
	mz_seq 35
	mz_loop 4
	mz_seq 36
	mz_loop 4
	mz_seq 39
	mz_jump Tune01_Ch2.loop

Tune01_Ch4:
	mz_loop 2
	mz_seq 19
.loop:
	mz_loop 34
	mz_seq 18
	mz_seq 41
	mz_seq 42
	mz_seq 41
	mz_seq 42
	mz_seq 41
	mz_seq 42
	mz_seq 41
	mz_seq 42
	mz_seq 41
	mz_seq 42
	mz_seq 41
	mz_loop 25
	mz_seq 18
	mz_jump Tune01_Ch4.loop

Seq013:
	mz_manual
	mz_env $77
	mz_duty $00
	mz_arpon 3
	mz_note E3, 36
	mz_note E3, 36
	mz_note D3, 36
	mz_note D3, 36
	mz_note E3, 36
	mz_note E3, 36
	mz_note D3, 36
	mz_note D3, 36
	mz_env $72
	mz_note E3, 12
	mz_env $77
	mz_note E3, 24
	mz_env $72
	mz_note E3, 12
	mz_env $77
	mz_note E3, 24
	mz_env $72
	mz_note D3, 12
	mz_env $77
	mz_note D3, 24
	mz_env $72
	mz_note D3, 12
	mz_env $77
	mz_note D3, 24
	mz_env $72
	mz_note E3, 12
	mz_env $77
	mz_note E3, 24
	mz_env $72
	mz_note E3, 12
	mz_env $77
	mz_note E3, 24
	mz_env $72
	mz_note D3, 12
	mz_env $77
	mz_note D3, 24
	mz_env $72
	mz_note D3, 12
	mz_env $77
	mz_note D3, 24
	mz_env $72
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note E3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 12
	mz_env $77
	mz_note E3, 48
	mz_note E3, 48
	mz_note E3, 48
	mz_note D3, 36
	mz_note D3, 36
	mz_note D3, 36
	mz_note D3, 36
	mz_note E3, 48
	mz_note E3, 48
	mz_note E3, 48
	mz_arpon 10
	mz_note D3, 36
	mz_note D3, 36
	mz_note D3, 36
	mz_env $74
	mz_note D3, 24
	mz_env $77
	mz_note D3, 12
	mz_arpon 11
	mz_env $73
	mz_note E3, 24
	mz_env $77
	mz_note E3, 12
	mz_env $73
	mz_note E3, 24
	mz_env $77
	mz_note E3, 12
	mz_env $73
	mz_note E3, 24
	mz_env $77
	mz_note E3, 12
	mz_env $73
	mz_note E3, 24
	mz_env $77
	mz_note E3, 12
	mz_env $73
	mz_note E3, 24
	mz_env $77
	mz_note E3, 12
	mz_env $73
	mz_note E3, 24
	mz_env $77
	mz_note E3, 12
	mz_end

Seq014:
	mz_wave $88,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$CC,$88
	mz_manual
	mz_vibon 4, 2, 3
	mz_effon 12, 1
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_end

Seq015:
	mz_manual
	mz_env $75
	mz_arpon 12
	mz_note DS3, 36
	mz_note DS3, 36
	mz_note DS3, 36
	mz_note DS3, 36
	mz_arpon 13
	mz_note DS3, 36
	mz_arpon 12
	mz_note DS3, 36
	mz_arpon 13
	mz_note DS3, 36
	mz_arpon 12
	mz_note DS3, 36
	mz_arpon 13
	mz_note DS3, 36
	mz_arpon 12
	mz_note DS3, 36
	mz_arpon 13
	mz_note DS3, 36
	mz_arpon 12
	mz_note DS3, 36
	mz_end

Seq016:
	mz_arpon 11
	mz_note E3, 36
	mz_note E3, 36
	mz_note D3, 36
	mz_note D3, 36
	mz_end

Seq017:
	mz_note B3, 12
	mz_note B3, 6
	mz_note B3, 6
	mz_note B3, 12
	mz_note B3, 12
	mz_note B3, 6
	mz_note B3, 6
	mz_note B3, 12
	mz_end

Seq018:
	mz_manual
	mz_drum 3, 24
	mz_drum 3, 24
	mz_drum 3, 12
	mz_drum 3, 12
	mz_end

Seq019:
	mz_rest 72
	mz_end

Seq020:
	mz_env $30
	mz_vibon 10, 2, 3
	mz_duty $80
	mz_note E3, 72
	mz_note D3, 72
	mz_note B2, 72
	mz_end

Seq021:
	mz_manual
	mz_env $71
	mz_duty $80
	mz_rest 48
	mz_effon 12, 1
	mz_note D2, 6
	mz_note E2, 6
	mz_note A2, 12
	mz_end

Seq022:
	mz_env $77
	mz_arpon 3
	mz_note E3, 48
	mz_note E3, 48
	mz_note E3, 48
	mz_note E3, 48
	mz_env $72
	mz_note E3, 24
	mz_end

Seq023:
	mz_env $77
	mz_arpon 4
	mz_note C3, 36
	mz_note C3, 36
	mz_end

Seq024:
	mz_arpon 3
	mz_env $74
	mz_note E3, 12
	mz_env $77
	mz_note E3, 24
	mz_end

Seq025:
	mz_arpon 4
	mz_env $73
	mz_note C3, 12
	mz_env $77
	mz_note C3, 24
	mz_env $73
	mz_note C3, 12
	mz_note C3, 12
	mz_note C3, 12
	mz_env $73
	mz_note C3, 12
	mz_note C3, 12
	mz_env $74
	mz_note C3, 12
	mz_note C3, 12
	mz_env $73
	mz_note C3, 12
	mz_note C3, 12
	mz_end

Seq026:
	mz_env $40
	mz_effon -12, 1
	mz_length 12
	mz_duty $80
	mz_vibon 3, 2, 3
	mz_note E4
	mz_note B3
	mz_note G3
	mz_note E3
	mz_note G3
	mz_note B3
	mz_end

Seq027:
	mz_note E4
	mz_note C4
	mz_note G3
	mz_note E3
	mz_note G3
	mz_note C4
	mz_end

Seq028:
	mz_length 12
	mz_note B3
	mz_note B3
	mz_rest
	mz_end

Seq029:
	mz_note G3
	mz_note E3
	mz_rest
	mz_note G3
	mz_note E3
	mz_rest
	mz_end

Seq030:
	mz_note G3
	mz_note E3
	mz_rest
	mz_note G3
	mz_note E3
	mz_note B2
	mz_end

Seq031:
	mz_note G3
	mz_note E3
	mz_note B2
	mz_note G3
	mz_note E3
	mz_note B2
	mz_end

Seq032:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_note G3, 28
	mz_note C3, 31
	mz_note E3, 24
	mz_end

Seq033:
	mz_manual
	mz_note G3, 12
	mz_note E3, 6
	mz_note D3, 6
	mz_note B2, 12
	mz_note G3, 12
	mz_note E3, 6
	mz_note D3, 6
	mz_note B2, 12
	mz_end

Seq034:
	mz_note G3, 12
	mz_note E3, 6
	mz_note D3, 6
	mz_note C3, 12
	mz_note G3, 12
	mz_note E3, 6
	mz_note D3, 6
	mz_note C3, 12
	mz_end

Seq035:
	mz_note G3, 12
	mz_note DS3, 6
	mz_note C3, 6
	mz_note AS2, 12
	mz_note G3, 12
	mz_note DS3, 6
	mz_note C3, 6
	mz_note AS2, 12
	mz_end

Seq036:
	mz_note F3, 12
	mz_note DS3, 6
	mz_note C3, 6
	mz_note AS2, 12
	mz_note G3, 12
	mz_note DS3, 6
	mz_note C3, 6
	mz_note AS2, 12
	mz_end

Seq037:
	mz_note DS4
	mz_note AS3
	mz_note G3
	mz_note DS3
	mz_note G3
	mz_note AS3
	mz_end

Seq038:
	mz_note DS4
	mz_note AS3
	mz_note F3
	mz_note DS3
	mz_note G3
	mz_note AS3
	mz_end

Seq039:
	mz_note G3, 12
	mz_note E3, 6
	mz_note D3, 6
	mz_note B2, 12
	mz_note G3, 12
	mz_note E3, 6
	mz_note D3, 6
	mz_note B2, 12
	mz_end

Seq040:
	mz_note E4
	mz_note B3
	mz_note G3
	mz_note E3
	mz_note G3
	mz_note B3
	mz_end

Seq041:
	mz_manual
	mz_env $74
	mz_drum 3, 6
	mz_drum 3, 12
	mz_drum 3, 12
	mz_drum 3, 6
	mz_drum 3, 12
	mz_drum 3, 12
	mz_drum 3, 12
	mz_end

Seq042:
	mz_drum 3, 12
	mz_drum 3, 12
	mz_drum 3, 12
	mz_drum 3, 18
	mz_drum 3, 6
	mz_drum 3, 12
	mz_end

Tune02_Ch1:
	mz_seq 87
	mz_seq 60
.loop:
	mz_seq 58
	mz_trans -12
	mz_seq 47
	mz_trans 0
	mz_seq 50
	mz_seq 59
	mz_trans -12
	mz_seq 47
	mz_trans 0
	mz_seq 50
	mz_jump Tune02_Ch1.loop

Tune02_Ch2:
	mz_seq 87
	mz_seq 44
.loop:
	mz_seq 46
	mz_seq 85
	mz_seq 46
	mz_seq 48
	mz_loop 4
	mz_seq 54
	mz_loop 4
	mz_trans -2
	mz_seq 54
	mz_seq 54
	mz_seq 54
	mz_seq 55
	mz_seq 56
	mz_seq 57
	mz_jump Tune02_Ch2.loop

Tune02_Ch3:
	mz_seq 87
	mz_seq 43
.loop:
	mz_seq 45
	mz_seq 86
	mz_seq 45
	mz_seq 49
	mz_loop 8
	mz_seq 51
	mz_loop 8
	mz_trans -2
	mz_seq 51
	mz_loop 4
	mz_seq 51
	mz_loop 4
	mz_trans -3
	mz_seq 51
	mz_seq 52
	mz_seq 53
	mz_jump Tune02_Ch3.loop

Tune02_Ch4:
	mz_seq 88
	mz_jump Tune02_Ch4

Seq043:
	mz_manual
	mz_env $20
	mz_wave $00,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$88,$44,$22
	mz_vibon 6, 2, 3
	mz_effon 12, 1
	mz_note G2, 16
	mz_note G2, 8
	mz_note G2, 8
	mz_note G2, 8
	mz_note D2, 8
	mz_note F2, 16
	mz_note F2, 8
	mz_note F2, 8
	mz_note E2, 8
	mz_note D2, 8
	mz_end

Seq044:
	mz_manual
	mz_duty $40
	mz_env $57
	mz_arpon 0
	mz_note G3, 16
	mz_note G3, 8
	mz_note G3, 8
	mz_note G3, 8
	mz_note G3, 8
	mz_arpon 25
	mz_note G3, 48
	mz_end

Seq045:
	mz_note C2, 16
	mz_note G2, 8
	mz_note C3, 12
	mz_note G2, 4
	mz_note A2, 4
	mz_note G2, 4
	mz_note F2, 16
	mz_note G2, 8
	mz_note A2, 8
	mz_note G2, 8
	mz_note F2, 8
	mz_note E2, 16
	mz_note F2, 8
	mz_note G2, 8
	mz_note F2, 8
	mz_note E2, 8
	mz_note D2, 16
	mz_note E2, 8
	mz_note F2, 8
	mz_note E2, 8
	mz_note D2, 8
	mz_end

Seq046:
	mz_env $57
	mz_arpon 22
	mz_note C3, 24
	mz_note C3, 24
	mz_arpon 23
	mz_note F3, 24
	mz_note F3, 24
	mz_arpon 20
	mz_note C3, 24
	mz_note C3, 24
	mz_arpon 21
	mz_note G2, 24
	mz_note G2, 24
	mz_end

Seq047:
	mz_manual
	mz_vibon 12, 2, 3
	mz_effon -12, 1
	mz_note C5, 144
	mz_length 8
	mz_note B4
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_manual
	mz_note C4, 33
	mz_note E3, 5
	mz_note G3, 5
	mz_note C4, 5
	mz_note D4, 16
	mz_note C4, 8
	mz_note D4, 16
	mz_note C4, 48
	mz_note G3, 56
	mz_note C5, 144
	mz_length 8
	mz_note B4
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_manual
	mz_note D4, 33
	mz_note F3, 5
	mz_note AS3, 5
	mz_note D4, 5
	mz_note DS4, 16
	mz_note D4, 8
	mz_note DS4, 16
	mz_note D4, 89
	mz_note D3, 5
	mz_note G3, 5
	mz_note B3, 5
	mz_end

Seq048:
	mz_arpon 4
	mz_note AS2, 24
	mz_note AS2, 24
	mz_arpon 2
	mz_note DS3, 24
	mz_note DS3, 24
	mz_arpon 4
	mz_note AS2, 24
	mz_note AS2, 24
	mz_arpon 0
	mz_note F3, 24
	mz_arpon 24
	mz_note D3, 24
	mz_end

Seq049:
	mz_note AS1, 16
	mz_note F2, 8
	mz_note AS2, 12
	mz_note F2, 4
	mz_note G2, 4
	mz_note F2, 4
	mz_note DS2, 16
	mz_note F2, 8
	mz_note G2, 8
	mz_note F2, 8
	mz_note DS3, 8
	mz_note AS1, 16
	mz_note F2, 8
	mz_note AS2, 12
	mz_note G2, 4
	mz_note A2, 4
	mz_note G2, 4
	mz_note F2, 16
	mz_note C2, 8
	mz_note FS2, 16
	mz_note D2, 8
	mz_end

Seq050:
	mz_note C4, 16
	mz_note B3, 8
	mz_note G3, 16
	mz_note B3, 24
	mz_note G3, 17
	mz_note G3, 5
	mz_note A3, 5
	mz_note B3, 5
	mz_note C4, 16
	mz_note B3, 8
	mz_note G3, 16
	mz_note B3, 24
	mz_note G3, 17
	mz_note C3, 5
	mz_note F3, 5
	mz_note A3, 5
	mz_note AS3, 16
	mz_note A3, 8
	mz_note F3, 16
	mz_note A3, 41
	mz_note F3, 5
	mz_note G3, 5
	mz_note A3, 5
	mz_note AS3, 16
	mz_note A3, 8
	mz_note F3, 16
	mz_note A3, 41
	mz_note D3, 5
	mz_note G3, 5
	mz_note B3, 5
	mz_note C4, 16
	mz_note B3, 8
	mz_note G3, 16
	mz_note B3, 24
	mz_note G3, 17
	mz_note G3, 5
	mz_note A3, 5
	mz_note B3, 5
	mz_note C4, 16
	mz_note B3, 8
	mz_note A3, 16
	mz_note G3, 41
	mz_note E3, 5
	mz_note G3, 5
	mz_note B3, 5
	mz_note D4, 16
	mz_note C4, 8
	mz_note B3, 16
	mz_note A3, 24
	mz_note B3, 8
	mz_note A3, 16
	mz_note G3, 24
	mz_length 8
	mz_note G3
	mz_note A3
	mz_note B3
	mz_note C4
	mz_note D4
	mz_note E4
	mz_note F4
	mz_note G4
	mz_note A4
	mz_note B4
	mz_end

Seq051:
	mz_note G2, 16
	mz_note D2, 8
	mz_end

Seq052:
	mz_note F2, 16
	mz_note C2, 8
	mz_note F2, 16
	mz_note C2, 8
	mz_note FS2, 16
	mz_note C2, 8
	mz_note FS2, 8
	mz_note C2, 8
	mz_note D2, 8
	mz_end

Seq053:
	mz_note G2, 24
	mz_rest 24
	mz_note G2, 12
	mz_note A2, 4
	mz_note G2, 4
	mz_note F2, 4
	mz_note E2, 12
	mz_note F2, 4
	mz_note E2, 4
	mz_note D2, 4
	mz_end

Seq054:
	mz_arpon 4
	mz_note G2, 24
	mz_note G2, 24
	mz_end

Seq055:
	mz_arpon 1
	mz_note E3, 24
	mz_note E3, 24
	mz_note E3, 24
	mz_arpon 0
	mz_note G3, 24
	mz_end

Seq056:
	mz_arpon 0
	mz_note F3, 24
	mz_note F3, 24
	mz_arpon 24
	mz_note D3, 24
	mz_note D3, 16
	mz_end

Seq057:
	mz_arpon 0
	mz_note G3, 32
	mz_rest 72
	mz_end

Seq058:
	mz_env $50
	mz_duty $80
	mz_end

Seq059:
	mz_env $60
	mz_duty $80
	mz_end

Seq060:
	mz_manual
	mz_duty $80
	mz_env $57
	mz_vibon 7, 2, 3
	mz_note D3, 16
	mz_note D3, 8
	mz_note D3, 8
	mz_note D3, 8
	mz_note D3, 8
	mz_note B2, 48
	mz_end

Seq085:
	mz_arpon 22
	mz_note C3, 24
	mz_note C3, 24
	mz_arpon 23
	mz_note F3, 24
	mz_note F3, 24
	mz_arpon 20
	mz_note C3, 24
	mz_note C3, 16
	mz_arpon 21
	mz_note G2, 32
	mz_note G2, 8
	mz_note G2, 8
	mz_note G2, 8
	mz_end

Seq086:
	mz_note C2, 16
	mz_note G2, 8
	mz_note C3, 12
	mz_note G2, 4
	mz_note A2, 4
	mz_note G2, 4
	mz_note F2, 16
	mz_note G2, 8
	mz_note A2, 8
	mz_note G2, 8
	mz_note F2, 8
	mz_note E2, 16
	mz_note F2, 8
	mz_note G2, 8
	mz_note F2, 8
	mz_note D2, 8
	mz_note D2, 16
	mz_note C2, 8
	mz_note G1, 8
	mz_note A1, 8
	mz_note B1, 8
	mz_end

Seq088:
	mz_drum 3, 8
	mz_drum 3, 8
	mz_drum 3, 8
	mz_drum 3, 8
	mz_end

Tune03_Ch1:
	mz_seq 87
	mz_seq 62
	mz_end

Tune03_Ch2:
	mz_seq 87
	mz_seq 63
	mz_trans 4
	mz_seq 67
	mz_end

Tune03_Ch3:
	mz_seq 87
	mz_seq 64
	mz_end

Tune03_Ch4:
	mz_loop 16
	mz_seq 65
	mz_seq 66
	mz_end

Seq061:	; not used by any tune list
	mz_manual
	mz_rest 80
	mz_end

Seq062:
	mz_env $87
	mz_duty $80
	mz_manual
	mz_vibon 8, 2, 3
	mz_note C3, 16
	mz_note G3, 16
	mz_note C4, 16
	mz_note D4, 48
	mz_note C4, 16
	mz_note G3, 16
	mz_note AS2, 16
	mz_note G3, 16
	mz_note C4, 16
	mz_note GS2, 32
	mz_note G3, 16
	mz_note C4, 32
	mz_note G2, 16
	mz_note G3, 16
	mz_note C4, 16
	mz_env $40
	mz_glion -2, 8
	mz_note D4, 128
	mz_length 4
	mz_glioff
	mz_env $A3
	mz_effon 12, 1
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note FS3
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note AS2
	mz_note GS2
	mz_note FS2
	mz_note E2
	mz_note D2
	mz_note C2
	mz_note AS1
	mz_note GS1
	mz_note FS1
	mz_note E1
	mz_note D1
	mz_note C1
	mz_end

Seq063:
	mz_manual
	mz_rest 4
	mz_env $87
	mz_duty $80
	mz_vibon 9, 2, 3
	mz_note C3, 16
	mz_note G3, 16
	mz_note C4, 16
	mz_note D4, 48
	mz_note C4, 16
	mz_note G3, 16
	mz_note AS2, 16
	mz_note G3, 16
	mz_note C4, 16
	mz_note GS2, 32
	mz_note G3, 16
	mz_note C4, 32
	mz_note G2, 16
	mz_note G3, 16
	mz_note C4, 16
	mz_env $40
	mz_glion -2, 8
	mz_note D4, 128
	mz_length 4
	mz_duty $C0
	mz_glioff
	mz_env $A3
	mz_end

Seq067:
	mz_effon 12, 1
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note FS3
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note AS2
	mz_note GS2
	mz_note FS2
	mz_note E2
	mz_note D2
	mz_note C2
	mz_note AS1
	mz_note GS1
	mz_note FS1
	mz_note E1
	mz_note D1
	mz_note C1
	mz_end

Seq064:
	mz_manual
	mz_wave $DD,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$CC,$88
	mz_vibon 6, 2, 3
	mz_effon 12, 2
	mz_env $20
	mz_note C2, 16
	mz_env $40
	mz_note C2, 16
	mz_env $60
	mz_note C2, 96
	mz_env $20
	mz_note AS1, 16
	mz_env $40
	mz_note AS1, 16
	mz_env $60
	mz_note AS1, 16
	mz_env $20
	mz_note GS1, 16
	mz_env $40
	mz_note GS1, 16
	mz_env $60
	mz_note GS1, 48
	mz_env $20
	mz_note G1, 16
	mz_env $40
	mz_note G1, 16
	mz_env $60
	mz_note G1, 48
	mz_end

Seq065:
	mz_manual
	mz_rest 32
	mz_end

Seq066:
	mz_env $A6
	mz_note C2, 128
	mz_end

Tune04_Ch1:
	mz_seq 87
	mz_trans 0
	mz_seq 68
	mz_trans 3
	mz_seq 68
	mz_trans 0
	mz_seq 72
	mz_trans 3
	mz_seq 72
	mz_jump Tune04_Ch1

Tune04_Ch2:
	mz_seq 87
	mz_trans 4
	mz_seq 68
	mz_trans 7
	mz_seq 68
	mz_trans 0
	mz_seq 73
	mz_trans 3
	mz_seq 73
	mz_jump Tune04_Ch2

Tune04_Ch3:
	mz_seq 87
	mz_trans 0
	mz_seq 69
	mz_trans 3
	mz_seq 71
	mz_trans 0
	mz_seq 69
	mz_trans 3
	mz_seq 71
	mz_jump Tune04_Ch3

Tune04_Ch4:
	mz_seq 70
	mz_jump Tune04_Ch4

Seq068:
	mz_manual
	mz_arpon 15
	mz_env $54
	mz_duty $00
	mz_rest 12
	mz_note C3, 12
	mz_note C3, 12
	mz_rest 12
	mz_note C3, 12
	mz_note C3, 12
	mz_rest 12
	mz_note C3, 12
	mz_note C3, 12
	mz_rest 12
	mz_note C3, 12
	mz_note C3, 12
	mz_rest 12
	mz_note C3, 12
	mz_note C3, 12
	mz_arpon 16
	mz_rest 6
	mz_env $24
	mz_note C3, 12
	mz_env $44
	mz_note C3, 12
	mz_env $54
	mz_note C3, 6
	mz_end

Seq069:
	mz_wave $DD,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$CC,$88
	mz_vibon 6, 2, 3
	mz_effon 12, 2
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $60
	mz_note D2, 24
	mz_env $20
	mz_note A1, 6
	mz_env $40
	mz_note A1, 6
	mz_env $60
	mz_note A1, 24
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $60
	mz_note D2, 24
	mz_env $20
	mz_note A1, 6
	mz_env $40
	mz_note A1, 6
	mz_env $60
	mz_note A1, 24
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $60
	mz_note D2, 24
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $20
	mz_note A1, 6
	mz_env $40
	mz_note A1, 6
	mz_env $20
	mz_note C2, 6
	mz_env $40
	mz_note C2, 6
	mz_end

Seq070:
	mz_drum 3, 12
	mz_drum 3, 12
	mz_drum 3, 6
	mz_drum 3, 6
	mz_end

Seq071:
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $60
	mz_note D2, 24
	mz_env $20
	mz_note A1, 6
	mz_env $40
	mz_note A1, 6
	mz_env $60
	mz_note A1, 24
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $60
	mz_note D2, 24
	mz_env $20
	mz_note A1, 6
	mz_env $40
	mz_note A1, 6
	mz_env $60
	mz_note A1, 24
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note D2, 6
	mz_env $60
	mz_note D2, 24
	mz_env $20
	mz_note D2, 6
	mz_env $40
	mz_note C2, 6
	mz_env $20
	mz_note B1, 6
	mz_env $40
	mz_note A1, 6
	mz_env $20
	mz_note F1, 6
	mz_env $40
	mz_note G1, 6
	mz_end

Seq072:
	mz_vibon 3, 2, 3
	mz_env $37
	mz_note D4, 12
	mz_arpon 15
	mz_env $54
	mz_note C3, 12
	mz_note C3, 12
	mz_rest 12
	mz_arpon 15
	mz_env $54
	mz_note C3, 12
	mz_note C3, 12
	mz_vibon 3, 2, 3
	mz_env $37
	mz_note E4, 12
	mz_arpon 15
	mz_env $54
	mz_note C3, 12
	mz_note C3, 12
	mz_rest 12
	mz_arpon 15
	mz_env $54
	mz_note C3, 12
	mz_note C3, 12
	mz_vibon 3, 2, 3
	mz_env $37
	mz_note F4, 12
	mz_arpon 15
	mz_env $54
	mz_note C3, 12
	mz_note C3, 12
	mz_arpon 16
	mz_rest 6
	mz_env $24
	mz_note C3, 12
	mz_env $44
	mz_note C3, 12
	mz_env $54
	mz_note C3, 6
	mz_end

Seq073:
	mz_vibon 3, 2, 3
	mz_env $37
	mz_note F4, 12
	mz_arpon 15
	mz_env $54
	mz_note E3, 12
	mz_note E3, 12
	mz_rest 12
	mz_arpon 15
	mz_env $54
	mz_note E3, 12
	mz_note E3, 12
	mz_vibon 3, 2, 3
	mz_env $37
	mz_note G4, 12
	mz_arpon 15
	mz_env $54
	mz_note E3, 12
	mz_note E3, 12
	mz_rest 12
	mz_arpon 15
	mz_env $54
	mz_note E3, 12
	mz_note E3, 12
	mz_vibon 3, 2, 3
	mz_env $37
	mz_note A4, 12
	mz_arpon 15
	mz_env $54
	mz_note E3, 12
	mz_note E3, 12
	mz_arpon 16
	mz_rest 6
	mz_env $24
	mz_note E3, 12
	mz_env $44
	mz_note E3, 12
	mz_env $54
	mz_note E3, 6
	mz_end

Tune08_Ch1:
	mz_seq 87
	mz_seq 75
	mz_seq 0
	mz_jump Tune08_Ch1

Tune08_Ch2:
	mz_seq 87
	mz_seq 78
	mz_seq 0
	mz_jump Tune08_Ch2

Tune08_Ch3:
	mz_seq 87
	mz_loop 5
	mz_seq 76
	mz_seq 77
	mz_seq 0
	mz_jump Tune08_Ch3

Tune08_Ch4:
	mz_loop 5
	mz_seq 79
	mz_seq 80
	mz_seq 0
	mz_jump Tune08_Ch4

Tune05_Ch1:
	mz_seq 87
	mz_seq 81
	mz_jump Tune05_Ch1

Tune05_Ch2:
	mz_seq 87
	mz_trans 0
	mz_seq 84
	mz_jump Tune05_Ch2

Tune05_Ch3:
	mz_seq 87
	mz_loop 4
	mz_seq 82
	mz_loop 4
	mz_trans -3
	mz_seq 82
	mz_jump Tune05_Ch3

Tune05_Ch4:
	mz_seq 83
	mz_jump Tune05_Ch4

Seq074:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_rest 80
	mz_end

Seq075:
	mz_length 5
	mz_duty $40
	mz_effon 12, 1
	mz_env $50
	mz_note CS2
	mz_note D2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note E2
	mz_note F2
	mz_note G2
	mz_note F2
	mz_note G2
	mz_note A2
	mz_note G2
	mz_note A2
	mz_note B2
	mz_note A2
	mz_note B2
	mz_note CS3
	mz_note B2
	mz_note CS3
	mz_vibon 0, 2, 3
	mz_effoff
	mz_manual
	mz_note D3, 40
	mz_rest 30
	mz_length 5
	mz_viboff
	mz_note A2
	mz_note B2
	mz_note CS3
	mz_env $57
	mz_vibon 0, 2, 3
	mz_length 40
	mz_note E3
	mz_manual
	mz_end

Seq076:
	mz_wave $AA,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$CC,$88
	mz_vibon 3, 2, 3
	mz_effon 12, 2
	mz_env $20
	mz_note CS2, 10
	mz_env $40
	mz_note CS2, 10
	mz_end

Seq077:
	mz_env $20
	mz_note D2, 10
	mz_env $40
	mz_note D2, 30
	mz_rest 30
	mz_length 5
	mz_note A1
	mz_note B1
	mz_note CS2
	mz_length 20
	mz_note E2
	mz_manual
	mz_rest 20
	mz_end

Seq078:
	mz_length 5
	mz_duty $40
	mz_effon 12, 1
	mz_env $50
	mz_note E2
	mz_note F2
	mz_note G2
	mz_note F2
	mz_note G2
	mz_note A2
	mz_note G2
	mz_note A2
	mz_note B2
	mz_note A2
	mz_note B2
	mz_note CS2
	mz_note B2
	mz_note CS3
	mz_note D3
	mz_note CS3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note E3
	mz_vibon 0, 2, 3
	mz_effoff
	mz_manual
	mz_note F3, 40
	mz_rest 30
	mz_length 5
	mz_viboff
	mz_note CS3
	mz_note D3
	mz_note E3
	mz_env $57
	mz_vibon 0, 2, 3
	mz_length 40
	mz_note A3
	mz_manual
	mz_end

Seq079:
	mz_drum 3, 10
	mz_drum 3, 5
	mz_drum 3, 5
	mz_end

Seq080:
	mz_drum 3, 40
	mz_rest 30
	mz_drum 3, 5
	mz_drum 3, 5
	mz_drum 3, 5
	mz_drum 3, 20
	mz_rest 20
	mz_end

Seq081:
	mz_length 8
	mz_vibon 4, 2, 3
	mz_env $60
	mz_effon -12, 1
	mz_duty $00
	mz_note E3
	mz_note CS3
	mz_note E3
	mz_note CS3
	mz_duty $40
	mz_note E3
	mz_note CS3
	mz_note E3
	mz_note CS3
	mz_duty $00
	mz_note B2
	mz_note A2
	mz_note B2
	mz_note CS3
	mz_end

Seq082:
	mz_env $20
	mz_note A1, 8
	mz_env $40
	mz_note A1, 16
	mz_env $20
	mz_note E2, 8
	mz_env $40
	mz_note E2, 8
	mz_env $20
	mz_note E2, 5
	mz_env $40
	mz_note E2, 3
	mz_end

Seq083:
	mz_length 16
	mz_drum 3
	mz_drum 3
	mz_end

Seq084:
	mz_arpon 17
	mz_duty $00
	mz_env $47
	mz_note A3, 16
	mz_env $36
	mz_note A3, 16
	mz_note A3, 16
	mz_env $47
	mz_note A3, 16
	mz_env $36
	mz_note A3, 16
	mz_note A3, 8
	mz_note A3, 8
	mz_arpon 18
	mz_env $47
	mz_note E3, 16
	mz_env $36
	mz_note E3, 16
	mz_note E3, 16
	mz_env $47
	mz_note E3, 16
	mz_env $36
	mz_note E3, 16
	mz_note E3, 8
	mz_note E3, 8
	mz_arpon 17
	mz_env $47
	mz_note A3, 16
	mz_env $36
	mz_note A3, 16
	mz_note A3, 16
	mz_env $47
	mz_note A3, 16
	mz_env $36
	mz_note A3, 16
	mz_note A3, 8
	mz_note A3, 8
	mz_arpon 19
	mz_env $47
	mz_note B3, 16
	mz_env $36
	mz_note B3, 16
	mz_note B3, 16
	mz_env $47
	mz_note B3, 16
	mz_env $36
	mz_note B3, 16
	mz_note B3, 8
	mz_note B3, 8
	mz_end

Tune06_Ch1:
	mz_seq 87
	mz_loop 8
	mz_seq 90
	mz_seq 97
	mz_loop 8
	mz_seq 90
	mz_seq 97
	mz_seq 97
	mz_jump Tune06_Ch1

Tune06_Ch2:
	mz_seq 87
	mz_seq 91
	mz_loop 3
	mz_seq 92
	mz_seq 96
	mz_seq 94
	mz_seq 95
	mz_seq 94
	mz_seq 95
	mz_seq 99
	mz_seq 91
	mz_loop 3
	mz_seq 92
	mz_seq 96
	mz_seq 94
	mz_seq 95
	mz_seq 94
	mz_seq 95
	mz_seq 99
	mz_seq 99
	mz_jump Tune06_Ch2

Tune06_Ch3:
	mz_seq 87
	mz_seq 89
	mz_seq 93
	mz_seq 89
	mz_seq 93
	mz_seq 89
	mz_seq 93
	mz_seq 89
	mz_seq 93
	mz_seq 98
	mz_seq 89
	mz_seq 93
	mz_seq 89
	mz_seq 93
	mz_seq 89
	mz_seq 93
	mz_seq 89
	mz_seq 93
	mz_seq 98
	mz_seq 98
	mz_jump Tune06_Ch3

Tune06_Ch4:
	mz_seq 0
	mz_jump Tune06_Ch4

Seq089:
	mz_wave $AA,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$88,$44,$22
	mz_vibon 5, 2, 3
	mz_effon 12, 1
	mz_manual
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 24
	mz_env $20
	mz_note AS2, 12
	mz_env $40
	mz_note AS2, 24
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_env $20
	mz_note AS2, 12
	mz_env $40
	mz_note AS2, 12
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_env $20
	mz_note AS2, 12
	mz_env $40
	mz_note AS2, 12
	mz_end

Seq090:
	mz_env $45
	mz_effon -12, 1
	mz_vibon 6, 2, 3
	mz_length 12
	mz_duty $80
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note FS3
	mz_note E3
	mz_note FS3
	mz_note GS3
	mz_note AS3
	mz_note C4
	mz_note D4
	mz_end

Seq091:
	mz_manual
	mz_rest 18
	mz_end

Seq092:
	mz_env $45
	mz_vibon 6, 2, 3
	mz_effon -12, 1
	mz_length 12
	mz_duty $80
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note FS3
	mz_note E3
	mz_note FS3
	mz_note GS3
	mz_note AS3
	mz_note C4
	mz_note D4
	mz_end

Seq093:
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 24
	mz_env $20
	mz_note FS2, 12
	mz_env $40
	mz_note FS2, 24
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note FS2, 12
	mz_env $40
	mz_note FS2, 12
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note FS2, 12
	mz_env $40
	mz_note FS2, 12
	mz_end

Seq094:
	mz_env $46
	mz_duty $00
	mz_length 24
	mz_arpon 29
	mz_note GS3
	mz_note GS3
	mz_note GS3
	mz_note GS3
	mz_note GS3
	mz_note GS3
	mz_manual
	mz_env $53
	mz_duty $40
	mz_note GS3, 12
	mz_note GS3, 12
	mz_end

Seq095:
	mz_arpon 30
	mz_length 24
	mz_env $46
	mz_note FS3
	mz_note FS3
	mz_note FS3
	mz_note FS3
	mz_note FS3
	mz_note FS3
	mz_manual
	mz_env $53
	mz_duty $40
	mz_note FS3, 12
	mz_note FS3, 12
	mz_end

Seq096:
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note FS3
	mz_note E3
	mz_note FS3
	mz_note GS3
	mz_note AS3
	mz_manual
	mz_note C4, 6
	mz_end

Seq097:
	mz_duty $80
	mz_env $56
	mz_effon -12, 1
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note B3
	mz_note G3
	mz_note E3
	mz_note C3
	mz_note E3
	mz_note G3
	mz_note B3
	mz_note C4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note A3
	mz_note E3
	mz_note C3
	mz_note A2
	mz_note C3
	mz_note E3
	mz_note A3
	mz_note C4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note C3
	mz_note A2
	mz_note C3
	mz_note F3
	mz_note A3
	mz_note C4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note D3
	mz_note A2
	mz_note D3
	mz_note F3
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_note E4
	mz_end

Seq098:
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 24
	mz_env $20
	mz_note G2, 12
	mz_env $40
	mz_note G2, 24
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note G2, 12
	mz_env $40
	mz_note G2, 12
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note G2, 12
	mz_env $40
	mz_note G2, 12
	mz_env $20
	mz_note A2, 12
	mz_env $40
	mz_note A2, 24
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 24
	mz_env $20
	mz_note A2, 12
	mz_env $40
	mz_note A2, 12
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_env $20
	mz_note A2, 12
	mz_env $40
	mz_note A2, 12
	mz_env $20
	mz_note E2, 12
	mz_env $40
	mz_note E2, 12
	mz_env $20
	mz_note F2, 12
	mz_env $40
	mz_note F2, 24
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 24
	mz_env $20
	mz_note F2, 12
	mz_env $40
	mz_note F2, 12
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note F2, 12
	mz_env $40
	mz_note F2, 12
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note D2, 12
	mz_env $40
	mz_note D2, 24
	mz_env $20
	mz_note A1, 12
	mz_env $40
	mz_note A1, 24
	mz_env $20
	mz_note D2, 12
	mz_env $40
	mz_note D2, 12
	mz_env $20
	mz_note A1, 12
	mz_env $40
	mz_note A1, 12
	mz_env $20
	mz_note D2, 12
	mz_env $40
	mz_note D2, 12
	mz_env $20
	mz_note A1, 12
	mz_env $40
	mz_note A1, 12
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 24
	mz_env $20
	mz_note G2, 12
	mz_env $40
	mz_note G2, 24
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note G2, 12
	mz_env $40
	mz_note G2, 12
	mz_env $20
	mz_note C2, 12
	mz_env $40
	mz_note C2, 12
	mz_env $20
	mz_note G2, 12
	mz_env $40
	mz_note G2, 12
	mz_end

Seq099:
	mz_length 24
	mz_duty $00
	mz_env $55
	mz_arpon 4
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_manual
	mz_env $52
	mz_duty $40
	mz_note C4, 12
	mz_note C4, 12
	mz_length 24
	mz_env $55
	mz_arpon 1
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_manual
	mz_env $52
	mz_duty $40
	mz_note A4, 12
	mz_note A4, 12
	mz_length 24
	mz_env $55
	mz_arpon 2
	mz_note F3
	mz_note F3
	mz_note F3
	mz_note F3
	mz_note F3
	mz_note F3
	mz_manual
	mz_env $52
	mz_duty $40
	mz_note F4, 12
	mz_note F4, 12
	mz_length 24
	mz_env $55
	mz_arpon 5
	mz_note D3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_manual
	mz_env $52
	mz_duty $40
	mz_note D4, 12
	mz_note D4, 12
	mz_length 24
	mz_env $55
	mz_arpon 4
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_end

Seq100:
	mz_seq 87
	mz_seq 107
	mz_seq 111
	mz_seq 114
	mz_trans 12
	mz_seq 107
	mz_trans 7
	mz_seq 111
	mz_trans 2
	mz_seq 114
	mz_seq 107
	mz_jump Seq100

Tune07_Ch1:
	mz_seq 87
	mz_seq 108
	mz_seq 112
	mz_trans 4
	mz_seq 114
	mz_trans 12
	mz_seq 108
	mz_trans 7
	mz_seq 112
	mz_trans 6
	mz_seq 114
	mz_seq 108
	mz_jump Tune07_Ch1

Tune07_Ch3:
	mz_seq 87
	mz_loop 4
	mz_seq 109
	mz_loop 3
	mz_seq 113
	mz_loop 2
	mz_seq 109
	mz_loop 2
	mz_trans 7
	mz_seq 109
	mz_loop 3
	mz_trans 2
	mz_seq 113
	mz_seq 109
	mz_seq 109
	mz_jump Tune07_Ch3

Tune07_Ch4:
	mz_seq 110
	mz_jump Tune07_Ch4

Seq106:	; not used by any tune list
	mz_manual
	mz_rest 48
	mz_end

Seq107:
	mz_duty $80
	mz_env $75
	mz_vibon 8, 2, 3
	mz_length 16
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_note F3
	mz_env $82
	mz_note G3
	mz_env $44
	mz_note G3
	mz_env $27
	mz_note G3
	mz_env $82
	mz_note D3
	mz_env $44
	mz_note D3
	mz_env $27
	mz_note D3
	mz_env $82
	mz_note D3
	mz_env $44
	mz_note D3
	mz_env $27
	mz_note D3
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_note F3
	mz_env $82
	mz_note G3
	mz_env $44
	mz_note G3
	mz_env $27
	mz_note G3
	mz_env $82
	mz_note CS3
	mz_env $44
	mz_note CS3
	mz_env $27
	mz_note CS3
	mz_env $82
	mz_note D3
	mz_env $44
	mz_note D3
	mz_env $27
	mz_note D3
	mz_end

Seq108:
	mz_duty $80
	mz_env $75
	mz_manual
	mz_rest 8
	mz_length 16
	mz_vibon 8, 2, 3
	mz_env $82
	mz_note A3
	mz_env $44
	mz_note A3
	mz_env $27
	mz_note A3
	mz_env $82
	mz_note B3
	mz_env $44
	mz_note B3
	mz_env $27
	mz_note B3
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_note F3
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_note F3
	mz_env $82
	mz_note A3
	mz_env $44
	mz_note A3
	mz_env $27
	mz_note A3
	mz_env $82
	mz_note B3
	mz_env $44
	mz_note B3
	mz_env $27
	mz_note B3
	mz_env $82
	mz_note E3
	mz_env $44
	mz_note E3
	mz_env $27
	mz_note E3
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_manual
	mz_note F3, 8
	mz_end

Seq109:
	mz_wave $BB,$12,$34,$56,$76,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$CC,$88
	mz_vibon 1, 2, 3
	mz_effon 12, 1
	mz_env $20
	mz_note D2, 8
	mz_env $40
	mz_note D2, 8
	mz_env $20
	mz_note CS2, 4
	mz_env $40
	mz_note CS2, 4
	mz_env $20
	mz_note D2, 4
	mz_env $40
	mz_note D2, 4
	mz_env $20
	mz_note F2, 8
	mz_env $40
	mz_note F2, 8
	mz_env $20
	mz_note D2, 8
	mz_env $40
	mz_note D2, 8
	mz_env $20
	mz_note CS2, 4
	mz_env $40
	mz_note CS2, 4
	mz_env $20
	mz_note D2, 4
	mz_env $40
	mz_note D2, 4
	mz_env $20
	mz_note A1, 8
	mz_env $40
	mz_note A1, 8
	mz_env $20
	mz_note D2, 8
	mz_env $40
	mz_note D2, 8
	mz_env $20
	mz_note CS2, 4
	mz_env $40
	mz_note CS2, 4
	mz_env $20
	mz_note D2, 4
	mz_env $40
	mz_note D2, 4
	mz_env $20
	mz_note F2, 8
	mz_env $40
	mz_note F2, 8
	mz_env $20
	mz_note D2, 8
	mz_env $40
	mz_note D2, 8
	mz_env $20
	mz_note CS2, 4
	mz_env $40
	mz_note CS2, 4
	mz_env $20
	mz_note D2, 4
	mz_env $40
	mz_note D2, 4
	mz_env $20
	mz_note F2, 4
	mz_note E2, 4
	mz_note D2, 4
	mz_note CS2, 4
	mz_end

Seq110:
	mz_drum 3, 8
	mz_drum 2, 8
	mz_end

Seq111:
	mz_duty $00
	mz_effoff
	mz_env $75
	mz_length 16
	mz_arpon 26
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_note F3
	mz_env $82
	mz_note G3
	mz_env $44
	mz_note G3
	mz_env $27
	mz_note G3
	mz_arpon 27
	mz_env $82
	mz_note D3
	mz_env $44
	mz_note D3
	mz_env $27
	mz_note D3
	mz_env $82
	mz_note D3
	mz_env $44
	mz_note D3
	mz_env $27
	mz_note D3
	mz_arpon 26
	mz_env $82
	mz_note F3
	mz_env $44
	mz_note F3
	mz_env $27
	mz_note F3
	mz_env $82
	mz_note G3
	mz_env $44
	mz_note G3
	mz_env $27
	mz_note G3
	mz_arpon 27
	mz_env $82
	mz_note CS3
	mz_env $44
	mz_note CS3
	mz_env $27
	mz_note CS3
	mz_env $82
	mz_note D3
	mz_env $44
	mz_note D3
	mz_env $27
	mz_note D3
	mz_end

Seq112:
	mz_env $30
	mz_vibon 12, 18, 2
	mz_manual
	mz_duty $80
	mz_note A3, 16
	mz_glion -5, 2
	mz_note D4, 8
	mz_glioff
	mz_note A3, 8
	mz_glion -5, 2
	mz_note D4, 8
	mz_glioff
	mz_note E4, 8
	mz_note F4, 16
	mz_note E4, 16
	mz_note CS4, 16
	mz_note D4, 16
	mz_note E4, 3
	mz_note F4, 13
	mz_note CS4, 16
	mz_note D4, 48
	mz_note A3, 16
	mz_glion -5, 2
	mz_note D4, 8
	mz_glioff
	mz_note A3, 8
	mz_glion -5, 2
	mz_note D4, 8
	mz_glioff
	mz_note E4, 8
	mz_note F4, 16
	mz_note E4, 16
	mz_note D4, 16
	mz_note E4, 32
	mz_env $17
	mz_length 4
	mz_note F4
	mz_note FS4
	mz_note G4
	mz_note GS4
	mz_manual
	mz_env $30
	mz_note A4, 32
	mz_env $37
	mz_length 4
	mz_effon 12, 1
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_effoff
	mz_end

Seq113:
	mz_env $20
	mz_note F2, 8
	mz_env $40
	mz_note F2, 8
	mz_env $20
	mz_note D2, 8
	mz_env $40
	mz_note D2, 8
	mz_env $20
	mz_note A1, 4
	mz_env $40
	mz_note A1, 4
	mz_env $20
	mz_note C2, 4
	mz_env $40
	mz_note C2, 4
	mz_env $20
	mz_note D2, 8
	mz_env $40
	mz_note D2, 8
	mz_env $20
	mz_note C2, 8
	mz_env $40
	mz_note C2, 8
	mz_env $20
	mz_note A1, 4
	mz_env $40
	mz_note A1, 4
	mz_env $20
	mz_note C2, 4
	mz_env $40
	mz_note C2, 4
	mz_end

Seq114:
	mz_manual
	mz_arpon 15
	mz_duty $00
	mz_env $82
	mz_note C3, 16
	mz_env $43
	mz_note C3, 16
	mz_env $26
	mz_note C3, 16
	mz_env $82
	mz_note C3, 16
	mz_env $43
	mz_note C3, 16
	mz_env $26
	mz_note C3, 16
	mz_env $82
	mz_note C3, 16
	mz_env $43
	mz_note C3, 16
	mz_env $26
	mz_note C3, 16
	mz_env $82
	mz_note C3, 16
	mz_env $43
	mz_note C3, 16
	mz_env $26
	mz_note C3, 16
	mz_env $82
	mz_note C3, 16
	mz_env $43
	mz_note C3, 16
	mz_env $26
	mz_note C3, 16
	mz_env $82
	mz_note C3, 16
	mz_env $43
	mz_note C3, 16
	mz_env $26
	mz_note C3, 16
	mz_end

Seq115:	; table entry points past the sound data (no sequence here)
