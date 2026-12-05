; Game Freak sound engine, Pokemon Pinball version
;
; This file is INCLUDEd once in each of the five sound banks ($0F-$13).
; Every copy is identical except for the unreferenced filler bytes
; (ENGINE_UNUSED_*, defined by each bank file) and the addresses of the
; bank-specific tables SongHeaderPointers, SFXPointers, CryHeaderPointers
; and CryData.
;
; Entry points used by home/audio.asm (all at the same address in every bank):
;   _InitSound    $4000
;   _PlayMusic    $4090
;   _PlaySFX      $40c0
;   _PlayCry      $40f0
;   _UpdateSound  $4180

; Reset all audio RAM and the APU registers, then start the engine.
; (Gold: _InitSound. Pinball clears RAM first and the registers after.)
_InitSound:
	push hl
	push de
	push bc
	push af
	call MusicOff ; stop the engine while everything is reset
	ld hl, wAudio
	ld de, wAudioEnd - wAudio
.clearaudio
	xor a
	ld [hli], a
	dec de
	ld a, e
	or d
	jr nz, .clearaudio
	ld hl, rNR50 ; rNR50, rNR51 = 0, rNR52 = $80 (sound on)
	xor a
	ld [hli], a
	ld [hli], a
	ld a, $80
	ld [hli], a
	ld hl, rNR10
	ld e, NUM_MUSIC_CHANS
.clearsound
	xor a ; 
	ld [hli], a
	ld [hli], a
	ld a, $08
	ld [hli], a
	xor a
	ld [hli], a
	ld a, $80
	ld [hli], a
	dec e
	jr nz, .clearsound
	ld a, $08 ; wPitchSweep = $08 (no sweep)
	ld [wPitchSweep], a
	ld a, MAX_VOLUME
	ld [wVolume], a
	call MusicOn
	pop af
	pop bc
	pop de
	pop hl
	ret

; Load one channel entry of a song/sfx/cry header into its channel struct.
; in:  de = header entry (db channel, dw address)
; out: bc = channel struct, de = next header entry
LoadChannel:
	ld a, [de] ; channel id (bits 6-7 of the first entry hold the channel count)
	inc de
	and NUM_CHANNELS - 1
	ld [wLoadingChannel], a
	ld c, a
	ld b, $00
	ld hl, ChannelPointers
	add hl, bc
	add hl, bc
	ld c, [hl]
	inc hl
	ld b, [hl]
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	res SOUND_CHANNEL_ON, [hl] ; disable the channel while its struct is cleared
	push de
	xor a
	ld hl, CHANNEL_MUSIC_ID
	add hl, bc
	ld e, CHANNEL_STRUCT_LENGTH
.clearchannel
	ld [hli], a
	dec e
	jr nz, .clearchannel
	ld hl, CHANNEL_TEMPO
	add hl, bc
	xor a
	ld [hli], a
	inc a
	ld [hl], a
	ld hl, CHANNEL_NOTE_LENGTH ; default note length 1
	add hl, bc
	ld [hl], a
	pop de
	ld hl, CHANNEL_MUSIC_ADDRESS ; channel data pointer
	add hl, bc
	ld a, [de]
	ld [hli], a
	inc de
	ld a, [de]
	ld [hl], a
	inc de
	ld hl, CHANNEL_MUSIC_ID
	add hl, bc
	ld a, [wMusicID]
	ld [hli], a
	ld a, [wMusicID + 1]
	ld [hl], a
	ret
	db {ENGINE_UNUSED_408B} ; unreferenced; contents differ per bank

; Play song de (index into SongHeaderPointers of this bank).
; Called from home/audio.asm with the ROM bank set to wCurrentSongBank.
_PlayMusic:
	push de
	call _InitSound
	pop de
	call MusicOff ; MusicOff is called a second time (already done by _InitSound)
	ld hl, wMusicID
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, SongHeaderPointers
	add hl, de
	add hl, de
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld a, [de] ; number of channels - 1 in bits 6-7
	rlca
	rlca
	and $03
	inc a
.loop
	push af
	call LoadChannel
	call StartChannel
	pop af
	dec a
	jr nz, .loop
	call MusicOn
	ret
	db {ENGINE_UNUSED_40BB} ; unreferenced; contents differ per bank

; Play sound effect de (index into SFXPointers).
; Unlike Gold, the sound engine is not reset and there is no check
; for an SFX of higher priority (the caller handles wSFXTimer).
_PlaySFX:
	call MusicOff
	ld hl, wMusicID
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, SFXPointers
	add hl, de
	add hl, de
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld a, [de]
	rlca
	rlca
	and $03
	inc a
.loop
	push af
	call LoadChannel
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	set SOUND_SFX, [hl]
	call StartChannel
	pop af
	dec a
	jr nz, .loop
	call MusicOn
	ret
	db {ENGINE_UNUSED_40EC} ; unreferenced; contents differ per bank

; Play the cry of Pokemon e (1-151) using the 6-byte CryData entry:
; base cry id, pitch offset, length (tempo).
_PlayCry:
	call MusicOff
	ld a, e ; cry 0 = no cry
	and a
	ret z
	dec e
	ld d, $00
	ld hl, CryData ; 6 bytes per entry (see audio/cry_data.asm)
	add hl, de
	add hl, de
	add hl, de
	add hl, de
	add hl, de
	add hl, de
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc hl
	ld a, [hli]
	ld [wCryPitch], a
	ld a, [hli]
	ld [wCryPitch + 1], a
	ld a, [hli]
	ld [wCryLength], a
	ld a, [hl]
	ld [wCryLength + 1], a
	ld hl, wMusicID
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, CryHeaderPointers
	add hl, de
	add hl, de
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld a, [de]
	rlca
	rlca
	and $03
	inc a
