; Micro Machines (E) [!] - sound driver and data, ROM bank 14 ($38000)
; Rebuilds byte-identical to $4000-$7985 of the bank (see MicroMachines_SoundDriver.md).

INCLUDE "mm_sound.inc"
INCLUDE "mm1_ram.inc"

SECTION "Sound", ROMX[$4000], BANK[14]

PatternData:

Pattern00:	; 64 rows
; row 00
	INST 5
	SPEED 5
	NOTE Fs3		; ch1
	INST 1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 01
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 09
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 16
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 18
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 20
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	WAVE 6
	NOTE Ds3		; ch3
; row 28
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE Ds3		; ch3
; row 30
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE Ds3		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 52
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Ds3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 60
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 61
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 62
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3

Pattern01:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 16
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 18
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 20
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 28
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 30
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 52
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Ds3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 60
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE Cs4		; ch3

Pattern02:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 12
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	SLIDE_UP 3
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	SLIDE_UP 3
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern03:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 12
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE E_4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	SLIDE_UP 3
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	SLIDE_UP 3
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE E_3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern04:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 12
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE E_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	NOTE Fs4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE E_4		; ch2
	NOTE ___		; ch3
; row 50
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 52
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE A_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Ds3		; ch1
	NOTE E_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE E_3		; ch1
	NOTE B_2		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE A_2		; ch2
	NOTE Gs3		; ch3

Pattern05:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 16
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 18
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 20
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 28
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 52
	NOTE E_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	INST 12
	SLIDE_DOWN 10
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Ds3		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE E_3		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE E_3		; ch1
	SLIDE_DOWN 6
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	SLIDE_DOWN 6
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern06:	; 64 rows
; row 00
	INST 5
	NOTE E_3		; ch1
	INST 12
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE E_3		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE E_3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE E_3		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE B_3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE B_3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE B_3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE B_3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern07:	; 64 rows
; row 00
	INST 5
	NOTE E_3		; ch1
	INST 12
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE E_3		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE E_3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE E_3		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE E_3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE B_3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE B_3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE B_3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE B_3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	INST 7
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Cs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Cs3		; ch1
	INST 12
	SLIDE_DOWN 10
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Cs3		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern08:	; 64 rows
; row 00
	INST 5
	NOTE B_2		; ch1
	VOL 0
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE B_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE B_2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE B_2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	INST 12
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE D_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 26
	NOTE ___		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE D_3		; ch1
	VOL 0
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE B_2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE ___		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE A_3		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE E_3		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE ___		; ch1
	NOTE D_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE B_2		; ch2
	NOTE Gs3		; ch3

Pattern09:	; 64 rows
; row 00
	INST 5
	NOTE B_2		; ch1
	VOL 0
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE B_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE B_2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE B_2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 18
	NOTE ___		; ch1
	INST 12
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 20
	NOTE ___		; ch1
	NOTE E_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE D_3		; ch2
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 26
	NOTE ___		; ch1
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 31
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE D_3		; ch1
	VOL 0
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE B_2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 50
	NOTE ___		; ch1
	NOTE A_3		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE A_3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_UP 8
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	SLIDE_UP 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	SLIDE_UP 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern10:	; 64 rows
; row 00
	INST 5
	NOTE Gs3		; ch1
	INST 12
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs4		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs4		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3

Pattern11:	; 64 rows
; row 00
	INST 5
	NOTE Gs3		; ch1
	INST 12
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs4		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Gs4		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Fs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Gs4		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Gs4		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Fs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE Cs4		; ch3

Pattern12:	; 64 rows
; row 00
	INST 5
	NOTE Gs3		; ch1
	INST 12
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs4		; ch1
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE Gs4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern13:	; 64 rows
; row 00
	INST 5
	NOTE Gs3		; ch1
	INST 12
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Cs4		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern14:	; 64 rows
; row 00
	INST 5
	NOTE Gs3		; ch1
	INST 12
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Gs3		; ch1
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Cs4		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs3		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	SLIDE_DOWN 10
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Cs4		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Cs3		; ch1
	SLIDE_DOWN 6
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	JUMP 0
	NOTE ___		; ch1
	SLIDE_DOWN 6
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern15:	; 64 rows
; row 00
	INST 5
	SPEED 7
	NOTE As2		; ch1
	VOL 0
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 05
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 37
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE As3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern16:	; 64 rows
; row 00
	INST 5
	SPEED 7
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE As3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern17:	; 64 rows
; row 00
	INST 5
	NOTE As2		; ch1
	INST 12
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Ds3		; ch1
	NOTE G_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE Fs2		; ch1
	NOTE G_3		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs3		; ch1
	NOTE C_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE F_3		; ch1
	NOTE C_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE As3		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE Cs4		; ch3

Pattern18:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 7
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE Fs3		; ch1
	NOTE C_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE Gs3		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE C_3		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE C_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE C_4		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE C_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 55
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Gs2		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Gs2		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern19:	; 64 rows
; row 00
	INST 5
	NOTE Fs3		; ch1
	INST 7
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE C_3		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE Fs3		; ch1
	NOTE C_3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE F_3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Gs3		; ch1
	NOTE Ds3		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE Gs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE Fs3		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE Gs3		; ch1
	NOTE C_3		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE ___		; ch1
	NOTE As2		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE F_3		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE F_3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 51
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE Cs4		; ch3
; row 53
	NOTE Ds3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 54
	NOTE ___		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 55
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Gs2		; ch1
	NOTE C_4		; ch2
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 58
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 60
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 61
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 63
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3

Pattern20:	; 64 rows
; row 00
	INST 5
	NOTE As2		; ch1
	INST 12
	NOTE As2		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern21:	; 64 rows
; row 00
	INST 5
	NOTE As2		; ch1
	INST 12
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE G_3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE As2		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE G_3		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE As2		; ch1
	NOTE As3		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE As2		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE As2		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE As2		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern22:	; 64 rows
; row 00
	INST 5
	NOTE As2		; ch1
	INST 12
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE G_3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Gs3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Gs3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE Gs3		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE G_3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE G_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE G_3		; ch1
	NOTE G_3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Gs3		; ch1
	NOTE D_4		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 50
	NOTE As2		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 54
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 58
	NOTE As2		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 60
	NOTE As2		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 61
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 62
	NOTE As2		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3

Pattern23:	; 64 rows
; row 00
	INST 5
	NOTE F_3		; ch1
	INST 4
	NOTE As4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE F_3		; ch1
	NOTE As4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE F_3		; ch1
	NOTE F_4		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE F_3		; ch1
	NOTE As4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE F_3		; ch1
	NOTE As4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE F_3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 50
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 52
	NOTE G_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 54
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 56
	NOTE A_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 58
	NOTE As3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 60
	NOTE B_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE C_4		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	JUMP 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern24:	; 64 rows
; row 00
	INST 5
	NOTE F_3		; ch1
	INST 4
	NOTE As4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE F_3		; ch1
	NOTE As4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE F_3		; ch1
	NOTE F_4		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE F_3		; ch1
	NOTE As4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE F_3		; ch1
	NOTE As4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE F_3		; ch1
	NOTE As4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE F_3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE F_3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE F_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE F_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern25:	; 64 rows
; row 00
	VOL 0
	NOTE ___		; ch1
	INST 4
	SPEED 6
	NOTE Gs3		; ch2
	IGNORED $82, $00
	NOTE ___		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	INST 13
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE ___		; ch1
	INST 4
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern26:	; 64 rows
; row 00
	INST 5
	NOTE Gs2		; ch1
	INST 4
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Gs2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Gs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Gs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	INST 13
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	INST 4
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 62
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern27:	; 64 rows
; row 00
	INST 5
	NOTE Gs2		; ch1
	INST 4
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Gs2		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Gs3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Gs3		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	INST 13
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	INST 4
	NOTE Ds3		; ch2
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern28:	; 64 rows
; row 00
	INST 5
	NOTE Cs3		; ch1
	INST 4
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE C_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Cs3		; ch1
	INST 13
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	INST 4
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 26
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 28
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Gs3		; ch1
	NOTE Gs4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Gs3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE C_3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern29:	; 64 rows
; row 00
	INST 5
	NOTE Cs3		; ch1
	INST 4
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE C_3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Cs3		; ch1
	INST 13
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	INST 4
	NOTE Ds4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 26
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 28
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Ds3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Gs3		; ch1
	NOTE Gs4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Gs3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Ds3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE C_3		; ch1
	NOTE C_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE C_3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	JUMP 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern30:	; 64 rows
; row 00
	INST 5
	NOTE B_2		; ch1
	VOL 0
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE B_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE B_2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE B_2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	INST 12
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE ___		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE D_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE ___		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 26
	NOTE ___		; ch1
	SLIDE_UP 4
	NOTE D_3		; ch2
	NOTE ___		; ch3
; row 27
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 28
	NOTE ___		; ch1
	SLIDE_UP 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	SLIDE_UP 8
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	SLIDE_DOWN 8
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE D_3		; ch1
	VOL 0
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE B_2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE D_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE ___		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE ___		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE ___		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE A_3		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE E_3		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE ___		; ch1
	NOTE D_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	NOTE ___		; ch1
	NOTE B_2		; ch2
	NOTE Gs3		; ch3

Pattern31:	; 2 rows
; row 00
	VOL 0
	NOTE ___		; ch1
	VOL 0
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 01
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern32:	; 64 rows
; row 00
	INST 5
	SPEED 6
	NOTE As2		; ch1
	INST 2
	NOTE As2		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE As2		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE As2		; ch1
	NOTE As2		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE As2		; ch1
	NOTE As2		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern33:	; 64 rows
; row 00
	INST 5
	SPEED 6
	NOTE Cs3		; ch1
	INST 2
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs3		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE B_2		; ch2
	NOTE ___		; ch3
; row 08
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE E_3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE E_3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE E_3		; ch2
	NOTE ___		; ch3
