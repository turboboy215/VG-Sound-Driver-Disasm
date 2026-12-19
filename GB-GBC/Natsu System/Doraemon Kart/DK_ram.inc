; Doraemon Kart: sound driver RAM

DEF wMusicMask     EQU $CBC0  ; bit n set: music channel n running
DEF wChannels      EQU $CBC1  ; 4 channel records of 8 bytes (CH_* offsets)
DEF wSfxPtr        EQU $CBE1  ; sound effect pointer; high byte 0 = no sound effect
DEF wSfxWait       EQU $CBE3  ; frames to the next sound effect byte (always 1)
DEF hEvent         EQU $FFDE  ; event byte being handled
DEF hSongBase      EQU $FFE0  ; address of the song header (jump offsets are from here)
DEF hDetune        EQU $FFE2  ; detune of the channel being read
DEF SFX_OFS        EQU 0      ; sound effect byte - period index