.loop
	push af
	call LoadChannel
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	set SOUND_CRY, [hl]
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	set SOUND_PITCH_OFFSET, [hl]
	ld hl, CHANNEL_PITCH_OFFSET
	add hl, bc
	ld a, [wCryPitch]
	ld [hli], a
	ld a, [wCryPitch + 1]
	ld [hl], a
	ld a, [wCurChannel] ; NOTE: wCurChannel here is the channel last updated by _UpdateSound, not the one just loaded
	and NUM_MUSIC_CHANS - 1
	cp CHAN4
	jr nc, .start
	ld hl, CHANNEL_TEMPO
	add hl, bc
	ld a, [wCryLength]
	ld [hli], a
	ld a, [wCryLength + 1]
	ld [hl], a
.start
	call StartChannel
	pop af
	dec a
	jr nz, .loop
	ld a, [wLastVolume] ; mute the music while the cry plays (restored by RestoreVolume)
	and a
	jr nz, .end
	ld a, [wVolume]
	ld [wLastVolume], a
	ld a, MAX_VOLUME
	ld [wVolume], a
.end
	ld a, $01
	ld [wSFXPriority], a
	call MusicOn
	ret
	db {ENGINE_UNUSED_417C} ; unreferenced; contents differ per bank

; Called once per frame (V-Blank) or from the timer interrupt during the pinball
; stages. Processes all 8 channels and updates rNR50/rNR51.
_UpdateSound:
	ld a, [wMusicPlaying]
	and a
	ret z
	xor a
	ld [wCurChannel], a
	ld [wSoundOutput], a
	ld bc, wAudio
.loop
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_CHANNEL_ON, [hl]
	jp z, .nextchannel
	ld hl, CHANNEL_NOTE_DURATION
	add hl, bc
	ld a, [hl]
	cp $02
	jr c, .noteover
	dec [hl]
	jr .continue_sound_update
.noteover
	ld hl, CHANNEL_VIBRATO_DELAY
	add hl, bc
	ld a, [hl]
	ld hl, CHANNEL_VIBRATO_DELAY_COUNT
	add hl, bc
	ld [hl], a
	ld hl, CHANNEL_NOTE_CUTOFF ; reload the note cutoff timer (new in Pinball)
	add hl, bc
	ld a, [hl]
	ld hl, CHANNEL_NOTE_CUTOFF_COUNT
	add hl, bc
	ld [hl], a
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	res SOUND_PITCH_SLIDE, [hl]
	call ParseMusic
.continue_sound_update
	ld hl, CHANNEL_DUTY_CYCLE
	add hl, bc
	ld a, [hli]
	ld [wCurTrackDuty], a
	ld a, [hli]
	ld [wCurTrackVolumeEnvelope], a
	ld a, [hli]
	ld [wCurTrackFrequency], a
	ld a, [hl]
	ld [wCurTrackFrequency + 1], a
	call HandleTrackEffects ; pitch offset, pitch slide, vibrato, duty loop, note cutoff
	call HandleNoise
	ld a, [wSFXPriority] ; SFX priority: rest music channels while any SFX channel is active
	and a
	jr z, .next
	ld a, [wCurChannel]
	cp CHAN5
	jr nc, .sfx_channel
	ld hl, wChannel5Flags1
	bit SOUND_CHANNEL_ON, [hl]
	jr nz, .restnote
	ld hl, wChannel6Flags1
	bit SOUND_CHANNEL_ON, [hl]
	jr nz, .restnote
	ld hl, wChannel7Flags1
	bit SOUND_CHANNEL_ON, [hl]
	jr nz, .restnote
	ld hl, wChannel8Flags1
	bit SOUND_CHANNEL_ON, [hl]
	jr z, .next
.restnote
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_REST, [hl]
.next
	ld a, [wCurChannel]
	cp CHAN5
	jr nc, .sfx_channel
	ld hl, CHANNEL_STRUCT_LENGTH * 4 + CHANNEL_FLAGS1 ; is the SFX channel that overlaps this music channel active?
	add hl, bc
	bit SOUND_CHANNEL_ON, [hl]
	jr nz, .sound_channel_on
.sfx_channel
	call UpdateChannels
	ld hl, CHANNEL_TRACKS
	add hl, bc
	ld a, [wSoundOutput]
	or [hl]
	ld [wSoundOutput], a
.sound_channel_on
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	xor a
	ld [hl], a
.nextchannel
	ld hl, CHANNEL_STRUCT_LENGTH
	add hl, bc
	ld c, l
	ld b, h
	ld a, [wCurChannel]
	inc a
	ld [wCurChannel], a
	cp NUM_CHANNELS
	jp nz, .loop
	call FadeMusic ; no PlayDanger (low health alarm) in Pinball
	ld a, [wVolume]
	ldh [rNR50], a
	ld a, [wSoundOutput]
	ldh [rNR51], a
	ret

; Write the current channel state to the hardware registers.
; Channels 5-8 share the routines of channels 1-4.
UpdateChannels:
	ld hl, .ChannelFunctions
	ld a, [wCurChannel]
	and NUM_CHANNELS - 1
	add a, a
	ld e, a
	ld d, $00
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl
.ChannelFunctions
	dw .Channel1
	dw .Channel2
	dw .Channel3
	dw .Channel4
	dw .Channel1
	dw .Channel2
	dw .Channel3
	dw .Channel4
.Channel1
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	bit NOTE_PITCH_SWEEP, [hl]
	jr z, .noPitchSweep
	ld a, [wPitchSweep]
	ldh [rNR10], a
.noPitchSweep
	bit NOTE_REST, [hl]
	jr nz, .ch1_rest
	bit NOTE_NOISE_SAMPLING, [hl]
	jr nz, .ch1_noise_sampling
	bit NOTE_VIBRATO_OVERRIDE, [hl]
	jr nz, .ch1_vibrato_override
	bit NOTE_FREQ_OVERRIDE, [hl]
	jr z, .check_envelope_override
	ld a, [wCurTrackFrequency]
	ldh [rNR13], a
	ld a, [wCurTrackFrequency + 1]
	ldh [rNR14], a
