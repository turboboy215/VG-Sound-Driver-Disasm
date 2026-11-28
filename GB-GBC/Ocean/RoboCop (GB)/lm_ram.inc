; The Little Mermaid II: Pinball Frenzy (E) - sound RAM, read from the ROM.
; Both sound banks (1 and 2) share this RAM.
		INCLUDE	"ocean_hw.inc"
DEF wMzChannel1	EQU $C2A1	; music ch1..ch4: 54-byte blocks (driver uses 40)
DEF wMzChannel2	EQU $C2D7
DEF wMzChannel3	EQU $C30D
DEF wMzChannel4	EQU $C343
DEF wFxChannel1	EQU $C379	; SFX ch1..ch4
DEF wFxChannel2	EQU $C3AF
DEF wFxChannel3	EQU $C3E5
DEF wFxChannel4	EQU $C41B
DEF wMzSP	EQU $C445
DEF wMzNumber	EQU $C447
DEF wFxNumber	EQU $C448
DEF wMzPlaying	EQU $C449
DEF wMzWavePtr	EQU $C44A
DEF wMzShift	EQU $C450	; refresh-rate pattern (see doc)
DEF hChannelVol	EQU $FFE8
DEF hShadowNR12	EQU $FFE9
DEF hShadowNR22	EQU $FFEA
DEF hShadowNR32	EQU $FFEB
DEF hShadowNR42	EQU $FFEC
DEF hActualNR32	EQU $FFED	; only referenced in IF 0 code; value not in the ROM
