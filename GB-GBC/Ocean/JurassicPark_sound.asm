; Jurassic Park (E) (M5) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 13, $4000-$6C06. Generated disassembly; rebuilds byte-identical.
; See JurassicPark_SoundDriver.md for the documentation.

		INCLUDE	"ocean_jp1.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"JurassicPark_ram.inc"

SECTION "JurassicParkSound",ROMX[$4000],BANK[13]

; ---------------------------------------------------------------------------
; Jump table at the start of the bank; the game calls these vectors.
; Order: KillAllSound, KillSfx, KillTune, InitTune, InitSfx, MzRefresh.
; ---------------------------------------------------------------------------
SndKillAllSound::
	jp KillAllSound

SndKillSfx::
	jp KillSfx

SndKillTune::
	jp KillTune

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
; Start tune A: DE = TblMzTune + A*9 (four list pointers and a tempo byte), start each
; music channel whose list pointer is nonzero, then wMzTempo = wMzTempoCount = tempo.
; ---------------------------------------------------------------------------
InitTune::
	ld l,a
	ld [wMzTune],a
	ld h,$00
	ld e,l
	ld d,h
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,de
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
	ld a,[de]
	ld [wMzTempo],a
	ld [wMzTempoCount],a
	ld hl,wMzUnused
	xor a
	ld [hli],a
	ld [hl],a
	ret

; ---------------------------------------------------------------------------
; HL = MZ_STATUS of a music channel, DE -> list pointer in the tune row.
; STATUS=$80, FLAGS=0, SEQ_CURR=DummyMzSeq, LST_CURR=list-1, SEQ_LOOP=1,
; AUTO_LEN=0, NOTE_LEN=$0101. The last five stores are two bytes too far on:
; they set MZ_VENV_CNT/VAL = LOW/HIGH(VolEnvDefault), MZ_VENV_IDX = 1, and
; never set MZ_VENV_PTR (bug; Jurassic Park 2 stores the pointer at MZ_VENV_PTR).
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
	ld a,l
	add a,$16
	ld l,a
	ld a,h
	adc a,$00
	ld h,a
	ld [hl],LOW(VolEnvDefault)
	inc hl
	ld [hl],HIGH(VolEnvDefault)
	inc hl
	ld [hl],$01
	inc hl
	ld [hl],$00
	inc hl
	ld [hl],$00
	ret

DummyMzSeq:
	mz_end

; ---------------------------------------------------------------------------
; Start SFX A (numbered from 0): DE = TblFxList + A*8, then start each SFX channel with a nonzero pointer.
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
; Once per frame. SP is saved and pointed at each channel block in turn: SFX ch1-4
; (wMzSfxPass = 1, no tempo), then the tempo counter, then music ch1-4.
; Music ch3 then runs its volume envelope (NR32 levels). Afterwards each voice's
; registers are written from the SFX block if that SFX channel is on, otherwise
; from the music block.
; ---------------------------------------------------------------------------
MzRefresh::
	ld [wMzSP],sp
	xor a
	ld [wMzTempoSkip],a
	inc a
	ld [wMzSfxPass],a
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
	ld [wMzSfxPass],a
	ld hl,wMzTempoSkip
	ld [hld],a
	dec [hl]
	ld a,[hl]
	inc a
	jr nz,MzRefresh.music
	ld a,[wMzTempo]
	ld [hli],a
	ld [hl],a
.music:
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
.ch3VolEnv:
	ld a,[wMzChannel3+MZ_VENV_CNT]
	cp $FF
	jr z,MzRefresh.ch1
	ld a,[wMzChannel3+MZ_VENV_VAL]
	ld [wMzChannel3+MZ_VOLUME],a
	ld hl,wMzChannel3+MZ_VENV_CNT
	dec [hl]
	jr nz,MzRefresh.ch1
	ld a,[wMzChannel3+MZ_VOLUME]
	ld c,a
	ld a,[wMzChannel3+MZ_VENV_PTR]
	ld l,a
	ld a,[wMzChannel3+MZ_VENV_PTR+1]
	ld h,a
	ld a,[wMzChannel3+MZ_VENV_IDX]
	add a,a
	add a,l
	ld l,a
	adc a,h
	sub l
	ld h,a
	ld a,[hli]
	ld [wMzChannel3+MZ_VENV_VAL],a
	ld [wMzChannel3+MZ_VOLUME],a
	ld a,[hl]
	ld [wMzChannel3+MZ_VENV_CNT],a
	ld hl,wMzChannel3+MZ_VENV_IDX
	inc [hl]
	cp $FF
	jr nz,MzRefresh.ch1
	dec [hl]
	ld a,c
	ld [wMzChannel3+MZ_VOLUME],a
.ch1:
	ld hl,wFxChannel1+MZ_VOLUME
	ld a,[wFxChannel1+MZ_STATUS]
	or a
	jr nz,MzRefresh.l41C0
	ld hl,wMzChannel1+MZ_VOLUME
.l41C0:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l41C7
	ldh [rNR12],a
.l41C7:
	ld a,[hli]
	or a
	jr z,MzRefresh.l41CD
	ldh [rNR13],a
.l41CD:
	ld a,[hl]
	and $07
	jr z,MzRefresh.l41D5
	ld a,[hl]
	ldh [rNR14],a
.l41D5:
	inc hl
	ld a,[hli]
	ldh [rNR11],a
.ch2:
	ld hl,wFxChannel2+MZ_VOLUME
	ld a,[wFxChannel2+MZ_STATUS]
	or a
	jr nz,MzRefresh.l41E5
	ld hl,wMzChannel2+MZ_VOLUME
.l41E5:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l41EC
	ldh [rNR22],a
.l41EC:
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
	jr nz,MzRefresh.l4201
	ld hl,wMzChannel3+MZ_VOLUME
.l4201:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4208
	ldh [rNR32],a
.l4208:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l421C
	ld hl,wMzChannel4+MZ_VOLUME
.l421C:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4223
	ldh [rNR42],a
.l4223:
	ld a,[hli]
	ldh [rNR43],a
	ld a,[hli]
	ldh [rNR44],a
	ret

; ---------------------------------------------------------------------------
; One channel (block at SP+2). MZ_VOLUME = $FF (no NRx2 write) and the trigger bit is cleared.
; Unless wMzTempoSkip is set, count down MZ_NOTE_LEN; at 0 read the sequence.
; Then (or otherwise) the per-frame effect. B holds MZ_FLAGS throughout.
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
	ld a,[wMzTempoSkip]
	or a
	jp nz,MzFrame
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
; Read sequence bytes at DE: notes go to MzNote, $C0-$FF set MZ_AUTO_LEN to byte-$BF,
; commands go through TblMzCmd.
; ---------------------------------------------------------------------------
MzReadSeq:
	ld a,[de]
	inc de
	cp CMD_JUMP
	jp c,MzNote
	cp CMD_LEN
	jr c,MzReadSeq.command
	sub CMD_LEN-1
	ld hl,sp+MZ_AUTO_LEN
	ld [hl],a
	jr MzReadSeq
.command:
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
	dw MzCmdVolEnv	; $B0 VOLENV_ALT
	dw MzCmdVolEnv	; $B2 VOLENV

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
; GTRANS / sequence number). Any other list byte stops the channel (MZ_VOLUME = 0, MZ_STATUS = 0).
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
	jr nz,MzCmdEnd.l42C9
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l42C9:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l42D3
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l42D3:
	cp CMD_JUMP
	jr nz,MzCmdEnd.globalTrans
	inc de
	ld a,[de]
	ld c,a
	inc de
	ld a,[de]
	ld e,c
	ld d,a
	jr MzCmdEnd.readListByte
.globalTrans:
	cp CMD_GTRANS
	jr nz,MzCmdEnd.stopChannel
	inc de
	ld a,[de]
	ld [wMzGlobalTrans],a
	jr MzCmdEnd.readList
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
; VOLENV n: MZ_VENV_PTR = TblMzVolEnv[n], MZ_VENV_CNT = 1, MZ_VENV_IDX = 0.
; ---------------------------------------------------------------------------
MzCmdVolEnv:
	ld a,[de]
	inc de
	add a,a
	add a,LOW(TblMzVolEnv)
	ld l,a
	ld a,HIGH(TblMzVolEnv)
	adc a,$00
	ld h,a
	ld a,[hli]
	ld c,[hl]
	ld hl,sp+MZ_VENV_PTR
	ld [hli],a
	ld [hl],c
	ld hl,sp+MZ_VENV_CNT
	ld [hl],$01
	ld hl,sp+MZ_VENV_IDX
	ld [hl],$00
	jp MzReadSeq

; ---------------------------------------------------------------------------
; A = note. Restart the volume envelope (MZ_VENV_IDX = 0, MZ_VENV_CNT = 1), add MZ_SEQ_TRAN
; and, for music, wMzGlobalTrans; set the period (with EFFON, GLION, VIBON or ARPON set-up),
; MZ_VOLUME = MZ_ENVELOPE (.setPeriod), then fall into MzEventLength.
; ---------------------------------------------------------------------------
MzNote:
	push de
	ld hl,sp+MZ_VENV_IDX+2
	ld [hl],$00
	ld hl,sp+MZ_VENV_CNT+2
	ld [hl],$01
	ld hl,sp+MZ_SEQ_TRAN+2
	add a,[hl]
	ld c,a
	ld a,[wMzSfxPass]
	or a
	ld a,c
	jr nz,MzNote.l44A5
	ld a,[wMzGlobalTrans]
	add a,c
.l44A5:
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
.l44F6:
	sra d
	rra
	srl c
	jr nc,MzNote.l44F6
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l450A
.l4505:
	add hl,hl
	srl e
	jr nc,MzNote.l4505
.l450A:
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
.l453D:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzNote.l453D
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
	jr nz,MzEventLength.l4563
	ld a,[de]
	inc de
.l4563:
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
.l45E0:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzFrame.l45E0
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
	jr nz,MzFrame.l4626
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
.l4626:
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
	jr nz,MzFrame.l4641
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l4641:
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
; Period table: 2048 - 131072/f, C1 upward (97 entries, C1-C9).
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

TblMzVolEnv:
	dw VolEnv00	; 0
	dw VolEnv01	; 1
	dw VolEnv02	; 2
	dw VolEnv01	; 3

VolEnv00:
	venv_step $20,2
	venv_step $40,4
	venv_step $60,8
	venv_step $00,3
	venv_hold $00

VolEnv01:
	venv_step $20,2
	venv_step $40,3
	venv_step $60,8
	venv_step $00,3
	venv_hold $00

VolEnv02:
	venv_step $20,2
	venv_step $40,4
	venv_step $60,12
	venv_step $00,3
	venv_hold $00

VolEnvDefault:
	venv_hold $20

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
	dw Drum19	; 19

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
	drum_vol $A1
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

Drum19:
	drum_vol $F1
	drum_step $00,$35
	drum_step $00,$45
	drum_step $00,$55
	drum_step $00,$41
	drum_step $00,$31
	drum_step $00,$51
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$61
	drum_step $00,$51
	drum_step $00,$61
	drum_step $00,$51
	drum_end

