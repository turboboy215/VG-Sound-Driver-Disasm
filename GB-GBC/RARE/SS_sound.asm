; Sneaky Snakes - sound driver and data (Rare)
; Bank 5 $4000-$7BFB
; Assembles byte-identical to the ROM (see Rare_SoundEngine_Family.md, "Rebuilding").

INCLUDE "SS_ram.inc"
INCLUDE "rare_notes.inc"
INCLUDE "SS_macros.inc"

SECTION "Sneaky Snakes sound 1", ROMX[$4000], BANK[$05]

; Entry points (called from bank 0)
SndJumpTable:
	jp SndLoadWave
	jp SndInitSong
	jp SndUpdate
	jp SndWriteRegs
	jp SndStartSfx_Ch1
	jp SndStartSfx_Ch2
	jp SndStartSfx_Ch3
	jp SndStartSfx_Ch4

; SFX pointers, indexed by number / 2
TblSfx:
	dw Sfx00	; SFX number 0
	dw Sfx01	; SFX number 2
	dw Sfx02	; SFX number 4
	dw Sfx03	; SFX number 6
	dw Sfx04	; SFX number 8
	dw Sfx05	; SFX number 10
	dw Sfx06	; SFX number 12
	dw Sfx07	; SFX number 14
	dw Sfx08	; SFX number 16
	dw Sfx09	; SFX number 18
	dw Sfx0A	; SFX number 20
	dw Sfx0B	; SFX number 22
	dw Sfx0C	; SFX number 24
	dw Sfx0D	; SFX number 26
	dw Sfx0E	; SFX number 28
	dw Sfx0F	; SFX number 30
	dw Sfx10	; SFX number 32
	dw Sfx11	; SFX number 34
	dw Sfx12	; SFX number 36
	dw $DA33	; SFX number 38 (not a ROM pointer)
	dw Sfx14	; SFX number 40
	dw Sfx15	; SFX number 42
	dw Sfx16	; SFX number 44
	dw Sfx17	; SFX number 46
	dw Sfx18	; SFX number 48
	dw Sfx19	; SFX number 50
	dw Sfx1A	; SFX number 52

Sfx00:
	sfx_header $C0, $F0, $41	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_step $F, $755
	sfx_step $F, $7AA
	sfx_end

Sfx0D:
	sfx_header $C0, $F0, $49	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $050
	sfx_step $F, $040
	sfx_step $E, $030
	sfx_step $D, $020
	sfx_step $9, $010
	sfx_step $5, $000
	sfx_step $3, $000
	sfx_step $2, $000
	sfx_step $1, $000
	sfx_step $1, $000
	sfx_end

Sfx01:
	sfx_header $C0, $F0, $45	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $060
	sfx_step $F, $050
	sfx_step $F, $040
	sfx_step $E, $030
	sfx_step $D, $020
	sfx_step $9, $010
	sfx_step $5, $000
	sfx_step $3, $000
	sfx_step $2, $000
	sfx_step $1, $000
	sfx_step $1, $000
	sfx_end

Sfx02:
	sfx_header $00, $F8, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $478
	sfx_step $7, $700
	sfx_step $4, $000
	sfx_step $1, $000
	sfx_end

Sfx03:
	sfx_header $C0, $F0, $03	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $8, $200
	sfx_step $F, $300
	sfx_step $C, $300
	sfx_step $7, $300
	sfx_step $5, $300
	sfx_step $3, $300
	sfx_step $1, $300
	sfx_end

Sfx04:
	sfx_header $80, $F9, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $5, $5C0
	sfx_step $3, $540
	sfx_step $5, $5C0
	sfx_step $9, $5C0
	sfx_step $4, $540
	sfx_step $A, $5C0
	sfx_step $D, $600
	sfx_step $8, $580
	sfx_step $E, $600
	sfx_step $F, $600
	sfx_step $6, $5B0
	sfx_step $8, $610
	sfx_step $4, $5E0
	sfx_end

Sfx05:
	sfx_header $80, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $760
	sfx_step $C, $760
	sfx_step $8, $760
	sfx_step $6, $760
	sfx_step $5, $760
	sfx_step $4, $760
	sfx_step $3, $760
	sfx_step $2, $760
	sfx_step $2, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_step $1, $760
	sfx_end

SfxUnused_40F2:
	sfx_header $00, $F1, $0D	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $7AF
	sfx_end

Sfx06:
	sfx_header $40, $F0, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $1, $220
	sfx_step $3, $240
	sfx_step $6, $280
	sfx_step $A, $300
	sfx_step $C, $380
	sfx_step $F, $400
	sfx_step $F, $480
	sfx_step $F, $500
	sfx_step $F, $580
	sfx_step $F, $600
	sfx_step $F, $680
	sfx_step $F, $700
	sfx_step $F, $740
	sfx_end

Sfx07:
	sfx_header $40, $F0, $03	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $1, $000
	sfx_step $3, $000
	sfx_step $F, $000
	sfx_end

SfxUnused_4120:
	sfx_header $40, $F0, $0A	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $200
	sfx_step $C, $1F0
	sfx_step $7, $1E0
	sfx_step $3, $1D0
	sfx_step $2, $1C0
	sfx_step $1, $1B0
	sfx_end

Sfx09:
	sfx_header $00, $00, $02	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $031
	sfx_step $D, $032
	sfx_step $B, $033
	sfx_step $9, $034
	sfx_step $7, $035
	sfx_step $5, $036
	sfx_step $3, $047
	sfx_end

SfxUnused_4142:
	sfx_header $40, $0F, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $680
	sfx_step $F, $700
	sfx_step $F, $740
	sfx_step $F, $680
	sfx_step $F, $700
	sfx_step $F, $740
	sfx_step $F, $680
	sfx_step $F, $700
	sfx_step $F, $740
	sfx_step $F, $680
	sfx_step $F, $700
	sfx_step $F, $740
	sfx_end

Sfx0C:
	sfx_header $80, $00, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $180
	sfx_step $F, $240
	sfx_step $F, $380
	sfx_step $E, $400
	sfx_step $E, $440
	sfx_step $D, $480
	sfx_step $C, $4C0
	sfx_step $B, $500
	sfx_step $A, $530
	sfx_step $9, $560
	sfx_step $8, $580
	sfx_step $7, $5A0
	sfx_step $6, $5C0
	sfx_step $5, $5D0
	sfx_step $4, $5E0
	sfx_step $1, $5E8
	sfx_end

Sfx0E:
	sfx_header $80, $F0, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $100
	sfx_step $F, $108
	sfx_step $F, $110
	sfx_step $F, $118
	sfx_step $F, $220
	sfx_step $E, $228
	sfx_step $E, $230
	sfx_step $D, $238
	sfx_step $D, $280
	sfx_step $C, $288
	sfx_step $C, $400
	sfx_step $B, $490
	sfx_step $A, $520
	sfx_step $9, $520
	sfx_step $8, $520
	sfx_step $7, $520
	sfx_step $6, $520
	sfx_step $1, $520
	sfx_end

Sfx0F:
	sfx_header $C0, $F0, $03	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $088
	sfx_step $8, $098
	sfx_step $4, $046
	sfx_step $2, $047
	sfx_step $0, $040
	sfx_step $F, $060
	sfx_step $E, $050
	sfx_step $D, $040
	sfx_step $C, $030
	sfx_step $B, $020
	sfx_step $A, $010
	sfx_step $9, $000
	sfx_step $8, $000
	sfx_step $7, $000
	sfx_step $6, $000
	sfx_step $5, $000
	sfx_step $4, $000
	sfx_step $3, $000
	sfx_step $2, $000
	sfx_step $1, $000
	sfx_end

Sfx08:
	sfx_header $80, $F0, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $C, $700
	sfx_step $A, $711
	sfx_step $8, $722
	sfx_step $4, $733
	sfx_step $4, $744
	sfx_step $8, $755
	sfx_step $A, $766
	sfx_step $C, $777
	sfx_step $F, $777
	sfx_step $C, $777
	sfx_step $A, $766
	sfx_step $8, $755
	sfx_step $4, $744
	sfx_step $4, $733
	sfx_step $8, $722
	sfx_step $A, $711
	sfx_step $C, $700
	sfx_step $F, $700
	sfx_end

Sfx0A:
	sfx_header $00, $F0, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $6FF
	sfx_step $F, $6DD
	sfx_step $F, $6BB
	sfx_step $F, $699
	sfx_step $F, $677
	sfx_step $F, $655
	sfx_step $F, $633
	sfx_step $F, $611
	sfx_step $E, $5FF
	sfx_step $E, $5DD
	sfx_step $D, $5BB
	sfx_step $D, $599
	sfx_step $C, $577
	sfx_step $C, $555
	sfx_step $B, $533
	sfx_step $B, $511
	sfx_step $A, $4FF
	sfx_step $A, $4DD
	sfx_step $9, $4BB
	sfx_step $9, $499
	sfx_step $8, $477
	sfx_step $8, $455
	sfx_step $7, $433
	sfx_step $7, $411
	sfx_step $6, $3FF
	sfx_step $6, $3DD
	sfx_step $5, $3BB
	sfx_step $5, $399
	sfx_step $4, $377
	sfx_step $4, $355
	sfx_step $3, $333
	sfx_step $3, $311
	sfx_step $2, $2FF
	sfx_step $2, $2DD
	sfx_step $2, $2BB
	sfx_step $1, $299
	sfx_step $1, $277
	sfx_step $0, $255
	sfx_step $1, $233
	sfx_step $0, $211
	sfx_step $1, $1FF
	sfx_end

Sfx0B:
	sfx_header $80, $F0, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $1, $300
	sfx_step $3, $380
	sfx_step $5, $400
	sfx_step $7, $480
	sfx_step $9, $500
	sfx_step $B, $580
	sfx_step $D, $600
	sfx_step $F, $680
	sfx_step $1, $320
	sfx_step $3, $3A0
	sfx_step $5, $420
	sfx_step $7, $4A0
	sfx_step $9, $520
	sfx_step $B, $5A0
	sfx_step $D, $620
	sfx_step $F, $6A0
	sfx_step $1, $340
	sfx_step $3, $3C0
	sfx_step $5, $440
	sfx_step $7, $4C0
	sfx_step $9, $540
	sfx_step $B, $5C0
	sfx_step $D, $640
	sfx_step $F, $6C0
	sfx_step $1, $360
	sfx_step $2, $3E0
	sfx_step $3, $460
	sfx_step $4, $4E0
	sfx_step $6, $560
	sfx_step $8, $5E0
	sfx_step $A, $660
	sfx_step $C, $6E0
	sfx_step $1, $380
	sfx_step $2, $400
	sfx_step $3, $480
	sfx_step $4, $500
	sfx_step $5, $580
	sfx_step $6, $600
	sfx_step $7, $680
	sfx_step $8, $700
	sfx_step $1, $3A0
	sfx_step $1, $420
	sfx_step $2, $4A0
	sfx_step $2, $520
	sfx_step $3, $5A0
	sfx_step $3, $620
	sfx_step $4, $6A0
	sfx_step $4, $720
	sfx_step $1, $3C0
	sfx_step $1, $440
	sfx_step $1, $4C0
	sfx_step $1, $540
	sfx_step $1, $5C0
	sfx_step $1, $640
	sfx_step $1, $6C0
	sfx_step $1, $740
	sfx_end

SfxUnused_42C8:
	sfx_header $C0, $F0, $44	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $0, $000
	sfx_end

Sfx10:
	sfx_header $C0, $F0, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $068
	sfx_step $4, $023
	sfx_step $2, $000
	sfx_end

Sfx11:
	sfx_header $80, $C7, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $220
	sfx_step $F, $320
	sfx_step $F, $420
	sfx_step $E, $520
	sfx_step $D, $5A0
	sfx_step $C, $620
	sfx_step $B, $640
	sfx_step $8, $660
	sfx_step $4, $700
	sfx_step $2, $720
	sfx_step $1, $720
	sfx_end

Sfx12:
	sfx_header $80, $C7, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $2, $200
	sfx_step $3, $200
	sfx_step $5, $300
	sfx_step $6, $400
	sfx_step $8, $500
	sfx_step $C, $600
	sfx_step $F, $680
	sfx_step $F, $6F0
	sfx_end

Sfx14:
	sfx_header $80, $C7, $40	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $780
	sfx_step $F, $7C0
	sfx_step $F, $780
	sfx_step $F, $7C0
	sfx_step $F, $780
	sfx_step $C, $790
	sfx_step $C, $7D0
	sfx_step $C, $790
	sfx_step $C, $7D0
	sfx_step $C, $790
	sfx_step $8, $7A0
	sfx_step $8, $7E0
	sfx_step $8, $7A0
	sfx_step $8, $7E0
	sfx_step $8, $7A0
	sfx_step $4, $7B0
	sfx_step $4, $7E8
	sfx_step $4, $7B0
	sfx_step $4, $7E8
	sfx_step $4, $7E8
	sfx_step $2, $7C0
	sfx_step $2, $7E8
	sfx_step $2, $7C0
	sfx_step $2, $7E8
	sfx_step $2, $7C0
	sfx_end

Sfx17:
	sfx_header $C0, $F0, $02	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $088
	sfx_step $E, $098
	sfx_step $D, $043
	sfx_step $C, $044
	sfx_step $A, $045
	sfx_step $9, $046
	sfx_step $8, $047
	sfx_step $F, $060
	sfx_step $E, $050
	sfx_step $D, $040
	sfx_step $C, $030
	sfx_step $B, $020
	sfx_step $A, $010
	sfx_step $9, $000
	sfx_step $8, $000
	sfx_step $7, $000
	sfx_step $6, $000
	sfx_step $5, $000
	sfx_step $4, $000
	sfx_step $3, $000
	sfx_step $2, $000
	sfx_step $1, $000
	sfx_end

Sfx16:
	sfx_header $80, $C7, $01	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $1, $067
	sfx_step $2, $066
	sfx_step $4, $065
	sfx_step $6, $064
	sfx_step $8, $063
	sfx_step $9, $057
	sfx_step $A, $056
	sfx_step $B, $055
	sfx_step $C, $054
	sfx_step $D, $053
	sfx_step $E, $047
	sfx_step $F, $046
	sfx_step $F, $045
	sfx_step $F, $044
	sfx_step $F, $043
	sfx_step $F, $037
	sfx_step $F, $036
	sfx_step $F, $035
	sfx_step $F, $034
	sfx_step $F, $033
	sfx_step $F, $027
	sfx_step $F, $026
	sfx_step $F, $025
	sfx_step $F, $024
	sfx_step $F, $023
	sfx_step $F, $017
	sfx_step $F, $016
	sfx_step $F, $015
	sfx_step $F, $014
	sfx_step $F, $013
	sfx_step $F, $007
	sfx_step $F, $006
	sfx_step $F, $005
	sfx_step $F, $004
	sfx_step $F, $003
	sfx_step $F, $003
	sfx_step $F, $002
	sfx_step $E, $002
	sfx_step $D, $002
	sfx_step $C, $001
	sfx_step $B, $001
	sfx_step $A, $001
	sfx_step $9, $001
	sfx_step $8, $000
	sfx_step $6, $000
	sfx_step $4, $000
	sfx_step $2, $000
	sfx_step $1, $000
	sfx_end

Sfx15:
	sfx_header $80, $C7, $00	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $000
	sfx_step $F, $001
	sfx_step $F, $002
	sfx_step $F, $003
	sfx_step $F, $004
	sfx_step $F, $005
	sfx_step $F, $006
	sfx_step $F, $007
	sfx_step $F, $013
	sfx_step $F, $014
	sfx_step $F, $015
	sfx_step $F, $016
	sfx_step $F, $017
	sfx_step $F, $023
	sfx_step $F, $024
	sfx_step $F, $025
	sfx_step $F, $026
	sfx_step $F, $027
	sfx_step $F, $033
	sfx_step $F, $034
	sfx_step $F, $035
	sfx_step $F, $036
	sfx_step $F, $037
	sfx_step $F, $043
	sfx_step $E, $044
	sfx_step $D, $045
	sfx_step $C, $046
	sfx_step $B, $047
	sfx_step $A, $053
	sfx_step $9, $054
	sfx_step $8, $055
	sfx_step $7, $056
	sfx_step $6, $057
	sfx_step $5, $063
	sfx_step $4, $064
	sfx_step $3, $065
	sfx_step $2, $066
	sfx_step $1, $067
	sfx_end

Sfx19:
	sfx_header $80, $00, $0F	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_end

Sfx18:
	sfx_header $40, $00, $08	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $F, $72D
	sfx_step $F, $730
	sfx_step $D, $72D
	sfx_step $A, $72A
	sfx_step $8, $727
	sfx_step $6, $724
	sfx_step $4, $721
	sfx_step $2, $71E
	sfx_step $1, $71B
	sfx_end

Sfx1A:
	sfx_header $00, $C7, $42	; NRx1, NRx2, NRx4 bit 6 | speed
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $0, $000
	sfx_step $F, $7D8
	sfx_step $C, $7D8
	sfx_step $8, $7D8
	sfx_step $6, $7D8
	sfx_step $5, $7D8
	sfx_step $4, $7D8
	sfx_step $3, $7D8
	sfx_step $2, $7D8
	sfx_step $2, $7D8
	sfx_step $1, $7D8
	sfx_step $1, $7D8
	sfx_step $1, $7D8
	sfx_step $1, $7D8
	sfx_step $1, $7D8
	sfx_step $1, $7D8
	sfx_end

; Once per frame, after SndUpdate: write each channel's changed registers from its output image
; (CH_REG_MASK bits 0-3 = NRx1-NRx4; the trigger byte is ORed into NRx4)
SndWriteRegs:
	ld de,rNR11
	ld h,HIGH(wSndCh1)

Snd_449B:
	ld l,CH_REG_MASK
	ld c,[hl]
	ld [hl],$00
	inc l
	rr c
	jr nc,Snd_44A7
	ld a,[hl]
	ld [de],a

Snd_44A7:
	inc de
	inc l
	rr c
	jr nc,Snd_44AF
	ld a,[hl]
	ld [de],a

Snd_44AF:
	inc de
	inc l
	rr c
	jr nc,Snd_44B7
	ld a,[hl]
	ld [de],a

Snd_44B7:
	inc de
	inc l
	rr c
	jr nc,Snd_44C3
	ld a,[hl]
	inc l
	or [hl]
	ld [hl],$00
	ld [de],a

Snd_44C3:
	inc de
	inc de
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,Snd_449B
	ret

