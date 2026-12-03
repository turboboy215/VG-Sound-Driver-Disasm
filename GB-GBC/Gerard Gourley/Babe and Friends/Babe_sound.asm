; Babe and Friends (E) (M5) [C][!].gbc - sound driver by Gerard Gourley (assembly version)
; Byte-exact disassembly. RGBDS 0.9.1:
;   rgbasm -o Babe_sound.o Babe_sound.asm && rgblink -o Babe_sound.gbc Babe_sound.o
; then compare the ranges listed in the documentation (tools/verify.py does this).
; ROM0: timer vector and PCM/music stubs (banks 1-8 hold identical copies of ROM0 $3E00-$3FFF at $7E00-$7FFF).
; Bank $3E: music driver and songs. Bank $1D: PCM tick and the 4 samples.

INCLUDE "gourley_sound.inc"
INCLUDE "babe_ram.inc"

DEF SetBank       EQU $3FF2  ; a -> wCurBank and $2100
DEF SetBankBoth   EQU $3FE6  ; a -> wCurBank, wBankShadow and $2100
DEF VBlankHandler EQU $29DB

; drum numbers (channel 4 stream, never played)
DEF DRUM_HIGH EQU 6  ; NR42 $71, NR43 $25
DEF DRUM_LOW  EQU 8  ; NR43 $42 (NR42 not written: bug)

SECTION "Timer vector", ROM0[$0050]

; Timer interrupt vector
TimerVector:: ; $0050
    jp PcmTimerIsr              ; 0050

SECTION "Sound stubs", ROM0[$3ECF]

; PcmHwInit: sound on, master $77, NR51 $FF, ch3 DAC off, NR31 $80, NR32 $20 (full level), NR33 0;
; wPcmOn = 0, timer interrupt enabled in IE, TMA = $F0, TAC = $06 (PcmStart then sets TAC = $04).
PcmHwInit:: ; $3ECF
    push af                     ; 3ECF
    ld a, $85                   ; 3ED0
    ldh [rNR52], a              ; 3ED2
    xor a                       ; 3ED4
    ldh [rNR30], a              ; 3ED5
    ldh [rNR51], a              ; 3ED7
    ld a, $77                   ; 3ED9
    ldh [rNR50], a              ; 3EDB
    ld a, $FF                   ; 3EDD
    ldh [rNR51], a              ; 3EDF
    ld a, $80                   ; 3EE1
    ldh [rNR31], a              ; 3EE3
    ld a, $20                   ; 3EE5
    ldh [rNR32], a              ; 3EE7
    xor a                       ; 3EE9
    ldh [rNR33], a              ; 3EEA
    xor a                       ; 3EEC
    ld [wPcmOn], a              ; 3EED
    ldh a, [rIE]                ; 3EF0
    set 2, a                    ; 3EF2
    ldh [rIE], a                ; 3EF4
    ld a, $F0                   ; 3EF6
    ldh [rTMA], a               ; 3EF8
    ld a, $06                   ; 3EFA
    ldh [rTAC], a               ; 3EFC
    pop af                      ; 3EFE
    ret                         ; 3EFF

; Pointer to PcmTable. Nothing reads it.
PcmTablePtr:: ; $3F00
    dw PcmTable

; PcmTable: 4 samples (address, length in bytes), all in bank $1D.
; PcmTick plays 16 bytes per tick until the length goes below 0, i.e. length / 16 + 1 blocks:
; every sample plays 0-16 bytes past its length (into the next sample, or the tail at $761C).
PcmTable:: ; $3F02
    dw PcmSample0, $05B0  ; sample 0: 1456 bytes
    dw PcmSample1, $0BB8  ; sample 1: 3000 bytes
    dw PcmSample2, $0498  ; sample 2: 1176 bytes
    dw PcmSample3, $0B94  ; sample 3: 2964 bytes

; PcmStart(a = sample 0-3): copies the table entry to wPcmPtr/wPcmLen, PcmHwInit, wPcmOn = 1,
; TAC = $04 (4096 Hz, 8192 Hz in double speed): with TMA $F0 the timer interrupt runs at 256 Hz
; (512 Hz in double speed). Called from $19F4 (sample 0), $1B5A (2), $30C2 (3), $01:4484 and $01:4598 (1).
PcmStart:: ; $3F12
    ld de, PcmTable             ; 3F12
    add a, a                    ; 3F15
    add a, a                    ; 3F16
    ld l, a                     ; 3F17
    ld h, $00                   ; 3F18
    add hl, de                  ; 3F1A
    ld a, [hl+]                 ; 3F1B
    ld [wPcmPtr], a             ; 3F1C
    ld a, [hl+]                 ; 3F1F
    ld [wPcmPtr+1], a           ; 3F20
    ld a, [hl+]                 ; 3F23
    ld [wPcmLen], a             ; 3F24
    ld a, [hl]                  ; 3F27
    ld [wPcmLen+1], a           ; 3F28
    call PcmHwInit              ; 3F2B
    ld a, $01                   ; 3F2E
    ld [wPcmOn], a              ; 3F30
    ld a, $04                   ; 3F33
    ldh [rTAC], a               ; 3F35
    ret                         ; 3F37

; PcmTimerIsr: runs PcmTick (bank $1D) only while wPcmOn = 1 and wCurBank = 1.
; With any other bank mapped the tick is skipped and channel 3 keeps looping its current 32 samples.
; Afterwards it waits until the LCD is in mode 0 or 1 (STAT bit 1 clear).
PcmTimerIsr:: ; $3F38
    di                          ; 3F38
    push af                     ; 3F39
    ld a, [wPcmOn]              ; 3F3A
    cp $01                      ; 3F3D
    jp nz, .j3F64               ; 3F3F
    ld a, [wCurBank]            ; 3F42
    cp $01                      ; 3F45
    jp nz, .j3F64               ; 3F47
    push bc                     ; 3F4A
    push de                     ; 3F4B
    push hl                     ; 3F4C
    ld a, $1D                   ; 3F4D
    ld [$2100], a               ; 3F4F
    call PcmTick                ; 3F52
    ld a, [wCurBank]            ; 3F55
    ld [$2100], a               ; 3F58
    pop hl                      ; 3F5B
    pop de                      ; 3F5C
    pop bc                      ; 3F5D
.j3F5E
    ldh a, [rSTAT]              ; 3F5E
    and $02                     ; 3F60
    jr nz, .j3F5E               ; 3F62
.j3F64
    pop af                      ; 3F64
    ei                          ; 3F65
    reti                        ; 3F66

; MusicStart(a = song 0-4): wSongReq = a, maps bank $3E (SetBank, which also sets wCurBank = $3E),
; MusicInit, then maps wBankShadow back (wCurBank keeps $3E).
MusicStart:: ; $3F67
    ld [wSongReq], a            ; 3F67
    ld a, $3E                   ; 3F6A
    call SetBank                ; 3F6C
    call MusicInit              ; 3F6F
    ld a, [wBankShadow]         ; 3F72
    ld [$2100], a               ; 3F75
    ret                         ; 3F78

; SoundStop: if wPcmKeep = 0 and wPcmOn = 1, stops the PCM (and calls the VBlank handler with
; wVBlankMode = 0, which ends with reti). Then NR30 = 0, TAC = 0, all four channel flags 0, NR52 = 0.
SoundStop:: ; $3F79
    di                          ; 3F79
    ld a, [wPcmKeep]            ; 3F7A
    cp $00                      ; 3F7D
    jp nz, .j3F94               ; 3F7F
    ld a, [wPcmOn]              ; 3F82
    cp $01                      ; 3F85
    jp nz, .j3F94               ; 3F87
    xor a                       ; 3F8A
    ld [wPcmOn], a              ; 3F8B
    ld [wVBlankMode], a         ; 3F8E
    call VBlankHandler          ; 3F91
.j3F94
    xor a                       ; 3F94
    ldh [rNR30], a              ; 3F95
    ldh [rTAC], a               ; 3F97
    ld [wCh1On], a              ; 3F99
    ld [wCh2On], a              ; 3F9C
    ld [wCh3On], a              ; 3F9F
    ld [wCh4On], a              ; 3FA2
    ldh [rNR52], a              ; 3FA5
    ld a, $01                   ; 3FA7
    ei                          ; 3FA9
    ret                         ; 3FAA

SECTION "Music driver", ROMX[$4000], BANK[$3E]

; MusicInit: wCurSong = wSongReq; reads the 3 words of SongTable[song] and calls MusicSetup with
; hl = word 0 (ch1), de = word 1 (ch2), bc = word 2 (ch3).
MusicInit:: ; $4000
    push bc                     ; 4000
    push de                     ; 4001
    push hl                     ; 4002
    ld a, [wSongReq]            ; 4003
    ld [wCurSong], a            ; 4006
    add a, a                    ; 4009
    ld b, a                     ; 400A
    add a, a                    ; 400B
    add a, b                    ; 400C
    ld l, a                     ; 400D
    ld h, $00                   ; 400E
    ld de, SongTable            ; 4010
    add hl, de                  ; 4013
    ld b, $03                   ; 4014
.j4016
    ld a, [hl+]                 ; 4016
    ld e, a                     ; 4017
    ld a, [hl+]                 ; 4018
    ld d, a                     ; 4019
    push de                     ; 401A
    dec b                       ; 401B
    jp nz, .j4016               ; 401C
    pop bc                      ; 401F
    pop de                      ; 4020
    pop hl                      ; 4021
    call MusicSetup             ; 4022
    pop hl                      ; 4025
    pop de                      ; 4026
    pop bc                      ; 4027
    ret                         ; 4028

; SongTable: 5 songs x (ch1, ch2, ch3). There is no channel-4 pointer.
SongTable:: ; $4029
    dw Song0_Ch1, Song0_Ch2, Song0_Ch3
    dw Song1_Ch1, Song1_Ch2, Song1_Ch3
    dw Song2_Ch1, Song2_Ch2, Song2_Ch3
    dw Song3_Ch1, Song3_Ch2, Song3_Ch3
    dw Song4_Ch1, Song4_Ch2, Song4_Ch3

; MusicSetup. Bug at $405B: "ld c,a" (should be "ld a,c"), so wCh3Ptr = (high byte of bc) * 256 + high byte
; of de, not bc. wCh4Ptr is never set and wCh4On is never set to 1.
; Then LoadWave, reads each stream's first byte as its timer, clears the mute flags of ch1-ch3, sets
; wCh1On-wCh3On, and sets up the APU as PcmHwInit does (ch3 DAC off).
MusicSetup:: ; $4047
    xor a                       ; 4047
    ld [wEvValue], a            ; 4048
    ld a, l                     ; 404B
    ld [wCh1Ptr], a             ; 404C
    ld a, h                     ; 404F
    ld [wCh1Ptr+1], a           ; 4050
    ld a, e                     ; 4053
    ld [wCh2Ptr], a             ; 4054
    ld a, d                     ; 4057
    ld [wCh2Ptr+1], a           ; 4058
    ld c, a                     ; 405B  BUG: meant "ld a, c"
    ld [wCh3Ptr], a             ; 405C
    ld a, b                     ; 405F
    ld [wCh3Ptr+1], a           ; 4060
    call LoadWave               ; 4063
    ld hl, wCh1Ptr              ; 4066
    ld a, [hl+]                 ; 4069
    ld c, a                     ; 406A
    ld a, [hl+]                 ; 406B
    ld b, a                     ; 406C
    ld a, [bc]                  ; 406D
    ld [wCh1Timer], a           ; 406E
    inc bc                      ; 4071
    ld hl, wCh1Ptr              ; 4072
    ld a, c                     ; 4075
    ld [hl+], a                 ; 4076
    ld a, b                     ; 4077
    ld [hl+], a                 ; 4078
    ld hl, wCh2Ptr              ; 4079
    ld a, [hl+]                 ; 407C
    ld c, a                     ; 407D
    ld a, [hl+]                 ; 407E
    ld b, a                     ; 407F
    ld a, [bc]                  ; 4080
    ld [wCh2Timer], a           ; 4081
    inc bc                      ; 4084
    ld hl, wCh2Ptr              ; 4085
    ld a, c                     ; 4088
    ld [hl+], a                 ; 4089
    ld a, b                     ; 408A
    ld [hl+], a                 ; 408B
    ld hl, wCh3Ptr              ; 408C
    ld a, [hl+]                 ; 408F
    ld c, a                     ; 4090
    ld a, [hl+]                 ; 4091
    ld b, a                     ; 4092
    ld a, [bc]                  ; 4093
    ld [wCh3Timer], a           ; 4094
    inc bc                      ; 4097
    ld hl, wCh3Ptr              ; 4098
    ld a, c                     ; 409B
    ld [hl+], a                 ; 409C
    ld a, b                     ; 409D
    ld [hl+], a                 ; 409E
    xor a                       ; 409F
    ld [wCh1Mute], a            ; 40A0
    ld [wCh2Mute], a            ; 40A3
    ld [wCh3Mute], a            ; 40A6
    ld a, $01                   ; 40A9
    ld [wCh1On], a              ; 40AB
    ld [wCh2On], a              ; 40AE
    ld [wCh3On], a              ; 40B1
    ld a, $85                   ; 40B4
    ldh [rNR52], a              ; 40B6
    ld a, $00                   ; 40B8
    ldh [rNR30], a              ; 40BA
    ldh [rNR51], a              ; 40BC
    ld a, $77                   ; 40BE
    ldh [rNR50], a              ; 40C0
    ld a, $FF                   ; 40C2
    ldh [rNR51], a              ; 40C4
    ld a, $80                   ; 40C6
    ldh [rNR31], a              ; 40C8
    ld a, $20                   ; 40CA
    ldh [rNR32], a              ; 40CC
    ld a, $00                   ; 40CE
    ldh [rNR33], a              ; 40D0
    ret                         ; 40D2

; MusicUpdate: once per frame from the VBlank handler ($2BEC/$2C65); does nothing while wPaused = 1.
; Same event rules as the AST driver: an event lasts length + 1 frames.
; --- channel 1: note = NR12 $C0, NR13/NR14 + trigger, NR51 $FF; note $48 = NR12 = wCh1RestEnv (no trigger);
; type 1 NR11, type 2 wCh1RestEnv, type 3 NR10, type 4 NR12 = 0 and off. wCh1Mute (never set) skips the event.
MusicUpdate:: ; $40D3
    ld a, [wPaused]             ; 40D3
    cp $01                      ; 40D6
    ret z                       ; 40D8
    ld a, [wCh1On]              ; 40D9
    cp $01                      ; 40DC
    jp nz, MusUpdateCh2         ; 40DE
    ld a, [wCh1Timer]           ; 40E1
    cp $00                      ; 40E4
    jp nz, .j4179               ; 40E6
    ld hl, wCh1Ptr              ; 40E9
    ld a, [hl+]                 ; 40EC
    ld c, a                     ; 40ED
    ld a, [hl+]                 ; 40EE
    ld h, a                     ; 40EF
    ld l, c                     ; 40F0
    ld a, [hl+]                 ; 40F1
    ld [wEvType], a             ; 40F2
    ld a, [hl+]                 ; 40F5
    ld [wEvValue], a            ; 40F6
    ld a, [hl+]                 ; 40F9
    ld [wCh1Timer], a           ; 40FA
    ld b, h                     ; 40FD
    ld c, l                     ; 40FE
    ld hl, wCh1Ptr              ; 40FF
    ld a, c                     ; 4102
    ld [hl+], a                 ; 4103
    ld a, b                     ; 4104
    ld [hl+], a                 ; 4105
    ld a, [wCh1Mute]            ; 4106
    cp $01                      ; 4109
    jp z, .j4176                ; 410B
    ld a, [wEvType]             ; 410E
    cp $00                      ; 4111
    jr nz, .j413F               ; 4113
    ld a, [wEvValue]            ; 4115
    cp $48                      ; 4118
    jp z, .j4171                ; 411A
    ld c, a                     ; 411D
    xor a                       ; 411E
    ld b, a                     ; 411F
    ld hl, FreqLo               ; 4120
    add hl, bc                  ; 4123
    ld a, [hl]                  ; 4124
    ld d, a                     ; 4125
    ld hl, FreqHi               ; 4126
    add hl, bc                  ; 4129
    ld a, [hl]                  ; 412A
    ld e, a                     ; 412B
    ld a, $C0                   ; 412C  every note: NR12 = $C0 (volume 12, no envelope)
    ldh [rNR12], a              ; 412E
    ld a, d                     ; 4130
    ldh [rNR13], a              ; 4131
    ld a, e                     ; 4133
    or $80                      ; 4134
    ldh [rNR14], a              ; 4136
    ld a, $FF                   ; 4138
    ldh [rNR51], a              ; 413A
    jp .j4176                   ; 413C
.j413F
    cp $01                      ; 413F
    jr nz, .j414B               ; 4141
    ld a, [wEvValue]            ; 4143
    ldh [rNR11], a              ; 4146
    jp .j4176                   ; 4148
.j414B
    cp $02                      ; 414B
    jr nz, .j4158               ; 414D
    ld a, [wEvValue]            ; 414F
    ld [wCh1RestEnv], a         ; 4152
    jp .j4176                   ; 4155
.j4158
    cp $03                      ; 4158
    jr nz, .j4164               ; 415A
    ld a, [wEvValue]            ; 415C
    ldh [rNR10], a              ; 415F
    jp .j4176                   ; 4161
.j4164
    cp $04                      ; 4164
    jr nz, .j4176               ; 4166
    xor a                       ; 4168
    ldh [rNR12], a              ; 4169
    ld [wCh1On], a              ; 416B
    jp .j4176                   ; 416E
.j4171
    ld a, [wCh1RestEnv]         ; 4171  rest: NR12 = wCh1RestEnv without trigger
    ldh [rNR12], a              ; 4174
.j4176
    jp MusUpdateCh2             ; 4176
.j4179
    ld a, [wCh1Timer]           ; 4179
    dec a                       ; 417C
    ld [wCh1Timer], a           ; 417D

; --- channel 2: as channel 1 without type 3 and without the NR51 write, and with one more bug:
; after a note it jumps to the rest code, so NR22 = wCh2RestEnv is written right after the trigger.
MusUpdateCh2:: ; $4180
    ld a, [wCh2On]              ; 4180
    cp $01                      ; 4183
    jp nz, MusUpdateCh3         ; 4185
    ld a, [wCh2Timer]           ; 4188
    cp $00                      ; 418B
    jp nz, .j420F               ; 418D
    ld hl, wCh2Ptr              ; 4190
    ld a, [hl+]                 ; 4193
    ld c, a                     ; 4194
    ld a, [hl+]                 ; 4195
    ld h, a                     ; 4196
    ld l, c                     ; 4197
    ld a, [hl+]                 ; 4198
    ld [wEvType], a             ; 4199
    ld a, [hl+]                 ; 419C
    ld [wEvValue], a            ; 419D
    ld a, [hl+]                 ; 41A0
    ld [wCh2Timer], a           ; 41A1
    ld b, h                     ; 41A4
    ld c, l                     ; 41A5
    ld hl, wCh2Ptr              ; 41A6
    ld a, c                     ; 41A9
    ld [hl+], a                 ; 41AA
    ld a, b                     ; 41AB
    ld [hl+], a                 ; 41AC
    ld a, [wCh2Mute]            ; 41AD
    cp $01                      ; 41B0
    jr z, .j420C                ; 41B2
    ld a, [wEvType]             ; 41B4
    cp $00                      ; 41B7
    jr nz, .j41E1               ; 41B9
    ld a, [wEvValue]            ; 41BB
    cp $48                      ; 41BE
    jp z, .j4207                ; 41C0
    ld c, a                     ; 41C3
    xor a                       ; 41C4
    ld b, a                     ; 41C5
    ld hl, FreqLo               ; 41C6
    add hl, bc                  ; 41C9
    ld a, [hl]                  ; 41CA
    ld d, a                     ; 41CB
    ld hl, FreqHi               ; 41CC
    add hl, bc                  ; 41CF
    ld a, [hl]                  ; 41D0
    ld e, a                     ; 41D1
    ld a, $C0                   ; 41D2
    ldh [rNR22], a              ; 41D4
    ld a, d                     ; 41D6
    ldh [rNR23], a              ; 41D7
    ld a, e                     ; 41D9
    or $80                      ; 41DA
    ldh [rNR24], a              ; 41DC
    jp .j4207                   ; 41DE  BUG: should skip to $420C like the other types
.j41E1
    cp $01                      ; 41E1
    jr nz, .j41ED               ; 41E3
    ld a, [wEvValue]            ; 41E5
    ldh [rNR21], a              ; 41E8
    jp .j420C                   ; 41EA
.j41ED
    cp $02                      ; 41ED
    jr nz, .j41FA               ; 41EF
    ld a, [wEvValue]            ; 41F1
    ld [wCh2RestEnv], a         ; 41F4
    jp .j420C                   ; 41F7
.j41FA
    cp $04                      ; 41FA
    jr nz, .j420C               ; 41FC
    xor a                       ; 41FE
    ldh [rNR22], a              ; 41FF
    ld [wCh2On], a              ; 4201
    jp .j420C                   ; 4204
.j4207
    ld a, [wCh2RestEnv]         ; 4207
    ldh [rNR22], a              ; 420A
.j420C
    jp MusUpdateCh3             ; 420C
.j420F
    ld a, [wCh2Timer]           ; 420F
    dec a                       ; 4212
    ld [wCh2Timer], a           ; 4213

; --- channel 3. Reads 4-byte events (type, skipped byte, value, length) from the wrong pointer, writes
; the note to NR42/NR43/NR44 (channel 4: NR42 = 0 means DAC off, so nothing sounds) and type 4 writes NR32 = 0.
; The bass line in the data is never heard. After an event has been read, it returns without running channel 4;
; channel 4 is only reached on frames where channel 3's timer is counting down.
MusUpdateCh3:: ; $4216
    ld a, [wCh3On]              ; 4216
    cp $01                      ; 4219
    jp nz, MusUpdateDone        ; 421B
    ld a, [wCh3Timer]           ; 421E
    cp $00                      ; 4221
    jp nz, .j4287               ; 4223
    ld hl, wCh3Ptr              ; 4226
    ld a, [hl+]                 ; 4229
    ld c, a                     ; 422A
    ld a, [hl+]                 ; 422B
    ld h, a                     ; 422C
    ld l, c                     ; 422D
    ld a, [hl+]                 ; 422E
    ld [wEvType], a             ; 422F  BUG: skips a byte - the data has 3-byte events
    inc hl                      ; 4232
    ld a, [hl+]                 ; 4233
    ld [wEvValue], a            ; 4234
    ld a, [hl+]                 ; 4237
    ld [wCh3Timer], a           ; 4238
    ld b, h                     ; 423B
    ld c, l                     ; 423C
    ld hl, wCh3Ptr              ; 423D
    ld a, c                     ; 4240
    ld [hl+], a                 ; 4241
    ld a, b                     ; 4242
    ld [hl+], a                 ; 4243
    ld a, [wEvType]             ; 4244
    cp $00                      ; 4247
    jr nz, .j4277               ; 4249
    ld a, [wEvValue]            ; 424B
    cp $48                      ; 424E
    jp z, .j4284                ; 4250
    ld c, a                     ; 4253
    xor a                       ; 4254
    ld b, a                     ; 4255
    ld hl, FreqLo               ; 4256
    add hl, bc                  ; 4259
    ld a, [hl]                  ; 425A
    ld d, a                     ; 425B
    ld hl, FreqHi               ; 425C
    add hl, bc                  ; 425F
    ld a, [hl]                  ; 4260
    ld e, a                     ; 4261
    ld a, [wCh3Mute]            ; 4262
    cp $01                      ; 4265
    jr z, .j4284                ; 4267
    xor a                       ; 4269  NR42 = 0 (meant for channel 3?)
    ldh [rNR42], a              ; 426A
    ld a, d                     ; 426C
    ldh [rNR43], a              ; 426D
    ld a, e                     ; 426F
    or $80                      ; 4270
    ldh [rNR44], a              ; 4272
    jp .j4284                   ; 4274
.j4277
    cp $04                      ; 4277
    jr nz, .j4284               ; 4279
    xor a                       ; 427B
    ldh [rNR32], a              ; 427C
    ld [wCh3On], a              ; 427E
    jp .j4284                   ; 4281
.j4284
    jp MusUpdateDone            ; 4284
.j4287
    ld a, [wCh3Timer]           ; 4287
    dec a                       ; 428A
    ld [wCh3Timer], a           ; 428B

; --- channel 4 (drums). Never runs: wCh4On is never set, and wCh4Ptr is never loaded.
; Drum 6: NR41 $3F, NR42 $71, NR43 $25, trigger. Drum 8: NR41 $3F, NR43 $42, trigger, but its NR42 write
; goes to $0021 (ROM: MBC RAM-enable register) - a missing "h" in "ldh".
MusUpdateCh4:: ; $428E
    ld a, [wCh4On]              ; 428E
    cp $01                      ; 4291
    jp nz, MusUpdateDone        ; 4293
    ld a, [wCh4Timer]           ; 4296
    cp $00                      ; 4299
    jp nz, .j430D               ; 429B
    ld hl, wCh4Ptr              ; 429E
    ld a, [hl+]                 ; 42A1
    ld c, a                     ; 42A2
    ld a, [hl+]                 ; 42A3
    ld h, a                     ; 42A4
    ld l, c                     ; 42A5
    ld a, [hl+]                 ; 42A6
    ld [wEvType], a             ; 42A7
    ld a, [hl+]                 ; 42AA
    ld [wEvValue], a            ; 42AB
    ld a, [hl+]                 ; 42AE
    ld [wCh4Timer], a           ; 42AF
    ld b, h                     ; 42B2
    ld a, l                     ; 42B3
    ld hl, wCh4Ptr              ; 42B4
    ld [hl+], a                 ; 42B7
    ld a, b                     ; 42B8
    ld [hl+], a                 ; 42B9
    ld a, [wEvType]             ; 42BA
    cp $00                      ; 42BD
    jr nz, .j4300               ; 42BF
    ld a, [wCh4Mute]            ; 42C1
    cp $01                      ; 42C4
    jr z, MusUpdateDone         ; 42C6
    ld a, [wEvValue]            ; 42C8
    cp $04                      ; 42CB
    jp z, .j4304                ; 42CD
    cp $06                      ; 42D0
    jr nz, .j42E7               ; 42D2
    ld a, $3F                   ; 42D4
    ldh [rNR41], a              ; 42D6
    ld a, $71                   ; 42D8
    ldh [rNR42], a              ; 42DA
    ld a, $25                   ; 42DC
    ldh [rNR43], a              ; 42DE
    ld a, $80                   ; 42E0
    ldh [rNR44], a              ; 42E2
    jp MusUpdateDone            ; 42E4
.j42E7
    cp $08                      ; 42E7
    jp nz, MusUpdateDone        ; 42E9
    ld a, $3F                   ; 42EC
    ldh [rNR41], a              ; 42EE
    ld a, $81                   ; 42F0
    ld [$0021], a               ; 42F2  BUG: "ld [$0021], a" instead of "ldh [rNR42], a"
    ld a, $42                   ; 42F5
    ldh [rNR43], a              ; 42F7
    ld a, $80                   ; 42F9
    ldh [rNR44], a              ; 42FB
    jp MusUpdateDone            ; 42FD
.j4300
    cp $04                      ; 4300
    jr nz, MusUpdateDone        ; 4302
.j4304
    xor a                       ; 4304
    ldh [rNR42], a              ; 4305
    ld [wCh4On], a              ; 4307
    jp MusUpdateDone            ; 430A
.j430D
    ld a, [wCh4Timer]           ; 430D
    dec a                       ; 4310
    ld [wCh4Timer], a           ; 4311

MusUpdateDone:: ; $4314
    ld a, $00                   ; 4314
    ret                         ; 4316

; LoadWave: 32 nibbles from WaveShape packed into wave RAM (NR30 = 0 first)
LoadWave:: ; $4317
    ld hl, WaveShape            ; 4317
    ld de, rWAVE                ; 431A
    ld b, $10                   ; 431D
    xor a                       ; 431F
    ldh [rNR30], a              ; 4320
.j4322
    ld a, [hl+]                 ; 4322
    swap a                      ; 4323
    and $F0                     ; 4325
    ld c, a                     ; 4327
    ld a, [hl+]                 ; 4328
    add a, c                    ; 4329
    ld [de], a                  ; 432A
    inc de                      ; 432B
    dec b                       ; 432C
    jr nz, .j4322               ; 432D
    ret                         ; 432F

; 32 nibbles read by LoadWave: 17 x 0 then 15 x 15 (a near-square wave), then 2 more $0F that are
; not read. Channel 3 is never switched on by the music.
WaveShape:: ; $4330
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
    db $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F, $0F

