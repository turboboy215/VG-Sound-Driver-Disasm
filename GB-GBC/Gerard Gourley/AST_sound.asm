; All Star Tennis 2000 (E) [C][!].gbc - sound driver by Gerard Gourley (GBDK/LCC-compiled C)
; Byte-exact disassembly. RGBDS 0.9.1:
;   rgbasm -o AST_sound.o AST_sound.asm && rgblink -o AST_sound.gbc AST_sound.o
; then compare the ranges listed in the documentation (tools/verify.py does this).
; Code in ROM0, music in bank $13, 22 PCM samples in banks $11-$38.

INCLUDE "gourley_sound.inc"
INCLUDE "ast_ram.inc"

DEF EnableInts  EQU $02CB  ; GBDK enable_interrupts()
DEF DisableInts EQU $02CD  ; GBDK disable_interrupts()

; drum numbers (channel 4 stream)
DEF DRUM_LOW  EQU 0  ; NR42 $81, NR43 $42
DEF DRUM_HIGH EQU 3  ; NR42 $71, NR43 $25

SECTION "PlayPcmSfx", ROM0[$1460]

; void PlayPcmSfx(UINT8 id, UINT8 bank)  (GBDK calling convention: id at sp+2, bank at sp+3)
; Stores the caller's bank in wCurBank (PlayPcm maps it back afterwards), sets the PCM pointer,
; length (from a const word) and bank for sound id 0-11 through a switch, and plays it with PlayPcm.
; An id above 11 goes straight to PlayPcm with the previous sample settings.
PlayPcmSfx:: ; $1460
    ld hl, sp+3                 ; 1460
    ld e, [hl]                  ; 1462
    ld a, e                     ; 1463
    ld [wCurBank], a            ; 1464
    ld hl, sp+2                 ; 1467
    ld e, [hl]                  ; 1469
    ld a, e                     ; 146A
    add a, $80                  ; 146B  switch: id + $80 compared with $8B (signed compare by SDCC/LCC)
    cp $8B                      ; 146D
    jr z, .j1474                ; 146F
    jp nc, PlayPcmSfx_Play      ; 1471
.j1474
    ld a, e                     ; 1474
    rlca                        ; 1475
    sbc a, a                    ; 1476
    ld d, a                     ; 1477
    sla e                       ; 1478
    rl d                        ; 147A
    ld hl, PcmSfxJumpTable      ; 147C
    add hl, de                  ; 147F
    ld d, h                     ; 1480
    ld e, l                     ; 1481
    ld a, [hl+]                 ; 1482
    ld h, [hl]                  ; 1483
    ld l, a                     ; 1484
    jp hl                       ; 1485

PlayPcmSfx_0:: ; $1486
    ld a, $C3                   ; 1486
    ld [wPcmPtr], a             ; 1488
    ld a, $70                   ; 148B
    ld [wPcmPtr+1], a           ; 148D
    ld a, [PcmLen_11+1]         ; 1490
    ld d, a                     ; 1493
    ld a, [PcmLen_11]           ; 1494
    ld e, a                     ; 1497
    ld [wPcmLen], a             ; 1498
    ld a, d                     ; 149B
    ld [wPcmLen+1], a           ; 149C
    ld a, $11                   ; 149F
    ld [wPcmBank], a            ; 14A1
    jp PlayPcmSfx_Play          ; 14A4

PlayPcmSfx_7:: ; $14A7
    ld a, $C3                   ; 14A7
    ld [wPcmPtr], a             ; 14A9
    ld a, $70                   ; 14AC
    ld [wPcmPtr+1], a           ; 14AE
    ld a, [PcmLen_1C+1]         ; 14B1
    ld d, a                     ; 14B4
    ld a, [PcmLen_1C]           ; 14B5
    ld e, a                     ; 14B8
    ld [wPcmLen], a             ; 14B9
    ld a, d                     ; 14BC
    ld [wPcmLen+1], a           ; 14BD
    ld a, $1C                   ; 14C0
    ld [wPcmBank], a            ; 14C2
    jp PlayPcmSfx_Play          ; 14C5

PlayPcmSfx_8:: ; $14C8
    ld a, $C3                   ; 14C8
    ld [wPcmPtr], a             ; 14CA
    ld a, $70                   ; 14CD
    ld [wPcmPtr+1], a           ; 14CF
    ld a, [PcmLen_1E+1]         ; 14D2
    ld d, a                     ; 14D5
    ld a, [PcmLen_1E]           ; 14D6
    ld e, a                     ; 14D9
    ld [wPcmLen], a             ; 14DA
    ld a, d                     ; 14DD
    ld [wPcmLen+1], a           ; 14DE
    ld a, $1E                   ; 14E1
    ld [wPcmBank], a            ; 14E3
    jp PlayPcmSfx_Play          ; 14E6

PlayPcmSfx_2:: ; $14E9
    ld a, $C3                   ; 14E9
    ld [wPcmPtr], a             ; 14EB
    ld a, $70                   ; 14EE
    ld [wPcmPtr+1], a           ; 14F0
    ld a, [PcmLen_20+1]         ; 14F3
    ld d, a                     ; 14F6
    ld a, [PcmLen_20]           ; 14F7
    ld e, a                     ; 14FA
    ld [wPcmLen], a             ; 14FB
    ld a, d                     ; 14FE
    ld [wPcmLen+1], a           ; 14FF
    ld a, $20                   ; 1502
    ld [wPcmBank], a            ; 1504
    jp PlayPcmSfx_Play          ; 1507

PlayPcmSfx_10:: ; $150A
    ld a, $C3                   ; 150A
    ld [wPcmPtr], a             ; 150C
    ld a, $70                   ; 150F
    ld [wPcmPtr+1], a           ; 1511
    ld a, [PcmLen_28+1]         ; 1514
    ld d, a                     ; 1517
    ld a, [PcmLen_28]           ; 1518
    ld e, a                     ; 151B
    ld [wPcmLen], a             ; 151C
    ld a, d                     ; 151F
    ld [wPcmLen+1], a           ; 1520
    ld a, $22                   ; 1523
    ld [wPcmBank], a            ; 1525
    jp PlayPcmSfx_Play          ; 1528

PlayPcmSfx_11:: ; $152B
    ld a, $C3                   ; 152B
    ld [wPcmPtr], a             ; 152D
    ld a, $70                   ; 1530
    ld [wPcmPtr+1], a           ; 1532
    ld a, [PcmLen_24+1]         ; 1535
    ld d, a                     ; 1538
    ld a, [PcmLen_24]           ; 1539
    ld e, a                     ; 153C
    ld [wPcmLen], a             ; 153D
    ld a, d                     ; 1540
    ld [wPcmLen+1], a           ; 1541
    ld a, $24                   ; 1544
    ld [wPcmBank], a            ; 1546
    jp PlayPcmSfx_Play          ; 1549

PlayPcmSfx_6:: ; $154C
    ld a, $C3                   ; 154C
    ld [wPcmPtr], a             ; 154E
    ld a, $70                   ; 1551
    ld [wPcmPtr+1], a           ; 1553
    ld a, [PcmLen_26+1]         ; 1556
    ld d, a                     ; 1559
    ld a, [PcmLen_26]           ; 155A
    ld e, a                     ; 155D
    ld [wPcmLen], a             ; 155E
    ld a, d                     ; 1561
    ld [wPcmLen+1], a           ; 1562
    ld a, $26                   ; 1565
    ld [wPcmBank], a            ; 1567
    jp PlayPcmSfx_Play          ; 156A

PlayPcmSfx_4:: ; $156D
    ld a, $C3                   ; 156D
    ld [wPcmPtr], a             ; 156F
    ld a, $70                   ; 1572
    ld [wPcmPtr+1], a           ; 1574
    ld a, [PcmLen_28+1]         ; 1577
    ld d, a                     ; 157A
    ld a, [PcmLen_28]           ; 157B
    ld e, a                     ; 157E
    ld [wPcmLen], a             ; 157F
    ld a, d                     ; 1582
    ld [wPcmLen+1], a           ; 1583
    ld a, $28                   ; 1586
    ld [wPcmBank], a            ; 1588
    jp PlayPcmSfx_Play          ; 158B

PlayPcmSfx_5:: ; $158E
    ld a, $00                   ; 158E
    ld [wPcmPtr], a             ; 1590
    ld a, $40                   ; 1593
    ld [wPcmPtr+1], a           ; 1595
    ld a, [PcmLen_34+1]         ; 1598
    ld d, a                     ; 159B
    ld a, [PcmLen_34]           ; 159C
    ld e, a                     ; 159F
    ld [wPcmLen], a             ; 15A0
    ld a, d                     ; 15A3
    ld [wPcmLen+1], a           ; 15A4
    ld a, $34                   ; 15A7
    ld [wPcmBank], a            ; 15A9
    jp PlayPcmSfx_Play          ; 15AC

PlayPcmSfx_1:: ; $15AF
    ld a, $00                   ; 15AF
    ld [wPcmPtr], a             ; 15B1
    ld a, $40                   ; 15B4
    ld [wPcmPtr+1], a           ; 15B6
    ld a, [PcmLen_38+1]         ; 15B9
    ld d, a                     ; 15BC
    ld a, [PcmLen_38]           ; 15BD
    ld e, a                     ; 15C0
    ld [wPcmLen], a             ; 15C1
    ld a, d                     ; 15C4
    ld [wPcmLen+1], a           ; 15C5
    ld a, $38                   ; 15C8
    ld [wPcmBank], a            ; 15CA
    jp PlayPcmSfx_Play          ; 15CD

PlayPcmSfx_9:: ; $15D0
    ld a, $C3                   ; 15D0
    ld [wPcmPtr], a             ; 15D2
    ld a, $70                   ; 15D5
    ld [wPcmPtr+1], a           ; 15D7
    ld a, [PcmLen_2E+1]         ; 15DA
    ld d, a                     ; 15DD
    ld a, [PcmLen_2E]           ; 15DE
    ld e, a                     ; 15E1
    ld [wPcmLen], a             ; 15E2
    ld a, d                     ; 15E5
    ld [wPcmLen+1], a           ; 15E6
    ld a, $2E                   ; 15E9
    ld [wPcmBank], a            ; 15EB
    jp PlayPcmSfx_Play          ; 15EE

PlayPcmSfx_3:: ; $15F1
    ld a, $C3                   ; 15F1
    ld [wPcmPtr], a             ; 15F3
    ld a, $70                   ; 15F6
    ld [wPcmPtr+1], a           ; 15F8
    ld a, [PcmLen_30+1]         ; 15FB
    ld d, a                     ; 15FE
    ld a, [PcmLen_30]           ; 15FF
    ld e, a                     ; 1602
    ld [wPcmLen], a             ; 1603
    ld a, d                     ; 1606
    ld [wPcmLen+1], a           ; 1607
    ld a, $30                   ; 160A
    ld [wPcmBank], a            ; 160C

PlayPcmSfx_Play:: ; $160F
    call PlayPcm                ; 160F
    ret                         ; 1612

SECTION "SoundInit", ROM0[$29B8]

; SoundInit: sound on, all channels to both terminals, ch3 length/level. Called at boot ($04E9) and at $05C5.
SoundInit:: ; $29B8
    ld a, $85                   ; 29B8  NR52 = $85 (bit 7 = on; bits 0/2 are read-only)
    ldh [rNR52], a              ; 29BA
    ld a, $00                   ; 29BC
    ldh [rNR30], a              ; 29BE
    ld a, $00                   ; 29C0
    ldh [rNR51], a              ; 29C2
    ld a, $77                   ; 29C4
    ldh [rNR50], a              ; 29C6
    ld a, $FF                   ; 29C8
    ldh [rNR51], a              ; 29CA
    ld a, $80                   ; 29CC
    ldh [rNR31], a              ; 29CE
    ld a, $20                   ; 29D0
    ldh [rNR32], a              ; 29D2
    ld a, $00                   ; 29D4
    ldh [rNR33], a              ; 29D6
    ret                         ; 29D8