.check_envelope_override
	bit NOTE_ENVELOPE_OVERRIDE, [hl]
	jr z, .check_duty_override
	ld a, [wCurTrackVolumeEnvelope]
	ldh [rNR12], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR14], a
.check_duty_override
	bit NOTE_DUTY_OVERRIDE, [hl]
	ret z
	ld a, [wCurTrackDuty]
	ld d, a
	ldh a, [rNR11]
	and $3f
	or d
	ldh [rNR11], a
	ret
.ch1_vibrato_override
	ld a, [wCurTrackFrequency]
	ldh [rNR13], a
	ret
.ch1_rest
	ld a, $08
	ldh [rNR12], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR14], a
	ret
.ch1_noise_sampling
	ld hl, wCurTrackDuty
	ld a, $3f
	or [hl]
	ldh [rNR11], a
	ld a, [wCurTrackVolumeEnvelope]
	ldh [rNR12], a
	ld a, [wCurTrackFrequency]
	ldh [rNR13], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR14], a
	ret
.Channel2
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	bit NOTE_REST, [hl]
	jr nz, .ch2_rest
	bit NOTE_NOISE_SAMPLING, [hl]
	jr nz, .ch2_noise_sampling
	bit NOTE_VIBRATO_OVERRIDE, [hl]
	jr nz, .ch2_vibrato_override
	bit NOTE_FREQ_OVERRIDE, [hl]
	jr z, .ch2_check_envelope_override
	ld a, [wCurTrackFrequency]
	ldh [rNR23], a
	ld a, [wCurTrackFrequency + 1]
	ldh [rNR24], a
.ch2_check_envelope_override
	bit NOTE_ENVELOPE_OVERRIDE, [hl]
	jr z, .ch2_check_duty_override
	ld a, [wCurTrackVolumeEnvelope]
	ldh [rNR22], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR24], a
.ch2_check_duty_override
	bit NOTE_DUTY_OVERRIDE, [hl]
	ret z
	ld a, [wCurTrackDuty]
	ld d, a
	ldh a, [rNR21]
	and $3f
	or d
	ldh [rNR21], a
	ret
.ch2_vibrato_override
	ld a, [wCurTrackFrequency]
	ldh [rNR23], a
	ret
.ch2_rest
	ld a, $08
	ldh [rNR22], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR24], a
	ret
.ch2_noise_sampling
	ld hl, wCurTrackDuty
	ld a, $3f
	or [hl]
	ldh [rNR21], a
	ld a, [wCurTrackVolumeEnvelope]
	ldh [rNR22], a
	ld a, [wCurTrackFrequency]
	ldh [rNR23], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR24], a
	ret
.Channel3
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	bit NOTE_REST, [hl]
	jr nz, .ch3_rest
	bit NOTE_NOISE_SAMPLING, [hl]
	jr nz, .ch3_noise_sampling
	bit NOTE_VIBRATO_OVERRIDE, [hl]
	jr nz, .ch3_vibrato_override
	bit NOTE_FREQ_OVERRIDE, [hl]
	jr z, .ch3_check_envelope_override
	ld a, [wCurTrackFrequency]
	ldh [rNR33], a
	ld a, [wCurTrackFrequency + 1]
	ldh [rNR34], a
.ch3_check_envelope_override
	bit NOTE_ENVELOPE_OVERRIDE, [hl]
	ret z
	xor a
	ldh [rNR30], a
	call .load_wave_pattern
	ld a, $80
	ldh [rNR30], a ; turn the wave channel off while its RAM is rewritten
	ld a, [wCurTrackFrequency]
	ldh [rNR33], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR34], a
	ret
.ch3_vibrato_override
	ld a, [wCurTrackFrequency]
	ldh [rNR33], a
	ret
.ch3_rest
	xor a
	ldh [rNR30], a
	ret
.ch3_noise_sampling
	ld a, $3f
	ldh [rNR31], a
	xor a
	ldh [rNR30], a
	call .load_wave_pattern
	ld a, $80
	ldh [rNR30], a
	ld a, [wCurTrackFrequency]
	ldh [rNR33], a
	ld a, [wCurTrackFrequency + 1]
	or $80
	ldh [rNR34], a
	ret
.load_wave_pattern
	push hl ; low nybble of the "envelope" selects one of the WaveSamples
	ld a, [wCurTrackVolumeEnvelope]
	and $0f
	ld l, a
	ld h, $00
	add hl, hl
	add hl, hl
	add hl, hl
	add hl, hl
	ld de, WaveSamples
	add hl, de
	ld de, rWave_0
	push bc
	ld b, $10
.wave_loop
	ld a, [hli]
	ld [de], a
	inc de
	dec b
	jr nz, .wave_loop
	pop bc
	pop hl ; high nybble = output level (bits 5-6 of NR32)
	ld a, [wCurTrackVolumeEnvelope]
	and $f0
	sla a
	ldh [rNR32], a
	ret
.Channel4
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	bit NOTE_REST, [hl]
	jr nz, .ch4_rest
	bit NOTE_NOISE_SAMPLING, [hl]
	jr nz, .ch4_noise_sampling
	bit NOTE_FREQ_OVERRIDE, [hl]
	jr z, .ch4_check_envelope_override
	ld a, [wCurTrackFrequency]
	ldh [rNR43], a
.ch4_check_envelope_override
	bit NOTE_ENVELOPE_OVERRIDE, [hl]
	ret z
	ld a, [wCurTrackVolumeEnvelope]
	ldh [rNR42], a
	ld a, $80
	ldh [rNR44], a
	ret
.ch4_rest
	ld a, $08
	ldh [rNR42], a
	ld a, $80
	ldh [rNR44], a
	ret