TblFxList:
	dw 0, 0, 0, Fx00_Ch4	; sfx 0
	dw 0, 0, 0, Fx01_Ch4	; sfx 1
	dw 0, 0, 0, Fx02_Ch4	; sfx 2
	dw 0, Fx03_Ch2, 0, 0	; sfx 3
	dw 0, Fx04_Ch2, 0, 0	; sfx 4
	dw 0, Fx05_Ch2, 0, 0	; sfx 5
	dw 0, Fx06_Ch2, 0, 0	; sfx 6
	dw 0, Fx07_Ch2, 0, 0	; sfx 7
	dw Fx08_Ch1, 0, 0, 0	; sfx 8
	dw 0, 0, 0, Fx09_Ch4	; sfx 9
	dw 0, 0, 0, Fx10_Ch4	; sfx 10
	dw 0, 0, 0, Fx11_Ch4	; sfx 11
	dw 0, 0, 0, Fx12_Ch4	; sfx 12
	dw Fx13_Ch1, Fx13_Ch2, 0, 0	; sfx 13
	dw Fx14_Ch1, Fx14_Ch2, 0, 0	; sfx 14
	dw 0, 0, 0, Fx15_Ch4	; sfx 15
	dw 0, 0, 0, Fx16_Ch4	; sfx 16
	dw 0, 0, 0, Fx17_Ch4	; sfx 17
	dw 0, Fx18_Ch2, 0, 0	; sfx 18
	dw 0, Fx19_Ch2, 0, 0	; sfx 19
	dw Fx20_Ch1, 0, 0, 0	; sfx 20
	dw Fx21_Ch1, 0, 0, 0	; sfx 21
	dw Fx22_Ch1, 0, 0, 0	; sfx 22
	dw Fx23_Ch1, 0, 0, 0	; sfx 23
	dw Fx24_Ch1, 0, 0, 0	; sfx 24
	dw Fx25_Ch1, 0, 0, 0	; sfx 25
	dw Fx26_Ch1, 0, 0, 0	; sfx 26
	dw Fx27_Ch1, 0, 0, 0	; sfx 27
	dw Fx28_Ch1, 0, 0, 0	; sfx 28
	dw Fx29_Ch1, 0, 0, 0	; sfx 29
	dw Fx30_Ch1, 0, 0, 0	; sfx 30
	dw Fx31_Ch1, 0, 0, 0	; sfx 31
	dw Fx32_Ch1, 0, 0, 0	; sfx 32
	dw Fx33_Ch1, 0, 0, 0	; sfx 33
	dw Fx34_Ch1, 0, 0, 0	; sfx 34
	dw Fx35_Ch1, 0, 0, 0	; sfx 35
	dw 0, 0, 0, Fx36_Ch4	; sfx 36
	dw Fx37_Ch1, 0, 0, 0	; sfx 37
	dw Fx38_Ch1, 0, 0, 0	; sfx 38
	dw 0, 0, 0, Fx39_Ch4	; sfx 39

Fx00_Ch4:
	mz_env $F4
	mz_effon -9, 25
	mz_len 24
	mz_note C2
	mz_end

Fx01_Ch4:
	mz_len 12
	mz_drum 19
	mz_len 1
	mz_rest
	mz_end

Fx02_Ch4:
	mz_env $3A
	mz_effon -12, 6
	mz_len 6
	mz_note C3
	mz_end

Fx03_Ch2:
	mz_env $91
	mz_duty $00
	mz_len 8
	mz_vibon 0, 32, 1
	mz_note D5
	mz_rest
	mz_end

Fx04_Ch2:
	mz_env $D1
	mz_duty $80
	mz_len 4
	mz_note G3
	mz_env $D1
	mz_duty $80
	mz_len 2
	mz_note G3
	mz_end

Fx05_Ch2:
	mz_env $D1
	mz_duty $40
	mz_len 4
	mz_note C3
	mz_env $D1
	mz_duty $40
	mz_len 2
	mz_note C3
	mz_end

Fx06_Ch2:
	mz_env $E6
	mz_duty $80
	mz_len 4
	mz_note C5
	mz_env $A4
	mz_note C4
	mz_env $83
	mz_note C5
	mz_env $62
	mz_note C4
	mz_env $33
	mz_note C5
	mz_end

Fx07_Ch2:
	mz_env $E1
	mz_duty $80
	mz_len 2
	mz_note G2
	mz_end

Fx08_Ch1:
	mz_duty $40
	mz_effon -11, 4
	mz_len 6
	mz_env $E6
	mz_note G6
	mz_env $85
	mz_note G6
	mz_env $64
	mz_note G6
	mz_env $43
	mz_note G6
	mz_env $33
	mz_note G6
	mz_manual
	mz_end

Orphan4CEC:	; not referenced by any table or list
	mz_duty $40
	mz_effon -10, 4
	mz_len 6
	mz_env $E6
	mz_note C6
	mz_env $85
	mz_note C6
	mz_env $64
	mz_note C6
	mz_env $43
	mz_note C6
	mz_env $33
	mz_note C6
	mz_manual
	mz_end

Fx09_Ch4:
	mz_env $C7
	mz_effon -12, 24
	mz_len 24
	mz_note C2
	mz_end

Fx10_Ch4:
	mz_env $C1
	mz_len 8
	mz_note C4
	mz_end

Fx11_Ch4:
	mz_env $30
	mz_len 3
	mz_note C4
	mz_env $92
	mz_len 8
	mz_note C4
	mz_len 4
	mz_rest
	mz_end

Fx12_Ch4:
	mz_env $F1
	mz_arpon 1
	mz_len 20
	mz_note C2
	mz_end

Orphan4D22:	; not referenced by any table or list
	mz_duty $00
	mz_effon -12, 1
	mz_vibon 3, 3, 2
	mz_len 6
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

Fx13_Ch1:
	mz_env $83
	mz_duty $80
	mz_len 6
	mz_note C4
	mz_note DS4
	mz_note F4
	mz_len 10
	mz_note G4
	mz_end

Fx13_Ch2:
	mz_env $44
	mz_duty $80
	mz_len 18
	mz_rest
	mz_len 6
	mz_note C4
	mz_note DS4
	mz_note F4
	mz_len 10
	mz_note G4
	mz_end

Fx14_Ch1:
	mz_env $83
	mz_duty $80
	mz_len 6
	mz_note G4
	mz_note F4
	mz_note DS4
	mz_len 10
	mz_note C4
	mz_end

Fx14_Ch2:
	mz_env $44
	mz_duty $80
	mz_len 18
	mz_rest
	mz_len 6
	mz_note G4
	mz_note F4
	mz_note DS4
	mz_len 10
	mz_note C4
	mz_end

Fx15_Ch4:
	mz_len 6
	mz_drum 11
	mz_note FS1
	mz_len 1
	mz_rest
	mz_end

Fx16_Ch4:
	mz_len 6
	mz_drum 8
	mz_len 1
	mz_rest
	mz_end

Fx17_Ch4:
	mz_env $29
	mz_len 8
	mz_note C2
	mz_len 1
	mz_rest
	mz_end

Fx36_Ch4:
	mz_env $F5
	mz_arpon 1
	mz_length 60
	mz_note C2
	mz_end

Fx18_Ch2:
	mz_env $C1
	mz_duty $00
	mz_len 1
	mz_note C5
	mz_end

Fx19_Ch2:
	mz_env $C1
	mz_duty $80
	mz_len 1
	mz_note A2
	mz_end

Fx20_Ch1:
	mz_env $80
	mz_effon 12, 1
	mz_duty $80
	mz_len 4
	mz_note C5
	mz_rest
	mz_end

Orphan4DA6:	; not referenced by any table or list
	mz_env $80
	mz_effon 12, 1
	mz_duty $80
	mz_len 12
	mz_note A2
	mz_len 6
	mz_note D3
	mz_note C3
	mz_note D3
	mz_env $86
	mz_len 24
	mz_note E3
	mz_len 1
	mz_rest
	mz_end

Fx21_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note C5
	mz_end

Fx22_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note B4
	mz_end

Fx23_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note AS4
	mz_end

Fx24_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note A4
	mz_end

Fx25_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note GS4
	mz_end

Fx26_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note G4
	mz_end

Fx27_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note FS4
	mz_end

Fx28_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note F4
	mz_end

Fx29_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note E4
	mz_end

Fx30_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note DS4
	mz_end

Fx31_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note D4
	mz_end

Fx32_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note CS4
	mz_end

Fx33_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note C4
	mz_end

Fx34_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note B3
	mz_end

Fx35_Ch1:
	mz_env $81
	mz_duty $80
	mz_len 2
	mz_note AS3
	mz_end

Fx37_Ch1:
	mz_env $F1
	mz_len 4
	mz_duty $80
	mz_note C3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_env $81
	mz_note C3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_end

Fx38_Ch1:
	mz_env $F1
	mz_duty $80
	mz_effon 24, 2
	mz_vibon 2, 16, 2
	mz_len 10
	mz_note E3
	mz_end

Fx39_Ch4:
	mz_env $C3
	mz_len 24
	mz_note C4
	mz_end

TblMzTune:
	dw Tune00_Ch1, Tune00_Ch2, Tune00_Ch3, Tune00_Ch4	; tune 0
	db 1		; tempo
	dw Tune01_Ch1, Tune01_Ch2, Tune01_Ch3, Tune01_Ch4	; tune 1
	db 2		; tempo
	dw Tune02_Ch1, Tune02_Ch2, Tune02_Ch3, Tune02_Ch4	; tune 2
	db 2		; tempo
	dw Tune03_Ch1, Tune03_Ch2, Tune03_Ch3, Tune03_Ch4	; tune 3
	db 3		; tempo
	dw Tune04_Ch1, Tune04_Ch2, Tune04_Ch3, Tune04_Ch4	; tune 4
	db 3		; tempo
	dw Tune05_Ch1, Tune05_Ch2, Tune05_Ch3, Tune05_Ch4	; tune 5
	db 2		; tempo
	dw Tune06_Ch1, Tune06_Ch2, Tune06_Ch3, Tune06_Ch4	; tune 6
	db 2		; tempo
	dw Tune07_Ch1, Tune07_Ch2, Tune07_Ch3, Tune07_Ch4	; tune 7
	db 2		; tempo
	dw Tune08_Ch1, Tune08_Ch2, Tune08_Ch3, Tune08_Ch4	; tune 8
	db 5		; tempo
	dw Tune07_Ch1, Tune07_Ch2, Tune07_Ch3, Tune09_Ch4	; tune 9
	db 2		; tempo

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

Seq114:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_end