SECTION "Music and PCM code", ROM0[$2BF0]

; MusicStart: called once from $0581. The game has one tune, in bank $13.
; 1) builds wave RAM from the 32 nibbles of WaveShape (through the const pointer ConstWaveRam = $FF30),
; 2) clears the positions, reads each stream's first byte into its timer, steps the positions to 1,
; 3) sound on, master $77, NR51 $FF, all four channels on, ch2 vibrato state reset,
; 4) NR10 = 0, NR12 = $64, NR22 = $F0, NR30 = $80, NR32 = $40 (half level).
; Interrupts are off during the routine; the last write maps wCurBank back.
MusicStart:: ; $2BF0
    push bc                     ; 2BF0
    call DisableInts            ; 2BF1
    ld a, $13                   ; 2BF4  map the music bank
    ld [$2000], a               ; 2BF6
    ld a, $00                   ; 2BF9
    ld [wLoopI], a              ; 2BFB
    ld a, $00                   ; 2BFE
    ld [wLoopJ], a              ; 2C00
    jp .j2C5B                   ; 2C03
.j2C06
    ld a, [wLoopI]              ; 2C06
    ld e, a                     ; 2C09
    add a, $11                  ; 2C0A
    ld c, a                     ; 2C0C
    ld a, $00                   ; 2C0D
    adc a, $3D                  ; 2C0F
    ld b, a                     ; 2C11
    ld a, [bc]                  ; 2C12
    ld c, a                     ; 2C13
    ld [wWaveByte], a           ; 2C14
    ld hl, wWaveByte            ; 2C17
    sla [hl]                    ; 2C1A  wWaveByte = WaveShape[i] << 4 ...
    sla [hl]                    ; 2C1C
    sla [hl]                    ; 2C1E
    sla [hl]                    ; 2C20
    inc e                       ; 2C22
    ld a, e                     ; 2C23
    ld [wLoopI], a              ; 2C24
    ld e, a                     ; 2C27
    add a, $11                  ; 2C28
    ld c, a                     ; 2C2A
    ld a, $00                   ; 2C2B
    adc a, $3D                  ; 2C2D
    ld b, a                     ; 2C2F
    ld a, [bc]                  ; 2C30
    ld c, a                     ; 2C31
    ld a, [wWaveByte]           ; 2C32
    add a, c                    ; 2C35  ... + WaveShape[i+1]
    ld [wWaveByte], a           ; 2C36
    inc e                       ; 2C39
    ld a, e                     ; 2C3A
    ld [wLoopI], a              ; 2C3B
    ld a, [wLoopJ]              ; 2C3E
    ld e, a                     ; 2C41
    ld d, $00                   ; 2C42
    ld a, [ConstWaveRam+1]      ; 2C44
    ld b, a                     ; 2C47
    ld a, [ConstWaveRam]        ; 2C48
    ld c, a                     ; 2C4B
    ld a, e                     ; 2C4C
    add a, c                    ; 2C4D
    ld e, a                     ; 2C4E
    ld a, d                     ; 2C4F
    adc a, b                    ; 2C50
    ld d, a                     ; 2C51
    ld a, [wWaveByte]           ; 2C52
    ld c, a                     ; 2C55
    ld [de], a                  ; 2C56  *(ConstWaveRam + j) = wWaveByte
    ld hl, wLoopJ               ; 2C57
    inc [hl]                    ; 2C5A
.j2C5B
    ld a, [wLoopJ]              ; 2C5B
    cp $10                      ; 2C5E
    jp nz, .j2C06               ; 2C60
    ld a, [ConstZero+1]         ; 2C63
    ld d, a                     ; 2C66
    ld a, [ConstZero]           ; 2C67
    ld e, a                     ; 2C6A
    ld [wMusUnused94], a        ; 2C6B
    ld a, d                     ; 2C6E
    ld [wMusUnused94+1], a      ; 2C6F
    ld a, $00                   ; 2C72
    ld [wMusUnused84], a        ; 2C74
    ld a, $00                   ; 2C77
    ld [wMusUnused85], a        ; 2C79
    ld a, $00                   ; 2C7C
    ld [wMusUnused86], a        ; 2C7E
    ld a, $00                   ; 2C81
    ld [wMusUnused87], a        ; 2C83
    ld a, [ConstZero+1]         ; 2C86
    ld d, a                     ; 2C89
    ld a, [ConstZero]           ; 2C8A
    ld e, a                     ; 2C8D
    ld [wCh1Pos], a             ; 2C8E
    ld a, d                     ; 2C91
    ld [wCh1Pos+1], a           ; 2C92
    ld a, e                     ; 2C95
    ld [wCh2Pos], a             ; 2C96
    ld a, d                     ; 2C99
    ld [wCh2Pos+1], a           ; 2C9A
    ld a, [ConstZero+1]         ; 2C9D
    ld d, a                     ; 2CA0
    ld a, [ConstZero]           ; 2CA1
    ld e, a                     ; 2CA4
    ld [wCh3Pos], a             ; 2CA5
    ld a, d                     ; 2CA8
    ld [wCh3Pos+1], a           ; 2CA9
    ld a, [ConstZero+1]         ; 2CAC
    ld d, a                     ; 2CAF
    ld a, [ConstZero]           ; 2CB0
    ld e, a                     ; 2CB3
    ld [wCh4Pos], a             ; 2CB4
    ld a, d                     ; 2CB7
    ld [wCh4Pos+1], a           ; 2CB8
    ld a, [wCh1Pos+1]           ; 2CBB
    ld d, a                     ; 2CBE
    ld a, [wCh1Pos]             ; 2CBF
    ld e, a                     ; 2CC2
    ld hl, MusCh1               ; 2CC3  timer = first byte of each stream
    add hl, de                  ; 2CC6
    ld d, h                     ; 2CC7
    ld e, l                     ; 2CC8
    ld a, [de]                  ; 2CC9
    ld e, a                     ; 2CCA
    ld [wCh1Timer], a           ; 2CCB
    ld a, [wCh2Pos+1]           ; 2CCE
    ld d, a                     ; 2CD1
    ld a, [wCh2Pos]             ; 2CD2
    ld e, a                     ; 2CD5
    ld hl, MusCh2               ; 2CD6
    add hl, de                  ; 2CD9
    ld d, h                     ; 2CDA
    ld e, l                     ; 2CDB
    ld a, [de]                  ; 2CDC
    ld e, a                     ; 2CDD
    ld [wCh2Timer], a           ; 2CDE
    ld a, [wCh3Pos+1]           ; 2CE1
    ld d, a                     ; 2CE4
    ld a, [wCh3Pos]             ; 2CE5
    ld e, a                     ; 2CE8
    ld hl, MusCh3               ; 2CE9
    add hl, de                  ; 2CEC
    ld d, h                     ; 2CED
    ld e, l                     ; 2CEE
    ld a, [de]                  ; 2CEF
    ld e, a                     ; 2CF0
    ld [wCh3Timer], a           ; 2CF1
    ld a, [wCh4Pos+1]           ; 2CF4
    ld d, a                     ; 2CF7
    ld a, [wCh4Pos]             ; 2CF8
    ld e, a                     ; 2CFB
    ld hl, MusCh4               ; 2CFC
    add hl, de                  ; 2CFF
    ld d, h                     ; 2D00
    ld e, l                     ; 2D01
    ld a, [de]                  ; 2D02
    ld e, a                     ; 2D03
    ld [wCh4Timer], a           ; 2D04
    ld a, [ConstOne+1]          ; 2D07
    ld d, a                     ; 2D0A
    ld a, [ConstOne]            ; 2D0B
    ld e, a                     ; 2D0E
    ld a, [wCh1Pos+1]           ; 2D0F
    ld b, a                     ; 2D12
    ld a, [wCh1Pos]             ; 2D13
    ld c, a                     ; 2D16
    add a, e                    ; 2D17
    ld c, a                     ; 2D18
    ld a, b                     ; 2D19
    adc a, d                    ; 2D1A
    ld b, a                     ; 2D1B
    ld a, c                     ; 2D1C
    ld [wCh1Pos], a             ; 2D1D
    ld a, b                     ; 2D20
    ld [wCh1Pos+1], a           ; 2D21
    ld a, [wCh2Pos+1]           ; 2D24
    ld b, a                     ; 2D27
    ld a, [wCh2Pos]             ; 2D28
    ld c, a                     ; 2D2B
    add a, e                    ; 2D2C
    ld e, a                     ; 2D2D
    ld a, b                     ; 2D2E
    adc a, d                    ; 2D2F
    ld d, a                     ; 2D30
    ld a, e                     ; 2D31
    ld [wCh2Pos], a             ; 2D32
    ld a, d                     ; 2D35
    ld [wCh2Pos+1], a           ; 2D36
    ld a, [wCh3Pos+1]           ; 2D39
    ld d, a                     ; 2D3C
    ld a, [wCh3Pos]             ; 2D3D
    ld e, a                     ; 2D40
    ld a, [ConstOne+1]          ; 2D41
    ld b, a                     ; 2D44
    ld a, [ConstOne]            ; 2D45
    ld c, a                     ; 2D48
    ld a, e                     ; 2D49
    add a, c                    ; 2D4A
    ld e, a                     ; 2D4B
    ld a, d                     ; 2D4C
    adc a, b                    ; 2D4D
    ld d, a                     ; 2D4E
    ld a, e                     ; 2D4F
    ld [wCh3Pos], a             ; 2D50
    ld a, d                     ; 2D53
    ld [wCh3Pos+1], a           ; 2D54
    ld a, [wCh4Pos+1]           ; 2D57
    ld d, a                     ; 2D5A
    ld a, [wCh4Pos]             ; 2D5B
    ld e, a                     ; 2D5E
    ld a, [ConstOne+1]          ; 2D5F
    ld b, a                     ; 2D62
    ld a, [ConstOne]            ; 2D63
    ld c, a                     ; 2D66
    ld a, e                     ; 2D67
    add a, c                    ; 2D68
    ld e, a                     ; 2D69
    ld a, d                     ; 2D6A
    adc a, b                    ; 2D6B
    ld d, a                     ; 2D6C
    ld a, e                     ; 2D6D
    ld [wCh4Pos], a             ; 2D6E
    ld a, d                     ; 2D71
    ld [wCh4Pos+1], a           ; 2D72
    ld a, $80                   ; 2D75  NR52 = $80
    ldh [rNR52], a              ; 2D77
    ld a, $77                   ; 2D79
    ldh [rNR50], a              ; 2D7B
    ld a, $FF                   ; 2D7D
    ldh [rNR51], a              ; 2D7F
    ld a, $01                   ; 2D81
    ld [wMusicOn], a            ; 2D83
    ld a, $01                   ; 2D86
    ld [wCh1On], a              ; 2D88
    ld a, $01                   ; 2D8B
    ld [wCh2On], a              ; 2D8D
    ld a, $01                   ; 2D90
    ld [wCh3On], a              ; 2D92
    ld a, $01                   ; 2D95
    ld [wCh4On], a              ; 2D97
    ld a, $00                   ; 2D9A
    ld [wCh2VibPhase], a        ; 2D9C
    ld a, $01                   ; 2D9F
    ld [wCh2VibUp], a           ; 2DA1
    ld a, $00                   ; 2DA4
    ld [wCh2VibTimer], a        ; 2DA6
    ld a, $00                   ; 2DA9
    ld [wCh2VibStep], a         ; 2DAB
    ld a, $00                   ; 2DAE
    ldh [rNR10], a              ; 2DB0
    ld a, $64                   ; 2DB2  NR12 = $64: ch1 starts at volume 6, decreasing (pace 4)
    ldh [rNR12], a              ; 2DB4
    ld a, $F0                   ; 2DB6  NR22 = $F0: ch2 volume 15, no envelope
    ldh [rNR22], a              ; 2DB8
    ld a, $80                   ; 2DBA
    ldh [rNR30], a              ; 2DBC
    ld a, $40                   ; 2DBE  NR32 = $40: ch3 at half level
    ldh [rNR32], a              ; 2DC0
    ld a, [wCurBank]            ; 2DC2
    ld e, a                     ; 2DC5
    ld [$2000], a               ; 2DC6
    call EnableInts             ; 2DC9
    pop bc                      ; 2DCC
    ret                         ; 2DCD