.ch4_noise_sampling
	ld a, $3f
	ldh [rNR41], a
	ld a, [wCurTrackVolumeEnvelope]
	ldh [rNR42], a
	ld a, [wCurTrackFrequency]
	ldh [rNR43], a
	ld a, $80
	ldh [rNR44], a
	ret

; wMusicFade: bit 7 = fade in, bits 0-6 = frames per volume step.
; When a fade-out reaches volume 0, song wMusicFadeID is started and faded in.
; (Unused by the game as far as known.)
FadeMusic:
	ld a, [wMusicFade]
	and a
	ret z
	ld a, [wMusicFadeCount]
	and a
	jr z, .update
	dec a
	ld [wMusicFadeCount], a
	ret
.update
	ld a, [wMusicFade]
	ld d, a
	and $7f
	ld [wMusicFadeCount], a
	ld a, [wVolume]
	and $07
	bit MUSIC_FADE_IN_F, d
	jr nz, .fadein
	and a
	jr z, .novolume
	dec a
	jr .updatevolume
.novolume
	ld a, [wMusicFadeID] ; faded out completely: start the queued song and fade it back in
	ld e, a
	ld a, [wMusicFadeID + 1]
	ld d, a
	push bc
	call _PlayMusic
	pop bc
	ld hl, wMusicFade
	set MUSIC_FADE_IN_F, [hl]
	ret
.fadein
	cp $07
	jr nc, .maxvolume
	inc a
	jr .updatevolume
.maxvolume
	xor a
	ld [wMusicFade], a
	ret
.updatevolume
	ld d, a
	swap a
	or d
	ld [wVolume], a
	ret

; Set up the pitch slide for the note that was just read.
LoadNote:
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	bit SOUND_PITCH_SLIDE, [hl]
	ret z
	ld hl, CHANNEL_NOTE_DURATION
	add hl, bc
	ld a, [hl]
	ld hl, wCurNoteDuration
	sub [hl]
	jr nc, .ok
	ld a, $01
.ok
	ld [hl], a
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_PITCH_SLIDE_TARGET
	add hl, bc
	ld a, e
	sub [hl]
	ld e, a
	ld a, d
	sbc a, $00
	ld d, a
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1
	add hl, bc
	sub [hl]
	jr nc, .greater_than
	ld hl, CHANNEL_FLAGS3
	add hl, bc
	set SOUND_PITCH_SLIDE_DIR, [hl]
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_PITCH_SLIDE_TARGET
	add hl, bc
	ld a, [hl]
	sub e
	ld e, a
	ld a, d
	sbc a, $00
	ld d, a
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1
	add hl, bc
	ld a, [hl]
	sub d
	ld d, a
	jr .resume
.greater_than
	ld hl, CHANNEL_FLAGS3
	add hl, bc
	res SOUND_PITCH_SLIDE_DIR, [hl]
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_PITCH_SLIDE_TARGET
	add hl, bc
	ld a, e
	sub [hl]
	ld e, a
	ld a, d
	sbc a, $00
	ld d, a
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1
	add hl, bc
	sub [hl]
	ld d, a
.resume
	push bc
	ld hl, wCurNoteDuration
	ld b, $00
.loop
	inc b
	ld a, e
	sub [hl]
	ld e, a
	jr nc, .loop
	ld a, d
	and a
	jr z, .quit
	dec d
	jr .loop
.quit
	ld a, e
	add a, [hl]
	ld d, b
	pop bc
	ld hl, CHANNEL_PITCH_SLIDE_AMOUNT
	add hl, bc
	ld [hl], d
	ld hl, CHANNEL_PITCH_SLIDE_AMOUNT_FRACTION
	add hl, bc
	ld [hl], a
	ld hl, CHANNEL_PITCH_SLIDE_ACCUMULATOR
	add hl, bc
	xor a
	ld [hl], a ; NOTE: no ret here; LoadNote falls through into HandleTrackEffects

; Per-frame effects: duty cycle loop, pitch offset, pitch slide, vibrato
; and note cutoff. Gold splits this into ApplyPitchSlide and HandleTrackVibrato.
HandleTrackEffects:
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	bit SOUND_DUTY_LOOP, [hl]
	jr z, .check_pitch_offset
	ld hl, CHANNEL_DUTY_CYCLE_PATTERN
	add hl, bc
	ld a, [hl]
	rlca
	rlca
	ld [hl], a
	and $c0
	ld [wCurTrackDuty], a
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_DUTY_OVERRIDE, [hl]
.check_pitch_offset
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	bit SOUND_PITCH_OFFSET, [hl]
	jr z, .check_pitch_slide
	ld hl, CHANNEL_PITCH_OFFSET
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, wCurTrackFrequency
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld e, l
	ld d, h
	ld hl, wCurTrackFrequency
	ld [hl], e
	inc hl
	ld [hl], d
.check_pitch_slide
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	bit SOUND_PITCH_SLIDE, [hl]
	jp z, .vibrato
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_FLAGS3
	add hl, bc
	bit SOUND_PITCH_SLIDE_DIR, [hl]
	jr z, .decreasing
	ld hl, CHANNEL_PITCH_SLIDE_AMOUNT
	add hl, bc
	ld l, [hl]
	ld h, $00
	add hl, de
	ld d, h
	ld e, l
	ld hl, CHANNEL_PITCH_SLIDE_AMOUNT_FRACTION
	add hl, bc
	ld a, [hl]
	ld hl, CHANNEL_PITCH_SLIDE_ACCUMULATOR
	add hl, bc
	add a, [hl]
	ld [hl], a
	ld a, $00
	adc a, e
	ld e, a
	ld a, $00
	adc a, d
	ld d, a
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1
	add hl, bc
	ld a, [hl]
	cp d
	jp c, .finished_pitch_slide
	jr nz, .continue_pitch_slide
	ld hl, CHANNEL_PITCH_SLIDE_TARGET
	add hl, bc
	ld a, [hl]
	cp e
	jp c, .finished_pitch_slide
	jr .continue_pitch_slide
