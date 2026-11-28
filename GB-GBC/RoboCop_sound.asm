; RoboCop (U) (V1.1) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 3, $6600-$7FDB. Generated disassembly; rebuilds byte-identical.
; See RoboCop_SoundDriver.md for the documentation.

		INCLUDE	"ocean_v1.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"RoboCop_ram.inc"

SECTION "RoboCopSound",ROMX[$6600],BANK[3]

; ---------------------------------------------------------------------------
; Stop all SFX and music, then switch the sound hardware off (NR30, NR50, NR51, NR52 = 0).
; ---------------------------------------------------------------------------
KillAllSound::
	call KillTune+18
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
	jp InitMzChannel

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
	jr nz,MzRefresh.l6728
	ld hl,wMzChannel1+MZ_VOLUME
.l6728:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l672F
	ldh [rNR12],a
.l672F:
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
	jr nz,MzRefresh.l6744
	ld hl,wMzChannel2+MZ_VOLUME
.l6744:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l674B
	ldh [rNR22],a
.l674B:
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
	jr nz,MzRefresh.l6760
	ld hl,wMzChannel3+MZ_VOLUME
.l6760:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l6767
	ldh [rNR32],a
.l6767:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l677B
	ld hl,wMzChannel4+MZ_VOLUME
.l677B:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l6782
	ldh [rNR42],a
.l6782:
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
	jr nz,MzCmdEnd.l6812
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l6812:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l681C
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l681C:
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
.l6A04:
	sra d
	rra
	srl c
	jr nc,MzNote.l6A04
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l6A18
.l6A13:
	add hl,hl
	srl e
	jr nc,MzNote.l6A13
.l6A18:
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
.l6A4B:
	sra d
	rra
	srl c
	jr nc,MzNote.l6A4B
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
	jr nz,MzEventLength.l6A6E
	ld a,[de]
	inc de
.l6A6E:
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
.l6AEB:
	sra d
	rra
	srl c
	jr nc,MzFrame.l6AEB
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
	jr nz,MzFrame.l6B2E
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
.l6B2E:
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
	jr nz,MzFrame.l6B49
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l6B49:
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
	drum_vol $72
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

Drum03:
	drum_vol $52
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
	drum_vol $F1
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
	drum_vol $F5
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
	drum_vol $C2
	drum_step $00,$11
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
	drum_vol $F1
	drum_step $00,$49
	drum_step $00,$59
	drum_step $00,$69
	drum_step $00,$79
	drum_step $00,$89
	drum_step $00,$89
	drum_end

Drum08:
	drum_vol $A1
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

Drum09:
	drum_vol $A2
	drum_step $00,$59
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$50
	drum_step $00,$50
	drum_step $00,$51
	drum_step $00,$41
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
	drum_vol $72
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

Drum11:
	drum_vol $71
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$20
	drum_step $00,$10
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
	drum_vol $72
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

Arp00:
	db 0, 3, 7
	arp_end

Arp01:
	db 0, 5, 7, 12
	arp_end

Arp02:
	db 0, 4, 7, 12
	arp_end

Arp03:
	db 12, 0
	arp_end

Arp04:
	db 0, 3, 7, 12
	arp_end

Arp05:
	db 0, 5, 7, 12
	arp_end

Arp06:
	db 0, 4, 7, 12
	arp_end

Arp07:
	db 0, 2, 5, 12
	arp_end

Arp08:
	db 0, 5, 8, 12
	arp_end

Arp09:
	db 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1
	db 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	arp_end

Arp10:
	db 0, 5, 7, 12
	arp_end

Arp11:
	db 0, 0, 0, 5, 5, 5, 7, 7, 7
	arp_end

Arp12:
	db 0, 0, 12, 12, -5, -5, 7, 7
	arp_end

Arp13:
	db 0, 0, 12, 12, -4, -4, 8, 8
	arp_end

Arp14:
	db 0, 0, 12, 12, -2, -2, 10, 10
	arp_end

Arp15:
	db 0, 0, 12, 12, -7, -7, 5, 5
	arp_end

Arp16:
	db 24, 12, 19, 7, 16, 4
	arp_end

Arp17:
	db 28, 16, 24, 12, 19, 7
	arp_end

Arp18:
	db 19, 7, 16, 4, 12, 0
	arp_end

Arp19:
	db 24, 12, 19, 7, 15, 3
	arp_end

Arp20:
	db 24, 12, 20, 8, 16, 4
	arp_end

Arp21:
	db 19, 7, 16, 4, 12, 0
	arp_end

TblFxList:
	dw Fx00_Ch1, 0, 0, 0	; sfx 0
	dw 0, 0, Fx01_Ch3, 0	; sfx 1
	dw 0, Fx02_Ch2, 0, 0	; sfx 2
	dw 0, 0, 0, Fx03_Ch4	; sfx 3
	dw Fx04_Ch1, 0, 0, 0	; sfx 4
	dw Fx05_Ch1, 0, 0, Fx05_Ch4	; sfx 5
	dw 0, 0, 0, Fx06_Ch4	; sfx 6
	dw Fx07_Ch1, 0, 0, 0	; sfx 7
	dw 0, 0, 0, Fx08_Ch4	; sfx 8
	dw 0, 0, 0, Fx09_Ch4	; sfx 9
	dw Fx10_Ch1, 0, 0, 0	; sfx 10
	dw Fx11_Ch1, 0, 0, Fx11_Ch4	; sfx 11
	dw Fx12_Ch1, 0, 0, 0	; sfx 12
	dw Fx13_Ch1, 0, 0, 0	; sfx 13
	dw Fx14_Ch1, 0, 0, 0	; sfx 14
	dw Fx15_Ch1, Fx15_Ch2, Fx15_Ch3, 0	; sfx 15
	dw 0, 0, Fx16_Ch3, 0	; sfx 16

Fx07_Ch1:
	mz_env $F2
	mz_duty $40
	mz_sweep $00, $31, $0F, C6, 15
	mz_end

Fx06_Ch4:
	mz_drum 4, 13
	mz_end

Fx10_Ch1:
	mz_env $F1
	mz_duty $80
	mz_sweep $00, $E0, $08, G3, 8
	mz_end

