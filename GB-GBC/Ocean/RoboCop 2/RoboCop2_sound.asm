; RoboCop 2 (U) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 2, $4000-$68D4. Generated disassembly; rebuilds byte-identical.
; See RoboCop2_SoundDriver.md for the documentation.

		INCLUDE	"ocean_v2.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"RoboCop2_ram.inc"

SECTION "RoboCop2Sound",ROMX[$4000],BANK[2]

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
	jr nz,MzRefresh.l412F
	ld hl,wMzChannel1+MZ_VOLUME
.l412F:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4136
	ldh [rNR12],a
.l4136:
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
	jr nz,MzRefresh.l414B
	ld hl,wMzChannel2+MZ_VOLUME
.l414B:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4152
	ldh [rNR22],a
.l4152:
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
	jr nz,MzRefresh.l4167
	ld hl,wMzChannel3+MZ_VOLUME
.l4167:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l416E
	ldh [rNR32],a
.l416E:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l4182
	ld hl,wMzChannel4+MZ_VOLUME
.l4182:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4189
	ldh [rNR42],a
.l4189:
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
	cp CMD_LOOP
	jp c,MzNote
	add a,LOW(TblMzCmd-CMD_JUMP)
	ld l,a
	ld a,$00
	adc a,HIGH(TblMzCmd-CMD_JUMP)
	ld h,a
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl

TblMzCmd:
	dw MzCmdJump	; $C4 JUMP
	dw MzCmdEnd	; $C6 END
	dw MzCmdLength	; $C8 LENGTH
	dw MzCmdManual	; $CA MANUAL
	dw MzCmdTie	; $CC TIE
	dw MzCmdRest	; $CE REST
	dw MzCmdGliOn	; $D0 GLION
	dw MzCmdGliOff	; $D2 GLIOFF
	dw MzCmdEffOn	; $D4 EFFON
	dw MzCmdEffOff	; $D6 EFFOFF
	dw MzCmdVibOn	; $D8 VIBON
	dw MzCmdVibOff	; $DA VIBOFF
	dw MzCmdArpOn	; $DC ARPON
	dw MzCmdArpOff	; $DE ARPOFF
	dw MzCmdEnv	; $E0 ENV
	dw MzCmdDrum	; $E2 DRUM
	dw MzCmdPoke	; $E4 POKE
	dw MzCmdWave	; $E6 WAVE
	dw MzCmdTmpWave	; $E8 TMP_WAVE
	dw MzCmdOldWave	; $EA OLD_WAVE
	dw MzCmdDuty	; $EC DUTY
	dw MzCmdSweep	; $EE SWEEP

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
	jr nz,MzCmdEnd.l4219
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l4219:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l4223
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l4223:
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
	ld e,a
	ld d,$00
	ld hl,TblMzSeq
	add hl,de
	add hl,de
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
.l440A:
	sra d
	rra
	srl c
	jr nc,MzNote.l440A
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l441E
.l4419:
	add hl,hl
	srl e
	jr nc,MzNote.l4419
.l441E:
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
.l4451:
	sra d
	rra
	srl c
	jr nc,MzNote.l4451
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
	jr nz,MzEventLength.l4474
	ld a,[de]
	inc de
.l4474:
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
.l44F1:
	sra d
	rra
	srl c
	jr nc,MzFrame.l44F1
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
	jr nz,MzFrame.l4534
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
.l4534:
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
	jr nz,MzFrame.l454F
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l454F:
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
	drum_vol $81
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
	drum_end

Drum04:
	drum_vol $34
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

Drum05:
	drum_vol $51
	drum_step $00,$11
	drum_step $00,$12
	drum_step $00,$13
	drum_step $00,$14
	drum_step $00,$15
	drum_end

Drum06:
	drum_vol $41
	drum_step $00,$11
	drum_step $00,$12
	drum_step $00,$13
	drum_step $00,$14
	drum_step $00,$15
	drum_end

Drum07:
	drum_vol $F1
	drum_step $00,$69
	drum_step $00,$79
	drum_step $00,$49
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$51
	drum_step $00,$49
	drum_step $00,$59
	drum_step $00,$49
	drum_step $00,$50
	drum_step $00,$40
	drum_step $00,$51
	drum_step $00,$41
	drum_step $00,$49
	drum_step $00,$59
	drum_step $00,$49
	drum_step $00,$50
	drum_step $00,$40
	drum_step $00,$51
	drum_step $00,$41
	drum_end

Drum08:
	drum_vol $F3
	drum_step $00,$00
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$30
	drum_step $00,$20
	drum_step $00,$40
	drum_step $00,$30
	drum_step $00,$50
	drum_step $00,$40
	drum_step $00,$60
	drum_step $00,$50
	drum_step $00,$70
	drum_step $00,$60
	drum_step $00,$80
	drum_step $00,$70
	drum_step $00,$90
	drum_step $00,$80
	drum_step $00,$A0
	drum_step $00,$90
	drum_step $00,$B0
	drum_step $00,$A0
	drum_step $00,$B0
	drum_step $00,$C0
	drum_step $00,$B0
	drum_step $00,$A0
	drum_step $00,$B0
	drum_step $00,$C0
	drum_step $00,$B0
	drum_step $00,$A0
	drum_step $00,$B0
	drum_step $00,$C0
	drum_step $00,$D0
	drum_step $00,$E0
	drum_step $00,$F0
	drum_step $00,$E0
	drum_step $00,$F0
	drum_end

Drum09:
	drum_vol $F2
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_step $00,$49
	drum_step $00,$59
	drum_step $00,$57
	drum_step $00,$57
	drum_step $00,$55
	drum_step $00,$55
	drum_step $00,$54
	drum_step $00,$54
	drum_step $00,$54
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$46
	drum_step $00,$46
	drum_step $00,$46
	drum_step $00,$46
	drum_step $00,$56
	drum_step $00,$46
	drum_step $00,$66
	drum_step $00,$46
	drum_step $00,$75
	drum_step $00,$37
	drum_step $00,$86
	drum_step $00,$34
	drum_step $00,$90
	drum_step $00,$51
	drum_step $00,$71
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$40
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$20
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$08
	drum_step $00,$08
	drum_step $00,$08
	drum_step $00,$06
	drum_step $00,$06
	drum_step $00,$03
	drum_end

Drum10:
	drum_vol $F3
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$80
	drum_step $00,$60
	drum_step $00,$55
	drum_step $00,$60
	drum_step $00,$54
	drum_step $00,$60
	drum_step $00,$53
	drum_step $00,$60
	drum_step $00,$52
	drum_step $00,$60
	drum_step $00,$51
	drum_step $00,$60
	drum_step $00,$50
	drum_step $00,$60
	drum_step $00,$51
	drum_step $00,$60
	drum_step $00,$52
	drum_step $00,$60
	drum_step $00,$51
	drum_step $00,$60
	drum_step $00,$50
	drum_step $00,$60
	drum_step $00,$49
	drum_step $00,$60
	drum_step $00,$48
	drum_step $00,$60
	drum_step $00,$47
	drum_step $00,$60
	drum_step $00,$46
	drum_step $00,$60
	drum_step $00,$45
	drum_step $00,$60
	drum_step $00,$46
	drum_step $00,$60
	drum_step $00,$47
	drum_step $00,$60
	drum_step $00,$46
	drum_step $00,$60
	drum_step $00,$45
	drum_step $00,$60
	drum_step $00,$44
	drum_step $00,$60
	drum_step $00,$43
	drum_end

Drum11:
	drum_vol $F2
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_step $00,$19
	drum_step $00,$79
	drum_step $00,$29
	drum_step $00,$90
	drum_step $00,$30
	drum_step $00,$71
	drum_step $00,$41
	drum_end

Drum12:
	drum_vol $F4
	drum_step $00,$05
	drum_step $00,$05
	drum_step $00,$05
	drum_step $00,$05
	drum_step $00,$08
	drum_step $00,$A0
	drum_step $00,$B0
	drum_step $00,$08
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$10
	drum_step $00,$03
	drum_step $00,$13
	drum_step $00,$C0
	drum_step $00,$60
	drum_step $00,$13
	drum_step $00,$17
	drum_step $00,$17
	drum_step $00,$17
	drum_step $00,$17
	drum_step $00,$17
	drum_step $00,$17
	drum_step $00,$21
	drum_step $00,$B0
	drum_step $00,$D0
	drum_step $00,$21
	drum_step $00,$21
	drum_step $00,$C1
	drum_step $00,$24
	drum_step $00,$24
	drum_step $00,$24
	drum_step $00,$60
	drum_step $00,$80
	drum_step $00,$24
	drum_step $00,$24
	drum_step $00,$C8
	drum_step $00,$28
	drum_step $00,$F8
	drum_step $00,$28
	drum_step $00,$D8
	drum_step $00,$28
	drum_step $00,$28
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$60
	drum_step $00,$80
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$30
	drum_step $00,$34
	drum_step $00,$34
	drum_step $00,$34
	drum_step $00,$34
	drum_step $00,$34
	drum_step $00,$34
	drum_step $00,$34
	drum_step $00,$34
	drum_end

Drum13:	; runs on into the next list (no $FF)
	drum_vol $F1
	drum_step $00,$69
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$70
	drum_step $00,$60
	drum_step $00,$71
	drum_step $00,$61
	drum_step $00,$69
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$70
	drum_step $00,$FF
	; no $FF terminator: the driver reads on into the next list

Drum14:
	drum_vol $F1
	drum_step $00,$69
	drum_step $00,$59
	drum_step $00,$49
	drum_step $00,$30
	drum_step $00,$20
	drum_step $00,$11
	drum_step $00,$41
	drum_step $00,$69
	drum_step $00,$79
	drum_step $00,$69
	drum_step $00,$70
	drum_step $00,$60
	drum_step $00,$71
	drum_step $00,$61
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
	dw Arp32	; 32
	dw Arp33	; 33
	dw Arp34	; 34
	dw Arp35	; 35
	dw Arp36	; 36
	dw Arp37	; 37
	dw Arp38	; 38
	dw Arp39	; 39
	dw Arp40	; 40
	dw Arp41	; 41
	dw Arp42	; 42
	dw Arp43	; 43
	dw Arp44	; 44
	dw Arp45	; 45

Arp00:
	db 0, 0
	arp_end

Arp01:
	db 12, 12, 7, 7, 3, 3
	arp_end

Arp02:
	db 16, 16, 12, 12, 7, 7
	arp_end

Arp03:
	db 12, 12, 8, 8, 4, 4
	arp_end

Arp04:
	db 12, 12, 7, 7, 4, 4
	arp_end

Arp05:
	db 7, 7, 4, 4, 0, 0
	arp_end

Arp06:
	db 7, 7, 5, 5, 0, 0
	arp_end

Arp07:
	db 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	arp_end

Arp08:
	db 24, 12, 0, 0, 0, 0, 0
	arp_end

Arp09:
	db 0, 3, 0, 2, 0, 1, 0, 3, 0, 2, 0, 1, 0
	arp_end

Arp10:
	db 7, 7, 3, 3, 0, 0
	arp_end

Arp11:
	db 15, 15, 12, 12, 7, 7
	arp_end

Arp12:
	db 10, 10, 7, 7, 4, 4
	arp_end

Arp13:
	db 0, 0, 24, 0, 0, 12, 0, 0, -24, -24, -24, -24, -24, -24, -24, -24
	db -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24
	db -24, -24, -24, -24, -24, -24, -24, -24, -24, -24, -24
	arp_end