Unref4F98:	; not referenced, and not in any of the sound-data formats
	db $0C, $1C, $00, $04, $11, $0B, $1B, $00, $02, $13, $06, $13, $13, $88, $21, $0C	; $4F98 unreferenced
	db $1C, $24, $03, $31, $0D, $1D, $52, $82, $13, $08, $18, $21, $01, $11, $06, $12	; $4FA8 unreferenced
	db $41, $84, $12, $06, $41, $41, $81, $10, $04, $14, $21, $01, $31, $09, $19, $21	; $4FB8 unreferenced
	db $01, $11, $07, $17, $31, $83, $12, $05, $41, $21, $82, $61, $07, $12, $41, $83	; $4FC8 unreferenced
	db $12, $0C, $1C, $00, $01, $21, $08, $31, $32, $81, $11, $04, $A1, $00, $7F, $F1	; $4FD8 unreferenced
	db $03, $13, $11, $01, $31, $07, $17, $11, $01, $11, $03, $13, $00, $01, $11, $04	; $4FE8 unreferenced
	db $11, $21, $81, $81, $04, $A1, $31, $83, $12, $05, $14, $12, $01, $41, $07, $13	; $4FF8 unreferenced
	db $41, $03, $12, $06, $16, $21, $81, $12, $06, $16, $21, $01, $21, $03, $A1, $00	; $5008 unreferenced
	db $81, $10, $07, $41, $00, $81, $13, $03, $71, $00, $7F, $F1, $06, $16, $11, $01	; $5018 unreferenced
	db $31, $07, $13, $41, $38, $F1, $02, $12, $00, $01, $41, $05, $15, $12, $00, $11	; $5028 unreferenced
	db $07, $17, $15, $01, $41, $0B, $1A, $18, $01, $41, $07, $17, $21, $01, $11, $04	; $5038 unreferenced
	db $12, $21, $01, $12, $02, $11, $11, $01, $31, $07, $31, $22, $01, $81, $0A, $F1	; $5048 unreferenced
	db $00, $81, $1F	; $5058 unreferenced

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

Arp00:
	db 0, 4, 5, 9
	arp_end

Arp01:
	db 0, 3, 5, 8
	arp_end

Arp02:
	db 0, 3, 7, 10
	arp_end

Arp03:	; no $80: runs on into the next list
	db 1, 4, 12, 0, 0, 0, 0, 0

Arp04:
	db 0, 7, 12, 19
	arp_end

Arp05:
	db 0, 4, 12, 16
	arp_end

Arp06:
	db 0, 3, 12, 15
	arp_end

Arp07:
	db 0, 12
	arp_end

Arp08:
	db 0, 3, 7
	arp_end

Arp09:
	db 0, 2, 7
	arp_end

Arp10:
	db 12, 12, 0, 0, 0, 0, 0, 0, 0, 0
	arp_end

Arp11:
	db 0, 0, 0, 12, 12, 12
	arp_end

Arp12:
	db 0, 3, 7
	arp_end

Arp13:
	db 0, 5, 7
	arp_end

Arp14:
	db 0, 5, 9
	arp_end

Arp15:
	db 12, 0, 0, 0, 0, 0, 0, 0, 0, 0
	arp_end

Arp16:
	db 0, 12
	arp_end

Arp17:
	db 0, 0, 5, 5, 12, 12, 17, 17
	arp_end

Arp18:
	db 0, 0, 5, 5, 12, 12, 17, 17
	arp_end

Arp19:
	db 0, 3, 7
	arp_end

Arp20:
	db 0, 4, 7
	arp_end

Arp21:
	db 0, -1, 0, -2, 0, -3, 0, -4, 0, -5, 0, -6, 0, -7, 0, -8
	db 0, -9, 0, -10, 0, -11, 0, -12, 0, -13, 0, -14, 0, -15, 0, -16
	db 0, -17, 0, -18, 0, -19, 0, -20, 0, -21, 0, -22, 0, -23, 0, -24
	db 0, -25, 0, -26, 0, -27, 0, -28, 0, -29, 0, -30, 0, -31, 0, -32
	db 0, -33, 0, -34, 0, -35, 0, -36
	arp_end

Arp22:
	db 0, 1, 0, 2, 0, 3, 0, 4, 0, 5, 0, 6, 0, 7, 0, 8
	db 0, 9, 0, 10, 0, 11, 0, 12
	arp_end

Arp23:
	db 12, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	arp_end

Arp24:
	db 0, 3, 8
	arp_end

Arp25:	; no $80: runs on into the next list
	db 1, 10, 12, 12, 0, 0, 0, 0, -1, -2, -3, -4, -5, -6, -7, -8

Arp26:
	db 0, 4, 7
	arp_end

Arp27:
	db 0, 4, 7
	arp_end

Arp28:
	db 0, 5, 7
	arp_end

Arp29:
	db 0, 5, 9
	arp_end

Arp30:
	db 0, 5, 10
	arp_end

Arp31:
	db 0, 5, 8
	arp_end

Arp32:
	db 0, 7, 10
	arp_end

Arp33:
	db 0, 8, 12
	arp_end

Arp34:	; no $80: runs on into the next list
	db 2, 4, 0, 5, 7, 12

Arp35:	; no $80: runs on into the next list
	db 2, 4, 0, 6, 7, 12, -23, 81, -14, 81, -8, 81, 3, 82, 6, 82
	db 9, 82, 15, 82, 24, 82, 30, 82, 56, 82, 62, 82, 66, 82, 76, 82
	db 94, 82, 6, 7, 1, 2, 3, 4, 3, 2, 1, 2, 4, 4, 3, 2
	db 1, 1, 8, 4, 2, 1, 1, 1, 1, 1, 1, 1, -1, 1, 4, -1
	db 1, 3, 1, 4, 4, 3, 2, 1, 12, 7, 1, 2, 4, 2, 1, 2
	db 4, 12, 4, 1, 2, 3, 4, 1, 24, 3, 2, 1, 1, 1, 1, 1
	db 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
	db 1, 3, 4, 1, 2, 3, 4, 7, 2, 3, 4, 4, 8, 1, 2, 3
	db 3, 3, 3, 3, 3, 2, 16, 1, 2, 3, 3, 3, 3, 3, 3, 3
	db 3, 3, 3, 3, 3, 3, 3, -1, 1, 1, 0, -124, 0

Tune00_Ch1:
	mz_gtrans 2
.loop:
	mz_seq 1
	mz_jump Tune00_Ch1.loop

Tune00_Ch2:
	mz_seq 1
.loop:
	mz_trans 24
	mz_seq 1
	mz_jump Tune00_Ch2.loop

Tune00_Ch3:
	mz_seq 114
	mz_seq 1
.loop:
	mz_seq 1
	mz_jump Tune00_Ch3.loop
	db $82, $07, $05, $84, $77, $52	; $5277 unreferenced

Tune00_Ch4:
	mz_seq 9
	mz_jump Tune00_Ch4

Seq000:	; not used by any tune list
	mz_len 32
	mz_rest
	mz_end

Seq001:
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_end

Seq002:	; not used by any tune list
	mz_end

Seq005:	; not used by any tune list
	mz_env $81
	mz_duty $00
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_env $00
	mz_note F4
	mz_env $81
	mz_len 2
	mz_note F4
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_env $29
	mz_env $81
	mz_len 2
	mz_note F4
	mz_end

Seq003:	; not used by any tune list
	mz_env $81
	mz_duty $02
	mz_arpon 3
	mz_len 32
	mz_note C3
	mz_rest
	mz_len 18
	mz_rest
	mz_len 14
	mz_arpon 4
	mz_note B2
	mz_arpon 3
	mz_len 32
	mz_note C3
	mz_rest
	mz_len 18
	mz_rest
	mz_len 14
	mz_arpon 5
	mz_note D3
	mz_end

Seq004:
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_end

Seq006:	; not used by any tune list
	mz_len 1
	mz_rest
	mz_end

Seq007:	; not used by any tune list
	mz_duty $00
	mz_duty $00
	mz_env $50
	mz_len 6
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 12
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note E3
	mz_len 10
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note F3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note E3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 10
	mz_note C3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note B2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note F3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note E3
	mz_len 2
	mz_note D2
	mz_len 6
	mz_note D3
	mz_end

Seq008:	; not used by any tune list
	mz_arpon 10
	mz_len 6
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 12
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note E3
	mz_len 10
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note F3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note E3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 10
	mz_note C3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note B2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note C3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note F3
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note E3
	mz_len 2
	mz_note D2
	mz_len 6
	mz_note D3
	mz_end

Seq009:
	mz_len 10
	mz_drum 0
	mz_len 2
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 4
	mz_drum 1
	mz_len 8
	mz_drum 0
	mz_len 10
	mz_drum 0
	mz_len 2
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 10
	mz_drum 0
	mz_len 2
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 10
	mz_drum 0
	mz_len 2
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 4
	mz_drum 1
	mz_len 8
	mz_drum 0
	mz_len 10
	mz_drum 0
	mz_len 2
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 10
	mz_drum 0
	mz_len 2
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_end
	db $0A, $0B, $84, $01, $04, $84, $00	; $5408 unreferenced

Seq010:	; not used by any tune list
	mz_env $81

Seq011:
	mz_end
	db $0C, $84, $00	; $5412 unreferenced

Seq012:	; not used by any tune list
	mz_len 2
	mz_note C5
	mz_len 1
	mz_note C5
	mz_len 1
	mz_note C5
	mz_len 2
	mz_note C5
	mz_len 3
	mz_note C5
	mz_len 1
	mz_note C5
	mz_end

Tune01_Ch1:
	mz_seq 114
.loop:
	mz_gtrans 8
	mz_loop 3
	mz_seq 13
	mz_seq 14
	mz_seq 14
	mz_loop 3
	mz_seq 13
	mz_seq 14
	mz_seq 14
	mz_loop 3
	mz_seq 13
	mz_seq 14
	mz_seq 14
	mz_loop 4
	mz_seq 13
	mz_seq 35
	mz_gtrans 8
	mz_seq 26
	mz_seq 26
	mz_seq 28
	mz_seq 28
	mz_seq 26
	mz_seq 26
	mz_seq 28
	mz_seq 28
	mz_gtrans 11
	mz_seq 26
	mz_seq 26
	mz_seq 28
	mz_seq 28
	mz_gtrans 8
	mz_loop 4
	mz_seq 36
	mz_gtrans 10
	mz_loop 4
	mz_seq 36
	mz_gtrans 6
	mz_loop 4
	mz_seq 36
	mz_gtrans 8
	mz_loop 8
	mz_seq 43
	mz_gtrans 6
	mz_loop 3
	mz_seq 13
	mz_seq 14
	mz_seq 14
	mz_loop 3
	mz_seq 13
	mz_seq 14
	mz_seq 14
	mz_loop 3
	mz_seq 13
	mz_seq 14
	mz_seq 14
	mz_loop 4
	mz_seq 13
	mz_seq 35
	mz_gtrans 6
	mz_seq 26
	mz_seq 26
	mz_seq 28
	mz_seq 28
	mz_seq 26
	mz_seq 26
	mz_seq 28
	mz_seq 28
	mz_gtrans 9
	mz_seq 26
	mz_seq 26
	mz_seq 28
	mz_seq 28
	mz_gtrans 6
	mz_loop 4
	mz_seq 36
	mz_gtrans 8
	mz_loop 4
	mz_seq 36
	mz_gtrans 4
	mz_loop 4
	mz_seq 36
	mz_gtrans 6
	mz_loop 8
	mz_seq 43
	mz_jump Tune01_Ch1.loop

Tune01_Ch2:
	mz_seq 114
