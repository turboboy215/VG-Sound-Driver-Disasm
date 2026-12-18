; TOSE Game Boy sound driver: hardware registers, note names and data macros
; (shared by HLR_sound.asm, YC_sound.asm, CS4_sound.asm, KBB_sound.asm)

; ---------------------------------------------------------------- hardware
DEF rNR10 EQU $FF10
DEF rNR11 EQU $FF11
DEF rNR12 EQU $FF12
DEF rNR13 EQU $FF13
DEF rNR14 EQU $FF14
DEF rNR21 EQU $FF16
DEF rNR22 EQU $FF17
DEF rNR23 EQU $FF18
DEF rNR24 EQU $FF19
DEF rNR30 EQU $FF1A
DEF rNR31 EQU $FF1B
DEF rNR32 EQU $FF1C
DEF rNR33 EQU $FF1D
DEF rNR34 EQU $FF1E
DEF rNR41 EQU $FF20
DEF rNR42 EQU $FF21
DEF rNR43 EQU $FF22
DEF rNR44 EQU $FF23
DEF rNR50 EQU $FF24
DEF rNR51 EQU $FF25
DEF rNR52 EQU $FF26
DEF _AUD3WAVERAM EQU $FF30
DEF rROMB0 EQU $2100

; ---------------------------------------------------------------- notes
; event byte: high nibble = octave (0 = C2 ... 5 = C7), low nibble = semitone 0-11
; ($xC-$xF are rests). The wave channel sounds one octave lower.
FOR OCT, 2, 12
    DEF C_{d:OCT} EQU (OCT - 2) * 16 + 0
    DEF Cs{d:OCT} EQU (OCT - 2) * 16 + 1
    DEF D_{d:OCT} EQU (OCT - 2) * 16 + 2
    DEF Ds{d:OCT} EQU (OCT - 2) * 16 + 3
    DEF E_{d:OCT} EQU (OCT - 2) * 16 + 4
    DEF F_{d:OCT} EQU (OCT - 2) * 16 + 5
    DEF Fs{d:OCT} EQU (OCT - 2) * 16 + 6
    DEF G_{d:OCT} EQU (OCT - 2) * 16 + 7
    DEF Gs{d:OCT} EQU (OCT - 2) * 16 + 8
    DEF A_{d:OCT} EQU (OCT - 2) * 16 + 9
    DEF As{d:OCT} EQU (OCT - 2) * 16 + 10
    DEF B_{d:OCT} EQU (OCT - 2) * 16 + 11
ENDR

; ---------------------------------------------------------------- sound table
; sound slot, channel, stream
MACRO sound
    db (\1) * SLOT_SIZE, \2
    dw \3
ENDM

; ---------------------------------------------------------------- streams
; every stream starts with 'stream' (sets the base for jump targets) and a
; 4-byte header; events are 2 bytes, numbered from 0 (the header is steps 0-1)
MACRO stream
    REDEF STREAM_BASE EQU @
ENDM

; header speed, byte1, byte2, byte3
;   speed: ticks every speed+1 frames (KBB: 16-speed ticks per 16 frames)
;   byte1: duty 0-3 (wave channel: version 1 sound length, version 2/3 decay length)
;   byte2: NRx2 with the nibbles swapped: low = volume, high = envelope
;   byte3: NR10 (channel 0), wave number (wave channel, versions 2/3)
MACRO header
    db \1, \2, \3, \4
ENDM

MACRO note      ; note pitch, length (ticks)
    db \1, \2
ENDM
MACRO note_x    ; version 1: note byte outside the period table
    db \1, \2
ENDM
MACRO rest      ; rest length
    db $1F, \1
ENDM
MACRO rest_x    ; rest with another rest byte ($xC-$xF; noise: >= $10 in version 1)
    db \1, \2
ENDM
MACRO noise     ; noise n (0-15), length
    db \1, \2
ENDM
MACRO noise_raw ; noise channel, versions 2/3: event byte $10-$9E is the NR43 value
    db \1, \2
ENDM

MACRO volume    ; volume vol, env  ($A0): NRx2 = vol << 4 | env
    db $A0, ((\2) << 4) | (\1)
