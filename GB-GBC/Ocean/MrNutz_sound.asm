; Mr. Nutz (U) - sound driver and data (Ocean, Jonathan Dunn)
; Bank 3, $4000-$7D4E. Generated disassembly; rebuilds byte-identical.
; See MrNutz_SoundDriver.md for the documentation.

		INCLUDE	"ocean_nz.inc"
		INCLUDE	"ocean_sound.inc"
		INCLUDE	"MrNutz_ram.inc"

SECTION "MrNutzSound",ROMX[$4000],BANK[3]

; ---------------------------------------------------------------------------
; Jump table at the start of the bank; the game calls these vectors.
; Order: KillAllSound, KillSfx, KillTune, InitTune, InitSfx, MzRefresh (as in Jurassic Park).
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
; Stop the music: clear MZ_STATUS and MZ_VOLUME of the four music channels, switch their
; volume envelopes off (MZ_VENV_CNT = $FF) and point wMzPartPtr at NullChain, so that
; MzNextPart finds no further part.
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
	ld a,LOW(NullChain)
	ld [wMzPartPtr],a
	ld a,HIGH(NullChain)
	ld [wMzPartPtr+1],a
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
; Start tune A: DE = TblMzTune + A*3 (tempo byte, chain pointer). wMzTempo = tempo,
; wMzTempoCount = tempo+1, wMzTempoSkip = wMzTempoMode = 0. The chain's first word is a part
; (four sequence pointers); wMzPartPtr = the next chain word. Each music channel with a nonzero
; pointer is started, then the sound hardware is switched on (NR52 = NR30 = $80, NR10 = 0,
; NR51 = $FF, NR50 = $77).
; ---------------------------------------------------------------------------
InitTune::
	ld l,a
	ld [wMzTune],a
	ld h,$00
	ld e,l
	ld d,h
	add hl,hl
	add hl,de
	ld a,l
	add a,LOW(TblMzTune)
	ld e,a
	ld a,h
	adc a,HIGH(TblMzTune)
	ld d,a
	xor a
	ld [wMzTempoSkip],a
	ld [wMzTempoMode],a
	ld a,[de]
	ld [wMzTempo],a
	inc a
	ld [wMzTempoCount],a
	inc de
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	ld e,[hl]
	inc hl
	ld d,[hl]
	inc hl
	ld a,l
	ld [wMzPartPtr],a
	ld a,h
	ld [wMzPartPtr+1],a
	ld hl,wMzChannel1+MZ_STATUS
	call InitMzChannel
	ld hl,wMzChannel2+MZ_STATUS
	call InitMzChannel
	ld hl,wMzChannel3+MZ_STATUS
	call InitMzChannel
	ld hl,wMzChannel4+MZ_STATUS
	call InitMzChannel
	ld a,$80
	ldh [rNR52],a
	ldh [rNR30],a
	xor a
	ldh [rNR10],a
	dec a
	ldh [rNR51],a
	ld a,$77
	ldh [rNR50],a
	ret

; ---------------------------------------------------------------------------
; HL = MZ_STATUS of a music channel, DE -> sequence pointer in the part.
; STATUS=$80, FLAGS=0, SEQ_CURR=sequence, AUTO_LEN=0 (MANUAL), NOTE_LEN=$0101,
; MZ_VENV_PTR=VolEnvDefault, MZ_VENV_CNT=$FF (off), MZ_VENV_VAL/IDX/HOLD/LEN_MODE/HOLDON = 0.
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
	ld [hl],c
	inc hl
	ld [hl],b
	dec hl
	ld bc,$000C
	add hl,bc
	ld [hl],$00
	inc hl
	ld [hl],$01
	inc hl
	ld [hl],$01
	dec hl
	ld bc,$0015
	add hl,bc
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
	ld [hli],a
	ld [hl],a
	ret

; ---------------------------------------------------------------------------
; Start SFX A (numbered from 0): wMzSfx = A (never read), DE = TblFxList + A*8, then start
; each SFX channel with a nonzero pointer.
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
; HL = MZ_STATUS of an SFX channel, DE -> sequence pointer.
; STATUS=$80, FLAGS=0, SEQ_CURR=sequence, AUTO_LEN=0 (MANUAL), NOTE_LEN=$0101.
; The sequence's END stops the channel.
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
	dec hl
	ld bc,$000C
	add hl,bc
	ld [hl],$00
	inc hl
	ld [hl],$01
	inc hl
	ld [hl],$01
	ret

; ---------------------------------------------------------------------------
; Once per frame. SP is saved and pointed at each channel block in turn: SFX ch1-4
; (wMzSfxPass = 1, wMzTempoSkip = 0), then the tempo counter, then music ch1-4, each
; followed by MzVolEnv. When all four music channels have stopped, MzNextPart starts the
; next part of the chain and the music channels run again in the same frame. Afterwards
; each voice's registers are written from the SFX block if that SFX channel is on,
; otherwise from the music block (NRx2 = 0 is written as $03; ch1 skips NR13 = 0 and
; skips NR14 when its low 3 bits are 0).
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
	call MzNextPart
	jr c,MzRefresh.music
	ld hl,wMzSP
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld sp,hl
.ch1:
	ld hl,wFxChannel1+MZ_VOLUME
	ld a,[wFxChannel1+MZ_STATUS]
	or a
	jr nz,MzRefresh.l41D7
	ld hl,wMzChannel1+MZ_VOLUME
.l41D7:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l41E3
	or a
	jr nz,MzRefresh.l41E1
	ld a,$03
.l41E1:
	ldh [rNR12],a
.l41E3:
	ld a,[hli]
	or a
	jr z,MzRefresh.l41E9
	ldh [rNR13],a
.l41E9:
	ld a,[hl]
	and $07
	jr z,MzRefresh.l41F1
	ld a,[hl]
	ldh [rNR14],a
.l41F1:
	inc hl
	ld a,[hli]
	ldh [rNR11],a
.ch2:
	ld hl,wFxChannel2+MZ_VOLUME
	ld a,[wFxChannel2+MZ_STATUS]
	or a
	jr nz,MzRefresh.l4201
	ld hl,wMzChannel2+MZ_VOLUME
.l4201:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l420D
	or a
	jr nz,MzRefresh.l420B
	ld a,$03
.l420B:
	ldh [rNR22],a
.l420D:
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
	jr nz,MzRefresh.l4222
	ld hl,wMzChannel3+MZ_VOLUME
.l4222:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4229
	ldh [rNR32],a
.l4229:
	ld a,[hli]
	ldh [rNR33],a
	ld a,[hli]
	and $7F
	ldh [rNR34],a
.ch4:
	ld hl,wFxChannel4+MZ_VOLUME
	ld a,[wFxChannel4+MZ_STATUS]
	or a
	jr nz,MzRefresh.l423D
	ld hl,wMzChannel4+MZ_VOLUME
.l423D:
	ld a,[hli]
	cp $FF
	jr z,MzRefresh.l4249
	or a
	jr nz,MzRefresh.l4247
	ld a,$03
.l4247:
	ldh [rNR42],a
.l4249:
	ld a,[hli]
	ldh [rNR43],a
	ld a,[hli]
	ldh [rNR44],a
	ret

NullChain:	; empty chain: KillTune points wMzPartPtr here
	chain_end

; ---------------------------------------------------------------------------
; If no music channel is on, read the next chain word at wMzPartPtr: $FFxx = jump
; (the next word is the new chain address), 0 = end of the tune (nothing is started),
; otherwise a part. Each nonzero sequence pointer of the part restarts its channel
; (STATUS=$80, SEQ_CURR, NOTE_LEN=$0101; FLAGS, AUTO_LEN and the envelope are kept).
; Returns carry set when a part was started (the ch4 pointer is nonzero).
; ---------------------------------------------------------------------------
MzNextPart:
	ld a,[wMzChannel1+MZ_STATUS]
	or a
	jr nz,MzNextPart.none
	ld a,[wMzChannel2+MZ_STATUS]
	or a
	jr nz,MzNextPart.none
	ld a,[wMzChannel3+MZ_STATUS]
	or a
	jr nz,MzNextPart.none
	ld a,[wMzChannel4+MZ_STATUS]
	or a
	jr nz,MzNextPart.none
	ld a,[wMzPartPtr]
	ld l,a
	ld a,[wMzPartPtr+1]
	ld h,a
.l4272:
	ld e,[hl]
	inc hl
	ld a,[hli]
	ld d,a
	cp $FF
	jr nz,MzNextPart.l427F
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jr MzNextPart.l4272
.l427F:
	ld a,d
	or e
	jr z,MzNextPart.none
	ld a,l
	ld [wMzPartPtr],a
	ld a,h
	ld [wMzPartPtr+1],a
	ld hl,wMzChannel1+MZ_STATUS
	call MzNextPart.channel
	ld hl,wMzChannel2+MZ_STATUS
	call MzNextPart.channel
	ld hl,wMzChannel3+MZ_STATUS
	call MzNextPart.channel
	ld hl,wMzChannel4+MZ_STATUS
.channel:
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
	inc hl
	ld [hl],c
	inc hl
	ld [hl],b
	dec hl
	ld bc,$000C
	add hl,bc
	inc hl
	ld [hl],$01
	inc hl
	ld [hl],$01
	dec hl
	scf
	ret
.none:
	scf
	ccf
	ret

; ---------------------------------------------------------------------------
; Volume envelope of one channel (block at SP+2), once per frame after Mz60Hz.
; When MZ_VENV_CNT runs out, read the next (NRx2, frames) pair at MZ_VENV_PTR +
; 2*MZ_VENV_IDX: MZ_VOLUME = NRx2 and retrigger. frames = $FF holds; NRx2 = $FF ends.
; ---------------------------------------------------------------------------
MzVolEnv:
	ld hl,sp+MZ_STATUS
	ld a,[hli]
	or a
	ret z
	ld hl,sp+MZ_VENV_CNT
	ld a,[hl]
	cp $FF
	ret z
	ld hl,sp+MZ_VENV_CNT
	dec [hl]
	ret nz
	inc [hl]
	ld hl,sp+MZ_VOLUME
	ld c,[hl]
	ld hl,sp+MZ_VENV_IDX
	ld b,[hl]
	ld hl,sp+MZ_VENV_PTR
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
	ld hl,sp+MZ_VENV_VAL
	ld [hl],a
	ld hl,sp+MZ_VOLUME
	ld [hl],a
	ld hl,sp+MZ_PERIOD+1
	set 7,[hl]
	inc de
	ld a,[de]
	ld hl,sp+MZ_VENV_CNT
	ld [hl],a
	ld hl,sp+MZ_VENV_IDX
	inc [hl]
	cp $FF
	ret nz
	dec [hl]
.end:
	ld hl,sp+MZ_VOLUME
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
; Read sequence bytes at DE: $60 = NOISE, $00-$80 = notes, $C0-$FF set MZ_AUTO_LEN to
; byte-$BF, $81-$BF = commands through TblMzCmd (indexed from $80).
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
	sub CMD_TRANS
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
	dw MzCmdTrans	; $80 TRANS  (unreachable: $80 is read as a note)
	dw MzCmdJump	; $81 JUMP
	dw MzCmdEnd	; $82 END
	dw MzCmdLength	; $83 LENGTH
	dw MzCmdManual	; $84 MANUAL
	dw MzCmdLong	; $85 LONG
	dw MzCmdRest	; $86 REST
	dw MzCmdGliOn	; $87 GLION
	dw MzCmdGliOff	; $88 GLIOFF
	dw MzCmdEffOn	; $89 EFFON
	dw MzCmdEffOff	; $8A EFFOFF
	dw MzCmdVibOn	; $8B VIBON
	dw MzCmdVibOff	; $8C VIBOFF
	dw MzCmdArpOn	; $8D ARPON
	dw MzCmdArpOff	; $8E ARPOFF
	dw MzCmdEnv	; $8F ENV
	dw MzCmdDrum	; $90 DRUM
	dw MzCmdPoke	; $91 POKE
	dw MzCmdWave	; $92 WAVE
	dw MzCmdTmpWave	; $93 TMP_WAVE
	dw MzCmdOldWave	; $94 OLD_WAVE
	dw MzCmdDuty	; $95 DUTY
	dw MzCmdSweep	; $96 SWEEP
	dw MzCmdGTrans	; $97 GTRANS
	dw MzCmdVolEnv	; $98 VOLENV
	dw MzCmdEnvHold	; $99 ENVHOLD
	dw MzCmdDuty12	; $9A DUTY12
	dw MzCmdDuty25	; $9B DUTY25
	dw MzCmdDuty50	; $9C DUTY50
	dw MzCmdDuty75	; $9D DUTY75
	dw MzCmdOldMode	; $9E OLDMODE
	dw MzCmdTempo	; $9F TEMPO
	dw MzCmdHoldOn	; $A0 HOLDON

MzCmdJump:
	ld a,[de]
	inc de
	ld c,a
	ld a,[de]
	ld e,c
	ld d,a
	jr MzReadSeq

; ---------------------------------------------------------------------------
; TRANS t (code $80): MZ_SEQ_TRAN = t. Unreachable: MzReadSeq treats $80 as a note.
; ---------------------------------------------------------------------------
MzCmdTrans:
	ld a,[de]
	inc de
	ld hl,sp+MZ_SEQ_TRAN
	ld [hl],a
	jr MzReadSeq

; ---------------------------------------------------------------------------
; GTRANS t: wMzGlobalTrans = t (added to every music note).
; ---------------------------------------------------------------------------
MzCmdGTrans:
	ld a,[de]
	ld [wMzGlobalTrans],a
	inc de
	jr MzReadSeq

; ---------------------------------------------------------------------------
; END: MZ_SEQ_TRAN = 0, MZ_VOLUME = 0, MZ_STATUS = 0. There are no lists: the channel
; stops, and MzNextPart starts the next part once all four music channels have stopped.
; ---------------------------------------------------------------------------
MzCmdEnd:
	ld hl,sp+MZ_SEQ_TRAN
	xor a
	ld [hl],a
	ld hl,sp+MZ_VOLUME
	ld [hl],a
	ld hl,sp+MZ_STATUS
	ld [hl],$00
	ret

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
	jr nz,MzCmdRest.l43F7
	ld a,[de]
	cp CMD_LEN
	jr c,MzCmdRest.l43F7
	inc de
	sub CMD_LEN-1
	ld hl,sp+MZ_AUTO_LEN
	ld [hl],a
.l43F7:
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

; ---------------------------------------------------------------------------
; HOLDON (code $A0): sets MZ_HOLDON, which nothing reads. Probably meant to set
; MZ_VENV_HOLD: MzNote reads that field as sp+45 after a push, and this handler uses
; sp+45 with no push. Not used by the data.
; ---------------------------------------------------------------------------
MzCmdHoldOn:
	ld hl,sp+MZ_HOLDON
	ld a,$01
	ld [hl],a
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
; TEMPO t: wMzTempo = wMzTempoCount = t.
; ---------------------------------------------------------------------------
MzCmdTempo:
	ld a,[de]
	inc de
	ld [wMzTempo],a
	ld [wMzTempoCount],a
	jp MzReadSeq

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
	jr nz,MzNote.l45D2
	ld hl,sp+MZ_VENV_IDX+2
	ld [hl],$00
	ld hl,sp+MZ_VENV_CNT+2
	ld [hl],$01
.l45D2:
	ld a,c
	ld hl,sp+MZ_SEQ_TRAN+2
	add a,[hl]
	ld c,a
	ld a,[wMzSfxPass]
	or a
	ld a,c
	jr nz,MzNote.l45E2
	ld a,[wMzGlobalTrans]
	add a,c
.l45E2:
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
.l463E:
	sra d
	rra
	srl c
	jr nc,MzNote.l463E
	ld [hli],a
	ld [hl],d
	ld l,a
	ld h,d
	srl e
	jr c,MzNote.l4652
.l464D:
	add hl,hl
	srl e
	jr nc,MzNote.l464D
.l4652:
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
.l4685:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzNote.l4685
	or a
	jp nz,MzNote.l4699
	or d
	jp nz,MzNote.l4699
	ld a,$01
.l4699:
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
	jr nz,MzEventLength.l46B5
	ld a,[de]
	inc de
.l46B5:
	add a,[hl]
	ld [hli],a
	ld a,$01
	adc a,[hl]
	ld [hl],a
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
.l4732:
	sra d
	rra
	sra d
	rra
	srl c
	jr nc,MzFrame.l4732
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
	jr nz,MzFrame.l4778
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
.l4778:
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
	jr nz,MzFrame.l4793
	ld hl,sp+MZ_ARP_BASE
	ld a,[hli]
	ld d,[hl]
	ld e,a
	ld hl,sp+MZ_ARP_CURR+1
	ld a,[de]
.l4793:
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
; Period table: 2048 - 131072/f, C1 upward (97 entries; octave 8 is $1000 minus the
; standard values, as in Jurassic Park 2).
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
	drum_vol $C1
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

Drum06:
	drum_vol $42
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
	drum_vol $E1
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
	drum_vol $71
	drum_step $00,$47
	drum_step $00,$51
	drum_step $00,$47
	drum_step $00,$53
	drum_step $00,$47
	drum_step $00,$54
	drum_step $00,$47
	drum_step $00,$55
	drum_step $00,$47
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

Drum13:
	drum_vol $72
	drum_step $00,$47
	drum_step $00,$51
	drum_step $00,$C5
	drum_step $00,$53
	drum_step $00,$47
	drum_step $00,$54
	drum_step $00,$C7
	drum_step $00,$55
	drum_step $00,$C5
	drum_step $00,$55
	drum_step $00,$87
	drum_step $00,$54
	drum_step $00,$47
	drum_step $00,$53
	drum_step $00,$57
	drum_step $00,$52
	drum_step $00,$17
	drum_step $00,$51
	drum_end

Drum14:
	drum_vol $72
	drum_step $00,$47
	drum_step $00,$51
	drum_step $00,$85
	drum_step $00,$53
	drum_step $00,$47
	drum_step $00,$94
	drum_step $00,$47
	drum_step $00,$55
	drum_step $00,$85
	drum_step $00,$45
	drum_step $00,$87
	drum_step $00,$54
	drum_step $00,$47
	drum_step $00,$53
	drum_step $00,$57
	drum_step $00,$52
	drum_step $00,$17
	drum_step $00,$41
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
	drum_vol $D1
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
	drum_end

TblFxList:
	dw Fx00_Ch1, 0, 0, 0	; sfx 0
	dw 0, 0, 0, Fx01_Ch4	; sfx 1
	dw 0, 0, 0, Fx02_Ch4	; sfx 2
	dw 0, 0, 0, Fx03_Ch4	; sfx 3
	dw 0, 0, 0, Fx04_Ch4	; sfx 4
	dw 0, 0, 0, Fx05_Ch4	; sfx 5
	dw Fx06_Ch1, 0, 0, 0	; sfx 6
	dw Fx07_Ch1, 0, 0, 0	; sfx 7
	dw Fx08_Ch1, 0, 0, 0	; sfx 8
	dw Fx09_Ch1, 0, 0, 0	; sfx 9
	dw 0, 0, 0, Fx10_Ch4	; sfx 10
	dw Fx11_Ch1, 0, 0, 0	; sfx 11
	dw Fx12_Ch1, Fx12_Ch2, 0, 0	; sfx 12
	dw Fx13_Ch1, 0, 0, 0	; sfx 13
	dw Fx14_Ch1, 0, 0, 0	; sfx 14
	dw Fx15_Ch1, Fx15_Ch2, 0, 0	; sfx 15
	dw Fx16_Ch1, Fx16_Ch2, 0, 0	; sfx 16
	dw Fx17_Ch1, Fx17_Ch2, 0, 0	; sfx 17
	dw 0, 0, 0, Fx18_Ch4	; sfx 18
	dw Fx19_Ch1, 0, 0, 0	; sfx 19
	dw Fx20_Ch1, 0, 0, Fx20_Ch4	; sfx 20
	dw 0, 0, 0, Fx21_Ch4	; sfx 21
	dw 0, 0, 0, Fx20_Ch4	; sfx 22
	dw 0, 0, 0, Fx23_Ch4	; sfx 23
	dw Fx24_Ch1, 0, 0, 0	; sfx 24
	dw Fx25_Ch1, Fx25_Ch2, 0, 0	; sfx 25
	dw 0, 0, 0, Fx26_Ch4	; sfx 26
	dw Fx27_Ch1, 0, 0, 0	; sfx 27
	dw 0, 0, 0, Fx28_Ch4	; sfx 28
	dw 0, 0, 0, Fx29_Ch4	; sfx 29
	dw 0, 0, 0, Fx30_Ch4	; sfx 30
	dw Fx31_Ch1, Fx20_Ch1, 0, Fx31_Ch4	; sfx 31
	dw 0, 0, 0, Fx32_Ch4	; sfx 32
	dw Fx33_Ch1, 0, 0, 0	; sfx 33
	dw 0, 0, 0, Fx34_Ch4	; sfx 34
	dw Fx35_Ch1, 0, 0, 0	; sfx 35
	dw 0, 0, 0, Fx36_Ch4	; sfx 36
	dw Fx37_Ch1, 0, 0, 0	; sfx 37
	dw Fx38_Ch1, 0, 0, 0	; sfx 38
	dw 0, 0, 0, Fx39_Ch4	; sfx 39
	dw 0, 0, 0, Fx26_Ch4	; sfx 40
	dw Fx41_Ch1, 0, 0, 0	; sfx 41
	dw Fx42_Ch1, 0, 0, 0	; sfx 42
	dw Fx43_Ch1, 0, 0, 0	; sfx 43
	dw Fx44_Ch1, 0, 0, 0	; sfx 44
	dw 0, 0, 0, Fx45_Ch4	; sfx 45