; a = song: set the tempo from TblSongTempo and the four channel pointers from TblSong
SndInitSong:
	ld c,a
	ld b,$00
	ld hl,TblSongTempo
	add hl,bc
	xor a
	ld [wSndTempoAcc],a
	ld a,[hl]
	ld [wSndTempo],a
	ld l,c
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	ld bc,TblSong
	add hl,bc
	ld e,l
	ld d,h
	ld h,HIGH(wSndCh1)

SndInitSong_Loop:
	ld l,CH_MUS_PTR
	ld a,[de]
	inc de
	ld [hli],a
	ld a,[de]
	inc de
	ld [hli],a
	ld a,$01
	ld l,CH_MUS_ON
	ld [hl],a
	ld l,CH_MUS_LEN
	ld [hl],a
	xor a
	ld l,CH_FIX_LEN
	ld [hl],a
	ld l,CH_UNUSED_0D
	ld [hl],a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_TRANSPOSE
	ld [hl],a
	inc h
	ld a,h
	cp HIGH(wSndCh4) + 1
	jr c,SndInitSong_Loop
	ret

SndStartSfx_Ch1:
	ld b,HIGH(wSndCh1)
	jr SndStartSfx

SndStartSfx_Ch2:
	ld b,HIGH(wSndCh2)
	jr SndStartSfx

SndStartSfx_Ch3:
	ld b,HIGH(wSndCh3)
	jr SndStartSfx

SndStartSfx_Ch4:
	ld b,HIGH(wSndCh4)

; b = channel page, a = SFX number: start the SFX unless the channel plays a higher number
SndStartSfx:
	ld h,b
	ld l,CH_SFX_ON
	cp [hl]
	jr c,Snd_454A
	ld [hl],a
	and $FE
	ld l,a
	ld h,$00
	ld de,TblSfx
	add hl,de
	ld e,[hl]
	inc hl
	ld d,[hl]
	ld h,b
	ld l,CH_OUT_NRX1
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	inc l
	ld a,[de]
	and $40
	ld [hl],a
	ld l,CH_SFX_TIMER
	ld a,[de]
	and $0F
	ld [hl],a

Snd_4544:
	inc de
	ld l,CH_SFX_PTR
	ld [hl],e
	inc l
	ld [hl],d

Snd_454A:
	ret

; h = channel page: advance the SFX (it has priority: while it plays, the music writes no registers)
SfxUpdate:
	ld l,CH_SFX_TIMER
	ld a,[hl]
	sub $10
	jr c,SfxStep
	ld [hl],a
	ret

SfxStep:
	add a,a
	add a,a
	add a,a
	add a,a
	or [hl]
	ld [hl],a
	ld l,CH_SFX_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	cp $FF
	jr nz,SfxStep_Note
	ld l,CH_SFX_ON
	ld [hl],$00

; Volume 0 (DAC off) and a retrigger on the next register write
SilenceChannel:
	ld l,CH_OUT_NRX2
	ld [hl],$00
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F
	ret

SfxStep_Note:
	and $F0
	jr z,SfxStep_Freq
	ld c,a
	ld l,CH_OUT_NRX2
	ld a,[hl]
	and $0F
	or c
	ld [hl],a
	ld l,CH_OUT_TRIG
	set 7,[hl]
	ld l,CH_REG_MASK
	ld [hl],$0F

SfxStep_Freq:
	ld a,[de]
	and $0F
	ld c,a
	ld l,CH_OUT_NRX4
	ld a,[hl]
	and $F0
	or c
	ld [hl],a
	inc de
	dec l
	ld a,[de]
	ld [hl],a
	ld l,CH_REG_MASK
	set 0,[hl]
	set 1,[hl]
	jp Snd_4544

; Once per frame: add the tempo to the accumulator (a carry is a music tick), then update the four channels
SndUpdate:
	ld a,[wSndTempoAcc]
	ld e,a
	ld a,[wSndTempo]
	add a,e
	ld [wSndTempoAcc],a
	rra
	ld [wSndTick],a
	ld a,$00
	ld [wSndChIdx],a

SndUpdate_ChLoop:
	ld a,[wSndChIdx]
	add a,HIGH(wSndCh1)
	ld h,a
	ld l,CH_MUS_ON
	ld a,[hl]
	and a
	call nz,MusUpdate
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call nz,SfxUpdate
	ld a,[wSndChIdx]
	inc a
	ld [wSndChIdx],a
	cp $04
	jr c,SndUpdate_ChLoop
	ret

; h = channel page: on a tick, count down the note length and read the next notes and commands;
; between ticks, run the slide and the vibrato
MusUpdate:
	ld a,[wSndTick]
	cp $80
	jr c,MusEffects
	ld l,CH_MUS_LEN
	dec [hl]
	ret nz
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

MusUpdate_Read:
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e
	cp $80
	jr nc,Snd_45F7
	call MusCommand
	jr MusUpdate_Read

Snd_45F7:
	jr z,MusRest
	ld l,CH_TRANSPOSE
	add a,[hl]
	add a,a
	add a,LOW(TblPeriod)
	ld e,a
	ld a,$00
	adc a,HIGH(TblPeriod)
	ld d,a
	ld a,[de]
	ld l,CH_FREQ_LO
	ld [hl],a
	inc de
	ld l,CH_FREQ_HI
	ld a,[hl]
	and $40
	ld [hl],a
	ld a,[de]
	or [hl]
	ld [hl],a
	ld l,CH_VOL_SET
	ld a,[hl]
	dec l
	ld [hl],a

MusNote_Output:
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call z,MusTrigger
	ld l,CH_VIB_LEN
	ld a,[hl]
	srl a
	adc a,$00
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_FIX_LEN
	ld a,[hl]
	and a
	jr nz,Snd_4639
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ld a,[de]
	inc de
	ld [hl],d
	dec l
	ld [hl],e

Snd_4639:
	ld l,CH_MUS_LEN
	ld [hl],a
	ret

MusRest:
	ld l,CH_VOL
	ld [hl],$00
	jr MusNote_Output

MusEffects:
	call MusSlide
	call MusVibrato
	ld l,CH_SFX_ON
	ld a,[hl]
	and a
	call z,MusCopyRegs
	ret

; Slide (the one-note pitch bend set by snd_slide)
MusSlide:
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	and a
	jr z,Snd_469B
	ld l,CH_SLIDE_DELAY
	ld a,[hl]
	and a
	jr z,Snd_4660
	dec [hl]
	jr nz,Snd_469B

Snd_4660:
	ld l,CH_SLIDE_TIMER
	dec [hl]
	jr nz,Snd_469B
	ld l,CH_SLIDE_SPEED
	ld a,[hl]
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	ld l,CH_SLIDE_COUNT
	dec [hl]
	jr nz,Snd_4674
	ld l,CH_SLIDE_SPEED
	ld [hl],$00

Snd_4674:
	ld c,$FF
	ld l,CH_SLIDE_REV
	ld a,[hl]
	and a
	jr z,Snd_4683
	dec [hl]
	ld l,CH_SLIDE_STEP
	xor a
	sub [hl]
	jr Snd_4686

Snd_4683:
	ld l,CH_SLIDE_STEP
	ld a,[hl]

Snd_4686:
	bit 7,a
	jr nz,Snd_468B
	inc c

Snd_468B:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hl],a
	inc l
	ld a,[hl]
	adc a,c
	and $07
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]

Snd_469B:
	ret

; Vibrato: a triangle of CH_VIB_LEN steps of CH_VIB_STEP, one step every CH_VIB_SPEED frames
MusVibrato:
	ld l,CH_VIB_LEN
	ld a,[hl]
	and a
	jr z,Snd_46D4
	ld l,CH_VIB_TIMER
	dec [hl]
	jr nz,Snd_46D4
	inc l
	ld a,[hl]
	dec l
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,[hl]
	ld b,$00
	bit 7,a
	jr z,Snd_46B5
	dec b

Snd_46B5:
	ld l,CH_FREQ_LO
	add a,[hl]
	ld [hl],a
	inc l
	ld a,[hl]
	adc a,b
	ld [hl],a
	ld l,CH_REG_MASK
	set 2,[hl]
	set 3,[hl]
	ld l,CH_VIB_COUNT
	dec [hl]
	jr nz,Snd_46D4
	ld l,CH_VIB_LEN
	ld a,[hl]
	ld l,CH_VIB_COUNT
	ld [hl],a
	ld l,CH_VIB_STEP
	ld a,$00
	sub [hl]
	ld [hl],a

Snd_46D4:
	ret

; Mark all four registers for writing and retrigger the channel, then copy the image
MusTrigger:
	ld l,CH_OUT_TRIG
	ld [hl],$80
	ld l,CH_REG_MASK
	ld [hl],$0F

; Copy NRx1-NRx4 to the output image; NRx2 = (envelope & $0F) | volume, bit 3 cleared at volume 0
MusCopyRegs:
	ld l,CH_VOL
	ld c,[hl]
	ld l,CH_NRX1
	ld d,h
	ld e,CH_OUT_NRX1
	ld a,[hli]
	ld [de],a
	inc de
	ld b,$0F
	ld a,c
	and a
	jr nz,Snd_46F0
	res 3,b

Snd_46F0:
	ld a,[hl]
	and b
	or c
	ld [de],a
	inc l
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	ret

; a = command: call its handler from TblMusCmd with de = the music pointer
MusCommand:
	ld b,h
	ld l,a
	ld h,$00
	add hl,hl
	ld de,TblMusCmd
	add hl,de
	ld a,[hl]
	inc hl
	ld h,[hl]
	ld l,a
	push hl
	ld h,b
	ld l,CH_MUS_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	ret

; Music command handlers
TblMusCmd:
	dw MusCmd_End	; $00 snd_end
	dw MusCmd_Jump	; $01 snd_jump
	dw MusCmd_Wave	; $02 snd_wave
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
	dw MusCmd_Slide	; $0E snd_slide
	dw MusCmd_SlideDown	; $0F snd_slide_down
	dw MusCmd_Vol	; $10 snd_vol
	dw MusCmd_Tempo	; $11 snd_tempo
	dw MusCmd_TempoAdd	; $12 snd_tempo_add
	dw MusCmd_Transpose	; $13 snd_transpose
	dw MusCmd_TransposeAdd	; $14 snd_transpose_add
	dw MusCmd_TransposeAll	; $15 snd_transpose_all
	dw MusCmd_VibratoDelay	; $16 snd_vibrato_delay
	dw MusCmd_Duty25Env23	; $17 snd_duty25_env23
	dw MusCmd_Duty25Env82	; $18 snd_duty25_env82
	dw MusCmd_Duty50Env92	; $19 snd_duty50_env92
	dw MusCmd_Duty25Env73	; $1A snd_duty25_env73

MusCmd_Sweep:
	ld a,[de]
	ldh [rNR10],a
	jp MusCmd_Next

MusCmd_Slide:
	call ReadSlideArgs
	jr Snd_4757

MusCmd_SlideDown:
	call ReadSlideArgs
	dec a
	cpl

Snd_4757:
	ld l,CH_SLIDE_STEP
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_REV
	ld [hl],a
	jp MusCmd_Next

; Read delay, speed, count of snd_slide; returns a = step
ReadSlideArgs:
	ld a,[de]
	ld l,CH_SLIDE_DELAY
	ld [hl],a
	inc de
	ld a,[de]
	inc a
	ld l,CH_SLIDE_SPEED
	ld [hl],a
	ld l,CH_SLIDE_TIMER
	ld [hl],a
	inc de
	ld a,[de]
	ld l,CH_SLIDE_COUNT
	ld [hl],a
	inc de
	ld a,[de]
	ret

MusCmd_Wave:
	ld a,[de]
	push de
	push hl
	call SndLoadWave
	pop hl
	pop de
	jp MusCmd_Next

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

; b = the channel's NR51 mask from TblPanMask, a = its complement
GetPanMask:
	ld a,h
	sub HIGH(wSndCh1)
	add a,LOW(TblPanMask)
	ld e,a
	ld a,$00
	adc a,HIGH(TblPanMask)
	ld d,a
	ld a,[de]
	ld b,a
	cpl
	ret

; NR51 mask per channel (the bits it clears)
TblPanMask:
	db $EE, $DD, $BB, $77

MusCmd_End:
	ld l,CH_MUS_ON
	ld [hl],$00
	call SilenceChannel
	inc sp
	inc sp
	ret

MusCmd_Jump:
	dec l
	ld a,[de]
	ld [hl],a
	inc l
	inc de
	ld a,[de]
	ld [hl],a
	ret

MusCmd_DutyEnvLen:
	ld l,CH_NRX1
	ld a,[de]
	ld [hl],a
	inc de
	inc l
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

; Skip one argument byte, then store the music pointer
MusCmd_Next:
	inc de

MusCmd_Store:
	ld l,CH_MUS_PTR
	ld [hl],e
	inc l
	ld [hl],d
	ret

MusCmd_Call:
	ld l,CH_CALL_COUNT
	ld a,[de]
	ld [hl],a
	inc de
	ld l,CH_CALL_PTR
	ld [hl],e
	inc l
	ld [hl],d

MusCall_Jump:
	ld l,CH_MUS_PTR
	ld a,[de]
	ld [hl],a
	inc de
	inc l
	ld a,[de]
	ld [hl],a
	ret

MusCmd_Ret:
	ld l,CH_CALL_COUNT
	dec [hl]
	jr z,Snd_47FB
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	jp MusCall_Jump

Snd_47FB:
	ld l,CH_CALL_PTR
	ld e,[hl]
	inc l
	ld d,[hl]
	inc de
	jp MusCmd_Next

MusCmd_Length:
	ld a,[de]
	ld l,CH_FIX_LEN
	ld [hl],a
	jp MusCmd_Next

MusCmd_LengthOff:
	ld l,CH_FIX_LEN
	ld [hl],$00
	ret

MusCmd_VibratoDelay:
	call ReadVibratoArgs
	inc de
	ld a,[de]
	ld l,CH_VIB_TIMER
	ld [hl],a
	jp MusCmd_Next

MusCmd_Vibrato:
	call ReadVibratoArgs
	jp MusCmd_Next

; Read the three snd_vibrato arguments
ReadVibratoArgs:
	ld l,CH_VIB_LEN
	ld a,[de]
	ld [hl],a
	ld l,CH_VIB_COUNT
	srl a
	ld [hl],a
	inc de
	ld l,CH_VIB_TIMER
	ld a,[de]
	ld [hl],a
	inc l
	ld [hl],a
	inc de
	ld l,CH_VIB_STEP
	ld a,[de]
	dec a
	cpl
	ld [hl],a
	ret

MusCmd_VibratoOff:
	ld l,CH_VIB_LEN
	ld [hl],$00
	ret

MusCmd_Vol:
	ld l,CH_VOL_SET
	ld a,[de]
	add a,a
	add a,a
	add a,a
	add a,a
	ld [hl],a
	jp MusCmd_Next

MusCmd_Tempo:
	ld c,$00

SetTempo:
	ld a,[de]
	add a,c
	ld [wSndTempo],a
	jp MusCmd_Next

MusCmd_TempoAdd:
	ld a,[wSndTempo]
	ld c,a
	jr SetTempo

MusCmd_Transpose:
	ld l,CH_TRANSPOSE
	ld a,[de]
	ld [hl],a
	jp MusCmd_Next

MusCmd_TransposeAdd:
	ld l,CH_TRANSPOSE
	ld a,[de]
	add a,[hl]
	ld [hl],a
	jp MusCmd_Next

MusCmd_TransposeAll:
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
	jp MusCmd_Next

MusCmd_Duty25Env23:
	ld l,CH_NRX1
	ld [hl],$40
	inc l
	ld a,$23
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld a,$80
	and $40
	ld [hl],a
	jp MusCmd_Store

MusCmd_Duty25Env82:
	ld l,CH_NRX1
	ld [hl],$40
	inc l
	ld a,$82
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld a,$80
	and $40
	ld [hl],a
	jp MusCmd_Store

MusCmd_Duty50Env92:
	ld l,CH_NRX1
	ld [hl],$80
	inc l
	ld a,$92
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld a,$80
	and $40
	ld [hl],a
	jp MusCmd_Store

MusCmd_Duty25Env73:
	ld l,CH_NRX1
	ld [hl],$40
	inc l
	ld a,$73
	ld [hl],a
	and $F0
	ld l,CH_VOL_SET
	ld [hl],a
	ld l,CH_FREQ_HI
	ld a,$80
	and $40
	ld [hl],a
	jp MusCmd_Store

TblPeriod:
	; indexed by note - $80; $C1-$CF are noise presets for channel 4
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

; a = wave number: copy 16 bytes of TblWave to the wave RAM
SndLoadWave:
	ld l,a
	ld h,$00
	add hl,hl
	add hl,hl
	add hl,hl
	add hl,hl
	ld de,TblWave
	add hl,de
	ld de,_AUD3WAVERAM
	ld bc,$0010
	xor a
	ldh [rNR30],a
	call Snd_498F
	ld a,$80
	ldh [rNR30],a
	ret

Snd_498F:
	ld a,[hli]
	ld [de],a
	inc de
	dec bc
	ld a,b
	or c
	jr nz,Snd_498F
	ret

TblWave:
	db $01, $23, $45, $67, $89, $AB, $CD, $EF, $FE, $DC, $BA, $98, $76, $54, $32, $10	; 0
	db $02, $46, $8A, $CE, $EC, $A8, $64, $20, $02, $46, $8A, $CE, $EC, $A8, $64, $20	; 1
	db $00, $00, $00, $00, $00, $00, $00, $00, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF	; 2
	db $00, $00, $00, $00, $FF, $FF, $FF, $FF, $00, $00, $00, $00, $FF, $FF, $FF, $FF	; 3
	db $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF, $00, $00, $FF, $FF	; 4
	db $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00, $FF, $00	; 5
	db $00, $11, $22, $33, $44, $55, $66, $77, $88, $99, $AA, $BB, $CC, $DD, $EE, $FF	; 6
	db $FF, $EE, $DD, $CC, $BB, $AA, $99, $88, $77, $66, $55, $44, $33, $22, $11, $00	; 7
	db $FF, $00, $EE, $11, $DD, $22, $CC, $33, $BB, $44, $AA, $55, $99, $66, $88, $77	; 8

TblSongTempo:
	db $58	; song 0
	db $7A	; song 1
	db $82	; song 2
	db $C0	; song 3
	db $A0	; song 4
	db $8A	; song 5
	db $A0	; song 6
	db $DA	; song 7
	db $80	; song 8
	db $9A	; song 9
	db $8A	; song 10
	db $7A	; song 11
	db $AA	; song 12
	db $8A	; song 13
	db $7C	; song 14