Arp14:
	db 4, 4, 9, 9, 6, 6, 3, 3, 0, 0
	arp_end

Arp15:
	db 12, 12, 9, 9, 4, 4
	arp_end

Arp16:
	db 12, 12, 7, 7, 5, 5
	arp_end

Arp17:
	db 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 3, 3, 3, 3
	arp_end

Arp18:
	db 0, 0, 0, 0, 0, 0, 0, 5, 5, 5, 5, 5, 5, 5
	arp_end

Arp19:
	db 0, 0, 0, 0, 0, 0, 0, 4, 4, 4, 4, 4, 4, 4
	arp_end

Arp20:
	db 0, 0, 2, 2
	arp_end

Arp21:
	db 12, 12, 12, 0, 0, 0, 12, 12, 0, 0, 0, 0, 0, 0, 0, 0
	db 0, 0
	arp_end

Arp22:
	db 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1
	arp_end

Arp23:
	db 12, 12, 12, 2, 2, 2, 4, 4, 4, 7, 7, 7, 0, 0, 0
	arp_end

Arp24:
	db 12, 12, 12, 3, 3, 3, 5, 5, 5, 8, 8, 8, 0, 0, 0
	arp_end

Arp25:
	db 0, 0, 12, 12
	arp_end

Arp26:
	db 12, 7, 5, 2, 0
	arp_end

Arp27:
	db 12, 7, 5, 3, 0
	arp_end

Arp28:
	db 3, 0, 7
	arp_end

Arp29:
	db 4, 0, 7
	arp_end

Arp30:
	db 5, 0, 8
	arp_end

Arp31:
	db 5, 0, 7
	arp_end

Arp32:
	db 4, 0, 9
	arp_end

Arp33:
	db 4, 4, 4, 4, 0, 0, 0, 0, 5, 5, 5, 5, 9, 9, 9, 9
	arp_end

Arp34:
	db 3, 3, 3, 3, 0, 0, 0, 0, 5, 5, 5, 5, 8, 8, 8, 8
	arp_end

Arp35:
	db 5, 0, 7, 12
	arp_end

Arp36:
	db 4, 0, 7, 12
	arp_end

Arp37:
	db 12, 12, 12, 3, 3, 3, 5, 5, 5, 7, 7, 7, 0, 0, 0
	arp_end

Arp38:
	db 12, 12, 12, 4, 4, 4, 6, 6, 6, 9, 9, 9, 0, 0, 0
	arp_end

Arp39:
	db 0, 0, 0, 9, 9, 9, 7, 7, 7, 12, 12, 12, 2, 2, 2, 11
	db 11, 11, 9, 9, 9, 14, 14, 14
	arp_end

Arp40:
	db 0, 0, 1, 1, 2, 2, 3, 3, 4, 4
	arp_end

Arp41:
	db 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3
	db 4, 4, 4, 4, 5, 5, 5, 5
	arp_end

Arp42:
	db 8, 8, 8, 8, 7, 7, 7, 7, 6, 6, 6, 6, 6, 5, 5, 5
	db 5, 5, 4, 4, 4, 4, 4, 4, 3, 3, 3, 3, 3, 3, 2, 2
	db 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 0
	arp_end

Arp43:
	db 10, 10, 10, 10, 10, 10, 9, 9, 9, 8, 8, 7, 6, 4, 4, 4
	db 4, 4, 3, 3, 2, 1, 0
	arp_end

Arp44:
	db 24, 24, 12, 12, 0, 0
	arp_end

Arp45:
	db 8, 7, 6, 5, 4, 3, 2, 1, 0
	arp_end

TblFxList:
	dw 0, 0, 0, Fx00_Ch4	; sfx 0
	dw 0, 0, 0, Fx01_Ch4	; sfx 1
	dw 0, 0, 0, Fx02_Ch4	; sfx 2
	dw 0, 0, 0, Fx03_Ch4	; sfx 3
	dw 0, Fx04_Ch2, 0, 0	; sfx 4
	dw Fx05_Ch1, 0, 0, 0	; sfx 5
	dw Fx06_Ch1, 0, 0, 0	; sfx 6
	dw Fx07_Ch1, 0, 0, 0	; sfx 7
	dw 0, Fx08_Ch2, 0, 0	; sfx 8
	dw 0, 0, 0, Fx09_Ch4	; sfx 9
	dw 0, 0, 0, Fx10_Ch4	; sfx 10
	dw Fx11_Ch1, Fx11_Ch2, 0, Fx11_Ch4	; sfx 11
	dw 0, Fx12_Ch2, 0, 0	; sfx 12
	dw 0, Fx13_Ch2, 0, 0	; sfx 13
	dw 0, Fx14_Ch2, 0, 0	; sfx 14
	dw 0, 0, 0, Fx15_Ch4	; sfx 15
	dw 0, 0, 0, Fx16_Ch4	; sfx 16
	dw 0, Fx17_Ch2, 0, 0	; sfx 17
	dw Fx18_Ch1, 0, 0, 0	; sfx 18
	dw Fx19_Ch1, Fx19_Ch2, 0, 0	; sfx 19
	dw Fx20_Ch1, 0, 0, 0	; sfx 20
	dw 0, 0, 0, Fx21_Ch4	; sfx 21
	dw 0, Fx22_Ch2, 0, 0	; sfx 22
	dw 0, 0, 0, Fx23_Ch4	; sfx 23
	dw 0, 0, 0, Fx24_Ch4	; sfx 24

Fx01_Ch4:
	mz_drum 7, 15
	mz_end

Fx02_Ch4:
	mz_drum 8, 50
	mz_end

Fx03_Ch4:
	mz_drum 10, 100
	mz_end

Fx04_Ch2:
	mz_env $F1
	mz_duty $80
	mz_note C2, 2
	mz_note B1, 2
	mz_note AS1, 2
	mz_note A1, 2
	mz_note GS1, 2
	mz_note G1, 2
	mz_note FS1, 2
	mz_note F1, 10
	mz_end

Fx00_Ch4:
	mz_drum 9, 20
	mz_end

Fx05_Ch1:
	mz_env $F3
	mz_duty $00
	mz_arpon 39
	mz_note C5, 50
	mz_end

Fx06_Ch1:
	mz_env $F3
	mz_duty $80
	mz_arpon 40
	mz_note DS2, 50
	mz_end

Fx07_Ch1:
	mz_env $F3
	mz_duty $00
	mz_arpon 16
	mz_note GS4, 50
	mz_end

Fx08_Ch2:
	mz_env $F2
	mz_duty $40
	mz_arpon 41
	mz_note AS1, 30
	mz_end

Fx09_Ch4:
	mz_env $D0
	mz_vibon 1, 1, 1
	mz_poke rNR51, $F7
	mz_note E4, 3
	mz_poke rNR51, $FF
	mz_note E4, 4
	mz_poke rNR51, $7F
	mz_note E4, 3
	mz_poke rNR51, $FF
	mz_end

Fx10_Ch4:
	mz_env $F0
	mz_note C2, 12
	mz_end

Fx11_Ch2:
	mz_env $E4
	mz_duty $80
	mz_arpon 42
	mz_note E2, 80
	mz_end

Fx11_Ch4:
	mz_drum 12, 80
	mz_end

Fx11_Ch1:
	mz_env $F4
	mz_duty $00
	mz_arpon 42
	mz_note CS2, 80
	mz_end

Fx12_Ch2:
	mz_env $F2
	mz_duty $00
	mz_arpon 43
	mz_note G1, 32
	mz_end

Fx13_Ch2:
	mz_env $F1
	mz_duty $80
	mz_note C4, 3
	mz_note G4, 2
	mz_duty $40
	mz_note C5, 3
	mz_note G5, 2
	mz_duty $00
	mz_note C6, 3
	mz_end

Fx14_Ch2:
	mz_env $D1
	mz_duty $80
	mz_note D3, 2
	mz_note G3, 2
	mz_end

Fx15_Ch4:
	mz_env $19
	mz_note C2, 12
	mz_end

Fx16_Ch4:
	mz_env $F1
	mz_note C4, 2
	mz_rest 2
	mz_end

Fx17_Ch2:
	mz_env $F1
	mz_duty $80
	mz_note DS5, 10
	mz_end

Fx18_Ch1:
	mz_env $F2
	mz_duty $80
	mz_arpon 44
	mz_note DS4, 30
	mz_end

Fx19_Ch2:
	mz_env $F1
	mz_duty $80
	mz_note C6, 4
	mz_end

Fx20_Ch1:
	mz_env $F0
	mz_duty $00
	mz_vibon 0, 2, 1
	mz_note A1, 30
	mz_end

Fx21_Ch4:
	mz_drum 13, 15
	mz_end

Fx22_Ch2:
	mz_env $F1
	mz_arpon 45
	mz_note G1, 10
	mz_end

Fx23_Ch4:
	mz_drum 14, 15
	mz_end

Fx24_Ch4:
	mz_drum 12, 50
	mz_end

Fx19_Ch1:
	mz_env $F1
	mz_duty $80
	mz_note G5, 4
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
	dw Seq101	; 101
	dw Seq102	; 102
	dw Seq103	; 103
	dw Seq104	; 104
	dw Seq105	; 105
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
	dw Seq116	; 116
	dw Seq117	; 117
	dw Seq118	; 118
	dw Seq119	; 119
	dw Seq120	; 120
	dw Seq121	; 121
	dw Seq103	; 122
	dw Seq123	; 123
	dw Seq124	; 124
	dw Seq125	; 125
	dw Seq126	; 126
	dw Seq127	; 127
	dw Seq128	; 128
	dw Seq129	; 129
	dw Seq130	; 130
	dw Seq131	; 131

Seq110:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_end

Tune00_Ch3:
	mz_seq 110
	mz_trans 24
	mz_seq 6
	mz_loop 4
	mz_trans 24
	mz_seq 10
	mz_seq 12
	mz_loop 3
	mz_seq 15
	mz_jump Tune00_Ch3

Tune00_Ch1:
	mz_loop 8
	mz_seq 5
	mz_loop 4
	mz_seq 8
	mz_loop 5
	mz_seq 11
	mz_jump Tune00_Ch1

Tune00_Ch2:
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_seq 4
	mz_seq 4
	mz_trans -2
	mz_loop 2
	mz_seq 4
	mz_loop 9
	mz_seq 9
	mz_jump Tune00_Ch2

Tune00_Ch4:
	mz_loop 32
	mz_seq 111
	mz_loop 4
	mz_seq 119
	mz_loop 6
	mz_seq 111
	mz_jump Tune00_Ch4

Seq000:
	mz_manual
	mz_rest 96
	mz_end

Seq001:	; not used by any tune list
	mz_manual
	mz_note CS4, 24
	mz_note E4, 24
	mz_note CS4, 24
	mz_note DS4, 48
	mz_note FS4, 48
	mz_rest 24
	mz_note CS4, 24
	mz_note E4, 24
	mz_note CS4, 24
	mz_note A3, 96
	mz_rest 24
	mz_note CS4, 24
	mz_note E4, 24
	mz_note CS4, 24
	mz_note DS4, 48
	mz_note FS4, 48
	mz_note B3, 192

