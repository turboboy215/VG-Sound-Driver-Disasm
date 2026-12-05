; Sound effects (identical copy in every engine bank)

SFXPointers:
	dw SFX_00
	dw SFX_01
	dw SFX_02
	dw SFX_03
	dw SFX_04
	dw SFX_05
	dw SFX_06
	dw SFX_07
	dw SFX_08
	dw SFX_09
	dw SFX_0A
	dw SFX_0B
	dw SFX_0C
	dw SFX_0D
	dw SFX_0E
	dw SFX_0F
	dw SFX_10
	dw SFX_11
	dw SFX_12
	dw SFX_13
	dw SFX_14
	dw SFX_15
	dw SFX_16
	dw SFX_17
	dw SFX_18
	dw SFX_19
	dw SFX_1A
	dw SFX_1B
	dw SFX_1C
	dw SFX_1D
	dw SFX_1E
	dw SFX_1F
	dw SFX_20
	dw SFX_21
	dw SFX_22
	dw SFX_23
	dw SFX_24
	dw SFX_25
	dw SFX_26
	dw SFX_27
	dw SFX_28
	dw SFX_29
	dw SFX_2A
	dw SFX_2B
	dw SFX_2C
	dw SFX_2D
	dw SFX_2E
	dw SFX_2F
	dw SFX_30
	dw SFX_31
	dw SFX_32
	dw SFX_33
	dw SFX_34
	dw SFX_35
	dw SFX_36
	dw SFX_37
	dw SFX_38
	dw SFX_39
	dw SFX_3A
	dw SFX_3B
	dw SFX_3C
	dw SFX_3D
	dw SFX_3E
	dw SFX_3F
	dw SFX_40
	dw SFX_41
	dw SFX_42
	dw SFX_43
	dw SFX_44
	dw SFX_45
	dw SFX_46
	dw SFX_47
	dw SFX_48
	dw SFX_49
	dw SFX_4A
	dw SFX_4B
	dw SFX_4C
	dw SFX_4D
SFX_00:
	channel_count 1
	channel 5, SFX_00_Ch5
SFX_00_Ch5:
	duty_cycle 2
	pitch_sweep 9, 4
	square_note 5, 15, 6, $1e0b
	pitch_sweep 9, 5
	square_note 8, 8, -3, $3e0b
	square_note 1, 0, 0, $000
	sound_ret
SFX_01:
	channel_count 1
	channel 5, SFX_01_Ch5
SFX_01_Ch5:
	duty_cycle 2
	pitch_sweep 1, 4
	square_note 4, 15, 2, $600
	square_note 4, 15, 2, $600
	pitch_sweep 1, 7
	square_note 15, 15, 2, $600
	square_note 1, 0, 0, $000
	sound_ret
SFX_02:
	channel_count 1
	channel 5, SFX_02_Ch5
SFX_02_Ch5:
	duty_cycle 1
	pitch_sweep 1, 7
	square_note 15, 13, 7, $600
	square_note 15, 11, 7, $580
	square_note 15, 8, 7, $500
	square_note 15, 4, 7, $480
	square_note 15, 1, 7, $400
	square_note 1, 0, 0, $000
	sound_ret
SFX_03:
	channel_count 1
	channel 5, SFX_03_Ch5
SFX_03_Ch5:
	duty_cycle 2
	square_note 2, 15, 1, $680
	square_note 2, 15, 1, $780
	square_note 2, 3, 1, $780
	square_note 1, 0, 0, $000
	sound_ret
SFX_04:
	channel_count 1
	channel 5, SFX_04_Ch5
SFX_04_Ch5:
	duty_cycle 0
	pitch_sweep 3, 5
	square_note 12, 12, 3, $3b6b
	square_note 1, 0, 0, $000
	sound_ret
SFX_05:
	channel_count 1
	channel 5, SFX_05_Ch5
SFX_05_Ch5:
	duty_cycle 2
	pitch_sweep 9, 5
	square_note 15, 15, 2, $400
	square_note 1, 0, 0, $000
	sound_ret
SFX_06:
	channel_count 1
	channel 5, SFX_06_Ch5
SFX_06_Ch5:
	duty_cycle 0
	pitch_sweep 1, 7
	square_note 15, 13, 2, $700
	square_note 1, 0, 0, $000
	sound_ret
SFX_07:
	channel_count 1
	channel 5, SFX_07_Ch5
SFX_07_Ch5:
	duty_cycle 2
	pitch_sweep 9, -2
	square_note 4, 15, 3, $3e0b
	pitch_sweep 9, -5
	square_note 3, 12, 2, $3f2c
	square_note 6, 14, 1, $1da2
	square_note 1, 0, 0, $000
	sound_ret
SFX_08:
	channel_count 1
	channel 5, SFX_08_Ch5
SFX_08_Ch5:
	duty_cycle 2
	pitch_sweep 8, 8
	square_note 1, 13, 2, $762
	square_note 8, 5, 2, $762
	square_note 1, 0, 0, $000
	sound_ret
SFX_09:
	channel_count 1
	channel 5, SFX_09_Ch5
SFX_09_Ch5:
	duty_cycle 2
	square_note 2, 15, 1, $780
	square_note 4, 15, 1, $761
	square_note 2, 4, 1, $761
	square_note 1, 0, 0, $000
	sound_ret
SFX_0A:
	channel_count 1
	channel 5, SFX_0A_Ch5
SFX_0A_Ch5:
	duty_cycle 2
	pitch_sweep 2, -7
	square_note 15, 14, 2, $780
	square_note 1, 0, 0, $000
	sound_ret
SFX_0B:
	channel_count 2
	channel 5, SFX_0B_Ch5
	channel 8, SFX_0B_Ch8
