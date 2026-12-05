; Sound engine copy for bank $10

INCLUDE "includes.asm"

DEF ENGINE_UNUSED_408B EQUS "$d8, $d9, $da, $53, $30"
DEF ENGINE_UNUSED_40BB EQUS "$2e, $3d, $3e, $0d, $0e"
DEF ENGINE_UNUSED_40EC EQUS "$77, $ef, $f0, $f1"
DEF ENGINE_UNUSED_417C EQUS "$ee, $cd, $51, $30"

SECTION "Sound Engine 10", ROMX[$4000], BANK[$10]

INCLUDE "audio/engine.asm"
INCLUDE "audio/engine_data.asm"

SongHeaderPointers:
	dw Music_Nothing
	dw Music_BlueField
	dw Music_CatchEmBlue
	dw Music_HurryUpBlue
	dw Music_HiScore
	dw Music_GameOver

INCLUDE "audio/music/10_nothing.asm"
INCLUDE "audio/music/10_bluefield.asm"
INCLUDE "audio/music/10_catchemblue.asm"
INCLUDE "audio/music/10_hiscore.asm"
INCLUDE "audio/music/10_gameover.asm"
INCLUDE "audio/music/10_hurryupblue.asm"

INCLUDE "audio/sfx.asm"
INCLUDE "audio/cry_data.asm"
INCLUDE "audio/cries.asm"

; end of bank
	db $00 ; unused
