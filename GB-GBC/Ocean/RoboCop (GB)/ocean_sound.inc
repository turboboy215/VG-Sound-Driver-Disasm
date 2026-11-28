; Ocean (Jonathan Dunn) Game Boy sound driver - shared definitions for the
; RoboCop / RoboCop 2 / Hook / Parasol Stars / Jurassic Park 1 and 2 /
; Super James Pond / Mr. Nutz disassemblies.
; The command codes themselves differ between driver versions and are set by
; ocean_v1.inc, ocean_v2.inc, ocean_ps.inc, ocean_jp1.inc, ocean_jp2.inc or
; ocean_nz.inc, included before this file.

		INCLUDE	"ocean_hw.inc"

; ---------------------------------------------------------------------------
; Channel block fields (offsets from the block base; the driver points SP at
; MZ_STATUS so that `call Mz60Hz` stores its return address at MZ_RET).
; ---------------------------------------------------------------------------
IF !DEF(MZ_STATUS)	; Mr. Nutz defines its own layout in ocean_nz.inc
DEF MZ_RET		EQU 0
DEF MZ_STATUS		EQU 2	; nonzero = channel on
DEF MZ_FLAGS		EQU 3	; b0 EFF_V b1 GLI_V b2 DRUM b3 REST b4 EFF b5 GLI b6 VIB b7 ARP
DEF MZ_SEQ_CURR		EQU 4	; (w) sequence pointer
DEF MZ_LST_CURR		EQU 6	; (w) list pointer
DEF MZ_SEQ_LOOP		EQU 8
DEF MZ_SEQ_TRAN		EQU 9
DEF MZ_NOTE		EQU 10
DEF MZ_EFF_TRAN		EQU 11
DEF MZ_EFF_LEN		EQU 12
DEF MZ_EFF_LEN_V	EQU 13
DEF MZ_ENVELOPE		EQU 14	; NRx2 for new notes
DEF MZ_VOLUME		EQU 15	; NRx2 to write this frame ($FF = none)
DEF MZ_PERIOD		EQU 16	; (w) bit 15 = trigger
DEF MZ_DUTY		EQU 18
DEF MZ_AUTO_LEN		EQU 19	; 0 = MANUAL
DEF MZ_NOTE_LEN		EQU 20	; (w)
DEF MZ_GLI_TRAN		EQU 22
DEF MZ_GLI_LEN		EQU 23
DEF MZ_GLI_LEN_V	EQU 24
DEF MZ_GLI_DELTA	EQU 25	; (w)
DEF MZ_VIB_LEN		EQU 27
DEF MZ_VIB_LEN_V	EQU 28
DEF MZ_VIB_DELTA	EQU 29	; (w)
DEF MZ_VIB_DEL_V	EQU 31
DEF MZ_VIB_DEL		EQU 32
DEF MZ_VIB_TRAN		EQU 33
DEF MZ_ARP_BASE		EQU 34	; (w)
DEF MZ_ARP_CURR		EQU 36	; (w)
DEF MZ_DRUM_CURR	EQU 38	; (w)
; Jurassic Park only (48-byte field area):
DEF MZ_VENV_PTR		EQU 41	; (w) volume envelope
DEF MZ_VENV_CNT		EQU 43	; frames left on this step ($FF = off / holding)
DEF MZ_VENV_VAL		EQU 44	; current level
DEF MZ_VENV_IDX		EQU 45	; step number
DEF MZ_VENV_HOLD	EQU 46	; JP2: nonzero = notes don't restart the envelope
DEF MZ_LEN_MODE		EQU 47	; JP2: nonzero = length bytes go with the following note
ENDC

; ---------------------------------------------------------------------------
; Notes (index into TblMzFrq; C1 = 0)
; ---------------------------------------------------------------------------
DEF _oct = 1
REPT 8
	DEF C{d:_oct}  EQU (_oct-1)*12+0
	DEF CS{d:_oct} EQU (_oct-1)*12+1
	DEF D{d:_oct}  EQU (_oct-1)*12+2
	DEF DS{d:_oct} EQU (_oct-1)*12+3
	DEF E{d:_oct}  EQU (_oct-1)*12+4
	DEF F{d:_oct}  EQU (_oct-1)*12+5
	DEF FS{d:_oct} EQU (_oct-1)*12+6
	DEF G{d:_oct}  EQU (_oct-1)*12+7
	DEF GS{d:_oct} EQU (_oct-1)*12+8
	DEF A{d:_oct}  EQU (_oct-1)*12+9
	DEF AS{d:_oct} EQU (_oct-1)*12+10
	DEF B{d:_oct}  EQU (_oct-1)*12+11
	REDEF _oct = _oct + 1
ENDR

; ---------------------------------------------------------------------------
; Sequence-list macros
; ---------------------------------------------------------------------------
MACRO mz_seq		; play sequence n (index into TblMzSeq)
	db \1
ENDM
MACRO mz_loop		; play the next sequence n times (0 = 256)
	db CMD_LOOP, \1
ENDM
MACRO mz_trans		; transpose the next sequence by signed t
	db CMD_TRANS, LOW(\1)
ENDM

; ---------------------------------------------------------------------------
; Sequence macros.  "[len]" = duration byte, present only in MANUAL mode.
; ---------------------------------------------------------------------------
MACRO mz_note		; note[, len]
	db \1
	IF _NARG > 1
		db \2
	ENDC