SFX_0B_Ch5:
	duty_cycle 2
	pitch_sweep 1, 6
	square_note 1, 15, 1, $627
	square_note 0, 7, 1, $627
	square_note 15, 15, 2, $400
	square_note 1, 0, 0, $000
	sound_ret
SFX_0B_Ch8:
	noise_note 1, 7, -3, $37
	noise_note 0, 0, 0, $00
	noise_note 15, 8, 2, $10
	noise_note 1, 0, 0, $00
	sound_ret
SFX_0C:
	channel_count 1
	channel 8, SFX_0C_Ch8
SFX_0C_Ch8:
	noise_note 1, 15, 8, $12
	noise_note 5, 10, 1, $20
	noise_note 1, 0, 0, $00
	sound_ret
SFX_0D:
	channel_count 1
	channel 5, SFX_0D_Ch5
SFX_0D_Ch5:
	duty_cycle 2
	square_note 1, 15, 2, $6a0
	square_note 1, 15, 2, $6e0
	square_note 8, 15, 1, $700
	square_note 1, 0, 0, $000
	sound_ret
SFX_0E:
	channel_count 1
	channel 5, SFX_0E_Ch5
SFX_0E_Ch5:
	duty_cycle 2
	square_note 4, 14, 1, $6c1
	square_note 2, 14, 1, $741
	square_note 15, 15, 1, $781
	square_note 1, 0, 0, $000
	sound_ret
SFX_0F:
	channel_count 1
	channel 5, SFX_0F_Ch5
SFX_0F_Ch5:
	duty_cycle 1
	pitch_sweep 10, -7
	square_note 15, 15, 2, $780
	square_note 1, 0, 0, $000
	sound_ret
SFX_10:
	channel_count 1
	channel 5, SFX_10_Ch5
SFX_10_Ch5:
	toggle_sfx
	transpose 0, 4
.loop1
	note_type 1, 15, 8
	pitch_sweep 2, 4
	duty_cycle 0
	octave 2
	note C_, 2
	octave 4
	note E_, 1
	volume_envelope 14, 8
	octave 4
	note G_, 1
	sound_loop 21, .loop1
	octave 5
	note G_, 2
	note C_, 1
	sound_ret
SFX_11:
	channel_count 1
	channel 5, SFX_11_Ch5
SFX_11_Ch5:
	duty_cycle 0
	square_note 0, 11, 1, $780
	square_note 8, 8, 1, $7b0
	square_note 1, 0, 0, $000
	sound_ret
SFX_12:
	channel_count 1
	channel 5, SFX_12_Ch5
SFX_12_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $627
	square_note 2, 4, 1, $627
	square_note 1, 0, 0, $000
	sound_ret
SFX_13:
	channel_count 1
	channel 5, SFX_13_Ch5
SFX_13_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $672
	square_note 2, 4, 1, $672
	square_note 1, 0, 0, $000
	sound_ret
SFX_14:
	channel_count 1
	channel 5, SFX_14_Ch5
SFX_14_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $69d
	square_note 2, 4, 1, $69d
	square_note 1, 0, 0, $000
	sound_ret
SFX_15:
	channel_count 1
	channel 5, SFX_15_Ch5
SFX_15_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $6c4
	square_note 2, 4, 1, $6c4
	square_note 1, 0, 0, $000
	sound_ret
SFX_16:
	channel_count 1
	channel 5, SFX_16_Ch5
SFX_16_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $6d6
	square_note 2, 4, 1, $6d6
	square_note 1, 0, 0, $000
	sound_ret
SFX_17:
	channel_count 1
	channel 5, SFX_17_Ch5
SFX_17_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $6f6
	square_note 2, 4, 1, $6f6
	square_note 1, 0, 0, $000
	sound_ret
SFX_18:
	channel_count 1
	channel 5, SFX_18_Ch5
SFX_18_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $713
	square_note 2, 4, 1, $713
	square_note 1, 0, 0, $000
	sound_ret
SFX_19:
	channel_count 1
	channel 5, SFX_19_Ch5
SFX_19_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $72d
	square_note 2, 4, 1, $72d
	square_note 1, 0, 0, $000
	sound_ret
SFX_1A:
	channel_count 1
	channel 5, SFX_1A_Ch5
SFX_1A_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $739
	square_note 2, 4, 1, $739
	square_note 1, 0, 0, $000
	sound_ret
SFX_1B:
	channel_count 1
	channel 5, SFX_1B_Ch5
SFX_1B_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $74e
	square_note 2, 4, 1, $74e
	square_note 1, 0, 0, $000
	sound_ret
SFX_1C:
	channel_count 1
	channel 5, SFX_1C_Ch5
SFX_1C_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $762
	square_note 2, 4, 1, $762
	square_note 1, 0, 0, $000
	sound_ret
SFX_1D:
	channel_count 1
	channel 5, SFX_1D_Ch5
SFX_1D_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $76b
	square_note 2, 4, 1, $76b
	square_note 1, 0, 0, $000
	sound_ret
SFX_1E:
	channel_count 1
	channel 5, SFX_1E_Ch5
SFX_1E_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $77b
	square_note 2, 4, 1, $77b
	square_note 1, 0, 0, $000
	sound_ret
SFX_1F:
	channel_count 1
	channel 5, SFX_1F_Ch5
SFX_1F_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $789
	square_note 2, 4, 1, $789
	square_note 1, 0, 0, $000
	sound_ret
SFX_20:
	channel_count 1
	channel 5, SFX_20_Ch5
SFX_20_Ch5:
	duty_cycle 1
	square_note 3, 15, 1, $796
	square_note 2, 4, 1, $796
	square_note 1, 0, 0, $000
	sound_ret
SFX_21:
	channel_count 1
	channel 5, SFX_21_Ch5