; MusicUpdate: called from the VBlank code at $0FC8 while wMusicUpdateOn = 1.
; Maps bank $13, runs MusicTick while wMusicOn != 0, then wMusicOn = sum of the four channel flags
; (so it drops to 0 when every stream has ended: the tune does not loop). The game waits for that at $08:463C.
MusicUpdate:: ; $2DCE
    ld a, $13                   ; 2DCE
    ld [$2000], a               ; 2DD0
    ld a, [wMusicOn]            ; 2DD3
    cp $00                      ; 2DD6
    jp z, .j2DF4                ; 2DD8
    call MusicTick              ; 2DDB
    ld a, [wCh1On]              ; 2DDE
    ld e, a                     ; 2DE1
    ld a, [wCh2On]              ; 2DE2
    add a, e                    ; 2DE5
    ld e, a                     ; 2DE6
    ld a, [wCh3On]              ; 2DE7
    add a, e                    ; 2DEA
    ld e, a                     ; 2DEB
    ld a, [wCh4On]              ; 2DEC
    add a, e                    ; 2DEF
    ld e, a                     ; 2DF0
    ld [wMusicOn], a            ; 2DF1
.j2DF4
    ld a, [wCurBank]            ; 2DF4
    ld e, a                     ; 2DF7
    ld [$2000], a               ; 2DF8
    ret                         ; 2DFB

; MusicTick: one frame for each channel. Each channel: if its timer is 0, read the next event
; (type, value) at stream + pos, act on it, then read the length into the timer; else count the timer down.
; So an event lasts length + 1 frames. Positions are 16-bit offsets into the bank-$13 streams.
; --- channel 1: notes on NR13/NR14 (trigger), type 1 NR11, 2 NR12, 3 NR10, 4 off
MusicTick:: ; $2DFC
    add sp, -2                  ; 2DFC
    push bc                     ; 2DFE
    ld a, [wCh1On]              ; 2DFF
    cp $01                      ; 2E02
    jp nz, MusTickCh2           ; 2E04
    ld a, [wCh1Timer]           ; 2E07
    cp $00                      ; 2E0A
    jp nz, .j2EFF               ; 2E0C
    ld a, [wCh1Pos+1]           ; 2E0F
    ld d, a                     ; 2E12
    ld a, [wCh1Pos]             ; 2E13
    ld e, a                     ; 2E16
    ld hl, MusCh1               ; 2E17
    add hl, de                  ; 2E1A
    ld b, h                     ; 2E1B
    ld c, l                     ; 2E1C
    ld a, [bc]                  ; 2E1D
    ld c, a                     ; 2E1E
    ld [wCh1Type], a            ; 2E1F
    ld a, [ConstOne+1]          ; 2E22
    ld b, a                     ; 2E25
    ld a, [ConstOne]            ; 2E26
    ld c, a                     ; 2E29
    ld a, e                     ; 2E2A
    add a, c                    ; 2E2B
    ld e, a                     ; 2E2C
    ld a, d                     ; 2E2D
    adc a, b                    ; 2E2E
    ld d, a                     ; 2E2F
    ld a, e                     ; 2E30
    ld [wCh1Pos], a             ; 2E31
    ld a, d                     ; 2E34
    ld [wCh1Pos+1], a           ; 2E35
    ld d, a                     ; 2E38
    ld a, [wCh1Pos]             ; 2E39
    ld e, a                     ; 2E3C
    ld hl, MusCh1               ; 2E3D
    add hl, de                  ; 2E40
    ld d, h                     ; 2E41
    ld e, l                     ; 2E42
    ld a, [de]                  ; 2E43
    ld e, a                     ; 2E44
    ld [wCh1Value], a           ; 2E45
    ld a, [wCh1Type]            ; 2E48
    cp $00                      ; 2E4B
    jp nz, .j2E80               ; 2E4D  type 0: note. $48 plays table entry $48 = period $7FF (a silent rest)
    ld a, [wCh1Value]           ; 2E50
    ld e, a                     ; 2E53
    add a, $7F                  ; 2E54
    ld e, a                     ; 2E56
    ld a, $00                   ; 2E57
    adc a, $3C                  ; 2E59
    ld d, a                     ; 2E5B
    ld a, [de]                  ; 2E5C
    ld e, a                     ; 2E5D
    ldh [rNR13], a              ; 2E5E  NR13 = FreqLo[note]
    ld a, [wCh1Value]           ; 2E60
    ld e, a                     ; 2E63
    add a, $C8                  ; 2E64
    ld e, a                     ; 2E66
    ld a, $00                   ; 2E67
    adc a, $3C                  ; 2E69
    ld d, a                     ; 2E6B
    ld a, [de]                  ; 2E6C
    ld e, a                     ; 2E6D
    ld d, $00                   ; 2E6E
    ld a, [ConstTrigger+1]      ; 2E70
    ld b, a                     ; 2E73
    ld a, [ConstTrigger]        ; 2E74
    ld c, a                     ; 2E77
    or e                        ; 2E78
    ld e, a                     ; 2E79
    ld a, b                     ; 2E7A
    or d                        ; 2E7B
    ld d, a                     ; 2E7C
    ld a, e                     ; 2E7D
    ldh [rNR14], a              ; 2E7E  NR14 = FreqHi[note] | $80 (trigger). NR12 is not rewritten: the envelope set by type 2 is kept
.j2E80
    ld a, [wCh1Type]            ; 2E80
    cp $03                      ; 2E83
    jp nz, .j2E8E               ; 2E85
    ld a, [wCh1Value]           ; 2E88
    ld e, a                     ; 2E8B
    ldh [rNR10], a              ; 2E8C  type 3: NR10 sweep
.j2E8E
    ld a, [wCh1Type]            ; 2E8E
    cp $02                      ; 2E91
    jp nz, .j2E9C               ; 2E93
    ld a, [wCh1Value]           ; 2E96
    ld e, a                     ; 2E99
    ldh [rNR12], a              ; 2E9A  type 2: NR12 (takes effect at the next trigger)
.j2E9C
    ld a, [wCh1Type]            ; 2E9C
    cp $01                      ; 2E9F
    jp nz, .j2EAA               ; 2EA1
    ld a, [wCh1Value]           ; 2EA4
    ld e, a                     ; 2EA7
    ldh [rNR11], a              ; 2EA8  type 1: NR11 duty
.j2EAA
    ld a, [wCh1Type]            ; 2EAA
    cp $04                      ; 2EAD
    jp nz, .j2EB7               ; 2EAF
    ld a, $00                   ; 2EB2
    ld [wCh1On], a              ; 2EB4  type 4: channel 1 off (the register state is left as it is)
.j2EB7
    ld a, [ConstOne+1]          ; 2EB7
    ld d, a                     ; 2EBA
    ld a, [ConstOne]            ; 2EBB
    ld e, a                     ; 2EBE
    ld hl, sp+2                 ; 2EBF
    ld a, e                     ; 2EC1
    ld [hl+], a                 ; 2EC2
    ld [hl], d                  ; 2EC3
    ld a, [wCh1Pos+1]           ; 2EC4
    ld b, a                     ; 2EC7
    ld a, [wCh1Pos]             ; 2EC8
    ld c, a                     ; 2ECB
    add a, e                    ; 2ECC
    ld c, a                     ; 2ECD
    ld a, b                     ; 2ECE
    adc a, d                    ; 2ECF
    ld b, a                     ; 2ED0
    ld a, c                     ; 2ED1
    ld [wCh1Pos], a             ; 2ED2
    ld a, b                     ; 2ED5
    ld [wCh1Pos+1], a           ; 2ED6
    ld b, a                     ; 2ED9
    ld a, [wCh1Pos]             ; 2EDA
    ld c, a                     ; 2EDD
    ld hl, MusCh1               ; 2EDE
    add hl, bc                  ; 2EE1
    ld d, h                     ; 2EE2
    ld e, l                     ; 2EE3
    ld a, [de]                  ; 2EE4
    ld e, a                     ; 2EE5
    ld [wCh1Timer], a           ; 2EE6
    ld hl, sp+2                 ; 2EE9
    ld a, [hl+]                 ; 2EEB
    ld d, [hl]                  ; 2EEC
    ld e, a                     ; 2EED
    ld a, c                     ; 2EEE
    add a, e                    ; 2EEF
    ld e, a                     ; 2EF0
    ld a, b                     ; 2EF1
    adc a, d                    ; 2EF2
    ld d, a                     ; 2EF3
    ld a, e                     ; 2EF4
    ld [wCh1Pos], a             ; 2EF5
    ld a, d                     ; 2EF8
    ld [wCh1Pos+1], a           ; 2EF9
    jp MusTickCh2               ; 2EFC
.j2EFF
    ld hl, wCh1Timer            ; 2EFF
    dec [hl]                    ; 2F02

; --- channel 2: notes one octave down (note - 12), with a "vibrato" that never gets to run (see MusCh2Vibrato)
MusTickCh2:: ; $2F03
    ld a, [wCh2On]              ; 2F03
    cp $01                      ; 2F06
    jp nz, MusTickCh3           ; 2F08
    ld a, [wCh2Timer]           ; 2F0B
    cp $00                      ; 2F0E
    jp nz, .j3080               ; 2F10
    ld a, [wCh2Pos+1]           ; 2F13
    ld d, a                     ; 2F16
    ld a, [wCh2Pos]             ; 2F17
    ld e, a                     ; 2F1A
    ld hl, MusCh2               ; 2F1B
    add hl, de                  ; 2F1E
    ld d, h                     ; 2F1F
    ld e, l                     ; 2F20
    ld a, [de]                  ; 2F21
    ld e, a                     ; 2F22
    ld [wCh2Type], a            ; 2F23
    ld a, [wCh2Pos+1]           ; 2F26
    ld d, a                     ; 2F29
    ld a, [wCh2Pos]             ; 2F2A
    ld e, a                     ; 2F2D
    ld a, [ConstOne+1]          ; 2F2E
    ld b, a                     ; 2F31
    ld a, [ConstOne]            ; 2F32
    ld c, a                     ; 2F35
    ld a, e                     ; 2F36
    add a, c                    ; 2F37
    ld e, a                     ; 2F38
    ld a, d                     ; 2F39
    adc a, b                    ; 2F3A
    ld d, a                     ; 2F3B
    ld a, e                     ; 2F3C
    ld [wCh2Pos], a             ; 2F3D
    ld a, d                     ; 2F40
    ld [wCh2Pos+1], a           ; 2F41
    ld d, a                     ; 2F44
    ld a, [wCh2Pos]             ; 2F45
    ld e, a                     ; 2F48
    ld hl, MusCh2               ; 2F49
    add hl, de                  ; 2F4C
    ld d, h                     ; 2F4D
    ld e, l                     ; 2F4E
    ld a, [de]                  ; 2F4F
    ld e, a                     ; 2F50
    ld [wCh2Value], a           ; 2F51
    ld a, [wCh2Type]            ; 2F54
    cp $00                      ; 2F57
    jp nz, .j3008               ; 2F59
    ld a, [wCh2Value]           ; 2F5C
    cp $48                      ; 2F5F
    jp z, .j2F9F                ; 2F61
    ld a, [wCh2Value]           ; 2F64
    ld e, a                     ; 2F67
    sub $0C                     ; 2F68  note - 12
    ld e, a                     ; 2F6A
    add a, $7F                  ; 2F6B
    ld e, a                     ; 2F6D
    ld a, $00                   ; 2F6E
    adc a, $3C                  ; 2F70
    ld d, a                     ; 2F72
    ld a, [de]                  ; 2F73
    ld e, a                     ; 2F74
    ld [wCh2FreqLo], a          ; 2F75
    ld a, [wCh2Value]           ; 2F78
    ld e, a                     ; 2F7B
    sub $0C                     ; 2F7C
    ld e, a                     ; 2F7E
    add a, $C8                  ; 2F7F
    ld e, a                     ; 2F81
    ld a, $00                   ; 2F82
    adc a, $3C                  ; 2F84
    ld d, a                     ; 2F86
    ld a, [de]                  ; 2F87
    ld e, a                     ; 2F88
    ld d, $00                   ; 2F89
    ld a, [ConstTrigger+1]      ; 2F8B
    ld b, a                     ; 2F8E
    ld a, [ConstTrigger]        ; 2F8F
    ld c, a                     ; 2F92
    or e                        ; 2F93
    ld e, a                     ; 2F94
    ld a, b                     ; 2F95
    or d                        ; 2F96
    ld d, a                     ; 2F97
    ld a, e                     ; 2F98
    ld [wCh2FreqHi], a          ; 2F99
    jp .j2FD1                   ; 2F9C