.loop:
	mz_loop 7
	mz_seq 23
	mz_seq 25
	mz_seq 22
	mz_loop 5
	mz_seq 19
	mz_seq 20
	mz_trans -7
	mz_loop 2
	mz_seq 19
	mz_seq 21
	mz_loop 5
	mz_seq 19
	mz_seq 20
	mz_trans -7
	mz_loop 2
	mz_seq 19
	mz_loop 8
	mz_seq 23
	mz_seq 23
	mz_loop 12
	mz_seq 32
	mz_trans -24
	mz_seq 29
	mz_seq 39
	mz_trans -24
	mz_seq 29
	mz_seq 40
	mz_trans -24
	mz_seq 38
	mz_trans -24
	mz_seq 38
	mz_trans -24
	mz_seq 38
	mz_loop 8
	mz_seq 43
	mz_jump Tune01_Ch2.loop

Tune01_Ch3:
	mz_seq 114
.loop:
	mz_loop 4
	mz_trans -12
	mz_seq 15
	mz_seq 23
	mz_loop 3
	mz_trans -12
	mz_seq 27
	mz_loop 3
	mz_trans -12
	mz_seq 37
	mz_loop 8
	mz_trans -12
	mz_seq 43
	mz_jump Tune01_Ch3.loop
	db $80, $10, $11, $22, $80, $23, $1F, $29, $80, $18, $1F, $80, $08, $1F, $84, $E8	; $54E8 unreferenced
	db $54	; $54F8 unreferenced

Tune01_Ch4:
	mz_seq 24
	mz_loop 3
	mz_seq 16
	mz_seq 33
	mz_loop 8
	mz_seq 30
	mz_seq 42
	mz_loop 5
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 42
	mz_jump Tune01_Ch4

Seq013:
	mz_duty $00
	mz_arpon 4
	mz_len 6
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_env $A2
	mz_note D2
	mz_env $62
	mz_note D2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_env $A2
	mz_note D2
	mz_env $62
	mz_note D2
	mz_end

Seq014:
	mz_arpon 5
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_note D3
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_note D3
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_arpon 6
	mz_len 6
	mz_env $A2
	mz_note CS3
	mz_env $62
	mz_note CS3
	mz_end

Seq015:
	mz_effon 12, 1
	mz_volenv 1
	mz_wave $04,$74,$0A,$87,$FE,$D9,$FA,$98,$89,$2B,$7D,$EF,$76,$54,$32,$18
	mz_len 6
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note G3
	mz_note A3
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note G3
	mz_note A3
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note G3
	mz_note A3
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note G3
	mz_note A3
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note G3
	mz_note A3
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note G3
	mz_note A3
	mz_note D3
	mz_note A2
	mz_note A2
	mz_note D3
	mz_note A2
	mz_note A2
	mz_note D3
	mz_note A2
	mz_note E3
	mz_note FS3
	mz_note D3
	mz_note A2
	mz_note A2
	mz_note D3
	mz_note A2
	mz_note A2
	mz_note D3
	mz_note A2
	mz_note CS3
	mz_note D3
	mz_end

Seq016:
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 3
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 3
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 3
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 3
	mz_drum 1
	mz_drum 1
	mz_end

Seq017:	; not used by any tune list
	mz_env $81
	mz_len 12
	mz_note C5
	mz_len 6
	mz_note C5
	mz_len 12
	mz_note C5
	mz_len 6
	mz_note C5
	mz_len 12
	mz_note C5
	mz_note C5
	mz_len 6
	mz_note C5
	mz_len 12
	mz_note C5
	mz_len 6
	mz_note C5
	mz_len 12
	mz_note C5
	mz_env $00
	mz_note C5
	mz_env $81
	mz_len 6
	mz_note C5
	mz_note C5
	mz_end

Seq018:	; not used by any tune list
	mz_duty $01
	mz_env $81
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_note CS5
	mz_note A4
	mz_len 24
	mz_note B4
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_note E5
	mz_note D5
	mz_len 24
	mz_note CS5
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_note CS5
	mz_note A4
	mz_len 24
	mz_note B4
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 12
	mz_note D5
	mz_note E5
	mz_note FS5
	mz_len 32
	mz_note FS5
	mz_rest
	mz_rest
	mz_len 24
	mz_note E5
	mz_end

Seq019:
	mz_len 6
	mz_duty $05
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_end

Seq020:
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note E3
	mz_env $62
	mz_note B3
	mz_env $A2
	mz_note E3
	mz_env $62
	mz_note B3
	mz_end

Seq021:
	mz_arpon 7
	mz_end

Seq022:
	mz_effon 12, 1
	mz_vibon 2, 2, 2
	mz_end

Seq023:
	mz_len 18
	mz_rest
	mz_rest
	mz_len 12
	mz_rest
	mz_rest
	mz_end

Seq024:
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_end

Seq025:
	mz_len 18
	mz_rest
	mz_rest
	mz_len 3
	mz_duty $80
	mz_effon 12, 1
	mz_env $A2
	mz_note E3
	mz_env $62
	mz_note E3
	mz_env $A2
	mz_note FS3
	mz_env $62
	mz_note FS3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_end

Seq026:
	mz_arpon 5
	mz_env $A2
	mz_note D2
	mz_env $62
	mz_note D2
	mz_note D2
	mz_env $A2
	mz_note D2
	mz_env $62
	mz_note D2
	mz_note D2
	mz_env $A2
	mz_note D2
	mz_env $62
	mz_note D2
	mz_arpon 6
	mz_env $A2
	mz_note CS2
	mz_env $62
	mz_note CS2
	mz_note CS2
	mz_env $A2
	mz_note CS2
	mz_env $62
	mz_note CS2
	mz_note CS2
	mz_env $A2
	mz_note CS2
	mz_env $62
	mz_note CS2
	mz_env $A2
	mz_note B1
	mz_env $62
	mz_note B1
	mz_note B1
	mz_env $A2
	mz_note B1
	mz_env $62
	mz_note B1
	mz_note B1
	mz_env $A2
	mz_note B1
	mz_env $62
	mz_note B1
	mz_env $A2
	mz_note CS2
	mz_env $62
	mz_note CS2
	mz_note CS2
	mz_env $A2
	mz_note CS2
	mz_env $62
	mz_note CS2
	mz_note CS2
	mz_env $A2
	mz_note CS2
	mz_env $62
	mz_note CS2
	mz_end

Seq027:
	mz_len 6
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_note B2
	mz_note FS3
	mz_note B2
	mz_end

Seq028:
	mz_arpon 6
	mz_duty $06
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_end

Seq029:
	mz_env $70
	mz_effoff
	mz_vibon 8, 8, 2
	mz_duty $80
	mz_len 18
	mz_note D5
	mz_note D5
	mz_len 6
	mz_note CS5
	mz_note B4
	mz_len 32
	mz_note CS5
	mz_len 4
	mz_rest
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 18
	mz_note D5
	mz_note D5
	mz_len 6
	mz_note CS5
	mz_note B4
	mz_len 12
	mz_note CS5
	mz_len 6
	mz_note D5
	mz_note B4
	mz_len 24
	mz_note CS5
	mz_len 18
	mz_note D5
	mz_note D5
	mz_len 6
	mz_note CS5
	mz_note B4
	mz_len 32
	mz_note CS5
	mz_len 4
	mz_rest
	mz_len 6
	mz_note B4
	mz_note CS5
	mz_len 18
	mz_note D5
	mz_note D5
	mz_len 6
	mz_note CS5
	mz_note B4
	mz_len 12
	mz_note CS5
	mz_len 6
	mz_note D5
	mz_note B4
	mz_len 18
	mz_note CS5
	mz_len 6
	mz_note D5
	mz_end

Seq039:
	mz_duty $07
	mz_env $50
	mz_len 32
	mz_note E3
	mz_len 16
	mz_rest
	mz_len 32
	mz_note G3
	mz_len 16
	mz_rest
	mz_len 32
	mz_note B3
	mz_len 16
	mz_rest
	mz_len 32
	mz_note D4
	mz_len 16
	mz_rest
	mz_end

Seq040:
	mz_duty $07
	mz_env $50
	mz_len 32
	mz_note E3
	mz_len 16
	mz_rest
	mz_len 32
	mz_note G3
	mz_len 16
	mz_rest
	mz_len 32
	mz_note B3
	mz_len 16
	mz_rest
	mz_len 32
	mz_note D4
	mz_env $81
	mz_len 16
	mz_note G2
	mz_end

Seq030:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_end

Seq031:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_end

Seq032:
	mz_len 32
	mz_rest
	mz_len 16
	mz_rest
	mz_end

Seq033:
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 1
	mz_end

Seq034:	; not used by any tune list
	mz_env $81
	mz_len 18
	mz_note C5
	mz_note C5
	mz_len 12
	mz_note C5
	mz_note C5
	mz_end

Seq035:
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E2
	mz_env $62
	mz_note E2
	mz_note E2
	mz_env $A2
	mz_note E3
	mz_env $62
	mz_note E2
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D2
	mz_end

Seq036:
	mz_duty $06
	mz_env $A2
	mz_arpon 8
	mz_note C3
	mz_env $62
	mz_note C3
	mz_note C3
	mz_env $A2
	mz_arpon 9
	mz_note C3
	mz_env $62
	mz_note C3
	mz_note C3
	mz_env $A2
	mz_arpon 8
	mz_note C3
	mz_env $62
	mz_note C3
	mz_note C3
	mz_env $A2
	mz_arpon 9
	mz_note C3
	mz_env $62
	mz_note C3
	mz_note C3
	mz_env $A2
	mz_arpon 8
	mz_note C3
	mz_env $62
	mz_note C3
	mz_env $A2
	mz_arpon 9
	mz_note C3
	mz_env $62
	mz_note C3
	mz_end

Seq037:
	mz_len 6
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note DS3
	mz_note DS2
	mz_note DS2
	mz_note DS3
	mz_note DS2
	mz_note DS2
	mz_note DS3
	mz_note DS2
	mz_note F3
	mz_note F2
	mz_note F2
	mz_note F3
	mz_note F2
	mz_note F2
	mz_note F3
	mz_note F2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note C2
	mz_note C3
	mz_note C2
	mz_note F3
	mz_note F2
	mz_note F2
	mz_note F3
	mz_note F2
	mz_note F2
	mz_note F3
	mz_note F2
	mz_note G3
	mz_note G2
	mz_note G2
	mz_note G3
	mz_note G2
	mz_note G2
	mz_note G3
	mz_note G2
	mz_end

Seq038:
	mz_env $A3
	mz_duty $00
	mz_effon -12, 2
	mz_len 18
	mz_note C5
	mz_note D5
	mz_note DS5
	mz_note F5
	mz_len 12
	mz_note DS5
	mz_note D5
	mz_len 18
	mz_note DS5
	mz_note F5
	mz_note G5
	mz_note GS5
	mz_len 12
	mz_note G5
	mz_note F5
	mz_len 18
	mz_note C5
	mz_note D5
	mz_note DS5
	mz_note F5
	mz_len 12
	mz_note DS5
	mz_note D5
	mz_len 18
	mz_note DS5
	mz_note D5
	mz_len 32
	mz_note C5
	mz_len 28
	mz_rest
	mz_end