; Period table, identical to All Star Tennis 2000: 72 notes C2-B7, then $48 = $7FF (rest)
FreqLo:: ; $4352
    db $2C, $9C, $06, $6B, $C9, $23, $77, $C6, $12, $56, $9B, $DA
    db $16, $4E, $83, $B5, $E5, $11, $3B, $63, $89, $AC, $CE, $ED
    db $0A, $27, $42, $5B, $72, $89, $9E, $B2, $C4, $D6, $E7, $F7
    db $06, $14, $21, $2D, $39, $44, $4F, $59, $62, $6B, $73, $7B
    db $83, $8A, $90, $97, $9D, $A2, $A7, $AC, $B1, $B6, $BA, $BE
    db $C1, $C4, $C8, $CB, $CE, $D1, $D4, $D6, $D9, $DB, $DD, $DF
    db $FF
FreqHi:: ; $439B
    db $00, $00, $01, $01, $01, $02, $02, $02, $03, $03, $03, $03
    db $04, $04, $04, $04, $04, $05, $05, $05, $05, $05, $05, $05
    db $06, $06, $06, $06, $06, $06, $06, $06, $06, $06, $06, $06
    db $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07
    db $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07
    db $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07, $07
    db $07

; ---- songs ----
; Each song is 4 streams back to back; each stream's first byte is the length byte
; of the previous stream's snd_end. Order in the bank: song 3, 2, 4, 1, 0.

; Song 3, channel 1
Song3_Ch1:: ; $43E4
    snd_delay 0                   ; 43E4
    snd_duty $80, 0               ; 43E5
    snd_env $C7, 27               ; 43E8
    snd_note G_4, 6               ; 43EB
    snd_rest 5                    ; 43EE
    snd_note G_4, 6               ; 43F1
    snd_rest 31                   ; 43F4
    snd_note A_4, 6               ; 43F7
    snd_rest 5                    ; 43FA
    snd_note A_4, 6               ; 43FD
    snd_rest 32                   ; 4400
    snd_note B_4, 5               ; 4403
    snd_rest 6                    ; 4406
    snd_note B_4, 5               ; 4409
    snd_rest 32                   ; 440C
    snd_note A_4, 5               ; 440F
    snd_rest 6                    ; 4412
    snd_note A_4, 5               ; 4415
    snd_rest 32                   ; 4418
    snd_note G_4, 5               ; 441B
    snd_rest 6                    ; 441E
    snd_note G_4, 5               ; 4421
    snd_rest 32                   ; 4424
    snd_note A_4, 6               ; 4427
    snd_rest 5                    ; 442A
    snd_note A_4, 6               ; 442D
    snd_rest 31                   ; 4430
    snd_note B_4, 6               ; 4433
    snd_rest 5                    ; 4436
    snd_note B_4, 6               ; 4439
    snd_rest 31                   ; 443C
    snd_note C_5, 6               ; 443F
    snd_rest 5                    ; 4442
    snd_note C_5, 6               ; 4445
    snd_rest 32                   ; 4448
    snd_note G_4, 5               ; 444B
    snd_rest 6                    ; 444E
    snd_note G_4, 5               ; 4451
    snd_rest 32                   ; 4454
    snd_note A_4, 5               ; 4457
    snd_rest 6                    ; 445A
    snd_note A_4, 5               ; 445D
    snd_rest 32                   ; 4460
    snd_note B_4, 5               ; 4463
    snd_rest 6                    ; 4466
    snd_note B_4, 5               ; 4469
    snd_rest 32                   ; 446C
    snd_note A_4, 6               ; 446F
    snd_rest 5                    ; 4472
    snd_note A_4, 6               ; 4475
    snd_rest 31                   ; 4478
    snd_note G_4, 6               ; 447B
    snd_rest 5                    ; 447E
    snd_note G_4, 6               ; 4481
    snd_rest 31                   ; 4484
    snd_note A_4, 6               ; 4487
    snd_rest 5                    ; 448A
    snd_note A_4, 6               ; 448D
    snd_rest 32                   ; 4490
    snd_note B_4, 5               ; 4493
    snd_rest 6                    ; 4496
    snd_note B_4, 5               ; 4499
    snd_rest 32                   ; 449C
    snd_note C_5, 5               ; 449F
    snd_rest 6                    ; 44A2
    snd_note C_5, 5               ; 44A5
    snd_rest 32                   ; 44A8
    snd_note G_4, 5               ; 44AB
    snd_rest 6                    ; 44AE
    snd_note G_4, 6               ; 44B1
    snd_rest 5                    ; 44B4
    snd_note C_6, 6               ; 44B7
    snd_rest 18                   ; 44BA
    snd_note A_4, 6               ; 44BD
    snd_rest 5                    ; 44C0
    snd_note A_4, 6               ; 44C3
    snd_rest 31                   ; 44C6
    snd_note B_4, 6               ; 44C9
    snd_rest 5                    ; 44CC
    snd_note B_4, 6               ; 44CF
    snd_rest 18                   ; 44D2
    snd_note B_5, 6               ; 44D5
    snd_rest 5                    ; 44D8
    snd_note A_4, 6               ; 44DB
    snd_rest 6                    ; 44DE
    snd_note A_4, 5               ; 44E1
    snd_rest 6                    ; 44E4
    snd_note C_6, 5               ; 44E7
    snd_rest 19                   ; 44EA
    snd_note G_4, 5               ; 44ED
    snd_rest 6                    ; 44F0
    snd_note G_4, 5               ; 44F3
    snd_rest 32                   ; 44F6
    snd_note A_4, 5               ; 44F9
    snd_rest 6                    ; 44FC
    snd_note A_4, 5               ; 44FF
    snd_rest 19                   ; 4502
    snd_note E_6, 5               ; 4505
    snd_rest 6                    ; 4508
    snd_note B_4, 6               ; 450B
    snd_rest 5                    ; 450E
    snd_note B_4, 6               ; 4511
    snd_rest 5                    ; 4514
    snd_note B_5, 6               ; 4517
    snd_rest 18                   ; 451A
    snd_note C_5, 6               ; 451D
    snd_rest 5                    ; 4520
    snd_note C_5, 6               ; 4523
    snd_rest 31                   ; 4526
    snd_note G_4, 6               ; 4529
    snd_rest 5                    ; 452C
    snd_note G_4, 6               ; 452F
    snd_rest 5                    ; 4532
    snd_note C_6, 6               ; 4535
    snd_rest 19                   ; 4538
    snd_note A_4, 5               ; 453B
    snd_rest 6                    ; 453E
    snd_note A_4, 5               ; 4541
    snd_rest 32                   ; 4544
    snd_note B_4, 5               ; 4547
    snd_rest 6                    ; 454A
    snd_note B_4, 5               ; 454D
    snd_rest 19                   ; 4550
    snd_note B_5, 5               ; 4553
    snd_rest 6                    ; 4556
    snd_note A_4, 5               ; 4559
    snd_rest 6                    ; 455C
    snd_note A_4, 5               ; 455F
    snd_rest 6                    ; 4562
    snd_note C_6, 5               ; 4565
    snd_rest 19                   ; 4568
    snd_note G_4, 6               ; 456B
    snd_rest 5                    ; 456E
    snd_note G_4, 6               ; 4571
    snd_rest 31                   ; 4574
    snd_note A_4, 6               ; 4577
    snd_rest 5                    ; 457A
    snd_note A_4, 6               ; 457D
    snd_rest 18                   ; 4580
    snd_note E_6, 6               ; 4583
    snd_rest 5                    ; 4586
    snd_note B_4, 6               ; 4589
    snd_rest 5                    ; 458C
    snd_note B_4, 6               ; 458F
    snd_rest 5                    ; 4592
    snd_note B_5, 6               ; 4595
    snd_rest 19                   ; 4598
    snd_note C_5, 5               ; 459B
    snd_rest 6                    ; 459E
    snd_note C_5, 5               ; 45A1
    snd_rest 6                    ; 45A4
    snd_note C_5, 5               ; 45A7
    snd_rest 6                    ; 45AA
    snd_note C_5, 5               ; 45AD
    snd_rest 6                    ; 45B0
    snd_note C_5, 5               ; 45B3
    snd_rest 6                    ; 45B6
    snd_note D_5, 5               ; 45B9
    snd_rest 6                    ; 45BC
    snd_note D_5, 5               ; 45BF
    snd_rest 6                    ; 45C2
    snd_note D_5, 5               ; 45C5
    snd_rest 6                    ; 45C8
    snd_note D_5, 5               ; 45CB
    snd_rest 6                    ; 45CE
    snd_note D_5, 5               ; 45D1
    snd_rest 6                    ; 45D4
    snd_note E_5, 5               ; 45D7
    snd_rest 6                    ; 45DA
    snd_note E_5, 6               ; 45DD
    snd_rest 5                    ; 45E0
    snd_note E_5, 6               ; 45E3
    snd_rest 5                    ; 45E6
    snd_note D_5, 6               ; 45E9
    snd_rest 5                    ; 45EC
    snd_note D_5, 6               ; 45EF
    snd_rest 5                    ; 45F2
    snd_note D_5, 6               ; 45F5
    snd_rest 5                    ; 45F8
    snd_note D_5, 6               ; 45FB
    snd_rest 5                    ; 45FE
    snd_note D_5, 6               ; 4601
    snd_rest 5                    ; 4604
    snd_note C_5, 6               ; 4607
    snd_rest 5                    ; 460A
    snd_note C_5, 6               ; 460D
    snd_rest 5                    ; 4610
    snd_note C_5, 6               ; 4613
    snd_rest 5                    ; 4616
    snd_note C_5, 6               ; 4619
    snd_rest 5                    ; 461C
    snd_note C_5, 6               ; 461F
    snd_rest 6                    ; 4622
    snd_note C_5, 5               ; 4625
    snd_rest 6                    ; 4628
    snd_note C_5, 5               ; 462B
    snd_rest 6                    ; 462E
    snd_note C_5, 5               ; 4631
    snd_rest 6                    ; 4634
    snd_note B_4, 5               ; 4637
    snd_rest 6                    ; 463A
    snd_note B_4, 5               ; 463D
    snd_rest 6                    ; 4640
    snd_note B_4, 5               ; 4643
    snd_rest 6                    ; 4646
    snd_note A_4, 5               ; 4649
    snd_rest 6                    ; 464C
    snd_note A_4, 5               ; 464F
    snd_rest 6                    ; 4652
    snd_note A_4, 5               ; 4655
    snd_rest 6                    ; 4658
    snd_note B_4, 5               ; 465B
    snd_rest 6                    ; 465E
    snd_note B_4, 5               ; 4661
    snd_rest 6                    ; 4664
    snd_note C_5, 6               ; 4667
    snd_rest 5                    ; 466A
    snd_note C_5, 6               ; 466D
    snd_rest 5                    ; 4670
    snd_note C_5, 6               ; 4673
    snd_rest 5                    ; 4676
    snd_note C_5, 6               ; 4679
    snd_rest 5                    ; 467C
    snd_note C_5, 6               ; 467F
    snd_rest 5                    ; 4682
    snd_note C_5, 6               ; 4685
    snd_rest 5                    ; 4688
    snd_note C_5, 6               ; 468B
    snd_rest 5                    ; 468E
    snd_note C_5, 6               ; 4691
    snd_rest 5                    ; 4694
    snd_note D_5, 6               ; 4697
    snd_rest 5                    ; 469A
    snd_note D_5, 6               ; 469D
    snd_rest 5                    ; 46A0
    snd_note D_5, 6               ; 46A3
    snd_rest 5                    ; 46A6
    snd_note E_5, 6               ; 46A9
    snd_rest 6                    ; 46AC
    snd_note E_5, 5               ; 46AF
    snd_rest 6                    ; 46B2
    snd_note E_5, 5               ; 46B5
    snd_rest 6                    ; 46B8
    snd_note D_5, 5               ; 46BB
    snd_rest 6                    ; 46BE
    snd_note D_5, 5               ; 46C1
    snd_rest 6                    ; 46C4
    snd_note C_5, 5               ; 46C7
    snd_rest 6                    ; 46CA
    snd_note C_5, 5               ; 46CD
    snd_rest 6                    ; 46D0
    snd_note C_5, 5               ; 46D3
    snd_rest 6                    ; 46D6
    snd_note C_5, 5               ; 46D9
    snd_rest 6                    ; 46DC
    snd_note C_5, 5               ; 46DF
    snd_rest 6                    ; 46E2
    snd_note C_5, 5               ; 46E5
    snd_rest 6                    ; 46E8
    snd_note C_5, 5               ; 46EB
    snd_rest 6                    ; 46EE
    snd_note C_5, 6               ; 46F1
    snd_rest 5                    ; 46F4
    snd_note E_5, 6               ; 46F7
    snd_rest 5                    ; 46FA
    snd_note E_5, 6               ; 46FD
    snd_rest 5                    ; 4700
    snd_note F_5, 6               ; 4703
    snd_rest 5                    ; 4706
    snd_note F_5, 6               ; 4709
    snd_rest 5                    ; 470C
    snd_note G_5, 6               ; 470F
    snd_rest 5                    ; 4712
    snd_note G_5, 6               ; 4715
    snd_rest 5                    ; 4718
    snd_note A_5, 6               ; 471B
    snd_rest 5                    ; 471E
    snd_note A_5, 6               ; 4721
    snd_rest 5                    ; 4724
    snd_note C_5, 6               ; 4727
    snd_rest 5                    ; 472A
    snd_note C_5, 6               ; 472D
    snd_rest 5                    ; 4730
    snd_note C_5, 6               ; 4733
    snd_rest 6                    ; 4736
    snd_note D_5, 5               ; 4739
    snd_rest 6                    ; 473C
    snd_note D_5, 5               ; 473F
    snd_rest 6                    ; 4742
    snd_note D_5, 5               ; 4745
    snd_rest 6                    ; 4748
    snd_note D_5, 5               ; 474B
    snd_rest 6                    ; 474E
    snd_note D_5, 5               ; 4751
    snd_rest 6                    ; 4754
    snd_note E_5, 5               ; 4757
    snd_rest 6                    ; 475A
    snd_note E_5, 5               ; 475D
    snd_rest 6                    ; 4760
    snd_note E_5, 5               ; 4763
    snd_rest 6                    ; 4766
    snd_note D_5, 5               ; 4769
    snd_rest 6                    ; 476C
    snd_note D_5, 5               ; 476F
    snd_rest 6                    ; 4772
    snd_note D_5, 5               ; 4775
    snd_rest 6                    ; 4778
    snd_note D_5, 6               ; 477B
    snd_rest 5                    ; 477E
    snd_note D_5, 6               ; 4781
    snd_rest 5                    ; 4784
    snd_note C_5, 6               ; 4787
    snd_rest 5                    ; 478A
    snd_note C_5, 6               ; 478D
    snd_rest 5                    ; 4790
    snd_note C_5, 6               ; 4793
    snd_rest 5                    ; 4796
    snd_note C_5, 6               ; 4799
    snd_rest 5                    ; 479C
    snd_note C_5, 6               ; 479F
    snd_rest 5                    ; 47A2
    snd_note C_5, 6               ; 47A5
    snd_rest 5                    ; 47A8
    snd_note C_5, 6               ; 47AB
    snd_rest 5                    ; 47AE
    snd_note C_5, 6               ; 47B1
    snd_rest 5                    ; 47B4
    snd_note B_4, 6               ; 47B7
    snd_rest 5                    ; 47BA
    snd_note B_4, 6               ; 47BD
    snd_rest 6                    ; 47C0
    snd_note B_4, 5               ; 47C3
    snd_rest 6                    ; 47C6
    snd_note A_4, 5               ; 47C9
    snd_rest 6                    ; 47CC
    snd_note A_4, 5               ; 47CF
    snd_rest 6                    ; 47D2
    snd_note A_4, 5               ; 47D5
    snd_rest 6                    ; 47D8
    snd_note B_4, 5               ; 47DB
    snd_rest 6                    ; 47DE
    snd_note B_4, 5               ; 47E1
    snd_rest 6                    ; 47E4
    snd_note C_5, 5               ; 47E7
    snd_rest 6                    ; 47EA
    snd_note C_5, 5               ; 47ED
    snd_rest 6                    ; 47F0
    snd_note C_5, 5               ; 47F3
    snd_rest 6                    ; 47F6
    snd_note C_5, 5               ; 47F9
    snd_rest 6                    ; 47FC
    snd_note C_5, 5               ; 47FF
    snd_rest 6                    ; 4802
    snd_note C_5, 6               ; 4805
    snd_rest 5                    ; 4808
    snd_note C_5, 6               ; 480B
    snd_rest 5                    ; 480E
    snd_note C_5, 6               ; 4811
    snd_rest 5                    ; 4814
    snd_note D_5, 6               ; 4817
    snd_rest 5                    ; 481A
    snd_note D_5, 6               ; 481D
    snd_rest 5                    ; 4820
    snd_note D_5, 6               ; 4823
    snd_rest 5                    ; 4826
    snd_note E_5, 6               ; 4829
    snd_rest 5                    ; 482C
    snd_note E_5, 6               ; 482F
    snd_rest 5                    ; 4832
    snd_note E_5, 6               ; 4835
    snd_rest 5                    ; 4838
    snd_note D_5, 6               ; 483B
    snd_rest 5                    ; 483E
    snd_note D_5, 6               ; 4841
    snd_rest 5                    ; 4844
    snd_note C_5, 6               ; 4847
    snd_rest 5                    ; 484A
    snd_note C_5, 6               ; 484D
    snd_rest 6                    ; 4850
    snd_note C_5, 5               ; 4853
    snd_rest 6                    ; 4856
    snd_note C_5, 5               ; 4859
    snd_rest 6                    ; 485C
    snd_note C_5, 5               ; 485F
    snd_rest 6                    ; 4862
    snd_note C_5, 5               ; 4865
    snd_rest 6                    ; 4868
    snd_note C_5, 5               ; 486B
    snd_rest 6                    ; 486E
    snd_note C_5, 5               ; 4871
    snd_rest 6                    ; 4874
    snd_note E_5, 5               ; 4877
    snd_rest 6                    ; 487A
    snd_note E_5, 5               ; 487D
    snd_rest 6                    ; 4880
    snd_note F_5, 5               ; 4883
    snd_rest 6                    ; 4886
    snd_note F_5, 5               ; 4889
    snd_rest 6                    ; 488C
    snd_note G_5, 5               ; 488F
    snd_rest 6                    ; 4892
    snd_note G_5, 6               ; 4895
    snd_rest 5                    ; 4898
    snd_note A_5, 6               ; 489B
    snd_rest 5                    ; 489E
    snd_note A_5, 6               ; 48A1
    snd_rest 5                    ; 48A4
    snd_note C_5, 6               ; 48A7
    snd_rest 5                    ; 48AA
    snd_note C_5, 6               ; 48AD
    snd_rest 5                    ; 48B0
    snd_note C_5, 6               ; 48B3
    snd_rest 5                    ; 48B6
    snd_note D_5, 6               ; 48B9
    snd_rest 5                    ; 48BC
    snd_note D_5, 6               ; 48BF
    snd_rest 5                    ; 48C2
    snd_note D_5, 6               ; 48C5
    snd_rest 5                    ; 48C8
    snd_note D_5, 6               ; 48CB
    snd_rest 5                    ; 48CE
    snd_note D_5, 6               ; 48D1
    snd_rest 5                    ; 48D4
    snd_note E_5, 6               ; 48D7
    snd_rest 6                    ; 48DA
    snd_note E_5, 5               ; 48DD
    snd_rest 6                    ; 48E0
    snd_note E_5, 5               ; 48E3
    snd_rest 6                    ; 48E6
    snd_note D_5, 5               ; 48E9
    snd_rest 6                    ; 48EC
    snd_note D_5, 5               ; 48EF
    snd_rest 6                    ; 48F2
    snd_note D_5, 5               ; 48F5
    snd_rest 6                    ; 48F8
    snd_note D_5, 5               ; 48FB
    snd_rest 6                    ; 48FE
    snd_note D_5, 5               ; 4901
    snd_rest 6                    ; 4904
    snd_note C_5, 5               ; 4907
    snd_rest 6                    ; 490A
    snd_note C_5, 5               ; 490D
    snd_rest 6                    ; 4910
    snd_note C_5, 5               ; 4913
    snd_rest 6                    ; 4916
    snd_note C_5, 5               ; 4919
    snd_rest 10                   ; 491C
    snd_rest 5                    ; 491F
    snd_note C_5, 6               ; 4922
    snd_rest 5                    ; 4925
    snd_note C_5, 6               ; 4928
    snd_rest 5                    ; 492B
    snd_note C_5, 6               ; 492E
    snd_rest 5                    ; 4931
    snd_note B_4, 6               ; 4934
    snd_rest 5                    ; 4937
    snd_note B_4, 6               ; 493A
    snd_rest 5                    ; 493D
    snd_note B_4, 6               ; 4940
    snd_rest 5                    ; 4943
    snd_note A_4, 6               ; 4946
    snd_rest 5                    ; 4949
    snd_note A_4, 6               ; 494C
    snd_rest 5                    ; 494F
    snd_note A_4, 6               ; 4952
    snd_rest 5                    ; 4955
    snd_note B_4, 6               ; 4958
    snd_rest 5                    ; 495B
    snd_note B_4, 6               ; 495E
    snd_rest 6                    ; 4961
    snd_note C_5, 5               ; 4964
    snd_rest 6                    ; 4967
    snd_note C_5, 5               ; 496A
    snd_rest 6                    ; 496D
    snd_note C_5, 5               ; 4970
    snd_rest 6                    ; 4973
    snd_note C_5, 5               ; 4976
    snd_rest 6                    ; 4979
    snd_note C_5, 5               ; 497C
    snd_rest 6                    ; 497F
    snd_note C_5, 5               ; 4982
    snd_rest 6                    ; 4985
    snd_note C_5, 5               ; 4988
    snd_rest 6                    ; 498B
    snd_note C_5, 5               ; 498E
    snd_rest 6                    ; 4991
    snd_note D_5, 5               ; 4994
    snd_rest 6                    ; 4997
    snd_note D_5, 5               ; 499A
    snd_rest 6                    ; 499D
    snd_note D_5, 5               ; 49A0
    snd_rest 6                    ; 49A3
    snd_note E_5, 6               ; 49A6
    snd_rest 5                    ; 49A9
    snd_note E_5, 6               ; 49AC
    snd_rest 5                    ; 49AF
    snd_note E_5, 6               ; 49B2
    snd_rest 5                    ; 49B5
    snd_note D_5, 6               ; 49B8
    snd_rest 5                    ; 49BB
    snd_note D_5, 6               ; 49BE
    snd_rest 5                    ; 49C1
    snd_note C_5, 6               ; 49C4
    snd_rest 5                    ; 49C7
    snd_note C_5, 6               ; 49CA
    snd_rest 5                    ; 49CD
    snd_note C_5, 6               ; 49D0
    snd_rest 5                    ; 49D3
    snd_note C_5, 6               ; 49D6
    snd_rest 5                    ; 49D9
    snd_note C_5, 6               ; 49DC
    snd_rest 5                    ; 49DF
    snd_note C_5, 6               ; 49E2
    snd_rest 5                    ; 49E5
    snd_note C_5, 6               ; 49E8
    snd_rest 6                    ; 49EB
    snd_note C_5, 5               ; 49EE
    snd_rest 6                    ; 49F1
    snd_note E_5, 5               ; 49F4
    snd_rest 6                    ; 49F7
    snd_note E_5, 5               ; 49FA
    snd_rest 6                    ; 49FD
    snd_note F_5, 5               ; 4A00
    snd_rest 6                    ; 4A03
    snd_note F_5, 5               ; 4A06
    snd_rest 6                    ; 4A09
    snd_note G_5, 5               ; 4A0C
    snd_rest 6                    ; 4A0F
    snd_note G_5, 5               ; 4A12
    snd_rest 6                    ; 4A15
    snd_note A_5, 5               ; 4A18
    snd_rest 6                    ; 4A1B
    snd_note A_5, 5               ; 4A1E
    snd_rest 32                   ; 4A21
    snd_note G_4, 6               ; 4A24
    snd_rest 5                    ; 4A27
    snd_note G_4, 6               ; 4A2A
    snd_rest 5                    ; 4A2D
    snd_note C_6, 6               ; 4A30
    snd_rest 18                   ; 4A33
    snd_note A_4, 6               ; 4A36
    snd_rest 5                    ; 4A39
    snd_note A_4, 6               ; 4A3C
    snd_rest 31                   ; 4A3F
    snd_note B_4, 6               ; 4A42
    snd_rest 5                    ; 4A45
    snd_note B_4, 6               ; 4A48
    snd_rest 18                   ; 4A4B
    snd_note B_5, 6               ; 4A4E
    snd_rest 6                    ; 4A51
    snd_note A_4, 5               ; 4A54
    snd_rest 6                    ; 4A57
    snd_note A_4, 5               ; 4A5A
    snd_rest 6                    ; 4A5D
    snd_note C_6, 5               ; 4A60
    snd_rest 19                   ; 4A63
    snd_note G_4, 5               ; 4A66
    snd_rest 6                    ; 4A69
    snd_note G_4, 5               ; 4A6C
    snd_rest 32                   ; 4A6F
    snd_note A_4, 5               ; 4A72
    snd_rest 6                    ; 4A75
    snd_note A_4, 5               ; 4A78
    snd_rest 19                   ; 4A7B
    snd_note E_6, 6               ; 4A7E
    snd_rest 5                    ; 4A81
    snd_note B_4, 6               ; 4A84
    snd_rest 5                    ; 4A87
    snd_note B_4, 6               ; 4A8A
    snd_rest 5                    ; 4A8D
    snd_note B_5, 6               ; 4A90
    snd_rest 18                   ; 4A93
    snd_note C_5, 6               ; 4A96
    snd_rest 5                    ; 4A99
    snd_note C_5, 6               ; 4A9C
    snd_rest 31                   ; 4A9F
    snd_note G_4, 6               ; 4AA2
    snd_rest 5                    ; 4AA5
    snd_note G_4, 6               ; 4AA8
    snd_rest 5                    ; 4AAB
    snd_note C_6, 6               ; 4AAE
    snd_rest 19                   ; 4AB1
    snd_note A_4, 5               ; 4AB4
    snd_rest 6                    ; 4AB7
    snd_note A_4, 5               ; 4ABA
    snd_rest 32                   ; 4ABD
    snd_note B_4, 5               ; 4AC0
    snd_rest 6                    ; 4AC3
    snd_note B_4, 5               ; 4AC6
    snd_rest 19                   ; 4AC9
    snd_note B_5, 5               ; 4ACC
    snd_rest 6                    ; 4ACF
    snd_note A_4, 5               ; 4AD2
    snd_rest 6                    ; 4AD5
    snd_note A_4, 5               ; 4AD8
    snd_rest 6                    ; 4ADB
    snd_note C_6, 6               ; 4ADE
    snd_rest 18                   ; 4AE1
    snd_note G_4, 6               ; 4AE4
    snd_rest 5                    ; 4AE7
    snd_note G_4, 6               ; 4AEA
    snd_rest 31                   ; 4AED
    snd_note A_4, 6               ; 4AF0
    snd_rest 5                    ; 4AF3
    snd_note A_4, 6               ; 4AF6
    snd_rest 18                   ; 4AF9
    snd_note E_6, 6               ; 4AFC
    snd_rest 5                    ; 4AFF
    snd_note B_4, 6               ; 4B02
    snd_rest 5                    ; 4B05
    snd_note B_4, 6               ; 4B08
    snd_rest 5                    ; 4B0B
    snd_note B_5, 6               ; 4B0E
    snd_rest 19                   ; 4B11
    snd_note C_5, 5               ; 4B14
    snd_rest 6                    ; 4B17
    snd_note C_5, 5               ; 4B1A
    snd_rest 32                   ; 4B1D
    snd_note As3, 5               ; 4B20
    snd_rest 6                    ; 4B23
    snd_note As3, 5               ; 4B26
    snd_rest 6                    ; 4B29
    snd_note Ds5, 5               ; 4B2C
    snd_rest 19                   ; 4B2F
    snd_note C_4, 5               ; 4B32
    snd_rest 6                    ; 4B35
    snd_note C_4, 5               ; 4B38
    snd_rest 32                   ; 4B3B
    snd_note D_4, 6               ; 4B3E
    snd_rest 5                    ; 4B41
    snd_note D_4, 6               ; 4B44
    snd_rest 18                   ; 4B47
    snd_note D_5, 6               ; 4B4A
    snd_rest 5                    ; 4B4D
    snd_note C_4, 6               ; 4B50
    snd_rest 5                    ; 4B53
    snd_note C_4, 6               ; 4B56
    snd_rest 5                    ; 4B59
    snd_note Ds5, 6               ; 4B5C
    snd_rest 18                   ; 4B5F
    snd_note As3, 6               ; 4B62
    snd_rest 5                    ; 4B65
    snd_note As3, 6               ; 4B68
    snd_rest 32                   ; 4B6B
    snd_note C_4, 5               ; 4B6E
    snd_rest 6                    ; 4B71
    snd_note C_4, 5               ; 4B74
    snd_rest 19                   ; 4B77
    snd_note G_5, 5               ; 4B7A
    snd_rest 6                    ; 4B7D
    snd_note D_4, 5               ; 4B80
    snd_rest 6                    ; 4B83
    snd_note D_4, 5               ; 4B86
    snd_rest 6                    ; 4B89
    snd_note D_5, 5               ; 4B8C
    snd_rest 19                   ; 4B8F
    snd_note Ds4, 5               ; 4B92
    snd_rest 6                    ; 4B95
    snd_note Ds4, 6               ; 4B98
    snd_rest 31                   ; 4B9B
    snd_note As3, 6               ; 4B9E
    snd_rest 5                    ; 4BA1
    snd_note As3, 6               ; 4BA4
    snd_rest 5                    ; 4BA7
    snd_note Ds5, 6               ; 4BAA
    snd_rest 18                   ; 4BAD
    snd_note C_4, 6               ; 4BB0
    snd_rest 5                    ; 4BB3
    snd_note C_4, 6               ; 4BB6
    snd_rest 31                   ; 4BB9
    snd_note D_4, 6               ; 4BBC
    snd_rest 6                    ; 4BBF
    snd_note D_4, 5               ; 4BC2
    snd_rest 19                   ; 4BC5
    snd_note D_5, 5               ; 4BC8
    snd_rest 6                    ; 4BCB
    snd_note C_4, 5               ; 4BCE
    snd_rest 6                    ; 4BD1
    snd_note C_4, 5               ; 4BD4
    snd_rest 6                    ; 4BD7
    snd_note Ds5, 5               ; 4BDA
    snd_rest 19                   ; 4BDD
    snd_note As3, 5               ; 4BE0
    snd_rest 6                    ; 4BE3
    snd_note As3, 5               ; 4BE6
    snd_rest 32                   ; 4BE9
    snd_note C_4, 6               ; 4BEC
    snd_rest 5                    ; 4BEF
    snd_note C_4, 6               ; 4BF2
    snd_rest 18                   ; 4BF5
    snd_note G_5, 6               ; 4BF8
    snd_rest 5                    ; 4BFB
    snd_note D_4, 6               ; 4BFE
    snd_rest 5                    ; 4C01
    snd_note D_4, 6               ; 4C04
    snd_rest 5                    ; 4C07
    snd_note D_5, 6               ; 4C0A
    snd_rest 18                   ; 4C0D
    snd_note Ds4, 6               ; 4C10
    snd_rest 5                    ; 4C13
    snd_note Ds4, 6               ; 4C16
    snd_rest 32                   ; 4C19
    snd_note G_4, 5               ; 4C1C
    snd_rest 6                    ; 4C1F
    snd_note G_4, 5               ; 4C22
    snd_rest 6                    ; 4C25
    snd_note C_6, 5               ; 4C28
    snd_rest 19                   ; 4C2B
    snd_note A_4, 5               ; 4C2E
    snd_rest 6                    ; 4C31
    snd_note A_4, 5               ; 4C34
    snd_rest 32                   ; 4C37
    snd_note B_4, 5               ; 4C3A
    snd_rest 6                    ; 4C3D
    snd_note B_4, 5               ; 4C40
    snd_rest 19                   ; 4C43
    snd_note B_5, 6               ; 4C46
    snd_rest 5                    ; 4C49
    snd_note A_4, 6               ; 4C4C
    snd_rest 5                    ; 4C4F
    snd_note A_4, 6               ; 4C52
    snd_rest 5                    ; 4C55
    snd_note C_6, 6               ; 4C58
    snd_rest 18                   ; 4C5B
    snd_note G_4, 6               ; 4C5E
    snd_rest 5                    ; 4C61
    snd_note G_4, 6               ; 4C64
    snd_rest 31                   ; 4C67
    snd_note A_4, 6               ; 4C6A
    snd_rest 5                    ; 4C6D
    snd_note A_4, 6               ; 4C70
    snd_rest 19                   ; 4C73
    snd_note E_6, 5               ; 4C76
    snd_rest 6                    ; 4C79
    snd_note B_4, 5               ; 4C7C
    snd_rest 6                    ; 4C7F
    snd_note B_4, 5               ; 4C82
    snd_rest 6                    ; 4C85
    snd_note B_5, 5               ; 4C88
    snd_rest 19                   ; 4C8B
    snd_note C_5, 5               ; 4C8E
    snd_rest 6                    ; 4C91
    snd_note C_5, 5               ; 4C94
    snd_rest 32                   ; 4C97
    snd_note G_4, 5               ; 4C9A
    snd_rest 6                    ; 4C9D
    snd_note G_4, 5               ; 4CA0
    snd_rest 6                    ; 4CA3
    snd_note C_6, 6               ; 4CA6
    snd_rest 18                   ; 4CA9
    snd_note A_4, 6               ; 4CAC
    snd_rest 5                    ; 4CAF
    snd_note A_4, 6               ; 4CB2
    snd_rest 31                   ; 4CB5
    snd_note B_4, 6               ; 4CB8
    snd_rest 5                    ; 4CBB
    snd_note B_4, 6               ; 4CBE
    snd_rest 18                   ; 4CC1
    snd_note B_5, 6               ; 4CC4
    snd_rest 5                    ; 4CC7
    snd_note A_4, 6               ; 4CCA
    snd_rest 5                    ; 4CCD
    snd_note A_4, 6               ; 4CD0
    snd_rest 6                    ; 4CD3
    snd_note C_6, 5               ; 4CD6
    snd_rest 19                   ; 4CD9
    snd_note G_4, 5               ; 4CDC
    snd_rest 6                    ; 4CDF
    snd_note G_4, 5               ; 4CE2
    snd_rest 32                   ; 4CE5
    snd_note A_4, 5               ; 4CE8
    snd_rest 6                    ; 4CEB
    snd_note A_4, 5               ; 4CEE
    snd_rest 19                   ; 4CF1
    snd_note E_6, 5               ; 4CF4
    snd_rest 6                    ; 4CF7
    snd_note B_4, 5               ; 4CFA
    snd_rest 6                    ; 4CFD
    snd_note B_4, 6               ; 4D00
    snd_rest 5                    ; 4D03
    snd_note B_5, 6               ; 4D06
    snd_rest 18                   ; 4D09
    snd_note C_5, 6               ; 4D0C
    snd_rest 5                    ; 4D0F
    snd_note C_5, 6               ; 4D12
    snd_rest 5                    ; 4D15
    snd_end $00                   ; 4D18