SFX_21_Ch5:
	duty_cycle 1
	pitch_sweep 9, 4
	square_note 2, 15, 8, $627
	duty_cycle 2
	pitch_sweep 9, 5
	square_note 4, 15, 4, $56a
	square_note 1, 0, 0, $000
	sound_ret
SFX_22:
	channel_count 2
	channel 5, SFX_22_Ch5
	channel 6, SFX_22_Ch6
SFX_22_Ch5:
	toggle_sfx
	tempo 136
	volume 7, 7
	note_type 12, 14, 1
	duty_cycle 2
	octave 3
	note B_, 1
	note E_, 1
	octave 4
	note E_, 1
	note G#, 1
	volume_envelope 5, 2
	note G#, 1
	volume_envelope 14, 1
	note A_, 1
	volume_envelope 5, 2
	note A_, 1
	volume_envelope 14, 1
	note G#, 1
	volume_envelope 5, 2
	note G#, 1
	sound_ret
SFX_22_Ch6:
	toggle_sfx
	note_type 6, 11, 1
	duty_cycle 2
	octave 4
	note E_, 2
	note G#, 2
	note B_, 2
	octave 5
	note E_, 2
	volume_envelope 5, 2
	note E_, 2
	volume_envelope 11, 1
	note F#, 2
	volume_envelope 5, 2
	note F#, 2
	volume_envelope 11, 1
	note E_, 2
	volume_envelope 5, 2
	note E_, 2
	sound_ret
SFX_23:
	channel_count 3
	channel 5, SFX_23_Ch5
	channel 6, SFX_23_Ch6
	channel 7, SFX_23_Ch7
SFX_23_Ch5:
	toggle_sfx
	tempo 115
	volume 7, 7
	pitch_offset 1
	duty_cycle 2
	note_type 6, 5, 6
	octave 5
	note C_, 8
	octave 4
	note B_, 8
	volume_envelope 6, 6
	note A#, 8
	note A_, 8
	volume_envelope 7, 6
	note G_, 10
	rest 1
	volume_envelope 6, 8
	note G#, 1
	volume_envelope 8, 8
	note A_, 2
	note G_, 2
	vibrato 18, 3, 4
	note_type 12, 9, 7
	note F#, 12
	sound_ret
SFX_23_Ch6:
	toggle_sfx
	vibrato 18, 3, 4
	duty_cycle 3
	note_type 12, 11, 4
	octave 3
	note E_, 1
	volume_envelope 2, 8
	note E_, 1
	sound_call .sub1
	volume_envelope 11, 4
	note A#, 1
	volume_envelope 2, 8
	note A#, 1
	sound_call .sub1
	volume_envelope 11, 8
	note B_, 5
	volume_envelope 2, 8
	note B_, 1
	volume_envelope 11, 8
	note C_, 1
	octave 3
	note B_, 1
	volume_envelope 11, 7
	note A_, 12
	sound_ret
.sub1
	volume_envelope 11, 4
	note G_, 1
	volume_envelope 2, 8
	note G_, 1
	volume_envelope 11, 4
	note A_, 1
	volume_envelope 2, 8
	note A_, 1
	volume_envelope 11, 4
	note G_, 1
	volume_envelope 2, 8
	note G_, 1
	sound_ret
SFX_23_Ch7:
	toggle_sfx
	note_type 6, 2, 2
	octave 2
	note C_, 2
	volume_envelope 3, 2
	octave 3
	note C_, 1
	rest 1
	octave 2
	note G_, 1
	rest 1
	octave 3
	note C_, 1
	rest 1
	note C_, 2
	rest 2
	volume_envelope 2, 2
	octave 1
	note E_, 2
	note G_, 2
	octave 2
	note C#, 2
	volume_envelope 3, 2
	octave 3
	note C#, 1
	rest 1
	octave 2
	note G_, 1
	rest 1
	octave 3
	note C#, 1
	rest 1
	note C#, 2
	rest 2
	volume_envelope 2, 2
	octave 1
	note A_, 2
	note G_, 2
	octave 2
	note D_, 2
	volume_envelope 3, 2
	octave 3
	note D_, 1
	rest 1
	octave 2
	note A_, 1
	rest 1
	octave 3
	note D_, 1
	rest 1
	note D_, 2
	rest 2
	volume_envelope 2, 2
	octave 2
	note D_, 2
	note E_, 2
	note_type 12, 2, 2
	note F#, 12
	sound_ret
SFX_24:
	channel_count 3
	channel 5, SFX_24_Ch5
	channel 6, SFX_24_Ch6
	channel 7, SFX_24_Ch7
SFX_24_Ch5:
	toggle_sfx
	tempo 112
	volume 7, 7
	duty_cycle 2
	note_type 8, 8, 1
	rest 3
.loop1
	octave 4
	note F_, 2
	note D_, 2
	volume_envelope 8, 8
	octave 2
	note A#, 1
	rest 1
	sound_loop 2, .loop1
	volume_envelope 8, 1
	octave 4
	note E_, 2
	note C_, 2
	volume_envelope 8, 8
	octave 3
	note C_, 1
	rest 1
	volume_envelope 8, 1
	octave 4
	note C_, 2
	octave 3
	note G_, 2
	volume_envelope 8, 8
	note C_, 1
	rest 1
	duty_cycle 0
	volume_envelope 10, 8
	octave 2
	note A_, 2
	rest 4
	octave 3
	note C_, 2
	rest 2
	octave 2
	note A_, 2
	rest 2
	sound_ret
