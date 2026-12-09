; RAM used by the Probe sound driver, The Pagemaster (E)

DEF wMusicVolume     EQU $DEF0 ; master volume for music tracks (init $BF)
DEF wSfxVolume       EQU $DEF1 ; master volume for sound-effect tracks (init $FF)
DEF wSoundOn         EQU $DEF2 ; 1 = sequencer runs; 0 = paused (SoundPause toggles)
DEF wStartFlags      EQU $DEF3 ; flags given to started tracks: $10 = music, 0 = sfx
DEF wTempo           EQU $DEF4 ; ticks per frame * 256 (TempoFromBpm)
DEF wTempoAcc        EQU $DEF6 ; accumulator; high byte = ticks to run this frame
DEF wTempo2          EQU $DEF8 ; second tempo (tracks with flag bit 1, init 255 BPM)
DEF wTempo2Acc       EQU $DEFA
DEF wCh1Priority     EQU $DEFC
DEF wCh1Owner        EQU $DEFD ; track id
DEF wCh1Gate         EQU $DEFE ; counts up to 0 (frames)
DEF wCh1State        EQU $DF00 ; 0 off, 1 release, 2 hold, 3 attack
DEF wCh1Timer        EQU $DF01
DEF wCh1Volume       EQU $DF02
DEF wCh1Attack       EQU $DF03
DEF wCh1Target       EQU $DF04 ; peak volume
DEF wCh1Envelope     EQU $DF05 ; instrument byte 2
DEF wCh1Pitch        EQU $DF06 ; fraction, note
DEF wCh1Lfo          EQU $DF08
DEF wCh1LfoTimer     EQU $DF09
DEF wCh1PeriodHi     EQU $DF0A
DEF wCh2Priority     EQU $DF0B
DEF wCh2Owner        EQU $DF0C ; track id
DEF wCh2Gate         EQU $DF0D ; counts up to 0 (frames)
DEF wCh2State        EQU $DF0F ; 0 off, 1 release, 2 hold, 3 attack
DEF wCh2Timer        EQU $DF10
DEF wCh2Volume       EQU $DF11
DEF wCh2Attack       EQU $DF12
DEF wCh2Target       EQU $DF13 ; peak volume
DEF wCh2Envelope     EQU $DF14 ; instrument byte 2
DEF wCh2Pitch        EQU $DF15 ; fraction, note
DEF wCh2Lfo          EQU $DF17
DEF wCh2LfoTimer     EQU $DF18
DEF wCh2PeriodHi     EQU $DF19
DEF wCh3Priority     EQU $DF1B
DEF wCh3Owner        EQU $DF1C
DEF wCh3Gate         EQU $DF1D
DEF wCh3State        EQU $DF1F
DEF wCh3Timer        EQU $DF20
DEF wCh3Volume       EQU $DF21
DEF wCh3Attack       EQU $DF22
DEF wCh3Target       EQU $DF23
DEF wCh3Unused       EQU $DF24 ; never used
DEF wCh3Envelope     EQU $DF25
DEF wCh3Pitch        EQU $DF26
DEF wCh3Lfo          EQU $DF28
DEF wCh3LfoTimer     EQU $DF29
DEF wCh3Wave         EQU $DF2A ; instrument byte 3 last loaded
DEF wCh4Priority     EQU $DF2B
DEF wCh4Owner        EQU $DF2C ; never written (bug), stays 0
DEF wCh4Gate         EQU $DF2D
DEF wCh4State        EQU $DF2F
DEF wCh4Timer        EQU $DF30
DEF wCh4Volume       EQU $DF31
DEF wCh4Attack       EQU $DF32
DEF wCh4Target       EQU $DF33
DEF wCh4Envelope     EQU $DF34

; 8 track slots of $18 bytes
DEF wTrack0 EQU $DF35
DEF wTrack1 EQU $DF4D
DEF wTrack2 EQU $DF65
DEF wTrack3 EQU $DF7D
DEF wTrack4 EQU $DF95
DEF wTrack5 EQU $DFAD
DEF wTrack6 EQU $DFC5
DEF wTrack7 EQU $DFDD

DEF TRK_FLAGS    EQU 0
DEF TRK_PROGRAM  EQU 1
DEF TRK_PRIORITY EQU 2
DEF TRK_ID       EQU 3
DEF TRK_TIMER    EQU 4
DEF TRK_PTR      EQU 6
DEF TRK_GATE     EQU 8
DEF TRK_SP       EQU 10
DEF TRK_STACK    EQU 12 ; loop stack, 4 entries of 3 bytes (count, address)

; HRAM work variables (current track while it is processed)
DEF hTrkFlags        EQU $FF8A
DEF hTrkProgram      EQU $FF8B
DEF hTrkId           EQU $FF8C
DEF hTrkPriority     EQU $FF8D
DEF hNote            EQU $FF8F
DEF hVelocity        EQU $FF90
DEF hGate            EQU $FF91