Seq099:
	mz_manual
	mz_rest 24
	mz_note CS4, 24
	mz_note E4, 24
	mz_note CS4, 24
	mz_note DS4, 48
	mz_note FS4, 48
	mz_rest 24
	mz_note FS4, 24
	mz_note A4, 24
	mz_note FS4, 24
	mz_note CS5, 96
	mz_rest 24
	mz_note CS5, 24
	mz_note E5, 24
	mz_note CS5, 24
	mz_note A5, 48
	mz_note E5, 48
	mz_note FS5, 180
	mz_note FS5, 6
	mz_note FS5, 6
	mz_note GS5, 192
	mz_rest 24
	mz_end

Seq002:	; not used by any tune list
	mz_manual
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 6
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 6
	mz_note A1, 6
	mz_note A1, 6
	mz_note A1, 6
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 12
	mz_note B1, 24
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 12
	mz_note B1, 24
	mz_note B1, 6
	mz_note B1, 6
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 6
	mz_note B1, 6
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 12
	mz_note A1, 24
	mz_note A1, 12
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 6
	mz_note CS2, 6
	mz_note CS2, 6
	mz_note CS2, 6
	mz_note CS2, 24
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note CS2, 24
	mz_note CS2, 12
	mz_note FS1, 24
	mz_note FS1, 6
	mz_note FS1, 6
	mz_note FS1, 6
	mz_note FS1, 6
	mz_note A1, 24
	mz_note A1, 6
	mz_note A1, 6
	mz_note A1, 6
	mz_note A1, 6
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 12
	mz_note B1, 24
	mz_note FS1, 12
	mz_note B1, 24
	mz_note B1, 24
	mz_note B1, 12
	mz_note B1, 24
	mz_note FS1, 12
	mz_note GS1, 24
	mz_note GS1, 24
	mz_note GS1, 12
	mz_note GS1, 24
	mz_note DS1, 12
	mz_note GS1, 24
	mz_note GS1, 24
	mz_note GS1, 12
	mz_note GS1, 24
	mz_note CS2, 6
	mz_note CS2, 6
	mz_end

Seq003:	; not used by any tune list
	mz_manual
	mz_env $D2
	mz_duty $40
	mz_arpon 1
	mz_note CS3, 24
	mz_note CS3, 24
	mz_note CS3, 12
	mz_note CS3, 24
	mz_note CS3, 12
	mz_arpon 2
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 12
	mz_note B2, 24
	mz_note B2, 12
	mz_arpon 1
	mz_note CS3, 24
	mz_note CS3, 24
	mz_note CS3, 12
	mz_note CS3, 24
	mz_note CS3, 12
	mz_arpon 2
	mz_note A2, 24
	mz_note A2, 24
	mz_note A2, 12
	mz_note A2, 24
	mz_note A2, 12
	mz_arpon 1
	mz_note CS3, 24
	mz_note CS3, 24
	mz_note CS3, 12
	mz_note CS3, 24
	mz_note CS3, 12
	mz_arpon 2
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 12
	mz_note B2, 24
	mz_note B2, 12
	mz_arpon 4
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 12
	mz_note B2, 24
	mz_note B2, 12
	mz_arpon 3
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 12
	mz_note B2, 24
	mz_note B2, 12
	mz_arpon 1
	mz_note CS3, 24
	mz_note CS3, 24
	mz_note CS3, 12
	mz_note CS3, 24
	mz_note CS3, 12
	mz_arpon 2
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 12
	mz_note B2, 24
	mz_note B2, 12
	mz_arpon 2
	mz_note A2, 24
	mz_note A2, 24
	mz_note A2, 12
	mz_note A2, 24
	mz_note A2, 12
	mz_arpon 1
	mz_note CS3, 24
	mz_note CS3, 24
	mz_note CS3, 12
	mz_note CS3, 24
	mz_note CS3, 12
	mz_arpon 1
	mz_note CS3, 24
	mz_note CS3, 24
	mz_note CS3, 12
	mz_note CS3, 24
	mz_note CS3, 12
	mz_arpon 1
	mz_note FS3, 24
	mz_note FS3, 24
	mz_arpon 5
	mz_note A3, 24
	mz_note A3, 24
	mz_arpon 2
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 24
	mz_arpon 5
	mz_note A3, 24
	mz_arpon 2
	mz_note B2, 24
	mz_note B2, 24
	mz_note B2, 12
	mz_note B2, 24
	mz_note B2, 12
	mz_arpon 6
	mz_note GS3, 24
	mz_note GS3, 24
	mz_note GS3, 12
	mz_note GS3, 24
	mz_note GS3, 12
	mz_arpon 5
	mz_note GS3, 24
	mz_note GS3, 24
	mz_note GS3, 12
	mz_note GS3, 24
	mz_note GS3, 12
	mz_end

Seq004:
	mz_manual
	mz_env $52
	mz_duty $00
	mz_length 12
	mz_arpon 25
	mz_rest
	mz_note D3
	mz_note A3
	mz_note D3
	mz_note D4
	mz_note D3
	mz_note AS3
	mz_note A3
	mz_end

Seq005:
	mz_manual
	mz_env $D3
	mz_duty $80
	mz_effon 12, 1
	mz_viboff
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 12
	mz_rest 12
	mz_note C1, 24
	mz_note C1, 12
	mz_note C1, 24
	mz_note C1, 12
	mz_note C1, 24
	mz_note C1, 24
	mz_note C1, 12
	mz_note C1, 24
	mz_note C1, 12
	mz_note C1, 12
	mz_rest 12
	mz_end

Seq111:
	mz_length 12
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_drum 0
	mz_drum 5
	mz_end

Seq119:
	mz_length 12
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_manual
	mz_drum 5, 6
	mz_drum 5, 6
	mz_drum 5, 12
	mz_drum 3, 6
	mz_drum 3, 6
	mz_drum 5, 12
	mz_drum 0, 6
	mz_drum 5, 6
	mz_drum 0, 24
	mz_drum 5, 12
	mz_drum 6, 6
	mz_drum 6, 6
	mz_drum 3, 12
	mz_drum 0, 24
	mz_drum 0, 12
	mz_end

Seq006:
	mz_manual
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_vibon 35, 1, 3
	mz_note D2, 192
	mz_note C2, 192
	mz_note D2, 192
	mz_note C2, 192
	mz_note D2, 192
	mz_note E2, 192
	mz_note F2, 180
	mz_note A2, 12
	mz_note G2, 192
	mz_note A2, 192
	mz_note C3, 192
	mz_note D3, 180
	mz_note E3, 12
	mz_note C3, 168
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_env $40
	mz_length 3
	mz_note A1
	mz_note C2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note G2
	mz_note A2
	mz_note B2
	mz_manual
	mz_note C3, 2
	mz_note CS3, 2
	mz_note D3, 188
	mz_note C3, 168
	mz_length 3
	mz_note A1
	mz_note C2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note G2
	mz_note A2
	mz_note B2
	mz_manual
	mz_note C3, 2
	mz_note CS3, 2
	mz_note D3, 188
	mz_note E3, 156
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_env $40
	mz_note G3, 3
	mz_note GS3, 3
	mz_note A3, 6
	mz_note G3, 12
	mz_note F3, 6
	mz_note F3, 3
	mz_note E3, 3
	mz_end

Seq007:	; not used by any tune list
	mz_end

Seq008:
	mz_note D1, 24
	mz_note D1, 24
	mz_rest 12
	mz_note D1, 6
	mz_note D1, 6
	mz_note D1, 6
	mz_note D1, 6
	mz_note D1, 12
	mz_rest 12
	mz_note G1, 24
	mz_note G1, 12
	mz_note G1, 24
	mz_rest 24
	mz_end

Seq009:
	mz_arpon 1
	mz_manual
	mz_note D3, 24
	mz_note D3, 24
	mz_rest 12
	mz_note D3, 6
	mz_note D3, 6
	mz_note D3, 6
	mz_note D3, 6
	mz_note D3, 12
	mz_arpon 5
	mz_rest 12
	mz_note G3, 24
	mz_note G3, 12
	mz_note G3, 24
	mz_rest 24
	mz_end

Seq010:
	mz_env $20
	mz_note D3, 84
	mz_effon 24, 1
	mz_note F1, 6
	mz_note G1, 6
	mz_note A1, 6
	mz_note D2, 6
	mz_rest 48
	mz_effoff
	mz_note B2, 24
	mz_note C3, 9
	mz_note CS3, 3
	mz_end

Seq011:
	mz_duty $80
	mz_manual
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_note D1, 12
	mz_note D1, 24
	mz_end

Seq012:
	mz_manual
	mz_note D5, 192
	mz_note C4, 3
	mz_note CS4, 3
	mz_note D4, 186
	mz_end

Seq013:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_note GS1, 24
	mz_note GS1, 12
	mz_note GS1, 24
	mz_note GS1, 12
	mz_note GS1, 24
	mz_end

Seq014:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_env $D3
	mz_duty $80
	mz_note B1, 192
	mz_end

Seq015:
	mz_vibon 35, 1, 3
	mz_env $D3
	mz_duty $80
	mz_note A2, 12
	mz_note D3, 24
	mz_note D3, 12
	mz_note D3, 12
	mz_note D3, 6
	mz_note D3, 6
	mz_note D3, 6
	mz_note D3, 6
	mz_note D3, 36
	mz_note B2, 24
	mz_note D3, 24
	mz_note G2, 24
	mz_end

Seq016:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_env $D3
	mz_duty $80
	mz_rest 192
	mz_manual
	mz_note CS3, 24
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_end

Seq017:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_vibon 35, 1, 3
	mz_note B2, 2
	mz_note C3, 2
	mz_note CS3, 164
	mz_end

Tune01_Ch1:
	mz_seq 110
	mz_seq 18
	mz_seq 18
	mz_seq 23
	mz_seq 18
	mz_seq 23
	mz_seq 18
	mz_seq 18
	mz_seq 23
	mz_seq 18
	mz_seq 23
	mz_seq 28
	mz_seq 28
	mz_trans 1
	mz_seq 18
	mz_trans 1
	mz_seq 18
	mz_trans 1
	mz_seq 23
	mz_trans 1
	mz_seq 18
	mz_trans 1
	mz_seq 23
	mz_trans -3
	mz_seq 28
	mz_trans 2
	mz_seq 28
	mz_trans -3
	mz_seq 28
	mz_trans 2
	mz_seq 28
	mz_trans -3
	mz_seq 28
	mz_trans 2
	mz_seq 28
	mz_trans -6
	mz_seq 28
	mz_trans -1
	mz_seq 28
	mz_jump Tune01_Ch1

Tune01_Ch2:
	mz_seq 19
	mz_seq 19
	mz_seq 20
	mz_seq 19
	mz_seq 20
	mz_seq 19
	mz_seq 19
	mz_seq 20
	mz_seq 19
	mz_seq 20
	mz_seq 27
	mz_trans 1
	mz_seq 19
	mz_trans 1
	mz_seq 19
	mz_trans 1
	mz_seq 20
	mz_trans 1
	mz_seq 19
	mz_trans 1
	mz_seq 20
	mz_loop 3
	mz_seq 30
	mz_seq 31
	mz_jump Tune01_Ch2

Tune01_Ch3:
	mz_seq 33
	mz_trans 12
	mz_seq 21
	mz_trans 12
	mz_seq 24
	mz_seq 22
	mz_seq 22
	mz_trans 12
	mz_seq 21
	mz_trans 12
	mz_seq 24
	mz_seq 29
	mz_trans 13
	mz_seq 21
	mz_trans 13
	mz_seq 24
	mz_trans 12
	mz_seq 32
	mz_jump Tune01_Ch3