.j2F9F
    ld a, [wCh2Value]           ; 2F9F  rest: entry $48 without the -12
    ld e, a                     ; 2FA2
    add a, $7F                  ; 2FA3
    ld e, a                     ; 2FA5
    ld a, $00                   ; 2FA6
    adc a, $3C                  ; 2FA8
    ld d, a                     ; 2FAA
    ld a, [de]                  ; 2FAB
    ld e, a                     ; 2FAC
    ld [wCh2FreqLo], a          ; 2FAD
    ld a, [wCh2Value]           ; 2FB0
    ld e, a                     ; 2FB3
    add a, $C8                  ; 2FB4
    ld e, a                     ; 2FB6
    ld a, $00                   ; 2FB7
    adc a, $3C                  ; 2FB9
    ld d, a                     ; 2FBB
    ld a, [de]                  ; 2FBC
    ld e, a                     ; 2FBD
    ld d, $00                   ; 2FBE
    ld a, [ConstTrigger+1]      ; 2FC0
    ld b, a                     ; 2FC3
    ld a, [ConstTrigger]        ; 2FC4
    ld c, a                     ; 2FC7
    or e                        ; 2FC8
    ld e, a                     ; 2FC9
    ld a, b                     ; 2FCA
    or d                        ; 2FCB
    ld d, a                     ; 2FCC
    ld a, e                     ; 2FCD
    ld [wCh2FreqHi], a          ; 2FCE
.j2FD1
    ld a, $01                   ; 2FD1  vibrato on, except for a rest
    ld [wCh2VibOn], a           ; 2FD3
    ld a, [wCh2Value]           ; 2FD6
    cp $48                      ; 2FD9
    jp nz, .j2FE3               ; 2FDB
    ld a, $00                   ; 2FDE
    ld [wCh2VibOn], a           ; 2FE0
.j2FE3
    ld a, $0F                   ; 2FE3  wCh2VibDelay = 15
    ld [wCh2VibDelay], a        ; 2FE5
    ld a, $00                   ; 2FE8
    ld [wCh2VibUp], a           ; 2FEA
    ld a, $00                   ; 2FED
    ld [wCh2VibPhase], a        ; 2FEF
    ld a, $00                   ; 2FF2
    ld [wCh2VibStep], a         ; 2FF4
    ld a, $00                   ; 2FF7
    ld [wCh2VibTimer], a        ; 2FF9
    ld a, [wCh2FreqLo]          ; 2FFC
    ld e, a                     ; 2FFF
    ldh [rNR23], a              ; 3000  NR23 / NR24 (trigger)
    ld a, [wCh2FreqHi]          ; 3002
    ld e, a                     ; 3005
    ldh [rNR24], a              ; 3006
.j3008
    ld a, [wCh2Type]            ; 3008
    cp $02                      ; 300B
    jp nz, .j3016               ; 300D
    ld a, [wCh2Value]           ; 3010
    ld e, a                     ; 3013
    ldh [rNR22], a              ; 3014  type 2: NR22
.j3016
    ld a, [wCh2Type]            ; 3016
    cp $01                      ; 3019
    jp nz, .j3024               ; 301B
    ld a, [wCh2Value]           ; 301E
    ld e, a                     ; 3021
    ldh [rNR21], a              ; 3022  type 1: NR21
.j3024
    ld a, [wCh2Type]            ; 3024
    cp $04                      ; 3027
    jp nz, .j3031               ; 3029
    ld a, $00                   ; 302C  type 4: channel 2 off
    ld [wCh2On], a              ; 302E
.j3031
    ld a, [wCh2Pos+1]           ; 3031
    ld d, a                     ; 3034
    ld a, [wCh2Pos]             ; 3035
    ld e, a                     ; 3038
    ld a, [ConstOne+1]          ; 3039
    ld b, a                     ; 303C
    ld a, [ConstOne]            ; 303D
    ld c, a                     ; 3040
    ld a, e                     ; 3041
    add a, c                    ; 3042
    ld e, a                     ; 3043
    ld a, d                     ; 3044
    adc a, b                    ; 3045
    ld d, a                     ; 3046
    ld a, e                     ; 3047
    ld [wCh2Pos], a             ; 3048
    ld a, d                     ; 304B
    ld [wCh2Pos+1], a           ; 304C
    ld d, a                     ; 304F
    ld a, [wCh2Pos]             ; 3050
    ld e, a                     ; 3053
    ld hl, MusCh2               ; 3054
    add hl, de                  ; 3057
    ld d, h                     ; 3058
    ld e, l                     ; 3059
    ld a, [de]                  ; 305A
    ld e, a                     ; 305B
    ld [wCh2Timer], a           ; 305C
    ld a, [wCh2Pos+1]           ; 305F
    ld d, a                     ; 3062
    ld a, [wCh2Pos]             ; 3063
    ld e, a                     ; 3066
    ld a, [ConstOne+1]          ; 3067
    ld b, a                     ; 306A
    ld a, [ConstOne]            ; 306B
    ld c, a                     ; 306E
    ld a, e                     ; 306F
    add a, c                    ; 3070
    ld e, a                     ; 3071
    ld a, d                     ; 3072
    adc a, b                    ; 3073
    ld d, a                     ; 3074
    ld a, e                     ; 3075
    ld [wCh2Pos], a             ; 3076
    ld a, d                     ; 3079
    ld [wCh2Pos+1], a           ; 307A
    jp MusCh2Vibrato            ; 307D
.j3080
    ld hl, wCh2Timer            ; 3080
    dec [hl]                    ; 3083

; Ch2 vibrato. After the 15-frame delay, wCh2VibTimer is incremented every frame and a step only
; happens when it wraps to 0, i.e. 256 frames later. A note lasts at most 256 frames (length 255), and the
; timer is reset by every note, so no step is ever taken. A step would move the period by 1 (never past
; $7FF or 0), write NR23/NR24 without trigger, and every 4 steps advance the phase: up, down, down, up.
MusCh2Vibrato:: ; $3084
    ld a, [wCh2VibOn]           ; 3084
    cp $01                      ; 3087
    jp nz, MusTickCh3           ; 3089
    ld a, [wCh2VibDelay]        ; 308C
    cp $00                      ; 308F
    jp nz, .j319F               ; 3091
    ld hl, wCh2VibTimer         ; 3094
    inc [hl]                    ; 3097
    ld a, [wCh2VibTimer]        ; 3098
    cp $00                      ; 309B
    jp nz, MusTickCh3           ; 309D
    ld a, $00                   ; 30A0
    ld [wCh2VibTimer], a        ; 30A2
    ld a, [wCh2FreqHi]          ; 30A5
    and $07                     ; 30A8
    ld [wCh2FreqHi], a          ; 30AA
    ld e, a                     ; 30AD
    ld [wCh2VibFreqHi], a       ; 30AE
    ld a, [wCh2FreqLo]          ; 30B1
    ld e, a                     ; 30B4
    ld [wCh2VibFreqLo], a       ; 30B5
    ld a, [wCh2VibUp]           ; 30B8
    cp $01                      ; 30BB
    jp nz, .j30F9               ; 30BD
    ld a, [wCh2VibFreqHi]       ; 30C0
    ld d, a                     ; 30C3
    ld a, [wCh2VibFreqLo]       ; 30C4
    ld e, a                     ; 30C7
    ld a, [ConstPeriodMax+1]    ; 30C8
    ld b, a                     ; 30CB
    ld a, [ConstPeriodMax]      ; 30CC
    ld c, a                     ; 30CF
    cp e                        ; 30D0
    jr nz, .j30D8               ; 30D1
    ld a, b                     ; 30D3
    cp d                        ; 30D4
    jp z, .j312F                ; 30D5
.j30D8
    ld a, [wCh2VibFreqHi]       ; 30D8
    ld d, a                     ; 30DB
    ld a, [wCh2VibFreqLo]       ; 30DC
    ld e, a                     ; 30DF
    ld a, [ConstOne+1]          ; 30E0
    ld b, a                     ; 30E3
    ld a, [ConstOne]            ; 30E4
    ld c, a                     ; 30E7
    ld a, e                     ; 30E8
    add a, c                    ; 30E9
    ld e, a                     ; 30EA
    ld a, d                     ; 30EB
    adc a, b                    ; 30EC
    ld d, a                     ; 30ED
    ld a, e                     ; 30EE
    ld [wCh2VibFreqLo], a       ; 30EF
    ld a, d                     ; 30F2
    ld [wCh2VibFreqHi], a       ; 30F3
    jp .j312F                   ; 30F6
.j30F9
    ld a, [wCh2VibFreqHi]       ; 30F9
    ld d, a                     ; 30FC
    ld a, [wCh2VibFreqLo]       ; 30FD
    ld e, a                     ; 3100
    ld a, [ConstZero+1]         ; 3101
    ld b, a                     ; 3104
    ld a, [ConstZero]           ; 3105
    ld c, a                     ; 3108
    cp e                        ; 3109
    jr nz, .j3111               ; 310A
    ld a, b                     ; 310C
    cp d                        ; 310D
    jp z, .j312F                ; 310E
.j3111
    ld a, [wCh2VibFreqHi]       ; 3111
    ld d, a                     ; 3114
    ld a, [wCh2VibFreqLo]       ; 3115
    ld e, a                     ; 3118
    ld a, [ConstOne+1]          ; 3119
    ld b, a                     ; 311C
    ld a, [ConstOne]            ; 311D
    ld c, a                     ; 3120
    ld a, e                     ; 3121
    sub c                       ; 3122
    ld e, a                     ; 3123
    ld a, d                     ; 3124
    sbc a, b                    ; 3125
    ld d, a                     ; 3126
    ld a, e                     ; 3127
    ld [wCh2VibFreqLo], a       ; 3128
    ld a, d                     ; 312B
    ld [wCh2VibFreqHi], a       ; 312C
