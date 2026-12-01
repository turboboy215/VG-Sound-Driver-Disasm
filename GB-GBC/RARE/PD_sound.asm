; Perfect Dark (U) (M5) - sound driver, music/SFX data and PCM players (Rare)
; Sections: bank-0 interface and PCM players, bank $0A PCM set-up and ISR templates,
; the driver (stored at $D0:5000, run from WRAMX $D000), the music/SFX bank $D1,
; and the two sample tables ($0C:5920, $54:7E30). The sample data itself is not included
; (see PD_SoundDriver.md and pd_samples.py).
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "PD_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "PD_macros.inc"

SECTION "PD sound interface", ROM0[$026E]

SndPlaySongInBank:
	push af	; a = song, b = WRAM bank for the driver
	ld a,b
	dec a
	and $07
	cp $07
	jr c,SndPlaySongInBank_Go

SndPlaySongInBank_Go:
	pop af
	push af
	ld a,b
	ldh [rSVBK],a
	ld [wSndWramBank],a	; the driver lives in this WRAM bank
	ld b,$80	; bank $D0 function $80: copy the driver to $D000
	ld a,$D0
	ld [wRomBank],a
	ld [$2000],a
	call $4000
	ld a,[wRomBank]
	ld c,a
	pop af
	call SndJumpTable	; SndJT_PlaySong
	ret

SECTION "PD raw PCM frame count", ROM0[$0F9E]

RawPcmFrame:
	ld a,[RawPcmIsr]	; once per frame: count the raw sample down
	cp $C9
	ret z
	ld a,[wPcmCount]
	and a
	jr z,RawPcmStop
	dec a
	ld [wPcmCount],a
	jr z,RawPcmStop
	ret

RawPcmStop:
	ld a,$C9	; disable RawPcmIsr
	ld [RawPcmIsr],a
	ret

SECTION "PD PCM players", ROM0[$1959]

PcmPlaySample:
	ld a,[wRomBank]	; bc = stream sample number
	push af
	ld a,c
	ld [wPcmSample],a
	ld a,b
	ld [wPcmSample + 1],a
	call PcmStart
	pop af
	ld [wRomBank],a
	ld [$2000],a
	ret

PcmStart:
	ld a,$D9	; disable hPcmIsr
	ldh [hPcmIsr],a
	ld a,[wRomBank]
	ldh [hPcmTemp],a
	ld a,BANK(TblPcmStream)	; TblPcmStream is in bank $0C
	ld [wRomBank],a
	ld [$2000],a
	ld a,[wPcmSample]
	ld e,a
	ld a,[wPcmSample + 1]
	ld d,a
	ld hl,TblPcmStream	; TblPcmStream + 3 * sample
	add hl,de
	add hl,de
	add hl,de
	ld a,[hl+]
	ld b,a
	ld a,[hl+]
	ld e,a
	ld d,[hl]
	ld a,b
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ld a,[de]	; header byte 0 (not used)
	inc de
	ld a,[de]	; header byte 1: count of 256-byte pages
	sub $06
	jr nz,PcmStart_Count
	sub $01

PcmStart_Count:
	ld [wPcmCount],a
	inc de
	ld a,[de]
	inc a
	sbc $00
	ld [wPcmCountHi],a
	inc de
	ld a,[de]	; header byte 3: timer reload (rate = 262144 Hz / (256 - TMA))
	inc de
	ldh [rTMA],a
	ld a,e
	ld [wPcmPtr],a
	ld a,d
	ld [wPcmPtr + 1],a
	xor a
	ldh [hPcmRun],a
	ld a,$01
	ldh [hPcmBitMask],a
	ldh a,[hPcmIsrPtr + 1]
	xor $01
	ld [wPcmPage],a
	call PcmRefill
	ld a,$FF
	ldh [hPcmIsrPtr],a
	ld a,$05	; TAC = timer on, 262144 Hz
	ldh [rTAC],a
	ld hl,rIF
	res 2,[hl]	; timer interrupt on
	ld hl,rIE
	set 2,[hl]
	ret

PcmRefillSave:
	ld a,[wRomBank]
	ldh [hPcmTemp],a

PcmRefill:
	ld a,[wPcmPage]	; called while hPcmIsr is on: decode a page when the ISR has moved to the other one
	ld b,a
	ldh a,[hPcmIsrPtr + 1]
	cp b
	ret z
	ld [wPcmPage],a
	ld a,[wPcmCount]
	dec a
	ld [wPcmCount],a
	jr nz,PcmRefill_Decode
	ld a,[wPcmCountHi]
	dec a
	ld [wPcmCountHi],a
	jr nz,PcmRefill_Decode
	ld a,$D9	; reti: hPcmIsr off
	ldh [hPcmIsr],a
	ldh a,[hPcmTemp]
	ld [wRomBank],a
	ld [$2000],a
	ret

PcmDecode_Run:
	dec a
	ldh [hPcmRun],a
	ldh a,[hPcmLast]
	ld [hl+],a
	jr PcmDecode_Next

PcmRefill_Decode:
	ld a,[wPcmPtr]
	ld e,a
	ld a,[wPcmPtr + 1]
	ld d,a
	ld a,[wPcmBank]
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmIsrPtr + 1]	; the half the ISR is not playing
	xor $01
	ld h,a
	ld l,$00
	ldh a,[hPcmBitMask]
	ld c,a
	ldh a,[hPcmByte]
	ld b,a
	jr PcmDecode_Loop

PcmDecode_Next:
	ld a,l
	and a
	jp z,PcmDecode_Done

PcmDecode_Loop:
	ldh a,[hPcmRun]
	and a
	jr nz,PcmDecode_Run
	rr c	; 3 bits, MSB first
	jr nc,Pcm_1A68
	ldh [hPcmBits],a
	ld c,$80
	ld a,[de]
	inc de
	ld b,a
	ldh a,[hPcmBits]
	bit 7,d
	jr z,Pcm_1A68
	res 7,d
	set 6,d
	ld a,[wPcmBank]
	inc a
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmBits]
Pcm_1A68:
	xor a
	sla b
	rla
	rr c
	jr nc,Pcm_1A90
	ldh [hPcmBits],a
	ld c,$80
	ld a,[de]
	inc de
	ld b,a
	ldh a,[hPcmBits]
	bit 7,d
	jr z,Pcm_1A90
	res 7,d
	set 6,d
	ld a,[wPcmBank]
	inc a
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmBits]
Pcm_1A90:
	sla b
	rla
	rr c
	jr nc,Pcm_1AB7
	ldh [hPcmBits],a
	ld c,$80
	ld a,[de]
	inc de
	ld b,a
	ldh a,[hPcmBits]
	bit 7,d
	jr z,Pcm_1AB7
	res 7,d
	set 6,d
	ld a,[wPcmBank]
	inc a
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmBits]
Pcm_1AB7:
	sla b
	rla
	and a	; code 0: a run follows
	jr z,PcmDecode_Escape
	ld [hl],a	; NR50 = code in both nibbles
	swap a
	or [hl]
	ld [hl+],a
	ldh [hPcmLast],a
	ld a,l
	and a
	jp nz,PcmDecode_Loop

PcmDecode_Done:
	ld a,c
	ldh [hPcmBitMask],a
	ld a,b
	ldh [hPcmByte],a
	ld a,d
	ld [wPcmPtr + 1],a
	ld a,e
	ld [wPcmPtr],a
	ldh a,[hPcmTemp]
	ld [wRomBank],a
	ld [$2000],a
	ret

PcmDecode_Escape:
	rr c
	jr nc,Pcm_1B04
	ldh [hPcmBits],a
	ld c,$80
	ld a,[de]
	inc de
	ld b,a
	ldh a,[hPcmBits]
	bit 7,d
	jr z,Pcm_1B04
	res 7,d
	set 6,d
	ld a,[wPcmBank]
	inc a
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmBits]
Pcm_1B04:
	xor a
	sla b
	rla
	rr c
	jr nc,Pcm_1B2C
	ldh [hPcmBits],a
	ld c,$80
	ld a,[de]
	inc de
	ld b,a
	ldh a,[hPcmBits]
	bit 7,d
	jr z,Pcm_1B2C
	res 7,d
	set 6,d
	ld a,[wPcmBank]
	inc a
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmBits]
Pcm_1B2C:
	sla b
	rla
	rr c
	jr nc,Pcm_1B53
	ldh [hPcmBits],a
	ld c,$80
	ld a,[de]
	inc de
	ld b,a
	ldh a,[hPcmBits]
	bit 7,d
	jr z,Pcm_1B53
	res 7,d
	set 6,d
	ld a,[wPcmBank]
	inc a
	ld [wPcmBank],a
	ld [wRomBank],a
	ld [$2000],a
	ldh a,[hPcmBits]