; Song 3, channel 2
Song3_Ch2:: ; $4D1A
    snd_delay 0                   ; 4D1A
    snd_duty $C0, 0               ; 4D1B
    snd_env $C7, 1                ; 4D1E
    snd_note C_3, 6               ; 4D21
    snd_note C_3, 5               ; 4D24
    snd_rest 6                    ; 4D27
    snd_note C_3, 5               ; 4D2A
    snd_note E_4, 6               ; 4D2D
    snd_rest 5                    ; 4D30
    snd_note E_4, 6               ; 4D33
    snd_rest 5                    ; 4D36
    snd_note D_3, 6               ; 4D39
    snd_note D_3, 5               ; 4D3C
    snd_rest 6                    ; 4D3F
    snd_note D_3, 5               ; 4D42
    snd_note F_4, 6               ; 4D45
    snd_rest 5                    ; 4D48
    snd_note F_4, 6               ; 4D4B
    snd_rest 6                    ; 4D4E
    snd_note E_3, 5               ; 4D51
    snd_note E_3, 6               ; 4D54
    snd_rest 5                    ; 4D57
    snd_note E_3, 6               ; 4D5A
    snd_note G_4, 5               ; 4D5D
    snd_rest 6                    ; 4D60
    snd_note G_4, 5               ; 4D63
    snd_rest 6                    ; 4D66
    snd_note D_3, 5               ; 4D69
    snd_note D_3, 6               ; 4D6C
    snd_rest 5                    ; 4D6F
    snd_note D_3, 6               ; 4D72
    snd_note F_4, 5               ; 4D75
    snd_rest 6                    ; 4D78
    snd_note F_4, 5               ; 4D7B
    snd_rest 6                    ; 4D7E
    snd_note C_3, 5               ; 4D81
    snd_note C_3, 6               ; 4D84
    snd_rest 5                    ; 4D87
    snd_note C_3, 6               ; 4D8A
    snd_note E_4, 5               ; 4D8D
    snd_rest 6                    ; 4D90
    snd_note E_4, 6               ; 4D93
    snd_rest 5                    ; 4D96
    snd_note D_3, 6               ; 4D99
    snd_note D_3, 5               ; 4D9C
    snd_rest 6                    ; 4D9F
    snd_note D_3, 5               ; 4DA2
    snd_note F_4, 6               ; 4DA5
    snd_rest 5                    ; 4DA8
    snd_note F_4, 6               ; 4DAB
    snd_rest 5                    ; 4DAE
    snd_note E_3, 6               ; 4DB1
    snd_note E_3, 5               ; 4DB4
    snd_rest 6                    ; 4DB7
    snd_note E_3, 5               ; 4DBA
    snd_note G_4, 6               ; 4DBD
    snd_rest 5                    ; 4DC0
    snd_note G_4, 6               ; 4DC3
    snd_rest 5                    ; 4DC6
    snd_note F_3, 6               ; 4DC9
    snd_note F_3, 5               ; 4DCC
    snd_rest 6                    ; 4DCF
    snd_note F_3, 5               ; 4DD2
    snd_note A_4, 6               ; 4DD5
    snd_rest 6                    ; 4DD8
    snd_note A_4, 5               ; 4DDB
    snd_rest 6                    ; 4DDE
    snd_note C_3, 5               ; 4DE1
    snd_note C_3, 6               ; 4DE4
    snd_rest 5                    ; 4DE7
    snd_note C_3, 6               ; 4DEA
    snd_note E_4, 5               ; 4DED
    snd_rest 6                    ; 4DF0
    snd_note E_4, 5               ; 4DF3
    snd_rest 6                    ; 4DF6
    snd_note D_3, 5               ; 4DF9
    snd_note D_3, 6               ; 4DFC
    snd_rest 5                    ; 4DFF
    snd_note D_3, 6               ; 4E02
    snd_note F_4, 5               ; 4E05
    snd_rest 6                    ; 4E08
    snd_note F_4, 5               ; 4E0B
    snd_rest 6                    ; 4E0E
    snd_note E_3, 5               ; 4E11
    snd_note E_3, 6               ; 4E14
    snd_rest 5                    ; 4E17
    snd_note E_3, 6               ; 4E1A
    snd_note G_4, 6               ; 4E1D
    snd_rest 5                    ; 4E20
    snd_note G_4, 6               ; 4E23
    snd_rest 5                    ; 4E26
    snd_note D_3, 6               ; 4E29
    snd_note D_3, 5               ; 4E2C
    snd_rest 6                    ; 4E2F
    snd_note D_3, 5               ; 4E32
    snd_note F_4, 6               ; 4E35
    snd_rest 5                    ; 4E38
    snd_note F_4, 6               ; 4E3B
    snd_rest 5                    ; 4E3E
    snd_note C_3, 6               ; 4E41
    snd_note C_3, 5               ; 4E44
    snd_rest 6                    ; 4E47
    snd_note C_3, 5               ; 4E4A
    snd_note E_4, 6               ; 4E4D
    snd_rest 5                    ; 4E50
    snd_note E_4, 6               ; 4E53
    snd_rest 5                    ; 4E56
    snd_note D_3, 6               ; 4E59
    snd_note D_3, 5               ; 4E5C
    snd_rest 6                    ; 4E5F
    snd_note D_3, 6               ; 4E62
    snd_note F_4, 5               ; 4E65
    snd_rest 6                    ; 4E68
    snd_note F_4, 5               ; 4E6B
    snd_rest 6                    ; 4E6E
    snd_note E_3, 5               ; 4E71
    snd_note E_3, 6               ; 4E74
    snd_rest 5                    ; 4E77
    snd_note E_3, 6               ; 4E7A
    snd_note G_4, 5               ; 4E7D
    snd_rest 6                    ; 4E80
    snd_note G_4, 5               ; 4E83
    snd_rest 6                    ; 4E86
    snd_note F_3, 5               ; 4E89
    snd_note F_3, 6               ; 4E8C
    snd_rest 5                    ; 4E8F
    snd_note F_3, 6               ; 4E92
    snd_note A_4, 5               ; 4E95
    snd_rest 6                    ; 4E98
    snd_note A_4, 5               ; 4E9B
    snd_rest 6                    ; 4E9E
    snd_note C_3, 5               ; 4EA1
    snd_note C_3, 6               ; 4EA4
    snd_rest 6                    ; 4EA7
    snd_note C_3, 5               ; 4EAA
    snd_note E_4, 6               ; 4EAD
    snd_rest 5                    ; 4EB0
    snd_note E_4, 6               ; 4EB3
    snd_rest 5                    ; 4EB6
    snd_note D_3, 6               ; 4EB9
    snd_note D_3, 5               ; 4EBC
    snd_rest 6                    ; 4EBF
    snd_note D_3, 5               ; 4EC2
    snd_note F_4, 6               ; 4EC5
    snd_rest 5                    ; 4EC8
    snd_note F_4, 6               ; 4ECB
    snd_rest 5                    ; 4ECE
    snd_note E_3, 6               ; 4ED1
    snd_note E_3, 5               ; 4ED4
    snd_rest 6                    ; 4ED7
    snd_note E_3, 5               ; 4EDA
    snd_note G_4, 6               ; 4EDD
    snd_rest 5                    ; 4EE0
    snd_note G_4, 6               ; 4EE3
    snd_rest 5                    ; 4EE6
    snd_note D_3, 6               ; 4EE9
    snd_note D_3, 6               ; 4EEC
    snd_rest 5                    ; 4EEF
    snd_note D_3, 6               ; 4EF2
    snd_note F_4, 5               ; 4EF5
    snd_rest 6                    ; 4EF8
    snd_note F_4, 5               ; 4EFB
    snd_rest 6                    ; 4EFE
    snd_note C_3, 5               ; 4F01
    snd_note C_3, 6               ; 4F04
    snd_rest 5                    ; 4F07
    snd_note C_3, 6               ; 4F0A
    snd_note E_4, 5               ; 4F0D
    snd_rest 6                    ; 4F10
    snd_note E_4, 5               ; 4F13
    snd_rest 6                    ; 4F16
    snd_note D_3, 5               ; 4F19
    snd_note D_3, 6               ; 4F1C
    snd_rest 5                    ; 4F1F
    snd_note D_3, 6               ; 4F22
    snd_note F_4, 5               ; 4F25
    snd_rest 6                    ; 4F28
    snd_note F_4, 5               ; 4F2B
    snd_rest 6                    ; 4F2E
    snd_note E_3, 6               ; 4F31
    snd_note E_3, 5               ; 4F34
    snd_rest 6                    ; 4F37
    snd_note E_3, 5               ; 4F3A
    snd_note G_4, 6               ; 4F3D
    snd_rest 5                    ; 4F40
    snd_note G_4, 6               ; 4F43
    snd_rest 5                    ; 4F46
    snd_note F_3, 6               ; 4F49
    snd_note F_3, 5               ; 4F4C
    snd_rest 6                    ; 4F4F
    snd_note F_3, 5               ; 4F52
    snd_note A_4, 6               ; 4F55
    snd_rest 5                    ; 4F58
    snd_note A_4, 6               ; 4F5B
    snd_rest 5                    ; 4F5E
    snd_note C_3, 6               ; 4F61
    snd_note C_3, 5               ; 4F64
    snd_rest 6                    ; 4F67
    snd_note C_3, 5               ; 4F6A
    snd_note E_4, 6               ; 4F6D
    snd_rest 5                    ; 4F70
    snd_note E_4, 6               ; 4F73
    snd_rest 6                    ; 4F76
    snd_note D_3, 5               ; 4F79
    snd_note D_3, 6               ; 4F7C
    snd_rest 5                    ; 4F7F
    snd_note D_3, 6               ; 4F82
    snd_note F_4, 5               ; 4F85
    snd_rest 6                    ; 4F88
    snd_note F_4, 5               ; 4F8B
    snd_rest 6                    ; 4F8E
    snd_note E_3, 5               ; 4F91
    snd_note E_3, 6               ; 4F94
    snd_rest 5                    ; 4F97
    snd_note E_3, 6               ; 4F9A
    snd_note G_4, 5               ; 4F9D
    snd_rest 6                    ; 4FA0
    snd_note G_4, 5               ; 4FA3
    snd_rest 6                    ; 4FA6
    snd_note D_3, 5               ; 4FA9
    snd_note D_3, 6               ; 4FAC
    snd_rest 5                    ; 4FAF
    snd_note D_3, 6               ; 4FB2
    snd_note F_4, 5               ; 4FB5
    snd_rest 6                    ; 4FB8
    snd_note F_4, 6               ; 4FBB
    snd_rest 5                    ; 4FBE
    snd_note C_3, 6               ; 4FC1
    snd_note C_3, 5               ; 4FC4
    snd_rest 6                    ; 4FC7
    snd_note C_3, 5               ; 4FCA
    snd_note E_4, 6               ; 4FCD
    snd_rest 5                    ; 4FD0
    snd_note E_4, 6               ; 4FD3
    snd_rest 5                    ; 4FD6
    snd_note D_3, 6               ; 4FD9
    snd_note D_3, 5               ; 4FDC
    snd_rest 6                    ; 4FDF
    snd_note D_3, 5               ; 4FE2
    snd_note F_4, 6               ; 4FE5
    snd_rest 5                    ; 4FE8
    snd_note F_4, 6               ; 4FEB
    snd_rest 5                    ; 4FEE
    snd_note E_3, 6               ; 4FF1
    snd_note E_3, 5               ; 4FF4
    snd_rest 6                    ; 4FF7
    snd_note E_3, 5               ; 4FFA
    snd_note G_4, 6               ; 4FFD
    snd_rest 6                    ; 5000
    snd_note G_4, 5               ; 5003
    snd_rest 6                    ; 5006
    snd_note F_3, 5               ; 5009
    snd_note F_3, 6               ; 500C
    snd_rest 5                    ; 500F
    snd_note F_3, 6               ; 5012
    snd_note A_4, 5               ; 5015
    snd_rest 6                    ; 5018
    snd_note A_4, 5               ; 501B
    snd_rest 6                    ; 501E
    snd_note C_3, 5               ; 5021
    snd_note C_3, 6               ; 5024
    snd_rest 5                    ; 5027
    snd_note C_3, 6               ; 502A
    snd_note E_4, 5               ; 502D
    snd_rest 6                    ; 5030
    snd_note E_4, 5               ; 5033
    snd_rest 6                    ; 5036
    snd_note D_3, 5               ; 5039
    snd_note D_3, 6               ; 503C
    snd_rest 5                    ; 503F
    snd_note D_3, 6               ; 5042
    snd_note F_4, 6               ; 5045
    snd_rest 5                    ; 5048
    snd_note F_4, 6               ; 504B
    snd_rest 5                    ; 504E
    snd_note E_3, 6               ; 5051
    snd_note E_3, 5               ; 5054
    snd_rest 6                    ; 5057
    snd_note E_3, 5               ; 505A
    snd_note G_4, 6               ; 505D
    snd_rest 5                    ; 5060
    snd_note G_4, 6               ; 5063
    snd_rest 5                    ; 5066
    snd_note D_3, 6               ; 5069
    snd_note D_3, 5               ; 506C
    snd_rest 6                    ; 506F
    snd_note D_3, 5               ; 5072
    snd_note F_4, 6               ; 5075
    snd_rest 5                    ; 5078
    snd_note F_4, 6               ; 507B
    snd_rest 5                    ; 507E
    snd_note C_3, 6               ; 5081
    snd_note C_3, 5               ; 5084
    snd_rest 6                    ; 5087
    snd_note C_3, 5               ; 508A
    snd_note E_4, 6               ; 508D
    snd_rest 6                    ; 5090
    snd_note E_4, 5               ; 5093
    snd_rest 6                    ; 5096
    snd_note D_3, 5               ; 5099
    snd_note D_3, 6               ; 509C
    snd_rest 5                    ; 509F
    snd_note D_3, 6               ; 50A2
    snd_note F_4, 5               ; 50A5
    snd_rest 6                    ; 50A8
    snd_note F_4, 5               ; 50AB
    snd_rest 6                    ; 50AE
    snd_note E_3, 5               ; 50B1
    snd_note E_3, 6               ; 50B4
    snd_rest 5                    ; 50B7
    snd_note E_3, 6               ; 50BA
    snd_note G_4, 5               ; 50BD
    snd_rest 6                    ; 50C0
    snd_note G_4, 5               ; 50C3
    snd_rest 6                    ; 50C6
    snd_note F_3, 5               ; 50C9
    snd_note F_3, 6               ; 50CC
    snd_rest 5                    ; 50CF
    snd_note F_3, 6               ; 50D2
    snd_note A_4, 6               ; 50D5
    snd_rest 5                    ; 50D8
    snd_note A_4, 6               ; 50DB
    snd_rest 5                    ; 50DE
    snd_note C_3, 6               ; 50E1
    snd_note C_3, 5               ; 50E4
    snd_rest 6                    ; 50E7
    snd_note C_3, 5               ; 50EA
    snd_note E_4, 6               ; 50ED
    snd_rest 5                    ; 50F0
    snd_note E_4, 6               ; 50F3
    snd_rest 5                    ; 50F6
    snd_note D_3, 6               ; 50F9
    snd_note D_3, 5               ; 50FC
    snd_rest 6                    ; 50FF
    snd_note D_3, 5               ; 5102
    snd_note F_4, 6               ; 5105
    snd_rest 5                    ; 5108
    snd_note F_4, 6               ; 510B
    snd_rest 5                    ; 510E
    snd_note E_3, 6               ; 5111
    snd_note E_3, 5               ; 5114
    snd_rest 6                    ; 5117
    snd_note E_3, 6               ; 511A
    snd_note G_4, 5               ; 511D
    snd_rest 6                    ; 5120
    snd_note G_4, 5               ; 5123
    snd_rest 6                    ; 5126
    snd_note D_3, 5               ; 5129
    snd_note D_3, 6               ; 512C
    snd_rest 5                    ; 512F
    snd_note D_3, 6               ; 5132
    snd_note F_4, 5               ; 5135
    snd_rest 6                    ; 5138
    snd_note F_4, 5               ; 513B
    snd_rest 6                    ; 513E
    snd_note C_3, 5               ; 5141
    snd_note C_3, 6               ; 5144
    snd_rest 5                    ; 5147
    snd_note C_3, 6               ; 514A
    snd_note E_4, 5               ; 514D
    snd_rest 6                    ; 5150
    snd_note E_4, 5               ; 5153
    snd_rest 6                    ; 5156
    snd_note D_3, 5               ; 5159
    snd_note D_3, 6               ; 515C
    snd_rest 6                    ; 515F
    snd_note D_3, 5               ; 5162
    snd_note F_4, 6               ; 5165
    snd_rest 5                    ; 5168
    snd_note F_4, 6               ; 516B
    snd_rest 5                    ; 516E
    snd_note E_3, 6               ; 5171
    snd_note E_3, 5               ; 5174
    snd_rest 6                    ; 5177
    snd_note E_3, 5               ; 517A
    snd_note G_4, 6               ; 517D
    snd_rest 5                    ; 5180
    snd_note G_4, 6               ; 5183
    snd_rest 5                    ; 5186
    snd_note F_3, 6               ; 5189
    snd_note F_3, 5               ; 518C
    snd_rest 6                    ; 518F
    snd_note F_3, 5               ; 5192
    snd_note A_4, 6               ; 5195
    snd_rest 5                    ; 5198
    snd_note A_4, 6               ; 519B
    snd_rest 5                    ; 519E
    snd_note C_5, 6               ; 51A1
    snd_rest 19                   ; 51A4
    snd_note E_5, 5               ; 51A7
    snd_rest 6                    ; 51AA
    snd_note B_4, 5               ; 51AD
    snd_rest 19                   ; 51B0
    snd_note D_5, 5               ; 51B3
    snd_rest 19                   ; 51B6
    snd_note A_4, 5               ; 51B9
    snd_rest 19                   ; 51BC
    snd_note C_5, 5               ; 51BF
    snd_rest 19                   ; 51C2
    snd_note G_4, 5               ; 51C5
    snd_rest 19                   ; 51C8
    snd_note G_4, 6               ; 51CB
    snd_rest 5                    ; 51CE
    snd_note A_4, 6               ; 51D1
    snd_rest 5                    ; 51D4
    snd_note G_4, 6               ; 51D7
    snd_rest 5                    ; 51DA
    snd_note C_5, 6               ; 51DD
    snd_rest 18                   ; 51E0
    snd_note E_5, 6               ; 51E3
    snd_rest 5                    ; 51E6
    snd_note B_4, 6               ; 51E9
    snd_rest 18                   ; 51EC
    snd_note D_5, 6               ; 51EF
    snd_rest 18                   ; 51F2
    snd_note A_4, 6               ; 51F5
    snd_rest 19                   ; 51F8
    snd_note A_6, 5               ; 51FB
    snd_rest 5                    ; 51FE
    snd_note A_6, 6               ; 5201
    snd_rest 6                    ; 5204
    snd_note G_6, 5               ; 5207
    snd_rest 5                    ; 520A
    snd_note G_6, 6               ; 520D
    snd_rest 6                    ; 5210
    snd_note G_4, 5               ; 5213
    snd_rest 6                    ; 5216
    snd_note A_4, 5               ; 5219
    snd_rest 6                    ; 521C
    snd_note B_4, 5               ; 521F
    snd_rest 6                    ; 5222
    snd_note C_5, 5               ; 5225
    snd_rest 19                   ; 5228
    snd_note E_5, 5               ; 522B
    snd_rest 6                    ; 522E
    snd_note B_4, 6               ; 5231
    snd_rest 18                   ; 5234
    snd_note D_5, 6               ; 5237
    snd_rest 18                   ; 523A
    snd_note A_4, 6               ; 523D
    snd_rest 18                   ; 5240
    snd_note C_5, 6               ; 5243
    snd_rest 18                   ; 5246
    snd_note G_4, 6               ; 5249
    snd_rest 18                   ; 524C
    snd_note G_4, 6               ; 524F
    snd_rest 5                    ; 5252
    snd_note B_4, 6               ; 5255
    snd_rest 6                    ; 5258
    snd_note A_4, 5               ; 525B
    snd_rest 6                    ; 525E
    snd_note C_5, 5               ; 5261
    snd_rest 19                   ; 5264
    snd_note E_5, 5               ; 5267
    snd_rest 6                    ; 526A
    snd_note B_4, 5               ; 526D
    snd_rest 19                   ; 5270
    snd_note D_5, 5               ; 5273
    snd_rest 19                   ; 5276
    snd_note A_4, 5               ; 5279
    snd_rest 32                   ; 527C
    snd_note B_4, 6               ; 527F
    snd_rest 18                   ; 5282
    snd_note C_5, 6               ; 5285
    snd_rest 18                   ; 5288
    snd_note D_5, 6               ; 528B
    snd_rest 18                   ; 528E
    snd_note C_5, 6               ; 5291
    snd_rest 18                   ; 5294
    snd_note E_5, 6               ; 5297
    snd_rest 5                    ; 529A
    snd_note B_4, 6               ; 529D
    snd_rest 18                   ; 52A0
    snd_note D_5, 6               ; 52A3
    snd_rest 19                   ; 52A6
    snd_note A_4, 5               ; 52A9
    snd_rest 19                   ; 52AC
    snd_note C_5, 5               ; 52AF
    snd_rest 19                   ; 52B2
    snd_note G_4, 5               ; 52B5
    snd_rest 19                   ; 52B8
    snd_note G_4, 5               ; 52BB
    snd_rest 6                    ; 52BE
    snd_note A_4, 5               ; 52C1
    snd_rest 6                    ; 52C4
    snd_note G_4, 5               ; 52C7
    snd_rest 6                    ; 52CA
    snd_note C_5, 5               ; 52CD
    snd_rest 19                   ; 52D0
    snd_note E_5, 6               ; 52D3
    snd_rest 5                    ; 52D6
    snd_note B_4, 6               ; 52D9
    snd_rest 15                   ; 52DC
    snd_note D_5, 6               ; 52DF
    snd_rest 18                   ; 52E2
    snd_note A_4, 6               ; 52E5
    snd_rest 18                   ; 52E8
    snd_note A_6, 6               ; 52EB
    snd_rest 5                    ; 52EE
    snd_note A_6, 6               ; 52F1
    snd_rest 6                    ; 52F4
    snd_note G_6, 5               ; 52F7
    snd_rest 5                    ; 52FA
    snd_note G_6, 5               ; 52FD
    snd_rest 6                    ; 5300
    snd_note G_4, 6               ; 5303
    snd_rest 6                    ; 5306
    snd_note A_4, 5               ; 5309
    snd_rest 6                    ; 530C
    snd_note B_4, 5               ; 530F
    snd_rest 6                    ; 5312
    snd_note C_5, 5               ; 5315
    snd_rest 19                   ; 5318
    snd_note E_5, 5               ; 531B
    snd_rest 6                    ; 531E
    snd_note B_4, 5               ; 5321
    snd_rest 19                   ; 5324
    snd_note D_5, 5               ; 5327
    snd_rest 19                   ; 532A
    snd_note A_4, 5               ; 532D
    snd_rest 19                   ; 5330
    snd_note C_5, 6               ; 5333
    snd_rest 18                   ; 5336
    snd_note G_4, 6               ; 5339
    snd_rest 18                   ; 533C
    snd_note G_4, 6               ; 533F
    snd_rest 5                    ; 5342
    snd_note B_4, 6               ; 5345
    snd_rest 5                    ; 5348
    snd_note A_4, 6               ; 534B
    snd_rest 5                    ; 534E
    snd_note C_5, 6               ; 5351
    snd_rest 18                   ; 5354
    snd_note E_5, 6               ; 5357
    snd_rest 5                    ; 535A
    snd_note B_4, 6               ; 535D
    snd_rest 19                   ; 5360
    snd_note D_5, 5               ; 5363
    snd_rest 19                   ; 5366
    snd_note A_4, 5               ; 5369
    snd_rest 32                   ; 536C
    snd_note B_4, 5               ; 536F
    snd_rest 19                   ; 5372
    snd_note C_5, 5               ; 5375
    snd_rest 19                   ; 5378
    snd_note D_5, 5               ; 537B
    snd_rest 19                   ; 537E
    snd_note C_3, 6               ; 5381
    snd_note C_3, 5               ; 5384
    snd_rest 6                    ; 5387
    snd_note C_3, 5               ; 538A
    snd_note E_4, 6               ; 538D
    snd_rest 5                    ; 5390
    snd_note E_4, 6               ; 5393
    snd_rest 5                    ; 5396
    snd_note D_3, 6               ; 5399
    snd_note D_3, 5               ; 539C
    snd_rest 6                    ; 539F
    snd_note D_3, 5               ; 53A2
    snd_note F_4, 6               ; 53A5
    snd_rest 5                    ; 53A8
    snd_note F_4, 6               ; 53AB
    snd_rest 5                    ; 53AE
    snd_note E_3, 6               ; 53B1
    snd_note E_3, 5               ; 53B4
    snd_rest 6                    ; 53B7
    snd_note E_3, 5               ; 53BA
    snd_note G_4, 6               ; 53BD
    snd_rest 5                    ; 53C0
    snd_note G_4, 6               ; 53C3
    snd_rest 6                    ; 53C6
    snd_note D_3, 5               ; 53C9
    snd_note D_3, 6               ; 53CC
    snd_rest 5                    ; 53CF
    snd_note D_3, 6               ; 53D2
    snd_note F_4, 5               ; 53D5
    snd_rest 6                    ; 53D8
    snd_note F_4, 5               ; 53DB
    snd_rest 6                    ; 53DE
    snd_note C_3, 5               ; 53E1
    snd_note C_3, 6               ; 53E4
    snd_rest 5                    ; 53E7
    snd_note C_3, 6               ; 53EA
    snd_note E_4, 5               ; 53ED
    snd_rest 6                    ; 53F0
    snd_note E_4, 5               ; 53F3
    snd_rest 6                    ; 53F6
    snd_note D_3, 5               ; 53F9
    snd_note D_3, 6               ; 53FC
    snd_rest 5                    ; 53FF
    snd_note D_3, 6               ; 5402
    snd_note F_4, 5               ; 5405
    snd_rest 6                    ; 5408
    snd_note F_4, 6               ; 540B
    snd_rest 5                    ; 540E
    snd_note E_3, 6               ; 5411
    snd_note E_3, 5               ; 5414
    snd_rest 6                    ; 5417
    snd_note E_3, 5               ; 541A
    snd_note G_4, 6               ; 541D
    snd_rest 5                    ; 5420
    snd_note G_4, 6               ; 5423
    snd_rest 5                    ; 5426
    snd_note F_3, 6               ; 5429
    snd_note F_3, 5               ; 542C
    snd_rest 6                    ; 542F
    snd_note F_3, 5               ; 5432
    snd_note A_4, 6               ; 5435
    snd_rest 5                    ; 5438
    snd_note A_4, 6               ; 543B
    snd_rest 5                    ; 543E
    snd_note C_3, 6               ; 5441
    snd_note C_3, 5               ; 5444
    snd_rest 6                    ; 5447
    snd_note C_3, 5               ; 544A
    snd_note E_4, 6               ; 544D
    snd_rest 6                    ; 5450
    snd_note E_4, 5               ; 5453
    snd_rest 6                    ; 5456
    snd_note D_3, 5               ; 5459
    snd_note D_3, 6               ; 545C
    snd_rest 5                    ; 545F
    snd_note D_3, 6               ; 5462
    snd_note F_4, 5               ; 5465
    snd_rest 6                    ; 5468
    snd_note F_4, 5               ; 546B
    snd_rest 6                    ; 546E
    snd_note E_3, 5               ; 5471
    snd_note E_3, 6               ; 5474
    snd_rest 5                    ; 5477
    snd_note E_3, 6               ; 547A
    snd_note G_4, 5               ; 547D
    snd_rest 6                    ; 5480
    snd_note G_4, 5               ; 5483
    snd_rest 6                    ; 5486
    snd_note D_3, 5               ; 5489
    snd_note D_3, 6               ; 548C
    snd_rest 5                    ; 548F
    snd_note D_3, 6               ; 5492
    snd_note F_4, 6               ; 5495
    snd_rest 5                    ; 5498
    snd_note F_4, 6               ; 549B
    snd_rest 5                    ; 549E
    snd_note C_3, 6               ; 54A1
    snd_note C_3, 5               ; 54A4
    snd_rest 6                    ; 54A7
    snd_note C_3, 5               ; 54AA
    snd_note E_4, 6               ; 54AD
    snd_rest 5                    ; 54B0
    snd_note E_4, 6               ; 54B3
    snd_rest 5                    ; 54B6
    snd_note D_3, 6               ; 54B9
    snd_note D_3, 5               ; 54BC
    snd_rest 6                    ; 54BF
    snd_note D_3, 5               ; 54C2
    snd_note F_4, 6               ; 54C5
    snd_rest 5                    ; 54C8
    snd_note F_4, 6               ; 54CB
    snd_rest 5                    ; 54CE
    snd_note E_3, 6               ; 54D1
    snd_note E_3, 5               ; 54D4
    snd_rest 6                    ; 54D7
    snd_note E_3, 6               ; 54DA
    snd_note G_4, 5               ; 54DD
    snd_rest 6                    ; 54E0
    snd_note G_4, 5               ; 54E3
    snd_rest 6                    ; 54E6
    snd_note F_3, 5               ; 54E9
    snd_note F_3, 6               ; 54EC
    snd_rest 5                    ; 54EF
    snd_note F_3, 6               ; 54F2
    snd_note A_4, 5               ; 54F5
    snd_rest 6                    ; 54F8
    snd_note A_4, 5               ; 54FB
    snd_rest 6                    ; 54FE
    snd_note Ds3, 5               ; 5501
    snd_note Ds3, 6               ; 5504
    snd_rest 5                    ; 5507
    snd_note Ds3, 6               ; 550A
    snd_note G_4, 5               ; 550D
    snd_rest 6                    ; 5510
    snd_note G_4, 5               ; 5513
    snd_rest 6                    ; 5516
    snd_note F_3, 5               ; 5519
    snd_note F_3, 6               ; 551C
    snd_rest 6                    ; 551F
    snd_note F_3, 5               ; 5522
    snd_note Gs4, 6               ; 5525
    snd_rest 5                    ; 5528
    snd_note Gs4, 6               ; 552B
    snd_rest 5                    ; 552E
    snd_note G_3, 6               ; 5531
    snd_note G_3, 5               ; 5534
    snd_rest 6                    ; 5537
    snd_note G_3, 5               ; 553A
    snd_note As4, 6               ; 553D
    snd_rest 5                    ; 5540
    snd_note As4, 6               ; 5543
    snd_rest 5                    ; 5546
    snd_note F_3, 6               ; 5549
    snd_note F_3, 5               ; 554C
    snd_rest 6                    ; 554F
    snd_note F_3, 5               ; 5552
    snd_note Gs4, 6               ; 5555
    snd_rest 5                    ; 5558
    snd_note Gs4, 6               ; 555B
    snd_rest 5                    ; 555E
    snd_note Ds3, 6               ; 5561
    snd_note Ds3, 6               ; 5564
    snd_rest 5                    ; 5567
    snd_note Ds3, 6               ; 556A
    snd_note G_4, 5               ; 556D
    snd_rest 6                    ; 5570
    snd_note G_4, 5               ; 5573
    snd_rest 6                    ; 5576
    snd_note F_3, 5               ; 5579
    snd_note F_3, 6               ; 557C
    snd_rest 5                    ; 557F
    snd_note F_3, 6               ; 5582
    snd_note Gs4, 5               ; 5585
    snd_rest 6                    ; 5588
    snd_note Gs4, 5               ; 558B
    snd_rest 6                    ; 558E
    snd_note G_3, 5               ; 5591
    snd_note G_3, 6               ; 5594
    snd_rest 5                    ; 5597
    snd_note G_3, 6               ; 559A
    snd_note As4, 5               ; 559D
    snd_rest 6                    ; 55A0
    snd_note As4, 5               ; 55A3
    snd_rest 6                    ; 55A6
    snd_note Gs3, 5               ; 55A9
    snd_note Gs3, 6               ; 55AC
    snd_rest 6                    ; 55AF
    snd_note Gs3, 5               ; 55B2
    snd_note C_5, 6               ; 55B5
    snd_rest 5                    ; 55B8
    snd_note C_5, 6               ; 55BB
    snd_rest 5                    ; 55BE
    snd_note Ds3, 6               ; 55C1
    snd_note Ds3, 5               ; 55C4
    snd_rest 6                    ; 55C7
    snd_note Ds3, 5               ; 55CA
    snd_note G_4, 6               ; 55CD
    snd_rest 5                    ; 55D0
    snd_note G_4, 6               ; 55D3
    snd_rest 5                    ; 55D6
    snd_note F_3, 6               ; 55D9
    snd_note F_3, 5               ; 55DC
    snd_rest 6                    ; 55DF
    snd_note F_3, 5               ; 55E2
    snd_note Gs4, 6               ; 55E5
    snd_rest 5                    ; 55E8
    snd_note Gs4, 6               ; 55EB
    snd_rest 5                    ; 55EE
    snd_note G_3, 6               ; 55F1
    snd_note G_3, 6               ; 55F4
    snd_rest 5                    ; 55F7
    snd_note G_3, 6               ; 55FA
    snd_note As4, 5               ; 55FD
    snd_rest 6                    ; 5600
    snd_note As4, 5               ; 5603
    snd_rest 6                    ; 5606
    snd_note F_3, 5               ; 5609
    snd_note F_3, 6               ; 560C
    snd_rest 5                    ; 560F
    snd_note F_3, 6               ; 5612
    snd_note Gs4, 5               ; 5615
    snd_rest 6                    ; 5618
    snd_note Gs4, 5               ; 561B
    snd_rest 6                    ; 561E
    snd_note Ds3, 5               ; 5621
    snd_note Ds3, 6               ; 5624
    snd_rest 5                    ; 5627
    snd_note Ds3, 6               ; 562A
    snd_note G_4, 5               ; 562D
    snd_rest 6                    ; 5630
    snd_note G_4, 5               ; 5633
    snd_rest 6                    ; 5636
    snd_note F_3, 6               ; 5639
    snd_note F_3, 5               ; 563C
    snd_rest 6                    ; 563F
    snd_note F_3, 5               ; 5642
    snd_note Gs4, 6               ; 5645
    snd_rest 5                    ; 5648
    snd_note Gs4, 6               ; 564B
    snd_rest 5                    ; 564E
    snd_note G_3, 6               ; 5651
    snd_note G_3, 5               ; 5654
    snd_rest 6                    ; 5657
    snd_note G_3, 5               ; 565A
    snd_note As4, 6               ; 565D
    snd_rest 5                    ; 5660
    snd_note As4, 6               ; 5663
    snd_rest 5                    ; 5666
    snd_note Gs3, 6               ; 5669
    snd_note Gs3, 5               ; 566C
    snd_rest 6                    ; 566F
    snd_note Gs3, 5               ; 5672
    snd_note C_5, 6               ; 5675
    snd_rest 5                    ; 5678
    snd_note C_5, 6               ; 567B
    snd_rest 6                    ; 567E
    snd_note C_4, 5               ; 5681
    snd_note C_4, 6               ; 5684
    snd_rest 5                    ; 5687
    snd_note C_4, 6               ; 568A
    snd_note E_5, 5               ; 568D
    snd_rest 6                    ; 5690
    snd_note E_5, 5               ; 5693
    snd_rest 6                    ; 5696
    snd_note D_4, 5               ; 5699
    snd_note D_4, 6               ; 569C
    snd_rest 5                    ; 569F
    snd_note D_4, 6               ; 56A2
    snd_note F_5, 5               ; 56A5
    snd_rest 6                    ; 56A8
    snd_note F_5, 5               ; 56AB
    snd_rest 6                    ; 56AE
    snd_note E_4, 5               ; 56B1
    snd_note E_4, 6               ; 56B4
    snd_rest 5                    ; 56B7
    snd_note E_4, 6               ; 56BA
    snd_note G_5, 5               ; 56BD
    snd_rest 6                    ; 56C0
    snd_note G_5, 6               ; 56C3
    snd_rest 5                    ; 56C6
    snd_note D_4, 6               ; 56C9
    snd_note D_4, 5               ; 56CC
    snd_rest 6                    ; 56CF
    snd_note D_4, 5               ; 56D2
    snd_note F_5, 6               ; 56D5
    snd_rest 5                    ; 56D8
    snd_note F_5, 6               ; 56DB
    snd_rest 5                    ; 56DE
    snd_note C_4, 6               ; 56E1
    snd_note C_4, 5               ; 56E4
    snd_rest 6                    ; 56E7
    snd_note C_4, 5               ; 56EA
    snd_note E_5, 6               ; 56ED
    snd_rest 5                    ; 56F0
    snd_note E_5, 6               ; 56F3
    snd_rest 5                    ; 56F6
    snd_note D_4, 6               ; 56F9
    snd_note D_4, 5               ; 56FC
    snd_rest 6                    ; 56FF
    snd_note D_4, 5               ; 5702
    snd_note F_5, 6               ; 5705
    snd_rest 6                    ; 5708
    snd_note F_5, 5               ; 570B
    snd_rest 6                    ; 570E
    snd_note E_4, 5               ; 5711
    snd_note E_4, 6               ; 5714
    snd_rest 5                    ; 5717
    snd_note E_4, 6               ; 571A
    snd_note G_5, 5               ; 571D
    snd_rest 6                    ; 5720
    snd_note G_5, 5               ; 5723
    snd_rest 6                    ; 5726
    snd_note F_4, 5               ; 5729
    snd_note F_4, 6               ; 572C
    snd_rest 5                    ; 572F
    snd_note F_4, 6               ; 5732
    snd_note A_5, 5               ; 5735
    snd_rest 6                    ; 5738
    snd_note A_5, 5               ; 573B
    snd_rest 6                    ; 573E
    snd_note C_4, 5               ; 5741
    snd_note C_4, 6               ; 5744
    snd_rest 5                    ; 5747
    snd_note C_4, 6               ; 574A
    snd_note E_5, 6               ; 574D
    snd_rest 5                    ; 5750
    snd_note E_5, 6               ; 5753
    snd_rest 5                    ; 5756
    snd_note D_4, 6               ; 5759
    snd_note D_4, 5               ; 575C
    snd_rest 6                    ; 575F
    snd_note D_4, 5               ; 5762
    snd_note F_5, 6               ; 5765
    snd_rest 5                    ; 5768
    snd_note F_5, 6               ; 576B
    snd_rest 5                    ; 576E
    snd_note E_4, 6               ; 5771
    snd_note E_4, 5               ; 5774
    snd_rest 6                    ; 5777
    snd_note E_4, 5               ; 577A
    snd_note G_5, 6               ; 577D
    snd_rest 5                    ; 5780
    snd_note G_5, 6               ; 5783
    snd_rest 5                    ; 5786
    snd_note D_4, 6               ; 5789
    snd_note D_4, 5               ; 578C
    snd_rest 6                    ; 578F
    snd_note D_4, 6               ; 5792
    snd_note F_5, 5               ; 5795
    snd_rest 6                    ; 5798
    snd_note F_5, 5               ; 579B
    snd_rest 6                    ; 579E
    snd_note C_4, 5               ; 57A1
    snd_note C_4, 6               ; 57A4
    snd_rest 5                    ; 57A7
    snd_note C_4, 6               ; 57AA
    snd_note E_5, 5               ; 57AD
    snd_rest 6                    ; 57B0
    snd_note E_5, 5               ; 57B3
    snd_rest 6                    ; 57B6
    snd_note D_4, 5               ; 57B9
    snd_note D_4, 6               ; 57BC
    snd_rest 5                    ; 57BF
    snd_note D_4, 6               ; 57C2
    snd_note F_5, 5               ; 57C5
    snd_rest 6                    ; 57C8
    snd_note F_5, 5               ; 57CB
    snd_rest 6                    ; 57CE
    snd_note E_4, 5               ; 57D1
    snd_note E_4, 6               ; 57D4
    snd_rest 6                    ; 57D7
    snd_note E_4, 5               ; 57DA
    snd_note G_5, 6               ; 57DD
    snd_rest 5                    ; 57E0
    snd_note G_5, 6               ; 57E3
    snd_rest 5                    ; 57E6
    snd_note F_4, 6               ; 57E9
    snd_note F_4, 5               ; 57EC
    snd_rest 6                    ; 57EF
    snd_note F_4, 5               ; 57F2
    snd_note A_5, 6               ; 57F5
    snd_rest 5                    ; 57F8
    snd_note A_5, 6               ; 57FB
    snd_rest 5                    ; 57FE
    snd_end $49                   ; 5801
    db $05                        ; 5803  length byte of the last snd_end
    db $03, $49                    ; 5804  2 stray bytes before Song3_Ch3

