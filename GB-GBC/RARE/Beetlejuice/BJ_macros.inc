; Beetlejuice sound data macros
; Macros for the sound data only (the driver code uses none).

; --- notes ---------------------------------------------------------------
; note NOTE[, length] / rest [length]
; The length byte is present only while the channel has no fixed length;
; with a fixed length it must be left out.
MACRO note
	db \1
	IF _NARG > 1
		db \2
	ENDC
ENDM

MACRO rest
	db $80
	IF _NARG > 0
		db \1
	ENDC
ENDM

; --- music commands ------------------------------------------------------
; $00 snd_end
MACRO snd_end
	db $00
ENDM

; $01 snd_jump address
MACRO snd_jump
	db $01
	dw \1
ENDM

; $02 snd_wave n
MACRO snd_wave
	db $02
	db \1
ENDM

; $03 snd_duty_env_len n, n, n
MACRO snd_duty_env_len
	db $03
	db \1
	db \2
	db \3
ENDM

; $04 snd_call n, address
MACRO snd_call
	db $04
	db \1
	dw \2
ENDM

; $05 snd_ret
MACRO snd_ret
	db $05
ENDM

; $06 snd_pan_left
MACRO snd_pan_left
	db $06
ENDM

; $07 snd_pan_right
MACRO snd_pan_right
	db $07
ENDM

; $08 snd_pan_both
MACRO snd_pan_both
	db $08
ENDM

; $09 snd_sweep n
MACRO snd_sweep
	db $09
	db \1
ENDM

; $0A snd_length n
MACRO snd_length
	db $0A
	db \1
ENDM

; $0B snd_length_off
MACRO snd_length_off
	db $0B
ENDM

; $0C snd_vibrato n, n, n
MACRO snd_vibrato
	db $0C
	db \1
	db \2
	db \3
ENDM

; $0D snd_vibrato_off
MACRO snd_vibrato_off
	db $0D
ENDM

; $0E snd_slide n, n, n, n, n
MACRO snd_slide
	db $0E
	db \1
	db \2
	db \3
	db \4
	db \5
ENDM

; $0F snd_slide_down n, n, n, n, n
MACRO snd_slide_down
	db $0F
	db \1
	db \2
	db \3
	db \4
	db \5
ENDM

; $10 snd_vol n
MACRO snd_vol
	db $10
	db \1
ENDM

; $11 snd_tempo n
MACRO snd_tempo
	db $11
	db \1
ENDM

; $12 snd_tempo_add n
MACRO snd_tempo_add
	db $12
	db \1
ENDM

; $13 snd_transpose n
MACRO snd_transpose
	db $13
	db \1
ENDM

; $14 snd_transpose_add n
MACRO snd_transpose_add
	db $14
	db \1
ENDM

; $15 snd_transpose_all n
MACRO snd_transpose_all
	db $15
	db \1
ENDM

; $16 snd_vibrato_delay n, n, n, n
MACRO snd_vibrato_delay
	db $16
	db \1
	db \2
	db \3
	db \4
ENDM

; $17 snd_length_4
MACRO snd_length_4
	db $17
ENDM

; $18 snd_vol_4
MACRO snd_vol_4
	db $18
ENDM

; $19 snd_vol_8
MACRO snd_vol_8
	db $19
ENDM

; $1A snd_vol_2
MACRO snd_vol_2
	db $1A
ENDM

; $1B snd_length_8
MACRO snd_length_8
	db $1B
ENDM

; $1C snd_call_1 address
MACRO snd_call_1
	db $1C
	dw \1
ENDM

; $1D snd_call_2 address
MACRO snd_call_2
	db $1D
	dw \1
ENDM

; $1E snd_vibrato_trill
MACRO snd_vibrato_trill
	db $1E
ENDM

; $1F snd_vol_7
MACRO snd_vol_7
	db $1F
ENDM

; $20 snd_vol_5
MACRO snd_vol_5
	db $20
ENDM

; $21 snd_length_2
MACRO snd_length_2
	db $21
ENDM

; $22 snd_vol_3
MACRO snd_vol_3
	db $22
ENDM

; $23 snd_vol_9
MACRO snd_vol_9
	db $23
ENDM

; $24 snd_length_1
MACRO snd_length_1
	db $24
ENDM

; --- sound effects -------------------------------------------------------
; sfx_header NRx1, NRx2, x (bit 6 = length enable, bits 0-3 = speed: each step lasts speed + 1 frames)
MACRO sfx_header
	db \1, \2, \3
ENDM

; sfx_step volume, frequency (volume 0: the frequency is stored but not heard until the next step with a volume)
MACRO sfx_step
	db (\1 << 4) | HIGH(\2), LOW(\2)
ENDM

MACRO sfx_end
	db $FF
ENDM
