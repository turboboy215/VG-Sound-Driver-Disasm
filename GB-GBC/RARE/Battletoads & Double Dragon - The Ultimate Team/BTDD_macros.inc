; Battletoads & Double Dragon sound data macros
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

; $18 snd_vol_2
MACRO snd_vol_2
	db $18
ENDM

; $19 snd_vol_1
MACRO snd_vol_1
	db $19
ENDM

; $1A snd_vol_3
MACRO snd_vol_3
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

; $20 snd_transpose_0
MACRO snd_transpose_0
	db $20
ENDM

; $21 snd_transpose_12
MACRO snd_transpose_12
	db $21
ENDM

; $22 snd_duty75_len32
MACRO snd_duty75_len32
	db $22
ENDM

; $23 snd_length_4
MACRO snd_length_4
	db $23
ENDM

; $24 snd_vol_10
MACRO snd_vol_10
	db $24
ENDM

; $25 snd_vol_11
MACRO snd_vol_11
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

; $2A snd_duty75_len48
MACRO snd_duty75_len48
	db $2A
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

; $30 snd_vol_12
MACRO snd_vol_12
	db $30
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

; $3A snd_vibrato_preset
MACRO snd_vibrato_preset
	db $3A
ENDM

; $3B snd_jump_back address
MACRO snd_jump_back
	db $3B
	ASSERT (\1) < @ && (\1) >= @ - $100
	db (\1) - @ + $100	; back from this byte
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

; $41 snd_vol_14
MACRO snd_vol_14
	db $41
ENDM

; $42 snd_duty75_len16
MACRO snd_duty75_len16
	db $42
ENDM

; $43 snd_reset
MACRO snd_reset
	db $43
ENDM

; $44 snd_repeat_note NOTE, n[, length ...]
MACRO snd_repeat_note
	db $44
	db \1
	db \2
	SHIFT 2
	REPT _NARG	; the length bytes, one per note, if no fixed length
		db \1
		SHIFT
	ENDR
ENDM

; $45 snd_transpose2 s
MACRO snd_transpose2
	db $45
	db \1
ENDM

; --- SFX -----------------------------------------------------------------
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

; sfx_note NOTE[, length]: the SFX code uses (byte & $7F) as a BYTE offset into TblPeriod,
; so an SFX note byte is $80 + 2 * (NOTE - $80) (only notes up to $BF can be reached)
MACRO sfx_note
	ASSERT (\1) >= $80 && (\1) < $C0
	db $80 + ((\1) - $80) * 2
	IF _NARG > 1
		db \2
	ENDC
ENDM

; sfx_pitch offset[, length]: an odd byte offset (1-$7F) into TblPeriod. The frequency is then
; read from the high byte of one entry and the low byte of the next (used for noise SFX)
MACRO sfx_pitch
	db $80 | (\1)
	IF _NARG > 1
		db \2
	ENDC
ENDM