SFX_24_Ch6:
	toggle_sfx
	duty_cycle 3
	note_type 8, 10, 8
	octave 4
	note C_, 1
	note E_, 1
	note F#, 1
	note G_, 4
	note A_, 1
	volume_envelope 2, 8
	note A_, 1
	volume_envelope 10, 8
	note G_, 4
	note F_, 1
	volume_envelope 2, 8
	note F_, 1
	volume_envelope 10, 8
	note G_, 4
	note F_, 1
	volume_envelope 2, 8
	note F_, 1
	volume_envelope 10, 8
	note E_, 2
	volume_envelope 8, 8
	note D#, 1
	volume_envelope 7, 8
	note D_, 1
	volume_envelope 10, 8
	note C_, 2
	octave 3
	note F_, 2
	volume_envelope 2, 8
	note F_, 2
	rest 1
	volume_envelope 8, 8
	note G#, 1
	volume_envelope 10, 8
	note A_, 2
	volume_envelope 2, 8
	note A_, 2
	volume_envelope 10, 8
	note F_, 2
	volume_envelope 2, 8
	note F_, 2
	sound_ret
SFX_24_Ch7:
	toggle_sfx
	note_type 8, 2, 2
	rest 3
	octave 1
	note A#, 4
	octave 2
	note F_, 1
	rest 1
	octave 1
	note A#, 4
	octave 2
	note F_, 1
	rest 1
	note C_, 4
	note G_, 1
	rest 1
	note C_, 4
	note G_, 1
	rest 1
	note C_, 2
	rest 4
	note F_, 2
	rest 2
	note C_, 2
	rest 2
	sound_ret
SFX_25:
	channel_count 3
	channel 5, SFX_25_Ch5
	channel 6, SFX_25_Ch6
	channel 7, SFX_25_Ch7
SFX_25_Ch5:
	toggle_sfx
	tempo 110
	volume 7, 7
	duty_cycle 2
	note_type 6, 9, 1
	rest 4
	octave 3
	note G_, 2
	volume_envelope 7, 1
	note A#, 2
	octave 4
	note D_, 2
	note F_, 2
	volume_envelope 9, 1
	octave 3
	note G_, 2
	volume_envelope 7, 1
	note A#, 2
	octave 4
	note D_, 2
	octave 3
	note A#, 2
	volume_envelope 9, 1
	note E_, 2
	volume_envelope 7, 1
	note G_, 2
	note A_, 2
	octave 4
	note C_, 2
	volume_envelope 9, 1
	octave 3
	note E_, 2
	volume_envelope 7, 1
	note G_, 2
	note A_, 2
	note G_, 2
	volume_envelope 9, 1
	note F_, 2
	volume_envelope 7, 1
	note A#, 2
	octave 4
	note D_, 2
	octave 3
	note F_, 2
	volume_envelope 9, 1
	note A#, 2
	volume_envelope 7, 1
	octave 4
	note D_, 2
	volume_envelope 9, 1
	octave 3
	note A#, 2
	volume_envelope 7, 1
	octave 4
	note D_, 2
	volume_envelope 10, 3
	note E_, 4
	rest 4
	duty_cycle 3
	octave 3
	note E_, 2
	rest 2
	note C_, 1
	rest 1
	note C_, 1
	rest 1
	note C_, 4
	sound_ret
SFX_25_Ch6:
	toggle_sfx
	duty_cycle 3
	note_type 6, 11, 3
	octave 4
	note F_, 3
	note A_, 1
	note A#, 4
	note A_, 4
	note G_, 4
	note F_, 4
	note E_, 4
	note F_, 4
	note G_, 4
	note F_, 3
	note F#, 1
	note G_, 4
	note F_, 4
	note E_, 4
	note F_, 4
	note G_, 4
	volume_envelope 2, 8
	note G_, 2
	rest 2
	volume_envelope 11, 3
	octave 3
	note G_, 2
	volume_envelope 2, 8
	note G_, 2
	volume_envelope 11, 3
	note E_, 1
	volume_envelope 2, 8
	note E_, 1
	volume_envelope 11, 3
	note E_, 1
	volume_envelope 2, 8
	note E_, 1
	volume_envelope 11, 3
	note F_, 4
	sound_ret
SFX_25_Ch7:
	toggle_sfx
	note_type 6, 2, 2
	rest 4
	octave 1
	note A#, 2
	rest 2
	note A#, 2
	rest 2
	octave 2
	note D_, 5
	rest 1
	octave 1
	note A#, 2
	note A_, 2
	rest 2
	note A_, 2
	rest 2
	octave 2
	note C_, 5
	rest 1
	octave 1
	note A_, 2
	note A#, 2
	rest 2
	note F_, 2
	rest 2
	note F_, 5
	rest 1
	note A#, 2
	octave 2
	note C_, 4
	rest 4
	note C_, 2
	rest 2
	octave 1
	note G_, 1
	rest 1
	note G_, 1
	rest 1
	note A_, 4
	sound_ret
SFX_26:
	channel_count 3
	channel 5, SFX_26_Ch5
	channel 6, SFX_26_Ch6
	channel 7, SFX_26_Ch7
SFX_26_Ch5:
	toggle_sfx
	tempo 112
	volume 7, 7
	duty_cycle 3
	vibrato 9, 3, 4
	transpose 0, 7
	note_type 8, 10, 3
	octave 3
	note C_, 4
	volume_envelope 7, 8
	octave 2
	note C_, 2
	volume_envelope 10, 3
	note A#, 4
	volume_envelope 7, 8
	note C_, 2
	volume_envelope 10, 3
	note A_, 4
	volume_envelope 7, 8
	note C_, 2
	volume_envelope 3, 8
	octave 3
	note C_, 1
	volume_envelope 4, 8
	note D_, 1
	volume_envelope 5, 8
	note E_, 1
	volume_envelope 6, 8
	note F_, 1
	volume_envelope 7, 8
	note G_, 1
	volume_envelope 8, 8
	note A_, 1
	volume_envelope 9, 1
	note D_, 1
	rest 1
	note D_, 1
	rest 1
	note D_, 1
	rest 1
	note C#, 1
	rest 1
	note C_, 1
	rest 1
	octave 2
	note A#, 1
	rest 1
	volume_envelope 8, 5
	octave 3
	note C_, 12
	rest 1
	sound_ret
