; Parasol Stars (UE) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 6, $4000-$691B. Generated disassembly; rebuilds byte-identical.
; See ParasolStars_SoundDriver.md for the documentation.

		INCLUDE	"ocean_ps.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"ParasolStars_ram.inc"

SECTION "ParasolStarsSound",ROMX[$4000],BANK[6]

; ---------------------------------------------------------------------------
; Jump table at the start of the bank (Parasol Stars only); the game calls these vectors.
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
	jr nz,MzRefresh.l4141
	ld hl,wMzChannel1+MZ_VOLUME
.l4141:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4148
	ldh [rNR12],a
.l4148:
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
	jr nz,MzRefresh.l415D
	ld hl,wMzChannel2+MZ_VOLUME
.l415D:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4164
	ldh [rNR22],a
.l4164:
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
	jr nz,MzRefresh.l4179
	ld hl,wMzChannel3+MZ_VOLUME
.l4179:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4180
	ldh [rNR32],a
.l4180:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l4194
	ld hl,wMzChannel4+MZ_VOLUME
.l4194:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l419B
	ldh [rNR42],a
.l419B:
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
	sub CMD_JUMP
	add a,a
	add a,LOW(TblMzCmd)
	ld l,a
	ld a,HIGH(TblMzCmd)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl

TblMzCmd:
	dw MzCmdJump	; $EA JUMP
	dw MzCmdEnd	; $EB END
	dw MzCmdLength	; $EC LENGTH
	dw MzCmdManual	; $ED MANUAL
	dw MzCmdTie	; $EE TIE
	dw MzCmdRest	; $EF REST
	dw MzCmdGliOn	; $F0 GLION
	dw MzCmdGliOff	; $F1 GLIOFF
	dw MzCmdEffOn	; $F2 EFFON
	dw MzCmdEffOff	; $F3 EFFOFF
	dw MzCmdVibOn	; $F4 VIBON
	dw MzCmdVibOff	; $F5 VIBOFF
	dw MzCmdArpOn	; $F6 ARPON
	dw MzCmdArpOff	; $F7 ARPOFF
	dw MzCmdEnv	; $F8 ENV
	dw MzCmdDrum	; $F9 DRUM
	dw MzCmdPoke	; $FA POKE
	dw MzCmdWave	; $FB WAVE
	dw MzCmdTmpWave	; $FC TMP_WAVE
	dw MzCmdOldWave	; $FD OLD_WAVE
	dw MzCmdDuty	; $FE DUTY
	dw MzCmdSweep	; $FF SWEEP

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
	jr nz,MzCmdEnd.l422E
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l422E:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l4238
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l4238:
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
	ld h,$00
	ld l,a
	add hl,hl
	ld de,TblMzSeq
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
.l441F:
	sra d
	rra
	srl c
	jr nc,MzNote.l441F
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l4433
.l442E:
	add hl,hl
	srl e
	jr nc,MzNote.l442E
.l4433:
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
.l4466:
	sra d
	rra
	srl c
	jr nc,MzNote.l4466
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
	jr nz,MzEventLength.l4489
	ld a,[de]
	inc de
.l4489:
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
.l4506:
	sra d
	rra
	srl c
	jr nc,MzFrame.l4506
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
	jr nz,MzFrame.l4549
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
.l4549:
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
	jr nz,MzFrame.l4564
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l4564:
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
	drum_vol $51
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
	drum_vol $62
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
	drum_vol $A2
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

Drum17:
	drum_vol $C2
	drum_step $00,$79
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

Arp00:
	db 0
	arp_end

Arp01:
	db 3, 17, 0, 5, 5, 7, 7, 7, 12, 12, 12, 5, 12, 9, 5, 7
	arp_end

Arp02:
	db 2, 7, 0, 5, 7, 12, 12, 12
	arp_end

Arp03:
	db 3, 16, 0, 0, 0, 3, 3, 3, 3, 7, 7, 7, 7, 9, 9, 9
	db 9
	arp_end

Arp04:
	db 3, 5, 0, 5, 7, 12
	arp_end

Arp05:
	db 2, 12, 0, 5, 5, 5, 12, 12, 12, 24, 24, 24
	arp_end

Arp06:
	db 4, 13, 0, 7, 7, 12, 12, 19, 19, 18, 18, 36, 36, 36
	arp_end

Arp07:
	db 3, 7, 0, 5, 5, 12, 0, 12, 0
	arp_end

Arp08:
	db 3, 4, 0, -12, 0
	arp_end

TblFxList:
	dw 0, Fx00_Ch2, 0, 0	; sfx 0
	dw Fx01_Ch1, Fx01_Ch2, 0, 0	; sfx 1
	dw 0, Fx02_Ch2, 0, 0	; sfx 2
	dw 0, Fx03_Ch2, 0, 0	; sfx 3
	dw 0, Fx04_Ch2, 0, 0	; sfx 4
	dw 0, Fx05_Ch2, 0, 0	; sfx 5
	dw 0, Fx06_Ch2, 0, 0	; sfx 6
	dw 0, Fx07_Ch2, 0, 0	; sfx 7
	dw 0, Fx08_Ch2, 0, 0	; sfx 8
	dw 0, 0, 0, Fx09_Ch4	; sfx 9
	dw 0, 0, 0, Fx10_Ch4	; sfx 10
	dw 0, 0, 0, Fx11_Ch4	; sfx 11
	dw 0, Fx12_Ch2, 0, 0	; sfx 12
	dw 0, Fx13_Ch2, 0, 0	; sfx 13
	dw Fx14_Ch1, 0, 0, 0	; sfx 14
	dw Fx15_Ch1, 0, 0, 0	; sfx 15
	dw Fx16_Ch1, 0, 0, 0	; sfx 16
	dw Fx17_Ch1, Fx17_Ch2, 0, 0	; sfx 17
	dw Fx18_Ch1, Fx18_Ch2, Fx18_Ch3, Fx18_Ch4	; sfx 18
	dw Fx19_Ch1, 0, 0, 0	; sfx 19

Fx00_Ch2:
	mz_duty $80
	mz_arpon 2
	mz_env $C5
	mz_note C5, 7
	mz_env $82
	mz_note C5, 12
	mz_arpoff
	mz_end

Fx01_Ch2:
	mz_env $93
	mz_duty $80
	mz_note B3, 8
	mz_note GS3, 8
	mz_note FS3, 8
	mz_env $92
	mz_note B4, 18
	mz_end

Fx01_Ch1:
	mz_env $93
	mz_duty $80
	mz_note FS3, 8
	mz_note DS3, 8
	mz_note CS3, 8
	mz_env $92
	mz_note FS4, 18
	mz_end

Fx02_Ch2:
	mz_duty $80
	mz_glion -4, 6
	mz_env $96
	mz_note C4, 8
	mz_env $56
	mz_note C4, 3
	mz_env $56
	mz_note C4, 8
	mz_glioff
	mz_end

Fx03_Ch2:
	mz_env $67
	mz_duty $80
	mz_glion 4, 140
	mz_note G6, 40
	mz_rest 6
	mz_glioff
	mz_end

Fx04_Ch2:
	mz_env $C4
	mz_duty $80
	mz_length 2
	mz_effon -3, 1
	mz_note F5
	mz_note FS5
	mz_note B4
	mz_note E5
	mz_note F5
	mz_note AS4
	mz_note DS5
	mz_note E5
	mz_env $B3
	mz_note A4
	mz_note D5
	mz_note DS5
	mz_note GS4
	mz_note CS5
	mz_note D5
	mz_note G4
	mz_note C5
	mz_note CS5
	mz_env $A3
	mz_note FS4
	mz_note B4
	mz_note C5
	mz_note F4
	mz_note AS4
	mz_note B4
	mz_note E4
	mz_note A4
	mz_note AS4
	mz_env $93
	mz_note DS4
	mz_note GS4
	mz_note A4
	mz_note D4
	mz_note G4
	mz_note GS4
	mz_env $71
	mz_note CS4
	mz_note FS4
	mz_note G4
	mz_env $61
	mz_note C4
	mz_note F4
	mz_note FS4
	mz_manual
	mz_effoff
	mz_end

Fx05_Ch2:
	mz_env $D6
	mz_duty $80
	mz_arpon 3
	mz_note A4, 74
	mz_arpoff
	mz_end

Fx06_Ch2:
	mz_env $D4
	mz_duty $C0
	mz_arpon 4
	mz_note AS4, 48
	mz_arpoff
	mz_end

Fx07_Ch2:
	mz_env $D5
	mz_duty $80
	mz_arpon 5
	mz_note C4, 64
	mz_arpoff
	mz_end

Fx08_Ch2:
	mz_env $C6
	mz_duty $80
	mz_arpon 6
	mz_note C4, 12
	mz_env $55
	mz_note C4, 13
	mz_arpoff
	mz_end

Fx09_Ch4:
	mz_env $B8
	mz_note C2, 36
	mz_env $56
	mz_note C2, 24
	mz_end

Fx10_Ch4:
	mz_drum 17, 12
	mz_rest 8
	mz_end

Fx13_Ch2:
	mz_env $D1
	mz_duty $80
	mz_length 4
	mz_arpon 7
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_note C5
	mz_env $C2
	mz_note C5
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_rest
	mz_rest
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_note C5
	mz_env $C2
	mz_note C5
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_manual
	mz_arpoff
	mz_end

Fx11_Ch4:
	mz_drum 16, 8
	mz_rest 6
	mz_end

Fx12_Ch2:
	mz_duty $80
	mz_env $C4
	mz_glion 6, 18
	mz_note G2, 18
	mz_end

Fx14_Ch1:
	mz_env $63
	mz_duty $80
	mz_arpon 8
	mz_note DS3, 6
	mz_rest 12
	mz_end

Fx15_Ch1:
	mz_env $83
	mz_duty $80
	mz_arpon 8
	mz_note DS3, 6
	mz_rest 12
	mz_end

Fx16_Ch1:
	mz_env $C3
	mz_duty $80
	mz_arpon 8
	mz_note DS3, 6
	mz_rest 12
	mz_end

Fx17_Ch2:
	mz_env $94
	mz_duty $80
	mz_vibon 1, 6, 2
	mz_note C3, 24
	mz_end

Fx17_Ch1:
	mz_env $94
	mz_duty $80
	mz_vibon 4, 6, 3
	mz_note G3, 22
	mz_end

Fx18_Ch1:
	mz_env $A4
	mz_duty $80
	mz_length 8
	mz_vibon 1, 1, 2
	mz_note C2
	mz_note G2
	mz_note C3
	mz_manual
	mz_note G4, 23
	mz_end