; row 24
	NOTE A_2		; ch1
	NOTE A_2		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE A_2		; ch1
	NOTE A_2		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE A_2		; ch1
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE A_2		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE A_2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Gs2		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Cs3		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs3		; ch1
	NOTE E_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE B_2		; ch2
	NOTE ___		; ch3
; row 40
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	NOTE E_3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE E_3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE E_3		; ch2
	NOTE ___		; ch3
; row 46
	NOTE E_3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs3		; ch1
	NOTE A_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE Cs4		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern34:	; 64 rows
; row 00
	INST 5
	SPEED 7
	NOTE As2		; ch1
	INST 2
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 04
	NOTE Gs2		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 07
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE As2		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE As2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 23
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs2		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE As2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE As2		; ch1
	NOTE F_3		; ch2
	NOTE Gs3		; ch3
; row 35
	NOTE ___		; ch1
	NOTE G_3		; ch2
	NOTE Gs3		; ch3
; row 36
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE As2		; ch1
	NOTE G_3		; ch2
	NOTE ___		; ch3
; row 38
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE As2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE As2		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 47
	NOTE ___		; ch1
	NOTE C_4		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 52
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE ___		; ch1
	NOTE F_4		; ch2
	NOTE ___		; ch3
; row 55
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 56
	NOTE F_3		; ch1
	NOTE F_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 57
	NOTE ___		; ch1
	NOTE Gs4		; ch2
	NOTE ___		; ch3
; row 58
	NOTE F_3		; ch1
	NOTE F_4		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE F_3		; ch1
	NOTE F_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE As3		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern35:	; 64 rows
; row 00
	INST 5
	SPEED 7
	NOTE Fs2		; ch1
	INST 2
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs2		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Gs2		; ch1
	INST 4
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs3		; ch1
	INST 2
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE F_3		; ch2
	NOTE Cs4		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs2		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs2		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds2		; ch1
	INST 4
	NOTE Ds3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 58
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3

Pattern36:	; 64 rows
; row 00
	INST 5
	SPEED 7
	NOTE Fs2		; ch1
	INST 2
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs2		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Gs2		; ch1
	INST 4
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs3		; ch1
	INST 2
	NOTE Cs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE Ds3		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Fs2		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Fs2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Fs2		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Fs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Ds2		; ch1
	INST 4
	NOTE Ds3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 60
	NOTE Ds3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 62
	NOTE Ds2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 63
	JUMP 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3

Pattern37:	; 64 rows
; row 00
	INST 5
	SPEED 8
	NOTE Cs3		; ch1
	INST 2
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE E_3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE E_4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE E_3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Fs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Fs4		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Cs3		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE E_3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE E_3		; ch1
	NOTE Ds4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE E_4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE E_3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs2		; ch1
	NOTE B_3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs2		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Fs2		; ch1
	NOTE As3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 62
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 63
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern38:	; 37 rows
; row 00
	INST 5
	SPEED 8
	NOTE Gs3		; ch1
	INST 7
	NOTE Ds4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE Gs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 03
	NOTE Fs3		; ch1
	NOTE D_4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE B_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Gs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE Gs3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 08
	NOTE ___		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE B_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE B_3		; ch1
	NOTE Gs3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Cs4		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE B_3		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Cs4		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE Cs4		; ch1
	NOTE Cs3		; ch2
	NOTE ___		; ch3
; row 18
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 19
	NOTE B_3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 20
	NOTE B_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Gs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Fs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 25
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs3		; ch1
	NOTE Gs4		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs3		; ch1
	NOTE Gs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern39:	; 37 rows
; row 00
	INST 5
	SPEED 8
	NOTE Fs3		; ch1
	INST 7
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Cs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE B_2		; ch1
	NOTE B_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE B_2		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Cs3		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 30
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 32
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern40:	; 64 rows
; row 00
	INST 5
	SPEED 6
	NOTE Fs2		; ch1
	INST 2
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Fs2		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Fs2		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Fs2		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Fs3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Fs2		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 16
	NOTE B_2		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 18
	NOTE B_2		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE E_4		; ch2
	NOTE ___		; ch3
; row 20
	NOTE B_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 22
	NOTE B_2		; ch1
	NOTE Cs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE E_4		; ch2
	NOTE ___		; ch3
; row 24
	NOTE B_2		; ch1
	NOTE Fs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 26
	NOTE B_2		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE E_4		; ch2
	NOTE ___		; ch3
; row 28
	NOTE B_3		; ch1
	NOTE Fs3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE B_2		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE E_4		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Cs3		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs4		; ch1
	NOTE E_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 40
	NOTE B_2		; ch1
	NOTE E_4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 42
	NOTE B_2		; ch1
	NOTE Cs4		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 44
	NOTE B_3		; ch1
	NOTE E_4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE Ds4		; ch2
	NOTE ___		; ch3
; row 46
	NOTE B_2		; ch1
	NOTE Cs4		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE B_3		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs3		; ch1
	NOTE Cs4		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Fs3		; ch1
	NOTE Fs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern41:	; 64 rows
; row 00
	INST 5
	SPEED 6
	NOTE Cs3		; ch1
	INST 12
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Fs2		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs2		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Gs2		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

Pattern42:	; 64 rows
; row 00
	INST 5
	SPEED 6
	NOTE Cs3		; ch1
	INST 12
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 01
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 02
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 03
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 04
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 05
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 06
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 07
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 08
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 09
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 10
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 11
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 12
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 13
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 14
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 15
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 16
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 17
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 18
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	NOTE ___		; ch3
; row 19
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 20
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 21
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 22
	NOTE Fs2		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 23
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 24
	NOTE Gs2		; ch1
	NOTE Gs3		; ch2
	NOTE ___		; ch3
; row 25
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 26
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 27
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 28
	NOTE Gs3		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 29
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 30
	NOTE Gs2		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 31
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 32
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 33
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 34
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 35
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 36
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 37
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 38
	NOTE Cs3		; ch1
	NOTE As3		; ch2
	NOTE ___		; ch3
; row 39
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 40
	NOTE Cs3		; ch1
	NOTE Gs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 41
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 42
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE Gs3		; ch3
; row 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 44
	NOTE Cs4		; ch1
	NOTE F_3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 45
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 46
	NOTE Cs3		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 47
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 48
	NOTE Fs2		; ch1
	NOTE Fs3		; ch2
	NOTE Cs4		; ch3
; row 49
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 50
	NOTE Fs2		; ch1
	NOTE F_3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 51
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 52
	NOTE Fs3		; ch1
	NOTE Ds3		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 53
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 54
	NOTE Fs2		; ch1
	NOTE Cs3		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 55
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 56
	NOTE Cs3		; ch1
	NOTE Cs4		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 57
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 58
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 8
	NOTE Gs3		; ch3
; row 59
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 60
	NOTE ___		; ch1
	NOTE ___		; ch2
	WAVE 11
	NOTE Cs4		; ch3
; row 61
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3
; row 62
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE Cs4		; ch3
; row 63
	JUMP 43
	NOTE ___		; ch1
	NOTE ___		; ch2
	NOTE ___		; ch3

SoundInit:
	ld a,$FF	; nothing playing yet
	ld [wMusicMode],a
	ld a,$04	; song 4 = silence
	ld [wMusRequest],a
	xor a
	ld [wMusSfxRequest],a
	xor a
	call MusStart
	ret

MusStart:
	push af
	ld hl,wSndRAM
	ld bc,$0077	; clear $C947-$C9BD
.l659E:
	ld [hl],$00
	inc hl
	dec bc
	ld a,b
	or c
	jr nz,.l659E
	pop af
	or a
	jr nz,.l65AC
	ld a,$04
.l65AC:
	ld [wMusSong],a
	dec a
	push af
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblTranspose	; transposes
	add hl,bc
	ld a,[hl]
	inc hl
	ld [wCh1Transpose],a
	add a,[hl]
	ld [wCh2Transpose],a
	pop af
	add a,a
	ld c,a
	ld hl,TblSong	; order list
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	xor a
	ld [wMusKill],a
	ld a,$06
	ld [wSpeedTimer],a
	ld [wSpeed],a
	ld a,l
	ld [wOrderPtr],a
	ld a,h
	ld [wOrderPtr+1],a
	ld a,$01
	ld [wRowTimer],a
	xor a
	ldh [rNR52],a
	ldh [rNR30],a
	ld hl,_AUD3WAVERAM
	xor a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld a,$FF
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	xor a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld a,$FF
	ld [hli],a
	ld [hli],a
	ld [hli],a
	ld [hli],a
	nop	; four NOPs
	nop
	nop
	nop
	ld a,$FF
	ldh [rNR52],a
	ld a,$FF
	ldh [rNR51],a
	ld a,$FF
	ldh [rNR50],a
	ld a,[wMusRequest]
	cp $04	; song 4: master volume 0, else 15
	ld a,$0F
	jr nz,.l661D
	xor a
.l661D:
	ld [wMasterVol],a
	ld a,$FF
	ld [wMusicMode],a
	ret

MusSfxStart:
	ld hl,wMusSfxRequest
	ld [hl],$00
	ld c,a
	add a,a
	add a,a
	add a,c
	ld c,a
	ld b,$00
	ld hl,TblMusSfx - 5
	add hl,bc
	ld a,[hli]
	and a
	jr nz,.l6653
	ld a,[wCh1Sfx]
	or a
	ret nz
	ld a,$01
	ld [wCh1Sfx],a
	ld de,wCh1SfxNotes
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	ret
.l6653:
	ld a,[wCh2Sfx]
	or a
	ret nz
	ld a,$01
	ld [wCh2Sfx],a
	ld de,wCh2SfxNotes
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	ret

MusKill:
	di
	xor a
	ldh [rIE],a
	ldh [rNR30],a
	ldh [rNR52],a
	ret

