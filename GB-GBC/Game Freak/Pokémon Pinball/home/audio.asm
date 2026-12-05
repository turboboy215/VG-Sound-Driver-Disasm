; Bank 0 interface to the sound engine copies in banks $0F-$13.
; (Part of the game code; included so the call chain is complete.)

INCLUDE "includes.asm"

SECTION "Audio Home", ROM0[$047e]

; Play song e of the engine copy in bank wCurrentSongBank.
PlaySong:
	ldh a, [hLoadedROMBank]
	push af
	ld a, [wCurrentSongBank]
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	ld a, e
	ld [wStageSong], a
	ld a, [wCurrentSongBank]
	ld [wStageSongBank], a
	call _PlayMusic
	pop af
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	ret

; Play sound effect e with priority/duration d.
; While wSFXTimer is running, only effects with d != 0 may interrupt.
; Nothing is played while a cry has priority (wSFXPriority).
PlaySoundEffect:
	ld a, [wSFXPriority]
	and a
	ret nz
	ld a, [wSFXTimer]
	and a
	jr z, .play
	ld a, d
	and a
	ret z
.play
	ld a, d
	ld [wSFXTimer], a
	ld d, $00 ; only e is used as the sfx id
	ldh a, [hLoadedROMBank]
	push af
	ld a, [wCurrentSongBank]
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	call _PlaySFX
	pop af
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	ret

; Play sound effect e only if channels 5-7 are all idle.
PlaySFXIfNoneActive:
	push bc
	push de
	push hl
	ld a, [wChannel5Flags1]
	ld hl, wChannel6Flags1
	or [hl]
	ld hl, wChannel7Flags1
	or [hl]
	and $01
	call z, PlaySoundEffect
	pop hl
	pop de
	pop bc
	ret

; Play the cry of Pokemon e (1-151).
PlayCry:
	ldh a, [hLoadedROMBank]
	push af
	ld a, [wCurrentSongBank]
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	call _PlayCry
	pop af
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	ret

; Called from V-Blank, or from the timer interrupt during the pinball stages
; (TMA = -68 at 4096 Hz = ~60.2 Hz) so that long V-Blank work does not
; slow down the music.
UpdateSound:
	ldh a, [hLoadedROMBank]
	push af
	ld a, [wCurrentSongBank]
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	call _UpdateSound
	pop af
	ldh [hLoadedROMBank], a
	ld [MBC5RomBank], a
	ld a, [wSFXTimerCounter]
	inc a
	ld [wSFXTimerCounter], a
	and $03
	ret nz
	ld a, [wSFXTimer]
	and a
	ret z
	dec a
	ld [wSFXTimer], a
	ret

; a = ROM bank of the engine copy to use ($0f-$13)
SetSongBank:
	di
	ld [wCurrentSongBank], a
	ei
	ret
