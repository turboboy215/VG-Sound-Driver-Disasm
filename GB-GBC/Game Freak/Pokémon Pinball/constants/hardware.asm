; Game Boy hardware registers used by the sound code

DEF MBC5RomBank EQU $2000

DEF rLY     EQU $ff44

DEF rNR10   EQU $ff10 ; channel 1 sweep
DEF rNR11   EQU $ff11 ; channel 1 duty / length
DEF rNR12   EQU $ff12 ; channel 1 volume envelope
DEF rNR13   EQU $ff13 ; channel 1 frequency lo
DEF rNR14   EQU $ff14 ; channel 1 frequency hi / trigger
DEF rNR21   EQU $ff16
DEF rNR22   EQU $ff17
DEF rNR23   EQU $ff18
DEF rNR24   EQU $ff19
DEF rNR30   EQU $ff1a ; channel 3 on/off
DEF rNR31   EQU $ff1b ; channel 3 length
DEF rNR32   EQU $ff1c ; channel 3 output level
DEF rNR33   EQU $ff1d
DEF rNR34   EQU $ff1e
DEF rNR41   EQU $ff20
DEF rNR42   EQU $ff21
DEF rNR43   EQU $ff22
DEF rNR44   EQU $ff23
DEF rNR50   EQU $ff24 ; master volume
DEF rNR51   EQU $ff25 ; panning
DEF rNR52   EQU $ff26 ; sound on/off
DEF rWave_0 EQU $ff30 ; wave pattern RAM ($ff30-$ff3f)

; HRAM / WRAM of the game itself (outside the sound engine)
DEF hLoadedROMBank      EQU $fff8
DEF wStageSong          EQU $d7bf ; last song id started via PlaySong
DEF wStageSongBank      EQU $d7c0 ; ... and its bank
DEF wSFXTimer           EQU $d814 ; frames (x4) during which only higher-priority sfx may play
DEF wSFXTimerCounter    EQU $d815
DEF wSavedWavePattern   EQU $d85f ; 16 bytes, used by the Pikachu PCM player
DEF wCurrentSongBank    EQU $d86f ; which engine copy ($0f-$13) is active
