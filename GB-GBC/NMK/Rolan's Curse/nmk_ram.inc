; NMK sound driver RAM (the same in all three games)
IF !DEF(NMK_RAM_INC)
DEF NMK_RAM_INC EQU 1

; track slot: 8 x 16 bytes. Tracks 0-3 = sound effects on ch1-4, 4-7 = music on ch1-4
DEF TRK_FLAGS   EQU $00   ; 7 active, 6 start, 5 rest, 4 detune, 3 tie, 2 alt-jump, 1 left, 0 right
DEF TRK_FLAGS2  EQU $01   ; 7 pitch envelope, 6 vibrato, 5 load wave, 4 trigger
DEF TRK_DUR     EQU $02   ; frames left of the current note
DEF TRK_PTR     EQU $03   ; stream pointer (2)
DEF TRK_KEY     EQU $05   ; base note
DEF TRK_PERIOD  EQU $06   ; period (2); noise: +6 = NR43 low bits, +7 = noise step
DEF TRK_DUTY    EQU $08   ; NRx1 (wave channel: gate frames)
DEF TRK_WAVE    EQU $09
DEF TRK_VOLUME  EQU $0A   ; volume in the high nibble
DEF TRK_SPEED   EQU $0B   ; 0, 12, 24, 36
DEF TRK_LOOP    EQU $0C
DEF TRK_SP      EQU $0D   ; call stack pointer (2)
DEF TRK_GATE    EQU $0F   ; wave channel gate countdown

; envelope / vibrato slot: 8 bytes
DEF ENV_FLAGS   EQU 0     ; 7 active, 6 restart
DEF ENV_COUNT   EQU 1
DEF ENV_PTR     EQU 2
DEF ENV_INDEX   EQU 4
DEF ENV_VALUE   EQU 5
DEF VIB_HEADER  EQU 6

DEF wTracks      EQU $DC00
DEF wTrack0      EQU $DC00
DEF wTrack1      EQU $DC10
DEF wTrack2      EQU $DC20
DEF wTrack3      EQU $DC30
DEF wTrack4      EQU $DC40
DEF wTrack5      EQU $DC50
DEF wTrack6      EQU $DC60
DEF wTrack7      EQU $DC70
DEF wEnvSlots    EQU $DC80   ; 14 x 8: volume and pitch envelopes (see VolSlotAddrs)
FOR N, 14
	DEF wEnvSlot{d:N} EQU wEnvSlots + 8 * N
ENDR
DEF wVibSlots    EQU $DCF0   ; 8 x 8
FOR N, 8
	DEF wVibSlot{d:N} EQU wVibSlots + 8 * N
ENDR
DEF wCurTrack    EQU $DD30   ; 0-7
DEF wQueueRead   EQU $DD31
DEF wQueueWrite  EQU $DD32
DEF wQueue       EQU $DD33   ; 16 sound ids, $FF = empty
DEF wTranspose   EQU $DD43   ; 8, sign + magnitude
DEF wShadowPtr   EQU $DD4B   ; 2, channel's shadow registers
DEF wCurTrackPtr EQU $DD4D   ; 2
DEF wNewRegs     EQU $DD4F   ; NR10, ch1 NR11-14, ch2 NR21-24, (NR30), ch3 NR31-34, ch4 NR41-44
DEF wNewCh1      EQU $DD50
DEF wNewCh2      EQU $DD54
DEF wNewCh3      EQU $DD59
DEF wNewNR34     EQU $DD5C
DEF wNewCh4      EQU $DD5D
DEF wNR51Acc     EQU $DD62
DEF wUnusedDD63  EQU $DD63
DEF wLastRegs    EQU $DD64   ; values last written, same layout as wNewRegs (+$15)
DEF wLastNR34    EQU $DD71
DEF wStacks      EQU $DD79   ; call stacks, growing down from StackTops ($DD98 + 32 * track)

ENDC