Fx00_Ch1:
	mz_env $C5
	mz_duty50
	mz_length 3
	mz_note C3
	mz_note CS3
	mz_note D3
	mz_note DS3
	mz_note E3
	mz_rest
	mz_len 2
	mz_end

Fx02_Ch4:
	mz_len 4
	mz_drum 1
	mz_len 1
	mz_rest
	mz_end

Fx03_Ch4:
	mz_env $CA
	mz_len 2
	mz_noise $22
	mz_noise $33
	mz_noise $34
	mz_env $91
	mz_len 2
	mz_noise $36
	mz_rest
	mz_len 2
	mz_end

Fx04_Ch4:
	mz_env $97
	mz_len 2
	mz_noise $34
	mz_noise $35
	mz_len 6
	mz_env $E1
	mz_noise $36
	mz_rest
	mz_len 2
	mz_end

Fx05_Ch4:
	mz_env $85
	mz_arpon 13
	mz_length 15
	mz_note C2
	mz_env $55
	mz_note C2
	mz_rest
	mz_len 2
	mz_end

Fx07_Ch1:
	mz_env $F1
	mz_duty50
	mz_vibon 0, 12, 2
	mz_length 1
	mz_note C3
	mz_note B4
	mz_note AS4
	mz_note A4
	mz_note GS4
	mz_env $73
	mz_note G4
	mz_rest
	mz_len 2
	mz_end

Fx08_Ch1:
	mz_env $F6
	mz_duty12
	mz_len 4
	mz_note C5
	mz_env $C4
	mz_note B4
	mz_env $A3
	mz_note AS4
	mz_env $82
	mz_note A4
	mz_env $51
	mz_note GS4
	mz_rest
	mz_len 2
	mz_end

Fx09_Ch1:
	mz_env $F1
	mz_duty25
	mz_len 1
	mz_note G2
	mz_note FS2
	mz_note F2
	mz_note E2
	mz_note DS2
	mz_note D2
	mz_note CS2
	mz_note C2
	mz_rest
	mz_len 2
	mz_end

Fx10_Ch4:
	mz_env $92
	mz_arpon 2
	mz_len 2
	mz_note C3
	mz_note CS3
	mz_note D3
	mz_rest
	mz_len 2
	mz_end

Orphan4E8F:	; not referenced by any table or list
	mz_duty25
	mz_effon -10, 4
	mz_len 6
	mz_env $F6
	mz_note C6
	mz_env $A5
	mz_note C6
	mz_env $84
	mz_note C6
	mz_env $63
	mz_note C6
	mz_env $53
	mz_note C6
	mz_manual
	mz_rest
	mz_len 2
	mz_end

Fx11_Ch1:
	mz_env $F1
	mz_duty25
	mz_length 4
	mz_note B3
	mz_note AS3
	mz_note A3
	mz_note GS3
	mz_note G3
	mz_note FS3
	mz_note B2
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_env $72
	mz_note G2
	mz_note FS2
	mz_duty12
	mz_note B1
	mz_note AS1
	mz_note A1
	mz_note GS1
	mz_env $51
	mz_note G1
	mz_note FS1
	mz_rest
	mz_len 2
	mz_end

Fx01_Ch4:
	mz_env $C2
	mz_effon -9, 16
	mz_len 12
	mz_note C2
	mz_rest
	mz_len 2
	mz_end

Orphan4ED0:	; not referenced by any table or list
	mz_env $80
	mz_len 3
	mz_note C4
	mz_env $D2
	mz_len 8
	mz_note C4
	mz_rest
	mz_len 2
	mz_end

Fx06_Ch1:
	mz_env $C2
	mz_arpon 11
	mz_duty12
	mz_len 1
	mz_note C4
	mz_note B3
	mz_note AS3
	mz_note A3
	mz_note GS3
	mz_note G3
	mz_note FS3
	mz_note F3
	mz_note E3
	mz_note DS3
	mz_note D3
	mz_note CS3
	mz_note C3
	mz_note B2
	mz_rest
	mz_len 2
	mz_end

Orphan4EF2:	; not referenced by any table or list
	mz_duty12
	mz_effon -12, 1
	mz_vibon 3, 3, 2
	mz_len 6
	mz_env $F4
	mz_note F2
	mz_note B2
	mz_note C3
	mz_env $A4
	mz_note F3
	mz_note B3
	mz_note C4
	mz_env $64
	mz_note F4
	mz_note B4
	mz_note C5
	mz_env $44
	mz_note F5
	mz_note B5
	mz_note C6
	mz_rest
	mz_len 2
	mz_end

Fx12_Ch1:
	mz_env $A3
	mz_duty50
	mz_len 6
	mz_note C4
	mz_note E4
	mz_note C5
	mz_len 10
	mz_rest
	mz_len 2
	mz_end

Fx12_Ch2:
	mz_env $84
	mz_duty50
	mz_len 18
	mz_rest
	mz_len 12
	mz_note C4
	mz_len 6
	mz_note E4
	mz_note C5
	mz_len 10
	mz_rest
	mz_len 2
	mz_end

Fx16_Ch1:
	mz_env $C3
	mz_duty50
	mz_note C4
	mz_len 6
	mz_note G4
	mz_note C5
	mz_len 10
	mz_rest
	mz_len 2
	mz_end

Fx16_Ch2:
	mz_env $A4
	mz_duty50
	mz_rest
	mz_len 12
	mz_note C4
	mz_len 6
	mz_note G4
	mz_note G5
	mz_len 10
	mz_rest
	mz_len 2
	mz_end

Fx18_Ch4:
	mz_len 3
	mz_drum 11
	mz_note FS1
	mz_len 1
	mz_rest
	mz_len 2
	mz_drum 12
	mz_note FS1
	mz_len 2
	mz_rest
	mz_len 1
	mz_drum 10
	mz_note FS1
	mz_len 1
	mz_rest
	mz_len 2
	mz_drum 12
	mz_note FS1
	mz_len 2
	mz_rest
	mz_len 1
	mz_drum 11
	mz_note FS1
	mz_len 1
	mz_rest
	mz_end

Orphan4F62:	; not referenced by any table or list
	mz_len 6
	mz_drum 8
	mz_len 1
	mz_rest
	mz_end

Orphan4F68:	; not referenced by any table or list
	mz_env $89
	mz_len 8
	mz_note C2
	mz_len 2
	mz_rest
	mz_end

Orphan4F6F:	; not referenced by any table or list
	mz_env $F1
	mz_arpon 13
	mz_length 60
	mz_note C2
	mz_rest
	mz_len 2
	mz_end

Orphan4F79:	; not referenced by any table or list
	mz_env $F1
	mz_duty12
	mz_len 1
	mz_note C5
	mz_rest
	mz_len 2
	mz_end

Fx14_Ch1:
	mz_env $E1
	mz_duty50
	mz_len 2
	mz_note A3
	mz_note D4
	mz_note A4
	mz_note D5
	mz_note A4
	mz_len 3
	mz_note D4
	mz_len 8
	mz_env $61
	mz_len 2
	mz_note A3
	mz_note D4
	mz_note A4
	mz_note D5
	mz_note A4
	mz_len 3
	mz_note D4
	mz_len 4
	mz_env $42
	mz_len 2
	mz_note A3
	mz_note D4
	mz_note A4
	mz_note D5
	mz_note A4
	mz_len 3
	mz_note D4
	mz_rest
	mz_len 2
	mz_end

Fx19_Ch1:
	mz_env $82
	mz_duty25
	mz_note FS2
	mz_len 1
	mz_note G2
	mz_note GS2
	mz_note A2
	mz_note AS2
	mz_note B2
	mz_note C3
	mz_rest
	mz_len 1
	mz_rest
	mz_len 2
	mz_end

Orphan4FB5:	; not referenced by any table or list
	mz_env $C0
	mz_effon 12, 1
	mz_duty50
	mz_len 12
	mz_note A2
	mz_len 6
	mz_note D3
	mz_note C3
	mz_note D3
	mz_env $A6
	mz_len 24
	mz_note E3
	mz_len 1
	mz_rest
	mz_rest
	mz_len 2
	mz_end

Orphan4FCA:	; not referenced by any table or list
	mz_len 12
	mz_drum 5
	mz_len 4
	mz_rest
	mz_len 6
	mz_drum 2
	mz_len 4
	mz_rest
	mz_rest
	mz_len 2
	mz_end

Fx26_Ch4:
	mz_len 3
	mz_drum 13
	mz_env $93
	mz_length 16
	mz_note C2
	mz_env $72
	mz_length 12
	mz_note C2
	mz_env $51
	mz_length 12
	mz_note C2
	mz_env $41
	mz_length 12
	mz_note C2
	mz_rest
	mz_env $31
	mz_length 24
	mz_rest
	mz_end

Fx24_Ch1:
	mz_env $94
	mz_duty12
	mz_note B2
	mz_len 1
	mz_note C3
	mz_note CS3
	mz_note D3
	mz_note DS3
	mz_note E3
	mz_note F3
	mz_rest
	mz_len 2
	mz_end

Fx25_Ch1:
	mz_env $84
	mz_duty25
	mz_len 5
	mz_note E4
	mz_note DS4
	mz_note D4
	mz_note CS4
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note GS3
	mz_note G3
	mz_note FS3
	mz_note F3
	mz_note E3
	mz_note DS3
	mz_note D3
	mz_note CS3
	mz_rest
	mz_len 2
	mz_end

Fx25_Ch2:
	mz_env $84
	mz_duty12
	mz_len 5
	mz_note A3
	mz_note GS3
	mz_note G3
	mz_note FS3
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_note C3
	mz_note B2
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_note G2
	mz_note FS2
	mz_rest
	mz_len 2
	mz_end

Fx28_Ch4:
	mz_len 3
	mz_drum 13
	mz_len 1
	mz_rest
	mz_len 2
	mz_drum 8
	mz_len 2
	mz_rest
	mz_len 1
	mz_drum 6
	mz_len 1
	mz_rest
	mz_len 2
	mz_drum 2
	mz_len 2
	mz_rest
	mz_len 1
	mz_drum 1
	mz_rest
	mz_len 2
	mz_end

Fx29_Ch4:
	mz_env $8E
	mz_len 18
	mz_noise $7A
	mz_env $87
	mz_len 24
	mz_noise $7A
	mz_rest
	mz_len 2
	mz_end

Fx30_Ch4:
	mz_len 3
	mz_drum 13
	mz_len 1
	mz_rest
	mz_len 2
	mz_drum 9
	mz_len 2
	mz_rest
	mz_len 1
	mz_drum 7
	mz_len 1
	mz_rest
	mz_len 2
	mz_end

Fx31_Ch1:
	mz_env $83
	mz_duty50
	mz_len 1
	mz_note A2
	mz_note GS2
	mz_note G2
	mz_note FS2
	mz_note F2
	mz_note E2
	mz_note D2
	mz_rest
	mz_len 1
	mz_rest
	mz_len 2
	mz_end

Fx31_Ch4:
	mz_len 6
	mz_drum 15
	mz_len 15
	mz_drum 6
	mz_len 4
	mz_rest
	mz_rest
	mz_len 2
	mz_end

Fx32_Ch4:
	mz_len 6
	mz_drum 13
	mz_len 2
	mz_rest
	mz_len 4
	mz_drum 13
	mz_len 2
	mz_rest
	mz_len 6
	mz_drum 13
	mz_len 2
	mz_rest
	mz_rest
	mz_len 2
	mz_end

Fx33_Ch1:
	mz_env $93
	mz_duty50
	mz_len 4
	mz_note F3
	mz_len 3
	mz_note FS3
	mz_note G3
	mz_note GS3
	mz_note A3
	mz_note AS3
	mz_note B3
	mz_note C4
	mz_rest
	mz_len 1
	mz_rest
	mz_len 2
	mz_end

Fx34_Ch4:
	mz_len 1
	mz_drum 1
	mz_len 1
	mz_rest
	mz_len 2
	mz_drum 2
	mz_len 3
	mz_rest
	mz_len 3
	mz_drum 3
	mz_rest
	mz_len 2
	mz_end

Fx35_Ch1:
	mz_env $A4
	mz_duty25
	mz_len 2
	mz_note GS3
	mz_note G3
	mz_note FS3
	mz_note F3
	mz_rest
	mz_len 1
	mz_rest
	mz_len 2
	mz_end

Fx36_Ch4:
	mz_len 3
	mz_drum 13
	mz_len 1
	mz_rest
	mz_len 1
	mz_drum 14
	mz_len 1
	mz_rest
	mz_rest
	mz_len 2
	mz_end

Fx37_Ch1:
	mz_env $C1
	mz_duty12
	mz_length 3
	mz_arpon 12
	mz_note B3
	mz_note AS3
	mz_note A3
	mz_note GS3
	mz_env $71
	mz_note G3
	mz_note FS3
	mz_rest
	mz_len 2
	mz_end

Fx13_Ch1:
	mz_env $E1
	mz_len 4
	mz_duty25
	mz_note C3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_env $A2
	mz_note C3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_rest
	mz_len 2
	mz_end

Fx20_Ch1:
	mz_env $81
	mz_duty12
	mz_len 2
	mz_note G2
	mz_note FS2
	mz_note F2
	mz_note E2
	mz_note DS2
	mz_note D2
	mz_note CS2
	mz_note C2
	mz_note B1
	mz_note AS1
	mz_note A1
	mz_note GS1
	mz_note G1
	mz_rest
	mz_len 2
	mz_end

Fx15_Ch2:
	mz_env $C2
	mz_duty50
	mz_note CS5
	mz_len 5
	mz_note D5
	mz_note DS5
	mz_note E5
	mz_note F5
	mz_rest
	mz_len 2
	mz_end

Fx15_Ch1:
	mz_env $82
	mz_duty50
	mz_note C5
	mz_len 5
	mz_note CS5
	mz_note D5
	mz_note DS5
	mz_note E5
	mz_rest
	mz_len 2
	mz_end

Fx21_Ch4:
	mz_len 6
	mz_drum 1
	mz_rest
	mz_len 2
	mz_end

Fx23_Ch4:
	mz_len 3
	mz_drum 13
	mz_env $93
	mz_length 2
	mz_note D3
	mz_note B4
	mz_note AS4
	mz_note A4
	mz_note GS4
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note DS4
	mz_note D4
	mz_env $74
	mz_length 16
	mz_note C2
	mz_rest
	mz_len 2
	mz_end

Fx17_Ch1:
	mz_env $C1
	mz_duty50
	mz_note G2
	mz_len 1
	mz_note FS2
	mz_note E2
	mz_note D2
	mz_note C2
	mz_note AS1
	mz_note GS1
	mz_rest
	mz_len 2
	mz_end

Fx17_Ch2:
	mz_env $C1
	mz_duty50
	mz_note GS2
	mz_len 1
	mz_note G2
	mz_note F2
	mz_note DS2
	mz_note CS2
	mz_note B1
	mz_note A1
	mz_rest
	mz_len 2
	mz_end

Fx20_Ch4:
	mz_len 12
	mz_drum 8
	mz_len 4
	mz_rest
	mz_len 2
	mz_end

Fx27_Ch1:
	mz_env $C2
	mz_duty50
	mz_note CS3
	mz_len 2
	mz_rest
	mz_len 2
	mz_end

Fx38_Ch1:
	mz_env $55
	mz_duty50
	mz_len 1
	mz_note GS2
	mz_note A2
	mz_note AS2
	mz_note B2
	mz_note C3
	mz_note CS3
	mz_env $67
	mz_note D3
	mz_note DS3
	mz_rest
	mz_len 2
	mz_end

Fx39_Ch4:
	mz_len 8
	mz_drum 6
	mz_len 1
	mz_rest
	mz_len 2
	mz_end

Fx41_Ch1:
	mz_env $A2
	mz_duty12
	mz_len 1
	mz_note C3
	mz_note B2
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_note G2
	mz_env $82
	mz_note C3
	mz_note B2
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_note G2
	mz_env $56
	mz_note C3
	mz_note B2
	mz_note AS2
	mz_note A2
	mz_note GS2
	mz_note G2
	mz_rest
	mz_len 2
	mz_end

Fx42_Ch1:
	mz_env $95
	mz_duty12
	mz_len 1
	mz_note B1
	mz_note C2
	mz_note CS2
	mz_note D2
	mz_note DS2
	mz_note E2
	mz_env $67
	mz_note F2
	mz_note FS2
	mz_rest
	mz_len 2
	mz_end

Fx43_Ch1:
	mz_env $93
	mz_duty50
	mz_length 2
	mz_arpon 9
	mz_note B3
	mz_note AS3
	mz_note A3
	mz_note GS3
	mz_env $54
	mz_note G3
	mz_note FS3
	mz_rest
	mz_len 2
	mz_end

Fx44_Ch1:
	mz_env $91
	mz_duty $9A
	mz_note E2
	mz_len 1
	mz_note DS2
	mz_note CS2
	mz_note B1
	mz_note A1
	mz_rest
	mz_len 2
	mz_end

Fx45_Ch4:
	mz_len 3
	mz_drum 1
	mz_len 1
	mz_rest
	mz_rest
	mz_len 2
	mz_end

TblMzArp:
	dw Arp00	; 0
	dw Arp01	; 1
	dw Arp02	; 2
	dw Arp03	; 3
	dw Arp04	; 4
	dw Arp05	; 5

Arp00:
	db 0, 4, 7
	arp_end

Arp01:
	db 0, 3, 7
	arp_end

Arp02:
	db 12, 16, 19
	arp_end

Arp03:
	db 12, 15, 19
	arp_end

Arp04:
	db 0, 0, 4, 4, 7, 7
	arp_end

Arp05:
	db 0, 0, 3, 3, 7, 7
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
	venv_step $20,5
	venv_step $40,4
	venv_step $60,8
	venv_step $00,3
	venv_hold $00

VolEnv01:
	venv_step $80,2
	venv_step $70,2
	venv_step $60,1
	venv_step $40,1
	venv_end

VolEnv02:
	venv_step $60,1
	venv_step $30,2
	venv_step $20,2
	venv_step $10,1
	venv_end

VolEnv03:
	venv_step $90,3
	venv_step $80,4
	venv_step $60,4
	venv_step $30,4
	venv_end

VolEnv04:
	venv_step $80,2
	venv_step $70,2
	venv_step $60,3
	venv_step $50,3
	venv_step $40,3
	venv_step $30,3
	venv_step $20,3
	venv_step $10,100
	venv_step $00,1
	venv_end

VolEnv05:
	venv_step $90,2
	venv_step $80,2
	venv_step $60,4
	venv_step $50,4
	venv_step $40,8
	venv_step $30,8
	venv_step $20,8
	venv_step $10,24
	venv_step $00,1
	venv_end

VolEnv06:
	venv_step $20,3
	venv_step $40,4
	venv_step $60,24
	venv_step $00,3
	venv_hold $00
	venv_end	; never reached (after a hold)

VolEnv07:
	venv_step $20,2
	venv_step $40,4
	venv_step $60,8
	venv_step $00,3
	venv_hold $00
	venv_end	; never reached (after a hold)

VolEnv08:
	venv_step $70,1
	venv_step $60,1
	venv_step $50,1
	venv_step $40,2
	venv_step $20,8
	venv_step $10,8
	venv_step $00,1
	venv_end

VolEnv09:
	venv_step $20,5
	venv_step $40,4
	venv_step $60,8
	venv_step $00,3
	venv_hold $00
	venv_end	; never reached (after a hold)

VolEnv10:
	venv_step $80,2
	venv_step $40,1
	venv_step $40,2
	venv_step $30,2
	venv_step $20,1
	venv_step $10,1
	venv_step $00,8
	venv_step $40,2
	venv_step $30,2
	venv_step $20,2
	venv_step $10,1
	venv_step $00,1
	venv_end