Fx18_Ch2:
	mz_env $A4
	mz_duty $80
	mz_length 8
	mz_vibon 4, 1, 2
	mz_note C2
	mz_note G2
	mz_note C3
	mz_manual
	mz_note C4, 24
	mz_end

Fx18_Ch4:
	mz_length 8
	mz_drum 8
	mz_drum 8
	mz_drum 8
	mz_manual
	mz_drum 8, 24
	mz_end

Fx18_Ch3:
	mz_length 8
	mz_env $21
	mz_tmpwave $66,$44,$00,$00,$00,$22,$00,$00,$77,$99,$00,$00,$00,$00,$44,$00
	mz_vibon 12, 1, 2
	mz_length 8
	mz_note C2
	mz_note G2
	mz_note C3
	mz_manual
	mz_note G4, 24
	mz_poke rNR52, $00
	mz_poke rNR30, $00
	mz_poke rNR10, $00
	mz_poke rNR51, $00
	mz_poke rNR50, $00
	mz_end

Fx19_Ch1:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_oldwave
	mz_end

TblMzTune:
	dw Tune00_Ch1, Tune00_Ch2, Tune00_Ch3, Tune00_Ch4	; tune 0
	dw Tune01_Ch1, Tune01_Ch2, Tune01_Ch3, Tune01_Ch4	; tune 1
	dw Tune02_Ch1, Tune02_Ch2, Tune02_Ch3, Tune02_Ch4	; tune 2
	dw Tune03_Ch1, Tune03_Ch2, Tune03_Ch3, Tune03_Ch4	; tune 3
	dw Tune04_Ch1, Tune04_Ch2, Tune04_Ch3, Tune04_Ch4	; tune 4
	dw SilentList, SilentList, SilentList, Tune05_Ch4	; tune 5
	dw Tune06_Ch1, Tune06_Ch2, Tune06_Ch3, SilentList	; tune 6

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
	dw Seq122	; 122
	dw Seq123	; 123
	dw Seq124	; 124
	dw Seq125	; 125
	dw Seq126	; 126
	dw Seq127	; 127
	dw Seq128	; 128
	dw Seq129	; 129
	dw Seq130	; 130
	dw Seq131	; 131
	dw Seq132	; 132
	dw Seq133	; 133
	dw Seq134	; 134
	dw Seq135	; 135
	dw Seq136	; 136
	dw Seq137	; 137
	dw Seq138	; 138

Tune05_Ch4:
	mz_seq 137
.loop:
	mz_seq 138
	mz_jump Tune05_Ch4.loop

Seq137:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_env $FF
	mz_end

Seq138:
	mz_drum 16, 3
	mz_drum 2, 6
	mz_rest 8
	mz_end

Tune00_Ch1:
	mz_trans -3
	mz_seq 36
	mz_trans -3
	mz_seq 39
	mz_trans -3
	mz_seq 42
.loop:
	mz_trans -3
	mz_seq 0
	mz_trans -3
	mz_seq 3
	mz_trans -3
	mz_seq 6
	mz_trans -3
	mz_seq 9
	mz_trans -3
	mz_seq 12
	mz_trans -3
	mz_seq 15
	mz_trans -3
	mz_seq 18
	mz_trans -3
	mz_seq 21
	mz_trans -3
	mz_seq 24
	mz_trans -3
	mz_seq 27
	mz_trans -3
	mz_seq 30
	mz_trans -3
	mz_seq 33
	mz_jump Tune00_Ch1.loop

Tune00_Ch3:
	mz_trans -15
	mz_seq 37
	mz_trans -15
	mz_seq 40
	mz_trans -15
	mz_seq 43
.loop:
	mz_trans -15
	mz_seq 1
	mz_trans -15
	mz_seq 4
	mz_trans -15
	mz_seq 7
	mz_trans -15
	mz_seq 10
	mz_trans -15
	mz_seq 13
	mz_trans -15
	mz_seq 16
	mz_trans -15
	mz_seq 19
	mz_trans -15
	mz_seq 22
	mz_trans -15
	mz_seq 25
	mz_trans -15
	mz_seq 28
	mz_trans -27
	mz_seq 31
	mz_trans -27
	mz_seq 34
	mz_jump Tune00_Ch3.loop

Tune00_Ch2:
	mz_trans -3
	mz_seq 38
	mz_trans -3
	mz_seq 41
	mz_trans -3
	mz_seq 44
.loop:
	mz_trans -3
	mz_seq 2
	mz_trans -3
	mz_seq 5
	mz_trans -3
	mz_seq 8
	mz_trans -3
	mz_seq 11
	mz_trans -3
	mz_seq 14
	mz_trans -3
	mz_seq 17
	mz_trans -3
	mz_seq 20
	mz_trans -3
	mz_seq 23
	mz_trans -3
	mz_seq 26
	mz_trans -3
	mz_seq 29
	mz_trans -3
	mz_seq 32
	mz_trans -3
	mz_seq 35
	mz_jump Tune00_Ch2.loop

Tune00_Ch4:
	mz_seq 125
.loop:
	mz_loop 3
	mz_seq 126
	mz_seq 127
	mz_jump Tune00_Ch4.loop

Seq125:
	mz_rest 36
	mz_length 12
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_length 24
	mz_drum 2
	mz_length 36
	mz_drum 3
	mz_length 24
	mz_drum 2
	mz_manual
	mz_end

Seq126:
	mz_drum 8, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_drum 9, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_drum 8, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_drum 9, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_end

Seq127:
	mz_drum 8, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_drum 9, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_drum 8, 12
	mz_drum 3, 6
	mz_drum 13, 6
	mz_drum 9, 12
	mz_drum 9, 12
	mz_end

Seq000:
	mz_vibon 12, 1, 2
	mz_env $85
	mz_length 12
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_env $84
	mz_length 24
	mz_note DS4
	mz_vibon 24, 1, 2
	mz_env $67
	mz_note C5
	mz_note GS4
	mz_vibon 12, 1, 2
	mz_env $85
	mz_length 12
	mz_note C4
	mz_note CS4
	mz_end

Seq001:
	mz_env $21
	mz_length 6
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_end

Seq002:
	mz_env $84
	mz_duty $80
	mz_length 12
	mz_note C3
	mz_env $A2
	mz_length 24
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_length 12
	mz_note DS3
	mz_end

Seq003:
	mz_env $85
	mz_length 12
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_env $84
	mz_length 18
	mz_note DS4
	mz_env $84
	mz_length 3
	mz_note CS4
	mz_note DS4
	mz_env $85
	mz_length 12
	mz_note CS4
	mz_note C4
	mz_length 24
	mz_note CS4
	mz_env $85
	mz_length 12
	mz_note AS3
	mz_note C4
	mz_end

Seq004:
	mz_length 6
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note F3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note CS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note F3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_end

Seq005:
	mz_rest
	mz_length 24
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note F3
	mz_note F3
	mz_note F3
	mz_length 12
	mz_note F3
	mz_end

Seq006:
	mz_vibon 16, 1, 2
	mz_env $84
	mz_length 12
	mz_note CS4
	mz_env $85
	mz_note DS4
	mz_note AS3
	mz_note C4
	mz_env $85
	mz_length 24
	mz_note CS4
	mz_env $85
	mz_length 12
	mz_note C4
	mz_note CS4
	mz_env $84
	mz_note DS4
	mz_env $85
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_env $85
	mz_length 24
	mz_note DS4
	mz_env $85
	mz_length 12
	mz_note D4
	mz_note DS4
	mz_end

Seq007:
	mz_length 6
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note G3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note C3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_end

Seq008:
	mz_rest
	mz_length 24
	mz_note G3
	mz_note F3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note DS3
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_end

Seq009:
	mz_env $85
	mz_length 12
	mz_note F4
	mz_note G4
	mz_note D4
	mz_note DS4
	mz_note F4
	mz_note G4
	mz_note GS4
	mz_note AS4
	mz_length 42
	mz_note AS4
	mz_env $85
	mz_length 6
	mz_note G4
	mz_note DS5
	mz_note AS4
	mz_length 12
	mz_note DS4
	mz_note C4
	mz_note CS4
	mz_end

Seq010:
	mz_length 6
	mz_env $21
	mz_note AS2
	mz_rest
	mz_env $24
	mz_note D3
	mz_rest
	mz_env $21
	mz_note D3
	mz_rest
	mz_env $24
	mz_note AS2
	mz_rest
	mz_env $21
	mz_note F3
	mz_rest
	mz_env $24
	mz_note D3
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_env $24
	mz_note F3
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note DS3
	mz_rest
	mz_env $21
	mz_note D3
	mz_note DS3
	mz_rest
	mz_rest
	mz_length 6
	mz_note AS3
	mz_note DS3
	mz_length 6
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note F3
	mz_rest
	mz_env $21
	mz_note G3
	mz_rest
	mz_end

Seq011:
	mz_rest
	mz_length 24
	mz_note F3
	mz_note D3
	mz_note F3
	mz_note GS3
	mz_env $85
	mz_length 12
	mz_note G3
	mz_length 6
	mz_note FS3
	mz_length 24
	mz_note G3
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note G2
	mz_env $84
	mz_note GS3
	mz_note AS3
	mz_end

Seq012:
	mz_env $85
	mz_length 12
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_env $A2
	mz_length 24
	mz_note DS4
	mz_note C5
	mz_note GS4
	mz_env $85
	mz_length 12
	mz_note GS4
	mz_note AS4
	mz_end

Seq013:
	mz_length 6
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_end

Seq014:
	mz_env $84
	mz_length 12
	mz_note C4
	mz_note GS3
	mz_note GS3
	mz_note AS3
	mz_note C4
	mz_note GS3
	mz_note GS3
	mz_note AS3
	mz_length 6
	mz_note C4
	mz_note GS3
	mz_length 12
	mz_note DS3
	mz_length 24
	mz_note DS4
	mz_length 6
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note CS4
	mz_length 12
	mz_note C4
	mz_note CS4
	mz_end

Seq015:
	mz_env $85
	mz_length 12
	mz_note C5
	mz_note CS5
	mz_note GS4
	mz_note AS4
	mz_note C5
	mz_note CS5
	mz_note GS4
	mz_note AS4
	mz_env $A2
	mz_length 18
	mz_note C5
	mz_env $85
	mz_length 3
	mz_note AS4
	mz_note C5
	mz_length 12
	mz_note AS4
	mz_note A4
	mz_env $A2
	mz_length 24
	mz_note AS4
	mz_env $85
	mz_length 12
	mz_note F4
	mz_note C4
	mz_end

Seq016:
	mz_length 6
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note F3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note F3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_end