ENDM
MACRO sweep     ; $A1: NR10 value
    db $A1, \1
ENDM
MACRO wave      ; KBB, wave channel ($A1): load wave n now
    db $A1, \1
ENDM
MACRO duty      ; $A2: duty 0-3
    db $A2, \1
ENDM
MACRO wave_len  ; version 1, wave channel ($A2): sound length
    db $A2, \1
ENDM
MACRO decay     ; versions 2/3, wave channel ($A2): decay length in frames
    db $A2, \1
ENDM
MACRO vibrato   ; vibrato shape (0-7), delay (version 2/3: delay * 2 ticks)
    db $A3, ((\1) << 4) | (\2)
ENDM
MACRO vibrato_off
    db $A3, $80
ENDM
MACRO vibrato_off_x
    db $A3, \1
ENDM
MACRO pan       ; $A5: NR51 bits for the channel
    db $A5, \1
ENDM
MACRO pan_swap  ; $A5 01: swap the left and right bits
    db $A5, $01
ENDM
MACRO master    ; $A6: NR50
    db $A6, \1
ENDM
MACRO wait      ; versions 2/3 ($A7): hold for n ticks (no new note)
    db $A7, \1
ENDM
MACRO alt_table ; versions 2/3 ($AE): $10 selects the alternate period table
    db $AE, \1
ENDM
MACRO speed     ; $AF: speed
    db $AF, \1
ENDM
MACRO cmd_x     ; any other command byte (ignored by the driver)
    db \1, \2
ENDM

; jumps: target is a step label inside the same stream (or a step number)
MACRO jump_mark ; $B0 00: jump to the loop mark
    db $B0, $00
ENDM
MACRO jump      ; $B0 step: jump
    db $B0, ((\1) - STREAM_BASE) / 2
ENDM
MACRO loop_mark ; $Bn 00: jump back to the loop mark n times (n+1 passes)
    db $B0 | (\1), $00
ENDM
MACRO loop      ; $Bn step: jump to step n times (second counter)
    db $B0 | (\1), ((\2) - STREAM_BASE) / 2
ENDM
MACRO jump_step ; $B0 step (raw step number)
    db $B0, \1
ENDM
MACRO loop_step ; $Bn step (raw step number)
    db $B0 | (\1), \2
ENDM
MACRO envelope  ; $Cn len: soft envelope shape n over len frames
    db $C0 | (\1), \2
ENDM
MACRO vol_up    ; $Dn period: volume +1 every period ticks, n times
    db $D0 | (\1), \2
ENDM
MACRO vol_down  ; $En period: volume -1 every period ticks, n times
    db $E0 | (\1), \2
ENDM
MACRO snd_nop   ; $FE $FE: nothing
    db $FE, $FE
ENDM
MACRO snd_end   ; $FF: end of the stream (version 4 data: with the unused second byte)
    IF _NARG == 0
        db $FF
    ELSE
        db $FF, \1
    ENDC
ENDM

; ---------------------------------------------------------------- version 4 (BRM, STK, GMR)
MACRO mark      ; $FD m: (version 4) loop mark m (m & 15) = the next step
    IF _NARG == 0
        db $FD, $FE
    ELSE
        db $FD, \1
    ENDC
ENDM
MACRO repeat    ; $Bn m: jump back to mark m (m & 15) n times (n + 1 passes)
    db $B0 | (\1), \2
ENDM
MACRO goto_mark ; $B0 $Fm: jump to mark m
    db $B0, \1
ENDM
MACRO set_count ; GMR $B0 $mc: loop counter of mark m = c
    db $B0, ((\1) << 4) | (\2)
ENDM
MACRO vibrato_off4 ; BRM, STK: $A3 $FE
    db $A3, $FE
ENDM
MACRO env_table ; $A8: soft envelope table number
    db $A8, \1
ENDM
MACRO branch_set   ; $A9 x: branch variable = x
    db $A9, \1
ENDM
MACRO branch_inc   ; $A9 $F0: branch variable + 1
    db $A9, $F0
ENDM
MACRO branch_dec   ; $A9 $F1: branch variable - 1
    db $A9, $F1