VolEnv11:
	venv_step $20,6
	venv_step $40,6
	venv_step $60,4
	venv_step $00,1
	venv_end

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
	venv_step $A0,1
	venv_step $90,1
	venv_step $80,2
	venv_step $40,2
	venv_step $20,2
	venv_step $10,4
	venv_step $00,1
	venv_end

VolEnv14:
	venv_step $70,1
	venv_step $80,2
	venv_step $90,2
	venv_step $80,2
	venv_step $60,2
	venv_step $40,2
	venv_step $30,60
	venv_step $00,1
	venv_end

VolEnv15:
	venv_step $80,1
	venv_step $50,1
	venv_step $40,2
	venv_step $30,1
	venv_step $20,1
	venv_step $10,1
	venv_step $00,10
	venv_step $50,2
	venv_step $40,2
	venv_step $30,2
	venv_step $20,1
	venv_step $10,1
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
	venv_step $90,1
	venv_step $90,3
	venv_step $80,4
	venv_step $60,3
	venv_step $30,2
	venv_step $10,2
	venv_step $00,1
	venv_end

VolEnv18:
	venv_step $60,1
	venv_step $50,3
	venv_step $40,4
	venv_step $20,3
	venv_step $10,2
	venv_step $00,1
	venv_end

VolEnv19:
	venv_step $40,1
	venv_step $30,3
	venv_step $20,4
	venv_step $10,3
	venv_step $00,1
	venv_end

VolEnv20:
	venv_step $20,1
	venv_step $10,3
	venv_step $00,1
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
	venv_step $90,1
	venv_step $80,2
	venv_step $60,1
	venv_step $40,1
	venv_step $20,1
	venv_step $10,0
	venv_hold $64

VolEnv26:
	venv_step $50,1
	venv_step $40,2
	venv_step $30,1
	venv_step $20,3
	venv_step $10,0
	venv_hold $64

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

Tune00_Chain:
	chain_part Tune00_Part00
	chain_part Tune00_Part01
	chain_part Tune00_Part02
	chain_part Tune00_Part01
	chain_part Tune00_Part03
	chain_part Tune00_Part04
	chain_part Tune00_Part05
	chain_part Tune00_Part04
	chain_part Tune00_Part06
	chain_part Tune00_Part01
	chain_part Tune00_Part02
	chain_part Tune00_Part01
	chain_part Tune00_Part03
	chain_part Tune00_Part04
	chain_part Tune00_Part05
	chain_part Tune00_Part04
	chain_part Tune00_Part07
	chain_part Tune00_Part08
	chain_part Tune00_Part09
	chain_part Tune00_Part10
	chain_part Tune00_Part11
	chain_part Tune00_Part10
	chain_part Tune00_Part12
	chain_part Tune00_Part13
	chain_part Tune00_Part14
	chain_part Tune00_Part15
	chain_part Tune00_Part16
	chain_part Tune00_Part15
	chain_part Tune00_Part17
	chain_part Tune00_Part18
	chain_part Tune00_Part18
	chain_part Tune00_Part18
	chain_part Tune00_Part19
	chain_jump Tune00_Chain

Tune00_Part00:
	dw Tune00_Part00_Ch1, Tune00_Part00_Ch2, Tune00_Part00_Ch3, Tune00_Part00_Ch4

Tune00_Part01:
	dw Tune00_Part01_Ch1, Tune00_Part01_Ch2, Tune00_Part01_Ch3, Tune00_Part00_Ch4

Tune00_Part02:
	dw Tune00_Part02_Ch1, Tune00_Part02_Ch2, Tune00_Part01_Ch3, Tune00_Part00_Ch4

Tune00_Part03:
	dw Tune00_Part03_Ch1, Tune00_Part03_Ch2, Tune00_Part01_Ch3, Tune00_Part00_Ch4

Tune00_Part10:
	dw Tune00_Part10_Ch1, Tune00_Part10_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part11:
	dw Tune00_Part10_Ch1, Tune00_Part11_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part18:
	dw Tune00_Part18_Ch1, Tune00_Part18_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part04:
	dw Tune00_Part04_Ch1, Tune00_Part04_Ch2, Tune00_Part04_Ch3, Tune00_Part00_Ch4

Tune00_Part05:
	dw Tune00_Part05_Ch1, Tune00_Part05_Ch2, Tune00_Part04_Ch3, Tune00_Part00_Ch4

Tune00_Part13:
	dw Tune00_Part13_Ch1, Tune00_Part13_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part14:
	dw Tune00_Part13_Ch1, Tune00_Part14_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part15:
	dw Tune00_Part15_Ch1, Tune00_Part15_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part08:
	dw Tune00_Part08_Ch1, Tune00_Part08_Ch2, Tune00_Part08_Ch3, Tune00_Part00_Ch4

Tune00_Part17:
	dw Tune00_Part17_Ch1, Tune00_Part17_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part09:
	dw Tune00_Part09_Ch1, Tune00_Part09_Ch2, Tune00_Part09_Ch3, Tune00_Part00_Ch4

Tune00_Part12:
	dw Tune00_Part10_Ch1, Tune00_Part12_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part16:
	dw Tune00_Part16_Ch1, Tune00_Part16_Ch2, Tune00_Part10_Ch3, Tune00_Part00_Ch4

Tune00_Part07:
	dw Tune00_Part07_Ch1, Tune00_Part07_Ch2, Tune00_Part04_Ch3, Tune00_Part00_Ch4

Tune00_Part19:
	dw Tune00_Part19_Ch1, Tune00_Part19_Ch2, Tune00_Part19_Ch3, Tune00_Part00_Ch4

Tune00_Part06:
	dw Tune00_Part06_Ch1, Tune00_Part06_Ch2, Tune00_Part04_Ch3, Tune00_Part00_Ch4

Tune00_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 4
	mz_note C4
	mz_len 4
	mz_note G3
	mz_note E3
	mz_note D3
	mz_len 2
	mz_note E3
	mz_note G3
	mz_len 4
	mz_note C4
	mz_len 2
	mz_note G3
	mz_note C4
	mz_len 4
	mz_rest
	mz_long 1
	mz_len 4
	mz_end

Tune00_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 1
	mz_note E3
	mz_len 4
	mz_note F3
	mz_note E3
	mz_len 6
	mz_note D3
	mz_len 1
	mz_note E3
	mz_note G3
	mz_len 4
	mz_note A3
	mz_note G3
	mz_len 6
	mz_note E3
	mz_len 2
	mz_note F3
	mz_len 4
	mz_note G3
	mz_note F3
	mz_note A3
	mz_note G3
	mz_len 8
	mz_note G3
	mz_len 2
	mz_note F3
	mz_len 1
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note B2
	mz_note A2
	mz_end

Tune00_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_rest
	mz_len 32
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_len 8
	mz_note D2
	mz_note G2
	mz_note F2
	mz_end

Tune00_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune00_Part01_Ch1:
	mz_volenv 4
	mz_note C4
	mz_len 4
	mz_note G3
	mz_len 1
	mz_note G3
	mz_note G3
	mz_len 2
	mz_note C4
	mz_len 4
	mz_note E4
	mz_note C4
	mz_len 8
	mz_note F3
	mz_len 6
	mz_note E3
	mz_len 2
	mz_note F3
	mz_len 6
	mz_note E4
	mz_len 2
	mz_note C4
	mz_len 4
	mz_note E4
	mz_note D4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_rest
	mz_len 7
	mz_end

Tune00_Part01_Ch2:
	mz_volenv 1
	mz_note E4
	mz_len 6
	mz_note F4
	mz_len 2
	mz_note G4
	mz_len 4
	mz_note C5
	mz_note E5
	mz_len 8
	mz_note G4
	mz_note F4
	mz_len 6
	mz_note G4
	mz_len 2
	mz_note F4
	mz_len 4
	mz_note A3
	mz_note D4
	mz_len 12
	mz_note F4
	mz_len 4
	mz_end

Tune00_Part01_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note C2
	mz_len 4
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 1
	mz_note C4
	mz_volenv 6
	mz_arpoff
	mz_note C2
	mz_volenv 7
	mz_arpon 1
	mz_note C4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_end

Tune00_Part02_Ch1:
	mz_volenv 4
	mz_note C4
	mz_len 4
	mz_note G3
	mz_len 1
	mz_note G3
	mz_note G3
	mz_len 2
	mz_note C4
	mz_len 4
	mz_note E4
	mz_note G4
	mz_len 8
	mz_note D4
	mz_len 6
	mz_note C4
	mz_len 1
	mz_note B3
	mz_note C4
	mz_len 6
	mz_note D4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note F4
	mz_note G4
	mz_len 1
	mz_note F4
	mz_note E4
	mz_note D4
	mz_note F4
	mz_note E4
	mz_note D4
	mz_note B3
	mz_note C4
	mz_len 8
	mz_end

Tune00_Part02_Ch2:
	mz_volenv 1
	mz_note G4
	mz_len 3
	mz_note G4
	mz_len 1
	mz_note A4
	mz_note G4
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note F4
	mz_note G4
	mz_len 8
	mz_note A4
	mz_note G4
	mz_len 6
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_len 2
	mz_note E4
	mz_len 1
	mz_note D4
	mz_note C4
	mz_len 10
	mz_rest
	mz_len 6
	mz_end

Tune00_Part03_Ch1:
	mz_volenv 4
	mz_note E3
	mz_len 4
	mz_note C3
	mz_len 1
	mz_note C3
	mz_note C3
	mz_len 2
	mz_note A3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note FS3
	mz_note G3
	mz_len 4
	mz_note E3
	mz_len 2
	mz_note E3
	mz_note D4
	mz_len 4
	mz_note C4
	mz_len 2
	mz_note B3
	mz_note C4
	mz_note F3
	mz_note A3
	mz_note B3
	mz_note C4
	mz_note E4
	mz_note F4
	mz_note G4
	mz_note A4
	mz_len 1
	mz_note B4
	mz_note A4
	mz_note B4
	mz_note A4
	mz_note B4
	mz_note A4
	mz_note B4
	mz_note GS4
	mz_note B4
	mz_note GS4
	mz_note B4
	mz_note GS4
	mz_note B4
	mz_note GS4
	mz_note B4
	mz_end

Tune00_Part03_Ch2:
	mz_volenv 1
	mz_note G4
	mz_len 6
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note F4
	mz_note G4
	mz_note C5
	mz_note D5
	mz_note E5
	mz_note E5
	mz_len 2
	mz_note F5
	mz_note E5
	mz_note F5
	mz_note E5
	mz_len 4
	mz_note A4
	mz_note C5
	mz_len 8
	mz_note B4
	mz_end

Tune00_Part10_Ch1:
	mz_volenv 4
	mz_note E3
	mz_len 2
	mz_note F3
	mz_note A3
	mz_note C4
	mz_note F3
	mz_note A3
	mz_note C4
	mz_note E4
	mz_note A3
	mz_note C4
	mz_note E4
	mz_note F4
	mz_note C4
	mz_note E4
	mz_note F4
	mz_note A4
	mz_note B4
	mz_note G4
	mz_note E4
	mz_note C4
	mz_note G4
	mz_note E4
	mz_note C4
	mz_note B3
	mz_note E4
	mz_note C4
	mz_note B3
	mz_note G3
	mz_note C4
	mz_note B3
	mz_note G3
	mz_note E3
	mz_end

Tune00_Part10_Ch2:
	mz_volenv 1
	mz_note E4
	mz_len 6
	mz_note F4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note C5
	mz_note E5
	mz_len 8
	mz_note C5
	mz_note B4
	mz_len 6
	mz_note C5
	mz_len 2
	mz_note B4
	mz_len 4
	mz_note E4
	mz_note G4
	mz_len 8
	mz_note E4
	mz_end

Tune00_Part10_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_len 4
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note C2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note C2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_end

Tune00_Part11_Ch2:
	mz_volenv 1
	mz_note E4
	mz_len 6
	mz_note F4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note C5
	mz_note E5
	mz_len 8
	mz_note C5
	mz_note B4
	mz_len 6
	mz_note C5
	mz_len 2
	mz_note B4
	mz_len 4
	mz_note D5
	mz_note G4
	mz_len 12
	mz_note F4
	mz_len 4
	mz_end

Tune00_Part18_Ch1:
	mz_volenv 4
	mz_note C4
	mz_len 4
	mz_note C4
	mz_len 2
	mz_note A3
	mz_note C4
	mz_len 4
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note A3
	mz_note E3
	mz_note E3
	mz_len 2
	mz_note G3
	mz_note A3
	mz_len 4
	mz_note G3
	mz_note E3
	mz_len 8
	mz_note G3
	mz_end

Tune00_Part18_Ch2:
	mz_volenv 1
	mz_note A4
	mz_len 28
	mz_rest
	mz_len 4
	mz_note A4
	mz_note G4
	mz_len 8
	mz_note E4
	mz_len 12
	mz_note G4
	mz_len 8
	mz_end

Tune00_Part04_Ch1:
	mz_volenv 4
	mz_note G3
	mz_len 1
	mz_note G3
	mz_note E3
	mz_len 2
	mz_note G3
	mz_note A3
	mz_note B3
	mz_len 4
	mz_note C4
	mz_note B3
	mz_len 8
	mz_note B2
	mz_len 1
	mz_note C3
	mz_note D3
	mz_note C3
	mz_note D3
	mz_note E3
	mz_note F3
	mz_note GS3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_note B3
	mz_note C4
	mz_note B3
	mz_len 2
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note E4
	mz_len 1
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_end

Tune00_Part04_Ch2:
	mz_volenv 1
	mz_note D5
	mz_len 2
	mz_rest
	mz_note D5
	mz_len 6
	mz_note B4
	mz_len 2
	mz_note D5
	mz_note DS5
	mz_note E5
	mz_rest
	mz_len 1
	mz_note D5
	mz_note E5
	mz_len 4
	mz_note D5
	mz_len 2
	mz_note E5
	mz_len 1
	mz_note D5
	mz_note B4
	mz_len 4
	mz_note C5
	mz_len 8
	mz_note A4
	mz_len 2
	mz_note B4
	mz_note C5
	mz_note B4
	mz_note A4
	mz_len 4
	mz_note G4
	mz_note A4
	mz_len 8
	mz_end

Tune00_Part04_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_len 4
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 0
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note GS2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_volenv 7
	mz_arpon 0
	mz_note A4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 0
	mz_note A4
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_volenv 7
	mz_arpon 0
	mz_note A4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_end

Tune00_Part05_Ch1:
	mz_volenv 4
	mz_note D3
	mz_len 1
	mz_note D3
	mz_note B2
	mz_len 2
	mz_note C3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note E3
	mz_note G3
	mz_note GS3
	mz_note E3
	mz_note A3
	mz_note B3
	mz_note C4
	mz_len 1
	mz_note C4
	mz_note B3
	mz_len 2
	mz_note C4
	mz_note D4
	mz_note E4
	mz_len 4
	mz_note F4
	mz_len 1
	mz_note F4
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_note E4
	mz_len 1
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note E4
	mz_end

Tune00_Part05_Ch2:
	mz_volenv 1
	mz_note D5
	mz_len 2
	mz_rest
	mz_note C5
	mz_len 1
	mz_note D5
	mz_len 5
	mz_note B4
	mz_len 2
	mz_note D5
	mz_note DS5
	mz_note E5
	mz_len 4
	mz_note D5
	mz_len 1
	mz_note E5
	mz_len 3
	mz_note D5
	mz_len 4
	mz_note B4
	mz_note C5
	mz_len 16
	mz_note E4
	mz_len 2
	mz_note GS4
	mz_note A4
	mz_note GS4
	mz_note A4
	mz_len 8
	mz_end

Tune00_Part13_Ch1:
	mz_volenv 4
	mz_note E4
	mz_len 2
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note E4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note E4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note E4
	mz_note C4
	mz_note A3
	mz_note F3
	mz_note E3
	mz_note G3
	mz_note B3
	mz_note C4
	mz_note E3
	mz_note G3
	mz_note B3
	mz_note C4
	mz_note E3
	mz_note G3
	mz_note B3
	mz_note C4
	mz_note E3
	mz_note G3
	mz_note B3
	mz_note C4
	mz_end

Tune00_Part13_Ch2:
	mz_volenv 1
	mz_note A4
	mz_len 28
	mz_rest
	mz_len 4
	mz_note B4
	mz_len 6
	mz_note C5
	mz_len 2
	mz_note B4
	mz_len 4
	mz_note E4
	mz_note G4
	mz_len 8
	mz_note F4
	mz_len 6
	mz_note G4
	mz_len 2
	mz_end

Tune00_Part14_Ch2:
	mz_volenv 1
	mz_note A4
	mz_len 32
	mz_note B4
	mz_len 6
	mz_note C5
	mz_len 2
	mz_note B4
	mz_len 4
	mz_note D5
	mz_note G4
	mz_len 8
	mz_note E4
	mz_len 4
	mz_note F4
	mz_len 2
	mz_note E4
	mz_end

Tune00_Part15_Ch1:
	mz_volenv 4
	mz_note F3
	mz_len 4
	mz_note C4
	mz_note C4
	mz_note A3
	mz_note C4
	mz_note C4
	mz_len 2
	mz_note C4
	mz_len 1
	mz_note D4
	mz_note C4
	mz_len 4
	mz_note A3
	mz_note E3
	mz_note E3
	mz_len 2
	mz_note G3
	mz_note A3
	mz_len 4
	mz_note G3
	mz_note E3
	mz_len 8
	mz_note G3
	mz_end

Tune00_Part15_Ch2:
	mz_volenv 1
	mz_note C4
	mz_len 32
	mz_note FS3
	mz_len 6
	mz_note G3
	mz_len 2
	mz_note A3
	mz_len 4
	mz_note G3
	mz_note E3
	mz_len 8
	mz_note G3
	mz_end

Tune00_Part08_Ch1:
	mz_volenv 4
	mz_note E4
	mz_len 2
	mz_note D4
	mz_note C4
	mz_note B3
	mz_note D4
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note GS3
	mz_note B3
	mz_note A3
	mz_note F3
	mz_note E3
	mz_note A3
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note B2
	mz_note C3
	mz_note D3
	mz_note DS3
	mz_note E3
	mz_end

Tune00_Part08_Ch2:
	mz_volenv 1
	mz_note E4
	mz_len 12
	mz_note FS4
	mz_len 2
	mz_note GS4
	mz_note GS4
	mz_len 12
	mz_note A4
	mz_len 2
	mz_note B4
	mz_note D5
	mz_len 12
	mz_note C5
	mz_len 2
	mz_note D5
	mz_note C5
	mz_note D5
	mz_note C5
	mz_note B4
	mz_note A4
	mz_len 6
	mz_rest
	mz_len 2
	mz_end

Tune00_Part08_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_len 4
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note A1
	mz_volenv 7
	mz_arpon 0
	mz_note A4
	mz_volenv 6
	mz_arpoff
	mz_note C2
	mz_volenv 7
	mz_arpon 0
	mz_note A4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 0
	mz_note A4
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_volenv 7
	mz_arpon 1
	mz_note C4
	mz_end

Tune00_Part17_Ch1:
	mz_volenv 4
	mz_note F3
	mz_len 4
	mz_note C4
	mz_note C4
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note B3
	mz_note FS3
	mz_note FS3
	mz_len 2
	mz_note G3
	mz_note B3
	mz_len 4
	mz_note A3
	mz_note FS3
	mz_len 6
	mz_note E3
	mz_len 1
	mz_note FS3
	mz_note G3
	mz_len 8
	mz_end

Tune00_Part17_Ch2:
	mz_volenv 1
	mz_note C4
	mz_len 4
	mz_note C5
	mz_note C5
	mz_note A4
	mz_note C5
	mz_note D5
	mz_note C5
	mz_note B4
	mz_note FS4
	mz_len 6
	mz_note G4
	mz_len 2
	mz_note B4
	mz_len 4
	mz_note A4
	mz_note FS4
	mz_len 8
	mz_note G4
	mz_end

Tune00_Part09_Ch1:
	mz_volenv 4
	mz_note D3
	mz_len 1
	mz_note D3
	mz_note B2
	mz_len 2
	mz_note C3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note E3
	mz_note G3
	mz_note GS3
	mz_note E3
	mz_note A3
	mz_note B3
	mz_note C4
	mz_len 1
	mz_note C4
	mz_note B3
	mz_len 2
	mz_note C4
	mz_note D4
	mz_note E4
	mz_len 4
	mz_note F4
	mz_len 1
	mz_note F4
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_note E4
	mz_len 1
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note A4
	mz_note E4
	mz_note A4
	mz_note E4
	mz_note A4
	mz_note E4
	mz_note A4
	mz_note E4
	mz_end