Pcm_1B53:
	sla b
	rla
	add $03	; run length = 3-bit count + 3
	ldh [hPcmRun],a
	jp PcmDecode_Loop

RawPcmPlay:
	ld a,[wRawSample]	; [hPcmTemp] = raw sample number
	cp $39
	jr nz,RawPcmPlay_Free
	ret

RawPcmPlay_Free:
	ld a,[wRawBlock]
	inc a
	jr z,RawPcmPlay_Go
	ret

RawPcmPlay_Go:
	push hl
	push bc
	ld a,[wRomBank]
	push af
	ld a,$C9	; ret: RawPcmIsr off while it is changed
	ld [RawPcmIsr],a
	ldh a,[hPcmTemp]
	ld [wRawSample],a
	ld l,a
	ld h,$00
	add hl,hl
	add hl,hl
	ld a,BANK(TblPcmRaw)	; TblPcmRaw is in bank $54
	ld [wRomBank],a
	ld [$2000],a
	ld bc,TblPcmRaw	; TblPcmRaw + 4 * sample
	add hl,bc
	ld a,[hl+]
	ld [wRawPcmBank],a
	ld a,[hl+]
	ld [wRawPcmAddr],a
	ld a,[hl+]
	ld [wRawPcmAddr + 1],a
	ld a,[hl+]
	ld [wPcmCount],a	; length in frames
	pop af
	ld [wRomBank],a
	ld [$2000],a
	ld a,$F1	; pop af: RawPcmIsr on
	ld [RawPcmIsr],a
	pop bc
	pop hl
	ret

SECTION "PD sound wrappers (WRAM bank 3)", ROM0[$3B39]

SndFrameBank3:
	ldh a,[rSVBK]
	push af
	ld a,[wRomBank]
	ld c,a
	ld a,$03
	ldh [rSVBK],a
	call SndJumpTable + 3
	pop af
	ldh [rSVBK],a
	ret

SndStopBank3:
	ldh a,[rSVBK]
	push af
	ld a,[wRomBank]
	ld c,a
	ld a,$03
	ldh [rSVBK],a
	call SndJumpTable + 6
	pop af
	ldh [rSVBK],a
	ret

SndLoadDriverBank3:
	ld a,[wRomBank]	; driver copy into WRAM bank 3
	push af
	ld a,$03
	ldh [rSVBK],a
	ld b,$80
	ld a,$D0
	ld [wRomBank],a
	ld [$2000],a
	call $4000
	pop af
	ld [wRomBank],a
	ld [$2000],a
	ret

SECTION "PD PCM set-up", ROMX[$412B], BANK[$0A]

PcmInitRaw2:
	call $40E3	; game code in bank $0A: copies a 5-byte delay loop to $FFA1
	ld a,$01
	ldh [rSVBK],a
	ld hl,$D700
	ld de,$0200
	xor a
	call FillMemory
	ret

PcmInitRaw:
	call CopyRawPcmIsr
	jr PcmInitHardware

PcmInitStream:
	call CopyPcmIsr
	xor a
	ld [wPcmPtr],a
	ld a,$80
	ld [wPcmBank],a
	ld a,$40
	ld [wPcmPtr + 1],a
	ld a,$01	; timer off (PcmStart turns it on)
	ldh [rTAC],a
	ld a,$FE	; TMA (replaced from each sample header)
	ldh [rTMA],a
	xor a
	ldh [rIF],a
	ld a,$04	; IE = timer only
	ldh [rIE],a

PcmInitHardware:
	ld a,$8F	; all channel DACs on, nothing triggered: NR50 then scales a constant level
	ldh [rNR52],a
	xor a
	ldh [rNR50],a
	ld a,$FF
	ldh [rNR51],a
	xor a
	ldh [rNR50],a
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
	ld hl,_AUD3WAVERAM	; wave RAM = $FF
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
	ret

CopyPcmIsr:
	ld hl,hPcmIsr	; hPcmIsr = PcmIsrTemplate ($FFE8-$FFFE)
	ld de,PcmIsrTemplate
CopyPcmIsr_Loop:
	ld a,[de]
	inc de
	ld [hl+],a
	ld a,l
	cp $FF
	jr nz,CopyPcmIsr_Loop
	ret

PcmIsrTemplate:	; copied to hPcmIsr ($FFE8); the timer vector $0050 jumps there
LOAD "PD stream PCM ISR", HRAM[$FFE8]
hPcmIsr:
	reti	; reti while off; PcmStart writes $F5 (push af) here to turn it on
hPcmIsr_Body:
	ld a,[$CC00]	; self-modified pointer into the $CC00/$CD00 buffer
	ldh [rNR50],a	; one sample per timer interrupt
	ldh a,[hPcmIsrPtr]
	inc a
	ldh [hPcmIsrPtr],a	; next byte
	jr z,hPcmIsr_FFF7
	pop af
	reti
hPcmIsr_FFF7:
	ldh a,[hPcmIsrPtr + 1]
	xor $01
	ldh [hPcmIsrPtr + 1],a
	pop af
	reti
ENDL


CopyRawPcmIsr:
	ld hl,RawPcmIsrTemplate	; RawPcmIsr = RawPcmIsrTemplate ($CED0-$CEF4)
	ld bc,FillMemory
	ld de,RawPcmIsr
CopyRawPcmIsr_Loop:
	ld a,[hl+]
	ld [de],a
	inc e
	ld a,l
	cp c
	jr nz,CopyRawPcmIsr_Loop
	ld a,h
	cp b
	jr nz,CopyRawPcmIsr_Loop
	ret

RawPcmIsrTemplate:	; copied to RawPcmIsr ($CED0); called from the STAT handler on odd lines
LOAD "PD raw PCM ISR", WRAM0[$CED0]
RawPcmIsr:
	ret	; ret while off; $F1 (pop af: drop the return address) while on
	ld a,$01	; self-modified bank (RawPcmPlay)
	ld [$2000],a
	ld a,[$4000]	; self-modified address
	ldh [rNR50],a	; NR50 = sample byte
	ld hl,wRawPcmAddr
	inc [hl]
	jr z,RawPcmIsr_NextPage
	ld a,[wRomBank]
	ld [$2000],a
	pop hl
	pop af
	reti
RawPcmIsr_NextPage:
	inc l
	inc [hl]
	ld a,[wRomBank]
	ld [$2000],a
	pop hl
	pop af
	reti
ENDL


FillMemory:
	ld b,a
	xor a
	cp e
	ld a,b
	jr nz,Pcm_4248
	ld e,$80
	jr Pcm_424F
Pcm_4248:
	srl e
	inc e
	inc d
	jr c,Pcm_4250
	dec e
Pcm_424F:
	ld [hl+],a
Pcm_4250:
	ld [hl+],a
	dec e
	jr nz,Pcm_424F
	dec d
	ld e,$80
	jr nz,Pcm_424F
	ret

SECTION "PD stream sample table", ROMX[$5920], BANK[$0C]

TblPcmStream:	; bank, address of each stream (compressed) sample
	db $0D
	dw $7200	; 0
	db $0C
	dw $5A00	; 1
	db $11
	dw $7900	; 2
	db $15
	dw $5200	; 3
	db $15
	dw $6F00	; 4
	db $18
	dw $7D00	; 5
	db $19
	dw $5600	; 6
	db $1A
	dw $4F00	; 7
	db $1A
	dw $7900	; 8
	db $1C
	dw $5B00	; 9
	db $1C
	dw $7800	; 10
	db $20
	dw $6800	; 11
	db $20
	dw $7800	; 12
	db $22
	dw $6A00	; 13
	db $24
	dw $7E00	; 14
	db $26
	dw $7D00	; 15
	db $27
	dw $6600	; 16
	db $27
	dw $7D00	; 17
	db $28
	dw $5800	; 18
	db $28
	dw $6E00	; 19
	db $2B
	dw $6900	; 20
	db $2D
	dw $6E00	; 21
	db $2F
	dw $6200	; 22
	db $30
	dw $5900	; 23
	db $32
	dw $5900	; 24
	db $32
	dw $6700	; 25
	db $33
	dw $7000	; 26
	db $34
	dw $5E00	; 27
	db $36
	dw $6100	; 28
	db $36
	dw $6D00	; 29
	db $38
	dw $7C00	; 30
	db $39
	dw $4600	; 31
	db $3A
	dw $7E00	; 32
	db $3B
	dw $5600	; 33
	db $3D
	dw $4200	; 34
	db $3D
	dw $5E00	; 35
	db $3E
	dw $6800	; 36
	db $3E
	dw $7400	; 37
	db $0C
	dw $7700	; 38
	db $3F
	dw $5900	; 39
	db $40
	dw $4300	; 40
	db $40
	dw $5500	; 41
	db $40
	dw $5B00	; 42
	db $40
	dw $7D00	; 43
	db $41
	dw $5000	; 44
	db $42
	dw $5D00	; 45
	db $42
	dw $6500	; 46
	db $43
	dw $6400	; 47
	db $44
	dw $5900	; 48
	db $45
	dw $4500	; 49
	db $45
	dw $5B00	; 50
	db $45
	dw $7B00	; 51
	db $48
	dw $5400	; 52
	db $48
	dw $6700	; 53
	db $49
	dw $4700	; 54
	db $49
	dw $4F00	; 55
	db $49
	dw $6B00	; 56
	db $4A
	dw $4C00	; 57
	db $4C
	dw $7B00	; 58
	db $4D
	dw $5700	; 59
	db $4D
	dw $6100	; 60
	db $4E
	dw $4500	; 61
	db $4E
	dw $5100	; 62
	db $4F
	dw $5300	; 63
	db $4F
	dw $6700	; 64
	db $51
	dw $4500	; 65
	db $51
	dw $6400	; 66
	db $52
	dw $6E00	; 67
	db $52
	dw $7900	; 68