SoundUpdate:
	ld a,[wMusRequest]
	and a
	jr z,.l6682
	call MusStart
	xor a
	ld [wMusRequest],a
.l6682:
	ld a,[wMusicMode]
	and a
	jp z,RaceUpdate	; race mode
	ld a,[wMusSfxRequest]
	and a
	call nz,MusSfxStart
	ld a,[wMusKill]
	bit 7,a	; never taken (wMusKill is never set)
	jp nz,MusKill
	ld a,[wSpeedTimer]
	dec a
	jp nz,.frame
	ld a,[wRowTimer]
	dec a
	jr nz,.row
	ld a,[wOrderPtr]
	ld l,a
	ld a,[wOrderPtr+1]
	ld h,a
	inc hl
	ld a,l
	ld [wOrderPtr],a
	ld a,h
	ld [wOrderPtr+1],a
	dec hl
	ld a,[hl]
	and $7F	; pattern number (bit 7 ignored)
	ld hl,TblPattern
	add a,a
	ld c,a
	ld b,$00
	add hl,bc
	ld a,[hli]
	ld c,a
	ld a,[hli]
	ld b,a
	ld hl,PatternData	; pattern offsets are from $4000
	add hl,bc
	ld a,l
	ld [wPatternPtr],a
	ld a,h
	ld [wPatternPtr+1],a
	ld a,$40	; 64 rows
.row:
	ld [wRowTimer],a
	ld a,[wPatternPtr]
	ld l,a
	ld a,[wPatternPtr+1]
	ld h,a
	ld de,wCh1Env
	ld bc,wCh1Vol
	call MusReadPulse
	ld de,wCh2Env
	ld bc,wCh2Vol
	call MusReadPulse
	ld de,wCh3InstStart
	call MusReadCh3
	ld a,l
	ld [wPatternPtr],a
	ld a,h
	ld [wPatternPtr+1],a
	ld a,[wSpeedLock]	; always 0
	or a
	jr nz,.frame
	ld a,[wSpeed]
.frame:
	ld [wSpeedTimer],a
	ld de,wCh1Macro
	ld bc,wCh1Vol
	ld a,[wCh1Retrig]
	call MusPulseFrame
	ld de,wCh2Macro
	ld bc,wCh2Vol
	ld a,[wCh2Retrig]
	call MusPulseFrame
	ld bc,wCh1SlideAcc
	ld a,[bc]
	ld l,a
	inc bc
	ld a,[bc]
	ld h,a
	dec bc
	ld a,[wCh1Retrig]
	or a
	ld a,[wCh1Slide]
	jr z,.l6744
	xor a
	ld [wCh1SlideAcc],a
	ld [wCh1SlideAcc+1],a
	ld l,a
	ld h,a
	ld a,[wCh1Slide]
	or a
	jr z,.l6753
.l6744:
	cp $80
	ld d,$00
	jr c,.l674C
	ld d,$FF
.l674C:
	ld e,a
	add hl,de
	ld a,l
	ld [bc],a
	inc bc
	ld a,h
	ld [bc],a
.l6753:
	ld a,[wCh1Freq]
	ld c,a
	ld a,[wCh1Freq+1]
	ld b,a
	add hl,bc
	ld a,l
	ld [wCh1Freq],a
	ld a,h
	ld [wCh1Freq+1],a
	ld bc,wCh2SlideAcc
	ld a,[bc]
	ld l,a
	inc bc
	ld a,[bc]
	ld h,a
	dec bc
	ld a,[wCh2Retrig]
	or a
	ld a,[wCh2Slide]
	jr z,.l6785
	xor a
	ld [wCh2SlideAcc],a
	ld [wCh2SlideAcc+1],a
	ld l,a
	ld h,a
	ld a,[wCh2Slide]
	or a
	jr z,.l6794
.l6785:
	cp $80
	ld d,$00
	jr c,.l678D
	ld d,$FF
.l678D:
	ld e,a
	add hl,de
	ld a,l
	ld [bc],a
	inc bc
	ld a,h
	ld [bc],a
.l6794:
	ld a,[wCh2Freq]
	ld c,a
	ld a,[wCh2Freq+1]
	ld b,a
	add hl,bc
	ld a,l
	ld [wCh2Freq],a
	ld a,h
	ld [wCh2Freq+1],a
	ld bc,wCh1Duty
	ld de,wCh1Sfx
	ld hl,wCh1Env
	ld a,[hli]
	ld [wSaveEnv1],a
	ld a,[hl]
	ld [wSaveDuty1],a
	ld a,[de]
	or a
	call nz,MusSfxFrame
	ld bc,wCh2Duty
	ld de,wCh2Sfx
	ld hl,wCh2Env
	ld a,[hli]
	ld [wSaveEnv2],a
	ld a,[hl]
	ld [wSaveDuty2],a
	ld a,[de]
	or a
	call nz,MusSfxFrame
	ld de,wCh1Duty
	ld hl,rNR11
	ld bc,wCh1Retrig
	ld a,[wCh1Slide]
	ld [wTmpVol],a
	ld a,[wCh1Sfx]
	ld [wTmpSfx],a
	ld a,[wCh1MacroMode]
	call MusPulseWrite
	ld de,wCh2Duty
	ld hl,rNR21
	ld bc,wCh2Retrig
	ld a,[wCh2Slide]
	ld [wTmpVol],a
	ld a,[wCh2Sfx]
	ld [wTmpSfx],a
	ld a,[wCh2MacroMode]
	call MusPulseWrite
	call MusCh3Frame
	ld hl,wCh1Env
	ld a,[wSaveEnv1]
	ld [hli],a
	ld a,[wSaveDuty1]
	ld [hl],a
	ld hl,wCh2Env
	ld a,[wSaveEnv2]
	ld [hli],a
	ld a,[wSaveDuty2]
	ld [hl],a
	ret

MusSfxFrame:
	xor a
	ld [wTmpByte],a
	inc de
	ld a,[de]
	inc de
	ld l,a
	ld a,[de]
	ld h,a
	ld a,[hl]
	cp $FF
	jr nz,.l683A
.l6830:
	xor a
	dec de
	dec de
	ld [de],a
	dec bc
	ld [bc],a
	xor a
	ldh [rNR42],a
	ret
.l683A:
	bit 7,a	; noise
	jp nz,.noise
	bit 6,a	; duty
	jp nz,.duty
.note:
	dec de
	dec de
	dec de
	ld a,[de]
	inc de
	inc de
	inc de
	ld [bc],a
	ld a,[hli]
	cp $FF
	jr z,.l6830
	push hl
	push bc
	ld [wTmpNote],a
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	pop bc
	dec bc
	dec bc
	dec bc
	dec bc
	ld a,[hli]
	ld [bc],a
	ld a,[hl]
	or $80
	and $BF
	inc bc
	ld [bc],a
	inc bc
	inc bc
	pop hl
	dec de
	ld a,l
	ld [de],a
	inc de
	ld a,h
	ld [de],a
	inc de
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	ld a,[hli]
	push af
	ld a,h
	ld [de],a
	dec de
	ld a,l
	ld [de],a
	pop af
	swap a
	or $02	; volume << 4 | 2 (envelope down, pace 2)
	ld h,a
	ld a,[wMasterVol]
	swap a
	cp h
	jr nc,.l6893
	or $02
	ld h,a
.l6893:
	ld a,[wTmpNote]
	or a
	jr z,.l689A
	ld a,h
.l689A:
	ld [bc],a
	ld a,[wTmpByte]
	or a
	jr z,.l68A6
	ld a,$80
	ldh [rNR44],a
	ld a,h
.l68A6:
	ldh [rNR42],a
	ld hl,$0007
	add hl,bc
	ld [hl],$01
	ret
.duty:
	swap a
	rla
	rla
	and $C0
	dec de
	dec de
	dec de
	ld [de],a
	inc de
	inc de
	inc de
	inc hl
	jp .note
.noise:
	and $3F
	ld [wTmpByte],a
	push bc
	push hl
	ld c,a
	ld b,$00
	ld hl,TblNoise
	add hl,bc
	ld a,[hl]
	ldh [rNR43],a
	pop hl
	pop bc
	inc hl
	jp .note

MusPulseFrame:
	ld [wTmpRetrig],a
	ld a,[bc]
	ld [wTmpVol],a
	inc bc
	ld a,[bc]
	ld l,a
	inc bc
	ld a,[bc]
	or a
	jr z,.l68E7
	add a,l
.l68E7:
	ld [wTmpByte],a
	ld a,[wTmpRetrig]
	or a
	jr z,.l68F4
	inc de
	inc de
	jr .l6906
.l68F4:
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	inc de
	ld a,[hl]
	cp $81
	jr nz,.l6902
	dec hl
	dec hl
	ld a,[hl]
.l6902:
	cp $80
	jr nz,.l690D
.l6906:
	ld a,[de]
	ld l,a
	inc de
	ld a,[de]
	ld h,a
	dec de
	ld a,[hl]
.l690D:
	dec de
	dec de
	ld [wTmpNote],a
	inc hl
	ld a,[hl]
	ld [wTmpMacroVol],a
	inc hl
	ld a,l
	ld [de],a
	inc de
	ld a,h
	ld [de],a
	inc de
	inc de
	inc de
	ld a,[wTmpNote]
	ld l,a
	ld a,[wTmpByte]
	ld h,a
	ld a,[de]
	cp $01
	ld a,h
	jr nz,.l692F
	add a,l
.l692F:
	push bc
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld a,[de]
	cp $02
	ld a,[wTmpNote]
	jr nz,.l6947
	ld c,a
	ld b,$00
	add hl,bc
.l6947:
	pop bc
	inc bc
	ld a,l
	ld [bc],a
	inc bc
	ld a,h
	ld [bc],a
	ld a,[de]
	or a
	ret z
	inc bc
	inc bc
	ld a,[wTmpMacroVol]
	and $0F
	ld e,a
	ld a,[wTmpVol]
	cp e
	jr c,.l6960
	ld a,e
