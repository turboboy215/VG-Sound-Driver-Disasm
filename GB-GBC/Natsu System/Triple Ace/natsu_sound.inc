; Natsu System sound driver (Ookina Fujisan): registers, note names and data macros
; Used by TA_sound.asm, TA7_sound.asm, PAB_sound.asm, DK_sound.asm, AQ_sound.asm

IF !DEF(NATSU_SOUND_INC)
DEF NATSU_SOUND_INC EQU 1

; ---------------------------------------------------------------------------
; hardware
DEF rTMA   EQU $FF06
DEF rTAC   EQU $FF07
DEF rNR10  EQU $FF10
DEF rNR11  EQU $FF11
DEF rNR12  EQU $FF12
DEF rNR13  EQU $FF13
DEF rNR14  EQU $FF14
DEF rNR21  EQU $FF16
DEF rNR22  EQU $FF17
DEF rNR23  EQU $FF18
DEF rNR24  EQU $FF19
DEF rNR30  EQU $FF1A
DEF rNR31  EQU $FF1B
DEF rNR32  EQU $FF1C
DEF rNR33  EQU $FF1D
DEF rNR34  EQU $FF1E
DEF rNR41  EQU $FF20
DEF rNR42  EQU $FF21
DEF rNR43  EQU $FF22
DEF rNR44  EQU $FF23
DEF rNR50  EQU $FF24
DEF rNR51  EQU $FF25
DEF rNR52  EQU $FF26
DEF rWAVE  EQU $FF30
DEF MBC_BANK EQU $2100          ; ROM bank register as the games write it

; channel record fields (offsets in a record)
DEF CH_WAIT    EQU 0            ; ticks to the next event (version 2: high byte)
DEF CH_GATE    EQU 1            ; ticks to the note-off (version 2: high byte)
DEF CH_PTR     EQU 2            ; stream pointer (2 bytes)
DEF CH_LEN     EQU 4            ; last event length
DEF CH_GLEN    EQU 5            ; last gate length
DEF CH_COUNT   EQU 6            ; loop counter
DEF CH_DETUNE  EQU 7            ; added to the period low byte
DEF CH_WAIT_LO EQU 8            ; version 2: low bytes of the counters
DEF CH_GATE_LO EQU 9

; ---------------------------------------------------------------------------
; note names: period table index 0 = C2 (65.4 Hz) ... 83 = B8.
; In the music, byte 0 is the rest, so C_2 itself is never played there.
; The wave channel sounds one octave lower than the name.
DEF _n = 0
FOR _oct, 2, 9
    FOR _st, 12
        IF _st == 0
            DEF C_{d:_oct} EQU _n
        ELIF _st == 1
            DEF Cs{d:_oct} EQU _n
        ELIF _st == 2
            DEF D_{d:_oct} EQU _n
        ELIF _st == 3
            DEF Ds{d:_oct} EQU _n
        ELIF _st == 4
            DEF E_{d:_oct} EQU _n
        ELIF _st == 5
            DEF F_{d:_oct} EQU _n
        ELIF _st == 6
            DEF Fs{d:_oct} EQU _n
        ELIF _st == 7
            DEF G_{d:_oct} EQU _n
        ELIF _st == 8
            DEF Gs{d:_oct} EQU _n
        ELIF _st == 9
            DEF A_{d:_oct} EQU _n
        ELIF _st == 10
            DEF As{d:_oct} EQU _n
        ELSE
            DEF B_{d:_oct} EQU _n
        ENDC
        REDEF _n = _n + 1
    ENDR
ENDR
PURGE _n, _oct, _st

; ---------------------------------------------------------------------------
; song header: tempo byte, then the four stream offsets from the header
; usage:  song SongName
;         header tempo, .ch0, .ch1, .ch2, .ch3
MACRO song
\1::
    REDEF SONG EQUS "\1"
ENDM

MACRO header
    db \1
    dw (\2) - {SONG}, (\3) - {SONG}, (\4) - {SONG}, (\5) - {SONG}
ENDM

; events
MACRO note                      ; note pitch, length, gate
    ASSERT (\1) >= 1 && (\1) <= $7F
    db \1, \2, \3
ENDM
MACRO note_r                    ; note with the last length and gate
    ASSERT (\1) >= 1 && (\1) <= $7F
    db $80 | (\1)
ENDM
MACRO rest                      ; rest length, gate
    db $00, \1, \2
ENDM
MACRO rest_r
    db $80
ENDM
MACRO noise                     ; noise table index, length, gate
    ASSERT (\1) >= 1 && (\1) <= $7F
    db \1, \2, \3
ENDM
MACRO noise_r
    ASSERT (\1) >= 1 && (\1) <= $7F
    db $80 | (\1)
ENDM
MACRO jump                      ; $F0: continue at the label (offset from the song header)
    db $F0
    dw (\1) - {SONG}
ENDM
MACRO loop_set                  ; $F1: loop counter = n
    db $F1, \1
ENDM
MACRO loop                      ; $F2: counter + 1; jump unless the old counter was n
    db $F2, \1
    dw (\2) - {SONG}
ENDM
MACRO loop_if                   ; $F3: jump if the counter is n
    db $F3, \1
    dw (\2) - {SONG}
ENDM
MACRO detune                    ; $F4: added to the period low byte from the next read on
    db $F4, \1
ENDM
MACRO nrx1                      ; $F5 (version 3): NR11 / NR21 = x
    db $F5, \1
ENDM
MACRO wave                      ; $F5 (version 3), wave channel: load wave n
    db $F5, \1
ENDM
MACRO nrx2                      ; $F6 (version 3): NR12 / NR22 = x
    db $F6, \1
ENDM
MACRO cmd_x                     ; a command byte without effect (and its argument, if any)
    db \#
ENDM
MACRO snd_end                   ; $FF: the channel stops
    db $FF
ENDM

; sound effects: one byte per frame
; versions 1 and 2 play byte - 24 (SFX_OFS = 24), version 3 the byte itself (SFX_OFS = 0)
MACRO sfx
    REPT _NARG
        ASSERT (\1) + SFX_OFS >= 1 && (\1) + SFX_OFS <= $FE
        db (\1) + SFX_OFS
        SHIFT
    ENDR
ENDM
MACRO sfx_off                   ; $00: channel 1 off for this frame
    db $00
ENDM
MACRO sfx_end                   ; $FF: end
    db $FF
ENDM
MACRO sfx_jump                  ; $F0 (version 3): continue at the label
    db $F0
    dw \1
ENDM
MACRO sfx_x                     ; raw bytes (an index outside the period table)
    db \#
ENDM

ENDC