Seq041:	; not used by any tune list
	mz_len 6
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_env $81
	mz_len 24
	mz_note C5
	mz_end

Seq042:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq043:
	mz_len 32
	mz_rest
	mz_len 16
	mz_rest
	mz_end

Tune02_Ch1:
	mz_gtrans -3
	mz_loop 32
	mz_seq 32
	mz_trans -12
	mz_seq 44
	mz_trans 0
	mz_seq 44
	mz_gtrans -1
	mz_trans 0
	mz_seq 44
	mz_trans 12
	mz_seq 44
	mz_gtrans -3
	mz_loop 8
	mz_seq 32
	mz_seq 53
	mz_seq 50
	mz_seq 59
	mz_seq 57
	mz_seq 57
	mz_seq 57
	mz_seq 57
	mz_seq 57
	mz_seq 57
	mz_jump Tune02_Ch1

Tune02_Ch2:
	mz_loop 16
	mz_seq 32
	mz_seq 47
	mz_trans -1
	mz_seq 47
	mz_seq 47
	mz_seq 48
	mz_seq 47
	mz_trans -1
	mz_seq 47
	mz_seq 47
	mz_seq 48
	mz_seq 47
	mz_trans -1
	mz_seq 47
	mz_seq 47
	mz_seq 48
	mz_loop 8
	mz_seq 32
	mz_seq 53
	mz_seq 51
	mz_seq 60
	mz_trans -24
	mz_seq 58
	mz_gtrans -5
	mz_trans -24
	mz_seq 58
	mz_gtrans -1
	mz_trans -24
	mz_seq 58
	mz_jump Tune02_Ch2

Tune02_Ch3:
	mz_seq 114
.loop:
	mz_loop 8
	mz_trans 0
	mz_seq 46
	mz_loop 6
	mz_trans -12
	mz_seq 52
	mz_jump Tune02_Ch3.loop
	db $31, $31, $31, $37, $84, $00	; $5A7F unreferenced

Tune02_Ch4:
	mz_loop 8
	mz_seq 45
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 56
	mz_seq 54
	mz_seq 54
	mz_seq 54
	mz_seq 54
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 42
	mz_seq 30
	mz_seq 56
	mz_jump Tune02_Ch4

Seq044:
	mz_len 6
	mz_duty $40
	mz_arpon 11
	mz_viboff
	mz_env $A2
	mz_note E3
	mz_env $62
	mz_note B3
	mz_note E4
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note D4
	mz_note G4
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note FS4
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note D4
	mz_env $A2
	mz_note FS3
	mz_note G3
	mz_arpon 16
	mz_env $A2
	mz_note E3
	mz_env $62
	mz_note B3
	mz_note E4
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note D4
	mz_note G4
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note FS4
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note D4
	mz_env $A2
	mz_note FS3
	mz_note CS3
	mz_arpon 11
	mz_env $A2
	mz_note DS3
	mz_env $62
	mz_note AS3
	mz_note DS4
	mz_env $A2
	mz_note FS3
	mz_env $62
	mz_note CS4
	mz_note FS4
	mz_env $A2
	mz_note GS3
	mz_env $62
	mz_note DS4
	mz_env $A2
	mz_note AS3
	mz_env $62
	mz_note F4
	mz_env $A2
	mz_note GS3
	mz_env $62
	mz_note DS4
	mz_env $A2
	mz_note FS3
	mz_env $62
	mz_note CS4
	mz_env $A2
	mz_note F3
	mz_note FS3
	mz_arpon 16
	mz_env $A2
	mz_note DS3
	mz_env $62
	mz_note AS3
	mz_note DS4
	mz_env $A2
	mz_note FS3
	mz_env $62
	mz_note CS4
	mz_note FS4
	mz_env $A2
	mz_note GS3
	mz_env $62
	mz_note DS4
	mz_env $A2
	mz_note AS3
	mz_env $62
	mz_note F4
	mz_env $A2
	mz_note GS3
	mz_env $62
	mz_note DS4
	mz_env $A2
	mz_note FS3
	mz_env $62
	mz_note CS4
	mz_env $A2
	mz_note F3
	mz_note D3
	mz_end

Seq045:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 4
	mz_drum 0
	mz_drum 0
	mz_drum 0
	mz_end

Seq046:
	mz_volenv 1
	mz_effon 12, 1
	mz_vibon 12, 8, 2
	mz_wave $18,$23,$45,$67,$89,$AB,$CD,$EF,$FE,$7C,$1A,$98,$76,$54,$32,$11
	mz_len 18
	mz_note E2
	mz_note E2
	mz_note E2
	mz_note E2
	mz_len 6
	mz_note E2
	mz_len 18
	mz_note E2
	mz_note E2
	mz_note E2
	mz_note E2
	mz_note E2
	mz_len 24
	mz_note FS2
	mz_len 18
	mz_note AS2
	mz_note AS2
	mz_len 24
	mz_note AS2
	mz_len 12
	mz_note AS2
	mz_len 6
	mz_note AS2
	mz_len 18
	mz_note AS2
	mz_note AS2
	mz_note AS2
	mz_len 24
	mz_note AS2
	mz_len 12
	mz_note AS2
	mz_len 16
	mz_note FS2
	mz_len 4
	mz_note E2
	mz_note FS2
	mz_end

Seq047:
	mz_arpon 12
	mz_len 6
	mz_duty $00
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_env $A2
	mz_note E4
	mz_env $62
	mz_note E4
	mz_end

Seq048:
	mz_arpon 12
	mz_len 6
	mz_env $A2
	mz_note DS4
	mz_env $62
	mz_note DS4
	mz_note DS4
	mz_env $A2
	mz_note DS4
	mz_env $62
	mz_note DS4
	mz_note DS4
	mz_env $A2
	mz_note DS4
	mz_env $62
	mz_note DS4
	mz_note DS4
	mz_env $A2
	mz_note DS4
	mz_env $62
	mz_note DS4
	mz_note DS4
	mz_env $A2
	mz_note DS4
	mz_env $62
	mz_note DS4
	mz_env $A2
	mz_note DS4
	mz_env $62
	mz_note DS4
	mz_arpon 14
	mz_env $A2
	mz_note CS4
	mz_env $10
	mz_note CS4
	mz_note CS4
	mz_env $A2
	mz_note CS4
	mz_env $62
	mz_note CS4
	mz_note CS4
	mz_env $A2
	mz_note CS4
	mz_env $62
	mz_note CS4
	mz_note CS4
	mz_env $A2
	mz_note CS4
	mz_env $62
	mz_note CS4
	mz_note CS4
	mz_env $A2
	mz_note CS4
	mz_env $62
	mz_note CS4
	mz_env $A2
	mz_note CS4
	mz_env $62
	mz_note CS4
	mz_end

Seq049:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_end

Seq055:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_len 3
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_end

Seq050:
	mz_env $62
	mz_vibon 2, 8, 2
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note G3
	mz_len 12
	mz_note C4
	mz_note D4
	mz_len 24
	mz_note G3
	mz_len 12
	mz_note C4
	mz_note D4
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note G3
	mz_len 12
	mz_note C4
	mz_note D4
	mz_len 18
	mz_note AS3
	mz_note C4
	mz_len 12
	mz_note G3
	mz_end

Seq051:
	mz_env $62
	mz_vibon 2, 8, 2
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note C4
	mz_len 12
	mz_note F4
	mz_note G4
	mz_len 24
	mz_note C4
	mz_len 12
	mz_note F4
	mz_note G4
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note C4
	mz_len 12
	mz_note F4
	mz_note G4
	mz_len 18
	mz_note DS4
	mz_note F4
	mz_len 12
	mz_note C4
	mz_end

Seq052:
	mz_arpon 10
	mz_len 6
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_len 3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_end

Seq053:
	mz_env $81
	mz_end

Seq054:
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_end

Seq056:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq057:
	mz_len 6
	mz_arpon 17
	mz_env $A2
	mz_note F3
	mz_env $62
	mz_note F3
	mz_note F3
	mz_env $A2
	mz_note F3
	mz_env $62
	mz_note F3
	mz_note F3
	mz_env $A2
	mz_note F3
	mz_env $62
	mz_note F3
	mz_note F3
	mz_env $A2
	mz_note F3
	mz_env $62
	mz_note F3
	mz_note F3
	mz_env $A2
	mz_note F3
	mz_env $62
	mz_note F3
	mz_env $A2
	mz_note F3
	mz_env $62
	mz_note F3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_end

Seq058:
	mz_env $81
	mz_duty $00
	mz_duty $01
	mz_len 9
	mz_note G5
	mz_rest
	mz_len 7
	mz_note GS5
	mz_len 11
	mz_rest
	mz_len 8
	mz_note AS5
	mz_len 10
	mz_rest
	mz_len 5
	mz_note C6
	mz_len 13
	mz_rest
	mz_len 3
	mz_note AS5
	mz_len 9
	mz_rest
	mz_len 3
	mz_note GS5
	mz_len 9
	mz_rest
	mz_len 7
	mz_note G5
	mz_len 11
	mz_rest
	mz_len 5
	mz_note GS5
	mz_len 13
	mz_rest
	mz_len 5
	mz_note G5
	mz_len 13
	mz_rest
	mz_len 5
	mz_note F5
	mz_len 13
	mz_rest
	mz_len 15
	mz_note G5
	mz_len 9
	mz_rest
	mz_len 8
	mz_note G5
	mz_len 10
	mz_rest
	mz_len 6
	mz_note GS5
	mz_len 12
	mz_rest
	mz_len 5
	mz_note AS5
	mz_len 13
	mz_rest
	mz_len 5
	mz_note C6
	mz_len 13
	mz_rest
	mz_len 3
	mz_note AS5
	mz_len 9
	mz_rest
	mz_len 3
	mz_note GS5
	mz_len 9
	mz_rest
	mz_len 16
	mz_note G5
	mz_len 2
	mz_rest
	mz_len 7
	mz_note GS5
	mz_len 11
	mz_rest
	mz_len 18
	mz_note G5
	mz_len 5
	mz_note F5
	mz_len 13
	mz_rest
	mz_len 6
	mz_note DS5
	mz_len 13
	mz_note D5
	mz_len 5
	mz_rest
	mz_end

Seq059:
	mz_duty $09
	mz_duty $06
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_env $81
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note G3
	mz_len 12
	mz_note C4
	mz_note D4
	mz_len 24
	mz_note G3
	mz_len 12
	mz_note C4
	mz_note D4
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note F3
	mz_len 12
	mz_note AS3
	mz_note C4
	mz_len 24
	mz_note G3
	mz_len 12
	mz_note C4
	mz_note D4
	mz_len 18
	mz_note AS3
	mz_note C4
	mz_env $70
	mz_len 2
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note G3
	mz_note F3
	mz_note DS3
	mz_end