Seq017:
	mz_env $84
	mz_duty $C0
	mz_length 12
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_note DS4
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_length 18
	mz_note DS4
	mz_length 3
	mz_note CS4
	mz_note DS4
	mz_length 12
	mz_note CS4
	mz_note C4
	mz_length 24
	mz_note CS4
	mz_env $85
	mz_length 12
	mz_note AS3
	mz_note GS3
	mz_end

Seq018:
	mz_env $84
	mz_length 12
	mz_note CS4
	mz_env $85
	mz_note DS4
	mz_note AS3
	mz_note C4
	mz_env $84
	mz_length 24
	mz_note CS4
	mz_env $85
	mz_length 12
	mz_note C4
	mz_note CS4
	mz_env $84
	mz_note DS4
	mz_env $85
	mz_note F4
	mz_note C4
	mz_note CS4
	mz_env $84
	mz_length 24
	mz_note DS4
	mz_env $85
	mz_length 12
	mz_note D4
	mz_note DS4
	mz_end

Seq019:
	mz_length 6
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note G3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note C4
	mz_rest
	mz_env $24
	mz_note DS4
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_end

Seq020:
	mz_env $84
	mz_length 36
	mz_note G3
	mz_length 12
	mz_note F3
	mz_env $85
	mz_note DS3
	mz_note G3
	mz_note GS3
	mz_note AS3
	mz_env $84
	mz_length 36
	mz_note C4
	mz_length 12
	mz_note AS3
	mz_env $85
	mz_note GS3
	mz_note DS3
	mz_note F3
	mz_note GS3
	mz_end

Seq021:
	mz_env $85
	mz_length 12
	mz_note F4
	mz_note G4
	mz_note GS4
	mz_note AS4
	mz_note GS4
	mz_note G4
	mz_note F4
	mz_note G4
	mz_length 84
	mz_note GS4
	mz_env $97
	mz_length 3
	mz_note G4
	mz_note A4
	mz_note AS4
	mz_note B4
	mz_end

Seq022:
	mz_length 6
	mz_env $21
	mz_note AS2
	mz_rest
	mz_env $24
	mz_note D4
	mz_rest
	mz_env $21
	mz_note D3
	mz_rest
	mz_env $24
	mz_note AS3
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_env $24
	mz_note AS3
	mz_rest
	mz_env $21
	mz_note D3
	mz_rest
	mz_env $24
	mz_note CS4
	mz_rest
	mz_env $21
	mz_note GS2
	mz_rest
	mz_env $24
	mz_note C4
	mz_rest
	mz_env $21
	mz_note DS3
	mz_note CS3
	mz_rest
	mz_note C3
	mz_note GS2
	mz_rest
	mz_note DS2
	mz_note DS3
	mz_note F2
	mz_note F3
	mz_note G2
	mz_note G3
	mz_end

Seq023:
	mz_env $84
	mz_length 24
	mz_note D4
	mz_length 12
	mz_note AS3
	mz_note C4
	mz_note CS4
	mz_note AS2
	mz_note C3
	mz_note CS3
	mz_env $85
	mz_note DS3
	mz_note GS3
	mz_length 6
	mz_note C4
	mz_length 12
	mz_note AS3
	mz_length 18
	mz_note GS3
	mz_env $84
	mz_length 12
	mz_note DS4
	mz_note F4
	mz_note G4
	mz_end

Seq024:
	mz_env $97
	mz_vibon 27, 1, 2
	mz_length 48
	mz_note C5
	mz_note GS4
	mz_note AS4
	mz_env $83
	mz_length 12
	mz_note AS3
	mz_env $84
	mz_note AS4
	mz_note C5
	mz_note CS5
	mz_end

Seq025:
	mz_length 6
	mz_note GS3
	mz_rest
	mz_note C3
	mz_note AS2
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_note GS3
	mz_rest
	mz_note C3
	mz_rest
	mz_note C4
	mz_rest
	mz_note C3
	mz_rest
	mz_note AS3
	mz_rest
	mz_note CS3
	mz_note C3
	mz_note G3
	mz_rest
	mz_note AS2
	mz_rest
	mz_note DS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note G3
	mz_rest
	mz_note CS3
	mz_rest
	mz_end

Seq026:
	mz_duty $00
	mz_rest
	mz_env $74
	mz_length 6
	mz_note DS4
	mz_length 12
	mz_note CS4
	mz_length 6
	mz_note GS4
	mz_length 24
	mz_note C4
	mz_length 6
	mz_note DS3
	mz_note E3
	mz_note F3
	mz_note E3
	mz_length 24
	mz_note DS3
	mz_length 6
	mz_note F4
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS5
	mz_length 24
	mz_note CS4
	mz_length 12
	mz_note G3
	mz_note GS3
	mz_note AS3
	mz_end

Seq027:
	mz_env $97
	mz_vibon 18, 1, 2
	mz_length 48
	mz_note CS5
	mz_vibon 30, 1, 2
	mz_env $83
	mz_length 12
	mz_note CS4
	mz_env $84
	mz_note CS5
	mz_note C5
	mz_note AS4
	mz_env $97
	mz_length 36
	mz_note GS4
	mz_env $84
	mz_length 12
	mz_note C5
	mz_env $97
	mz_length 48
	mz_note C5
	mz_end

Seq028:
	mz_env $21
	mz_length 6
	mz_note DS3
	mz_rest
	mz_note AS2
	mz_note GS2
	mz_note G3
	mz_rest
	mz_note G2
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_note C3
	mz_note AS2
	mz_env $21
	mz_note DS3
	mz_rest
	mz_note GS2
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_note C3
	mz_rest
	mz_env $21
	mz_note DS3
	mz_rest
	mz_note C3
	mz_rest
	mz_end

Seq029:
	mz_env $85
	mz_length 12
	mz_note AS3
	mz_env $74
	mz_length 6
	mz_note CS4
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note C5
	mz_length 24
	mz_note AS3
	mz_length 12
	mz_note AS3
	mz_note GS3
	mz_note G3
	mz_note DS3
	mz_length 6
	mz_note DS4
	mz_length 12
	mz_note CS4
	mz_length 6
	mz_note GS4
	mz_length 24
	mz_note C4
	mz_length 6
	mz_note DS3
	mz_note E3
	mz_note F3
	mz_note E3
	mz_length 12
	mz_note DS3
	mz_end

Seq030:
	mz_env $97
	mz_vibon 48, 1, 2
	mz_length 48
	mz_note DS5
	mz_note C5
	mz_note F5
	mz_env $83
	mz_vibon 9, 1, 2
	mz_length 12
	mz_note F4
	mz_env $84
	mz_note F5
	mz_note DS5
	mz_note CS5
	mz_end

Seq031:
	mz_env $21
	mz_length 6
	mz_note GS3
	mz_rest
	mz_note C3
	mz_rest
	mz_env $21
	mz_note AS3
	mz_rest
	mz_note C3
	mz_rest
	mz_env $21
	mz_note B3
	mz_rest
	mz_note C3
	mz_rest
	mz_env $21
	mz_note C4
	mz_rest
	mz_note DS3
	mz_rest
	mz_note CS4
	mz_rest
	mz_note F3
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_note CS4
	mz_rest
	mz_note F3
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_end

Seq032:
	mz_env $74
	mz_length 6
	mz_note GS3
	mz_note DS3
	mz_note C4
	mz_note DS4
	mz_length 12
	mz_note GS4
	mz_note DS4
	mz_length 6
	mz_note FS3
	mz_note DS3
	mz_note C4
	mz_note DS4
	mz_length 12
	mz_note GS4
	mz_note FS4
	mz_length 6
	mz_note F3
	mz_note CS3
	mz_note F4
	mz_note GS4
	mz_length 12
	mz_note CS5
	mz_note AS4
	mz_note F4
	mz_env $85
	mz_note CS4
	mz_note C4
	mz_note AS3
	mz_end

Seq033:
	mz_env $97
	mz_vibon 18, 1, 2
	mz_length 12
	mz_note CS5
	mz_env $84
	mz_note C5
	mz_note C5
	mz_note AS4
	mz_env $97
	mz_note AS4
	mz_env $84
	mz_note GS4
	mz_note GS4
	mz_note G4
	mz_env $97
	mz_vibon 54, 1, 2
	mz_length 72
	mz_note GS4
	mz_vibon 36, 1, 2
	mz_env $85
	mz_length 12
	mz_note C4
	mz_note CS4
	mz_end

Seq034:
	mz_env $21
	mz_length 6
	mz_note DS4
	mz_rest
	mz_note C3
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_note C3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note CS3
	mz_rest
	mz_env $21
	mz_note G3
	mz_rest
	mz_note CS3
	mz_rest
	mz_env $21
	mz_note GS3
	mz_rest
	mz_note C3
	mz_rest
	mz_env $21
	mz_note C4
	mz_note AS3
	mz_rest
	mz_note GS3
	mz_rest
	mz_length 18
	mz_note DS4
	mz_length 24
	mz_rest
	mz_effoff
	mz_end

Seq035:
	mz_env $84
	mz_length 12
	mz_note AS3
	mz_env $85
	mz_note GS3
	mz_note GS3
	mz_note G3
	mz_env $84
	mz_note G3
	mz_env $85
	mz_note F3
	mz_note DS3
	mz_note CS3
	mz_env $A2
	mz_note C3
	mz_env $85
	mz_note C3
	mz_length 6
	mz_note DS3
	mz_length 12
	mz_note CS3
	mz_note C3
	mz_env $84
	mz_length 42
	mz_note CS3
	mz_end

Seq036:
	mz_length 36
	mz_rest
	mz_duty $80
	mz_end

Seq037:
	mz_env $21
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_wave $66,$44,$00,$00,$00,$22,$00,$00,$77,$99,$00,$00,$00,$00,$44,$00
	mz_vibon 12, 1, 2
	mz_length 6
	mz_note A3
	mz_note AS3
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_end

Seq038:
	mz_length 36
	mz_rest
	mz_duty $40
	mz_end

Seq039:
	mz_env $84
	mz_length 24
	mz_note CS3
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note CS3
	mz_note C3
	mz_note B2
	mz_note C3
	mz_end

Seq040:
	mz_env $21
	mz_length 6
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_end

Seq041:
	mz_env $84
	mz_length 24
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_note A2
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_note A2
	mz_end

Seq042:
	mz_env $84
	mz_length 24
	mz_note CS3
	mz_env $85
	mz_length 12
	mz_note DS3
	mz_env $84
	mz_length 24
	mz_note C4
	mz_note CS4
	mz_end