.l6960:
	ld e,a
	ld a,[wMasterVol]
	cp e
	jr nc,.l6968
	ld e,a
.l6968:
	swap e
	ld a,[bc]
	and $0F
	or e
	ld [bc],a
	ret

MusPulseWrite:
	or a
	jr nz,.l6982
	ld a,[wTmpSfx]
	or a
	jr nz,.l6982
	ld a,[wTmpVol]
	or a
	jr nz,.l6982
	ld a,[bc]
	or a
	ret z
.l6982:
	xor a
	ldh [rNR10],a
	ld [bc],a
	ld a,[de]
	ld [hli],a
	dec de
	ld a,[de]
	ld [hli],a
	dec de
	dec de
	dec de
	ld a,[de]
	ld c,a
	inc de
	ld a,[de]
	ld b,a
	push hl
	ld hl,$0800
	ld a,l
	sub c
	ld c,a
	jr nc,.l699D
	dec h
.l699D:
	ld a,h
	sub b
	ld b,a
	pop hl
	ld a,c
	ld [hli],a
	ld a,b
	and $07
	set 7,a
	res 6,a
	ld [hli],a
	ret

MusReadCh3:
	ld a,[hl]
	cp $80
	jr c,Ch3CmdWave.note
	inc hl
	ld bc,MusReadCh3
	push bc
	push hl
	and $07
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblCh3Cmd
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl

TblCh3Cmd:
	dw Ch3CmdWave
	dw CmdSpeed
	dw CmdNone
	dw CmdBreak
	dw CmdJump
	dw CmdNone
	dw CmdNone
	dw CmdNone

Ch3CmdWave:
	pop hl
	ld a,[hl]
	and $0F
	push de
	push hl
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblWaveInst
	add hl,bc
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hl]
	ld [de],a
	inc de
	dec hl
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hl]
	ld [de],a
	pop hl
	pop de
	inc hl
	ret
.note:
	inc hl
	or a
	ret z
	ld a,[wCh3InstStart]
	ld [wCh3InstPtr],a
	ld a,[wCh3InstStart+1]
	ld [wCh3InstPtr+1],a
	ret

MusCh3Frame:
	ld a,[wCh3InstPtr]
	ld l,a
	ld a,[wCh3InstPtr+1]
	ld h,a
	or l
	ret z
	ld a,[hl]
	cp $FF
	jr nz,.l6A1E
	xor a
	ldh [rNR30],a
	ldh [rNR42],a
	ld [wCh3InstPtr],a
	ld [wCh3InstPtr+1],a
	ret
.l6A1E:
	bit 7,a
	jr z,.l6A4C
	ld a,[wCh3NoNoise]
	or a
	jr z,.l6A2C
	inc hl
	inc hl
	jr .l6A4C
.l6A2C:
	push hl
	and $3F
	ld c,a
	ld b,$00
	ld hl,TblNoise
	add hl,bc
	ld a,[hl]
	ldh [rNR43],a
	pop hl
	inc hl
	ld a,[hli]
	ld c,a
	ld a,[wMasterVol]
	cp c
	jr c,.l6A44
	ld a,c
.l6A44:
	swap a
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
.l6A4C:
	ld a,[hl]
	push hl
	and $3F
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	ld a,[hl]
	cpl
	ld c,a
	inc hl
	ld b,[hl]
	cpl
	ld b,a
	ld hl,$0800
	add hl,bc
	ld c,l
	ld b,h
	pop hl
	inc hl
	ld a,[hl]
	ld e,a
	ld a,[wMasterVol]
	cp $04
	jr nc,.l6A76
	xor a	; master volume < 4: ch3 off
	ldh [rNR32],a
	jp .l6A8C
.l6A76:
	cpl
	and $0F
	rra
	rra
	and $03
	inc a
	cp e
	jr nc,.l6A82
	ld a,e
.l6A82:
	inc hl	; skipped on the path above (doc §3.3)
	rrca
	rrca
	rrca
	and $60
	ldh [rNR32],a
	ld a,$80
.l6A8C:
	ldh [rNR30],a
	ld a,c
	ldh [rNR33],a
	ld a,b
	and $3F
	or $80
	ldh [rNR34],a
	ld a,l
	ld [wCh3InstPtr],a
	ld a,h
	ld [wCh3InstPtr+1],a
	ret

MusReadPulse:
	dec de
	xor a
	ld [de],a
	dec a
	ld [wTmpVol],a
	inc de
.l6AA9:
	ld a,[hl]
	cp $80
	jp c,PulseNote
	push bc
	ld bc,.next
	inc hl
	push bc
	push hl
	and $07
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblPulseCmd
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	jp hl
.next:
	pop bc
	jp .l6AA9

TblPulseCmd:
	dw CmdInst
	dw CmdSpeed
	dw CmdVol
	dw CmdBreak
	dw CmdJump
	dw CmdSlideUp
	dw CmdSlideDown
	dw CmdNone

CmdSpeed:
	pop hl
	ld c,[hl]
	inc c
	inc hl
	ld a,[wSpeedLock]
	or a
	ld a,c
	jr nz,.l6AE6
	ld [wSpeedTimer],a
.l6AE6:
	ld [wSpeed],a
	ret

CmdVol:
	pop hl
	ld a,[hl]
	and $0F
	ld [wTmpVol],a
	inc hl
	ret

CmdBreak:
	pop hl
	inc hl
	ld a,$01
	ld [wRowTimer],a
	ret

CmdJump:
	pop hl
	ld a,[hl]
	push hl
	ld c,a
	ld b,$00
	ld hl,OrderLists
	add hl,bc
	ld a,l
	ld [wOrderPtr],a
	ld a,h
	ld [wOrderPtr+1],a
	jr CmdBreak

CmdSlideDown:
	pop hl
	ld a,[hli]
	and $3F
	dec de
	ld [de],a
	inc de
	ret

CmdSlideUp:
	pop hl
	ld a,[hli]
	and $3F
	cpl
	inc a
	dec de
	ld [de],a
	inc de
	ret

CmdInst:
	pop hl
	push hl
	push de
	ld a,[hl]
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblInst
	add hl,bc
	ld a,[hli]
	ld h,[hl]
	ld l,a
	ld a,[hli]
	ld b,a
	swap a
	and $0F
	ld c,a
	ld a,[wMasterVol]
	cp c
	ld c,a
	ld a,b
	jr nc,.l6B49
	ld a,c
	and $0F
	swap a
	ld c,a
	ld a,b
	and $0F
	or c
.l6B49:
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	inc de
	ld c,a
	ld a,[hli]
	ld [de],a
	ld b,a
	inc de
	ld a,c
	ld [de],a
	inc de
	ld a,b
	ld [de],a
	inc de
	ld a,[hli]
	ld [de],a
	pop de
	pop hl
	inc hl
	ret

PulseNote:
	push hl
	and $7F
	ld h,a
	ld a,[wTmpVol]
	cp $FF
	jr z,.l6B7E
	ld [bc],a
	push de	; explicit volume and a macro instrument:
	ld hl,$0006
	add hl,de
	pop de
	ld a,[hl]
	or a
	jr z,.l6B86
	ld hl,$000B	; see doc: patches wChXMacroStart instead of wChXEnv
	add hl,de
	jr .l6B91
.l6B7E:
	ld a,[wMasterVol]
	ld [bc],a
	ld a,h
	or a
	jr z,CmdNone
.l6B86:
	dec de
	dec de
	dec de
	dec de
	ld [de],a
	ld hl,$000B
	add hl,de
	ld [hl],$01
.l6B91:
	ld a,[bc]
	ld bc,$FFF9
	add hl,bc
	ld c,a
	ld a,[hl]
	and $0F
	swap a
	or c
	swap a
	ld [hl],a

CmdNone:
	pop hl
	inc hl
	ret

SoundOff:
	xor a
	ldh [rNR52],a
	ret

; ch3 instruments (WAVE n). 0 = none: the running instrument is cut off and
; triggers play nothing
TblWaveInst:
	dw 0	; 0
	dw 0	; 1
	dw 0	; 2
	dw 0	; 3
	dw 0	; 4
	dw 0	; 5
	dw 0	; 6
	dw 0	; 7
	dw WaveInst_6EC7	; 8
	dw WaveInst_6EEB	; 9
	dw 0	; 10
	dw WaveInst_6ED2	; 11
	dw 0	; 12
	dw 0	; 13
	dw 0	; 14
	dw 0	; 15