Fx11_Ch4:
	mz_drum 5, 32
	mz_end

Fx11_Ch1:
	mz_env $F2
	mz_duty $80
	mz_sweep $00, $08, $10, C2, 16
	mz_end

Fx12_Ch1:
	mz_env $4A
	mz_duty $80
	mz_note C7, 1
	mz_note C6, 1
	mz_note C5, 1
	mz_note C4, 1
	mz_sweep $00, $02, $14, C5, 20
	mz_end

Fx01_Ch3:
	mz_env $20
	mz_vibon 0, 6, 1
	mz_tmpwave $F1,$F1,$F1,$F1,$F1,$F1,$F1,$F1,$FF,$11,$FF,$11,$FF,$11,$FF,$11
	mz_note C5, 2
	mz_rest 1
	mz_note C5, 3
	mz_rest 2
	mz_note C5, 4
	mz_rest 3
	mz_note C5, 6
	mz_oldwave
	mz_rest 6
	mz_end

Fx14_Ch1:
	mz_env $F1
	mz_duty $80
	mz_note C4, 4
	mz_rest 1
	mz_end

Fx13_Ch1:
	mz_env $F2
	mz_duty $C0
	mz_arpon 11
	mz_note FS5, 23
	mz_end

Fx04_Ch1:
	mz_env $F1
	mz_duty $80
	mz_note C4, 1
	mz_note G3, 1
	mz_note C3, 1
	mz_note G2, 1
	mz_sweep $00, $A0, $04, A4, 4
	mz_end

Fx08_Ch4:
	mz_drum 7, 8
	mz_end

Fx15_Ch1:
	mz_env $F0
	mz_duty $C0
	mz_sweep $00, $09, $38, FS1, 56
	mz_sweep $FF, $F7, $38, C1, 56
	mz_end

Fx15_Ch2:
	mz_env $F0
	mz_duty $80
	mz_sweep $00, $0A, $38, FS1, 56
	mz_sweep $FF, $F6, $38, C1, 56
	mz_end

Fx15_Ch3:
	mz_env $20
	mz_wave $1F,$1F,$1F,$32,$45,$1E,$6D,$DA,$D1,$E0,$FF,$BA,$DD,$EA,$D1,$40
	mz_sweep $00, $08, $38, FS1, 56
	mz_sweep $FF, $F8, $38, C1, 56
	mz_end

Fx05_Ch4:
	mz_drum 15, 6
	mz_end

Fx05_Ch1:
	mz_env $F7
	mz_duty $80
	mz_sweep $00, $08, $07, C1, 7
	mz_end

Fx02_Ch2:
	mz_env $90
	mz_duty $00
	mz_vibon 0, 11, 8
	mz_note B4, 8
	mz_end

Fx03_Ch4:
	mz_drum 12, 13
	mz_end

Fx00_Ch1:
	mz_env $F0
	mz_duty $C0
.j7165:
	mz_note C2, 1
	mz_rest 1
	mz_jump Fx00_Ch1.j7165

Fx16_Ch3:
	mz_env $92
	mz_tmpwave $13,$F7,$9B,$DF,$EB,$F7,$53,$10,$13,$57,$8B,$9F,$AB,$D7,$E3,$F0
	mz_env $20
	mz_manual
	mz_vibon 0, 8, 3
	mz_note C8, 10
	mz_oldwave
	mz_rest 3
	mz_end

Fx09_Ch4:
	mz_drum 14, 20
	mz_end

TblMzTune:
	dw Tune00_Ch1, Tune00_Ch2, Tune00_Ch3, Tune00_Ch4	; tune 0
	dw Tune01_Ch1, Tune01_Ch2, Tune01_Ch3, Tune01_Ch4	; tune 1
	dw Tune02_Ch1, Tune02_Ch2, Tune02_Ch3, Tune02_Ch4	; tune 2
	dw Tune03_Ch1, Tune03_Ch2, Tune03_Ch3, Tune03_Ch4	; tune 3
	dw Tune04_Ch1, Tune04_Ch2, Tune04_Ch3, Tune04_Ch4	; tune 4
	dw Seq042, Tune05_Ch2, Tune05_Ch3, Tune05_Ch4	; tune 5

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
	dw Seq009	; 10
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
	dw Seq042	; 43
	dw Seq042	; 44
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
	dw Seq055	; 56

Seq012:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_end

Tune00_Ch4:
	mz_loop 8
	mz_seq 3
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_seq 4
	mz_seq 4
	mz_seq 5
	mz_loop 14
	mz_seq 3
	mz_jump Tune00_Ch4

Tune00_Ch1:
	mz_seq 12
	mz_loop 4
	mz_seq 1
	mz_loop 4
	mz_seq 0
	mz_seq 1
	mz_seq 1
	mz_seq 1
	mz_seq 7
	mz_trans 5
	mz_seq 7
	mz_seq 7
	mz_trans 5
	mz_seq 7
	mz_seq 9
	mz_trans 5
	mz_seq 11
	mz_trans 5
	mz_seq 11
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_jump Tune00_Ch1

Tune00_Ch2:
	mz_loop 4
	mz_seq 2
	mz_loop 8
	mz_seq 0
	mz_loop 2
	mz_trans -12
	mz_seq 6
	mz_loop 8
	mz_seq 8
	mz_seq 10
	mz_seq 11
	mz_seq 11
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_seq 0
	mz_jump Tune00_Ch2

Tune00_Ch3:
	mz_loop 8
	mz_trans 0
	mz_seq 13
	mz_loop 22
	mz_seq 14
	mz_jump Tune00_Ch3

Seq000:
	mz_rest 112
	mz_end