Tune00_Part09_Ch2:
	mz_volenv 1
	mz_note E4
	mz_len 12
	mz_note F4
	mz_len 2
	mz_note E4
	mz_note D4
	mz_len 8
	mz_note C4
	mz_note B3
	mz_note A3
	mz_note GS3
	mz_len 4
	mz_note D3
	mz_note E3
	mz_len 8
	mz_end

Tune00_Part09_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_len 4
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note B1
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_volenv 7
	mz_arpon 1
	mz_note E4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_len 8
	mz_note GS2
	mz_end

Tune00_Part12_Ch2:
	mz_volenv 1
	mz_note E4
	mz_len 6
	mz_note F4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note C5
	mz_note E5
	mz_len 8
	mz_note C5
	mz_note B4
	mz_len 2
	mz_note C5
	mz_note B4
	mz_note C5
	mz_note B4
	mz_len 4
	mz_note D5
	mz_note G4
	mz_len 8
	mz_note F4
	mz_len 6
	mz_note G4
	mz_len 2
	mz_end

Tune00_Part16_Ch1:
	mz_volenv 4
	mz_note F3
	mz_len 4
	mz_note C4
	mz_note C4
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note B3
	mz_note E3
	mz_len 6
	mz_note G3
	mz_len 2
	mz_note B3
	mz_len 4
	mz_note A3
	mz_note FS3
	mz_len 8
	mz_note G3
	mz_end

Tune00_Part16_Ch2:
	mz_volenv 1
	mz_note C4
	mz_len 32
	mz_note FS3
	mz_len 6
	mz_note G3
	mz_len 2
	mz_note B3
	mz_len 4
	mz_note A3
	mz_note FS3
	mz_len 8
	mz_note G3
	mz_end

Tune00_Part07_Ch1:
	mz_volenv 4
	mz_note D3
	mz_len 1
	mz_note D3
	mz_note B2
	mz_len 2
	mz_note C3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note E3
	mz_note G3
	mz_note GS3
	mz_note E3
	mz_note A3
	mz_note B3
	mz_note C4
	mz_len 1
	mz_note C4
	mz_note B3
	mz_len 2
	mz_note C4
	mz_note D4
	mz_note E4
	mz_len 4
	mz_note F4
	mz_len 1
	mz_note F4
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_note B3
	mz_len 1
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note B3
	mz_note C4
	mz_note E3
	mz_note A3
	mz_note E3
	mz_note A3
	mz_note E3
	mz_note A3
	mz_note E3
	mz_note A3
	mz_end

Tune00_Part07_Ch2:
	mz_volenv 1
	mz_note D5
	mz_len 2
	mz_rest
	mz_note C5
	mz_len 1
	mz_note D5
	mz_len 5
	mz_note B4
	mz_len 2
	mz_note D5
	mz_note DS5
	mz_note E5
	mz_len 4
	mz_note DS4
	mz_len 1
	mz_note E4
	mz_len 3
	mz_note G4
	mz_len 4
	mz_note GS4
	mz_note A4
	mz_len 14
	mz_rest
	mz_len 2
	mz_note A4
	mz_note B4
	mz_note C5
	mz_note B4
	mz_note A4
	mz_len 8
	mz_end

Tune00_Part19_Ch1:
	mz_volenv 4
	mz_note C4
	mz_len 4
	mz_note C4
	mz_len 2
	mz_note A3
	mz_note C4
	mz_len 4
	mz_note A3
	mz_note C4
	mz_note D4
	mz_note D4
	mz_len 8
	mz_note D5
	mz_len 2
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
	mz_end

Tune00_Part19_Ch2:
	mz_volenv 1
	mz_note A4
	mz_len 32
	mz_note D5
	mz_len 2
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
	mz_end

Tune00_Part19_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_len 4
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_volenv 7
	mz_arpon 1
	mz_note F4
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_volenv 7
	mz_arpon 1
	mz_note G4
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_volenv 7
	mz_arpon 1
	mz_note G4
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_volenv 7
	mz_arpon 1
	mz_note G4
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_volenv 7
	mz_arpon 1
	mz_note G4
	mz_end

Tune00_Part06_Ch1:
	mz_volenv 4
	mz_note D3
	mz_len 1
	mz_note D3
	mz_note B2
	mz_len 2
	mz_note C3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note E3
	mz_note G3
	mz_note GS3
	mz_note E3
	mz_note A3
	mz_note B3
	mz_note C4
	mz_len 1
	mz_note C4
	mz_note B3
	mz_len 2
	mz_note C4
	mz_note D4
	mz_note E4
	mz_len 4
	mz_note F4
	mz_len 1
	mz_note F4
	mz_note F4
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_note C4
	mz_len 1
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note B3
	mz_note D4
	mz_note B3
	mz_note D4
	mz_note B3
	mz_note D4
	mz_note B3
	mz_note D4
	mz_end

Tune00_Part06_Ch2:
	mz_volenv 1
	mz_note D5
	mz_len 2
	mz_rest
	mz_note C5
	mz_len 1
	mz_note D5
	mz_len 5
	mz_note B4
	mz_len 2
	mz_note D5
	mz_note DS5
	mz_note E5
	mz_len 4
	mz_note DS4
	mz_len 1
	mz_note E4
	mz_len 3
	mz_note G4
	mz_len 4
	mz_note GS4
	mz_note A4
	mz_len 16
	mz_note A4
	mz_len 2
	mz_note B4
	mz_note C5
	mz_note B4
	mz_note G4
	mz_len 8
	mz_end

Tune01_Chain:
	chain_part Tune01_Part00
	chain_part Tune01_Part01
	chain_part Tune01_Part01
	chain_part Tune01_Part02
	chain_part Tune01_Part03
	chain_part Tune01_Part04
	chain_part Tune01_Part03
	chain_part Tune01_Part04
	chain_part Tune01_Part01
	chain_part Tune01_Part01
	chain_part Tune01_Part05
	chain_part Tune01_Part05
	chain_part Tune01_Part06
	chain_part Tune01_Part07
	chain_part Tune01_Part03
	chain_part Tune01_Part04
	chain_part Tune01_Part01
	chain_part Tune01_Part01
	chain_part Tune01_Part08
	chain_part Tune01_Part09
	chain_part Tune01_Part09
	chain_part Tune01_Part10
	chain_part Tune01_Part11
	chain_part Tune01_Part11
	chain_part Tune01_Part12
	chain_part Tune01_Part12
	chain_part Tune01_Part13
	chain_part Tune01_Part13
	chain_part Tune01_Part02
	chain_part Tune01_Part03
	chain_part Tune01_Part04
	chain_part Tune01_Part14
	chain_part Tune01_Part15
	chain_part Tune01_Part16
	chain_part Tune01_Part15
	chain_part Tune01_Part16
	chain_part Tune01_Part17
	chain_part Tune01_Part18
	chain_jump Tune01_Chain

Tune01_Part03:
	dw Tune01_Part03_Ch1, Tune01_Part03_Ch2, Tune01_Part03_Ch3, Tune01_Part01_Ch4

Tune01_Part04:
	dw Tune01_Part04_Ch1, Tune01_Part04_Ch2, Tune01_Part04_Ch3, Tune01_Part01_Ch4

Tune01_Part05:
	dw Tune01_Part05_Ch1, Tune01_Part05_Ch2, Tune01_Part05_Ch3, Tune01_Part01_Ch4

Tune01_Part06:
	dw Tune01_Part06_Ch1, Tune01_Part06_Ch2, Tune01_Part06_Ch3, Tune01_Part01_Ch4

Tune01_Part07:
	dw Tune01_Part07_Ch1, Tune01_Part07_Ch2, Tune01_Part07_Ch3, Tune01_Part01_Ch4

Tune01_Part15:
	dw Tune01_Part15_Ch1, Tune01_Part15_Ch2, Tune01_Part15_Ch3, Tune01_Part01_Ch4

Tune01_Part16:
	dw Tune01_Part16_Ch1, Tune01_Part16_Ch2, Tune01_Part16_Ch3, Tune01_Part01_Ch4

Tune01_Part00:
	dw Tune01_Part00_Ch1, Tune01_Part00_Ch2, Tune01_Part00_Ch3, Tune01_Part00_Ch4

Tune01_Part01:
	dw Tune01_Part01_Ch1, Tune01_Part01_Ch2, Tune01_Part01_Ch3, Tune01_Part01_Ch4

Tune01_Part02:
	dw Tune01_Part02_Ch1, Tune01_Part02_Ch2, Tune01_Part02_Ch3, Tune01_Part01_Ch4

Tune01_Part14:
	dw Tune01_Part14_Ch1, Tune01_Part14_Ch2, Tune01_Part14_Ch3, Tune01_Part01_Ch4

Tune01_Part09:
	dw Tune01_Part03_Ch1, Tune01_Part09_Ch2, Tune01_Part03_Ch3, Tune01_Part01_Ch4

Tune01_Part11:
	dw Tune01_Part03_Ch1, Tune01_Part11_Ch2, Tune01_Part03_Ch3, Tune01_Part01_Ch4

Tune01_Part08:
	dw Tune01_Part08_Ch1, Tune01_Part08_Ch2, Tune01_Part08_Ch3, Tune01_Part01_Ch4

Tune01_Part10:
	dw Tune01_Part10_Ch1, Tune01_Part10_Ch2, Tune01_Part02_Ch3, Tune01_Part01_Ch4

Tune01_Part12:
	dw Tune01_Part12_Ch1, Tune01_Part12_Ch2, Tune01_Part03_Ch3, Tune01_Part01_Ch4

Tune01_Part13:
	dw Tune01_Part13_Ch1, Tune01_Part13_Ch2, Tune01_Part13_Ch3, Tune01_Part01_Ch4

Tune01_Part18:
	dw Tune01_Part18_Ch1, Tune01_Part18_Ch2, Tune01_Part18_Ch3, Tune01_Part01_Ch4

Tune01_Part17:
	dw Tune01_Part17_Ch1, Tune01_Part17_Ch2, Tune01_Part17_Ch3, Tune01_Part01_Ch4

Tune01_Part03_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note B1
	mz_len 3
	mz_note B1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 1
	mz_end

Tune01_Part03_Ch2:
	mz_volenv 1
	mz_note F2
	mz_len 3
	mz_note FS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note F3
	mz_note GS2
	mz_len 1
	mz_note FS2
	mz_len 3
	mz_note GS2
	mz_len 1
	mz_note FS2
	mz_note GS1
	mz_len 2
	mz_note DS2
	mz_len 9
	mz_note F2
	mz_len 3
	mz_note FS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 16
	mz_end

Tune01_Part03_Ch3:
	mz_volenv 6
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note AS2
	mz_len 1
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_end

Tune01_Part01_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune01_Part04_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note B1
	mz_len 3
	mz_note B1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 1
	mz_end

Tune01_Part04_Ch2:
	mz_volenv 1
	mz_note F2
	mz_len 3
	mz_note FS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note F3
	mz_note DS3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note FS3
	mz_note F3
	mz_len 2
	mz_note DS3
	mz_len 9
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_note C3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS2
	mz_note C3
	mz_len 1
	mz_note CS3
	mz_len 16
	mz_end

Tune01_Part04_Ch3:
	mz_volenv 6
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 4
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_end

Tune01_Part05_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note F2
	mz_len 3
	mz_note F2
	mz_len 1
	mz_end

Tune01_Part05_Ch2:
	mz_volenv 8
	mz_note GS3
	mz_len 4
	mz_note FS3
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note C4
	mz_len 5
	mz_note AS3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note C4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_note G3
	mz_len 3
	mz_note GS3
	mz_len 8
	mz_note FS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note FS3
	mz_len 1
	mz_note GS3
	mz_len 4
	mz_note AS3
	mz_len 3
	mz_note GS3
	mz_len 9
	mz_end

Tune01_Part05_Ch3:
	mz_volenv 6
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note F3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_end

Tune01_Part06_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note A1
	mz_len 3
	mz_note AS1
	mz_len 5
	mz_note AS1
	mz_len 3
	mz_note AS1
	mz_len 5
	mz_note AS1
	mz_len 3
	mz_note AS1
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 1
	mz_end

Tune01_Part06_Ch2:
	mz_volenv 8
	mz_note GS3
	mz_len 4
	mz_note FS3
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note C4
	mz_len 5
	mz_note AS3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note C4
	mz_len 3
	mz_note A3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note AS3
	mz_len 8
	mz_note FS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note GS3
	mz_len 4
	mz_note AS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note A2
	mz_len 3
	mz_note A2
	mz_len 2
	mz_end

Tune01_Part06_Ch3:
	mz_volenv 6
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note A3
	mz_len 3
	mz_note A3
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note AS2
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note AS3
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note FS3
	mz_len 1
	mz_end

Tune01_Part07_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 3
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note F2
	mz_len 3
	mz_note F2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 1
	mz_end

Tune01_Part07_Ch2:
	mz_volenv 8
	mz_note GS3
	mz_len 4
	mz_note FS3
	mz_len 3
	mz_note E3
	mz_len 1
	mz_note A3
	mz_len 3
	mz_note E3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note GS3
	mz_len 5
	mz_note AS3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note C4
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note AS3
	mz_len 8
	mz_note FS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 4
	mz_note F4
	mz_len 3
	mz_note DS4
	mz_len 9
	mz_end

Tune01_Part07_Ch3:
	mz_volenv 6
	mz_note A3
	mz_len 3
	mz_note A3
	mz_len 4
	mz_note FS3
	mz_len 1
	mz_note A3
	mz_len 3
	mz_note A3
	mz_len 4
	mz_note FS3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note AS3
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_end

Tune01_Part15_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note AS1
	mz_len 3
	mz_note AS1
	mz_len 1
	mz_end

Tune01_Part15_Ch2:
	mz_volenv 1
	mz_note G2
	mz_len 3
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note G3
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_note AS1
	mz_len 2
	mz_note F2
	mz_len 9
	mz_note G2
	mz_len 3
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note GS3
	mz_note G3
	mz_len 1
	mz_note F3
	mz_len 16
	mz_end

Tune01_Part15_Ch3:
	mz_volenv 6
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note C3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note CS3
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note AS2
	mz_len 4
	mz_note F3
	mz_len 1
	mz_end

Tune01_Part16_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note F2
	mz_len 3
	mz_note F2
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note AS1
	mz_len 3
	mz_note AS1
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 1
	mz_end

Tune01_Part16_Ch2:
	mz_volenv 1
	mz_note G2
	mz_len 3
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note G3
	mz_note F3
	mz_len 1
	mz_note GS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note G3
	mz_len 2
	mz_note F3
	mz_len 9
	mz_note G3
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note D3
	mz_len 3
	mz_note F3
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note C3
	mz_len 3
	mz_note D3
	mz_len 1
	mz_note DS3
	mz_len 16
	mz_end

Tune01_Part16_Ch3:
	mz_volenv 6
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note F3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note C3
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note AS2
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note AS2
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_end

Tune01_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_tempo 4
	mz_rest
	mz_len 13
	mz_volenv 0
	mz_note C4
	mz_len 1
	mz_note CS4
	mz_note C4
	mz_note CS4
	mz_note C4
	mz_note CS4
	mz_note C4
	mz_note CS4
	mz_note C4
	mz_note CS4
	mz_note C4
	mz_note DS4
	mz_note F4
	mz_note DS4
	mz_note F4
	mz_note DS4
	mz_note F4
	mz_note DS4
	mz_note F4
	mz_note DS4
	mz_note F4
	mz_note DS4
	mz_note F4
	mz_volenv 5
	mz_note F4
	mz_len 6
	mz_note DS4
	mz_end

Tune01_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 0
	mz_note GS3
	mz_len 1
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note FS3
	mz_note GS3
	mz_note FS3
	mz_note GS3
	mz_note FS3
	mz_note GS3
	mz_note FS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_end

Tune01_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_note GS3
	mz_len 10
	mz_note DS3
	mz_len 2
	mz_note GS2
	mz_len 10
	mz_note DS3
	mz_len 2
	mz_note GS3
	mz_len 6
	mz_note DS3
	mz_note C3
	mz_note GS2
	mz_end

Tune01_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_len 16
	mz_end

Tune01_Part01_Ch1:
	mz_tempo 6
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 5
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 5
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 5
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 5
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 5
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 1
	mz_end

Tune01_Part01_Ch2:
	mz_volenv 5
	mz_note CS4
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note C4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note DS4
	mz_len 7
	mz_note F3
	mz_len 1
	mz_note FS3
	mz_note A3
	mz_len 4
	mz_note B3
	mz_len 3
	mz_note A3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note FS4
	mz_len 1
	mz_note F4
	mz_len 3
	mz_note DS4
	mz_len 5
	mz_volenv 8
	mz_note GS4
	mz_len 2
	mz_note FS4
	mz_len 1
	mz_note D4
	mz_note F4
	mz_note DS4
	mz_len 2
	mz_note D4
	mz_len 1
	mz_note DS4
	mz_len 4
	mz_end

Tune01_Part01_Ch3:
	mz_volenv 6
	mz_note CS3
	mz_len 7
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note AS2
	mz_len 1
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_end

Tune01_Part02_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note B1
	mz_len 3
	mz_note B1
	mz_len 5
	mz_note A1
	mz_len 3
	mz_note A1
	mz_len 1
	mz_end

Tune01_Part02_Ch2:
	mz_rest
	mz_len 4
	mz_volenv 0
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 13
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 13
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 13
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 9
	mz_end

Tune01_Part02_Ch3:
	mz_volenv 6
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_end

Tune01_Part14_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note F1
	mz_len 3
	mz_note F1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note AS1
	mz_len 3
	mz_note AS1
	mz_len 1
	mz_end

Tune01_Part14_Ch2:
	mz_rest
	mz_len 4
	mz_volenv 0
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 13
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 13
	mz_note F4
	mz_len 3
	mz_note F4
	mz_len 13
	mz_note F3
	mz_len 3
	mz_note F3
	mz_len 4
	mz_volenv 1
	mz_note F2
	mz_len 5
	mz_end

Tune01_Part14_Ch3:
	mz_volenv 6
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note F3
	mz_len 3
	mz_note F3
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note AS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_end

Tune01_Part09_Ch2:
	mz_volenv 0
	mz_note GS3
	mz_len 4
	mz_note F3
	mz_len 3
	mz_note B2
	mz_len 1
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_note FS3
	mz_note AS3
	mz_note A3
	mz_note FS3
	mz_note GS3
	mz_note FS3
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note CS3
	mz_len 4
	mz_note F3
	mz_note FS3
	mz_note B3
	mz_len 3
	mz_note CS4
	mz_len 1
	mz_note DS4
	mz_len 8
	mz_end

Tune01_Part11_Ch2:
	mz_volenv 1
	mz_note CS2
	mz_len 1
	mz_note AS1
	mz_note GS1
	mz_len 2
	mz_note CS2
	mz_len 1
	mz_note DS2
	mz_note CS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note DS2
	mz_note FS2
	mz_note F2
	mz_note CS2
	mz_note A1
	mz_note GS1
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note FS2
	mz_note GS2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note FS2
	mz_note B2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note CS3
	mz_note DS3
	mz_len 8
	mz_end

Tune01_Part08_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note B1
	mz_len 3
	mz_note B1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 1
	mz_end

Tune01_Part08_Ch2:
	mz_rest
	mz_len 4
	mz_volenv 0
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 13
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 9
	mz_note GS3
	mz_len 4
	mz_note F3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_note FS3
	mz_note A3
	mz_note GS3
	mz_len 8
	mz_end

Tune01_Part08_Ch3:
	mz_volenv 6
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_end

Tune01_Part10_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note A1
	mz_len 3
	mz_note A1
	mz_len 5
	mz_note B1
	mz_len 3
	mz_note B1
	mz_len 1
	mz_end

Tune01_Part10_Ch2:
	mz_volenv 1
	mz_note CS2
	mz_len 4
	mz_note AS1
	mz_len 3
	mz_note GS1
	mz_len 1
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_note CS2
	mz_len 18
	mz_note GS2
	mz_len 4
	mz_note DS2
	mz_len 3
	mz_note CS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_note GS2
	mz_len 2
	mz_note A1
	mz_len 8
	mz_note B1
	mz_end

Tune01_Part12_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note FS2
	mz_len 3
	mz_note FS2
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note B1
	mz_len 3
	mz_note B1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 1
	mz_end