Seq043:
	mz_length 6
	mz_note DS3
	mz_rest
	mz_note DS3
	mz_rest
	mz_length 18
	mz_note DS3
	mz_rest
	mz_length 12
	mz_note DS3
	mz_rest
	mz_end

Seq044:
	mz_effoff
	mz_env $84
	mz_length 24
	mz_note AS2
	mz_env $85
	mz_length 36
	mz_note G2
	mz_length 24
	mz_note AS2
	mz_end

Tune01_Ch1:
	mz_trans -1
	mz_seq 45
	mz_trans -1
	mz_seq 48
	mz_trans -1
	mz_seq 51
	mz_jump Tune01_Ch1

Tune01_Ch3:
	mz_trans -13
	mz_seq 46
	mz_trans -13
	mz_seq 49
	mz_trans -13
	mz_seq 52
	mz_jump Tune01_Ch3

Tune01_Ch2:
	mz_trans -1
	mz_seq 47
	mz_trans -1
	mz_seq 50
	mz_trans -1
	mz_seq 53
	mz_jump Tune01_Ch2

Tune01_Ch4:
	mz_seq 117
	mz_jump Tune01_Ch4

Seq117:
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 1, 6
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 0, 12
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 0, 12
	mz_drum 0, 6
	mz_drum 1, 12
	mz_drum 1, 6
	mz_end

Seq045:
	mz_env $83
	mz_duty $80
	mz_vibon 12, 1, 2
	mz_length 12
	mz_rest
	mz_length 6
	mz_note CS4
	mz_length 18
	mz_note E3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note A3
	mz_length 6
	mz_note CS4
	mz_length 12
	mz_note E4
	mz_length 18
	mz_vibon 6, 1, 2
	mz_duty $80
	mz_env $64
	mz_note A4
	mz_length 36
	mz_env $76
	mz_note A4
	mz_vibon 20, 1, 2
	mz_env $83
	mz_duty $C0
	mz_length 6
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 6
	mz_note FS4
	mz_length 18
	mz_note E4
	mz_note D4
	mz_note FS4
	mz_note E4
	mz_length 12
	mz_note E3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note FS3
	mz_length 6
	mz_note F3
	mz_length 18
	mz_note E3
	mz_end

Seq046:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_wave $66,$44,$00,$00,$00,$22,$00,$00,$77,$99,$00,$00,$00,$00,$44,$00
	mz_vibon 12, 1, 2
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note E3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note E3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note FS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_length 12
	mz_note E3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note FS3
	mz_length 6
	mz_note F3
	mz_length 18
	mz_note E3
	mz_end

Seq047:
	mz_length 18
	mz_vibon 30, 1, 2
	mz_duty $80
	mz_rest
	mz_env $83
	mz_length 6
	mz_note CS4
	mz_length 18
	mz_note E3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note A3
	mz_length 6
	mz_note CS4
	mz_length 12
	mz_note E4
	mz_duty $80
	mz_vibon 100, 1, 2
	mz_length 18
	mz_env $64
	mz_note A4
	mz_length 36
	mz_env $76
	mz_note A4
	mz_duty $80
	mz_vibon 12, 1, 2
	mz_env $83
	mz_length 6
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 6
	mz_note FS4
	mz_length 18
	mz_note E4
	mz_note D4
	mz_note FS4
	mz_note E4
	mz_length 12
	mz_note E3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note FS3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note E3
	mz_end

Seq048:
	mz_duty $80
	mz_length 12
	mz_rest
	mz_vibon 23, 1, 2
	mz_env $83
	mz_length 6
	mz_note CS4
	mz_length 18
	mz_note E3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note A3
	mz_length 6
	mz_note CS4
	mz_length 12
	mz_note E4
	mz_duty $80
	mz_vibon 6, 1, 2
	mz_length 18
	mz_env $64
	mz_note A4
	mz_length 36
	mz_env $76
	mz_note A4
	mz_duty $C0
	mz_vibon 23, 1, 2
	mz_env $83
	mz_length 6
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 6
	mz_note FS4
	mz_length 18
	mz_note E4
	mz_note D4
	mz_note FS4
	mz_note E4
	mz_length 6
	mz_note A3
	mz_note FS3
	mz_note F3
	mz_length 12
	mz_note E3
	mz_length 18
	mz_note CS3
	mz_length 6
	mz_note CS3
	mz_end

Seq049:
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note E3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note E3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note FS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_length 6
	mz_note E4
	mz_note DS4
	mz_note D4
	mz_length 12
	mz_note CS4
	mz_length 18
	mz_note A3
	mz_length 6
	mz_note A3
	mz_end

Seq050:
	mz_vibon 27, 1, 2
	mz_duty $80
	mz_env $83
	mz_length 18
	mz_rest
	mz_length 6
	mz_note CS4
	mz_length 18
	mz_note E3
	mz_length 12
	mz_note DS3
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note A3
	mz_length 6
	mz_note CS4
	mz_length 12
	mz_note E4
	mz_duty $80
	mz_vibon 100, 1, 2
	mz_length 18
	mz_env $64
	mz_note A4
	mz_length 36
	mz_env $76
	mz_note A4
	mz_duty $80
	mz_vibon 24, 1, 2
	mz_env $83
	mz_length 6
	mz_note E4
	mz_length 12
	mz_note FS4
	mz_length 6
	mz_note FS4
	mz_length 18
	mz_note E4
	mz_note D4
	mz_note FS4
	mz_length 66
	mz_env $64
	mz_note E4
	mz_end

Seq051:
	mz_length 6
	mz_vibon 17, 1, 2
	mz_effon 12, 1
	mz_duty $40
	mz_env $83
	mz_note E3
	mz_note GS3
	mz_note B3
	mz_length 18
	mz_note D4
	mz_env $82
	mz_note GS4
	mz_env $83
	mz_length 6
	mz_note GS3
	mz_note B3
	mz_note D4
	mz_length 18
	mz_note CS4
	mz_note E4
	mz_length 30
	mz_note A4
	mz_length 6
	mz_note GS3
	mz_note FS3
	mz_note B3
	mz_note DS4
	mz_length 18
	mz_note FS4
	mz_note B4
	mz_note B3
	mz_length 12
	mz_note GS3
	mz_length 6
	mz_note GS4
	mz_length 12
	mz_note GS3
	mz_effoff
	mz_length 6
	mz_note GS3
	mz_length 12
	mz_note GS2
	mz_length 6
	mz_env $64
	mz_note GS2
	mz_env $82
	mz_length 12
	mz_note A2
	mz_length 6
	mz_note B2
	mz_end

Seq052:
	mz_length 12
	mz_env $21
	mz_note E3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note GS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note B2
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note A3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS4
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note CS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note B3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note DS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note FS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_note DS3
	mz_length 6
	mz_rest
	mz_length 12
	mz_env $21
	mz_length 12
	mz_note E2
	mz_length 6
	mz_note E2
	mz_length 12
	mz_note E3
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note E3
	mz_length 6
	mz_note FS2
	mz_length 12
	mz_note G2
	mz_length 6
	mz_note GS2
	mz_end

Seq053:
	mz_duty $40
	mz_vibon 23, 1, 2
	mz_length 6
	mz_rest
	mz_note E3
	mz_note GS3
	mz_note B3
	mz_length 18
	mz_note D4
	mz_env $82
	mz_note GS4
	mz_env $83
	mz_length 6
	mz_note GS3
	mz_note B3
	mz_note D4
	mz_length 18
	mz_note CS4
	mz_note E4
	mz_length 30
	mz_note A4
	mz_length 6
	mz_note GS3
	mz_note FS3
	mz_note B3
	mz_note DS4
	mz_length 18
	mz_note FS4
	mz_note B4
	mz_note B3
	mz_length 12
	mz_note GS3
	mz_length 6
	mz_note GS4
	mz_length 12
	mz_note GS3
	mz_length 6
	mz_note GS3
	mz_length 12
	mz_note GS2
	mz_length 6
	mz_env $82
	mz_note GS2
	mz_length 12
	mz_note A2
	mz_end

Tune02_Ch1:
	mz_seq 54
	mz_seq 54
	mz_seq 57
	mz_end

Tune02_Ch3:
	mz_trans -12
	mz_seq 55
	mz_trans -12
	mz_seq 55
	mz_trans -12
	mz_seq 58
	mz_end

Tune02_Ch2:
	mz_seq 56
	mz_seq 56
	mz_seq 59
	mz_end

Tune02_Ch4:
	mz_loop 2
	mz_seq 119
	mz_seq 120
	mz_end

Seq119:
	mz_drum 0, 6
	mz_drum 0, 6
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 0, 6
	mz_drum 0, 6
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 2, 6
	mz_drum 1, 12
	mz_drum 2, 6
	mz_drum 2, 6
	mz_end

Seq120:
	mz_length 12
	mz_drum 0
	mz_drum 0
	mz_length 6
	mz_drum 0
	mz_length 12
	mz_drum 0
	mz_length 18
	mz_drum 1
	mz_length 48
	mz_rest
	mz_length 6
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_length 6
	mz_drum 0
	mz_drum 0
	mz_length 12
	mz_drum 0
	mz_length 6
	mz_drum 0
	mz_length 12
	mz_drum 0
	mz_length 24
	mz_drum 0
	mz_end

Seq054:
	mz_env $93
	mz_duty $80
	mz_vibon 12, 1, 2
	mz_length 18
	mz_note E3
	mz_env $A3
	mz_length 6
	mz_note E3
	mz_note B2
	mz_note B2
	mz_note D3
	mz_note DS3
	mz_note E3
	mz_env $A3
	mz_length 12
	mz_note GS4
	mz_note FS4
	mz_note GS4
	mz_length 6
	mz_note B2
	mz_end

Seq055:
	mz_env $21
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_wave $66,$44,$00,$00,$00,$22,$00,$00,$77,$99,$00,$00,$00,$00,$44,$00
	mz_vibon 12, 1, 2
	mz_length 18
	mz_note E2
	mz_length 6
	mz_note E2
	mz_note D3
	mz_note E3
	mz_note E2
	mz_note B1
	mz_note E2
	mz_length 12
	mz_note GS2
	mz_note A2
	mz_note B2
	mz_length 6
	mz_note B1
	mz_end

Seq056:
	mz_duty $80
	mz_vibon 12, 1, 2
	mz_env $93
	mz_length 18
	mz_note GS2
	mz_env $A3
	mz_length 6
	mz_note GS2
	mz_note GS2
	mz_note GS2
	mz_note B2
	mz_note A2
	mz_note GS2
	mz_env $A3
	mz_length 12
	mz_note E4
	mz_note DS4
	mz_note E4
	mz_length 6
	mz_note GS2
	mz_end

