FrequencyTable:
	dw 0     ; __
	dw $f82c ; C_
	dw $f89d ; C#
	dw $f907 ; D_
	dw $f96b ; D#
	dw $f9ca ; E_
	dw $fa23 ; F_
	dw $fa77 ; F#
	dw $fac7 ; G_
	dw $fb12 ; G#
	dw $fb58 ; A_
	dw $fb9b ; A#
	dw $fbda ; B_
	dw $fc16 ; C_
	dw $fc4e ; C#
	dw $fc83 ; D_
	dw $fcb5 ; D#
	dw $fce5 ; E_
	dw $fd11 ; F_
	dw $fd3b ; F#
	dw $fd63 ; G_
	dw $fd89 ; G#
	dw $fdac ; A_
	dw $fdcd ; A#
	dw $fded ; B_

WaveSamples:
; 32 nybbles each; selected by the low nybble of the wave channel's "volume envelope"
	dn  0,  2,  4,  6,  8, 10, 12, 14, 15, 15, 15, 14, 14, 13, 13, 12, 12, 11, 10,  9,  8,  7,  6,  5,  4,  4,  3,  3,  2,  2,  1,  1 ; 0
	dn  0,  2,  4,  6,  8, 10, 12, 14, 14, 15, 15, 15, 15, 14, 14, 14, 13, 13, 12, 11, 10,  9,  8,  7,  6,  5,  4,  3,  2,  2,  1,  1 ; 1
	dn  0,  1,  2,  3,  4,  3,  2,  1, 15, 14, 12, 10,  8, 10, 12, 14,  0,  1,  2,  3,  4,  3,  2,  1, 15, 14, 12, 10,  8, 10, 12, 14 ; 2
	dn  0,  0,  1,  1,  2,  2,  3,  3,  4,  4,  3,  3,  2,  2,  1,  1, 15, 15, 14, 14, 12, 12, 10, 10,  8,  8, 10, 10, 12, 12, 14, 14 ; 3
	dn  0,  0,  1,  1,  2,  2,  3,  3,  4,  4,  3,  3,  2,  2,  1,  1, 15, 15, 14, 14, 12, 12, 10, 10,  8,  8, 10, 10, 12, 12, 14, 14 ; 4

Drumkits:
; drum_note n plays entry n of the kit selected by toggle_noise;
; entry 0 can never be played (drum_note 0 is a rest)
	dw Drumkit0
	dw Drumkit1
	dw Drumkit2
	dw Drumkit2
	dw Drumkit2
	dw Drumkit2

Drumkit0:
	dw Drum00
	dw Drum01
	dw Drum02
	dw Drum03
	dw Drum04
	dw Drum05
	dw Drum06
	dw Drum07
	dw Drum08
	dw Drum09
	dw Drum10
	dw Drum11
	dw Drum12
	dw Drum00
	dw Drum00
	dw Drum00

Drumkit1:
	dw Drum00
	dw Drum06
	dw Drum02
	dw Drum03
	dw Drum04
	dw Drum13
	dw Drum14
	dw Drum15
	dw Drum16
	dw Drum17
	dw Drum18
	dw Drum11
	dw Drum19
	dw Drum00
	dw Drum00
	dw Drum00

Drumkit2:
	dw Drum00
	dw Drum10
	dw Drum11
	dw Drum03
	dw Drum04
	dw Drum20
	dw Drum21
	dw Drum22
	dw Drum08
	dw Drum09
	dw Drum23
	dw Drum24
	dw Drum25
	dw Drum00
	dw Drum00
	dw Drum00

Drum06:
	noise_note 32, 1, 1, $11
	sound_ret
Drum00:
	sound_ret
Drum01:
	noise_note 32, 9, 1, $33
	sound_ret
Drum02:
	noise_note 32, 5, 1, $32
	sound_ret
Drum03:
	noise_note 32, 8, 1, $31
	sound_ret
Drum04:
	noise_note 33, 7, 1, $70
	noise_note 32, 1, 1, $11
	sound_ret
Drum05:
	noise_note 48, 8, 2, $4c
	noise_note 34, 6, 1, $20
	sound_ret
Drum14:
	noise_note 48, 9, 1, $18
	sound_ret
Drum07:
	noise_note 39, 9, 2, $10
	sound_ret
Drum08:
	noise_note 51, 9, 1, $00
	noise_note 51, 1, 1, $00
	sound_ret
Drum09:
	noise_note 51, 9, 1, $11
	noise_note 51, 1, 1, $00
	sound_ret
Drum10:
	noise_note 1, 1, 8, $01
	sound_ret
Drum11:
	noise_note 1, 2, 8, $01
	sound_ret
Drum19:
	noise_note 51, 8, 8, $15
	noise_note 32, 6, 5, $12
	sound_ret
Drum16:
	noise_note 51, 5, 1, $21
	noise_note 51, 1, 1, $11
	sound_ret
Drum17:
	noise_note 51, 5, 1, $50
	noise_note 51, 1, 1, $11
	sound_ret
Drum13:
	noise_note 32, 10, 1, $31
	sound_ret
Drum12:
	noise_note 32, 8, 4, $12
	sound_ret
Drum15:
	noise_note 51, 8, 1, $00
	noise_note 51, 1, 1, $00
	sound_ret
Drum20:
	noise_note 1, 3, 8, $01
	sound_ret
Drum21:
	noise_note 1, 4, 8, $01
	sound_ret
Drum22:
	noise_note 1, 5, 8, $01
	sound_ret
Drum23:
	noise_note 1, 6, 8, $01
	sound_ret
Drum24:
	noise_note 1, 7, 8, $01
	sound_ret
Drum25:
	noise_note 1, 8, 8, $01
	sound_ret
Drum18:
	noise_note 51, 8, 1, $21
	noise_note 51, 1, 1, $11
	sound_ret

DefaultTracks:
; default rNR51 bits of channels 1-4 (5-8); Pinball has no stereo option
	db %00010001, %00100010, %01000100, %10001000

ChannelPointers:
	dw wChannel1
	dw wChannel2
	dw wChannel3
	dw wChannel4
	dw wChannel5
	dw wChannel6
	dw wChannel7
	dw wChannel8