Seq001:
	mz_viboff
	mz_arpoff
	mz_effoff
	mz_glioff
	mz_vibon 4, 2, 2
	mz_effon 12, 1
	mz_env $C1
	mz_duty $80
	mz_note FS1, 14
	mz_note FS1, 14
	mz_note A1, 14
	mz_note A1, 7
	mz_note A1, 7
	mz_note B1, 14
	mz_note E1, 28
	mz_note FS1, 28
	mz_note FS1, 14
	mz_note A1, 14
	mz_note A1, 7
	mz_note A1, 7
	mz_note B1, 14
	mz_note B1, 14
	mz_note E1, 14
	mz_note FS1, 14
	mz_note E1, 28
	mz_note FS1, 14
	mz_note FS1, 14
	mz_note A1, 14
	mz_note B1, 28
	mz_note E1, 14
	mz_arpon 1
	mz_duty $00
	mz_poke rNR51, $EF
	mz_env $A1
	mz_note FS3, 14
	mz_poke rNR51, $FF
	mz_env $91
	mz_note FS3, 14
	mz_poke rNR51, $FE
	mz_env $81
	mz_note FS3, 14
	mz_duty $80
	mz_poke rNR51, $FF
	mz_env $C2
	mz_vibon 4, 2, 2
	mz_effon 12, 1
	mz_note E1, 14
	mz_note CS1, 28
	mz_note E1, 28
	mz_env $D1
	mz_end

Seq002:
	mz_viboff
	mz_arpoff
	mz_effoff
	mz_glioff
	mz_arpon 1
	mz_env $77
	mz_duty $00
	mz_note FS3, 98
	mz_note FS3, 14
	mz_arpon 2
	mz_note A3, 98
	mz_note A3, 14
	mz_arpon 1
	mz_note B3, 98
	mz_note B3, 14
	mz_arpon 2
	mz_note A3, 98
	mz_note A3, 14
	mz_end

Seq003:
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 3, 14
	mz_drum 2, 7
	mz_drum 3, 14
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 3, 14
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_end

Seq004:
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 1, 14
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 1, 14
	mz_drum 2, 7
	mz_drum 2, 7
	mz_end

Seq005:
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 3, 14
	mz_drum 1, 14
	mz_drum 2, 7
	mz_drum 1, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 1, 14
	mz_drum 2, 7
	mz_drum 1, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 1, 14
	mz_drum 3, 14
	mz_drum 0, 7
	mz_drum 2, 7
	mz_poke rNR51, $7F
	mz_drum 1, 7
	mz_poke rNR51, $FF
	mz_drum 1, 14
	mz_poke rNR51, $F7
	mz_drum 1, 7
	mz_poke rNR51, $FF
	mz_drum 1, 7
	mz_poke rNR51, $7F
	mz_drum 1, 7
	mz_poke rNR51, $FF
	mz_end

Seq006:
	mz_env $B1
	mz_arpoff
	mz_effon -12, 2
	mz_note B5, 14
	mz_note A5, 14
	mz_note B5, 14
	mz_note A5, 7
	mz_note CS6, 14
	mz_note CS6, 7
	mz_note A5, 14
	mz_note FS5, 28
	mz_note B5, 14
	mz_note A5, 14
	mz_note B5, 14
	mz_note A5, 7
	mz_note CS6, 63
	mz_note B5, 14
	mz_note A5, 14
	mz_note B5, 14
	mz_note A5, 7
	mz_note CS6, 14
	mz_note CS6, 7
	mz_note A5, 14
	mz_note FS5, 28
	mz_note B5, 14
	mz_note B5, 14
	mz_note A5, 14
	mz_note GS5, 7
	mz_note FS5, 63
	mz_effoff
	mz_end

Seq007:
	mz_env $A2
	mz_note GS1, 42
	mz_note GS1, 28
	mz_note FS1, 14
	mz_note FS1, 14
	mz_note FS1, 14
	mz_note GS1, 42
	mz_note GS1, 28
	mz_note FS1, 14
	mz_note FS1, 14
	mz_note FS1, 14
	mz_env $F1
	mz_end

Seq008:
	mz_length 7
	mz_env $91
	mz_arpon 4
	mz_note CS4
	mz_note CS4
	mz_arpon 5
	mz_note CS4
	mz_note CS4
	mz_arpon 4
	mz_note CS5
	mz_note CS5
	mz_arpon 5
	mz_note CS5
	mz_note CS5
	mz_rest
	mz_rest
	mz_note CS4
	mz_rest
	mz_arpon 4
	mz_note CS4
	mz_note CS4
	mz_arpon 5
	mz_note CS4
	mz_rest
	mz_manual
	mz_end

Seq009:
	mz_end

Seq011:
	mz_env $30
	mz_vibon 18, 2, 3
	mz_note FS3, 112
	mz_note A3, 98
	mz_note B3, 7
	mz_note A3, 7
	mz_glion -2, 16
	mz_note B3, 112
	mz_glioff
	mz_note E3, 84
	mz_note CS3, 14
	mz_note E3, 14
	mz_end

Seq013:
	mz_env $60
	mz_viboff
	mz_arpoff
	mz_effon 12, 1
	mz_wave $FF,$00,$88,$00,$FF,$00,$88,$00,$FF,$00,$88,$00,$FF,$00,$88,$00
	mz_length 7
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note CS2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note CS2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note B1
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note B1
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note CS2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note CS2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note B1
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note A1
	mz_poke rNR51, $FB
	mz_note B1
	mz_poke rNR51, $FF
	mz_note CS2
	mz_poke rNR51, $BF
	mz_note D2
	mz_poke rNR51, $FF
	mz_end

Seq014:
	mz_wave $F0,$F0,$F0,$F0,$F0,$F0,$F0,$F0,$FF,$00,$FF,$00,$FF,$00,$FF,$00
	mz_length 7
	mz_poke rNR51, $FB
	mz_note CS3
	mz_poke rNR51, $FF
	mz_note CS2
	mz_poke rNR51, $BF
	mz_note CS3
	mz_poke rNR51, $FF
	mz_note CS4
	mz_poke rNR51, $FB
	mz_note CS4
	mz_poke rNR51, $FF
	mz_note CS4
	mz_poke rNR51, $BF
	mz_note CS3
	mz_poke rNR51, $FF
	mz_note CS4
	mz_rest
	mz_poke rNR51, $FB
	mz_note CS3
	mz_poke rNR51, $FF
	mz_note CS3
	mz_rest
	mz_poke rNR51, $BF
	mz_note CS3
	mz_poke rNR51, $FF
	mz_note CS3
	mz_poke rNR51, $FB
	mz_note CS3
	mz_rest
	mz_poke rNR51, $FF
	mz_end