Tune01_Part12_Ch2:
	mz_volenv 1
	mz_note F2
	mz_len 1
	mz_note DS2
	mz_note CS2
	mz_len 2
	mz_note AS1
	mz_len 1
	mz_note CS2
	mz_note DS2
	mz_len 2
	mz_note F2
	mz_len 4
	mz_note DS2
	mz_note E2
	mz_note DS2
	mz_note CS2
	mz_note A2
	mz_note GS2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note DS2
	mz_note CS2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note FS2
	mz_note B2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note CS3
	mz_note DS3
	mz_len 8
	mz_end

Tune01_Part13_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note CS2
	mz_len 3
	mz_note CS2
	mz_len 1
	mz_end

Tune01_Part13_Ch2:
	mz_volenv 1
	mz_note CS2
	mz_len 1
	mz_note AS1
	mz_note GS1
	mz_len 2
	mz_note CS2
	mz_len 1
	mz_note DS2
	mz_note CS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note DS2
	mz_note FS2
	mz_note F2
	mz_note CS2
	mz_note A1
	mz_note GS1
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note FS2
	mz_note GS2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note CS2
	mz_note A2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note DS2
	mz_note GS2
	mz_len 8
	mz_end

Tune01_Part13_Ch3:
	mz_volenv 6
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note CS4
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note FS3
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 4
	mz_note DS4
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_len 3
	mz_note CS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note CS4
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_end

Tune01_Part18_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 1
	mz_end

Tune01_Part18_Ch2:
	mz_volenv 1
	mz_note AS1
	mz_len 3
	mz_note C2
	mz_len 1
	mz_note DS2
	mz_len 3
	mz_note F2
	mz_len 4
	mz_note G2
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_note AS1
	mz_len 2
	mz_note F2
	mz_len 9
	mz_note G2
	mz_len 3
	mz_note DS2
	mz_len 1
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_len 3
	mz_note AS2
	mz_len 5
	mz_volenv 5
	mz_note FS3
	mz_len 8
	mz_note GS3
	mz_end

Tune01_Part18_Ch3:
	mz_volenv 6
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note FS3
	mz_len 1
	mz_note GS3
	mz_len 3
	mz_note GS3
	mz_len 4
	mz_note GS3
	mz_len 1
	mz_end

Tune01_Part17_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 3
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 5
	mz_volenv 4
	mz_arpon 2
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note DS2
	mz_len 3
	mz_note DS2
	mz_len 5
	mz_note FS1
	mz_len 3
	mz_note FS1
	mz_len 5
	mz_note GS1
	mz_len 3
	mz_note GS1
	mz_len 1
	mz_end

Tune01_Part17_Ch2:
	mz_volenv 1
	mz_note DS2
	mz_len 3
	mz_note AS1
	mz_len 1
	mz_note DS2
	mz_len 3
	mz_note AS1
	mz_len 1
	mz_note DS2
	mz_len 8
	mz_note GS2
	mz_len 4
	mz_note AS2
	mz_len 3
	mz_note CS3
	mz_len 1
	mz_note B2
	mz_len 32
	mz_rest
	mz_len 8
	mz_end

Tune01_Part17_Ch3:
	mz_volenv 6
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_len 3
	mz_note DS4
	mz_len 4
	mz_note AS3
	mz_len 1
	mz_end

Tune02_Chain:
	chain_part Tune02_Part00
	chain_part Tune02_Part01
	chain_part Tune02_Part02
	chain_part Tune02_Part03
	chain_part Tune02_Part04
	chain_part Tune02_Part05
	chain_part Tune02_Part06
	chain_part Tune02_Part07
	chain_part Tune02_Part02
	chain_part Tune02_Part06
	chain_part Tune02_Part07
	chain_part Tune02_Part08
	chain_part Tune02_Part08
	chain_part Tune02_Part09
	chain_part Tune02_Part10
	chain_part Tune02_Part02
	chain_part Tune02_Part03
	chain_part Tune02_Part05
	chain_part Tune02_Part06
	chain_part Tune02_Part07
	chain_part Tune02_Part08
	chain_part Tune02_Part09
	chain_part Tune02_Part10
	chain_jump Tune02_Chain

Tune02_Part03:
	dw Tune02_Part02_Ch1, Tune02_Part03_Ch2, Tune02_Part02_Ch3, Tune02_Part00_Ch4

Tune02_Part04:
	dw Tune02_Part02_Ch1, Tune02_Part03_Ch2, Tune02_Part02_Ch3, Tune02_Part00_Ch4

Tune02_Part06:
	dw Tune02_Part06_Ch1, Tune02_Part06_Ch2, Tune02_Part06_Ch3, Tune02_Part00_Ch4

Tune02_Part05:
	dw Tune02_Part05_Ch1, Tune02_Part05_Ch2, Tune02_Part05_Ch3, Tune02_Part00_Ch4

Tune02_Part07:
	dw Tune02_Part07_Ch1, Tune02_Part07_Ch2, Tune02_Part07_Ch3, Tune02_Part00_Ch4

Tune02_Part08:
	dw Tune02_Part08_Ch1, Tune02_Part08_Ch2, Tune02_Part08_Ch3, Tune02_Part00_Ch4

Tune02_Part09:
	dw Tune02_Part09_Ch1, Tune02_Part09_Ch2, Tune02_Part09_Ch3, Tune02_Part00_Ch4

Tune02_Part10:
	dw Tune02_Part10_Ch1, Tune02_Part10_Ch2, Tune02_Part10_Ch3, Tune02_Part00_Ch4

Tune02_Part02:
	dw Tune02_Part02_Ch1, Tune02_Part02_Ch2, Tune02_Part02_Ch3, Tune02_Part00_Ch4

Tune02_Part01:
	dw Tune02_Part01_Ch1, Tune02_Part01_Ch2, Tune02_Part01_Ch3, Tune02_Part00_Ch4

Tune02_Part00:
	dw Tune02_Part00_Ch1, Tune02_Part00_Ch2, Tune02_Part00_Ch3, Tune02_Part00_Ch4

Tune02_Part02_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_arpon 0
	mz_note DS3
	mz_note DS3
	mz_len 8
	mz_note DS3
	mz_note GS2
	mz_note AS2
	mz_len 6
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 6
	mz_volenv 4
	mz_arpon 1
	mz_note F2
	mz_len 2
	mz_note F2
	mz_len 6
	mz_volenv 3
	mz_arpon 0
	mz_note CS3
	mz_len 2
	mz_note CS3
	mz_len 8
	mz_note AS2
	mz_len 4
	mz_end

Tune02_Part03_Ch2:
	mz_volenv 1
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_note G3
	mz_len 2
	mz_note DS3
	mz_note C3
	mz_note DS3
	mz_note AS2
	mz_len 3
	mz_note G2
	mz_len 1
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 2
	mz_note DS3
	mz_note F3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_note AS3
	mz_len 2
	mz_rest
	mz_note DS3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_note G3
	mz_len 2
	mz_note DS3
	mz_note C3
	mz_len 1
	mz_note AS2
	mz_note GS2
	mz_note DS2
	mz_note GS2
	mz_note AS2
	mz_note C3
	mz_note DS3
	mz_note F3
	mz_len 2
	mz_note DS3
	mz_note CS3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_len 4
	mz_rest
	mz_end

Tune02_Part02_Ch3:
	mz_volenv 6
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note DS3
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note C3
	mz_note AS2
	mz_len 4
	mz_note F2
	mz_len 2
	mz_note D2
	mz_note DS2
	mz_len 6
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note F2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note DS2
	mz_note CS2
	mz_len 6
	mz_note GS2
	mz_len 2
	mz_note AS2
	mz_len 8
	mz_end

Tune02_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune02_Part06_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_arpon 0
	mz_note GS2
	mz_note GS2
	mz_len 8
	mz_note GS2
	mz_note DS3
	mz_note DS3
	mz_len 6
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 8
	mz_note GS2
	mz_len 6
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 8
	mz_note DS3
	mz_len 4
	mz_end

Tune02_Part06_Ch2:
	mz_volenv 1
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 2
	mz_note D3
	mz_note DS3
	mz_note GS3
	mz_len 4
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_note G2
	mz_note DS2
	mz_note C2
	mz_note DS2
	mz_note GS2
	mz_len 2
	mz_note AS2
	mz_note F2
	mz_len 4
	mz_rest
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 2
	mz_note D3
	mz_note DS3
	mz_len 1
	mz_note GS3
	mz_note AS3
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_len 2
	mz_note AS2
	mz_note GS2
	mz_len 1
	mz_note G2
	mz_note GS2
	mz_note AS2
	mz_note DS3
	mz_len 4
	mz_rest
	mz_end

Tune02_Part06_Ch3:
	mz_volenv 6
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note C3
	mz_note GS2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note D2
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note G2
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note C2
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 8
	mz_end

Tune02_Part05_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_arpon 0
	mz_note DS3
	mz_note DS3
	mz_len 8
	mz_note DS3
	mz_note GS2
	mz_note AS2
	mz_len 6
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 6
	mz_volenv 4
	mz_arpon 1
	mz_note C3
	mz_len 2
	mz_note C3
	mz_len 6
	mz_volenv 3
	mz_arpon 0
	mz_note AS2
	mz_len 2
	mz_note AS2
	mz_len 8
	mz_note AS2
	mz_len 4
	mz_end

Tune02_Part05_Ch2:
	mz_volenv 1
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_note G3
	mz_len 2
	mz_note DS3
	mz_note GS3
	mz_note AS3
	mz_note F3
	mz_len 1
	mz_note G3
	mz_len 3
	mz_note GS3
	mz_len 2
	mz_note GS3
	mz_len 1
	mz_note G3
	mz_note F3
	mz_len 2
	mz_note DS3
	mz_note G3
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_note F3
	mz_len 4
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_note G3
	mz_len 2
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_note GS3
	mz_len 3
	mz_note DS4
	mz_len 1
	mz_note D4
	mz_len 6
	mz_rest
	mz_len 10
	mz_end

Tune02_Part05_Ch3:
	mz_volenv 6
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note DS3
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note C3
	mz_note AS2
	mz_len 4
	mz_note F2
	mz_len 2
	mz_note D2
	mz_note DS2
	mz_len 6
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 4
	mz_note C3
	mz_len 2
	mz_note GS2
	mz_note AS2
	mz_len 6
	mz_note AS2
	mz_len 1
	mz_note AS3
	mz_note AS2
	mz_len 6
	mz_note AS2
	mz_len 1
	mz_note G2
	mz_end

Tune02_Part07_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_arpon 0
	mz_note GS2
	mz_note GS2
	mz_len 8
	mz_note GS2
	mz_note DS3
	mz_volenv 4
	mz_arpon 1
	mz_note C3
	mz_note F2
	mz_note F2
	mz_volenv 3
	mz_arpon 0
	mz_note AS2
	mz_note AS2
	mz_len 4
	mz_end

Tune02_Part07_Ch2:
	mz_volenv 1
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 2
	mz_note D3
	mz_note DS3
	mz_note GS3
	mz_len 4
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_note G2
	mz_note DS2
	mz_note C2
	mz_note DS2
	mz_note GS2
	mz_len 2
	mz_note AS2
	mz_note DS3
	mz_len 4
	mz_rest
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 2
	mz_note D3
	mz_note DS3
	mz_note F3
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_len 2
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note F2
	mz_len 4
	mz_rest
	mz_end

Tune02_Part07_Ch3:
	mz_volenv 6
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note DS3
	mz_len 1
	mz_note C3
	mz_note GS2
	mz_len 6
	mz_note F2
	mz_len 1
	mz_note D2
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note C3
	mz_len 6
	mz_note C2
	mz_len 1
	mz_note G2
	mz_note F2
	mz_len 2
	mz_note F2
	mz_len 4
	mz_note C3
	mz_len 1
	mz_note DS3
	mz_note F2
	mz_len 2
	mz_note F2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note F2
	mz_note AS2
	mz_len 2
	mz_note AS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note F2
	mz_note AS2
	mz_len 8
	mz_end

Tune02_Part08_Ch1:
	mz_volenv 3
	mz_arpon 0
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 3
	mz_note AS2
	mz_len 8
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 2
	mz_note AS2
	mz_len 6
	mz_note DS3
	mz_len 3
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 3
	mz_note AS2
	mz_len 8
	mz_note GS2
	mz_len 3
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 3
	mz_note AS2
	mz_len 8
	mz_end

Tune02_Part08_Ch2:
	mz_volenv 8
	mz_note AS3
	mz_len 3
	mz_note G3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note G3
	mz_len 1
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note C4
	mz_note AS3
	mz_len 4
	mz_note GS3
	mz_len 2
	mz_note AS3
	mz_note C4
	mz_len 3
	mz_note D4
	mz_len 1
	mz_note DS4
	mz_len 4
	mz_note F4
	mz_note AS3
	mz_len 3
	mz_note G3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note G3
	mz_len 1
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note C4
	mz_note AS3
	mz_len 4
	mz_note DS4
	mz_len 1
	mz_note D4
	mz_note C4
	mz_note GS3
	mz_note C4
	mz_len 2
	mz_note D4
	mz_note DS4
	mz_len 4
	mz_note F4
	mz_end

Tune02_Part08_Ch3:
	mz_volenv 6
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note DS3
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note C3
	mz_note AS2
	mz_len 4
	mz_note F2
	mz_len 2
	mz_note D2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note DS3
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 4
	mz_note GS2
	mz_len 1
	mz_note C3
	mz_note AS2
	mz_len 4
	mz_note F2
	mz_len 2
	mz_note D2
	mz_end

Tune02_Part09_Ch1:
	mz_volenv 3
	mz_arpon 0
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 2
	mz_note FS3
	mz_len 3
	mz_note CS3
	mz_len 8
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note CS3
	mz_len 6
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 2
	mz_note FS3
	mz_len 3
	mz_note CS3
	mz_len 8
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 3
	mz_note CS3
	mz_len 8
	mz_end

Tune02_Part09_Ch2:
	mz_volenv 8
	mz_note CS4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_note CS4
	mz_note B3
	mz_note DS4
	mz_note CS4
	mz_len 4
	mz_note B3
	mz_len 2
	mz_note CS4
	mz_note DS4
	mz_len 3
	mz_note F4
	mz_len 1
	mz_note FS4
	mz_len 4
	mz_note GS4
	mz_note CS4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_note DS4
	mz_note CS4
	mz_note B3
	mz_note DS4
	mz_note CS4
	mz_len 4
	mz_note FS4
	mz_len 1
	mz_note F4
	mz_note DS4
	mz_note B3
	mz_note DS4
	mz_len 2
	mz_note F4
	mz_note FS4
	mz_len 4
	mz_note GS4
	mz_end

Tune02_Part09_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 2
	mz_note FS2
	mz_len 4
	mz_note FS2
	mz_len 1
	mz_note CS3
	mz_note FS2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note FS3
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note DS3
	mz_note CS3
	mz_len 4
	mz_note GS2
	mz_len 2
	mz_note F2
	mz_note FS2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note CS3
	mz_note FS2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note FS3
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note DS3
	mz_note CS3
	mz_len 4
	mz_note GS2
	mz_len 2
	mz_note F2
	mz_end

Tune02_Part10_Ch1:
	mz_volenv 3
	mz_arpon 0
	mz_note FS3
	mz_len 3
	mz_note FS3
	mz_len 2
	mz_note FS3
	mz_len 3
	mz_note CS3
	mz_len 8
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note CS3
	mz_len 6
	mz_note G3
	mz_len 3
	mz_note G3
	mz_len 2
	mz_note G3
	mz_len 3
	mz_note FS3
	mz_len 8
	mz_note G3
	mz_len 3
	mz_note G3
	mz_len 2
	mz_note G3
	mz_len 3
	mz_note FS3
	mz_len 8
	mz_end

Tune02_Part10_Ch2:
	mz_volenv 8
	mz_note CS4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note FS3
	mz_len 1
	mz_note GS3
	mz_note AS3
	mz_note B3
	mz_note AS3
	mz_note FS3
	mz_len 4
	mz_note DS3
	mz_len 2
	mz_note F3
	mz_note FS3
	mz_len 3
	mz_note B3
	mz_len 1
	mz_note CS4
	mz_len 4
	mz_note DS4
	mz_note D4
	mz_len 3
	mz_note A3
	mz_len 1
	mz_note D4
	mz_len 3
	mz_note B3
	mz_len 1
	mz_note CS4
	mz_note D4
	mz_note E4
	mz_note F4
	mz_note FS4
	mz_len 3
	mz_note GS4
	mz_len 1
	mz_note A4
	mz_note G4
	mz_note D4
	mz_note B3
	mz_note A3
	mz_note G3
	mz_note D3
	mz_note B2
	mz_note CS3
	mz_note B2
	mz_note AS2
	mz_note GS2
	mz_note FS2
	mz_len 4
	mz_end

Tune02_Part10_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 2
	mz_note FS2
	mz_len 4
	mz_note FS2
	mz_len 1
	mz_note CS3
	mz_note FS2
	mz_len 6
	mz_note FS2
	mz_len 1
	mz_note FS3
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 4
	mz_note B2
	mz_len 1
	mz_note DS3
	mz_note CS3
	mz_len 4
	mz_note GS2
	mz_len 2
	mz_note F2
	mz_note G2
	mz_len 6
	mz_note G2
	mz_len 1
	mz_note D3
	mz_note FS2
	mz_len 6
	mz_note CS2
	mz_len 1
	mz_note E2
	mz_note G2
	mz_len 2
	mz_note G2
	mz_len 4
	mz_note G2
	mz_len 1
	mz_note CS2
	mz_note FS2
	mz_len 8
	mz_end

Tune02_Part02_Ch2:
	mz_volenv 4
	mz_note AS2
	mz_len 1
	mz_note DS3
	mz_note G3
	mz_len 2
	mz_note G3
	mz_note F3
	mz_len 1
	mz_note G3
	mz_note AS3
	mz_len 2
	mz_note AS2
	mz_len 4
	mz_note C3
	mz_len 1
	mz_note AS2
	mz_note GS2
	mz_len 2
	mz_note GS3
	mz_note GS3
	mz_note GS2
	mz_len 1
	mz_note C3
	mz_note AS2
	mz_len 8
	mz_note AS2
	mz_len 1
	mz_note DS3
	mz_note G3
	mz_len 2
	mz_note G3
	mz_note DS3
	mz_len 1
	mz_note F3
	mz_note GS3
	mz_len 6
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_note CS3
	mz_len 6
	mz_note F3
	mz_len 1
	mz_note GS3
	mz_note AS3
	mz_len 8
	mz_end

Tune02_Part01_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_arpon 0
	mz_note DS3
	mz_note DS3
	mz_len 8
	mz_note DS3
	mz_note GS2
	mz_note AS2
	mz_len 6
	mz_note DS3
	mz_len 2
	mz_note DS3
	mz_len 8
	mz_note DS3
	mz_note GS2
	mz_note AS2
	mz_len 4
	mz_end

Tune02_Part01_Ch2:
	mz_volenv 1
	mz_tempo 6
	mz_note DS3
	mz_len 1
	mz_rest
	mz_len 32
	mz_rest
	mz_len 31
	mz_end

Tune02_Part01_Ch3:
	mz_volenv 6
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note AS2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note DS3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note AS2
	mz_len 2
	mz_note DS2
	mz_len 4
	mz_note F2
	mz_len 2
	mz_note D2
	mz_note DS2
	mz_len 6
	mz_note DS2
	mz_len 1
	mz_note DS3
	mz_note DS2
	mz_len 6
	mz_note AS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_len 4
	mz_note AS2
	mz_len 2
	mz_note DS2
	mz_len 8
	mz_end

Tune02_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_rest
	mz_len 16
	mz_volenv 1
	mz_note G3
	mz_len 2
	mz_rest
	mz_note G3
	mz_note GS3
	mz_note AS3
	mz_len 4
	mz_note G3
	mz_note AS3
	mz_len 2
	mz_rest
	mz_note AS3
	mz_note C4
	mz_note CS4
	mz_len 4
	mz_note AS3
	mz_note CS4
	mz_len 2
	mz_rest
	mz_note CS4
	mz_note DS4
	mz_note F4
	mz_len 4
	mz_note CS4
	mz_len 2
	mz_rest
	mz_end

Tune02_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 1
	mz_note DS3
	mz_len 2
	mz_rest
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_len 4
	mz_note DS3
	mz_note DS3
	mz_len 2
	mz_rest
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_len 4
	mz_note DS3
	mz_note DS3
	mz_len 2
	mz_rest
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_len 4
	mz_note DS3
	mz_note DS3
	mz_len 2
	mz_rest
	mz_note DS3
	mz_note F3
	mz_note G3
	mz_len 4
	mz_note DS3
	mz_len 2
	mz_rest
	mz_end