Seq057:
	mz_env $A3
	mz_length 6
	mz_note A3
	mz_note GS3
	mz_note FS3
	mz_note GS3
	mz_note A3
	mz_length 12
	mz_note AS3
	mz_env $A3
	mz_note B3
	mz_env $A3
	mz_length 6
	mz_note F4
	mz_vibon 6, 1, 2
	mz_env $A3
	mz_length 12
	mz_note FS4
	mz_env $A3
	mz_length 6
	mz_note F4
	mz_env $A3
	mz_length 12
	mz_note FS4
	mz_env $A3
	mz_length 6
	mz_note F4
	mz_env $A3
	mz_length 24
	mz_note FS4
	mz_env $93
	mz_vibon 12, 1, 2
	mz_length 6
	mz_note A3
	mz_note FS3
	mz_note DS3
	mz_env $A3
	mz_length 12
	mz_note B2
	mz_env $93
	mz_length 6
	mz_note DS3
	mz_length 12
	mz_note FS3
	mz_length 24
	mz_note E3
	mz_end

Seq058:
	mz_env $21
	mz_length 12
	mz_note FS3
	mz_note E3
	mz_length 6
	mz_note FS3
	mz_length 12
	mz_note E3
	mz_env $21
	mz_length 18
	mz_note B3
	mz_length 60
	mz_rest
	mz_env $21
	mz_length 30
	mz_note B2
	mz_note FS3
	mz_env $21
	mz_length 12
	mz_note E2
	mz_end

Seq059:
	mz_env $A3
	mz_length 6
	mz_note FS3
	mz_note E3
	mz_note DS3
	mz_note E3
	mz_note FS3
	mz_length 12
	mz_note E3
	mz_env $A3
	mz_note DS3
	mz_env $A3
	mz_length 6
	mz_note E4
	mz_vibon 5, 1, 2
	mz_env $A3
	mz_length 12
	mz_note F4
	mz_env $A3
	mz_length 6
	mz_note E4
	mz_env $A3
	mz_length 12
	mz_note F4
	mz_env $A3
	mz_length 6
	mz_note E4
	mz_env $A3
	mz_length 24
	mz_note F4
	mz_env $93
	mz_vibon 12, 1, 2
	mz_length 6
	mz_note FS3
	mz_note DS3
	mz_note B2
	mz_env $A3
	mz_length 12
	mz_note FS2
	mz_env $93
	mz_length 6
	mz_note B2
	mz_length 12
	mz_note DS3
	mz_length 24
	mz_note GS2
	mz_end

Tune03_Ch1:
	mz_trans -7
	mz_seq 69
	mz_trans -7
	mz_seq 72
	mz_trans -7
	mz_seq 60
	mz_trans -7
	mz_seq 69
	mz_trans -7
	mz_seq 78
	mz_trans -7
	mz_seq 75
	mz_trans -7
	mz_seq 81
	mz_trans -7
	mz_seq 84
	mz_trans -7
	mz_seq 60
	mz_trans 5
	mz_seq 87
	mz_trans -7
	mz_seq 90
	mz_trans -7
	mz_seq 93
	mz_trans -7
	mz_seq 96
	mz_trans -7
	mz_seq 66
	mz_jump Tune03_Ch1

Tune03_Ch3:
	mz_trans -19
	mz_seq 70
	mz_trans -19
	mz_seq 73
	mz_trans -19
	mz_seq 61
	mz_trans -19
	mz_seq 70
	mz_trans -19
	mz_seq 79
	mz_trans -19
	mz_seq 76
	mz_trans -19
	mz_seq 82
	mz_trans -19
	mz_seq 85
	mz_trans -19
	mz_seq 61
	mz_trans -19
	mz_seq 88
	mz_trans -19
	mz_seq 91
	mz_trans -19
	mz_seq 94
	mz_trans -19
	mz_seq 97
	mz_trans -19
	mz_seq 67
	mz_jump Tune03_Ch3

Tune03_Ch2:
	mz_trans -7
	mz_seq 71
	mz_trans -7
	mz_seq 74
	mz_trans -7
	mz_seq 62
	mz_trans -7
	mz_seq 71
	mz_trans -7
	mz_seq 80
	mz_trans -7
	mz_seq 77
	mz_trans -7
	mz_seq 83
	mz_trans -7
	mz_seq 86
	mz_trans -7
	mz_seq 62
	mz_trans -7
	mz_seq 89
	mz_trans -7
	mz_seq 92
	mz_trans -7
	mz_seq 95
	mz_trans -7
	mz_seq 98
	mz_trans -7
	mz_seq 68
	mz_jump Tune03_Ch2

Tune03_Ch4:
	mz_seq 122
.loop:
	mz_loop 4
	mz_seq 121
	mz_seq 124
	mz_loop 8
	mz_seq 123
	mz_seq 124
	mz_loop 4
	mz_seq 121
	mz_loop 16
	mz_seq 123
	mz_loop 4
	mz_seq 121
	mz_seq 124
	mz_jump Tune03_Ch4.loop

Seq124:
	mz_manual
	mz_drum 0, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_drum 1, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_drum 0, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_drum 1, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_drum 0, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_drum 1, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_length 32
	mz_drum 4
	mz_length 8
	mz_drum 4
	mz_drum 4
	mz_drum 4
	mz_drum 4
	mz_manual
	mz_end

Seq123:
	mz_drum 0, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_drum 1, 16
	mz_drum 2, 8
	mz_drum 2, 8
	mz_end

Seq122:
	mz_length 16
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_drum 4
	mz_drum 2
	mz_drum 4
	mz_drum 4
	mz_length 32
	mz_drum 4
	mz_length 8
	mz_drum 4
	mz_drum 4
	mz_drum 4
	mz_drum 4
	mz_manual
	mz_end

Seq121:
	mz_drum 0, 16
	mz_drum 2, 16
	mz_drum 1, 16
	mz_drum 2, 16
	mz_drum 0, 16
	mz_drum 2, 16
	mz_drum 1, 16
	mz_drum 2, 16
	mz_end

Seq060:
	mz_env $93
	mz_vibon 22, 1, 2
	mz_length 24
	mz_note C3
	mz_note A3
	mz_length 16
	mz_note G3
	mz_note AS3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_length 24
	mz_note D4
	mz_note C4
	mz_length 16
	mz_note G4
	mz_note G4
	mz_note F4
	mz_note F4
	mz_note F4
	mz_length 24
	mz_note AS4
	mz_note A4
	mz_note G4
	mz_note F4
	mz_length 16
	mz_note E4
	mz_note F4
	mz_vibon 52, 1, 2
	mz_length 128
	mz_note C4
	mz_viboff
	mz_end

Seq061:
	mz_length 16
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_end

Seq062:
	mz_length 16
	mz_env $93
	mz_rest
	mz_duty $C0
	mz_length 32
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_length 16
	mz_note A3
	mz_end

Seq063:	; not used by any tune list
	mz_env $A3
	mz_length 24
	mz_note CS3
	mz_note G4
	mz_note F4
	mz_length 16
	mz_note FS4
	mz_length 40
	mz_note E4
	mz_length 24
	mz_note D3
	mz_note AS4
	mz_note D5
	mz_length 16
	mz_note A4
	mz_length 40
	mz_note DS5
	mz_length 24
	mz_note DS3
	mz_note G4
	mz_length 8
	mz_note E4
	mz_length 24
	mz_note F4
	mz_length 48
	mz_note B5
	mz_length 24
	mz_note FS4
	mz_length 16
	mz_note C5
	mz_length 8
	mz_note CS5
	mz_length 16
	mz_note D5
	mz_length 8
	mz_note E5
	mz_length 16
	mz_note F5
	mz_length 8
	mz_note G5
	mz_length 16
	mz_note GS5
	mz_length 8
	mz_note AS5
	mz_note B5
	mz_end

Seq064:	; not used by any tune list
	mz_env $21
	mz_length 16
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_length 32
	mz_note AS2
	mz_end

Seq065:	; not used by any tune list; entry length mode unknown; parsed in LENGTH mode (a MANUAL parse gives notes past the table)
	mz_rest
	mz_env $93
	mz_length 32
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_length 48
	mz_note A3
	mz_end

Seq066:
	mz_env $85
	mz_length 80
	mz_note CS4
	mz_length 8
	mz_note CS4
	mz_note GS3
	mz_note AS3
	mz_note FS3
	mz_note GS3
	mz_note DS3
	mz_length 16
	mz_note E3
	mz_note G3
	mz_note C4
	mz_note E4
	mz_note AS3
	mz_note C4
	mz_note G3
	mz_note E3
	mz_end

Seq067:
	mz_env $21
	mz_length 16
	mz_note CS3
	mz_env $21
	mz_note GS2
	mz_env $21
	mz_note GS2
	mz_env $21
	mz_note CS3
	mz_env $21
	mz_note CS3
	mz_env $21
	mz_note GS2
	mz_env $21
	mz_note GS2
	mz_env $21
	mz_note GS2
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note G2
	mz_env $21
	mz_note G2
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note E3
	mz_env $21
	mz_note AS3
	mz_note G3
	mz_end

Seq068:
	mz_rest
	mz_env $A4
	mz_note F3
	mz_length 8
	mz_note CS4
	mz_note GS4
	mz_length 32
	mz_note FS3
	mz_note F3
	mz_note DS3
	mz_note E3
	mz_note G3
	mz_note C4
	mz_length 16
	mz_note C4
	mz_end

Seq069:
	mz_length 16
	mz_rest
	mz_duty $80
	mz_vibon 28, 1, 2
	mz_env $93
	mz_note F5
	mz_note C5
	mz_note D5
	mz_note AS4
	mz_note C5
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note C4
	mz_note D4
	mz_note CS4
	mz_viboff
	mz_end

Seq070:
	mz_env $21
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_wave $44,$44,$00,$00,$00,$00,$00,$00,$66,$88,$00,$00,$00,$00,$00,$00
	mz_vibon 12, 1, 2
	mz_length 16
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note AS3
	mz_env $21
	mz_note AS2
	mz_env $21
	mz_note A3
	mz_note G3
	mz_note F3
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note A3
	mz_note GS3
	mz_end

Seq071:
	mz_length 16
	mz_rest
	mz_duty $80
	mz_env $85
	mz_note A3
	mz_note A3
	mz_note G3
	mz_note D3
	mz_note F3
	mz_note C3
	mz_note AS2
	mz_note C3
	mz_note F3
	mz_note F3
	mz_note F3
	mz_end

Seq072:
	mz_length 64
	mz_note C4
	mz_end

Seq073:
	mz_env $21
	mz_length 16
	mz_note G3
	mz_env $21
	mz_note E3
	mz_note C3
	mz_note G3
	mz_end