; Song 3, channel 3: a bass line for the wave channel (one octave below the names).
; Never heard: the driver reads it from $584D instead (MusicSetup bug), in 4-byte steps.
Song3_Ch3:: ; $5806
    snd_delay 255                 ; 5806
    snd_wait $00, 255             ; 5807
    snd_wait $00, 255             ; 580A
    snd_wait $00, 73              ; 580D
    snd_note C_2, 13              ; 5810
    snd_rest 24                   ; 5813
    snd_note C_2, 12              ; 5816
    snd_rest 117                  ; 5819
    snd_note E_2, 8               ; 581C
    snd_rest 16                   ; 581F
    snd_note F_2, 7               ; 5822
    snd_rest 4                    ; 5825
    snd_note C_2, 14              ; 5828
    snd_rest 10                   ; 582B
    snd_note C_2, 12              ; 582E
    snd_rest 90                   ; 5831
    snd_note E_2, 5               ; 5834
    snd_rest 6                    ; 5837
    snd_note E_2, 7               ; 583A
    snd_rest 17                   ; 583D
    snd_note F_2, 7               ; 5840
    snd_rest 17                   ; 5843
    snd_note F_2, 6               ; 5846
    snd_rest 5                    ; 5849
    snd_note C_2, 11              ; 584C
    snd_rest 14                   ; 584F
    snd_note C_2, 11              ; 5852
    snd_rest 91                   ; 5855
    snd_note E_2, 5               ; 5858
    snd_rest 6                    ; 585B
    snd_note E_2, 8               ; 585E
    snd_rest 16                   ; 5861
    snd_note F_2, 7               ; 5864
    snd_rest 17                   ; 5867
    snd_note F_2, 7               ; 586A
    snd_rest 4                    ; 586D
    snd_note C_2, 12              ; 5870
    snd_rest 12                   ; 5873
    snd_note C_2, 13              ; 5876
    snd_rest 90                   ; 5879
    snd_note E_2, 4               ; 587C
    snd_rest 7                    ; 587F
    snd_note E_2, 8               ; 5882
    snd_rest 16                   ; 5885
    snd_note F_2, 8               ; 5888
    snd_rest 16                   ; 588B
    snd_note G_2, 8               ; 588E
    snd_rest 255                  ; 5891
    snd_wait $00, 255             ; 5894
    snd_wait $00, 255             ; 5897
    snd_wait $00, 73              ; 589A
    snd_note C_2, 5               ; 589D
    snd_rest 19                   ; 58A0
    snd_note C_2, 5               ; 58A3
    snd_rest 175                  ; 58A6
    snd_note C_2, 6               ; 58A9
    snd_rest 18                   ; 58AC
    snd_note C_2, 6               ; 58AF
    snd_rest 175                  ; 58B2
    snd_note C_2, 5               ; 58B5
    snd_rest 19                   ; 58B8
    snd_note C_2, 6               ; 58BB
    snd_rest 175                  ; 58BE
    snd_note C_2, 5               ; 58C1
    snd_rest 19                   ; 58C4
    snd_note C_2, 5               ; 58C7
    snd_rest 149                  ; 58CA
    snd_note C_2, 6               ; 58CD
    snd_rest 18                   ; 58D0
    snd_note C_2, 6               ; 58D3
    snd_rest 18                   ; 58D6
    snd_note C_2, 6               ; 58D9
    snd_rest 175                  ; 58DC
    snd_note C_2, 6               ; 58DF
    snd_rest 18                   ; 58E2
    snd_note C_2, 6               ; 58E5
    snd_rest 172                  ; 58E8
    snd_note C_2, 5               ; 58EB
    snd_rest 19                   ; 58EE
    snd_note C_2, 5               ; 58F1
    snd_rest 175                  ; 58F4
    snd_note C_2, 6               ; 58F7
    snd_rest 19                   ; 58FA
    snd_note C_2, 5               ; 58FD
    snd_rest 149                  ; 5900
    snd_note C_2, 6               ; 5903
    snd_rest 18                   ; 5906
    snd_note C_2, 13              ; 5909
    snd_rest 24                   ; 590C
    snd_note C_2, 12              ; 590F
    snd_rest 117                  ; 5912
    snd_note E_2, 8               ; 5915
    snd_rest 16                   ; 5918
    snd_note F_2, 8               ; 591B
    snd_rest 3                    ; 591E
    snd_note C_2, 14              ; 5921
    snd_rest 10                   ; 5924
    snd_note C_2, 12              ; 5927
    snd_rest 90                   ; 592A
    snd_note E_2, 5               ; 592D
    snd_rest 6                    ; 5930
    snd_note E_2, 7               ; 5933
    snd_rest 17                   ; 5936
    snd_note F_2, 7               ; 5939
    snd_rest 17                   ; 593C
    snd_note F_2, 6               ; 593F
    snd_rest 5                    ; 5942
    snd_note C_2, 11              ; 5945
    snd_rest 14                   ; 5948
    snd_note C_2, 11              ; 594B
    snd_rest 91                   ; 594E
    snd_note E_2, 5               ; 5951
    snd_rest 6                    ; 5954
    snd_note E_2, 8               ; 5957
    snd_rest 16                   ; 595A
    snd_note F_2, 7               ; 595D
    snd_rest 17                   ; 5960
    snd_note F_2, 7               ; 5963
    snd_rest 4                    ; 5966
    snd_note C_2, 12              ; 5969
    snd_rest 12                   ; 596C
    snd_note C_2, 13              ; 596F
    snd_rest 90                   ; 5972
    snd_note E_2, 4               ; 5975
    snd_rest 7                    ; 5978
    snd_note E_2, 8               ; 597B
    snd_rest 16                   ; 597E
    snd_note F_2, 8               ; 5981
    snd_rest 16                   ; 5984
    snd_note G_2, 8               ; 5987
    snd_rest 3                    ; 598A
    snd_note Ds2, 13              ; 598D
    snd_rest 24                   ; 5990
    snd_note Ds2, 12              ; 5993
    snd_rest 116                  ; 5996
    snd_note G_2, 9               ; 5999
    snd_rest 16                   ; 599C
    snd_note Gs2, 7               ; 599F
    snd_rest 4                    ; 59A2
    snd_note Ds2, 14              ; 59A5
    snd_rest 10                   ; 59A8
    snd_note Ds2, 12              ; 59AB
    snd_rest 90                   ; 59AE
    snd_note G_2, 5               ; 59B1
    snd_rest 6                    ; 59B4
    snd_note G_2, 7               ; 59B7
    snd_rest 17                   ; 59BA
    snd_note Gs2, 7               ; 59BD
    snd_rest 17                   ; 59C0
    snd_note Gs2, 6               ; 59C3
    snd_rest 5                    ; 59C6
    snd_note Ds2, 11              ; 59C9
    snd_rest 13                   ; 59CC
    snd_note Ds2, 12              ; 59CF
    snd_rest 91                   ; 59D2
    snd_note G_2, 5               ; 59D5
    snd_rest 6                    ; 59D8
    snd_note G_2, 8               ; 59DB
    snd_rest 16                   ; 59DE
    snd_note Gs2, 7               ; 59E1
    snd_rest 17                   ; 59E4
    snd_note Gs2, 7               ; 59E7
    snd_rest 4                    ; 59EA
    snd_note Ds2, 11              ; 59ED
    snd_rest 13                   ; 59F0
    snd_note Ds2, 13              ; 59F3
    snd_rest 89                   ; 59F6
    snd_note G_2, 5               ; 59F9
    snd_rest 6                    ; 59FC
    snd_note G_2, 9               ; 59FF
    snd_rest 15                   ; 5A02
    snd_note Gs2, 9               ; 5A05
    snd_rest 16                   ; 5A08
    snd_note As2, 7               ; 5A0B
    snd_rest 4                    ; 5A0E
    snd_note C_2, 13              ; 5A11
    snd_rest 24                   ; 5A14
    snd_note C_2, 12              ; 5A17
    snd_rest 116                  ; 5A1A
    snd_note E_2, 8               ; 5A1D
    snd_rest 16                   ; 5A20
    snd_note F_2, 8               ; 5A23
    snd_rest 3                    ; 5A26
    snd_note C_2, 15              ; 5A29
    snd_rest 9                    ; 5A2C
    snd_note C_2, 13              ; 5A2F
    snd_rest 90                   ; 5A32
    snd_note E_2, 5               ; 5A35
    snd_rest 6                    ; 5A38
    snd_note E_2, 7               ; 5A3B
    snd_rest 17                   ; 5A3E
    snd_note F_2, 6               ; 5A41
    snd_rest 18                   ; 5A44
    snd_note F_2, 6               ; 5A47
    snd_rest 5                    ; 5A4A
    snd_note C_2, 11              ; 5A4D
    snd_rest 13                   ; 5A50
    snd_note C_2, 11              ; 5A53
    snd_rest 91                   ; 5A56
    snd_note E_2, 6               ; 5A59
    snd_rest 5                    ; 5A5C
    snd_note E_2, 9               ; 5A5F
    snd_rest 16                   ; 5A62
    snd_note F_2, 7               ; 5A65
    snd_rest 17                   ; 5A68
    snd_note F_2, 7               ; 5A6B
    snd_rest 4                    ; 5A6E
    snd_note C_2, 11              ; 5A71
    snd_rest 13                   ; 5A74
    snd_note C_2, 13              ; 5A77
    snd_rest 89                   ; 5A7A
    snd_note E_2, 5               ; 5A7D
    snd_rest 6                    ; 5A80
    snd_note E_2, 8               ; 5A83
    snd_rest 16                   ; 5A86
    snd_note F_2, 8               ; 5A89
    snd_rest 16                   ; 5A8C
    snd_note G_2, 8               ; 5A8F
    snd_rest 3                    ; 5A92
    snd_end $49                   ; 5A95

