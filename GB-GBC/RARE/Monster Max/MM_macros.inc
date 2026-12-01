; Monster Max sound data macros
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
	db HIGH(\1), LOW(\1)	; big-endian
ENDM

; $02 snd_wave n
MACRO snd_wave
	db $02
	db \1
ENDM

; $03 snd_duty_env_len value, value, value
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

; $09 snd_sweep value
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

; $11 snd_tempo value
MACRO snd_tempo
	db $11
	db \1
ENDM

; $12 snd_tempo_add s
MACRO snd_tempo_add
	db $12
	db \1
ENDM

; $13 snd_transpose s
MACRO snd_transpose
	db $13
	db \1
ENDM

; $14 snd_transpose_add s
MACRO snd_transpose_add
	db $14
	db \1
ENDM

; $15 snd_transpose_all s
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

; $17 snd_vol_4
MACRO snd_vol_4
	db $17
ENDM

; $18 snd_vol_6
MACRO snd_vol_6
	db $18
ENDM

; $19 snd_vol_3
MACRO snd_vol_3
	db $19
ENDM

; $1A snd_vol_8
MACRO snd_vol_8
	db $1A
ENDM

; $1B snd_vol_7
MACRO snd_vol_7
	db $1B
ENDM

; $1C snd_vol_2
MACRO snd_vol_2
	db $1C
ENDM

; $1D snd_call_1 address
MACRO snd_call_1
	db $1D
	dw \1
ENDM

; $1E snd_call_2 address
MACRO snd_call_2
	db $1E
	dw \1
ENDM

; $1F snd_call_3 address
MACRO snd_call_3
	db $1F
	dw \1
ENDM

; $20 snd_call_4 address
MACRO snd_call_4
	db $20
	dw \1
ENDM

; $21 snd_call_8 address
MACRO snd_call_8
	db $21
	dw \1
ENDM

; $22 snd_call_6 address
MACRO snd_call_6
	db $22
	dw \1
ENDM

; $23 snd_call_7 address
MACRO snd_call_7
	db $23
	dw \1
ENDM

; $24 snd_call_5 address
MACRO snd_call_5
	db $24
	dw \1
ENDM

; $25 snd_duty12_env value
MACRO snd_duty12_env
	db $25
	db \1
ENDM

; $26 snd_duty25_env value
MACRO snd_duty25_env
	db $26
	db \1
ENDM

; $27 snd_duty_len_env40 value
MACRO snd_duty_len_env40
	db $27
	db \1
ENDM

; $28 snd_duty50_env value
MACRO snd_duty50_env
	db $28
	db \1
ENDM

; $29 snd_duty12_env_b value
MACRO snd_duty12_env_b
	db $29
	db \1
ENDM

; $2A snd_ret_length_off
MACRO snd_ret_length_off
	db $2A
ENDM

; $2B snd_vol_alt value
MACRO snd_vol_alt
	db $2B
	db \1
ENDM

; $2C snd_vol_alt_off
MACRO snd_vol_alt_off
	db $2C
ENDM

; $2D snd_ret_reset
MACRO snd_ret_reset
	db $2D
ENDM

; $2E snd_vol_9
MACRO snd_vol_9
	db $2E
ENDM

; --- SFX -----------------------------------------------------------------
; Each SFX starts with its channel (0-3) as a db, then:
; sfx_header speed, NRx1, NRx2, x: x bit 6 = NRx4 length enable, bits 0-5 = fixed length (0 = none)
MACRO sfx_header
	db \1, \2, \3, \4
ENDM

MACRO sfx_end
	db $00
ENDM

; $01 sfx_duty_env_len NRx1, NRx2, x (as in the header)
MACRO sfx_duty_env_len
	db $01, \1, \2, \3
ENDM

; $02 sfx_vibrato len, step, timer, speed
MACRO sfx_vibrato
	db $02, \1, \2, \3, \4
ENDM

; $03 sfx_slide delay, speed, count, step, reversed
MACRO sfx_slide
	db $03, \1, \2, \3, \4, \5
ENDM

; $04 sfx_sweep NR10
MACRO sfx_sweep
	db $04, \1
ENDM

