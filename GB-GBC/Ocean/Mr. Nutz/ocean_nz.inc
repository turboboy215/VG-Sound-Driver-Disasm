; Ocean sound driver command codes - Mr. Nutz (consecutive codes $80-$A0, $60 = NOISE,
; $C0-$FF = length bytes). Mr. Nutz also has its own channel-block layout, defined
; here; ocean_sound.inc then skips its own field definitions.
DEF CMD_TRANS		EQU $80	; in the table, but MzReadSeq reads $80 as a note
DEF CMD_JUMP		EQU $81
DEF CMD_END		EQU $82
DEF CMD_LENGTH		EQU $83
DEF CMD_MANUAL		EQU $84
DEF CMD_LONG		EQU $85
DEF CMD_REST		EQU $86
DEF CMD_GLION		EQU $87
DEF CMD_GLIOFF		EQU $88
DEF CMD_EFFON		EQU $89
DEF CMD_EFFOFF		EQU $8A
DEF CMD_VIBON		EQU $8B
DEF CMD_VIBOFF		EQU $8C
DEF CMD_ARPON		EQU $8D
DEF CMD_ARPOFF		EQU $8E
DEF CMD_ENV		EQU $8F
DEF CMD_DRUM		EQU $90
DEF CMD_POKE		EQU $91
DEF CMD_WAVE		EQU $92
DEF CMD_TMP_WAVE	EQU $93
DEF CMD_OLD_WAVE	EQU $94
DEF CMD_DUTY		EQU $95
DEF CMD_SWEEP		EQU $96
DEF CMD_GTRANS		EQU $97	; in sequences (there are no lists)
DEF CMD_VOLENV		EQU $98
DEF CMD_ENVHOLD		EQU $99
DEF CMD_DUTY12		EQU $9A
DEF CMD_DUTY25		EQU $9B
DEF CMD_DUTY50		EQU $9C
DEF CMD_DUTY75		EQU $9D
DEF CMD_OLDMODE		EQU $9E
DEF CMD_TEMPO		EQU $9F
DEF CMD_HOLDON		EQU $A0	; sets MZ_HOLDON, which nothing reads
DEF CMD_NOISE		EQU $60	; sequences: $60 nn = NR43 value as a note
DEF CMD_LEN		EQU $C0	; sequences: $C0-$FF = MZ_AUTO_LEN 1-64

; Channel block (no list pointer or SEQ_LOOP: the fields after MZ_SEQ_CURR move down by 3)
DEF MZ_RET		EQU 0
DEF MZ_STATUS		EQU 2
DEF MZ_FLAGS		EQU 3
DEF MZ_SEQ_CURR		EQU 4	; (w)
DEF MZ_SEQ_TRAN		EQU 6	; cleared by END; set only by the unreachable TRANS
DEF MZ_NOTE		EQU 7
DEF MZ_EFF_TRAN		EQU 8
DEF MZ_EFF_LEN		EQU 9
DEF MZ_EFF_LEN_V	EQU 10
DEF MZ_ENVELOPE		EQU 11
DEF MZ_VOLUME		EQU 12
DEF MZ_PERIOD		EQU 13	; (w) bit 15 = trigger
DEF MZ_DUTY		EQU 15
DEF MZ_AUTO_LEN		EQU 16
DEF MZ_NOTE_LEN		EQU 17	; (w)
DEF MZ_GLI_TRAN		EQU 19
DEF MZ_GLI_LEN		EQU 20
DEF MZ_GLI_LEN_V	EQU 21
DEF MZ_GLI_DELTA	EQU 22	; (w)
DEF MZ_VIB_LEN		EQU 24
DEF MZ_VIB_LEN_V	EQU 25
DEF MZ_VIB_DELTA	EQU 26	; (w)
DEF MZ_VIB_DEL_V	EQU 28
DEF MZ_VIB_DEL		EQU 29
DEF MZ_VIB_TRAN		EQU 30
DEF MZ_ARP_BASE		EQU 31	; (w)
DEF MZ_ARP_CURR		EQU 33	; (w)
DEF MZ_DRUM_CURR	EQU 35	; (w)
DEF MZ_UNUSED37		EQU 37
DEF MZ_VENV_PTR		EQU 38	; (w)
DEF MZ_VENV_CNT		EQU 40	; $FF = off / holding
DEF MZ_VENV_VAL		EQU 41
DEF MZ_VENV_IDX		EQU 42
DEF MZ_VENV_HOLD	EQU 43	; nonzero = notes don't restart the envelope
DEF MZ_LEN_MODE		EQU 44	; nonzero = length bytes go with the following note
DEF MZ_HOLDON		EQU 45	; written by HOLDON and InitMzChannel only

MACRO mz_tempo		; t : wMzTempo = wMzTempoCount = t
	db CMD_TEMPO, \1
ENDM
MACRO mz_holdon		; sets MZ_HOLDON (no effect)
	db CMD_HOLDON
ENDM
MACRO chain_part	; play this part (four sequence pointers)
	dw \1
ENDM
MACRO chain_jump	; continue the chain at this address
	dw $FFFF, \1
ENDM
MACRO chain_end		; end of the tune
	dw 0
ENDM