; Song 3, channel 4 (drums): no pointer to it anywhere
; (unreferenced stream) $5A97
    snd_delay 0                   ; 5A97
    snd_end $00                   ; 5A98

; Song 2, channel 1
Song2_Ch1:: ; $5A9A
    snd_delay 0                   ; 5A9A
    snd_duty $80, 0               ; 5A9B
    snd_env $C2, 0                ; 5A9E
    snd_note C_3, 19              ; 5AA1
    snd_rest 2                    ; 5AA4
    snd_note C_4, 4               ; 5AA7
    snd_rest 5                    ; 5AAA
    snd_note C_4, 4               ; 5AAD
    snd_rest 6                    ; 5AB0
    snd_note E_3, 17              ; 5AB3
    snd_rest 4                    ; 5AB6
    snd_note E_4, 3               ; 5AB9
    snd_rest 6                    ; 5ABC
    snd_note E_4, 3               ; 5ABF
    snd_rest 6                    ; 5AC2
    snd_note F_3, 20              ; 5AC5
    snd_rest 1                    ; 5AC8
    snd_note F_4, 4               ; 5ACB
    snd_rest 5                    ; 5ACE
    snd_note F_4, 4               ; 5AD1
    snd_rest 17                   ; 5AD4
    snd_note G_4, 4               ; 5AD7
    snd_rest 17                   ; 5ADA
    snd_note F_4, 3               ; 5ADD
    snd_rest 6                    ; 5AE0
    snd_note C_3, 18              ; 5AE3
    snd_rest 3                    ; 5AE6
    snd_note C_4, 4               ; 5AE9
    snd_rest 6                    ; 5AEC
    snd_note C_4, 3               ; 5AEF
    snd_rest 6                    ; 5AF2
    snd_note E_3, 17              ; 5AF5
    snd_rest 4                    ; 5AF8
    snd_note E_4, 3               ; 5AFB
    snd_rest 6                    ; 5AFE
    snd_note E_4, 3               ; 5B01
    snd_rest 7                    ; 5B04
    snd_note F_3, 16              ; 5B07
    snd_rest 4                    ; 5B0A
    snd_note F_4, 3               ; 5B0D
    snd_rest 7                    ; 5B10
    snd_note F_4, 3               ; 5B13
    snd_rest 18                   ; 5B16
    snd_note G_4, 3               ; 5B19
    snd_rest 17                   ; 5B1C
    snd_note F_4, 3               ; 5B1F
    snd_rest 7                    ; 5B22
    snd_note A_2, 19              ; 5B25
    snd_rest 1                    ; 5B28
    snd_note A_3, 4               ; 5B2B
    snd_rest 6                    ; 5B2E
    snd_note A_3, 3               ; 5B31
    snd_rest 6                    ; 5B34
    snd_note Cs3, 17              ; 5B37
    snd_rest 4                    ; 5B3A
    snd_note Cs4, 4               ; 5B3D
    snd_rest 5                    ; 5B40
    snd_note Cs4, 4               ; 5B43
    snd_rest 6                    ; 5B46
    snd_note D_3, 19              ; 5B49
    snd_rest 2                    ; 5B4C
    snd_note D_4, 3               ; 5B4F
    snd_rest 6                    ; 5B52
    snd_note D_4, 4               ; 5B55
    snd_rest 17                   ; 5B58
    snd_note E_4, 4               ; 5B5B
    snd_rest 17                   ; 5B5E
    snd_note D_4, 3               ; 5B61
    snd_rest 6                    ; 5B64
    snd_note A_2, 18              ; 5B67
    snd_rest 3                    ; 5B6A
    snd_note A_3, 3               ; 5B6D
    snd_rest 6                    ; 5B70
    snd_note A_3, 4               ; 5B73
    snd_rest 6                    ; 5B76
    snd_note Cs3, 16              ; 5B79
    snd_rest 4                    ; 5B7C
    snd_note Cs4, 3               ; 5B7F
    snd_rest 7                    ; 5B82
    snd_note Cs4, 3               ; 5B85
    snd_rest 6                    ; 5B88
    snd_note D_3, 16              ; 5B8B
    snd_rest 5                    ; 5B8E
    snd_note D_4, 3               ; 5B91
    snd_rest 6                    ; 5B94
    snd_note D_4, 3               ; 5B97
    snd_rest 18                   ; 5B9A
    snd_note E_4, 4               ; 5B9D
    snd_rest 17                   ; 5BA0
    snd_note D_4, 3               ; 5BA3
    snd_rest 6                    ; 5BA6
    snd_note C_3, 19              ; 5BA9
    snd_rest 2                    ; 5BAC
    snd_note C_4, 4               ; 5BAF
    snd_rest 5                    ; 5BB2
    snd_note C_4, 4               ; 5BB5
    snd_rest 6                    ; 5BB8
    snd_note E_3, 17              ; 5BBB
    snd_rest 4                    ; 5BBE
    snd_note E_4, 3               ; 5BC1
    snd_rest 6                    ; 5BC4
    snd_note E_4, 3               ; 5BC7
    snd_rest 6                    ; 5BCA
    snd_note F_3, 20              ; 5BCD
    snd_rest 1                    ; 5BD0
    snd_note F_4, 4               ; 5BD3
    snd_rest 6                    ; 5BD6
    snd_note F_4, 3               ; 5BD9
    snd_rest 17                   ; 5BDC
    snd_note G_4, 4               ; 5BDF
    snd_rest 17                   ; 5BE2
    snd_note F_4, 3               ; 5BE5
    snd_rest 7                    ; 5BE8
    snd_note C_3, 17              ; 5BEB
    snd_rest 3                    ; 5BEE
    snd_note C_4, 4               ; 5BF1
    snd_rest 6                    ; 5BF4
    snd_note C_4, 3               ; 5BF7
    snd_rest 6                    ; 5BFA
    snd_note E_3, 17              ; 5BFD
    snd_rest 4                    ; 5C00
    snd_note E_4, 3               ; 5C03
    snd_rest 6                    ; 5C06
    snd_note E_4, 3               ; 5C09
    snd_rest 7                    ; 5C0C
    snd_note F_3, 16              ; 5C0F
    snd_rest 4                    ; 5C12
    snd_note F_4, 3               ; 5C15
    snd_rest 7                    ; 5C18
    snd_note F_4, 3               ; 5C1B
    snd_rest 18                   ; 5C1E
    snd_note G_4, 3               ; 5C21
    snd_rest 17                   ; 5C24
    snd_note F_4, 3               ; 5C27
    snd_rest 7                    ; 5C2A
    snd_note A_2, 19              ; 5C2D
    snd_rest 2                    ; 5C30
    snd_note A_3, 4               ; 5C33
    snd_rest 5                    ; 5C36
    snd_note A_3, 3               ; 5C39
    snd_rest 6                    ; 5C3C
    snd_note Cs3, 18              ; 5C3F
    snd_rest 3                    ; 5C42
    snd_note Cs4, 4               ; 5C45
    snd_rest 6                    ; 5C48
    snd_note Cs4, 3               ; 5C4B
    snd_rest 6                    ; 5C4E
    snd_note D_3, 20              ; 5C51
    snd_rest 1                    ; 5C54
    snd_note D_4, 3               ; 5C57
    snd_rest 6                    ; 5C5A
    snd_note D_4, 4               ; 5C5D
    snd_rest 17                   ; 5C60
    snd_note E_4, 4               ; 5C63
    snd_rest 17                   ; 5C66
    snd_note D_4, 3               ; 5C69
    snd_rest 6                    ; 5C6C
    snd_note A_2, 18              ; 5C6F
    snd_rest 3                    ; 5C72
    snd_note A_3, 3               ; 5C75
    snd_rest 6                    ; 5C78
    snd_note A_3, 4               ; 5C7B
    snd_rest 6                    ; 5C7E
    snd_note Cs3, 16              ; 5C81
    snd_rest 4                    ; 5C84
    snd_note Cs4, 3               ; 5C87
    snd_rest 7                    ; 5C8A
    snd_note Cs4, 3               ; 5C8D
    snd_rest 6                    ; 5C90
    snd_note D_3, 16              ; 5C93
    snd_rest 5                    ; 5C96
    snd_note D_4, 3               ; 5C99
    snd_rest 6                    ; 5C9C
    snd_note D_4, 4               ; 5C9F
    snd_rest 17                   ; 5CA2
    snd_note E_4, 4               ; 5CA5
    snd_rest 17                   ; 5CA8
    snd_note D_4, 3               ; 5CAB
    snd_rest 6                    ; 5CAE
    snd_end $00                   ; 5CB1

; Song 2, channel 2
Song2_Ch2:: ; $5CB3
    snd_delay 0                   ; 5CB3
    snd_duty $80, 0               ; 5CB4
    snd_env $C2, 0                ; 5CB7
    snd_note C_5, 5               ; 5CBA
    snd_rest 16                   ; 5CBD
    snd_note E_4, 5               ; 5CC0
    snd_rest 4                    ; 5CC3
    snd_note E_4, 5               ; 5CC6
    snd_rest 28                   ; 5CC9
    snd_note G_4, 4               ; 5CCC
    snd_rest 5                    ; 5CCF
    snd_note G_4, 5               ; 5CD2
    snd_rest 27                   ; 5CD5
    snd_note A_4, 5               ; 5CD8
    snd_rest 5                    ; 5CDB
    snd_note A_4, 4               ; 5CDE
    snd_rest 16                   ; 5CE1
    snd_note B_4, 5               ; 5CE4
    snd_rest 6                    ; 5CE7
    snd_note G_5, 4               ; 5CEA
    snd_rest 4                    ; 5CED
    snd_note A_4, 5               ; 5CF0
    snd_rest 4                    ; 5CF3
    snd_note E_5, 5               ; 5CF6
    snd_rest 16                   ; 5CF9
    snd_note E_4, 5               ; 5CFC
    snd_rest 5                    ; 5CFF
    snd_note E_4, 4               ; 5D02
    snd_rest 28                   ; 5D05
    snd_note G_4, 5               ; 5D08
    snd_rest 4                    ; 5D0B
    snd_note G_4, 5               ; 5D0E
    snd_rest 18                   ; 5D11
    snd_note E_5, 5               ; 5D14
    snd_rest 3                    ; 5D17
    snd_note A_4, 4               ; 5D1A
    snd_rest 5                    ; 5D1D
    snd_note A_4, 5               ; 5D20
    snd_rest 5                    ; 5D23
    snd_note C_5, 5               ; 5D26
    snd_rest 4                    ; 5D29
    snd_note B_4, 4               ; 5D2C
    snd_rest 16                   ; 5D2F
    snd_note A_4, 5               ; 5D32
    snd_rest 5                    ; 5D35
    snd_note A_4, 5               ; 5D38
    snd_rest 16                   ; 5D3B
    snd_note Cs4, 4               ; 5D3E
    snd_rest 5                    ; 5D41
    snd_note Cs4, 5               ; 5D44
    snd_rest 27                   ; 5D47
    snd_note E_4, 5               ; 5D4A
    snd_rest 5                    ; 5D4D
    snd_note E_4, 4               ; 5D50
    snd_rest 28                   ; 5D53
    snd_note Fs4, 4               ; 5D56
    snd_rest 5                    ; 5D59
    snd_note Fs4, 5               ; 5D5C
    snd_rest 16                   ; 5D5F
    snd_note Gs4, 5               ; 5D62
    snd_rest 5                    ; 5D65
    snd_note E_5, 5               ; 5D68
    snd_rest 4                    ; 5D6B
    snd_note Fs4, 4               ; 5D6E
    snd_rest 4                    ; 5D71
    snd_note Cs5, 5               ; 5D74
    snd_rest 17                   ; 5D77
    snd_note Cs4, 5               ; 5D7A
    snd_rest 4                    ; 5D7D
    snd_note Cs4, 5               ; 5D80
    snd_rest 27                   ; 5D83
    snd_note E_4, 5               ; 5D86
    snd_rest 5                    ; 5D89
    snd_note E_4, 5               ; 5D8C
    snd_rest 17                   ; 5D8F
    snd_note Cs5, 5               ; 5D92
    snd_rest 3                    ; 5D95
    snd_note Fs4, 5               ; 5D98
    snd_rest 4                    ; 5D9B
    snd_note Fs4, 5               ; 5D9E
    snd_rest 6                    ; 5DA1
    snd_note A_4, 5               ; 5DA4
    snd_rest 3                    ; 5DA7
    snd_note Gs4, 5               ; 5DAA
    snd_rest 16                   ; 5DAD
    snd_note Fs4, 5               ; 5DB0
    snd_rest 4                    ; 5DB3
    snd_note C_5, 5               ; 5DB6
    snd_rest 16                   ; 5DB9
    snd_note E_4, 5               ; 5DBC
    snd_rest 5                    ; 5DBF
    snd_note E_4, 4               ; 5DC2
    snd_rest 28                   ; 5DC5
    snd_note G_4, 4               ; 5DC8
    snd_rest 5                    ; 5DCB
    snd_note G_4, 5               ; 5DCE
    snd_rest 27                   ; 5DD1
    snd_note A_4, 5               ; 5DD4
    snd_rest 5                    ; 5DD7
    snd_note A_4, 4               ; 5DDA
    snd_rest 16                   ; 5DDD
    snd_note B_4, 5               ; 5DE0
    snd_rest 6                    ; 5DE3
    snd_note G_5, 4               ; 5DE6
    snd_rest 4                    ; 5DE9
    snd_note A_4, 5               ; 5DEC
    snd_rest 4                    ; 5DEF
    snd_note E_5, 5               ; 5DF2
    snd_rest 16                   ; 5DF5
    snd_note E_4, 5               ; 5DF8
    snd_rest 5                    ; 5DFB
    snd_note E_4, 5               ; 5DFE
    snd_rest 27                   ; 5E01
    snd_note G_4, 5               ; 5E04
    snd_rest 4                    ; 5E07
    snd_note G_4, 5               ; 5E0A
    snd_rest 18                   ; 5E0D
    snd_note E_5, 5               ; 5E10
    snd_rest 3                    ; 5E13
    snd_note A_4, 4               ; 5E16
    snd_rest 5                    ; 5E19
    snd_note A_4, 5               ; 5E1C
    snd_rest 5                    ; 5E1F
    snd_note C_5, 5               ; 5E22
    snd_rest 4                    ; 5E25
    snd_note B_4, 4               ; 5E28
    snd_rest 17                   ; 5E2B
    snd_note A_4, 4               ; 5E2E
    snd_rest 5                    ; 5E31
    snd_note A_4, 5               ; 5E34
    snd_rest 16                   ; 5E37
    snd_note Cs4, 4               ; 5E3A
    snd_rest 5                    ; 5E3D
    snd_note Cs4, 5               ; 5E40
    snd_rest 27                   ; 5E43
    snd_note E_4, 5               ; 5E46
    snd_rest 5                    ; 5E49
    snd_note E_4, 4               ; 5E4C
    snd_rest 28                   ; 5E4F
    snd_note Fs4, 5               ; 5E52
    snd_rest 4                    ; 5E55
    snd_note Fs4, 5               ; 5E58
    snd_rest 16                   ; 5E5B
    snd_note Gs4, 5               ; 5E5E
    snd_rest 5                    ; 5E61
    snd_note E_5, 5               ; 5E64
    snd_rest 4                    ; 5E67
    snd_note Fs4, 5               ; 5E6A
    snd_rest 4                    ; 5E6D
    snd_note Cs5, 4               ; 5E70
    snd_rest 17                   ; 5E73
    snd_note Cs4, 5               ; 5E76
    snd_rest 4                    ; 5E79
    snd_note Cs4, 5               ; 5E7C
    snd_rest 28                   ; 5E7F
    snd_note E_4, 4               ; 5E82
    snd_rest 5                    ; 5E85
    snd_note E_4, 5               ; 5E88
    snd_rest 17                   ; 5E8B
    snd_note Cs5, 5               ; 5E8E
    snd_rest 3                    ; 5E91
    snd_note Fs4, 5               ; 5E94
    snd_rest 5                    ; 5E97
    snd_note Fs4, 4               ; 5E9A
    snd_rest 6                    ; 5E9D
    snd_note A_4, 5               ; 5EA0
    snd_rest 3                    ; 5EA3
    snd_note Gs4, 5               ; 5EA6
    snd_rest 16                   ; 5EA9
    snd_note Fs4, 5               ; 5EAC
    snd_rest 4                    ; 5EAF
    snd_end $00                   ; 5EB2

; Song 2, channel 3: a bass line for the wave channel (one octave below the names).
; Never heard: the driver reads it from $5E5C instead (MusicSetup bug), in 4-byte steps.
Song2_Ch3:: ; $5EB4
    snd_delay 2                   ; 5EB4
    snd_note C_2, 5               ; 5EB5
    snd_rest 5                    ; 5EB8
    snd_note C_2, 5               ; 5EBB
    snd_rest 27                   ; 5EBE
    snd_note E_2, 5               ; 5EC1
    snd_rest 4                    ; 5EC4
    snd_note E_2, 5               ; 5EC7
    snd_rest 28                   ; 5ECA
    snd_note F_2, 4               ; 5ECD
    snd_rest 5                    ; 5ED0
    snd_note F_2, 5               ; 5ED3
    snd_rest 39                   ; 5ED6
    snd_note E_2, 4               ; 5ED9
    snd_rest 16                   ; 5EDC
    snd_note E_2, 5               ; 5EDF
    snd_rest 5                    ; 5EE2
    snd_note C_2, 4               ; 5EE5
    snd_rest 5                    ; 5EE8
    snd_note C_2, 5               ; 5EEB
    snd_rest 27                   ; 5EEE
    snd_note E_2, 5               ; 5EF1
    snd_rest 5                    ; 5EF4
    snd_note E_2, 4               ; 5EF7
    snd_rest 28                   ; 5EFA
    snd_note F_2, 5               ; 5EFD
    snd_rest 4                    ; 5F00
    snd_note F_2, 5               ; 5F03
    snd_rest 39                   ; 5F06
    snd_note C_3, 5               ; 5F09
    snd_rest 4                    ; 5F0C
    snd_note C_3, 5               ; 5F0F
    snd_rest 5                    ; 5F12
    snd_note G_2, 4               ; 5F15
    snd_rest 51                   ; 5F18
    snd_note Cs2, 4               ; 5F1B
    snd_rest 5                    ; 5F1E
    snd_note Cs2, 5               ; 5F21
    snd_rest 27                   ; 5F24
    snd_note D_2, 5               ; 5F27
    snd_rest 5                    ; 5F2A
    snd_note D_2, 4               ; 5F2D
    snd_rest 39                   ; 5F30
    snd_note Cs2, 5               ; 5F33
    snd_rest 16                   ; 5F36
    snd_note Cs2, 5               ; 5F39
    snd_rest 50                   ; 5F3C
    snd_note Cs2, 5               ; 5F3F
    snd_rest 4                    ; 5F42
    snd_note Cs2, 5               ; 5F45
    snd_rest 27                   ; 5F48
    snd_note D_2, 5               ; 5F4B
    snd_rest 5                    ; 5F4E
    snd_note D_2, 5               ; 5F51
    snd_rest 38                   ; 5F54
    snd_note A_2, 5               ; 5F57
    snd_rest 5                    ; 5F5A
    snd_note A_2, 4               ; 5F5D
    snd_rest 5                    ; 5F60
    snd_note E_2, 5               ; 5F63
    snd_rest 5                    ; 5F66
    snd_note C_2, 4               ; 5F69
    snd_rest 5                    ; 5F6C
    snd_note C_2, 5               ; 5F6F
    snd_rest 27                   ; 5F72
    snd_note E_2, 5               ; 5F75
    snd_rest 5                    ; 5F78
    snd_note E_2, 4               ; 5F7B
    snd_rest 28                   ; 5F7E
    snd_note F_2, 4               ; 5F81
    snd_rest 5                    ; 5F84
    snd_note F_2, 5               ; 5F87
    snd_rest 39                   ; 5F8A
    snd_note E_2, 4               ; 5F8D
    snd_rest 16                   ; 5F90
    snd_note E_2, 5               ; 5F93
    snd_rest 5                    ; 5F96
    snd_note C_2, 5               ; 5F99
    snd_rest 4                    ; 5F9C
    snd_note C_2, 5               ; 5F9F
    snd_rest 27                   ; 5FA2
    snd_note E_2, 5               ; 5FA5
    snd_rest 5                    ; 5FA8
    snd_note E_2, 4               ; 5FAB
    snd_rest 28                   ; 5FAE
    snd_note F_2, 5               ; 5FB1
    snd_rest 4                    ; 5FB4
    snd_note F_2, 5               ; 5FB7
    snd_rest 39                   ; 5FBA
    snd_note C_3, 5               ; 5FBD
    snd_rest 4                    ; 5FC0
    snd_note C_3, 5               ; 5FC3
    snd_rest 5                    ; 5FC6
    snd_note G_2, 4               ; 5FC9
    snd_rest 51                   ; 5FCC
    snd_note Cs2, 4               ; 5FCF
    snd_rest 5                    ; 5FD2
    snd_note Cs2, 5               ; 5FD5
    snd_rest 27                   ; 5FD8
    snd_note D_2, 5               ; 5FDB
    snd_rest 5                    ; 5FDE
    snd_note D_2, 4               ; 5FE1
    snd_rest 39                   ; 5FE4
    snd_note Cs2, 5               ; 5FE7
    snd_rest 16                   ; 5FEA
    snd_note Cs2, 5               ; 5FED
    snd_rest 50                   ; 5FF0
    snd_note Cs2, 5               ; 5FF3
    snd_rest 4                    ; 5FF6
    snd_note Cs2, 5               ; 5FF9
    snd_rest 28                   ; 5FFC
    snd_note D_2, 4               ; 5FFF
    snd_rest 5                    ; 6002
    snd_note D_2, 5               ; 6005
    snd_rest 38                   ; 6008
    snd_note A_2, 5               ; 600B
    snd_rest 5                    ; 600E
    snd_note A_2, 5               ; 6011
    snd_rest 4                    ; 6014
    snd_note E_2, 5               ; 6017
    snd_rest 5                    ; 601A
    snd_end $00                   ; 601D