Seq074:
	mz_length 32
	mz_note E3
	mz_length 8
	mz_env $93
	mz_note G3
	mz_length 24
	mz_note G3
	mz_end

Seq075:
	mz_env $85
	mz_length 8
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note B3
	mz_note C4
	mz_length 16
	mz_note F4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_length 8
	mz_note G3
	mz_note A3
	mz_env $78
	mz_vibon 36, 1, 2
	mz_length 80
	mz_note G3
	mz_env $85
	mz_length 8
	mz_note G3
	mz_note C3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_note AS3
	mz_note B3
	mz_end

Seq076:
	mz_env $21
	mz_length 16
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note E4
	mz_env $21
	mz_note G2
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note E4
	mz_env $21
	mz_note G2
	mz_note E4
	mz_end

Seq077:
	mz_duty $40
	mz_env $A4
	mz_length 16
	mz_note C3
	mz_note A3
	mz_env $A3
	mz_length 8
	mz_note F4
	mz_note C5
	mz_env $A4
	mz_length 32
	mz_note AS3
	mz_length 16
	mz_note A3
	mz_env $A3
	mz_length 8
	mz_note C5
	mz_note F4
	mz_env $A4
	mz_length 32
	mz_note A3
	mz_length 16
	mz_note G3
	mz_env $A3
	mz_length 8
	mz_note C4
	mz_note G4
	mz_env $A4
	mz_length 32
	mz_note G3
	mz_length 16
	mz_note G3
	mz_env $A3
	mz_length 8
	mz_note G4
	mz_note C4
	mz_env $A4
	mz_length 16
	mz_note AS3
	mz_end

Seq078:
	mz_env $A3
	mz_length 8
	mz_note C4
	mz_note G2
	mz_note C3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_note A3
	mz_note B3
	mz_end

Seq079:
	mz_env $21
	mz_length 16
	mz_note G3
	mz_env $21
	mz_note E3
	mz_env $21
	mz_note C3
	mz_note FS3
	mz_end

Seq080:
	mz_env $A3
	mz_length 32
	mz_note E3
	mz_length 8
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_end

Seq081:
	mz_env $A4
	mz_length 8
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note B3
	mz_note C4
	mz_length 16
	mz_note F4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_length 8
	mz_note G3
	mz_note A3
	mz_env $78
	mz_length 88
	mz_note C4
	mz_env $85
	mz_length 8
	mz_note C4
	mz_note AS3
	mz_note C4
	mz_note AS3
	mz_note C4
	mz_note AS3
	mz_end

Seq082:
	mz_env $21
	mz_length 16
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note E4
	mz_env $21
	mz_note G2
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note E4
	mz_env $21
	mz_note G2
	mz_note G3
	mz_end

Seq083:
	mz_rest
	mz_env $A4
	mz_note A3
	mz_env $A3
	mz_length 8
	mz_note F4
	mz_note C5
	mz_env $A4
	mz_length 32
	mz_note AS3
	mz_length 16
	mz_note A3
	mz_env $A3
	mz_length 8
	mz_note C5
	mz_note F4
	mz_env $A4
	mz_length 32
	mz_note A3
	mz_length 16
	mz_note G3
	mz_env $A3
	mz_length 8
	mz_note C4
	mz_note G4
	mz_env $A4
	mz_length 32
	mz_note G3
	mz_length 16
	mz_note G3
	mz_env $A3
	mz_length 8
	mz_note G4
	mz_note C4
	mz_length 16
	mz_note AS3
	mz_end

Seq084:
	mz_env $78
	mz_length 8
	mz_note C4
	mz_note AS3
	mz_note C4
	mz_note AS3
	mz_note C4
	mz_env $A3
	mz_length 16
	mz_note GS4
	mz_note DS4
	mz_note F4
	mz_env $A3
	mz_length 48
	mz_note C4
	mz_env $A3
	mz_length 24
	mz_rest
	mz_length 16
	mz_note D4
	mz_note CS4
	mz_length 32
	mz_note C4
	mz_length 8
	mz_note C3
	mz_length 24
	mz_note C4
	mz_end

Seq085:
	mz_env $21
	mz_length 16
	mz_note GS3
	mz_env $21
	mz_note DS4
	mz_env $21
	mz_note DS3
	mz_env $21
	mz_note GS4
	mz_env $21
	mz_note GS3
	mz_env $21
	mz_length 24
	mz_note DS4
	mz_env $21
	mz_length 8
	mz_note DS3
	mz_length 16
	mz_note E3
	mz_length 32
	mz_note F3
	mz_length 16
	mz_note A3
	mz_note GS3
	mz_length 64
	mz_note G3
	mz_end

Seq086:
	mz_env $A4
	mz_length 16
	mz_note GS3
	mz_note C4
	mz_env $A3
	mz_length 8
	mz_note GS3
	mz_note GS4
	mz_env $A4
	mz_length 32
	mz_note C4
	mz_length 16
	mz_note C4
	mz_env $A3
	mz_length 8
	mz_note GS4
	mz_note GS3
	mz_env $A4
	mz_length 16
	mz_note AS3
	mz_length 32
	mz_note GS3
	mz_env $A3
	mz_length 16
	mz_note F3
	mz_note F3
	mz_length 32
	mz_note E3
	mz_env $A3
	mz_length 8
	mz_note G3
	mz_length 24
	mz_note G4
	mz_end

Seq087:
	mz_vibon 30, 1, 2
	mz_env $68
	mz_length 88
	mz_note F4
	mz_env $78
	mz_vibon 36, 1, 2
	mz_length 8
	mz_note C4
	mz_note D4
	mz_note C4
	mz_length 16
	mz_note D4
	mz_length 128
	mz_note C4
	mz_length 88
	mz_note A3
	mz_length 8
	mz_note F3
	mz_note G3
	mz_note F3
	mz_length 16
	mz_note G3
	mz_length 128
	mz_note F3
	mz_end

Seq088:
	mz_viboff
	mz_env $21
	mz_length 16
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_end

Seq089:
	mz_env $A3
	mz_rest
	mz_length 32
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_length 16
	mz_note A3
	mz_end

Seq090:
	mz_env $87
	mz_vibon 48, 1, 2
	mz_length 80
	mz_note F5
	mz_env $88
	mz_length 8
	mz_note F5
	mz_note C5
	mz_note D5
	mz_note AS4
	mz_note C5
	mz_note G4
	mz_env $87
	mz_length 128
	mz_note A4
	mz_viboff
	mz_end

Seq091:
	mz_env $21
	mz_length 16
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note F4
	mz_env $21
	mz_note F3
	mz_env $21
	mz_note C4
	mz_env $21
	mz_note C3
	mz_env $21
	mz_note C4
	mz_end

Seq092:
	mz_duty $40
	mz_rest
	mz_note A3
	mz_env $A5
	mz_length 8
	mz_note F4
	mz_note C5
	mz_env $A4
	mz_length 32
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_length 16
	mz_note A3
	mz_env $A5
	mz_length 8
	mz_note C5
	mz_note F4
	mz_env $A4
	mz_length 16
	mz_note AS3
	mz_env $A5
	mz_length 8
	mz_note C4
	mz_note F3
	mz_env $A4
	mz_length 16
	mz_note A3
	mz_env $A5
	mz_length 8
	mz_note C3
	mz_note F2
	mz_env $A4
	mz_length 16
	mz_note G3
	mz_end

Seq093:
	mz_env $87
	mz_length 80
	mz_note E5
	mz_env $88
	mz_length 8
	mz_note E5
	mz_note B4
	mz_note CS5
	mz_note A4
	mz_note B4
	mz_note FS4
	mz_env $87
	mz_length 128
	mz_note G4
	mz_end

Seq094:
	mz_env $21
	mz_length 16
	mz_note E3
	mz_env $21
	mz_note B3
	mz_env $21
	mz_note B2
	mz_env $21
	mz_note E4
	mz_env $21
	mz_note E3
	mz_env $21
	mz_note B3
	mz_env $21
	mz_note B2
	mz_env $21
	mz_note B3
	mz_env $21
	mz_note DS3
	mz_env $21
	mz_note AS3
	mz_env $21
	mz_note AS2
	mz_env $21
	mz_note DS4
	mz_env $21
	mz_note DS3
	mz_env $21
	mz_note AS3
	mz_env $21
	mz_note AS2
	mz_env $21
	mz_note AS3
	mz_end

Seq095:
	mz_rest
	mz_note GS3
	mz_env $A5
	mz_length 8
	mz_note E4
	mz_note B4
	mz_env $A4
	mz_length 32
	mz_note A3
	mz_note GS3
	mz_note FS3
	mz_length 16
	mz_note G3
	mz_env $A5
	mz_length 8
	mz_note AS4
	mz_note DS4
	mz_env $A4
	mz_length 16
	mz_note GS3
	mz_env $A5
	mz_length 8
	mz_note AS3
	mz_note DS3
	mz_env $A4
	mz_length 16
	mz_note G3
	mz_env $A5
	mz_length 8
	mz_note AS2
	mz_note DS2
	mz_env $A4
	mz_length 16
	mz_note F3
	mz_end

Seq096:
	mz_env $87
	mz_length 80
	mz_note DS5
	mz_env $88
	mz_length 8
	mz_note DS5
	mz_note AS4
	mz_note C5
	mz_note GS4
	mz_note AS4
	mz_note F4
	mz_env $87
	mz_length 128
	mz_note FS4
	mz_end

Seq097:
	mz_env $21
	mz_length 16
	mz_note DS3
	mz_env $21
	mz_note AS3
	mz_env $21
	mz_note AS2
	mz_env $21
	mz_note DS4
	mz_env $21
	mz_note DS3
	mz_env $21
	mz_note AS3
	mz_env $21
	mz_note AS2
	mz_env $21
	mz_note AS3
	mz_env $21
	mz_note D3
	mz_env $21
	mz_note A3
	mz_env $21
	mz_note A2
	mz_env $21
	mz_note D4
	mz_env $21
	mz_note D3
	mz_env $21
	mz_note A3
	mz_env $21
	mz_note A2
	mz_env $21
	mz_note A3
	mz_end

Seq098:
	mz_rest
	mz_env $A5
	mz_note G3
	mz_length 8
	mz_note DS4
	mz_note AS4
	mz_env $A4
	mz_length 32
	mz_note GS3
	mz_note G3
	mz_note F3
	mz_length 16
	mz_note FS3
	mz_env $A5
	mz_length 8
	mz_note A4
	mz_note D4
	mz_env $A4
	mz_length 16
	mz_note G3
	mz_env $A5
	mz_length 8
	mz_note A3
	mz_note D3
	mz_env $A4
	mz_length 16
	mz_note FS3
	mz_env $A5
	mz_length 8
	mz_note A2
	mz_note D2
	mz_env $A4
	mz_length 16
	mz_note E3
	mz_end