; Four channel pointers per song
TblSong:
	dw Song00_Ch1, Song00_Ch1, Song00_Ch1, Song00_Ch1	; song 0
	dw Song01_Ch1, Song01_Ch2, Song01_Ch3, Song01_Ch4	; song 1
	dw Song02_Ch1, Song02_Ch2, Song02_Ch3, Song02_Ch4	; song 2
	dw Song03_Ch1, Song03_Ch2, Song03_Ch3, Song03_Ch4	; song 3
	dw Song04_Ch1, Song04_Ch2, Song04_Ch3, Song04_Ch4	; song 4
	dw Song00_Ch1, Song00_Ch1, Song00_Ch1, Song00_Ch1	; song 5
	dw Song06_Ch1, Song06_Ch2, Song06_Ch3, Song06_Ch4	; song 6
	dw Song00_Ch1, Song00_Ch1, Song00_Ch1, Song00_Ch1	; song 7
	dw Song08_Ch1, Song08_Ch2, Song08_Ch3, Song08_Ch4	; song 8
	dw Song09_Ch1, Song09_Ch2, Song09_Ch3, Song09_Ch4	; song 9
	dw Song0A_Ch1, Song0A_Ch2, Song0A_Ch3, Song0A_Ch4	; song 10
	dw Song0B_Ch1, Song0B_Ch2, Song0B_Ch3, Song0B_Ch4	; song 11
	dw Song0C_Ch1, Song0C_Ch2, Song0C_Ch3, Song0C_Ch4	; song 12
	dw Song0D_Ch1, Song0D_Ch2, Song0D_Ch3, Song0D_Ch4	; song 13
	dw Song0E_Ch1, Song0E_Ch2, Song00_Ch1, Song00_Ch1	; song 14

Song00_Ch1:
	snd_end

Song01_Ch1:
	snd_duty_env_len $00, $A1, $80
	snd_vibrato_delay 2, 0, 2, 4
	note G#5, 2
	note A_5, 2
	snd_length 4
	note A#5
	note A_5
	note G_5
	note E_5
	note C_5
	note B_4
	note A#4
	note G_4
	note A#4
	note B_4
	note D_5
	snd_length_off
	snd_length 2
	note F_5
	note D_5
	note B_4
	note G_4
	note F_5
	note D_5
	note B_4
	note G_4
	note F_5
	note D_5
	snd_length_off
	snd_duty_env_len $80, $82, $80
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	snd_duty_env_len $00, $A1, $80
	note G#3, 4
	note A_3, 4
	note C_4, 4
	snd_duty_env_len $80, $82, $80
	note D#4, 4
	note D#4, 8
	note D#4, 4
	note D#4, 8
	note D#4, 4
	snd_duty_env_len $D0, $7A, $80
	note D#4, 6
	note E_4, 6
	note F_4, 6
	note F#4, 6
	note G_4, 6
	note G#4, 6
	snd_tempo_add 48

Song01_4B18:
	snd_call 2, Song01_4CAA
	snd_call 1, Song01_4C36
	snd_call 2, Song01_4BFD
	snd_call 1, Song01_4C36
	snd_call 4, Song01_4BD4
	snd_call 1, Song01_4B33
	snd_jump Song01_4B18

Song01_4B33:
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_duty25_env23
	note D_4, 8
	note D_4, 4
	snd_duty25_env82
	note D_4, 8
	note D_4, 4
	snd_ret

Song01_4BD4:
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_duty25_env23
	note C_4, 8
	note C_4, 4
	snd_duty25_env82
	note C_4, 8
	note C_4, 4
	snd_ret

Song01_4BFD:
	snd_duty_env_len $40, $92, $80
	note C_4, 8
	note C_4, 12
	note C_4, 12
	note C_4, 4
	note A_3, 8
	note G_3, 4
	note C_4, 8
	note C_4, 12
	note C_4, 12
	note C_4, 4
	note D#4, 8
	note E_4, 4
	note C_4, 8
	note C_4, 12
	note C_4, 12
	note C_4, 4
	note A_3, 8
	note G_3, 4
	note A#4, 8
	note A_4, 4
	note G_4, 8
	note E_4, 4
	note A#4, 8
	note A_4, 4
	note G_4, 8
	note E_4, 4
	snd_ret

Song01_4C36:
	snd_duty50_env92
	note D_5, 12
	note D_5, 12
	note D_5, 8
	snd_duty_env_len $40, $92, $80
	note A#3, 4
	note B_3, 8
	note D_4, 4
	snd_duty50_env92
	note C_5, 8
	note C_5, 12
	note C_5, 4
	note C_5, 8
	snd_duty_env_len $40, $92, $80
	note G#3, 4
	note A_3, 8
	note C_4, 4
	snd_duty50_env92
	note D_5, 12
	note D_5, 12
	note D_5, 8
	snd_duty_env_len $40, $92, $80
	note A#3, 4
	note B_3, 8
	note D_4, 4
	snd_duty_env_len $00, $A1, $80
	note G_5, 8
	note F_5, 4
	note D#5, 8
	note C_5, 4
	note A#4, 8
	note G_4, 4
	note F_4, 8
	note D#4, 4
	snd_duty50_env92
	note C_5, 12
	note C_5, 12
	note C_5, 8
	snd_duty_env_len $D0, $A2, $80
	note F_4, 4
	note D#4, 8
	note C_4, 4
	note A#3, 8
	note B_3, 4
	note D_4, 8
	snd_length 2
	note F_4
	note D_4
	note B_3
	note G_3
	note F_4
	note D_4
	note B_3
	note G_3
	note F_4
	note D_4
	note B_3
	note G_3
	snd_length_off
	note F_4, 2
	note D_4, 2
	snd_ret

Song01_4CAA:
	snd_duty50_env92
	note C_5, 12
	note C_5, 12
	note C_5, 24
	snd_duty_env_len $40, $92, $80
	note C_4, 8
	note C_4, 12
	note C_4, 12
	note C_4, 4
	note A_3, 8
	note G_3, 4
	note C_4, 20
	snd_duty_env_len $D0, $77, $80
	note D#4, 4
	note E_4, 12
	note G_4, 12
	snd_duty_env_len $40, $92, $80
	note C_4, 8
	note D#4, 4
	note E_4, 8
	note G_4, 12
	note G_4, 12
	note G_4, 4
	snd_ret

Song01_Ch2:
	rest 3
	snd_pan_left
	snd_duty_env_len $00, $63, $80
	snd_vibrato_delay 2, 0, 2, 4
	note G#5, 2
	note A_5, 2
	snd_length 4
	note A#5
	note A_5
	note G_5
	note E_5
	note C_5
	note B_4
	note A#4
	note G_4
	note A#4
	note B_4
	note D_5
	snd_length_off
	snd_length 2
	note F_5
	note D_5
	note B_4
	note G_4
	note F_5
	note D_5
	note B_4
	note G_4
	snd_length_off
	note F_5, 1
	snd_pan_both
	snd_duty_env_len $80, $82, $80
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 8
	note A_3, 4
	snd_duty_env_len $00, $63, $80
	snd_pan_right
	rest 3
	note G#3, 4
	note A_3, 4
	note C_4, 1
	snd_pan_both
	snd_duty_env_len $80, $82, $80
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 8
	note A_3, 4
	snd_duty_env_len $D0, $7A, $80
	snd_length 6
	note A_3
	note A#3
	note B_3
	note C_4
	note C#4
	note D_4
	snd_length_off

Song01_4D49:
	snd_call 1, Song01_4FCD
	snd_call 1, Song01_4F47
	snd_call 1, Song01_4EA6
	snd_call 1, Song01_4F47
	snd_call 1, Song01_4E05
	snd_call 1, Song01_4D64
	snd_jump Song01_4D49

Song01_4D64:
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_duty25_env23
	note B_3, 8
	note B_3, 4
	snd_duty25_env82
	note B_3, 8
	note B_3, 4
	snd_ret

Song01_4E05:
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note A_3, 8
	note A_3, 4
	snd_duty25_env82
	note A_3, 8
	note A_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_duty25_env23
	note G_3, 8
	note G_3, 4
	snd_duty25_env82
	note G_3, 8
	note G_3, 4
	snd_ret

Song01_4EA6:
	snd_duty_env_len $40, $92, $80
	note G_3, 8
	note G_3, 12
	note G_3, 12
	note G_3, 7
	snd_duty_env_len $40, $54, $80
	note A_3, 8
	note G_3, 1
	snd_duty_env_len $40, $92, $80
	note G_3, 8
	note G_3, 12
	note G_3, 12
	note G_3, 7
	snd_duty_env_len $40, $54, $80
	note D#4, 8
	note E_4, 1
	snd_duty_env_len $40, $92, $80
	note G_3, 8
	note G_3, 12
	note G_3, 12
	note G_3, 7
	snd_duty_env_len $40, $54, $80
	note A_3, 8
	note G_3, 1
	snd_duty_env_len $40, $92, $80
	note F_4, 8
	note F_4, 4
	note E_4, 8
	note C_4, 4
	note F_4, 8
	note F_4, 4
	note E_4, 8
	note C_4, 4
	snd_duty_env_len $40, $92, $80
	note A_3, 8
	note A_3, 12
	note A_3, 12
	note A_3, 7
	snd_duty_env_len $40, $54, $80
	note A_3, 8
	note G_3, 1
	snd_duty_env_len $40, $92, $80
	note A_3, 8
	note A_3, 12
	note A_3, 12
	note A_3, 7
	snd_duty_env_len $40, $54, $80
	note D#4, 8
	note E_4, 1
	snd_duty_env_len $40, $92, $80
	note G_3, 8
	note G_3, 12
	note G_3, 12
	note G_3, 7
	snd_duty_env_len $40, $54, $80
	note A_3, 8
	note G_3, 1
	snd_duty_env_len $40, $92, $80
	note F_4, 8
	note F_4, 4
	note E_4, 8
	note C_4, 4
	note F_4, 8
	note F_4, 4
	note E_4, 8
	note C_4, 4
	snd_ret

Song01_4F47:
	snd_duty50_env92
	note B_4, 12
	note B_4, 12
	note B_4, 8
	snd_duty_env_len $40, $53, $80
	snd_pan_right
	rest 3
	note A#3, 4
	note B_3, 8
	note D_4, 1
	snd_pan_both
	snd_duty50_env92
	note A_4, 8
	note A_4, 12
	note A_4, 4
	note A_4, 8
	snd_duty_env_len $40, $53, $80
	rest 3
	snd_pan_left
	note G#3, 4
	note A_3, 8
	note C_4, 1
	snd_pan_both
	snd_duty50_env92
	note B_4, 12
	note B_4, 12
	note B_4, 8
	snd_duty_env_len $40, $53, $80
	snd_pan_right
	rest 3
	note A#3, 4
	note B_3, 8
	note D_4, 1
	snd_pan_both
	snd_duty_env_len $00, $53, $80
	snd_pan_left
	rest 3
	note G_5, 8
	note F_5, 4
	note D#5, 8
	note C_5, 4
	note A#4, 8
	note G_4, 4
	note F_4, 8
	note D#4, 1
	snd_pan_both
	snd_duty50_env92
	note G_4, 12
	note G_4, 12
	note G_4, 8
	snd_duty_env_len $D0, $52, $80
	snd_pan_right
	rest 3
	note F_4, 4
	note D#4, 8
	note C_4, 4
	note A#3, 8
	note B_3, 4
	note D_4, 8
	snd_length 2
	note F_4
	note D_4
	note B_3
	note G_3
	note F_4
	note D_4
	note B_3
	note G_3
	note F_4
	note D_4
	note B_3
	note G_3
	snd_length_off
	note F_4, 1
	snd_pan_both
	snd_ret

Song01_4FCD:
	snd_duty50_env92
	note G_4, 12
	note G_4, 12
	note G_4, 24
	snd_duty_env_len $40, $92, $80
	note G_3, 8
	note G_3, 12
	note G_3, 12
	note G_3, 4
	snd_duty_env_len $40, $53, $80
	snd_pan_left
	rest 3
	note A_3, 8
	note G_3, 1
	snd_pan_both
	snd_duty_env_len $40, $92, $80
	note G_3, 20
	snd_pan_right
	rest 5
	snd_duty_env_len $D0, $3A, $80
	note D#4, 4
	note E_4, 12
	note G_4, 9
	snd_pan_both
	snd_duty_env_len $40, $53, $80
	note C_4, 8
	note D#4, 4
	note E_4, 6
	snd_duty_env_len $40, $92, $80
	note D_4, 12
	note D#4, 12
	note E_4, 4
	snd_duty50_env92
	note A_4, 12
	note A_4, 12
	note A_4, 24
	snd_duty_env_len $40, $92, $80
	note A_3, 8
	note A_3, 12
	note A_3, 12
	note A_3, 4
	snd_duty_env_len $40, $53, $80
	snd_pan_left
	rest 3
	note A_3, 8
	note G_3, 1
	snd_pan_both
	snd_duty_env_len $40, $92, $80
	note G_3, 20
	snd_pan_right
	rest 5
	snd_duty_env_len $D0, $3A, $80
	note D#4, 4
	note E_4, 12
	note G_4, 9
	snd_pan_both
	snd_duty_env_len $40, $53, $80
	note C_4, 8
	note D#4, 4
	note E_4, 6
	snd_duty_env_len $40, $92, $80
	note D_4, 12
	note D#4, 12
	note E_4, 4
	snd_ret

Song01_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_wave 2
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 3
	rest 4
	note C_3, 4
	rest 28
	note G_2, 4
	rest 8
	note G_2, 4
	rest 8
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	snd_vol 3
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note G#2, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 4
	rest 2
	note F#2, 4
	rest 2
	note G_2, 4
	rest 2
	note G#2, 4
	rest 2
	note A_2, 4
	rest 2
	note A#2, 4
	rest 2
	snd_duty_env_len $F0, $40, $80
	snd_wave 3
	snd_vol 3

Song01_50E5:
	snd_call 1, Song01_523B
	snd_call 1, Song01_51D0
	snd_call 1, Song01_523B
	snd_call 1, Song01_51D0
	snd_call 1, Song01_5169
	snd_call 1, Song01_5100
	snd_jump Song01_50E5

Song01_5100:
	note G_2, 4
	rest 4
	note G_2, 3
	rest 1
	note B_2, 4
	rest 4
	note G_2, 4
	rest 56
	note B_2, 4
	note D_3, 4
	rest 4
	note B_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note A_2, 4
	rest 4
	note F_2, 4
	rest 56
	note A_2, 4
	note C_3, 4
	rest 4
	note A_2, 3
	rest 1
	note C_2, 4
	rest 4
	note C_2, 3
	rest 1
	note E_2, 4
	rest 4
	note C_2, 4
	rest 56
	note E_2, 4
	note G_2, 4
	rest 4
	note E_2, 3
	rest 1
	note G_2, 4
	rest 4
	note G_2, 3
	rest 1
	note B_2, 4
	rest 4
	note G_2, 4
	rest 56
	note B_2, 4
	note D_3, 4
	rest 4
	note B_2, 3
	rest 1
	snd_ret

Song01_5169:
	note C_2, 4
	rest 4
	note C_2, 3
	rest 1
	note E_2, 4
	rest 4
	note C_2, 4
	rest 56
	note E_2, 4
	note G_2, 4
	rest 4
	note E_2, 3
	rest 1
	note C_2, 4
	rest 4
	note C_2, 4
	note E_2, 4
	rest 4
	note C_2, 4
	rest 56
	note E_2, 4
	note G_2, 4
	rest 4
	note E_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note A_2, 4
	rest 4
	note F_2, 4
	rest 56
	note A_2, 4
	note C_3, 4
	rest 4
	note A_2, 3
	rest 1
	note C_2, 4
	rest 4
	note C_2, 3
	rest 1
	note E_2, 4
	rest 4
	note C_2, 4
	rest 56
	note E_2, 4
	note G_2, 4
	rest 4
	note E_2, 3
	rest 1
	snd_ret

Song01_51D0:
	note G_2, 4
	rest 8
	note B_2, 4
	rest 8
	note D_3, 4
	rest 8
	note E_3, 4
	rest 4
	note D_3, 4
	note F_2, 4
	rest 8
	note A_2, 4
	rest 8
	note C_3, 4
	rest 8
	note D_3, 4
	rest 4
	note C_3, 4
	note G_2, 4
	rest 8
	note B_2, 4
	rest 8
	note D_3, 4
	rest 8
	note E_3, 4
	rest 4
	note D_3, 4
	note F_2, 4
	rest 8
	note A_2, 4
	rest 8
	note C_3, 4
	rest 8
	note D_3, 4
	rest 4
	note C_3, 4
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note F_2, 4
	rest 8
	note F#2, 4
	rest 8
	note G_2, 4
	rest 8
	note B_2, 4
	rest 8
	note D_3, 4
	rest 8
	note B_2, 4
	rest 4
	note G_2, 4
	snd_ret

Song01_523B:
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note G_2, 4
	rest 8
	note A_2, 4
	rest 4
	note G_2, 4
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note G_2, 4
	rest 8
	note A_2, 4
	rest 4
	note G_2, 4
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note G_2, 4
	rest 8
	note A_2, 4
	rest 4
	note G_2, 4
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note G_2, 4
	rest 8
	note A_2, 4
	rest 4
	note G_2, 4
	note F_2, 4
	rest 8
	note A_2, 4
	rest 8
	note C_3, 4
	rest 8
	note D_3, 4
	rest 4
	note C_3, 4
	note F_2, 4
	rest 8
	note A_2, 4
	rest 8
	note C_3, 4
	rest 8
	note D_3, 4
	rest 4
	note C_3, 4
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note G_2, 4
	rest 8
	note A_2, 4
	rest 4
	note G_2, 4
	note C_2, 4
	rest 8
	note E_2, 4
	rest 8
	note G_2, 4
	rest 8
	note A_2, 4
	rest 4
	note G_2, 4
	snd_ret