SECTION "PD raw sample table", ROMX[$7E30], BANK[$54]

TblPcmRaw:	; bank, address, length in frames (77 samples per frame) of each raw sample
	db $53
	dw $7710
	db 23	; 0
	db $54
	dw $4000
	db 15	; 1
	db $00
	dw $0000
	db 0	; 2
	db $00
	dw $0000
	db 0	; 3
	db $00
	dw $0000
	db 0	; 4
	db $00
	dw $0000
	db 0	; 5
	db $00
	dw $0000
	db 0	; 6
	db $54
	dw $4490
	db 38	; 7
	db $54
	dw $4FF0
	db 15	; 8
	db $54
	dw $54B0
	db 22	; 9
	db $54
	dw $5B80
	db 21	; 10
	db $54
	dw $61D0
	db 26	; 11
	db $54
	dw $69B0
	db 61	; 12
	db $55
	dw $4000
	db 68	; 13
	db $55
	dw $5480
	db 25	; 14
	db $55
	dw $5BF0
	db 59	; 15
	db $00
	dw $0000
	db 0	; 16
	db $00
	dw $0000
	db 0	; 17
	db $56
	dw $4000
	db 115	; 18
	db $55
	dw $6DB0
	db 38	; 19
	db $56
	dw $6240
	db 49	; 20
	db $00
	dw $0000
	db 0	; 21
	db $55
	dw $7920
	db 20	; 22
	db $56
	dw $70D0
	db 17	; 23
	db $00
	dw $0000
	db 0	; 24
	db $56
	dw $75F0
	db 21	; 25
	db $00
	dw $0000
	db 0	; 26
	db $00
	dw $0000
	db 0	; 27
	db $00
	dw $0000
	db 0	; 28
	db $57
	dw $4000
	db 47	; 29
	db $57
	dw $4E10
	db 48	; 30
	db $00
	dw $0000
	db 0	; 31
	db $57
	dw $5C60
	db 37	; 32
	db $57
	dw $6790
	db 57	; 33
	db $00
	dw $0000
	db 0	; 34
	db $00
	dw $0000
	db 0	; 35
	db $58
	dw $4000
	db 70	; 36
	db $58
	dw $54F0
	db 33	; 37
	db $58
	dw $5F10
	db 42	; 38
	db $58
	dw $6BB0
	db 42	; 39
	db $59
	dw $4000
	db 38	; 40
	db $00
	dw $0000
	db 0	; 41
	db $00
	dw $0000
	db 0	; 42
	db $00
	dw $0000
	db 0	; 43
	db $00
	dw $0000
	db 0	; 44
	db $00
	dw $0000
	db 0	; 45
	db $00
	dw $0000
	db 0	; 46
	db $00
	dw $0000
	db 0	; 47
	db $00
	dw $0000
	db 0	; 48
	db $00
	dw $0000
	db 0	; 49
	db $57
	dw $78A0
	db 22	; 50
	db $58
	dw $7880
	db 21	; 51
	db $00
	dw $0000
	db 0	; 52
	db $59
	dw $4B80
	db 44	; 53
	db $59
	dw $58D0
	db 99	; 54
	db $5A
	dw $4000
	db 43	; 55
	db $5A
	dw $4D10
	db 74	; 56
	db $5A
	dw $6340
	db 53	; 57
	db $00
	dw $0000
	db 0	; 58
	db $5A
	dw $7310
	db 42	; 59
	db $54
	dw $7BE0
	db 7	; 60
	db $56
	dw $7C60
	db 10	; 61
	db $59
	dw $7650
	db 9	; 62
	db $53
	dw $7E10
	db 5	; 63
	db $5B
	dw $4000
	db 27	; 64
	db $5B
	dw $4820
	db 83	; 65
	db $5B
	dw $60F0
	db 26	; 66
	db $00
	dw $0000
	db 0	; 67
	db $00
	dw $0000
	db 0	; 68
	db $5B
	dw $68F0
	db 29	; 69
	db $5B
	dw $71A0
	db 31	; 70
	db $00
	dw $0000
	db 0	; 71
	db $00
	dw $0000
	db 0	; 72
	db $00
	dw $0000
	db 0	; 73
	db $00
	dw $0000
	db 0	; 74
	db $00
	dw $0000
	db 0	; 75
	db $00
	dw $0000
	db 0	; 76
	db $5C
	dw $4000
	db 76	; 77
	db $5C
	dw $56E0
	db 53	; 78
	db $5C
	dw $66E0
	db 35	; 79
	db $5C
	dw $7170
	db 27	; 80
	db $5D
	dw $4000
	db 26	; 81
	db $5D
	dw $47E0
	db 34	; 82
	db $5D
	dw $5230
	db 33	; 83
	db $5D
	dw $5C10
	db 35	; 84
	db $5D
	dw $66B0
	db 60	; 85
	db $5E
	dw $4000
	db 60	; 86
	db $5E
	dw $5200
	db 83	; 87
	db $00
	dw $0000
	db 0	; 88
	db $00
	dw $0000
	db 0	; 89
	db $00
	dw $0000
	db 0	; 90
	db $00
	dw $0000
	db 0	; 91
	db $00
	dw $0000
	db 0	; 92
	db $00
	dw $0000
	db 0	; 93
	db $00
	dw $0000
	db 0	; 94
	db $00
	dw $0000
	db 0	; 95
	db $00
	dw $0000
	db 0	; 96
	db $00
	dw $0000
	db 0	; 97
	db $00
	dw $0000
	db 0	; 98
	db $00
	dw $0000
	db 0	; 99
	db $00
	dw $0000
	db 0	; 100
	db $00
	dw $0000
	db 0	; 101
	db $00
	dw $0000
	db 0	; 102
	db $00
	dw $0000
	db 0	; 103
	db $00
	dw $0000
	db 0	; 104
	db $00
	dw $0000
	db 0	; 105
	db $00
	dw $0000
	db 0	; 106
	db $00
	dw $0000
	db 0	; 107
	db $00
	dw $0000
	db 0	; 108
	db $00
	dw $0000
	db 0	; 109
	db $00
	dw $0000
	db 0	; 110
	db $00
	dw $0000
	db 0	; 111
	db $00
	dw $0000
	db 0	; 112
	db $00
	dw $0000
	db 0	; 113
	db $00
	dw $0000
	db 0	; 114
	db $00
	dw $0000
	db 0	; 115

SECTION "PD sound driver", ROMX[$5000], BANK[$D0]

LOAD "PD sound driver (WRAM)", WRAMX[$D000], BANK[7]	; copied to bank 3, 4 or 7 (see doc)

SndJumpTable:
	jp SndJT_PlaySong	; a = song, c = ROM bank to map on return
	jp SndFrame	; once per frame; c = ROM bank to map on return
	jp SndStop	; stop everything; c = ROM bank to map on return

SndJT_PlaySong:
	call SndPlaySong
	ret

SndFrame:
	push bc
	call SndUpdate
	call SndDoSfxRequests
	pop bc
	ld a,c
	ld [wSndRomBank],a
	ld [$2000],a	; map the caller's bank back
	ret

SndStop:
	push bc
	call SndClearAll
	call SndInitRegs
	pop bc
	ld a,c
	ld [wSndRomBank],a
	ld [$2000],a
	ret

SndPlaySong:
	ld b,a
	push bc
	call SndClearAll
	pop bc
	push bc
	ld a,b
	call SndInitSong
	call SndInitRegs
	pop bc
	ld a,c
	ld [wSndRomBank],a
	ld [$2000],a
	ret