.j312F
    ld a, [wCh2VibFreqLo]       ; 312F
    ld e, a                     ; 3132
    ld [wCh2FreqLo], a          ; 3133
    ld a, [wCh2VibFreqHi]       ; 3136
    ld e, a                     ; 3139
    ld [wCh2FreqHi], a          ; 313A
    ld e, a                     ; 313D
    ldh [rNR24], a              ; 313E
    ld a, [wCh2FreqLo]          ; 3140
    ld e, a                     ; 3143
    ldh [rNR23], a              ; 3144
    ld hl, wCh2VibStep          ; 3146
    inc [hl]                    ; 3149
    ld a, [wCh2VibStep]         ; 314A
    cp $04                      ; 314D
    jp nz, MusTickCh3           ; 314F
    ld hl, wCh2VibPhase         ; 3152
    inc [hl]                    ; 3155
    ld a, [wCh2VibPhase]        ; 3156
    cp $04                      ; 3159
    jp nz, .j3163               ; 315B
    ld a, $00                   ; 315E
    ld [wCh2VibPhase], a        ; 3160
.j3163
    ld a, $00                   ; 3163
    ld [wCh2VibStep], a         ; 3165
    ld a, [wCh2VibPhase]        ; 3168
    cp $00                      ; 316B
    jp nz, .j3175               ; 316D
    ld a, $01                   ; 3170
    ld [wCh2VibUp], a           ; 3172
.j3175
    ld a, [wCh2VibPhase]        ; 3175
    cp $01                      ; 3178
    jp nz, .j3182               ; 317A
    ld a, $00                   ; 317D
    ld [wCh2VibUp], a           ; 317F
.j3182
    ld a, [wCh2VibPhase]        ; 3182
    cp $02                      ; 3185
    jp nz, .j318F               ; 3187
    ld a, $00                   ; 318A
    ld [wCh2VibUp], a           ; 318C
.j318F
    ld a, [wCh2VibPhase]        ; 318F
    cp $03                      ; 3192
    jp nz, MusTickCh3           ; 3194
    ld a, $01                   ; 3197
    ld [wCh2VibUp], a           ; 3199
    jp MusTickCh3               ; 319C
.j319F
    ld hl, wCh2VibDelay         ; 319F
    dec [hl]                    ; 31A2

; --- channel 3: wave notes. NR51 = $BB (ch3 off in both terminals) at every type-0 event;
; a real note sets NR51 back to $FF, so note $48 is a rest by panning.
MusTickCh3:: ; $31A3
    ld a, [wCh3On]              ; 31A3
    cp $01                      ; 31A6
    jp nz, MusTickCh4           ; 31A8
    ld a, [wCh3Timer]           ; 31AB
    cp $00                      ; 31AE
    jp nz, .j329C               ; 31B0
    ld a, [wCh3Pos+1]           ; 31B3
    ld d, a                     ; 31B6
    ld a, [wCh3Pos]             ; 31B7
    ld e, a                     ; 31BA
    ld hl, MusCh3               ; 31BB
    add hl, de                  ; 31BE
    ld d, h                     ; 31BF
    ld e, l                     ; 31C0
    ld a, [de]                  ; 31C1
    ld e, a                     ; 31C2
    ld [wCh3Type], a            ; 31C3
    ld a, [wCh3Pos+1]           ; 31C6
    ld d, a                     ; 31C9
    ld a, [wCh3Pos]             ; 31CA
    ld e, a                     ; 31CD
    ld a, [ConstOne+1]          ; 31CE
    ld b, a                     ; 31D1
    ld a, [ConstOne]            ; 31D2
    ld c, a                     ; 31D5
    ld a, e                     ; 31D6
    add a, c                    ; 31D7
    ld e, a                     ; 31D8
    ld a, d                     ; 31D9
    adc a, b                    ; 31DA
    ld d, a                     ; 31DB
    ld a, e                     ; 31DC
    ld [wCh3Pos], a             ; 31DD
    ld a, d                     ; 31E0
    ld [wCh3Pos+1], a           ; 31E1
    ld d, a                     ; 31E4
    ld a, [wCh3Pos]             ; 31E5
    ld e, a                     ; 31E8
    ld hl, MusCh3               ; 31E9
    add hl, de                  ; 31EC
    ld d, h                     ; 31ED
    ld e, l                     ; 31EE
    ld a, [de]                  ; 31EF
    ld e, a                     ; 31F0
    ld [wCh3Value], a           ; 31F1
    ld a, [wCh3Type]            ; 31F4
    cp $00                      ; 31F7
    jp nz, .j3240               ; 31F9
    ld a, $BB                   ; 31FC  NR51 = $BB: ch3 muted
    ldh [rNR51], a              ; 31FE
    ld a, [wCh3Value]           ; 3200
    cp $48                      ; 3203
    jp z, .j3240                ; 3205
    ld a, $00                   ; 3208  NR34 = 0, then NR33/NR34 from the table, trigger
    ldh [rNR34], a              ; 320A
    ld a, [wCh3Value]           ; 320C
    ld e, a                     ; 320F
    add a, $7F                  ; 3210
    ld e, a                     ; 3212
    ld a, $00                   ; 3213
    adc a, $3C                  ; 3215
    ld d, a                     ; 3217
    ld a, [de]                  ; 3218
    ld e, a                     ; 3219
    ldh [rNR33], a              ; 321A
    ld a, [wCh3Value]           ; 321C
    ld e, a                     ; 321F
    add a, $C8                  ; 3220
    ld e, a                     ; 3222
    ld a, $00                   ; 3223
    adc a, $3C                  ; 3225
    ld d, a                     ; 3227
    ld a, [de]                  ; 3228
    ld e, a                     ; 3229
    ld d, $00                   ; 322A
    ld a, [ConstTrigger+1]      ; 322C
    ld b, a                     ; 322F
    ld a, [ConstTrigger]        ; 3230
    ld c, a                     ; 3233
    or e                        ; 3234
    ld e, a                     ; 3235
    ld a, b                     ; 3236
    or d                        ; 3237
    ld d, a                     ; 3238
    ld a, e                     ; 3239
    ldh [rNR34], a              ; 323A
    ld a, $FF                   ; 323C  NR51 = $FF
    ldh [rNR51], a              ; 323E
.j3240
    ld a, [wCh3Type]            ; 3240
    cp $04                      ; 3243
    jp nz, .j324D               ; 3245
    ld a, $00                   ; 3248  type 4: channel 3 off
    ld [wCh3On], a              ; 324A
.j324D
    ld a, [wCh3Pos+1]           ; 324D
    ld d, a                     ; 3250
    ld a, [wCh3Pos]             ; 3251
    ld e, a                     ; 3254
    ld a, [ConstOne+1]          ; 3255
    ld b, a                     ; 3258
    ld a, [ConstOne]            ; 3259
    ld c, a                     ; 325C
    ld a, e                     ; 325D
    add a, c                    ; 325E
    ld e, a                     ; 325F
    ld a, d                     ; 3260
    adc a, b                    ; 3261
    ld d, a                     ; 3262
    ld a, e                     ; 3263
    ld [wCh3Pos], a             ; 3264
    ld a, d                     ; 3267
    ld [wCh3Pos+1], a           ; 3268
    ld d, a                     ; 326B
    ld a, [wCh3Pos]             ; 326C
    ld e, a                     ; 326F
    ld hl, MusCh3               ; 3270
    add hl, de                  ; 3273
    ld d, h                     ; 3274
    ld e, l                     ; 3275
    ld a, [de]                  ; 3276
    ld e, a                     ; 3277
    ld [wCh3Timer], a           ; 3278
    ld a, [wCh3Pos+1]           ; 327B
    ld d, a                     ; 327E
    ld a, [wCh3Pos]             ; 327F
    ld e, a                     ; 3282
    ld a, [ConstOne+1]          ; 3283
    ld b, a                     ; 3286
    ld a, [ConstOne]            ; 3287
    ld c, a                     ; 328A
    ld a, e                     ; 328B
    add a, c                    ; 328C
    ld e, a                     ; 328D
    ld a, d                     ; 328E
    adc a, b                    ; 328F
    ld d, a                     ; 3290
    ld a, e                     ; 3291
    ld [wCh3Pos], a             ; 3292
    ld a, d                     ; 3295
    ld [wCh3Pos+1], a           ; 3296
    jp MusTickCh4               ; 3299
.j329C
    ld hl, wCh3Timer            ; 329C
    dec [hl]                    ; 329F

; --- channel 4: drums. Only type 0 reads a value byte: a non-zero type is a 2-byte event
; (its second byte is the length). The data only has type 0 and the final type 4.
MusTickCh4:: ; $32A0
    ld a, [wCh4On]              ; 32A0
    cp $01                      ; 32A3
    jp nz, .j3383               ; 32A5
    ld a, [wCh4Timer]           ; 32A8
    cp $00                      ; 32AB
    jp nz, .j337F               ; 32AD
    ld a, [wCh4Pos+1]           ; 32B0
    ld d, a                     ; 32B3
    ld a, [wCh4Pos]             ; 32B4
    ld e, a                     ; 32B7
    ld hl, MusCh4               ; 32B8
    add hl, de                  ; 32BB
    ld d, h                     ; 32BC
    ld e, l                     ; 32BD
    ld a, [de]                  ; 32BE
    ld e, a                     ; 32BF
    ld [wCh4Type], a            ; 32C0
    cp $00                      ; 32C3
    jp nz, .j3323               ; 32C5
    ld a, [wCh4Pos+1]           ; 32C8
    ld d, a                     ; 32CB
    ld a, [wCh4Pos]             ; 32CC
    ld e, a                     ; 32CF
    ld a, [ConstOne+1]          ; 32D0
    ld b, a                     ; 32D3
    ld a, [ConstOne]            ; 32D4
    ld c, a                     ; 32D7
    ld a, e                     ; 32D8
    add a, c                    ; 32D9
    ld e, a                     ; 32DA
    ld a, d                     ; 32DB
    adc a, b                    ; 32DC
    ld d, a                     ; 32DD
    ld a, e                     ; 32DE
    ld [wCh4Pos], a             ; 32DF
    ld a, d                     ; 32E2
    ld [wCh4Pos+1], a           ; 32E3
    ld d, a                     ; 32E6
    ld a, [wCh4Pos]             ; 32E7
    ld e, a                     ; 32EA
    ld hl, MusCh4               ; 32EB
    add hl, de                  ; 32EE
    ld d, h                     ; 32EF
    ld e, l                     ; 32F0
    ld a, [de]                  ; 32F1
    ld e, a                     ; 32F2
    ld [wCh4Value], a           ; 32F3
    cp $03                      ; 32F6  drum 3: NR41 $3F, NR42 $71, NR43 $25, trigger
    jp nz, .j330B               ; 32F8
    ld a, $3F                   ; 32FB
    ldh [rNR41], a              ; 32FD
    ld a, $71                   ; 32FF
    ldh [rNR42], a              ; 3301
    ld a, $25                   ; 3303
    ldh [rNR43], a              ; 3305
    ld a, $80                   ; 3307
    ldh [rNR44], a              ; 3309
.j330B
    ld a, [wCh4Value]           ; 330B  drum 0: NR41 $3F, NR42 $81, NR43 $42, trigger (any other value: nothing)
    cp $00                      ; 330E
    jp nz, .j3323               ; 3310
    ld a, $3F                   ; 3313
    ldh [rNR41], a              ; 3315
    ld a, $81                   ; 3317
    ldh [rNR42], a              ; 3319
    ld a, $42                   ; 331B
    ldh [rNR43], a              ; 331D
    ld a, $80                   ; 331F
    ldh [rNR44], a              ; 3321
.j3323
    ld a, [wCh4Type]            ; 3323
    cp $04                      ; 3326
    jp nz, .j3330               ; 3328
    ld a, $00                   ; 332B  type 4: channel 4 off
    ld [wCh4On], a              ; 332D
