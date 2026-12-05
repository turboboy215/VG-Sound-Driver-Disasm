; Sound engine copy for bank $11

INCLUDE "includes.asm"

DEF ENGINE_UNUSED_408B EQUS "$f5, $1b, $1a, $77, $11"
DEF ENGINE_UNUSED_40BB EQUS "$41, $0e, $c9, $54, $50"
DEF ENGINE_UNUSED_40EC EQUS "$58, $46, $91, $46"
DEF ENGINE_UNUSED_417C EQUS "$87, $56, $bf, $56"

SECTION "Sound Engine 11", ROMX[$4000], BANK[$11]

INCLUDE "audio/engine.asm"
INCLUDE "audio/engine_data.asm"

SongHeaderPointers:
	dw Music_Nothing
	dw Music_WhackTheDiglett
	dw Music_WhackTheDugtrio
	dw Music_SeelStage
	dw Music_Title

INCLUDE "audio/music/11_nothing.asm"
INCLUDE "audio/music/11_whackthediglett.asm"
INCLUDE "audio/music/11_whackthedugtrio.asm"
INCLUDE "audio/music/11_seelstage.asm"
INCLUDE "audio/music/11_title.asm"

INCLUDE "audio/sfx.asm"
INCLUDE "audio/cry_data.asm"
INCLUDE "audio/cries.asm"

; end of bank
	ds 649, $00 ; unused