SFX_26_Ch6:
	toggle_sfx
	duty_cycle 3
	vibrato 9, 3, 4
	transpose 0, 7
	note_type 8, 11, 8
	octave 3
	note A_, 4
	volume_envelope 2, 8
	note A_, 2
	volume_envelope 11, 8
	note F_, 4
	volume_envelope 2, 8
	note F_, 2
	volume_envelope 11, 8
	note C_, 4
	volume_envelope 2, 8
	note C_, 2
	rest 6
	volume_envelope 9, 8
	note A#, 1
	volume_envelope 2, 8
	note A#, 1
	volume_envelope 11, 8
	note A#, 1
	volume_envelope 2, 8
	note A#, 1
	volume_envelope 11, 8
	note A#, 1
	volume_envelope 2, 8
	note A#, 1
	volume_envelope 11, 8
	note G_, 1
	volume_envelope 2, 8
	note G_, 1
	volume_envelope 11, 8
	note G_, 1
	volume_envelope 2, 8
	note G_, 1
	volume_envelope 11, 8
	note A#, 1
	volume_envelope 2, 8
	note A#, 1
	volume_envelope 11, 5
	note A_, 12
	rest 1
	sound_ret
SFX_26_Ch7:
	toggle_sfx
	transpose 0, 7
	note_type 8, 2, 2
	octave 1
	note F_, 2
	rest 2
	note A_, 2
	note F_, 2
	rest 2
	note A#, 2
	note F_, 2
	rest 2
	note A_, 2
	note F_, 2
	rest 2
	note A_, 2
	note A#, 2
	rest 2
	octave 2
	note D_, 1
	rest 1
	note C#, 2
	rest 2
	note F_, 1
	rest 1
	note F_, 12
	rest 1
	sound_ret
SFX_27:
	channel_count 2
	channel 5, SFX_27_Ch5
	channel 6, SFX_27_Ch6
SFX_27_Ch5:
	toggle_sfx
	tempo 128
	volume 7, 7
	duty_cycle 2
	note_type 12, 12, 1
	transpose 0, 5
	octave 4
	note G_, 1
	note D_, 1
	note A_, 1
	volume_envelope 7, 2
	octave 5
	note D_, 1
	volume_envelope 5, 2
	octave 4
	note A_, 1
	volume_envelope 3, 2
	octave 5
	note D_, 1
	volume_envelope 2, 2
	octave 4
	note A_, 1
	volume_envelope 1, 2
	octave 5
	note D_, 1
	sound_ret
SFX_27_Ch6:
	toggle_sfx
	note_type 6, 10, 1
	duty_cycle 2
	transpose 0, 5
	octave 4
	note D_, 2
	octave 3
	note A_, 2
	octave 4
	note D_, 2
	rest 2
	volume_envelope 5, 2
	note D_, 2
	rest 2
	volume_envelope 2, 2
	note D_, 2
	sound_ret
SFX_28:
	channel_count 1
	channel 5, SFX_28_Ch5
SFX_28_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 4
	note C_, 2
	note E_, 2
	note G_, 2
	octave 5
	note C_, 9
	volume_envelope 10, 1
	note C_, 9
	volume_envelope 7, 1
	note C_, 9
	volume_envelope 4, 1
	note C_, 9
	rest 2
	sound_ret
SFX_29:
	channel_count 3
	channel 5, SFX_29_Ch5
	channel 6, SFX_29_Ch6
	channel 7, SFX_29_Ch7
SFX_29_Ch5:
	toggle_sfx
	tempo 120
	volume 7, 7
	pitch_offset 1
	vibrato 9, 3, 4
	duty_cycle 2
	note_type 6, 9, 3
	octave 3
	note A#, 2
	rest 2
	note A#, 1
	rest 1
	note A#, 1
	rest 1
	note G_, 2
	rest 2
	note G_, 1
	rest 1
	note G_, 1
	rest 1
	note A#, 2
	rest 2
	note A#, 1
	rest 1
	note A#, 1
	rest 1
	note F#, 2
	rest 2
	note F#, 1
	rest 1
	note F#, 1
	rest 1
	volume_envelope 8, 5
	note F_, 16
	rest 1
	sound_ret
SFX_29_Ch6:
	toggle_sfx
	vibrato 9, 3, 4
	duty_cycle 2
	sound_call .sub1
	transpose 1, 8
	sound_call .sub1
	transpose 0, 3
	sound_call .sub1
	transpose 0, 1
	sound_call .sub1
	transpose 0, 0
	volume_envelope 11, 5
	note D_, 16
	rest 1
	sound_ret
.sub1
	note_type 6, 11, 3
	octave 4
	note D_, 2
	volume_envelope 2, 8
	note D_, 2
	volume_envelope 11, 3
	note D_, 1
	volume_envelope 2, 8
	note D_, 1
	volume_envelope 11, 3
	note D_, 1
	volume_envelope 2, 8
	note D_, 1
	sound_ret
SFX_29_Ch7:
	toggle_sfx
	note_type 6, 2, 2
	octave 2
	note F_, 2
	rest 2
	octave 3
	note F_, 1
	rest 1
	octave 2
	note F_, 1
	rest 1
	note D#, 2
	rest 2
	octave 3
	note D#, 1
	rest 1
	octave 2
	note D#, 1
	rest 1
	note D_, 2
	rest 2
	octave 3
	note D_, 1
	rest 1
	octave 2
	note D_, 1
	rest 1
	octave 1
	note A#, 2
	rest 2
	octave 2
	note A#, 1
	rest 1
	octave 1
	note A#, 1
	rest 1
	note A#, 16
	rest 1
	sound_ret
