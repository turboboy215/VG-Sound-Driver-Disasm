; Sound engine copy for bank $13

INCLUDE "includes.asm"

DEF ENGINE_UNUSED_408B EQUS "$35, $39, $c8, $41, $3b"
DEF ENGINE_UNUSED_40BB EQUS "$39, $a1, $43, $37, $53"
DEF ENGINE_UNUSED_40EC EQUS "$0e, $07, $00, $37"
DEF ENGINE_UNUSED_417C EQUS "$c1, $41, $52, $00"

SECTION "Sound Engine 13", ROMX[$4000], BANK[$13]

INCLUDE "audio/engine.asm"
INCLUDE "audio/engine_data.asm"

SongHeaderPointers:
	dw Music_Nothing
	dw Music_EndCredits
	dw Music_NameEntry

INCLUDE "audio/music/13_nothing.asm"
INCLUDE "audio/music/13_endcredits.asm"
INCLUDE "audio/music/13_nameentry.asm"

INCLUDE "audio/sfx.asm"
INCLUDE "audio/cry_data.asm"
INCLUDE "audio/cries.asm"

; end of bank
	ds 1640, $00 ; unused