Song01_Ch4:
	snd_duty_env_len $50, $71, $80
	rest 4
	snd_vol 11
	note NOISE_14, 32
	note NOISE_14, 12
	note NOISE_14, 12
	snd_vol 7
	note NOISE_3, 2
	note NOISE_3, 2
	note NOISE_4, 2
	note NOISE_4, 2
	snd_vol 9
	note NOISE_14, 4
	note NOISE_14, 8
	note NOISE_14, 4
	snd_vol 11
	note NOISE_7, 8
	snd_vol 9
	note NOISE_14, 4
	note NOISE_14, 8
	note NOISE_14, 4
	note NOISE_14, 8
	snd_vol 11
	note NOISE_7, 8
	note NOISE_5, 4
	note NOISE_5, 4
	snd_vol 9
	note NOISE_14, 4
	note NOISE_14, 8
	note NOISE_14, 4
	snd_vol 11
	note NOISE_7, 8
	snd_vol 9
	note NOISE_14, 4
	snd_vol 9
	note NOISE_2, 6
	note NOISE_2, 6
	note NOISE_2, 6
	note NOISE_2, 6
	note NOISE_2, 6
	note NOISE_2, 6

Song01_5320:
	snd_call 16, Song01_5350
	snd_call 12, Song01_5350
	snd_call 16, Song01_5350
	snd_call 12, Song01_5350
	snd_call 16, Song01_5337
	snd_jump Song01_5320

Song01_5337:
	snd_vol 10
	note NOISE_14, 8
	snd_vol 4
	note NOISE_1, 4
	note NOISE_2, 8
	note NOISE_1, 4
	snd_vol 11
	note NOISE_7, 8
	snd_vol 4
	note NOISE_1, 4
	note NOISE_2, 8
	note NOISE_1, 4
	snd_ret

Song01_5350:
	snd_vol 10
	note NOISE_14, 8
	snd_vol 4
	note NOISE_1, 4
	snd_vol 11
	note NOISE_7, 8
	snd_vol 4
	note NOISE_1, 4
	snd_ret

Song02_Ch1:
	snd_duty_env_len $80, $91, $80
	snd_vibrato_delay 2, 0, 2, 4
	note D_4, 4
	note F_4, 4
	note G_4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note G_4, 4
	note F_4, 4
	note D_4, 4
	snd_duty_env_len $80, $62, $80
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note G_4, 4
	note F_4, 4
	note D_4, 4
	snd_duty_env_len $80, $91, $80
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note G_4, 4
	note F_4, 4
	note D_4, 4
	snd_duty_env_len $80, $62, $80
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note G_4, 4
	note F_4, 4
	note D_4, 4
	snd_duty_env_len $80, $91, $80
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note G_4, 4
	note F_4, 4
	note D_4, 4
	snd_duty_env_len $80, $62, $80
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note G_4, 4
	note F_4, 4
	note D_4, 4
	snd_duty_env_len $80, $91, $80
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note A#4, 4
	note C_5, 32
	snd_call 2, Song02_5510
	snd_call 1, Song02_5474
	snd_call 2, Song02_5510
	snd_call 1, Song02_5474
	snd_call 1, Song02_5422
	snd_pan_right
	note A#3, 4
	snd_pan_left
	note A#3, 4
	snd_pan_both
	note A#3, 4
	snd_transpose_add 5
	snd_call 1, Song02_5422
	snd_transpose_add -5
	snd_jump Song02_Ch1

Song02_5422:
	snd_duty_env_len $40, $A2, $80
	snd_length 4
	note C_3
	note C_3
	note A_2
	note A_2
	note G_2
	note G_2
	note A_2
	note G_2
	note C_3
	note C_3
	note A_2
	note A_2
	note G_2
	note C_3
	note C#3
	note A_2
	note D#3
	note D#3
	note C_3
	note C_3
	note A#2
	note A#2
	note C_3
	note A#2
	note D#3
	note D#3
	note C_3
	note C_3
	note A#2
	note D#3
	note F_3
	note F#3
	note G_3
	note G_3
	note E_3
	note E_3
	note D_3
	note D_3
	note E_3
	note D_3
	note G_3
	note G_3
	note E_3
	note E_3
	note D_3
	note G_3
	note G#3
	note A_3
	note A#3
	note A#3
	note G_3
	note G_3
	note F_3
	note F_3
	note G_3
	note F_3
	note A#3
	note A#3
	note G_3
	note G_3
	note F_3
	note F_3
	note G_3
	note F_3
	snd_length_off
	note A#3, 16
	note A#3, 16
	note A#3, 8
	note A#3, 8
	note A#3, 4
	snd_ret

Song02_5474:
	snd_duty_env_len $00, $A1, $80
	rest 4
	note G_3, 4
	note A#3, 4
	note G_3, 4
	note F_4, 4
	note A#3, 4
	note D_4, 4
	note G_3, 8
	snd_duty_env_len $40, $72, $80
	note F_4, 8
	note F_4, 8
	note F_4, 8
	note F_4, 8
	snd_duty_env_len $00, $A1, $80
	note G_3, 4
	note A#3, 4
	note G_3, 4
	note F_4, 4
	note A#3, 4
	note D_4, 4
	note G_3, 8
	snd_duty_env_len $40, $72, $80
	note F_4, 8
	note F_4, 8
	note F_4, 8
	note F_4, 8
	snd_duty_env_len $00, $A1, $80
	note G#3, 4
	note D#4, 4
	note C_4, 4
	note F_4, 4
	note C_4, 4
	note D#4, 4
	note G_3, 8
	snd_duty_env_len $40, $72, $80
	note D#4, 8
	note D#4, 8
	note D#4, 8
	note D#4, 8
	snd_duty_env_len $00, $A1, $80
	note G#3, 4
	note D#4, 4
	note C_4, 4
	note F_4, 4
	note C_4, 4
	note D#4, 4
	note G_3, 8
	snd_duty_env_len $40, $72, $80
	note D#4, 8
	note D#4, 8
	note D#4, 8
	note D#4, 4
	snd_duty50_env92
	note C_4, 4
	note C_4, 4
	note C_4, 4
	note C_4, 4
	note C_4, 4
	note D_4, 4
	note D#4, 4
	note C_4, 4
	note F_4, 16
	note F_4, 16
	note F_4, 8
	note F_4, 8
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_ret

Song02_5510:
	snd_duty_env_len $00, $A1, $80
	snd_length 4
	note A#4
	note A#4
	note A#4
	note A#4
	note A#4
	note G_4
	note F_4
	note G_4
	note F_4
	note F_4
	note G_4
	note D_4
	note F_4
	note F_4
	note G_4
	note D_4
	note A#3
	note A#3
	note G_3
	note G_3
	note F_3
	note F#3
	note G_3
	note D_3
	note A#3
	note A#3
	note G_3
	note G_3
	note F_3
	note F#3
	note G_3
	note D_3
	snd_length_off
	snd_ret

Song02_Ch2:
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	snd_vibrato_delay 2, 0, 2, 4
	rest 3
	note D_4, 4
	note F_4, 4
	note G_4, 1
	snd_duty_env_len $80, $91, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_pan_left
	rest 3
	snd_duty_env_len $80, $54, $80
	note G_4, 4
	note F_4, 4
	note D_4, 1
	snd_duty_env_len $80, $62, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_pan_right
	rest 3
	snd_duty_env_len $80, $34, $80
	note G_4, 4
	note F_4, 4
	note D_4, 1
	snd_duty_env_len $80, $91, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_pan_left
	rest 3
	snd_duty_env_len $80, $52, $80
	note G_4, 4
	note F_4, 4
	note D_4, 1
	snd_duty_env_len $80, $62, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_pan_right
	rest 3
	snd_duty_env_len $80, $34, $80
	note G_4, 4
	note F_4, 4
	note D_4, 1
	snd_duty_env_len $80, $91, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_pan_left
	rest 3
	snd_duty_env_len $80, $52, $80
	note G_4, 4
	note F_4, 4
	note D_4, 1
	snd_duty_env_len $80, $62, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	snd_pan_right
	rest 3
	snd_duty_env_len $80, $34, $80
	note G_4, 4
	note F_4, 4
	note D_4, 1
	snd_duty_env_len $80, $62, $80
	snd_pan_both
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note F_4, 4
	note A_4, 32
	snd_call 1, Song02_5766
	snd_call 1, Song02_56C2
	snd_call 1, Song02_5766
	snd_call 1, Song02_56C2
	snd_call 1, Song02_5631
	snd_pan_right
	note D_3, 4
	snd_pan_left
	note D_3, 4
	snd_pan_both
	note D_3, 4
	snd_transpose_add 5
	snd_call 1, Song02_5631
	snd_transpose_add -5
	snd_jump Song02_Ch2

Song02_5631:
	snd_duty_env_len $40, $52, $80
	snd_pan_right
	rest 2
	snd_length 4
	note C_3
	note C_3
	note A_2
	note A_2
	note G_2
	note G_2
	note A_2
	note G_2
	note C_3
	note C_3
	note A_2
	note A_2
	snd_length_off
	note G_2, 2
	snd_duty_env_len $40, $A2, $80
	snd_pan_both
	note G_2, 4
	note G#2, 4
	note D_3, 4
	note G#2, 6
	snd_duty_env_len $40, $52, $80
	snd_pan_left
	snd_length 4
	note D#3
	note C_3
	note C_3
	note A#2
	note A#2
	note C_3
	note A#2
	note D#3
	note D#3
	note C_3
	note C_3
	snd_length_off
	note A#2, 2
	snd_duty_env_len $40, $A2, $80
	snd_pan_both
	note A#2, 4
	note C_3, 4
	note C#3, 4
	note C_3, 6
	snd_duty_env_len $40, $52, $80
	snd_pan_right
	snd_length 4
	note G_3
	note E_3
	note E_3
	note D_3
	note D_3
	note E_3
	note D_3
	note G_3
	note G_3
	note E_3
	note E_3
	snd_length_off
	note D_3, 2
	snd_duty_env_len $40, $A2, $80
	snd_pan_both
	note D_3, 4
	note D#3, 4
	note E_3, 4
	note D#3, 6
	snd_duty_env_len $40, $52, $80
	snd_pan_left
	snd_length 4
	note A#3
	note G_3
	note G_3
	note F_3
	note F_3
	note G_3
	note F_3
	note A#3
	note A#3
	note G_3
	note G_3
	note F_3
	note F_3
	note G_3
	snd_length_off
	rest 2
	snd_duty_env_len $40, $A2, $80
	snd_pan_both
	note D_3, 16
	note D_3, 16
	note D_3, 8
	note D_3, 8
	note D_3, 4
	snd_ret

Song02_56C2:
	snd_duty_env_len $00, $53, $80
	snd_pan_left
	rest 9
	note G_3, 4
	note A#3, 4
	note G_3, 4
	note F_4, 4
	note A#3, 4
	note D_4, 4
	note G_3, 3
	snd_duty_env_len $40, $72, $80
	snd_pan_both
	note C_4, 8
	note C_4, 8
	note C_4, 8
	note C_4, 8
	snd_duty_env_len $00, $53, $80
	snd_pan_right
	note G_3, 9
	note A#3, 4
	note G_3, 4
	note F_4, 4
	note A#3, 4
	note D_4, 4
	note G_3, 3
	snd_duty_env_len $40, $72, $80
	snd_pan_both
	note C_4, 8
	note C_4, 8
	note C_4, 8
	note C_4, 8
	snd_pan_left
	snd_duty_env_len $00, $53, $80
	note G#3, 9
	note D#4, 4
	note C_4, 4
	note F_4, 4
	note C_4, 4
	note D#4, 4
	note G_3, 3
	snd_duty_env_len $40, $72, $80
	snd_pan_both
	note A#3, 8
	note A#3, 8
	note A#3, 8
	note A#3, 8
	snd_duty_env_len $00, $53, $80
	snd_pan_right
	note G#3, 9
	note D#4, 4
	note C_4, 4
	note F_4, 4
	note C_4, 4
	note D#4, 4
	note G_3, 3
	snd_duty_env_len $40, $72, $80
	snd_pan_both
	note A#3, 8
	note A#3, 8
	note A#3, 8
	note A#3, 4
	snd_duty50_env92
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note A_3, 4
	note C_4, 16
	note C_4, 16
	note C_4, 8
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 4
	note C_4, 4
	snd_ret

Song02_5766:
	snd_duty_env_len $00, $91, $80
	snd_pan_both
	snd_length 4
	note F_4
	note F_4
	note F_4
	note F_4
	note F_4
	note D_4
	note D_4
	note D_4
	note D_4
	note D_4
	note D_4
	note A#3
	note D_4
	note D_4
	note D_4
	note A#3
	snd_length_off
	snd_duty_env_len $00, $52, $80
	snd_pan_right
	rest 2
	note A#3, 4
	note A#3, 4
	note G_3, 4
	note G_3, 4
	note F_3, 4
	note F#3, 4
	note G_3, 4
	note D_3, 4
	note A#3, 4
	note A#3, 4
	note G_3, 4
	note G_3, 4
	note F_3, 4
	note F#3, 4
	note G_3, 4
	note D_3, 2
	snd_duty_env_len $00, $91, $80
	snd_pan_both
	snd_length 4
	note D#4
	note D#4
	note D#4
	note D#4
	note D#4
	note D#4
	note D#4
	note D#4
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	note A#3
	snd_length_off
	snd_duty_env_len $00, $52, $80
	snd_pan_left
	rest 2
	note A#3, 4
	note A#3, 4
	note G_3, 4
	note G_3, 4
	note F_3, 4
	note F#3, 4
	note G_3, 4
	note D_3, 4
	note A#3, 4
	note A#3, 4
	note G_3, 4
	note G_3, 4
	note F_3, 4
	note F#3, 4
	note G_3, 4
	note D_3, 2
	snd_ret

Song02_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_duty_env_len $80, $80, $40
	snd_wave 3
	snd_vol 3
	snd_vibrato_delay 1, 0, 1, 2
	rest 12
	note G_2, 4
	rest 28
	note G_2, 4
	rest 16
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 3
	rest 1
	note D#2, 4
	rest 28
	note D#2, 4
	rest 16
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 3
	rest 1
	note F_2, 4
	rest 28
	note F_2, 4
	rest 16
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note D#2, 3
	rest 1
	note D_2, 3
	rest 1
	note D#2, 3
	rest 1
	note D_2, 3
	rest 1
	note D#2, 3
	rest 1
	note D_2, 3
	rest 1
	note D#2, 3
	rest 1
	note E_2, 3
	rest 1
	note F_2, 4
	rest 28
	snd_vol 4
	snd_call 1, Song02_5977
	snd_call 1, Song02_590B
	snd_call 1, Song02_5977
	snd_call 1, Song02_590B
	snd_duty_env_len $80, $80, $40
	snd_wave 2
	snd_vol 4
	snd_transpose_add 12
	snd_call 1, Song02_5892
	snd_pan_right
	note A#2, 3
	rest 1
	snd_pan_left
	note A#2, 3
	rest 1
	snd_pan_both
	note A#2, 3
	rest 1
	snd_transpose_add 5
	snd_call 1, Song02_5892
	snd_transpose_add -17
	snd_jump Song02_Ch3

Song02_5892:
	note C_2, 3
	rest 1
	note C_2, 4
	rest 24
	note C_2, 3
	rest 1
	note C_2, 4
	rest 12
	note C_2, 3
	rest 1
	note C#2, 3
	rest 1
	note D_2, 3
	rest 1
	note D#2, 3
	rest 1
	note D#2, 4
	rest 24
	note D#2, 3
	rest 1
	note D#2, 4
	rest 12
	note D#2, 3
	rest 1
	note F_2, 3
	rest 1
	note F#2, 3
	rest 1
	note G_2, 3
	rest 1
	note G_2, 4
	rest 24
	note G_2, 3
	rest 1
	note G_2, 4
	rest 12
	note G_2, 3
	rest 1
	note G#2, 3
	rest 1
	note A_2, 3
	rest 1
	note A#2, 3
	rest 1
	note A#2, 4
	rest 24
	note A#2, 3
	rest 1
	note A#2, 4
	rest 24
	note A#2, 4
	rest 12
	note A#2, 4
	rest 12
	note A#2, 4
	rest 4
	note A#2, 4
	rest 4
	note A#2, 3
	rest 1
	snd_ret

Song02_590B:
	snd_length 4
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note D_2
	rest
	note D_2
	rest
	note D_2
	rest
	note D_2
	rest
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note G_2
	rest
	note D_2
	rest
	note D_2
	rest
	note D_2
	rest
	note D_2
	rest
	note G#2
	rest
	note G#2
	rest
	note G#2
	rest
	note G#2
	rest
	note D#2
	rest
	note D#2
	rest
	note D#2
	rest
	note D#2
	rest
	note G#2
	rest
	note G#2
	rest
	note G#2
	rest
	note G#2
	rest
	note D#2
	rest
	note D#2
	rest
	note D#2
	rest
	note D#2
	rest
	note F_2
	rest
	note F_2
	rest
	note F_2
	rest
	note F_2
	rest
	snd_length_off
	note F_2, 4
	rest 12
	note F_2, 4
	rest 12
	note F_2, 4
	rest 4
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	snd_ret

Song02_5977:
	note A#2, 4
	rest 4
	note G_2, 4
	rest 4
	note F_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note A#2, 4
	rest 4
	note G_2, 4
	rest 4
	note F_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note A#2, 4
	rest 4
	note G_2, 4
	rest 4
	note F_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note A#2, 4
	rest 4
	note G_2, 4
	rest 4
	note F_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note D#2, 4
	rest 4
	note C_3, 4
	rest 4
	note A#2, 4
	rest 4
	note C_3, 3
	rest 1
	note A#2, 3
	rest 1
	note D#2, 4
	rest 4
	note C_3, 4
	rest 4
	note A#2, 4
	rest 4
	note C_3, 3
	rest 1
	note A#2, 3
	rest 1
	note A#2, 4
	rest 4
	note G_2, 4
	rest 4
	note F_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	note A#2, 4
	rest 4
	note G_2, 4
	rest 4
	note F_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 3
	rest 1
	snd_ret

Song02_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_vol 9
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_7, 32
	note NOISE_7, 20
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_7, 32
	note NOISE_7, 20
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_7, 32
	note NOISE_7, 20
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_2, 4
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_3, 4
	note NOISE_1, 4
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_3, 4
	note NOISE_1, 4
	note NOISE_7, 32
	snd_call 16, Song02_5AC9
	snd_vol 6
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_3, 4
	note NOISE_1, 4
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_3, 4
	note NOISE_1, 4
	note NOISE_7, 16
	note NOISE_7, 16
	note NOISE_7, 8
	note NOISE_7, 8
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_call 16, Song02_5AC9
	snd_vol 6
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_3, 4
	note NOISE_1, 4
	note NOISE_7, 4
	note NOISE_5, 4
	note NOISE_3, 4
	note NOISE_1, 4
	note NOISE_7, 16
	note NOISE_7, 16
	note NOISE_7, 8
	note NOISE_7, 8
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_call 8, Song02_5AC9
	snd_vol 6
	note NOISE_7, 16
	note NOISE_7, 16
	note NOISE_7, 8
	note NOISE_7, 8
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	note NOISE_7, 4
	snd_call 8, Song02_5AC9
	snd_vol 6
	note NOISE_7, 16
	note NOISE_7, 16
	note NOISE_7, 8
	note NOISE_7, 8
	note NOISE_7, 4
	snd_jump Song02_Ch4

