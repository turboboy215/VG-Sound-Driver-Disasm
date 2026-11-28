; Jurassic Park 2 - The Chaos Continues (UE) (M4) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 3, $4000-$6D10. Generated disassembly; rebuilds byte-identical.
; See JurassicPark2_SoundDriver.md for the documentation.

		INCLUDE	"ocean_jp2.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"JurassicPark2_ram.inc"

SECTION "JurassicPark2Sound",ROMX[$4000],BANK[3]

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
	ld [rNR30],a
	ld [rNR50],a
	ld [rNR51],a
	ld [rNR52],a
	ret

; ---------------------------------------------------------------------------
; Stop the music: clear MZ_STATUS and MZ_VOLUME of the four music channels and
; switch their volume envelopes off (MZ_VENV_CNT = $FF).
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
	ld a,$FF
	ld [wMzChannel1+MZ_VENV_CNT],a
	ld [wMzChannel2+MZ_VENV_CNT],a
	ld [wMzChannel3+MZ_VENV_CNT],a
	ld [wMzChannel4+MZ_VENV_CNT],a
	pop af
	ret

; ---------------------------------------------------------------------------
; Stop all sound effects: clear MZ_STATUS of the four SFX channels and set MZ_VENV_CNT = $FF.
; ---------------------------------------------------------------------------
KillSfx::
	push af
	xor a
	ld [wFxChannel1+MZ_STATUS],a
	ld [wFxChannel2+MZ_STATUS],a
	ld [wFxChannel3+MZ_STATUS],a
	ld [wFxChannel4+MZ_STATUS],a
	ld a,$FF
	ld [wFxChannel1+MZ_VENV_CNT],a
	ld [wFxChannel2+MZ_VENV_CNT],a
	ld [wFxChannel3+MZ_VENV_CNT],a
	ld [wFxChannel4+MZ_VENV_CNT],a
	pop af
	ret

; ---------------------------------------------------------------------------
; Start tune A: DE = TblMzTune + A*9 (four list pointers and a tempo byte), start each
; music channel whose list pointer is nonzero, then wMzTempo = wMzTempoCount = tempo
; and wMzTempoMode = 0.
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
	ld a,$00
	ld [wMzTempoMode],a
	ld hl,wMzUnused
	xor a
	ld [hli],a
	ld [hl],a
	ret

; ---------------------------------------------------------------------------
; HL = MZ_STATUS of a music channel, DE -> list pointer in the tune row.
; STATUS=$80, FLAGS=0, SEQ_CURR=DummyMzSeq, LST_CURR=list-1, SEQ_LOOP=1,
; AUTO_LEN=0, NOTE_LEN=$0101, MZ_VENV_PTR=VolEnvDefault, MZ_VENV_CNT=$FF (off),
; MZ_VENV_VAL/IDX/HOLD/LEN_MODE = 0.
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
	dec hl
	ld a,l
	add a,$15
	ld l,a
	ld a,h
	adc a,$00
	ld h,a
	ld [hl],LOW(VolEnvDefault)
	inc hl
	ld [hl],HIGH(VolEnvDefault)
	inc hl
	ld [hl],$FF
	inc hl
	xor a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hl],a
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
; (wMzSfxPass = 1, no tempo), then the tempo counter, then music ch1-4, each followed
; by MzVolEnv. Afterwards each voice's registers are written from the SFX block if
; that SFX channel is on, otherwise from the music block (NRx2 = 0 is written as $03).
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
	ld a,[wMzTempoMode]
	or a
	jr z,MzRefresh.tempoNormal
	xor a
	ld hl,wMzTempoSkip
	ld [hld],a
	dec [hl]
	ld a,[hl]
	inc a
	jr nz,MzRefresh.music
	ld a,[wMzTempo]
	ld [hli],a
	ld [hl],a
	jp MzRefresh.music
.tempoNormal:
	ld hl,wMzTempoSkip
	ld [hl],$01
	dec hl
	dec [hl]
	ld a,[hl]
	inc a
	jr nz,MzRefresh.music
	ld a,[wMzTempo]
	ld [hli],a
	ld [hl],$00
.music:
	ld sp,wMzChannel1+MZ_STATUS
	call Mz60Hz
	call MzVolEnv
	ld sp,wMzChannel2+MZ_STATUS
	call Mz60Hz
	call MzVolEnv
	ld sp,wMzChannel3+MZ_STATUS
	call Mz60Hz
	call MzVolEnv
	ld sp,wMzChannel4+MZ_STATUS
	call Mz60Hz
	call MzVolEnv
	ld hl,wMzSP
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld sp,hl
.ch1:
	ld hl,wFxChannel1+MZ_VOLUME
	ld a,[wFxChannel1+MZ_STATUS]
	or a
	jr nz,MzRefresh.l41CD
	ld hl,wMzChannel1+MZ_VOLUME
.l41CD:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l41DA
	or a
	jr nz,MzRefresh.l41D7
	ld a,$03
.l41D7:
	ld [rNR12],a
.l41DA:
	ld a,[hli]
	or a
	jr z,MzRefresh.l41E1
	ld [rNR13],a
.l41E1:
	ld a,[hl]
	and $07
	jr z,MzRefresh.l41EA
	ld a,[hl]
	ld [rNR14],a
.l41EA:
	inc hl
	ld a,[hli]
	ld [rNR11],a
.ch2:
	ld hl,wFxChannel2+MZ_VOLUME
	ld a,[wFxChannel2+MZ_STATUS]
	or a
	jr nz,MzRefresh.l41FB
	ld hl,wMzChannel2+MZ_VOLUME
.l41FB:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4208
	or a
	jr nz,MzRefresh.l4205
	ld a,$03
.l4205:
	ld [rNR22],a
.l4208:
	ld a,[hli]
	ld [rNR23],a
	ld a,[hli]
	ld [rNR24],a
	ld a,[hli]
	ld [rNR21],a
.ch3:
	ld hl,wFxChannel3+MZ_VOLUME
	ld a,[wFxChannel3+MZ_STATUS]
	or a
	jr nz,MzRefresh.l4220
	ld hl,wMzChannel3+MZ_VOLUME
.l4220:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4228
	ld [rNR32],a
