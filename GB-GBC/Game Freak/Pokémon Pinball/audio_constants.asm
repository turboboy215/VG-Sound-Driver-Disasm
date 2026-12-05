; Sound engine constants (Pokemon Pinball)

DEF TRUE  EQU 1
DEF FALSE EQU 0

; pitch
; FrequencyTable indexes (see audio/engine_data.asm)
	const_def 1
	const C_ ; 1
	const C# ; 2
	const D_ ; 3
	const D# ; 4
	const E_ ; 5
	const F_ ; 6
	const F# ; 7
	const G_ ; 8
	const G# ; 9
	const A_ ; a
	const A# ; b
	const B_ ; c
DEF NUM_NOTES EQU const_value - 1

; channel
; ChannelPointers indexes
	const_def
	const CHAN1 ; 0
	const CHAN2 ; 1
	const CHAN3 ; 2
	const CHAN4 ; 3
DEF NUM_MUSIC_CHANS EQU const_value
	const CHAN5 ; 4
	const CHAN6 ; 5
	const CHAN7 ; 6
	const CHAN8 ; 7
DEF NUM_NOISE_CHANS EQU const_value - NUM_MUSIC_CHANS
DEF NUM_CHANNELS EQU const_value

; channel struct members
; Same order as pokegold's, minus CHANNEL_MUSIC_BANK and two padding bytes,
; plus the note cutoff timer.
rsreset
DEF CHANNEL_MUSIC_ID                    rw ; $00
DEF CHANNEL_FLAGS1                      rb ; $02
DEF CHANNEL_FLAGS2                      rb ; $03
DEF CHANNEL_FLAGS3                      rb ; $04
DEF CHANNEL_MUSIC_ADDRESS               rw ; $05
DEF CHANNEL_LAST_MUSIC_ADDRESS          rw ; $07 return address of sound_call
	RSSET _RS + 2 ; $09-$0a unused
DEF CHANNEL_NOTE_FLAGS                  rb ; $0b
DEF CHANNEL_CONDITION                   rb ; $0c
DEF CHANNEL_DUTY_CYCLE                  rb ; $0d
DEF CHANNEL_VOLUME_ENVELOPE             rb ; $0e
DEF CHANNEL_FREQUENCY                   rw ; $0f
DEF CHANNEL_PITCH                       rb ; $11
DEF CHANNEL_OCTAVE                      rb ; $12
DEF CHANNEL_TRANSPOSITION               rb ; $13
DEF CHANNEL_NOTE_DURATION               rb ; $14 frames left in the current note
DEF CHANNEL_NOTE_DURATION_FRACTION      rb ; $15 (pokegold: CHANNEL_FIELD16)
DEF CHANNEL_LOOP_COUNT                  rb ; $16
DEF CHANNEL_TEMPO                       rw ; $17
DEF CHANNEL_TRACKS                      rb ; $19 rNR51 bits of this channel
DEF CHANNEL_DUTY_CYCLE_PATTERN          rb ; $1a
DEF CHANNEL_VIBRATO_DELAY_COUNT         rb ; $1b
DEF CHANNEL_VIBRATO_DELAY               rb ; $1c
DEF CHANNEL_VIBRATO_EXTENT              rb ; $1d
DEF CHANNEL_VIBRATO_RATE                rb ; $1e
DEF CHANNEL_PITCH_SLIDE_TARGET          rw ; $1f
DEF CHANNEL_PITCH_SLIDE_AMOUNT          rb ; $21
DEF CHANNEL_PITCH_SLIDE_AMOUNT_FRACTION rb ; $22
DEF CHANNEL_PITCH_SLIDE_ACCUMULATOR     rb ; $23 (pokegold: CHANNEL_FIELD25)
DEF CHANNEL_NOTE_CUTOFF_COUNT           rb ; $24 Pinball only
DEF CHANNEL_NOTE_CUTOFF                 rb ; $25 Pinball only
DEF CHANNEL_PITCH_OFFSET                rw ; $26
DEF CHANNEL_NOTE_LENGTH                 rb ; $28
	RSSET _RS + 9 ; $29-$31 unused
DEF CHANNEL_STRUCT_LENGTH EQU _RS
	assert CHANNEL_STRUCT_LENGTH == $32

; Flags1
	const_def
	const SOUND_CHANNEL_ON ; 0
	const SOUND_SUBROUTINE ; 1
	const SOUND_LOOPING    ; 2
	const SOUND_SFX        ; 3
	const SOUND_NOISE      ; 4
	const SOUND_CRY        ; 5

; Flags2
	const_def
	const SOUND_VIBRATO      ; 0
	const SOUND_PITCH_SLIDE  ; 1
	const SOUND_DUTY_LOOP    ; 2
	const SOUND_NOTE_CUTOFF  ; 3 (pokegold: SOUND_UNKN_0B, never read there)
	const SOUND_PITCH_OFFSET ; 4

; Flags3
	const_def
	const SOUND_VIBRATO_DIR     ; 0
	const SOUND_PITCH_SLIDE_DIR ; 1

; NoteFlags (cleared after every UpdateChannels call)
	const_def
	const NOTE_DUTY_OVERRIDE     ; 0
	const NOTE_FREQ_OVERRIDE     ; 1
	const NOTE_ENVELOPE_OVERRIDE ; 2 never set (pokegold: NOTE_UNUSED)
	const NOTE_PITCH_SWEEP       ; 3
	const NOTE_NOISE_SAMPLING    ; 4 note on / retrigger
	const NOTE_REST              ; 5
	const NOTE_VIBRATO_OVERRIDE  ; 6

DEF MAX_VOLUME EQU $77

; wMusicFade
DEF MUSIC_FADE_IN_F EQU 7

; base cries (CryHeaderPointers indexes), same as the gen 1 part of pokegold's CRY_* list
	const_def
	const CRY_NIDORAN_M ; $00
	const CRY_NIDORAN_F ; $01
	const CRY_SLOWPOKE ; $02
	const CRY_KANGASKHAN ; $03
	const CRY_CHARMANDER ; $04
	const CRY_GRIMER ; $05
	const CRY_VOLTORB ; $06
	const CRY_MUK ; $07
	const CRY_ODDISH ; $08
	const CRY_RAICHU ; $09
	const CRY_NIDOQUEEN ; $0a
	const CRY_DIGLETT ; $0b
	const CRY_SEEL ; $0c
	const CRY_DROWZEE ; $0d
	const CRY_PIDGEY ; $0e
	const CRY_BULBASAUR ; $0f
	const CRY_SPEAROW ; $10
	const CRY_RHYDON ; $11
	const CRY_GOLEM ; $12
	const CRY_BLASTOISE ; $13
	const CRY_PIDGEOTTO ; $14
	const CRY_WEEDLE ; $15
	const CRY_CATERPIE ; $16
	const CRY_EKANS ; $17
	const CRY_FEAROW ; $18
	const CRY_CLEFAIRY ; $19
	const CRY_VENONAT ; $1a
	const CRY_LAPRAS ; $1b
	const CRY_METAPOD ; $1c
	const CRY_SQUIRTLE ; $1d
	const CRY_PARAS ; $1e
	const CRY_GROWLITHE ; $1f
	const CRY_KRABBY ; $20
	const CRY_PSYDUCK ; $21
	const CRY_RATTATA ; $22
	const CRY_VILEPLUME ; $23
	const CRY_VULPIX ; $24
	const CRY_WEEPINBELL ; $25
DEF NUM_BASE_CRIES EQU const_value