SFX_2A:
	channel_count 4
	channel 5, SFX_2A_Ch5
	channel 6, SFX_2A_Ch6
	channel 7, SFX_2A_Ch7
	channel 8, SFX_2A_Ch8
SFX_2A_Ch5:
	toggle_sfx
	transpose 1, 8
	tempo 112
	volume 7, 7
	vibrato 20, 2, 4
	note_type 6, 8, 4
	rest 12
	duty_cycle 3
	octave 4
	note E_, 4
	octave 3
	note A_, 4
	octave 4
	note C#, 4
	note E_, 4
	duty_cycle 2
	volume_envelope 8, 8
	octave 2
	note A_, 2
	rest 2
	octave 3
	note A_, 1
	rest 1
	note A_, 1
	rest 1
	note A_, 4
	rest 4
	duty_cycle 3
	volume_envelope 8, 4
	octave 4
	note F#, 4
	note C#, 1
	note D_, 3
	octave 3
	note A_, 4
	octave 4
	note F#, 4
	duty_cycle 2
	volume_envelope 8, 8
	octave 2
	note A_, 2
	rest 2
	octave 3
	note A_, 1
	rest 1
	note A_, 1
	rest 1
	note A_, 4
	duty_cycle 3
	rest 1
	volume_envelope 6, 7
	octave 4
	note D_, 1
	volume_envelope 7, 7
	note F_, 1
	volume_envelope 8, 7
	note G#, 1
	note_type 12, 9, 7
	note A_, 12
	rest 1
	sound_ret
SFX_2A_Ch6:
	toggle_sfx
	transpose 1, 8
	vibrato 20, 2, 4
	note_type 6, 11, 4
	duty_cycle 3
	octave 4
	note G#, 4
	note A_, 4
	note B_, 4
	octave 5
	note C#, 4
	note C_, 4
	octave 4
	note B_, 4
	octave 5
	note C#, 4
	volume_envelope 2, 8
	note C#, 2
	rest 2
	volume_envelope 11, 4
	note C_, 4
	volume_envelope 2, 8
	note C_, 2
	rest 2
	volume_envelope 11, 4
	octave 4
	note B_, 4
	note A_, 4
	octave 5
	note D#, 1
	note E_, 3
	note D_, 4
	note E_, 4
	volume_envelope 2, 8
	note E_, 2
	rest 2
	volume_envelope 11, 4
	octave 4
	note B_, 4
	volume_envelope 2, 8
	note B_, 2
	rest 2
	volume_envelope 11, 4
	octave 5
	note D_, 4
	note_type 12, 11, 7
	note C#, 12
	rest 1
	sound_ret
SFX_2A_Ch7:
	toggle_sfx
	transpose 1, 8
	note_type 6, 2, 2
	octave 2
	note E_, 2
	rest 2
	note E_, 6
	rest 2
	note E_, 2
	rest 2
	note E_, 2
	rest 2
	note A_, 4
	note E_, 1
	rest 1
	note E_, 1
	rest 1
	note C#, 2
	rest 2
	octave 3
	note F_, 1
	rest 1
	note F_, 1
	rest 1
	note F_, 4
	octave 2
	note C#, 4
	note F#, 2
	rest 2
	note F#, 2
	rest 2
	note A_, 4
	note D_, 1
	rest 1
	note D_, 1
	rest 1
	note D_, 2
	rest 2
	octave 3
	note F_, 1
	rest 1
	note F_, 1
	rest 1
	note F_, 4
	octave 1
	note A_, 4
	note_type 12, 2, 2
	octave 2
	note E_, 12
	rest 1
	sound_ret
SFX_2A_Ch8:
	noise_note 112, 1, 1, $00
	sound_loop 5, SFX_2A_Ch8
	noise_note 48, 1, 1, $00
	sound_ret
SFX_2B:
	channel_count 1
	channel 5, SFX_2B_Ch5
SFX_2B_Ch5:
	duty_cycle 1
	pitch_sweep 9, 4
	square_note 2, 15, 1, $517
	pitch_sweep 10, -2
	square_note 3, 15, 8, $1f6c
	square_note 3, 15, 8, $1f6c
	square_note 8, 15, 1, $1f6c
	square_note 1, 0, 0, $000
	sound_ret
SFX_2C:
	channel_count 1
	channel 5, SFX_2C_Ch5
SFX_2C_Ch5:
	duty_cycle 0
	pitch_sweep 6, -5
	square_note 9, 15, -3, $796
	pitch_sweep 6, 5
	square_note 4, 15, -6, $6c4
	square_note 4, 9, 4, $6c4
	square_note 1, 0, 0, $000
	sound_ret
SFX_2D:
	channel_count 1
	channel 5, SFX_2D_Ch5
SFX_2D_Ch5:
	duty_cycle 3
	pitch_sweep 6, -5
	square_note 9, 15, -3, $713
	pitch_sweep 6, 5
	square_note 4, 15, -6, $627
	square_note 4, 9, 4, $627
	square_note 1, 0, 0, $000
	sound_ret
SFX_2E:
	channel_count 1
	channel 5, SFX_2E_Ch5
SFX_2E_Ch5:
	duty_cycle 3
	pitch_sweep 4, 3
	square_note 8, 15, 8, $3b64
	pitch_sweep 9, -7
	square_note 6, 15, 8, $3b64
	pitch_sweep 9, 5
	square_note 8, 15, 8, $3b64
	pitch_sweep 5, -5
	square_note 6, 15, 3, $627
	square_note 4, 14, 3, $672
	square_note 4, 13, 3, $627
	square_note 8, 12, 3, $672
	square_note 16, 10, 3, $627
	square_note 1, 0, 0, $000
	sound_ret
SFX_2F:
	channel_count 1
	channel 5, SFX_2F_Ch5