; "frequency values": the driver writes $0800 - value as the period.
; Index 0 = C2. Music adds note and transpose to index this.
TblFreq:
	dw $07D2	;  0 C_2  period $02E
	dw $0762	;  1 Cs2  period $09E
	dw $06F8	;  2 D_2  period $108
	dw $0694	;  3 Ds2  period $16C
	dw $0635	;  4 E_2  period $1CB
	dw $05DC	;  5 F_2  period $224
	dw $0588	;  6 Fs2  period $278
	dw $0538	;  7 G_2  period $2C8
	dw $04ED	;  8 Gs2  period $313
	dw $04A6	;  9 A_2  period $35A
	dw $0464	; 10 As2  period $39C
	dw $0425	; 11 B_2  period $3DB
	dw $03E9	; 12 C_3  period $417
	dw $03B1	; 13 Cs3  period $44F
	dw $037C	; 14 D_3  period $484
	dw $034A	; 15 Ds3  period $4B6
	dw $031A	; 16 E_3  period $4E6
	dw $02EE	; 17 F_3  period $512
	dw $02C4	; 18 Fs3  period $53C
	dw $029C	; 19 G_3  period $564
	dw $0276	; 20 Gs3  period $58A
	dw $0253	; 21 A_3  period $5AD
	dw $0232	; 22 As3  period $5CE
	dw $0208	; 23 B_3  period $5F8
	dw $01F4	; 24 C_4  period $60C
	dw $01D8	; 25 Cs4  period $628
	dw $01BE	; 26 D_4  period $642
	dw $01A5	; 27 Ds4  period $65B
	dw $018D	; 28 E_4  period $673
	dw $0177	; 29 F_4  period $689
	dw $0162	; 30 Fs4  period $69E
	dw $014E	; 31 G_4  period $6B2
	dw $013B	; 32 Gs4  period $6C5
	dw $0129	; 33 A_4  period $6D7
	dw $0119	; 34 As4  period $6E7
	dw $0109	; 35 B_4  period $6F7
	dw $00FA	; 36 C_5  period $706
	dw $00EC	; 37 Cs5  period $714
	dw $00DF	; 38 D_5  period $721
	dw $00D2	; 39 Ds5  period $72E
	dw $00C6	; 40 E_5  period $73A
	dw $00BB	; 41 F_5  period $745
	dw $00B1	; 42 Fs5  period $74F
	dw $00A7	; 43 G_5  period $759
	dw $009D	; 44 Gs5  period $763
	dw $0094	; 45 A_5  period $76C
	dw $008C	; 46 As5  period $774
	dw $0084	; 47 B_5  period $77C
	dw $007D	; 48 C_6  period $783
	dw $0076	; 49 Cs6  period $78A
	dw $006F	; 50 D_6  period $791
	dw $0069	; 51 Ds6  period $797
	dw $0063	; 52 E_6  period $79D
	dw $005D	; 53 F_6  period $7A3
	dw $0058	; 54 Fs6  period $7A8
	dw $0053	; 55 G_6  period $7AD
	dw $004E	; 56 Gs6  period $7B2
	dw $004A	; 57 A_6  period $7B6
	dw $0046	; 58 As6  period $7BA
	dw $0042	; 59 B_6  period $7BE
	dw $003E	; 60 C_7  period $7C2
	dw $003B	; 61 Cs7  period $7C5
	dw $0037	; 62 D_7  period $7C9
	dw $0034	; 63 Ds7  period $7CC
	dw $0031	; 64 E_7  period $7CF
	dw $002E	; 65 F_7  period $7D2
	dw $002C	; 66 Fs7  period $7D4
	dw $0029	; 67 G_7  period $7D7
	dw $0027	; 68 Gs7  period $7D9
	dw $0025	; 69 A_7  period $7DB
	dw $0023	; 70 As7  period $7DD
	dw $0021	; 71 B_7  period $7DF
	dw $001F	; 72 C_8  period $7E1
	dw $001D	; 73 Cs8  period $7E3
	dw $001B	; 74 D_8  period $7E5
	dw $001A	; 75 Ds8  period $7E6
	dw $0018	; 76 E_8  period $7E8
	dw $0017	; 77 F_8  period $7E9
	dw $0016	; 78 Fs8  period $7EA
	dw $0014	; 79 G_8  period $7EC
	dw $0013	; 80 Gs8  period $7ED
	dw $0012	; 81 A_8  period $7EE
	dw $0011	; 82 As8  period $7EF
	dw $0010	; 83 B_8  period $7F0

; NR43 values for noise numbers 0-59
TblNoise:
	db $00,$01,$02,$03,$04,$05,$06,$07,$14,$15,$16,$17
	db $24,$25,$26,$27,$34,$35,$36,$37,$44,$45,$46,$47
	db $54,$55,$56,$57,$64,$65,$66,$67,$74,$75,$76,$77
	db $84,$85,$86,$87,$94,$95,$96,$97,$A4,$A5,$A6,$A7
	db $B4,$B5,$B6,$B7,$C4,$C5,$C6,$C7,$D4,$D5,$D6,$D7

; per song: ch1 transpose, ch2 transpose relative to ch1
TblTranspose:
	db $FC, $0C	; song 1: ch1 -4, ch2 +8
	db $FD, $0C	; song 2: ch1 -3, ch2 +9
	db $F8, $18	; song 3: ch1 -8, ch2 +16
	db $00, $00	; song 4: ch1 +0, ch2 +0
	db $F8, $18	; song 5: ch1 -8, ch2 +16
	db $F8, $18	; song 6: ch1 -8, ch2 +16
	db $FD, $0C	; song 7: ch1 -3, ch2 +9
	db $FF, $0C	; song 8: ch1 -1, ch2 +11
	db $F8, $0C	; song 9: ch1 -8, ch2 +4
	db $F8, $0C	; song 10: ch1 -8, ch2 +4
	db $FA, $0C	; song 11: ch1 -6, ch2 +6
	db $00, $0C	; song 12: ch1 +0, ch2 +12

; pulse instruments (INST n)
TblInst:
	dw Inst_6CE9	; 0
	dw Inst_6CF5	; 1
	dw Inst_6D07	; 2
	dw Inst_6D01	; 3
	dw Inst_6D01	; 4
	dw Inst_6CE9	; 5
	dw Inst_6CE9	; 6
	dw Inst_6CFB	; 7
	dw Inst_6CE3	; 8
	dw Inst_6CE3	; 9
	dw Inst_6CFB	; 10
	dw Inst_6CE3	; 11
	dw Inst_6CEF	; 12
	dw Inst_6D19	; 13
	dw Inst_6CE9	; 14
	dw Inst_6CE9	; 15


Inst_6CE3:	INSTRUMENT $F0, $80, Macro_6D1F, 0, $0A	; used as 8, 9, 11
Inst_6CE9:	INSTRUMENT $F3, $40, Macro_6D1F, 0, $0A	; used as 0, 5, 6, 14, 15
Inst_6CEF:	INSTRUMENT $F7, $00, Macro_6D1F, 0, $0A	; used as 12
Inst_6CF5:	INSTRUMENT $F0, $80, Macro_6E48, 0, $0A	; used as 1
Inst_6CFB:	INSTRUMENT $00, $40, Macro_6D22, 1, $0A	; used as 7, 10
Inst_6D01:	INSTRUMENT $00, $C0, Macro_6D55, 1, $0A	; used as 3, 4
Inst_6D07:	INSTRUMENT $00, $40, Macro_6E48, 2, $0A	; used as 2
Inst_6D0D:	INSTRUMENT $00, $C0, Macro_6DEB, 1, $0A	; used as -
Inst_6D13:	INSTRUMENT $00, $00, Macro_6DF4, 1, $0A	; used as -
Inst_6D19:	INSTRUMENT $00, $C0, Macro_6DFD, 1, $0A	; used as 13

; instrument macros: (offset, volume) per frame
Macro_6D1F:
	MSTEP 0, 12
	MLOOP
Macro_6D22:
	MSTEP 12, 6
	MSTEP 24, 8
	MSTEP 12, 11
	MSTEP 12, 11
	MSTEP 12, 10
	MSTEP 24, 10
	MSTEP 12, 9
	MSTEP 12, 9
	MSTEP 12, 8
	MSTEP 24, 8
	MSTEP 12, 7
	MSTEP 12, 7
	MSTEP 12, 6
	MSTEP 24, 6
	MSTEP 12, 5
	MSTEP 12, 5
	MSTEP 12, 4
	MSTEP 24, 4
	MSTEP 12, 3
	MSTEP 12, 3
	MSTEP 12, 2
	MSTEP 24, 2
	MSTEP 12, 1
	MSTEP 12, 1
	MSTEP 0, 0
	MHOLD
Macro_6D55:
	MSTEP 0, 6
	MSTEP 4, 8
	MSTEP 7, 12
	MSTEP 12, 11
	MSTEP 0, 11
	MSTEP 4, 11
	MSTEP 7, 10
	MSTEP 12, 10
	MSTEP 0, 10
	MSTEP 4, 9
	MSTEP 7, 9
	MSTEP 12, 9
	MSTEP 0, 8
	MSTEP 4, 8
	MSTEP 7, 8
	MSTEP 12, 7
	MSTEP 0, 7
	MSTEP 4, 7
	MSTEP 7, 6
	MSTEP 12, 6
	MSTEP 0, 6
	MSTEP 4, 5
	MSTEP 7, 5
	MSTEP 12, 5
	MSTEP 0, 4
	MSTEP 4, 4
	MSTEP 7, 4
	MSTEP 12, 3
	MSTEP 0, 3
	MSTEP 4, 3
	MSTEP 7, 2
	MSTEP 12, 2
	MSTEP 0, 2
	MSTEP 4, 1
	MSTEP 7, 1
	MSTEP 12, 1
	MSTEP 0, 0
	MHOLD
	MSTEP 0, 6
	MSTEP 12, 8
	MSTEP 0, 12
	MSTEP 0, 11
	MSTEP 24, 11
	MSTEP 0, 11
	MSTEP 0, 10
	MSTEP 12, 10
	MSTEP 0, 10
	MSTEP 0, 9
	MSTEP 24, 9
	MSTEP 0, 9
	MSTEP 0, 8
	MSTEP 12, 8
	MSTEP 0, 8
	MSTEP 0, 7
	MSTEP 24, 7
	MSTEP 0, 7
	MSTEP 0, 6
	MSTEP 12, 6
	MSTEP 0, 6
	MSTEP 0, 5
	MSTEP 24, 5
	MSTEP 0, 5
	MSTEP 0, 4
	MSTEP 12, 4
	MSTEP 0, 4
	MSTEP 0, 3
	MSTEP 24, 3
	MSTEP 0, 3
	MSTEP 0, 2
	MSTEP 12, 2
	MSTEP 0, 2
	MSTEP 0, 1
	MSTEP 24, 1
	MSTEP 0, 1
	MSTEP 0, 0
	MHOLD
Macro_6DEB:
	MSTEP 0, 10
	MSTEP 4, 9
	MSTEP 7, 8
	MSTEP 12, 9
	MLOOP
Macro_6DF4:
	MSTEP 12, 12
	MSTEP 16, 11
	MSTEP 21, 10
	MSTEP 24, 11
	MLOOP