.decreasing
	ld a, e
	ld hl, CHANNEL_PITCH_SLIDE_AMOUNT
	add hl, bc
	ld e, [hl]
	sub e
	ld e, a
	ld a, d
	sbc a, $00
	ld d, a
	ld hl, CHANNEL_PITCH_SLIDE_AMOUNT_FRACTION ; like Gold, the fraction is doubled in place (rather than accumulated)
	add hl, bc
	ld a, [hl]
	add a, a
	ld [hl], a
	ld a, e
	sbc a, $00
	ld e, a
	ld a, d
	sbc a, $00
	ld d, a
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1
	add hl, bc
	ld a, d
	cp [hl]
	jr c, .finished_pitch_slide
	jr nz, .continue_pitch_slide
	ld hl, CHANNEL_PITCH_SLIDE_TARGET
	add hl, bc
	ld a, e
	cp [hl]
	jr nc, .continue_pitch_slide
.finished_pitch_slide
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	res SOUND_PITCH_SLIDE, [hl]
	ld hl, CHANNEL_FLAGS3
	add hl, bc
	res SOUND_PITCH_SLIDE_DIR, [hl]
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1 ; BUG: PITCH_SLIDE_TARGET + 1 is read instead of PITCH_SLIDE_TARGET,
	add hl, bc
	ld e, [hl] ; so the "final" frequency is (target_hi | slide_amount << 8)
	inc hl
	ld d, [hl]
.continue_pitch_slide
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_FREQ_OVERRIDE, [hl]
.vibrato
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	bit SOUND_VIBRATO, [hl]
	jr z, .note_cutoff
	ld hl, CHANNEL_VIBRATO_DELAY_COUNT
	add hl, bc
	ld a, [hl]
	and a
	jr nz, .subexit
	ld hl, CHANNEL_VIBRATO_EXTENT
	add hl, bc
	ld a, [hl]
	and a
	jr z, .note_cutoff
	ld d, a
	ld hl, CHANNEL_VIBRATO_RATE
	add hl, bc
	ld a, [hl]
	and $0f
	jr z, .toggle
.subexit
	dec [hl]
	jr .note_cutoff
.toggle
	ld a, [hl]
	swap [hl]
	or [hl]
	ld [hl], a
	ld a, [wCurTrackFrequency]
	ld e, a
	ld hl, CHANNEL_FLAGS3
	add hl, bc
	bit SOUND_VIBRATO_DIR, [hl]
	jr z, .down
	res SOUND_VIBRATO_DIR, [hl]
	ld a, d
	and $0f
	ld d, a
	ld a, e
	sub d
	jr nc, .no_carry
	ld a, $00
	jr .no_carry
.down
	set SOUND_VIBRATO_DIR, [hl]
	ld a, d
	and $f0
	swap a
	add a, e
	jr nc, .no_carry
	ld a, $ff
.no_carry
	ld [wCurTrackFrequency], a
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_VIBRATO_OVERRIDE, [hl]
.note_cutoff
	ld hl, CHANNEL_FLAGS2 ; Pinball-only: cut the note after NOTE_CUTOFF frames (command $e2)
	add hl, bc
	bit SOUND_NOTE_CUTOFF, [hl]
	ret z
	ld hl, CHANNEL_NOTE_CUTOFF_COUNT
	add hl, bc
	ld a, [hl]
	and a
	jr z, .cut_note
	dec [hl]
	ret
.cut_note
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_REST, [hl]
	ret

; Drum (noise sample) playback for music channel 4.
HandleNoise:
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_NOISE, [hl]
	ret z
	ld a, [wNoiseSampleDelay] ; unlike Gold, no check is made whether channel 8 is already sampling noise
	and a
	jr z, ReadNoiseSample
	dec a
	ld [wNoiseSampleDelay], a
	ret

ReadNoiseSample:
	ld hl, wNoiseSampleAddress
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld a, [de]
	inc de
	cp sound_ret_cmd
	ret z
	and $0f
	inc a
	ld [wNoiseSampleDelay], a
	ld a, [de]
	inc de
	ld [wCurTrackVolumeEnvelope], a
	ld a, [de]
	inc de
	ld [wCurTrackFrequency], a
	xor a
	ld [wCurTrackFrequency + 1], a
	ld hl, wNoiseSampleAddress
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_NOISE_SAMPLING, [hl]
	ret

; Read bytes from the channel until a note, rest or end is found.
ParseMusic:
	call GetMusicByte
	cp sound_ret_cmd
	jr z, .sound_ret
	cp FIRST_MUSIC_CMD
	jr c, .readnote
.readcommand
	call ParseMusicCommand
	jr ParseMusic
.readnote
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_SFX, [hl]
	jp nz, ParseSFXOrCry
	bit SOUND_CRY, [hl]
	jp nz, ParseSFXOrCry
	bit SOUND_NOISE, [hl]
	jp nz, GetNoiseSample
	ld a, [wCurMusicByte]
	and $0f
	call SetNoteDuration
	ld a, [wCurMusicByte]
	swap a
	and $0f
	jr z, .rest
	ld hl, CHANNEL_PITCH
	add hl, bc
	ld [hl], a
	ld e, a
	ld hl, CHANNEL_OCTAVE
	add hl, bc
	ld d, [hl]
	call GetFrequency
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_NOISE_SAMPLING, [hl]
	jp LoadNote ; note on (NOTE_NOISE_SAMPLING acts as the "retrigger" flag for every channel)
.rest
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_REST, [hl]
	ret
.sound_ret
	ld hl, CHANNEL_FLAGS1 ; sound_ret: either return from sound_call or end the channel
	add hl, bc
	bit SOUND_SUBROUTINE, [hl]
	jr nz, .readcommand
	ld a, [wCurChannel]
	cp CHAN5
	jr nc, .chan_5to8
	ld hl, CHANNEL_STRUCT_LENGTH * 4 + CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_CHANNEL_ON, [hl]
	jr nz, .ok
