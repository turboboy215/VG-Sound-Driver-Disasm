"""Names and comments for the AJG GBA driver in Asterix & Obelix: Bash Them All! (AOBP)."""

NAMES = {
    0x080740D4: 'Pcm_Start', 0x0807423C: 'EnvSeq_Tick', 0x0807427C: 'Arp_Tick',
    0x080742E0: 'Tone_NoteOn', 0x0807434C: 'Hw_WriteChannel', 0x08074800: 'Tone_ExecCmd',
    0x08074AF4: 'Tone_Tick', 0x08074DC8: 'Noise_ResetDrum', 0x08074DF8: 'Noise_TrackTick',
    0x08074F40: 'Noise_DrumTick', 0x08075180: 'Pcm_Tick', 0x080752D8: 'Snd_TickAll',
    0x08075430: 'Snd_Update', 0x0807578C: 'Snd_Pause', 0x08075804: 'Noise_Reset',
    0x0807586C: 'Tone_Reset', 0x080758F0: 'Snd_ResetMusic', 0x080759D4: 'Snd_StopAll',
    0x08075B44: 'Snd_Init', 0x08075C84: 'Pcm_Reset', 0x08075CA8: 'Tone_RunMacro',
    0x08075CCC: 'Order_Next', 0x08075CF8: 'Snd_PlaySong', 0x08075D18: 'Snd_PlaySfx',
    0x08075D24: 'Snd_Resume', 0x08075D3C: 'Pcm_DmaIrqA', 0x08075D84: 'Pcm_DmaIrqB',
    0x08075DCC: 'Snd_EmptyStub1', 0x08075DD0: 'Snd_EmptyStub2', 0x08075DD4: 'Sfx_Dispatch',
    0x08075E04: 'Sfx_StartPcmA', 0x08075E38: 'Sfx_StartPcmB', 0x08075E6C: 'Sfx_StartSq1',
    0x08075E8C: 'Sfx_StartWave', 0x08075EB4: 'Song_Start',
    # jump tables
    0x08074368: 'Hw_ChannelJumpTable', 0x08074820: 'Cmd_JumpTable', 0x08074BBC: 'ToneTick_JumpTable',
    0x08074E6C: 'NoiseTrack_JumpTable', 0x08074FE0: 'Drum_JumpTable', 0x080751F0: 'PcmTick_JumpTable',
    # Hw_WriteChannel cases
    0x08074398: 'Hw_Sq1', 0x0807444C: 'Hw_Sq2', 0x08074508: 'Hw_Wave', 0x08074694: 'Hw_Noise',
    0x08074730: 'Hw_PcmA', 0x0807478A: 'Hw_PcmB', 0x080747F8: 'Hw_Return',
    0x08074614: 'Hw_WaveStream',
    # Tone_ExecCmd cases
    0x080749E2: 'Cmd_D0_Duty50', 0x08074A00: 'Cmd_D1_Duty25', 0x08074A20: 'Cmd_D2_Duty12',
    0x08074A42: 'Cmd_D3_Duty75', 0x08074A64: 'Cmd_D4_ArpOff', 0x08074A84: 'Cmd_D5_Arp',
    0x08074ABC: 'Cmd_D6_ArpInline', 0x0807496A: 'Cmd_D7_Env', 0x0807498A: 'Cmd_D8_EnvSeq',
    0x08074954: 'Cmd_D9_Glide', 0x08074962: 'Cmd_DA_GlideOff', 0x08074900: 'Cmd_DB_Vibrato',
    0x08074940: 'Cmd_DC_VibOff', 0x080748EC: 'Cmd_DD_LegatoOn', 0x080748F4: 'Cmd_DE_LegatoOff',
    0x080748E0: 'Cmd_DF_ChTranspose', 0x080748C2: 'Cmd_E0_PanC', 0x080748CC: 'Cmd_E1_PanL',
    0x080748D6: 'Cmd_E2_PanR', 0x080748B4: 'Cmd_E3_Detune', 0x080749C6: 'Cmd_E4_WaveInline',
    0x080749B2: 'Cmd_E5_RestEnv', 0x08074888: 'Cmd_E9_Speed', 0x08074AEC: 'Cmd_Return',
    # Tone_Tick cases
    0x08074D12: 'TT_CA_Next', 0x08074CCE: 'TT_CB_End', 0x08074CD4: 'TT_CC_InstrN',
    0x08074D04: 'TT_CE_Rest', 0x08074CBE: 'TT_CF_Length', 0x08074D50: 'TT_Cmd',
    0x08074C8C: 'TT_E6_NoteSeq1', 0x08074C62: 'TT_E7_NoteSeq2', 0x08074C38: 'TT_E8_NoteSeq3',
    0x08074D60: 'TT_Effects', 0x08074B1E: 'TT_ReadLoop', 0x08074D58: 'TT_Continue',
    0x08074CB4: 'TT_NoteSeqStart',
    # Noise_TrackTick cases
    0x08074EE6: 'NT_CA_Next', 0x08074EE0: 'NT_CB_End', 0x08074ED0: 'NT_CF_Length',
    0x08074F1A: 'NT_E0_PanC', 0x08074F22: 'NT_E1_PanL', 0x08074F2A: 'NT_E2_PanR',
    0x08074F32: 'NT_Continue', 0x08074F38: 'NT_Return', 0x08074E14: 'NT_ReadLoop',
    # Noise_DrumTick cases
    0x080750F8: 'DT_CB_End', 0x080750E8: 'DT_CF_Length', 0x0807504C: 'DT_D0_Noise15',
    0x08075058: 'DT_D1_Noise7', 0x080750AC: 'DT_D7_Env', 0x080750BE: 'DT_D8_EnvSeq',
    0x0807511C: 'DT_D9_Glide', 0x0807505E: 'DT_DB_Vibrato', 0x0807509C: 'DT_DC_VibOff',
    0x080750FE: 'DT_E0_PanC', 0x08075108: 'DT_E1_PanL', 0x08075112: 'DT_E2_PanR',
    0x080750DC: 'DT_E5_RestEnv', 0x08075126: 'DT_Continue', 0x0807512C: 'DT_Effects',
    0x08074F64: 'DT_ReadLoop',
    # Pcm_Tick cases
    0x0807528C: 'PT_CA_Next', 0x08075280: 'PT_CB_End', 0x08075286: 'PT_CE_Stop',
    0x08075264: 'PT_CF_Length', 0x08075254: 'PT_D0_Hold', 0x080752C0: 'PT_E0_PanC',
    0x080752C4: 'PT_E1_PanL', 0x080752C8: 'PT_E2_PanR', 0x080752CC: 'PT_Continue',
    0x080752D2: 'PT_Return', 0x080751B2: 'PT_ReadLoop',
}

