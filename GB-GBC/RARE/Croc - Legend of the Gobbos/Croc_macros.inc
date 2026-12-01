; Croc sound data macros
; Macros for the sound data only (the driver code uses none).

; --- notes ---------------------------------------------------------------
; note NOTE[, length] / rest [length]
; The length byte is present only while the channel has no fixed length
; (snd_length 0 / snd_length_0 / snd_legato_off); with a fixed length it must be left out.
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
; $00 snd_end  -- stops the channel
MACRO snd_end
	db $00
ENDM

; $01 snd_jump address  -- big-endian address
MACRO snd_jump
	db $01
	db HIGH(\1), LOW(\1)	; big-endian
ENDM

; $02 snd_jump_back address  -- back from this byte: (address of r) + r - 256
MACRO snd_jump_back
	db $02
	ASSERT (\1) < @ && (\1) >= @ - $100
	db (\1) - @ + $100	; back from this byte
ENDM

; $03 snd_duty_env value, value  -- NRx1, NRx2; CH_VOL_SET = NRx2 & $F0
MACRO snd_duty_env
	db $03
	db \1
	db \2
ENDM

; $04 snd_duty_env_b value, value  -- the same as snd_duty_env (a second copy of the handler)
MACRO snd_duty_env_b
	db $04
	db \1
	db \2
ENDM

; $05 snd_wave value  -- loads 16 bytes from TblWave + offset
MACRO snd_wave
	db $05
	db \1
ENDM

; $06 snd_call value, address  -- runs the subroutine n times
MACRO snd_call
	db $06
	db \1
	dw \2
ENDM

; $07 snd_ret
MACRO snd_ret
	db $07
ENDM

; $08 snd_legato  -- only the first note is triggered; sets a fixed length of 1
MACRO snd_legato
	db $08
ENDM

; $09 snd_legato_off  -- also CH_FIX_LEN = 0
MACRO snd_legato_off
	db $09
ENDM

; $0A snd_env value  -- NRx2; CH_VOL_SET = NRx2 & $F0
MACRO snd_env
	db $0A
	db \1
ENDM

; $0B snd_duty value  -- NRx1
MACRO snd_duty
	db $0B
	db \1
ENDM

; $0C snd_duty_40 value  -- NRx1, then writes $40 to CH_FREQ_LO
MACRO snd_duty_40
	db $0C
	db \1
ENDM

; $0D snd_length value  -- fixed length n (0 = length bytes)
MACRO snd_length
	db $0D
	db \1
ENDM

; $0E snd_vibrato value, value, value  -- len, speed, step
MACRO snd_vibrato
	db $0E
	db \1
	db \2
	db \3
ENDM

; $0F snd_vibrato_off
MACRO snd_vibrato_off
	db $0F
ENDM

; $10 snd_slide value, value, value, value, value  -- speed, count, step, reversed, delay
MACRO snd_slide
	db $10
	db \1
	db \2
	db \3
	db \4
	db \5
ENDM

; $11 snd_slide_short value, value, value  -- count, delay, step (speed 1)
MACRO snd_slide_short
	db $11
	db \1
	db \2
	db \3
ENDM

; $12 snd_tempo value  -- wSndTempo
MACRO snd_tempo
	db $12
	db \1
ENDM

; $13 snd_transpose value  -- CH_TRANSPOSE
MACRO snd_transpose
	db $13
	db \1
ENDM

; $14 snd_vibrato_delay value, value, value, value  -- len, speed, step, delay
MACRO snd_vibrato_delay
	db $14
	db \1
	db \2
	db \3
	db \4
ENDM

; $15 snd_duty12_env value  -- NRx1 = $00, NRx2
MACRO snd_duty12_env
	db $15
	db \1
ENDM

; $16 snd_duty25_env value  -- NRx1 = $40, NRx2
MACRO snd_duty25_env
	db $16
	db \1
ENDM

; $17 snd_duty50_env value  -- NRx1 = $80, NRx2
MACRO snd_duty50_env
	db $17
	db \1
ENDM

; $18 snd_vol_0  -- CH_VOL_SET = $00, volume alternation off
MACRO snd_vol_0
	db $18
ENDM

; $19 snd_vol_1  -- CH_VOL_SET = $10, volume alternation off
MACRO snd_vol_1
	db $19
ENDM

; $1A snd_vol_2  -- CH_VOL_SET = $20, volume alternation off
MACRO snd_vol_2
	db $1A
ENDM

; $1B snd_vol_3  -- CH_VOL_SET = $30, volume alternation off
MACRO snd_vol_3
	db $1B
