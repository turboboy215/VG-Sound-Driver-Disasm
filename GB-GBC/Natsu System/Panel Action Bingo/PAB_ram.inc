; Panel Action Bingo: sound driver RAM

DEF wMusicMask     EQU $C165  ; bit n set: music channel n running
DEF wChannels      EQU $C166  ; 4 channel records of 16 bytes (CH_* offsets)
DEF wSfxPtr        EQU $C1A6  ; sound effect pointer; high byte 0 = no sound effect
DEF wSfxWait       EQU $C1A8  ; frames to the next sound effect byte (always 1)
DEF wTempo         EQU $C1A9  ; tempo byte x 2 (16 bits), subtracted every update
DEF hRomBank       EQU $FFAE  ; game variable: the mapped ROM bank
DEF hEvent         EQU $FFAF  ; event byte being handled (also the old wait counter)
DEF hSongBase      EQU $FFB1  ; address of the song header (jump offsets are from here)
DEF hDetune        EQU $FFB3  ; detune of the channel being read
DEF SFX_OFS        EQU 24      ; sound effect byte - period index