SYMBOLS = {0x08076050: '_call_via_r4', 0x03004C7C: 'gSndRam', 0x0815BE70: 'SongTable',
           0x0815A1FC: 'SfxTable', 0x080775E4: 'SampleTable', 0x08077468: 'PeriodTable-60',
           0x08077568: 'NoiseTable', 0x080775A4: 'WaveVolTable', 0x080775B4: 'Wave_Duty50',
           0x080775C4: 'Wave_Duty25', 0x080775D4: 'Wave_Duty12'}

HEADER = r"""@ ===========================================================================
@  AJG sound driver, GBA version  --  "Sound Driver & Music (C) 2001 Alberto Jose
@  Gonzalez Pedraza"  --  as built into
@      Asterix & Obelix: Bash Them All! (E) (M6)   [AOBP]
@
@  Driver code, ROM 080740D4-08075FFB (Thumb, compiled C: GCC 2.9x-style output,
@  "adds rX, rY, #0" moves, "pop {r0}; bx r0" returns, _call_via_r4).
@  Reassembles byte-identically:  see ajg_ast.mk / romcheck.py.
@  All names are invented; the ROM carries no symbols.
@
@  The driver is a C port of the author's Game Boy driver (version 4, Rage Wars
@  line): it drives the four GB-compatible PSG channels of the GBA with GB
@  period values, plus the two DirectSound FIFOs for 8-bit samples.
@
@  ---- Sound RAM (gSndRam = pointer passed to Snd_Init; the game uses 03001190) --
@   +000  ch0  tone   music  -> SQ1        (Tone, 0x4C bytes each)
@   +04C  ch1  tone   music  -> SQ2
@   +098  ch2  tone   music  -> WAVE
@   +0E4  ch3  tone   sfx    -> SQ1        (overrides ch0 while active)
@   +130  ch4  tone   sfx    -> SQ2        (overrides ch1)
@   +17C  ch5  tone   sfx    -> WAVE       (overrides ch2)
@   +1C8  ch6  noise  music  -> NOISE      (Noise, 0x3C bytes each)
@   +204  ch7  noise  sfx    -> NOISE      (overrides ch6)
@   +240  ch8  pcm    music  -> FIFO A     (Pcm, 0x24 bytes each)
@   +264  ch9  pcm    music  -> FIFO B
@   +288  ch10 pcm    sfx    -> FIFO A     (overrides ch8)
@   +2AC  ch11 pcm    sfx    -> FIFO B     (overrides ch9)
@   +2D0  u8   paused (bit 0: music not ticked)
@   +2D4  u8*  wave-stream pointer (4-bit PCM through CH3, 16 bytes/frame; never set)
@   +2D8  s16  wave-stream bytes left
@   +2DA  u8   NR43 shadow
@   +2DC  u8*  wave currently in wave RAM
@   +2E0  u8   CH3 volume 0-15 (music)    +2E1 u8 its envelope timer
@   +2E2  u8   CH3 volume 0-15 (sfx)      +2E3 u8 its envelope timer
@   +2E4  s32  FIFO A bytes left          +2E8 s32 FIFO B bytes left
@   +2EC  u8*  FIFO A end flag (-> Pcm +00)  +2F0 u8* FIFO B end flag
@   +2F4  u8   speed-up period (cmd E9)   +2F5 u8 speed-up counter
@
@  ---- Tone channel (0x4C) ----
@   +00 u16 flags: b0 arpeggio on, b1 vibrato on, b2 legato (no envelope/arp
@           restart at notes), b6 arpeggio holds absolute notes (E6-E8);
@           high byte = hardware bit (0x100 SQ1, 0x200 SQ2, 0x400 WAVE)
@   +04 u8* stream pointer (0 = channel idle)
@   +08 u8  length (ticks per note)     +09 u8 ticks left
@   +0A u8  note (MIDI-style number, 36 = C2 = period 0x02C)
@   +0C u16 period written to NRx3/NRx4
@   +14 u8* arpeggio pointer  +18 u8 index  +19 s8 arpeggio offset
@   +1A u8  arpeggio rate: lo nibble counter, hi nibble reload
@   +1C s8  glide step  +1D s8 glide accumulator (added to the note)
@   +1E u8  channel transpose (added unsigned: negative values do not work)
@   +20 u32 duty byte for NRx1 (pulse) or wave pointer (CH3)
@   +24 EnvSeq: +24 u8* sequence, +28 idx, +29 static value / time reload,
@           +2A timer, +2B NRx2 value, +2C "write NRx2 + retrigger" flag,
@           +2D NRx2 value used by REST
@   +30 vibrato: +30 delay timer, +31 delay, +32 timer, +33 speed, +34 s8 step,
@           +35 s8 period offset
@   +38 order list pointer, +3C u8 order position
@   +40 u8  NR51 pan bits (0x11 centre, 0x10 left, 0x01 right)
@   +41 s8  detune (added to the period)
@   +44 u8** arpeggio table (song)   +48 u8** instrument table (song)
@
@  ---- Noise channel (0x3C) ----
@   +00 u16 flags: b1 vibrato, b3 7-bit LFSR; high byte 0x800
@   +04 track pointer  +08 length  +09 ticks left
@   +0C u8* drum macro pointer  +10 drum length  +11 drum ticks left
@   +12 u8  noise note (index into NoiseTable)  +13 s8 glide step  +14 s8 accum
@   +18 EnvSeq (as tone +24): +1F NR42 value, +20 write flag, +21 rest value
@   +24 vibrato (as tone +30); NOTE: the output adds +28 (the step), not +29
@   +2C order list  +30 position  +34 pan  +38 u8** drum table (song)
@
@  ---- Pcm channel (0x24) ----
@   +00 u8  "sample finished" flag (set by the DMA IRQ)
@   +02 u16 flags: b5 waiting for the sample to finish; high byte 0x1000/0x2000
@   +04 stream pointer  +08 length  +09 ticks left
@   +10 u8  trigger: sample number 1-127 (cleared once started), 0xFF = stop
@   +14 order list  +18 position  +1C pan  +20 sample table (8-byte entries)
@ ===========================================================================
"""

