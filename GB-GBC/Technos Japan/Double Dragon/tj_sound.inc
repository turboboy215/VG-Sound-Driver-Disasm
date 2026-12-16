; Technos Japan Game Boy sound driver - registers, note names and data macros.
; The driver code itself uses no macros; these are for the sound data only.

IF !DEF(TJ_SOUND_INC)
DEF TJ_SOUND_INC EQU 1

; ---------------------------------------------------------------- hardware
DEF rNR10 EQU $FF10
DEF rNR11 EQU $FF11
DEF rNR12 EQU $FF12
DEF rNR13 EQU $FF13
DEF rNR14 EQU $FF14
DEF rNR21 EQU $FF16
DEF rNR22 EQU $FF17
DEF rNR23 EQU $FF18
DEF rNR24 EQU $FF19
DEF rNR30 EQU $FF1A
DEF rNR31 EQU $FF1B
DEF rNR32 EQU $FF1C
DEF rNR33 EQU $FF1D
DEF rNR34 EQU $FF1E
DEF rNR41 EQU $FF20
DEF rNR42 EQU $FF21
DEF rNR43 EQU $FF22
DEF rNR44 EQU $FF23
DEF rNR50 EQU $FF24
DEF rNR51 EQU $FF25
DEF rNR52 EQU $FF26
DEF _AUD3WAVERAM EQU $FF30

; ---------------------------------------------------------------- note names
; Pitch index 0-63 into PeriodTable. Index 3 is C2 (period $02C, 65.4 Hz on a
; pulse channel), index 63 is C7. Indexes 0-2 hold very low periods.
DEF X00 EQU 0
DEF X01 EQU 1
DEF X02 EQU 2
DEF __n = 3
FOR __o, 2, 8
    FOR __s, 12
        IF __n < 64
            IF __s == 0
                DEF C_{d:__o} EQU __n
            ELIF __s == 1
                DEF Cs{d:__o} EQU __n
            ELIF __s == 2
                DEF D_{d:__o} EQU __n
            ELIF __s == 3
                DEF Ds{d:__o} EQU __n
            ELIF __s == 4
                DEF E_{d:__o} EQU __n
            ELIF __s == 5
                DEF F_{d:__o} EQU __n
            ELIF __s == 6
                DEF Fs{d:__o} EQU __n
            ELIF __s == 7
                DEF G_{d:__o} EQU __n
            ELIF __s == 8
                DEF Gs{d:__o} EQU __n
            ELIF __s == 9
                DEF A_{d:__o} EQU __n
            ELIF __s == 10
                DEF As{d:__o} EQU __n
            ELSE
                DEF B_{d:__o} EQU __n
            ENDC
        ENDC
        REDEF __n = __n + 1
    ENDR
ENDR

; flag byte of note_x / drum_x
DEF NX_HOLD  EQU $80	; gate timer = 255: no key-off before the next note
DEF NX_SHORT EQU $40	; gate timer = min(length, gate_max)
DEF NX_BIT5  EQU $20	; sets track flag bit 2, which nothing reads

; ---------------------------------------------------------------- headers
MACRO snd_music		; music header (no priority, sets the tempo to $FF)
	db $FF
ENDM
MACRO snd_sfx		; priority
	db \1
ENDM
MACRO snd_repeat	; frames: the same sound id is played again after this delay
	db $FF, \1
ENDM
MACRO snd_track		; track 0-7, stream
	db \1
	dw \2
ENDM
MACRO snd_hdr_end
	db $FF
ENDM

; ---------------------------------------------------------------- streams
MACRO len		; music tracks: length of the following notes/rests (ticks)
	db \1
ENDM
MACRO wait		; sound-effect tracks: wait this many frames
	db \1
ENDM
MACRO note		; pitch index
	db $40 + \1
ENDM
MACRO note_x		; pitch index, flags (music tracks only: NX_*)
	db $80 + \1, \2
ENDM
MACRO note_h		; pitch index (sound-effect tracks: $80 form, no flag byte)
	db $80 + \1
ENDM
MACRO drum		; drum number (music track 3)
	db $40 + \1
ENDM
MACRO drum_x		; drum number, flags
	db $80 + \1, \2
ENDM
MACRO noise		; raw value (track 7): NR43 = value << 4 | fine
	db $40 + \1
ENDM
MACRO noise_h
	db $80 + \1
ENDM
MACRO set_pitch
	db $C0, \1
ENDM
MACRO add_pitch
	db $C1, \1
ENDM
MACRO set_fine
	db $C2, \1
ENDM
MACRO add_fine
	db $C3, \1
ENDM
MACRO set_volume
	db $C4, \1
ENDM
MACRO add_volume
	db $C5, \1
ENDM
MACRO unused_c6
	db $C6, \1
ENDM
MACRO gate_ratio
	db $C7, \1
ENDM
MACRO gate_max
	db $C8, \1
ENDM
MACRO rest
	db $C9
ENDM
MACRO key_on
	db $CA
ENDM
MACRO key_off
	db $CB
ENDM
MACRO tempo
	db $CC, \1
ENDM
MACRO instrument
	db $CD
	dw \1
ENDM
MACRO snd_loop		; count, target
	db $CE, \1
	dw \2
ENDM
MACRO snd_loop2
	db $CF, \1
	dw \2
ENDM
MACRO snd_jump
	db $D0
	dw \1
ENDM
MACRO snd_call
	db $D1
	dw \1
ENDM
MACRO snd_ret
	db $D2
ENDM
MACRO snd_end
	db $D3
ENDM
MACRO sweep
	db $D4, \1
ENDM
MACRO snd_nop
	db $D5
ENDM
MACRO legato_on
	db $D6
ENDM
MACRO legato_off
	db $D7
ENDM
MACRO transpose
	db $D8, \1
ENDM
MACRO play_sound
	db $D9, \1
ENDM
MACRO repeat_next
	db $DA, \1
ENDM
MACRO vibrato		; delay, step, depth
	db $DB, \1, \2, \3
ENDM
MACRO vibrato_on
	db $DC
ENDM
MACRO vibrato_off
	db $DD
ENDM
MACRO load_wave		; Ultraman Ball only
	db $DE
	dw \1
ENDM
MACRO pan		; Ultraman Ball only: 0 none, 1 right, 2 left, 3 both
	db $DF, \1
ENDM

; ---------------------------------------------------------------- instruments
MACRO inst_duty		; NRx1 value
	db \1
ENDM
MACRO env		; frames, NRx2 value (wave channel: NR32 = (value & $30) * 2)
	db \1, \2
ENDM
MACRO env_end
	db 0
ENDM

; ---------------------------------------------------------------- DD2 period table
MACRO period		; period, difference to the next entry (low byte)
	dw \1
	db \2
ENDM

ENDC