Macro_6DFD:
	MSTEP 0, 6
	MSTEP 3, 8
	MSTEP 7, 12
	MSTEP 12, 11
	MSTEP 0, 11
	MSTEP 3, 11
	MSTEP 7, 10
	MSTEP 12, 10
	MSTEP 0, 10
	MSTEP 3, 9
	MSTEP 7, 9
	MSTEP 12, 9
	MSTEP 0, 8
	MSTEP 3, 8
	MSTEP 7, 8
	MSTEP 12, 7
	MSTEP 0, 7
	MSTEP 3, 7
	MSTEP 7, 6
	MSTEP 12, 6
	MSTEP 0, 6
	MSTEP 3, 5
	MSTEP 7, 5
	MSTEP 12, 5
	MSTEP 0, 4
	MSTEP 3, 4
	MSTEP 7, 4
	MSTEP 12, 3
	MSTEP 0, 3
	MSTEP 3, 3
	MSTEP 7, 2
	MSTEP 12, 2
	MSTEP 0, 2
	MSTEP 3, 1
	MSTEP 7, 1
	MSTEP 12, 1
	MSTEP 0, 0
	MHOLD
Macro_6E48:
	MSTEP 0, 12
	MSTEP 1, 12
	MSTEP 2, 12
	MSTEP 1, 11
	MSTEP 0, 10
	MSTEP 1, 9
	MSTEP 2, 8
	MSTEP 1, 7
	MSTEP 0, 6
	MSTEP 1, 5
	MSTEP 2, 4
	MSTEP 1, 4
	MSTEP 0, 4
	MSTEP 1, 4
	MSTEP 3, 3
	MSTEP 2, 3
	MSTEP 1, 3
	MSTEP 0, 2
	MSTEP 1, 2
	MSTEP 2, 2
	MSTEP 1, 1
	MSTEP 0, 1
	MSTEP 0, 0
	MHOLD

; music-mode SFX (wMusSfxRequest = 1 or 2). The code indexes from TblMusSfx - 5,
; so id 0 would read the last 5 bytes of the macro above.
; byte: 0 = ch1 slot, else ch2 slot; then the note stream and the volume stream
TblMusSfx:
	db 1
	dw MusSfx1Notes, MusSfx1Vols	; SFX 1
	db 1
	dw MusSfx2Notes, MusSfx2Vols	; SFX 2


MusSfx1Notes:
	SFX_DUTY 0
	SFX_NOTE C_7
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE D_6
	SFX_NOISE 60
	SFX_NOTE 0
	SFX_NOISE 50
	SFX_NOTE E_5
	SFX_NOISE 40
	SFX_NOTE Gs5
	SFX_NOISE 30
	SFX_NOTE C_6
	SFX_NOISE 20
	SFX_NOTE E_6
	SFX_NOISE 10
	SFX_NOTE Gs6
	SFX_NOISE 0
	SFX_NOTE C_7
	SFX_END
MusSfx1Vols:
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$00
MusSfx2Notes:
	SFX_DUTY 0
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE E_5
	SFX_NOTE Fs4
	SFX_NOTE Gs3
	SFX_NOTE As2
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE E_5
	SFX_NOTE Fs4
	SFX_NOTE Gs3
	SFX_NOTE As2
	SFX_NOTE C_7
	SFX_NOTE D_6
	SFX_NOTE E_5
	SFX_NOTE Fs4
	SFX_NOTE Gs3
	SFX_NOTE As2
	SFX_END
MusSfx2Vols:
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$00

; ch3 instruments
WaveInst_6EC7:
	W_NOTE Ds2, 1
	W_NOTE F_2, 1
	W_NOTE As2, 1
	W_NOTE Ds3, 2
	W_NOTE Gs3, 3
	W_END
WaveInst_6ED2:
	W_NOISE 8, 14
	W_NOTE D_4, 1
	W_NOISE 6, 12
	W_NOTE E_4, 1
	W_NOISE 4, 10
	W_NOTE Fs4, 1
	W_NOISE 2, 8
	W_NOTE Gs4, 2
	W_NOISE 0, 0
	W_NOTE As4, 2
	W_NOISE 0, 0
	W_NOTE C_5, 3
	W_END
WaveInst_6EEB:
	W_NOISE 8, 14
	W_NOTE C_2, 0
	W_NOISE 6, 12
	W_NOTE C_2, 0
	W_NOISE 4, 10
	W_NOTE C_2, 0
	W_NOISE 2, 8
	W_NOTE C_2, 0
	W_NOISE 0, 0
	W_NOTE C_2, 0
	W_END

; pattern offsets from PatternData
TblPattern:
	dw Pattern00 - PatternData
	dw Pattern01 - PatternData
	dw Pattern02 - PatternData
	dw Pattern03 - PatternData
	dw Pattern04 - PatternData
	dw Pattern05 - PatternData
	dw Pattern06 - PatternData
	dw Pattern07 - PatternData
	dw Pattern08 - PatternData
	dw Pattern09 - PatternData
	dw Pattern10 - PatternData
	dw Pattern11 - PatternData
	dw Pattern12 - PatternData
	dw Pattern13 - PatternData
	dw Pattern14 - PatternData
	dw Pattern15 - PatternData
	dw Pattern16 - PatternData
	dw Pattern17 - PatternData
	dw Pattern18 - PatternData
	dw Pattern19 - PatternData
	dw Pattern20 - PatternData
	dw Pattern21 - PatternData
	dw Pattern22 - PatternData
	dw Pattern23 - PatternData
	dw Pattern24 - PatternData
	dw Pattern25 - PatternData
	dw Pattern26 - PatternData
	dw Pattern27 - PatternData
	dw Pattern28 - PatternData
	dw Pattern29 - PatternData
	dw Pattern30 - PatternData
	dw Pattern31 - PatternData
	dw Pattern32 - PatternData
	dw Pattern33 - PatternData
	dw Pattern34 - PatternData
	dw Pattern35 - PatternData
	dw Pattern36 - PatternData
	dw Pattern37 - PatternData
	dw Pattern38 - PatternData
	dw Pattern39 - PatternData
	dw Pattern40 - PatternData
	dw Pattern41 - PatternData
	dw Pattern42 - PatternData

; order lists: pattern numbers. There is no end marker: songs loop or stop
; with JUMP (offset from OrderLists).
OrderLists:
Order1:	; offset 0
	db 0,5,2,3,2,4,6,7,2,3,2,4,9,8,11,11,10,10,12,13,12,14,0,0
Order2:	; offset 24
	db 15,16,17,17,18,19,17,17,20,21,22,24,23
Order3:	; offset 37
	db 25,26,27,27,28,29
Order4:	; offset 43
	db 31
Order5:	; offset 44
	db 32
Order6:	; offset 45
	db 33
Order7:	; offset 46
	db 16,34,34,35,36
Order8:	; offset 51
	db 37
Order9:	; offset 52
	db 38
Order10:	; offset 53
	db 39
Order11:	; offset 54
	db 40
Order12:	; offset 55
	db 41,42

TblSong:
	dw Order1
	dw Order2
	dw Order3
	dw Order4
	dw Order5
	dw Order6
	dw Order7
	dw Order8
	dw Order9
	dw Order10
	dw Order11
	dw Order12

RaceUpdate:
	ld a,[wRaceFrame]
	ld c,a
	inc a
	and $07
	ld [wRaceFrame],a
	ld a,c
	and $03
	ld [wRacePhase],a
	ld a,[wGameRaceSfx]	; game request
	and a
	jr z,.l6FC5
	ld [wRaceSfx1],a
	ld a,$00
	ld [wGameRaceSfx],a
.l6FC5:
	ld hl,wRaceSfx1
	ld de,rNR11
	call RaceSfxSlot
	ld hl,wRaceSfx2
	ld de,rNR21
	call RaceSfxSlot
	ld a,[wRaceNoiseEngine]
	or a
	jr nz,.noiseEngine
	ld hl,wEngine1
	ld de,rNR11
	ld a,[wRaceSfx1Id]
	call RaceEngine1
	ld hl,wEngine2
	ld de,rNR21
	ld a,[wRaceSfx2Id]
	and a
	jr nz,.l7000
	ld a,[wRacePan1]
	add a,a
	or $DD
	ldh [rNR51],a
	jp RaceEngineWrite
.l7000:
	ld a,[wRacePan2]
	add a,a
	or $DD
	ldh [rNR51],a
	ret
.noiseEngine:
	ld a,[wRaceSfx1Noise]
	ld c,a
	ld a,[wRaceSfx2Noise]
	or c
	ret nz
	ld a,[wEngine1Vol]
	and a
	jr nz,.l7023
	ld a,[wEngine2Vol]
	and a
	jr nz,.l7023
	ld a,$01
	ldh [rNR42],a
	ret
.l7023:
	xor a
	ldh [rNR41],a
	ld a,[wRaceFrame]
	add a,a
	ld c,a
	ld b,$00
	ld hl,TblRaceNoiseEngine
	add hl,bc
	ld a,[hli]
	ldh [rNR43],a
	ld a,[hl]
	swap a
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
	ret

RaceEngine1:
	or a
	ret nz

RaceEngineWrite:
	ld c,[hl]
	inc hl
	ld b,[hl]
	inc hl
	ld a,b
	cp $07
	jr c,.l704B
	ld b,$06
.l704B:
	ld a,[hli]
	rla
	rla
	swap a
	and $C0
	ld [de],a
	inc de
	ld a,[hli]
	and $0F
	swap a
	ld [de],a
	inc de
	ld a,[wRacePhase]
	push bc
	ld c,a
	ld b,$00
	ld h,d	; reads the sound registers after NRx2 as random offsets
	ld l,e
	add hl,bc
	ld l,[hl]
	ld h,$00
	pop bc
	add hl,bc
	ld a,l
	ld [de],a
	inc de
	ld a,h
	or $80
	and $BF
	ld [de],a
	ret