Tune02_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_tempo 3
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune03_Chain:
	chain_part Tune03_Part00
	chain_part Tune03_Part00
	chain_part Tune03_Part01
	chain_part Tune03_Part02
	chain_part Tune03_Part03
	chain_part Tune03_Part02
	chain_part Tune03_Part03
	chain_part Tune03_Part04
	chain_part Tune03_Part05
	chain_part Tune03_Part04
	chain_part Tune03_Part05
	chain_part Tune03_Part06
	chain_part Tune03_Part07
	chain_part Tune03_Part06
	chain_part Tune03_Part07
	chain_part Tune03_Part08
	chain_part Tune03_Part09
	chain_part Tune03_Part04
	chain_part Tune03_Part05
	chain_part Tune03_Part10
	chain_jump Tune03_Chain

Tune03_Part00:
	dw Tune03_Part00_Ch1, Tune03_Part00_Ch2, Tune03_Part00_Ch3, Tune03_Part00_Ch4

Tune03_Part01:
	dw Tune03_Part01_Ch1, Tune03_Part01_Ch2, Tune03_Part01_Ch3, Tune03_Part00_Ch4

Tune03_Part02:
	dw Tune03_Part02_Ch1, Tune03_Part02_Ch2, Tune03_Part02_Ch3, Tune03_Part00_Ch4

Tune03_Part03:
	dw Tune03_Part03_Ch1, Tune03_Part03_Ch2, Tune03_Part03_Ch3, Tune03_Part00_Ch4

Tune03_Part04:
	dw Tune03_Part04_Ch1, Tune03_Part04_Ch2, Tune03_Part04_Ch3, Tune03_Part00_Ch4

Tune03_Part05:
	dw Tune03_Part05_Ch1, Tune03_Part05_Ch2, Tune03_Part05_Ch3, Tune03_Part00_Ch4

Tune03_Part06:
	dw Tune03_Part06_Ch1, Tune03_Part06_Ch2, Tune03_Part06_Ch3, Tune03_Part00_Ch4

Tune03_Part07:
	dw Tune03_Part07_Ch1, Tune03_Part07_Ch2, Tune03_Part07_Ch3, Tune03_Part00_Ch4

Tune03_Part10:
	dw Tune03_Part10_Ch1, Tune03_Part10_Ch2, Tune03_Part10_Ch3, Tune03_Part00_Ch4

Tune03_Part08:
	dw Tune03_Part08_Ch1, Tune03_Part08_Ch2, Tune03_Part08_Ch3, Tune03_Part00_Ch4

Tune03_Part09:
	dw Tune03_Part09_Ch1, Tune03_Part08_Ch2, Tune03_Part09_Ch3, Tune03_Part00_Ch4

Tune03_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 8
	mz_note FS4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_note CS4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note A3
	mz_note FS3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note A2
	mz_note A4
	mz_note G4
	mz_note F4
	mz_note E4
	mz_note F4
	mz_note G4
	mz_note F4
	mz_note D4
	mz_note A3
	mz_note G3
	mz_note F3
	mz_note E3
	mz_note F3
	mz_note G3
	mz_note F3
	mz_note D3
	mz_note F4
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note C4
	mz_note F3
	mz_note E3
	mz_note D3
	mz_note C3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note AS2
	mz_note A3
	mz_note G3
	mz_note FS3
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_note E3
	mz_note D3
	mz_note A2
	mz_note G2
	mz_note FS2
	mz_note D2
	mz_note E2
	mz_note FS2
	mz_note E2
	mz_note D2
	mz_end

Tune03_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 1
	mz_note D4
	mz_len 4
	mz_note E4
	mz_len 2
	mz_note FS4
	mz_note D4
	mz_len 4
	mz_note FS4
	mz_note G4
	mz_note F4
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_len 6
	mz_note AS3
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_note D4
	mz_note CS4
	mz_len 2
	mz_note D4
	mz_note E4
	mz_len 4
	mz_note FS4
	mz_end

Tune03_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_len 2
	mz_note D3
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D3
	mz_note D3
	mz_len 4
	mz_note D3
	mz_len 2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_note G3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note G3
	mz_note G3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note A3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_note A3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_note D3
	mz_len 4
	mz_note D3
	mz_len 2
	mz_note D3
	mz_note D3
	mz_len 4
	mz_note D3
	mz_len 2
	mz_end

Tune03_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune03_Part01_Ch1:
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_len 2
	mz_note G3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note G3
	mz_note G3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note A3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_note A3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note AS3
	mz_note AS3
	mz_len 4
	mz_note AS3
	mz_len 2
	mz_note AS3
	mz_note AS3
	mz_len 4
	mz_note AS3
	mz_len 2
	mz_note G3
	mz_note G3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note A3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_end

Tune03_Part01_Ch2:
	mz_volenv 1
	mz_note G4
	mz_len 4
	mz_note A4
	mz_len 2
	mz_note AS4
	mz_note G4
	mz_len 4
	mz_note AS4
	mz_note AS4
	mz_note A4
	mz_note A4
	mz_note E4
	mz_note F4
	mz_len 6
	mz_note G4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note F4
	mz_note D4
	mz_note B3
	mz_len 2
	mz_note D4
	mz_note E4
	mz_len 4
	mz_note FS4
	mz_end

Tune03_Part01_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_len 2
	mz_note G2
	mz_len 4
	mz_note D2
	mz_len 2
	mz_note G2
	mz_note G2
	mz_len 6
	mz_note A2
	mz_len 2
	mz_note A2
	mz_len 4
	mz_note E2
	mz_len 2
	mz_note A2
	mz_note A2
	mz_len 6
	mz_note AS2
	mz_len 2
	mz_note AS2
	mz_len 4
	mz_note F2
	mz_len 2
	mz_note AS2
	mz_note AS2
	mz_len 6
	mz_note E2
	mz_len 2
	mz_note E2
	mz_len 4
	mz_note E2
	mz_len 2
	mz_note A2
	mz_note A2
	mz_len 6
	mz_end

Tune03_Part02_Ch1:
	mz_volenv 8
	mz_arpoff
	mz_note D3
	mz_len 1
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_note A3
	mz_note G3
	mz_note D3
	mz_note CS3
	mz_note AS3
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note E4
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_note DS3
	mz_note D3
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_note A3
	mz_note G3
	mz_note D3
	mz_note CS3
	mz_note AS3
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note CS4
	mz_note D4
	mz_note CS4
	mz_note D4
	mz_end

Tune03_Part02_Ch2:
	mz_volenv 1
	mz_note D4
	mz_len 4
	mz_note E4
	mz_len 2
	mz_note FS4
	mz_note D4
	mz_len 4
	mz_note FS4
	mz_note FS4
	mz_len 1
	mz_note G4
	mz_len 3
	mz_note FS4
	mz_len 4
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_len 6
	mz_note AS3
	mz_len 2
	mz_note E4
	mz_len 4
	mz_note D4
	mz_note D4
	mz_note CS4
	mz_len 2
	mz_note D4
	mz_note DS4
	mz_len 4
	mz_note E4
	mz_end

Tune03_Part02_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note AS2
	mz_note E2
	mz_note E2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note CS3
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note AS2
	mz_note AS2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_len 4
	mz_end

Tune03_Part03_Ch1:
	mz_volenv 8
	mz_note D3
	mz_len 1
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_note A3
	mz_note G3
	mz_note D3
	mz_note CS3
	mz_note AS3
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note E4
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_note D3
	mz_note DS3
	mz_note A2
	mz_note AS2
	mz_note DS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note CS4
	mz_note AS3
	mz_note A3
	mz_note G3
	mz_note A3
	mz_note G3
	mz_note F3
	mz_note D3
	mz_note AS3
	mz_note A2
	mz_note AS2
	mz_note D3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note A3
	mz_note AS3
	mz_note CS4
	mz_note D4
	mz_note CS4
	mz_note D4
	mz_end

Tune03_Part03_Ch2:
	mz_volenv 1
	mz_note FS4
	mz_len 4
	mz_note E4
	mz_len 2
	mz_note AS3
	mz_note A3
	mz_len 4
	mz_note D4
	mz_note E4
	mz_note FS4
	mz_len 6
	mz_note G4
	mz_len 2
	mz_note G4
	mz_len 4
	mz_note DS4
	mz_note AS3
	mz_len 2
	mz_note G3
	mz_note A3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note F3
	mz_note DS3
	mz_len 4
	mz_note G3
	mz_note A3
	mz_len 8
	mz_end

Tune03_Part03_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note G2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_note DS2
	mz_note DS2
	mz_volenv 6
	mz_arpon 0
	mz_note DS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note DS2
	mz_note DS2
	mz_volenv 6
	mz_arpon 0
	mz_note DS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_len 4
	mz_end

Tune03_Part04_Ch1:
	mz_arpoff
	mz_volenv 1
	mz_note D4
	mz_len 2
	mz_note A3
	mz_note E4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note E4
	mz_len 3
	mz_note FS4
	mz_len 1
	mz_note G4
	mz_len 4
	mz_note FS4
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_len 2
	mz_note FS3
	mz_note G3
	mz_note A3
	mz_note D4
	mz_len 4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note CS4
	mz_len 6
	mz_note E4
	mz_len 2
	mz_end

Tune03_Part04_Ch2:
	mz_volenv 1
	mz_note D4
	mz_len 2
	mz_note A3
	mz_note E4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note E4
	mz_note G4
	mz_note FS4
	mz_note D4
	mz_note AS3
	mz_note A3
	mz_len 2
	mz_note FS3
	mz_note G3
	mz_note A3
	mz_len 1
	mz_note A3
	mz_note D4
	mz_len 4
	mz_note E4
	mz_note F4
	mz_note E4
	mz_note CS4
	mz_len 6
	mz_note E4
	mz_len 2
	mz_end

Tune03_Part04_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note AS2
	mz_note E3
	mz_note E3
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note CS3
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note AS2
	mz_note AS2
	mz_volenv 6
	mz_arpon 0
	mz_note AS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_len 4
	mz_end

Tune03_Part05_Ch1:
	mz_volenv 1
	mz_note D4
	mz_len 2
	mz_note A3
	mz_note E4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note G4
	mz_note FS4
	mz_note A4
	mz_len 6
	mz_note AS4
	mz_len 2
	mz_note AS4
	mz_len 4
	mz_note DS4
	mz_note AS3
	mz_len 2
	mz_note G3
	mz_note A3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note F3
	mz_note DS3
	mz_len 4
	mz_note G3
	mz_note A3
	mz_len 6
	mz_rest
	mz_len 2
	mz_end

Tune03_Part05_Ch2:
	mz_volenv 1
	mz_note D4
	mz_len 2
	mz_note A3
	mz_note E4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_len 2
	mz_note A4
	mz_len 4
	mz_note G4
	mz_note FS4
	mz_note A4
	mz_len 6
	mz_note AS4
	mz_len 2
	mz_note AS4
	mz_len 4
	mz_note DS4
	mz_note AS3
	mz_len 2
	mz_note G3
	mz_note A3
	mz_len 4
	mz_note G3
	mz_len 2
	mz_note F3
	mz_note DS3
	mz_len 4
	mz_note G3
	mz_note A3
	mz_len 6
	mz_rest
	mz_len 2
	mz_end

Tune03_Part05_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note G2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note DS2
	mz_note DS2
	mz_volenv 6
	mz_arpon 0
	mz_note DS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note DS2
	mz_note DS2
	mz_volenv 6
	mz_arpon 0
	mz_note DS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_len 4
	mz_end

Tune03_Part06_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note D3
	mz_len 4
	mz_note D3
	mz_note D3
	mz_note D3
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_volenv 4
	mz_arpon 0
	mz_note D3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_len 2
	mz_end

Tune03_Part06_Ch2:
	mz_volenv 1
	mz_note D3
	mz_len 4
	mz_note E3
	mz_len 2
	mz_note FS3
	mz_note D3
	mz_len 4
	mz_note FS3
	mz_note FS3
	mz_len 1
	mz_note G3
	mz_len 3
	mz_note FS3
	mz_len 4
	mz_note D3
	mz_note AS2
	mz_note A2
	mz_len 6
	mz_note AS2
	mz_len 2
	mz_note E3
	mz_len 4
	mz_note D3
	mz_note D3
	mz_note CS3
	mz_len 2
	mz_note D3
	mz_note DS3
	mz_len 4
	mz_note E3
	mz_end

Tune03_Part06_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note AS2
	mz_note E3
	mz_note E3
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note CS3
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note AS2
	mz_note AS2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_len 4
	mz_end

Tune03_Part07_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note D3
	mz_len 4
	mz_note D3
	mz_note D3
	mz_note D3
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note G3
	mz_volenv 4
	mz_arpon 0
	mz_note DS3
	mz_note DS3
	mz_note A3
	mz_note A3
	mz_note DS3
	mz_note DS3
	mz_note A3
	mz_note A3
	mz_len 2
	mz_end

Tune03_Part07_Ch2:
	mz_volenv 1
	mz_note FS3
	mz_len 4
	mz_note E3
	mz_len 2
	mz_note AS2
	mz_note A2
	mz_len 4
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_len 6
	mz_note G3
	mz_len 2
	mz_note G3
	mz_len 4
	mz_note DS3
	mz_note AS2
	mz_len 2
	mz_note G2
	mz_note A2
	mz_len 4
	mz_note G2
	mz_len 2
	mz_note F2
	mz_note DS2
	mz_len 4
	mz_note G2
	mz_note A2
	mz_len 8
	mz_end

Tune03_Part07_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note G2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note DS2
	mz_note DS2
	mz_volenv 6
	mz_arpon 0
	mz_note DS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note DS2
	mz_note DS2
	mz_volenv 6
	mz_arpon 0
	mz_note DS3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_len 4
	mz_end

Tune03_Part10_Ch1:
	mz_volenv 4
	mz_arpon 0
	mz_note D3
	mz_len 6
	mz_note D3
	mz_len 2
	mz_note D3
	mz_note D3
	mz_len 4
	mz_note D3
	mz_len 2
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_len 6
	mz_note G3
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note A3
	mz_note A3
	mz_len 6
	mz_arpoff
	mz_volenv 4
	mz_note FS4
	mz_len 1
	mz_note E4
	mz_note D4
	mz_note CS4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note A3
	mz_note FS3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note A2
	mz_note FS4
	mz_note E4
	mz_note D4
	mz_note CS4
	mz_note D4
	mz_note E4
	mz_note D4
	mz_note A3
	mz_note FS3
	mz_note E3
	mz_note D3
	mz_note CS3
	mz_note D3
	mz_note E3
	mz_note D3
	mz_note A2
	mz_end

Tune03_Part10_Ch2:
	mz_volenv 1
	mz_note D3
	mz_len 4
	mz_note E3
	mz_len 2
	mz_note FS3
	mz_note D3
	mz_len 8
	mz_note AS2
	mz_note CS3
	mz_note D3
	mz_rest
	mz_len 24
	mz_end

Tune03_Part10_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note D2
	mz_len 2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note D2
	mz_note D2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_note AS2
	mz_note AS2
	mz_len 4
	mz_note G2
	mz_len 2
	mz_note A2
	mz_note A2
	mz_len 4
	mz_note FS2
	mz_len 2
	mz_note D2
	mz_len 32
	mz_end

Tune03_Part08_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_len 4
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_volenv 4
	mz_arpon 0
	mz_note D3
	mz_note D3
	mz_note D3
	mz_note D3
	mz_len 2
	mz_end

Tune03_Part08_Ch2:
	mz_volenv 1
	mz_note G3
	mz_len 4
	mz_note A3
	mz_len 2
	mz_note AS3
	mz_note G3
	mz_len 4
	mz_note AS3
	mz_note A3
	mz_len 1
	mz_note AS3
	mz_len 3
	mz_note A3
	mz_len 4
	mz_note A3
	mz_note E3
	mz_note F3
	mz_len 6
	mz_note G3
	mz_len 2
	mz_note A3
	mz_len 4
	mz_note F3
	mz_note D3
	mz_note CS3
	mz_len 2
	mz_note D3
	mz_note E3
	mz_len 4
	mz_note FS3
	mz_end

Tune03_Part08_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_len 2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note D3
	mz_note G2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 1
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note E3
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 1
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 1
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 1
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D2
	mz_note D2
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_volenv 6
	mz_arpoff
	mz_note A2
	mz_note D3
	mz_note D3
	mz_volenv 6
	mz_arpon 0
	mz_note D3
	mz_len 4
	mz_end

Tune03_Part09_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 1
	mz_note G3
	mz_len 4
	mz_note G3
	mz_note G3
	mz_note G3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_note A3
	mz_volenv 4
	mz_arpon 0
	mz_note AS3
	mz_note AS3
	mz_note AS3
	mz_note AS3
	mz_note G3
	mz_note G3
	mz_note A3
	mz_note A3
	mz_len 2
	mz_end

Tune03_Part09_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_len 2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note D3
	mz_note G2
	mz_note G2
	mz_volenv 6
	mz_arpon 1
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note G2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 1
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 1
	mz_note A3
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_note AS2
	mz_note AS2
	mz_volenv 6
	mz_arpon 0
	mz_note AS3
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_note AS2
	mz_note AS2
	mz_volenv 6
	mz_arpon 0
	mz_note AS3
	mz_volenv 6
	mz_arpoff
	mz_note F2
	mz_note E2
	mz_note E2
	mz_volenv 6
	mz_arpon 0
	mz_note G3
	mz_volenv 6
	mz_arpoff
	mz_note E2
	mz_note A2
	mz_note A2
	mz_volenv 6
	mz_arpon 0
	mz_note A3
	mz_len 4
	mz_end

Tune04_Chain:
	chain_part Tune04_Part00
	chain_part Tune04_Part01
	chain_part Tune04_Part02
	chain_part Tune04_Part02
	chain_part Tune04_Part03
	chain_part Tune04_Part04
	chain_part Tune04_Part02
	chain_part Tune04_Part02
	chain_part Tune04_Part03
	chain_part Tune04_Part04
	chain_part Tune04_Part01
	chain_part Tune04_Part05
	chain_part Tune04_Part05
	chain_part Tune04_Part06
	chain_part Tune04_Part07
	chain_part Tune04_Part05
	chain_part Tune04_Part05
	chain_part Tune04_Part06
	chain_part Tune04_Part07
	chain_part Tune04_Part01
	chain_part Tune04_Part02
	chain_part Tune04_Part02
	chain_part Tune04_Part03
	chain_part Tune04_Part04
	chain_part Tune04_Part01
	chain_part Tune04_Part08
	chain_part Tune04_Part08
	chain_part Tune04_Part09
	chain_part Tune04_Part10
	chain_part Tune04_Part08
	chain_part Tune04_Part08
	chain_part Tune04_Part09
	chain_part Tune04_Part10
	chain_jump Tune04_Chain

Tune04_Part02:
	dw Tune04_Part02_Ch1, Tune04_Part02_Ch2, Tune04_Part02_Ch3, Tune04_Part01_Ch4

Tune04_Part03:
	dw Tune04_Part03_Ch1, Tune04_Part03_Ch2, Tune04_Part03_Ch3, Tune04_Part01_Ch4

Tune04_Part04:
	dw Tune04_Part04_Ch1, Tune04_Part04_Ch2, Tune04_Part04_Ch3, Tune04_Part01_Ch4

Tune04_Part00:
	dw Tune04_Part00_Ch1, Tune04_Part00_Ch2, Tune04_Part00_Ch3, Tune04_Part00_Ch4

Tune04_Part05:
	dw Tune04_Part01_Ch1, Tune04_Part05_Ch2, Tune04_Part02_Ch3, Tune04_Part01_Ch4

Tune04_Part06:
	dw Tune04_Part06_Ch1, Tune04_Part06_Ch2, Tune04_Part06_Ch3, Tune04_Part01_Ch4

Tune04_Part07:
	dw Tune04_Part04_Ch1, Tune04_Part07_Ch2, Tune04_Part07_Ch3, Tune04_Part01_Ch4

Tune04_Part08:
	dw Tune04_Part08_Ch1, Tune04_Part08_Ch2, Tune04_Part02_Ch3, Tune04_Part01_Ch4

Tune04_Part09:
	dw Tune04_Part06_Ch1, Tune04_Part09_Ch2, Tune04_Part09_Ch3, Tune04_Part01_Ch4

Tune04_Part10:
	dw Tune04_Part06_Ch1, Tune04_Part10_Ch2, Tune04_Part07_Ch3, Tune04_Part01_Ch4

Tune04_Part01:
	dw Tune04_Part01_Ch1, Tune04_Part01_Ch2, Tune04_Part01_Ch3, Tune04_Part01_Ch4

Tune04_Part02_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note CS4
	mz_len 4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_len 6
	mz_end