Seq015:	; not used by any tune list
	mz_manual
	mz_note FS4, 112
	mz_note A4, 98
	mz_note B4, 7
	mz_note A4, 7
	mz_note B4, 112
	mz_note E4, 84
	mz_note CS4, 14
	mz_note E4, 14
	mz_end

Tune01_Ch1:
	mz_seq 12
	mz_loop 16
	mz_seq 17
	mz_loop 4
	mz_seq 25
	mz_loop 8
	mz_seq 27
	mz_jump Tune01_Ch1

Tune01_Ch3:
	mz_seq 12
	mz_seq 19
	mz_seq 19
	mz_loop 4
	mz_seq 21
	mz_trans -12
	mz_loop 2
	mz_seq 22
	mz_trans -12
	mz_loop 2
	mz_seq 23
	mz_seq 19
	mz_seq 19
	mz_seq 26
	mz_seq 26
	mz_jump Tune01_Ch3

Tune01_Ch2:
	mz_seq 18
	mz_seq 18
	mz_trans -24
	mz_loop 5
	mz_seq 20
	mz_loop 16
	mz_seq 0
	mz_seq 18
	mz_seq 18
	mz_jump Tune01_Ch2

Tune01_Ch4:
	mz_loop 14
	mz_seq 16
	mz_loop 4
	mz_seq 24
	mz_loop 6
	mz_seq 16
	mz_jump Tune01_Ch4

Seq016:
	mz_drum 8, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 9, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 8, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 9, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 10, 14
	mz_drum 8, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 9, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 8, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 8, 14
	mz_drum 9, 14
	mz_drum 10, 14
	mz_drum 9, 14
	mz_drum 9, 14
	mz_end

Seq017:
	mz_env $B2
	mz_duty $C0
	mz_arpon 6
	mz_note A3, 14
	mz_note A3, 14
	mz_note A3, 28
	mz_note A3, 28
	mz_note A3, 14
	mz_arpon 7
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 6
	mz_note A3, 28
	mz_note A3, 28
	mz_arpon 8
	mz_note GS3, 14
	mz_note GS3, 14
	mz_note GS3, 28
	mz_note GS3, 28
	mz_note GS3, 14
	mz_note GS3, 28
	mz_note GS3, 28
	mz_note GS3, 14
	mz_note GS3, 28
	mz_note GS3, 28
	mz_end

Seq018:
	mz_env $F7
	mz_vibon 36, 2, 2
	mz_duty $40
	mz_note A1, 224
	mz_note FS1, 224
	mz_note D1, 224
	mz_note E1, 224
	mz_end

Seq019:
	mz_vibon 48, 2, 2
	mz_env $20
	mz_wave $01,$23,$45,$67,$89,$AB,$CD,$EF,$FE,$DC,$BA,$98,$76,$54,$32,$10
	mz_note E5, 224
	mz_note CS5, 224
	mz_note A4, 224
	mz_glion -2, 16
	mz_note B4, 224
	mz_glioff
	mz_end

Seq020:
	mz_env $D4
	mz_effon 12, 2
	mz_vibon 12, 2, 2
	mz_duty $40
	mz_note A3, 28
	mz_note A3, 14
	mz_note A3, 42
	mz_note E3, 14
	mz_note E3, 14
	mz_note A3, 28
	mz_note A3, 14
	mz_note A3, 42
	mz_note D3, 14
	mz_note E3, 14
	mz_note FS3, 28
	mz_note FS3, 14
	mz_note FS3, 42
	mz_note CS3, 14
	mz_note CS3, 14
	mz_note FS3, 28
	mz_note FS3, 14
	mz_note FS3, 42
	mz_note CS3, 14
	mz_note CS3, 14
	mz_note D3, 28
	mz_note D3, 14
	mz_note D3, 42
	mz_note D3, 14
	mz_note D3, 14
	mz_note D3, 28
	mz_note D3, 14
	mz_note D3, 42
	mz_note D3, 14
	mz_note D3, 14
	mz_note E3, 28
	mz_note E3, 14
	mz_note E3, 42
	mz_note E3, 14
	mz_note E3, 14
	mz_note E3, 28
	mz_note E3, 14
	mz_duty $80
	mz_env $F2
	mz_poke rNR51, $FD
	mz_sweep $00, $30, $0E, C3, 14
	mz_poke rNR51, $FF
	mz_sweep $00, $30, $1C, C3, 28
	mz_poke rNR51, $DF
	mz_sweep $00, $30, $0E, AS2, 14
	mz_poke rNR51, $FD
	mz_sweep $00, $30, $0E, A2, 14
	mz_poke rNR51, $FF
	mz_end

Seq021:
	mz_rest 224
	mz_end

Seq022:
	mz_length 14
	mz_vibon 48, 1, 3
	mz_effon 12, 1
	mz_wave $FE,$DC,$BA,$98,$76,$54,$32,$10,$00,$00,$00,$00,$11,$11,$11,$11
	mz_env $20
	mz_note B4
	mz_note CS5
	mz_note E5
	mz_note CS5
	mz_note E5
	mz_note FS5
	mz_note E5
	mz_note FS5
	mz_note A5
	mz_note FS5
	mz_note A5
	mz_note B5
	mz_note A5
	mz_note B5
	mz_manual
	mz_note CS6, 28
	mz_glion -2, 16
	mz_note CS6, 224
	mz_glioff
	mz_note B5, 112
	mz_glion -2, 8
	mz_note CS6, 112
	mz_glioff
	mz_note A5, 56
	mz_glion 1, 4
	mz_note GS5, 28
	mz_glioff
	mz_note E5, 140
	mz_end