.j3330
    ld a, [wCh4Pos+1]           ; 3330
    ld d, a                     ; 3333
    ld a, [wCh4Pos]             ; 3334
    ld e, a                     ; 3337
    ld a, [ConstOne+1]          ; 3338
    ld b, a                     ; 333B
    ld a, [ConstOne]            ; 333C
    ld c, a                     ; 333F
    ld a, e                     ; 3340
    add a, c                    ; 3341
    ld e, a                     ; 3342
    ld a, d                     ; 3343
    adc a, b                    ; 3344
    ld d, a                     ; 3345
    ld a, e                     ; 3346
    ld [wCh4Pos], a             ; 3347
    ld a, d                     ; 334A
    ld [wCh4Pos+1], a           ; 334B
    ld d, a                     ; 334E
    ld a, [wCh4Pos]             ; 334F
    ld e, a                     ; 3352
    ld hl, MusCh4               ; 3353
    add hl, de                  ; 3356
    ld d, h                     ; 3357
    ld e, l                     ; 3358
    ld a, [de]                  ; 3359
    ld e, a                     ; 335A
    ld [wCh4Timer], a           ; 335B
    ld a, [wCh4Pos+1]           ; 335E
    ld d, a                     ; 3361
    ld a, [wCh4Pos]             ; 3362
    ld e, a                     ; 3365
    ld a, [ConstOne+1]          ; 3366
    ld b, a                     ; 3369
    ld a, [ConstOne]            ; 336A
    ld c, a                     ; 336D
    ld a, e                     ; 336E
    add a, c                    ; 336F
    ld e, a                     ; 3370
    ld a, d                     ; 3371
    adc a, b                    ; 3372
    ld d, a                     ; 3373
    ld a, e                     ; 3374
    ld [wCh4Pos], a             ; 3375
    ld a, d                     ; 3378
    ld [wCh4Pos+1], a           ; 3379
    jp .j3383                   ; 337C
.j337F
    ld hl, wCh4Timer            ; 337F
    dec [hl]                    ; 3382
.j3383
    pop bc                      ; 3383
    add sp, 2                   ; 3384
    ret                         ; 3386

; PlayPcm: plays wPcmLen 16-byte blocks of 4-bit PCM from wPcmBank:wPcmPtr on channel 3,
; with interrupts off; the music and the game stop until it is done. Maps wCurBank back at the end.
PlayPcm:: ; $3387
    di                          ; 3387
    ld a, [wPcmBank]            ; 3388
    ld [$2000], a               ; 338B
    call PcmBlocks              ; 338E
    ld a, [wCurBank]            ; 3391
    ld [$2000], a               ; 3394
    ei                          ; 3397
    ret                         ; 3398

; PcmBlocks: for each block, DAC off, copy 16 bytes to wave RAM, DAC on, NR34 = $87 (trigger, period $700
; -> 8192 samples/s), then a busy loop. One pass is 16,428 cycles (255.3 blocks/s, 8,170 samples/s fed).
; NR33 is cleared first, NR32 is not touched. At the end NR30, NR33 and NR34 are 0: the music's ch3
; stays silent afterwards, because MusicTick never switches the DAC (NR30) back on.
PcmBlocks:: ; $3399
    push bc                     ; 3399
    ld hl, wPcmLen              ; 339A
    ld a, [hl+]                 ; 339D
    ld c, a                     ; 339E
    ld a, [hl+]                 ; 339F
    ld b, a                     ; 33A0
    ld hl, wPcmPtr              ; 33A1
    ld a, [hl+]                 ; 33A4
    ld e, a                     ; 33A5
    ld a, [hl+]                 ; 33A6
    ld d, a                     ; 33A7
    ld h, d                     ; 33A8
    ld l, e                     ; 33A9
    xor a                       ; 33AA
    ldh [rNR30], a              ; 33AB
    xor a                       ; 33AD
    ldh [rNR33], a              ; 33AE
.j33B0
    ld de, rWAVE                ; 33B0
    push bc                     ; 33B3
    ld b, $10                   ; 33B4
    ld a, $00                   ; 33B6
    ldh [rNR30], a              ; 33B8
.j33BA
    ld a, [hl+]                 ; 33BA
    ld [de], a                  ; 33BB
    inc de                      ; 33BC
    dec b                       ; 33BD
    jr nz, .j33BA               ; 33BE
    ld a, $80                   ; 33C0
    ldh [rNR30], a              ; 33C2
    ld a, $87                   ; 33C4
    ldh [rNR34], a              ; 33C6
    ld bc, $022E                ; 33C8
.j33CB
    dec bc                      ; 33CB
    ld a, b                     ; 33CC
    or c                        ; 33CD
    jr nz, .j33CB               ; 33CE
    ld a, $00                   ; 33D0  3 x "ld a,0": padding in the loop
    ld a, $00                   ; 33D2
    ld a, $00                   ; 33D4
    pop bc                      ; 33D6
    dec bc                      ; 33D7
    ld a, b                     ; 33D8
    or c                        ; 33D9
    jr nz, .j33B0               ; 33DA
    xor a                       ; 33DC
    ldh [rNR30], a              ; 33DD
    ldh [rNR33], a              ; 33DF
    ldh [rNR34], a              ; 33E1
    pop bc                      ; 33E3
    ret                         ; 33E4

SECTION "Sound tables", ROM0[$3C7F]

; Pulse period table (2048 - 131072/f): 72 notes C2-B7, then $48 = $7FF (rest).
; Identical in Babe and Friends. Low bytes, then high bytes.
FreqLo:: ; $3C7F
    db $2C, $9C, $06, $6B, $C9, $23, $77, $C6, $12, $56, $9B, $DA
    db $16, $4E, $83, $B5, $E5, $11, $3B, $63, $89, $AC, $CE, $ED
    db $0A, $27, $42, $5B, $72, $89, $9E, $B2, $C4, $D6, $E7, $F7
    db $06, $14, $21, $2D, $39, $44, $4F, $59, $62, $6B, $73, $7B
    db $83, $8A, $90, $97, $9D, $A2, $A7, $AC, $B1, $B6, $BA, $BE
    db $C1, $C4, $C8, $CB, $CE, $D1, $D4, $D6, $D9, $DB, $DD, $DF
    db $FF
FreqHi:: ; $3CC8
    db $00, $00, $01, $01, $01, $02, $02, $02, $03, $03, $03, $03
    db $04, $04, $04, $04, $04, $05, $05, $05, $05, $05, $05, $05
    db $06, $06, $06, $06, $06, $06, $06, $06, $06, $06, $06, $06
    db $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07
    db $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07
    db $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07
    db $07

; 32 wave samples (one nibble per byte), packed into wave RAM by MusicStart
WaveShape:: ; $3D11
    db $00, $02, $04, $06, $08, $0A, $0C, $0E, $0F, $0C, $0A, $08, $06, $04, $02, $00
    db $00, $02, $04, $06, $08, $0A, $0C, $0E, $0F, $0C, $0A, $08, $06, $04, $02, $00

SECTION "PCM sfx jump table", ROM0[$3D61]
PcmSfxJumpTable:: ; $3D61
    dw PlayPcmSfx_0, PlayPcmSfx_1, PlayPcmSfx_2, PlayPcmSfx_3, PlayPcmSfx_4, PlayPcmSfx_5
    dw PlayPcmSfx_6, PlayPcmSfx_7, PlayPcmSfx_8, PlayPcmSfx_9, PlayPcmSfx_10, PlayPcmSfx_11

SECTION "PCM sfx lengths", ROM0[$3E46]
; const UINT16 lengths in 16-byte blocks (shared const area of the C program)
PcmLen_30:: dw $0096  ; $3E46  sfx 3
PcmLen_2E:: dw $009F  ; $3E48  sfx 9
PcmLen_38:: dw $011C  ; $3E4A  sfx 1
PcmLen_34:: dw $0104  ; $3E4C  sfx 5
PcmLen_26:: dw $00BC  ; $3E4E  sfx 6
PcmLen_24:: dw $00B6  ; $3E50  sfx 11
PcmLen_28:: dw $00D1  ; $3E52  sfx 4, 10
PcmLen_20:: dw $00AD  ; $3E54  sfx 2
PcmLen_1E:: dw $00B1  ; $3E56  sfx 8
PcmLen_1C:: dw $00BD  ; $3E58  sfx 7
PcmLen_11:: dw $00CB  ; $3E5A  sfx 0

SECTION "Sound constants", ROM0[$3E64]
; const UINT16 values the compiled code reads instead of immediates
ConstPeriodMax:: dw $07FF  ; $3E64  highest period
ConstTrigger:: dw $0080  ; $3E66  NRx4 trigger bit
ConstOne:: dw $0001  ; $3E68  1 (also used by game code)
ConstZero:: dw $0000  ; $3E6A  0 (also used by game code)
ConstWaveRam:: dw $FF30  ; $3E6C  wave RAM address

SECTION "Music", ROMX[$4000], BANK[$13]

; The only tune. Four streams back to back (ch4 first), each referenced by a fixed address in MusicTick.
; Each stream's first byte is the length byte of the previous stream's snd_end.