.chan_5to8
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_CRY, [hl]
	call nz, RestoreVolume
	ld a, [wCurChannel]
	cp CHAN5
	jr nz, .ok
	xor a
	ldh [rNR10], a
	ld [wPitchSweep], a
.ok
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	res SOUND_CHANNEL_ON, [hl]
	ld hl, CHANNEL_MUSIC_ID
	add hl, bc
	xor a
	ld [hli], a
	ld [hli], a
	ret

RestoreVolume:
	ld a, [wCurChannel] ; cry finished (channel 5): undo the cry pitch offsets and restore the music volume
	cp CHAN5
	ret nz
	xor a
	ld hl, wChannel6PitchOffset
	ld [hli], a
	ld [hl], a
	ld hl, wChannel8PitchOffset
	ld [hli], a
	ld [hl], a
	ld a, [wLastVolume]
	ld [wVolume], a
	xor a
	ld [wLastVolume], a
	ld [wSFXPriority], a
	ret

ParseSFXOrCry:
	ld hl, CHANNEL_NOTE_FLAGS ; SFX/cry notes: length, volume envelope, frequency (1 byte on the noise channel, 2 otherwise)
	add hl, bc
	set NOTE_NOISE_SAMPLING, [hl]
	ld a, [wCurMusicByte]
	call SetNoteDuration
	call GetMusicByte
	ld hl, CHANNEL_VOLUME_ENVELOPE
	add hl, bc
	ld [hl], a
	call GetMusicByte
	ld hl, CHANNEL_FREQUENCY
	add hl, bc
	ld [hl], a
	ld a, [wCurChannel]
	and NUM_MUSIC_CHANS - 1
	cp CHAN4
	ret z
	call GetMusicByte
	ld hl, CHANNEL_FREQUENCY + 1
	add hl, bc
	ld [hl], a
	ret

GetNoiseSample:
	ld a, [wCurChannel] ; only music channel 4 uses drum notes; sfx noise uses noise_note
	cp CHAN4
	ret nz
	ld a, [wCurMusicByte]
	and $0f
	call SetNoteDuration
	ld a, [wMusicNoiseSampleSet] ; no separate SFX drumkit like in Gold
	ld e, a
	ld d, $00
	ld hl, Drumkits
	add hl, de
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	ld a, [wCurMusicByte]
	swap a
	and $0f
	ret z
	ld e, a
	ld d, $00
	add hl, de
	add hl, de
	ld a, [hli]
	ld [wNoiseSampleAddress], a
	ld a, [hl]
	ld [wNoiseSampleAddress + 1], a
	xor a
	ld [wNoiseSampleDelay], a
	ret

; Jump to the handler of command wCurMusicByte ($d0-$ff).
ParseMusicCommand:
	ld a, [wCurMusicByte]
	sub FIRST_MUSIC_CMD
	ld e, a
	ld d, $00
	ld hl, MusicCommands
	add hl, de
	add hl, de
	ld a, [hli]
	ld h, [hl]
	ld l, a
	jp hl

MusicCommands:
	dw Music_Octave
	dw Music_Octave
	dw Music_Octave
	dw Music_Octave
	dw Music_Octave
	dw Music_Octave
	dw Music_Octave
	dw Music_Octave
	dw Music_NoteType
	dw Music_Transpose
	dw Music_Tempo
	dw Music_DutyCycle
	dw Music_VolumeEnvelope
	dw Music_PitchSweep
	dw Music_DutyCyclePattern
	dw Music_ToggleSFX
	dw Music_PitchSlide
	dw Music_Vibrato
	dw Music_NoteCutoff
	dw Music_ToggleNoise
	dw Music_ForceStereoPanning
	dw Music_Volume
	dw Music_PitchOffset
	dw MusicNoOp
	dw MusicNoOp
	dw Music_TempoRelative
	dw MusicNoOp
	dw MusicNoOp
	dw Music_SFXPriorityOn
	dw Music_SFXPriorityOff
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw MusicNoOp
	dw Music_SetCondition
	dw Music_JumpIf
	dw Music_Jump
	dw Music_Loop
	dw Music_Call
	dw Music_Ret

MusicNoOp:
	ret ; unused commands $e7, $e8, $ea, $eb, $ee-$f9 do nothing

; sound_ret: return to the address saved by sound_call
Music_Ret:
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	res SOUND_SUBROUTINE, [hl]
	ld hl, CHANNEL_LAST_MUSIC_ADDRESS
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ret

; sound_call address
Music_Call:
	call GetMusicByte
	ld e, a
	call GetMusicByte
	ld d, a
	push de
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_LAST_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	pop de
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	set SOUND_SUBROUTINE, [hl]
	ret

; sound_jump address (unused in the game data)
Music_Jump:
	call GetMusicByte
	ld e, a
	call GetMusicByte
	ld d, a
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ret

; sound_loop count, address (count 0 = loop forever)
Music_Loop:
	call GetMusicByte
	ld hl, CHANNEL_FLAGS1 ; loop counter active?
	add hl, bc
	bit SOUND_LOOPING, [hl]
	jr nz, .loopcount_set
	and a ; count 0 = infinite loop
	jr z, .infinite
	dec a
	set SOUND_LOOPING, [hl]
	ld hl, CHANNEL_LOOP_COUNT
	add hl, bc
	ld [hl], a
.loopcount_set
	ld hl, CHANNEL_LOOP_COUNT
	add hl, bc
	ld a, [hl]
	and a
	jr z, .endloop
	dec [hl]
.infinite
	call GetMusicByte
	ld e, a
	call GetMusicByte
	ld d, a
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ret
.endloop
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	res SOUND_LOOPING, [hl]
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc de
	inc de
	ld [hl], d
	dec hl
	ld [hl], e
	ret

