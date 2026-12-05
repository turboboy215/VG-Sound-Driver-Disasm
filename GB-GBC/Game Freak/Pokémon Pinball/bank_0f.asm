; Sound engine copy for bank $0F

INCLUDE "includes.asm"

DEF ENGINE_UNUSED_408B EQUS "$21, $05, $c4, $3e, $09"
DEF ENGINE_UNUSED_40BB EQUS "$01, $55, $cd, $71, $54"
DEF ENGINE_UNUSED_40EC EQUS "$c3, $57, $41, $cd"
DEF ENGINE_UNUSED_417C EQUS "$cd, $2e, $45, $ca"

SECTION "Sound Engine 0F", ROMX[$4000], BANK[$0F]

; the home routines call the entry points through this copy
EXPORT _InitSound, _PlayMusic, _PlaySFX, _PlayCry, _UpdateSound

INCLUDE "audio/engine.asm"
INCLUDE "audio/engine_data.asm"

SongHeaderPointers:
	dw Music_Nothing
	dw Music_RedField
	dw Music_CatchEmRed
	dw Music_HurryUpRed
	dw Music_Pokedex
	dw Music_GastlyInTheGraveyard
	dw Music_HaunterInTheGraveyard
	dw Music_GengarInTheGraveyard

INCLUDE "audio/music/0f_nothing.asm"
INCLUDE "audio/music/0f_redfield.asm"
INCLUDE "audio/music/0f_catchemred.asm"
INCLUDE "audio/music/0f_pokedex.asm"
INCLUDE "audio/music/0f_hurryupred.asm"
INCLUDE "audio/music/0f_gastlyinthegraveyard.asm"
INCLUDE "audio/music/0f_haunterinthegraveyard.asm"
INCLUDE "audio/music/0f_gengarinthegraveyard.asm"

INCLUDE "audio/sfx.asm"
INCLUDE "audio/cry_data.asm"
INCLUDE "audio/cries.asm"

; end of bank
	ds 398, $00 ; unused