TblRaceNoiseEngine:	; per wRaceFrame: NR43, volume
	db $44, $0D
	db $64, $09
	db $01, $06
	db $00, $01
	db $44, $0A
	db $64, $08
	db $01, $04
	db $00, $01

RaceSfxSlot:
	ld a,[hli]
	or a
	jr z,.l70BD
	ld c,a
	dec hl
	xor a
	ld [hli],a
	push hl
	ld a,[hl]
	ld h,HIGH(TblRaceSfxPrio)	; TblRaceSfxPrio
	ld l,a
	ld a,[hl]
	ld b,a
	ld l,c
	ld a,[hl]
	cp b
	jr c,.l70BC
	pop hl
	push hl
	ld a,c
	ld [hli],a
	ld a,c
	dec a
	add a,a
	ld c,a
	add a,a
	add a,c
	ld c,a
	ld b,$00
	push hl
	ld hl,TblRaceSfx
	add hl,bc
	pop bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
	inc bc
	ld a,[hli]
	ld [bc],a
.l70BC:
	pop hl
.l70BD:
	ld a,[hli]
	or a
	ret z
	ld a,[hli]
	ld c,a
	ld b,[hl]
	ld a,[bc]
	and $0F
	swap a
	inc de
	ld [de],a
	ld [wRaceNoiseVol],a
	dec de
	dec hl
	inc bc
	ld a,c
	ld [hli],a
	ld a,b
	ld [hli],a
	ld a,[hli]
	ld c,a
	ld b,[hl]
	dec hl
	push hl
.l70D9:
	ld a,[bc]
	bit 7,a
	jr z,.l70FC
	cp $FF
	jr nz,.l70F4
	inc de
	xor a
	dec hl
	dec hl
	dec hl
	ld [hli],a
	ld [de],a
	inc de
	inc de
	ld a,$80
	ld [de],a
	pop hl
	inc hl
	inc hl
	jp .noise
.l70F4:
	rrca
	rrca
	and $C0
	ld [de],a
	inc bc
	jr .l70D9
.l70FC:
	add a,a
	push bc
	or a
	jr nz,.l7106
	ld bc,$F800
	jr .l7113
.l7106:
	ld c,a
	ld b,$00
	ld hl,TblFreq
	add hl,bc
	ld a,[hli]
	cpl
	ld c,a
	ld a,[hl]
	cpl
	ld b,a
.l7113:
	ld hl,$0800
	add hl,bc
	inc de
	inc de
	ld a,l
	ld [de],a
	inc de
	ld a,h
	or $80
	and $BF
	ld [de],a
	dec de
	dec de
	pop bc
	pop hl
	inc bc
	ld a,c
	ld [hli],a
	ld a,b
	ld [hli],a
.noise:
	ld a,[hli]
	ld c,a
	ld b,[hl]
	dec hl
	push hl
	ld a,[bc]
	cp $FF
	jr nz,.l7145
	inc hl
	inc hl
	ld a,[hl]
	or a
	jr z,.l7143
	xor a
	ld [hl],a
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
.l7143:
	pop hl
	ret
.l7145:
	inc hl
	inc hl
	push af
	ld a,$01
	ld [hl],a
	pop af
	push bc
	or a
	jr nz,.l7159
	ld a,[wRaceNoiseVol]
	ldh [rNR42],a
	ld a,$01
	jr .l716E
.l7159:
	ld c,a
	ld b,$00
	ld hl,TblNoise
	add hl,bc
	ld a,[hl]
	or $08
	ldh [rNR43],a
	ld a,[wRaceNoiseVol]
	ldh [rNR42],a
	ld a,$80
	ldh [rNR44],a
.l716E:
	pop bc
	pop hl
	inc bc
	ld a,c
	ld [hli],a
	ld [hl],b
	ret

; race SFX 1-28 (wRaceSfx1/2): volume stream, note stream, noise stream.
; Volume: one byte per frame (low nibble). Note: bytes >= $80 set the duty
; ((byte >> 2) & $C0), then one note per frame ($FF ends the SFX).
; Noise: 0 = keep the noise at the new volume, else a noise number
; ($FF ends). Streams are shared.
TblRaceSfx:
	dw RaceStream_731D, RaceStream_7325, RaceStream_7985	; 1
	dw RaceStream_732F, RaceStream_7335, RaceStream_733C	; 2
	dw RaceStream_733E, RaceStream_7346, RaceStream_734F	; 3
	dw RaceStream_7357, RaceStream_7361, RaceStream_736B	; 4
	dw RaceStream_7374, RaceStream_739F, RaceStream_73C9	; 5
	dw RaceStream_73F0, RaceStream_73FA, RaceStream_7405	; 6
	dw RaceStream_740E, RaceStream_7418, RaceStream_7423	; 7
	dw RaceStream_742C, RaceStream_743C, RaceStream_744E	; 8
	dw RaceStream_745F, RaceStream_748C, RaceStream_7985	; 9
	dw RaceStream_74B0, RaceStream_74B8, RaceStream_74C0	; 10
	dw RaceStream_74C7, RaceStream_74D0, RaceStream_74DA	; 11
	dw RaceStream_74E3, RaceStream_74F3, RaceStream_7985	; 12
	dw RaceStream_7505, RaceStream_750E, RaceStream_7518	; 13
	dw RaceStream_7521, RaceStream_754E, RaceStream_7985	; 14
	dw RaceStream_757D, RaceStream_7586, RaceStream_7985	; 15
	dw RaceStream_7590, RaceStream_7599, RaceStream_75A3	; 16
	dw RaceStream_75AC, RaceStream_75B5, RaceStream_75BF	; 17
	dw RaceStream_75C8, RaceStream_7659, RaceStream_7985	; 18
	dw RaceStream_76ED, RaceStream_773E, RaceStream_7985	; 19
	dw RaceStream_7790, RaceStream_77D1, RaceStream_7985	; 20
	dw RaceStream_781A, RaceStream_7821, RaceStream_7828	; 21
	dw RaceStream_782F, RaceStream_783D, RaceStream_784B	; 22
	dw RaceStream_7859, RaceStream_7862, RaceStream_7985	; 23
	dw RaceStream_786D, RaceStream_7876, RaceStream_787F	; 24
	dw RaceStream_7888, RaceStream_78C9, RaceStream_7985	; 25
	dw RaceStream_7912, RaceStream_7929, RaceStream_7985	; 26
	dw RaceStream_7942, RaceStream_7955, RaceStream_7985	; 27
	dw RaceStream_7942, RaceStream_7972, RaceStream_797C	; 28

; padding up to the page-aligned priority table
	ds $7300 - $721D, $3D

; priority by SFX number (index 0 unused): a request replaces the playing
; SFX unless its priority is lower
TblRaceSfxPrio:
	db $00,$01,$00,$00,$0A,$32,$00,$0A,$14,$14,$1E,$1F,$14,$01,$1E
	db $00,$00,$00,$5A,$5A,$5A,$32,$32,$01,$00,$5A,$32,$0A,$00


RaceStream_731D:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$00
RaceStream_7325:	; Note
	db $82,$2C,$2C,$2C,$2C,$2C,$2C,$2C,$2C,$FF
RaceStream_732F:	; Vol
	db $0F,$0C,$09,$06,$03,$00
RaceStream_7335:	; Note
	db $82,$14,$0F,$0A,$05,$00,$FF
RaceStream_733C:	; Noise
	db $0F,$FF
RaceStream_733E:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$09,$00
RaceStream_7346:	; Note
	db $83,$14,$13,$12,$11,$10,$0F,$0E,$FF
RaceStream_734F:	; Noise
	db $14,$12,$10,$0E,$0C,$0A,$08,$FF
RaceStream_7357:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$09,$08,$07,$00
RaceStream_7361:	; Note
	db $80,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_736B:	; Noise
	db $14,$00,$00,$00,$1C,$00,$00,$00,$FF
RaceStream_7374:	; Vol
	db $05,$0A,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0E
	db $0E,$0E,$0D,$0D,$0D,$0D,$0C,$0C,$0B,$0B,$0A,$0A,$09,$08,$08,$08
	db $07,$07,$06,$06,$05,$04,$03,$02,$01,$01,$00
RaceStream_739F:	; Note
	db $80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
	db $00,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_73C9:	; Noise
	db $14,$14,$00,$00,$17,$17,$00,$00,$1A,$1A,$00,$00,$00,$1B,$1B,$00
	db $00,$00,$1C,$00,$00,$00,$00,$1D,$00,$00,$00,$00,$1E,$00,$00,$00
	db $00,$1F,$00,$00,$00,$00,$FF
RaceStream_73F0:	; Vol
	db $0F,$0F,$0E,$0E,$0C,$0C,$0A,$0A,$08,$00
RaceStream_73FA:	; Note
	db $82,$1E,$0A,$0A,$0C,$0E,$10,$12,$14,$00,$FF
RaceStream_7405:	; Noise
	db $18,$00,$16,$00,$14,$00,$12,$00,$FF
RaceStream_740E:	; Vol
	db $0F,$0F,$0E,$0E,$0C,$0C,$0A,$0A,$08,$00
RaceStream_7418:	; Note
	db $82,$0A,$0B,$0C,$0D,$0E,$00,$00,$00,$00,$FF
RaceStream_7423:	; Noise
	db $1A,$00,$18,$00,$16,$00,$14,$00,$FF
RaceStream_742C:	; Vol
	db $0F,$0F,$0E,$0E,$0C,$0C,$0A,$0A,$08,$08,$07,$07,$06,$06,$05,$00
RaceStream_743C:	; Note
	db $82,$01,$00,$02,$00,$03,$00,$04,$00,$05,$00,$06,$00,$07,$00,$08
	db $00,$FF
RaceStream_744E:	; Noise
	db $1E,$00,$19,$00,$14,$00,$12,$00,$11,$00,$10,$00,$0F,$00,$0E,$00
	db $FF