F = {}   # block comments placed before an address

F[0x080740D4] = """---------------------------------------------------------------------------
void Pcm_Start(int fifo, const SampleHdr *s, u32 timer_reload, u8 pan, Pcm *ch)
  fifo 0 = DirectSound A on Timer 0 / DMA1, 1 = DirectSound B on Timer 1 / DMA2.
  SampleHdr (16 bytes, MP2K-like): +0 0, +4 16384, +8 0, +C size; data at +10.
  Stops the timer and DMA, stores size-16 as the byte counter, remembers
  &ch->finished (cleared), selects L/R output from the pan (0x10 -> L,
  0x11 -> L+R, else R) and resets the FIFO, pushes the first 16 bytes
  into the FIFO by hand, points the DMA at data+16 (FIFO mode, IRQ on),
  then starts the timer with the table's reload value (0xFC00 = 16384 Hz).
---------------------------------------------------------------------------"""
F[0x08074190] = "fifo 1: DirectSound B, Timer 1, DMA2"
F[0x0807423C] = """---------------------------------------------------------------------------
void EnvSeq_Tick(EnvSeq *e)       (tone +24, noise +18)
  A sequence is pairs (NRx2 value, ticks).  When the timer runs out and the
  last duration was not 0: take the next pair, set the write flag.
  A duration of 0 holds the value for good.
---------------------------------------------------------------------------"""
F[0x0807427C] = """---------------------------------------------------------------------------
void Arp_Tick(Tone *ch)
  Every (rate>>4)+1 ticks: next byte.  CB = hold (stays on the last byte),
  CA = back to the start.  Normal arpeggio: byte -> offset (+19).
  Absolute mode (flag b6, from E6-E8): byte -> note (+0A).
---------------------------------------------------------------------------"""
F[0x080742E0] = """---------------------------------------------------------------------------
void Tone_NoteOn(Tone *ch, u8 note)
  Unless legato (b2): restart the envelope sequence (or reload the static
  value), set the NRx2 write flag, arpeggio index 0, arpeggio timer 0,
  glide accumulator 0.
  Always: vibrato delay reloaded, timer = speed/2, offset 0 and the step
  NEGATED (so the first swing alternates direction from note to note).
---------------------------------------------------------------------------"""
F[0x0807434C] = """---------------------------------------------------------------------------
void Hw_WriteChannel(int ch)        ch = 0..11, called once per hardware
  channel per frame by Snd_Update (with the sfx channel if it is active,
  otherwise the music channel).
---------------------------------------------------------------------------"""
F[0x08074398] = """SQ1 (ch0/ch3).  index = note + transpose + arp offset + glide;
period = PeriodTable[index] + vibrato offset + detune, or 0x7FF when the
index is outside 36..107; clamped to 0x7FF.
NR10 = 8 (no sweep), NR11 = duty, NR13 = period low; if the NRx2 flag is
set: NR12 = value and NR14 = high | 0x80 (retrigger), else NR14 = high."""
F[0x0807444C] = "SQ2 (ch1/ch4): as SQ1 without NR10."
F[0x08074508] = """WAVE (ch2/ch5).  Same period.  If no wave stream runs: when the
channel's wave pointer differs from the one in wave RAM, reload it
(NR30 = 0, 16 bytes, NR30 = 0xC0, NR34 = 0x80).  NR33/NR34 = period
(never a retrigger otherwise).  NR32 = WaveVolTable[volume], volume from
the software envelope Snd_Update keeps for ch2 (+2E0) or ch5 (+2E2)."""
F[0x08074614] = """Wave stream (dead in this game: +2D4 is never set).  Plays 16 bytes
(32 4-bit samples) per frame at period 0x3D4 (1963.7 Hz) and full volume."""
F[0x08074694] = """NOISE (ch6/ch7).  i = vibrato STEP (+28) + note + glide, clamped to
-59..59, NR43 = NoiseTable[i] (| 8 for 7-bit); negative i reads the
bytes before the table.  NR43 only when it changed; NR42 + NR44 = 0x80
when the write flag is set."""
F[0x08074730] = """FIFO A (ch8/ch10).  trigger 0xFF: stop Timer 0 and DMA1 and raise the
end flag.  trigger n: Pcm_Start(0, table[n-1]) if the entry exists;
the trigger is then cleared."""
F[0x0807478A] = "FIFO B (ch9/ch11): the same on Timer 1 / DMA2."
F[0x08074800] = """---------------------------------------------------------------------------
void Tone_ExecCmd(Tone *ch, u8 cmd)
  The command set shared by streams and instrument macros (D0-E9);
  arguments are read from ch->stream.  Any other byte does nothing.
  D0-D3: pulse duty 50/25/12.5/75 %; on CH3 a built-in wave instead
  (D0 Wave_Duty50, D1/D3 Wave_Duty25, D2 Wave_Duty12).
---------------------------------------------------------------------------"""
F[0x08074888] = "E9 n: speed-up: one extra tick every n+1 frames (0 = off)."
F[0x0807498A] = """D8 v t v t ... : envelope sequence; the stream skips to the first 0
after the first byte (a value byte of 0 would end the skip early)."""
F[0x08074ABC] = "D6 b.. CA|CB: arpeggio written in the stream (offsets, rate 0)."
F[0x08074AF4] = """---------------------------------------------------------------------------
void Tone_Tick(Tone *ch)
  When the length runs out, read the stream until a byte ends the tick:
    00-7F note (ends the tick)        80-AF length 1-48
    B0-C9 instrument 0-25: run the macro from the song's instrument table
          through Tone_ExecCmd until CB, then continue the stream
    CA next order entry (order end 0 -> channel reset)   CB end of stream
    CC n  instrument n   CD wait (tie)   CE rest   CF n length n
    D0-E5, E9 -> Tone_ExecCmd          E6/E7/E8 note sequence (abs. notes,
          a new note every 1/2/3 ticks, ends at CA = loop / CB = hold)
  Then every tick: envelope sequence, arpeggio, vibrato, glide.
---------------------------------------------------------------------------"""
F[0x08074DC8] = """---------------------------------------------------------------------------
void Noise_ResetDrum(Noise *ch)    before every drum: envelope = 8 (silent,
  write pending), drum pointer/timer, glide cleared, 15-bit noise.
  Vibrato (flag b1, +24..+29) is NOT cleared.
---------------------------------------------------------------------------"""
F[0x08074DF8] = """---------------------------------------------------------------------------
void Noise_TrackTick(Noise *ch)
    00 wait   01-7F drum n (macro drumtable[n-1])   80-AF length
    CA next   CB end   CD/CE wait   CF n length   E0-E2 pan; others ignored
---------------------------------------------------------------------------"""
F[0x08074F40] = """---------------------------------------------------------------------------
void Noise_DrumTick(Noise *ch)     runs the drum macro (+0C):
    00-7F noise note (index into NoiseTable; restarts envelope, vibrato)
    80-AF length  CB end of drum  CD/CE wait  CF n length
    D0 15-bit  D1 7-bit  D7 v env  D8 env sequence  D9 n glide
    DB d,s,p vibrato  DC vibrato off  E0-E2 pan  E5 n rest value
  Then every tick: envelope sequence, vibrato, glide.
---------------------------------------------------------------------------"""
F[0x08075180] = """---------------------------------------------------------------------------
void Pcm_Tick(Pcm *ch)
    00 wait   01-7F play sample n (ends the tick)   80-AF length
    CA next   CB end   CD wait   CE stop sample   CF n length
    D0 hold: the next event waits until the sample has finished
    E0-E2 pan; others ignored
---------------------------------------------------------------------------"""
F[0x080752D8] = """---------------------------------------------------------------------------
void Snd_TickAll(void)
  Music channels (0-2, 8, 9, 6) unless paused, then the sfx channels
  (3, 4, 5, 10, 11, 7).  A channel is ticked while its stream pointer is set;
  the noise drum macro runs while +0C is set.
---------------------------------------------------------------------------"""
F[0x08075430] = """---------------------------------------------------------------------------
void Snd_Update(void)                 API: once per frame (the game calls it
                                      right before waiting for V-Blank)
  1. Snd_TickAll(), plus an extra one every (speed+1) frames when cmd E9 set
     a speed.
  2. Software envelope for CH3 (music ch2, then sfx ch5): when the NRx2 flag
     is set, volume = value >> 4; otherwise every (value & 7) ticks +-1
     (bit 3 = up), 0..15 -- the GB hardware envelope, emulated.
  3. Hw_WriteChannel for SQ1, SQ2, WAVE, NOISE, FIFO A, FIFO B: the sfx
     channel if its stream runs (then the music channel's pending write is
     dropped), otherwise the music channel; collect the pan bits.
  4. NR51 (SOUNDCNT_L high byte) = pan bits.
---------------------------------------------------------------------------"""
F[0x080756E4] = """BUG: this should clear ch6's NR42 flag (+1E8) but clears gSndRam+0x350,
past the end of the sound RAM.  Only reached while a noise sfx plays,
and no sfx in this game uses the noise channel."""
F[0x0807578C] = """---------------------------------------------------------------------------
void Snd_Pause(void)               API: stop ticking the music and silence
  its channels (NRx2 = 8, CH3 volume 0, FIFO A/B stop).  Sfx keep playing.
---------------------------------------------------------------------------"""
F[0x08075804] = "---------------------------------------------------------------------------\nvoid Noise_Reset(Noise *ch)\n---------------------------------------------------------------------------"
F[0x0807586C] = """---------------------------------------------------------------------------
void Tone_Reset(Tone *ch)    keeps the duty/wave (+20) and the song tables
---------------------------------------------------------------------------"""
F[0x080758F0] = """---------------------------------------------------------------------------
void Snd_ResetMusic(void)    reset ch0-2, ch6, ch8, ch9, silence them,
  speed-up off.
---------------------------------------------------------------------------"""
F[0x080759D4] = """---------------------------------------------------------------------------
void Snd_StopAll(void)       API: reset all 12 channels, silence, unpause.
---------------------------------------------------------------------------"""
F[0x08075B44] = """---------------------------------------------------------------------------
void Snd_Init(void *ram)     API: ram = 0x2F8 bytes (the game: 03001190).
  StopAll, hardware bits, default duty 50 % and wave Wave_Duty50, timers and
  DMAs off, SOUNDBIAS resolution 6 bit / 262 kHz, NR52 = 0x8F,
  NR50 = 0x77, SOUNDCNT_H = 0x0E (PSG 100 %, DS A and B 100 %).
---------------------------------------------------------------------------"""
F[0x08075C84] = "---------------------------------------------------------------------------\nvoid Pcm_Reset(Pcm *ch)\n---------------------------------------------------------------------------"
F[0x08075CA8] = """---------------------------------------------------------------------------
void Tone_RunMacro(Tone *ch, u8 *macro)   UNREFERENCED: the same loop is
  written out inline in Tone_Tick.
---------------------------------------------------------------------------"""
F[0x08075CCC] = """---------------------------------------------------------------------------
u8 *Order_Next(OrderPos *o)   next pattern; an entry of 1 is a jump: the next
  word is the new position.  Returns 0 at the end of a one-shot list.
---------------------------------------------------------------------------"""
F[0x08075CF8] = "---------------------------------------------------------------------------\nvoid Snd_PlaySong(int n)      API: unpause, start song n (0-31)\n---------------------------------------------------------------------------"
F[0x08075D18] = "---------------------------------------------------------------------------\nvoid Snd_PlaySfx(int n)       API\n---------------------------------------------------------------------------"
F[0x08075D24] = "---------------------------------------------------------------------------\nvoid Snd_Resume(void)         API: clear the pause bit\n---------------------------------------------------------------------------"
F[0x08075D3C] = """---------------------------------------------------------------------------
void Pcm_DmaIrqA(void)   DMA1 interrupt (one per 16-byte FIFO refill; the
  game's IRQ table at 08019B24 points here).  Counts the bytes down; at the
  end stops Timer 0 / DMA1 and raises the channel's "finished" flag.
---------------------------------------------------------------------------"""
F[0x08075D84] = "---------------------------------------------------------------------------\nvoid Pcm_DmaIrqB(void)   DMA2 interrupt (08019B28), FIFO B\n---------------------------------------------------------------------------"
F[0x08075DCC] = "Two empty functions, unreferenced."
F[0x08075DD4] = """---------------------------------------------------------------------------
void Sfx_Dispatch(int n)   SfxTable[n] = {handler, arg0, arg1}: handler(arg0, arg1)
  (no range check, no priority).
---------------------------------------------------------------------------"""
F[0x08075E04] = """---------------------------------------------------------------------------
Sfx starters (handlers in SfxTable): reset the channel and point it at the
stream.  PCM sfx use the global SampleTable.  No starter exists for SQ2
(ch4) or noise (ch7) sfx.
---------------------------------------------------------------------------"""
F[0x08075EB4] = """---------------------------------------------------------------------------
void Song_Start(int n)
  Song (SongTable[n], n < 32):
    +00 instrument table  +04 drum table  +08 sample table  +0C arpeggio table
    +10 tracks: {u32 order list; u8 channel; pad} ... terminated by 0
  channel 0-5 -> tone, 6-7 -> noise, 8-11 -> pcm.  Each track's channel is
  reset, gets its tables and order list, and starts the first pattern.
---------------------------------------------------------------------------"""