Song02_5AC9:
	snd_vol 7
	note NOISE_10, 4
	snd_vol 2
	note NOISE_2, 4
	snd_vol 10
	note NOISE_4, 4
	snd_vol 2
	note NOISE_2, 4
	snd_vol 7
	note NOISE_10, 4
	snd_vol 2
	note NOISE_2, 4
	snd_vol 10
	note NOISE_4, 4
	note NOISE_4, 4
	snd_ret

Song03_Ch1:
	snd_duty_env_len $40, $82, $80
	snd_vibrato 1, 1, 1
	snd_call 2, Song03_5B7A
	snd_duty_env_len $40, $61, $80
	snd_call 16, Song03_5B73
	snd_transpose_add 5
	snd_call 16, Song03_5B73
	snd_transpose_add -5
	snd_duty_env_len $40, $82, $80
	snd_call 1, Song03_5B7A
	snd_duty_env_len $C0, $91, $80
	snd_call 2, Song03_5B50
	snd_duty_env_len $40, $61, $80
	snd_call 2, Song03_5B1F
	snd_jump Song03_Ch1

Song03_5B1F:
	note G_4, 12
	note G_4, 8
	note G_4, 4
	note G_4, 12
	note G_4, 8
	note G_4, 4
	note G_4, 12
	note G_4, 8
	note G_4, 4
	note G_4, 12
	note G_4, 8
	note F_4, 4
	note F_4, 12
	note F_4, 8
	note F_4, 4
	note F_4, 12
	note F_4, 8
	note F_4, 4
	note F_4, 12
	note F_4, 8
	note F_4, 4
	note F_4, 12
	note F_4, 8
	note F_4, 4
	snd_ret

Song03_5B50:
	rest 12
	note A#4, 12
	note A#4, 12
	note A#4, 12
	note A#4, 12
	note A#4, 12
	note A#4, 24
	rest 8
	note D#4, 4
	note D#4, 12
	note D#4, 8
	note F_4, 16
	rest 8
	note D#4, 4
	note D#4, 12
	note D#4, 8
	note F_4, 16
	snd_ret

Song03_5B73:
	note C_4, 12
	note C_4, 8
	note C_4, 4
	snd_ret

Song03_5B7A:
	note C_3, 12
	note C_4, 8
	note C_4, 4
	note G_3, 12
	note C_4, 8
	note C_4, 4
	note C_4, 12
	note C_4, 4
	note C_3, 4
	note G_3, 4
	note C_4, 8
	note B_3, 12
	note A#3, 16
	note D_4, 8
	note D_4, 16
	note D_4, 8
	note D_4, 16
	note D_4, 8
	note A_3, 4
	note G#3, 8
	note E_3, 4
	note C#3, 12
	note C_3, 12
	note C_4, 8
	note C_4, 4
	note G_3, 12
	note C_4, 8
	note C_4, 4
	note C_4, 12
	note C_4, 4
	note C_2, 4
	note C_3, 4
	note C_3, 8
	note B_2, 12
	note A#2, 4
	note A#2, 4
	note A#2, 4
	note A#2, 4
	note F_4, 8
	note F_4, 16
	note F_4, 8
	note F_4, 4
	note F_4, 12
	note F_4, 12
	note F_4, 8
	note G_4, 16
	snd_ret

Song03_Ch2:
	snd_duty_env_len $80, $82, $80
	snd_vibrato 1, 1, 1
	snd_call 2, Song03_5C7B
	snd_duty_env_len $40, $61, $80
	snd_call 16, Song03_5C74
	snd_transpose_add 5
	snd_call 16, Song03_5C74
	snd_transpose_add -5
	snd_duty_env_len $80, $82, $80
	snd_call 1, Song03_5C7B
	snd_duty_env_len $C0, $91, $80
	snd_call 2, Song03_5C3F
	snd_duty_env_len $40, $61, $80
	snd_call 2, Song03_5C0E
	snd_jump Song03_Ch2

Song03_5C0E:
	note D_4, 12
	note D_4, 8
	note D_4, 4
	note D_4, 12
	note D_4, 8
	note D_4, 4
	note D_4, 12
	note D_4, 8
	note D_4, 4
	note D_4, 12
	note D_4, 8
	note A_3, 4
	note A_3, 12
	note A_3, 8
	note A_3, 4
	note A_3, 12
	note A_3, 8
	note A_3, 4
	note A_3, 12
	note A_3, 8
	note D_4, 4
	note D_4, 12
	note D_4, 8
	note D_4, 4
	snd_ret

Song03_5C3F:
	rest 12
	note F#4, 4
	note F_4, 4
	note D#4, 4
	note F_4, 12
	note F#4, 4
	note F_4, 4
	note D#4, 4
	note F_4, 12
	note F#4, 4
	note F_4, 4
	note D#4, 4
	note F_4, 8
	note D#4, 4
	note A#3, 8
	note B_3, 4
	rest 8
	note G#3, 4
	note A_3, 12
	note A_3, 8
	note C_4, 16
	rest 8
	note G#3, 4
	note A_3, 12
	note A_3, 8
	note C_4, 16
	snd_ret

Song03_5C74:
	note G_3, 12
	note G_3, 8
	note G_3, 4
	snd_ret

Song03_5C7B:
	note C_2, 12
	note G_3, 8
	note G_3, 4
	note G_2, 12
	note G_3, 8
	note G_3, 4
	note C_3, 12
	note G_3, 4
	note C_2, 4
	note G_2, 4
	note C_3, 8
	note B_2, 12
	note A#2, 16
	note A#3, 8
	note A#3, 16
	note A#3, 8
	note A#3, 16
	note A#3, 8
	note A_2, 4
	note G#2, 8
	note E_2, 4
	note C#2, 12
	note C_2, 12
	note G_3, 8
	note G_3, 4
	note G_2, 12
	note G_3, 8
	note G_3, 4
	note C_3, 12
	note G_3, 4
	note C_3, 4
	note C_3, 4
	note E_3, 8
	note D#3, 12
	note D_3, 16
	note D_4, 8
	note D_4, 16
	note D_4, 8
	note D_4, 4
	note D_4, 12
	note D_4, 12
	note D_4, 8
	note D_4, 16
	snd_ret

Song03_Ch3:
	snd_duty_env_len $81, $AA, $80
	snd_transpose_add 12

Song03_5CD8:
	snd_vol 4
	snd_wave 2
	snd_vibrato 1, 1, 1
	snd_call 2, Song03_5D90
	snd_call 2, Song03_5D5F
	snd_transpose_add 5
	snd_call 2, Song03_5D5F
	snd_transpose_add -5
	snd_vol 4
	snd_call 1, Song03_5D90
	snd_call 2, Song03_5D2E
	snd_call 2, Song03_5D01
	snd_jump Song03_5CD8

Song03_5D01:
	note G_2, 8
	rest 16
	note D_3, 8
	rest 16
	note G_3, 8
	rest 8
	note G_2, 4
	note D_3, 4
	note G_3, 4
	rest 4
	note F#3, 4
	rest 8
	note F_3, 16
	rest 12
	note C_3, 8
	rest 16
	note A_2, 8
	rest 12
	note A#2, 8
	rest 4
	note B_2, 8
	rest 8
	snd_ret

Song03_5D2E:
	note C_2, 8
	rest 16
	note G_2, 8
	rest 16
	note C_3, 8
	rest 12
	note A#2, 8
	rest 4
	note B_2, 8
	rest 8
	note F_2, 8
	rest 12
	note C_3, 8
	rest 8
	note D#3, 4
	rest 4
	note E_3, 4
	note F_2, 8
	rest 12
	note C_3, 8
	rest 8
	note D#3, 4
	rest 4
	note E_3, 4
	snd_ret

Song03_5D5F:
	snd_vol 2
	note C_2, 8
	rest 24
	note C_3, 4
	note B_2, 8
	rest 4
	note A#2, 8
	rest 24
	note A#2, 4
	note A_2, 8
	rest 4
	note G#2, 8
	rest 24
	note G#2, 4
	note G_2, 8
	rest 4
	note F_2, 4
	rest 4
	note G_2, 8
	rest 4
	note G#2, 8
	rest 4
	note A#2, 12
	rest 4
	snd_ret

Song03_5D90:
	note C_2, 4
	rest 20
	note G_2, 4
	rest 20
	note C_3, 4
	rest 12
	note C_2, 4
	note G_2, 4
	note C_3, 4
	rest 4
	note B_2, 4
	rest 8
	note A#2, 16
	rest 56
	note A_2, 4
	note G#2, 4
	rest 4
	note E_2, 4
	note C#2, 4
	rest 8
	note C_2, 4
	rest 20
	note G_2, 4
	rest 20
	note C_3, 4
	rest 12
	note G_2, 4
	note C_3, 4
	note E_3, 4
	rest 4
	note D#3, 4
	rest 8
	note D_3, 16
	rest 84
	snd_ret

Song03_Ch4:
	snd_duty_env_len $0A, $81, $40
	snd_call 16, Song03_5DEC
	snd_call 16, Song03_5DEC
	snd_call 24, Song03_5DEC
	snd_call 32, Song03_5DEC
	snd_jump Song03_Ch4

Song03_5DEC:
	snd_vol 10
	note NOISE_14, 8
	snd_vol 5
	note NOISE_2, 4
	note NOISE_4, 8
	note NOISE_2, 4
	snd_vol 12
	note NOISE_9, 8
	snd_vol 5
	note NOISE_2, 4
	note NOISE_4, 8
	note NOISE_2, 4
	snd_ret

Song06_Ch1:
	snd_transpose_all 3
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty25_env73
	rest 8
	note C_4, 16
	note C_4, 16
	note C_4, 16
	note C_4, 16
	note C_4, 16
	note C_4, 16
	note C_4, 16
	note C_4, 8
	snd_duty_env_len $00, $81, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_duty_env_len $00, $61, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_duty_env_len $00, $41, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_duty_env_len $00, $21, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_end

Song06_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty25_env73
	rest 8
	note G_3, 16
	note G_3, 16
	note G_3, 16
	note G_3, 16
	note G_3, 16
	note G_3, 16
	note G_3, 16
	note G_3, 8
	rest 3
	snd_pan_right
	snd_duty_env_len $00, $43, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_pan_left
	snd_duty_env_len $00, $33, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_pan_right
	snd_duty_env_len $00, $23, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_pan_left
	snd_duty_env_len $00, $15, $80
	note D#4, 2
	note C_4, 2
	note A_3, 2
	note F_3, 2
	snd_pan_both
	snd_end

Song06_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_duty_env_len $C0, $80, $40
	snd_wave 3
	snd_vol 4
	snd_vibrato_delay 1, 0, 1, 2
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note E_2, 5
	rest 3
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note E_2, 5
	rest 3
	snd_duty_env_len $F0, $40, $00
	snd_wave 3
	snd_vol 6
	note F_2, 32
	snd_end

Song06_Ch4:
	snd_duty_env_len $50, $71, $00
	snd_call 4, Song04_673F
	snd_duty_env_len $50, $77, $00
	note NOISE_4, 32
	snd_end

Song0A_Ch1:
	snd_duty_env_len $80, $A2, $80
	snd_vibrato_delay 2, 0, 2, 4
	note C_4, 8
	note E_4, 8
	note G_4, 8
	note A_4, 4
	note G_4, 4
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 6
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 6
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 6
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 18
	snd_end

Song0A_Ch2:
	snd_duty_env_len $80, $54, $80
	snd_vibrato_delay 2, 0, 2, 4
	rest 5
	snd_pan_left
	note C_4, 8
	note E_4, 8
	note G_4, 8
	note A_4, 4
	note G_4, 4
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 6
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 6
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 6
	snd_slide_down 5, 1, 9, 9, 0
	note A#4, 18
	snd_pan_both
	snd_end

Song0A_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $F0, $80, $40
	snd_wave 2
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 3

Song0A_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_end

Song0E_Ch1:
	snd_pan_both
	snd_duty_env_len $00, $92, $80
	note F_4, 6
	note G#3, 3
	note A_3, 6
	note C_4, 9
	note D_4, 3
	note C_4, 9
	snd_duty_env_len $00, $72, $80
	note F_4, 9
	note F_4, 9
	note F_4, 6
	note F_4, 9
	snd_duty_env_len $00, $74, $80
	snd_slide_down 5, 1, 9, 16, 0
	note F_4, 12
	snd_end

Song0E_Ch2:
	snd_pan_both
	snd_duty_env_len $00, $54, $80
	snd_pan_right
	rest 4
	note F_4, 6
	note G#3, 3
	note A_3, 6
	note C_4, 9
	note D_4, 3
	note C_4, 5
	snd_pan_both
	snd_duty_env_len $00, $72, $80
	note A_3, 9
	note A_3, 9
	note A_3, 6
	note A_3, 9
	snd_duty_env_len $00, $74, $80
	snd_slide_down 5, 1, 9, 16, 0
	note A_3, 12
	snd_end

Song04_Ch1:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty_env_len $00, $61, $80
	snd_call 8, Song04_6226
	snd_duty_env_len $40, $92, $80
	snd_call 1, Song04_61D9
	snd_transpose_add 5
	snd_call 1, Song04_61D9
	snd_transpose_add -5
	snd_call 1, Song04_61C4
	snd_transpose_add -2
	snd_call 1, Song04_61C4
	snd_transpose_add 2
	snd_call 1, Song04_6187
	snd_call 1, Song04_610E
	snd_call 1, Song04_60CF
	snd_call 1, Song04_610E
	snd_call 1, Song04_60CF
	snd_call 1, Song04_606A
	snd_call 1, Song04_6035
	snd_call 1, Song04_606A
	snd_call 1, Song04_60CF
	snd_jump Song04_Ch1

Song04_6035:
	snd_duty_env_len $40, $61, $80
	note D_4, 8
	note D_4, 4
	note D_4, 4
	note D_4, 8
	note D_4, 4
	note D_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note D_4, 8
	note D_4, 4
	note D_4, 4
	note D_4, 8
	note D_4, 4
	note D_4, 4
	snd_ret

Song04_606A:
	snd_duty_env_len $40, $61, $80
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	note C_4, 8
	note C_4, 4
	note C_4, 4
	snd_ret

Song04_60CF:
	snd_duty50_env92
	note E_5, 2
	note F_5, 6
	snd_duty25_env73
	note B_4, 8
	snd_duty50_env92
	note E_5, 2
	note F_5, 6
	snd_duty25_env73
	note B_4, 8
	snd_duty50_env92
	note D_5, 2
	note D#5, 6
	snd_duty25_env73
	note A_4, 8
	snd_duty50_env92
	note D_5, 2
	note D#5, 6
	snd_duty25_env73
	note A_4, 8
	snd_duty50_env92
	note D_5, 2
	note E_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note C_5, 8
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note B_4, 4
	note C_5, 4
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note E_5, 2
	note F_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_ret

Song04_610E:
	snd_duty50_env92
	note D_5, 2
	note E_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note C_5, 8
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note A#4, 4
	note C_5, 4
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note B_4, 2
	note C_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note D_5, 2
	note E_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note C_5, 8
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note A#4, 4
	note C_5, 4
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note B_4, 2
	note C_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note D_5, 2
	note D#5, 6
	snd_duty25_env73
	note A_4, 8
	snd_duty50_env92
	note C_5, 8
	snd_duty25_env73
	note A_4, 8
	snd_duty50_env92
	note A#4, 4
	note C_5, 4
	snd_duty25_env73
	note A_4, 8
	snd_duty50_env92
	note A#4, 2
	note C_5, 6
	snd_duty25_env73
	note A_4, 8
	snd_duty50_env92
	note D_5, 2
	note E_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note C_5, 8
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note A#4, 4
	note C_5, 4
	snd_duty25_env73
	note G_4, 8
	snd_duty50_env92
	note B_4, 2
	note C_5, 6
	snd_duty25_env73
	note G_4, 8
	snd_ret

Song04_6187:
	note C_3, 8
	note E_3, 8
	note G_3, 8
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note G_3, 8
	note B_3, 8
	note D_4, 8
	note E_4, 8
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	snd_ret

Song04_61C4:
	rest 8
	note G_3, 8
	note B_3, 8
	note D_4, 8
	note E_4, 2
	note F_4, 6
	note E_4, 8
	note E_4, 2
	note F_4, 6
	note E_4, 8
	snd_ret

Song04_61D9:
	rest 8
	note C_3, 8
	note E_3, 8
	note G_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 16
	note C_3, 8
	note E_3, 8
	note G_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note G_2, 8
	note C_4, 8
	note E_4, 8
	note G_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 16
	note C_4, 8
	note E_4, 8
	note G_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 8
	snd_ret

Song04_6226:
	note D_5, 2
	note A#4, 2
	note G_4, 2
	note E_4, 2
	snd_ret

Song04_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty_env_len $00, $34, $80
	snd_pan_left
	rest 3
	snd_call 7, Song04_6226
	note D_5, 2
	note A#4, 2
	note G_4, 1
	snd_pan_both
	snd_pan_right
	snd_duty_env_len $40, $53, $80
	snd_call 1, Song04_64D9
	snd_transpose_add 5
	snd_call 1, Song04_64D9
	snd_transpose_add -5
	snd_pan_left
	snd_call 1, Song04_64C4
	snd_transpose_add -2
	snd_pan_right
	snd_call 1, Song04_64C4
	snd_transpose_add 2
	snd_pan_both
	snd_call 1, Song04_6484
	snd_call 1, Song04_639B
	snd_call 1, Song04_6327
	snd_call 1, Song04_639B
	snd_call 1, Song04_6327
	snd_call 1, Song04_62C2
	snd_call 1, Song04_628D
	snd_call 1, Song04_62C2
	snd_call 1, Song04_6327
	snd_jump Song04_Ch2

Song04_628D:
	snd_duty_env_len $40, $61, $80
	note B_3, 8
	note B_3, 4
	note B_3, 4
	note G#2, 8
	note B_3, 4
	note B_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note B_3, 8
	note B_3, 4
	note B_3, 4
	note G#2, 8
	note B_3, 4
	note B_3, 4
	snd_ret