; channel 4 (drums)
MusCh4:: ; $4000
    snd_delay 2                   ; 4000
    snd_drum DRUM_LOW, 5          ; 4001
    snd_rest 31                   ; 4004
    snd_drum DRUM_LOW, 6          ; 4007
    snd_rest 5                    ; 400A
    snd_drum DRUM_LOW, 6          ; 400D
    snd_rest 82                   ; 4010
    snd_drum DRUM_LOW, 6          ; 4013
    snd_rest 5                    ; 4016
    snd_drum DRUM_LOW, 5          ; 4019
    snd_rest 19                   ; 401C
    snd_drum DRUM_LOW, 5          ; 401F
    snd_rest 18                   ; 4022
    snd_drum DRUM_LOW, 6          ; 4025
    snd_rest 31                   ; 4028
    snd_drum DRUM_LOW, 5          ; 402B
    snd_rest 6                    ; 402E
    snd_drum DRUM_LOW, 5          ; 4031
    snd_rest 44                   ; 4034
    snd_drum DRUM_LOW, 6          ; 4037
    snd_rest 31                   ; 403A
    snd_drum DRUM_LOW, 5          ; 403D
    snd_rest 31                   ; 4040
    snd_drum DRUM_LOW, 6          ; 4043
    snd_rest 18                   ; 4046
    snd_drum DRUM_LOW, 6          ; 4049
    snd_rest 31                   ; 404C
    snd_drum DRUM_LOW, 5          ; 404F
    snd_rest 57                   ; 4052
    snd_drum DRUM_LOW, 5          ; 4055
    snd_rest 32                   ; 4058
    snd_drum DRUM_LOW, 5          ; 405B
    snd_rest 57                   ; 405E
    snd_drum DRUM_LOW, 5          ; 4061
    snd_rest 19                   ; 4064
    snd_drum DRUM_HIGH, 5         ; 4067
    snd_rest 5                    ; 406A
    snd_drum DRUM_LOW, 6          ; 406D
    snd_rest 31                   ; 4070
    snd_drum DRUM_HIGH, 5         ; 4073
    snd_rest 6                    ; 4076
    snd_drum DRUM_LOW, 5          ; 4079
    snd_rest 6                    ; 407C
    snd_drum DRUM_LOW, 5          ; 407F
    snd_rest 18                   ; 4082
    snd_drum DRUM_HIGH, 6         ; 4085
    snd_rest 31                   ; 4088
    snd_drum DRUM_LOW, 5          ; 408B
    snd_rest 6                    ; 408E
    snd_drum DRUM_HIGH, 5         ; 4091
    snd_rest 6                    ; 4094
    snd_drum DRUM_LOW, 5          ; 4097
    snd_rest 6                    ; 409A
    snd_drum DRUM_LOW, 5          ; 409D
    snd_rest 18                   ; 40A0
    snd_drum DRUM_HIGH, 6         ; 40A3
    snd_rest 31                   ; 40A6
    snd_drum DRUM_LOW, 5          ; 40A9
    snd_rest 6                    ; 40AC
    snd_drum DRUM_HIGH, 5         ; 40AF
    snd_rest 6                    ; 40B2
    snd_drum DRUM_LOW, 5          ; 40B5
    snd_rest 5                    ; 40B8
    snd_drum DRUM_LOW, 6          ; 40BB
    snd_rest 18                   ; 40BE
    snd_drum DRUM_HIGH, 6         ; 40C1
    snd_rest 31                   ; 40C4
    snd_drum DRUM_LOW, 5          ; 40C7
    snd_rest 6                    ; 40CA
    snd_drum DRUM_HIGH, 5         ; 40CD
    snd_rest 5                    ; 40D0
    snd_drum DRUM_LOW, 6          ; 40D3
    snd_rest 5                    ; 40D6
    snd_drum DRUM_LOW, 6          ; 40D9
    snd_rest 18                   ; 40DC
    snd_drum DRUM_HIGH, 5         ; 40DF
    snd_rest 6                    ; 40E2
    snd_drum DRUM_LOW, 5          ; 40E5
    snd_rest 31                   ; 40E8
    snd_drum DRUM_HIGH, 6         ; 40EB
    snd_rest 5                    ; 40EE
    snd_drum DRUM_LOW, 6          ; 40F1
    snd_rest 5                    ; 40F4
    snd_drum DRUM_LOW, 6          ; 40F7
    snd_rest 18                   ; 40FA
    snd_drum DRUM_HIGH, 5         ; 40FD
    snd_rest 6                    ; 4100
    snd_drum DRUM_LOW, 5          ; 4103
    snd_rest 31                   ; 4106
    snd_drum DRUM_HIGH, 6         ; 4109
    snd_rest 5                    ; 410C
    snd_drum DRUM_LOW, 6          ; 410F
    snd_rest 5                    ; 4112
    snd_drum DRUM_LOW, 5          ; 4115
    snd_rest 19                   ; 4118
    snd_drum DRUM_HIGH, 5         ; 411B
    snd_rest 6                    ; 411E
    snd_drum DRUM_LOW, 5          ; 4121
    snd_rest 31                   ; 4124
    snd_drum DRUM_HIGH, 6         ; 4127
    snd_rest 5                    ; 412A
    snd_drum DRUM_LOW, 5          ; 412D
    snd_rest 6                    ; 4130
    snd_drum DRUM_LOW, 5          ; 4133
    snd_rest 19                   ; 4136
    snd_drum DRUM_HIGH, 5         ; 4139
    snd_rest 5                    ; 413C
    snd_drum DRUM_LOW, 6          ; 413F
    snd_rest 31                   ; 4142
    snd_drum DRUM_HIGH, 5         ; 4145
    snd_rest 19                   ; 4148
    snd_drum DRUM_LOW, 5          ; 414B
    snd_rest 18                   ; 414E
    snd_drum DRUM_HIGH, 6         ; 4151
    snd_rest 5                    ; 4154
    snd_drum DRUM_LOW, 6          ; 4157
    snd_rest 31                   ; 415A
    snd_drum DRUM_HIGH, 5         ; 415D
    snd_rest 6                    ; 4160
    snd_drum DRUM_LOW, 5          ; 4163
    snd_rest 6                    ; 4166
    snd_drum DRUM_LOW, 5          ; 4169
    snd_rest 18                   ; 416C
    snd_drum DRUM_HIGH, 6         ; 416F
    snd_rest 5                    ; 4172
    snd_drum DRUM_HIGH, 6         ; 4175
    snd_drum DRUM_HIGH, 5         ; 4178
    snd_drum DRUM_LOW, 5          ; 417B
    snd_rest 6                    ; 417E
    snd_drum DRUM_HIGH, 5         ; 4181
    snd_rest 6                    ; 4184
    snd_drum DRUM_LOW, 5          ; 4187
    snd_rest 6                    ; 418A
    snd_drum DRUM_HIGH, 5         ; 418D
    snd_rest 5                    ; 4190
    snd_end $00                   ; 4193

; channel 1
MusCh1:: ; $4195
    snd_delay 0                   ; 4195
    snd_duty $80, 0               ; 4196
    snd_env $87, 206              ; 4199
    snd_note F_3, 187             ; 419C
    snd_rest 17                   ; 419F
    snd_note D_3, 27              ; 41A2
    snd_rest 9                    ; 41A5
    snd_note E_3, 48              ; 41A8
    snd_rest 15                   ; 41AB
    snd_note F_3, 32              ; 41AE
    snd_rest 4                    ; 41B1
    snd_note G_3, 55              ; 41B4
    snd_rest 5                    ; 41B7
    snd_duty $00, 0               ; 41BA
    snd_env $82, 1                ; 41BD
    snd_note C_3, 9               ; 41C0
    snd_rest 1                    ; 41C3
    snd_note C_4, 12              ; 41C6
    snd_note G_4, 12              ; 41C9
    snd_note C_3, 11              ; 41CC
    snd_rest 0                    ; 41CF
    snd_note C_4, 8               ; 41D2
    snd_rest 3                    ; 41D5
    snd_note E_4, 11              ; 41D8
    snd_rest 0                    ; 41DB
    snd_note C_3, 11              ; 41DE
    snd_rest 0                    ; 41E1
    snd_note C_4, 8               ; 41E4
    snd_rest 2                    ; 41E7
    snd_note D_4, 12              ; 41EA
    snd_note C_3, 12              ; 41ED
    snd_note C_4, 11              ; 41F0
    snd_rest 0                    ; 41F3
    snd_note E_4, 12              ; 41F6
    snd_note C_3, 12              ; 41F9
    snd_note C_4, 9               ; 41FC
    snd_rest 2                    ; 41FF
    snd_note G_4, 9               ; 4202
    snd_rest 1                    ; 4205
    snd_note C_4, 12              ; 4208
    snd_note C_3, 12              ; 420B
    snd_note C_4, 9               ; 420E
    snd_rest 2                    ; 4211
    snd_note G_4, 12              ; 4214
    snd_note C_3, 12              ; 4217
    snd_note C_4, 9               ; 421A
    snd_rest 2                    ; 421D
    snd_note F_4, 11              ; 4220
    snd_note C_3, 12              ; 4223
    snd_note C_4, 9               ; 4226
    snd_rest 2                    ; 4229
    snd_note E_4, 12              ; 422C
    snd_note C_3, 12              ; 422F
    snd_note C_4, 7               ; 4232
    snd_rest 4                    ; 4235
    snd_note D_4, 11              ; 4238
    snd_rest 0                    ; 423B
    snd_note C_3, 11              ; 423E
    snd_note C_4, 12              ; 4241
    snd_note E_4, 11              ; 4244
    snd_rest 0                    ; 4247
    snd_note C_4, 12              ; 424A
    snd_note F_3, 12              ; 424D
    snd_note F_4, 12              ; 4250
    snd_note C_5, 12              ; 4253
    snd_note F_3, 11              ; 4256
    snd_note F_4, 12              ; 4259
    snd_note A_4, 12              ; 425C
    snd_note F_3, 12              ; 425F
    snd_note F_4, 10              ; 4262
    snd_rest 1                    ; 4265
    snd_note G_4, 12              ; 4268
    snd_note F_3, 12              ; 426B
    snd_note F_4, 8               ; 426E
    snd_rest 2                    ; 4271
    snd_note A_4, 12              ; 4274
    snd_note F_3, 12              ; 4277
    snd_note F_4, 9               ; 427A
    snd_rest 2                    ; 427D
    snd_note G_4, 10              ; 4280
    snd_rest 1                    ; 4283
    snd_note F_4, 12              ; 4286
    snd_note D_3, 12              ; 4289
    snd_note D_4, 8               ; 428C
    snd_rest 2                    ; 428F
    snd_note F_4, 12              ; 4292
    snd_note E_3, 12              ; 4295
    snd_note E_4, 9               ; 4298
    snd_rest 2                    ; 429B
    snd_note G_4, 12              ; 429E
    snd_note E_3, 12              ; 42A1
    snd_note E_4, 12              ; 42A4
    snd_note F_3, 11              ; 42A7
    snd_note F_4, 12              ; 42AA
    snd_note A_4, 12              ; 42AD
    snd_note G_3, 12              ; 42B0
    snd_note G_4, 12              ; 42B3
    snd_note A_4, 12              ; 42B6
    snd_note G_3, 12              ; 42B9
    snd_note G_4, 11              ; 42BC
    snd_note C_4, 12              ; 42BF
    snd_note C_5, 12              ; 42C2
    snd_note G_5, 12              ; 42C5
    snd_rest 12                   ; 42C8
    snd_note C_4, 12              ; 42CB
    snd_note E_5, 12              ; 42CE
    snd_note C_4, 11              ; 42D1
    snd_note C_5, 12              ; 42D4
    snd_note D_5, 12              ; 42D7
    snd_note C_4, 12              ; 42DA
    snd_note C_5, 12              ; 42DD
    snd_note G_5, 12              ; 42E0
    snd_note C_4, 12              ; 42E3
    snd_note C_5, 10              ; 42E6
    snd_rest 0                    ; 42E9
    snd_note E_5, 12              ; 42EC
    snd_note C_5, 11              ; 42EF
    snd_rest 0                    ; 42F2
    snd_end $00                   ; 42F5

; channel 2 (played one octave below the note names)
MusCh2:: ; $42F7
    snd_delay 0                   ; 42F7
    snd_duty $80, 0               ; 42F8
    snd_env $87, 0                ; 42FB
    snd_note C_4, 34              ; 42FE
    snd_rest 3                    ; 4301
    snd_note C_4, 8               ; 4304
    snd_rest 3                    ; 4307
    snd_note G_4, 127             ; 430A
    snd_rest 12                   ; 430D
    snd_note C_4, 9               ; 4310
    snd_rest 2                    ; 4313
    snd_note A_4, 31              ; 4316
    snd_rest 5                    ; 4319
    snd_note G_4, 9               ; 431C
    snd_rest 2                    ; 431F
    snd_note F_4, 144             ; 4322
    snd_rest 9                    ; 4325
    snd_note F_4, 31              ; 4328
    snd_rest 5                    ; 432B
    snd_note G_4, 51              ; 432E
    snd_rest 11                   ; 4331
    snd_note A_4, 31              ; 4334
    snd_rest 6                    ; 4337
    snd_note B_4, 50              ; 433A
    snd_rest 12                   ; 433D
    snd_note C_5, 110             ; 4340
    snd_rest 94                   ; 4343
    snd_note C_5, 31              ; 4346
    snd_rest 6                    ; 4349
    snd_note C_5, 8               ; 434C
    snd_rest 2                    ; 434F
    snd_note G_5, 134             ; 4352
    snd_rest 6                    ; 4355
    snd_note C_5, 10              ; 4358
    snd_rest 1                    ; 435B
    snd_note A_5, 35              ; 435E
    snd_rest 1                    ; 4361
    snd_note G_5, 9               ; 4364
    snd_rest 2                    ; 4367
    snd_note F_5, 146             ; 436A
    snd_rest 6                    ; 436D
    snd_note F_5, 32              ; 4370
    snd_rest 5                    ; 4373
    snd_note G_5, 54              ; 4376
    snd_rest 8                    ; 4379
    snd_note A_5, 31              ; 437C
    snd_rest 6                    ; 437F
    snd_note B_5, 54              ; 4382
    snd_rest 8                    ; 4385
    snd_note C_6, 103             ; 4388
    snd_rest 11                   ; 438B
    snd_note A_6, 6               ; 438E
    snd_rest 5                    ; 4391
    snd_note G_6, 4               ; 4394
    snd_rest 7                    ; 4397
    snd_note E_6, 4               ; 439A
    snd_rest 6                    ; 439D
    snd_note D_6, 6               ; 43A0
    snd_rest 5                    ; 43A3
    snd_note C_6, 4               ; 43A6
    snd_rest 7                    ; 43A9
    snd_note A_5, 6               ; 43AC
    snd_rest 5                    ; 43AF
    snd_note G_5, 6               ; 43B2
    snd_rest 5                    ; 43B5
    snd_end $00                   ; 43B8

