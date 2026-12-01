; Donkey Kong Land 2 sound data macros
; Macros for the sound data only (the driver code uses none).

; --- notes ---------------------------------------------------------------
; note NOTE[, length] / rest [length]
; The length byte is present only while the channel has no fixed length
; (snd_length_off / snd_length 0); with a fixed length it must be left out.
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

; $02 snd_jump_back address
MACRO snd_jump_back
	db $02
	ASSERT (\1) < @ && (\1) >= @ - $100
	db (\1) - @ + $100	; back from this byte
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

; $0C snd_vibrato n, n, signed
MACRO snd_vibrato
	db $0C
	db \1
	db \2
	db LOW(\3)
ENDM

; $0D snd_vibrato_off
MACRO snd_vibrato_off
	db $0D
ENDM

; $0E snd_slide n, n, signed, n, n
MACRO snd_slide
	db $0E
	db \1
	db \2
	db LOW(\3)
	db \4
	db \5
ENDM

; $0F snd_slide_alt n, n, signed, n, n
MACRO snd_slide_alt
	db $0F
	db \1
	db \2
	db LOW(\3)
	db \4
	db \5
ENDM

; $10 snd_slide_short n, n, signed
MACRO snd_slide_short
	db $10
	db \1
	db \2
	db LOW(\3)
ENDM

; $11 snd_tempo value
MACRO snd_tempo
	db $11
	db \1
ENDM

; $12 snd_tempo_add signed
MACRO snd_tempo_add
	db $12
	db LOW(\1)
ENDM

; $13 snd_transpose signed
MACRO snd_transpose
	db $13
	db LOW(\1)
ENDM

; $14 snd_transpose_add signed
MACRO snd_transpose_add
	db $14
	db LOW(\1)
ENDM

; $15 snd_transpose_all signed
MACRO snd_transpose_all
	db $15
	db LOW(\1)
ENDM

; $16 snd_vibrato_delay n, n, signed, n
MACRO snd_vibrato_delay
	db $16
	db \1
	db \2
	db LOW(\3)
	db \4
ENDM

; $17 snd_vol_1
MACRO snd_vol_1
	db $17
ENDM

; $18 snd_vol_2
MACRO snd_vol_2
	db $18
ENDM

; $19 snd_vol_3
MACRO snd_vol_3
	db $19
ENDM

; $1A snd_vol_4
MACRO snd_vol_4
	db $1A
ENDM

; $1B snd_vol_5
MACRO snd_vol_5
	db $1B
ENDM

; $1C snd_vol_6
MACRO snd_vol_6
	db $1C
ENDM

; $1D snd_vol_7
MACRO snd_vol_7
	db $1D
ENDM

; $1E snd_vol_8
MACRO snd_vol_8
	db $1E
ENDM

; $1F snd_vol_9
MACRO snd_vol_9
	db $1F
ENDM

; $20 snd_vol_10
MACRO snd_vol_10
	db $20
ENDM

; $21 snd_vol_11
MACRO snd_vol_11
	db $21
ENDM

; $22 snd_vol_12
MACRO snd_vol_12
	db $22
ENDM

; $23 snd_vol_13
MACRO snd_vol_13
	db $23
ENDM

; $24 snd_vol_14
MACRO snd_vol_14
	db $24
ENDM

; $25 snd_vol_15
MACRO snd_vol_15
	db $25
ENDM

; $26 snd_call_1 address
MACRO snd_call_1
	db $26
	dw \1
ENDM

; $27 snd_call_2 address
MACRO snd_call_2
	db $27
	dw \1
ENDM

; $28 snd_call_4 address
MACRO snd_call_4
	db $28
	dw \1
ENDM

; $29 snd_call_6 address
MACRO snd_call_6
	db $29
	dw \1
ENDM

; $2A snd_duty_env value, value
MACRO snd_duty_env
	db $2A
	db \1
	db \2
ENDM

; $2B snd_length_2
MACRO snd_length_2
	db $2B
ENDM

; $2C snd_length_1
MACRO snd_length_1
	db $2C
ENDM

; $2D snd_call_8 address
MACRO snd_call_8
	db $2D
	dw \1
ENDM