.l4228:
	ld a,[hli]
	ld [rNR33],a
	ld a,[hli]
	and $7F
	ld [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l423E
	ld hl,wMzChannel4+MZ_VOLUME
.l423E:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l424B
	or a
	jr nz,MzRefresh.l4248
	ld a,$03
.l4248:
	ld [rNR42],a
.l424B:
	ld a,[hli]
	ld [rNR43],a
	ld a,[hli]
	ld [rNR44],a
	ret

; ---------------------------------------------------------------------------
; Volume envelope of one music channel (block at SP+2), once per frame after Mz60Hz.
; When MZ_VENV_CNT runs out, read the next (NRx2, frames) pair at MZ_VENV_PTR +
; 2*MZ_VENV_IDX: MZ_VOLUME = NRx2 and retrigger. frames = $FF holds; NRx2 = $FF ends.
; ---------------------------------------------------------------------------
MzVolEnv:
	ld hl,sp+2
	ld a,[hli]
	or a
	ret z
	ld hl,sp+43
	ld a,[hl]
	cp $FF
	ret z
	ld hl,sp+43
	dec [hl]
	ret nz
	inc [hl]
	ld hl,sp+15
	ld c,[hl]
	ld hl,sp+45
	ld b,[hl]
	ld hl,sp+41
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld a,b
	add a,a
	add a,e
	ld e,a
	adc a,d
	sub e
	ld d,a
	ld a,[de]
	cp $FF
	jr z,MzVolEnv.end
	ld hl,sp+44
	ld [hl],a
	ld hl,sp+15
	ld [hl],a
	ld hl,sp+17
	set 7,[hl]
	inc de
	ld a,[de]
	ld hl,sp+43
	ld [hl],a
	ld hl,sp+45
	inc [hl]
	cp $FF
	ret nz
	dec [hl]
.end:
	ld hl,sp+15
	ld [hl],c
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
	cp CMD_NOISE
	jp z,MzNote.noise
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
	dw MzCmdLong	; $8C LONG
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
	dw MzCmdEnvHold	; $B4 ENVHOLD
	dw MzCmdDuty12	; $B6 DUTY12
	dw MzCmdDuty25	; $B8 DUTY25
	dw MzCmdDuty50	; $BA DUTY50
	dw MzCmdDuty75	; $BC DUTY75
	dw MzCmdOldMode	; $BE OLDMODE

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
	jr nz,MzCmdEnd.l4345
	inc de
	ld a,[de]
	ld [hl],a
	jr MzCmdEnd.readList
.l4345:
	cp CMD_TRANS
	jr nz,MzCmdEnd.l434F
	inc de
	ld a,[de]
	inc hl
	ld [hld],a
	jr MzCmdEnd.readList
.l434F:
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

MzCmdLong:
	ld a,[de]
	inc de
	ld l,a
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld a,l
	ld b,h
	ld hl,sp+MZ_NOTE_LEN
	ld [hli],a
	ld a,b
	inc a
	ld [hl],a
	jp MzReadSeq

MzCmdRest:
	set 3,b
	ld hl,sp+MZ_VOLUME
	ld [hl],$00
	ld hl,sp+MZ_VENV_CNT
	ld [hl],$FF
	ld hl,sp+MZ_LEN_MODE
	ld a,[hl]
	or a
	jr nz,MzCmdRest.l43C1
	ld a,[de]
	cp CMD_LEN
	jr c,MzCmdRest.l43C1
	inc de
	sub CMD_LEN-1
	ld hl,sp+MZ_AUTO_LEN
	ld [hl],a
.l43C1:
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
	ld hl,sp+MZ_VENV_PTR
	ld [hl],LOW(VolEnvDefault)
	inc hl
	ld [hl],HIGH(VolEnvDefault)
	ld hl,sp+MZ_VENV_IDX
	ld [hl],$00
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
	ld [rNR31],a
	ld [rNR30],a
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
	ld [rNR30],a
	ld [rNR34],a
	jp MzReadSeq

MzCmdOldWave:
	ld hl,wMzWavePtr
	ld a,[hli]
	ld h,[hl]
	ld l,a
	xor a
	ld [rNR31],a
	ld [rNR30],a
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
	ld [rNR30],a
	ld [rNR34],a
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

MzCmdEnvHold:
	ld a,[de]
	inc de
	ld hl,sp+MZ_VENV_HOLD
	ld [hl],a
	jp MzReadSeq

MzCmdDuty12:
	ld hl,sp+MZ_DUTY
	ld [hl],$00
	jp MzReadSeq

MzCmdDuty25:
	ld hl,sp+MZ_DUTY
	ld [hl],$40
	jp MzReadSeq

MzCmdDuty50:
	ld hl,sp+MZ_DUTY
	ld [hl],$80
	jp MzReadSeq

MzCmdDuty75:
	ld hl,sp+MZ_DUTY
	ld [hl],$C0
	jp MzReadSeq

MzCmdOldMode:
	ld hl,sp+MZ_LEN_MODE
	ld [hl],$01
	ld a,$01
	ld [wMzTempoMode],a
	jp MzReadSeq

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
; A = note. A length byte ($C0-$FF) right after the note is taken as this note's
; length unless MZ_LEN_MODE is set. Restart the volume envelope unless MZ_VENV_HOLD is set,
; add MZ_SEQ_TRAN and, for music, wMzGlobalTrans; set the period (with EFFON, GLION,
; VIBON or ARPON set-up), MZ_VOLUME = MZ_ENVELOPE (.setPeriod), then MzEventLength.
; ---------------------------------------------------------------------------
MzNote:
	ld c,a
	ld hl,sp+MZ_LEN_MODE
	ld a,[hl]
	or a
	jr nz,MzNote.noLength
	ld a,[de]
	cp CMD_LEN
	jr c,MzNote.noLength
	inc de
	sub CMD_LEN-1
	ld hl,sp+MZ_AUTO_LEN
	ld [hl],a
.noLength:
	push de
	ld hl,sp+MZ_VENV_HOLD+2
	ld a,[hl]
	or a
	jr nz,MzNote.l4591
	ld hl,sp+MZ_VENV_IDX+2
	ld [hl],$00
	ld hl,sp+MZ_VENV_CNT+2
	ld [hl],$01
.l4591:
	ld a,c
	ld hl,sp+MZ_SEQ_TRAN+2
	add a,[hl]
	ld c,a
	ld a,[wMzSfxPass]
	or a
	ld a,c
	jr nz,MzNote.l45A1
	ld a,[wMzGlobalTrans]
	add a,c
.l45A1:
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
.noise:
	ld a,[de]
	inc de
	ld hl,sp+MZ_PERIOD
	ld [hli],a
	ld [hl],$00
	push de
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
.l45FD:
	sra d
	rra
	srl c
	jr nc,MzNote.l45FD
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l4611
.l460C:
	add hl,hl
	srl e
	jr nc,MzNote.l460C
.l4611:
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
.l4644:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzNote.l4644
	or a
	jp nz,MzNote.l4658
	or d
	jp nz,MzNote.l4658
	ld a,$01
.l4658:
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
	jr nz,MzEventLength.l4674
	ld a,[de]
	inc de
.l4674:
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
.l46F1:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzFrame.l46F1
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
	jr nz,MzFrame.l4737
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
.l4737:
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
	jr nz,MzFrame.l4752
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l4752:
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
	dw $080F, $080E, $080D, $080D, $080C, $080B, $080B, $080A, $0809, $0809, $0808, $0000	; C8+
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

Drum03:
	drum_vol $31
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
	dw 0, 0, 0, Fx03_Ch4	; sfx 3
	dw 0, 0, 0, Fx04_Ch4	; sfx 4
	dw 0, 0, 0, Fx05_Ch4	; sfx 5
	dw Fx06_Ch1, 0, 0, 0	; sfx 6
	dw 0, Fx07_Ch2, 0, 0	; sfx 7
	dw 0, Fx08_Ch2, 0, 0	; sfx 8
	dw Fx09_Ch1, 0, 0, 0	; sfx 9
	dw Fx10_Ch1, 0, 0, 0	; sfx 10
	dw 0, 0, 0, Fx11_Ch4	; sfx 11
	dw Fx12_Ch1, Fx12_Ch2, 0, 0	; sfx 12
	dw Fx13_Ch1, Fx13_Ch2, 0, 0	; sfx 13
	dw 0, 0, 0, Fx14_Ch4	; sfx 14
	dw 0, Fx15_Ch2, 0, 0	; sfx 15
	dw Fx16_Ch1, 0, 0, 0	; sfx 16
	dw 0, 0, 0, Fx17_Ch4	; sfx 17
	dw Fx18_Ch1, 0, 0, 0	; sfx 18
	dw Fx19_Ch1, 0, 0, 0	; sfx 19
	dw 0, 0, 0, Fx20_Ch4	; sfx 20

Fx00_Ch4:
	mz_env $F5
	mz_effon -9, 64
	mz_length 64
	mz_note C2
	mz_end

Fx02_Ch4:
	mz_len 12
	mz_drum 19
	mz_len 1
	mz_rest
	mz_end

Fx03_Ch4:
	mz_env $CA
	mz_len 3
	mz_noise $26
	mz_noise $36
	mz_env $D1
	mz_len 16
	mz_noise $56
	mz_end

Fx04_Ch4:
	mz_env $CA
	mz_len 2
	mz_noise $67
	mz_noise $57
	mz_noise $47
	mz_len 8
	mz_noise $37
	mz_end

Fx05_Ch4:
	mz_env $F2
	mz_arpon 13
	mz_length 60
	mz_note C2
	mz_end

Fx06_Ch1:
	mz_env $F1
	mz_duty50
	mz_len 8
	mz_sweep $01, $00, $08, C3
	mz_end

Fx07_Ch2:
	mz_env $E6
	mz_duty12
	mz_len 4
	mz_note C5
	mz_env $A4
	mz_note C4
	mz_env $83
	mz_note C5
	mz_env $62
	mz_note C4
	mz_env $31
	mz_note C5
	mz_end

Fx08_Ch2:
	mz_env $E1
	mz_duty50
	mz_len 2
	mz_note G2
	mz_end

Fx09_Ch1:
	mz_duty25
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
	mz_len 32
	mz_note G6
	mz_end

Orphan4D39:	; not referenced by any table or list
	mz_duty25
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

Fx10_Ch1:
	mz_env $C3
	mz_duty50
	mz_len 8
	mz_sweep $02, $00, $08, C4
	mz_end

Orphan4D59:	; not referenced by any table or list
	mz_end

Fx01_Ch4:
	mz_env $F1
	mz_effon -9, 25
	mz_len 24
	mz_note C2
	mz_end

Orphan4D62:	; not referenced by any table or list
	mz_end

Orphan4D63:	; not referenced by any table or list
	mz_env $30
	mz_len 3
	mz_note C4
	mz_env $92
	mz_len 8
	mz_note C4
	mz_len 4
	mz_rest
	mz_end

Fx11_Ch4:
	mz_env $F1
	mz_arpon 13
	mz_len 12
	mz_note C2
	mz_end

Orphan4D75:	; not referenced by any table or list
	mz_duty12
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

Fx12_Ch1:
	mz_env $83
	mz_duty50
	mz_len 6
	mz_note C4
	mz_note DS4
	mz_note F4
	mz_note G4
	mz_len 10
	mz_end

Fx12_Ch2:
	mz_env $44
	mz_duty50
	mz_len 18
	mz_rest
	mz_len 6
	mz_note C4
	mz_note DS4
	mz_note F4
	mz_note G4
	mz_len 10
	mz_end

Fx13_Ch1:
	mz_env $83
	mz_duty50
	mz_len 6
	mz_note G4
	mz_note F4
	mz_note DS4
	mz_note C4
	mz_len 10
	mz_end

Fx13_Ch2:
	mz_env $44
	mz_duty50
	mz_len 18
	mz_rest
	mz_len 6
	mz_note G4
	mz_note F4
	mz_note DS4
	mz_note C4
	mz_len 10
	mz_end

Fx14_Ch4:
	mz_len 6
	mz_drum 11
	mz_note FS1
	mz_len 1
	mz_rest
	mz_end

Orphan4DC6:	; not referenced by any table or list
	mz_len 6
	mz_drum 8
	mz_len 1
	mz_rest
	mz_end

Orphan4DCC:	; not referenced by any table or list
	mz_env $29
	mz_len 8
	mz_note C2
	mz_len 1
	mz_rest
	mz_end

Fx17_Ch4:
	mz_env $F1
	mz_arpon 13
	mz_length 60
	mz_note C2
	mz_end

Orphan4DDB:	; not referenced by any table or list
	mz_env $C1
	mz_duty12
	mz_len 1
	mz_note C5
	mz_end

Fx15_Ch2:
	mz_env $C1
	mz_duty50
	mz_len 2
	mz_note A2
	mz_note D3
	mz_note A3
	mz_note D4
	mz_note A3
	mz_len 3
	mz_note D3
	mz_len 8
	mz_env $61
	mz_len 2
	mz_note A2
	mz_note D3
	mz_note A3
	mz_note D4
	mz_note A3
	mz_len 3
	mz_note D3
	mz_len 4
	mz_end

Fx16_Ch1:
	mz_env $80
	mz_effon 12, 1
	mz_duty50
	mz_len 4
	mz_note C5
	mz_rest
	mz_end

Orphan4E03:	; not referenced by any table or list
	mz_env $80
	mz_effon 12, 1
	mz_duty50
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

Fx18_Ch1:
	mz_env $F1
	mz_len 4
	mz_duty50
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

Fx19_Ch1:
	mz_env $F1
	mz_duty50
	mz_effon 24, 2
	mz_vibon 2, 16, 2
	mz_len 10
	mz_note E3
	mz_end

Fx20_Ch4:
	mz_env $C3
	mz_len 24
	mz_note C4
	mz_end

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
	dw Seq018	; 19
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
	dw TblMzTune	; 115 (points at TblMzTune: not a sequence)
	dw TblMzTune	; 116 (points at TblMzTune: not a sequence)
	dw TblMzTune	; 117 (points at TblMzTune: not a sequence)
	dw TblMzTune	; 118 (points at TblMzTune: not a sequence)
	dw TblMzTune	; 119 (points at TblMzTune: not a sequence)

Seq000:
	mz_poke rNR52, $80
	mz_poke rNR30, $80
	mz_poke rNR10, $00
	mz_poke rNR51, $FF
	mz_poke rNR50, $77
	mz_end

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

Arp00:
	db 0, 5, 8, 12
	arp_end

Arp01:
	db 0, 5, 9, 12
	arp_end

Arp02:
	db 0, 4, 7, 12
	arp_end

Arp03:	; no $80: runs on into the next list
	db 1, 4, 12, 0, 0, 0, 0, 0

Arp04:
	db 0, 7, 12
	arp_end

Arp05:
	db 0, 4, 12
	arp_end

Arp06:
	db 0, 3, 12
	arp_end

Arp07:
	db 0, 0, 12, 12
	arp_end

Arp08:
	db 0, 3, 7, 12, 15, 19
	arp_end

Arp09:
	db 0, 2, 7, 12, 14, 19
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
	db 0, 4, 7, 16
	arp_end

Arp27:
	db 0, 4, 7, 16
	arp_end

Arp28:
	db 0, 5, 7, 17
	arp_end

Arp29:
	db 0, 5, 9, 17
	arp_end

Arp30:
	db 0, 5, 10, 17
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
	db 2, 4, 0, 6, 7, 12

Arp36:
	db 0, 4, 5, 9
	arp_end

Arp37:
	db 0, 3, 5, 8
	arp_end

Arp38:
	db 0, 3, 7, 10
	arp_end

TblMzVolEnv:
	dw VolEnv00	; 0
	dw VolEnv01	; 1
	dw VolEnv02	; 2
	dw VolEnv03	; 3
	dw VolEnv04	; 4
	dw VolEnv05	; 5
	dw VolEnv06	; 6
	dw VolEnv07	; 7
	dw VolEnv08	; 8
	dw VolEnv09	; 9
	dw VolEnv10	; 10
	dw VolEnv11	; 11
	dw VolEnv12	; 12
	dw VolEnv13	; 13
	dw VolEnv14	; 14
	dw VolEnv15	; 15
	dw VolEnv16	; 16
	dw VolEnv17	; 17
	dw VolEnv18	; 18
	dw VolEnv19	; 19
	dw VolEnv20	; 20
	dw VolEnv21	; 21
	dw VolEnv22	; 22
	dw VolEnv23	; 23
	dw VolEnv24	; 24
	dw VolEnv25	; 25
	dw VolEnv26	; 26
	dw VolEnv27	; 27

VolEnv00:
	venv_step $20,2
	venv_step $40,4
	venv_step $60,8
	venv_step $00,3
	venv_hold $00

VolEnv01:
	venv_step $20,16
	venv_step $40,16
	venv_step $60,16
	venv_step $00,3
	venv_hold $00

VolEnv02:
	venv_step $F0,2
	venv_step $E0,2
	venv_step $D0,2
	venv_step $C0,4
	venv_step $B0,4
	venv_step $A0,4
	venv_step $90,4
	venv_step $80,4
	venv_step $70,4
	venv_step $60,4
	venv_step $50,4
	venv_step $40,4
	venv_step $30,1
	venv_step $20,1
	venv_step $10,1
	venv_step $00,1
	venv_end

VolEnv03:
	venv_step $F0,4
	venv_step $E0,4
	venv_step $D0,4
	venv_step $C0,5
	venv_step $B0,6
	venv_step $A0,7
	venv_step $90,8
	venv_step $80,8
	venv_step $70,8
	venv_step $60,8
	venv_step $50,8
	venv_step $40,8
	venv_step $30,8
	venv_step $20,8
	venv_step $10,8
	venv_step $00,8
	venv_end

VolEnv04:
	venv_step $A0,2
	venv_step $90,2
	venv_step $80,2
	venv_step $40,8
	venv_step $20,8
	venv_step $10,10
	venv_step $00,1
	venv_end

VolEnv05:
	venv_step $60,2
	venv_step $50,2
	venv_step $40,2
	venv_step $20,8
	venv_step $10,8
	venv_step $00,1
	venv_end

VolEnv06:
	venv_step $20,6
	venv_step $40,3
	venv_step $60,3
	venv_step $00,10
	venv_step $40,6
	venv_step $60,4
	venv_step $00,8
	venv_end

VolEnv07:
	venv_step $A0,2
	venv_step $90,2
	venv_step $80,2
	venv_step $40,8
	venv_step $20,8
	venv_step $10,10
	venv_step $00,1
	venv_end

VolEnv08:
	venv_step $60,1
	venv_step $50,1
	venv_step $40,2
	venv_step $30,4
	venv_step $20,4
	venv_step $10,10
	venv_step $00,1
	venv_end

VolEnv09:
	venv_step $A0,1
	venv_step $90,2
	venv_step $80,2
	venv_step $60,4
	venv_step $40,4
	venv_step $20,10
	venv_step $00,1
	venv_end

VolEnv10:
	venv_step $60,1
	venv_step $70,1
	venv_step $80,1
	venv_step $90,1
	venv_step $A0,1
	venv_step $90,1
	venv_step $80,1
	venv_step $60,1
	venv_step $40,20
	venv_step $00,1
	venv_end

VolEnv11:
	venv_step $20,3
	venv_step $40,6
	venv_step $60,6
	venv_step $00,4
	venv_step $00,4
	venv_step $40,2
	venv_step $60,4
	venv_step $00,4
	venv_hold $00

VolEnv12:
	venv_step $20,4
	venv_step $40,3
	venv_step $60,3
	venv_step $00,3
	venv_step $00,5
	venv_step $40,3
	venv_step $60,3
	venv_step $00,3
	venv_hold $00

VolEnv13:
	venv_step $90,1
	venv_step $80,1
	venv_step $70,1
	venv_step $60,1
	venv_step $50,1
	venv_step $30,1
	venv_step $00,2
	venv_step $50,2
	venv_step $40,2
	venv_step $30,2
	venv_step $20,2
	venv_step $10,2
	venv_step $00,1
	venv_end

VolEnv14:
	venv_step $80,1
	venv_step $90,2
	venv_step $A0,1
	venv_step $90,2
	venv_step $80,2
	venv_step $60,2
	venv_step $40,2
	venv_step $30,60
	venv_step $00,1
	venv_end

VolEnv15:
	venv_step $40,8
	venv_step $50,8
	venv_step $60,8
	venv_step $70,8
	venv_step $80,4
	venv_step $90,4
	venv_step $80,2
	venv_step $60,2
	venv_step $50,8
	venv_step $40,10
	venv_step $30,40
	venv_step $20,80
	venv_step $10,100
	venv_step $00,1
	venv_end

VolEnv16:
	venv_step $40,1
	venv_step $90,2
	venv_step $60,2
	venv_step $20,200
	venv_step $10,200
	venv_hold $00

VolEnv17:
	venv_step $30,2
	venv_step $70,2
	venv_step $50,2
	venv_step $20,2
	venv_step $00,4
	venv_step $30,3
	venv_step $20,3
	venv_step $10,3
	venv_hold $00

VolEnv18:
	venv_step $40,1
	venv_step $20,8
	venv_step $10,8
	venv_hold $00

VolEnv19:
	venv_step $20,2
	venv_step $40,2
	venv_step $60,2
	venv_step $00,4
	venv_step $40,2
	venv_step $60,2
	venv_step $00,2
	venv_hold $00

VolEnv20:
	venv_step $90,2
	venv_step $80,2
	venv_step $60,1
	venv_step $50,1
	venv_step $30,1
	venv_step $10,1
	venv_step $00,100
	venv_end

VolEnv21:
	venv_step $50,2
	venv_step $40,1
	venv_step $30,1
	venv_step $20,1
	venv_step $10,1
	venv_step $00,100
	venv_end

VolEnv22:
	venv_step $20,3
	venv_step $40,5
	venv_step $60,6
	venv_step $00,5
	venv_step $40,3
	venv_step $60,5
	venv_step $00,6
	venv_step $00,5
	venv_step $60,3
	venv_step $00,1
	venv_hold $00

VolEnv23:
	venv_step $40,2
	venv_step $60,5
	venv_step $00,3
	venv_step $60,3
	venv_step $00,1
	venv_hold $00

VolEnv24:
	venv_step $20,4
	venv_step $40,2
	venv_step $60,1
	venv_step $00,2
	venv_step $40,4
	venv_step $60,3
	venv_step $00,3
	venv_end

VolEnv25:
	venv_step $50,2
	venv_step $40,2
	venv_step $30,1
	venv_step $20,1
	venv_step $10,0
	venv_hold $64

VolEnv26:
	venv_step $30,2
	venv_step $20,1
	venv_step $10,0
	venv_hold $0A

VolEnv27:
	venv_step $40,2
	venv_step $50,2
	venv_step $60,1
	venv_step $70,1
	venv_step $80,1
	venv_step $90,1
	venv_step $A0,1
	venv_step $B0,1
	venv_step $C0,1
	venv_step $D0,1
	venv_step $E0,1
	venv_step $F0,1
	venv_step $E0,1
	venv_step $D0,1
	venv_step $C0,1
	venv_step $B0,1
	venv_step $A0,1
	venv_step $90,1
	venv_step $80,2
	venv_step $60,2
	venv_step $50,8
	venv_step $40,10
	venv_step $30,40
	venv_step $20,80
	venv_step $10,100
	venv_step $00,1
	venv_end

VolEnvDefault:
	venv_end

Tune00_Ch1:
	mz_seq 0
	mz_gtrans 6
	mz_seq 1
	mz_end

Tune00_Ch2:
	mz_seq 0
	mz_seq 2
	mz_end

Tune00_Ch3:
	mz_seq 0
	mz_trans 12
	mz_seq 3
	mz_end

Tune00_Ch4:
	mz_seq 0
	mz_end

Seq001:
	mz_vibon 4, 2, 4
	mz_duty50
	mz_effon 12, 1
	mz_duty50
	mz_vibon 4, 2, 4
	mz_volenv 2
	mz_note D1
	mz_len 1
	mz_note F1
	mz_note A1
	mz_note F1
	mz_note A1
	mz_note D2
	mz_note A1
	mz_note D2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note A2
	mz_note D3
	mz_note A2
	mz_note D3
	mz_note F3
	mz_note D3
	mz_note F3
	mz_note A3
	mz_len 6
	mz_long 1
	mz_len 8
	mz_end

Seq002:
	mz_vibon 4, 2, 4
	mz_duty50
	mz_effon 12, 1
	mz_volenv 2
	mz_note F1
	mz_len 1
	mz_note A1
	mz_note C2
	mz_note A1
	mz_note C2
	mz_note F2
	mz_note C2
	mz_note F2
	mz_note A2
	mz_note C3
	mz_note A2
	mz_note C3
	mz_note F3
	mz_note C3
	mz_note F3
	mz_note A3
	mz_note F3
	mz_note A3
	mz_note C4
	mz_len 6
	mz_long 1
	mz_len 8
	mz_end

Seq003:
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_vibon 4, 2, 4
	mz_volenv 0
	mz_effon 12, 1
	mz_note A1
	mz_len 1
	mz_note C2
	mz_note E2
	mz_note C2
	mz_note E2
	mz_note A2
	mz_note E2
	mz_note A2
	mz_note C3
	mz_note E3
	mz_note C3
	mz_note E3
	mz_note A3
	mz_note E3
	mz_note A3
	mz_note C4
	mz_note A3
	mz_note C4
	mz_note E4
	mz_len 6
	mz_rest
	mz_long 1
	mz_len 8
	mz_end

Tune01_Ch1:
	mz_seq 0
	mz_gtrans 0
	mz_seq 4
	mz_end

Tune01_Ch2:
	mz_seq 0
	mz_seq 5
	mz_end

Tune01_Ch3:
	mz_seq 0
	mz_trans 12
	mz_seq 6
	mz_end

Tune01_Ch4:
	mz_seq 0
	mz_end

Seq004:
	mz_vibon 24, 8, 4
	mz_effon 12, 1
	mz_volenv 2
	mz_duty12
	mz_note D1
	mz_len 2
	mz_note F1
	mz_duty25
	mz_note A1
	mz_note F1
	mz_duty50
	mz_note A1
	mz_note E2
	mz_len 22
	mz_end

Seq005:
	mz_vibon 24, 8, 4
	mz_effon 12, 1
	mz_volenv 2
	mz_duty12
	mz_note F2
	mz_len 2
	mz_note A2
	mz_duty25
	mz_note D3
	mz_note A2
	mz_duty50
	mz_note D3
	mz_note A3
	mz_len 22
	mz_end

Seq006:
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_vibon 4, 8, 4
	mz_volenv 1
	mz_note D1
	mz_len 1
	mz_note F1
	mz_note A1
	mz_note F1
	mz_note A1
	mz_note D2
	mz_note A1
	mz_note D2
	mz_note F2
	mz_note D2
	mz_note A2
	mz_len 20
	mz_end

Tune02_Ch1:
	mz_seq 0
	mz_gtrans 0
	mz_seq 7
	mz_end

Tune02_Ch2:
	mz_seq 0
	mz_seq 8
	mz_end

Tune02_Ch3:
	mz_seq 0
	mz_trans 12
	mz_seq 9
	mz_end

Tune02_Ch4:
	mz_seq 0
	mz_end

Seq007:
	mz_vibon 4, 8, 4
	mz_duty50
	mz_effon 12, 2
	mz_volenv 2
	mz_duty12
	mz_note B2
	mz_len 1
	mz_rest
	mz_note B2
	mz_rest
	mz_len 3
	mz_duty25
	mz_note B2
	mz_len 1
	mz_rest
	mz_note B2
	mz_rest
	mz_len 3
	mz_duty50
	mz_note F2
	mz_len 1
	mz_rest
	mz_note A2
	mz_rest
	mz_note C3
	mz_rest
	mz_note B2
	mz_len 2
	mz_rest
	mz_long 1
	mz_len 12
	mz_end

Seq008:
	mz_vibon 4, 8, 4
	mz_duty50
	mz_effon 12, 2
	mz_volenv 2
	mz_duty12
	mz_note E2
	mz_len 1
	mz_rest
	mz_note E2
	mz_rest
	mz_len 3
	mz_duty25
	mz_note E2
	mz_len 1
	mz_rest
	mz_note E2
	mz_rest
	mz_len 3
	mz_duty50
	mz_note C2
	mz_len 1
	mz_rest
	mz_note D2
	mz_rest
	mz_note F2
	mz_rest
	mz_note E2
	mz_len 2
	mz_rest
	mz_long 1
	mz_len 12
	mz_end

Seq009:
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_vibon 4, 2, 4
	mz_volenv 1
	mz_len 2
	mz_note G1
	mz_len 1
	mz_rest
	mz_note G1
	mz_rest
	mz_len 3
	mz_note G1
	mz_len 1
	mz_rest
	mz_note G1
	mz_rest
	mz_len 3
	mz_note A1
	mz_len 1
	mz_rest
	mz_note B1
	mz_rest
	mz_note C2
	mz_rest
	mz_note B1
	mz_len 2
	mz_rest
	mz_long 1
	mz_len 12
	mz_end

Tune03_Ch1:
	mz_seq 0
	mz_gtrans 0
	mz_seq 10
	mz_end

Tune03_Ch2:
	mz_seq 0
	mz_seq 11
	mz_end

Tune03_Ch3:
	mz_seq 0
	mz_seq 12
	mz_end

Tune03_Ch4:
	mz_seq 0
	mz_end

Seq010:
	mz_vibon 4, 8, 4
	mz_duty50
	mz_effon 12, 1
	mz_volenv 2
	mz_duty12
	mz_note A1
	mz_len 3
	mz_duty25
	mz_note C2
	mz_duty50
	mz_note D2
	mz_len 2
	mz_duty75
	mz_note E2
	mz_len 7
	mz_rest
	mz_long 1
	mz_len 17
	mz_end

Seq011:
	mz_vibon 4, 8, 4
	mz_duty50
	mz_effon 12, 1
	mz_volenv 2
	mz_duty12
	mz_note D2
	mz_len 3
	mz_duty25
	mz_note F2
	mz_duty50
	mz_note G2
	mz_len 2
	mz_duty75
	mz_note A2
	mz_len 7
	mz_rest
	mz_long 1
	mz_len 17
	mz_end

Seq012:
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_vibon 4, 2, 4
	mz_volenv 1
	mz_note F2
	mz_len 3
	mz_note A2
	mz_note C3
	mz_len 2
	mz_note B2
	mz_len 7
	mz_rest
	mz_long 1
	mz_len 17
	mz_end

Tune04_Ch1:
	mz_seq 0
	mz_gtrans 3
	mz_seq 13
	mz_jump Tune04_Ch1

Tune04_Ch2:
	mz_seq 0
	mz_seq 14
	mz_jump Tune04_Ch2

Tune04_Ch3:
	mz_seq 0
	mz_trans -12
	mz_seq 15
	mz_jump Tune04_Ch3

Tune04_Ch4:
	mz_seq 19
	mz_jump Tune04_Ch4

Seq013:
	mz_vibon 4, 8, 4
	mz_duty50
	mz_effon 12, 1
	mz_volenv 4
	mz_note A3
	mz_len 2
	mz_note E3
	mz_note D3
	mz_note A3
	mz_note E3
	mz_note D3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_note E3
	mz_note D3
	mz_note A3
	mz_note E3
	mz_note D3
	mz_note G3
	mz_len 4
	mz_end

Seq014:
	mz_vibon 4, 8, 4
	mz_duty50
	mz_effon 12, 1
	mz_rest
	mz_len 3
	mz_volenv 5
	mz_note A3
	mz_len 2
	mz_note E3
	mz_note D3
	mz_note A3
	mz_note E3
	mz_note D3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_note E3
	mz_note D3
	mz_note A3
	mz_note E3
	mz_note D3
	mz_note G3
	mz_len 1
	mz_end

Seq015:
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_vibon 4, 2, 4
	mz_volenv 6
	mz_envhold 0
	mz_note D3
	mz_len 2
	mz_note C3
	mz_len 1
	mz_note D3
	mz_len 13
	mz_note D3
	mz_len 2
	mz_note C3
	mz_len 1
	mz_note D3
	mz_len 2
	mz_note G2
	mz_len 1
	mz_note A2
	mz_len 10
	mz_end

Seq016:
	mz_len 1
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_end

Seq017:	; not used by any tune list
	mz_rest
	mz_len 32
	mz_end

Seq018:
	mz_len 1
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_end

Tune05_Ch1:
	mz_seq 0
.loop:
	mz_gtrans 4
	mz_seq 21
	mz_seq 21
	mz_gtrans 6
	mz_seq 21
	mz_seq 21
	mz_jump Tune05_Ch1.loop

Tune05_Ch2:
	mz_seq 0
.loop:
	mz_seq 22
	mz_jump Tune05_Ch2.loop

Tune05_Ch3:
	mz_trans 12
	mz_seq 20
	mz_jump Tune05_Ch3

Tune05_Ch4:
	mz_seq 19
	mz_jump Tune05_Ch4

Seq020:
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_vibon 4, 2, 4
	mz_volenv 11
	mz_envhold 0
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note C1
	mz_note E1
	mz_note F1
	mz_note E1
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note C1
	mz_note E1
	mz_note F1
	mz_note E1
	mz_end

Seq021:
	mz_volenv 4
	mz_viboff
	mz_effon 12, 2
	mz_duty12
	mz_note A2
	mz_len 1
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_duty25
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_duty50
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_duty25
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_end

Seq022:
	mz_volenv 5
	mz_viboff
	mz_effon 12, 2
	mz_duty12
	mz_rest
	mz_len 3
	mz_note A2
	mz_len 1
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_duty25
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_duty50
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_duty25
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_note E2
	mz_note F2
	mz_note A2
	mz_end

Seq023:	; not used by any tune list
	mz_env $C1
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note C1
	mz_note E1
	mz_note F1
	mz_note E1
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note D1
	mz_len 4
	mz_note D1
	mz_len 3
	mz_note D1
	mz_len 1
	mz_note C1
	mz_note E1
	mz_note F1
	mz_note E1
	mz_end

Tune06_Ch1:
	mz_seq 0
.loop:
	mz_gtrans 5
	mz_loop 3
	mz_seq 24
	mz_seq 25
	mz_seq 25
	mz_loop 3
	mz_seq 24
	mz_seq 25
	mz_seq 25
	mz_loop 3
	mz_seq 24
	mz_seq 25
	mz_seq 25
	mz_loop 4
	mz_seq 24
	mz_seq 46
	mz_gtrans 5
	mz_seq 37
	mz_seq 37
	mz_seq 39
	mz_seq 39
	mz_seq 37
	mz_seq 37
	mz_seq 39
	mz_seq 39
	mz_gtrans 8
	mz_seq 37
	mz_seq 37
	mz_seq 39
	mz_seq 39
	mz_gtrans 5
	mz_loop 4
	mz_seq 47
	mz_gtrans 7
	mz_loop 4
	mz_seq 47
	mz_gtrans 3
	mz_loop 4
	mz_seq 47
	mz_gtrans 5
	mz_loop 8
	mz_seq 54
	mz_gtrans 3
	mz_loop 3
	mz_seq 24
	mz_seq 25
	mz_seq 25
	mz_loop 3
	mz_seq 24
	mz_seq 25
	mz_seq 25
	mz_loop 3
	mz_seq 24
	mz_seq 25
	mz_seq 25
	mz_loop 4
	mz_seq 24
	mz_seq 35
	mz_gtrans 3
	mz_seq 37
	mz_seq 37
	mz_seq 39
	mz_seq 39
	mz_seq 37
	mz_seq 37
	mz_seq 39
	mz_seq 39
	mz_gtrans 3
	mz_seq 37
	mz_seq 37
	mz_seq 39
	mz_seq 39
	mz_gtrans 3
	mz_loop 4
	mz_seq 47
	mz_gtrans 5
	mz_loop 4
	mz_seq 47
	mz_gtrans 1
	mz_loop 4
	mz_seq 47
	mz_gtrans 3
	mz_loop 8
	mz_seq 54
	mz_jump Tune06_Ch1.loop

Tune06_Ch2:
	mz_seq 0
.loop:
	mz_loop 7
	mz_seq 34
	mz_seq 36
	mz_seq 33
	mz_loop 5
	mz_seq 30
	mz_seq 31
	mz_trans -7
	mz_loop 2
	mz_seq 30
	mz_seq 32
	mz_loop 5
	mz_seq 30
	mz_seq 31
	mz_trans -7
	mz_loop 2
	mz_seq 30
	mz_loop 8
	mz_seq 34
	mz_seq 34
	mz_loop 12
	mz_seq 43
	mz_trans -24
	mz_seq 40
	mz_seq 50
	mz_trans -24
	mz_seq 40
	mz_seq 51
	mz_trans -24
	mz_seq 49
	mz_trans -24
	mz_seq 49
	mz_trans -24
	mz_seq 49
	mz_loop 8
	mz_seq 54
	mz_jump Tune06_Ch2.loop

Tune06_Ch3:
	mz_seq 0
.loop:
	mz_loop 4
	mz_trans -12
	mz_seq 26
	mz_seq 34
	mz_loop 3
	mz_trans -12
	mz_seq 38
	mz_loop 3
	mz_trans -12
	mz_seq 48
	mz_loop 8
	mz_trans -12
	mz_seq 54
	mz_jump Tune06_Ch3.loop

Tune06_Ch4:
	mz_loop 8
	mz_seq 35
	mz_loop 3
	mz_seq 27
	mz_seq 44
	mz_loop 8
	mz_seq 41
	mz_seq 53
	mz_loop 5
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 53
	mz_jump Tune06_Ch4

Seq024:
	mz_oldmode
	mz_duty12
	mz_arpon 4
	mz_len 6
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_duty25
	mz_volenv 9
	mz_note D2
	mz_volenv 8
	mz_note D2
	mz_duty12
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_duty25
	mz_volenv 9
	mz_note D2
	mz_volenv 8
	mz_note D2
	mz_end

Seq025:
	mz_arpon 5
	mz_duty12
	mz_volenv 9
	mz_note D3
	mz_volenv 8
	mz_note D3
	mz_note D3
	mz_volenv 9
	mz_note D3
	mz_volenv 8
	mz_note D3
	mz_note D3
	mz_volenv 9
	mz_note D3
	mz_volenv 8
	mz_note D3
	mz_arpon 6
	mz_duty25
	mz_len 6
	mz_volenv 9
	mz_note CS3
	mz_volenv 8
	mz_note CS3
	mz_end

Seq026:
	mz_effon 12, 1
	mz_oldmode
	mz_volenv 11
	mz_wave $00,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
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

Seq027:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_len 3
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_len 3
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_len 3
	mz_drum 0
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_len 3
	mz_drum 1
	mz_drum 1
	mz_end

Seq028:	; not used by any tune list
	mz_env $81
	mz_oldmode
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

Seq029:	; not used by any tune list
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

Seq030:
	mz_len 6
	mz_volenv 20
	mz_note B3
	mz_volenv 21
	mz_note B3
	mz_note B3
	mz_volenv 20
	mz_note B3
	mz_volenv 21
	mz_note B3
	mz_note B3
	mz_volenv 20
	mz_note B3
	mz_volenv 21
	mz_note B3
	mz_volenv 20
	mz_note B3
	mz_volenv 21
	mz_note B3
	mz_end

Seq031:
	mz_volenv 20
	mz_note B3
	mz_volenv 21
	mz_note B3
	mz_note B3
	mz_volenv 20
	mz_note B3
	mz_volenv 21
	mz_note B3
	mz_note B3
	mz_volenv 20
	mz_note E3
	mz_volenv 21
	mz_note B3
	mz_volenv 20
	mz_note E3
	mz_volenv 21
	mz_note B3
	mz_end

Seq032:
	mz_arpon 7
	mz_end

Seq033:
	mz_effon -12, 1
	mz_vibon 2, 8, 2
	mz_end

Seq034:
	mz_oldmode
	mz_len 18
	mz_rest
	mz_rest
	mz_len 12
	mz_rest
	mz_rest
	mz_end

Seq035:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_drum 0
	mz_drum 2
	mz_end

Seq036:
	mz_len 18
	mz_rest
	mz_rest
	mz_len 3
	mz_duty25
	mz_effon 12, 1
	mz_volenv 9
	mz_note E3
	mz_volenv 8
	mz_note E3
	mz_volenv 9
	mz_note FS3
	mz_volenv 8
	mz_note FS3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note A3
	mz_end

Seq037:
	mz_arpon 5
	mz_volenv 9
	mz_note D2
	mz_volenv 8
	mz_note D2
	mz_note D2
	mz_volenv 9
	mz_note D2
	mz_volenv 8
	mz_note D2
	mz_note D2
	mz_volenv 9
	mz_note D2
	mz_volenv 8
	mz_note D2
	mz_arpon 6
	mz_volenv 9
	mz_note CS2
	mz_volenv 8
	mz_note CS2
	mz_note CS2
	mz_volenv 9
	mz_note CS2
	mz_volenv 8
	mz_note CS2
	mz_note CS2
	mz_volenv 9
	mz_note CS2
	mz_volenv 8
	mz_note CS2
	mz_volenv 9
	mz_note B1
	mz_volenv 8
	mz_note B1
	mz_note B1
	mz_volenv 9
	mz_note B1
	mz_volenv 8
	mz_note B1
	mz_note B1
	mz_volenv 9
	mz_note B1
	mz_volenv 8
	mz_note B1
	mz_volenv 9
	mz_note CS2
	mz_volenv 8
	mz_note CS2
	mz_note CS2
	mz_volenv 9
	mz_note CS2
	mz_volenv 8
	mz_note CS2
	mz_note CS2
	mz_volenv 9
	mz_note CS2
	mz_volenv 8
	mz_note CS2
	mz_end

Seq038:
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

Seq039:
	mz_arpon 6
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_end

Seq040:
	mz_volenv 14
	mz_effoff
	mz_vibon 8, 14, 2
	mz_duty25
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

Seq041:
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

Seq042:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_end

Seq043:
	mz_oldmode
	mz_len 32
	mz_rest
	mz_len 16
	mz_rest
	mz_end

Seq044:
	mz_len 18
	mz_drum 0
	mz_drum 0
	mz_len 12
	mz_drum 0
	mz_drum 1
	mz_end

Seq045:	; not used by any tune list
	mz_env $81
	mz_len 18
	mz_note C5
	mz_note C5
	mz_len 12
	mz_note C5
	mz_note C5
	mz_end

Seq046:
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E2
	mz_volenv 8
	mz_note E2
	mz_note E2
	mz_volenv 9
	mz_note E3
	mz_volenv 8
	mz_note E2
	mz_volenv 9
	mz_note D3
	mz_volenv 8
	mz_note D2
	mz_end

Seq047:
	mz_duty25
	mz_volenv 9
	mz_arpon 8
	mz_note C3
	mz_volenv 8
	mz_note C3
	mz_note C3
	mz_volenv 9
	mz_arpon 9
	mz_note C3
	mz_volenv 8
	mz_note C3
	mz_note C3
	mz_volenv 9
	mz_arpon 8
	mz_note C3
	mz_volenv 8
	mz_note C3
	mz_note C3
	mz_volenv 9
	mz_arpon 9
	mz_note C3
	mz_volenv 8
	mz_note C3
	mz_note C3
	mz_volenv 9
	mz_arpon 8
	mz_note C3
	mz_volenv 8
	mz_note C3
	mz_volenv 9
	mz_arpon 9
	mz_note C3
	mz_volenv 8
	mz_note C3
	mz_end

Seq048:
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

Seq049:
	mz_volenv 10
	mz_duty25
	mz_effon 12, 2
	mz_vibon 10, 16, 2
	mz_len 18
	mz_duty12
	mz_note C5
	mz_duty $02
	mz_note D5
	mz_duty50
	mz_note DS5
	mz_duty75
	mz_note F5
	mz_len 12
	mz_duty50
	mz_note DS5
	mz_duty25
	mz_note D5
	mz_len 18
	mz_duty12
	mz_note DS5
	mz_duty25
	mz_note F5
	mz_duty50
	mz_note G5
	mz_duty75
	mz_note GS5
	mz_len 12
	mz_duty50
	mz_note G5
	mz_duty25
	mz_note F5
	mz_len 18
	mz_duty12
	mz_note C5
	mz_duty25
	mz_note D5
	mz_duty50
	mz_note DS5
	mz_duty75
	mz_note F5
	mz_duty50
	mz_len 12
	mz_duty25
	mz_note DS5
	mz_duty12
	mz_note D5
	mz_duty25
	mz_len 18
	mz_note DS5
	mz_duty50
	mz_note D5
	mz_len 32
	mz_duty75
	mz_note C5
	mz_len 28
	mz_rest
	mz_end

Seq050:
	mz_duty12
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

Seq051:
	mz_duty12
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
	mz_note G2
	mz_end

Seq052:	; not used by any tune list
	mz_len 6
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_env $81
	mz_len 24
	mz_note C5
	mz_end

Seq053:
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
	mz_len 6
	mz_drum 1
	mz_len 6
	mz_drum 1
	mz_len 6
	mz_drum 1
	mz_len 6
	mz_drum 1
	mz_end

Seq054:
	mz_len 32
	mz_rest
	mz_len 16
	mz_rest
	mz_end

Tune07_Ch1:
	mz_seq 0
.loop:
	mz_gtrans -5
	mz_loop 32
	mz_seq 43
	mz_trans -12
	mz_seq 55
	mz_trans 0
	mz_seq 55
	mz_gtrans -3
	mz_trans 0
	mz_seq 55
	mz_trans 12
	mz_seq 55
	mz_gtrans -5
	mz_loop 8
	mz_seq 43
	mz_seq 64
	mz_seq 61
	mz_seq 70
	mz_seq 68
	mz_seq 68
	mz_seq 68
	mz_seq 68
	mz_seq 68
	mz_seq 68
	mz_jump Tune07_Ch1.loop

Tune07_Ch2:
	mz_seq 0
.loop:
	mz_loop 16
	mz_seq 43
	mz_seq 58
	mz_trans -1
	mz_seq 58
	mz_seq 58
	mz_seq 59
	mz_seq 58
	mz_trans -1
	mz_seq 58
	mz_seq 58
	mz_seq 59
	mz_seq 58
	mz_trans -1
	mz_seq 58
	mz_seq 58
	mz_seq 59
	mz_loop 8
	mz_seq 43
	mz_seq 64
	mz_seq 62
	mz_seq 71
	mz_trans -24
	mz_seq 69
	mz_gtrans -5
	mz_trans -24
	mz_seq 69
	mz_gtrans -1
	mz_trans -24
	mz_seq 69
	mz_jump Tune07_Ch2.loop

Tune07_Ch3:
	mz_seq 0
.loop:
	mz_loop 8
	mz_trans 0
	mz_seq 57
	mz_loop 6
	mz_trans -12
	mz_seq 63
	mz_jump Tune07_Ch3.loop

Tune07_Ch4:
	mz_loop 8
	mz_seq 56
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 67
	mz_seq 65
	mz_seq 65
	mz_seq 65
	mz_seq 65
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 53
	mz_seq 41
	mz_seq 67
	mz_jump Tune07_Ch4

Seq055:
	mz_oldmode
	mz_len 6
	mz_duty12
	mz_arpon 11
	mz_viboff
	mz_volenv 9
	mz_note E3
	mz_volenv 8
	mz_note B3
	mz_note E4
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note D4
	mz_note G4
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note FS4
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note D4
	mz_volenv 9
	mz_note FS3
	mz_note G3
	mz_arpon 16
	mz_volenv 9
	mz_note E3
	mz_volenv 8
	mz_note B3
	mz_note E4
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note D4
	mz_note G4
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note FS4
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note D4
	mz_volenv 9
	mz_note FS3
	mz_note CS3
	mz_arpon 11
	mz_volenv 9
	mz_note DS3
	mz_volenv 8
	mz_note AS3
	mz_note DS4
	mz_volenv 9
	mz_note FS3
	mz_volenv 8
	mz_note CS4
	mz_note FS4
	mz_volenv 9
	mz_note GS3
	mz_volenv 8
	mz_note DS4
	mz_volenv 9
	mz_note AS3
	mz_volenv 8
	mz_note F4
	mz_volenv 9
	mz_note GS3
	mz_volenv 8
	mz_note DS4
	mz_volenv 9
	mz_note FS3
	mz_volenv 8
	mz_note CS4
	mz_volenv 9
	mz_note F3
	mz_note FS3
	mz_arpon 16
	mz_volenv 9
	mz_note DS3
	mz_volenv 8
	mz_note AS3
	mz_note DS4
	mz_volenv 9
	mz_note FS3
	mz_volenv 8
	mz_note CS4
	mz_note FS4
	mz_volenv 9
	mz_note GS3
	mz_volenv 8
	mz_note DS4
	mz_volenv 9
	mz_note AS3
	mz_volenv 8
	mz_note F4
	mz_volenv 9
	mz_note GS3
	mz_volenv 8
	mz_note DS4
	mz_volenv 9
	mz_note FS3
	mz_volenv 8
	mz_note CS4
	mz_volenv 9
	mz_note F3
	mz_note D3
	mz_end

Seq056:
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

Seq057:
	mz_oldmode
	mz_volenv 12
	mz_effon 12, 1
	mz_vibon 12, 8, 2
	mz_wave $07,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_len 18
	mz_note E2
	mz_note E2
	mz_note E2
	mz_note E2
	mz_len 6
	mz_note E2
	mz_wave $20,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_len 18
	mz_note E2
	mz_note E2
	mz_note E2
	mz_note E2
	mz_note E2
	mz_wave $3F,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_len 24
	mz_note FS2
	mz_len 18
	mz_note AS2
	mz_wave $60,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_note AS2
	mz_len 24
	mz_note AS2
	mz_len 12
	mz_note AS2
	mz_len 6
	mz_note AS2
	mz_wave $2F,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_len 18
	mz_note AS2
	mz_note AS2
	mz_note AS2
	mz_len 24
	mz_note AS2
	mz_len 12
	mz_note AS2
	mz_wave $40,$11,$22,$33,$44,$D5,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_len 16
	mz_note FS2
	mz_len 4
	mz_note E2
	mz_note FS2
	mz_end

Seq058:
	mz_arpon 12
	mz_len 6
	mz_duty12
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_volenv 9
	mz_note E4
	mz_volenv 8
	mz_note E4
	mz_end

Seq059:
	mz_arpon 12
	mz_len 6
	mz_volenv 9
	mz_note DS4
	mz_volenv 8
	mz_note DS4
	mz_note DS4
	mz_volenv 9
	mz_note DS4
	mz_volenv 8
	mz_note DS4
	mz_note DS4
	mz_volenv 9
	mz_note DS4
	mz_volenv 8
	mz_note DS4
	mz_note DS4
	mz_volenv 9
	mz_note DS4
	mz_volenv 8
	mz_note DS4
	mz_note DS4
	mz_volenv 9
	mz_note DS4
	mz_volenv 8
	mz_note DS4
	mz_volenv 9
	mz_note DS4
	mz_volenv 8
	mz_note DS4
	mz_arpon 14
	mz_volenv 9
	mz_note CS4
	mz_env $10
	mz_note CS4
	mz_note CS4
	mz_volenv 9
	mz_note CS4
	mz_volenv 8
	mz_note CS4
	mz_note CS4
	mz_volenv 9
	mz_note CS4
	mz_volenv 8
	mz_note CS4
	mz_note CS4
	mz_volenv 9
	mz_note CS4
	mz_volenv 8
	mz_note CS4
	mz_note CS4
	mz_volenv 9
	mz_note CS4
	mz_volenv 8
	mz_note CS4
	mz_volenv 9
	mz_note CS4
	mz_volenv 8
	mz_note CS4
	mz_end

Seq060:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_end

Seq061:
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

Seq062:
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

Seq063:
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

Seq064:
	mz_env $81
	mz_end

Seq065:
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

Seq066:	; not used by any tune list
	mz_len 6
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_len 3
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_env $81
	mz_note C5
	mz_volenv 9
	mz_note C5
	mz_end

Seq067:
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
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_end

Seq068:
	mz_len 6
	mz_arpon 17
	mz_volenv 9
	mz_note F3
	mz_volenv 8
	mz_note F3
	mz_note F3
	mz_volenv 9
	mz_note F3
	mz_volenv 8
	mz_note F3
	mz_note F3
	mz_volenv 9
	mz_note F3
	mz_volenv 8
	mz_note F3
	mz_note F3
	mz_volenv 9
	mz_note F3
	mz_volenv 8
	mz_note F3
	mz_note F3
	mz_volenv 9
	mz_note F3
	mz_volenv 8
	mz_note F3
	mz_volenv 9
	mz_note F3
	mz_volenv 8
	mz_note F3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_note G3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_note G3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_note G3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_note G3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_volenv 9
	mz_note G3
	mz_volenv 8
	mz_note G3
	mz_end

Seq069:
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

Seq070:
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

Seq071:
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

Tune08_Ch1:
	mz_seq 0
.loop:
	mz_gtrans -3
	mz_loop 5
	mz_trans -12
	mz_seq 74
	mz_gtrans -5
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_gtrans -3
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans 5
	mz_seq 78
	mz_seq 77
	mz_seq 77
	mz_trans 3
	mz_seq 78
	mz_trans -2
	mz_seq 78
	mz_jump Tune08_Ch1.loop

Tune08_Ch2:
	mz_seq 0
.loop:
	mz_loop 16
	mz_seq 43
	mz_trans -12
	mz_seq 76
	mz_trans -12
	mz_seq 81
	mz_trans -12
	mz_seq 81
	mz_gtrans -8
	mz_loop 8
	mz_seq 43
	mz_loop 2
	mz_seq 80
	mz_seq 86
	mz_gtrans -6
	mz_loop 2
	mz_seq 80
	mz_seq 86
	mz_jump Tune08_Ch2.loop

Tune08_Ch3:
	mz_loop 8
	mz_seq 43
	mz_loop 4
	mz_trans 0
	mz_seq 73
	mz_loop 3
	mz_trans 0
	mz_seq 79
	mz_loop 4
	mz_trans 0
	mz_seq 79
	mz_jump Tune08_Ch3

Tune08_Ch4:
	mz_loop 23
	mz_seq 83
	mz_seq 84
	mz_seq 72
	mz_seq 82
	mz_seq 72
	mz_seq 72
	mz_seq 82
	mz_seq 82
	mz_seq 72
	mz_seq 82
	mz_seq 82
	mz_jump Tune08_Ch4

Seq072:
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

Seq073:
	mz_oldmode
	mz_effon -12, 1
	mz_vibon 10, 8, 2
	mz_volenv 11
	mz_wave $01,$23,$45,$67,$89,$AB,$CD,$EF,$00,$00,$00,$00,$FF,$FF,$FF,$FF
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

Seq074:
	mz_oldmode
	mz_volenv 13
	mz_duty50
	mz_effon -12, 1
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

Seq075:	; not used by any tune list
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

Seq076:
	mz_oldmode
	mz_duty50
	mz_vibon 12, 8, 4
	mz_effoff
	mz_volenv 15
	mz_length 84
	mz_note C5
	mz_envhold 1
	mz_len 6
	mz_note D5
	mz_note DS5
	mz_length 84
	mz_envhold 0
	mz_note AS4
	mz_len 6
	mz_note D5
	mz_note DS5
	mz_envhold 1
	mz_length 84
	mz_note GS4
	mz_len 6
	mz_note D5
	mz_note DS5
	mz_envhold 0
	mz_length 44
	mz_note G4
	mz_arpon 21
	mz_length 52
	mz_note G4
	mz_end

Seq081:
	mz_duty50
	mz_volenv 16
	mz_vibon 3, 8, 2
	mz_effon -12, 2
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

Seq077:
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

Seq078:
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

Seq079:
	mz_wave $00,$0C,$00,$0C,$00,$00,$00,$00,$CC,$0C,$CC,$CC,$CC,$CC,$CC,$CC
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

Seq080:
	mz_volenv 16
	mz_effon 12, 1
	mz_vibon 8, 16, 2
	mz_duty50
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

Seq082:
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
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_end

Seq083:
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_drum 3
	mz_end

Seq084:
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_end

Seq085:	; not used by any tune list
	mz_len 12
	mz_note C5
	mz_note C5
	mz_note C5
	mz_note C5
	mz_end

Seq086:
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

Tune09_Ch1:
	mz_seq 0
.loop:
	mz_gtrans -3
	mz_loop 6
	mz_trans -24
	mz_seq 87
	mz_gtrans -7
	mz_seq 91
	mz_seq 94
	mz_seq 96
	mz_seq 94
	mz_seq 97
	mz_seq 94
	mz_seq 96
	mz_seq 94
	mz_seq 97
	mz_gtrans -3
	mz_seq 94
	mz_seq 96
	mz_seq 94
	mz_seq 97
	mz_seq 101
	mz_jump Tune09_Ch1.loop

Tune09_Ch2:
	mz_seq 0
.loop:
	mz_loop 8
	mz_seq 43
	mz_trans -12
	mz_seq 90
	mz_gtrans -1
	mz_trans -12
	mz_seq 90
	mz_gtrans -7
	mz_seq 101
	mz_loop 8
	mz_seq 98
	mz_trans -12
	mz_seq 100
	mz_gtrans -5
	mz_trans -12
	mz_seq 100
	mz_seq 101
	mz_jump Tune09_Ch2.loop

Tune09_Ch3:
	mz_seq 0
.loop:
	mz_trans -24
	mz_seq 88
	mz_loop 2
	mz_trans -24
	mz_seq 111
	mz_seq 101
	mz_loop 3
	mz_trans -24
	mz_seq 95
	mz_seq 101
	mz_jump Tune09_Ch3.loop

Tune09_Ch4:
	mz_loop 8
	mz_seq 83
	mz_loop 2
	mz_seq 92
	mz_seq 99
	mz_loop 3
	mz_seq 92
	mz_seq 99
	mz_jump Tune09_Ch4

Seq087:
	mz_oldmode
	mz_len 6
	mz_duty50
	mz_effon 12, 2
	mz_vibon 8, 8, 2
	mz_volenv 17
	mz_note A4
	mz_volenv 18
	mz_note A4
	mz_volenv 17
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_volenv 18
	mz_note A5
	mz_volenv 17
	mz_note A4
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_volenv 18
	mz_note A5
	mz_volenv 17
	mz_note A4
	mz_note C5
	mz_note A5
	mz_note A4
	mz_volenv 18
	mz_note A4
	mz_volenv 17
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_volenv 18
	mz_note A5
	mz_volenv 17
	mz_note A4
	mz_note A5
	mz_note A4
	mz_note D5
	mz_note A5
	mz_volenv 18
	mz_note A5
	mz_volenv 17
	mz_note A4
	mz_note C5
	mz_note D5
	mz_end

Seq088:
	mz_oldmode
	mz_volenv 19
	mz_effon 12, 1
	mz_vibon 12, 8, 2
	mz_wave $01,$23,$45,$67,$89,$AB,$CD,$EF,$00,$FF,$00,$FF,$FF,$FF,$FF,$FF

Seq111:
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

Seq089:	; not used by any tune list
	mz_len 24
	mz_drum 0
	mz_drum 0
	mz_end

Seq090:
	mz_oldmode
	mz_volenv 13
	mz_effon -12, 2
	mz_vibon 12, 8, 4
	mz_duty50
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

Seq091:
	mz_len 24
	mz_rest
	mz_len 24
	mz_rest
	mz_end

Seq092:
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_drum 1
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 6
	mz_drum 1
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 6
	mz_drum 1
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_len 6
	mz_drum 0
	mz_drum 3
	mz_drum 2
	mz_len 6
	mz_drum 0
	mz_drum 2
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_end

Seq093:	; not used by any tune list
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

Seq094:
	mz_arpon 36
	mz_effoff
	mz_len 6
	mz_volenv 8
	mz_note C4
	mz_note C4
	mz_volenv 9
	mz_note C4
	mz_volenv 8
	mz_note C4
	mz_note C4
	mz_volenv 9
	mz_note C4
	mz_volenv 8
	mz_note C4
	mz_note C4
	mz_volenv 9
	mz_note C4
	mz_volenv 8
	mz_note C4
	mz_note C4
	mz_volenv 9
	mz_note C4
	mz_volenv 8
	mz_note C4
	mz_note C4
	mz_volenv 9
	mz_note C4
	mz_note C4
	mz_end

Seq095:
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

Seq096:
	mz_arpon 37
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_note B3
	mz_end

Seq097:
	mz_arpon 37
	mz_volenv 8
	mz_note A3
	mz_note A3
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note A3
	mz_note A3
	mz_volenv 9
	mz_note A3
	mz_volenv 8
	mz_note A3
	mz_note A3
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_volenv 8
	mz_note B3
	mz_note B3
	mz_volenv 9
	mz_note B3
	mz_note B3
	mz_end

Seq098:
	mz_len 24
	mz_rest
	mz_rest
	mz_end

Seq099:
	mz_len 24
	mz_drum 0
	mz_len 6
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_drum 1
	mz_end

Seq100:
	mz_volenv 14
	mz_duty50
	mz_effoff
	mz_vibon 8, 12, 4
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

Seq101:
	mz_len 24
	mz_rest
	mz_rest
	mz_end

Tune10_Ch1:
	mz_gtrans -3
	mz_loop 16
	mz_seq 43
.loop:
	mz_gtrans -3
	mz_loop 4
	mz_trans -24
	mz_seq 103
	mz_seq 105
	mz_trans -2
	mz_seq 105
	mz_seq 106
	mz_seq 105
	mz_trans -2
	mz_seq 105
	mz_seq 106
	mz_seq 105
	mz_trans -2
	mz_seq 105
	mz_seq 106
	mz_loop 4
	mz_trans -24
	mz_seq 103
	mz_gtrans -5
	mz_loop 4
	mz_trans -24
	mz_seq 103
	mz_seq 105
	mz_trans -2
	mz_seq 105
	mz_seq 106
	mz_seq 105
	mz_trans -2
	mz_seq 105
	mz_seq 106
	mz_seq 105
	mz_trans -2
	mz_seq 105
	mz_seq 106
	mz_loop 2
	mz_trans -24
	mz_seq 103
	mz_jump Tune10_Ch1.loop

Tune10_Ch2:
	mz_seq 0
	mz_loop 16
	mz_seq 43
.loop:
	mz_loop 4
	mz_trans -24
	mz_seq 108
	mz_loop 8
	mz_seq 43
	mz_loop 2
	mz_trans -12
	mz_seq 107
	mz_loop 4
	mz_trans -24
	mz_seq 108
	mz_jump Tune10_Ch2.loop

Tune10_Ch3:
	mz_seq 0
	mz_loop 2
	mz_trans -12
	mz_seq 102
.loop:
	mz_loop 2
	mz_trans -12
	mz_seq 102
	mz_loop 3
	mz_trans -12
	mz_seq 104
	mz_trans -12
	mz_seq 102
	mz_loop 8
	mz_seq 109
	mz_jump Tune10_Ch3.loop

Tune10_Ch4:
	mz_loop 16
	mz_seq 83
.loop:
	mz_loop 16
	mz_seq 83
	mz_loop 5
	mz_seq 92
	mz_jump Tune10_Ch4.loop

Seq102:
	mz_oldmode
	mz_volenv 22
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_wave $02,$46,$8A,$CE,$FA,$86,$42,$10,$00,$00,$00,$00,$FF,$8F,$FF,$8F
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

Seq103:
	mz_oldmode
	mz_arpon 26
	mz_volenv 20
	mz_duty12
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

Seq104:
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

Seq105:
	mz_arpon 26
	mz_len 6
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_note A3
	mz_end

Seq106:
	mz_arpon 29
	mz_volenv 21
	mz_note G3
	mz_note G3
	mz_volenv 20
	mz_note G3
	mz_volenv 21
	mz_note G3
	mz_note G3
	mz_volenv 20
	mz_note G3
	mz_volenv 21
	mz_note G3
	mz_note G3
	mz_arpon 30
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_note A3
	mz_arpon 26
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note A3
	mz_volenv 21
	mz_note A3
	mz_note A3
	mz_volenv 20
	mz_note G3
	mz_volenv 21
	mz_note G3
	mz_note G3
	mz_volenv 20
	mz_note G3
	mz_volenv 21
	mz_note G3
	mz_note G3
	mz_volenv 20
	mz_note G3
	mz_note G3
	mz_end

Seq107:
	mz_volenv 10
	mz_effon -12, 2
	mz_vibon 4, 18, 2
	mz_duty50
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

Seq108:
	mz_oldmode
	mz_volenv 21
	mz_duty12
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

Seq109:
	mz_wave $02,$46,$8A,$CE,$CA,$86,$42,$10,$00,$00,$00,$00,$00,$00,$00,$00
	mz_volenv 23
	mz_len 3
	mz_note A4
	mz_note D5
	mz_note A5
	mz_note D6
	mz_note A6
	mz_note D7
	mz_note A7
	mz_note D8
	mz_note A8
	mz_note D8
	mz_note A7
	mz_note D7
	mz_note A6
	mz_note D6
	mz_note A5
	mz_note D5
	mz_end

Seq110:	; not used by any tune list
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

Tune11_Ch1:
	mz_seq 0
.loop:
	mz_gtrans 2
	mz_loop 3
	mz_seq 112
	mz_gtrans 4
	mz_loop 3
	mz_seq 112
	mz_gtrans 6
	mz_loop 3
	mz_seq 112
	mz_gtrans 8
	mz_loop 3
	mz_seq 112
	mz_gtrans 6
	mz_loop 3
	mz_seq 112
	mz_gtrans 4
	mz_loop 3
	mz_seq 112
	mz_jump Tune11_Ch1.loop

Tune11_Ch2:
	mz_seq 0
.loop:
	mz_seq 114
	mz_jump Tune11_Ch2.loop

Tune11_Ch3:
	mz_trans 12
	mz_seq 113
	mz_jump Tune11_Ch3

Tune11_Ch4:
	mz_seq 16
	mz_jump Tune11_Ch4

Seq112:
	mz_duty25
	mz_arpon 0
	mz_len 1
	mz_volenv 21
	mz_note B2
	mz_note B2
	mz_volenv 20
	mz_note B2
	mz_len 1
	mz_volenv 21
	mz_note B2
	mz_note B2
	mz_volenv 20
	mz_note B2
	mz_volenv 21
	mz_note B2
	mz_note B2
	mz_arpon 1
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_note A2
	mz_arpon 2
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_arpon 1
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_note A2
	mz_volenv 20
	mz_note A2
	mz_volenv 21
	mz_note A2
	mz_end

Seq113:
	mz_volenv 24
	mz_effon 12, 2
	mz_vibon 2, 8, 2
	mz_wave $20,$11,$22,$33,$44,$55,$66,$77,$88,$99,$AA,$BB,$CC,$DD,$EE,$FF
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_note G1
	mz_note FS1
	mz_len 2
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_note G1
	mz_note FS1
	mz_len 2
	mz_note E1
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note G1
	mz_note FS1
	mz_note E1
	mz_note FS1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_len 2
	mz_note D1
	mz_len 1
	mz_note E1
	mz_note FS1
	mz_note A1
	mz_note G1
	mz_note FS1
	mz_note E1
	mz_note D1
	mz_end

Seq114:
	mz_duty25
	mz_arpon 0
	mz_rest
	mz_len 3
	mz_volenv 26
	mz_note B2
	mz_len 1
	mz_note B2
	mz_volenv 25
	mz_note B2
	mz_len 1
	mz_volenv 26
	mz_note B2
	mz_note B2
	mz_volenv 25
	mz_note B2
	mz_volenv 26
	mz_note B2
	mz_note B2
	mz_arpon 1
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_note A2
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_note A2
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_note A2
	mz_note A2
	mz_arpon 2
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_note A2
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_note A2
	mz_arpon 1
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_note A2
	mz_volenv 25
	mz_note A2
	mz_volenv 26
	mz_note A2
	mz_end

TblMzTune:
	dw Tune00_Ch1, Tune00_Ch2, Tune00_Ch3, Tune00_Ch4	; tune 0
	db 5		; tempo
	dw Tune01_Ch1, Tune01_Ch2, Tune01_Ch3, Tune01_Ch4	; tune 1
	db 4		; tempo
	dw Tune02_Ch1, Tune02_Ch2, Tune02_Ch3, Tune02_Ch4	; tune 2
	db 5		; tempo
	dw Tune03_Ch1, Tune03_Ch2, Tune03_Ch3, Tune03_Ch4	; tune 3
	db 5		; tempo
	dw Tune04_Ch1, Tune04_Ch2, Tune04_Ch3, Tune04_Ch4	; tune 4
	db 6		; tempo
	dw Tune05_Ch1, Tune05_Ch2, Tune05_Ch3, Tune05_Ch4	; tune 5
	db 6		; tempo
	dw Tune06_Ch1, Tune06_Ch2, Tune06_Ch3, Tune06_Ch4	; tune 6
	db 2		; tempo
	dw Tune07_Ch1, Tune07_Ch2, Tune07_Ch3, Tune07_Ch4	; tune 7
	db 2		; tempo
	dw Tune08_Ch1, Tune08_Ch2, Tune08_Ch3, Tune08_Ch4	; tune 8
	db 3		; tempo
	dw Tune09_Ch1, Tune09_Ch2, Tune09_Ch3, Tune09_Ch4	; tune 9
	db 2		; tempo
	dw Tune10_Ch1, Tune10_Ch2, Tune10_Ch3, Tune10_Ch4	; tune 10
	db 2		; tempo
	dw Tune11_Ch1, Tune11_Ch2, Tune11_Ch3, Tune11_Ch4	; tune 11
	db 6		; tempo
	db $00, $11, $86	; $6D0E unreferenced