Song04_62C2:
	snd_duty_env_len $40, $61, $80
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	note G_3, 8
	note G_3, 4
	note G_3, 4
	snd_ret

Song04_6327:
	snd_duty50_env92
	snd_pan_right
	rest 3
	note E_5, 2
	note F_5, 3
	snd_pan_both
	snd_duty25_env73
	note G_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note E_5, 2
	note F_5, 3
	snd_pan_both
	snd_duty25_env73
	note G_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note D_5, 2
	note D#5, 3
	snd_pan_both
	snd_duty25_env73
	note F_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note D_5, 2
	note D#5, 3
	snd_pan_both
	snd_duty25_env73
	note F_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note D_5, 2
	note E_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note C_5, 5
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note B_4, 4
	note C_5, 1
	snd_pan_both
	snd_duty25_env73
	note D_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note E_5, 2
	note F_5, 3
	snd_pan_both
	snd_duty25_env73
	note D_4, 8
	snd_ret

Song04_639B:
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note D_5, 2
	note E_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note C_5, 5
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note A#4, 4
	note C_5, 1
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note B_4, 2
	note C_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note D_5, 2
	note E_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note C_5, 5
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note A#4, 4
	note C_5, 1
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note B_4, 2
	note C_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note D_5, 2
	note D#5, 3
	snd_pan_both
	snd_duty25_env73
	note F_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note C_5, 5
	snd_pan_both
	snd_duty25_env73
	note F_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note A#4, 4
	note C_5, 1
	snd_pan_both
	snd_duty25_env73
	note F_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note A#4, 2
	note C_5, 3
	snd_pan_both
	snd_duty25_env73
	note F_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note D_5, 2
	note E_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note C_5, 5
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_right
	rest 3
	note A#4, 4
	note C_5, 1
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_duty_env_len $80, $54, $80
	snd_pan_left
	rest 3
	note B_4, 2
	note C_5, 3
	snd_pan_both
	snd_duty25_env73
	note E_4, 8
	snd_ret

Song04_6484:
	snd_pan_right
	rest 5
	note C_3, 8
	note E_3, 8
	note G_3, 8
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note G_3, 8
	note B_3, 8
	note D_4, 8
	note E_4, 6
	snd_pan_left
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	note F_4, 2
	note D_4, 2
	note B_3, 2
	note G_3, 2
	note F_4, 2
	note D_4, 2
	note B_3, 1
	snd_pan_both
	snd_ret

Song04_64C4:
	rest 13
	note G_3, 8
	note B_3, 8
	note D_4, 8
	note E_4, 2
	note F_4, 6
	note E_4, 8
	note E_4, 2
	note F_4, 6
	note E_4, 3
	snd_ret

Song04_64D9:
	rest 13
	note C_3, 8
	note E_3, 8
	note G_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 16
	snd_pan_left
	note C_3, 8
	note E_3, 8
	note G_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note A_3, 2
	note A#3, 6
	note A_3, 8
	note G_2, 8
	snd_pan_right
	note C_4, 8
	note E_4, 8
	note G_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 16
	snd_pan_left
	note C_4, 8
	note E_4, 8
	note G_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 8
	note A_4, 2
	note A#4, 6
	note A_4, 3
	snd_pan_both
	snd_ret

Song04_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_duty_env_len $C0, $80, $40
	snd_wave 3
	snd_vol 4
	snd_vibrato_delay 1, 0, 1, 2
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note B_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	snd_call 1, Song04_66A1
	snd_transpose_add 5
	snd_call 1, Song04_66A1
	snd_transpose_add -5
	snd_call 1, Song04_6680
	snd_transpose_add -2
	snd_call 1, Song04_6680
	snd_transpose_add 2
	snd_call 1, Song04_663F
	snd_call 4, Song04_657E
	snd_jump Song04_Ch3

Song04_657E:
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note E_2, 5
	rest 3
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note E_2, 5
	rest 3
	note F_2, 5
	rest 3
	note A_2, 5
	rest 3
	note C_3, 5
	rest 3
	note D_3, 5
	rest 3
	note D#3, 5
	rest 3
	note D_3, 5
	rest 3
	note C_3, 5
	rest 3
	note A_2, 5
	rest 3
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note B_2, 5
	rest 3
	note D_3, 5
	rest 3
	note B_2, 5
	rest 3
	note F_2, 5
	rest 3
	note A_2, 5
	rest 3
	note C_3, 5
	rest 3
	note A_2, 5
	rest 3
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note B_2, 5
	rest 3
	note D_3, 5
	rest 3
	note B_2, 5
	rest 3
	snd_ret

Song04_663F:
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note B_2, 5
	rest 3
	note D_3, 5
	rest 3
	note E_3, 5
	rest 3
	note F_3, 5
	rest 3
	note E_3, 5
	rest 3
	note D_3, 5
	rest 3
	note B_2, 5
	rest 3
	snd_ret

Song04_6680:
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	note G_2, 5
	rest 3
	snd_ret

Song04_66A1:
	rest 8
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 11
	note C_2, 5
	rest 3
	note E_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 123
	snd_ret

Song04_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_call 2, Song04_674A
	snd_call 24, Song04_674A
	snd_call 11, Song04_673F
	snd_vol 6
	note NOISE_10, 8
	snd_vol 7
	note NOISE_5, 8
	note NOISE_2, 4
	note NOISE_3, 4
	note NOISE_5, 4
	note NOISE_5, 4
	snd_call 11, Song04_673F
	snd_vol 6
	note NOISE_10, 8
	snd_vol 7
	note NOISE_5, 8
	note NOISE_2, 4
	note NOISE_3, 4
	note NOISE_5, 4
	note NOISE_5, 4
	snd_call 11, Song04_673F
	snd_vol 6
	note NOISE_10, 8
	snd_vol 7
	note NOISE_5, 8
	note NOISE_2, 4
	note NOISE_3, 4
	note NOISE_5, 4
	note NOISE_5, 4
	snd_call 11, Song04_673F
	snd_vol 6
	note NOISE_10, 8
	snd_vol 7
	note NOISE_5, 8
	note NOISE_2, 4
	note NOISE_3, 4
	note NOISE_5, 4
	note NOISE_5, 4
	snd_jump Song04_Ch4

Song04_673F:
	snd_vol 6
	note NOISE_10, 8
	snd_vol 7
	note NOISE_4, 16
	note NOISE_4, 8
	snd_ret

Song04_674A:
	snd_vol 6
	note NOISE_10, 8
	snd_vol 4
	note NOISE_2, 8
	snd_vol 6
	note NOISE_5, 8
	snd_vol 4
	note NOISE_2, 8
	snd_ret

Song08_Ch1:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty_env_len $40, $91, $80
	snd_call 1, Song08_6966
	snd_call 1, Song08_6922
	snd_call 1, Song08_68FE
	snd_call 1, Song08_6966
	snd_call 1, Song08_685D
	snd_call 1, Song08_67D8
	snd_duty_env_len $40, $91, $80
	snd_call 1, Song08_6966
	snd_call 2, Song08_67B7
	snd_transpose_add 2
	snd_call 2, Song08_67B7
	snd_transpose_add 1
	snd_call 2, Song08_67B7
	snd_transpose_add 2
	snd_call 2, Song08_67B7
	snd_transpose_add 2
	snd_call 2, Song08_67B7
	snd_transpose_add 1
	snd_call 2, Song08_67B7
	snd_transpose_add 1
	snd_call 2, Song08_67B7
	snd_transpose_add 2
	snd_call 2, Song08_67B7
	snd_transpose_all 0
	snd_jump Song08_Ch1

Song08_67B7:
	snd_duty_env_len $00, $81, $80
	note C_2, 4
	note C_3, 4
	note G_3, 2
	note G#3, 2
	note A_3, 2
	note A#3, 2
	note B_3, 2
	note C_4, 2
	note B_3, 2
	note A#3, 2
	note A_3, 2
	note G#3, 2
	note G_3, 2
	note F#3, 2
	snd_ret

Song08_67D8:
	snd_duty_env_len $00, $81, $80
	note A#3, 2
	note D_4, 2
	note F_4, 2
	note A#4, 2
	note D_5, 2
	note A#4, 2
	note F_4, 2
	note D_4, 2
	note A#3, 2
	note D_4, 2
	note F_4, 2
	note A#4, 2
	note D_5, 2
	note A#4, 2
	note F_4, 2
	note D_4, 2
	note A_3, 2
	note C_4, 2
	note F_4, 2
	note A_4, 2
	note C_5, 2
	note A_4, 2
	note F_4, 2
	note C_4, 2
	note A_3, 2
	note C_4, 2
	note F_4, 2
	note A_4, 2
	note C_5, 2
	note A_4, 2
	note F_4, 2
	note C_4, 2
	note G#3, 2
	note C_4, 2
	note D#4, 2
	note G#4, 2
	note C_5, 2
	note G#4, 2
	note D#4, 2
	note C_4, 2
	note G#3, 2
	note C_4, 2
	note D#4, 2
	note G#4, 2
	note C_5, 2
	note G#4, 2
	note D#4, 2
	note C_4, 2
	note G_3, 2
	note A#3, 2
	note D#4, 2
	note G_4, 2
	note A#4, 2
	note G_4, 2
	note D#4, 2
	note A#3, 2
	note G_3, 2
	note A#3, 2
	note D#4, 2
	note G_4, 2
	note A#4, 2
	note G_4, 2
	note D#4, 2
	note A#3, 2
	snd_ret

Song08_685D:
	snd_duty_env_len $40, $91, $80
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	snd_duty_env_len $00, $91, $80
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 4
	snd_duty_env_len $40, $91, $80
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	snd_duty_env_len $00, $91, $80
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_4, 4
	note A#4, 4
	note A_4, 4
	note G_4, 4
	note E_4, 4
	snd_duty_env_len $40, $91, $80
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	snd_duty_env_len $00, $91, $80
	note F_4, 4
	note G#4, 4
	note A_4, 4
	note C_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note A_4, 4
	snd_duty_env_len $40, $91, $80
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	rest 4
	note C_4, 4
	snd_duty_env_len $00, $91, $80
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 4
	snd_ret

Song08_68FE:
	snd_length 4
	rest
	note F_4
	rest
	note F_4
	rest
	note F_4
	rest
	note F_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note D#4
	rest
	note D#4
	rest
	note D#4
	rest
	note D#4
	rest
	note A#3
	rest
	note A#3
	rest
	note A#3
	rest
	note A#3
	snd_length_off
	snd_ret

Song08_6922:
	snd_length 4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note E_4
	rest
	note E_4
	note D#4
	note E_4
	rest
	note E_4
	rest
	note E_4
	rest
	note E_4
	note D#4
	note E_4
	rest
	note E_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note E_4
	rest
	note E_4
	note D#4
	note E_4
	rest
	note E_4
	rest
	note E_4
	rest
	note E_4
	note D#4
	note E_4
	rest
	note E_4
	snd_length_off
	snd_ret

Song08_6966:
	snd_length 4
	note G_2
	note G_3
	note G_3
	note G_2
	note G_3
	note G_3
	note G_2
	note G_3
	note G_2
	note B_3
	note B_3
	note G_2
	note B_3
	note B_3
	note G_2
	note B_3
	note G_2
	note D_4
	note D_4
	note G_2
	note D_4
	note D_4
	note G_2
	note D_4
	note G_2
	note F_4
	note F_4
	note G_2
	note D_4
	note G_2
	note E_4
	note F_4
	snd_length_off
	snd_ret

Song08_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_duty_env_len $40, $91, $80
	snd_call 1, Song08_6BC6
	snd_call 1, Song08_6B82
	snd_call 1, Song08_6B5E
	snd_call 1, Song08_6BC6
	snd_call 1, Song08_6AAD
	snd_call 1, Song08_6A23
	snd_duty_env_len $40, $91, $80
	snd_call 1, Song08_6BC6
	snd_call 1, Song08_69E4
	snd_transpose_add 2
	snd_call 1, Song08_69E4
	snd_transpose_add 1
	snd_call 1, Song08_69E4
	snd_transpose_add 2
	snd_call 1, Song08_69E4
	snd_transpose_add 2
	snd_call 1, Song08_69E4
	snd_transpose_add 2
	snd_call 1, Song08_69E4
	snd_transpose_add 1
	snd_call 1, Song08_69E4
	snd_transpose_add 1
	snd_call 1, Song08_69E4
	snd_jump Song08_Ch2

Song08_69E4:
	snd_duty_env_len $00, $53, $80
	rest 3
	snd_pan_right
	note C_2, 4
	note C_3, 4
	note G_3, 2
	note G#3, 2
	note A_3, 2
	note A#3, 2
	note B_3, 2
	note C_4, 2
	note B_3, 2
	note A#3, 2
	note A_3, 2
	note G#3, 2
	note G_3, 2
	note F#3, 2
	snd_pan_left
	note C_2, 4
	note C_3, 4
	note G_3, 2
	note G#3, 2
	note A_3, 2
	note A#3, 2
	note B_3, 2
	note C_4, 2
	note B_3, 2
	note A#3, 2
	note A_3, 2
	note G#3, 2
	note G_3, 1
	snd_ret

Song08_6A23:
	snd_duty_env_len $00, $43, $80
	snd_pan_right
	rest 3
	note A#3, 2
	note D_4, 2
	note F_4, 2
	note A#4, 2
	note D_5, 2
	note A#4, 2
	note F_4, 2
	note D_4, 2
	note A#3, 2
	note D_4, 2
	note F_4, 2
	note A#4, 2
	note D_5, 2
	note A#4, 2
	note F_4, 2
	note D_4, 2
	snd_pan_left
	note A_3, 2
	note C_4, 2
	note F_4, 2
	note A_4, 2
	note C_5, 2
	note A_4, 2
	note F_4, 2
	note C_4, 2
	note A_3, 2
	note C_4, 2
	note F_4, 2
	note A_4, 2
	note C_5, 2
	note A_4, 2
	note F_4, 2
	note C_4, 2
	snd_pan_right
	note G#3, 2
	note C_4, 2
	note D#4, 2
	note G#4, 2
	note C_5, 2
	note G#4, 2
	note D#4, 2
	note C_4, 2
	note G#3, 2
	note C_4, 2
	note D#4, 2
	note G#4, 2
	note C_5, 2
	note G#4, 2
	note D#4, 2
	note C_4, 2
	snd_pan_left
	note G_3, 2
	note A#3, 2
	note D#4, 2
	note G_4, 2
	note A#4, 2
	note G_4, 2
	note D#4, 2
	note A#3, 2
	note G_3, 2
	note A#3, 2
	note D#4, 2
	note G_4, 2
	note A#4, 2
	note G_4, 2
	note D#4, 1
	snd_pan_both
	snd_ret

Song08_6AAD:
	snd_duty_env_len $40, $91, $80
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	snd_duty_env_len $00, $53, $80
	snd_pan_right
	rest 3
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 1
	snd_pan_both
	snd_duty_env_len $40, $91, $80
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	snd_duty_env_len $00, $53, $80
	snd_pan_left
	rest 3
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_4, 4
	note A#4, 4
	note A_4, 4
	note G_4, 4
	note E_4, 1
	snd_pan_both
	snd_duty_env_len $40, $91, $80
	rest 4
	note A_3, 4
	rest 4
	note A_3, 4
	rest 4
	note A_3, 4
	rest 4
	note A_3, 4
	snd_duty_env_len $00, $53, $80
	snd_pan_right
	rest 3
	note F_4, 4
	note G#4, 4
	note A_4, 4
	note C_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note A_4, 1
	snd_pan_both
	snd_duty_env_len $40, $91, $80
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	rest 4
	note G_3, 4
	snd_duty_env_len $00, $53, $80
	snd_pan_left
	rest 3
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_3, 4
	note C_4, 1
	snd_pan_both
	snd_ret

Song08_6B5E:
	snd_length 4
	rest
	note D_4
	rest
	note D_4
	rest
	note D_4
	rest
	note D_4
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	snd_length_off
	snd_ret

Song08_6B82:
	snd_length 4
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note G_3
	rest
	note C_4
	rest
	note C_4
	note C_4
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	note C_4
	note C_4
	rest
	note C_4
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note A_3
	rest
	note C_4
	rest
	note C_4
	note C_4
	note C_4
	rest
	note C_4
	rest
	note C_4
	rest
	note C_4
	note C_4
	note C_4
	rest
	note C_4
	snd_length_off
	snd_ret

Song08_6BC6:
	snd_length 4
	rest
	note D_3
	note D_3
	rest
	note D_3
	note D_3
	rest
	note D_3
	rest
	note G_3
	note G_3
	rest
	note G_3
	note G_3
	rest
	note G_3
	rest
	note B_3
	note B_3
	rest
	note B_3
	note B_3
	rest
	note B_3
	rest
	note B_3
	note B_3
	rest
	note B_3
	rest
	note B_3
	note B_3
	snd_length_off
	snd_ret

Song08_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_duty_env_len $C0, $80, $40
	snd_wave 3
	snd_vol 4
	snd_vibrato_delay 1, 0, 1, 2
	snd_call 3, Song08_6D74
	snd_call 1, Song08_6D67
	snd_call 1, Song08_6CC6
	snd_call 1, Song08_6C75
	snd_call 3, Song08_6D74
	snd_call 1, Song08_6D67
	snd_call 1, Song08_6CC6
	snd_call 1, Song08_6C75
	snd_call 3, Song08_6D74
	snd_call 1, Song08_6D67
	snd_call 2, Song08_6C54
	snd_transpose_add 2
	snd_call 2, Song08_6C54
	snd_transpose_add 1
	snd_call 2, Song08_6C54
	snd_transpose_add 2
	snd_call 2, Song08_6C54
	snd_transpose_add 2
	snd_call 2, Song08_6C54
	snd_transpose_add 1
	snd_call 2, Song08_6C54
	snd_transpose_add 1
	snd_call 2, Song08_6C54
	snd_transpose_add 2
	snd_call 2, Song08_6C54
	snd_jump Song08_Ch3

Song08_6C54:
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 3
	rest 1
	note C_3, 3
	rest 1
	snd_ret

Song08_6C75:
	note A#2, 5
	rest 3
	note G_3, 5
	rest 3
	note F_3, 5
	rest 3
	note G_3, 3
	rest 1
	note F_3, 3
	rest 1
	note F_2, 5
	rest 3
	note D_3, 5
	rest 3
	note C_3, 5
	rest 3
	note D_3, 3
	rest 1
	note C_3, 3
	rest 1
	note G#2, 5
	rest 3
	note F_3, 5
	rest 3
	note D#3, 5
	rest 3
	note F_3, 3
	rest 1
	note D#3, 3
	rest 1
	note D#2, 5
	rest 3
	note C_3, 5
	rest 3
	note A#2, 5
	rest 3
	note A_2, 3
	rest 1
	note G#2, 3
	rest 1
	snd_ret