Seq060:
	mz_duty $09
	mz_duty $06
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_env $81
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note C4
	mz_len 12
	mz_note F4
	mz_note G4
	mz_len 24
	mz_note C4
	mz_len 12
	mz_note F4
	mz_note G4
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note AS3
	mz_len 12
	mz_note DS4
	mz_note F4
	mz_len 24
	mz_note C4
	mz_len 12
	mz_note F4
	mz_note G4
	mz_len 18
	mz_note DS4
	mz_note F4
	mz_env $70
	mz_len 2
	mz_note F4
	mz_note DS3
	mz_note D3
	mz_note C3
	mz_note AS3
	mz_note GS3
	mz_end

Tune03_Ch1:
	mz_gtrans -6
	mz_loop 5
	mz_trans -12
	mz_seq 63
	mz_gtrans -8
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_gtrans -6
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans 5
	mz_seq 67
	mz_seq 66
	mz_seq 66
	mz_trans 3
	mz_seq 67
	mz_trans -2
	mz_seq 67
	mz_jump Tune03_Ch1

Tune03_Ch2:
	mz_loop 16
	mz_seq 32
	mz_trans 0
	mz_seq 65
	mz_trans -12
	mz_seq 70
	mz_trans -12
	mz_seq 70
	mz_gtrans -8
	mz_loop 8
	mz_seq 32
	mz_loop 2
	mz_seq 69
	mz_seq 75
	mz_gtrans -6
	mz_loop 2
	mz_seq 69
	mz_seq 75
	mz_jump Tune03_Ch2

Tune03_Ch3:
	mz_seq 114
.loop:
	mz_loop 8
	mz_seq 32
	mz_loop 4
	mz_trans 12
	mz_seq 62
	mz_loop 3
	mz_trans 0
	mz_seq 68
	mz_loop 4
	mz_trans 0
	mz_seq 68
	mz_jump Tune03_Ch3.loop
	db $80, $18, $4A, $40, $84, $C6, $5F	; $5FC3 unreferenced

Tune03_Ch4:
	mz_loop 23
	mz_seq 72
	mz_seq 73
	mz_seq 61
	mz_seq 71
	mz_seq 61
	mz_seq 61
	mz_seq 71
	mz_seq 71
	mz_seq 61
	mz_seq 71
	mz_seq 71
	mz_jump Tune03_Ch4

Seq061:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_end

Seq062:
	mz_effon -12, 1
	mz_vibon 10, 8, 2
	mz_volenv 2
	mz_wave $18,$23,$45,$67,$89,$AB,$CD,$EF,$FE,$7C,$1A,$98,$76,$54,$32,$11
	mz_len 6
	mz_note C3
	mz_len 12
	mz_note C2
	mz_len 30
	mz_note C2
	mz_len 18
	mz_note C2
	mz_len 12
	mz_note C2
	mz_note C2
	mz_len 6
	mz_note C2
	mz_note C3
	mz_note C2
	mz_len 12
	mz_note C2
	mz_len 24
	mz_note C2
	mz_len 18
	mz_note C2
	mz_len 12
	mz_note C2
	mz_note C2
	mz_len 6
	mz_note C2
	mz_note C3
	mz_len 12
	mz_note C2
	mz_len 30
	mz_note C2
	mz_len 18
	mz_note C2
	mz_len 12
	mz_note C2
	mz_note C2
	mz_len 6
	mz_note C2
	mz_note C3
	mz_note C2
	mz_len 12
	mz_note C2
	mz_len 24
	mz_note C2
	mz_len 18
	mz_note C2
	mz_len 12
	mz_note C2
	mz_note C2
	mz_len 6
	mz_note C2
	mz_end

Seq063:
	mz_env $45
	mz_duty $40
	mz_effon 12, 1
	mz_vibon 4, 8, 2
	mz_len 12
	mz_note C4
	mz_note C5
	mz_len 6
	mz_note G4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_note G4
	mz_len 6
	mz_note G4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_len 6
	mz_note F4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_note F4
	mz_len 6
	mz_note F4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_len 6
	mz_note DS4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_note DS4
	mz_len 6
	mz_note DS4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_len 6
	mz_note F4
	mz_len 12
	mz_note C5
	mz_note C4
	mz_note C5
	mz_note F4
	mz_len 6
	mz_note F4
	mz_len 12
	mz_note C5
	mz_end

Seq064:	; not used by any tune list
	mz_env $81
	mz_len 6
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_len 6
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_len 6
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_len 6
	mz_note C5
	mz_note C5
	mz_len 12
	mz_env $00
	mz_note C5
	mz_end

Seq065:
	mz_duty $80
	mz_env $40
	mz_vibon 12, 16, 2
	mz_effoff
	mz_length 84
	mz_note C5
	mz_len 6
	mz_note D5
	mz_note DS5
	mz_length 84
	mz_note AS4
	mz_len 6
	mz_note D5
	mz_note DS5
	mz_length 84
	mz_note GS4
	mz_len 6
	mz_note D5
	mz_note DS5
	mz_length 44
	mz_note G4
	mz_arpon 21
	mz_length 52
	mz_note G4
	mz_end

Seq070:
	mz_duty $80
	mz_env $82
	mz_vibon 8, 8, 2
	mz_effon 12, 1
	mz_len 6
	mz_note C5
	mz_len 12
	mz_note D5
	mz_note DS5
	mz_note F5
	mz_note G5
	mz_note GS5
	mz_len 6
	mz_note F5
	mz_len 24
	mz_note G5
	mz_len 6
	mz_note C6
	mz_len 12
	mz_note AS5
	mz_note GS5
	mz_note G5
	mz_note GS5
	mz_note G5
	mz_len 6
	mz_note F5
	mz_len 24
	mz_note G5
	mz_len 6
	mz_note C5
	mz_len 12
	mz_note D5
	mz_note DS5
	mz_note F5
	mz_note G5
	mz_note GS5
	mz_len 6
	mz_note F5
	mz_len 24
	mz_note G5
	mz_len 6
	mz_note F5
	mz_len 12
	mz_note DS5
	mz_note D5
	mz_note C5
	mz_note GS4
	mz_note G4
	mz_len 6
	mz_note F4
	mz_len 12
	mz_note DS4
	mz_note D4
	mz_end

Seq066:
	mz_env $A2
	mz_len 6
	mz_effoff
	mz_arpoff
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_env $82
	mz_arpon 19
	mz_note D4
	mz_note D4
	mz_arpoff
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_env $82
	mz_arpon 19
	mz_note D4
	mz_note D4
	mz_end

Seq067:
	mz_arpoff
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_env $82
	mz_arpon 20
	mz_note D4
	mz_note D4
	mz_arpoff
	mz_env $A2
	mz_note D3
	mz_env $62
	mz_note D3
	mz_env $82
	mz_arpon 20
	mz_note D4
	mz_note D4
	mz_end

Seq068:
	mz_arpon 10
	mz_len 12
	mz_note D2
	mz_note D3
	mz_len 6
	mz_note C3
	mz_len 12
	mz_note D3
	mz_len 6
	mz_note D2
	mz_len 12
	mz_note D2
	mz_note D3
	mz_len 6
	mz_note C3
	mz_len 12
	mz_note D3
	mz_len 6
	mz_note D3
	mz_len 12
	mz_note F2
	mz_note F3
	mz_len 6
	mz_note E3
	mz_len 12
	mz_note F3
	mz_len 6
	mz_note F3
	mz_len 12
	mz_note G2
	mz_note G3
	mz_len 6
	mz_note F3
	mz_len 12
	mz_note G3
	mz_len 6
	mz_note G3
	mz_len 12
	mz_note D2
	mz_note D3
	mz_len 6
	mz_note C3
	mz_len 12
	mz_note D3
	mz_len 6
	mz_note D2
	mz_len 12
	mz_note D2
	mz_note D3
	mz_len 6
	mz_note C3
	mz_len 12
	mz_note D3
	mz_len 6
	mz_note D3
	mz_len 12
	mz_note F2
	mz_note F3
	mz_len 6
	mz_note E3
	mz_len 12
	mz_note F3
	mz_len 6
	mz_note F3
	mz_len 12
	mz_note C2
	mz_note C3
	mz_len 6
	mz_note B2
	mz_len 12
	mz_note C3
	mz_len 6
	mz_note C3
	mz_end

Seq069:
	mz_env $50
	mz_effon 12, 1
	mz_vibon 8, 8, 2
	mz_duty $80
	mz_len 6
	mz_note D5
	mz_rest
	mz_note D5
	mz_rest
	mz_note C5
	mz_rest
	mz_len 27
	mz_note D5
	mz_len 6
	mz_note A4
	mz_rest
	mz_note C5
	mz_len 3
	mz_rest
	mz_len 6
	mz_note D5
	mz_rest
	mz_len 12
	mz_note F5
	mz_len 6
	mz_note G5
	mz_rest
	mz_note F5
	mz_rest
	mz_note E5
	mz_rest
	mz_len 12
	mz_note F5
	mz_len 6
	mz_note E5
	mz_rest
	mz_note D5
	mz_rest
	mz_len 12
	mz_note C5
	mz_len 6
	mz_note D5
	mz_rest
	mz_note D5
	mz_rest
	mz_note C5
	mz_rest
	mz_len 27
	mz_note D5
	mz_len 6
	mz_note A4
	mz_rest
	mz_note C5
	mz_len 3
	mz_rest
	mz_len 12
	mz_note D5
	mz_len 6
	mz_note C5
	mz_rest
	mz_len 12
	mz_note C5
	mz_note D5
	mz_note C5
	mz_len 6
	mz_note B4
	mz_rest
	mz_note G4
	mz_rest
	mz_note G4
	mz_note A4
	mz_note B4
	mz_note C5
	mz_end

Seq071:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq072:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_end

Seq073:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq074:	; not used by any tune list
	mz_len 12
	mz_env $81
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_end

Seq075:
	mz_env $67
	mz_len 32
	mz_note D5
	mz_rest
	mz_rest
	mz_len 12
	mz_rest
	mz_len 20
	mz_duty $0A
	mz_rest
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_end

Tune04_Ch1:
	mz_gtrans 4
.loop:
	mz_trans -24
	mz_seq 76
	mz_jump Tune04_Ch1.loop

Tune04_Ch2:
	mz_trans -24
	mz_seq 78
	mz_jump Tune04_Ch2

Tune04_Ch3:
	mz_seq 114
.loop:
	mz_trans -12
	mz_seq 77
	mz_jump Tune04_Ch3.loop
	db $4A, $84, $00	; $6311 unreferenced

Tune04_Ch4:
	mz_seq 79
	mz_jump Tune04_Ch4

Seq076:
	mz_env $46
	mz_duty $80
	mz_effon 12, 1
	mz_vibon 4, 8, 2
	mz_len 12
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note G5
	mz_note D5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note G5
	mz_note D5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note G5
	mz_note D5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note A5
	mz_note E5
	mz_note G5
	mz_note D5
	mz_end

