; Triple Ace (bank 7 copy, unused): sound driver RAM

DEF hMusicMask     EQU $FFC1  ; bit n set: music channel n running
DEF hChannels      EQU $FFC2  ; 4 channel records of 8 bytes (CH_* offsets)
DEF hSfxPtr        EQU $FFE2  ; sound effect pointer; high byte 0 = no sound effect
DEF hSfxWait       EQU $FFE4  ; frames to the next sound effect byte (always 1)
DEF hEvent         EQU $FFE5  ; event byte being handled
DEF hSongBase      EQU $FFE7  ; address of the song header (jump offsets are from here)
DEF hDetune        EQU $FFE9  ; detune of the channel being read
DEF SFX_OFS        EQU 24      ; sound effect byte - period index