SFX_2F_Ch5:
	duty_cycle 2
	square_note 1, 14, 2, $713
	square_note 8, 6, 2, $713
	square_note 1, 0, 0, $000
	sound_ret
SFX_30:
	channel_count 1
	channel 5, SFX_30_Ch5
SFX_30_Ch5:
	duty_cycle 0
	pitch_sweep 5, -6
	square_note 2, 15, 8, $6d6
	square_note 2, 10, 1, $6d6
	square_note 8, 15, 1, $713
	square_note 1, 0, 0, $000
	sound_ret
SFX_31:
	channel_count 1
	channel 8, SFX_31_Ch8
SFX_31_Ch8:
	noise_note 3, 8, -5, $21
	noise_note 2, 12, -4, $22
	noise_note 8, 8, 2, $21
	noise_note 1, 0, 0, $00
	sound_ret
SFX_32:
	channel_count 1
	channel 5, SFX_32_Ch5
SFX_32_Ch5:
	duty_cycle 0
	square_note 1, 9, 1, $796
.loop1
	square_note 3, 15, 1, $7c6
	sound_loop 2, .loop1
	square_note 10, 12, 1, $7c6
	square_note 1, 0, 0, $000
	sound_ret
SFX_33:
	channel_count 1
	channel 5, SFX_33_Ch5
SFX_33_Ch5:
	duty_cycle 0
	pitch_sweep 7, 7
	square_note 1, 12, 8, $6d6
	square_note 3, 15, 8, $762
	square_note 2, 11, 3, $76b
	square_note 1, 0, 0, $000
	sound_ret
SFX_34:
	channel_count 1
	channel 5, SFX_34_Ch5
SFX_34_Ch5:
	duty_cycle 0
	square_note 1, 9, 1, $7b6
	square_note 2, 15, 1, $7cd
	square_note 2, 4, 1, $7cd
	square_note 1, 0, 0, $000
	sound_ret
SFX_35:
	channel_count 1
	channel 5, SFX_35_Ch5
SFX_35_Ch5:
	duty_cycle 0
	pitch_sweep 9, -7
	square_note 2, 15, 8, $627
	pitch_sweep 8, -7
	square_note 2, 14, 1, $6d6
	square_note 1, 0, 0, $000
	sound_ret
SFX_36:
	channel_count 1
	channel 5, SFX_36_Ch5
SFX_36_Ch5:
	duty_cycle 0
	pitch_sweep 9, -6
	square_note 2, 15, 8, $527
	pitch_sweep 8, -7
	square_note 2, 15, 1, $5d6
	pitch_sweep 11, -4
	square_note 7, 15, 4, $4d6
	square_note 1, 0, 0, $000
	sound_ret
SFX_37:
	channel_count 1
	channel 5, SFX_37_Ch5
SFX_37_Ch5:
	duty_cycle 3
	pitch_sweep 4, 3
	square_note 8, 15, 8, $3b64
	pitch_sweep 9, -7
	square_note 6, 15, 8, $3b64
	pitch_sweep 9, 5
	square_note 8, 15, 8, $3b64
	square_note 1, 0, 0, $000
	sound_ret
SFX_38:
	channel_count 1
	channel 5, SFX_38_Ch5
SFX_38_Ch5:
	duty_cycle 2
	pitch_sweep 9, 7
	square_note 4, 15, 3, $6b6
	square_note 4, 10, 3, $67d
	square_note 4, 6, 3, $607
	square_note 1, 0, 0, $000
	sound_ret
SFX_39:
	channel_count 1
	channel 8, SFX_39_Ch8
SFX_39_Ch8:
	noise_note 6, 15, 1, $47
	noise_note 4, 11, 8, $35
	noise_note 6, 11, 1, $59
	noise_note 4, 5, 1, $59
	noise_note 1, 0, 0, $00
	sound_ret
SFX_3A:
	channel_count 1
	channel 5, SFX_3A_Ch5
SFX_3A_Ch5:
	duty_cycle 2
	pitch_sweep 10, 7
	square_note 5, 13, 4, $72d
	square_note 5, 10, 4, $74e
	square_note 2, 9, 4, $77b
	square_note 5, 7, 4, $74e
	square_note 2, 5, 4, $77b
	square_note 1, 0, 0, $000
	sound_ret
SFX_3B:
	channel_count 1
	channel 5, SFX_3B_Ch5
SFX_3B_Ch5:
	duty_cycle 2
	pitch_sweep 10, 7
	square_note 4, 9, 1, $727
	duty_cycle 1
	pitch_sweep 10, -7
	square_note 3, 12, 1, $796
	square_note 1, 0, 0, $000
	sound_ret
SFX_3C:
	channel_count 1
	channel 5, SFX_3C_Ch5
SFX_3C_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 5
	note C#, 3
	volume_envelope 3, 1
	note C#, 3
	rest 2
	sound_ret
SFX_3D:
	channel_count 1
	channel 5, SFX_3D_Ch5
SFX_3D_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 5
	note F#, 3
	volume_envelope 3, 1
	note F#, 3
	rest 2
	sound_ret
SFX_3E:
	channel_count 1
	channel 5, SFX_3E_Ch5
SFX_3E_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 10, 1
	octave 4
	note D_, 3
	note A_, 3
	octave 5
	note C#, 9
	volume_envelope 2, 8
	note C#, 3
	rest 2
	sound_ret
SFX_3F:
	channel_count 1
	channel 8, SFX_3F_Ch8
SFX_3F_Ch8:
	noise_note 1, 11, 1, $44
	noise_note 0, 0, 0, $00
	noise_note 1, 5, 1, $44
	noise_note 1, 0, 0, $00
	sound_ret
SFX_40:
	channel_count 1
	channel 8, SFX_40_Ch8
