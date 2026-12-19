; Aqualife: sound driver RAM

DEF wMusicMask     EQU $DF06  ; bit n set: music channel n running
DEF wChannels      EQU $DF07  ; 4 channel records of 8 bytes (CH_* offsets)
DEF wSfxPtr        EQU $DF27  ; sound effect pointer; high byte 0 = no sound effect
DEF wSfxWait       EQU $DF29  ; frames to the next sound effect byte (always 1)
DEF hEvent         EQU $FFE0  ; event byte being handled
DEF hSongBase      EQU $FFE2  ; address of the song header (jump offsets are from here)
DEF hDetune        EQU $FFE4  ; detune of the channel being read
DEF SFX_OFS        EQU 0      ; sound effect byte - period index