Tune04_Part02_Ch2:
	mz_volenv 1
	mz_note GS3
	mz_len 4
	mz_rest
	mz_len 2
	mz_note CS4
	mz_len 1
	mz_note GS3
	mz_note DS4
	mz_len 4
	mz_rest
	mz_len 2
	mz_note FS4
	mz_note F4
	mz_len 4
	mz_note DS4
	mz_len 3
	mz_note CS4
	mz_len 1
	mz_note G3
	mz_len 4
	mz_note GS3
	mz_len 2
	mz_rest
	mz_note GS3
	mz_len 6
	mz_note CS4
	mz_len 2
	mz_note DS4
	mz_len 1
	mz_note CS4
	mz_note C4
	mz_note CS4
	mz_note GS4
	mz_len 3
	mz_note FS4
	mz_len 1
	mz_note GS4
	mz_len 7
	mz_rest
	mz_len 9
	mz_end

Tune04_Part02_Ch3:
	mz_volenv 6
	mz_note CS2
	mz_len 4
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_end

Tune04_Part01_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune04_Part03_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note FS4
	mz_len 4
	mz_note FS4
	mz_note GS4
	mz_note GS4
	mz_note CS4
	mz_note CS4
	mz_volenv 4
	mz_arpon 1
	mz_note CS4
	mz_volenv 4
	mz_arpon 0
	mz_note CS4
	mz_note FS4
	mz_note FS4
	mz_note GS4
	mz_note GS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_len 6
	mz_end

Tune04_Part03_Ch2:
	mz_volenv 1
	mz_note FS3
	mz_len 6
	mz_note GS3
	mz_len 2
	mz_note AS3
	mz_len 4
	mz_note C4
	mz_note GS3
	mz_len 1
	mz_note FS3
	mz_note F3
	mz_note FS3
	mz_note GS3
	mz_len 3
	mz_note CS4
	mz_len 1
	mz_note G3
	mz_len 4
	mz_note GS3
	mz_note FS3
	mz_len 6
	mz_note GS3
	mz_len 2
	mz_note AS3
	mz_len 1
	mz_note GS3
	mz_note FS3
	mz_note AS3
	mz_note C4
	mz_len 3
	mz_note GS3
	mz_len 1
	mz_note F3
	mz_len 8
	mz_rest
	mz_end

Tune04_Part03_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note CS2
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note F2
	mz_note FS2
	mz_note CS2
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note F2
	mz_end

Tune04_Part04_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note FS4
	mz_len 4
	mz_note FS4
	mz_note GS4
	mz_note GS4
	mz_note CS4
	mz_note CS4
	mz_volenv 4
	mz_arpon 1
	mz_note AS3
	mz_note AS3
	mz_volenv 4
	mz_arpon 0
	mz_note FS4
	mz_note FS4
	mz_note GS4
	mz_note GS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_len 6
	mz_end

Tune04_Part04_Ch2:
	mz_volenv 1
	mz_note FS3
	mz_len 6
	mz_note GS3
	mz_len 2
	mz_note AS3
	mz_len 4
	mz_note C4
	mz_note GS3
	mz_len 1
	mz_note FS3
	mz_note F3
	mz_note FS3
	mz_note GS3
	mz_len 3
	mz_note CS4
	mz_len 1
	mz_note DS4
	mz_len 4
	mz_note CS4
	mz_len 2
	mz_rest
	mz_note AS3
	mz_len 6
	mz_note C4
	mz_len 2
	mz_note CS4
	mz_len 1
	mz_note C4
	mz_note AS3
	mz_note C4
	mz_note DS4
	mz_len 3
	mz_note C4
	mz_len 1
	mz_note CS4
	mz_len 8
	mz_rest
	mz_end

Tune04_Part04_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note CS2
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note AS2
	mz_note F2
	mz_note FS2
	mz_note CS2
	mz_note GS2
	mz_note DS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note CS2
	mz_end

Tune04_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 1
	mz_tempo 5
	mz_note GS2
	mz_len 2
	mz_note GS2
	mz_len 1
	mz_note GS2
	mz_note GS2
	mz_len 2
	mz_rest
	mz_len 10
	mz_note DS2
	mz_len 1
	mz_note CS2
	mz_note C2
	mz_note CS2
	mz_note DS2
	mz_note CS2
	mz_note C2
	mz_note DS2
	mz_note FS2
	mz_note F2
	mz_note DS2
	mz_note FS2
	mz_note GS2
	mz_len 2
	mz_rest
	mz_end

Tune04_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 1
	mz_note GS3
	mz_len 2
	mz_note GS3
	mz_len 1
	mz_note GS3
	mz_note GS3
	mz_len 2
	mz_rest
	mz_len 10
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_note C3
	mz_note CS3
	mz_note DS3
	mz_note CS3
	mz_note C3
	mz_note DS3
	mz_note FS3
	mz_note F3
	mz_note DS3
	mz_note FS3
	mz_note GS3
	mz_len 2
	mz_rest
	mz_end

Tune04_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_note CS2
	mz_len 2
	mz_note CS2
	mz_len 1
	mz_note CS2
	mz_note CS2
	mz_len 2
	mz_note CS2
	mz_len 1
	mz_note CS2
	mz_note D2
	mz_len 4
	mz_note B1
	mz_note GS1
	mz_note FS1
	mz_note GS1
	mz_note GS1
	mz_end

Tune04_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_end

Tune04_Part01_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note CS4
	mz_len 4
	mz_note CS4
	mz_note CS4
	mz_note GS3
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note GS3
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_len 6
	mz_end

Tune04_Part05_Ch2:
	mz_volenv 1
	mz_note CS4
	mz_len 1
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note CS4
	mz_len 2
	mz_note FS4
	mz_note F4
	mz_len 4
	mz_note DS4
	mz_len 3
	mz_note C4
	mz_len 1
	mz_note CS4
	mz_len 3
	mz_note G3
	mz_len 1
	mz_note GS3
	mz_len 2
	mz_note AS3
	mz_note CS4
	mz_len 1
	mz_note C4
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_note FS3
	mz_note F3
	mz_note CS4
	mz_note AS3
	mz_note GS3
	mz_note AS3
	mz_note CS4
	mz_len 2
	mz_note FS4
	mz_note GS4
	mz_len 4
	mz_note CS4
	mz_len 3
	mz_note C4
	mz_len 1
	mz_note CS4
	mz_len 2
	mz_volenv 5
	mz_note GS3
	mz_len 1
	mz_note GS3
	mz_note C4
	mz_len 2
	mz_note DS4
	mz_note CS4
	mz_rest
	mz_len 6
	mz_end

Tune04_Part06_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note FS4
	mz_len 4
	mz_note FS4
	mz_note GS4
	mz_note GS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note FS4
	mz_note FS4
	mz_note GS4
	mz_note GS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_len 6
	mz_end

Tune04_Part06_Ch2:
	mz_volenv 1
	mz_note FS4
	mz_len 1
	mz_note DS4
	mz_note C4
	mz_note CS4
	mz_note GS4
	mz_len 2
	mz_note AS4
	mz_note F4
	mz_len 4
	mz_note FS4
	mz_len 3
	mz_note AS4
	mz_len 1
	mz_note GS4
	mz_len 3
	mz_note F4
	mz_len 1
	mz_note GS4
	mz_len 2
	mz_note CS5
	mz_note C5
	mz_len 1
	mz_note CS5
	mz_note AS4
	mz_note GS4
	mz_note AS4
	mz_note GS4
	mz_note E4
	mz_note F4
	mz_note CS4
	mz_note A3
	mz_note AS3
	mz_note CS4
	mz_note FS4
	mz_len 2
	mz_note GS4
	mz_note AS4
	mz_len 4
	mz_note GS4
	mz_len 3
	mz_note G4
	mz_len 1
	mz_note GS4
	mz_len 2
	mz_volenv 5
	mz_note GS3
	mz_len 1
	mz_note GS3
	mz_note C4
	mz_len 2
	mz_note DS4
	mz_note F4
	mz_len 4
	mz_rest
	mz_end

Tune04_Part06_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note CS3
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note F2
	mz_note FS2
	mz_note CS3
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note GS2
	mz_note F2
	mz_end

Tune04_Part07_Ch2:
	mz_volenv 1
	mz_note FS4
	mz_len 1
	mz_note DS4
	mz_note C4
	mz_note CS4
	mz_note GS4
	mz_len 2
	mz_note AS4
	mz_note F4
	mz_len 4
	mz_note FS4
	mz_len 3
	mz_note AS4
	mz_len 1
	mz_note GS4
	mz_len 3
	mz_note F4
	mz_len 1
	mz_note GS4
	mz_len 2
	mz_note CS5
	mz_note C5
	mz_len 1
	mz_note CS5
	mz_note AS4
	mz_note GS4
	mz_note AS4
	mz_note GS4
	mz_note E4
	mz_note F4
	mz_note CS4
	mz_note A3
	mz_note AS3
	mz_note CS4
	mz_note FS4
	mz_len 2
	mz_note GS4
	mz_note DS5
	mz_len 4
	mz_note CS5
	mz_len 3
	mz_note C5
	mz_len 1
	mz_note CS5
	mz_len 2
	mz_volenv 5
	mz_note F4
	mz_len 1
	mz_note F4
	mz_note F4
	mz_len 2
	mz_note DS4
	mz_note CS4
	mz_len 3
	mz_rest
	mz_len 1
	mz_note CS3
	mz_len 2
	mz_rest
	mz_end

Tune04_Part07_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note CS3
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note AS2
	mz_note F2
	mz_note FS2
	mz_note CS2
	mz_note GS2
	mz_note DS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note CS3
	mz_end

Tune04_Part08_Ch1:
	mz_rest
	mz_len 2
	mz_volenv 4
	mz_arpon 0
	mz_note CS4
	mz_len 4
	mz_note CS4
	mz_note CS4
	mz_note GS3
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_volenv 4
	mz_arpon 1
	mz_note GS3
	mz_volenv 4
	mz_arpon 0
	mz_note CS4
	mz_note CS4
	mz_note CS4
	mz_len 6
	mz_end

Tune04_Part08_Ch2:
	mz_volenv 8
	mz_note F3
	mz_len 4
	mz_rest
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_note CS3
	mz_note GS3
	mz_len 6
	mz_note AS3
	mz_len 2
	mz_note GS3
	mz_len 4
	mz_note FS3
	mz_len 3
	mz_note F3
	mz_len 1
	mz_note DS3
	mz_len 4
	mz_note CS3
	mz_note F3
	mz_len 6
	mz_note FS3
	mz_len 2
	mz_note GS3
	mz_len 1
	mz_note FS3
	mz_note F3
	mz_note FS3
	mz_note B3
	mz_len 3
	mz_note A3
	mz_len 1
	mz_note GS3
	mz_len 8
	mz_rest
	mz_end

Tune04_Part09_Ch2:
	mz_volenv 8
	mz_note CS3
	mz_len 2
	mz_note AS2
	mz_note GS2
	mz_len 3
	mz_note FS2
	mz_len 1
	mz_note AS2
	mz_len 4
	mz_note GS2
	mz_note GS2
	mz_len 2
	mz_note F2
	mz_note DS2
	mz_len 3
	mz_note CS2
	mz_len 1
	mz_note F2
	mz_len 8
	mz_note CS3
	mz_len 2
	mz_note AS2
	mz_len 1
	mz_note AS2
	mz_note GS2
	mz_len 2
	mz_note F2
	mz_note FS2
	mz_len 4
	mz_note GS2
	mz_len 3
	mz_note AS2
	mz_len 1
	mz_note GS2
	mz_len 10
	mz_rest
	mz_len 6
	mz_end

Tune04_Part09_Ch3:
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note CS3
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note F2
	mz_note FS2
	mz_note CS3
	mz_note GS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note F2
	mz_end

Tune04_Part10_Ch2:
	mz_volenv 8
	mz_note CS3
	mz_len 2
	mz_note AS2
	mz_note GS2
	mz_len 3
	mz_note FS2
	mz_len 1
	mz_note AS2
	mz_len 4
	mz_note C3
	mz_note F3
	mz_len 2
	mz_note DS3
	mz_note CS3
	mz_len 3
	mz_note C3
	mz_len 1
	mz_note CS3
	mz_len 8
	mz_note CS3
	mz_len 2
	mz_note AS2
	mz_note GS2
	mz_note F2
	mz_note FS2
	mz_len 4
	mz_note F2
	mz_len 3
	mz_note DS2
	mz_len 1
	mz_note CS2
	mz_len 10
	mz_rest
	mz_len 6
	mz_end

Tune04_Part01_Ch2:
	mz_rest
	mz_len 28
	mz_volenv 0
	mz_note GS4
	mz_len 2
	mz_note CS5
	mz_note DS5
	mz_note F5
	mz_note F5
	mz_len 1
	mz_note GS5
	mz_note F5
	mz_len 3
	mz_rest
	mz_len 23
	mz_end

Tune04_Part01_Ch3:
	mz_volenv 6
	mz_note CS2
	mz_len 4
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS2
	mz_note GS2
	mz_note CS3
	mz_note GS2
	mz_end

Tune05_Chain:
	chain_part Tune05_Part00
	chain_part Tune05_Part00
	chain_part Tune05_Part01
	chain_part Tune05_Part02
	chain_part Tune05_Part01
	chain_part Tune05_Part03
	chain_part Tune05_Part01
	chain_part Tune05_Part02
	chain_part Tune05_Part01
	chain_part Tune05_Part03
	chain_part Tune05_Part04
	chain_part Tune05_Part05
	chain_part Tune05_Part04
	chain_part Tune05_Part06
	chain_part Tune05_Part04
	chain_part Tune05_Part05
	chain_part Tune05_Part04
	chain_part Tune05_Part06
	chain_part Tune05_Part01
	chain_part Tune05_Part02
	chain_part Tune05_Part01
	chain_part Tune05_Part03
	chain_part Tune05_Part07
	chain_part Tune05_Part08
	chain_part Tune05_Part07
	chain_part Tune05_Part09
	chain_jump Tune05_Chain

Tune05_Part01:
	dw Tune05_Part01_Ch1, Tune05_Part01_Ch2, Tune05_Part01_Ch3, Tune05_Part00_Ch4

Tune05_Part03:
	dw Tune05_Part03_Ch1, Tune05_Part03_Ch2, Tune05_Part03_Ch3, Tune05_Part00_Ch4

Tune05_Part02:
	dw Tune05_Part02_Ch1, Tune05_Part02_Ch2, Tune05_Part02_Ch3, Tune05_Part00_Ch4

Tune05_Part04:
	dw Tune05_Part04_Ch1, Tune05_Part04_Ch2, Tune05_Part04_Ch3, Tune05_Part00_Ch4

Tune05_Part05:
	dw Tune05_Part05_Ch1, Tune05_Part05_Ch2, Tune05_Part05_Ch3, Tune05_Part00_Ch4

Tune05_Part06:
	dw Tune05_Part06_Ch1, Tune05_Part06_Ch2, Tune05_Part06_Ch3, Tune05_Part00_Ch4

Tune05_Part00:
	dw Tune05_Part00_Ch1, Tune05_Part00_Ch2, Tune05_Part00_Ch3, Tune05_Part00_Ch4

Tune05_Part07:
	dw Tune05_Part07_Ch1, Tune05_Part07_Ch2, Tune05_Part07_Ch3, Tune05_Part00_Ch4

Tune05_Part08:
	dw Tune05_Part08_Ch1, Tune05_Part08_Ch2, Tune05_Part08_Ch3, Tune05_Part00_Ch4

Tune05_Part09:
	dw Tune05_Part09_Ch1, Tune05_Part09_Ch2, Tune05_Part09_Ch3, Tune05_Part00_Ch4

Tune05_Part01_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_note B3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 8
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_len 4
	mz_note B3
	mz_len 8
	mz_note F3
	mz_len 4
	mz_note E3
	mz_end

Tune05_Part01_Ch2:
	mz_volenv 1
	mz_note B2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note DS3
	mz_len 6
	mz_note B2
	mz_len 2
	mz_note E3
	mz_len 8
	mz_note FS3
	mz_len 4
	mz_note E3
	mz_len 3
	mz_note FS3
	mz_len 1
	mz_note DS3
	mz_len 4
	mz_note B2
	mz_note F2
	mz_len 8
	mz_note E2
	mz_len 4
	mz_end

Tune05_Part01_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_len 8
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note A2
	mz_len 4
	mz_note A3
	mz_len 2
	mz_rest
	mz_note A3
	mz_rest
	mz_note B2
	mz_len 8
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note C3
	mz_len 8
	mz_note FS3
	mz_len 2
	mz_rest
	mz_end

Tune05_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_len 16
	mz_end

Tune05_Part03_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_note B3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 8
	mz_volenv 4
	mz_arpon 0
	mz_note F3
	mz_len 4
	mz_note F3
	mz_len 16
	mz_end

Tune05_Part03_Ch2:
	mz_volenv 1
	mz_note B2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note DS3
	mz_len 6
	mz_note B2
	mz_len 2
	mz_note E3
	mz_len 8
	mz_note G3
	mz_len 4
	mz_note C3
	mz_len 12
	mz_note CS3
	mz_len 4
	mz_note C3
	mz_note FS2
	mz_len 3
	mz_rest
	mz_len 1
	mz_end

Tune05_Part03_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_len 8
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note A2
	mz_len 4
	mz_note A3
	mz_len 2
	mz_rest
	mz_note A3
	mz_rest
	mz_note F3
	mz_len 8
	mz_note C4
	mz_len 2
	mz_rest
	mz_note E3
	mz_len 4
	mz_note F3
	mz_len 2
	mz_rest
	mz_note FS3
	mz_rest
	mz_end

Tune05_Part02_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_note B3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 8
	mz_volenv 4
	mz_arpon 0
	mz_note E3
	mz_len 4
	mz_note E3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note A3
	mz_len 4
	mz_note A3
	mz_end

Tune05_Part02_Ch2:
	mz_volenv 1
	mz_note B2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note DS3
	mz_len 6
	mz_note B2
	mz_len 2
	mz_note E3
	mz_len 8
	mz_note FS3
	mz_len 4
	mz_note E3
	mz_len 8
	mz_note C3
	mz_len 2
	mz_note E3
	mz_note C3
	mz_len 4
	mz_note A2
	mz_len 8
	mz_end

Tune05_Part02_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_len 8
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note A2
	mz_len 4
	mz_note A3
	mz_len 2
	mz_rest
	mz_note A3
	mz_rest
	mz_note E3
	mz_len 8
	mz_note B3
	mz_len 2
	mz_rest
	mz_note A2
	mz_len 4
	mz_note E3
	mz_len 2
	mz_rest
	mz_note E3
	mz_rest
	mz_end

Tune05_Part04_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_len 2
	mz_note B3
	mz_note B3
	mz_len 8
	mz_note F3
	mz_len 4
	mz_note FS3
	mz_len 8
	mz_note B3
	mz_len 4
	mz_note B3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note C4
	mz_len 2
	mz_note C4
	mz_note C4
	mz_len 4
	mz_end

Tune05_Part04_Ch2:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_note B3
	mz_len 2
	mz_note G3
	mz_note FS3
	mz_len 4
	mz_note F3
	mz_len 8
	mz_note FS3
	mz_len 4
	mz_note B3
	mz_len 2
	mz_note G3
	mz_note F3
	mz_note FS3
	mz_note B3
	mz_note D4
	mz_note DS4
	mz_len 6
	mz_rest
	mz_end

Tune05_Part04_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_len 4
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note B3
	mz_rest
	mz_note F3
	mz_len 8
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note B2
	mz_len 4
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note B3
	mz_rest
	mz_note C4
	mz_len 8
	mz_note A3
	mz_len 2
	mz_rest
	mz_end

Tune05_Part05_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_note B3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 8
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_len 4
	mz_note B3
	mz_len 8
	mz_volenv 4
	mz_arpon 1
	mz_note A3
	mz_len 4
	mz_note A3
	mz_end

Tune05_Part05_Ch2:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_note B3
	mz_len 2
	mz_note G3
	mz_note FS3
	mz_len 4
	mz_note E3
	mz_len 8
	mz_note FS3
	mz_len 4
	mz_note B3
	mz_len 2
	mz_note G3
	mz_note FS3
	mz_len 4
	mz_note E3
	mz_note G3
	mz_len 8
	mz_rest
	mz_len 4
	mz_end

Tune05_Part05_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_len 4
	mz_note FS3
	mz_len 2
	mz_rest
	mz_note B3
	mz_rest
	mz_note A2
	mz_len 8
	mz_note A3
	mz_len 2
	mz_rest
	mz_note B2
	mz_len 4
	mz_note B3
	mz_len 2
	mz_rest
	mz_note B3
	mz_rest
	mz_note C3
	mz_len 8
	mz_note A2
	mz_len 2
	mz_rest
	mz_end