SndInitRegs:
	xor a
	ldh [rNR10],a
	ld a,$80
	ldh [rNR30],a
	ld a,$FF
	ldh [rNR52],a
	ld a,$77
	ldh [rNR50],a
	ld a,$FF
	ldh [rNR51],a
	ret

SndClearAll:
	call SndReset
	ret

SndDoSfxRequests:
	ld a,[wSfxRequest1]
	and a
	jr z,SndDoSfxRequests_2
	ld l,a
	call StartSfx1
	xor a
	ld [wSfxRequest1],a

SndDoSfxRequests_2:
	ld a,[wSfxRequest2]
	and a
	jr z,SndDoSfxRequests_3
	ld l,a
	call StartSfx2
	xor a
	ld [wSfxRequest2],a

SndDoSfxRequests_3:
	ld a,[wSfxRequest3]
	and a
	jr z,SndDoSfxRequests_4
	ld l,a
	call StartSfx3
	xor a
	ld [wSfxRequest3],a

SndDoSfxRequests_4:
	ld a,[wSfxRequest4]
	and a
	ret z
	ld l,a
	xor a
	ld [wSfxRequest4],a
	jp StartSfx4

StartSfx1:
	ld b,$DA

StartSfxCh:
	ld a,l
	call SndStartSfx
	ret

StartSfx2:
	ld b,$DB
	jr StartSfxCh

StartSfx3:
	ld b,$DC
	jr StartSfxCh

StartSfx4:
	ld b,$DD
	jr StartSfxCh

SndReset:
	xor a
	ldh [rNR52],a
	ld hl,wSfxRequest1
	ld [hl+],a
	ld [hl+],a
	ld [hl+],a
	ld [hl],a
	ld hl,wSndCh1
	call ClearPage
	ld hl,wSndCh2
	call ClearPage
	ld hl,wSndCh3
	call ClearPage
	ld hl,wSndCh4
	call ClearPage
	ret

ClearPage:
	ld d,$0F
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

SndDispatch_Unused:
	push bc	; not referenced
	ld c,l
	ld b,$00
	ld hl,SndDispatchTable_Unused
	add hl,bc
	call CallHL
	pop bc
	ld a,c
	ld [wSndRomBank],a
	ld [$2000],a
	ret

SndDispatchTable_Unused:
	jp SndInitSong
	jp SndUpdate

SndStartSfx:
	ld h,b	; b = channel page, a = SFX number (bit 0 is only a flag)
	ld l,CH_SFX_ON
	ld [hl],a	; CH_SFX_ON = number (nonzero = playing)
	ld l,a	; SFX number * 2 (no "and $FE" as in DKL2)
	ld h,$00
	add hl,hl
	ld a,BANK(TblSfx)	; the SFX are in bank $D1
	ld [wSndRomBank],a
	ld [$2000],a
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
Snd_D120:
	ld a,BANK(TblSfx)	; map the SFX bank
	ld [wSndRomBank],a
	ld [$2000],a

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
	ld a,BANK(TblSfx)	; TblSongTempo / TblSong are in bank $D1
	ld [wSndRomBank],a
	ld [$2000],a
	xor a
	ld b,a
	ld [wSndSweep],a
	ld [wSndTempoAcc],a
	ld hl,TblSongTempo
	add hl,bc
	ld a,[hl]
	ld [wSndTempo],a	; wSndTempo = TblSongTempo[a]
	ld l,c
	ld h,$00
	add hl,hl	; TblSong + 8 * a
	add hl,hl
	ld b,h	; TblSong + 12 * song
	ld c,l
	add hl,hl
	add hl,bc
	ld bc,TblSong
	add hl,bc
	ld e,l
	ld d,h
	ld h,HIGH(wSndCh1)

SndInitSong_Loop:
	ld l,CH_MUS_BANK	; CH_MUS_BANK, CH_MUS_PTR
	ld a,[de]
	inc de
	ld [hl+],a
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
	ld l,CH_UNUSED_2A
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
	call nz,Snd_D325
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call nz,Snd_D120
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
Snd_D325:
	ld l,CH_MUS_BANK	; map the channel's bank
	ld a,[hl]
	ld [wSndRomBank],a
	ld [$2000],a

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
	ld l,CH_VIB_DELAY	; vibrato delay: reloaded at every note (DKL2 writes it only)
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
	call Snd_D7C6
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
Snd_D7C6:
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

SndPad_D896:	; not referenced
	ds $6A, $00

TblSfxCmd:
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
ENDL

SECTION "PD music and SFX", ROMX[$4000], BANK[$D1]

TblSfx:
	dw SndSeq_Empty	; 0
	dw Sfx01	; 1
	dw Sfx02	; 2
	dw Sfx03	; 3
	dw Sfx04	; 4
	dw Sfx05	; 5
	dw Sfx06	; 6
	dw Sfx07	; 7
	dw Sfx08	; 8
	dw Sfx09	; 9
	dw Sfx10	; 10
	dw Sfx11	; 11
	dw Sfx12	; 12
	dw Sfx13	; 13
	dw Sfx14	; 14
	dw Sfx15	; 15
	dw Sfx16	; 16
	dw Sfx17	; 17
	dw Sfx18	; 18
	dw Sfx19	; 19
	dw Sfx20	; 20
	dw Sfx21	; 21
	dw Sfx22	; 22
	dw Sfx23	; 23
	dw Sfx24	; 24
	dw Sfx25	; 25
	dw Sfx26	; 26
	dw Sfx27	; 27
	dw Sfx28	; 28
	dw Sfx29	; 29
	dw Sfx30	; 30
	dw Sfx31	; 31
	dw Sfx32	; 32
	dw Sfx33	; 33

TblSongTempo:
	db $01, $01, $B0, $90, $7C

SndSeq_Empty:
	snd_end

TblSong:
	song_ch SndSeq_Empty2, SndSeq_Empty2, SndSeq_Empty2, SndSeq_Empty2	; 0
	song_ch SndSeq_Empty, SndSeq_Empty, SndSeq_Empty, SndSeq_Empty	; 1
	song_ch Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; 2
	song_ch Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; 3
	song_ch Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; 4

Sfx33:
	sfx_header $98, $80, $F1, $80
	note A_4, 1
	note E_5, 1
	note A_5, 1
	sfx_duty_env_len $80, $34, $80
	note E_5, 1
	note A_5, 2
	sfx_end

Sfx32:
	sfx_header $CF, $00, $68, $80
	note D_2, 48
	sfx_end

Sfx31:
	sfx_header $80, $00, $68, $80
	note C_5, 1
	sfx_end

Sfx30:
	sfx_header $B8, $00, $78, $80
	note NOISE_1, 3
	sfx_end

Sfx29:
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

Sfx28:
	sfx_header $80, $00, $F5, $80
	note NOISE_10, 1
	note NOISE_13, 1
	note NOISE_10, 1
	sfx_duty_env_len $00, $C5, $80
	note NOISE_10, 22
	sfx_duty_env_len $00, $37, $80
	note NOISE_10, 22
	sfx_end

Sfx27:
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

Sfx26:
	sfx_header $A0, $40, $F2, $80
	note E_2, 4
	sfx_duty_env_len $40, $74, $80
	note E_2, 2
	sfx_duty_env_len $40, $F2, $80
	note C_2, 4
	sfx_duty_env_len $40, $74, $80
	note C_2, 4
	sfx_end

Sfx25:
	sfx_header $78, $80, $F1, $80
	note C_6, 1
	sfx_duty_env_len $80, $27, $80
	note C_6, 2
	sfx_end

Sfx24:
	sfx_header $DC, $80, $F1, $80
	note C_6, 2
	note G_5, 2
	note C_6, 2
	note G_5, 2
	sfx_duty_env_len $80, $26, $80
	note C_6, 2
	note G_5, 2
	note C_6, 2
	note G_5, 2
	sfx_duty_env_len $80, $17, $80
	note C_6, 2
	note G_5, 2
	sfx_end

Sfx23:
	sfx_header $80, $40, $43, $80
	note C_6, 8
	sfx_duty_env_len $00, $27, $80
	note C_6, 12
	sfx_end

Sfx22:
	sfx_header $80, $80, $F1, $80
	note C_6, 8
	sfx_duty_env_len $80, $27, $80
	note C_6, 12
	sfx_end

Sfx21:
	sfx_header $DC, $80, $F1, $80
	note C_6, 2
	note G_5, 2
	note C_6, 2
	sfx_duty_env_len $80, $24, $80
	note C_6, 2
	note G_5, 2
	note C_6, 2
	sfx_duty_env_len $80, $13, $80
	note G_5, 2
	note C_6, 2
	sfx_end