Tune01_Ch4:
	mz_seq 26
	mz_seq 26
	mz_seq 120
	mz_seq 26
	mz_seq 120
	mz_seq 26
	mz_seq 26
	mz_seq 120
	mz_seq 26
	mz_seq 120
	mz_seq 26
	mz_seq 26
	mz_seq 26
	mz_seq 120
	mz_seq 26
	mz_seq 120
	mz_loop 7
	mz_seq 25
	mz_seq 121
	mz_jump Tune01_Ch4

Seq018:
	mz_env $D2
	mz_duty $80
	mz_manual
	mz_effon 12, 2
	mz_note G1, 16
	mz_note F1, 16
	mz_note G1, 16
	mz_note F1, 8
	mz_note G1, 16
	mz_note AS1, 8
	mz_note G1, 16
	mz_note G1, 16
	mz_note F1, 16
	mz_note G1, 16
	mz_note D1, 8
	mz_note F1, 8
	mz_note G1, 8
	mz_note F1, 8
	mz_note AS1, 4
	mz_note AS1, 4
	mz_note G1, 8
	mz_end

Seq019:
	mz_manual
	mz_duty $00
	mz_env $75
	mz_rest 32
	mz_arpon 10
	mz_note G3, 40
	mz_arpon 5
	mz_note F3, 56
	mz_arpon 10
	mz_note G3, 48
	mz_arpon 4
	mz_note F3, 16
	mz_end

Seq020:
	mz_rest 32
	mz_arpon 10
	mz_note G3, 40
	mz_arpon 5
	mz_note F3, 56
	mz_arpon 4
	mz_note C3, 24
	mz_note D3, 40
	mz_end

Seq021:
	mz_manual
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_rest 8
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_note G3, 8
	mz_note AS3, 8
	mz_note G3, 8
	mz_note C4, 8
	mz_note D4, 8
	mz_note G4, 8
	mz_rest 8
	mz_note F4, 8
	mz_rest 8
	mz_note G4, 8
	mz_rest 8
	mz_note F4, 8
	mz_note AS4, 8
	mz_rest 8
	mz_note AS4, 8
	mz_note G4, 8
	mz_rest 8
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_rest 8
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_note G3, 8
	mz_note AS3, 8
	mz_note G3, 8
	mz_note AS3, 4
	mz_note C4, 4
	mz_note D4, 8
	mz_note F4, 8
	mz_rest 8
	mz_note F4, 8
	mz_note E4, 8
	mz_rest 8
	mz_note E4, 8
	mz_note D4, 8
	mz_rest 24
	mz_note D3, 8
	mz_note FS3, 8
	mz_end

Seq022:
	mz_manual
	mz_rest 96
	mz_end

Seq023:
	mz_note G1, 16
	mz_note F1, 16
	mz_note G1, 16
	mz_note F1, 8
	mz_note G1, 16
	mz_note AS1, 8
	mz_note G1, 16
	mz_note C1, 16
	mz_note C1, 16
	mz_note C1, 16
	mz_note C1, 8
	mz_note D1, 40
	mz_end

Seq024:
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_rest 8
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_note G3, 8
	mz_note AS3, 8
	mz_note G3, 8
	mz_note C4, 8
	mz_note D4, 8
	mz_note G4, 8
	mz_rest 8
	mz_note F4, 8
	mz_rest 8
	mz_note G4, 8
	mz_rest 8
	mz_note F4, 8
	mz_note D4, 8
	mz_rest 8
	mz_note F4, 8
	mz_note C4, 8
	mz_rest 8
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_rest 8
	mz_note G3, 8
	mz_rest 8
	mz_note F3, 8
	mz_note G3, 8
	mz_note AS3, 8
	mz_note G3, 8
	mz_note AS3, 4
	mz_note C4, 4
	mz_note D4, 8
	mz_note F4, 8
	mz_rest 8
	mz_note F4, 8
	mz_note E4, 8
	mz_rest 8
	mz_note E4, 8
	mz_note FS4, 8
	mz_rest 40
	mz_end

Seq025:
	mz_manual
	mz_drum 0, 16
	mz_drum 5, 16
	mz_drum 1, 16
	mz_drum 5, 8
	mz_drum 5, 8
	mz_drum 0, 8
	mz_drum 1, 8
	mz_drum 0, 16
	mz_end

Seq026:
	mz_length 16
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_length 4
	mz_drum 6
	mz_rest
	mz_drum 6
	mz_drum 6
	mz_length 8
	mz_drum 0
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_length 16
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_length 4
	mz_drum 6
	mz_rest
	mz_drum 6
	mz_drum 6
	mz_length 8
	mz_drum 5
	mz_drum 0
	mz_drum 1
	mz_drum 5
	mz_end

Seq120:
	mz_length 16
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_length 4
	mz_drum 6
	mz_rest
	mz_drum 6
	mz_drum 6
	mz_length 8
	mz_drum 0
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_length 8
	mz_drum 0
	mz_drum 6
	mz_drum 6
	mz_drum 0
	mz_drum 1
	mz_drum 6
	mz_drum 1
	mz_manual
	mz_drum 0, 40
	mz_end

Seq121:
	mz_length 8
	mz_drum 0
	mz_drum 6
	mz_drum 6
	mz_drum 0
	mz_drum 6
	mz_drum 6
	mz_drum 1
	mz_manual
	mz_drum 0, 40
	mz_end

Seq027:
	mz_rest 16
	mz_rest 16
	mz_arpon 5
	mz_note DS3, 24
	mz_rest 16
	mz_arpon 2
	mz_note DS2, 24
	mz_rest 32
	mz_arpon 5
	mz_note DS3, 24
	mz_rest 24
	mz_arpon 4
	mz_note DS3, 16
	mz_end

Seq028:
	mz_note DS1, 16
	mz_note DS1, 16
	mz_note DS1, 16
	mz_note DS1, 8
	mz_note DS1, 16
	mz_note DS1, 8
	mz_note DS1, 16
	mz_end

Seq029:
	mz_effoff
	mz_vibon 35, 1, 3
	mz_env $40
	mz_note G5, 80
	mz_note GS5, 16
	mz_note AS5, 96
	mz_note A5, 3
	mz_note AS5, 3
	mz_note B5, 186
	mz_env $20
	mz_viboff
	mz_arpon 21
	mz_end

Seq030:
	mz_rest 32
	mz_arpon 1
	mz_note C3, 24
	mz_rest 16
	mz_arpon 1
	mz_note C3, 24
	mz_rest 32
	mz_arpon 5
	mz_note F3, 24
	mz_rest 24
	mz_arpon 5
	mz_note F3, 16
	mz_end

Seq031:
	mz_rest 32
	mz_arpon 11
	mz_note A2, 24
	mz_rest 16
	mz_arpon 11
	mz_note A2, 24
	mz_rest 32
	mz_arpon 16
	mz_note D3, 24
	mz_rest 24
	mz_arpon 12
	mz_note D3, 16
	mz_end

Seq032:
	mz_env $40
	mz_wave $06,$78,$9A,$BC,$DC,$BA,$98,$76,$54,$32,$10,$00,$12,$34,$56,$78
	mz_arpoff
	mz_effoff
	mz_vibon 15, 1, 3
	mz_note C4, 80
	mz_note C4, 8
	mz_note DS4, 8
	mz_note F4, 48
	mz_note F4, 8
	mz_note G4, 8
	mz_note GS4, 3
	mz_note A4, 5
	mz_rest 8
	mz_note G4, 8
	mz_note F4, 8
	mz_note C4, 80
	mz_note FS4, 3
	mz_note G4, 13
	mz_note F4, 96
	mz_note C4, 80
	mz_note C4, 8
	mz_note DS4, 8
	mz_note F4, 48
	mz_note F4, 8
	mz_note G4, 8
	mz_note GS4, 3
	mz_note A4, 5
	mz_rest 8
	mz_note G4, 8
	mz_note F4, 8
	mz_note E4, 80
	mz_note C4, 16
	mz_note CS4, 3
	mz_note D4, 45
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_note D4, 8
	mz_note E4, 8
	mz_note F4, 3
	mz_note FS4, 5
	mz_rest 8
	mz_note E4, 8
	mz_note FS4, 8
	mz_end

Seq033:
	mz_manual
	mz_vibon 10, 1, 3
	mz_env $40
	mz_wave $66,$99,$BB,$DD,$CC,$AA,$88,$66,$44,$66,$00,$12,$11,$33,$44,$55
	mz_note G5, 164
	mz_env $20
	mz_effon 12, 2
	mz_length 4
	mz_note F3
	mz_note G3
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note E4
	mz_note FS4
	mz_end

Seq034:
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 4, 16
	mz_drum 0, 8
	mz_drum 0, 16
	mz_drum 5, 16
	mz_drum 0, 16
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 4, 16
	mz_drum 6, 4
	mz_drum 6, 4
	mz_length 8
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_manual
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 4, 16
	mz_drum 0, 8
	mz_drum 0, 16
	mz_drum 5, 16
	mz_drum 0, 16
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 4, 16
	mz_drum 6, 4
	mz_drum 6, 4
	mz_length 8
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_manual
	mz_drum 6, 2
	mz_drum 6, 2
	mz_drum 6, 2
	mz_drum 6, 2
	mz_drum 6, 8
	mz_manual
	mz_end

Tune02_Ch1:
	mz_seq 110
	mz_loop 8
	mz_seq 35
	mz_seq 39
	mz_loop 5
	mz_seq 35
	mz_seq 47
	mz_seq 35
	mz_seq 46
	mz_loop 2
	mz_trans -2
	mz_seq 35
	mz_loop 2
	mz_trans -1
	mz_seq 35
	mz_jump Tune02_Ch1

Tune02_Ch3:
	mz_loop 3
	mz_seq 36
	mz_seq 42
	mz_seq 40
	mz_seq 36
	mz_seq 42
	mz_trans 12
	mz_seq 44
	mz_trans -2
	mz_seq 36
	mz_trans -1
	mz_seq 36
	mz_jump Tune02_Ch3

Tune02_Ch2:
	mz_loop 8
	mz_seq 38
	mz_trans -12
	mz_loop 2
	mz_seq 37
	mz_seq 41
	mz_loop 8
	mz_seq 38
	mz_seq 43
	mz_seq 43
	mz_seq 48
	mz_seq 43
	mz_seq 43
	mz_seq 43
	mz_seq 45
	mz_jump Tune02_Ch2

Tune02_Ch4:
	mz_loop 16
	mz_seq 112
	mz_seq 34
	mz_loop 8
	mz_seq 112
	mz_seq 101
	mz_seq 101
	mz_seq 102
	mz_seq 101
	mz_seq 101
	mz_seq 101
	mz_seq 102
	mz_seq 101
	mz_loop 8
	mz_seq 112
	mz_jump Tune02_Ch4

Seq112:
	mz_manual
	mz_drum 0, 24
	mz_drum 4, 16
	mz_drum 0, 8
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 4, 16
	mz_drum 5, 8
	mz_end

Seq101:
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 0, 16
	mz_drum 0, 8
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 0, 16
	mz_drum 5, 8
	mz_end

Seq102:
	mz_drum 0, 16
	mz_drum 5, 6
	mz_rest 2
	mz_drum 0, 16
	mz_drum 0, 8
	mz_drum 0, 8
	mz_drum 6, 4
	mz_drum 6, 4
	mz_drum 0, 16
	mz_drum 0, 16
	mz_end

