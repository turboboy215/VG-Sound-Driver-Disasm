; Probe Software sound driver: hardware registers, note names and music macros
; (Mortal Kombat II, Jelly Boy, The Pagemaster). Define PROBE_MK2 before including for the MK2 version.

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

; MIDI note numbers (C_4 = 60 = middle C; PeriodTable starts at C_2)
DEF C_0 EQU 12
DEF Cs0 EQU 13
DEF D_0 EQU 14
DEF Ds0 EQU 15
DEF E_0 EQU 16
DEF F_0 EQU 17
DEF Fs0 EQU 18
DEF G_0 EQU 19
DEF Gs0 EQU 20
DEF A_0 EQU 21
DEF As0 EQU 22
DEF B_0 EQU 23
DEF C_1 EQU 24
DEF Cs1 EQU 25
DEF D_1 EQU 26
DEF Ds1 EQU 27
DEF E_1 EQU 28
DEF F_1 EQU 29
DEF Fs1 EQU 30
DEF G_1 EQU 31
DEF Gs1 EQU 32
DEF A_1 EQU 33
DEF As1 EQU 34
DEF B_1 EQU 35
DEF C_2 EQU 36
DEF Cs2 EQU 37
DEF D_2 EQU 38
DEF Ds2 EQU 39
DEF E_2 EQU 40
DEF F_2 EQU 41
DEF Fs2 EQU 42
DEF G_2 EQU 43
DEF Gs2 EQU 44
DEF A_2 EQU 45
DEF As2 EQU 46
DEF B_2 EQU 47
DEF C_3 EQU 48
DEF Cs3 EQU 49
DEF D_3 EQU 50
DEF Ds3 EQU 51
DEF E_3 EQU 52
DEF F_3 EQU 53
DEF Fs3 EQU 54
DEF G_3 EQU 55
DEF Gs3 EQU 56
DEF A_3 EQU 57
DEF As3 EQU 58
DEF B_3 EQU 59
DEF C_4 EQU 60
DEF Cs4 EQU 61
DEF D_4 EQU 62
DEF Ds4 EQU 63
DEF E_4 EQU 64
DEF F_4 EQU 65
DEF Fs4 EQU 66
DEF G_4 EQU 67
DEF Gs4 EQU 68
DEF A_4 EQU 69
DEF As4 EQU 70
DEF B_4 EQU 71
DEF C_5 EQU 72
DEF Cs5 EQU 73
DEF D_5 EQU 74
DEF Ds5 EQU 75
DEF E_5 EQU 76
DEF F_5 EQU 77
DEF Fs5 EQU 78
DEF G_5 EQU 79
DEF Gs5 EQU 80
DEF A_5 EQU 81
DEF As5 EQU 82
DEF B_5 EQU 83
DEF C_6 EQU 84
DEF Cs6 EQU 85
DEF D_6 EQU 86
DEF Ds6 EQU 87
DEF E_6 EQU 88
DEF F_6 EQU 89
DEF Fs6 EQU 90
DEF G_6 EQU 91
DEF Gs6 EQU 92
DEF A_6 EQU 93
DEF As6 EQU 94
DEF B_6 EQU 95
DEF C_7 EQU 96
DEF Cs7 EQU 97
DEF D_7 EQU 98
DEF Ds7 EQU 99
DEF E_7 EQU 100
DEF F_7 EQU 101
DEF Fs7 EQU 102
DEF G_7 EQU 103
DEF Gs7 EQU 104
DEF A_7 EQU 105
DEF As7 EQU 106
DEF B_7 EQU 107
DEF C_8 EQU 108
DEF Cs8 EQU 109
DEF D_8 EQU 110
DEF Ds8 EQU 111
DEF E_8 EQU 112
DEF F_8 EQU 113
DEF Fs8 EQU 114
DEF G_8 EQU 115
DEF Gs8 EQU 116
DEF A_8 EQU 117
DEF As8 EQU 118
DEF B_8 EQU 119
DEF C_9 EQU 120
DEF Cs9 EQU 121
DEF D_9 EQU 122
DEF Ds9 EQU 123
DEF E_9 EQU 124
DEF F_9 EQU 125
DEF Fs9 EQU 126
DEF G_9 EQU 127

; ---------------------------------------------------------------- music data
; A track is: start_delay, then events. Every event except gate/gate_ex is
; followed by a delta (the wait before the next event) in ticks, 96 per quarter note.
; Numbers up to $7F take one byte, larger ones two ($80 | high, low).