; channel 3 (wave: sounds one octave below the note names)
MusCh3:: ; $43BA
    snd_delay 2                   ; 43BA
    snd_note C_3, 22              ; 43BB
    snd_rest 14                   ; 43BE
    snd_note C_3, 6               ; 43C1
    snd_rest 5                    ; 43C4
    snd_note C_3, 13              ; 43C7
    snd_rest 127                  ; 43CA
    snd_note A_2, 8               ; 43CD
    snd_rest 3                    ; 43D0
    snd_note F_2, 24              ; 43D3
    snd_rest 12                   ; 43D6
    snd_note F_2, 6               ; 43D9
    snd_rest 5                    ; 43DC
    snd_note F_2, 11              ; 43DF
    snd_rest 38                   ; 43E2
    snd_note F_2, 17              ; 43E5
    snd_rest 20                   ; 43E8
    snd_note F_2, 6               ; 43EB
    snd_rest 43                   ; 43EE
    snd_note F_2, 7               ; 43F1
    snd_rest 4                    ; 43F4
    snd_note D_2, 28              ; 43F7
    snd_rest 9                    ; 43FA
    snd_note E_2, 52              ; 43FD
    snd_rest 10                   ; 4400
    snd_note F_2, 31              ; 4403
    snd_rest 6                    ; 4406
    snd_note G_2, 56              ; 4409
    snd_rest 6                    ; 440C
    snd_note C_3, 18              ; 440F
    snd_rest 19                   ; 4412
    snd_note C_3, 7               ; 4415
    snd_rest 42                   ; 4418
    snd_note C_3, 5               ; 441B
    snd_rest 6                    ; 441E
    snd_note C_3, 25              ; 4421
    snd_rest 11                   ; 4424
    snd_note C_3, 8               ; 4427
    snd_rest 42                   ; 442A
    snd_note C_3, 4               ; 442D
    snd_rest 7                    ; 4430
    snd_note C_3, 30              ; 4433
    snd_rest 6                    ; 4436
    snd_note C_3, 10              ; 4439
    snd_rest 40                   ; 443C
    snd_note C_3, 6               ; 443F
    snd_rest 5                    ; 4442
    snd_note C_3, 28              ; 4445
    snd_rest 8                    ; 4448
    snd_note C_3, 7               ; 444B
    snd_rest 43                   ; 444E
    snd_note C_3, 6               ; 4451
    snd_rest 4                    ; 4454
    snd_note F_2, 25              ; 4457
    snd_rest 12                   ; 445A
    snd_note F_2, 6               ; 445D
    snd_rest 43                   ; 4460
    snd_note F_2, 5               ; 4463
    snd_rest 6                    ; 4466
    snd_note F_2, 26              ; 4469
    snd_rest 11                   ; 446C
    snd_note F_2, 9               ; 446F
    snd_rest 40                   ; 4472
    snd_note F_2, 8               ; 4475
    snd_rest 3                    ; 4478
    snd_note D_2, 29              ; 447B
    snd_rest 8                    ; 447E
    snd_note E_2, 50              ; 4481
    snd_rest 12                   ; 4484
    snd_note F_2, 29              ; 4487
    snd_rest 8                    ; 448A
    snd_note G_2, 61              ; 448D
    snd_rest 1                    ; 4490
    snd_note C_3, 18              ; 4493
    snd_rest 18                   ; 4496
    snd_note C_3, 7               ; 4499
    snd_rest 4                    ; 449C
    snd_note C_3, 13              ; 449F
    snd_rest 24                   ; 44A2
    snd_note C_3, 8               ; 44A5
    snd_rest 16                   ; 44A8
    snd_note A_2, 7               ; 44AB
    snd_rest 16                   ; 44AE
    snd_note G_2, 10              ; 44B1
    snd_rest 14                   ; 44B4
    snd_note E_2, 12              ; 44B7
    snd_rest 25                   ; 44BA
    snd_end $00                   ; 44BD
    db $00                        ; 44BF  length byte of the last snd_end

SECTION "PCM lengths bank 08", ROMX[$7F25], BANK[$08]
; const UINT16 sample lengths used by the game code in this bank
PcmLen_2A:: dw $0048  ; $7F25

SECTION "PCM lengths bank 15", ROMX[$7EA6], BANK[$15]
; const UINT16 sample lengths used by the game code in this bank
PcmLen_1D:: dw $0069  ; $7EA6
PcmLen_1F:: dw $00A0  ; $7EA8

SECTION "PCM lengths bank 3F", ROMX[$7CA2], BANK[$3F]
; const UINT16 sample lengths used by the game code in this bank
PcmLen_2B:: dw $0084  ; $7CA2
PcmLen_2D:: dw $00A3  ; $7CA4
PcmLen_27:: dw $0092  ; $7CA6
PcmLen_25:: dw $00BA  ; $7CA8
PcmLen_2F:: dw $0096  ; $7CAA
PcmLen_29:: dw $0087  ; $7CAC
PcmLen_14:: dw $00FA  ; $7CAE

SECTION "PcmSfx00", ROMX[$70C3], BANK[$11]
; 203 blocks = 3248 bytes = 6496 samples (0.793 s at 8192 Hz), started by PlayPcmSfx(0)
PcmSfx00:: ; $70C3
    INCBIN "pcm/ast_sfx00_b11.bin"

SECTION "PcmSfx01", ROMX[$4000], BANK[$38]
; 284 blocks = 4544 bytes = 9088 samples (1.109 s at 8192 Hz), started by PlayPcmSfx(1)
PcmSfx01:: ; $4000
    INCBIN "pcm/ast_sfx01_b38.bin"

SECTION "PcmSfx02", ROMX[$70C3], BANK[$20]
; 173 blocks = 2768 bytes = 5536 samples (0.676 s at 8192 Hz), started by PlayPcmSfx(2)
PcmSfx02:: ; $70C3
    INCBIN "pcm/ast_sfx02_b20.bin"

SECTION "PcmSfx03", ROMX[$70C3], BANK[$30]
; 150 blocks = 2400 bytes = 4800 samples (0.586 s at 8192 Hz), started by PlayPcmSfx(3)
PcmSfx03:: ; $70C3
    INCBIN "pcm/ast_sfx03_b30.bin"

SECTION "PcmSfx04", ROMX[$70C3], BANK[$28]
; 209 blocks = 3344 bytes = 6688 samples (0.816 s at 8192 Hz), started by PlayPcmSfx(4)
PcmSfx04:: ; $70C3
    INCBIN "pcm/ast_sfx04_b28.bin"

SECTION "PcmSfx05", ROMX[$4000], BANK[$34]
; 260 blocks = 4160 bytes = 8320 samples (1.016 s at 8192 Hz), started by PlayPcmSfx(5)
PcmSfx05:: ; $4000
    INCBIN "pcm/ast_sfx05_b34.bin"

SECTION "PcmSfx06", ROMX[$70C3], BANK[$26]
; 188 blocks = 3008 bytes = 6016 samples (0.734 s at 8192 Hz), started by PlayPcmSfx(6)
PcmSfx06:: ; $70C3
    INCBIN "pcm/ast_sfx06_b26.bin"

SECTION "PcmSfx07", ROMX[$70C3], BANK[$1C]
; 189 blocks = 3024 bytes = 6048 samples (0.738 s at 8192 Hz), started by PlayPcmSfx(7)
PcmSfx07:: ; $70C3
    INCBIN "pcm/ast_sfx07_b1C.bin"

SECTION "PcmSfx08", ROMX[$70C3], BANK[$1E]
; 177 blocks = 2832 bytes = 5664 samples (0.691 s at 8192 Hz), started by PlayPcmSfx(8)
PcmSfx08:: ; $70C3
    INCBIN "pcm/ast_sfx08_b1E.bin"

SECTION "PcmSfx09", ROMX[$70C3], BANK[$2E]
; 159 blocks = 2544 bytes = 5088 samples (0.621 s at 8192 Hz), started by PlayPcmSfx(9)
PcmSfx09:: ; $70C3
    INCBIN "pcm/ast_sfx09_b2E.bin"

SECTION "PcmSfx10", ROMX[$70C3], BANK[$22]
; 209 blocks = 3344 bytes = 6688 samples (0.816 s at 8192 Hz), started by PlayPcmSfx(10)
PcmSfx10:: ; $70C3
    INCBIN "pcm/ast_sfx10_b22.bin"

SECTION "PcmSfx11", ROMX[$70C3], BANK[$24]
; 182 blocks = 2912 bytes = 5824 samples (0.711 s at 8192 Hz), started by PlayPcmSfx(11)
PcmSfx11:: ; $70C3
    INCBIN "pcm/ast_sfx11_b24.bin"

SECTION "PcmBank2A", ROMX[$4000], BANK[$2A]
; 72 blocks = 1152 bytes = 2304 samples (0.281 s at 8192 Hz), started by $08:4A6E (and again at $08:4C01)
PcmBank2A:: ; $4000
    INCBIN "pcm/ast_b2A.bin"

SECTION "PcmBank1F", ROMX[$4000], BANK[$1F]
; 160 blocks = 2560 bytes = 5120 samples (0.625 s at 8192 Hz), started by $15:7A2B
PcmBank1F:: ; $4000
    INCBIN "pcm/ast_b1F.bin"

SECTION "PcmBank1D", ROMX[$4000], BANK[$1D]
; 105 blocks = 1680 bytes = 3360 samples (0.410 s at 8192 Hz), started by $15:7B18
PcmBank1D:: ; $4000
    INCBIN "pcm/ast_b1D.bin"

SECTION "PcmBank14", ROMX[$4000], BANK[$14]
; 250 blocks = 4000 bytes = 8000 samples (0.977 s at 8192 Hz), started by $3F:46AE
PcmBank14:: ; $4000
    INCBIN "pcm/ast_b14.bin"

SECTION "PcmBank29", ROMX[$4000], BANK[$29]
; 135 blocks = 2160 bytes = 4320 samples (0.527 s at 8192 Hz), started by $3F:4728
PcmBank29:: ; $4000
    INCBIN "pcm/ast_b29.bin"

SECTION "PcmBank2F", ROMX[$4000], BANK[$2F]
; 150 blocks = 2400 bytes = 4800 samples (0.586 s at 8192 Hz), started by $3F:48C0 / $3F:499A
PcmBank2F:: ; $4000
    INCBIN "pcm/ast_b2F.bin"

SECTION "PcmBank25", ROMX[$4000], BANK[$25]
; 186 blocks = 2976 bytes = 5952 samples (0.727 s at 8192 Hz), started by $3F:48C0 / $3F:499A
PcmBank25:: ; $4000
    INCBIN "pcm/ast_b25.bin"

SECTION "PcmBank27", ROMX[$4000], BANK[$27]
; 146 blocks = 2336 bytes = 4672 samples (0.570 s at 8192 Hz), started by $3F:48C0 / $3F:499A
PcmBank27:: ; $4000
    INCBIN "pcm/ast_b27.bin"

SECTION "PcmBank2D", ROMX[$4000], BANK[$2D]
; 163 blocks = 2608 bytes = 5216 samples (0.637 s at 8192 Hz), started by $3F:48C0 / $3F:499A
PcmBank2D:: ; $4000
    INCBIN "pcm/ast_b2D.bin"

SECTION "PcmBank2B", ROMX[$4000], BANK[$2B]
; 132 blocks = 2112 bytes = 4224 samples (0.516 s at 8192 Hz), started by $3F:499A
PcmBank2B:: ; $4000
    INCBIN "pcm/ast_b2B.bin"
