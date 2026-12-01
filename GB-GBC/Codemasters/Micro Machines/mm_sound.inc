; Shared definitions for the Micro Machines 1 / 2 (Game Boy) sound drivers.
; Macros are used for sound data only.

; ---- sound hardware ----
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
DEF rIE EQU $FFFF

; ---- note numbers: index into the frequency table, 0 = C2 ----
; In pattern data a pulse note byte of 0 means "no new note" (___).
DEF ___ EQU 0
DEF C_2 EQU 0
DEF Cs2 EQU 1
DEF D_2 EQU 2
DEF Ds2 EQU 3
DEF E_2 EQU 4
DEF F_2 EQU 5
DEF Fs2 EQU 6
DEF G_2 EQU 7
DEF Gs2 EQU 8
DEF A_2 EQU 9
DEF As2 EQU 10
DEF B_2 EQU 11
DEF C_3 EQU 12
DEF Cs3 EQU 13
DEF D_3 EQU 14
DEF Ds3 EQU 15
DEF E_3 EQU 16
DEF F_3 EQU 17
DEF Fs3 EQU 18
DEF G_3 EQU 19
DEF Gs3 EQU 20
DEF A_3 EQU 21
DEF As3 EQU 22
DEF B_3 EQU 23
DEF C_4 EQU 24
DEF Cs4 EQU 25
DEF D_4 EQU 26
DEF Ds4 EQU 27
DEF E_4 EQU 28
DEF F_4 EQU 29
DEF Fs4 EQU 30
DEF G_4 EQU 31
DEF Gs4 EQU 32
DEF A_4 EQU 33
DEF As4 EQU 34
DEF B_4 EQU 35
DEF C_5 EQU 36
DEF Cs5 EQU 37
DEF D_5 EQU 38
DEF Ds5 EQU 39
DEF E_5 EQU 40
DEF F_5 EQU 41
DEF Fs5 EQU 42
DEF G_5 EQU 43
DEF Gs5 EQU 44
DEF A_5 EQU 45
DEF As5 EQU 46
DEF B_5 EQU 47
DEF C_6 EQU 48
DEF Cs6 EQU 49
DEF D_6 EQU 50
DEF Ds6 EQU 51
DEF E_6 EQU 52
DEF F_6 EQU 53
DEF Fs6 EQU 54
DEF G_6 EQU 55
DEF Gs6 EQU 56
DEF A_6 EQU 57
DEF As6 EQU 58
DEF B_6 EQU 59
DEF C_7 EQU 60
DEF Cs7 EQU 61
DEF D_7 EQU 62
DEF Ds7 EQU 63
DEF E_7 EQU 64
DEF F_7 EQU 65
DEF Fs7 EQU 66
DEF G_7 EQU 67
DEF Gs7 EQU 68
DEF A_7 EQU 69
DEF As7 EQU 70
DEF B_7 EQU 71
DEF C_8 EQU 72
DEF Cs8 EQU 73
DEF D_8 EQU 74
DEF Ds8 EQU 75
DEF E_8 EQU 76
DEF F_8 EQU 77
DEF Fs8 EQU 78
DEF G_8 EQU 79
DEF Gs8 EQU 80
DEF A_8 EQU 81
DEF As8 EQU 82
DEF B_8 EQU 83

; ---- pattern commands (each is a command byte + one argument byte) ----
; Pulse channels (ch1, ch2):
MACRO INST		; instrument number
	db $80, \1
ENDM
MACRO SPEED		; frames per row (stored as speed - 1)
	db $81, (\1) - 1
ENDM
MACRO VOL		; volume for the next note (only the low nibble is used)
	db $82, \1
ENDM
MACRO PAT_BREAK	; end the pattern after this row (argument unused)
	db $83, \1
ENDM
MACRO JUMP		; end the pattern after this row, continue at order offset \1
	db $84, \1
ENDM
MACRO SLIDE_UP	; pitch slide for this row: freq value -= \1 per frame (accumulating)
	db $85, \1
ENDM
MACRO SLIDE_DOWN	; pitch slide for this row: freq value += \1 per frame (accumulating)
	db $86, \1
ENDM
; Ch3: $80 = WAVE (ch3 instrument), $81 SPEED, $83 PAT_BREAK, $84 JUMP; $82 and $85-$87 do nothing.
MACRO WAVE
	db $80, \1
ENDM
MACRO IGNORED	; a command byte the channel skips, with its argument
	db \1, \2
ENDM
MACRO NOTE		; note byte ($00-$7F). Ch3: any non-zero value restarts the ch3 instrument
	db \1
ENDM

; ---- pulse instruments (6 bytes) ----
MACRO INSTRUMENT	; envelope (NRx2), duty (NRx1), macro, macro mode, unused byte
	db \1, \2
	dw \3
	db \4, \5
ENDM
; macro mode: 0 = macro ignored, 1 = offset is added to the note (arpeggio),
;             2 = offset is added to the frequency value
MACRO MSTEP		; macro step: offset, volume (low nibble; caps the note volume)
	db \1, \2
ENDM
MACRO MLOOP		; restart the macro
	db $80
ENDM
MACRO MHOLD		; repeat the last step
	db $81
ENDM

; ---- ch3 instruments: one entry per frame ----
MACRO W_NOISE	; also play noise: NR43 from the noise table, volume (0-15)
	db $80 | (\1), \2
ENDM
MACRO W_NOTE	; wave note (0-63), level (1 = full, 2 = 1/2, 3 = 1/4; 0 acts as 1)
	db \1, \2
ENDM
MACRO W_END
	db $FF
ENDM

; ---- music-mode SFX, stream 1: one note per frame ----
MACRO SFX_NOISE	; noise (NR43 from noise table) on this frame
	db $80 | (\1)
ENDM
MACRO SFX_DUTY	; pulse duty 0-3
	db $40 | (\1)
ENDM
MACRO SFX_NOTE	; pulse note; 0 = silent
	db \1
ENDM
MACRO SFX_END
	db $FF
ENDM
; stream 2 is one volume byte (0-15) per note

; ---- Micro Machines 2 order lists ----
MACRO ORDER		; pattern (0-31), value for wCh2SlideMul (1-7; 0 = keep the old one)
	db ((\2) << 5) | (\1)
ENDM
MACRO ORDER_STOP	; the song stops here (and so does all music-driver processing)
	db $FE
ENDM
MACRO ORDER_LOOP	; back to the start of the order list
	db $FF
ENDM