Sfx20:
	sfx_header $78, $80, $F1, $80
	note C_6, 1
	note C_6, 1
	note C_6, 1
	sfx_duty_env_len $80, $27, $80
	note C_6, 1
	sfx_end

Sfx19:
	sfx_header $D8, $80, $F1, $80
	note G#5, 2
	sfx_duty_env_len $80, $18, $80
	note G#5, 6
	sfx_end

Sfx16:
	sfx_header $30, $80, $F5, $80
	note C_2, 8
	sfx_end

Sfx17:
	sfx_header $30, $80, $D5, $80
	note NOISE_2, 8
	sfx_end

Sfx18:
	sfx_header $30, $00, $F8, $80
	note NOISE_13, 1
	note NOISE_10, 1
	sfx_duty_env_len $00, $F2, $80
	note A_5, 4
	sfx_duty_env_len $00, $18, $80
	note NOISE_11, 8
	sfx_duty_env_len $00, $37, $80
	note A_5, 12
	sfx_end

Sfx14:
	sfx_header $F0, $80, $C5, $80
	note F_5, 6
	sfx_end

Sfx15:
	sfx_header $F0, $80, $27, $80
	rest 1
	note E_5, 6
	sfx_end

Sfx12:
	sfx_header $F0, $80, $C5, $80
	note E_5, 6
	sfx_end

Sfx13:
	sfx_header $F0, $80, $27, $80
	rest 1
	note D#5, 6
	sfx_end

Sfx10:
	sfx_header $F0, $80, $C5, $80
	note D#5, 6
	sfx_end

Sfx11:
	sfx_header $F0, $80, $27, $80
	rest 1
	note D_5, 6
	sfx_end

Sfx08:
	sfx_header $F0, $80, $C2, $80
	note D_5, 6
	sfx_end

Sfx09:
	sfx_header $F0, $80, $27, $80
	rest 1
	note C#5, 6
	sfx_end

Sfx06:
	sfx_header $A8, $80, $C7, $80
	note G#6, 4
	note C#6, 4
	note G#6, 4
	note C#6, 4
	note G#6, 4
	note C#6, 4
	note G#6, 4
	sfx_duty_env_len $80, $C5, $80
	note C#6, 4
	sfx_end

Sfx07:
	sfx_header $A8, $80, $38, $80
	note G_5, 2
	note G#5, 3
	note C_5, 1
	note C#5, 3
	note G_5, 1
	note G#5, 3
	note C_5, 1
	note C#5, 3
	note G_5, 1
	note G#5, 3
	note C_5, 1
	note C#5, 3
	note G_5, 1
	note G#5, 3
	note C_5, 1
	sfx_duty_env_len $80, $27, $80
	note C#5, 3
	sfx_end

Sfx04:
	sfx_header $98, $80, $C7, $80
	note C#5, 8
	note F#4, 8
	note C#5, 8
	note F#4, 8
	note C#5, 8
	note F#4, 8
	note C#5, 8
	sfx_duty_env_len $80, $C5, $80
	note F#4, 8
	sfx_end

Sfx05:
	sfx_header $98, $80, $28, $80
	rest 1
	note C_5, 2
	note C#5, 6
	note F_4, 2
	note F#4, 6
	note C_5, 2
	note C#5, 6
	note F_4, 2
	note F#4, 6
	note C_5, 2
	note C#5, 6
	note F_4, 2
	note F#4, 6
	note C_5, 2
	note C#5, 6
	note F_4, 2
	sfx_duty_env_len $80, $17, $80
	note F#4, 6
	sfx_end

Sfx03:
	sfx_header $80, $80, $F1, $80
	note A_4, 1
	note E_5, 1
	note A_5, 1
	sfx_duty_env_len $80, $34, $80
	note E_5, 1
	note A_5, 2
	sfx_end

Sfx02:
	sfx_header $80, $80, $F1, $80
	note A_4, 1
	note E_5, 1
	note A_5, 1
	sfx_duty_env_len $80, $34, $80
	note E_5, 1
	note A_5, 2
	sfx_end

Sfx01:
	sfx_header $FF, $80, $F1, $80
	note C_6, 3
	sfx_end

SndSeq_Empty2:
	snd_end

Song02_Ch1:
	snd_transpose_0
	snd_vibrato_delay $01, $02, $01, $06
	snd_duty25_env $A7
	note G_4, 60
	snd_duty25_env $A2
	note G_4, 6
	note F_4, 6
	note G_4, 12
	snd_duty25_env $A6
	note A#4, 24
	note G_4, 42
	snd_duty25_env $92
	note C_4, 6
	note C_4, 6
	note G_4, 6
	snd_duty25_env $A7
	note G_4, 60
	note G_4, 6
	note F_4, 6
	snd_duty25_env $92
	note G_4, 12
	snd_duty25_env $A7
	note A#4, 24
	note G_4, 60
	snd_duty25_env $92
	note A#4, 12
	note C_5, 12
	snd_duty25_env $A7
	note C#5, 36
	snd_duty25_env $92
	note C_5, 6
	note A#4, 6
	snd_duty25_env $A7
	note G_4, 60
	snd_duty25_env $92
	note G_4, 6
	note F_4, 6
	note G_4, 12
	snd_duty25_env $A7
	note G_4, 66
	snd_duty25_env $92
	note C_4, 6
	note C_4, 6
	note G_4, 6
	snd_duty25_env $A7
	note G_4, 84
	snd_duty25_env $92
	note G_4, 6
	note F_4, 6
	note G_4, 12
	snd_duty25_env $A7
	note G_4, 84
	snd_duty25_env $A7
	note C_5, 60
	snd_duty25_env $A2
	note C_5, 6
	note A#4, 6
	note C_5, 12
	snd_duty25_env $A6
	note D#5, 24
	note C_5, 42
	snd_duty25_env $92
	note G_4, 6
	note G_4, 6
	note C_5, 6
	snd_duty25_env $A7
	note C_5, 60
	note C_5, 6
	note A#4, 6
	snd_duty25_env $92
	note C_5, 12
	snd_duty25_env $A7
	note D#5, 24
	note C_5, 60
	snd_duty25_env $92
	note D#5, 12
	note F_5, 12
	snd_duty25_env $A7
	note F#5, 36
	snd_duty25_env $92
	note F_5, 6
	note D#5, 6
	snd_duty25_env $A7
	note C_5, 60
	snd_duty25_env $92
	note C_5, 6
	note A#4, 6
	note C_5, 12
	snd_duty25_env $A7
	note C_5, 66
	snd_duty25_env $92
	note G_4, 6
	note G_4, 6
	note C_5, 6
	snd_duty25_env $A7
	note C_5, 84
	snd_duty25_env $92
	note C_5, 6
	note A#4, 6
	note C_5, 12
	snd_duty25_env $A7
	note C_5, 84
	snd_call_1 Sub_441F
	snd_duty25_env $A5
	note C_5, 24
	snd_duty25_env $A7
	note G_5, 24
	snd_duty25_env $98
	note G_5, 36
	note C_5, 12
	snd_duty25_env $A2
	note D#5, 12
	note D_5, 12
	note D#5, 12
	note G_5, 12
	snd_duty25_env $98
	note F_5, 48
	snd_call_1 Sub_441F
	note C_5, 36
	note D#5, 12
	note F_5, 24
	note D#5, 12
	note D_5, 12
	note C_5, 96
	snd_vibrato_off
	rest 192
	rest 192
	rest 192
	rest 192
	snd_vibrato_delay $01, $02, $01, $06
	snd_call_1 Sub_443E
	note G#5, 24
	note B_5, 24
	note A#5, 24
	note F_5, 24
	note D_6, 24
	note F_5, 24
	snd_call_1 Sub_443E
	note B_5, 24
	note G#5, 24
	note A#5, 24
	note C_6, 24
	note D_6, 24
	note F_6, 24
	snd_vibrato_off
	snd_duty25_env $65
	snd_call_1 Sub_4455
	snd_call_1 Sub_4476
	snd_call_1 Sub_4455
	snd_call_1 Sub_4497
	snd_call_1 Sub_4455
	snd_call_1 Sub_4476
	snd_call_1 Sub_4455
	snd_call_1 Sub_4497
	snd_duty25_env $78
	snd_jump Song02_Ch1
	snd_end	; never reached

Sub_441F:
	snd_duty25_env $A5
	note C_5, 24
	snd_duty25_env $A7
	note G_5, 24
	snd_duty25_env $98
	note G_5, 36
	note C_5, 12
	snd_duty25_env $A2
	note D#5, 12
	note D_5, 12
	snd_duty25_env $A7
	note D#5, 24
	note D_5, 24
	note A#4, 24
	snd_duty25_env $98
	snd_ret