Seq035:
	mz_manual
	mz_env $D2
	mz_duty $80
	mz_vibon 8, 2, 2
	mz_effon 12, 1
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 8
	mz_note A1, 4
	mz_note A1, 4
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 4
	mz_note A1, 4
	mz_note A1, 8
	mz_end

Seq036:
	mz_manual
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_vibon 35, 1, 3
	mz_note A4, 168
	mz_note C5, 1
	mz_note CS5, 1
	mz_note D5, 6
	mz_note C5, 8
	mz_note D5, 8
	mz_note E5, 168
	mz_note D5, 8
	mz_note C5, 8
	mz_note G4, 8
	mz_end

Seq037:
	mz_manual
	mz_env $66
	mz_duty $80
	mz_vibon 8, 1, 3
	mz_note A4, 8
	mz_rest 16
	mz_note C4, 8
	mz_note A3, 8
	mz_note C4, 8
	mz_note D4, 24
	mz_rest 8
	mz_note C4, 8
	mz_note D4, 8
	mz_note E4, 96
	mz_rest 24
	mz_note D4, 8
	mz_note C4, 8
	mz_note D4, 8
	mz_note E4, 24
	mz_rest 8
	mz_note D4, 8
	mz_note C4, 8
	mz_note A3, 96
	mz_end

Seq038:
	mz_env $A1
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_effon 12, 2
	mz_length 8
	mz_note A1
	mz_note E2
	mz_note A2
	mz_note A3
	mz_note E2
	mz_note A2
	mz_note A1
	mz_note E2
	mz_note A2
	mz_note D2
	mz_arpon 13
	mz_note E2
	mz_note A2
	mz_vibon 35, 1, 3
	mz_end

Seq039:
	mz_arpon 8
	mz_note A1, 24
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 8
	mz_note F1, 16
	mz_note F1, 16
	mz_note F1, 16
	mz_env $D6
	mz_note D1, 96
	mz_env $D2
	mz_note A1, 24
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 8
	mz_note F1, 16
	mz_note F1, 16
	mz_note F1, 16
	mz_env $D6
	mz_note G1, 72
	mz_env $D2
	mz_note G1, 8
	mz_note G1, 8
	mz_note G1, 8
	mz_end

Seq040:
	mz_env $40
	mz_note A5, 168
	mz_note D5, 8
	mz_note F5, 8
	mz_note G5, 8
	mz_note A5, 84
	mz_note G5, 84
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_note C5, 8
	mz_note B4, 8
	mz_note G4, 8
	mz_end

Seq041:
	mz_env $66
	mz_duty $80
	mz_arpon 10
	mz_note A3, 24
	mz_note A3, 24
	mz_arpon 4
	mz_note F3, 24
	mz_note F3, 12
	mz_arpon 11
	mz_note D3, 108
	mz_arpon 10
	mz_note A3, 24
	mz_note A3, 24
	mz_arpon 4
	mz_note F3, 24
	mz_note F3, 12
	mz_arpon 4
	mz_note G3, 108
	mz_end

Seq042:
	mz_vibon 35, 1, 3
	mz_note A4, 168
	mz_note C5, 1
	mz_note CS5, 1
	mz_note D5, 6
	mz_note C5, 8
	mz_note D5, 8
	mz_note E5, 168
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_note C5, 8
	mz_note E5, 8
	mz_note G5, 8
	mz_end

Seq043:
	mz_env $47
	mz_duty $80
	mz_effoff
	mz_length 8
	mz_vibon 35, 1, 3
	mz_note A3
	mz_note E4
	mz_note A4
	mz_note D4
	mz_note E4
	mz_note A4
	mz_note A3
	mz_note E4
	mz_note A4
	mz_note D4
	mz_note E4
	mz_note A4
	mz_end

Seq044:
	mz_vibon 8, 2, 2
	mz_note GS4, 3
	mz_note A4, 21
	mz_rest 8
	mz_note G4, 8
	mz_note E4, 8
	mz_note FS4, 3
	mz_note G4, 21
	mz_rest 8
	mz_note E4, 8
	mz_note D4, 8
	mz_note DS4, 3
	mz_note E4, 8
	mz_rest 5
	mz_note D4, 8
	mz_note C4, 16
	mz_note A3, 40
	mz_note E3, 8
	mz_note G3, 8
	mz_note GS3, 3
	mz_note A3, 21
	mz_rest 8
	mz_note G3, 8
	mz_note A3, 8
	mz_note AS3, 3
	mz_note B3, 21
	mz_rest 8
	mz_note E3, 8
	mz_note GS3, 8
	mz_note A3, 72
	mz_note C4, 8
	mz_note E4, 8
	mz_note G4, 8
	mz_note GS4, 3
	mz_note A4, 21
	mz_rest 8
	mz_note G4, 8
	mz_note E4, 8
	mz_note FS4, 3
	mz_note G4, 21
	mz_rest 8
	mz_note E4, 8
	mz_note D4, 8
	mz_note DS4, 3
	mz_note E4, 5
	mz_rest 8
	mz_note CS4, 3
	mz_note D4, 5
	mz_rest 8
	mz_note B3, 3
	mz_note C4, 5
	mz_rest 8
	mz_note GS3, 3
	mz_note A3, 29
	mz_note E3, 8
	mz_note G3, 8
	mz_note GS3, 3
	mz_note A3, 21
	mz_rest 8
	mz_note G3, 8
	mz_note A3, 8
	mz_note B3, 3
	mz_note C4, 21
	mz_rest 8
	mz_note A3, 8
	mz_note C4, 8
	mz_note CS4, 3
	mz_note D4, 45
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_note FS3, 48
	mz_end

Seq045:
	mz_note A3
	mz_note E4
	mz_note A4
	mz_note A4
	mz_note E5
	mz_note A5
	mz_note C3
	mz_note G4
	mz_note C5
	mz_rest
	mz_note G3
	mz_note C4
	mz_note D3
	mz_note A3
	mz_note D3
	mz_duty $40
	mz_manual
	mz_env $82
	mz_arpon 16
	mz_note D2, 8
	mz_note D2, 8
	mz_note D2, 8
	mz_arpon 12
	mz_note D3, 24
	mz_note D3, 8
	mz_note D3, 8
	mz_note D3, 8
	mz_duty $80
	mz_env $97
	mz_arpon 10
	mz_note G2, 192
	mz_note G2, 192
	mz_arpon 4
	mz_note DS2, 12
	mz_arpon 10
	mz_note GS2, 12
	mz_rest 12
	mz_note GS2, 156
	mz_note GS2, 192
	mz_end

Seq046:
	mz_note A1, 24
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 8
	mz_note C2, 8
	mz_note C2, 4
	mz_note C2, 4
	mz_note C2, 16
	mz_note C2, 16
	mz_note D2, 24
	mz_note D2, 8
	mz_note D2, 4
	mz_note D2, 4
	mz_note D2, 8
	mz_note D2, 24
	mz_note D1, 8
	mz_note D1, 8
	mz_note D1, 8
	mz_end

Seq047:
	mz_note A1, 24
	mz_note A1, 24
	mz_rest 8
	mz_note E1, 4
	mz_note E1, 4
	mz_note E1, 16
	mz_note E1, 16
	mz_note A1, 24
	mz_note A1, 24
	mz_note A1, 8
	mz_note A1, 4
	mz_note A1, 4
	mz_note A1, 8
	mz_note A1, 8
	mz_note A1, 4
	mz_note A1, 4
	mz_note A1, 8
	mz_end

Seq048:
	mz_note A3
	mz_note E4
	mz_note A4
	mz_note A5
	mz_note E4
	mz_note A4
	mz_note E3
	mz_note B3
	mz_note E4
	mz_note E5
	mz_note B3
	mz_note E4
	mz_end

Tune03_Ch3:
	mz_seq 110
	mz_seq 52
	mz_seq 54
	mz_seq 55
	mz_seq 56
	mz_loop 4
	mz_seq 61
	mz_loop 3
	mz_trans 1
	mz_seq 61
	mz_seq 63
	mz_seq 66
	mz_jump Tune03_Ch3

Tune03_Ch2:
	mz_loop 8
	mz_seq 50
	mz_trans 1
	mz_loop 8
	mz_seq 50
	mz_loop 16
	mz_seq 53
	mz_seq 58
	mz_seq 60
	mz_loop 4
	mz_seq 62
	mz_loop 3
	mz_trans 1
	mz_seq 62
	mz_seq 64
	mz_loop 8
	mz_seq 53
	mz_loop 8
	mz_trans 1
	mz_seq 53
	mz_jump Tune03_Ch2

Tune03_Ch1:
	mz_loop 4
	mz_seq 49
	mz_loop 8
	mz_trans 1
	mz_seq 49
	mz_trans 0
	mz_seq 57
	mz_trans 4
	mz_seq 57
	mz_seq 59
	mz_loop 2
	mz_trans 3
	mz_seq 49
	mz_trans 4
	mz_seq 49
	mz_trans 0
	mz_seq 65
	mz_loop 2
	mz_trans 1
	mz_seq 49
	mz_loop 2
	mz_trans 2
	mz_seq 49
	mz_jump Tune03_Ch1

Tune03_Ch4:
	mz_loop 8
	mz_seq 113
	mz_loop 16
	mz_seq 122
	mz_loop 6
	mz_seq 123
	mz_seq 124
	mz_loop 4
	mz_seq 125
	mz_loop 8
	mz_seq 122
	mz_jump Tune03_Ch4

Seq103:
	mz_length 7
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 0
	mz_drum 1
	mz_drum 5
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 0
	mz_drum 1
	mz_drum 5
	mz_drum 0
	mz_drum 5
	mz_end

Seq123:
	mz_manual
	mz_drum 0, 14
	mz_drum 5, 7
	mz_drum 0, 14
	mz_drum 5, 7
	mz_drum 0, 7
	mz_drum 5, 7
	mz_length 7
	mz_drum 5
	mz_manual
	mz_drum 5, 6
	mz_drum 6, 3
	mz_drum 6, 3
	mz_drum 6, 3
	mz_drum 6, 3
	mz_drum 6, 3
	mz_drum 1, 14
	mz_drum 0, 7
	mz_drum 0, 7
	mz_end

Seq124:
	mz_manual
	mz_drum 0, 14
	mz_drum 5, 7
	mz_drum 0, 14
	mz_drum 5, 7
	mz_drum 0, 7
	mz_drum 5, 7
	mz_length 7
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_manual
	mz_drum 1, 14
	mz_drum 0, 7
	mz_drum 0, 7
	mz_length 7
	mz_drum 0
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 0
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 1
	mz_drum 1
	mz_manual
	mz_drum 0, 14
	mz_manual
	mz_end

Seq125:
	mz_length 7
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 1
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 1
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 1
	mz_drum 5
	mz_drum 5
	mz_drum 5
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 1
	mz_drum 5
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_end

Seq113:
	mz_length 7
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_end

Seq114:	; not used by any tune list
	mz_length 7
	mz_drum 0
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 0
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_drum 6
	mz_end

Seq049:
	mz_length 7
	mz_effon 12, 1
	mz_duty $80
	mz_env $D7
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_note E1
	mz_env $D3
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_note E1
	mz_env $D3
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_env $B7
	mz_note E1
	mz_env $D3
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_env $D7
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_note E1
	mz_env $D3
	mz_note D1
	mz_env $B1
	mz_note D1
	mz_env $D7
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_note E1
	mz_env $D3
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_note E1
	mz_env $D3
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_env $D7
	mz_note E1
	mz_env $D7
	mz_note G1
	mz_env $B1
	mz_note E1
	mz_env $D3
	mz_note E1
	mz_env $B1
	mz_note E1
	mz_env $B1
	mz_note G1
	mz_env $D3
	mz_note B1
	mz_note D1
	mz_end