MACRO vlq
	IF (\1) < $80
		db \1
	ELSE
		db $80 | HIGH(\1), LOW(\1)
	ENDC
ENDM

MACRO delta
	vlq \1
ENDM

MACRO start_delay ; first wait (0 is taken as 1)
	vlq \1
ENDM

; note NOTE, VELOCITY, DELTA  (velocity byte present: the default, or after velocity_on)
; note NOTE, DELTA            (after velocity_off)
MACRO note
	IF _NARG == 3
		db \1, \2
		delta \3
	ELSE
		db \1
		delta \2
	ENDC
ENDM

; gate TICKS: note length for the following notes, from GateTable (24 ticks per quarter note).
; No delta follows.
MACRO gate
	IF (\1) == 3
		db $90
	ELIF (\1) == 6
		db $91
	ELIF (\1) == 9
		db $92
	ELIF (\1) == 12
		db $93
	ELIF (\1) == 18
		db $94
	ELIF (\1) == 24
		db $95
	ELIF (\1) == 36
		db $96
	ELIF (\1) == 48
		db $97
	ELIF (\1) == 72
		db $98
	ELIF (\1) == 96
		db $99
	ELIF (\1) == 144
		db $9A
	ELIF (\1) == 192
		db $9B
	ELSE
		FAIL "gate: \1 is not in GateTable"
	ENDC
ENDM

; gate_ex VALUE: note length = VALUE / 4 ticks (VALUE in delta units). No delta follows.
MACRO gate_ex
	db $9F
	vlq \1
ENDM

MACRO drums_on ; $F1 0: note number selects the program through DrumMap
	db $F1, 0
	delta \1
ENDM
MACRO drums_off
	db $F1, 1
	delta \1
ENDM
MACRO channel_lock ; $F1 2: reuse the channel this track already owns
	db $F1, 2
	delta \1
ENDM
MACRO channel_unlock
	db $F1, 3
	delta \1
ENDM
MACRO priority ; priority, delta
	db $F2, \1
	delta \2
ENDM
MACRO priority_f8 ; same as priority
	db $F8, \1
	delta \2
ENDM
MACRO velocity_on ; unused byte, delta: notes carry a velocity byte
	db $F5, \1
	delta \2
ENDM
MACRO velocity_off ; unused byte, delta: notes have no velocity byte ($FE is used)
	db $F6, \1
	delta \2
ENDM
MACRO tempo2 ; bpm, delta
	db $F7
	vlq \1
	delta \2
ENDM
MACRO use_tempo2 ; unused byte, delta: the track follows wTempo2 from now on
	db $F9, \1
	delta \2
ENDM
MACRO loop ; count (0 = forever). The delta that follows is the loop start.
	db $FA, \1
ENDM
MACRO end_loop ; byte (skipped when the loop ends), delta (used only when the loop ends)
	db $FB, \1
	delta \2
ENDM
MACRO tempo ; bpm, delta
	db $FC
	vlq \1
	delta \2
ENDM
MACRO pitch_bend ; MK2 only: word added to the pitch of the track's channels (1/256 semitone), delta
	db $FD
	dw \1
	delta \2
ENDM
MACRO program ; instrument, delta
	db $FE, \1
	delta \2
ENDM
MACRO end_track ; $FF ends the track; the $01 after it is never read
	db $FF, $01
ENDM

; ---------------------------------------------------------------- instruments
IF DEF(PROBE_MK2)
; instr_tone duty/wave, drum note, transpose, lfo, release, fall, sustain, decay, peak, attack
MACRO instr_tone
	db \1, \2, LOW(\3), \4, \5, \6, \7, \8, \9, \<10>
ENDM
; instr_noise type, drum note, volume, envelope, NR43, 5 unused bytes
MACRO instr_noise
	db \1, \2, \3, \4, \5, \6, \7, \8, \9, \<10>
ENDM
ELSE
; instr_tone volume, attack, envelope, duty/wave, transpose, lfo
MACRO instr_tone
	db 0, (\1) << 4 | (\2), \3, \4, LOW(\5), \6
ENDM
; instr_noise volume, attack, envelope, NR43, 2 unused bytes
MACRO instr_noise
	db 1, (\1) << 4 | (\2), \3, \4, \5, \6
ENDM
ENDC