SFX_40_Ch8:
	noise_note 6, 15, 1, $47
	noise_note 4, 12, 8, $35
	noise_note 4, 11, 1, $59
.loop1
	noise_note 4, 9, 8, $33
	noise_note 6, 6, 4, $69
	sound_loop 3, .loop1
	noise_note 6, 6, -4, $11
	noise_note 6, 6, -4, $22
	noise_note 6, 6, -4, $33
	noise_note 6, 6, -4, $44
	noise_note 22, 8, 3, $55
	noise_note 1, 0, 0, $00
	sound_ret
SFX_41:
	channel_count 1
	channel 5, SFX_41_Ch5
SFX_41_Ch5:
	duty_cycle 2
	pitch_sweep 3, -2
	square_note 4, 15, 2, $200
	pitch_sweep 2, 2
	square_note 8, 14, 2, $200
	square_note 1, 0, 0, $000
	sound_ret
SFX_42:
	channel_count 1
	channel 5, SFX_42_Ch5
SFX_42_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 2, 13, 1
	octave 4
	note A_, 3
	note G#, 3
	note G_, 3
	octave 3
	note B_, 3
	note A_, 3
	note G#, 3
	volume_envelope 13, 2
	note G_, 16
	rest 2
	sound_ret
SFX_43:
	channel_count 1
	channel 5, SFX_43_Ch5
SFX_43_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 2, 13, 1
	octave 4
	note G_, 3
	note B_, 3
	octave 5
	note C_, 3
	note D_, 3
	note F_, 3
	note E_, 3
	volume_envelope 13, 2
	note F_, 16
	rest 2
	sound_ret
SFX_44:
	channel_count 1
	channel 5, SFX_44_Ch5
SFX_44_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 4
	note G_, 2
	octave 5
	note C_, 2
	note E_, 2
	note G_, 9
	volume_envelope 10, 1
	note G_, 9
	volume_envelope 7, 1
	note G_, 9
	volume_envelope 4, 1
	note G_, 9
	rest 2
	sound_ret
SFX_45:
	channel_count 1
	channel 5, SFX_45_Ch5
SFX_45_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 4
	note C_, 2
	note E_, 2
	note G_, 2
	octave 6
	note C_, 9
	volume_envelope 10, 1
	note C_, 9
	volume_envelope 7, 1
	note C_, 9
	volume_envelope 4, 1
	note C_, 9
	rest 2
	sound_ret
SFX_46:
	channel_count 1
	channel 5, SFX_46_Ch5
SFX_46_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 4
	note G_, 3
	octave 5
	note D_, 3
	octave 4
	note B_, 3
	octave 5
	note F_, 3
	octave 6
	note C_, 9
	volume_envelope 2, 8
	note C_, 3
	rest 2
	sound_ret
SFX_47:
	channel_count 1
	channel 5, SFX_47_Ch5
SFX_47_Ch5:
	duty_cycle 0
	square_note 2, 15, 8, $3b64
	square_note 2, 2, 8, $3b64
	square_note 20, 15, 8, $3b64
	square_note 2, 2, 8, $3b64
	square_note 1, 0, 0, $000
	sound_ret
SFX_48:
	channel_count 1
	channel 8, SFX_48_Ch8
SFX_48_Ch8:
	noise_note 0, 14, 8, $34
	noise_note 0, 0, 0, $00
	noise_note 1, 14, 1, $01
	noise_note 1, 0, 0, $00
	sound_ret
SFX_49:
	channel_count 1
	channel 5, SFX_49_Ch5
SFX_49_Ch5:
	duty_cycle 2
.loop1
	square_note 2, 15, 1, $7b6
	square_note 2, 3, 1, $7b6
	sound_loop 4, .loop1
	square_note 1, 0, 0, $000
	sound_ret
SFX_4A:
	channel_count 1
	channel 5, SFX_4A_Ch5
SFX_4A_Ch5:
	duty_cycle 2
.loop1
	square_note 2, 15, 1, $7b6
	square_note 2, 3, 1, $7b6
	sound_loop 6, .loop1
	square_note 1, 0, 0, $000
	sound_ret
SFX_4B:
	channel_count 1
	channel 5, SFX_4B_Ch5
SFX_4B_Ch5:
	duty_cycle 2
.loop1
	square_note 2, 15, 1, $7b6
	square_note 2, 3, 1, $7b6
	sound_loop 8, .loop1
	square_note 1, 0, 0, $000
	sound_ret
SFX_4C:
	channel_count 1
	channel 5, SFX_4C_Ch5
SFX_4C_Ch5:
	toggle_sfx
	duty_cycle 2
	note_type 1, 15, 1
	octave 4
	note G_, 3
	note B_, 3
	octave 5
	note D_, 3
	note F#, 14
	rest 2
	sound_ret
SFX_4D:
	channel_count 2
	channel 5, SFX_4D_Ch5
	channel 6, SFX_4D_Ch6
SFX_4D_Ch5:
	toggle_sfx
	duty_cycle 2
	tempo 144
	volume 7, 7
	note_type 8, 13, 1
	octave 4
	note G#, 1
	note F_, 1
	note G#, 1
	octave 5
	note C#, 1
	volume_envelope 5, 0
	note C#, 1
	volume_envelope 13, 1
	octave 4
	note G#, 1
	octave 5
	note C#, 3
	volume_envelope 5, 2
	note C#, 3
	sound_ret
SFX_4D_Ch6:
	toggle_sfx
	duty_cycle 2
	note_type 8, 14, 1
	octave 5
	note C#, 1
	octave 4
	note G#, 1
	octave 5
	note C#, 1
	note F_, 1
	volume_envelope 5, 0
	note F_, 1
	volume_envelope 14, 1
	note C#, 1
	note G#, 3
	volume_envelope 5, 2
	note G#, 3
	sound_ret
