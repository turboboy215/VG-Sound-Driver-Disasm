; Pikachu voice clips (bank $14)

INCLUDE "includes.asm"

SECTION "Pikachu PCM", ROMX[$4000], BANK[$14]

; Play Pikachu PCM sound clip a (0-1) via callba.
; Same 1-bit PCM method as Pokemon Yellow: wave RAM is filled with $ff
; and every sample bit switches the wave channel output level (NR32)
; between mute ($00) and 100% ($20).
PlayPikachuSoundClip:
	sla a
	ld c, a
	ld b, $00
	ld hl, PikachuSoundClipPointers
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	push hl
	di
	ld b, $04
.wait_ly0
	ldh a, [rLY]
	and a
	jr nz, .wait_ly0
	dec b
	jr nz, .wait_ly0
	xor a
	ldh [rNR50], a
	ldh [rNR51], a
	ld a, $80
	ldh [rNR52], a
	xor a
	ldh [rNR30], a
	ld hl, wSavedWavePattern
	ld c, $30
	ld b, $10
.save_wave
	ldh a, [c]
	ld [hli], a
	ld a, $ff
	ldh [c], a
	inc c
	dec b
	jr nz, .save_wave
	ld a, $80
	ldh [rNR30], a
	ld a, $ff
	ldh [rNR31], a
	ld a, $20
	ldh [rNR32], a
	ld a, $ff
	ldh [rNR33], a
	ld a, $87
	ldh [rNR34], a
	ld a, $77
	ldh [rNR50], a
	ld a, $44
	ldh [rNR51], a
	pop hl
	call PlayPikachuPCM
	xor a
	ldh [rNR50], a
	ldh [rNR51], a
	ldh [rNR52], a
	ld hl, wSavedWavePattern
	ld c, $30
	ld b, $10
.restore_wave
	ld a, [hli]
	ldh [c], a
	inc c
	dec b
	jr nz, .restore_wave
	ld a, $77
	ldh [rNR50], a
	ld a, $ff
	ldh [rNR51], a
	ld a, $80
	ldh [rNR52], a
	ei
	ret

PikachuSoundClipPointers:
	dw PikachuBillboardBonusSoundClip
	dw PikachuThundershockSoundClip

PikachuBillboardBonusSoundClip:
; as in Pokemon Yellow, the length is one less than the data size:
; the last byte is never played
	dw .End - .Start - 1
.Start
	INCBIN "audio/pcm/pikachu_1.pcm"
.End

PikachuThundershockSoundClip:
; as in Pokemon Yellow, the length is one less than the data size:
; the last byte is never played
	dw .End - .Start - 1
.Start
	INCBIN "audio/pcm/pikachu_2.pcm"
.End


; in: hl = clip (dw length - 1, then the samples, 8 per byte, MSB first)
PlayPikachuPCM:
	ld a, [hli]
	ld c, a
	ld a, [hli]
	ld b, a
.loop
	ld a, [hli]
	ld d, a
	ld a, $03
.delay
	dec a
	jr nz, .delay
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	call PlaySoundClipSample
	call LoadNextSoundClipSample
	dec bc
	ld a, c
	or b
	jr nz, .loop
	ret

; output level = bit 7 of d (100% or mute)
LoadNextSoundClipSample:
	ld a, d
	and $80
	srl a
	srl a
	ldh [rNR32], a
	sla d
	ret

PlaySoundClipSample:
	ld a, $03
.loop
	dec a
	jr nz, .loop
	ret
