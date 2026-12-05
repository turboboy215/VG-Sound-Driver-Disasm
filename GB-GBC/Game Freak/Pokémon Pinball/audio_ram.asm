; Sound engine RAM ($dd00-$deaf in WRAM bank 1)

SECTION "Audio RAM", WRAMX[$dd00], BANK[1]

wMusicPlaying:: db ; nonzero: _UpdateSound runs

wAudio::
wChannel1::
wChannel1MusicId:: dw
wChannel1Flags1:: db
wChannel1Flags2:: db
wChannel1Flags3:: db
wChannel1MusicAddress:: dw
wChannel1LastMusicAddress:: dw
	ds 2
wChannel1NoteFlags:: db
wChannel1Condition:: db
wChannel1DutyCycle:: db
wChannel1VolumeEnvelope:: db
wChannel1Frequency:: dw
wChannel1Pitch:: db
wChannel1Octave:: db
wChannel1Transposition:: db
wChannel1NoteDuration:: db
wChannel1NoteDurationFraction:: db
wChannel1LoopCount:: db
wChannel1Tempo:: dw
wChannel1Tracks:: db
wChannel1DutyCyclePattern:: db
wChannel1VibratoDelayCount:: db
wChannel1VibratoDelay:: db
wChannel1VibratoExtent:: db
wChannel1VibratoRate:: db
wChannel1PitchSlideTarget:: dw
wChannel1PitchSlideAmount:: db
wChannel1PitchSlideAmountFraction:: db
wChannel1PitchSlideAccumulator:: db
wChannel1NoteCutoffCount:: db
wChannel1NoteCutoff:: db
wChannel1PitchOffset:: dw
wChannel1NoteLength:: db
	ds 9

wChannel2::
wChannel2MusicId:: dw
wChannel2Flags1:: db
wChannel2Flags2:: db
wChannel2Flags3:: db
wChannel2MusicAddress:: dw
wChannel2LastMusicAddress:: dw
	ds 2
wChannel2NoteFlags:: db
wChannel2Condition:: db
wChannel2DutyCycle:: db
wChannel2VolumeEnvelope:: db
wChannel2Frequency:: dw
wChannel2Pitch:: db
wChannel2Octave:: db
wChannel2Transposition:: db
wChannel2NoteDuration:: db
wChannel2NoteDurationFraction:: db
wChannel2LoopCount:: db
wChannel2Tempo:: dw
wChannel2Tracks:: db
wChannel2DutyCyclePattern:: db
wChannel2VibratoDelayCount:: db
wChannel2VibratoDelay:: db
wChannel2VibratoExtent:: db
wChannel2VibratoRate:: db
wChannel2PitchSlideTarget:: dw
wChannel2PitchSlideAmount:: db
wChannel2PitchSlideAmountFraction:: db
wChannel2PitchSlideAccumulator:: db
wChannel2NoteCutoffCount:: db
wChannel2NoteCutoff:: db
wChannel2PitchOffset:: dw
wChannel2NoteLength:: db
	ds 9

wChannel3::
wChannel3MusicId:: dw
wChannel3Flags1:: db
wChannel3Flags2:: db
wChannel3Flags3:: db
wChannel3MusicAddress:: dw
wChannel3LastMusicAddress:: dw
	ds 2
wChannel3NoteFlags:: db
wChannel3Condition:: db
wChannel3DutyCycle:: db
wChannel3VolumeEnvelope:: db
wChannel3Frequency:: dw
wChannel3Pitch:: db
wChannel3Octave:: db
wChannel3Transposition:: db
wChannel3NoteDuration:: db
wChannel3NoteDurationFraction:: db
wChannel3LoopCount:: db
wChannel3Tempo:: dw
wChannel3Tracks:: db
wChannel3DutyCyclePattern:: db
wChannel3VibratoDelayCount:: db
wChannel3VibratoDelay:: db
wChannel3VibratoExtent:: db
wChannel3VibratoRate:: db
wChannel3PitchSlideTarget:: dw
wChannel3PitchSlideAmount:: db
wChannel3PitchSlideAmountFraction:: db
wChannel3PitchSlideAccumulator:: db
wChannel3NoteCutoffCount:: db
wChannel3NoteCutoff:: db
wChannel3PitchOffset:: dw
wChannel3NoteLength:: db
	ds 9

