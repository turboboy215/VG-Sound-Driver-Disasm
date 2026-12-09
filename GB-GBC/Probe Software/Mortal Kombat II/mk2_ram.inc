; RAM used by the Probe sound driver, Mortal Kombat II (U)

DEF wMusicVolume     EQU $DEF0 ; master volume for music tracks (init $BF)
DEF wSfxVolume       EQU $DEF1 ; master volume for sound-effect tracks (init $FF)
DEF wSoundOn         EQU $DEF2 ; 1 = sequencer runs; 0 = paused (SoundPause toggles)
DEF wStartFlags      EQU $DEF3 ; flags given to started tracks: $10 = music, 0 = sfx
DEF wPitchBend       EQU $DEF4 ; 8 words, one per track id ($FD)
DEF wTempo           EQU $DF04
DEF wTempoAcc        EQU $DF06
DEF wTempo2          EQU $DF08
DEF wTempo2Acc       EQU $DF0A
DEF wCh1Velocity     EQU $DF0C
DEF wCh1State        EQU $DF0D ; bit 0-2: phase
DEF wCh1Priority     EQU $DF0E
DEF wCh1Owner        EQU $DF0F
DEF wCh1Program      EQU $DF10
DEF wCh1Level        EQU $DF11 ; envelope 0-255
DEF wCh1LastVol      EQU $DF12 ; last volume written
DEF wCh1Lfo          EQU $DF13
DEF wCh1LfoTimer     EQU $DF14
DEF wCh1Gate         EQU $DF15 ; counts up to 0 (ticks)
DEF wCh1Pitch        EQU $DF17
DEF wCh2Velocity     EQU $DF19
DEF wCh2State        EQU $DF1A ; bit 0-2: phase
DEF wCh2Priority     EQU $DF1B
DEF wCh2Owner        EQU $DF1C
DEF wCh2Program      EQU $DF1D
DEF wCh2Level        EQU $DF1E ; envelope 0-255
DEF wCh2LastVol      EQU $DF1F ; last volume written
DEF wCh2Lfo          EQU $DF20
DEF wCh2LfoTimer     EQU $DF21
DEF wCh2Gate         EQU $DF22 ; counts up to 0 (ticks)
DEF wCh2Pitch        EQU $DF24
DEF wCh3Velocity     EQU $DF27
DEF wCh3State        EQU $DF28 ; bit 0-2: phase
DEF wCh3Priority     EQU $DF29
DEF wCh3Owner        EQU $DF2A
DEF wCh3Program      EQU $DF2B
DEF wCh3Level        EQU $DF2C ; envelope 0-255
DEF wCh3LastVol      EQU $DF2D ; last volume written
DEF wCh3Lfo          EQU $DF2E
DEF wCh3LfoTimer     EQU $DF2F
DEF wCh3Gate         EQU $DF30 ; counts up to 0 (ticks)
DEF wCh3Pitch        EQU $DF32
DEF wCh3Wave         EQU $DF26
DEF wCh4Timer        EQU $DF34 ; frames until noise is cut
DEF wCh4Priority     EQU $DF35
DEF wCh4Owner        EQU $DF36

; 8 track slots of $19 bytes
DEF wTrack0 EQU $DF37
DEF wTrack1 EQU $DF50
DEF wTrack2 EQU $DF69
DEF wTrack3 EQU $DF82
DEF wTrack4 EQU $DF9B
DEF wTrack5 EQU $DFB4
DEF wTrack6 EQU $DFCD
DEF wTrack7 EQU $DFE6

DEF TRK_FLAGS    EQU 0
DEF TRK_PROGRAM  EQU 1
DEF TRK_PRIORITY EQU 2
DEF TRK_ID       EQU 3
DEF TRK_UNUSED   EQU 4
DEF TRK_TIMER    EQU 5
DEF TRK_PTR      EQU 7
DEF TRK_GATE     EQU 9
DEF TRK_SP       EQU 11
DEF TRK_STACK    EQU 13 ; loop stack, 4 entries of 3 bytes (count, address)

; HRAM work variables (current track while it is processed)
DEF hTrkFlags        EQU $FF8A
DEF hTrkProgram      EQU $FF8B
DEF hTrkId           EQU $FF8C
DEF hTrkPriority     EQU $FF8D
DEF hNote            EQU $FF8F
DEF hVelocity        EQU $FF90
DEF hGate            EQU $FF91