Seq050:
	mz_manual
	mz_env $43
	mz_viboff
	mz_duty $80
	mz_arpoff
	mz_note E5, 7
	mz_rest 14
	mz_note E5, 7
	mz_rest 14
	mz_note E5, 7
	mz_rest 7
	mz_note E5, 5
	mz_rest 2
	mz_note E5, 5
	mz_rest 9
	mz_note E5, 7
	mz_rest 7
	mz_rest 7
	mz_note E5, 7
	mz_rest 7
	mz_end

Seq051:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_note F6, 7
	mz_rest 14
	mz_note F6, 7
	mz_rest 14
	mz_note F6, 7
	mz_rest 7
	mz_note F6, 7
	mz_note F6, 7
	mz_rest 7
	mz_note F6, 7
	mz_rest 7
	mz_rest 7
	mz_note F6, 7
	mz_rest 7
	mz_end

Seq052:
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_vibon 15, 1, 3
	mz_manual
	mz_note E4, 112
	mz_note G4, 112
	mz_note A4, 42
	mz_note B4, 42
	mz_note D5, 140
	mz_env $40
	mz_note E5, 112
	mz_note G5, 112
	mz_note G5, 3
	mz_note GS5, 3
	mz_note A5, 36
	mz_note G5, 42
	mz_note E5, 140
	mz_end

Seq053:
	mz_env $53
	mz_duty $40
	mz_arpon 1
	mz_note F3, 7
	mz_rest 14
	mz_note F3, 7
	mz_rest 14
	mz_arpon 1
	mz_note F3, 7
	mz_rest 7
	mz_end

Seq054:
	mz_env $20
	mz_note F4, 112
	mz_note GS4, 112
	mz_note AS4, 42
	mz_note C5, 42
	mz_note DS5, 140
	mz_env $40
	mz_note F5, 112
	mz_note GS5, 112
	mz_note GS5, 3
	mz_note A5, 3
	mz_note AS5, 36
	mz_note GS5, 42
	mz_note F5, 98
	mz_env $40
	mz_effon 24, 1
	mz_length 7
	mz_note F4
	mz_note GS4
	mz_note AS4
	mz_note GS4
	mz_note C5
	mz_note DS5
	mz_manual
	mz_end

Seq055:
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_note F5, 7
	mz_rest 105
	mz_note DS5, 7
	mz_rest 35
	mz_note C5, 7
	mz_rest 35
	mz_note DS5, 7
	mz_rest 21
	mz_note F5, 7
	mz_rest 175
	mz_length 7
	mz_note C5
	mz_note DS5
	mz_note AS5
	mz_note GS4
	mz_note F5
	mz_note DS5
	mz_manual
	mz_note F5, 7
	mz_rest 105
	mz_note DS5, 7
	mz_rest 35
	mz_note C5, 7
	mz_rest 35
	mz_note GS5, 7
	mz_rest 21
	mz_note F5, 7
	mz_rest 175
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_env $40
	mz_effoff
	mz_arpoff
	mz_note F4, 7
	mz_note GS4, 7
	mz_note AS4, 7
	mz_note C5, 7
	mz_note DS5, 7
	mz_note E5, 7
	mz_end

Seq056:
	mz_env $40
	mz_arpon 17
	mz_note F5, 224
	mz_arpon 18
	mz_note E5, 224
	mz_arpon 19
	mz_note F5, 168
	mz_arpon 18
	mz_note E5, 56
	mz_arpon 17
	mz_note FS5, 196
	mz_arpoff
	mz_vibon 35, 1, 3
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_effon 24, 1
	mz_length 7
	mz_note FS3
	mz_note A3
	mz_note C4
	mz_note E4
	mz_end

Seq057:
	mz_manual
	mz_effon 12, 2
	mz_vibon 8, 2, 2
	mz_note F1, 28
	mz_note F1, 14
	mz_note F1, 42
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 28
	mz_note F1, 14
	mz_note F1, 42
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 7
	mz_end

Seq058:
	mz_manual
	mz_duty $80
	mz_env $75
	mz_arpon 10
	mz_note F3, 42
	mz_note F3, 42
	mz_note F3, 7
	mz_note F3, 7
	mz_note F3, 14
	mz_note F3, 42
	mz_note F3, 42
	mz_note F3, 7
	mz_note F3, 7
	mz_note F3, 14
	mz_arpon 11
	mz_note A2, 42
	mz_note A2, 42
	mz_note A2, 7
	mz_note A2, 7
	mz_note A2, 14
	mz_note A2, 42
	mz_note A2, 42
	mz_note A2, 7
	mz_note A2, 7
	mz_note A2, 14
	mz_end

Seq059:
	mz_note F1, 28
	mz_note F1, 14
	mz_note F1, 42
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 7
	mz_note F1, 28
	mz_note F1, 14
	mz_note E1, 28
	mz_note E1, 42
	mz_note D1, 28
	mz_note D1, 14
	mz_note D1, 42
	mz_note D1, 7
	mz_note D1, 7
	mz_note D1, 7
	mz_note D1, 7
	mz_note FS1, 28
	mz_note FS1, 7
	mz_note FS1, 7
	mz_note FS1, 7
	mz_note FS1, 7
	mz_length 7
	mz_effon 12, 1
	mz_env $D7
	mz_note FS1
	mz_env $B1
	mz_note FS1
	mz_note FS1
	mz_env $D7
	mz_note FS1
	mz_rest
	mz_env $B1
	mz_note FS1
	mz_note FS1
	mz_note FS1
	mz_end

Seq060:
	mz_arpon 5
	mz_note F3, 42
	mz_note F3, 42
	mz_note F3, 7
	mz_note F3, 7
	mz_note F3, 14
	mz_note F3, 42
	mz_arpon 15
	mz_note C3, 28
	mz_note C3, 42
	mz_arpon 4
	mz_env $77
	mz_note D3, 70
	mz_note D3, 42
	mz_arpon 12
	mz_note D3, 112
	mz_end

Seq061:
	mz_length 7
	mz_note G4
	mz_note F4
	mz_note G4
	mz_note AS4
	mz_note C5
	mz_rest
	mz_note AS4
	mz_note C5
	mz_note D5
	mz_note C5
	mz_note F5
	mz_note G5
	mz_rest
	mz_note D4
	mz_note F4
	mz_note FS4
	mz_end

Seq062:
	mz_arpon 10
	mz_env $81
	mz_duty $00
	mz_length 7
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_rest
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_rest
	mz_note G3
	mz_arpon 10
	mz_note G3
	mz_note G3
	mz_note G3
	mz_end

Seq063:
	mz_env $20
	mz_manual
	mz_note C5, 84
	mz_effoff
	mz_note C4, 14
	mz_note E4, 14
	mz_end

Seq064:
	mz_arpon 4
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_rest
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_note C3
	mz_rest
	mz_note C3
	mz_arpon 4
	mz_note C3
	mz_note C3
	mz_note C3
	mz_manual
	mz_end

Seq065:
	mz_env $D3
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_note GS1
	mz_env $D3
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_note GS1
	mz_env $D3
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_env $D3
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_env $D3
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_note GS1
	mz_env $D3
	mz_note GS1
	mz_env $A1
	mz_note GS1
	mz_env $D3
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_note C2
	mz_env $D3
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_note C2
	mz_env $D3
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_env $D3
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_env $D3
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_env $A1
	mz_note C2
	mz_env $D3
	mz_note C2
	mz_note C2
	mz_end

Seq066:
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_vibon 35, 1, 3
	mz_note F4, 84
	mz_note F4, 14
	mz_note GS4, 14
	mz_note AS4, 42
	mz_note C5, 42
	mz_note GS4, 28
	mz_note DS5, 14
	mz_note F5, 14
	mz_rest 14
	mz_note F5, 182
	mz_env $40
	mz_note FS5, 84
	mz_note FS5, 14
	mz_note A5, 14
	mz_note B5, 42
	mz_note CS6, 42
	mz_note A5, 28
	mz_note FS5, 224
	mz_end

Tune04_Ch3:
	mz_seq 110
	mz_seq 70
	mz_seq 70
	mz_trans -12
	mz_loop 2
	mz_seq 70
	mz_loop 4
	mz_seq 69
	mz_trans -12
	mz_seq 72
	mz_trans -11
	mz_seq 72
	mz_seq 78
	mz_seq 70
	mz_trans -12
	mz_seq 70
	mz_loop 4
	mz_seq 69
	mz_seq 79
	mz_seq 78
	mz_seq 83
	mz_trans 1
	mz_seq 83
	mz_seq 86
	mz_seq 89
	mz_trans 1
	mz_seq 89
	mz_seq 92
	mz_jump Tune04_Ch3

Tune04_Ch2:
	mz_loop 8
	mz_seq 67
	mz_loop 5
	mz_seq 71
	mz_loop 6
	mz_trans 1
	mz_seq 71
	mz_seq 74
	mz_seq 77
	mz_loop 4
	mz_seq 67
	mz_loop 3
	mz_seq 71
	mz_seq 81
	mz_loop 4
	mz_trans 1
	mz_seq 71
	mz_seq 74
	mz_loop 4
	mz_seq 71
	mz_loop 4
	mz_trans 1
	mz_seq 71
	mz_seq 84
	mz_loop 14
	mz_seq 87
	mz_loop 16
	mz_trans 1
	mz_seq 87
	mz_jump Tune04_Ch2

Tune04_Ch1:
	mz_loop 13
	mz_seq 68
	mz_loop 6
	mz_trans 1
	mz_seq 68
	mz_loop 2
	mz_seq 75
	mz_seq 76
	mz_trans -5
	mz_seq 68
	mz_loop 6
	mz_seq 68
	mz_loop 3
	mz_seq 68
	mz_seq 80
	mz_loop 4
	mz_trans 1
	mz_seq 68
	mz_loop 2
	mz_seq 75
	mz_seq 76
	mz_trans -5
	mz_seq 68
	mz_loop 4
	mz_seq 68
	mz_loop 4
	mz_trans 1
	mz_seq 68
	mz_seq 85
	mz_loop 7
	mz_seq 88
	mz_loop 8
	mz_trans 1
	mz_seq 88
	mz_jump Tune04_Ch1

Tune04_Ch4:
	mz_seq 0
	mz_jump Tune04_Ch4

Seq067:
	mz_manual
	mz_arpoff
	mz_env $91
	mz_duty $00
	mz_note G2, 16
	mz_note D3, 8
	mz_note G2, 8
	mz_note F3, 8
	mz_note G3, 8
	mz_note G2, 8
	mz_note D3, 16
	mz_note G2, 8
	mz_note F3, 8
	mz_note G3, 8
	mz_end

Seq068:
	mz_manual
	mz_env $D1
	mz_duty $80
	mz_length 8
	mz_effon 12, 1
	mz_note G2
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G2
	mz_note G1
	mz_note G1
	mz_note G2
	mz_note G1
	mz_note G1
	mz_note G2
	mz_note G1
	mz_end

Seq069:
	mz_manual
	mz_env $40
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_arpon 1
	mz_note G4, 56
	mz_arpon 4
	mz_note F4, 40
	mz_vibon 15, 1, 3
	mz_env $20
	mz_end