ENDM

; $1C snd_vol_4  -- CH_VOL_SET = $40, volume alternation off
MACRO snd_vol_4
	db $1C
ENDM

; $1D snd_vol_5  -- CH_VOL_SET = $50, volume alternation off
MACRO snd_vol_5
	db $1D
ENDM

; $1E snd_vol_6  -- CH_VOL_SET = $60, volume alternation off
MACRO snd_vol_6
	db $1E
ENDM

; $1F snd_vol_7  -- CH_VOL_SET = $70, volume alternation off
MACRO snd_vol_7
	db $1F
ENDM

; $20 snd_vol_8  -- CH_VOL_SET = $80, volume alternation off
MACRO snd_vol_8
	db $20
ENDM

; $21 snd_vol_9  -- CH_VOL_SET = $90, volume alternation off
MACRO snd_vol_9
	db $21
ENDM

; $22 snd_vol_10  -- CH_VOL_SET = $A0, volume alternation off
MACRO snd_vol_10
	db $22
ENDM

; $23 snd_vol_11  -- CH_VOL_SET = $B0, volume alternation off
MACRO snd_vol_11
	db $23
ENDM

; $24 snd_vol_12  -- CH_VOL_SET = $C0, volume alternation off
MACRO snd_vol_12
	db $24
ENDM

; $25 snd_vol_13  -- CH_VOL_SET = $D0, volume alternation off
MACRO snd_vol_13
	db $25
ENDM

; $26 snd_vol_14  -- CH_VOL_SET = $E0, volume alternation off
MACRO snd_vol_14
	db $26
ENDM

; $27 snd_vol_15  -- CH_VOL_SET = $F0, volume alternation off
MACRO snd_vol_15
	db $27
ENDM

; $28 snd_length_0  -- fixed length 0 (= length bytes)
MACRO snd_length_0
	db $28
ENDM

; $29 snd_length_1  -- fixed length 1
MACRO snd_length_1
	db $29
ENDM

; $2A snd_length_2  -- fixed length 2
MACRO snd_length_2
	db $2A
ENDM

; $2B snd_length_3  -- fixed length 3
MACRO snd_length_3
	db $2B
ENDM

; $2C snd_length_4  -- fixed length 4
MACRO snd_length_4
	db $2C
ENDM

; $2D snd_length_5  -- fixed length 5
MACRO snd_length_5
	db $2D
ENDM

; $2E snd_length_6  -- fixed length 6
MACRO snd_length_6
	db $2E
ENDM

; $2F snd_length_7  -- fixed length 7
MACRO snd_length_7
	db $2F
ENDM

; $30 snd_length_8  -- fixed length 8
MACRO snd_length_8
	db $30
ENDM

; $31 snd_call_1 address  -- snd_call with a fixed count
MACRO snd_call_1
	db $31
	dw \1
ENDM

; $32 snd_call_2 address  -- snd_call with a fixed count
MACRO snd_call_2
	db $32
	dw \1
ENDM

; $33 snd_call_3 address  -- snd_call with a fixed count
MACRO snd_call_3
	db $33
	dw \1
ENDM

; $34 snd_call_4 address  -- snd_call with a fixed count
MACRO snd_call_4
	db $34
	dw \1
ENDM

; $35 snd_call_5 address  -- snd_call with a fixed count
MACRO snd_call_5
	db $35
	dw \1
ENDM

; $36 snd_call_6 address  -- snd_call with a fixed count
MACRO snd_call_6
	db $36
	dw \1
ENDM

; $37 snd_call_8 address  -- snd_call with a fixed count
MACRO snd_call_8
	db $37
	dw \1
ENDM

; $38 snd_call_16 address  -- snd_call with a fixed count
MACRO snd_call_16
	db $38
	dw \1
ENDM

; --- sound effects ---------------------------------------------------------
; header: speed, NRx1, NRx2, (NRx4 bit 6 | fixed length in bits 0-5)
MACRO sfx_header
	db \1, \2, \3, \4
ENDM

MACRO sfx_end
	db $00
ENDM

; NRx1, NRx2, (NRx4 bit 6 | fixed length in bits 0-5)
MACRO sfx_duty_env_len
	db $02, \1, \2, \3
ENDM

; len, step (stored negated), first delay, speed
MACRO sfx_vibrato
	db $04, \1, \2, \3, \4
ENDM

; delay, speed - 1, count, step, reversed steps
MACRO sfx_slide
	db $06, \1, \2, \3, \4, \5
ENDM

; NR10
MACRO sfx_sweep
	db $08, \1
ENDM