; Song 2, channel 4 (drums): no pointer to it anywhere
; (unreferenced stream) $601F
    snd_delay 2                   ; 601F
    snd_drum DRUM_HIGH, 3         ; 6020
    snd_rest 6                    ; 6023
    snd_drum DRUM_LOW, 0          ; 6026
    snd_rest 4                    ; 6029
    snd_drum DRUM_LOW, 2          ; 602C
    snd_rest 1                    ; 602F
    snd_drum DRUM_HIGH, 3         ; 6032
    snd_rest 7                    ; 6035
    snd_drum DRUM_LOW, 3          ; 6038
    snd_rest 6                    ; 603B
    snd_drum DRUM_HIGH, 3         ; 603E
    snd_rest 7                    ; 6041
    snd_drum DRUM_LOW, 0          ; 6044
    snd_rest 3                    ; 6047
    snd_drum DRUM_LOW, 2          ; 604A
    snd_rest 2                    ; 604D
    snd_drum DRUM_HIGH, 3         ; 6050
    snd_rest 6                    ; 6053
    snd_drum DRUM_LOW, 3          ; 6056
    snd_rest 7                    ; 6059
    snd_drum DRUM_HIGH, 3         ; 605C
    snd_rest 6                    ; 605F
    snd_drum DRUM_LOW, 0          ; 6062
    snd_rest 4                    ; 6065
    snd_drum DRUM_LOW, 2          ; 6068
    snd_rest 2                    ; 606B
    snd_drum DRUM_HIGH, 3         ; 606E
    snd_rest 6                    ; 6071
    snd_drum DRUM_LOW, 3          ; 6074
    snd_rest 6                    ; 6077
    snd_drum DRUM_HIGH, 4         ; 607A
    snd_rest 6                    ; 607D
    snd_drum DRUM_LOW, 2          ; 6080
    snd_rest 7                    ; 6083
    snd_drum DRUM_HIGH, 4         ; 6086
    snd_rest 6                    ; 6089
    snd_drum DRUM_LOW, 3          ; 608C
    snd_rest 6                    ; 608F
    snd_drum DRUM_HIGH, 3         ; 6092
    snd_rest 6                    ; 6095
    snd_drum DRUM_LOW, 1          ; 6098
    snd_rest 3                    ; 609B
    snd_drum DRUM_LOW, 3          ; 609E
    snd_rest 1                    ; 60A1
    snd_drum DRUM_HIGH, 3         ; 60A4
    snd_rest 6                    ; 60A7
    snd_drum DRUM_LOW, 4          ; 60AA
    snd_rest 5                    ; 60AD
    snd_drum DRUM_HIGH, 4         ; 60B0
    snd_rest 6                    ; 60B3
    snd_drum DRUM_LOW, 0          ; 60B6
    snd_rest 4                    ; 60B9
    snd_drum DRUM_LOW, 1          ; 60BC
    snd_rest 2                    ; 60BF
    snd_drum DRUM_HIGH, 3         ; 60C2
    snd_rest 7                    ; 60C5
    snd_drum DRUM_LOW, 3          ; 60C8
    snd_rest 6                    ; 60CB
    snd_drum DRUM_HIGH, 3         ; 60CE
    snd_rest 6                    ; 60D1
    snd_drum DRUM_LOW, 1          ; 60D4
    snd_rest 3                    ; 60D7
    snd_drum DRUM_LOW, 2          ; 60DA
    snd_rest 2                    ; 60DD
    snd_drum DRUM_HIGH, 3         ; 60E0
    snd_rest 6                    ; 60E3
    snd_drum DRUM_LOW, 3          ; 60E6
    snd_rest 7                    ; 60E9
    snd_drum DRUM_HIGH, 3         ; 60EC
    snd_rest 6                    ; 60EF
    snd_drum DRUM_LOW, 4          ; 60F2
    snd_rest 5                    ; 60F5
    snd_drum DRUM_HIGH, 4         ; 60F8
    snd_rest 6                    ; 60FB
    snd_drum DRUM_LOW, 3          ; 60FE
    snd_rest 6                    ; 6101
    snd_drum DRUM_HIGH, 3         ; 6104
    snd_rest 7                    ; 6107
    snd_drum DRUM_LOW, 0          ; 610A
    snd_rest 3                    ; 610D
    snd_drum DRUM_LOW, 2          ; 6110
    snd_rest 2                    ; 6113
    snd_drum DRUM_HIGH, 3         ; 6116
    snd_rest 6                    ; 6119
    snd_drum DRUM_LOW, 3          ; 611C
    snd_rest 7                    ; 611F
    snd_drum DRUM_HIGH, 3         ; 6122
    snd_rest 6                    ; 6125
    snd_drum DRUM_LOW, 1          ; 6128
    snd_rest 3                    ; 612B
    snd_drum DRUM_LOW, 2          ; 612E
    snd_rest 2                    ; 6131
    snd_drum DRUM_HIGH, 2         ; 6134
    snd_rest 7                    ; 6137
    snd_drum DRUM_LOW, 3          ; 613A
    snd_rest 6                    ; 613D
    snd_drum DRUM_HIGH, 4         ; 6140
    snd_rest 6                    ; 6143
    snd_drum DRUM_LOW, 0          ; 6146
    snd_rest 3                    ; 6149
    snd_drum DRUM_LOW, 2          ; 614C
    snd_rest 2                    ; 614F
    snd_drum DRUM_HIGH, 3         ; 6152
    snd_rest 6                    ; 6155
    snd_drum DRUM_LOW, 3          ; 6158
    snd_rest 7                    ; 615B
    snd_drum DRUM_HIGH, 3         ; 615E
    snd_rest 6                    ; 6161
    snd_drum DRUM_LOW, 3          ; 6164
    snd_rest 7                    ; 6167
    snd_drum DRUM_HIGH, 3         ; 616A
    snd_rest 6                    ; 616D
    snd_drum DRUM_LOW, 3          ; 6170
    snd_rest 6                    ; 6173
    snd_drum DRUM_HIGH, 4         ; 6176
    snd_rest 6                    ; 6179
    snd_drum DRUM_LOW, 1          ; 617C
    snd_rest 3                    ; 617F
    snd_drum DRUM_LOW, 2          ; 6182
    snd_rest 1                    ; 6185
    snd_drum DRUM_HIGH, 4         ; 6188
    snd_rest 6                    ; 618B
    snd_drum DRUM_LOW, 3          ; 618E
    snd_rest 6                    ; 6191
    snd_drum DRUM_HIGH, 4         ; 6194
    snd_rest 5                    ; 6197
    snd_drum DRUM_LOW, 1          ; 619A
    snd_rest 3                    ; 619D
    snd_drum DRUM_LOW, 2          ; 61A0
    snd_rest 2                    ; 61A3
    snd_drum DRUM_HIGH, 3         ; 61A6
    snd_rest 6                    ; 61A9
    snd_drum DRUM_LOW, 3          ; 61AC
    snd_rest 7                    ; 61AF
    snd_drum DRUM_HIGH, 3         ; 61B2
    snd_rest 6                    ; 61B5
    snd_drum DRUM_LOW, 0          ; 61B8
    snd_rest 4                    ; 61BB
    snd_drum DRUM_LOW, 1          ; 61BE
    snd_rest 2                    ; 61C1
    snd_drum DRUM_HIGH, 4         ; 61C4
    snd_rest 6                    ; 61C7
    snd_drum DRUM_LOW, 3          ; 61CA
    snd_rest 6                    ; 61CD
    snd_drum DRUM_HIGH, 3         ; 61D0
    snd_rest 7                    ; 61D3
    snd_drum DRUM_LOW, 3          ; 61D6
    snd_rest 6                    ; 61D9
    snd_drum DRUM_HIGH, 3         ; 61DC
    snd_rest 6                    ; 61DF
    snd_drum DRUM_LOW, 3          ; 61E2
    snd_rest 7                    ; 61E5
    snd_drum DRUM_HIGH, 3         ; 61E8
    snd_rest 6                    ; 61EB
    snd_drum DRUM_LOW, 1          ; 61EE
    snd_rest 3                    ; 61F1
    snd_drum DRUM_LOW, 2          ; 61F4
    snd_rest 2                    ; 61F7
    snd_drum DRUM_HIGH, 2         ; 61FA
    snd_rest 7                    ; 61FD
    snd_drum DRUM_LOW, 3          ; 6200
    snd_rest 6                    ; 6203
    snd_drum DRUM_HIGH, 3         ; 6206
    snd_rest 7                    ; 6209
    snd_drum DRUM_LOW, 0          ; 620C
    snd_rest 3                    ; 620F
    snd_drum DRUM_LOW, 2          ; 6212
    snd_rest 2                    ; 6215
    snd_drum DRUM_HIGH, 3         ; 6218
    snd_rest 6                    ; 621B
    snd_drum DRUM_LOW, 3          ; 621E
    snd_rest 7                    ; 6221
    snd_drum DRUM_HIGH, 3         ; 6224
    snd_rest 6                    ; 6227
    snd_drum DRUM_LOW, 0          ; 622A
    snd_rest 4                    ; 622D
    snd_drum DRUM_LOW, 2          ; 6230
    snd_rest 2                    ; 6233
    snd_drum DRUM_HIGH, 3         ; 6236
    snd_rest 6                    ; 6239
    snd_drum DRUM_LOW, 3          ; 623C
    snd_rest 6                    ; 623F
    snd_drum DRUM_HIGH, 4         ; 6242
    snd_rest 6                    ; 6245
    snd_drum DRUM_LOW, 2          ; 6248
    snd_rest 7                    ; 624B
    snd_drum DRUM_HIGH, 4         ; 624E
    snd_rest 6                    ; 6251
    snd_drum DRUM_LOW, 3          ; 6254
    snd_rest 6                    ; 6257
    snd_drum DRUM_HIGH, 3         ; 625A
    snd_rest 6                    ; 625D
    snd_drum DRUM_LOW, 1          ; 6260
    snd_rest 3                    ; 6263
    snd_drum DRUM_LOW, 3          ; 6266
    snd_rest 1                    ; 6269
    snd_drum DRUM_HIGH, 3         ; 626C
    snd_rest 6                    ; 626F
    snd_drum DRUM_LOW, 4          ; 6272
    snd_rest 6                    ; 6275
    snd_drum DRUM_HIGH, 3         ; 6278
    snd_rest 6                    ; 627B
    snd_drum DRUM_LOW, 1          ; 627E
    snd_rest 3                    ; 6281
    snd_drum DRUM_LOW, 1          ; 6284
    snd_rest 2                    ; 6287
    snd_drum DRUM_HIGH, 3         ; 628A
    snd_rest 7                    ; 628D
    snd_drum DRUM_LOW, 3          ; 6290
    snd_rest 6                    ; 6293
    snd_drum DRUM_HIGH, 3         ; 6296
    snd_rest 7                    ; 6299
    snd_drum DRUM_LOW, 0          ; 629C
    snd_rest 3                    ; 629F
    snd_drum DRUM_LOW, 2          ; 62A2
    snd_rest 2                    ; 62A5
    snd_drum DRUM_HIGH, 3         ; 62A8
    snd_rest 6                    ; 62AB
    snd_drum DRUM_LOW, 3          ; 62AE
    snd_rest 7                    ; 62B1
    snd_drum DRUM_HIGH, 3         ; 62B4
    snd_rest 6                    ; 62B7
    snd_drum DRUM_LOW, 4          ; 62BA
    snd_rest 5                    ; 62BD
    snd_drum DRUM_HIGH, 4         ; 62C0
    snd_rest 6                    ; 62C3
    snd_drum DRUM_LOW, 3          ; 62C6
    snd_rest 6                    ; 62C9
    snd_drum DRUM_HIGH, 3         ; 62CC
    snd_rest 7                    ; 62CF
    snd_drum DRUM_LOW, 0          ; 62D2
    snd_rest 3                    ; 62D5
    snd_drum DRUM_LOW, 2          ; 62D8
    snd_rest 2                    ; 62DB
    snd_drum DRUM_HIGH, 3         ; 62DE
    snd_rest 6                    ; 62E1
    snd_drum DRUM_LOW, 3          ; 62E4
    snd_rest 7                    ; 62E7
    snd_drum DRUM_HIGH, 3         ; 62EA
    snd_rest 6                    ; 62ED
    snd_drum DRUM_LOW, 1          ; 62F0
    snd_rest 3                    ; 62F3
    snd_drum DRUM_LOW, 2          ; 62F6
    snd_rest 2                    ; 62F9
    snd_drum DRUM_HIGH, 3         ; 62FC
    snd_rest 6                    ; 62FF
    snd_drum DRUM_LOW, 3          ; 6302
    snd_rest 6                    ; 6305
    snd_drum DRUM_HIGH, 4         ; 6308
    snd_rest 6                    ; 630B
    snd_drum DRUM_LOW, 0          ; 630E
    snd_rest 3                    ; 6311
    snd_drum DRUM_LOW, 2          ; 6314
    snd_rest 2                    ; 6317
    snd_drum DRUM_HIGH, 3         ; 631A
    snd_rest 7                    ; 631D
    snd_drum DRUM_LOW, 3          ; 6320
    snd_rest 6                    ; 6323
    snd_drum DRUM_HIGH, 3         ; 6326
    snd_rest 6                    ; 6329
    snd_drum DRUM_LOW, 3          ; 632C
    snd_rest 7                    ; 632F
    snd_drum DRUM_HIGH, 3         ; 6332
    snd_rest 6                    ; 6335
    snd_drum DRUM_LOW, 3          ; 6338
    snd_rest 7                    ; 633B
    snd_drum DRUM_HIGH, 3         ; 633E
    snd_rest 6                    ; 6341
    snd_drum DRUM_LOW, 1          ; 6344
    snd_rest 3                    ; 6347
    snd_drum DRUM_LOW, 2          ; 634A
    snd_rest 1                    ; 634D
    snd_drum DRUM_HIGH, 4         ; 6350
    snd_rest 6                    ; 6353
    snd_drum DRUM_LOW, 3          ; 6356
    snd_rest 6                    ; 6359
    snd_drum DRUM_HIGH, 4         ; 635C
    snd_rest 5                    ; 635F
    snd_drum DRUM_LOW, 1          ; 6362
    snd_rest 3                    ; 6365
    snd_drum DRUM_LOW, 2          ; 6368
    snd_rest 2                    ; 636B
    snd_drum DRUM_HIGH, 3         ; 636E
    snd_rest 6                    ; 6371
    snd_drum DRUM_LOW, 3          ; 6374
    snd_rest 7                    ; 6377
    snd_drum DRUM_HIGH, 3         ; 637A
    snd_rest 6                    ; 637D
    snd_drum DRUM_LOW, 0          ; 6380
    snd_rest 4                    ; 6383
    snd_drum DRUM_LOW, 1          ; 6386
    snd_rest 2                    ; 6389
    snd_drum DRUM_HIGH, 4         ; 638C
    snd_rest 6                    ; 638F
    snd_drum DRUM_LOW, 3          ; 6392
    snd_rest 6                    ; 6395
    snd_drum DRUM_HIGH, 3         ; 6398
    snd_rest 7                    ; 639B
    snd_drum DRUM_LOW, 3          ; 639E
    snd_rest 6                    ; 63A1
    snd_drum DRUM_HIGH, 3         ; 63A4
    snd_rest 6                    ; 63A7
    snd_drum DRUM_LOW, 3          ; 63AA
    snd_rest 7                    ; 63AD
    snd_end $00                   ; 63B0

; Song 4, channel 1
Song4_Ch1:: ; $63B2
    snd_delay 0                   ; 63B2
    snd_duty $80, 0               ; 63B3
    snd_env $C2, 0                ; 63B6
    snd_note C_5, 5               ; 63B9
    snd_rest 16                   ; 63BC
    snd_note C_5, 5               ; 63BF
    snd_rest 5                    ; 63C2
    snd_note D_5, 4               ; 63C5
    snd_rest 16                   ; 63C8
    snd_note B_4, 5               ; 63CB
    snd_rest 16                   ; 63CE
    snd_note D_5, 5               ; 63D1
    snd_rest 16                   ; 63D4
    snd_note B_4, 5               ; 63D7
    snd_rest 16                   ; 63DA
    snd_note D_5, 4               ; 63DD
    snd_rest 5                    ; 63E0
    snd_note E_5, 33              ; 63E3
    snd_rest 102                  ; 63E6
    snd_end $00                   ; 63E9

; Song 4, channel 2
Song4_Ch2:: ; $63EB
    snd_delay 0                   ; 63EB
    snd_duty $80, 0               ; 63EC
    snd_env $C2, 0                ; 63EF
    snd_note E_5, 5               ; 63F2
    snd_rest 16                   ; 63F5
    snd_note E_5, 4               ; 63F8
    snd_rest 5                    ; 63FB
    snd_note F_5, 5               ; 63FE
    snd_rest 16                   ; 6401
    snd_note D_5, 4               ; 6404
    snd_rest 17                   ; 6407
    snd_note B_4, 4               ; 640A
    snd_rest 16                   ; 640D
    snd_note D_5, 5               ; 6410
    snd_rest 16                   ; 6413
    snd_note B_4, 5               ; 6416
    snd_rest 5                    ; 6419
    snd_note C_5, 33              ; 641C
    snd_rest 101                  ; 641F
    snd_end $00                   ; 6422

; Song 4, channel 3: a bass line for the wave channel (one octave below the names).
; Never heard: the driver reads it from $6463 instead (MusicSetup bug), in 4-byte steps.
Song4_Ch3:: ; $6424
    snd_delay 2                   ; 6424
    snd_note C_2, 5               ; 6425
    snd_rest 5                    ; 6428
    snd_note C_2, 4               ; 642B
    snd_rest 16                   ; 642E
    snd_note E_2, 5               ; 6431
    snd_rest 5                    ; 6434
    snd_note E_2, 5               ; 6437
    snd_rest 16                   ; 643A
    snd_note G_2, 4               ; 643D
    snd_rest 28                   ; 6440
    snd_note A_2, 4               ; 6443
    snd_rest 17                   ; 6446
    snd_note B_2, 4               ; 6449
    snd_rest 5                    ; 644C
    snd_note C_3, 22              ; 644F
    snd_rest 113                  ; 6452
    snd_end $00                   ; 6455

; Song 4, channel 4 (drums): no pointer to it anywhere
; (unreferenced stream) $6457
    snd_delay 2                   ; 6457
    snd_drum DRUM_HIGH, 1         ; 6458
    snd_rest 8                    ; 645B
    snd_drum DRUM_LOW, 2          ; 645E
    snd_rest 2                    ; 6461
    snd_drum DRUM_LOW, 2          ; 6464
    snd_drum DRUM_LOW, 1          ; 6467
    snd_drum DRUM_HIGH, 2         ; 646A
    snd_rest 8                    ; 646D
    snd_drum DRUM_LOW, 2          ; 6470
    snd_rest 7                    ; 6473
    snd_drum DRUM_HIGH, 2         ; 6476
    snd_rest 8                    ; 6479
    snd_drum DRUM_LOW, 1          ; 647C
    snd_rest 8                    ; 647F
    snd_drum DRUM_HIGH, 2         ; 6482
    snd_rest 7                    ; 6485
    snd_drum DRUM_LOW, 2          ; 6488
    snd_rest 8                    ; 648B
    snd_drum DRUM_HIGH, 2         ; 648E
    snd_rest 7                    ; 6491
    snd_drum DRUM_LOW, 2          ; 6494
    snd_rest 2                    ; 6497
    snd_drum DRUM_HIGH, 2         ; 649A
    snd_drum DRUM_LOW, 2          ; 649D
    snd_drum DRUM_LOW, 1          ; 64A0
    snd_rest 8                    ; 64A3
    snd_drum DRUM_LOW, 2          ; 64A6
    snd_rest 7                    ; 64A9
    snd_drum DRUM_HIGH, 2         ; 64AC
    snd_rest 19                   ; 64AF
    snd_drum DRUM_LOW, 2          ; 64B2
    snd_rest 110                  ; 64B5
    snd_end $00                   ; 64B8

; Song 1, channel 1
Song1_Ch1:: ; $64BA
    snd_delay 0                   ; 64BA
    snd_duty $80, 0               ; 64BB
    snd_env $C2, 0                ; 64BE
    snd_note C_4, 4               ; 64C1
    snd_rest 16                   ; 64C4
    snd_note E_4, 5               ; 64C7
    snd_rest 5                    ; 64CA
    snd_note B_3, 4               ; 64CD
    snd_rest 17                   ; 64D0
    snd_note D_4, 4               ; 64D3
    snd_rest 16                   ; 64D6
    snd_note A_3, 5               ; 64D9
    snd_rest 16                   ; 64DC
    snd_note C_4, 5               ; 64DF
    snd_rest 16                   ; 64E2
    snd_note G_3, 5               ; 64E5
    snd_rest 16                   ; 64E8
    snd_note G_3, 4               ; 64EB
    snd_rest 5                    ; 64EE
    snd_note G_3, 5               ; 64F1
    snd_rest 4                    ; 64F4
    snd_note G_3, 5               ; 64F7
    snd_rest 5                    ; 64FA
    snd_note A_3, 5               ; 64FD
    snd_rest 16                   ; 6500
    snd_note A_3, 4               ; 6503
    snd_rest 5                    ; 6506
    snd_note B_3, 5               ; 6509
    snd_rest 16                   ; 650C
    snd_note B_3, 4               ; 650F
    snd_rest 17                   ; 6512
    snd_note C_4, 4               ; 6515
    snd_rest 5                    ; 6518
    snd_note C_4, 5               ; 651B
    snd_rest 16                   ; 651E
    snd_note C_4, 4               ; 6521
    snd_rest 17                   ; 6524
    snd_note C_4, 4               ; 6527
    snd_rest 39                   ; 652A
    snd_end $49                   ; 652D

; Song 1, channel 2
Song1_Ch2:: ; $652F
    snd_delay 0                   ; 652F
    snd_duty $80, 0               ; 6530
    snd_env $C2, 0                ; 6533
    snd_note E_4, 5               ; 6536
    snd_rest 16                   ; 6539
    snd_note G_4, 5               ; 653C
    snd_rest 4                    ; 653F
    snd_note D_4, 5               ; 6542
    snd_rest 16                   ; 6545
    snd_note F_4, 5               ; 6548
    snd_rest 16                   ; 654B
    snd_note C_4, 5               ; 654E
    snd_rest 16                   ; 6551
    snd_note E_4, 4               ; 6554
    snd_rest 16                   ; 6557
    snd_note B_3, 5               ; 655A
    snd_rest 16                   ; 655D
    snd_note B_3, 5               ; 6560
    snd_rest 5                    ; 6563
    snd_note B_3, 4               ; 6566
    snd_rest 5                    ; 6569
    snd_note B_3, 5               ; 656C
    snd_rest 4                    ; 656F
    snd_note C_4, 5               ; 6572
    snd_rest 16                   ; 6575
    snd_note C_4, 5               ; 6578
    snd_rest 5                    ; 657B
    snd_note D_4, 4               ; 657E
    snd_rest 16                   ; 6581
    snd_note D_4, 5               ; 6584
    snd_rest 16                   ; 6587
    snd_note E_4, 5               ; 658A
    snd_rest 5                    ; 658D
    snd_note E_4, 4               ; 6590
    snd_rest 16                   ; 6593
    snd_note E_4, 5               ; 6596
    snd_rest 16                   ; 6599
    snd_note E_4, 5               ; 659C
    snd_rest 39                   ; 659F
    snd_end $00                   ; 65A2

; Song 1, channel 3: a bass line for the wave channel (one octave below the names).
; Never heard: the driver reads it from $6565 instead (MusicSetup bug), in 4-byte steps.
Song1_Ch3:: ; $65A4
    snd_delay 2                   ; 65A4
    snd_note C_2, 4               ; 65A5
    snd_rest 16                   ; 65A8
    snd_note C_2, 5               ; 65AB
    snd_rest 5                    ; 65AE
    snd_note E_2, 5               ; 65B1
    snd_rest 16                   ; 65B4
    snd_note E_2, 4               ; 65B7
    snd_rest 16                   ; 65BA
    snd_note E_2, 5               ; 65BD
    snd_rest 5                    ; 65C0
    snd_note F_2, 4               ; 65C3
    snd_rest 17                   ; 65C6
    snd_note F_2, 4               ; 65C9
    snd_rest 5                    ; 65CC
    snd_note G_2, 5               ; 65CF
    snd_rest 16                   ; 65D2
    snd_note G_2, 4               ; 65D5
    snd_rest 17                   ; 65D8
    snd_note G_2, 4               ; 65DB
    snd_rest 5                    ; 65DE
    snd_note A_2, 5               ; 65E1
    snd_rest 16                   ; 65E4
    snd_note A_2, 4               ; 65E7
    snd_rest 5                    ; 65EA
    snd_note B_2, 5               ; 65ED
    snd_rest 16                   ; 65F0
    snd_note B_2, 5               ; 65F3
    snd_rest 16                   ; 65F6
    snd_note B_2, 4               ; 65F9
    snd_rest 5                    ; 65FC
    snd_note C_3, 5               ; 65FF
    snd_rest 16                   ; 6602
    snd_note C_3, 5               ; 6605
    snd_rest 16                   ; 6608
    snd_note C_3, 4               ; 660B
    snd_rest 39                   ; 660E
    snd_end $00                   ; 6611

; Song 1, channel 4 (drums): no pointer to it anywhere
; (unreferenced stream) $6613
    snd_delay 2                   ; 6613
    snd_drum DRUM_HIGH, 2         ; 6614
    snd_rest 13                   ; 6617
    snd_drum DRUM_LOW, 2          ; 661A
    snd_drum DRUM_LOW, 2          ; 661D
    snd_drum DRUM_HIGH, 2         ; 6620
    snd_rest 7                    ; 6623
    snd_drum DRUM_LOW, 2          ; 6626
    snd_rest 8                    ; 6629
    snd_drum DRUM_HIGH, 2         ; 662C
    snd_rest 7                    ; 662F
    snd_drum DRUM_LOW, 2          ; 6632
    snd_rest 8                    ; 6635
    snd_drum DRUM_HIGH, 1         ; 6638
    snd_rest 8                    ; 663B
    snd_drum DRUM_LOW, 2          ; 663E
    snd_rest 7                    ; 6641
    snd_drum DRUM_HIGH, 2         ; 6644
    snd_rest 8                    ; 6647
    snd_drum DRUM_LOW, 2          ; 664A
    snd_rest 1                    ; 664D
    snd_drum DRUM_LOW, 2          ; 6650
    snd_rest 2                    ; 6653
    snd_drum DRUM_HIGH, 2         ; 6656
    snd_rest 8                    ; 6659
    snd_drum DRUM_LOW, 1          ; 665C
    snd_rest 8                    ; 665F
    snd_drum DRUM_HIGH, 2         ; 6662
    snd_rest 7                    ; 6665
    snd_drum DRUM_LOW, 2          ; 6668
    snd_rest 8                    ; 666B
    snd_drum DRUM_HIGH, 2         ; 666E
    snd_rest 7                    ; 6671
    snd_drum DRUM_LOW, 2          ; 6674
    snd_rest 7                    ; 6677
    snd_drum DRUM_HIGH, 2         ; 667A
    snd_rest 8                    ; 667D
    snd_drum DRUM_LOW, 2          ; 6680
    snd_rest 2                    ; 6683
    snd_drum DRUM_LOW, 1          ; 6686
    snd_rest 2                    ; 6689
    snd_drum DRUM_HIGH, 2         ; 668C
    snd_rest 8                    ; 668F
    snd_drum DRUM_LOW, 2          ; 6692
    snd_rest 7                    ; 6695
    snd_drum DRUM_HIGH, 2         ; 6698
    snd_rest 7                    ; 669B
    snd_drum DRUM_LOW, 2          ; 669E
    snd_rest 8                    ; 66A1
    snd_drum DRUM_HIGH, 2         ; 66A4
    snd_rest 7                    ; 66A7
    snd_drum DRUM_LOW, 2          ; 66AA
    snd_rest 8                    ; 66AD
    snd_drum DRUM_HIGH, 1         ; 66B0
    snd_rest 8                    ; 66B3
    snd_drum DRUM_LOW, 2          ; 66B6
    snd_rest 7                    ; 66B9
    snd_drum DRUM_LOW, 2          ; 66BC
    snd_rest 19                   ; 66BF
    snd_drum DRUM_LOW, 2          ; 66C2
    snd_rest 42                   ; 66C5
    snd_end $00                   ; 66C8