ENDM
MACRO mz_jump		; continue at address (lists and sequences)
	db CMD_JUMP
	dw \1
ENDM
MACRO mz_end		; end of sequence / end of list
	db CMD_END
ENDM
MACRO mz_length		; every following event lasts l frames
	db CMD_LENGTH, \1
ENDM
MACRO mz_manual		; every following event takes a length byte
	db CMD_MANUAL
ENDM
MACRO mz_tie		; +256 frames on the next event
	db CMD_TIE
ENDM
MACRO mz_rest		; [len]
	db CMD_REST
	IF _NARG > 0
		db \1
	ENDC
ENDM
MACRO mz_glion		; t, l : glide into each note from t/2 semitones over l frames
	db CMD_GLION, LOW(\1), \2
ENDM
MACRO mz_glioff
	db CMD_GLIOFF
ENDM
MACRO mz_effon		; t, l : start each note t semitones away for l frames
	db CMD_EFFON, LOW(\1), \2
ENDM
MACRO mz_effoff
	db CMD_EFFOFF
ENDM
MACRO mz_vibon		; d, t, l : delay d, depth t/4, period 4*l frames
	db CMD_VIBON, \1, LOW(\2), \3
ENDM
MACRO mz_viboff
	db CMD_VIBOFF
ENDM
MACRO mz_arpon		; arpeggio table n
	db CMD_ARPON, \1
ENDM
MACRO mz_arpoff
	db CMD_ARPOFF
ENDM
MACRO mz_env		; NRx2 value for following notes
	db CMD_ENV, \1
ENDM
MACRO mz_drum		; n[, len] : play drum list n
	db CMD_DRUM, \1
	IF _NARG > 1
		db \2
	ENDC
ENDM
MACRO mz_poke		; register, value : write value to the register
	db CMD_POKE, LOW(\1), \2
ENDM
MACRO mz_wave		; 16 bytes : load wave RAM and remember the address
	db CMD_WAVE, \#
ENDM
MACRO mz_tmpwave	; 16 bytes : load wave RAM
	db CMD_TMP_WAVE, \#
ENDM
MACRO mz_oldwave	; reload wave RAM from the remembered address
	db CMD_OLD_WAVE
ENDM
MACRO mz_duty		; NRx1 value
	db CMD_DUTY, \1
ENDM
MACRO mz_sweep		; hi, lo, l, note[, len] : start at note, subtract hi:lo from the period for l frames
	db CMD_SWEEP, \1, \2, \3, \4
	IF _NARG > 4
		db \5
	ENDC
ENDM

; ---------------------------------------------------------------------------
; Drum and arpeggio lists
; ---------------------------------------------------------------------------
MACRO drum_vol		; NRx2 value for the drum (first byte of a drum list)
	db \1
ENDM
MACRO drum_step		; hi, lo : period for one frame (NR44, NR43 on ch4)
	db \1, \2
ENDM
MACRO drum_end
	db $FF
ENDM
MACRO arp_end		; restart the arpeggio list
	db $80
ENDM

; ---------------------------------------------------------------------------
; Jurassic Park 1 and 2 only
; ---------------------------------------------------------------------------
MACRO mz_len		; n (1-64): every following event lasts n frames (one byte, $BF+n).
	db $BF + (\1)	; JP2: right after a note or REST it is that event's length
ENDM
MACRO mz_gtrans		; (lists) transpose all music by signed t from now on
	db CMD_GTRANS, LOW(\1)
ENDM
MACRO mz_volenv		; volume envelope n (TblMzVolEnv), restarted by every note
	db CMD_VOLENV, \1	; ($B2: the code the data uses)
ENDM
MACRO mz_volenvalt	; same handler as mz_volenv ($B0; not used in the data)
	db CMD_VOLENV_ALT, \1
ENDM
MACRO mz_long		; JP2: n : the next event lasts 256 + 32*n frames longer
	db CMD_LONG, \1
ENDM
MACRO mz_noise		; JP2: NR43 value[, len] : play ch4 noise without a period table lookup
	db CMD_NOISE, \1
	IF _NARG > 1
		db \2
	ENDC
ENDM
MACRO mz_envhold	; JP2: n : nonzero = notes don't restart the volume envelope
	db CMD_ENVHOLD, \1
ENDM
MACRO mz_duty12		; JP2: NRx1 = $00
	db CMD_DUTY12
ENDM
MACRO mz_duty25		; JP2: NRx1 = $40
	db CMD_DUTY25
ENDM
MACRO mz_duty50		; JP2: NRx1 = $80
	db CMD_DUTY50
ENDM
MACRO mz_duty75		; JP2: NRx1 = $C0
	db CMD_DUTY75
ENDM
MACRO mz_oldmode	; JP2: Jurassic Park 1 timing (prefix length bytes here, tempo by skipping)
	db CMD_OLDMODE
ENDM
MACRO venv_step		; level, frames : one envelope step (NR32 level in JP1, NRx2 in JP2)
	db \1, \2
ENDM
MACRO venv_hold		; level : last step (frames = $FF). JP1 ignores the level here
	db \1, $FF
ENDM
MACRO venv_end		; JP2: end without changing the volume
	db $FF
ENDM