Seq077:
	mz_effon -12, 2
	mz_vibon 10, 8, 2
	mz_volenv 1
	mz_wave $FF,$FD,$A9,$87,$00,$12,$34,$56,$FF,$FD,$A9,$87,$00,$12,$34,$56
	mz_len 24
	mz_note A2
	mz_len 12
	mz_note A3
	mz_len 24
	mz_note A2
	mz_len 12
	mz_note A2
	mz_note A3
	mz_note A2
	mz_len 24
	mz_note C3
	mz_len 12
	mz_note C4
	mz_len 24
	mz_note C3
	mz_len 12
	mz_note C3
	mz_note C4
	mz_note C3
	mz_len 24
	mz_note D3
	mz_len 12
	mz_note D4
	mz_len 24
	mz_note D3
	mz_len 12
	mz_note D3
	mz_note D4
	mz_note D3
	mz_len 24
	mz_note G2
	mz_len 12
	mz_note G3
	mz_len 24
	mz_note G2
	mz_len 12
	mz_note G2
	mz_note G3
	mz_note G2
	mz_end

Seq078:
	mz_env $73
	mz_len 24
	mz_arpoff
	mz_note A4
	mz_arpon 19
	mz_len 12
	mz_note A5
	mz_arpoff
	mz_note A4
	mz_arpon 19
	mz_note A5
	mz_len 6
	mz_arpoff
	mz_note A4
	mz_arpon 19
	mz_len 12
	mz_note A5
	mz_len 6
	mz_arpoff
	mz_note A4
	mz_arpon 19
	mz_len 12
	mz_note A5
	mz_len 24
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_len 12
	mz_note G5
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_note G5
	mz_len 6
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_len 12
	mz_note G5
	mz_len 6
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_len 12
	mz_note G5
	mz_len 24
	mz_arpoff
	mz_note FS4
	mz_arpon 24
	mz_len 12
	mz_note FS5
	mz_arpoff
	mz_note FS4
	mz_arpon 24
	mz_note FS5
	mz_len 6
	mz_arpoff
	mz_note FS4
	mz_arpon 24
	mz_len 12
	mz_note FS5
	mz_len 6
	mz_arpoff
	mz_note FS4
	mz_arpon 24
	mz_len 12
	mz_note FS5
	mz_len 24
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_len 12
	mz_note D5
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_note D5
	mz_len 6
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_len 12
	mz_note D5
	mz_len 6
	mz_arpoff
	mz_note G4
	mz_arpon 14
	mz_len 12
	mz_note D5
	mz_end

Seq079:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 0
	mz_end

Tune05_Ch1:
	mz_gtrans -1
	mz_loop 6
	mz_trans -24
	mz_seq 80
	mz_gtrans -5
	mz_seq 94
	mz_seq 87
	mz_seq 89
	mz_seq 87
	mz_seq 90
	mz_seq 87
	mz_seq 89
	mz_seq 87
	mz_seq 90
	mz_gtrans -3
	mz_seq 87
	mz_seq 89
	mz_seq 87
	mz_seq 90
	mz_seq 94
	mz_jump Tune05_Ch1

Tune05_Ch2:
	mz_loop 8
	mz_seq 32
	mz_trans -12
	mz_seq 83
	mz_gtrans -1
	mz_trans -12
	mz_seq 83
	mz_gtrans -7
	mz_seq 94
	mz_loop 8
	mz_seq 91
	mz_trans -12
	mz_seq 93
	mz_gtrans -5
	mz_trans -12
	mz_seq 93
	mz_seq 94
	mz_jump Tune05_Ch2

Tune05_Ch3:
	mz_seq 114
.loop:
	mz_trans -24
	mz_seq 81
	mz_loop 2
	mz_trans -24
	mz_seq 115
	mz_seq 94
	mz_loop 3
	mz_trans -24
	mz_seq 88
	mz_seq 94
	mz_jump Tune05_Ch3.loop
	db $80, $08, $54, $80, $10, $56, $54, $80, $18, $56, $54, $84, $84, $64	; $6484 unreferenced

Tune05_Ch4:
	mz_loop 8
	mz_seq 72
	mz_loop 2
	mz_seq 85
	mz_seq 92
	mz_loop 3
	mz_seq 85
	mz_seq 92
	mz_jump Tune05_Ch4

Seq080:
	mz_len 6
	mz_duty $00
	mz_effon 12, 1
	mz_vibon 8, 8, 2
	mz_env $65
	mz_note A4
	mz_env $27
	mz_note A4
	mz_env $65
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_env $27
	mz_note A5
	mz_env $65
	mz_note A4
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_env $27
	mz_note A5
	mz_env $65
	mz_note A4
	mz_note C5
	mz_note A5
	mz_note A4
	mz_env $27
	mz_note A4
	mz_env $65
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_env $27
	mz_note A5
	mz_env $65
	mz_note A4
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_env $27
	mz_note A5
	mz_env $65
	mz_note A4
	mz_note C5
	mz_note D5
	mz_end

Seq081:
	mz_effon -12, 2
	mz_vibon 10, 8, 2
	mz_volenv 1
	mz_wave $FF,$FF,$D9,$87,$FF,$72,$34,$56,$FF,$FF,$D9,$87,$FF,$72,$34,$56

Seq115:
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_end

Seq082:	; not used by any tune list
	mz_len 24
	mz_drum 0
	mz_drum 0
	mz_end

Seq083:
	mz_env $50
	mz_effon 12, 2
	mz_vibon 12, 8, 2
	mz_duty $80
	mz_len 6
	mz_note A4
	mz_note D5
	mz_note E5
	mz_len 18
	mz_note A5
	mz_len 12
	mz_note G5
	mz_note F5
	mz_note E5
	mz_note F5
	mz_note E5
	mz_len 6
	mz_note A4
	mz_note D5
	mz_note E5
	mz_len 18
	mz_note A5
	mz_len 12
	mz_note G5
	mz_len 6
	mz_note F5
	mz_note E5
	mz_note F5
	mz_len 12
	mz_note G5
	mz_len 6
	mz_note F5
	mz_len 12
	mz_note E5
	mz_len 6
	mz_note A4
	mz_note D5
	mz_note E5
	mz_len 18
	mz_note A5
	mz_len 12
	mz_note G5
	mz_note F5
	mz_note E5
	mz_note F5
	mz_note G5
	mz_len 18
	mz_note F5
	mz_note E5
	mz_note D5
	mz_note E5
	mz_len 6
	mz_note F5
	mz_note F5
	mz_len 12
	mz_note E5
	mz_end

Seq084:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_note C5
	mz_note C5
	mz_len 6
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_note C5
	mz_note C5
	mz_end

Seq085:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq086:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_end

Seq087:
	mz_arpon 0
	mz_effoff
	mz_len 6
	mz_env $62
	mz_note C4
	mz_note C4
	mz_env $A2
	mz_note C4
	mz_env $62
	mz_note C4
	mz_note C4
	mz_env $A2
	mz_note C4
	mz_env $62
	mz_note C4
	mz_note C4
	mz_env $A2
	mz_note C4
	mz_env $62
	mz_note C4
	mz_note C4
	mz_env $A2
	mz_note C4
	mz_env $62
	mz_note C4
	mz_note C4
	mz_env $A2
	mz_note C4
	mz_note C4
	mz_end

Seq088:
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note A3
	mz_note C4
	mz_note D4
	mz_len 12
	mz_note F4
	mz_note F3
	mz_note F3
	mz_len 6
	mz_note F4
	mz_note F3
	mz_note G4
	mz_len 12
	mz_note G3
	mz_note G3
	mz_len 6
	mz_note G3
	mz_note F4
	mz_note G4
	mz_end

Seq089:
	mz_arpon 1
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_note B3
	mz_end

Seq090:
	mz_arpon 1
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_env $62
	mz_note B3
	mz_note B3
	mz_env $A2
	mz_note B3
	mz_note B3
	mz_end

Seq091:
	mz_len 24
	mz_rest
	mz_rest
	mz_end

Seq092:
	mz_len 24
	mz_drum 0
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq093:
	mz_env $50
	mz_duty $80
	mz_effoff
	mz_vibon 6, 8, 2
	mz_len 24
	mz_note A4
	mz_len 6
	mz_note C5
	mz_note D5
	mz_note C5
	mz_len 32
	mz_note D5
	mz_len 10
	mz_rest
	mz_len 6
	mz_note E5
	mz_rest
	mz_len 24
	mz_note A4
	mz_len 6
	mz_note C5
	mz_note D5
	mz_note C5
	mz_len 32
	mz_note D5
	mz_len 10
	mz_rest
	mz_len 6
	mz_note C5
	mz_rest
	mz_len 24
	mz_note A4
	mz_len 6
	mz_note C5
	mz_note D5
	mz_note C5
	mz_len 32
	mz_note D5
	mz_len 10
	mz_rest
	mz_len 6
	mz_note E5
	mz_len 3
	mz_note F5
	mz_note G5
	mz_len 12
	mz_note A5
	mz_len 6
	mz_rest
	mz_len 12
	mz_note F5
	mz_len 6
	mz_rest
	mz_note D5
	mz_len 12
	mz_rest
	mz_len 6
	mz_note C6
	mz_note G5
	mz_rest
	mz_note E5
	mz_rest
	mz_note C5
	mz_rest
	mz_end

Seq094:
	mz_len 24
	mz_rest
	mz_rest
	mz_end

Tune06_Ch1:
	mz_gtrans 2
	mz_loop 4
	mz_trans -24
	mz_seq 96
	mz_seq 98
	mz_trans -2
	mz_seq 98
	mz_seq 99
	mz_seq 98
	mz_trans -2
	mz_seq 98
	mz_seq 99
	mz_seq 98
	mz_trans -2
	mz_seq 98
	mz_seq 99
	mz_loop 2
	mz_trans -24
	mz_seq 96
	mz_gtrans 0
	mz_loop 4
	mz_trans -24
	mz_seq 96
	mz_seq 98
	mz_trans -2
	mz_seq 98
	mz_seq 99
	mz_seq 98
	mz_trans -2
	mz_seq 98
	mz_seq 99
	mz_seq 98
	mz_trans -2
	mz_seq 98
	mz_seq 99
	mz_loop 2
	mz_trans -24
	mz_seq 96
	mz_jump Tune06_Ch1

Tune06_Ch2:
	mz_loop 4
	mz_trans -24
	mz_seq 101
	mz_loop 8
	mz_seq 32
	mz_loop 2
	mz_trans -24
	mz_seq 100
	mz_loop 2
	mz_trans -24
	mz_seq 101
	mz_jump Tune06_Ch2

Tune06_Ch3:
	mz_seq 114
.loop:
	mz_loop 2
	mz_trans -12
	mz_seq 95
	mz_loop 3
	mz_trans -12
	mz_seq 97
	mz_trans -12
	mz_seq 95
	mz_jump Tune06_Ch3.loop
	db $80, $0F, $54, $67, $80, $20, $56, $84, $A6, $67	; $67A6 unreferenced

Tune06_Ch4:
	mz_loop 16
	mz_seq 72
	mz_loop 4
	mz_seq 102
	mz_jump Tune06_Ch4

