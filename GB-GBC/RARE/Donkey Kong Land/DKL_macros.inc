; Donkey Kong Land sound data macros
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

; dnote n: one of the 96 (length, note) pairs in TblNoteDict.
; Pairs 0-47 are bytes $D0-$FF, pairs 48-95 are bytes $50-$7F.
MACRO dnote
	ASSERT (\1) >= 0 && (\1) < 96
	IF (\1) < 48
		db $D0 + (\1)
	ELSE
		db $50 + (\1) - 48
	ENDC
ENDM

; dict_entry length, NOTE: one entry of TblNoteDict
MACRO dict_entry
	db \1, \2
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

; $05 snd_call_1 address
MACRO snd_call_1
	db $05
	dw \1
ENDM

; $06 snd_call_2 address
MACRO snd_call_2
	db $06
	dw \1
ENDM

; $07 snd_call_3 address
MACRO snd_call_3
	db $07
	dw \1
ENDM

; $08 snd_call_4 address
MACRO snd_call_4
	db $08
	dw \1
ENDM

; $09 snd_call_6 address
MACRO snd_call_6
	db $09
	dw \1
ENDM

; $0A snd_call_8 address
MACRO snd_call_8
	db $0A
	dw \1
ENDM

; $0B snd_call_16 address
MACRO snd_call_16
	db $0B
	dw \1
ENDM

; $0C snd_ret
MACRO snd_ret
	db $0C
ENDM

; $0D snd_length n
MACRO snd_length
	db $0D
	db \1
ENDM

; $0E snd_length_1
MACRO snd_length_1
	db $0E
ENDM

; $0F snd_length_2
MACRO snd_length_2
	db $0F
ENDM

; $10 snd_length_4
MACRO snd_length_4
	db $10
ENDM

; $11 snd_length_6
MACRO snd_length_6
	db $11
ENDM

; $12 snd_length_8
MACRO snd_length_8
	db $12
ENDM

; $13 snd_length_off
MACRO snd_length_off
	db $13
ENDM

; $14 snd_vibrato n, n, signed
MACRO snd_vibrato
	db $14
	db \1
	db \2
	db LOW(\3)
ENDM

; $15 snd_vibrato_off
MACRO snd_vibrato_off
	db $15
ENDM

; $16 snd_transpose_0
MACRO snd_transpose_0
	db $16
ENDM

; $17 snd_transpose_12
MACRO snd_transpose_12
	db $17
ENDM

; $18 snd_transpose signed
MACRO snd_transpose
	db $18
	db LOW(\1)
ENDM

; $19 snd_transpose_add signed
MACRO snd_transpose_add
	db $19
	db LOW(\1)
ENDM

; $1A snd_transpose_up2
MACRO snd_transpose_up2
	db $1A
ENDM

; $1B snd_transpose_down2
MACRO snd_transpose_down2
	db $1B
ENDM

; $1C snd_transpose_up5
MACRO snd_transpose_up5
	db $1C
ENDM

; $1D snd_transpose_down5
MACRO snd_transpose_down5
	db $1D
ENDM

; $1E snd_vibrato_delay n, n, signed, n
MACRO snd_vibrato_delay
	db $1E
	db \1
	db \2
	db LOW(\3)
	db \4
ENDM

; $1F snd_vol_1
MACRO snd_vol_1
	db $1F
ENDM

; $20 snd_vol_2
MACRO snd_vol_2
	db $20
ENDM

; $21 snd_vol_3
MACRO snd_vol_3
	db $21
ENDM

; $22 snd_vol_4
MACRO snd_vol_4
	db $22
ENDM

; $23 snd_vol_5
MACRO snd_vol_5
	db $23
ENDM

; $24 snd_vol_6
MACRO snd_vol_6
	db $24
ENDM

; $25 snd_vol_7
MACRO snd_vol_7
	db $25
ENDM

; $26 snd_duty12_env value
MACRO snd_duty12_env
	db $26
	db \1
ENDM

; $27 snd_duty25_env value
MACRO snd_duty25_env
	db $27
	db \1
ENDM

; $28 snd_duty50_env value
MACRO snd_duty50_env
	db $28
	db \1
ENDM

; $29 snd_duty_env value, value
MACRO snd_duty_env
	db $29
	db \1
	db \2
ENDM

; $2A snd_jsub address
MACRO snd_jsub
	db $2A
	dw \1
ENDM

; $2B snd_ret_length_off
MACRO snd_ret_length_off
	db $2B
ENDM

; $2C snd_wave value
MACRO snd_wave
	db $2C
	db \1
ENDM

; $2D snd_env value
MACRO snd_env
	db $2D
	db \1
ENDM

; $2E snd_env_23
MACRO snd_env_23
	db $2E
ENDM

; $2F snd_env_51
MACRO snd_env_51
	db $2F
ENDM

; $30 snd_env_71
MACRO snd_env_71
	db $30
ENDM

; $31 snd_env_61
MACRO snd_env_61
	db $31
ENDM

; $32 snd_env_37
MACRO snd_env_37
	db $32
ENDM

; $33 snd_env_38
MACRO snd_env_38
	db $33
ENDM

; $34 snd_env_53
MACRO snd_env_53
	db $34
ENDM

; $35 snd_env_67
MACRO snd_env_67
	db $35
ENDM

; $36 snd_env_A1
MACRO snd_env_A1
	db $36
ENDM

; $37 snd_env_58
MACRO snd_env_58
	db $37
ENDM

; $38 snd_env_68
MACRO snd_env_68
	db $38
ENDM

; $39 snd_env_32
MACRO snd_env_32
	db $39
ENDM

; $3A snd_env_33
MACRO snd_env_33
	db $3A
ENDM

; $3B snd_env_22
MACRO snd_env_22
	db $3B
ENDM

; $3C snd_duty value
MACRO snd_duty
	db $3C
	db \1
ENDM

; $3D snd_jret
MACRO snd_jret
	db $3D
ENDM

; $3E snd_loop n
MACRO snd_loop
	db $3E
	db \1
ENDM

; $3F snd_loop_2
MACRO snd_loop_2
	db $3F
ENDM

; $40 snd_loop_3
MACRO snd_loop_3
	db $40
ENDM

; $41 snd_loop_4
MACRO snd_loop_4
	db $41
ENDM

; $42 snd_loop_end
MACRO snd_loop_end
	db $42
ENDM

; $43 snd_ret_transpose_0
MACRO snd_ret_transpose_0
	db $43
ENDM

; $44 snd_jsub2 address
MACRO snd_jsub2
	db $44
	dw \1
ENDM

; $45 snd_jret2
MACRO snd_jret2
	db $45
ENDM

; $46 snd_jret2_length_off
MACRO snd_jret2_length_off
	db $46
ENDM

; $47 snd_jret2_transpose_0
MACRO snd_jret2_transpose_0
	db $47
ENDM

; $48 snd_duty_env40 value
MACRO snd_duty_env40
	db $48
	db \1
ENDM

; --- sound effects -------------------------------------------------------
; sfx_header speed, length|duty, envelope
MACRO sfx_header
	db \1, \2, \3
ENDM

; $00 sfx_end
MACRO sfx_end
	db $00
ENDM

; $02 sfx_len_duty_env value, value
MACRO sfx_len_duty_env
	db $02
	db \1
	db \2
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