ENDM
MACRO branch_jump  ; $A9 $FF: jump to entry [branch variable] of the table that follows
    db $A9, $FF
ENDM
MACRO branch_game  ; $A9 $FE: jump to entry [game's branch variable] of the table that follows
    db $A9, $FE
ENDM
MACRO branch_to    ; jump table entry: a step label
    dw ((\1) - STREAM_BASE) / 2
ENDM
MACRO branch_step  ; jump table entry: a raw step number
    dw \1
ENDM

; ---------------------------------------------------------------- Dragon Warrior Monsters (version 3d)
MACRO jump_long      ; $B0 $FC + step word: jump to a step
    db $B0, $FC
    dw ((\1) - STREAM_BASE) / 2
ENDM
MACRO loop_long      ; $Bn $FC + step word: jump to a step n times (counter 2; skips the word when done)
    db $B0 | (\1), $FC
    dw ((\2) - STREAM_BASE) / 2
ENDM
MACRO jump_long_step ; $B0 $FC + raw step number
    db $B0, $FC
    dw \1
ENDM
MACRO loop_long_step ; $Bn $FC + raw step number
    db $B0 | (\1), $FC
    dw \2
ENDM
MACRO loop_mark2     ; $Bn x (x not 0 or $FC): jump back to the loop mark n times, counter 2
    db $B0 | (\1), \2
ENDM
MACRO jump_mark_x    ; $B0 x (x not 0 or $FC): jump to the loop mark
    db $B0, \1
ENDM

; ---------------------------------------------------------------- Metal Gear Solid (version 4m)
MACRO branch_game_inc ; $A9 $F2: game branch variable + 1
    db $A9, $F2
ENDM
MACRO branch_game_dec ; $A9 $F3: game branch variable - 1
    db $A9, $F3
ENDM
MACRO branch_game_set ; $A9 $80 + x: game branch variable = x
    db $A9, $80 + (\1)
ENDM
MACRO echo            ; $AA $nf: echo: the last n ticks of each note at volume * (f + 1) / 16
    db $AA, ((\1) << 4) | (\2)
ENDM
MACRO echo_off        ; $AA $00
    db $AA, $00
ENDM
MACRO echo_off_x      ; $AA $0f (f != 0): echo off
    db $AA, \1
ENDM

; ---------------------------------------------------------------- GB Harobots (version 5)
; events are read by address; loops use the same $FD marks and $Bn bytes as version 4
MACRO sound5          ; sound table entry: info byte, channel byte, stream
    db \1, \2
    dw \3
ENDM
MACRO wave5           ; $A2 n (wave channel): wave n
    db $A2, \1
ENDM
MACRO detune          ; $A3 x: period offset x (0 = off)
    db $A3, \1
ENDM
MACRO random_pitch    ; $A4 x: random note offset on (x != 0) / off
    db $A4, \1
ENDM
MACRO call_sub        ; $A8 n + address: play the part at the address n times ($A9 ends it)
    db $A8, \1
    dw \2
ENDM
MACRO sub_ret         ; $A9: end of the part called by $A8
    IF _NARG == 0
        db $A9, $00
    ELSE
        db $A9, \1
    ENDC
ENDM
MACRO wave_poke       ; $AB x (wave channel): wave RAM bytes 7-9 = x
    db $AB, \1
ENDM
MACRO fade            ; $AD n: fade out, one step every n frames; after 16 steps the sound ends
    db $AD, \1
ENDM
MACRO tempo           ; $AF x: music tempo (subtracted from 75 per length unit each frame)
    db $AF, \1
ENDM
MACRO env_attack      ; $C0 n: attack (NRx2 envelope) at each note, for n frames
    db $C0, \1
ENDM
MACRO env_decay       ; $C1 n: decay (NRx2 envelope) after the attack, for n frames
    db $C1, \1
ENDM
MACRO vib_delay       ; $D0 n: vibrato delay in frames
    db $D0, \1
ENDM
MACRO vib_depth       ; $D1 n: vibrato depth (0 = off)
    db $D1, \1
ENDM
MACRO vib_rate        ; $D2 n: frames per vibrato step
    db $D2, \1
ENDM
