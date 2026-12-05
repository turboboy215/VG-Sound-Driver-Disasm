; Data macros for the Pokemon Pinball sound engine.
; Names follow pokegold/pokecrystal where the command is the same.
; (Only data macros are used; the engine code itself is written out in full.)

MACRO dn ; nybbles
	REPT _NARG / 2
		db ((\1) << 4) | (\2)
		SHIFT 2
	ENDR
ENDM

MACRO bigdw ; big-endian word
	db HIGH(\1), LOW(\1)
ENDM

; ---------------------------------------------------------------- headers

; channel_count n, followed by n "channel" lines
MACRO channel_count
	assert 0 < (\1) && (\1) <= NUM_MUSIC_CHANS, \
		"channel_count must be 1-{d:NUM_MUSIC_CHANS}"
	DEF _num_channels = \1 - 1
ENDM

; channel id (1-8), address
; Unlike pokegold there is no bank byte: channel data is always in the same
; bank as the engine copy that plays it.
MACRO channel
	assert 0 < (\1) && (\1) <= NUM_CHANNELS, \
		"channel id must be 1-{d:NUM_CHANNELS}"
	dn (_num_channels << 2), \1 - 1 ; channel id
	dw \2 ; address
	DEF _num_channels = 0
ENDM

; ---------------------------------------------------------------- notes ($00-$cf)

; music note: pitch (C_-B_), length (1-16)
MACRO note
	dn (\1), (\2) - 1
ENDM

; music channel 4 with drums on: drum instrument (1-15), length (1-16)
MACRO drum_note
	note \1, \2
ENDM

MACRO rest
	note 0, \1
ENDM

; sfx/cry note on channels 1-3/5-7 (also music channels in toggle_sfx mode):
; length, volume, fade, frequency
MACRO square_note
	db \1 ; length
	IF \3 < 0
		dn \2, %1000 | (\3 * -1) ; volume envelope
	ELSE
		dn \2, \3 ; volume envelope
	ENDC
	dw \4 ; frequency
ENDM

; sfx/cry note on channel 4/8 (and drum instrument data):
; length, volume, fade, frequency (NR43 value)
MACRO noise_note
	db \1 ; length
	IF \3 < 0
		dn \2, %1000 | (\3 * -1) ; volume envelope
	ELSE
		dn \2, \3 ; volume envelope
	ENDC
	db \4 ; frequency
ENDM

; ---------------------------------------------------------------- commands ($d0-$ff)

	const_def $d0
DEF FIRST_MUSIC_CMD EQU const_value

	const octave_cmd ; $d0
MACRO octave
	assert 1 <= (\1) && (\1) <= 8, "octave must be 1-8"
	db octave_cmd + 8 - (\1)
ENDM
	const_skip 7 ; $d1-$d7

	const note_type_cmd ; $d8
MACRO note_type
	db note_type_cmd
	db \1 ; note length
	IF _NARG >= 2
		IF \3 < 0
			dn \2, %1000 | (\3 * -1) ; volume envelope
		ELSE
			dn \2, \3 ; volume envelope
		ENDC
	ENDC
ENDM

; note_type on channel 4/8 (no volume envelope parameter)
MACRO drum_speed
	note_type \1
ENDM

	const transpose_cmd ; $d9
MACRO transpose
	db transpose_cmd
	dn \1, \2 ; octaves, pitches
ENDM

	const tempo_cmd ; $da
MACRO tempo
	db tempo_cmd
	bigdw \1
ENDM

	const duty_cycle_cmd ; $db
MACRO duty_cycle
	db duty_cycle_cmd
	db \1
ENDM

	const volume_envelope_cmd ; $dc
MACRO volume_envelope
	db volume_envelope_cmd
	IF \2 < 0
		dn \1, %1000 | (\2 * -1)
	ELSE
		dn \1, \2
	ENDC
ENDM

	const pitch_sweep_cmd ; $dd
MACRO pitch_sweep
	db pitch_sweep_cmd
	IF \2 < 0
		dn \1, %1000 | (\2 * -1)
	ELSE
		dn \1, \2
	ENDC
ENDM

	const duty_cycle_pattern_cmd ; $de
MACRO duty_cycle_pattern
	db duty_cycle_pattern_cmd
	db (\1 << 6) | (\2 << 4) | (\3 << 2) | (\4 << 0)
ENDM

	const toggle_sfx_cmd ; $df
MACRO toggle_sfx
	db toggle_sfx_cmd
ENDM

	const pitch_slide_cmd ; $e0
MACRO pitch_slide
	db pitch_slide_cmd
	db \1 - 1 ; duration
	dn 8 - \2, \3 ; octave, pitch
ENDM

	const vibrato_cmd ; $e1
MACRO vibrato
	db vibrato_cmd
	db \1 ; delay
	dn \2, \3 ; extent, rate
ENDM

	const note_cutoff_cmd ; $e2 (pokegold: unknownmusic0xe2)
MACRO note_cutoff
	db note_cutoff_cmd
	db \1 ; frames
ENDM

	const toggle_noise_cmd ; $e3
MACRO toggle_noise
	db toggle_noise_cmd
	IF _NARG > 0
		db \1 ; drum kit
	ENDC
ENDM

	const force_stereo_panning_cmd ; $e4
MACRO force_stereo_panning
	db force_stereo_panning_cmd
	dn %1111 * (1 && \1), %1111 * (1 && \2) ; left enable, right enable
ENDM

	const volume_cmd ; $e5
MACRO volume
	db volume_cmd
	dn \1, \2 ; left volume, right volume
ENDM

	const pitch_offset_cmd ; $e6
MACRO pitch_offset
	db pitch_offset_cmd
	bigdw \1
ENDM

	const_skip 2 ; $e7-$e8 do nothing

	const tempo_relative_cmd ; $e9
MACRO tempo_relative
	db tempo_relative_cmd
	db \1
ENDM

	const_skip 2 ; $ea-$eb do nothing (pokegold: restart_channel, new_song)

	const sfx_priority_on_cmd ; $ec
MACRO sfx_priority_on
	db sfx_priority_on_cmd
ENDM

	const sfx_priority_off_cmd ; $ed
MACRO sfx_priority_off
	db sfx_priority_off_cmd
ENDM

	const_skip 12 ; $ee-$f9 do nothing (pokegold: $ee, stereo_panning, sfx_toggle_noise, ...)

	const set_condition_cmd ; $fa
MACRO set_condition
	db set_condition_cmd
	db \1
ENDM

	const sound_jump_if_cmd ; $fb
MACRO sound_jump_if
	db sound_jump_if_cmd
	db \1 ; condition
	dw \2 ; address
ENDM

	const sound_jump_cmd ; $fc
MACRO sound_jump
	db sound_jump_cmd
	dw \1
ENDM

	const sound_loop_cmd ; $fd
MACRO sound_loop
	db sound_loop_cmd
	db \1 ; count (0 = forever)
	dw \2 ; address
ENDM

	const sound_call_cmd ; $fe
MACRO sound_call
	db sound_call_cmd
	dw \1
ENDM

	const sound_ret_cmd ; $ff
MACRO sound_ret
	db sound_ret_cmd
ENDM

; ---------------------------------------------------------------- cry table

; base cry, pitch, length (same 6-byte format as pokegold's PokemonCries)
MACRO mon_cry
	dw \1, \2, \3
ENDM