Tune05_Part06_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 1
	mz_note FS3
	mz_len 8
	mz_note FS3
	mz_len 12
	mz_volenv 4
	mz_arpon 0
	mz_note B3
	mz_len 8
	mz_note FS3
	mz_len 4
	mz_note B3
	mz_len 12
	mz_end

Tune05_Part06_Ch2:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_note B3
	mz_len 2
	mz_note G3
	mz_note FS3
	mz_len 4
	mz_note E3
	mz_len 8
	mz_note FS3
	mz_len 4
	mz_note B2
	mz_len 2
	mz_note B2
	mz_note G3
	mz_len 4
	mz_note FS3
	mz_note B3
	mz_rest
	mz_len 8
	mz_end

Tune05_Part06_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note FS2
	mz_len 4
	mz_note A2
	mz_len 2
	mz_rest
	mz_note FS3
	mz_rest
	mz_note FS2
	mz_len 8
	mz_note C3
	mz_len 2
	mz_rest
	mz_note B2
	mz_rest
	mz_note F2
	mz_len 4
	mz_note FS2
	mz_note B2
	mz_len 2
	mz_rest
	mz_len 10
	mz_end

Tune05_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_rest
	mz_len 4
	mz_volenv 1
	mz_note B2
	mz_note B2
	mz_len 6
	mz_note FS3
	mz_len 2
	mz_note A3
	mz_len 1
	mz_note B3
	mz_note A3
	mz_note B3
	mz_note A3
	mz_note B3
	mz_note A3
	mz_note B3
	mz_note E3
	mz_len 8
	mz_note G3
	mz_len 4
	mz_note AS3
	mz_len 12
	mz_end

Tune05_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 1
	mz_note B3
	mz_len 1
	mz_note G3
	mz_note G3
	mz_len 2
	mz_note FS3
	mz_note E3
	mz_note DS3
	mz_note C3
	mz_note B2
	mz_note G2
	mz_note E2
	mz_note FS2
	mz_note C3
	mz_note D3
	mz_note B2
	mz_note C3
	mz_note B2
	mz_note A2
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_len 1
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_end

Tune05_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_arpoff
	mz_note B2
	mz_len 4
	mz_rest
	mz_len 8
	mz_note A2
	mz_len 6
	mz_rest
	mz_note E3
	mz_len 4
	mz_rest
	mz_len 8
	mz_note FS2
	mz_len 6
	mz_rest
	mz_end

Tune05_Part07_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note C4
	mz_len 2
	mz_note C4
	mz_note C4
	mz_len 8
	mz_note C4
	mz_len 4
	mz_note C4
	mz_len 12
	mz_note CS4
	mz_len 2
	mz_note CS4
	mz_note CS4
	mz_len 12
	mz_end

Tune05_Part07_Ch2:
	mz_volenv 1
	mz_note E2
	mz_len 1
	mz_note E2
	mz_note FS2
	mz_len 2
	mz_note G2
	mz_note FS2
	mz_note E2
	mz_note FS2
	mz_note A2
	mz_len 4
	mz_note FS2
	mz_len 1
	mz_note G2
	mz_len 3
	mz_note C3
	mz_len 4
	mz_note CS3
	mz_note AS2
	mz_len 1
	mz_note G2
	mz_note CS3
	mz_note A2
	mz_note DS2
	mz_len 2
	mz_note FS2
	mz_note AS2
	mz_len 6
	mz_rest
	mz_end

Tune05_Part07_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_len 8
	mz_note C4
	mz_len 2
	mz_rest
	mz_note C3
	mz_rest
	mz_note C4
	mz_rest
	mz_note C4
	mz_rest
	mz_note CS3
	mz_len 8
	mz_note CS4
	mz_len 2
	mz_rest
	mz_note CS3
	mz_rest
	mz_len 6
	mz_note E3
	mz_len 4
	mz_end

Tune05_Part08_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note C4
	mz_len 2
	mz_note C4
	mz_note C4
	mz_len 8
	mz_note C4
	mz_len 4
	mz_note C4
	mz_len 12
	mz_note CS4
	mz_len 4
	mz_note F3
	mz_len 12
	mz_end

Tune05_Part08_Ch2:
	mz_volenv 1
	mz_note E2
	mz_len 1
	mz_note E2
	mz_note FS2
	mz_len 2
	mz_note G2
	mz_note FS2
	mz_note E2
	mz_note FS2
	mz_note A2
	mz_len 4
	mz_note FS2
	mz_len 1
	mz_note G2
	mz_len 3
	mz_note C3
	mz_len 4
	mz_note E3
	mz_note FS3
	mz_len 1
	mz_note E3
	mz_note C3
	mz_note B2
	mz_note DS2
	mz_len 2
	mz_note F2
	mz_note A2
	mz_len 12
	mz_end

Tune05_Part08_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_len 8
	mz_note C4
	mz_len 2
	mz_rest
	mz_note C3
	mz_rest
	mz_note C4
	mz_rest
	mz_note C4
	mz_rest
	mz_note CS3
	mz_len 8
	mz_note CS4
	mz_len 2
	mz_rest
	mz_note F2
	mz_len 8
	mz_note F3
	mz_len 4
	mz_end

Tune05_Part09_Ch1:
	mz_rest
	mz_len 4
	mz_volenv 4
	mz_arpon 0
	mz_note C4
	mz_len 2
	mz_note C4
	mz_note C4
	mz_len 8
	mz_note C4
	mz_len 4
	mz_note C4
	mz_len 8
	mz_note B3
	mz_len 2
	mz_note B3
	mz_note C4
	mz_len 4
	mz_note B3
	mz_len 12
	mz_end

Tune05_Part09_Ch2:
	mz_volenv 1
	mz_note E2
	mz_len 1
	mz_note E2
	mz_note FS2
	mz_len 2
	mz_note G2
	mz_note FS2
	mz_note A2
	mz_note G2
	mz_note C3
	mz_len 4
	mz_note D3
	mz_note E3
	mz_note FS3
	mz_len 3
	mz_note G3
	mz_len 1
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_note G3
	mz_note FS3
	mz_len 6
	mz_rest
	mz_end

Tune05_Part09_Ch3:
	mz_volenv 6
	mz_arpoff
	mz_note C3
	mz_len 8
	mz_note C4
	mz_len 2
	mz_rest
	mz_note C3
	mz_rest
	mz_note C4
	mz_rest
	mz_note C4
	mz_rest
	mz_note B2
	mz_rest
	mz_note E3
	mz_rest
	mz_note FS3
	mz_rest
	mz_note B2
	mz_len 8
	mz_note B3
	mz_len 2
	mz_rest
	mz_end

Tune06_Chain:
	chain_part Tune06_Part00
	chain_part Tune06_Part00
	chain_part Tune06_Part01
	chain_part Tune06_Part01
	chain_part Tune06_Part02
	chain_jump Tune06_Chain

Tune06_Part00:
	dw Tune06_Part00_Ch1, Tune06_Part00_Ch2, Tune06_Part00_Ch3, Tune06_Part00_Ch4

Tune06_Part01:
	dw Tune06_Part01_Ch1, Tune06_Part01_Ch2, Tune06_Part01_Ch3, Tune06_Part00_Ch4

Tune06_Part02:
	dw Tune06_Part02_Ch1, Tune06_Part02_Ch2, Tune06_Part02_Ch3, Tune06_Part00_Ch4

Tune06_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 4
	mz_arpon 1
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note B2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note AS2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note FS2
	mz_len 3
	mz_note B2
	mz_len 1
	mz_rest
	mz_note B2
	mz_len 2
	mz_rest
	mz_len 7
	mz_note AS2
	mz_len 5
	mz_end

Tune06_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 1
	mz_note GS3
	mz_len 2
	mz_note A3
	mz_len 1
	mz_rest
	mz_note GS3
	mz_note DS3
	mz_len 3
	mz_note GS3
	mz_len 2
	mz_note A3
	mz_len 3
	mz_note CS3
	mz_note GS3
	mz_len 2
	mz_note A3
	mz_note GS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note FS3
	mz_len 2
	mz_note GS3
	mz_len 3
	mz_note C4
	mz_note GS3
	mz_len 2
	mz_note A3
	mz_note GS3
	mz_len 1
	mz_note DS3
	mz_len 3
	mz_note GS3
	mz_len 2
	mz_note A3
	mz_len 3
	mz_note FS3
	mz_note D3
	mz_len 2
	mz_note F3
	mz_note D3
	mz_len 1
	mz_note B2
	mz_len 3
	mz_note D3
	mz_note F3
	mz_len 5
	mz_end

Tune06_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_tempo 9
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note E2
	mz_note F2
	mz_note FS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note F2
	mz_note FS2
	mz_note AS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note E2
	mz_note F2
	mz_note FS2
	mz_len 2
	mz_note FS2
	mz_len 3
	mz_note B1
	mz_len 2
	mz_note B1
	mz_note B1
	mz_note B1
	mz_note B1
	mz_len 3
	mz_note AS2
	mz_len 5
	mz_end

Tune06_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune06_Part01_Ch1:
	mz_volenv 4
	mz_arpon 1
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note B2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note AS2
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note FS2
	mz_len 3
	mz_note B2
	mz_len 1
	mz_rest
	mz_note B2
	mz_rest
	mz_len 5
	mz_volenv 1
	mz_arpon 0
	mz_note AS2
	mz_len 3
	mz_volenv 4
	mz_arpon 1
	mz_note AS2
	mz_len 1
	mz_rest
	mz_len 4
	mz_end

Tune06_Part01_Ch2:
	mz_volenv 0
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note FS3
	mz_note AS2
	mz_note AS3
	mz_note A3
	mz_len 6
	mz_note GS3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note FS3
	mz_note AS2
	mz_note AS3
	mz_note D4
	mz_len 6
	mz_note CS4
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note FS3
	mz_note AS2
	mz_note AS3
	mz_note A3
	mz_len 6
	mz_note FS3
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note D3
	mz_len 1
	mz_note B2
	mz_note F3
	mz_note B2
	mz_note FS3
	mz_note D3
	mz_note F3
	mz_len 8
	mz_end

Tune06_Part01_Ch3:
	mz_volenv 6
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note E2
	mz_note F2
	mz_note FS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note F2
	mz_note FS2
	mz_note AS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note E2
	mz_note F2
	mz_note FS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note B1
	mz_len 2
	mz_note B1
	mz_note B1
	mz_note B1
	mz_note AS1
	mz_len 3
	mz_note AS2
	mz_len 5
	mz_end

Tune06_Part02_Ch1:
	mz_volenv 4
	mz_arpon 1
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note B2
	mz_len 1
	mz_rest
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note AS2
	mz_len 1
	mz_rest
	mz_len 2
	mz_note DS3
	mz_len 1
	mz_rest
	mz_note DS3
	mz_rest
	mz_len 10
	mz_note FS2
	mz_len 2
	mz_rest
	mz_len 1
	mz_note B2
	mz_len 2
	mz_note B2
	mz_len 1
	mz_rest
	mz_len 5
	mz_volenv 1
	mz_arpon 0
	mz_note AS2
	mz_len 3
	mz_volenv 4
	mz_arpon 1
	mz_note AS2
	mz_len 5
	mz_end

Tune06_Part02_Ch2:
	mz_volenv 0
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note FS3
	mz_note AS2
	mz_note AS3
	mz_note B3
	mz_len 6
	mz_note A3
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note FS3
	mz_note AS2
	mz_note AS3
	mz_note DS4
	mz_len 6
	mz_note D4
	mz_len 3
	mz_note DS3
	mz_len 1
	mz_note AS2
	mz_note DS3
	mz_note AS2
	mz_note A2
	mz_note AS2
	mz_note FS3
	mz_note F3
	mz_len 6
	mz_note D3
	mz_len 3
	mz_note B2
	mz_len 2
	mz_note D3
	mz_len 1
	mz_note B2
	mz_note AS2
	mz_note B2
	mz_note D3
	mz_note F3
	mz_note AS3
	mz_len 8
	mz_end

Tune06_Part02_Ch3:
	mz_volenv 6
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note E2
	mz_note F2
	mz_note FS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note F2
	mz_note FS2
	mz_note AS2
	mz_len 2
	mz_note AS1
	mz_len 3
	mz_note DS2
	mz_len 2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 1
	mz_note E2
	mz_note F2
	mz_note FS2
	mz_len 2
	mz_note D2
	mz_len 3
	mz_note B1
	mz_len 2
	mz_note B1
	mz_note B1
	mz_note B1
	mz_note AS1
	mz_len 3
	mz_note AS2
	mz_len 5
	mz_end

Tune07_Chain:
	chain_part Tune07_Part00
	chain_end

Tune07_Part00:
	dw Tune07_Part00_Ch1, Tune07_Part00_Ch2, Tune07_Part00_Ch3, Tune07_Part00_Ch4

Tune07_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 4
	mz_tempo 3
	mz_note FS2
	mz_len 4
	mz_note FS2
	mz_len 1
	mz_note FS2
	mz_note FS2
	mz_note FS2
	mz_len 9
	mz_note E2
	mz_len 4
	mz_note E2
	mz_len 1
	mz_note E2
	mz_note E2
	mz_note E2
	mz_len 9
	mz_note DS2
	mz_len 4
	mz_note DS2
	mz_len 1
	mz_note DS2
	mz_note DS2
	mz_note DS2
	mz_len 9
	mz_volenv 4
	mz_note DS4
	mz_len 2
	mz_note CS4
	mz_note GS3
	mz_note AS3
	mz_note GS3
	mz_len 7
	mz_len 1
	mz_end

Tune07_Part00_Ch2:
	mz_duty50
	mz_effon 12, 1
	mz_vibon 6, 24, 2
	mz_arpoff
	mz_volenv 4
	mz_note FS3
	mz_len 4
	mz_note FS3
	mz_len 1
	mz_note GS3
	mz_note AS3
	mz_note B3
	mz_note CS4
	mz_len 8
	mz_note A3
	mz_len 4
	mz_note A3
	mz_len 1
	mz_note B3
	mz_note CS4
	mz_note D4
	mz_note E4
	mz_len 8
	mz_note B3
	mz_len 4
	mz_note G3
	mz_len 1
	mz_note CS4
	mz_note DS4
	mz_note E4
	mz_note FS4
	mz_len 8
	mz_note GS4
	mz_len 2
	mz_note FS4
	mz_note CS4
	mz_note DS4
	mz_note CS4
	mz_len 8
	mz_end

Tune07_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note CS2
	mz_note FS1
	mz_len 8
	mz_note A2
	mz_len 4
	mz_note E2
	mz_note A1
	mz_len 8
	mz_note B2
	mz_len 4
	mz_note FS2
	mz_note B1
	mz_len 8
	mz_note CS1
	mz_len 6
	mz_note GS1
	mz_len 2
	mz_note CS2
	mz_len 8
	mz_end

Tune07_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune08_Chain:
	chain_part Tune08_Part00
	chain_part Tune08_Part01
	chain_jump Tune08_Chain

Tune08_Part01:
	dw Tune08_Part00_Ch1, Tune08_Part00_Ch2, Tune08_Part01_Ch3, Tune08_Part00_Ch4

Tune08_Part00:
	dw Tune08_Part00_Ch1, Tune08_Part00_Ch2, Tune08_Part00_Ch3, Tune08_Part00_Ch4

Tune08_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_rest
	mz_len 1
	mz_volenv 4
	mz_note C4
	mz_len 2
	mz_note C4
	mz_note C4
	mz_note G3
	mz_len 3
	mz_note F3
	mz_len 2
	mz_note C4
	mz_len 3
	mz_note AS3
	mz_len 1
	mz_end

Tune08_Part00_Ch2:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 4
	mz_note E4
	mz_len 2
	mz_note F4
	mz_note E4
	mz_note AS3
	mz_len 3
	mz_note E3
	mz_len 2
	mz_note G3
	mz_len 3
	mz_note G3
	mz_len 2
	mz_end

Tune08_Part01_Ch3:
	mz_volenv 6
	mz_note C2
	mz_len 1
	mz_rest
	mz_note C2
	mz_len 4
	mz_rest
	mz_len 10
	mz_end

Tune08_Part00_Ch4:
	mz_rest
	mz_len 16
	mz_end

Tune08_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_note C2
	mz_len 4
	mz_rest
	mz_len 12
	mz_end

Tune09_Chain:
	chain_part Tune09_Part00
	chain_part Tune09_Part01
	chain_part Tune09_Part02
	chain_end

Tune09_Part00:
	dw Tune09_Part00_Ch1, Tune09_Part00_Ch2, Tune09_Part00_Ch3, Tune09_Part00_Ch4

Tune09_Part01:
	dw Tune09_Part01_Ch1, Tune09_Part01_Ch2, Tune09_Part01_Ch3, Tune09_Part01_Ch4

Tune09_Part02:
	dw Tune09_Part02_Ch1, Tune09_Part02_Ch2, Tune09_Part02_Ch3, Tune09_Part02_Ch4

Tune09_Part00_Ch1:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_volenv 3
	mz_tempo 7
	mz_note FS3
	mz_len 4
	mz_note AS3
	mz_note FS3
	mz_note AS3
	mz_note B3
	mz_note D4
	mz_note E4
	mz_note CS4
	mz_note D3
	mz_note FS3
	mz_note D3
	mz_note FS3
	mz_note B2
	mz_note D3
	mz_note CS3
	mz_note FS3
	mz_end

Tune09_Part00_Ch2:
	mz_duty12
	mz_effon 12, 1
	mz_vibon 6, 8, 2
	mz_arpoff
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_note GS3
	mz_len 4
	mz_note CS4
	mz_note GS3
	mz_note CS4
	mz_note CS4
	mz_note FS4
	mz_note D4
	mz_note B3
	mz_note E3
	mz_note GS3
	mz_note E3
	mz_note A3
	mz_note CS3
	mz_note FS3
	mz_note F3
	mz_note GS3
	mz_len 2
	mz_end

Tune09_Part00_Ch3:
	mz_wave $00,$00,$00,$00,$00,$00,$00,$00,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
	mz_effon 12, 2
	mz_vibon 6, 12, 2
	mz_arpoff
	mz_volenv 6
	mz_note FS2
	mz_len 4
	mz_note GS2
	mz_note AS2
	mz_note CS3
	mz_note B2
	mz_note A2
	mz_note GS2
	mz_note FS2
	mz_note A2
	mz_note GS2
	mz_note FS2
	mz_note E2
	mz_note D2
	mz_note CS2
	mz_note B1
	mz_note GS1
	mz_end

Tune09_Part00_Ch4:
	mz_rest
	mz_len 32
	mz_rest
	mz_end

Tune09_Part01_Ch1:
	mz_volenv 3
	mz_note CS4
	mz_len 4
	mz_note D4
	mz_note CS4
	mz_note D4
	mz_note CS5
	mz_note D5
	mz_note CS5
	mz_note D5
	mz_len 2
	mz_end

Tune09_Part01_Ch2:
	mz_rest
	mz_len 2
	mz_volenv 3
	mz_note AS3
	mz_len 4
	mz_note B3
	mz_note AS3
	mz_note B3
	mz_note AS4
	mz_note B4
	mz_note AS4
	mz_end

Tune09_Part01_Ch3:
	mz_volenv 6
	mz_note FS1
	mz_len 30
	mz_end

Tune09_Part01_Ch4:
	mz_rest
	mz_len 30
	mz_end

Tune09_Part02_Ch1:
	mz_volenv 3
	mz_note FS3
	mz_len 14
	mz_len 1
	mz_end

Tune09_Part02_Ch2:
	mz_rest
	mz_len 1
	mz_volenv 3
	mz_note GS3
	mz_len 2
	mz_note CS4
	mz_len 12
	mz_end

Tune09_Part02_Ch3:
	mz_volenv 6
	mz_note B3
	mz_len 2
	mz_note AS3
	mz_len 13
	mz_end

Tune09_Part02_Ch4:
	mz_rest
	mz_len 15
	mz_end

TblMzTune:
	db 3		; tune 0: tempo
	dw Tune00_Chain
	db 4		; tune 1: tempo
	dw Tune01_Chain
	db 3		; tune 2: tempo
	dw Tune02_Chain
	db 6		; tune 3: tempo
	dw Tune03_Chain
	db 3		; tune 4: tempo
	dw Tune04_Chain
	db 6		; tune 5: tempo
	dw Tune05_Chain
	db 3		; tune 6: tempo
	dw Tune06_Chain
	db 3		; tune 7: tempo
	dw Tune07_Chain
	db 7		; tune 8: tempo
	dw Tune08_Chain
	db 3		; tune 9: tempo
	dw Tune09_Chain