Seq070:
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_viboff
	mz_length 4
	mz_note G6
	mz_rest
	mz_rest
	mz_rest
	mz_note G6
	mz_rest
	mz_note G6
	mz_rest
	mz_note G6
	mz_rest
	mz_note G6
	mz_rest
	mz_rest
	mz_rest
	mz_note G6
	mz_rest
	mz_rest
	mz_rest
	mz_note G6
	mz_rest
	mz_note G6
	mz_rest
	mz_rest
	mz_rest
	mz_end

Seq071:
	mz_manual
	mz_env $91
	mz_duty $40
	mz_effon 12, 2
	mz_note G2, 16
	mz_note D3, 8
	mz_note G2, 8
	mz_note F3, 8
	mz_note G3, 8
	mz_note G2, 8
	mz_note F2, 16
	mz_note G2, 8
	mz_note F3, 8
	mz_note G3, 8
	mz_end

Seq072:
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_effon 12, 1
	mz_note FS5, 3
	mz_note G5, 45
	mz_note G5, 4
	mz_rest 4
	mz_note G5, 4
	mz_rest 4
	mz_note A5, 3
	mz_note AS5, 13
	mz_note F5, 8
	mz_rest 8
	mz_note FS5, 3
	mz_note G5, 45
	mz_note G5, 8
	mz_note AS5, 8
	mz_note B5, 3
	mz_note C6, 5
	mz_note AS5, 8
	mz_note D6, 8
	mz_note F6, 8
	mz_note A6, 3
	mz_note AS6, 5
	mz_note G6, 8
	mz_rest 8
	mz_note G6, 24
	mz_note G6, 8
	mz_note AS6, 8
	mz_note G6, 16
	mz_note F6, 16
	mz_note D6, 48
	mz_note D6, 8
	mz_note E6, 3
	mz_note F6, 5
	mz_note C6, 16
	mz_note AS5, 16
	mz_note FS5, 3
	mz_note G5, 93
	mz_end

Seq073:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_rest 96
	mz_end

Seq074:
	mz_env $87
	mz_duty $80
	mz_arpon 10
	mz_note C3, 56
	mz_arpon 1
	mz_note G2, 40
	mz_arpon 10
	mz_note C3, 96
	mz_arpon 1
	mz_note A2, 56
	mz_arpon 11
	mz_note E2, 40
	mz_arpon 2
	mz_note D2, 96
	mz_arpoff
	mz_end

Seq115:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_drum 6, 8
	mz_drum 6, 8
	mz_drum 6, 8
	mz_drum 6, 8
	mz_env $D3
	mz_duty $80
	mz_vibon 35, 1, 3
	mz_note D5, 16
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_note F2, 8
	mz_note F2, 8
	mz_note F2, 8
	mz_note F2, 8
	mz_note F2, 4
	mz_note F2, 4
	mz_note F2, 4
	mz_note F2, 4
	mz_end

Seq116:	; not used by any tune list
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_length 8
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_end

Seq117:	; not used by any tune list
	mz_length 8
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_length 4
	mz_note F2
	mz_note F2
	mz_note F2
	mz_note F2
	mz_end

Seq118:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_note F2, 12
	mz_note F2, 12
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 12
	mz_note F2, 12
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 12
	mz_note F2, 12
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 6
	mz_note F2, 12
	mz_note F2, 12
	mz_note F2, 4
	mz_note F2, 4
	mz_note F2, 4
	mz_note F2, 4
	mz_note F2, 4
	mz_note F2, 4
	mz_end

Seq075:
	mz_note C1
	mz_note C1
	mz_note C1
	mz_note C1
	mz_note C1
	mz_note C1
	mz_note C1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_end

Seq076:
	mz_note A1
	mz_note A1
	mz_note A1
	mz_note A1
	mz_note A1
	mz_note A1
	mz_note A1
	mz_note E1
	mz_note E1
	mz_note E1
	mz_note E1
	mz_note E1
	mz_end

Seq077:
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_arpon 1
	mz_note G2, 192
	mz_arpoff
	mz_end

Seq078:
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_effoff
	mz_note G5, 3
	mz_note GS4, 93
	mz_env $20
	mz_note B4, 3
	mz_note C5, 93
	mz_note C5, 80
	mz_note D5, 16
	mz_note DS5, 3
	mz_note E5, 93
	mz_note F5, 3
	mz_note FS5, 93
	mz_end

Seq079:
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_env $40
	mz_note G4, 64
	mz_note A4, 32
	mz_note AS4, 64
	mz_note C5, 32
	mz_note CS5, 3
	mz_note D5, 61
	mz_note F5, 32
	mz_note FS5, 3
	mz_note G5, 61
	mz_note GS5, 64
	mz_note AS5, 32
	mz_note B5, 64
	mz_note CS5, 32
	mz_note D5, 3
	mz_note DS5, 61
	mz_note DS5, 8
	mz_note CS5, 8
	mz_note FS4, 16
	mz_env $20
	mz_end

Seq080:
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_length 4
	mz_note G1
	mz_note G1
	mz_note G1
	mz_note G1
	mz_end

Seq081:
	mz_effoff
	mz_duty $80
	mz_env $61
	mz_note G4, 16
	mz_note D5, 8
	mz_note G4, 8
	mz_note F5, 8
	mz_note G5, 8
	mz_note D4, 8
	mz_note G4, 8
	mz_arpon 1
	mz_end

Seq082:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_arpon 11
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 60
	mz_arpon 2
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 60
	mz_arpon 11
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 60
	mz_arpon 5
	mz_note A3, 12
	mz_note A3, 12
	mz_note A3, 12
	mz_note A3, 60
	mz_arpon 11
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 60
	mz_arpon 2
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 60
	mz_arpon 4
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 60
	mz_arpon 4
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 24
	mz_arpon 3
	mz_note B2, 36
	mz_arpon 11
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 60
	mz_arpon 2
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 12
	mz_note B2, 60
	mz_arpon 2
	mz_note A2, 12
	mz_note A2, 12
	mz_note A2, 12
	mz_note A2, 60
	mz_arpon 1
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 60
	mz_arpon 1
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 12
	mz_note CS3, 24
	mz_arpon 11
	mz_note CS3, 36
	mz_arpon 1
	mz_note FS3, 48
	mz_arpon 5
	mz_note A3, 12
	mz_note A3, 12
	mz_note A3, 24
	mz_arpon 2
	mz_note B2, 192
	mz_arpon 6
	mz_note GS3, 96
	mz_arpon 5
	mz_note GS3, 96
	mz_end

Seq083:
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_note G4, 64
	mz_note F4, 32
	mz_note G4, 48
	mz_note G4, 24
	mz_note A4, 24
	mz_note AS4, 64
	mz_note A4, 32
	mz_note AS4, 48
	mz_note D4, 24
	mz_note F4, 24
	mz_end

Seq084:
	mz_env $90
	mz_duty $80
	mz_vibon 35, 1, 3
	mz_note GS1, 96
	mz_viboff
	mz_end

Seq085:
	mz_manual
	mz_env $40
	mz_duty $40
	mz_vibon 35, 1, 3
	mz_note B3, 96
	mz_env $91
	mz_duty $80
	mz_viboff
	mz_end

Seq086:
	mz_env $20
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_note GS4, 96
	mz_end

Seq087:
	mz_arpoff
	mz_effoff
	mz_length 6
	mz_env $37
	mz_duty $00
	mz_note DS4
	mz_note GS4
	mz_note DS5
	mz_note GS5
	mz_note DS5
	mz_note GS4
	mz_note DS4
	mz_note GS4
	mz_end

Seq088:
	mz_length 6
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note B1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note GS1
	mz_note B1
	mz_note FS1
	mz_note FS1
	mz_end

Seq089:
	mz_note GS1, 96
	mz_note B1, 96
	mz_note CS2, 96
	mz_note DS2, 72
	mz_rest 12
	mz_note DS3, 12
	mz_note B2, 6
	mz_note GS2, 12
	mz_note GS2, 78
	mz_note FS2, 96
	mz_note GS2, 96
	mz_end

Seq090:	; not used by any tune list
	mz_manual
	mz_env $A3
	mz_duty $80
	mz_arpon 11
	mz_note E2, 12
	mz_note E2, 12
	mz_note E2, 12
	mz_note E2, 60
	mz_arpon 2
	mz_note D2, 12
	mz_note D2, 12
	mz_note D2, 12
	mz_note D2, 60
	mz_note C2, 12
	mz_note C2, 12
	mz_note C2, 12
	mz_note C2, 60
	mz_arpon 5
	mz_note G2, 12
	mz_note G2, 12
	mz_note G2, 12
	mz_note G2, 60
	mz_arpon 11
	mz_note E2, 12
	mz_note E2, 12
	mz_note E2, 12
	mz_note E2, 60
	mz_arpon 2
	mz_note D2, 12
	mz_note D2, 12
	mz_note D2, 12
	mz_note D2, 60
	mz_note C2, 12
	mz_note C2, 12
	mz_note C2, 12
	mz_note C2, 60
	mz_arpon 10
	mz_note A2, 12
	mz_note A2, 12
	mz_note A2, 12
	mz_note A2, 60
	mz_end

Seq091:	; not used by any tune list
	mz_manual
	mz_note E1, 24
	mz_note E1, 18
	mz_note E1, 18
	mz_note E1, 12
	mz_note E1, 24
	mz_note D1, 18
	mz_note D1, 18
	mz_note D1, 12
	mz_note D1, 24
	mz_note A1, 24
	mz_note C1, 24
	mz_note C1, 18
	mz_note C1, 18
	mz_note C1, 12
	mz_note C1, 24
	mz_note G1, 18
	mz_note G1, 18
	mz_note G1, 12
	mz_note G1, 36
	mz_note D1, 6
	mz_note D1, 6
	mz_note E1, 24
	mz_note E1, 18
	mz_note E1, 18
	mz_note E1, 12
	mz_note E1, 24
	mz_note D1, 18
	mz_note D1, 18
	mz_note D1, 12
	mz_note D1, 24
	mz_note A1, 24
	mz_note C1, 24
	mz_note C1, 18
	mz_note C1, 18
	mz_note C1, 12
	mz_note C1, 24
	mz_note A1, 18
	mz_note A1, 18
	mz_note A1, 12
	mz_note A1, 24
	mz_note A1, 24
	mz_end

Seq092:
	mz_rest 96
	mz_end

Seq093:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_note CS1, 192
	mz_end

Seq094:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_arpon 10
	mz_note CS2, 192
	mz_end

Seq095:	; not used by any tune list; entry length mode unknown, parsed as MANUAL
	mz_note CS2, 168
	mz_end

Tune05_Ch1:
	mz_seq 110
	mz_seq 96
	mz_jump Tune05_Ch1

Tune05_Ch2:
	mz_seq 97
	mz_jump Tune05_Ch2

Tune05_Ch3:
	mz_seq 100
	mz_jump Tune05_Ch3

Tune05_Ch4:
	mz_seq 98
	mz_jump Tune05_Ch4

Seq096:
	mz_env $D7
	mz_duty $80
	mz_vibon 8, 2, 2
	mz_effon 12, 1
	mz_note B1, 154
	mz_note B1, 42
	mz_note B1, 28
	mz_note AS1, 154
	mz_note AS1, 42
	mz_note AS1, 28
	mz_note GS1, 154
	mz_note GS1, 42
	mz_note GS1, 28
	mz_effoff
	mz_note G1, 112
	mz_note GS1, 3
	mz_note A1, 3
	mz_note AS1, 3
	mz_note B1, 3
	mz_note C2, 3
	mz_note CS2, 97
	mz_end