Sub_443E:
	snd_duty25_env $78
	note G#4, 36
	note A#4, 12
	note B_4, 24
	note D#5, 24
	note C_5, 24
	note F_5, 24
	note G_5, 24
	note G#5, 24
	note B_5, 36
	note A#5, 12
	snd_ret

Sub_4455:
	note B_3, 6
	note D#4, 6
	note G#4, 6
	note B_4, 6
	note D#5, 6
	note G#5, 6
	note B_5, 6
	note D#6, 6
	note G#6, 6
	note D#6, 6
	note B_5, 6
	note G#5, 6
	note D#5, 6
	note B_4, 6
	note G#4, 6
	note D#4, 6
	snd_ret

Sub_4476:
	note C_4, 6
	note F_4, 6
	note G#4, 6
	note C_5, 6
	note F_5, 6
	note G#5, 6
	note C_6, 6
	note F_6, 6
	note G#6, 6
	note F_6, 6
	note C_6, 6
	note G#5, 6
	note F_5, 6
	note C_5, 6
	note G#4, 6
	note F_4, 6
	snd_ret

Sub_4497:
	note D_4, 6
	note F_4, 6
	note A#4, 6
	note D_5, 6
	note F_5, 6
	note A#5, 6
	note D_6, 6
	note F_6, 6
	note A#6, 6
	note F_6, 6
	note D_6, 6
	note A#5, 6
	note F_5, 6
	note D_5, 6
	note A#4, 6
	note F_4, 6
	snd_ret

Song02_Ch2:
	snd_vibrato_delay $01, $02, $01, $08
	snd_transpose_0
	snd_duty12_env $A7
	note C_3, 60
	snd_duty12_env $A2
	note D_3, 6
	note D#3, 6
	note D_3, 12
	note C_3, 12
	snd_duty12_env $A6
	note G_3, 36
	note G#3, 24
	note F_3, 24
	note G_3, 24
	note D#3, 24
	note F_3, 24
	note D_3, 24
	snd_duty12_env $A2
	note D#3, 12
	note D_3, 12
	note C_3, 12
	snd_duty12_env $A7
	note B_2, 24
	note C_3, 48
	note C#3, 36
	snd_duty12_env $A2
	note C_3, 12
	note D#3, 12
	snd_duty12_env $A7
	note D_3, 6
	note C_3, 6
	snd_duty12_env $A6
	note G_3, 60
	snd_duty12_env $A7
	note C_4, 24
	snd_duty12_env $A2
	note G_3, 12
	snd_duty12_env $A7
	note A#3, 36
	snd_duty12_env $A2
	note G#3, 6
	note G_3, 6
	note G#3, 12
	note A#3, 12
	note G#3, 12
	note G_3, 12
	snd_duty12_env $A7
	note F_3, 12
	snd_duty12_env $A2
	note G_3, 12
	snd_duty12_env $A7
	note D#3, 36
	snd_duty12_env $A2
	note F_3, 12
	snd_duty12_env $A7
	note D_3, 12
	note D#3, 12
	note D_3, 6
	note C_3, 6
	note B_2, 12
	note C_3, 12
	snd_duty12_env $A2
	note G_2, 12
	snd_duty12_env $A7
	note C_3, 24
	note A#2, 36
	note G#2, 6
	note G_2, 6
	note G#2, 36
	note G_2, 24
	note C_3, 36
	note G_2, 36
	note G#2, 12
	note F#2, 24
	note G_2, 60
	snd_duty12_env $A2
	note C_3, 12
	snd_duty12_env $A7
	note C_3, 36
	note D_3, 6
	note D#3, 6
	snd_duty12_env $A2
	note D_3, 12
	note C_3, 12
	snd_duty12_env $A7
	note G_3, 36
	note G#3, 12
	snd_duty12_env $A2
	note G_3, 6
	note F_3, 6
	snd_duty12_env $A7
	note G_3, 24
	snd_duty12_env $A2
	note F_3, 6
	note D#3, 6
	snd_duty12_env $A7
	note F_3, 12
	snd_duty12_env $A2
	note D#3, 6
	note D_3, 6
	snd_duty12_env $A7
	note D#3, 12
	snd_duty12_env $A2
	note D_3, 6
	note C_3, 6
	note D_3, 12
	note C_3, 12
	snd_duty12_env $A7
	note B_2, 36
	note C_3, 12
	note G_2, 36
	snd_duty12_env $A2
	note F_2, 12
	note D#2, 12
	note D_2, 12
	snd_duty12_env $A7
	note C_2, 72
	snd_vibrato_off
	snd_vibrato_delay $01, $02, $01, $06
	snd_call_1 Sub_45E0
	snd_duty12_env $A5
	note G_4, 24
	snd_duty12_env $A7
	note D#5, 24
	snd_duty12_env $98
	note D#5, 36
	note G_4, 12
	snd_duty12_env $A2
	note C_5, 12
	note A#4, 12
	note C_5, 12
	note D#5, 12
	snd_duty12_env $98
	note C_5, 48
	snd_call_1 Sub_45E0
	note G#4, 36
	note C_5, 12
	note D_5, 24
	note C_5, 12
	note A#4, 12
	note G_4, 96
	snd_vibrato_off
	snd_call_6 Sub_45FF
	snd_jump Song02_Ch2
	snd_end	; never reached

Sub_45E0:
	snd_duty12_env $A5
	note G_4, 24
	snd_duty12_env $A7
	note D#5, 24
	snd_duty12_env $98
	note D#5, 36
	note G_4, 12
	snd_duty12_env $A2
	note C_5, 12
	note A#4, 12
	snd_duty12_env $A7
	note C_5, 24
	note A#4, 24
	note F_4, 24
	snd_duty12_env $98
	snd_ret

Sub_45FF:
	snd_call_2 Sub_460C
	snd_call_2 Sub_462D
	snd_call_2 Sub_460C
	snd_call_2 Sub_464E
	snd_ret

Sub_460C:
	snd_duty12_env $A1
	note G#3, 6
	snd_duty12_env $62
	note G#3, 6
	snd_duty12_env $A1
	note D#4, 6
	snd_duty12_env $62
	note D#4, 6
	snd_duty12_env $A1
	note B_3, 6
	snd_duty12_env $62
	note B_3, 6
	snd_duty12_env $A1
	note D#4, 6
	snd_duty12_env $62
	note D#4, 6
	snd_ret

Sub_462D:
	snd_duty12_env $A1
	note G#3, 6
	snd_duty12_env $62
	note G#3, 6
	snd_duty12_env $A1
	note F_4, 6
	snd_duty12_env $62
	note F_4, 6
	snd_duty12_env $A1
	note C_4, 6
	snd_duty12_env $62
	note C_4, 6
	snd_duty12_env $A1
	note F_4, 6
	snd_duty12_env $62
	note F_4, 6
	snd_ret

Sub_464E:
	snd_duty12_env $A1
	note A#3, 6
	snd_duty12_env $62
	note A#3, 6
	snd_duty12_env $A1
	note F_4, 6
	snd_duty12_env $62
	note F_4, 6
	snd_duty12_env $A1
	note D_4, 6
	snd_duty12_env $62
	note D_4, 6
	snd_duty12_env $A1
	note F_4, 6
	snd_duty12_env $62
	note F_4, 6
	snd_ret

Song02_Ch3:
	snd_transpose_0
	snd_duty_env_len $D1, $30, $40
	snd_wave $60
	snd_call 136, Sub_46A3
	snd_call_1 Sub_46A6
	snd_call_8 Sub_46A3
	note D#3, 12
	note D#3, 12
	note D#3, 12
	note D#3, 12
	note F_3, 12
	note F_3, 12
	note F_3, 12
	note F_3, 12
	snd_call_8 Sub_46A3
	snd_call_2 Sub_46A6
	snd_call_8 Sub_46A3
	snd_call_4 Sub_46B7
	snd_call 64, Sub_46D7
	snd_jump_back Song02_Ch3
	snd_end	; never reached

Sub_46A3:
	note C_3, 12
	snd_ret

Sub_46A6:
	note G#2, 12
	note G#2, 12
	note G#2, 12
	note G#2, 12
	note A#2, 12
	note A#2, 12
	note A#2, 12
	note A#2, 12
	snd_ret

Sub_46B7:
	snd_duty_env_len $91, $40, $40
	snd_call_1 Sub_46CE
	note F_2, 36
	note F_2, 24
	note F_2, 24
	note F_2, 12
	snd_call_2 Sub_46CE
	snd_duty_env_len $D1, $40, $40
	snd_ret

Sub_46CE:
	note G#2, 36
	note G#2, 24
	note G#2, 24
	note G#2, 12
	snd_ret