Seq023:
	mz_env $20
	mz_wave $FE,$DC,$BA,$98,$76,$54,$32,$10,$00,$00,$00,$00,$FF,$FF,$FF,$FF
	mz_note CS6, 14
	mz_note E6, 14
	mz_note CS6, 14
	mz_note B5, 14
	mz_glion -1, 16
	mz_note CS6, 140
	mz_glioff
	mz_note A5, 14
	mz_note B5, 14
	mz_length 14
	mz_note CS6
	mz_note E6
	mz_note CS6
	mz_note B5
	mz_manual
	mz_glion -1, 16
	mz_note CS6, 140
	mz_glioff
	mz_note A5, 14
	mz_note B5, 14
	mz_note CS6, 112
	mz_note E6, 112
	mz_length 7
	mz_wave $FF,$88,$00,$88,$FF,$88,$00,$88,$08,$07,$06,$05,$06,$07,$08,$09
	mz_env $40
	mz_note CS6
	mz_note B5
	mz_note A5
	mz_note B5
	mz_note A5
	mz_note FS5
	mz_note A5
	mz_note FS5
	mz_note E5
	mz_note FS5
	mz_note E5
	mz_note CS5
	mz_note E5
	mz_note CS5
	mz_note B4
	mz_note CS5
	mz_note B4
	mz_note A4
	mz_note B4
	mz_note A4
	mz_note FS4
	mz_note A4
	mz_note FS4
	mz_note E4
	mz_note FS4
	mz_note E4
	mz_note CS4
	mz_note E4
	mz_note CS4
	mz_note B3
	mz_note CS4
	mz_note B3
	mz_manual
	mz_end

Seq024:
	mz_drum 8, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 8, 7
	mz_drum 8, 7
	mz_drum 9, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 10, 14
	mz_drum 8, 14
	mz_drum 11, 14
	mz_drum 8, 14
	mz_drum 8, 14
	mz_drum 9, 14
	mz_drum 11, 14
	mz_drum 11, 14
	mz_drum 10, 14
	mz_end

Seq025:
	mz_arpon 6
	mz_note A3, 14
	mz_note A3, 14
	mz_note A3, 28
	mz_note A3, 28
	mz_note A3, 14
	mz_note A3, 28
	mz_note A3, 28
	mz_note A3, 14
	mz_note A3, 28
	mz_note A3, 28
	mz_end

Seq026:
	mz_vibon 48, 2, 2
	mz_env $60
	mz_wave $FF,$FF,$00,$00,$FF,$FF,$00,$00,$FF,$FF,$00,$00,$FF,$FF,$00,$00
	mz_note E3, 224
	mz_note FS3, 224
	mz_note A3, 224
	mz_note E3, 224
	mz_end

Seq027:
	mz_arpon 9
	mz_env $D7
	mz_note CS4, 224
	mz_manual
	mz_end

Tune02_Ch2:
	mz_seq 12
	mz_seq 28
	mz_loop 2
	mz_seq 28
	mz_trans -1
	mz_loop 3
	mz_seq 28
	mz_loop 3
	mz_seq 28
	mz_trans -1
	mz_loop 3
	mz_seq 28
	mz_seq 32
	mz_end

Tune02_Ch1:
	mz_seq 12
	mz_seq 29
	mz_loop 5
	mz_seq 29
	mz_trans -1
	mz_loop 6
	mz_seq 29
	mz_loop 6
	mz_seq 29
	mz_trans -1
	mz_loop 6
	mz_seq 29
	mz_seq 29
	mz_end

Tune02_Ch3:
	mz_seq 30
	mz_loop 5
	mz_seq 30
	mz_trans -1
	mz_loop 6
	mz_seq 30
	mz_loop 6
	mz_seq 30
	mz_trans -1
	mz_loop 6
	mz_seq 30
	mz_seq 0
	mz_end

Tune02_Ch4:
	mz_loop 24
	mz_seq 31
	mz_seq 36
	mz_end

Seq028:
	mz_viboff
	mz_effoff
	mz_glioff
	mz_arpon 1
	mz_env $82
	mz_duty $40
	mz_arpon 1
	mz_note GS3, 12
	mz_note GS3, 12
	mz_note GS3, 24
	mz_note GS3, 24
	mz_note GS3, 12
	mz_note GS3, 24
	mz_note GS3, 24
	mz_note GS3, 12
	mz_note GS3, 24
	mz_note GS3, 24
	mz_end

Seq029:
	mz_viboff
	mz_arpoff
	mz_effoff
	mz_glioff
	mz_vibon 4, 2, 2
	mz_effon 12, 1
	mz_env $A2
	mz_duty $40
	mz_length 12
	mz_note DS1
	mz_note DS1
	mz_env $A3
	mz_vibon 0, 3, 2
	mz_note DS2
	mz_vibon 4, 2, 2
	mz_env $A2
	mz_note DS1
	mz_note DS1
	mz_vibon 0, 3, 2
	mz_env $A3
	mz_note DS2
	mz_vibon 4, 2, 2
	mz_env $A2
	mz_length 6
	mz_note DS1
	mz_note DS1
	mz_note DS1
	mz_note DS1
	mz_end

Seq030:
	mz_env $60
	mz_viboff
	mz_effoff
	mz_wave $F0,$F0,$F0,$F0,$F0,$F0,$F0,$F0,$FF,$00,$FF,$00,$FF,$00,$FF,$00
	mz_arpoff
	mz_poke rNR51, $BF
	mz_note DS2, 12
	mz_rest 6
	mz_poke rNR51, $FF
	mz_note DS2, 6
	mz_rest 12
	mz_poke rNR51, $FB
	mz_note DS2, 6
	mz_rest 12
	mz_poke rNR51, $FF
	mz_rest 6
	mz_note DS2, 6
	mz_rest 18
	mz_poke rNR51, $BF
	mz_note DS2, 6
	mz_rest 6
	mz_poke rNR51, $FF
	mz_end

Seq031:
	mz_drum 0, 6
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 0, 6
	mz_drum 2, 6
	mz_drum 0, 6
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 2, 6
	mz_end

Seq032:
	mz_env $C2
	mz_note GS3, 24
	mz_note GS3, 24
	mz_note GS3, 12
	mz_note GS3, 6
	mz_note GS3, 6
	mz_note GS3, 12
	mz_note GS3, 48
	mz_end

Seq036:
	mz_drum 9, 24
	mz_drum 9, 24
	mz_drum 9, 12
	mz_drum 9, 6
	mz_drum 9, 6
	mz_drum 9, 12
	mz_drum 9, 48
	mz_end

Tune03_Ch4:
	mz_seq 12
	mz_seq 35
	mz_end

Tune03_Ch1:
	mz_seq 12
	mz_trans 3
	mz_seq 33
	mz_end