; $2E snd_length_8
MACRO snd_length_8
	db $2E
ENDM

; $2F snd_call_16 address
MACRO snd_call_16
	db $2F
	dw \1
ENDM

; $31 snd_call_3 address
MACRO snd_call_3
	db $31
	dw \1
ENDM

; $32 snd_ret_length_off
MACRO snd_ret_length_off
	db $32
ENDM

; $33 snd_duty12_env value
MACRO snd_duty12_env
	db $33
	db \1
ENDM

; $34 snd_duty25_env value
MACRO snd_duty25_env
	db $34
	db \1
ENDM

; $35 snd_duty50_env value
MACRO snd_duty50_env
	db $35
	db \1
ENDM

; $36 snd_vol_alt value
MACRO snd_vol_alt
	db $36
	db \1
ENDM

; $37 snd_vol_alt_off
MACRO snd_vol_alt_off
	db $37
ENDM

; $38 snd_length_6
MACRO snd_length_6
	db $38
ENDM

; $39 snd_ret_reset
MACRO snd_ret_reset
	db $39
ENDM

; $3A snd_loop_a_end
MACRO snd_loop_a_end
	db $3A
ENDM

; $3B snd_wave value
MACRO snd_wave
	db $3B
	db \1
ENDM

; $3C snd_vol_alt_5A
MACRO snd_vol_alt_5A
	db $3C
ENDM

; $3D snd_vol_alt_48
MACRO snd_vol_alt_48
	db $3D
ENDM

; $3E snd_ret_pan_both
MACRO snd_ret_pan_both
	db $3E
ENDM

; $3F snd_env value
MACRO snd_env
	db $3F
	db \1
ENDM

; $40 snd_duty value
MACRO snd_duty
	db $40
	db \1
ENDM

; $41 snd_length_4
MACRO snd_length_4
	db $41
ENDM

; $43 snd_reset
MACRO snd_reset
	db $43
ENDM

; $44 snd_repeat_note NOTE, n
MACRO snd_repeat_note
	db $44
	db \1
	db \2
ENDM

; $45 snd_transpose2 signed
MACRO snd_transpose2
	db $45
	db LOW(\1)
ENDM

; $46 snd_loop_b n
MACRO snd_loop_b
	db $46
	db \1
ENDM

; $47 snd_loop_b_end
MACRO snd_loop_b_end
	db $47
ENDM

; $48 snd_ret_transpose_0
MACRO snd_ret_transpose_0
	db $48
ENDM

; $49 snd_jsub address
MACRO snd_jsub
	db $49
	dw \1
ENDM

; $4A snd_jret
MACRO snd_jret
	db $4A
ENDM

; $4B snd_jret_length_off
MACRO snd_jret_length_off
	db $4B
ENDM

; $4C snd_jret_reset
MACRO snd_jret_reset
	db $4C
ENDM

; $4D snd_jret_pan_both
MACRO snd_jret_pan_both
	db $4D
ENDM

; $4E snd_jret_transpose_0
MACRO snd_jret_transpose_0
	db $4E
ENDM

; $4F snd_transpose_0
MACRO snd_transpose_0
	db $4F
ENDM

; $50 snd_transpose_12
MACRO snd_transpose_12
	db $50
ENDM

; $51 snd_loop_a n
MACRO snd_loop_a
	db $51
	db \1
ENDM

; --- sound effects -------------------------------------------------------
; sfx_header speed, NRx1, NRx2, NRx4 bit 6 | fixed length
MACRO sfx_header
	db \1, \2, \3, \4
ENDM

; $00 sfx_end
MACRO sfx_end
	db $00
ENDM

; $02 sfx_duty_env_len value, value, value
MACRO sfx_duty_env_len
	db $02
	db \1
	db \2
	db \3
ENDM

; $04 sfx_vibrato n, signed, n, n
MACRO sfx_vibrato
	db $04
	db \1
	db LOW(\2)
	db \3
	db \4
ENDM

; $06 sfx_slide n, n, n, signed, n
MACRO sfx_slide
	db $06
	db \1
	db \2
	db \3
	db LOW(\4)
	db \5
ENDM

; $08 sfx_sweep value
MACRO sfx_sweep
	db $08
	db \1
ENDM

