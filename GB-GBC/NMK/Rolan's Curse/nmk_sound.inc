; NMK sound driver (Rolan's Curse, Ninja Taro, Rolan's Curse II): registers and data macros
IF !DEF(NMK_SOUND_INC)
DEF NMK_SOUND_INC EQU 1

; ---- sound registers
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

; ---- note names (low nibble of a note byte, added to the track's key)
DEF C_    EQU 0
DEF Cs_   EQU 1
DEF D_    EQU 2
DEF Ds_   EQU 3
DEF E_    EQU 4
DEF F_    EQU 5
DEF Fs_   EQU 6
DEF G_    EQU 7
DEF Gs_   EQU 8
DEF A_    EQU 9
DEF As_   EQU 10
DEF B_    EQU 11
DEF C_HI  EQU 12           ; one octave above C_
DEF Cs_HI EQU 13
DEF D_HI  EQU 14
DEF NONE  EQU $FF          ; "no envelope" in `envelope`

; ---- sound headers
MACRO sound_track          ; track (0-3 sfx, 4-7 music), stream
	db \1
	dw \2
ENDM
MACRO sound_end
	db $FF
ENDM

; ---- track events
MACRO note                 ; length index 1-12, note (C_ ... D_HI)
	ASSERT (\1) <= 12 && (\2) <= 14
	db ((\1) << 4) | (\2)
ENDM
MACRO noise                ; length index, noise step 0-14 (noise channel)
	ASSERT (\1) <= 12 && (\2) <= 14
	db ((\1) << 4) | (\2)
ENDM
MACRO rest                 ; length index
	ASSERT (\1) <= 12
	db ((\1) << 4) | $0F
ENDM
MACRO snd_nop
	db $00
ENDM
MACRO volume               ; 0-15 (wave channel: 1 = 100%, 2 = 50%, 3 = 25%)
	db $D0 | (\1)
ENDM
MACRO envelope             ; volume envelope (wave channel: gate frames), pitch envelope or NONE
	db $E0, \1, \2
ENDM
MACRO vibrato
	db $E1, \1
ENDM
MACRO vibrato_off
	db $E1, $FF
ENDM
MACRO key                  ; octave 0-5, semitone 0-15
	db $E2, ((\1) << 4) | (\2)
ENDM
MACRO tie
	db $E3
ENDM
MACRO detune_on
	db $E4
ENDM
MACRO detune_off
	db $E5
ENDM
MACRO pan_center
	db $E6
ENDM
MACRO pan_left
	db $E7
ENDM
MACRO pan_right
	db $E8
ENDM
MACRO noise_mode           ; NR43 low bits (bit 3 = 7-bit LFSR, bits 0-2 = divisor)
	db $E9, \1
ENDM
MACRO transpose            ; -127 ... +127 semitones (sign + magnitude)
	IF (\1) < 0
		db $EA, $80 | -(\1)
	ELSE
		db $EA, \1
	ENDC
ENDM
MACRO octave_up
	db $EB
ENDM
MACRO octave_down
	db $EC
ENDM
MACRO duty                 ; 0-3 = 12.5 / 25 / 50 / 75 %
	db $F0 | (\1)
ENDM
MACRO wave
	db $F4, \1
ENDM
MACRO speed                ; length table 0-3
	db $F5 + (\1)
ENDM
MACRO snd_jump
	db $F9
	dw \1
ENDM
MACRO snd_jump_alt         ; jumps every second time it is read
	db $FA
	dw \1
ENDM
MACRO loop_start           ; count
	db $FB, \1
ENDM
MACRO loop_end             ; address of the loop_start (play resumes 2 bytes after it)
	db $FC
	dw \1
ENDM
MACRO snd_call
	db $FD
	dw \1
ENDM
MACRO snd_ret
	db $FE
ENDM
MACRO end_track
	db $FF
ENDM

; ---- volume / pitch envelopes
MACRO env                  ; value, frames (0 = 256)
	db \1, \2
ENDM
MACRO env_pan              ; sets pan bits (1 = right, 2 = left, 3 = both) of the owning track
	db $80, \1
ENDM
MACRO env_end
	db $FF
ENDM

; ---- vibratos
MACRO vib_delay            ; frames before the vibrato starts
	db $80 | (\1)
ENDM
MACRO vib_header           ; header without delay (bit 7 clear; the value is not used)
	db \1
ENDM
MACRO vib                  ; period offset, frames (0 = 256)
	db \1, \2
ENDM
MACRO vib_loop
	db $FF
ENDM

ENDC