Tune03_Ch2:
	mz_trans 3
	mz_seq 34
	mz_end

Tune03_Ch3:
	mz_trans 3
	mz_seq 37
	mz_end

Seq033:
	mz_viboff
	mz_arpoff
	mz_effoff
	mz_glioff
	mz_vibon 4, 2, 2
	mz_effon 12, 1
	mz_env $B3
	mz_duty $C0
	mz_note FS1, 28
	mz_note A1, 28
	mz_note B1, 14
	mz_note E1, 28
	mz_note FS1, 56
	mz_end

Seq034:
	mz_arpon 1
	mz_viboff
	mz_effoff
	mz_glioff
	mz_arpon 1
	mz_env $67
	mz_duty $C0
	mz_note FS3, 168
	mz_end

Seq035:
	mz_drum 1, 28
	mz_drum 1, 28
	mz_drum 1, 14
	mz_drum 1, 28
	mz_drum 1, 56
	mz_end

Seq037:
	mz_env $60
	mz_viboff
	mz_arpoff
	mz_effon 12, 1
	mz_wave $88,$00,$44,$00,$88,$00,$44,$00,$88,$00,$44,$00,$88,$00,$44,$00
	mz_length 7
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note E2
	mz_note FS1
	mz_note A1
	mz_note FS1
	mz_note FS1
	mz_end

Tune04_Ch1:
	mz_seq 12
	mz_loop 4
	mz_seq 45
	mz_trans 2
	mz_loop 4
	mz_seq 45
	mz_jump Tune04_Ch1

Tune04_Ch2:
	mz_seq 12
	mz_loop 2
	mz_seq 47
	mz_trans 2
	mz_loop 2
	mz_seq 47
	mz_jump Tune04_Ch2

Tune04_Ch3:
	mz_loop 8
	mz_seq 49
	mz_trans 2
	mz_loop 8
	mz_seq 49
	mz_jump Tune04_Ch3

Tune04_Ch4:
	mz_seq 46
	mz_jump Tune04_Ch4

Seq038:
	mz_manual
	mz_rest 112
	mz_end

Seq039:
	mz_wave $DE,$DC,$BA,$98,$76,$54,$32,$10,$00,$00,$00,$00,$11,$11,$11,$11
	mz_manual
	mz_vibon 28, 2, 2
	mz_env $40
	mz_rest 28
	mz_note CS5, 28
	mz_glion -2, 8
	mz_note E5, 28
	mz_glioff
	mz_note CS5, 28
	mz_note DS5, 56
	mz_note FS5, 56
	mz_rest 28
	mz_note CS5, 28
	mz_glion -2, 8
	mz_note E5, 28
	mz_glioff
	mz_note CS5, 28
	mz_note A4, 112
	mz_rest 28
	mz_note CS5, 28
	mz_glion -2, 8
	mz_note E5, 28
	mz_glioff
	mz_note CS5, 28
	mz_note DS5, 56
	mz_note FS5, 56
	mz_note B4, 224
	mz_rest 28
	mz_note CS5, 28
	mz_glion -2, 8
	mz_note E5, 28
	mz_glioff
	mz_note CS5, 28
	mz_note DS5, 56
	mz_note FS5, 56
	mz_rest 28
	mz_note FS5, 28
	mz_glion -2, 8
	mz_note A5, 28
	mz_glioff
	mz_note FS5, 28
	mz_note CS6, 112
	mz_vibon 28, 3, 2
	mz_rest 28
	mz_note CS6, 28
	mz_glion -2, 8
	mz_note E6, 28
	mz_glioff
	mz_note CS6, 28
	mz_glion -1, 4
	mz_note A6, 56
	mz_glion 2, 2
	mz_note E6, 56
	mz_glioff
	mz_note FS6, 210
	mz_note GS6, 5
	mz_rest 2
	mz_note GS6, 5
	mz_rest 2
	mz_tie
	mz_note GS6, 80
	mz_end

Seq040:
	mz_manual
	mz_viboff
	mz_arpoff
	mz_effoff
	mz_glioff
	mz_vibon 7, 1, 2
	mz_effon 7, 1
	mz_env $83
	mz_duty $80
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 7
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note A2, 28
	mz_note A2, 28
	mz_note A2, 28
	mz_note A2, 7
	mz_note A2, 7
	mz_note A2, 7
	mz_note A2, 7
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 14
	mz_note B2, 28
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 14
	mz_note B2, 28
	mz_note B2, 7
	mz_note B2, 7
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 7
	mz_note B2, 7
	mz_note A2, 28
	mz_note A2, 28
	mz_note A2, 14
	mz_note A2, 28
	mz_note A2, 14
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 7
	mz_note CS3, 7
	mz_note CS3, 7
	mz_note CS3, 7
	mz_note CS3, 28
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note CS3, 28
	mz_note CS3, 14
	mz_note FS2, 28
	mz_note FS2, 7
	mz_note FS2, 7
	mz_note FS2, 7
	mz_note FS2, 7
	mz_note A2, 28
	mz_note A2, 7
	mz_note A2, 7
	mz_note A2, 7
	mz_note A2, 7
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 14
	mz_note B2, 28
	mz_note FS2, 14
	mz_note B2, 28
	mz_note B2, 28
	mz_note B2, 14
	mz_note B2, 28
	mz_note GS2, 14
	mz_note GS2, 28
	mz_note GS2, 28
	mz_note GS2, 14
	mz_note GS2, 28
	mz_note DS2, 14
	mz_note GS2, 28
	mz_note GS2, 28
	mz_note GS2, 14
	mz_note GS2, 28
	mz_note GS2, 7
	mz_note GS2, 7
	mz_note GS2, 28
	mz_note GS2, 28
	mz_note GS2, 14
	mz_note GS2, 28
	mz_note GS2, 7
	mz_note GS2, 7
	mz_end