Sub_46D7:
	note G#2, 12
	snd_ret

Song02_Ch4:
	snd_transpose_0
	snd_call_1 Sub_46F6
	snd_call_1 Sub_4717
	snd_call_1 Sub_46F6
	snd_call_1 Sub_4717
	rest 192
	rest 192
	rest 192
	rest 192
	snd_call 24, Sub_4754
	snd_jump_back Song02_Ch4
	snd_end	; never reached

Sub_46F6:
	snd_env $62
	snd_call_1 Sub_470C
	rest 12
	note NOISE_5, 12
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 12
	note NOISE_5, 36
	note NOISE_5, 6
	note NOISE_5, 6
	snd_ret

Sub_470C:
	note NOISE_5, 36
	note NOISE_5, 12
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 36
	snd_ret

Sub_4717:
	snd_env $62
	snd_call_1 Sub_470C
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 36
	note NOISE_5, 12
	note NOISE_5, 18
	note NOISE_5, 6
	note NOISE_5, 36
	note NOISE_5, 12
	note NOISE_5, 60
	note NOISE_5, 12
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 12
	note NOISE_5, 36
	note NOISE_5, 12
	snd_call_1 Sub_470C
	rest 12
	note NOISE_5, 12
	note NOISE_5, 6
	note NOISE_5, 6
	note NOISE_5, 12
	note NOISE_5, 18
	note NOISE_5, 6
	note NOISE_5, 12
	note NOISE_5, 12
	snd_ret

Sub_4754:
	snd_env $81
	note B_5, 24
	snd_env $62
	note NOISE_5, 12
	snd_env $81
	note B_5, 24
	note B_5, 12
	snd_env $62
	note NOISE_5, 12
	snd_env $81
	note B_5, 12
	snd_ret

Song03_Ch1:
	snd_transpose_0
	snd_vibrato_delay $01, $02, $01, $04
	snd_duty50_env $68
	snd_call_1 Sub_479D
	rest 12
	note B_4, 12
	snd_call_1 Sub_479D
	rest 216
	rest 192
	snd_transpose_add $F4
	snd_duty25_env $68
	snd_call_1 Sub_47B4
	note C_6, 96
	snd_call_1 Sub_47B4
	note D#6, 96
	note E_5, 48
	rest 132
	snd_transpose_add $0C
	snd_vibrato_off
	snd_duty50_env $68
	note B_4, 12
	snd_jump_back Song03_Ch1
	snd_end	; never reached

Sub_479D:
	note E_5, 48
	note G_5, 48
	note F#5, 48
	note D_5, 42
	note B_4, 6
	note C_5, 48
	note G_5, 48
	note A_5, 48
	note F#5, 24
	note D_5, 24
	note E_5, 168
	snd_ret

Sub_47B4:
	note E_5, 36
	note F#5, 12
	note G_5, 36
	note A_5, 12
	note A#5, 84
	note C_6, 12
	note B_5, 72
	note D_6, 24
	snd_ret

Song03_Ch2:
	rest 192
	rest 192
	rest 192
	snd_transpose_0
	snd_duty50_env $58
	snd_vibrato_delay $01, $02, $02, $04
	note E_3, 60
	note B_2, 12
	note E_3, 24
	note D_3, 48
	note F#3, 60
	note E_3, 12
	note B_3, 36
	note E_3, 12
	note B_3, 18
	note C_4, 6
	note B_3, 36
	note G_3, 12
	note A_3, 72
	note F#3, 72
	note G_3, 96
	snd_vibrato_off
	snd_duty50_env $57
	snd_call_1 Sub_481E
	snd_call_1 Sub_4831
	snd_call_1 Sub_481E
	snd_call_1 Sub_4844
	snd_call_1 Sub_481E
	snd_call_1 Sub_4831
	snd_call_1 Sub_481E
	snd_call_1 Sub_4844
	snd_call_1 Sub_481E
	snd_call_1 Sub_4831
	snd_call_1 Sub_481E
	snd_call_1 Sub_4844
	snd_call_4 Sub_4857
	snd_jump_back Song03_Ch2
	snd_end	; never reached

Sub_481E:
	snd_call_4 Sub_482A
	note E_3, 6
	note B_3, 6
	note E_3, 6
	note E_4, 6
	snd_ret

Sub_482A:
	note E_3, 6
	note B_3, 6
	note E_4, 6
	snd_ret

Sub_4831:
	snd_call_4 Sub_483D
	note G_3, 6
	note D_4, 6
	note G_3, 6
	note G_4, 6
	snd_ret

Sub_483D:
	note G_3, 6
	note D_4, 6
	note G_4, 6
	snd_ret

Sub_4844:
	snd_call_4 Sub_4850
	note C_3, 6
	note G_3, 6
	note C_3, 6
	note C_4, 6
	snd_ret

Sub_4850:
	note C_3, 6
	note G_3, 6
	note C_4, 6
	snd_ret

Sub_4857:
	note E_3, 6
	note B_3, 6
	note E_4, 6
	note E_3, 30
	snd_ret

Song03_Ch3:
	snd_transpose_0
	snd_duty_env_len $91, $30, $40
	snd_wave $60
	snd_call_1 Sub_48A0
	snd_call_1 Sub_48BB
	snd_call_2 Sub_48D4
	snd_call_1 Sub_48A0
	snd_call_1 Sub_48BB
	snd_call_2 Sub_48D4
	snd_duty_env_len $A1, $30, $40
	snd_call_1 Sub_48E0
	snd_call_1 Sub_490D
	snd_call_1 Sub_48E0
	snd_call_1 Sub_490D
	snd_call_1 Sub_48E0
	snd_call_1 Sub_490D
	snd_duty_env_len $91, $30, $40
	snd_call_1 Sub_48B0
	rest 24
	snd_call_1 Sub_48B0
	rest 24
	snd_jump_back Song03_Ch3
	snd_end	; never reached

Sub_48A0:
	snd_call_1 Sub_48B0
	rest 24
	note D_3, 18
	note D_3, 12
	note A_2, 6
	note B_2, 6
	note D_3, 54
	snd_ret

Sub_48B0:
	note E_2, 18
	note E_2, 12
	note B_2, 6
	note D_3, 6
	note E_3, 30
	snd_ret

Sub_48BB:
	note E_2, 18
	note E_2, 12
	note E_3, 6
	note D_3, 6
	note E_3, 54
	note F#3, 18
	note F#3, 18
	note F#3, 6
	note D_3, 36
	note B_2, 6
	note D_3, 6
	note B_2, 6
	snd_ret

Sub_48D4:
	snd_call_1 Sub_48B0
	rest 6
	note B_2, 6
	note D_3, 6
	note B_2, 6
	snd_ret

Sub_48E0:
	snd_call_1 Sub_48FC
	note B_2, 6
	note G_2, 18
	note G_2, 12
	note D_3, 6
	note G_2, 6
	note D_3, 6
	note G_3, 18
	note G_2, 6
	note D_3, 6
	note G_2, 6
	note G_3, 6
	note G_2, 6
	snd_ret

Sub_48FC:
	note E_2, 18
	note E_2, 12
	note B_2, 6
	note B_3, 6
	note B_2, 6
	note E_3, 30
	note B_2, 6
	note B_3, 6
	snd_ret

Sub_490D:
	snd_call_1 Sub_48FC
	note E_3, 6
	note C_3, 18
	note C_3, 12
	note G_2, 6
	note G_3, 6
	note G_2, 6
	note C_3, 18
	note G_2, 6
	note C_3, 6
	note G_2, 6
	note G_3, 6
	note G_2, 6
	snd_ret

Song03_Ch4:
	snd_transpose_0
	snd_call 26, Sub_4931
	snd_jump_back Song03_Ch4
	snd_end	; never reached

Sub_4931:
	snd_env $81
	note B_5, 18
	note B_5, 6
	snd_env $62
	note NOISE_5, 6
	snd_env $17
	note NOISE_5, 6
	snd_env $81
	note B_5, 6
	note B_5, 30
	snd_env $53
	note NOISE_5, 12
	snd_env $26
	note NOISE_5, 6
	snd_env $17
	note NOISE_5, 6
	snd_ret

Song04_Ch1:
	snd_transpose_0
	snd_duty50_env $A7
	snd_vibrato_delay $01, $03, $01, $04
	snd_call_2 Sub_499B
	snd_call_1 Sub_49C4
	rest 96
	snd_call_2 Sub_499B
	snd_call_1 Sub_49C4
	snd_vibrato_off
	rest 96
	snd_vibrato_delay $01, $02, $01, $06
	snd_call_1 Sub_49D3
	snd_call_1 Sub_49EA
	snd_call_1 Sub_49D3
	snd_call_1 Sub_49EA
	snd_vibrato_off
	snd_vibrato_delay $01, $03, $01, $04
	snd_call_2 Sub_499B
	snd_call_1 Sub_49C4
	rest 192
	rest 192
	rest 96
	snd_vibrato_off
	snd_vibrato_delay $01, $03, $02, $02
	snd_call_2 Sub_49F0
	snd_vibrato_off
	snd_jump_back Song04_Ch1
	snd_end	; never reached