; Song 0, channel 1
Song0_Ch1:: ; $66CA
    snd_delay 0                   ; 66CA
    snd_duty $80, 0               ; 66CB
    snd_env $C2, 0                ; 66CE
    snd_note C_5, 5               ; 66D1
    snd_rest 10                   ; 66D4
    snd_note E_5, 5               ; 66D7
    snd_note G_5, 5               ; 66DA
    snd_rest 16                   ; 66DD
    snd_note B_4, 5               ; 66E0
    snd_rest 10                   ; 66E3
    snd_note E_5, 5               ; 66E6
    snd_note G_5, 4               ; 66E9
    snd_rest 17                   ; 66EC
    snd_note A_4, 4               ; 66EF
    snd_rest 11                   ; 66F2
    snd_note C_5, 4               ; 66F5
    snd_note E_5, 5               ; 66F8
    snd_rest 16                   ; 66FB
    snd_note G_4, 5               ; 66FE
    snd_rest 10                   ; 6701
    snd_note C_5, 5               ; 6704
    snd_note E_5, 5               ; 6707
    snd_rest 16                   ; 670A
    snd_note F_4, 4               ; 670D
    snd_rest 11                   ; 6710
    snd_note A_4, 4               ; 6713
    snd_note C_5, 5               ; 6716
    snd_rest 16                   ; 6719
    snd_note G_4, 5               ; 671C
    snd_rest 10                   ; 671F
    snd_note B_4, 5               ; 6722
    snd_note D_5, 5               ; 6725
    snd_rest 16                   ; 6728
    snd_note C_5, 4               ; 672B
    snd_rest 11                   ; 672E
    snd_note E_5, 5               ; 6731
    snd_note G_5, 4               ; 6734
    snd_rest 39                   ; 6737
    snd_note G_5, 5               ; 673A
    snd_rest 27                   ; 673D
    snd_note G_6, 3               ; 6740
    snd_rest 7                    ; 6743
    snd_note G_6, 3               ; 6746
    snd_rest 6                    ; 6749
    snd_note G_6, 3               ; 674C
    snd_rest 7                    ; 674F
    snd_note G_6, 18              ; 6752
    snd_rest 2                    ; 6755
    snd_note F_6, 14              ; 6758
    snd_rest 1                    ; 675B
    snd_note G_6, 5               ; 675E
    snd_note C_6, 31              ; 6761
    snd_rest 70                   ; 6764
    snd_note F_6, 3               ; 6767
    snd_rest 6                    ; 676A
    snd_note F_6, 3               ; 676D
    snd_rest 6                    ; 6770
    snd_note F_6, 3               ; 6773
    snd_rest 7                    ; 6776
    snd_note F_6, 13              ; 6779
    snd_rest 19                   ; 677C
    snd_note G_6, 3               ; 677F
    snd_rest 6                    ; 6782
    snd_note G_6, 13              ; 6785
    snd_rest 20                   ; 6788
    snd_note C_6, 3               ; 678B
    snd_rest 6                    ; 678E
    snd_note C_6, 17              ; 6791
    snd_rest 38                   ; 6794
    snd_note G_6, 3               ; 6797
    snd_rest 6                    ; 679A
    snd_note G_6, 3               ; 679D
    snd_rest 7                    ; 67A0
    snd_note G_6, 3               ; 67A3
    snd_rest 6                    ; 67A6
    snd_note G_6, 19              ; 67A9
    snd_rest 2                    ; 67AC
    snd_note F_6, 14              ; 67AF
    snd_rest 1                    ; 67B2
    snd_note G_6, 4               ; 67B5
    snd_rest 0                    ; 67B8
    snd_note C_6, 30              ; 67BB
    snd_rest 70                   ; 67BE
    snd_note F_6, 3               ; 67C1
    snd_rest 7                    ; 67C4
    snd_note F_6, 3               ; 67C7
    snd_rest 6                    ; 67CA
    snd_note F_6, 3               ; 67CD
    snd_rest 6                    ; 67D0
    snd_note F_6, 13              ; 67D3
    snd_rest 19                   ; 67D6
    snd_note G_6, 3               ; 67D9
    snd_rest 7                    ; 67DC
    snd_note G_6, 12              ; 67DF
    snd_rest 20                   ; 67E2
    snd_note C_6, 4               ; 67E5
    snd_rest 5                    ; 67E8
    snd_note C_6, 17              ; 67EB
    snd_rest 27                   ; 67EE
    snd_note A_5, 5               ; 67F1
    snd_rest 4                    ; 67F4
    snd_note Cs6, 5               ; 67F7
    snd_rest 5                    ; 67FA
    snd_note E_6, 4               ; 67FD
    snd_rest 5                    ; 6800
    snd_note Cs6, 5               ; 6803
    snd_rest 5                    ; 6806
    snd_note A_5, 4               ; 6809
    snd_rest 5                    ; 680C
    snd_note Cs6, 5               ; 680F
    snd_rest 4                    ; 6812
    snd_note Gs6, 5               ; 6815
    snd_rest 5                    ; 6818
    snd_note Cs6, 4               ; 681B
    snd_rest 5                    ; 681E
    snd_note A_5, 5               ; 6821
    snd_rest 5                    ; 6824
    snd_note Cs6, 4               ; 6827
    snd_rest 5                    ; 682A
    snd_note E_6, 5               ; 682D
    snd_rest 4                    ; 6830
    snd_note Cs6, 5               ; 6833
    snd_rest 5                    ; 6836
    snd_note A_5, 4               ; 6839
    snd_rest 5                    ; 683C
    snd_note Cs6, 5               ; 683F
    snd_rest 5                    ; 6842
    snd_note Fs6, 4               ; 6845
    snd_rest 5                    ; 6848
    snd_note Cs6, 5               ; 684B
    snd_rest 4                    ; 684E
    snd_note A_5, 5               ; 6851
    snd_rest 16                   ; 6854
    snd_note Cs6, 5               ; 6857
    snd_rest 16                   ; 685A
    snd_note E_6, 5               ; 685D
    snd_rest 4                    ; 6860
    snd_note Cs6, 5               ; 6863
    snd_rest 5                    ; 6866
    snd_note C_6, 4               ; 6869
    snd_rest 5                    ; 686C
    snd_note Cs6, 5               ; 686F
    snd_rest 27                   ; 6872
    snd_note Cs6, 5               ; 6875
    snd_rest 27                   ; 6878
    snd_note Cs6, 5               ; 687B
    snd_note C_6, 5               ; 687E
    snd_note Cs6, 4               ; 6881
    snd_rest 5                    ; 6884
    snd_note Cs6, 5               ; 6887
    snd_rest 255                  ; 688A
    snd_wait $00, 125             ; 688D
    snd_note G_6, 5               ; 6890
    snd_rest 5                    ; 6893
    snd_note G_6, 5               ; 6896
    snd_rest 4                    ; 6899
    snd_note G_6, 5               ; 689C
    snd_rest 5                    ; 689F
    snd_note G_6, 18              ; 68A2
    snd_rest 2                    ; 68A5
    snd_note F_6, 14              ; 68A8
    snd_rest 2                    ; 68AB
    snd_note G_6, 4               ; 68AE
    snd_note C_6, 31              ; 68B1
    snd_rest 70                   ; 68B4
    snd_note F_6, 4               ; 68B7
    snd_rest 5                    ; 68BA
    snd_note F_6, 5               ; 68BD
    snd_rest 5                    ; 68C0
    snd_note F_6, 4               ; 68C3
    snd_rest 5                    ; 68C6
    snd_note F_6, 13              ; 68C9
    snd_rest 19                   ; 68CC
    snd_note G_6, 5               ; 68CF
    snd_rest 5                    ; 68D2
    snd_note G_6, 12              ; 68D5
    snd_rest 20                   ; 68D8
    snd_note C_6, 4               ; 68DB
    snd_rest 5                    ; 68DE
    snd_note C_6, 17              ; 68E1
    snd_rest 38                   ; 68E4
    snd_note G_6, 5               ; 68E7
    snd_rest 4                    ; 68EA
    snd_note G_6, 5               ; 68ED
    snd_rest 5                    ; 68F0
    snd_note G_6, 5               ; 68F3
    snd_rest 4                    ; 68F6
    snd_note G_6, 19              ; 68F9
    snd_rest 2                    ; 68FC
    snd_note F_6, 14              ; 68FF
    snd_rest 1                    ; 6902
    snd_note G_6, 5               ; 6905
    snd_note C_6, 30              ; 6908
    snd_rest 70                   ; 690B
    snd_note F_6, 5               ; 690E
    snd_rest 5                    ; 6911
    snd_note F_6, 4               ; 6914
    snd_rest 5                    ; 6917
    snd_note F_6, 5               ; 691A
    snd_rest 4                    ; 691D
    snd_note F_6, 13              ; 6920
    snd_rest 20                   ; 6923
    snd_note G_6, 4               ; 6926
    snd_rest 5                    ; 6929
    snd_note G_6, 12              ; 692C
    snd_rest 20                   ; 692F
    snd_note C_6, 5               ; 6932
    snd_rest 5                    ; 6935
    snd_note C_6, 16              ; 6938
    snd_rest 27                   ; 693B
    snd_note A_5, 5               ; 693E
    snd_rest 5                    ; 6941
    snd_note Cs6, 4               ; 6944
    snd_rest 5                    ; 6947
    snd_note E_6, 5               ; 694A
    snd_rest 4                    ; 694D
    snd_note Cs6, 5               ; 6950
    snd_rest 5                    ; 6953
    snd_note A_5, 4               ; 6956
    snd_rest 5                    ; 6959
    snd_note Cs6, 5               ; 695C
    snd_rest 5                    ; 695F
    snd_note Gs6, 4               ; 6962
    snd_rest 5                    ; 6965
    snd_note Cs6, 5               ; 6968
    snd_rest 4                    ; 696B
    snd_note A_5, 5               ; 696E
    snd_rest 5                    ; 6971
    snd_note Cs6, 4               ; 6974
    snd_rest 5                    ; 6977
    snd_note E_6, 5               ; 697A
    snd_rest 4                    ; 697D
    snd_note Cs6, 5               ; 6980
    snd_rest 5                    ; 6983
    snd_note A_5, 5               ; 6986
    snd_rest 4                    ; 6989
    snd_note Cs6, 5               ; 698C
    snd_rest 5                    ; 698F
    snd_note Fs6, 4               ; 6992
    snd_rest 5                    ; 6995
    snd_note Cs6, 5               ; 6998
    snd_rest 4                    ; 699B
    snd_note A_5, 5               ; 699E
    snd_rest 16                   ; 69A1
    snd_note Cs6, 5               ; 69A4
    snd_rest 16                   ; 69A7
    snd_note E_6, 5               ; 69AA
    snd_rest 4                    ; 69AD
    snd_note Cs6, 5               ; 69B0
    snd_rest 5                    ; 69B3
    snd_note C_6, 4               ; 69B6
    snd_rest 5                    ; 69B9
    snd_note Cs6, 5               ; 69BC
    snd_rest 27                   ; 69BF
    snd_note Cs6, 5               ; 69C2
    snd_rest 28                   ; 69C5
    snd_note Cs6, 4               ; 69C8
    snd_note C_6, 5               ; 69CB
    snd_note Cs6, 5               ; 69CE
    snd_rest 4                    ; 69D1
    snd_note Cs6, 5               ; 69D4
    snd_rest 5                    ; 69D7
    snd_note A_5, 4               ; 69DA
    snd_rest 5                    ; 69DD
    snd_note Cs6, 5               ; 69E0
    snd_rest 5                    ; 69E3
    snd_note E_6, 4               ; 69E6
    snd_rest 5                    ; 69E9
    snd_note Cs6, 5               ; 69EC
    snd_rest 4                    ; 69EF
    snd_note A_5, 5               ; 69F2
    snd_rest 5                    ; 69F5
    snd_note Cs6, 4               ; 69F8
    snd_rest 5                    ; 69FB
    snd_note Gs6, 5               ; 69FE
    snd_rest 4                    ; 6A01
    snd_note Cs6, 5               ; 6A04
    snd_rest 5                    ; 6A07
    snd_note A_5, 5               ; 6A0A
    snd_rest 4                    ; 6A0D
    snd_note Cs6, 5               ; 6A10
    snd_rest 5                    ; 6A13
    snd_note E_6, 4               ; 6A16
    snd_rest 5                    ; 6A19
    snd_note Cs6, 5               ; 6A1C
    snd_rest 4                    ; 6A1F
    snd_note A_5, 5               ; 6A22
    snd_rest 5                    ; 6A25
    snd_note Cs6, 5               ; 6A28
    snd_rest 4                    ; 6A2B
    snd_note Fs6, 5               ; 6A2E
    snd_rest 5                    ; 6A31
    snd_note Cs6, 4               ; 6A34
    snd_rest 5                    ; 6A37
    snd_note A_5, 5               ; 6A3A
    snd_rest 16                   ; 6A3D
    snd_note Cs6, 4               ; 6A40
    snd_rest 17                   ; 6A43
    snd_note E_6, 4               ; 6A46
    snd_rest 5                    ; 6A49
    snd_note Cs6, 5               ; 6A4C
    snd_rest 4                    ; 6A4F
    snd_note C_6, 5               ; 6A52
    snd_rest 5                    ; 6A55
    snd_note Cs6, 4               ; 6A58
    snd_rest 28                   ; 6A5B
    snd_note Cs6, 5               ; 6A5E
    snd_rest 27                   ; 6A61
    snd_note Cs6, 5               ; 6A64
    snd_note C_6, 4               ; 6A67
    snd_note Cs6, 5               ; 6A6A
    snd_rest 5                    ; 6A6D
    snd_note Cs6, 5               ; 6A70
    snd_rest 4                    ; 6A73
    snd_note A_5, 5               ; 6A76
    snd_rest 5                    ; 6A79
    snd_note Cs6, 4               ; 6A7C
    snd_rest 5                    ; 6A7F
    snd_note E_6, 5               ; 6A82
    snd_rest 4                    ; 6A85
    snd_note Cs6, 5               ; 6A88
    snd_rest 5                    ; 6A8B
    snd_note A_5, 5               ; 6A8E
    snd_rest 4                    ; 6A91
    snd_note Cs6, 5               ; 6A94
    snd_rest 5                    ; 6A97
    snd_note Gs6, 4               ; 6A9A
    snd_rest 5                    ; 6A9D
    snd_note Cs6, 5               ; 6AA0
    snd_rest 4                    ; 6AA3
    snd_note A_5, 5               ; 6AA6
    snd_rest 5                    ; 6AA9
    snd_note Cs6, 4               ; 6AAC
    snd_rest 5                    ; 6AAF
    snd_note E_6, 5               ; 6AB2
    snd_rest 5                    ; 6AB5
    snd_note Cs6, 4               ; 6AB8
    snd_rest 5                    ; 6ABB
    snd_note A_5, 5               ; 6ABE
    snd_rest 4                    ; 6AC1
    snd_note Cs6, 5               ; 6AC4
    snd_rest 5                    ; 6AC7
    snd_note Fs6, 4               ; 6ACA
    snd_rest 5                    ; 6ACD
    snd_note Cs6, 5               ; 6AD0
    snd_rest 5                    ; 6AD3
    snd_note A_5, 4               ; 6AD6
    snd_rest 16                   ; 6AD9
    snd_note Cs6, 5               ; 6ADC
    snd_rest 16                   ; 6ADF
    snd_note E_6, 5               ; 6AE2
    snd_rest 4                    ; 6AE5
    snd_note Cs6, 5               ; 6AE8
    snd_rest 5                    ; 6AEB
    snd_note C_6, 5               ; 6AEE
    snd_rest 4                    ; 6AF1
    snd_note Cs6, 5               ; 6AF4
    snd_rest 27                   ; 6AF7
    snd_note Cs6, 5               ; 6AFA
    snd_rest 26                   ; 6AFD
    snd_note Cs6, 4               ; 6B00
    snd_note C_6, 5               ; 6B03
    snd_note Cs6, 5               ; 6B06
    snd_rest 4                    ; 6B09
    snd_note Cs6, 5               ; 6B0C
    snd_rest 5                    ; 6B0F
    snd_end $00                   ; 6B12

; Song 0, channel 2
Song0_Ch2:: ; $6B14
    snd_delay 0                   ; 6B14
    snd_duty $80, 0               ; 6B15
    snd_env $C2, 0                ; 6B18
    snd_note C_5, 4               ; 6B1B
    snd_rest 5                    ; 6B1E
    snd_note E_5, 5               ; 6B21
    snd_rest 5                    ; 6B24
    snd_note E_5, 4               ; 6B27
    snd_rest 16                   ; 6B2A
    snd_note B_4, 5               ; 6B2D
    snd_rest 5                    ; 6B30
    snd_note E_5, 4               ; 6B33
    snd_rest 5                    ; 6B36
    snd_note E_5, 5               ; 6B39
    snd_rest 16                   ; 6B3C
    snd_note A_4, 5               ; 6B3F
    snd_rest 4                    ; 6B42
    snd_note C_5, 5               ; 6B45
    snd_rest 5                    ; 6B48
    snd_note C_5, 4               ; 6B4B
    snd_rest 16                   ; 6B4E
    snd_note G_4, 5               ; 6B51
    snd_rest 5                    ; 6B54
    snd_note C_5, 5               ; 6B57
    snd_rest 4                    ; 6B5A
    snd_note C_5, 5               ; 6B5D
    snd_rest 16                   ; 6B60
    snd_note F_4, 5               ; 6B63
    snd_rest 4                    ; 6B66
    snd_note A_4, 5               ; 6B69
    snd_rest 5                    ; 6B6C
    snd_note A_4, 5               ; 6B6F
    snd_rest 16                   ; 6B72
    snd_note G_4, 4               ; 6B75
    snd_rest 5                    ; 6B78
    snd_note B_4, 5               ; 6B7B
    snd_rest 4                    ; 6B7E
    snd_note B_4, 5               ; 6B81
    snd_rest 16                   ; 6B84
    snd_note C_5, 5               ; 6B87
    snd_rest 5                    ; 6B8A
    snd_note E_5, 4               ; 6B8D
    snd_rest 5                    ; 6B90
    snd_note E_5, 5               ; 6B93
    snd_rest 4                    ; 6B96
    snd_note E_5, 5               ; 6B99
    snd_rest 5                    ; 6B9C
    snd_note E_5, 4               ; 6B9F
    snd_rest 5                    ; 6BA2
    snd_note E_5, 5               ; 6BA5
    snd_rest 5                    ; 6BA8
    snd_note G_5, 4               ; 6BAB
    snd_rest 5                    ; 6BAE
    snd_note G_5, 5               ; 6BB1
    snd_rest 4                    ; 6BB4
    snd_note C_5, 5               ; 6BB7
    snd_rest 5                    ; 6BBA
    snd_note E_5, 4               ; 6BBD
    snd_rest 5                    ; 6BC0
    snd_note E_5, 5               ; 6BC3
    snd_rest 16                   ; 6BC6
    snd_note B_4, 5               ; 6BC9
    snd_rest 4                    ; 6BCC
    snd_note E_5, 5               ; 6BCF
    snd_rest 5                    ; 6BD2
    snd_note E_5, 4               ; 6BD5
    snd_rest 16                   ; 6BD8
    snd_note A_4, 5               ; 6BDB
    snd_rest 5                    ; 6BDE
    snd_note C_5, 5               ; 6BE1
    snd_rest 4                    ; 6BE4
    snd_note C_5, 5               ; 6BE7
    snd_rest 16                   ; 6BEA
    snd_note G_4, 5               ; 6BED
    snd_rest 4                    ; 6BF0
    snd_note C_5, 5               ; 6BF3
    snd_rest 5                    ; 6BF6
    snd_note C_5, 5               ; 6BF9
    snd_rest 16                   ; 6BFC
    snd_note F_4, 4               ; 6BFF
    snd_rest 5                    ; 6C02
    snd_note A_4, 5               ; 6C05
    snd_rest 4                    ; 6C08
    snd_note A_4, 5               ; 6C0B
    snd_rest 16                   ; 6C0E
    snd_note G_4, 5               ; 6C11
    snd_rest 5                    ; 6C14
    snd_note B_4, 4               ; 6C17
    snd_rest 5                    ; 6C1A
    snd_note B_4, 5               ; 6C1D
    snd_rest 16                   ; 6C20
    snd_note C_5, 4               ; 6C23
    snd_rest 5                    ; 6C26
    snd_note E_5, 5               ; 6C29
    snd_rest 5                    ; 6C2C
    snd_note E_5, 4               ; 6C2F
    snd_rest 5                    ; 6C32
    snd_note E_5, 5               ; 6C35
    snd_rest 4                    ; 6C38
    snd_note E_5, 5               ; 6C3B
    snd_rest 5                    ; 6C3E
    snd_note E_5, 4               ; 6C41
    snd_rest 5                    ; 6C44
    snd_note G_5, 5               ; 6C47
    snd_rest 4                    ; 6C4A
    snd_note G_5, 5               ; 6C4D
    snd_rest 5                    ; 6C50
    snd_note C_5, 5               ; 6C53
    snd_rest 4                    ; 6C56
    snd_note E_5, 5               ; 6C59
    snd_rest 5                    ; 6C5C
    snd_note E_5, 4               ; 6C5F
    snd_rest 16                   ; 6C62
    snd_note B_4, 5               ; 6C65
    snd_rest 5                    ; 6C68
    snd_note E_5, 5               ; 6C6B
    snd_rest 4                    ; 6C6E
    snd_note E_5, 5               ; 6C71
    snd_rest 16                   ; 6C74
    snd_note A_4, 5               ; 6C77
    snd_rest 4                    ; 6C7A
    snd_note C_5, 5               ; 6C7D
    snd_rest 5                    ; 6C80
    snd_note C_5, 4               ; 6C83
    snd_rest 17                   ; 6C86
    snd_note G_4, 4               ; 6C89
    snd_rest 5                    ; 6C8C
    snd_note C_5, 5               ; 6C8F
    snd_rest 4                    ; 6C92
    snd_note C_5, 5               ; 6C95
    snd_rest 16                   ; 6C98
    snd_note F_4, 5               ; 6C9B
    snd_rest 5                    ; 6C9E
    snd_note A_4, 4               ; 6CA1
    snd_rest 5                    ; 6CA4
    snd_note A_4, 5               ; 6CA7
    snd_rest 16                   ; 6CAA
    snd_note G_4, 4               ; 6CAD
    snd_rest 5                    ; 6CB0
    snd_note B_4, 5               ; 6CB3
    snd_rest 4                    ; 6CB6
    snd_note B_4, 5               ; 6CB9
    snd_rest 16                   ; 6CBC
    snd_note C_5, 5               ; 6CBF
    snd_rest 5                    ; 6CC2
    snd_note E_5, 4               ; 6CC5
    snd_rest 5                    ; 6CC8
    snd_note E_5, 5               ; 6CCB
    snd_rest 4                    ; 6CCE
    snd_note E_5, 5               ; 6CD1
    snd_rest 5                    ; 6CD4
    snd_note E_5, 5               ; 6CD7
    snd_rest 4                    ; 6CDA
    snd_note E_5, 5               ; 6CDD
    snd_rest 5                    ; 6CE0
    snd_note G_5, 4               ; 6CE3
    snd_rest 5                    ; 6CE6
    snd_note G_5, 5               ; 6CE9
    snd_rest 4                    ; 6CEC
    snd_note A_4, 5               ; 6CEF
    snd_rest 5                    ; 6CF2
    snd_note Cs5, 5               ; 6CF5
    snd_rest 4                    ; 6CF8
    snd_note Cs5, 5               ; 6CFB
    snd_rest 16                   ; 6CFE
    snd_note Gs4, 5               ; 6D01
    snd_rest 4                    ; 6D04
    snd_note Cs5, 5               ; 6D07
    snd_rest 5                    ; 6D0A
    snd_note Cs5, 4               ; 6D0D
    snd_rest 17                   ; 6D10
    snd_note Fs4, 4               ; 6D13
    snd_rest 5                    ; 6D16
    snd_note A_4, 5               ; 6D19
    snd_rest 4                    ; 6D1C
    snd_note A_4, 5               ; 6D1F
    snd_rest 16                   ; 6D22
    snd_note E_4, 5               ; 6D25
    snd_rest 5                    ; 6D28
    snd_note A_4, 4               ; 6D2B
    snd_rest 5                    ; 6D2E
    snd_note A_4, 5               ; 6D31
    snd_rest 16                   ; 6D34
    snd_note D_4, 4               ; 6D37
    snd_rest 5                    ; 6D3A
    snd_note Fs4, 5               ; 6D3D
    snd_rest 4                    ; 6D40
    snd_note Fs4, 5               ; 6D43
    snd_rest 16                   ; 6D46
    snd_note E_4, 5               ; 6D49
    snd_rest 5                    ; 6D4C
    snd_note Gs4, 4               ; 6D4F
    snd_rest 5                    ; 6D52
    snd_note Gs4, 5               ; 6D55
    snd_rest 16                   ; 6D58
    snd_note A_4, 5               ; 6D5B
    snd_rest 4                    ; 6D5E
    snd_note Cs5, 5               ; 6D61
    snd_rest 5                    ; 6D64
    snd_note Cs5, 4               ; 6D67
    snd_rest 5                    ; 6D6A
    snd_note Cs5, 5               ; 6D6D
    snd_rest 4                    ; 6D70
    snd_note Cs5, 5               ; 6D73
    snd_rest 5                    ; 6D76
    snd_note Cs5, 4               ; 6D79
    snd_rest 5                    ; 6D7C
    snd_note E_5, 5               ; 6D7F
    snd_rest 5                    ; 6D82
    snd_note E_5, 4               ; 6D85
    snd_rest 5                    ; 6D88
    snd_note C_5, 5               ; 6D8B
    snd_rest 4                    ; 6D8E
    snd_note E_5, 5               ; 6D91
    snd_rest 5                    ; 6D94
    snd_note E_5, 4               ; 6D97
    snd_rest 17                   ; 6D9A
    snd_note B_4, 4               ; 6D9D
    snd_rest 5                    ; 6DA0
    snd_note E_5, 5               ; 6DA3
    snd_rest 4                    ; 6DA6
    snd_note E_5, 5               ; 6DA9
    snd_rest 16                   ; 6DAC
    snd_note A_4, 5               ; 6DAF
    snd_rest 4                    ; 6DB2
    snd_note C_5, 5               ; 6DB5
    snd_rest 5                    ; 6DB8
    snd_note C_5, 5               ; 6DBB
    snd_rest 16                   ; 6DBE
    snd_note G_4, 4               ; 6DC1
    snd_rest 5                    ; 6DC4
    snd_note C_5, 5               ; 6DC7
    snd_rest 4                    ; 6DCA
    snd_note C_5, 5               ; 6DCD
    snd_rest 16                   ; 6DD0
    snd_note F_4, 5               ; 6DD3
    snd_rest 5                    ; 6DD6
    snd_note A_4, 4               ; 6DD9
    snd_rest 5                    ; 6DDC
    snd_note A_4, 5               ; 6DDF
    snd_rest 16                   ; 6DE2
    snd_note G_4, 4               ; 6DE5
    snd_rest 5                    ; 6DE8
    snd_note B_4, 5               ; 6DEB
    snd_rest 5                    ; 6DEE
    snd_note B_4, 4               ; 6DF1
    snd_rest 16                   ; 6DF4
    snd_note C_5, 5               ; 6DF7
    snd_rest 5                    ; 6DFA
    snd_note E_5, 4               ; 6DFD
    snd_rest 5                    ; 6E00
    snd_note E_5, 5               ; 6E03
    snd_rest 5                    ; 6E06
    snd_note E_5, 4               ; 6E09
    snd_rest 5                    ; 6E0C
    snd_note E_5, 5               ; 6E0F
    snd_rest 4                    ; 6E12
    snd_note E_5, 5               ; 6E15
    snd_rest 5                    ; 6E18
    snd_note G_5, 4               ; 6E1B
    snd_rest 5                    ; 6E1E
    snd_note G_5, 5               ; 6E21
    snd_rest 4                    ; 6E24
    snd_note C_5, 5               ; 6E27
    snd_rest 5                    ; 6E2A
    snd_note E_5, 5               ; 6E2D
    snd_rest 4                    ; 6E30
    snd_note E_5, 5               ; 6E33
    snd_rest 16                   ; 6E36
    snd_note B_4, 5               ; 6E39
    snd_rest 4                    ; 6E3C
    snd_note E_5, 5               ; 6E3F
    snd_rest 5                    ; 6E42
    snd_note E_5, 5               ; 6E45
    snd_rest 16                   ; 6E48
    snd_note A_4, 4               ; 6E4B
    snd_rest 5                    ; 6E4E
    snd_note C_5, 5               ; 6E51
    snd_rest 4                    ; 6E54
    snd_note C_5, 5               ; 6E57
    snd_rest 16                   ; 6E5A
    snd_note G_4, 5               ; 6E5D
    snd_rest 5                    ; 6E60
    snd_note C_5, 4               ; 6E63
    snd_rest 5                    ; 6E66
    snd_note C_5, 5               ; 6E69
    snd_rest 16                   ; 6E6C
    snd_note F_4, 4               ; 6E6F
    snd_rest 5                    ; 6E72
    snd_note A_4, 5               ; 6E75
    snd_rest 5                    ; 6E78
    snd_note A_4, 4               ; 6E7B
    snd_rest 16                   ; 6E7E
    snd_note G_4, 5               ; 6E81
    snd_rest 5                    ; 6E84
    snd_note B_4, 4               ; 6E87
    snd_rest 5                    ; 6E8A
    snd_note B_4, 5               ; 6E8D
    snd_rest 16                   ; 6E90
    snd_note C_5, 5               ; 6E93
    snd_rest 4                    ; 6E96
    snd_note E_5, 5               ; 6E99
    snd_rest 5                    ; 6E9C
    snd_note E_5, 4               ; 6E9F
    snd_rest 5                    ; 6EA2
    snd_note E_5, 5               ; 6EA5
    snd_rest 4                    ; 6EA8
    snd_note E_5, 5               ; 6EAB
    snd_rest 5                    ; 6EAE
    snd_note E_5, 5               ; 6EB1
    snd_rest 4                    ; 6EB4
    snd_note G_5, 5               ; 6EB7
    snd_rest 5                    ; 6EBA
    snd_note G_5, 4               ; 6EBD
    snd_rest 5                    ; 6EC0
    snd_note C_5, 5               ; 6EC3
    snd_rest 4                    ; 6EC6
    snd_note E_5, 5               ; 6EC9
    snd_rest 5                    ; 6ECC
    snd_note E_5, 5               ; 6ECF
    snd_rest 16                   ; 6ED2
    snd_note B_4, 4               ; 6ED5
    snd_rest 5                    ; 6ED8
    snd_note E_5, 5               ; 6EDB
    snd_rest 4                    ; 6EDE
    snd_note E_5, 5               ; 6EE1
    snd_rest 16                   ; 6EE4
    snd_note A_4, 5               ; 6EE7
    snd_rest 5                    ; 6EEA
    snd_note C_5, 4               ; 6EED
    snd_rest 5                    ; 6EF0
    snd_note C_5, 5               ; 6EF3
    snd_rest 16                   ; 6EF6
    snd_note G_4, 4               ; 6EF9
    snd_rest 5                    ; 6EFC
    snd_note C_5, 5               ; 6EFF
    snd_rest 5                    ; 6F02
    snd_note C_5, 4               ; 6F05
    snd_rest 16                   ; 6F08
    snd_note F_4, 5               ; 6F0B
    snd_rest 5                    ; 6F0E
    snd_note A_4, 4               ; 6F11
    snd_rest 5                    ; 6F14
    snd_note A_4, 5               ; 6F17
    snd_rest 16                   ; 6F1A
    snd_note G_4, 5               ; 6F1D
    snd_rest 4                    ; 6F20
    snd_note B_4, 5               ; 6F23
    snd_rest 5                    ; 6F26
    snd_note B_4, 4               ; 6F29
    snd_rest 16                   ; 6F2C
    snd_note C_5, 5               ; 6F2F
    snd_rest 5                    ; 6F32
    snd_note E_5, 5               ; 6F35
    snd_rest 4                    ; 6F38
    snd_note E_5, 5               ; 6F3B
    snd_rest 5                    ; 6F3E
    snd_note E_5, 4               ; 6F41
    snd_rest 5                    ; 6F44
    snd_note E_5, 5               ; 6F47
    snd_rest 4                    ; 6F4A
    snd_note E_5, 5               ; 6F4D
    snd_rest 5                    ; 6F50
    snd_note G_5, 4               ; 6F53
    snd_rest 5                    ; 6F56
    snd_note G_5, 5               ; 6F59
    snd_rest 5                    ; 6F5C
    snd_note A_4, 4               ; 6F5F
    snd_rest 5                    ; 6F62
    snd_note Cs5, 5               ; 6F65
    snd_rest 4                    ; 6F68
    snd_note Cs5, 5               ; 6F6B
    snd_rest 16                   ; 6F6E
    snd_note Gs4, 5               ; 6F71
    snd_rest 5                    ; 6F74
    snd_note Cs5, 4               ; 6F77
    snd_rest 5                    ; 6F7A
    snd_note Cs5, 5               ; 6F7D
    snd_rest 16                   ; 6F80
    snd_note Fs4, 4               ; 6F83
    snd_rest 5                    ; 6F86
    snd_note A_4, 5               ; 6F89
    snd_rest 4                    ; 6F8C
    snd_note A_4, 5               ; 6F8F
    snd_rest 16                   ; 6F92
    snd_note E_4, 5               ; 6F95
    snd_rest 5                    ; 6F98
    snd_note A_4, 4               ; 6F9B
    snd_rest 5                    ; 6F9E
    snd_note A_4, 5               ; 6FA1
    snd_rest 16                   ; 6FA4
    snd_note D_4, 5               ; 6FA7
    snd_rest 4                    ; 6FAA
    snd_note Fs4, 5               ; 6FAD
    snd_rest 5                    ; 6FB0
    snd_note Fs4, 4               ; 6FB3
    snd_rest 16                   ; 6FB6
    snd_note E_4, 5               ; 6FB9
    snd_rest 5                    ; 6FBC
    snd_note Gs4, 5               ; 6FBF
    snd_rest 4                    ; 6FC2
    snd_note Gs4, 5               ; 6FC5
    snd_rest 16                   ; 6FC8
    snd_note A_4, 5               ; 6FCB
    snd_rest 4                    ; 6FCE
    snd_note Cs5, 5               ; 6FD1
    snd_rest 5                    ; 6FD4
    snd_note Cs5, 4               ; 6FD7
    snd_rest 5                    ; 6FDA
    snd_note Cs5, 5               ; 6FDD
    snd_rest 5                    ; 6FE0
    snd_note Cs5, 4               ; 6FE3
    snd_rest 5                    ; 6FE6
    snd_note Cs5, 5               ; 6FE9
    snd_rest 4                    ; 6FEC
    snd_note E_5, 5               ; 6FEF
    snd_rest 5                    ; 6FF2
    snd_note E_5, 4               ; 6FF5
    snd_rest 11                   ; 6FF8
    snd_note A_4, 5               ; 6FFB
    snd_rest 4                    ; 6FFE
    snd_note Cs5, 5               ; 7001
    snd_rest 5                    ; 7004
    snd_note Cs5, 4               ; 7007
    snd_rest 16                   ; 700A
    snd_note Gs4, 5               ; 700D
    snd_rest 5                    ; 7010
    snd_note Cs5, 4               ; 7013
    snd_rest 5                    ; 7016
    snd_note Cs5, 5               ; 7019
    snd_rest 16                   ; 701C
    snd_note Fs4, 5               ; 701F
    snd_rest 4                    ; 7022
    snd_note A_4, 5               ; 7025
    snd_rest 5                    ; 7028
    snd_note A_4, 4               ; 702B
    snd_rest 17                   ; 702E
    snd_note E_4, 4               ; 7031
    snd_rest 5                    ; 7034
    snd_note A_4, 5               ; 7037
    snd_rest 4                    ; 703A
    snd_note A_4, 5               ; 703D
    snd_rest 16                   ; 7040
    snd_note D_4, 5               ; 7043
    snd_rest 4                    ; 7046
    snd_note Fs4, 5               ; 7049
    snd_rest 5                    ; 704C
    snd_note Fs4, 5               ; 704F
    snd_rest 16                   ; 7052
    snd_note E_4, 4               ; 7055
    snd_rest 5                    ; 7058
    snd_note Gs4, 5               ; 705B
    snd_rest 4                    ; 705E
    snd_note Gs4, 5               ; 7061
    snd_rest 16                   ; 7064
    snd_note A_4, 5               ; 7067
    snd_rest 5                    ; 706A
    snd_note Cs5, 4               ; 706D
    snd_rest 5                    ; 7070
    snd_note Cs5, 5               ; 7073
    snd_rest 4                    ; 7076
    snd_note Cs5, 5               ; 7079
    snd_rest 5                    ; 707C
    snd_note Cs5, 4               ; 707F
    snd_rest 5                    ; 7082
    snd_note Cs5, 5               ; 7085
    snd_rest 5                    ; 7088
    snd_note E_5, 4               ; 708B
    snd_rest 5                    ; 708E
    snd_note E_5, 5               ; 7091
    snd_rest 4                    ; 7094
    snd_note A_4, 5               ; 7097
    snd_rest 5                    ; 709A
    snd_note Cs5, 4               ; 709D
    snd_rest 5                    ; 70A0
    snd_note Cs5, 5               ; 70A3
    snd_rest 16                   ; 70A6
    snd_note Gs4, 5               ; 70A9
    snd_rest 4                    ; 70AC
    snd_note Cs5, 5               ; 70AF
    snd_rest 5                    ; 70B2
    snd_note Cs5, 4               ; 70B5
    snd_rest 16                   ; 70B8
    snd_note Fs4, 5               ; 70BB
    snd_rest 5                    ; 70BE
    snd_note A_4, 5               ; 70C1
    snd_rest 4                    ; 70C4
    snd_note A_4, 5               ; 70C7
    snd_rest 16                   ; 70CA
    snd_note E_4, 5               ; 70CD
    snd_rest 4                    ; 70D0
    snd_note A_4, 5               ; 70D3
    snd_rest 5                    ; 70D6
    snd_note A_4, 5               ; 70D9
    snd_rest 16                   ; 70DC
    snd_note D_4, 4               ; 70DF
    snd_rest 5                    ; 70E2
    snd_note Fs4, 5               ; 70E5
    snd_rest 4                    ; 70E8
    snd_note Fs4, 5               ; 70EB
    snd_rest 16                   ; 70EE
    snd_note E_4, 5               ; 70F1
    snd_rest 5                    ; 70F4
    snd_note Gs4, 4               ; 70F7
    snd_rest 5                    ; 70FA
    snd_note Gs4, 5               ; 70FD
    snd_rest 16                   ; 7100
    snd_note A_4, 4               ; 7103
    snd_rest 5                    ; 7106
    snd_note Cs5, 5               ; 7109
    snd_rest 5                    ; 710C
    snd_note Cs5, 4               ; 710F
    snd_rest 5                    ; 7112
    snd_note Cs5, 8               ; 7115
    snd_note Cs5, 5               ; 7118
    snd_rest 5                    ; 711B
    snd_note Cs5, 4               ; 711E
    snd_rest 5                    ; 7121
    snd_note E_5, 5               ; 7124
    snd_rest 4                    ; 7127
    snd_note E_5, 5               ; 712A
    snd_end $00                   ; 712D