Song08_6CC6:
	note C_2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note F_2, 5
	rest 3
	note D_3, 5
	rest 3
	note C_3, 5
	rest 3
	note D_3, 3
	rest 1
	note C_3, 3
	rest 1
	note F_2, 5
	rest 3
	note D_3, 5
	rest 3
	note C_3, 5
	rest 3
	note D_3, 3
	rest 1
	note C_3, 3
	rest 1
	note C_2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	note C_2, 5
	rest 3
	note A_2, 5
	rest 3
	note G_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 3
	rest 1
	snd_ret

Song08_6D67:
	note G_2, 5
	rest 7
	note G_2, 5
	rest 3
	note G_2, 5
	rest 7
	snd_ret

Song08_6D74:
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 3
	snd_ret

Song08_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_call 3, Song08_6DE5
	snd_call 1, Song08_6DC8
	snd_call 24, Song08_6DB7
	snd_call 3, Song08_6DE5
	snd_call 1, Song08_6DC8
	snd_call 24, Song08_6DB7
	snd_call 3, Song08_6DE5
	snd_call 1, Song08_6DC8
	snd_call 8, Song08_6DAC
	snd_jump Song08_Ch4

Song08_6DAC:
	snd_vol 9
	note NOISE_10, 16
	note NOISE_10, 16
	note NOISE_10, 16
	note NOISE_10, 16
	snd_ret

Song08_6DB7:
	snd_vol 9
	note NOISE_1, 4
	snd_vol 6
	note NOISE_2, 4
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	snd_ret

Song08_6DC8:
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	note NOISE_2, 4
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	note NOISE_2, 4
	snd_ret

Song08_6DE5:
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	note NOISE_2, 4
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	note NOISE_2, 4
	snd_vol 8
	note NOISE_10, 4
	snd_vol 6
	note NOISE_2, 4
	snd_ret

Song09_Ch1:
	snd_vibrato_delay 2, 0, 2, 4
	snd_call 1, Song09_6F74
	snd_call 24, Song09_6F5B
	snd_call 24, Song09_6F5B
	snd_transpose_add 2
	snd_call 6, Song09_6F5B
	snd_transpose_add -2
	snd_call 6, Song09_6F5B
	snd_call 6, Song09_6F5B
	snd_transpose_add -1
	snd_call 6, Song09_6F5B
	snd_transpose_all 0
	snd_call 24, Song09_6F5B
	snd_call 24, Song09_6F5B
	snd_transpose_add 2
	snd_call 6, Song09_6F5B
	snd_transpose_add -2
	snd_call 6, Song09_6F5B
	snd_call 6, Song09_6F5B
	snd_transpose_add -1
	snd_call 6, Song09_6F5B
	snd_transpose_all 0
	snd_call 2, Song09_6E52
	snd_jump Song09_Ch1

Song09_6E52:
	snd_duty_env_len $00, $82, $80
	rest 8
	note C_5, 12
	note C_5, 12
	note C_5, 4
	note G#4, 1
	note A_4, 7
	note G_4, 12
	note G_4, 12
	note G_4, 12
	note G_4, 4
	note G#4, 1
	note A_4, 7
	note G_4, 12
	note C_5, 12
	note C_5, 12
	note C_5, 4
	note G#4, 1
	note A_4, 7
	note G_4, 4
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_4, 4
	note G#4, 4
	note G_4, 4
	note A_4, 1
	note A#4, 3
	note A_4, 4
	note G_4, 4
	note A_4, 1
	note A#4, 3
	note A_4, 4
	note G_4, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note D_5, 1
	note D#5, 3
	note D_5, 4
	note C_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note G_5, 8
	note G_5, 8
	note F_5, 4
	note D#5, 4
	note F_5, 8
	note F_5, 12
	note D#5, 12
	note C_5, 12
	note C_5, 12
	note C_5, 4
	note G#4, 1
	note A_4, 7
	note G_4, 12
	note G_4, 12
	note G_4, 12
	note G_4, 4
	note G#4, 1
	note A_4, 7
	note G_4, 4
	note G_4, 4
	note A#4, 4
	note B_4, 4
	note D_5, 4
	note B_4, 4
	note G_4, 4
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_4, 4
	note G#4, 4
	note A_4, 4
	note C_5, 4
	note A_4, 4
	note F_4, 4
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	rest 8
	note E_5, 2
	note C_5, 2
	note E_5, 2
	note C_5, 2
	note E_5, 2
	note C_5, 2
	note C_5, 12
	note C_5, 4
	note G#4, 1
	note A_4, 7
	note G_4, 4
	note A#4, 8
	note B_4, 4
	note D_5, 8
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	snd_ret

Song09_6F5B:
	snd_duty_env_len $00, $24, $80
	note C_4, 2
	snd_duty_env_len $40, $24, $80
	note C_4, 2
	snd_duty_env_len $D0, $24, $80
	note C_4, 2
	snd_duty_env_len $80, $24, $80
	note C_4, 2
	snd_ret

Song09_6F74:
	snd_duty_env_len $40, $94, $80
	note C_3, 80
	note C_3, 16
	note C_3, 80
	note C_3, 4
	note D#3, 12
	note F_3, 80
	note F_3, 4
	note D#3, 12
	note C_3, 80
	note F_3, 4
	note F#3, 12
	note G_3, 80
	note G_3, 4
	note F#3, 12
	note F_3, 80
	note F_3, 4
	note D#3, 12
	note C_3, 96
	snd_ret

Song09_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_transpose_add -5
	snd_call 1, Song09_6F74
	snd_transpose 0
	snd_transpose_add -5
	snd_call 24, Song09_6F5B
	snd_transpose_add 2
	snd_call 12, Song09_6F5B
	snd_transpose_add -2
	snd_call 12, Song09_6F5B
	snd_transpose_add 4
	snd_call 6, Song09_6F5B
	snd_transpose_add -2
	snd_call 6, Song09_6F5B
	snd_transpose_add -2
	snd_call 6, Song09_6F5B
	snd_call 6, Song09_6F5B
	snd_transpose_add -5
	snd_call 24, Song09_6F5B
	snd_transpose_add 2
	snd_call 12, Song09_6F5B
	snd_transpose_add -2
	snd_call 12, Song09_6F5B
	snd_transpose_add 4
	snd_call 6, Song09_6F5B
	snd_transpose_add -2
	snd_call 6, Song09_6F5B
	snd_transpose_add -2
	snd_call 6, Song09_6F5B
	snd_call 6, Song09_6F5B
	snd_call 2, Song09_7001
	snd_jump Song09_Ch2

Song09_7001:
	snd_duty_env_len $00, $82, $80
	rest 8
	note G_4, 12
	note G_4, 12
	note G_4, 4
	note F_4, 8
	note E_4, 12
	note E_4, 12
	note E_4, 12
	note E_4, 4
	note F_4, 8
	note E_4, 12
	note G_4, 12
	note G_4, 12
	note G_4, 4
	note F_4, 8
	note E_4, 7
	snd_duty_env_len $00, $44, $80
	snd_pan_right
	note C_4, 4
	note D#4, 4
	note E_4, 4
	note G_4, 4
	note G#4, 4
	note G_4, 4
	note A_4, 1
	note A#4, 3
	note A_4, 4
	note G_4, 4
	note A_4, 1
	note A#4, 3
	note A_4, 4
	note G_4, 4
	snd_pan_left
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 4
	note D_5, 1
	note D#5, 3
	note D_5, 4
	note C_5, 4
	note D#5, 4
	note D_5, 4
	note C_5, 1
	snd_pan_both
	snd_duty_env_len $00, $82, $80
	note D#5, 8
	note D#5, 8
	note D_5, 4
	note C_5, 4
	note D_5, 8
	note C_5, 12
	note C_5, 12
	note G_4, 12
	note G_4, 12
	note G_4, 4
	note F_4, 8
	note E_4, 12
	note E_4, 12
	note E_4, 12
	note E_4, 4
	note F_4, 8
	note E_4, 4
	snd_duty_env_len $00, $44, $80
	snd_pan_right
	rest 3
	note G_4, 4
	note A#4, 4
	note B_4, 4
	note D_5, 4
	note B_4, 4
	note G_4, 4
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	snd_pan_left
	note F_4, 4
	note G#4, 4
	note A_4, 4
	note C_5, 4
	note A_4, 4
	note F_4, 4
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	note D#5, 2
	note A_4, 2
	rest 8
	snd_pan_right
	note E_5, 2
	note C_5, 2
	note E_5, 2
	note C_5, 2
	note E_5, 1
	snd_pan_both
	snd_duty_env_len $00, $82, $80
	note G_4, 12
	note G_4, 4
	note F_4, 8
	note E_4, 4
	snd_duty_env_len $00, $44, $80
	snd_pan_left
	rest 3
	note A#4, 8
	note B_4, 4
	note D_5, 8
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 2
	note B_4, 2
	note F_5, 1
	snd_pan_both
	snd_ret

Song09_Ch3:
	snd_duty_env_len $F0, $80, $40
	snd_duty_env_len $C0, $80, $40
	snd_wave 3
	snd_vol 4
	snd_vibrato_delay 1, 0, 1, 2
	snd_call 1, Song09_7224
	snd_call 4, Song09_7137
	snd_jump Song09_Ch3

Song09_7137:
	note C_2, 8
	rest 4
	note D#2, 8
	rest 4
	note E_2, 8
	rest 4
	note G_2, 4
	rest 4
	note A_2, 3
	rest 1
	note A#2, 8
	rest 4
	note A_2, 8
	rest 4
	note G_2, 8
	rest 4
	note E_2, 4
	rest 4
	note G_2, 3
	rest 1
	note C_2, 8
	rest 4
	note D#2, 8
	rest 4
	note E_2, 8
	rest 4
	note G_2, 4
	rest 4
	note A_2, 3
	rest 1
	note A#2, 8
	rest 4
	note A_2, 8
	rest 4
	note G_2, 8
	rest 4
	note E_2, 4
	rest 4
	note G_2, 3
	rest 1
	note F_2, 8
	rest 4
	note G#2, 8
	rest 4
	note A_2, 8
	rest 4
	note C_3, 4
	rest 4
	note D_3, 3
	rest 1
	note D#3, 8
	rest 4
	note D_3, 8
	rest 4
	note C_3, 8
	rest 4
	note A_2, 4
	rest 4
	note C_3, 3
	rest 1
	note C_2, 8
	rest 4
	note D#2, 8
	rest 4
	note E_2, 8
	rest 4
	note G_2, 4
	rest 4
	note A_2, 3
	rest 1
	note A#2, 8
	rest 4
	note A_2, 8
	rest 4
	note G_2, 8
	rest 4
	note E_2, 4
	rest 4
	note G_2, 3
	rest 1
	note G_2, 8
	rest 4
	note A#2, 8
	rest 4
	note B_2, 8
	rest 4
	note D_3, 4
	rest 4
	note E_3, 3
	rest 1
	note F_2, 8
	rest 4
	note G#2, 8
	rest 4
	note A_2, 8
	rest 4
	note C_3, 4
	rest 4
	note D_3, 3
	rest 1
	note C_2, 8
	rest 4
	note D#2, 8
	rest 4
	note E_2, 8
	rest 4
	note G_2, 4
	rest 4
	note A_2, 3
	rest 1
	note G_2, 8
	rest 4
	note G_2, 8
	rest 4
	note G_2, 8
	rest 4
	note G_2, 8
	rest 4
	snd_ret

Song09_7224:
	note C_2, 8
	rest 72
	note C_2, 8
	rest 8
	note C_2, 8
	rest 72
	note C_2, 3
	rest 1
	note D#2, 8
	rest 4
	note F_2, 8
	rest 72
	note F_2, 3
	rest 1
	note D#2, 8
	rest 4
	note C_2, 8
	rest 72
	note F_2, 3
	rest 1
	note F#2, 8
	rest 4
	note G_2, 8
	rest 72
	note G_2, 3
	rest 1
	note F#2, 8
	rest 4
	note F_2, 8
	rest 72
	note F_2, 3
	rest 1
	note D#2, 8
	rest 4
	note C_2, 8
	rest 88
	snd_ret

Song09_Ch4:
	snd_duty_env_len $50, $81, $80

Song09_7271:
	snd_duty_env_len $50, $82, $80
	note NOISE_2, 12
	snd_duty_env_len $50, $61, $80
	note NOISE_2, 8
	note NOISE_2, 4
	snd_jump Song09_7271

Song0B_Ch1:
	snd_transpose_all 11
	snd_duty_env_len $00, $A1, $80
	snd_vibrato_delay 2, 0, 2, 4
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 2
	snd_duty_env_len $00, $71, $80
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 2
	snd_duty_env_len $00, $42, $80
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 2
	snd_duty_env_len $00, $23, $80
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 6
	snd_end

Song0B_Ch2:
	snd_duty_env_len $00, $62, $80
	snd_vibrato_delay 2, 0, 2, 4
	snd_pan_right
	rest 3
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 2
	snd_pan_left
	snd_duty_env_len $00, $42, $80
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 2
	snd_pan_right
	snd_duty_env_len $00, $24, $80
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 2
	snd_pan_left
	snd_duty_env_len $00, $15, $80
	note G_3, 2
	note A_3, 2
	note C_4, 2
	note E_4, 2
	note G_4, 2
	note A_4, 6
	snd_pan_both
	snd_end

Song0B_Ch3:
	snd_end

Song0B_Ch4:
	snd_end

Song0C_Ch1:
	snd_vibrato_delay 2, 0, 2, 4
	snd_call 1, Song0C_74AA
	snd_call 2, Song0C_7460
	snd_call 1, Song0C_741F
	snd_call 1, Song0C_73AE
	snd_call 1, Song0C_74AA
	snd_call 1, Song0C_741F
	snd_call 1, Song0C_73AE
	snd_call 1, Song0C_74AA
	snd_call 2, Song0C_7381
	snd_call 2, Song0C_7349
	snd_jump Song0C_Ch1

Song0C_7349:
	snd_duty_env_len $D0, $92, $80
	snd_length 4
	note D_3
	note D_4
	note F_4
	note A_4
	note D_5
	note F_5
	note A_5
	note F_5
	note D_5
	note A_4
	note F_4
	note D_4
	note D_3
	note G_3
	note B_3
	note D_4
	note G_4
	note B_4
	note D_5
	note B_4
	note G_4
	note D_4
	note B_3
	note G_3
	note B_3
	note E_4
	note G_4
	note B_4
	note E_5
	note G_5
	note E_5
	note B_4
	note G_4
	note E_4
	note B_3
	note G_3
	note E_3
	note A_3
	note C_4
	note E_4
	note A_4
	note C_5
	note E_5
	note C_5
	note A_4
	note E_4
	note C_4
	note A_3
	snd_length_off
	snd_ret

Song0C_7381:
	snd_duty_env_len $D0, $A2, $80
	rest 12
	note C_4, 8
	note C_4, 4
	note F_4, 8
	note E_4, 12
	note D_4, 12
	note D_4, 12
	note D_4, 4
	note C_4, 8
	note D_4, 16
	rest 12
	note B_3, 8
	note D_4, 4
	note G_4, 8
	note F_4, 12
	note E_4, 12
	note E_4, 12
	note E_4, 4
	note D_4, 8
	note E_4, 16
	snd_ret

Song0C_73AE:
	snd_duty_env_len $00, $A2, $80
	rest 8
	note A_3, 4
	note E_4, 8
	note C_4, 4
	note A_4, 4
	note E_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	rest 8
	note A_3, 4
	note F_4, 8
	note C_4, 4
	note A_4, 4
	note F_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	rest 8
	note G_3, 4
	note D_4, 8
	note B_3, 4
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note B_4, 8
	note G_4, 4
	rest 8
	note D_4, 4
	note B_4, 8
	note G_4, 4
	note D_5, 4
	note B_4, 4
	note G_4, 4
	note G_5, 8
	note G_5, 4
	rest 8
	note A_3, 4
	note E_4, 8
	note C_4, 4
	note A_4, 4
	note E_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	rest 8
	note A_3, 4
	note F_4, 8
	note C_4, 4
	note A_4, 4
	note F_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	snd_ret

Song0C_741F:
	snd_duty_env_len $40, $A2, $80
	rest 12
	note C_5, 12
	note C_5, 24
	note D#5, 8
	note E_5, 12
	note C_5, 28
	rest 12
	note A_4, 12
	note C_5, 24
	note A#4, 8
	note B_4, 12
	note D_5, 4
	note F_5, 24
	snd_duty_env_len $80, $A2, $80
	rest 12
	note C_5, 12
	note C_5, 24
	note D#5, 8
	note E_5, 12
	note C_5, 28
	rest 12
	note A_4, 12
	note C_5, 24
	note A#4, 8
	note B_4, 12
	note D_5, 4
	note F_5, 12
	note F_5, 8
	note F_5, 4
	snd_ret

Song0C_7460:
	snd_duty_env_len $40, $54, $80
	rest 5
	snd_pan_right
	note C_3, 8
	note C_3, 4
	note E_3, 8
	note E_3, 4
	note G_3, 8
	note G_3, 4
	note E_3, 8
	note C_3, 4
	snd_pan_left
	note A_2, 8
	note A_2, 4
	note C_3, 8
	note C_3, 4
	note E_3, 8
	note E_3, 4
	note C_3, 8
	note A_2, 4
	snd_pan_right
	note F_2, 8
	note F_2, 4
	note A_2, 8
	note A_2, 4
	note C_3, 8
	note C_3, 4
	note A_2, 8
	note F_2, 4
	snd_pan_left
	note G_2, 8
	note G_2, 4
	note B_2, 8
	note B_2, 4
	note D_3, 8
	note D_3, 4
	note B_2, 7
	snd_pan_both
	snd_ret

Song0C_74AA:
	snd_duty_env_len $40, $A2, $80
	note G_4, 8
	note G_4, 12
	note G_4, 4
	note G_4, 12
	note G_4, 8
	note G_4, 12
	note G_4, 4
	note G_4, 12
	note G_4, 24
	note G_4, 8
	note G_4, 12
	note G_4, 4
	note G_4, 12
	note G_4, 8
	note G_4, 12
	note G_4, 4
	note G_4, 12
	note G_4, 8
	note G_2, 4
	note A_2, 8
	note B_2, 4
	snd_ret