Tune04_Ch3:
	mz_trans -14
	mz_seq 114
	mz_trans -14
	mz_seq 99
	mz_trans -14
	mz_seq 99
	mz_trans -14
	mz_seq 102
	mz_trans -14
	mz_seq 105
	mz_trans -14
	mz_seq 108
	mz_trans -14
	mz_seq 111
	mz_jump Tune04_Ch3

Tune04_Ch1:
	mz_trans -2
	mz_seq 115
	mz_trans -2
	mz_seq 100
	mz_trans -2
	mz_seq 100
	mz_trans -2
	mz_seq 103
	mz_trans -2
	mz_seq 106
	mz_trans -2
	mz_seq 109
	mz_trans -2
	mz_seq 112
	mz_jump Tune04_Ch1

Tune04_Ch2:
	mz_trans -2
	mz_seq 116
	mz_trans -2
	mz_seq 101
	mz_trans -2
	mz_seq 101
	mz_trans -2
	mz_seq 104
	mz_trans -2
	mz_seq 107
	mz_trans -2
	mz_seq 110
	mz_trans -2
	mz_seq 113
	mz_jump Tune04_Ch2

Tune04_Ch4:
	mz_seq 114
	mz_loop 7
	mz_seq 118
	mz_jump Tune04_Ch4

Seq118:
	mz_manual
	mz_drum 11, 12
	mz_drum 8, 6
	mz_drum 8, 6
	mz_drum 9, 12
	mz_drum 10, 6
	mz_drum 10, 6
	mz_drum 8, 6
	mz_drum 8, 6
	mz_drum 8, 6
	mz_drum 8, 6
	mz_drum 9, 12
	mz_drum 10, 6
	mz_drum 10, 6
	mz_drum 11, 12
	mz_drum 8, 6
	mz_drum 8, 6
	mz_drum 9, 12
	mz_drum 10, 6
	mz_drum 10, 6
	mz_drum 8, 6
	mz_drum 10, 6
	mz_drum 8, 6
	mz_drum 10, 6
	mz_drum 8, 6
	mz_drum 10, 6
	mz_drum 10, 6
	mz_drum 10, 6
	mz_end

Seq099:
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_length 12
	mz_note AS2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note AS2
	mz_length 12
	mz_note D3
	mz_note F3
	mz_length 12
	mz_note C3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note C3
	mz_length 12
	mz_note E3
	mz_note G3
	mz_length 12
	mz_note F3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note A3
	mz_note C4
	mz_length 12
	mz_note F3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note A3
	mz_note C4
	mz_end

Seq100:
	mz_env $96
	mz_length 12
	mz_note D4
	mz_env $92
	mz_note E4
	mz_note F4
	mz_note G4
	mz_env $96
	mz_vibon 18, -5, 6
	mz_length 24
	mz_note A4
	mz_length 24
	mz_vibon 14, 1, 2
	mz_env $96
	mz_note A3
	mz_length 12
	mz_note AS3
	mz_env $92
	mz_note A4
	mz_note G4
	mz_note F4
	mz_env $96
	mz_note E4
	mz_env $92
	mz_note D4
	mz_note C4
	mz_note D4
	mz_env $96
	mz_length 96
	mz_note A3
	mz_end

Seq101:
	mz_vibon 6, 1, 2
	mz_duty $C0
	mz_env $A1
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note D3
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note D3
	mz_note A2
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note D3
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note D3
	mz_note A2
	mz_length 6
	mz_note AS2
	mz_length 12
	mz_note F3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note F3
	mz_note D3
	mz_length 6
	mz_note C3
	mz_length 12
	mz_note G3
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note G3
	mz_note E3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note A3
	mz_length 6
	mz_note A3
	mz_length 12
	mz_note A3
	mz_length 6
	mz_note D3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_note A3
	mz_note AS3
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note A3
	mz_vibon 12, 1, 2
	mz_end

Seq102:
	mz_length 12
	mz_note G3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note AS3
	mz_note D4
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_length 12
	mz_note A2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note CS3
	mz_note E3
	mz_length 12
	mz_note AS2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note AS2
	mz_length 12
	mz_note D3
	mz_note F3
	mz_length 12
	mz_note A2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note C3
	mz_note E3
	mz_length 12
	mz_note A2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note C3
	mz_note E3
	mz_end

Seq103:
	mz_duty $40
	mz_env $83
	mz_length 12
	mz_note G4
	mz_env $84
	mz_note A4
	mz_note AS4
	mz_note G4
	mz_env $83
	mz_note F4
	mz_env $84
	mz_note G4
	mz_note A4
	mz_note F4
	mz_env $83
	mz_note E4
	mz_env $84
	mz_note F4
	mz_note G4
	mz_note E4
	mz_env $83
	mz_note D4
	mz_env $84
	mz_note E4
	mz_note F4
	mz_note D4
	mz_duty $80
	mz_env $83
	mz_length 60
	mz_note E4
	mz_duty $40
	mz_length 6
	mz_note E4
	mz_note F4
	mz_env $84
	mz_length 12
	mz_note E4
	mz_env $83
	mz_length 6
	mz_note D4
	mz_note C4
	mz_end

Seq104:
	mz_duty $40
	mz_env $83
	mz_length 12
	mz_note E4
	mz_env $84
	mz_note F4
	mz_note G4
	mz_note E4
	mz_env $83
	mz_note D4
	mz_env $84
	mz_note E4
	mz_note F4
	mz_note D4
	mz_env $83
	mz_note CS4
	mz_env $84
	mz_note D4
	mz_note E4
	mz_note CS4
	mz_env $83
	mz_note AS3
	mz_env $84
	mz_note C4
	mz_note D4
	mz_note AS3
	mz_env $83
	mz_note C4
	mz_env $84
	mz_note A3
	mz_length 6
	mz_note F3
	mz_note E3
	mz_note DS3
	mz_note E3
	mz_env $83
	mz_length 12
	mz_note C4
	mz_env $84
	mz_length 6
	mz_note E3
	mz_note F3
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note AS3
	mz_note A3
	mz_end

Seq105:
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_end

Seq106:
	mz_env $96
	mz_length 6
	mz_note D4
	mz_note C4
	mz_length 42
	mz_note D4
	mz_length 42
	mz_rest
	mz_end

Seq107:
	mz_env $A1
	mz_length 6
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note A2
	mz_note D3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_note A3
	mz_note F3
	mz_note G3
	mz_env $96
	mz_length 30
	mz_note A3
	mz_end

Seq108:
	mz_length 12
	mz_note G3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note AS3
	mz_note D4
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_length 12
	mz_note A2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note CS3
	mz_note E3
	mz_length 12
	mz_note AS2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note AS2
	mz_length 12
	mz_note D3
	mz_note F3
	mz_length 12
	mz_note A2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note C3
	mz_note E3
	mz_length 12
	mz_note A2
	mz_length 6
	mz_rest
	mz_length 6
	mz_note A2
	mz_length 12
	mz_note C3
	mz_note E3
	mz_end

Seq109:
	mz_env $83
	mz_length 12
	mz_note G4
	mz_env $84
	mz_note A4
	mz_note AS4
	mz_note G4
	mz_env $83
	mz_note F4
	mz_env $84
	mz_note G4
	mz_note A4
	mz_note F4
	mz_env $83
	mz_note E4
	mz_env $84
	mz_note F4
	mz_note G4
	mz_note E4
	mz_env $83
	mz_note D4
	mz_env $84
	mz_note E4
	mz_note F4
	mz_note D4
	mz_env $83
	mz_length 60
	mz_note E4
	mz_length 6
	mz_note E4
	mz_note F4
	mz_env $84
	mz_length 12
	mz_note E4
	mz_env $83
	mz_length 6
	mz_note D4
	mz_note C4
	mz_end

Seq110:
	mz_env $84
	mz_length 6
	mz_note AS2
	mz_note A2
	mz_note AS2
	mz_note G2
	mz_env $83
	mz_length 12
	mz_note G3
	mz_env $84
	mz_note E3
	mz_length 6
	mz_note A2
	mz_note GS2
	mz_note A2
	mz_note F2
	mz_env $83
	mz_length 12
	mz_note F3
	mz_env $84
	mz_note D3
	mz_length 6
	mz_note A2
	mz_note GS2
	mz_note A2
	mz_note E2
	mz_env $83
	mz_length 12
	mz_note CS3
	mz_env $84
	mz_note A2
	mz_length 6
	mz_note AS2
	mz_note A2
	mz_note AS2
	mz_note F2
	mz_env $83
	mz_length 12
	mz_note D3
	mz_env $84
	mz_note A2
	mz_note C4
	mz_note A3
	mz_length 6
	mz_note F3
	mz_note E3
	mz_note DS3
	mz_note E3
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note E3
	mz_note F3
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note AS3
	mz_note A3
	mz_end

Seq111:
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_length 12
	mz_note D3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note F3
	mz_note A3
	mz_end

Seq112:
	mz_env $96
	mz_length 6
	mz_note F4
	mz_note E4
	mz_length 84
	mz_note D4
	mz_end

Seq113:
	mz_env $A1
	mz_length 6
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note A2
	mz_note D3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_note A3
	mz_note F3
	mz_note G3
	mz_env $96
	mz_length 30
	mz_note A3
	mz_end

Seq114:
	mz_env $20
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_wave $30,$00,$00,$00,$50,$00,$00,$00,$20,$00,$00,$AA,$00,$02,$00,$00
	mz_vibon 23, 1, 2
	mz_length 48
	mz_note D3
	mz_length 48
	mz_rest
	mz_vibon 8, 1, 2
	mz_length 12
	mz_note F3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note A3
	mz_note C4
	mz_length 12
	mz_note F3
	mz_length 6
	mz_rest
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note A3
	mz_note C4
	mz_end

Seq115:
	mz_duty $80
	mz_vibon 14, 2, 2
	mz_env $92
	mz_length 6
	mz_note A3
	mz_length 12
	mz_note F4
	mz_length 6
	mz_note F4
	mz_note F4
	mz_note A3
	mz_note F4
	mz_note G4
	mz_note F4
	mz_note A3
	mz_note F4
	mz_env $96
	mz_length 18
	mz_note F4
	mz_length 12
	mz_note G4
	mz_env $92
	mz_length 6
	mz_note F4
	mz_length 12
	mz_note A4
	mz_length 6
	mz_note A4
	mz_note A4
	mz_note F4
	mz_note G4
	mz_note A4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_vibon 15, 2, 3
	mz_env $96
	mz_length 30
	mz_note C4
	mz_end