C = {  # inline comments
    0x080740EC: 'pan 0x10 -> L only (2)', 0x080740F2: 'pan 0x11 -> L+R (3), else R (1)',
    0x08074100: 'TM0CNT = 0', 0x08074104: 'DMA1CNT = 0',
    0x0807411A: 'bytes left = size - 16', 0x08074122: 'end-flag pointer',
    0x08074128: 'ch->finished = 0', 0x08074138: 'SOUNDCNT_H: A L/R, timer 0, FIFO A reset',
    0x08074144: 'prefill FIFO A with 16 bytes', 0x08074158: 'DMA1SAD = data + 16',
    0x0807415C: 'DMA1DAD = FIFO A', 0x08074160: 'DMA1CNT_H = 0xF660 (FIFO, 32-bit, repeat, IRQ)',
    0x08074170: 'TM0CNT = reload | enable',
    0x080743BE: 'index outside 36..107?', 0x080743EE: 'clamp to 0x7FF',
    0x0807440A: 'NR10 = 8', 0x08074412: 'NR11 = duty', 0x08074418: 'NR13 = period low',
    0x0807442C: 'NR12 = envelope value',
    0x080744E8: 'NR24 = high | 0x80', 0x080744FE: 'NR24 = high',
    0x080745A6: 'NR30 = 0 (play bank 0, write bank 1)', 0x080745B2: 'wave RAM',
    0x080745BE: 'NR30 = 0xC0 (bank 1, on)', 0x080745C4: 'NR34 = 0x80 (start)',
    0x080745CC: 'NR33', 0x080745D2: 'NR34 (no retrigger)', 0x08074606: 'NR32 = volume code',
    0x080746BA: 'clamp 59', 0x080746C8: 'clamp -59', 0x080746D2: 'NoiseTable[i]',
    0x080746FA: 'NR43 (only when changed)', 0x08074710: 'NR42', 0x08074716: 'NR44 = 0x80',
    0x08074744: 'trigger 0xFF = stop', 0x08074780: 'timer reload from the table',
    0x080747F6: 'trigger done',
    0x08074B26: 'byte < 0x80: note', 0x08074B58: '80-AF: length', 0x08074B6E: 'B0-C9: instrument',
    0x08074B94: 'run the macro', 0x08074B98: '... until CB', 0x08074BA8: 'CA-E8: jump table',
    0x08074C56: 'skip to CA/CB', 0x08074D04: 'CE rest: NRx2 = rest value, sequence paused',
    0x08074D4A: 'order list ended: reset the channel', 0x08074D72: 'arpeggio',
    0x08074DB4: 'glide', 0x0807543E: 'speed-up active?',
    0x08075490: 'ch2 NRx2 written: volume = value >> 4', 0x080754C2: 'envelope step time 0 = static',
    0x080754F6: 'bit 3: up', 0x08075506: 'max 15', 0x0807551C: 'down to 0',
    0x0807577E: 'SOUNDCNT_L high byte (NR51) = pan bits',
    0x08075C3C: 'SOUNDBIAS: 6-bit resolution', 0x08075C42: 'NR52 = 0x8F',
    0x08075C48: 'NR50 = 0x77', 0x08075C4E: 'SOUNDCNT_H low = 0x0E',
    0x08075EC4: 'n < 32', 0x08075EF0: 'tone channel 0-5', 0x08075F40: 'noise channel 6-7',
    0x08075F8E: 'pcm channel 8-11',
}