Seq097:
	mz_manual
	mz_env $B7
	mz_duty $00
	mz_arpon 23
	mz_note B2, 224
	mz_arpon 24
	mz_note AS2, 224
	mz_arpon 37
	mz_note GS2, 224
	mz_arpon 38
	mz_note G2, 224
	mz_end

Seq098:
	mz_length 14
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 4
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 4
	mz_drum 4
	mz_length 14
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_length 7
	mz_drum 3
	mz_drum 3
	mz_length 14
	mz_drum 3
	mz_drum 4
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 4
	mz_drum 4
	mz_length 7
	mz_drum 3
	mz_drum 3
	mz_length 14
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 4
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 4
	mz_drum 4
	mz_length 14
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 4
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_drum 3
	mz_manual
	mz_drum 3, 7
	mz_drum 3, 7
	mz_drum 4, 14
	mz_drum 3, 14
	mz_end

Seq100:
	mz_env $40
	mz_manual
	mz_wave $88,$BB,$DD,$FF,$EE,$CC,$AA,$88,$66,$44,$22,$00,$33,$55,$66,$77
	mz_vibon 35, 1, 3
	mz_note B5, 224
	mz_note AS5, 224
	mz_note GS5, 224
	mz_note G5, 112
	mz_note B5, 3
	mz_note C6, 3
	mz_note CS6, 106
	mz_end

Tune06_Ch2:
	mz_seq 110
	mz_loop 4
	mz_seq 109
	mz_trans 0
	mz_seq 108
	mz_trans 24
	mz_seq 107
	mz_loop 4
	mz_seq 109
	mz_trans 2
	mz_seq 108
	mz_trans 26
	mz_seq 107
	mz_loop 4
	mz_seq 109
	mz_trans 5
	mz_seq 108
	mz_trans 29
	mz_seq 107
	mz_jump Tune06_Ch2

Tune06_Ch1:
	mz_trans -12
	mz_loop 4
	mz_seq 104
	mz_trans -10
	mz_loop 4
	mz_seq 104
	mz_trans -7
	mz_loop 4
	mz_seq 104
	mz_jump Tune06_Ch1

Tune06_Ch3:
	mz_trans 0
	mz_loop 4
	mz_seq 105
	mz_trans 2
	mz_loop 4
	mz_seq 105
	mz_trans 5
	mz_loop 4
	mz_seq 105
	mz_jump Tune06_Ch3

Tune06_Ch4:
	mz_seq 126
	mz_jump Tune06_Ch4

Seq104:
	mz_manual
	mz_env $47
	mz_duty $00
	mz_vibon 10, 2, 2
	mz_effon -2, 1
	mz_note D4, 10
	mz_rest 10
	mz_length 5
	mz_note D5
	mz_rest
	mz_note G4
	mz_rest
	mz_note C5
	mz_rest
	mz_note G4
	mz_rest
	mz_note D5
	mz_rest
	mz_note F4
	mz_rest
	mz_rest
	mz_rest
	mz_manual
	mz_note F4, 5
	mz_rest 5
	mz_note B4, 2
	mz_note C5, 5
	mz_rest 3
	mz_note F4, 5
	mz_rest 5
	mz_note AS4, 2
	mz_note B4, 18
	mz_note C5, 20
	mz_note D4, 10
	mz_rest 10
	mz_length 5
	mz_note D5
	mz_rest
	mz_note G4
	mz_rest
	mz_note C5
	mz_rest
	mz_note G4
	mz_rest
	mz_note D5
	mz_rest
	mz_note F4
	mz_rest
	mz_rest
	mz_rest
	mz_manual
	mz_note F4, 5
	mz_rest 5
	mz_note B4, 2
	mz_note C5, 5
	mz_rest 3
	mz_note F4, 5
	mz_rest 5
	mz_note AS4, 2
	mz_note B4, 18
	mz_note C5, 20
	mz_end

Seq105:
	mz_wave $FF,$FF,$FF,$FF,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$00,$00,$00,$00
	mz_vibon 6, 2, 2
	mz_env $40
	mz_note D2, 20
	mz_rest 10
	mz_note D2, 10
	mz_rest 20
	mz_note C2, 10
	mz_note D2, 10
	mz_length 10
	mz_rest
	mz_note F1
	mz_note G1
	mz_note F1
	mz_note G1
	mz_rest
	mz_manual
	mz_note F1, 15
	mz_rest 5
	mz_note D2, 25
	mz_rest 5
	mz_note D2, 15
	mz_rest 15
	mz_note C2, 10
	mz_note D2, 10
	mz_rest 10
	mz_effoff
	mz_note F2, 3
	mz_note FS2, 3
	mz_note G2, 24
	mz_effon 12, 1
	mz_note F2, 10
	mz_rest 10
	mz_note E2, 10
	mz_rest 10
	mz_end

Seq106:	; not used by any tune list
	mz_manual
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_note D1, 10
	mz_drum 2, 10
	mz_env $B3
	mz_duty $80
	mz_vibon 35, 1, 3
	mz_note D5, 10
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_note D1, 10
	mz_env $63
	mz_duty $00
	mz_drum 2, 10
	mz_env $B3
	mz_duty $80
	mz_note D5, 10
	mz_env $B3
	mz_duty $80
	mz_vibon 35, 1, 3
	mz_note D5, 10
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_note D1, 10
	mz_note D1, 10
	mz_env $63
	mz_duty $00
	mz_drum 2, 10
	mz_env $B3
	mz_duty $80
	mz_vibon 35, 1, 3
	mz_note D5, 10
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_note D1, 10
	mz_env $63
	mz_duty $00
	mz_vibon 35, 1, 3
	mz_drum 2, 10
	mz_note D1, 10
	mz_env $B3
	mz_duty $80
	mz_vibon 35, 1, 3
	mz_note D5, 10
	mz_note D5, 10
	mz_end

Seq107:
	mz_effoff
	mz_duty $80
	mz_rest 10
	mz_env $63
	mz_arpon 28
	mz_note D2, 10
	mz_rest 20
	mz_arpon 29
	mz_note C2, 10
	mz_rest 20
	mz_arpon 28
	mz_note A1, 10
	mz_rest 20
	mz_note A1, 5
	mz_rest 5
	mz_note A1, 5
	mz_rest 25
	mz_arpon 30
	mz_note A1, 5
	mz_rest 15
	mz_arpon 28
	mz_rest 20
	mz_note D2, 10
	mz_rest 20
	mz_arpon 29
	mz_note C2, 10
	mz_rest 20
	mz_arpon 30
	mz_note A1, 5
	mz_rest 5
	mz_note A1, 5
	mz_rest 15
	mz_arpon 28
	mz_note A1, 5
	mz_rest 15
	mz_note A1, 5
	mz_rest 5
	mz_note A1, 5
	mz_rest 5
	mz_note A1, 5
	mz_rest 25
	mz_arpon 28
	mz_note D2, 10
	mz_rest 20
	mz_arpon 29
	mz_note C2, 5
	mz_rest 25
	mz_arpon 30
	mz_note A2, 10
	mz_rest 20
	mz_note A2, 5
	mz_rest 25
	mz_arpon 31
	mz_note G2, 5
	mz_rest 5
	mz_arpon 29
	mz_note G2, 5
	mz_rest 25
	mz_arpon 30
	mz_note A2, 5
	mz_rest 25
	mz_arpon 28
	mz_note A2, 5
	mz_rest 25
	mz_arpon 31
	mz_note G2, 10
	mz_rest 20
	mz_arpon 29
	mz_note G2, 5
	mz_rest 25
	mz_arpon 32
	mz_rest 20
	mz_end

Seq108:
	mz_vibon 20, 1, 3
	mz_env $57
	mz_effon 12, 1
	mz_duty $80
	mz_note A3, 100
	mz_note G3, 20
	mz_note A3, 10
	mz_note C4, 20
	mz_note A3, 110
	mz_note G3, 20
	mz_note A3, 20
	mz_note C4, 20
	mz_end

Seq109:
	mz_rest 80
	mz_end

Seq126:
	mz_length 10
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_drum 1
	mz_drum 0
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_manual
	mz_drum 6, 5
	mz_drum 6, 5
	mz_length 10
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_drum 0
	mz_drum 1
	mz_drum 0
	mz_drum 5
	mz_drum 5
	mz_drum 1
	mz_drum 0
	mz_drum 0
	mz_drum 5
	mz_drum 1
	mz_manual
	mz_drum 6, 5
	mz_drum 6, 5
	mz_end

Tune07_Ch1:
	mz_seq 110
	mz_seq 127
	mz_end

Tune07_Ch2:
	mz_trans 12
	mz_seq 129
	mz_end

Tune07_Ch3:
	mz_trans 12
	mz_seq 128
	mz_end

Tune07_Ch4:
	mz_loop 6
	mz_seq 130
	mz_seq 131
	mz_end

Seq127:
	mz_env $D2
	mz_duty $80
	mz_effon 12, 1
	mz_length 7
	mz_note D2
	mz_note G2
	mz_note A2
	mz_note AS2
	mz_note A2
	mz_note G2
	mz_note D2
	mz_note G2
	mz_note A2
	mz_note AS2
	mz_note A2
	mz_note G2
	mz_note C2
	mz_note F2
	mz_note G2
	mz_note GS2
	mz_note G2
	mz_note F2
	mz_note C2
	mz_note F2
	mz_note G2
	mz_note GS2
	mz_note G2
	mz_note F2
	mz_note G1
	mz_note C2
	mz_note D2
	mz_note DS2
	mz_note D2
	mz_note C2
	mz_note G1
	mz_note C2
	mz_note D2
	mz_note DS2
	mz_note D2
	mz_note DS2
	mz_manual
	mz_note C2, 2
	mz_end

Seq128:
	mz_env $20
	mz_wave $08,$9A,$BC,$DE,$FE,$DC,$BA,$98,$76,$54,$32,$10,$12,$34,$56,$78
	mz_manual
	mz_vibon 25, 1, 3
	mz_note D4, 84
	mz_note C4, 84
	mz_note G3, 63
	mz_note FS3, 4
	mz_note F3, 4
	mz_note E3, 4
	mz_note DS3, 4
	mz_note D3, 4
	mz_note CS3, 4
	mz_note C3, 4
	mz_end

Seq129:
	mz_arpon 25
	mz_env $92
	mz_duty $00
	mz_length 7
	mz_note D2
	mz_note G2
	mz_note A2
	mz_note AS2
	mz_note A2
	mz_note G2
	mz_note D2
	mz_note G2
	mz_note A2
	mz_note AS2
	mz_note A2
	mz_note G2
	mz_note C2
	mz_note F2
	mz_note G2
	mz_note GS2
	mz_note G2
	mz_note F2
	mz_note C2
	mz_note F2
	mz_note G2
	mz_note GS2
	mz_note G2
	mz_note F2
	mz_note G1
	mz_note C2
	mz_note D2
	mz_note DS2
	mz_note D2
	mz_note C2
	mz_note G1
	mz_note C2
	mz_note D2
	mz_note DS2
	mz_note D2
	mz_note DS2
	mz_manual
	mz_note C2, 2
	mz_end

Seq130:
	mz_length 7
	mz_drum 0
	mz_drum 6
	mz_drum 6
	mz_drum 5
	mz_drum 6
	mz_drum 6
	mz_end

Seq131:
	mz_drum 0
	mz_end