Sub_499B:
	snd_duty50_env $A7
	note C_6, 12
	snd_duty50_env $A2
	note G_5, 6
	snd_duty50_env $A7
	note A#5, 12
	note G#5, 3
	note G_5, 3
	snd_duty50_env $A2
	note G#5, 6
	note D#5, 6
	snd_duty50_env $A7
	note G_5, 12
	snd_duty50_env $A2
	note D_5, 6
	snd_duty50_env $A7
	note F_5, 12
	note D#5, 3
	note D_5, 3
	note C_5, 12
	snd_ret

Sub_49C4:
	snd_duty50_env $98
	note C_5, 18
	note D#5, 18
	note D#5, 18
	note F_5, 18
	note D_5, 24
	note C_5, 96
	snd_ret

Sub_49D3:
	snd_call_1 Sub_49DB
	note C_5, 18
	note G_4, 78
	snd_ret

Sub_49DB:
	snd_duty50_env $68
	note C_5, 18
	note A#4, 18
	note C#5, 18
	note A#4, 18
	note C_5, 12
	note C#5, 12
	snd_ret

Sub_49EA:
	snd_call_1 Sub_49DB
	note C_5, 96
	snd_ret

Sub_49F0:
	snd_duty50_env $98
	note C_4, 24
	note D_4, 24
	note D#4, 24
	note G_4, 24
	note C_5, 24
	note D_5, 24
	note D#5, 24
	note B_4, 24
	note C_5, 24
	note G_4, 24
	note D#4, 24
	note D_4, 24
	note C_4, 24
	note G_4, 24
	note F#4, 24
	note C#4, 24
	snd_ret

Song04_Ch2:
	snd_transpose_0
	rest 96
	rest 96
	rest 18
	snd_vibrato_delay $01, $03, $01, $04
	snd_call_1 Sub_4A5A
	snd_call_2 Sub_4A8F
	note C_4, 18
	snd_call_1 Sub_4A5A
	snd_vibrato_off
	snd_call_1 Sub_4AB8
	snd_call_1 Sub_4AFF
	snd_call_1 Sub_4AB8
	snd_call_1 Sub_4AFF
	snd_vibrato_delay $01, $03, $01, $04
	snd_call_2 Sub_4A8F
	note C_4, 18
	snd_call_1 Sub_4A5A
	snd_vibrato_off
	snd_call_1 Sub_4B1F
	snd_call_1 Sub_4B46
	snd_call_1 Sub_4B1F
	snd_call_1 Sub_4B46
	snd_call_1 Sub_4B1F
	snd_call_1 Sub_4B46
	snd_jump_back Song04_Ch2
	snd_end	; never reached

Sub_4A5A:
	snd_vibrato_delay $01, $02, $01, $04
	snd_duty12_env $88
	note C_5, 18
	note G#4, 36
	note A#4, 24
	snd_vibrato_off
	snd_call_2 Sub_4A6E
	snd_duty12_env $A8
	snd_ret

Sub_4A6E:
	snd_duty12_env $A2
	rest 6
	note C_3, 6
	note G_3, 6
	note C_3, 6
	note C_4, 6
	note C_3, 12
	note C_3, 6
	note G_3, 6
	note C_3, 6
	note C_4, 6
	note C_3, 6
	note F#3, 6
	note C_3, 6
	note F#3, 6
	note G_3, 6
	snd_ret

Sub_4A8F:
	snd_duty25_env $A7
	note C_5, 12
	snd_duty25_env $A1
	note G_4, 6
	snd_duty25_env $A7
	note A#4, 12
	note G#4, 3
	note G_4, 3
	snd_duty25_env $A1
	note G#4, 6
	note D#4, 6
	snd_duty25_env $A7
	note G_4, 12
	snd_duty25_env $A1
	note D_4, 6
	snd_duty25_env $A7
	note F_4, 12
	note D#4, 3
	note D_4, 3
	note C_4, 12
	snd_ret

Sub_4AB8:
	snd_duty50_env $A2
	snd_call_1 Sub_4ADA
	note G_3, 6
	note G_2, 6
	note G_3, 6
	note G_2, 6
	note G_3, 6
	note G_2, 6
	note D_3, 6
	note G_2, 6
	note G_3, 6
	note G_2, 6
	note C#3, 6
	note G_2, 6
	note C#3, 6
	note D_3, 6
	snd_ret

Sub_4ADA:
	note G_3, 6
	note C_3, 6
	note G_3, 6
	note A#2, 6
	note F_3, 6
	note A#2, 6
	note G#3, 6
	note C#3, 6
	note G#3, 6
	note A#2, 6
	note F_3, 6
	note A#2, 6
	note G_3, 6
	note C_3, 6
	note G#3, 6
	note C#3, 6
	note G_3, 6
	note C_3, 6
	snd_ret

Sub_4AFF:
	snd_call_1 Sub_4ADA
	note G_3, 6
	note C_3, 6
	note C_4, 6
	note C_3, 6
	note C_4, 6
	note C_3, 6
	note G_3, 6
	note C_3, 6
	note C_4, 6
	note C_3, 6
	note F#3, 6
	note C_3, 6
	note F#3, 6
	note G_3, 6
	snd_ret

Sub_4B1F:
	snd_duty50_env $C2
	snd_call_3 Sub_4B35
	note G#3, 6
	note B_2, 6
	note D#3, 6
	note B_2, 6
	note G#3, 6
	note B_2, 6
	note B_3, 6
	note B_2, 6
	snd_ret

Sub_4B35:
	note G_3, 6
	note C_3, 6
	note G#3, 6
	note C_3, 6
	note G_3, 6
	note C_3, 6
	note F_3, 6
	note C_3, 6
	snd_ret

Sub_4B46:
	snd_call_3 Sub_4B35
	note F#3, 6
	note A#2, 6
	note C#3, 6
	note A#2, 6
	note F#3, 6
	note A#2, 6
	note A#3, 6
	note A#2, 6
	snd_ret

Song04_Ch3:
	snd_transpose_12
	snd_duty_env_len $D8, $30, $40
	snd_wave $60
	snd_call 160, Sub_4B9E
	snd_call_1 Sub_4BA1
	snd_call_1 Sub_4BE6
	snd_call_1 Sub_4BA1
	snd_call_1 Sub_4BE6
	snd_call 104, Sub_4B9E
	snd_call_1 Sub_4C04
	snd_call 24, Sub_4B9E
	snd_call_1 Sub_4C15
	snd_call 24, Sub_4B9E
	snd_call_1 Sub_4C04
	snd_call 24, Sub_4B9E
	snd_call_1 Sub_4C15
	snd_call 24, Sub_4B9E
	snd_call_1 Sub_4C04
	snd_call 24, Sub_4B9E
	snd_call_1 Sub_4C15
	snd_jump_back Song04_Ch3
	snd_end	; never reached

Sub_4B9E:
	note C_2, 6
	snd_ret

Sub_4BA1:
	snd_call_1 Sub_4BBF
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	note G_2, 6
	snd_ret

Sub_4BBF:
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note A#2, 6
	note A#2, 6
	note A#2, 6
	note C#3, 6
	note C#3, 6
	note C#3, 6
	note A#2, 6
	note A#2, 6
	note A#2, 6
	note C_3, 6
	note C_3, 6
	note C#3, 6
	note C#3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	snd_ret

Sub_4BE6:
	snd_call_1 Sub_4BBF
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	note C_3, 6
	snd_ret

Sub_4C04:
	note G#2, 6
	note G#2, 6
	note G#2, 6
	note G#2, 6
	note G#2, 6
	note G#2, 6
	note G#2, 6
	note G#2, 6
	snd_ret

Sub_4C15:
	note F#2, 6
	note F#2, 6
	note F#2, 6
	note F#2, 6
	note F#2, 6
	note F#2, 6
	note F#2, 6
	note F#2, 6
	snd_ret

Song04_Ch4:
	snd_transpose_0

Loop_4C27:
	snd_call_1 Sub_4C2D
	snd_jump_back Loop_4C27
	snd_end	; never reached

Sub_4C2D:
	snd_env $B1
	note B_5, 6
	snd_env $52
	note B_5, 6
	snd_env $72
	note NOISE_5, 6
	snd_env $25
	note NOISE_5, 6
	snd_ret