; set_condition n (unused in the game data)
Music_SetCondition:
	call GetMusicByte
	ld hl, CHANNEL_CONDITION
	add hl, bc
	ld [hl], a
	ret

; sound_jump_if n, address: jump if the channel condition equals n (unused)
Music_JumpIf:
	call GetMusicByte
	ld hl, CHANNEL_CONDITION
	add hl, bc
	cp [hl]
	jr z, .jump
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	inc de
	inc de
	ld [hl], d
	dec hl
	ld [hl], e
	ret
.jump
	call GetMusicByte
	ld e, a
	call GetMusicByte
	ld d, a
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	ret

; note_cutoff n: cut every note after n frames (0 = off is not possible;
; the flag stays set for the rest of the channel). Unused in the game data.
Music_NoteCutoff:
	call GetMusicByte ; Gold has this command too, but the counter is never processed there
	ld hl, CHANNEL_NOTE_CUTOFF
	add hl, bc
	ld [hl], a
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	set SOUND_NOTE_CUTOFF, [hl]
	ret

; vibrato delay, extent, rate
Music_Vibrato:
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	set SOUND_VIBRATO, [hl]
	ld hl, CHANNEL_FLAGS3
	add hl, bc
	res SOUND_VIBRATO_DIR, [hl]
	call GetMusicByte
	ld hl, CHANNEL_VIBRATO_DELAY
	add hl, bc
	ld [hl], a
	ld hl, CHANNEL_VIBRATO_DELAY_COUNT
	add hl, bc
	ld [hl], a
	call GetMusicByte
	ld hl, CHANNEL_VIBRATO_EXTENT
	add hl, bc
	ld d, a
	and $f0
	swap a
	srl a ; extent: hi nybble is split in half (down / up), see the documentation
	ld e, a
	adc a, $00
	swap a
	or e
	ld [hl], a
	ld hl, CHANNEL_VIBRATO_RATE
	add hl, bc
	ld a, d
	and $0f
	ld d, a
	swap a
	or d
	ld [hl], a
	ret

; pitch_slide duration, octave, pitch (unused in the game data)
Music_PitchSlide:
	call GetMusicByte ; duration in frames-ish ticks (stored in wCurNoteDuration for LoadNote)
	ld [wCurNoteDuration], a
	call GetMusicByte
	ld d, a
	and $0f
	ld e, a
	ld a, d
	swap a
	and $0f
	ld d, a
	call GetFrequency
	ld hl, CHANNEL_PITCH_SLIDE_TARGET
	add hl, bc
	ld [hl], e
	ld hl, CHANNEL_PITCH_SLIDE_TARGET + 1
	add hl, bc
	ld [hl], d
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	set SOUND_PITCH_SLIDE, [hl]
	ret

; pitch_offset n (added to the frequency every frame)
Music_PitchOffset:
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	set SOUND_PITCH_OFFSET, [hl]
	ld hl, CHANNEL_PITCH_OFFSET + 1
	add hl, bc
	call GetMusicByte
	ld [hld], a ; big-endian parameter
	call GetMusicByte
	ld [hl], a
	ret

; duty_cycle_pattern a, b, c, d (rotated every frame)
Music_DutyCyclePattern:
	ld hl, CHANNEL_FLAGS2
	add hl, bc
	set SOUND_DUTY_LOOP, [hl]
	call GetMusicByte
	rrca
	rrca
	ld hl, CHANNEL_DUTY_CYCLE_PATTERN
	add hl, bc
	ld [hl], a
	and $c0
	ld hl, CHANNEL_DUTY_CYCLE
	add hl, bc
	ld [hl], a
	ret

; toggle_sfx: switch between music notes and sfx-style notes
Music_ToggleSFX:
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_SFX, [hl]
	jr z, .on
	res SOUND_SFX, [hl]
	ret
.on
	set SOUND_SFX, [hl]
	ret

; toggle_noise [drumkit]: the drumkit parameter is only read when turning drums on
Music_ToggleNoise:
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	bit SOUND_NOISE, [hl]
	jr z, .on
	res SOUND_NOISE, [hl]
	ret
.on
	set SOUND_NOISE, [hl]
	call GetMusicByte
	ld [wMusicNoiseSampleSet], a
	ret

; note_type length, volume, fade (no volume parameter on channel 4/8)
Music_NoteType:
	call GetMusicByte
	ld hl, CHANNEL_NOTE_LENGTH ; note length (all channels)
	add hl, bc
	ld [hl], a
	ld a, [wCurChannel] ; noise channel: no volume envelope parameter
	and NUM_MUSIC_CHANS - 1
	cp CHAN4
	ret z
	call Music_VolumeEnvelope
	ret

; pitch_sweep (raw NR10 value)
Music_PitchSweep:
	call GetMusicByte
	ld [wPitchSweep], a
	ld hl, CHANNEL_NOTE_FLAGS
	add hl, bc
	set NOTE_PITCH_SWEEP, [hl]
	ret

; duty_cycle 0-3
Music_DutyCycle:
	call GetMusicByte
	rrca
	rrca
	and $c0
	ld hl, CHANNEL_DUTY_CYCLE
	add hl, bc
	ld [hl], a
	ret

; volume_envelope (raw NRx2 value; wave channel: see LoadWavePattern)
Music_VolumeEnvelope:
	call GetMusicByte
	ld hl, CHANNEL_VOLUME_ENVELOPE
	add hl, bc
	ld [hl], a
	ret

; tempo (big-endian word)
Music_Tempo:
	call GetMusicByte
	ld d, a
	call GetMusicByte
	ld e, a
	call SetGlobalTempo
	ret

; octave 1-8 (commands $d0-$d7)
Music_Octave:
	ld hl, CHANNEL_OCTAVE
	add hl, bc
	ld a, [wCurMusicByte]
	and $07
	ld [hl], a
	ret