RaceStream_745F:	; Vol
	db $0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0D,$0D,$0D,$0D,$0C,$0C,$0C,$0C
	db $0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$08,$08,$08,$08,$06,$06,$06,$06
	db $04,$04,$04,$04,$03,$03,$03,$03,$02,$02,$02,$02,$00
RaceStream_748C:	; Note
	db $81,$32,$31,$30,$2F,$2E,$2D,$2C,$2B,$2A,$29,$28,$27,$26,$25,$24
	db $23,$22,$21,$20,$1F,$1E,$1D,$1C,$1B,$1A,$19,$18,$17,$16,$15,$0A
	db $09,$08,$07,$FF
RaceStream_74B0:	; Vol
	db $0F,$0D,$0B,$09,$07,$05,$03,$00
RaceStream_74B8:	; Note
	db $82,$0F,$0E,$0D,$0C,$0B,$0A,$FF
RaceStream_74C0:	; Noise
	db $14,$13,$12,$11,$00,$00,$FF
RaceStream_74C7:	; Vol
	db $0F,$0D,$0B,$09,$07,$05,$03,$01,$00
RaceStream_74D0:	; Note
	db $82,$14,$12,$10,$0E,$0C,$0A,$08,$06,$FF
RaceStream_74DA:	; Noise
	db $1A,$00,$00,$18,$00,$00,$16,$00,$FF
RaceStream_74E3:	; Vol
	db $00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F
RaceStream_74F3:	; Note
	db $83,$28,$2A,$2C,$2E,$30,$32,$0A,$0F,$14,$19,$1E,$23,$28,$2D,$32
	db $37,$FF
RaceStream_7505:	; Vol
	db $0F,$0E,$0C,$0A,$08,$06,$04,$02,$00
RaceStream_750E:	; Note
	db $82,$0A,$09,$08,$07,$06,$05,$00,$00,$FF
RaceStream_7518:	; Noise
	db $14,$14,$14,$12,$10,$0E,$0A,$00,$FF
RaceStream_7521:	; Vol
	db $0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0D,$0D,$0D,$0D,$0C,$0C,$0C,$0C
	db $0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$08,$08,$08,$08,$06,$06,$06,$06
	db $04,$04,$04,$04,$03,$03,$03,$03,$02,$02,$02,$02,$00
RaceStream_754E:	; Note
	db $83,$22,$22,$22,$21,$21,$21,$20,$20,$20,$1F,$1F,$1F,$1E,$1E,$1E
	db $1D,$1D,$1D,$1C,$1C,$1C,$1B,$1B,$1B,$1A,$1A,$1A,$19,$19,$19,$18
	db $18,$18,$17,$17,$17,$16,$16,$16,$15,$15,$15,$14,$14,$14,$FF
RaceStream_757D:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$00
RaceStream_7586:	; Note
	db $83,$32,$31,$32,$33,$32,$31,$32,$30,$FF
RaceStream_7590:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$00
RaceStream_7599:	; Note
	db $83,$1E,$1D,$1E,$1F,$1E,$1D,$1E,$1F,$FF
RaceStream_75A3:	; Noise
	db $12,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_75AC:	; Vol
	db $0F,$0F,$0E,$0D,$0C,$0A,$08,$06,$00
RaceStream_75B5:	; Note
	db $81,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_75BF:	; Noise
	db $16,$00,$14,$00,$12,$00,$10,$00,$FF
RaceStream_75C8:	; Vol
	db $01,$01,$02,$02,$03,$03,$04,$04,$05,$05,$06,$06,$07,$07,$08,$08
	db $09,$09,$0A,$0A,$0B,$0B,$0C,$0C,$0D,$0D,$0E,$0E,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F
	db $0F,$0F,$0F,$0F,$0E,$0E,$0D,$0D,$0C,$0C,$0B,$0B,$0A,$0A,$09,$09
	db $08,$08,$07,$07,$06,$06,$05,$05,$04,$04,$03,$03,$02,$02,$01,$01
	db $00
RaceStream_7659:	; Note
	db $83,$0A,$0B,$0C,$0D,$0E,$0F,$10,$11,$12,$13,$14,$15,$16,$17,$18
	db $19,$1A,$1B,$1C,$1D,$1E,$1F,$20,$21,$22,$23,$24,$25,$26,$27,$28
	db $29,$2A,$2B,$2C,$2D,$2E,$2F,$30,$31,$32,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$32,$32,$32,$1E,$1E
	db $1E,$1E,$32,$32,$32,$32,$1E,$1E,$1E,$1E,$32,$31,$30,$2F,$2E,$2D
	db $2C,$2B,$2A,$29,$28,$27,$26,$25,$24,$23,$22,$21,$20,$1F,$1E,$1D
	db $1C,$1B,$1A,$19,$18,$17,$16,$15,$14,$13,$12,$11,$10,$0F,$0E,$0D
	db $0C,$0B,$0A,$FF
RaceStream_76ED:	; Vol
	db $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0E,$0E,$0E,$0E,$0E,$0E,$0E,$0E
	db $0D,$0D,$0D,$0D,$0D,$0D,$0D,$0D,$0C,$0C,$0C,$0C,$0C,$0C,$0C,$0C
	db $0B,$0B,$0B,$0B,$0B,$0B,$0B,$0B,$0A,$0A,$0A,$0A,$0A,$0A,$0A,$0A
	db $08,$08,$08,$08,$08,$08,$08,$08,$06,$06,$06,$06,$06,$06,$06,$06
	db $04,$04,$04,$04,$04,$04,$04,$04,$02,$02,$02,$02,$02,$02,$02,$02
	db $00
RaceStream_773E:	; Note
	db $81,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$1E,$20,$22,$24,$28,$2A,$2C,$2E,$1E,$20,$22,$24,$28,$2A,$2C
	db $2E,$FF
RaceStream_7790:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0F,$0E,$0D,$0C,$0B,$0A,$08,$06
	db $00
RaceStream_77D1:	; Note
	db $83,$28,$28,$28,$28,$20,$20,$20,$20,$82,$28,$28,$28,$28,$20,$20
	db $20,$20,$83,$28,$28,$28,$28,$20,$20,$20,$20,$82,$28,$28,$28,$28
	db $20,$20,$20,$20,$83,$28,$28,$28,$28,$20,$20,$20,$20,$82,$28,$28
	db $28,$28,$20,$20,$20,$20,$83,$28,$28,$28,$28,$20,$20,$20,$20,$82
	db $28,$28,$28,$28,$20,$20,$20,$20,$FF
RaceStream_781A:	; Vol
	db $00,$04,$08,$0C,$0F,$0F,$00
RaceStream_7821:	; Note
	db $00,$00,$00,$00,$00,$00,$FF
RaceStream_7828:	; Noise
	db $14,$13,$12,$11,$00,$00,$FF
RaceStream_782F:	; Vol
	db $07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F,$0F,$0F,$0F,$0F,$00
RaceStream_783D:	; Note
	db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_784B:	; Noise
	db $00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$FF
RaceStream_7859:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$04,$00
RaceStream_7862:	; Note
	db $82,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$FF
RaceStream_786D:	; Vol
	db $05,$05,$05,$05,$05,$05,$05,$05,$00
RaceStream_7876:	; Note
	db $00,$00,$00,$00,$00,$00,$00,$00,$00
RaceStream_787F:	; Noise
	db $14,$00,$13,$00,$12,$00,$11,$00,$FF
RaceStream_7888:	; Vol
	db $0F,$0E,$0D,$0C,$0B,$0A,$08,$06,$0E,$0D,$0C,$0B,$0A,$09,$08,$06
	db $0D,$0C,$0B,$0A,$09,$08,$07,$06,$0C,$0B,$0A,$09,$08,$07,$06,$05
	db $0B,$0A,$09,$08,$07,$06,$05,$04,$08,$07,$07,$06,$06,$05,$04,$03
	db $06,$05,$05,$04,$04,$03,$03,$02,$04,$04,$03,$03,$02,$02,$01,$01
	db $00
RaceStream_78C9:	; Note
	db $83,$20,$20,$20,$20,$2C,$2D,$2E,$2F,$82,$20,$20,$20,$20,$2C,$2D
	db $2E,$2F,$83,$20,$20,$20,$20,$2C,$2D,$2E,$2F,$82,$20,$20,$20,$20
	db $2C,$2D,$2E,$2F,$83,$20,$20,$20,$20,$2C,$2D,$2E,$2F,$82,$20,$20
	db $20,$20,$2C,$2D,$2E,$2F,$83,$20,$20,$20,$20,$2C,$2D,$2E,$2F,$82
	db $20,$20,$20,$20,$2C,$2D,$2E,$2F,$FF
RaceStream_7912:	; Vol
	db $05,$0C,$0D,$0D,$0D,$0D,$0D,$0E,$0F,$05,$0C,$0D,$0D,$0D,$0D,$0D
	db $0D,$0D,$0D,$0D,$0E,$0F,$00
RaceStream_7929:	; Note
	db $81,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$81,$1E,$1E,$1E,$1E,$1E
	db $1E,$1E,$1E,$1E,$1E,$1E,$1E,$1E,$FF
RaceStream_7942:	; Vol
	db $08,$0F,$0F,$0F,$0F,$0F,$0E,$0D,$0C,$0B,$0A,$09,$08,$07,$06,$05
	db $04,$03,$00
RaceStream_7955:	; Note
	db $81,$0A,$0A,$0A,$0B,$0B,$0B,$0C,$0C,$0D,$0D,$0E,$0F,$10,$12,$14
	db $16,$18,$1B,$FF,$08,$08,$07,$06,$05,$04,$02,$01,$00
RaceStream_7972:	; Note
	db $81,$00,$00,$00,$00,$00,$00,$00,$00,$FF
RaceStream_797C:	; Noise
	db $10,$00,$12,$00,$0A,$00,$08,$00,$FF
RaceStream_7985:	; Noise
	db $FF