Seq095:
	mz_effon 12, 1
	mz_vibon 10, 8, 2
	mz_volenv 1
	mz_wave $18,$23,$45,$67,$89,$AB,$CD,$EF,$FE,$7C,$1A,$98,$76,$54,$32,$11
	mz_len 18
	mz_note A2
	mz_note A2
	mz_len 12
	mz_note A2
	mz_len 24
	mz_note A2
	mz_len 6
	mz_note A2
	mz_note G3
	mz_note A3
	mz_len 18
	mz_note A2
	mz_len 24
	mz_note A2
	mz_len 12
	mz_note A2
	mz_len 24
	mz_note A2
	mz_len 6
	mz_note A2
	mz_note G3
	mz_note A3
	mz_note A2
	mz_len 18
	mz_note A2
	mz_note A2
	mz_len 12
	mz_note A2
	mz_len 24
	mz_note A2
	mz_len 6
	mz_note A2
	mz_note G3
	mz_note A3
	mz_len 18
	mz_note A2
	mz_len 24
	mz_note A2
	mz_len 12
	mz_note A2
	mz_len 24
	mz_note A2
	mz_len 6
	mz_note A2
	mz_note G3
	mz_note A3
	mz_note A2
	mz_end

Seq096:
	mz_arpon 26
	mz_env $82
	mz_duty $40
	mz_len 6
	mz_rest
	mz_len 6
	mz_note A5
	mz_len 12
	mz_note A5
	mz_note A5
	mz_note G5
	mz_len 18
	mz_note G5
	mz_arpon 26
	mz_note A5
	mz_note A5
	mz_len 6
	mz_note A5
	mz_len 12
	mz_note A5
	mz_note A5
	mz_arpon 28
	mz_note G5
	mz_len 18
	mz_note G5
	mz_arpon 27
	mz_len 12
	mz_note G5
	mz_len 6
	mz_note G5
	mz_len 12
	mz_note G5
	mz_end

Seq097:
	mz_len 24
	mz_note A2
	mz_len 18
	mz_note A2
	mz_len 12
	mz_note A2
	mz_len 18
	mz_note A2
	mz_len 12
	mz_note A2
	mz_len 6
	mz_note G3
	mz_note A3
	mz_len 24
	mz_note A2
	mz_len 18
	mz_note A2
	mz_len 12
	mz_note A2
	mz_note A2
	mz_len 18
	mz_note A2
	mz_len 6
	mz_note G3
	mz_note A3
	mz_len 12
	mz_note C3
	mz_note C4
	mz_len 6
	mz_note C3
	mz_note B3
	mz_note C4
	mz_len 18
	mz_note D3
	mz_len 12
	mz_note D4
	mz_len 6
	mz_note D3
	mz_note C4
	mz_note D4
	mz_len 18
	mz_note A2
	mz_len 12
	mz_note A3
	mz_len 6
	mz_note A3
	mz_note A2
	mz_note G3
	mz_note A3
	mz_len 12
	mz_note G2
	mz_note G3
	mz_len 6
	mz_note G3
	mz_note G2
	mz_note F3
	mz_note G3
	mz_end

Seq098:
	mz_arpon 26
	mz_len 6
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_note A3
	mz_end

Seq099:
	mz_arpon 29
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_arpon 30
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_note A3
	mz_arpon 26
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note A3
	mz_env $62
	mz_note A3
	mz_note A3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_env $62
	mz_note G3
	mz_note G3
	mz_env $A2
	mz_note G3
	mz_note G3
	mz_end

Seq100:
	mz_env $60
	mz_effon 12, 2
	mz_vibon 10, 16, 2
	mz_duty $80
	mz_len 12
	mz_note A5
	mz_len 3
	mz_note E5
	mz_rest
	mz_note D5
	mz_rest
	mz_len 12
	mz_note E5
	mz_len 5
	mz_note D5
	mz_len 1
	mz_rest
	mz_len 4
	mz_note C5
	mz_len 2
	mz_rest
	mz_len 3
	mz_note B4
	mz_rest
	mz_note C5
	mz_rest
	mz_note D5
	mz_rest
	mz_len 27
	mz_note A4
	mz_len 3
	mz_rest
	mz_len 10
	mz_note A5
	mz_len 2
	mz_rest
	mz_len 4
	mz_note E5
	mz_len 2
	mz_rest
	mz_note D5
	mz_len 4
	mz_rest
	mz_len 12
	mz_note E5
	mz_len 4
	mz_note D5
	mz_len 2
	mz_rest
	mz_len 3
	mz_note C5
	mz_rest
	mz_len 32
	mz_note D5
	mz_len 13
	mz_rest
	mz_len 3
	mz_rest
	mz_len 11
	mz_note G5
	mz_len 1
	mz_rest
	mz_len 3
	mz_note E5
	mz_rest
	mz_len 2
	mz_note D5
	mz_len 4
	mz_rest
	mz_len 12
	mz_note E5
	mz_len 5
	mz_note D5
	mz_len 1
	mz_rest
	mz_len 3
	mz_note C5
	mz_rest
	mz_len 10
	mz_note B4
	mz_len 2
	mz_rest
	mz_len 3
	mz_note C5
	mz_rest
	mz_note B4
	mz_rest
	mz_len 11
	mz_note A4
	mz_len 1
	mz_rest
	mz_len 6
	mz_note G4
	mz_len 3
	mz_note A4
	mz_note G4
	mz_len 32
	mz_note A4
	mz_len 16
	mz_rest
	mz_len 30
	mz_note G4
	mz_len 6
	mz_note A4
	mz_note B4
	mz_note C5
	mz_end

Seq101:
	mz_env $34
	mz_duty $40
	mz_arpon 26
	mz_len 12
	mz_rest
	mz_len 6
	mz_rest
	mz_len 6
	mz_note A5
	mz_len 12
	mz_note A5
	mz_note A5
	mz_note G5
	mz_len 18
	mz_note G5
	mz_arpon 26
	mz_note A5
	mz_note A5
	mz_len 6
	mz_note A5
	mz_len 12
	mz_note A5
	mz_note A5
	mz_arpon 28
	mz_note G5
	mz_len 18
	mz_note G5
	mz_arpon 27
	mz_len 12
	mz_note G5
	mz_len 6
	mz_note G5
	mz_end

Seq102:
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 18
	mz_drum 1
	mz_len 6
	mz_drum 1
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 24
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_len 12
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_len 18
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_len 12
	mz_drum 1
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 5
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Seq103:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_env $A2
	mz_note C5
	mz_note C5
	mz_note C5
	mz_env $81
	mz_len 24
	mz_note C5
	mz_end

Tune07_Ch1:
	mz_gtrans -4
.loop:
	mz_trans -12
	mz_seq 106
	mz_jump Tune07_Ch1.loop

Tune07_Ch2:
	mz_trans -12
	mz_seq 110
	mz_jump Tune07_Ch2

Tune07_Ch3:
	mz_seq 114
.loop:
	mz_trans -12
	mz_seq 105
	mz_jump Tune07_Ch3.loop

Tune09_Ch4:
	mz_loop 8
	mz_seq 104
	mz_jump Tune07_Ch3.loop

Tune07_Ch4:
	mz_seq 108
	mz_jump Tune07_Ch4
	db $04, $84, $00	; $6A0A unreferenced

Seq104:
	mz_env $A2
	mz_len 24
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_end

Seq105:
	mz_effon 12, 2
	mz_vibon 10, 8, 2
	mz_volenv 1
	mz_wave $FF,$FF,$D9,$87,$FF,$72,$34,$56,$FF,$FF,$D9,$87,$FF,$72,$34,$56
	mz_len 24
	mz_note G2
	mz_len 8
	mz_note D3
	mz_note C3
	mz_len 24
	mz_note G2
	mz_len 8
	mz_note D3
	mz_note C3
	mz_note G2
	mz_note G2
	mz_len 24
	mz_note G2
	mz_len 8
	mz_note D3
	mz_note C3
	mz_note G2
	mz_note D3
	mz_note C3
	mz_note G2
	mz_note D3
	mz_note C3
	mz_note G2
	mz_len 24
	mz_note F2
	mz_len 8
	mz_note C3
	mz_note B2
	mz_len 32
	mz_note F2
	mz_len 8
	mz_note C3
	mz_note B2
	mz_note F2
	mz_len 24
	mz_note F2
	mz_len 8
	mz_note C3
	mz_note B2
	mz_note F2
	mz_note C3
	mz_note B2
	mz_note F2
	mz_note C3
	mz_note B2
	mz_note F2
	mz_end

Seq106:
	mz_env $62
	mz_arpon 16
	mz_duty $40
	mz_len 4
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_end

Seq108:
	mz_len 24
	mz_drum 0
	mz_rest
	mz_len 24
	mz_drum 0
	mz_len 16
	mz_rest
	mz_len 8
	mz_drum 0
	mz_len 24
	mz_drum 0
	mz_rest
	mz_len 16
	mz_drum 0
	mz_drum 0
	mz_drum 0
	mz_end

Seq110:
	mz_env $33
	mz_arpon 16
	mz_duty $40
	mz_len 4
	mz_rest
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note G6
	mz_note D6
	mz_note C6
	mz_note G5
	mz_note D5
	mz_note C5
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note G5
	mz_note C6
	mz_note D6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_note C6
	mz_note F6
	mz_note C6
	mz_note B5
	mz_note F5
	mz_note C5
	mz_note B4
	mz_note F4
	mz_note B4
	mz_note C5
	mz_note F5
	mz_note B5
	mz_end

Tune08_Ch1:
	mz_gtrans -4
	mz_seq 113
	mz_trans -24
	mz_seq 107
.loop:
	mz_seq 32
	mz_jump Tune08_Ch1.loop

Tune08_Ch2:
	mz_trans 4
	mz_seq 113
	mz_trans -24
	mz_seq 109
.loop:
	mz_seq 32
	mz_jump Tune08_Ch2.loop

Tune08_Ch3:
	mz_seq 114
	mz_seq 112
	mz_seq 111
.loop:
	mz_seq 32
	mz_jump Tune08_Ch3.loop
	db $20, $84, $66, $6B	; $6B66 unreferenced

Tune08_Ch4:
	mz_seq 4
	mz_jump Tune08_Ch4

Seq107:
	mz_env $81
	mz_duty $0D
	mz_duty $0E
	mz_len 24
	mz_note A4
	mz_len 32
	mz_note A5
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_len 20
	mz_rest
	mz_len 24
	mz_note E5
	mz_len 32
	mz_note F5
	mz_rest
	mz_rest
	mz_rest
	mz_len 28
	mz_rest
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_end

Seq109:
	mz_env $81
	mz_duty $0D
	mz_duty $0E
	mz_len 12
	mz_rest
	mz_len 32
	mz_note E5
	mz_rest
	mz_rest
	mz_rest
	mz_rest
	mz_len 20
	mz_rest
	mz_len 24
	mz_note A4
	mz_len 32
	mz_note A5
	mz_rest
	mz_len 8
	mz_rest
	mz_len 32
	mz_rest
	mz_len 16
	mz_rest
	mz_len 32
	mz_note E5
	mz_len 16
	mz_rest
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_end

Seq111:
	mz_arpon 10
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_len 4
	mz_rest
	mz_len 12
	mz_note A2
	mz_len 32
	mz_note A2
	mz_end

Seq112:
	mz_len 32
	mz_rest
	mz_rest
	mz_rest
	mz_end

Seq113:
	mz_env $81
	mz_duty $03
	mz_duty $00
	mz_len 32
	mz_note G2
	mz_rest
	mz_rest
	mz_end