Seq116:
	mz_duty $80
	mz_vibon 14, 2, 2
	mz_length 6
	mz_rest
	mz_env $92
	mz_length 12
	mz_note D4
	mz_length 6
	mz_note D4
	mz_length 12
	mz_note D4
	mz_length 6
	mz_note D4
	mz_note E4
	mz_length 12
	mz_note D4
	mz_length 6
	mz_note D4
	mz_env $96
	mz_length 18
	mz_note D4
	mz_length 12
	mz_note E4
	mz_env $92
	mz_length 6
	mz_note C4
	mz_length 12
	mz_note F4
	mz_length 6
	mz_note F4
	mz_note F4
	mz_note C4
	mz_note E4
	mz_note F4
	mz_note A3
	mz_note G3
	mz_note F3
	mz_length 18
	mz_note E3
	mz_env $A1
	mz_length 12
	mz_note A2
	mz_end

Tune06_Ch3:
	mz_trans -33
	mz_seq 128
	mz_trans -33
	mz_seq 131
	mz_trans -33
	mz_seq 134
	mz_end

Tune06_Ch2:
	mz_trans -33
	mz_seq 129
	mz_trans -33
	mz_seq 132
	mz_trans -33
	mz_seq 135
	mz_end

Tune06_Ch1:
	mz_trans -45
	mz_seq 130
	mz_trans -45
	mz_seq 133
	mz_trans -45
	mz_seq 136
	mz_end

Seq128:
	mz_env $A1
	mz_duty $80
	mz_length 12
	mz_note AS3
	mz_note AS4
	mz_note DS4
	mz_note F4
	mz_note AS3
	mz_note AS4
	mz_note DS4
	mz_note F4
	mz_note B3
	mz_note B4
	mz_note E4
	mz_note FS4
	mz_note B3
	mz_note B4
	mz_note E4
	mz_note FS4
	mz_note C4
	mz_note C5
	mz_note F4
	mz_note G4
	mz_note C4
	mz_note C5
	mz_note F4
	mz_note G4
	mz_note CS4
	mz_note CS5
	mz_note FS4
	mz_note GS4
	mz_note CS4
	mz_note CS5
	mz_note FS4
	mz_note GS4
	mz_end

Seq129:
	mz_env $92
	mz_length 12
	mz_duty $40
	mz_vibon 14, 2, 2
	mz_note AS5
	mz_note AS4
	mz_note F5
	mz_note AS4
	mz_note AS5
	mz_note AS4
	mz_note F5
	mz_note AS4
	mz_note B5
	mz_note B4
	mz_note FS5
	mz_note B4
	mz_note B5
	mz_note B4
	mz_note FS5
	mz_note B4
	mz_note C6
	mz_note C5
	mz_note G5
	mz_note C5
	mz_note C6
	mz_note C5
	mz_note G5
	mz_note C5
	mz_note CS6
	mz_note CS5
	mz_note GS5
	mz_note CS5
	mz_note CS6
	mz_note CS5
	mz_note GS5
	mz_note CS5
	mz_end

Seq130:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_env $20
	mz_length 6
	mz_note AS2
	mz_wave $00,$44,$00,$50,$30,$F2,$00,$60,$00,$99,$00,$50,$70,$F0,$44,$60
	mz_length 12
	mz_note AS3
	mz_length 6
	mz_note AS2
	mz_length 12
	mz_note AS3
	mz_length 6
	mz_note AS2
	mz_length 12
	mz_note AS3
	mz_length 6
	mz_note AS2
	mz_note AS3
	mz_note AS2
	mz_note AS3
	mz_length 18
	mz_note AS2
	mz_length 6
	mz_note B2
	mz_length 12
	mz_note B3
	mz_length 6
	mz_note B2
	mz_length 12
	mz_note B3
	mz_length 6
	mz_note B2
	mz_length 12
	mz_note B3
	mz_length 6
	mz_note B2
	mz_note B3
	mz_note B2
	mz_note B3
	mz_length 18
	mz_note B2
	mz_length 6
	mz_note C3
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note C3
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note C3
	mz_length 12
	mz_note C4
	mz_length 6
	mz_note C3
	mz_note C4
	mz_note C3
	mz_note C4
	mz_length 18
	mz_note C3
	mz_length 6
	mz_note CS3
	mz_length 12
	mz_note CS4
	mz_length 6
	mz_note CS3
	mz_length 12
	mz_note CS4
	mz_length 6
	mz_note CS3
	mz_length 12
	mz_note CS4
	mz_length 6
	mz_note CS3
	mz_note CS4
	mz_note CS3
	mz_note CS4
	mz_length 18
	mz_note CS3
	mz_end

Seq131:
	mz_env $A1
	mz_length 12
	mz_note D4
	mz_note D5
	mz_note G4
	mz_note A4
	mz_note D4
	mz_note D5
	mz_note G4
	mz_note A4
	mz_note DS4
	mz_note DS5
	mz_note GS4
	mz_note AS4
	mz_note DS4
	mz_note DS5
	mz_note GS4
	mz_note AS4
	mz_note E4
	mz_note E5
	mz_note A4
	mz_note B4
	mz_note E4
	mz_note E5
	mz_note A4
	mz_note B4
	mz_note F4
	mz_note F5
	mz_note AS4
	mz_note C5
	mz_note F4
	mz_note F5
	mz_note AS4
	mz_note C5
	mz_end

Seq132:
	mz_env $92
	mz_length 12
	mz_note D6
	mz_note D5
	mz_note A5
	mz_note D5
	mz_note D6
	mz_note D5
	mz_note A5
	mz_note D5
	mz_note DS6
	mz_note DS5
	mz_note AS5
	mz_note DS5
	mz_note DS6
	mz_note DS5
	mz_note AS5
	mz_note DS5
	mz_note E6
	mz_note E5
	mz_note B5
	mz_note E5
	mz_note E6
	mz_note E5
	mz_note B5
	mz_note E5
	mz_note F6
	mz_note F5
	mz_note C6
	mz_note F5
	mz_note F6
	mz_note F5
	mz_note C6
	mz_note F5
	mz_end

Seq133:
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note D4
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note D4
	mz_length 6
	mz_note D3
	mz_length 12
	mz_note D4
	mz_length 6
	mz_note D3
	mz_note D4
	mz_note D3
	mz_note D4
	mz_length 18
	mz_note D3
	mz_length 6
	mz_note DS3
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS3
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS3
	mz_length 12
	mz_note DS4
	mz_length 6
	mz_note DS3
	mz_note DS4
	mz_note DS3
	mz_note DS4
	mz_length 18
	mz_note DS3
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note E4
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note E4
	mz_length 6
	mz_note E3
	mz_length 12
	mz_note E4
	mz_length 6
	mz_note E3
	mz_note E4
	mz_note E3
	mz_note E4
	mz_length 18
	mz_note E3
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note F4
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note F4
	mz_length 6
	mz_note F3
	mz_length 12
	mz_note F4
	mz_length 6
	mz_note F3
	mz_note F4
	mz_note F3
	mz_note F4
	mz_length 18
	mz_note F3
	mz_end

Seq134:
	mz_env $A1
	mz_length 12
	mz_note G4
	mz_note G5
	mz_note C5
	mz_note D5
	mz_note G4
	mz_note G5
	mz_note C5
	mz_note D5
	mz_note GS4
	mz_note GS5
	mz_note CS5
	mz_note DS5
	mz_note GS4
	mz_note GS5
	mz_note CS5
	mz_note DS5
	mz_note A4
	mz_note A5
	mz_note D5
	mz_note E5
	mz_note A4
	mz_note A5
	mz_note D5
	mz_note E5
	mz_note AS4
	mz_note AS5
	mz_note DS5
	mz_note F5
	mz_length 6
	mz_note AS4
	mz_note A4
	mz_note GS4
	mz_note G4
	mz_note FS4
	mz_note F4
	mz_note E4
	mz_note DS4
	mz_end

Seq135:
	mz_env $92
	mz_length 12
	mz_note G6
	mz_note G5
	mz_note D6
	mz_note G5
	mz_note G6
	mz_note G5
	mz_note D6
	mz_note G5
	mz_note GS6
	mz_note GS5
	mz_note DS6
	mz_note GS5
	mz_note GS6
	mz_note GS5
	mz_note DS6
	mz_note GS5
	mz_note A6
	mz_note A5
	mz_note E6
	mz_note A5
	mz_note A6
	mz_note A5
	mz_note E6
	mz_note A5
	mz_note AS6
	mz_note AS5
	mz_note F6
	mz_note AS5
	mz_length 6
	mz_note AS6
	mz_note A6
	mz_note GS6
	mz_note G6
	mz_note FS6
	mz_note F6
	mz_note E6
	mz_note DS6
	mz_end

Seq136:
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note G4
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note G4
	mz_length 6
	mz_note G3
	mz_length 12
	mz_note G4
	mz_length 6
	mz_note G3
	mz_note G4
	mz_note G3
	mz_note G4
	mz_length 18
	mz_note G3
	mz_length 6
	mz_note GS3
	mz_length 12
	mz_note GS4
	mz_length 6
	mz_note GS3
	mz_length 12
	mz_note GS4
	mz_length 6
	mz_note GS3
	mz_length 12
	mz_note GS4
	mz_length 6
	mz_note GS3
	mz_note GS4
	mz_note GS3
	mz_note GS4
	mz_length 18
	mz_note GS3
	mz_length 6
	mz_note A3
	mz_length 12
	mz_note A4
	mz_length 6
	mz_note A3
	mz_length 12
	mz_note A4
	mz_length 6
	mz_note A3
	mz_length 12
	mz_note A4
	mz_length 6
	mz_note A3
	mz_note A4
	mz_note A3
	mz_note A4
	mz_length 18
	mz_note A3
	mz_length 6
	mz_note AS3
	mz_length 12
	mz_note AS4
	mz_length 6
	mz_note AS3
	mz_length 12
	mz_note AS4
	mz_length 6
	mz_note AS3
	mz_length 12
	mz_note AS4
	mz_length 6
	mz_note AS3
	mz_note AS4
	mz_note AS3
	mz_note AS4
	mz_length 18
	mz_note AS3
	mz_end

SilentList:	; a MANUAL sequence (4 x REST 128) used as a list: as a list its first byte, REST, is not a list command, so the channel stops at once
	mz_rest 128
	mz_rest 128
	mz_rest 128
	mz_rest 128
	mz_end