Seq041:
	mz_manual
	mz_env $47
	mz_duty $40
	mz_viboff
	mz_effoff
	mz_arpon 19
	mz_note CS4, 28
	mz_note CS4, 28
	mz_note CS4, 14
	mz_note CS4, 28
	mz_note CS4, 14
	mz_arpon 17
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 19
	mz_note CS4, 28
	mz_note CS4, 28
	mz_note CS4, 14
	mz_note CS4, 28
	mz_note CS4, 14
	mz_arpon 17
	mz_note A3, 28
	mz_note A3, 28
	mz_note A3, 14
	mz_note A3, 28
	mz_note A3, 14
	mz_arpon 19
	mz_note CS4, 28
	mz_note CS4, 28
	mz_note CS4, 14
	mz_note CS4, 28
	mz_note CS4, 14
	mz_arpon 17
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 16
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 21
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 19
	mz_note CS4, 28
	mz_note CS4, 28
	mz_note CS4, 14
	mz_note CS4, 28
	mz_note CS4, 14
	mz_arpon 17
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 17
	mz_note A3, 28
	mz_note A3, 28
	mz_note A3, 14
	mz_note A3, 28
	mz_note A3, 14
	mz_arpon 19
	mz_note CS4, 28
	mz_note CS4, 28
	mz_note CS4, 14
	mz_note CS4, 28
	mz_note CS4, 14
	mz_arpon 19
	mz_note CS4, 28
	mz_note CS4, 28
	mz_note CS4, 14
	mz_note CS4, 28
	mz_note CS4, 14
	mz_arpon 19
	mz_note FS4, 28
	mz_note FS4, 28
	mz_arpon 18
	mz_note A4, 28
	mz_note A4, 28
	mz_arpon 17
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 28
	mz_note B3, 14
	mz_note B3, 28
	mz_note B3, 14
	mz_arpon 20
	mz_note GS4, 28
	mz_note GS4, 28
	mz_note GS4, 14
	mz_note GS4, 28
	mz_note GS4, 14
	mz_arpon 18
	mz_note GS4, 28
	mz_note GS4, 28
	mz_note GS4, 14
	mz_note GS4, 28
	mz_note GS4, 14
	mz_arpon 18
	mz_note GS4, 28
	mz_note GS4, 28
	mz_note GS4, 14
	mz_note GS4, 28
	mz_note GS4, 14
	mz_end

Seq042:
	mz_seq 12
	mz_trans -12
	mz_seq 41
	mz_loop 2
	mz_seq 0
	mz_loop 7
	mz_seq 45
	mz_trans 2
	mz_loop 4
	mz_seq 45
	mz_loop 4
	mz_seq 45
	mz_loop 8
	mz_seq 0
	mz_trans 2
	mz_loop 4
	mz_seq 45
	mz_loop 2
	mz_seq 0
	mz_loop 7
	mz_seq 45
	mz_trans 2
	mz_loop 4
	mz_seq 45
	mz_loop 4
	mz_seq 45
	mz_loop 8
	mz_seq 0
	mz_trans 2
	mz_loop 4
	mz_seq 45
	mz_loop 4
	mz_seq 0
	mz_loop 2
	mz_seq 45
	mz_jump Seq042

Tune05_Ch2:
	mz_seq 12
	mz_trans -12
	mz_seq 40
	mz_loop 8
	mz_seq 0
	mz_seq 47
	mz_seq 47
	mz_trans 2
	mz_loop 2
	mz_seq 47
	mz_loop 4
	mz_seq 47
	mz_trans 2
	mz_loop 2
	mz_seq 47
	mz_loop 8
	mz_seq 0
	mz_seq 47
	mz_seq 47
	mz_trans 2
	mz_loop 2
	mz_seq 47
	mz_loop 4
	mz_seq 47
	mz_trans 2
	mz_loop 2
	mz_seq 47
	mz_loop 8
	mz_seq 0
	mz_jump Tune05_Ch2

Tune05_Ch3:
	mz_trans -12
	mz_seq 39
	mz_loop 16
	mz_seq 49
	mz_trans 2
	mz_loop 8
	mz_seq 49
	mz_seq 51
	mz_seq 51
	mz_loop 8
	mz_seq 49
	mz_trans 2
	mz_loop 2
	mz_seq 51
	mz_loop 16
	mz_seq 49
	mz_trans 2
	mz_loop 8
	mz_seq 49
	mz_seq 51
	mz_seq 51
	mz_loop 8
	mz_seq 49
	mz_trans 2
	mz_loop 2
	mz_seq 51
	mz_loop 4
	mz_seq 49
	mz_loop 4
	mz_seq 52
	mz_jump Tune05_Ch3

Tune05_Ch4:
	mz_loop 19
	mz_seq 38
	mz_loop 4
	mz_seq 48
	mz_loop 10
	mz_seq 46
	mz_loop 4
	mz_seq 50
	mz_loop 8
	mz_seq 46
	mz_loop 4
	mz_seq 48
	mz_loop 10
	mz_seq 46
	mz_loop 4
	mz_seq 50
	mz_loop 8
	mz_seq 46
	mz_loop 2
	mz_seq 48
	mz_loop 2
	mz_seq 0
	mz_loop 4
	mz_seq 48
	mz_jump Tune05_Ch4

Seq045:
	mz_viboff
	mz_arpoff
	mz_effoff
	mz_glioff
	mz_vibon 3, 1, 2
	mz_effon 12, 1
	mz_env $A1
	mz_duty $40
	mz_note CS1, 7
	mz_note CS1, 7
	mz_note CS2, 7
	mz_note CS1, 7
	mz_note CS2, 7
	mz_note CS1, 7
	mz_note FS1, 7
	mz_note GS1, 7
	mz_note CS2, 14
	mz_note GS1, 7
	mz_note G2, 14
	mz_note E1, 7
	mz_note FS1, 7
	mz_note E1, 7
	mz_note CS1, 7
	mz_note CS1, 7
	mz_note CS2, 7
	mz_note CS1, 7
	mz_note CS2, 7
	mz_note CS1, 7
	mz_note FS1, 7
	mz_note GS1, 7
	mz_note CS2, 14
	mz_note GS1, 7
	mz_note G2, 7
	mz_note FS1, 7
	mz_note G1, 7
	mz_note FS2, 7
	mz_note E1, 7
	mz_end

Seq046:
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 1, 7
	mz_drum 2, 7
	mz_drum 3, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 1, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 1, 7
	mz_drum 2, 7
	mz_drum 3, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 1, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 1, 7
	mz_end