wChannel4::
wChannel4MusicId:: dw
wChannel4Flags1:: db
wChannel4Flags2:: db
wChannel4Flags3:: db
wChannel4MusicAddress:: dw
wChannel4LastMusicAddress:: dw
	ds 2
wChannel4NoteFlags:: db
wChannel4Condition:: db
wChannel4DutyCycle:: db
wChannel4VolumeEnvelope:: db
wChannel4Frequency:: dw
wChannel4Pitch:: db
wChannel4Octave:: db
wChannel4Transposition:: db
wChannel4NoteDuration:: db
wChannel4NoteDurationFraction:: db
wChannel4LoopCount:: db
wChannel4Tempo:: dw
wChannel4Tracks:: db
wChannel4DutyCyclePattern:: db
wChannel4VibratoDelayCount:: db
wChannel4VibratoDelay:: db
wChannel4VibratoExtent:: db
wChannel4VibratoRate:: db
wChannel4PitchSlideTarget:: dw
wChannel4PitchSlideAmount:: db
wChannel4PitchSlideAmountFraction:: db
wChannel4PitchSlideAccumulator:: db
wChannel4NoteCutoffCount:: db
wChannel4NoteCutoff:: db
wChannel4PitchOffset:: dw
wChannel4NoteLength:: db
	ds 9

wChannel5::
wChannel5MusicId:: dw
wChannel5Flags1:: db
wChannel5Flags2:: db
wChannel5Flags3:: db
wChannel5MusicAddress:: dw
wChannel5LastMusicAddress:: dw
	ds 2
wChannel5NoteFlags:: db
wChannel5Condition:: db
wChannel5DutyCycle:: db
wChannel5VolumeEnvelope:: db
wChannel5Frequency:: dw
wChannel5Pitch:: db
wChannel5Octave:: db
wChannel5Transposition:: db
wChannel5NoteDuration:: db
wChannel5NoteDurationFraction:: db
wChannel5LoopCount:: db
wChannel5Tempo:: dw
wChannel5Tracks:: db
wChannel5DutyCyclePattern:: db
wChannel5VibratoDelayCount:: db
wChannel5VibratoDelay:: db
wChannel5VibratoExtent:: db
wChannel5VibratoRate:: db
wChannel5PitchSlideTarget:: dw
wChannel5PitchSlideAmount:: db
wChannel5PitchSlideAmountFraction:: db
wChannel5PitchSlideAccumulator:: db
wChannel5NoteCutoffCount:: db
wChannel5NoteCutoff:: db
wChannel5PitchOffset:: dw
wChannel5NoteLength:: db
	ds 9

wChannel6::
wChannel6MusicId:: dw
wChannel6Flags1:: db
wChannel6Flags2:: db
wChannel6Flags3:: db
wChannel6MusicAddress:: dw
wChannel6LastMusicAddress:: dw
	ds 2
wChannel6NoteFlags:: db
wChannel6Condition:: db
wChannel6DutyCycle:: db
wChannel6VolumeEnvelope:: db
wChannel6Frequency:: dw
wChannel6Pitch:: db
wChannel6Octave:: db
wChannel6Transposition:: db
wChannel6NoteDuration:: db
wChannel6NoteDurationFraction:: db
wChannel6LoopCount:: db
wChannel6Tempo:: dw
wChannel6Tracks:: db
wChannel6DutyCyclePattern:: db
wChannel6VibratoDelayCount:: db
wChannel6VibratoDelay:: db
wChannel6VibratoExtent:: db
wChannel6VibratoRate:: db
wChannel6PitchSlideTarget:: dw
wChannel6PitchSlideAmount:: db
wChannel6PitchSlideAmountFraction:: db
wChannel6PitchSlideAccumulator:: db
wChannel6NoteCutoffCount:: db
wChannel6NoteCutoff:: db
wChannel6PitchOffset:: dw
wChannel6NoteLength:: db
	ds 9

