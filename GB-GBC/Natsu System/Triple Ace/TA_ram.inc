; Triple Ace: sound driver RAM

DEF hMusicMask     EQU $FFC3  ; bit n set: music channel n running
DEF hChannels      EQU $FFC4  ; 4 channel records of 8 bytes (CH_* offsets)
DEF hSfxPtr        EQU $FFE4  ; sound effect pointer; high byte 0 = no sound effect
DEF hSfxWait       EQU $FFE6  ; frames to the next sound effect byte (always 1)
DEF hEvent         EQU $FFE7  ; event byte being handled
DEF hSongBase      EQU $FFE9  ; address of the song header (jump offsets are from here)
DEF hDetune        EQU $FFEB  ; detune of the channel being read
DEF SFX_OFS        EQU 24      ; sound effect byte - period index