Seq047:
	mz_env $91
	mz_duty $00
	mz_arpon 1
	mz_note FS3, 7
	mz_note FS3, 7
	mz_note FS3, 14
	mz_note FS3, 14
	mz_note FS3, 7
	mz_note FS3, 14
	mz_note FS3, 14
	mz_note FS3, 7
	mz_note FS3, 14
	mz_note FS3, 14
	mz_arpon 2
	mz_note A3, 7
	mz_note A3, 7
	mz_note A3, 14
	mz_note A3, 14
	mz_note A3, 7
	mz_note A3, 14
	mz_note A3, 14
	mz_note A3, 7
	mz_note A3, 14
	mz_note A3, 14
	mz_arpon 1
	mz_note B3, 7
	mz_note B3, 7
	mz_note B3, 14
	mz_note B3, 14
	mz_note B3, 7
	mz_note B3, 14
	mz_note B3, 14
	mz_note B3, 7
	mz_note B3, 14
	mz_note B3, 14
	mz_arpon 2
	mz_note A3, 7
	mz_note A3, 7
	mz_note A3, 14
	mz_note A3, 14
	mz_note A3, 7
	mz_note A3, 14
	mz_note A3, 14
	mz_note A3, 7
	mz_note A3, 14
	mz_note A3, 14
	mz_end

Seq048:
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_end

Seq049:
	mz_wave $F1,$F0,$F4,$F6,$F0,$F7,$F0,$F2,$FF,$01,$FF,$01,$FF,$10,$FF,$10
	mz_env $60
	mz_viboff
	mz_length 7
	mz_poke rNR51, $FB
	mz_note CS2
	mz_rest
	mz_rest
	mz_poke rNR51, $FF
	mz_note CS2
	mz_rest
	mz_poke rNR51, $BF
	mz_note CS3
	mz_poke rNR51, $FF
	mz_note CS2
	mz_rest
	mz_poke rNR51, $FB
	mz_note CS2
	mz_rest
	mz_poke rNR51, $FF
	mz_note CS3
	mz_poke rNR51, $BF
	mz_note CS2
	mz_rest
	mz_poke rNR51, $FF
	mz_note CS2
	mz_rest
	mz_poke rNR51, $FB
	mz_note CS3
	mz_poke rNR51, $FF
	mz_manual
	mz_end

Seq050:
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 0, 7
	mz_drum 1, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 1, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 1, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 2, 7
	mz_drum 0, 7
	mz_drum 2, 7
	mz_drum 1, 7
	mz_drum 3, 7
	mz_drum 1, 7
	mz_drum 1, 7
	mz_end

Seq051:
	mz_wave $13,$F7,$9B,$DF,$EB,$F7,$53,$10,$13,$57,$8B,$9F,$AB,$D7,$E3,$F0
	mz_manual
	mz_effon -12, 2
	mz_vibon 0, 2, 1
	mz_env $40
	mz_rest 14
	mz_note CS5, 7
	mz_rest 7
	mz_note CS4, 7
	mz_rest 7
	mz_note FS4, 7
	mz_rest 7
	mz_note GS4, 7
	mz_rest 14
	mz_note FS4, 7
	mz_rest 14
	mz_note GS4, 7
	mz_rest 7
	mz_rest 14
	mz_note B3, 7
	mz_rest 7
	mz_note CS4, 7
	mz_rest 7
	mz_note GS4, 7
	mz_rest 7
	mz_note FS4, 7
	mz_rest 21
	mz_note E4, 7
	mz_rest 7
	mz_note CS4, 7
	mz_rest 7
	mz_rest 14
	mz_note B4, 7
	mz_note GS4, 7
	mz_note CS4, 7
	mz_rest 7
	mz_note FS4, 7
	mz_rest 7
	mz_note G4, 1
	mz_note GS4, 6
	mz_rest 14
	mz_note FS4, 7
	mz_rest 14
	mz_note GS4, 7
	mz_rest 7
	mz_rest 14
	mz_note B3, 7
	mz_rest 7
	mz_note CS4, 7
	mz_rest 7
	mz_note GS4, 7
	mz_rest 7
	mz_note CS4, 7
	mz_rest 21
	mz_note GS3, 7
	mz_rest 7
	mz_note G3, 7
	mz_note GS3, 7
	mz_end

Seq052:
	mz_wave $13,$F7,$9B,$DF,$EB,$F7,$53,$10,$13,$57,$8B,$9F,$AB,$D7,$E3,$F0
	mz_env $60
	mz_vibon 0, 1, 2
	mz_length 7
	mz_poke rNR50, $07
	mz_note CS2
	mz_poke rNR50, $16
	mz_note CS2
	mz_poke rNR50, $25
	mz_note CS3
	mz_poke rNR50, $34
	mz_note CS2
	mz_poke rNR50, $43
	mz_note CS3
	mz_poke rNR50, $52
	mz_note CS2
	mz_poke rNR50, $61
	mz_note CS3
	mz_poke rNR50, $70
	mz_note CS2
	mz_poke rNR50, $61
	mz_note CS3
	mz_poke rNR50, $52
	mz_note CS2
	mz_poke rNR50, $43
	mz_note CS2
	mz_poke rNR50, $34
	mz_note CS3
	mz_poke rNR50, $25
	mz_note CS2
	mz_poke rNR50, $16
	mz_note CS2
	mz_poke rNR50, $61
	mz_note CS3
	mz_poke rNR50, $16
	mz_note CS3
	mz_manual
	mz_end

Seq053:	; not used by any tune list
	mz_env $20
	mz_viboff
	mz_arpoff
	mz_manual
	mz_duty $C0
	mz_sweep $00, $08, $70, CS2, 112
	mz_sweep $FF, $F8, $70, C1, 112
	mz_end

Seq054:	; not used by any tune list
	mz_env $20
	mz_viboff
	mz_arpoff
	mz_manual
	mz_duty $40
	mz_sweep $00, $09, $70, CS2, 112
	mz_sweep $FF, $F7, $70, C1, 112
	mz_end

Seq055:	; not used by any tune list; entry length mode unknown; not valid in MANUAL mode, parsed in LENGTH mode
	mz_note $70
	mz_end