Song0C_Ch2:
	snd_vibrato_delay 2, 0, 2, 4
	snd_call 1, Song0C_7671
	snd_call 2, Song0C_7630
	snd_call 1, Song0C_75EF
	snd_call 1, Song0C_7577
	snd_call 1, Song0C_7671
	snd_call 1, Song0C_75EF
	snd_call 1, Song0C_7577
	snd_call 1, Song0C_7671
	snd_call 2, Song0C_754A
	snd_pan_right
	snd_call 1, Song0C_7510
	snd_pan_left
	snd_call 1, Song0C_7510
	snd_pan_both
	snd_jump Song0C_Ch2

Song0C_7510:
	snd_duty_env_len $D0, $54, $80
	rest 5
	snd_length 4
	note D_3
	note D_4
	note F_4
	note A_4
	note D_5
	note F_5
	note A_5
	note F_5
	note D_5
	note A_4
	note F_4
	note D_4
	note D_3
	note G_3
	note B_3
	note D_4
	note G_4
	note B_4
	note D_5
	note B_4
	note G_4
	note D_4
	note B_3
	note G_3
	note B_3
	note E_4
	note G_4
	note B_4
	note E_5
	note G_5
	note E_5
	note B_4
	note G_4
	note E_4
	note B_3
	note G_3
	note E_3
	note A_3
	note C_4
	note E_4
	note A_4
	note C_5
	note E_5
	note C_5
	note A_4
	note E_4
	snd_length_off
	note C_4, 3
	snd_ret

Song0C_754A:
	snd_duty_env_len $D0, $A2, $80
	rest 12
	note A_3, 8
	note A_3, 4
	note D_4, 8
	note C_4, 12
	note B_3, 12
	note B_3, 12
	note B_3, 4
	note A_3, 8
	note B_3, 16
	rest 12
	note G_3, 8
	note B_3, 4
	note D_4, 8
	note D_4, 12
	note C_4, 12
	note C_4, 12
	note C_4, 4
	note B_3, 8
	note C_4, 16
	snd_ret

Song0C_7577:
	snd_duty_env_len $00, $53, $80
	rest 5
	snd_pan_right
	rest 8
	note A_3, 4
	note E_4, 8
	note C_4, 4
	note A_4, 4
	note E_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	snd_pan_left
	rest 8
	note A_3, 4
	note F_4, 8
	note C_4, 4
	note A_4, 4
	note F_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	snd_pan_right
	rest 8
	note G_3, 4
	note D_4, 8
	note B_3, 4
	note G_4, 4
	note D_4, 4
	note B_3, 4
	note B_4, 8
	note G_4, 4
	snd_pan_left
	rest 8
	note D_4, 4
	note B_4, 8
	note G_4, 4
	note D_5, 4
	note B_4, 4
	note G_4, 4
	note G_5, 8
	note G_5, 4
	snd_pan_right
	rest 8
	note A_3, 4
	note E_4, 8
	note C_4, 4
	note A_4, 4
	note E_4, 4
	note C_4, 4
	note C_5, 8
	note A_4, 4
	snd_pan_left
	rest 8
	note A_3, 4
	note F_4, 8
	note C_4, 4
	note A_4, 4
	note F_4, 4
	note C_4, 4
	note C_5, 7
	snd_pan_both
	snd_ret

Song0C_75EF:
	snd_duty_env_len $40, $A2, $80
	rest 12
	note G_4, 12
	note G_4, 24
	note C_5, 8
	note C_5, 12
	note A_4, 28
	rest 12
	note F_4, 12
	note A_4, 24
	note G_4, 8
	note G_4, 12
	note B_4, 4
	note D_5, 24
	snd_duty_env_len $80, $A2, $80
	rest 12
	note G_4, 12
	note G_4, 24
	note C_5, 8
	note C_5, 12
	note A_4, 28
	rest 12
	note F_4, 12
	note A_4, 24
	note G_4, 8
	note G_4, 12
	note B_4, 4
	note D_5, 12
	note D_5, 8
	note D_5, 4
	snd_ret

Song0C_7630:
	note C_3, 8
	note C_3, 4
	note E_3, 8
	note E_3, 4
	note G_3, 8
	note G_3, 4
	note E_3, 8
	note C_3, 4
	note A_2, 8
	note A_2, 4
	note C_3, 8
	note C_3, 4
	note E_3, 8
	note E_3, 4
	note C_3, 8
	note A_2, 4
	note F_2, 8
	note F_2, 4
	note A_2, 8
	note A_2, 4
	note C_3, 8
	note C_3, 4
	note A_2, 8
	note F_2, 4
	note G_2, 8
	note G_2, 4
	note B_2, 8
	note B_2, 4
	note D_3, 8
	note D_3, 4
	note B_2, 8
	note G_2, 4
	snd_ret

Song0C_7671:
	snd_duty_env_len $40, $A2, $80
	note B_3, 8
	note B_3, 12
	note B_3, 4
	note B_3, 12
	note B_3, 8
	note B_3, 12
	note B_3, 4
	note B_3, 12
	note B_3, 24
	note B_3, 8
	note B_3, 12
	note B_3, 4
	note B_3, 12
	note B_3, 8
	note B_3, 12
	note B_3, 4
	note B_3, 12
	note B_3, 8
	snd_duty_env_len $40, $64, $80
	snd_pan_left
	rest 3
	note G_2, 4
	note A_2, 8
	note B_2, 1
	snd_pan_both
	snd_ret

Song0C_Ch3:
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 3
	snd_vibrato_delay 1, 0, 1, 2
	snd_vol 3
	snd_call 1, Song0C_7821
	snd_vol 5
	snd_call 4, Song0C_77A0
	snd_call 1, Song0C_773F
	snd_call 1, Song0C_7821
	snd_call 2, Song0C_77A0
	snd_call 1, Song0C_773F
	snd_call 1, Song0C_7821
	snd_call 4, Song0C_76DE
	snd_jump Song0C_Ch3

Song0C_76DE:
	note D_2, 5
	rest 7
	note D_2, 5
	rest 7
	note D_2, 5
	rest 3
	note D_2, 3
	rest 1
	note F_2, 5
	rest 3
	note A_2, 3
	rest 1
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 3
	note G_2, 3
	rest 1
	note B_2, 5
	rest 3
	note D_3, 3
	rest 1
	note E_2, 5
	rest 7
	note E_2, 5
	rest 7
	note E_2, 5
	rest 3
	note E_2, 3
	rest 1
	note G_2, 5
	rest 3
	note B_2, 3
	rest 1
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note A_2, 5
	rest 3
	note A_2, 3
	rest 1
	note C_3, 5
	rest 3
	note E_3, 3
	rest 1
	snd_ret

Song0C_773F:
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note F_2, 5
	rest 7
	note F_2, 5
	rest 7
	note F_2, 5
	rest 7
	note F_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note G_2, 5
	rest 7
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note A_2, 5
	rest 7
	note F_2, 5
	rest 7
	note F_2, 5
	rest 7
	note F_2, 5
	rest 7
	note F_2, 5
	rest 7
	snd_ret

Song0C_77A0:
	note C_3, 4
	rest 4
	note C_3, 3
	rest 1
	note E_3, 4
	rest 4
	note E_3, 3
	rest 1
	note G_3, 4
	rest 4
	note G_3, 3
	rest 1
	note E_3, 4
	rest 4
	note C_3, 3
	rest 1
	note A_2, 4
	rest 4
	note A_2, 3
	rest 1
	note C_3, 4
	rest 4
	note C_3, 3
	rest 1
	note E_3, 4
	rest 4
	note E_3, 3
	rest 1
	note C_3, 4
	rest 4
	note A_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note A_2, 4
	rest 4
	note A_2, 3
	rest 1
	note C_3, 4
	rest 4
	note C_3, 3
	rest 1
	note A_2, 4
	rest 4
	note F_2, 3
	rest 1
	note G_2, 4
	rest 4
	note G_2, 3
	rest 1
	note B_2, 4
	rest 4
	note B_2, 3
	rest 1
	note D_3, 4
	rest 4
	note D_3, 3
	rest 1
	note B_2, 4
	rest 4
	note G_2, 3
	rest 1
	snd_ret

Song0C_7821:
	note G_2, 4
	rest 4
	note G_2, 4
	rest 8
	note G_2, 3
	rest 1
	note G_2, 4
	rest 8
	note G_2, 4
	rest 4
	note G_2, 4
	rest 8
	note G_2, 3
	rest 1
	note G_2, 4
	rest 8
	note G_2, 4
	rest 20
	note G_2, 4
	rest 4
	note G_2, 4
	rest 8
	note G_2, 3
	rest 1
	note G_2, 4
	rest 8
	note G_2, 4
	rest 4
	note G_2, 4
	rest 8
	note G_2, 3
	rest 1
	note G_2, 4
	rest 8
	note G_2, 4
	rest 4
	note G_2, 3
	rest 1
	note A_2, 4
	rest 4
	note B_2, 3
	rest 1
	snd_ret

Song0C_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_call 2, Song0C_78C0
	snd_call 16, Song0C_789D
	snd_call 6, Song0C_789D
	snd_call 2, Song0C_78C0
	snd_call 8, Song0C_789D
	snd_call 6, Song0C_789D
	snd_call 2, Song0C_78C0
	snd_call 16, Song0C_789D
	snd_jump Song0C_Ch4

Song0C_789D:
	snd_vol 7
	note NOISE_11, 8
	snd_vol 5
	note NOISE_2, 4
	snd_vol 9
	note NOISE_4, 8
	snd_vol 5
	note NOISE_2, 4
	snd_vol 8
	note NOISE_10, 4
	snd_vol 5
	note NOISE_2, 4
	note NOISE_3, 4
	snd_vol 9
	note NOISE_4, 8
	snd_vol 5
	note NOISE_2, 4
	snd_ret

Song0C_78C0:
	snd_vol 7
	note NOISE_2, 8
	note NOISE_2, 12
	note NOISE_2, 4
	note NOISE_2, 12
	note NOISE_2, 8
	note NOISE_2, 12
	note NOISE_2, 4
	note NOISE_2, 12
	note NOISE_2, 8
	note NOISE_1, 4
	note NOISE_2, 8
	note NOISE_1, 4
	snd_ret

Song0D_Ch1:
	snd_transpose_all 0
	snd_pan_both
	snd_call 6, Song0D_7974
	snd_call 2, Song0D_78EF
	snd_transpose_add 5
	snd_call 1, Song0D_78EF
	snd_jump Song0D_Ch1

Song0D_78EF:
	snd_duty_env_len $80, $A1, $80
	note F_4, 8
	note G_4, 8
	note A_4, 4
	note A_4, 8
	snd_duty_env_len $80, $81, $80
	note A#4, 2
	note D_4, 2
	note A#4, 2
	note D_4, 2
	note A#4, 2
	note D_4, 2
	snd_duty_env_len $80, $A1, $80
	note A_4, 8
	note G_4, 4
	note F_4, 16
	note E_4, 4
	note F_4, 4
	note G_4, 8
	note F_4, 4
	note E_4, 8
	note F_4, 4
	note A_4, 8
	snd_duty_env_len $80, $81, $80
	note C_4, 2
	note A_3, 2
	note C_4, 2
	note A_3, 2
	note C_4, 2
	note A_3, 2
	snd_duty_env_len $80, $A1, $80
	note D_4, 4
	note C_4, 4
	snd_duty_env_len $80, $A1, $80
	note F_4, 8
	note G_4, 8
	note A_4, 4
	note A_4, 8
	snd_duty_env_len $80, $81, $80
	note A#4, 2
	note D_4, 2
	note A#4, 2
	note D_4, 2
	note A#4, 2
	note D_4, 2
	snd_duty_env_len $80, $A1, $80
	note A_4, 8
	note G_4, 4
	note F_4, 16
	note E_4, 4
	note F_4, 4
	note G_4, 8
	note F_4, 4
	note E_4, 8
	note F_4, 8
	note F_4, 4
	note F_4, 4
	note F_4, 16
	snd_ret

Song0D_7974:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $80, $A1, $80
	note F_2, 8
	note F_2, 8
	note C_2, 4
	note C_2, 8
	note F_2, 8
	note F_2, 8
	note F_2, 4
	note C_2, 4
	note C_2, 4
	note C_2, 8
	snd_ret

Song0D_Ch2:
	snd_call 3, Song0D_7A2E
	snd_call 2, Song0D_79A3
	snd_transpose_add 5
	snd_call 1, Song0D_79A3
	snd_jump Song0D_Ch2

Song0D_79A3:
	snd_duty_env_len $80, $A1, $80
	note A_3, 8
	note A#3, 8
	note C_4, 4
	note C_4, 8
	snd_duty_env_len $80, $42, $80
	snd_pan_right
	rest 3
	note A#4, 2
	note D_4, 2
	note A#4, 2
	note D_4, 2
	note A#4, 1
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note C_4, 8
	note A#3, 4
	note A_3, 16
	note C_4, 4
	note D_4, 4
	note E_4, 8
	note D_4, 4
	note C_4, 8
	note A_3, 4
	note C_4, 8
	snd_duty_env_len $80, $42, $80
	snd_pan_left
	rest 3
	note C_4, 2
	note A_3, 2
	note C_4, 2
	note A_3, 2
	note C_4, 1
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note A#3, 4
	note A_3, 4
	snd_duty_env_len $80, $A1, $80
	note A_3, 8
	note A#3, 8
	note C_4, 4
	note C_4, 8
	snd_duty_env_len $80, $42, $80
	snd_pan_right
	rest 3
	note A#4, 2
	note D_4, 2
	note A#4, 2
	note D_4, 2
	note A#4, 1
	snd_pan_both
	snd_duty_env_len $80, $A1, $80
	note C_4, 8
	note A#3, 4
	note A_3, 16
	note C_4, 4
	note D_4, 4
	note E_4, 8
	note D_4, 4
	note C_4, 8
	note A_3, 8
	note A_3, 4
	note A_3, 4
	note A_3, 16
	snd_ret

Song0D_7A2E:
	snd_vibrato_delay 2, 0, 2, 2
	snd_duty_env_len $80, $52, $80
	rest 3
	snd_pan_right
	note F_2, 8
	note F_2, 8
	note C_2, 4
	note C_2, 8
	note F_2, 8
	note F_2, 8
	note F_2, 4
	note C_2, 4
	note C_2, 4
	note C_2, 5
	snd_pan_both
	rest 3
	snd_pan_left
	note F_2, 8
	note F_2, 8
	note C_2, 4
	note C_2, 8
	note F_2, 8
	note F_2, 8
	note F_2, 4
	note C_2, 4
	note C_2, 4
	note C_2, 5
	snd_pan_both
	snd_ret

Song0D_Ch3:
	rest 128
	snd_duty_env_len $C0, $40, $00
	snd_duty_env_len $80, $40, $00
	snd_wave 8
	snd_vibrato_delay 7, 0, 7, 4
	snd_vol 4
	note F_5, 12
	rest 4
	note F_5, 12
	rest 4
	rest 96
	snd_vibrato_delay 1, 0, 1, 2
	snd_wave 9
	note F_4, 5
	rest 3
	note G_4, 3
	rest 5
	note A_4, 3
	rest 1
	note A_4, 4
	rest 12
	note C_4, 3
	rest 1
	note D_4, 3
	rest 1
	note F_4, 4
	rest 4
	note F_4, 3
	rest 1
	note D_4, 3
	rest 1
	note C_4, 3
	rest 1
	snd_wave 7
	snd_transpose_add 12
	note F_4, 5
	rest 3
	note G_4, 3
	rest 5
	note A_4, 3
	rest 1
	note A_4, 4
	rest 12
	note C_4, 3
	rest 1
	note D_4, 3
	rest 1
	note F_4, 4
	rest 4
	note F_4, 3
	rest 1
	note D_4, 3
	rest 1
	note C_4, 3
	rest 1
	snd_transpose 0
	snd_wave 3
	snd_vol 4
	snd_call 2, Song0D_7AF3
	snd_transpose_add 5
	snd_call 1, Song0D_7AF3
	snd_jump Song0D_Ch3

Song0D_7AF3:
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note C_2, 4
	rest 8
	note C_2, 3
	rest 1
	note C_2, 4
	rest 8
	note C_2, 3
	rest 1
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note F_2, 4
	rest 4
	note D_2, 3
	rest 1
	note C_2, 3
	rest 1
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note F_2, 4
	rest 8
	note F_2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note A#2, 4
	rest 8
	note A#2, 3
	rest 1
	note C_2, 4
	rest 8
	note C_2, 3
	rest 1
	note C_2, 4
	rest 8
	note C_2, 3
	rest 1
	note F_2, 4
	rest 4
	note F_2, 3
	rest 1
	note F_2, 3
	rest 1
	note F_2, 4
	rest 12
	snd_ret

Song0D_Ch4:
	snd_duty_env_len $50, $71, $80
	snd_call 6, Song0D_7BC1
	snd_call 7, Song0D_7BA2
	snd_call 1, Song0D_7B93
	snd_call 15, Song0D_7BA2
	snd_call 1, Song0D_7B93
	snd_jump Song0D_Ch4

Song0D_7B93:
	snd_vol 7
	note NOISE_5, 8
	snd_vol 5
	note NOISE_5, 4
	note NOISE_5, 4
	snd_vol 7
	note NOISE_5, 16
	snd_ret

Song0D_7BA2:
	snd_vol 7
	note NOISE_5, 4
	snd_vol 5
	note NOISE_2, 4
	snd_vol 3
	note NOISE_2, 4
	snd_vol 7
	note NOISE_5, 4
	note NOISE_5, 4
	snd_vol 3
	note NOISE_2, 4
	snd_vol 11
	note NOISE_1, 4
	snd_vol 5
	note NOISE_5, 4
	snd_ret

Song0D_7BC1:
	snd_vol 7
	note NOISE_5, 4
	snd_vol 3
	note NOISE_5, 4
	snd_vol 7
	note NOISE_5, 4
	snd_vol 3
	note NOISE_5, 4
	snd_vol 7
	note NOISE_10, 4
	note NOISE_10, 4
	snd_vol 3
	note NOISE_5, 4
	snd_vol 7
	note NOISE_5, 4
	snd_vol 3
	note NOISE_5, 4
	snd_vol 7
	note NOISE_5, 4
	snd_vol 3
	note NOISE_5, 4
	snd_vol 7
	note NOISE_5, 4
	snd_vol 7
	note NOISE_10, 4
	note NOISE_10, 4
	snd_vol 11
	note NOISE_1, 4
	note NOISE_1, 4
	snd_ret
