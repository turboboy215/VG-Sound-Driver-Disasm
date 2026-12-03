; Gourley sound driver: shared definitions (RGBDS 0.9)
; All Star Tennis 2000 / Babe and Friends (GBC)

; ---- sound and timer registers ----
DEF rSB    EQU $FF01
DEF rSC    EQU $FF02
DEF rTMA   EQU $FF06
DEF rTAC   EQU $FF07
DEF rIF    EQU $FF0F
DEF rNR10  EQU $FF10
DEF rNR11  EQU $FF11
DEF rNR12  EQU $FF12
DEF rNR13  EQU $FF13
DEF rNR14  EQU $FF14
DEF rNR21  EQU $FF16
DEF rNR22  EQU $FF17
DEF rNR23  EQU $FF18
DEF rNR24  EQU $FF19
DEF rNR30  EQU $FF1A
DEF rNR31  EQU $FF1B
DEF rNR32  EQU $FF1C
DEF rNR33  EQU $FF1D
DEF rNR34  EQU $FF1E
DEF rNR41  EQU $FF20
DEF rNR42  EQU $FF21
DEF rNR43  EQU $FF22
DEF rNR44  EQU $FF23
DEF rNR50  EQU $FF24
DEF rNR51  EQU $FF25
DEF rNR52  EQU $FF26
DEF rWAVE  EQU $FF30
DEF rLCDC  EQU $FF40
DEF rSTAT  EQU $FF41
DEF rKEY1  EQU $FF4D
DEF rIE    EQU $FFFF

; ---- note numbers (index into the frequency tables) ----
; Pulse channels: note 0 = C2 (65.4 Hz). The wave channel sounds an octave lower.
; $48 is not a pitch: its table entry is period $7FF (inaudible), and the drivers use it as a rest.
DEF NOTE_REST EQU $48
FOR OCT, 2, 8
DEF C_{d:OCT} EQU (OCT - 2) * 12 + 0
DEF Cs{d:OCT} EQU (OCT - 2) * 12 + 1
DEF D_{d:OCT} EQU (OCT - 2) * 12 + 2
DEF Ds{d:OCT} EQU (OCT - 2) * 12 + 3
DEF E_{d:OCT} EQU (OCT - 2) * 12 + 4
DEF F_{d:OCT} EQU (OCT - 2) * 12 + 5
DEF Fs{d:OCT} EQU (OCT - 2) * 12 + 6
DEF G_{d:OCT} EQU (OCT - 2) * 12 + 7
DEF Gs{d:OCT} EQU (OCT - 2) * 12 + 8
DEF A_{d:OCT} EQU (OCT - 2) * 12 + 9
DEF As{d:OCT} EQU (OCT - 2) * 12 + 10
DEF B_{d:OCT} EQU (OCT - 2) * 12 + 11
ENDR

; ---- music stream data ----
; A stream is one start byte (the first event's delay, in frames - 1), then 3-byte events:
;   type, value, length.  Every event lasts length + 1 frames (commands too).
MACRO snd_delay   ; first byte of a stream: initial wait = \1 + 1 frames
    db \1
ENDM
MACRO snd_note    ; type 0: note \1, then wait
    db 0, \1, \2
ENDM
MACRO snd_rest    ; type 0 with note $48
    db 0, NOTE_REST, \1
ENDM
MACRO snd_drum    ; type 0 on the drum stream: \1 = drum number
    db 0, \1, \2
ENDM
MACRO snd_duty    ; type 1: NRx1 (duty / length)
    db 1, \1, \2
ENDM
MACRO snd_env     ; type 2: envelope (see the documentation: the two drivers differ)
    db 2, \1, \2
ENDM
MACRO snd_sweep   ; type 3: NR10 (channel 1 only)
    db 3, \1, \2
ENDM
MACRO snd_wait    ; type $0A: not a command; the drivers only wait \2 + 1 frames
    db $0A, \1, \2
ENDM
MACRO snd_end     ; type 4: channel off. Its length byte is the next stream's snd_delay
    db 4, \1
ENDM