wChannel7::
wChannel7MusicId:: dw
wChannel7Flags1:: db
wChannel7Flags2:: db
wChannel7Flags3:: db
wChannel7MusicAddress:: dw
wChannel7LastMusicAddress:: dw
	ds 2
wChannel7NoteFlags:: db
wChannel7Condition:: db
wChannel7DutyCycle:: db
wChannel7VolumeEnvelope:: db
wChannel7Frequency:: dw
wChannel7Pitch:: db
wChannel7Octave:: db
wChannel7Transposition:: db
wChannel7NoteDuration:: db
wChannel7NoteDurationFraction:: db
wChannel7LoopCount:: db
wChannel7Tempo:: dw
wChannel7Tracks:: db
wChannel7DutyCyclePattern:: db
wChannel7VibratoDelayCount:: db
wChannel7VibratoDelay:: db
wChannel7VibratoExtent:: db
wChannel7VibratoRate:: db
wChannel7PitchSlideTarget:: dw
wChannel7PitchSlideAmount:: db
wChannel7PitchSlideAmountFraction:: db
wChannel7PitchSlideAccumulator:: db
wChannel7NoteCutoffCount:: db
wChannel7NoteCutoff:: db
wChannel7PitchOffset:: dw
wChannel7NoteLength:: db
	ds 9

wChannel8::
wChannel8MusicId:: dw
wChannel8Flags1:: db
wChannel8Flags2:: db
wChannel8Flags3:: db
wChannel8MusicAddress:: dw
wChannel8LastMusicAddress:: dw
	ds 2
wChannel8NoteFlags:: db
wChannel8Condition:: db
wChannel8DutyCycle:: db
wChannel8VolumeEnvelope:: db
wChannel8Frequency:: dw
wChannel8Pitch:: db
wChannel8Octave:: db
wChannel8Transposition:: db
wChannel8NoteDuration:: db
wChannel8NoteDurationFraction:: db
wChannel8LoopCount:: db
wChannel8Tempo:: dw
wChannel8Tracks:: db
wChannel8DutyCyclePattern:: db
wChannel8VibratoDelayCount:: db
wChannel8VibratoDelay:: db
wChannel8VibratoExtent:: db
wChannel8VibratoRate:: db
wChannel8PitchSlideTarget:: dw
wChannel8PitchSlideAmount:: db
wChannel8PitchSlideAmountFraction:: db
wChannel8PitchSlideAccumulator:: db
wChannel8NoteCutoffCount:: db
wChannel8NoteCutoff:: db
wChannel8PitchOffset:: dw
wChannel8NoteLength:: db
	ds 9

wCurTrackDuty:: db
wCurTrackVolumeEnvelope:: db
wCurTrackFrequency:: dw
wCurNoteDuration:: db ; pitch_slide duration (pokegold has an unused byte before this)
wCurMusicByte:: db
wCurChannel:: db ; channel being processed by _UpdateSound
wVolume:: db ; rNR50
wSoundOutput:: db ; rNR51
wPitchSweep:: db ; rNR10
wMusicID:: dw ; song/sfx/cry id being loaded (copied into CHANNEL_MUSIC_ID)
wNoiseSampleAddress:: dw
wNoiseSampleDelay:: db
	ds 1 ; $dea0 unused
wMusicNoiseSampleSet:: db ; drumkit selected by toggle_noise
wMusicFade:: db ; bit 7: fade in; bits 0-6: frames per volume step
wMusicFadeCount:: db
wMusicFadeID:: dw ; song started when a fade-out ends
	ds 2 ; $dea6 unused
wCryPitch:: dw ; copied to CHANNEL_PITCH_OFFSET of every cry channel
wCryLength:: dw ; copied to CHANNEL_TEMPO of the cry channels 5-7
wLastVolume:: db ; wVolume saved while a cry plays
wSFXPriority:: db ; nonzero: music channels rest while sfx channels play (set by cries)
wLoadingChannel:: db ; channel id read by LoadChannel (pokegold reuses wCurChannel)
	ds 1 ; $deaf unused

wAudioEnd::