; transpose octaves, pitches
Music_Transpose:
	call GetMusicByte
	ld hl, CHANNEL_TRANSPOSITION
	add hl, bc
	ld [hl], a
	ret

; force_stereo_panning: AND the default NR51 bits of the channel with the parameter
Music_ForceStereoPanning:
	ld a, [wCurChannel]
	call SetLRTracks
	call GetMusicByte
	ld hl, CHANNEL_TRACKS
	add hl, bc
	and [hl]
	ld [hl], a
	ret

; volume (master volume, rNR50)
Music_Volume:
	call GetMusicByte
	ld a, [wMusicFade] ; parameter is ignored while a fade is active
	and a
	ret nz
	ld a, [wCurMusicByte]
	ld [wVolume], a
	ret

; tempo_relative: signed tempo change (unused)
Music_TempoRelative:
	call GetMusicByte
	ld e, a
	cp $80
	jr nc, .negative
	ld d, $00
	jr .ok
.negative
	ld d, $ff
.ok
	ld hl, CHANNEL_TEMPO
	add hl, bc
	ld a, [hli]
	ld h, [hl]
	ld l, a
	add hl, de
	ld e, l
	ld d, h
	call SetGlobalTempo
	ret

; sfx_priority_on: mute music channels while SFX play
Music_SFXPriorityOn:
	ld a, $01
	ld [wSFXPriority], a
	ret

; sfx_priority_off
Music_SFXPriorityOff:
	xor a
	ld [wSFXPriority], a
	ret

; Read the next byte of the channel data into a and wCurMusicByte.
GetMusicByte:
	push hl
	push de
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld a, [de]
	ld [wCurMusicByte], a
	inc de
	ld hl, CHANNEL_MUSIC_ADDRESS
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	pop de
	pop hl
	ld a, [wCurMusicByte]
	ret

; in: d = octave register value, e = pitch (1-12)
; out: de = frequency, adjusted by the channel transposition
GetFrequency:
	ld hl, CHANNEL_TRANSPOSITION
	add hl, bc
	ld a, [hl]
	swap a
	and $0f
	add a, d
	push af
	ld hl, CHANNEL_TRANSPOSITION
	add hl, bc
	ld a, [hl]
	and $0f
	ld l, a
	ld d, $00
	ld h, d
	add hl, de
	add hl, hl
	ld de, FrequencyTable
	add hl, de
	ld e, [hl]
	inc hl
	ld d, [hl]
	pop af
.loop
	cp $07
	jr nc, .ok
	sra d
	rr e
	inc a
	jr .loop ; divide by two until octave 7 is reached
.ok
	ld a, d
	and $07
	ld d, a
	ret

; in: a = length - 1
; NOTE_DURATION = (length * NOTE_LENGTH * TEMPO + fraction) >> 8
SetNoteDuration:
	inc a ; a = length - 1 (or the raw SFX length byte)
	ld e, a
	ld d, $00
	ld hl, CHANNEL_NOTE_LENGTH
	add hl, bc
	ld a, [hl]
	ld l, $00
	call .Multiply
	ld a, l
	ld hl, CHANNEL_TEMPO
	add hl, bc
	ld e, [hl]
	inc hl
	ld d, [hl]
	ld hl, CHANNEL_NOTE_DURATION_FRACTION
	add hl, bc
	ld l, [hl]
	call .Multiply
	ld e, l
	ld d, h
	ld hl, CHANNEL_NOTE_DURATION_FRACTION
	add hl, bc
	ld [hl], e
	ld hl, CHANNEL_NOTE_DURATION
	add hl, bc
	ld [hl], d
	ret
.Multiply
	ld h, $00
.loop
	srl a
	jr nc, .skip
	add hl, de
.skip
	sla e
	rl d
	and a
	jr nz, .loop
	ret

; in: de = tempo
SetGlobalTempo:
	push bc ; apply the tempo to all 4 music or all 4 sfx channels
	ld a, [wCurChannel]
	cp CHAN5
	jr nc, .sfxchannels
	ld bc, wAudio
	call Tempo
	ld bc, wChannel2
	call Tempo
	ld bc, wChannel3
	call Tempo
	ld bc, wChannel4
	call Tempo
	jr .end
.sfxchannels
	ld bc, wChannel5
	call Tempo
	ld bc, wChannel6
	call Tempo
	ld bc, wChannel7
	call Tempo
	ld bc, wChannel8
	call Tempo
.end
	pop bc
	ret

Tempo:
	ld hl, CHANNEL_TEMPO
	add hl, bc
	ld [hl], e
	inc hl
	ld [hl], d
	xor a
	ld hl, CHANNEL_NOTE_DURATION_FRACTION
	add hl, bc
	ld [hl], a
	ret

; Set the default panning of the loaded channel and turn it on.
StartChannel:
	call ClearChannel1PitchSweep
	ld a, [wLoadingChannel]
	jr .set
.unreferenced
	ld a, [wCurChannel] ; unreferenced (skipped by the jr above)
.set
	call SetLRTracks
	ld hl, CHANNEL_FLAGS1
	add hl, bc
	set SOUND_CHANNEL_ON, [hl]
	ret

; in: a = channel
SetLRTracks:
	push de
	and NUM_MUSIC_CHANS - 1
	ld e, a
	ld d, $00
	ld hl, DefaultTracks
	add hl, de
	ld a, [hl]
	ld hl, CHANNEL_TRACKS
	add hl, bc
	ld [hl], a
	pop de
	ret

ClearChannel1PitchSweep:
	ld a, [wLoadingChannel] ; loading channel 1 resets the hardware sweep
	and NUM_MUSIC_CHANS - 1
	cp CHAN1
	ret nz
	xor a
	ldh [rNR10], a
	ld [wPitchSweep], a
	ret

; Enable/disable _UpdateSound.
MusicOn:
	ld a, $01
	ld [wMusicPlaying], a
	ret

MusicOff:
	xor a
	ld [wMusicPlaying], a
	ret