; Song 0, channel 3: a bass line for the wave channel (one octave below the names).
; Never heard: the driver reads it from $716B instead (MusicSetup bug), in 4-byte steps.
Song0_Ch3:: ; $712F
    snd_delay 184                 ; 712F
    snd_note F_2, 5               ; 7130
    snd_rest 5                    ; 7133
    snd_note F_3, 5               ; 7136
    snd_rest 4                    ; 7139
    snd_note A_3, 5               ; 713C
    snd_rest 16                   ; 713F
    snd_note G_2, 5               ; 7142
    snd_rest 4                    ; 7145
    snd_note G_3, 5               ; 7148
    snd_rest 5                    ; 714B
    snd_note B_3, 5               ; 714E
    snd_rest 16                   ; 7151
    snd_note C_3, 4               ; 7154
    snd_rest 5                    ; 7157
    snd_note C_4, 5               ; 715A
    snd_rest 4                    ; 715D
    snd_note E_4, 5               ; 7160
    snd_rest 5                    ; 7163
    snd_note C_3, 4               ; 7166
    snd_rest 5                    ; 7169
    snd_note C_4, 5               ; 716C
    snd_rest 5                    ; 716F
    snd_note E_4, 4               ; 7172
    snd_rest 5                    ; 7175
    snd_note C_3, 5               ; 7178
    snd_rest 4                    ; 717B
    snd_note C_4, 5               ; 717E
    snd_rest 5                    ; 7181
    snd_note C_3, 4               ; 7184
    snd_rest 5                    ; 7187
    snd_note C_4, 5               ; 718A
    snd_rest 5                    ; 718D
    snd_note E_4, 4               ; 7190
    snd_rest 16                   ; 7193
    snd_note B_2, 5               ; 7196
    snd_rest 5                    ; 7199
    snd_note C_4, 4               ; 719C
    snd_rest 5                    ; 719F
    snd_note E_4, 5               ; 71A2
    snd_rest 16                   ; 71A5
    snd_note A_2, 5               ; 71A8
    snd_rest 4                    ; 71AB
    snd_note A_3, 5               ; 71AE
    snd_rest 5                    ; 71B1
    snd_note C_4, 4               ; 71B4
    snd_rest 16                   ; 71B7
    snd_note G_2, 5               ; 71BA
    snd_rest 5                    ; 71BD
    snd_note A_3, 5               ; 71C0
    snd_rest 4                    ; 71C3
    snd_note C_4, 5               ; 71C6
    snd_rest 16                   ; 71C9
    snd_note F_2, 5               ; 71CC
    snd_rest 4                    ; 71CF
    snd_note F_3, 5               ; 71D2
    snd_rest 5                    ; 71D5
    snd_note A_3, 4               ; 71D8
    snd_rest 17                   ; 71DB
    snd_note G_2, 4               ; 71DE
    snd_rest 5                    ; 71E1
    snd_note G_3, 5               ; 71E4
    snd_rest 4                    ; 71E7
    snd_note B_3, 5               ; 71EA
    snd_rest 16                   ; 71ED
    snd_note C_3, 5               ; 71F0
    snd_rest 5                    ; 71F3
    snd_note C_4, 4               ; 71F6
    snd_rest 5                    ; 71F9
    snd_note E_4, 5               ; 71FC
    snd_rest 4                    ; 71FF
    snd_note C_3, 5               ; 7202
    snd_rest 5                    ; 7205
    snd_note C_4, 4               ; 7208
    snd_rest 5                    ; 720B
    snd_note E_4, 5               ; 720E
    snd_rest 4                    ; 7211
    snd_note C_3, 5               ; 7214
    snd_rest 5                    ; 7217
    snd_note C_4, 5               ; 721A
    snd_rest 4                    ; 721D
    snd_note C_3, 5               ; 7220
    snd_rest 5                    ; 7223
    snd_note C_4, 4               ; 7226
    snd_rest 5                    ; 7229
    snd_note E_4, 5               ; 722C
    snd_rest 16                   ; 722F
    snd_note B_2, 5               ; 7232
    snd_rest 4                    ; 7235
    snd_note C_4, 5               ; 7238
    snd_rest 5                    ; 723B
    snd_note E_4, 4               ; 723E
    snd_rest 16                   ; 7241
    snd_note A_2, 5               ; 7244
    snd_rest 5                    ; 7247
    snd_note A_3, 4               ; 724A
    snd_rest 5                    ; 724D
    snd_note C_4, 5               ; 7250
    snd_rest 16                   ; 7253
    snd_note G_2, 5               ; 7256
    snd_rest 4                    ; 7259
    snd_note A_3, 5               ; 725C
    snd_rest 5                    ; 725F
    snd_note C_4, 4               ; 7262
    snd_rest 17                   ; 7265
    snd_note F_2, 4               ; 7268
    snd_rest 5                    ; 726B
    snd_note F_3, 5               ; 726E
    snd_rest 4                    ; 7271
    snd_note A_3, 5               ; 7274
    snd_rest 16                   ; 7277
    snd_note G_2, 5               ; 727A
    snd_rest 5                    ; 727D
    snd_note G_3, 4               ; 7280
    snd_rest 5                    ; 7283
    snd_note B_3, 5               ; 7286
    snd_rest 16                   ; 7289
    snd_note C_3, 4               ; 728C
    snd_rest 5                    ; 728F
    snd_note C_4, 5               ; 7292
    snd_rest 4                    ; 7295
    snd_note E_4, 5               ; 7298
    snd_rest 5                    ; 729B
    snd_note C_3, 5               ; 729E
    snd_rest 4                    ; 72A1
    snd_note C_4, 5               ; 72A4
    snd_rest 5                    ; 72A7
    snd_note E_4, 4               ; 72AA
    snd_rest 5                    ; 72AD
    snd_note C_3, 5               ; 72B0
    snd_rest 4                    ; 72B3
    snd_note C_4, 5               ; 72B6
    snd_rest 5                    ; 72B9
    snd_note A_2, 5               ; 72BC
    snd_rest 4                    ; 72BF
    snd_note A_3, 5               ; 72C2
    snd_rest 5                    ; 72C5
    snd_note Cs4, 4               ; 72C8
    snd_rest 16                   ; 72CB
    snd_note Gs2, 5               ; 72CE
    snd_rest 5                    ; 72D1
    snd_note A_3, 4               ; 72D4
    snd_rest 5                    ; 72D7
    snd_note Cs4, 5               ; 72DA
    snd_rest 16                   ; 72DD
    snd_note Fs2, 5               ; 72E0
    snd_rest 4                    ; 72E3
    snd_note Fs3, 5               ; 72E6
    snd_rest 5                    ; 72E9
    snd_note A_3, 4               ; 72EC
    snd_rest 17                   ; 72EF
    snd_note E_2, 4               ; 72F2
    snd_rest 5                    ; 72F5
    snd_note Fs3, 5               ; 72F8
    snd_rest 4                    ; 72FB
    snd_note A_3, 5               ; 72FE
    snd_rest 16                   ; 7301
    snd_note D_2, 5               ; 7304
    snd_rest 4                    ; 7307
    snd_note D_3, 5               ; 730A
    snd_rest 5                    ; 730D
    snd_note Fs3, 5               ; 7310
    snd_rest 16                   ; 7313
    snd_note E_2, 4               ; 7316
    snd_rest 5                    ; 7319
    snd_note E_3, 5               ; 731C
    snd_rest 4                    ; 731F
    snd_note Gs3, 5               ; 7322
    snd_rest 16                   ; 7325
    snd_note A_2, 5               ; 7328
    snd_rest 5                    ; 732B
    snd_note A_3, 4               ; 732E
    snd_rest 5                    ; 7331
    snd_note Cs4, 5               ; 7334
    snd_rest 4                    ; 7337
    snd_note A_2, 5               ; 733A
    snd_rest 5                    ; 733D
    snd_note A_3, 4               ; 7340
    snd_rest 5                    ; 7343
    snd_note Cs4, 5               ; 7346
    snd_rest 5                    ; 7349
    snd_note A_2, 4               ; 734C
    snd_rest 5                    ; 734F
    snd_note A_3, 5               ; 7352
    snd_rest 4                    ; 7355
    snd_note C_3, 5               ; 7358
    snd_rest 5                    ; 735B
    snd_note C_4, 4               ; 735E
    snd_rest 5                    ; 7361
    snd_note E_4, 5               ; 7364
    snd_rest 16                   ; 7367
    snd_note B_2, 5               ; 736A
    snd_rest 4                    ; 736D
    snd_note C_4, 5               ; 7370
    snd_rest 5                    ; 7373
    snd_note E_4, 4               ; 7376
    snd_rest 16                   ; 7379
    snd_note A_2, 5               ; 737C
    snd_rest 5                    ; 737F
    snd_note A_3, 5               ; 7382
    snd_rest 4                    ; 7385
    snd_note C_4, 5               ; 7388
    snd_rest 16                   ; 738B
    snd_note G_2, 5               ; 738E
    snd_rest 4                    ; 7391
    snd_note A_3, 5               ; 7394
    snd_rest 5                    ; 7397
    snd_note C_4, 5               ; 739A
    snd_rest 16                   ; 739D
    snd_note F_2, 4               ; 73A0
    snd_rest 5                    ; 73A3
    snd_note F_3, 5               ; 73A6
    snd_rest 4                    ; 73A9
    snd_note A_3, 5               ; 73AC
    snd_rest 16                   ; 73AF
    snd_note G_2, 5               ; 73B2
    snd_rest 5                    ; 73B5
    snd_note G_3, 4               ; 73B8
    snd_rest 5                    ; 73BB
    snd_note B_3, 5               ; 73BE
    snd_rest 16                   ; 73C1
    snd_note C_3, 4               ; 73C4
    snd_rest 5                    ; 73C7
    snd_note C_4, 5               ; 73CA
    snd_rest 5                    ; 73CD
    snd_note E_4, 4               ; 73D0
    snd_rest 5                    ; 73D3
    snd_note C_3, 5               ; 73D6
    snd_rest 4                    ; 73D9
    snd_note C_4, 5               ; 73DC
    snd_rest 5                    ; 73DF
    snd_note E_4, 4               ; 73E2
    snd_rest 5                    ; 73E5
    snd_note C_3, 5               ; 73E8
    snd_rest 5                    ; 73EB
    snd_note C_4, 4               ; 73EE
    snd_rest 5                    ; 73F1
    snd_note C_3, 5               ; 73F4
    snd_rest 4                    ; 73F7
    snd_note C_4, 5               ; 73FA
    snd_rest 5                    ; 73FD
    snd_note E_4, 4               ; 7400
    snd_rest 16                   ; 7403
    snd_note B_2, 5               ; 7406
    snd_rest 5                    ; 7409
    snd_note C_4, 5               ; 740C
    snd_rest 4                    ; 740F
    snd_note E_4, 5               ; 7412
    snd_rest 16                   ; 7415
    snd_note A_2, 5               ; 7418
    snd_rest 4                    ; 741B
    snd_note A_3, 5               ; 741E
    snd_rest 5                    ; 7421
    snd_note C_4, 5               ; 7424
    snd_rest 16                   ; 7427
    snd_note G_2, 4               ; 742A
    snd_rest 5                    ; 742D
    snd_note A_3, 5               ; 7430
    snd_rest 4                    ; 7433
    snd_note C_4, 5               ; 7436
    snd_rest 16                   ; 7439
    snd_note F_2, 5               ; 743C
    snd_rest 5                    ; 743F
    snd_note F_3, 4               ; 7442
    snd_rest 5                    ; 7445
    snd_note A_3, 5               ; 7448
    snd_rest 16                   ; 744B
    snd_note G_2, 4               ; 744E
    snd_rest 5                    ; 7451
    snd_note G_3, 5               ; 7454
    snd_rest 5                    ; 7457
    snd_note B_3, 4               ; 745A
    snd_rest 16                   ; 745D
    snd_note C_3, 5               ; 7460
    snd_rest 5                    ; 7463
    snd_note C_4, 4               ; 7466
    snd_rest 5                    ; 7469
    snd_note E_4, 5               ; 746C
    snd_rest 4                    ; 746F
    snd_note C_3, 5               ; 7472
    snd_rest 5                    ; 7475
    snd_note C_4, 5               ; 7478
    snd_rest 4                    ; 747B
    snd_note E_4, 5               ; 747E
    snd_rest 5                    ; 7481
    snd_note C_3, 4               ; 7484
    snd_rest 5                    ; 7487
    snd_note C_4, 5               ; 748A
    snd_rest 4                    ; 748D
    snd_note C_3, 5               ; 7490
    snd_rest 5                    ; 7493
    snd_note C_4, 5               ; 7496
    snd_rest 4                    ; 7499
    snd_note E_4, 5               ; 749C
    snd_rest 16                   ; 749F
    snd_note B_2, 5               ; 74A2
    snd_rest 4                    ; 74A5
    snd_note C_4, 5               ; 74A8
    snd_rest 5                    ; 74AB
    snd_note E_4, 4               ; 74AE
    snd_rest 17                   ; 74B1
    snd_note A_2, 4               ; 74B4
    snd_rest 5                    ; 74B7
    snd_note A_3, 5               ; 74BA
    snd_rest 4                    ; 74BD
    snd_note C_4, 5               ; 74C0
    snd_rest 16                   ; 74C3
    snd_note G_2, 5               ; 74C6
    snd_rest 5                    ; 74C9
    snd_note A_3, 4               ; 74CC
    snd_rest 5                    ; 74CF
    snd_note C_4, 5               ; 74D2
    snd_rest 16                   ; 74D5
    snd_note F_2, 4               ; 74D8
    snd_rest 5                    ; 74DB
    snd_note F_3, 5               ; 74DE
    snd_rest 4                    ; 74E1
    snd_note A_3, 5               ; 74E4
    snd_rest 16                   ; 74E7
    snd_note G_2, 5               ; 74EA
    snd_rest 5                    ; 74ED
    snd_note G_3, 4               ; 74F0
    snd_rest 5                    ; 74F3
    snd_note B_3, 5               ; 74F6
    snd_rest 16                   ; 74F9
    snd_note C_3, 5               ; 74FC
    snd_rest 4                    ; 74FF
    snd_note C_4, 5               ; 7502
    snd_rest 5                    ; 7505
    snd_note E_4, 4               ; 7508
    snd_rest 5                    ; 750B
    snd_note C_3, 5               ; 750E
    snd_rest 4                    ; 7511
    snd_note C_4, 5               ; 7514
    snd_rest 5                    ; 7517
    snd_note E_4, 4               ; 751A
    snd_rest 5                    ; 751D
    snd_note C_3, 5               ; 7520
    snd_rest 5                    ; 7523
    snd_note C_4, 4               ; 7526
    snd_rest 255                  ; 7529
    snd_wait $00, 115             ; 752C
    snd_note A_2, 4               ; 752F
    snd_rest 5                    ; 7532
    snd_note A_3, 5               ; 7535
    snd_rest 4                    ; 7538
    snd_note Cs4, 5               ; 753B
    snd_rest 16                   ; 753E
    snd_note Gs2, 5               ; 7541
    snd_rest 4                    ; 7544
    snd_note A_3, 5               ; 7547
    snd_rest 5                    ; 754A
    snd_note Cs4, 5               ; 754D
    snd_rest 16                   ; 7550
    snd_note Fs2, 4               ; 7553
    snd_rest 5                    ; 7556
    snd_note Fs3, 5               ; 7559
    snd_rest 4                    ; 755C
    snd_note A_3, 5               ; 755F
    snd_rest 16                   ; 7562
    snd_note E_2, 5               ; 7565
    snd_rest 5                    ; 7568
    snd_note Fs3, 4               ; 756B
    snd_rest 5                    ; 756E
    snd_note A_3, 5               ; 7571
    snd_rest 16                   ; 7574
    snd_note D_2, 4               ; 7577
    snd_rest 5                    ; 757A
    snd_note D_3, 5               ; 757D
    snd_rest 5                    ; 7580
    snd_note Fs3, 4               ; 7583
    snd_rest 16                   ; 7586
    snd_note E_2, 5               ; 7589
    snd_rest 5                    ; 758C
    snd_note E_3, 4               ; 758F
    snd_rest 5                    ; 7592
    snd_note Gs3, 5               ; 7595
    snd_rest 16                   ; 7598
    snd_note A_2, 5               ; 759B
    snd_rest 4                    ; 759E
    snd_note A_3, 5               ; 75A1
    snd_rest 5                    ; 75A4
    snd_note Cs4, 4               ; 75A7
    snd_rest 5                    ; 75AA
    snd_note A_2, 5               ; 75AD
    snd_rest 4                    ; 75B0
    snd_note A_3, 5               ; 75B3
    snd_rest 5                    ; 75B6
    snd_note Cs4, 5               ; 75B9
    snd_rest 4                    ; 75BC
    snd_note A_2, 5               ; 75BF
    snd_rest 5                    ; 75C2
    snd_note A_3, 4               ; 75C5
    snd_rest 5                    ; 75C8
    snd_note A_2, 5               ; 75CB
    snd_rest 4                    ; 75CE
    snd_note A_3, 5               ; 75D1
    snd_rest 5                    ; 75D4
    snd_note Cs4, 5               ; 75D7
    snd_rest 16                   ; 75DA
    snd_note Gs2, 4               ; 75DD
    snd_rest 5                    ; 75E0
    snd_note A_3, 5               ; 75E3
    snd_rest 4                    ; 75E6
    snd_note Cs4, 5               ; 75E9
    snd_rest 16                   ; 75EC
    snd_note Fs2, 5               ; 75EF
    snd_rest 5                    ; 75F2
    snd_note Fs3, 4               ; 75F5
    snd_rest 5                    ; 75F8
    snd_note A_3, 5               ; 75FB
    snd_rest 16                   ; 75FE
    snd_note E_2, 4               ; 7601
    snd_rest 5                    ; 7604
    snd_note Fs3, 5               ; 7607
    snd_rest 5                    ; 760A
    snd_note A_3, 4               ; 760D
    snd_rest 16                   ; 7610
    snd_note D_2, 5               ; 7613
    snd_rest 5                    ; 7616
    snd_note D_3, 4               ; 7619
    snd_rest 5                    ; 761C
    snd_note Fs3, 5               ; 761F
    snd_rest 16                   ; 7622
    snd_note E_2, 5               ; 7625
    snd_rest 4                    ; 7628
    snd_note E_3, 5               ; 762B
    snd_rest 5                    ; 762E
    snd_note Gs3, 4               ; 7631
    snd_rest 16                   ; 7634
    snd_note A_2, 5               ; 7637
    snd_rest 5                    ; 763A
    snd_note A_3, 5               ; 763D
    snd_rest 4                    ; 7640
    snd_note Cs4, 5               ; 7643
    snd_rest 5                    ; 7646
    snd_note A_2, 4               ; 7649
    snd_rest 9                    ; 764C
    snd_rest 4                    ; 764F
    snd_note Cs4, 5               ; 7652
    snd_rest 5                    ; 7655
    snd_note A_2, 5               ; 7658
    snd_rest 4                    ; 765B
    snd_note A_3, 5               ; 765E
    snd_rest 5                    ; 7661
    snd_end $00                   ; 7664

; Song 0, channel 4 (drums): no pointer to it anywhere
; (unreferenced stream) $7666
    snd_delay 0                   ; 7666
    snd_end $00                   ; 7667
    db $00                        ; 7669  length byte of the last snd_end

; Not referenced: three more empty streams, a copy of the start of Song0_Ch3, then 3 short drum
; patterns (drums 6/8) and the start of a fourth (cut off).
    db $04, $00, $00, $04, $00, $00, $04, $00, $B8, $00, $05, $05, $00, $48, $05, $00  ; 766A
    db $11, $05, $00, $48, $04, $00, $15, $05, $00, $48, $10, $00, $07, $05, $00, $48  ; 767A
    db $04, $00, $13, $05, $04, $00, $01, $00, $06, $01, $00, $06, $02, $00, $48, $04  ; 768A
    db $04, $04, $01, $00, $08, $01, $00, $08, $02, $00, $48, $04, $04, $04, $02, $00  ; 769A
    db $06, $03, $00, $48, $06, $00, $08, $00, $00, $48, $04, $00, $08, $02, $00, $48  ; 76AA
    db $01, $00, $06, $03, $00, $48, $07, $00, $08, $03, $00, $48, $06, $00, $06, $03  ; 76BA
    db $00, $48, $07, $00, $08, $00, $00, $48, $03, $00, $08, $02, $00, $48, $02, $00  ; 76CA
    db $06, $03, $00, $48, $06, $00, $08, $03, $00, $48, $07, $00, $06, $03, $00, $48  ; 76DA
    db $06, $00, $08, $00, $00, $48, $04, $00, $08, $02, $00, $48  ; 76EA

SECTION "PCM", ROMX[$5380], BANK[$1D]

; PcmTick (bank $1D), from PcmTimerIsr. In double speed (wDoubleSpeed != 0) it runs on every second call,
; so the block rate is 256 Hz either way: 32 samples x 256 = 8192 samples/s, which is also the rate of
; channel 3 at period $700. Each block: NR30 = 0, 16 bytes to wave RAM, NR30 = $80, NR34 = $87 (trigger).
; wPcmLen -= 16; when it goes negative: wPcmOn = 0, NR30 = 0, TAC = 0.
PcmTick:: ; $5380
    ld a, [wDoubleSpeed]        ; 5380
    cp $00                      ; 5383
    jr z, .j5395                ; 5385
    ld a, [wPcmParity]          ; 5387
    inc a                       ; 538A
    ld [wPcmParity], a          ; 538B
    and $01                     ; 538E
    cp $00                      ; 5390
    jp z, .j53DF                ; 5392
.j5395
    push bc                     ; 5395
    ld hl, wPcmPtr              ; 5396
    ld a, [hl+]                 ; 5399
    ld h, [hl]                  ; 539A
    ld l, a                     ; 539B
    ld de, rWAVE                ; 539C
    ld b, $10                   ; 539F
    xor a                       ; 53A1
    ldh [rNR30], a              ; 53A2
.j53A4
    ld a, [hl+]                 ; 53A4
    ld [de], a                  ; 53A5
    inc de                      ; 53A6
    dec b                       ; 53A7
    jr nz, .j53A4               ; 53A8
    ld a, l                     ; 53AA
    ld [wPcmPtr], a             ; 53AB
    ld a, h                     ; 53AE
    ld [wPcmPtr+1], a           ; 53AF
    ld a, $80                   ; 53B2
    ldh [rNR30], a              ; 53B4
    ld a, $87                   ; 53B6
    ldh [rNR34], a              ; 53B8
    ld hl, wPcmLen              ; 53BA
    ld a, [hl+]                 ; 53BD
    ld e, a                     ; 53BE
    ld a, [hl+]                 ; 53BF
    ld d, a                     ; 53C0
    ld hl, $FFF0                ; 53C1
    add hl, de                  ; 53C4
    ld a, h                     ; 53C5
    cp $FF                      ; 53C6
    jp z, .j53D6                ; 53C8
    ld a, l                     ; 53CB
    ld e, h                     ; 53CC
    ld hl, wPcmLen              ; 53CD
    ld [hl+], a                 ; 53D0
    ld a, e                     ; 53D1
    ld [hl], a                  ; 53D2
    jp .j53DE                   ; 53D3
.j53D6
    xor a                       ; 53D6
    ld [wPcmOn], a              ; 53D7
    ldh [rNR30], a              ; 53DA
    ldh [rTAC], a               ; 53DC
.j53DE
    pop bc                      ; 53DE
.j53DF
    ret                         ; 53DF

; sample 1: 3000 bytes (188 blocks played, 0.734 s at 8192 Hz)
PcmSample1:: ; $53E0
    INCBIN "pcm/babe_pcm1.bin"

; not referenced: PCM data after the end of sample 1
PcmUnused_5F98:: ; $5F98
    INCBIN "pcm/babe_unused_5F98.bin"

; sample 0: 1456 bytes (92 blocks played, 0.359 s at 8192 Hz)
PcmSample0:: ; $6040
    INCBIN "pcm/babe_pcm0.bin"

; sample 2: 1176 bytes (74 blocks played, 0.289 s at 8192 Hz)
PcmSample2:: ; $65F0
    INCBIN "pcm/babe_pcm2.bin"

; sample 3: 2964 bytes (186 blocks played, 0.727 s at 8192 Hz)
PcmSample3:: ; $6A88
    INCBIN "pcm/babe_pcm3.bin"

; played as the end of sample 3's last block
PcmTail:: ; $761C
    INCBIN "pcm/babe_tail_761C.bin"
