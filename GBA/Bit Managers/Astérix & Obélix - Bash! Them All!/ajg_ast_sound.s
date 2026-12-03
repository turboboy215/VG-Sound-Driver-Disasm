@ ===========================================================================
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

	.syntax unified
	.thumb

	.global gSndRam, SongTable, SfxTable, _call_via_r4
	.equ gSndRam, 0x03004C7C            @ u8 *: set by Snd_Init

	.section .ajgtext, "ax"
	.balign 4

@ ---------------------------------------------------------------------------
@ void Pcm_Start(int fifo, const SampleHdr *s, u32 timer_reload, u8 pan, Pcm *ch)
@   fifo 0 = DirectSound A on Timer 0 / DMA1, 1 = DirectSound B on Timer 1 / DMA2.
@   SampleHdr (16 bytes, MP2K-like): +0 0, +4 16384, +8 0, +C size; data at +10.
@   Stops the timer and DMA, stores size-16 as the byte counter, remembers
@   &ch->finished (cleared), selects L/R output from the pan (0x10 -> L,
@   0x11 -> L+R, else R) and resets the FIFO, pushes the first 16 bytes
@   into the FIFO by hand, points the DMA at data+16 (FIFO mode, IRQ on),
@   then starts the timer with the table's reload value (0xFC00 = 16384 Hz).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Pcm_Start
Pcm_Start:
	push {r4, r5, r6, r7, lr}          @ 080740D4
	mov r7, sb                         @ 080740D6
	mov r6, r8                         @ 080740D8
	push {r6, r7}                      @ 080740DA
	mov ip, r1                         @ 080740DC
	mov sb, r2                         @ 080740DE
	ldr r6, [sp, #0x1c]                @ 080740E0
	lsls r0, r0, #0x18                 @ 080740E2
	lsrs r4, r0, #0x18                 @ 080740E4
	lsls r3, r3, #0x18                 @ 080740E6
	lsrs r3, r3, #0x18                 @ 080740E8
	movs r5, #2                        @ 080740EA
	cmp r3, #0x10                      @ 080740EC  pan 0x10 -> L only (2)
	beq L_80740F8                      @ 080740EE
	adds r5, r3, #0                    @ 080740F0
	cmp r5, #0x11                      @ 080740F2  pan 0x11 -> L+R (3), else R (1)
	bne L_80740F8                      @ 080740F4
	movs r5, #3                        @ 080740F6
L_80740F8:
	cmp r4, #0                         @ 080740F8
	bne L_8074190                      @ 080740FA
	ldr r0, L_8074174                  @ 080740FC
	mov r8, r0                         @ 080740FE
	str r4, [r0]                       @ 08074100  TM0CNT = 0
	ldr r3, L_8074178                  @ 08074102
	str r4, [r3]                       @ 08074104  DMA1CNT = 0
	ldr r0, L_807417C                  @ 08074106
	ldr r2, [r0]                       @ 08074108
	movs r1, #0xb9                     @ 0807410A
	lsls r1, r1, #2                    @ 0807410C
	adds r0, r2, r1                    @ 0807410E
	str r4, [r0]                       @ 08074110
	adds r1, r0, #0                    @ 08074112
	mov r7, ip                         @ 08074114
	ldr r0, [r7, #0xc]                 @ 08074116
	subs r0, #0x10                     @ 08074118
	str r0, [r1]                       @ 0807411A  bytes left = size - 16
	movs r1, #0xbb                     @ 0807411C
	lsls r1, r1, #2                    @ 0807411E
	adds r0, r2, r1                    @ 08074120
	str r6, [r0]                       @ 08074122  end-flag pointer
	cmp r6, #0                         @ 08074124
	beq L_807412A                      @ 08074126
	strb r4, [r6]                      @ 08074128  ch->finished = 0
L_807412A:
	ldr r2, L_8074180                  @ 0807412A
	ldrb r1, [r2]                      @ 0807412C
	movs r0, #0xf0                     @ 0807412E
	ands r0, r1                        @ 08074130
	movs r1, #8                        @ 08074132
	orrs r5, r1                        @ 08074134
	orrs r0, r5                        @ 08074136
	strb r0, [r2]                      @ 08074138  SOUNDCNT_H: A L/R, timer 0, FIFO A reset
	mov r1, ip                         @ 0807413A
	adds r1, #0x10                     @ 0807413C
	adds r2, #0x1d                     @ 0807413E
	mov r4, ip                         @ 08074140
	ldr r0, [r4, #0x10]                @ 08074142
	str r0, [r2]                       @ 08074144  prefill FIFO A with 16 bytes
	ldr r0, [r1, #4]                   @ 08074146
	str r0, [r2]                       @ 08074148
	ldr r0, [r1, #8]                   @ 0807414A
	str r0, [r2]                       @ 0807414C
	ldr r0, [r1, #0xc]                 @ 0807414E
	str r0, [r2]                       @ 08074150
	ldr r1, L_8074184                  @ 08074152
	mov r0, ip                         @ 08074154
	adds r0, #0x20                     @ 08074156
	str r0, [r1]                       @ 08074158  DMA1SAD = data + 16
	ldr r0, L_8074188                  @ 0807415A
	str r2, [r0]                       @ 0807415C  DMA1DAD = FIFO A
	ldr r0, L_807418C                  @ 0807415E
	str r0, [r3]                       @ 08074160  DMA1CNT_H = 0xF660 (FIFO, 32-bit, repeat, IRQ)
	mov r7, sb                         @ 08074162
	lsls r0, r7, #0x10                 @ 08074164
	lsrs r0, r0, #0x10                 @ 08074166
	movs r1, #0x80                     @ 08074168
	lsls r1, r1, #0x10                 @ 0807416A
	orrs r0, r1                        @ 0807416C
	mov r1, r8                         @ 0807416E
	str r0, [r1]                       @ 08074170  TM0CNT = reload | enable
	b L_8074210                        @ 08074172
L_8074174:
	.word 0x04000100                  @ 08074174
L_8074178:
	.word 0x040000C4                  @ 08074178
L_807417C:
	.word gSndRam                      @ 0807417C
L_8074180:
	.word 0x04000083                  @ 08074180
L_8074184:
	.word 0x040000BC                  @ 08074184
L_8074188:
	.word 0x040000C0                  @ 08074188
L_807418C:
	.word 0xF6600000                  @ 0807418C

@ fifo 1: DirectSound B, Timer 1, DMA2
L_8074190:
	ldr r3, L_807421C                  @ 08074190
	mov r8, r3                         @ 08074192
	movs r3, #0                        @ 08074194
	mov r4, r8                         @ 08074196
	str r3, [r4]                       @ 08074198
	ldr r7, L_8074220                  @ 0807419A
	str r3, [r7]                       @ 0807419C
	ldr r0, L_8074224                  @ 0807419E
	ldr r2, [r0]                       @ 080741A0
	movs r1, #0xba                     @ 080741A2
	lsls r1, r1, #2                    @ 080741A4
	adds r0, r2, r1                    @ 080741A6
	str r3, [r0]                       @ 080741A8
	adds r1, r0, #0                    @ 080741AA
	mov r4, ip                         @ 080741AC
	ldr r0, [r4, #0xc]                 @ 080741AE
	subs r0, #0x10                     @ 080741B0
	str r0, [r1]                       @ 080741B2
	movs r1, #0xbc                     @ 080741B4
	lsls r1, r1, #2                    @ 080741B6
	adds r0, r2, r1                    @ 080741B8
	str r6, [r0]                       @ 080741BA
	cmp r6, #0                         @ 080741BC
	beq L_80741C2                      @ 080741BE
	strb r3, [r6]                      @ 080741C0
L_80741C2:
	ldr r4, L_8074228                  @ 080741C2
	ldrb r3, [r4]                      @ 080741C4
	movs r0, #0xf                      @ 080741C6
	lsls r1, r5, #4                    @ 080741C8
	movs r2, #0xc0                     @ 080741CA
	orrs r1, r2                        @ 080741CC
	ands r0, r3                        @ 080741CE
	orrs r0, r1                        @ 080741D0
	lsls r0, r0, #0x18                 @ 080741D2
	lsrs r0, r0, #0x18                 @ 080741D4
	strb r0, [r4]                      @ 080741D6
	mov r1, ip                         @ 080741D8
	adds r1, #0x10                     @ 080741DA
	ldr r2, L_807422C                  @ 080741DC
	mov r3, ip                         @ 080741DE
	ldr r0, [r3, #0x10]                @ 080741E0
	str r0, [r2]                       @ 080741E2
	ldr r0, [r1, #4]                   @ 080741E4
	str r0, [r2]                       @ 080741E6
	ldr r0, [r1, #8]                   @ 080741E8
	str r0, [r2]                       @ 080741EA
	ldr r0, [r1, #0xc]                 @ 080741EC
	str r0, [r2]                       @ 080741EE
	ldr r1, L_8074230                  @ 080741F0
	mov r0, ip                         @ 080741F2
	adds r0, #0x20                     @ 080741F4
	str r0, [r1]                       @ 080741F6
	ldr r0, L_8074234                  @ 080741F8
	str r2, [r0]                       @ 080741FA
	ldr r0, L_8074238                  @ 080741FC
	str r0, [r7]                       @ 080741FE
	mov r4, sb                         @ 08074200
	lsls r0, r4, #0x10                 @ 08074202
	lsrs r0, r0, #0x10                 @ 08074204
	movs r1, #0x80                     @ 08074206
	lsls r1, r1, #0x10                 @ 08074208
	orrs r0, r1                        @ 0807420A
	mov r7, r8                         @ 0807420C
	str r0, [r7]                       @ 0807420E
L_8074210:
	pop {r3, r4}                       @ 08074210
	mov r8, r3                         @ 08074212
	mov sb, r4                         @ 08074214
	pop {r4, r5, r6, r7}               @ 08074216
	pop {r0}                           @ 08074218
	bx r0                              @ 0807421A
L_807421C:
	.word 0x04000104                  @ 0807421C
L_8074220:
	.word 0x040000D0                  @ 08074220
L_8074224:
	.word gSndRam                      @ 08074224
L_8074228:
	.word 0x04000083                  @ 08074228
L_807422C:
	.word 0x040000A4                  @ 0807422C
L_8074230:
	.word 0x040000C8                  @ 08074230
L_8074234:
	.word 0x040000CC                  @ 08074234
L_8074238:
	.word 0xF6600000                  @ 08074238

@ ---------------------------------------------------------------------------
@ void EnvSeq_Tick(EnvSeq *e)       (tone +24, noise +18)
@   A sequence is pairs (NRx2 value, ticks).  When the timer runs out and the
@   last duration was not 0: take the next pair, set the write flag.
@   A duration of 0 holds the value for good.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global EnvSeq_Tick
EnvSeq_Tick:
	adds r2, r0, #0                    @ 0807423C
	ldr r3, [r2]                       @ 0807423E
	cmp r3, #0                         @ 08074240
	beq L_807427A                      @ 08074242
	ldrb r0, [r2, #6]                  @ 08074244
	cmp r0, #0                         @ 08074246
	bne L_8074274                      @ 08074248
	ldrb r0, [r2, #5]                  @ 0807424A
	cmp r0, #0                         @ 0807424C
	beq L_8074274                      @ 0807424E
	ldrb r0, [r2, #4]                  @ 08074250
	adds r1, r0, #1                    @ 08074252
	strb r1, [r2, #4]                  @ 08074254
	lsls r0, r0, #0x18                 @ 08074256
	lsrs r0, r0, #0x18                 @ 08074258
	adds r0, r3, r0                    @ 0807425A
	ldrb r0, [r0]                      @ 0807425C
	strb r0, [r2, #7]                  @ 0807425E
	adds r0, r1, #1                    @ 08074260
	strb r0, [r2, #4]                  @ 08074262
	lsls r1, r1, #0x18                 @ 08074264
	lsrs r1, r1, #0x18                 @ 08074266
	adds r1, r3, r1                    @ 08074268
	ldrb r0, [r1]                      @ 0807426A
	strb r0, [r2, #5]                  @ 0807426C
	strb r0, [r2, #6]                  @ 0807426E
	movs r0, #1                        @ 08074270
	strb r0, [r2, #8]                  @ 08074272
L_8074274:
	ldrb r0, [r2, #6]                  @ 08074274
	subs r0, #1                        @ 08074276
	strb r0, [r2, #6]                  @ 08074278
L_807427A:
	bx lr                              @ 0807427A

@ ---------------------------------------------------------------------------
@ void Arp_Tick(Tone *ch)
@   Every (rate>>4)+1 ticks: next byte.  CB = hold (stays on the last byte),
@   CA = back to the start.  Normal arpeggio: byte -> offset (+19).
@   Absolute mode (flag b6, from E6-E8): byte -> note (+0A).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Arp_Tick
Arp_Tick:
	push {r4, r5, lr}                  @ 0807427C
	adds r2, r0, #0                    @ 0807427E
	ldrb r1, [r2, #0x1a]               @ 08074280
	movs r5, #0xf                      @ 08074282
	ands r5, r1                        @ 08074284
	cmp r5, #0                         @ 08074286
	beq L_8074290                      @ 08074288
	subs r0, r1, #1                    @ 0807428A
	strb r0, [r2, #0x1a]               @ 0807428C
	b L_80742DA                        @ 0807428E
L_8074290:
	lsls r0, r1, #0x18                 @ 08074290
	lsrs r0, r0, #0x1c                 @ 08074292
	orrs r0, r1                        @ 08074294
	strb r0, [r2, #0x1a]               @ 08074296
	ldrb r0, [r2, #0x18]               @ 08074298
	ldr r4, [r2, #0x14]                @ 0807429A
	adds r0, r4, r0                    @ 0807429C
	ldrb r3, [r0]                      @ 0807429E
	cmp r3, #0xcb                      @ 080742A0
	beq L_80742DA                      @ 080742A2
	cmp r3, #0xca                      @ 080742A4
	bne L_80742C2                      @ 080742A6
	ldrh r1, [r2]                      @ 080742A8
	movs r0, #0x40                     @ 080742AA
	ands r0, r1                        @ 080742AC
	cmp r0, #0                         @ 080742AE
	beq L_80742BA                      @ 080742B0
	ldrb r0, [r4]                      @ 080742B2
	strb r0, [r2, #0xa]                @ 080742B4
	strb r5, [r2, #0x19]               @ 080742B6
	b L_80742BE                        @ 080742B8
L_80742BA:
	ldrb r0, [r4]                      @ 080742BA
	strb r0, [r2, #0x19]               @ 080742BC
L_80742BE:
	movs r0, #1                        @ 080742BE
	b L_80742D8                        @ 080742C0
L_80742C2:
	ldrh r1, [r2]                      @ 080742C2
	movs r0, #0x40                     @ 080742C4
	ands r0, r1                        @ 080742C6
	cmp r0, #0                         @ 080742C8
	beq L_80742D2                      @ 080742CA
	strb r3, [r2, #0xa]                @ 080742CC
	strb r5, [r2, #0x19]               @ 080742CE
	b L_80742D4                        @ 080742D0
L_80742D2:
	strb r3, [r2, #0x19]               @ 080742D2
L_80742D4:
	ldrb r0, [r2, #0x18]               @ 080742D4
	adds r0, #1                        @ 080742D6
L_80742D8:
	strb r0, [r2, #0x18]               @ 080742D8
L_80742DA:
	pop {r4, r5}                       @ 080742DA
	pop {r0}                           @ 080742DC
	bx r0                              @ 080742DE

@ ---------------------------------------------------------------------------
@ void Tone_NoteOn(Tone *ch, u8 note)
@   Unless legato (b2): restart the envelope sequence (or reload the static
@   value), set the NRx2 write flag, arpeggio index 0, arpeggio timer 0,
@   glide accumulator 0.
@   Always: vibrato delay reloaded, timer = speed/2, offset 0 and the step
@   NEGATED (so the first swing alternates direction from note to note).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Tone_NoteOn
Tone_NoteOn:
	push {r4, lr}                      @ 080742E0
	adds r3, r0, #0                    @ 080742E2
	lsls r1, r1, #0x18                 @ 080742E4
	lsrs r4, r1, #0x18                 @ 080742E6
	ldrh r1, [r3]                      @ 080742E8
	movs r0, #4                        @ 080742EA
	ands r0, r1                        @ 080742EC
	cmp r0, #0                         @ 080742EE
	bne L_807432A                      @ 080742F0
	adds r1, r3, #0                    @ 080742F2
	adds r1, #0x24                     @ 080742F4
	ldr r0, [r3, #0x24]                @ 080742F6
	cmp r0, #0                         @ 080742F8
	beq L_8074314                      @ 080742FA
	movs r0, #1                        @ 080742FC
	strb r0, [r1, #4]                  @ 080742FE
	ldr r0, [r3, #0x24]                @ 08074300
	ldrb r0, [r0]                      @ 08074302
	strb r0, [r1, #7]                  @ 08074304
	movs r0, #2                        @ 08074306
	strb r0, [r1, #4]                  @ 08074308
	ldr r0, [r3, #0x24]                @ 0807430A
	ldrb r0, [r0, #1]                  @ 0807430C
	strb r0, [r1, #5]                  @ 0807430E
	strb r0, [r1, #6]                  @ 08074310
	b L_8074318                        @ 08074312
L_8074314:
	ldrb r0, [r1, #5]                  @ 08074314
	strb r0, [r1, #7]                  @ 08074316
L_8074318:
	movs r2, #0                        @ 08074318
	movs r0, #1                        @ 0807431A
	strb r0, [r1, #8]                  @ 0807431C
	strb r2, [r3, #0x18]               @ 0807431E
	ldrb r1, [r3, #0x1a]               @ 08074320
	movs r0, #0xf0                     @ 08074322
	ands r0, r1                        @ 08074324
	strb r0, [r3, #0x1a]               @ 08074326
	strb r2, [r3, #0x1d]               @ 08074328
L_807432A:
	adds r1, r3, #0                    @ 0807432A
	adds r1, #0x30                     @ 0807432C
	ldrb r0, [r1, #1]                  @ 0807432E
	movs r2, #0                        @ 08074330
	strb r0, [r1]                      @ 08074332
	ldrb r0, [r1, #3]                  @ 08074334
	lsrs r0, r0, #1                    @ 08074336
	strb r0, [r1, #2]                  @ 08074338
	strb r2, [r1, #5]                  @ 0807433A
	ldrb r0, [r1, #4]                  @ 0807433C
	rsbs r0, r0, #0                    @ 0807433E
	strb r0, [r1, #4]                  @ 08074340
	strb r4, [r3, #0xa]                @ 08074342
	pop {r4}                           @ 08074344
	pop {r0}                           @ 08074346
	bx r0                              @ 08074348
	.hword 0x0000                      @ 0807434A  (padding)

@ ---------------------------------------------------------------------------
@ void Hw_WriteChannel(int ch)        ch = 0..11, called once per hardware
@   channel per frame by Snd_Update (with the sfx channel if it is active,
@   otherwise the music channel).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Hw_WriteChannel
Hw_WriteChannel:
	push {r4, r5, r6, r7, lr}          @ 0807434C
	sub sp, #4                         @ 0807434E
	lsls r0, r0, #0x18                 @ 08074350
	lsrs r5, r0, #0x18                 @ 08074352
	cmp r5, #0xb                       @ 08074354
	bls L_807435A                      @ 08074356
	b Hw_Return                        @ 08074358
L_807435A:
	lsls r0, r5, #2                    @ 0807435A
	ldr r1, L_8074364                  @ 0807435C
	adds r0, r0, r1                    @ 0807435E
	ldr r0, [r0]                       @ 08074360
	mov pc, r0                         @ 08074362
L_8074364:
	.word Hw_ChannelJumpTable          @ 08074364
Hw_ChannelJumpTable:
	.word Hw_Sq1                       @ 08074368
	.word Hw_Sq2                       @ 0807436C
	.word Hw_Wave                      @ 08074370
	.word Hw_Sq1                       @ 08074374
	.word Hw_Sq2                       @ 08074378
	.word Hw_Wave                      @ 0807437C
	.word Hw_Noise                     @ 08074380
	.word Hw_Noise                     @ 08074384
	.word Hw_PcmA                      @ 08074388
	.word Hw_PcmB                      @ 0807438C
	.word Hw_PcmA                      @ 08074390
	.word Hw_PcmB                      @ 08074394

@ SQ1 (ch0/ch3).  index = note + transpose + arp offset + glide;
@ period = PeriodTable[index] + vibrato offset + detune, or 0x7FF when the
@ index is outside 36..107; clamped to 0x7FF.
@ NR10 = 8 (no sweep), NR11 = duty, NR13 = period low; if the NRx2 flag is
@ set: NR12 = value and NR14 = high | 0x80 (retrigger), else NR14 = high.
Hw_Sq1:
	ldr r2, L_80743F4                  @ 08074398
	movs r0, #0x4c                     @ 0807439A
	adds r1, r5, #0                    @ 0807439C
	muls r1, r0, r1                    @ 0807439E
	ldr r0, [r2]                       @ 080743A0
	adds r0, r0, r1                    @ 080743A2
	mov ip, r0                         @ 080743A4
	ldrb r3, [r0, #0xa]                @ 080743A6
	ldrb r0, [r0, #0x1e]               @ 080743A8
	adds r0, r3, r0                    @ 080743AA
	mov r1, ip                         @ 080743AC
	ldrb r1, [r1, #0x19]               @ 080743AE
	adds r3, r0, r1                    @ 080743B0
	mov r2, ip                         @ 080743B2
	movs r0, #0x1d                     @ 080743B4
	ldrsb r0, [r2, r0]                 @ 080743B6
	adds r3, r3, r0                    @ 080743B8
	adds r0, r3, #0                    @ 080743BA
	subs r0, #0x24                     @ 080743BC
	cmp r0, #0x47                      @ 080743BE  index outside 36..107?
	bhi L_8074400                      @ 080743C0
	ldr r1, L_80743F8                  @ 080743C2
	lsls r0, r3, #1                    @ 080743C4
	adds r0, r0, r1                    @ 080743C6
	mov r1, ip                         @ 080743C8
	adds r1, #0x35                     @ 080743CA
	ldrb r1, [r1]                      @ 080743CC
	lsls r1, r1, #0x18                 @ 080743CE
	asrs r1, r1, #0x18                 @ 080743D0
	ldrh r0, [r0]                      @ 080743D2
	adds r1, r1, r0                    @ 080743D4
	mov r0, ip                         @ 080743D6
	adds r0, #0x41                     @ 080743D8
	ldrb r0, [r0]                      @ 080743DA
	lsls r0, r0, #0x18                 @ 080743DC
	asrs r0, r0, #0x18                 @ 080743DE
	adds r0, r0, r1                    @ 080743E0
	strh r0, [r2, #0xc]                @ 080743E2
	lsls r0, r0, #0x10                 @ 080743E4
	lsrs r0, r0, #0x10                 @ 080743E6
	ldr r1, L_80743FC                  @ 080743E8
	cmp r0, r1                         @ 080743EA
	bls L_8074406                      @ 080743EC
	strh r1, [r2, #0xc]                @ 080743EE  clamp to 0x7FF
	b L_8074406                        @ 080743F0
	.hword 0x0000                      @ 080743F2  (padding)
L_80743F4:
	.word gSndRam                      @ 080743F4
L_80743F8:
	.word PeriodTable-60               @ 080743F8
L_80743FC:
	.word 0x000007FF                  @ 080743FC
L_8074400:
	ldr r0, L_8074438                  @ 08074400
	mov r3, ip                         @ 08074402
	strh r0, [r3, #0xc]                @ 08074404
L_8074406:
	ldr r1, L_807443C                  @ 08074406
	movs r0, #8                        @ 08074408
	strb r0, [r1]                      @ 0807440A  NR10 = 8
	adds r1, #2                        @ 0807440C
	mov r4, ip                         @ 0807440E
	ldr r0, [r4, #0x20]                @ 08074410
	strb r0, [r1]                      @ 08074412  NR11 = duty
	adds r1, #2                        @ 08074414
	ldrb r0, [r4, #0xc]                @ 08074416
	strb r0, [r1]                      @ 08074418  NR13 = period low
	mov r2, ip                         @ 0807441A
	adds r2, #0x2c                     @ 0807441C
	ldrb r0, [r2]                      @ 0807441E
	cmp r0, #0                         @ 08074420
	beq L_8074444                      @ 08074422
	subs r1, #1                        @ 08074424
	mov r0, ip                         @ 08074426
	adds r0, #0x2b                     @ 08074428
	ldrb r0, [r0]                      @ 0807442A
	strb r0, [r1]                      @ 0807442C  NR12 = envelope value
	movs r0, #0                        @ 0807442E
	strb r0, [r2]                      @ 08074430
	ldr r2, L_8074440                  @ 08074432
	b L_80744E2                        @ 08074434
	.hword 0x0000                      @ 08074436  (padding)
L_8074438:
	.word 0x000007FF                  @ 08074438
L_807443C:
	.word 0x04000060                  @ 0807443C
L_8074440:
	.word 0x04000065                  @ 08074440
L_8074444:
	ldr r1, L_8074448                  @ 08074444
	b L_80744FA                        @ 08074446
L_8074448:
	.word 0x04000065                  @ 08074448

@ SQ2 (ch1/ch4): as SQ1 without NR10.
Hw_Sq2:
	ldr r2, L_80744A8                  @ 0807444C
	movs r0, #0x4c                     @ 0807444E
	adds r1, r5, #0                    @ 08074450
	muls r1, r0, r1                    @ 08074452
	ldr r0, [r2]                       @ 08074454
	adds r0, r0, r1                    @ 08074456
	mov ip, r0                         @ 08074458
	ldrb r3, [r0, #0xa]                @ 0807445A
	ldrb r0, [r0, #0x1e]               @ 0807445C
	adds r0, r3, r0                    @ 0807445E
	mov r1, ip                         @ 08074460
	ldrb r1, [r1, #0x19]               @ 08074462
	adds r3, r0, r1                    @ 08074464
	mov r2, ip                         @ 08074466
	movs r0, #0x1d                     @ 08074468
	ldrsb r0, [r2, r0]                 @ 0807446A
	adds r3, r3, r0                    @ 0807446C
	adds r0, r3, #0                    @ 0807446E
	subs r0, #0x24                     @ 08074470
	cmp r0, #0x47                      @ 08074472
	bhi L_80744B4                      @ 08074474
	ldr r1, L_80744AC                  @ 08074476
	lsls r0, r3, #1                    @ 08074478
	adds r0, r0, r1                    @ 0807447A
	mov r1, ip                         @ 0807447C
	adds r1, #0x35                     @ 0807447E
	ldrb r1, [r1]                      @ 08074480
	lsls r1, r1, #0x18                 @ 08074482
	asrs r1, r1, #0x18                 @ 08074484
	ldrh r0, [r0]                      @ 08074486
	adds r1, r1, r0                    @ 08074488
	mov r0, ip                         @ 0807448A
	adds r0, #0x41                     @ 0807448C
	ldrb r0, [r0]                      @ 0807448E
	lsls r0, r0, #0x18                 @ 08074490
	asrs r0, r0, #0x18                 @ 08074492
	adds r0, r0, r1                    @ 08074494
	strh r0, [r2, #0xc]                @ 08074496
	lsls r0, r0, #0x10                 @ 08074498
	lsrs r0, r0, #0x10                 @ 0807449A
	ldr r1, L_80744B0                  @ 0807449C
	cmp r0, r1                         @ 0807449E
	bls L_80744BA                      @ 080744A0
	strh r1, [r2, #0xc]                @ 080744A2
	b L_80744BA                        @ 080744A4
	.hword 0x0000                      @ 080744A6  (padding)
L_80744A8:
	.word gSndRam                      @ 080744A8
L_80744AC:
	.word PeriodTable-60               @ 080744AC
L_80744B0:
	.word 0x000007FF                  @ 080744B0
L_80744B4:
	ldr r0, L_80744EC                  @ 080744B4
	mov r3, ip                         @ 080744B6
	strh r0, [r3, #0xc]                @ 080744B8
L_80744BA:
	ldr r1, L_80744F0                  @ 080744BA
	mov r4, ip                         @ 080744BC
	ldr r0, [r4, #0x20]                @ 080744BE
	strb r0, [r1]                      @ 080744C0
	adds r1, #4                        @ 080744C2
	ldrb r0, [r4, #0xc]                @ 080744C4
	strb r0, [r1]                      @ 080744C6
	mov r2, ip                         @ 080744C8
	adds r2, #0x2c                     @ 080744CA
	ldrb r0, [r2]                      @ 080744CC
	cmp r0, #0                         @ 080744CE
	beq L_80744F8                      @ 080744D0
	subs r1, #3                        @ 080744D2
	mov r0, ip                         @ 080744D4
	adds r0, #0x2b                     @ 080744D6
	ldrb r0, [r0]                      @ 080744D8
	strb r0, [r1]                      @ 080744DA
	movs r0, #0                        @ 080744DC
	strb r0, [r2]                      @ 080744DE
	ldr r2, L_80744F4                  @ 080744E0
L_80744E2:
	ldrb r0, [r4, #0xd]                @ 080744E2
	movs r1, #0x80                     @ 080744E4
	orrs r0, r1                        @ 080744E6
	strb r0, [r2]                      @ 080744E8  NR24 = high | 0x80
	b Hw_Return                        @ 080744EA
L_80744EC:
	.word 0x000007FF                  @ 080744EC
L_80744F0:
	.word 0x04000068                  @ 080744F0
L_80744F4:
	.word 0x0400006D                  @ 080744F4
L_80744F8:
	ldr r1, L_8074504                  @ 080744F8
L_80744FA:
	mov r5, ip                         @ 080744FA
	ldrb r0, [r5, #0xd]                @ 080744FC
	strb r0, [r1]                      @ 080744FE  NR24 = high
	b Hw_Return                        @ 08074500
	.hword 0x0000                      @ 08074502  (padding)
L_8074504:
	.word 0x0400006D                  @ 08074504

@ WAVE (ch2/ch5).  Same period.  If no wave stream runs: when the
@ channel's wave pointer differs from the one in wave RAM, reload it
@ (NR30 = 0, 16 bytes, NR30 = 0xC0, NR34 = 0x80).  NR33/NR34 = period
@ (never a retrigger otherwise).  NR32 = WaveVolTable[volume], volume from
@ the software envelope Snd_Update keeps for ch2 (+2E0) or ch5 (+2E2).
Hw_Wave:
	ldr r2, L_8074564                  @ 08074508
	movs r0, #0x4c                     @ 0807450A
	adds r1, r5, #0                    @ 0807450C
	muls r1, r0, r1                    @ 0807450E
	ldr r0, [r2]                       @ 08074510
	adds r0, r0, r1                    @ 08074512
	mov ip, r0                         @ 08074514
	ldrb r3, [r0, #0xa]                @ 08074516
	ldrb r0, [r0, #0x1e]               @ 08074518
	adds r0, r3, r0                    @ 0807451A
	mov r1, ip                         @ 0807451C
	ldrb r1, [r1, #0x19]               @ 0807451E
	adds r3, r0, r1                    @ 08074520
	mov r4, ip                         @ 08074522
	movs r0, #0x1d                     @ 08074524
	ldrsb r0, [r4, r0]                 @ 08074526
	adds r3, r3, r0                    @ 08074528
	adds r0, r3, #0                    @ 0807452A
	subs r0, #0x24                     @ 0807452C
	adds r7, r2, #0                    @ 0807452E
	cmp r0, #0x47                      @ 08074530
	bhi L_8074570                      @ 08074532
	ldr r1, L_8074568                  @ 08074534
	lsls r0, r3, #1                    @ 08074536
	adds r0, r0, r1                    @ 08074538
	mov r1, ip                         @ 0807453A
	adds r1, #0x35                     @ 0807453C
	ldrb r1, [r1]                      @ 0807453E
	lsls r1, r1, #0x18                 @ 08074540
	asrs r1, r1, #0x18                 @ 08074542
	ldrh r0, [r0]                      @ 08074544
	adds r1, r1, r0                    @ 08074546
	mov r0, ip                         @ 08074548
	adds r0, #0x41                     @ 0807454A
	ldrb r0, [r0]                      @ 0807454C
	lsls r0, r0, #0x18                 @ 0807454E
	asrs r0, r0, #0x18                 @ 08074550
	adds r0, r0, r1                    @ 08074552
	strh r0, [r4, #0xc]                @ 08074554
	lsls r0, r0, #0x10                 @ 08074556
	lsrs r0, r0, #0x10                 @ 08074558
	ldr r1, L_807456C                  @ 0807455A
	cmp r0, r1                         @ 0807455C
	bls L_8074576                      @ 0807455E
	strh r1, [r4, #0xc]                @ 08074560
	b L_8074576                        @ 08074562
L_8074564:
	.word gSndRam                      @ 08074564
L_8074568:
	.word PeriodTable-60               @ 08074568
L_807456C:
	.word 0x000007FF                  @ 0807456C
L_8074570:
	ldr r0, L_80745E4                  @ 08074570
	mov r1, ip                         @ 08074572
	strh r0, [r1, #0xc]                @ 08074574
L_8074576:
	ldr r3, [r7]                       @ 08074576
	movs r2, #0xb5                     @ 08074578
	lsls r2, r2, #2                    @ 0807457A
	adds r4, r3, r2                    @ 0807457C
	ldr r6, [r4]                       @ 0807457E
	cmp r6, #0                         @ 08074580
	bne Hw_WaveStream                  @ 08074582
	movs r4, #0xb7                     @ 08074584
	lsls r4, r4, #2                    @ 08074586
	adds r0, r3, r4                    @ 08074588
	mov r2, ip                         @ 0807458A
	ldr r1, [r2, #0x20]                @ 0807458C
	ldr r0, [r0]                       @ 0807458E
	ldr r4, L_80745E8                  @ 08074590
	cmp r1, r0                         @ 08074592
	beq L_80745C6                      @ 08074594
	adds r2, r1, #0                    @ 08074596
	movs r1, #0xb7                     @ 08074598
	lsls r1, r1, #2                    @ 0807459A
	adds r0, r3, r1                    @ 0807459C
	str r2, [r0]                       @ 0807459E
	cmp r2, #0                         @ 080745A0
	beq L_80745C6                      @ 080745A2
	ldr r0, L_80745EC                  @ 080745A4
	strb r6, [r0]                      @ 080745A6  NR30 = 0 (play bank 0, write bank 1)
	movs r3, #0                        @ 080745A8
L_80745AA:
	ldr r1, L_80745F0                  @ 080745AA
	adds r0, r3, r1                    @ 080745AC
	adds r1, r2, r3                    @ 080745AE
	ldrb r1, [r1]                      @ 080745B0
	strb r1, [r0]                      @ 080745B2  wave RAM
	adds r3, #1                        @ 080745B4
	cmp r3, #0xf                       @ 080745B6
	bls L_80745AA                      @ 080745B8
	ldr r1, L_80745EC                  @ 080745BA
	movs r0, #0xc0                     @ 080745BC
	strb r0, [r1]                      @ 080745BE  NR30 = 0xC0 (bank 1, on)
	adds r1, #5                        @ 080745C0
	movs r0, #0x80                     @ 080745C2
	strb r0, [r1]                      @ 080745C4  NR34 = 0x80 (start)
L_80745C6:
	ldr r1, L_80745F4                  @ 080745C6
	mov r2, ip                         @ 080745C8
	ldrb r0, [r2, #0xc]                @ 080745CA
	strb r0, [r1]                      @ 080745CC  NR33
	adds r1, #1                        @ 080745CE
	ldrb r0, [r2, #0xd]                @ 080745D0
	strb r0, [r1]                      @ 080745D2  NR34 (no retrigger)
	cmp r5, #2                         @ 080745D4
	bne L_80745F8                      @ 080745D6
	subs r1, #2                        @ 080745D8
	ldr r0, [r7]                       @ 080745DA
	movs r3, #0xb8                     @ 080745DC
	lsls r3, r3, #2                    @ 080745DE
	adds r0, r0, r3                    @ 080745E0
	b L_8074600                        @ 080745E2
L_80745E4:
	.word 0x000007FF                  @ 080745E4
L_80745E8:
	.word WaveVolTable                 @ 080745E8
L_80745EC:
	.word 0x04000070                  @ 080745EC
L_80745F0:
	.word 0x04000090                  @ 080745F0
L_80745F4:
	.word 0x04000074                  @ 080745F4
L_80745F8:
	ldr r1, L_807460C                  @ 080745F8
	ldr r0, [r7]                       @ 080745FA
	ldr r5, L_8074610                  @ 080745FC
	adds r0, r0, r5                    @ 080745FE
L_8074600:
	ldrb r0, [r0]                      @ 08074600
	adds r0, r0, r4                    @ 08074602
	ldrb r0, [r0]                      @ 08074604
	strb r0, [r1]                      @ 08074606  NR32 = volume code
	b Hw_Return                        @ 08074608
	.hword 0x0000                      @ 0807460A  (padding)
L_807460C:
	.word 0x04000073                  @ 0807460C
L_8074610:
	.word 0x000002E2                  @ 08074610

@ Wave stream (dead in this game: +2D4 is never set).  Plays 16 bytes
@ (32 4-bit samples) per frame at period 0x3D4 (1963.7 Hz) and full volume.
Hw_WaveStream:
	ldr r0, L_8074680                  @ 08074614
	movs r1, #0xd4                     @ 08074616
	strb r1, [r0]                      @ 08074618
	ldr r2, [r4]                       @ 0807461A
	movs r1, #0xb7                     @ 0807461C
	lsls r1, r1, #2                    @ 0807461E
	adds r0, r3, r1                    @ 08074620
	str r2, [r0]                       @ 08074622
	cmp r2, #0                         @ 08074624
	beq L_807464C                      @ 08074626
	ldr r1, L_8074684                  @ 08074628
	movs r0, #0                        @ 0807462A
	strb r0, [r1]                      @ 0807462C
	movs r3, #0                        @ 0807462E
L_8074630:
	ldr r4, L_8074688                  @ 08074630
	adds r0, r3, r4                    @ 08074632
	adds r1, r2, r3                    @ 08074634
	ldrb r1, [r1]                      @ 08074636
	strb r1, [r0]                      @ 08074638
	adds r3, #1                        @ 0807463A
	cmp r3, #0xf                       @ 0807463C
	bls L_8074630                      @ 0807463E
	ldr r1, L_8074684                  @ 08074640
	movs r0, #0xc0                     @ 08074642
	strb r0, [r1]                      @ 08074644
	adds r1, #5                        @ 08074646
	movs r0, #0x80                     @ 08074648
	strb r0, [r1]                      @ 0807464A
L_807464C:
	ldr r1, L_807468C                  @ 0807464C
	movs r0, #0x83                     @ 0807464E
	strb r0, [r1]                      @ 08074650
	ldr r1, [r7]                       @ 08074652
	movs r5, #0xb5                     @ 08074654
	lsls r5, r5, #2                    @ 08074656
	adds r2, r1, r5                    @ 08074658
	ldr r0, [r2]                       @ 0807465A
	adds r0, #0x10                     @ 0807465C
	str r0, [r2]                       @ 0807465E
	movs r0, #0xb6                     @ 08074660
	lsls r0, r0, #2                    @ 08074662
	adds r1, r1, r0                    @ 08074664
	ldrh r0, [r1]                      @ 08074666
	subs r0, #0x10                     @ 08074668
	strh r0, [r1]                      @ 0807466A
	lsls r0, r0, #0x10                 @ 0807466C
	cmp r0, #0                         @ 0807466E
	bgt L_8074676                      @ 08074670
	movs r0, #0                        @ 08074672
	str r0, [r2]                       @ 08074674
L_8074676:
	ldr r1, L_8074690                  @ 08074676
	movs r0, #0x20                     @ 08074678
	strb r0, [r1]                      @ 0807467A
	b Hw_Return                        @ 0807467C
	.hword 0x0000                      @ 0807467E  (padding)
L_8074680:
	.word 0x04000074                  @ 08074680
L_8074684:
	.word 0x04000070                  @ 08074684
L_8074688:
	.word 0x04000090                  @ 08074688
L_807468C:
	.word 0x04000075                  @ 0807468C
L_8074690:
	.word 0x04000073                  @ 08074690

@ NOISE (ch6/ch7).  i = vibrato STEP (+28) + note + glide, clamped to
@ -59..59, NR43 = NoiseTable[i] (| 8 for 7-bit); negative i reads the
@ bytes before the table.  NR43 only when it changed; NR42 + NR44 = 0x80
@ when the write flag is set.
Hw_Noise:
	ldr r1, L_807471C                  @ 08074694
	lsls r0, r5, #4                    @ 08074696
	subs r0, r0, r5                    @ 08074698
	lsls r0, r0, #2                    @ 0807469A
	adds r0, #0x60                     @ 0807469C
	ldr r4, [r1]                       @ 0807469E
	adds r3, r4, r0                    @ 080746A0
	adds r0, r3, #0                    @ 080746A2
	adds r0, #0x28                     @ 080746A4
	ldrb r1, [r0]                      @ 080746A6
	ldrb r2, [r3, #0x12]               @ 080746A8
	adds r1, r1, r2                    @ 080746AA
	ldrb r0, [r3, #0x14]               @ 080746AC
	adds r0, r0, r1                    @ 080746AE
	lsls r0, r0, #0x18                 @ 080746B0
	lsrs r2, r0, #0x18                 @ 080746B2
	asrs r0, r0, #0x18                 @ 080746B4
	cmp r0, #0x3b                      @ 080746B6
	ble L_80746BC                      @ 080746B8
	movs r2, #0x3b                     @ 080746BA  clamp 59
L_80746BC:
	lsls r0, r2, #0x18                 @ 080746BC
	asrs r0, r0, #0x18                 @ 080746BE
	movs r1, #0x3c                     @ 080746C0
	rsbs r1, r1, #0                    @ 080746C2
	cmp r0, r1                         @ 080746C4
	bgt L_80746CA                      @ 080746C6
	movs r2, #0xc5                     @ 080746C8  clamp -59
L_80746CA:
	ldr r1, L_8074720                  @ 080746CA
	lsls r0, r2, #0x18                 @ 080746CC
	asrs r0, r0, #0x18                 @ 080746CE
	adds r0, r0, r1                    @ 080746D0
	ldrb r2, [r0]                      @ 080746D2  NoiseTable[i]
	ldrh r1, [r3]                      @ 080746D4
	movs r0, #8                        @ 080746D6
	ands r0, r1                        @ 080746D8
	cmp r0, #0                         @ 080746DA
	beq L_80746EA                      @ 080746DC
	movs r1, #8                        @ 080746DE
	lsls r0, r2, #0x18                 @ 080746E0
	asrs r0, r0, #0x18                 @ 080746E2
	orrs r0, r1                        @ 080746E4
	lsls r0, r0, #0x18                 @ 080746E6
	lsrs r2, r0, #0x18                 @ 080746E8
L_80746EA:
	lsls r0, r2, #0x18                 @ 080746EA
	asrs r0, r0, #0x18                 @ 080746EC
	ldr r5, L_8074724                  @ 080746EE
	adds r1, r4, r5                    @ 080746F0
	ldrb r4, [r1]                      @ 080746F2
	cmp r0, r4                         @ 080746F4
	beq L_80746FE                      @ 080746F6
	ldr r0, L_8074728                  @ 080746F8
	strb r2, [r0]                      @ 080746FA  NR43 (only when changed)
	strb r2, [r1]                      @ 080746FC
L_80746FE:
	adds r1, r3, #0                    @ 080746FE
	adds r1, #0x20                     @ 08074700
	ldrb r0, [r1]                      @ 08074702
	cmp r0, #0                         @ 08074704
	beq Hw_Return                      @ 08074706
	movs r0, #0                        @ 08074708
	strb r0, [r1]                      @ 0807470A
	ldr r1, L_807472C                  @ 0807470C
	ldrb r0, [r3, #0x1f]               @ 0807470E
	strb r0, [r1]                      @ 08074710  NR42
	adds r1, #4                        @ 08074712
	movs r0, #0x80                     @ 08074714
	strb r0, [r1]                      @ 08074716  NR44 = 0x80
	b Hw_Return                        @ 08074718
	.hword 0x0000                      @ 0807471A  (padding)
L_807471C:
	.word gSndRam                      @ 0807471C
L_8074720:
	.word NoiseTable                   @ 08074720
L_8074724:
	.word 0x000002DA                  @ 08074724
L_8074728:
	.word 0x0400007C                  @ 08074728
L_807472C:
	.word 0x04000079                  @ 0807472C

@ FIFO A (ch8/ch10).  trigger 0xFF: stop Timer 0 and DMA1 and raise the
@ end flag.  trigger n: Pcm_Start(0, table[n-1]) if the entry exists;
@ the trigger is then cleared.
Hw_PcmA:
	ldr r1, L_8074760                  @ 08074730
	lsls r0, r5, #3                    @ 08074732
	adds r0, r0, r5                    @ 08074734
	lsls r0, r0, #2                    @ 08074736
	movs r5, #0x90                     @ 08074738
	lsls r5, r5, #1                    @ 0807473A
	adds r0, r0, r5                    @ 0807473C
	ldr r2, [r1]                       @ 0807473E
	adds r4, r2, r0                    @ 08074740
	ldrb r0, [r4, #0x10]               @ 08074742
	cmp r0, #0xff                      @ 08074744  trigger 0xFF = stop
	bne L_8074768                      @ 08074746
	ldr r0, L_8074764                  @ 08074748
	movs r1, #0                        @ 0807474A
	str r1, [r0]                       @ 0807474C
	subs r0, #0x3c                     @ 0807474E
	str r1, [r0]                       @ 08074750
	movs r3, #0xb9                     @ 08074752
	lsls r3, r3, #2                    @ 08074754
	adds r0, r2, r3                    @ 08074756
	str r1, [r0]                       @ 08074758
	movs r4, #0xbb                     @ 0807475A
	lsls r4, r4, #2                    @ 0807475C
	b L_80747B8                        @ 0807475E
L_8074760:
	.word gSndRam                      @ 08074760
L_8074764:
	.word 0x04000100                  @ 08074764
L_8074768:
	ldr r1, [r4, #0x20]                @ 08074768
	cmp r1, #0                         @ 0807476A
	beq L_80747F4                      @ 0807476C
	cmp r0, #0                         @ 0807476E
	beq L_80747F4                      @ 08074770
	ldrb r0, [r4, #0x10]               @ 08074772
	lsls r0, r0, #3                    @ 08074774
	adds r0, r0, r1                    @ 08074776
	subs r0, #8                        @ 08074778
	ldr r1, [r0]                       @ 0807477A
	cmp r1, #0                         @ 0807477C
	beq L_80747F4                      @ 0807477E
	ldr r2, [r0, #4]                   @ 08074780  timer reload from the table
	ldrb r3, [r4, #0x1c]               @ 08074782
	str r4, [sp]                       @ 08074784
	movs r0, #0                        @ 08074786
	b L_80747F0                        @ 08074788

@ FIFO B (ch9/ch11): the same on Timer 1 / DMA2.
Hw_PcmB:
	ldr r1, L_80747C8                  @ 0807478A
	lsls r0, r5, #3                    @ 0807478C
	adds r0, r0, r5                    @ 0807478E
	lsls r0, r0, #2                    @ 08074790
	movs r5, #0x90                     @ 08074792
	lsls r5, r5, #1                    @ 08074794
	adds r0, r0, r5                    @ 08074796
	ldr r2, [r1]                       @ 08074798
	adds r4, r2, r0                    @ 0807479A
	ldrb r0, [r4, #0x10]               @ 0807479C
	cmp r0, #0xff                      @ 0807479E
	bne L_80747D0                      @ 080747A0
	ldr r0, L_80747CC                  @ 080747A2
	movs r1, #0                        @ 080747A4
	str r1, [r0]                       @ 080747A6
	subs r0, #0x34                     @ 080747A8
	str r1, [r0]                       @ 080747AA
	movs r3, #0xba                     @ 080747AC
	lsls r3, r3, #2                    @ 080747AE
	adds r0, r2, r3                    @ 080747B0
	str r1, [r0]                       @ 080747B2
	movs r4, #0xbc                     @ 080747B4
	lsls r4, r4, #2                    @ 080747B6
L_80747B8:
	adds r0, r2, r4                    @ 080747B8
	ldr r1, [r0]                       @ 080747BA
	cmp r1, #0                         @ 080747BC
	beq Hw_Return                      @ 080747BE
	movs r0, #1                        @ 080747C0
	strb r0, [r1]                      @ 080747C2
	b Hw_Return                        @ 080747C4
	.hword 0x0000                      @ 080747C6  (padding)
L_80747C8:
	.word gSndRam                      @ 080747C8
L_80747CC:
	.word 0x04000104                  @ 080747CC
L_80747D0:
	ldr r1, [r4, #0x20]                @ 080747D0
	cmp r1, #0                         @ 080747D2
	beq L_80747F4                      @ 080747D4
	cmp r0, #0                         @ 080747D6
	beq L_80747F4                      @ 080747D8
	ldrb r0, [r4, #0x10]               @ 080747DA
	lsls r0, r0, #3                    @ 080747DC
	adds r0, r0, r1                    @ 080747DE
	subs r0, #8                        @ 080747E0
	ldr r1, [r0]                       @ 080747E2
	cmp r1, #0                         @ 080747E4
	beq L_80747F4                      @ 080747E6
	ldr r2, [r0, #4]                   @ 080747E8
	ldrb r3, [r4, #0x1c]               @ 080747EA
	str r4, [sp]                       @ 080747EC
	movs r0, #1                        @ 080747EE
L_80747F0:
	bl Pcm_Start                       @ 080747F0
L_80747F4:
	movs r0, #0                        @ 080747F4
	strb r0, [r4, #0x10]               @ 080747F6  trigger done
Hw_Return:
	add sp, #4                         @ 080747F8
	pop {r4, r5, r6, r7}               @ 080747FA
	pop {r0}                           @ 080747FC
	bx r0                              @ 080747FE

@ ---------------------------------------------------------------------------
@ void Tone_ExecCmd(Tone *ch, u8 cmd)
@   The command set shared by streams and instrument macros (D0-E9);
@   arguments are read from ch->stream.  Any other byte does nothing.
@   D0-D3: pulse duty 50/25/12.5/75 %; on CH3 a built-in wave instead
@   (D0 Wave_Duty50, D1/D3 Wave_Duty25, D2 Wave_Duty12).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Tone_ExecCmd
Tone_ExecCmd:
	push {r4, lr}                      @ 08074800
	mov ip, r0                         @ 08074802
	lsls r1, r1, #0x18                 @ 08074804
	lsrs r1, r1, #0x18                 @ 08074806
	adds r0, r1, #0                    @ 08074808
	subs r0, #0xd0                     @ 0807480A
	cmp r0, #0x19                      @ 0807480C
	bls L_8074812                      @ 0807480E
	b Cmd_Return                       @ 08074810
L_8074812:
	lsls r0, r0, #2                    @ 08074812
	ldr r1, L_807481C                  @ 08074814
	adds r0, r0, r1                    @ 08074816
	ldr r0, [r0]                       @ 08074818
	mov pc, r0                         @ 0807481A
L_807481C:
	.word Cmd_JumpTable                @ 0807481C
Cmd_JumpTable:
	.word Cmd_D0_Duty50                @ 08074820
	.word Cmd_D1_Duty25                @ 08074824
	.word Cmd_D2_Duty12                @ 08074828
	.word Cmd_D3_Duty75                @ 0807482C
	.word Cmd_D4_ArpOff                @ 08074830
	.word Cmd_D5_Arp                   @ 08074834
	.word Cmd_D6_ArpInline             @ 08074838
	.word Cmd_D7_Env                   @ 0807483C
	.word Cmd_D8_EnvSeq                @ 08074840
	.word Cmd_D9_Glide                 @ 08074844
	.word Cmd_DA_GlideOff              @ 08074848
	.word Cmd_DB_Vibrato               @ 0807484C
	.word Cmd_DC_VibOff                @ 08074850
	.word Cmd_DD_LegatoOn              @ 08074854
	.word Cmd_DE_LegatoOff             @ 08074858
	.word Cmd_DF_ChTranspose           @ 0807485C
	.word Cmd_E0_PanC                  @ 08074860
	.word Cmd_E1_PanL                  @ 08074864
	.word Cmd_E2_PanR                  @ 08074868
	.word Cmd_E3_Detune                @ 0807486C
	.word Cmd_E4_WaveInline            @ 08074870
	.word Cmd_E5_RestEnv               @ 08074874
	.word Cmd_Return                   @ 08074878
	.word Cmd_Return                   @ 0807487C
	.word Cmd_Return                   @ 08074880
	.word Cmd_E9_Speed                 @ 08074884

@ E9 n: speed-up: one extra tick every n+1 frames (0 = off).
Cmd_E9_Speed:
	ldr r3, L_80748AC                  @ 08074888
	ldr r1, [r3]                       @ 0807488A
	mov r2, ip                         @ 0807488C
	ldr r0, [r2, #4]                   @ 0807488E
	ldrb r2, [r0]                      @ 08074890
	movs r4, #0xbd                     @ 08074892
	lsls r4, r4, #2                    @ 08074894
	adds r1, r1, r4                    @ 08074896
	movs r4, #0                        @ 08074898
	strb r2, [r1]                      @ 0807489A
	adds r0, #1                        @ 0807489C
	mov r1, ip                         @ 0807489E
	str r0, [r1, #4]                   @ 080748A0
	ldr r0, [r3]                       @ 080748A2
	ldr r2, L_80748B0                  @ 080748A4
	adds r0, r0, r2                    @ 080748A6
	strb r4, [r0]                      @ 080748A8
	b Cmd_Return                       @ 080748AA
L_80748AC:
	.word gSndRam                      @ 080748AC
L_80748B0:
	.word 0x000002F5                  @ 080748B0
Cmd_E3_Detune:
	mov r4, ip                         @ 080748B4
	ldr r0, [r4, #4]                   @ 080748B6
	ldrb r1, [r0]                      @ 080748B8
	mov r2, ip                         @ 080748BA
	adds r2, #0x41                     @ 080748BC
	strb r1, [r2]                      @ 080748BE
	b L_80749AC                        @ 080748C0
Cmd_E0_PanC:
	mov r1, ip                         @ 080748C2
	adds r1, #0x40                     @ 080748C4
	movs r0, #0x11                     @ 080748C6
	strb r0, [r1]                      @ 080748C8
	b Cmd_Return                       @ 080748CA
Cmd_E1_PanL:
	mov r1, ip                         @ 080748CC
	adds r1, #0x40                     @ 080748CE
	movs r0, #0x10                     @ 080748D0
	strb r0, [r1]                      @ 080748D2
	b Cmd_Return                       @ 080748D4
Cmd_E2_PanR:
	mov r1, ip                         @ 080748D6
	adds r1, #0x40                     @ 080748D8
	movs r0, #1                        @ 080748DA
	strb r0, [r1]                      @ 080748DC
	b Cmd_Return                       @ 080748DE
Cmd_DF_ChTranspose:
	mov r1, ip                         @ 080748E0
	ldr r0, [r1, #4]                   @ 080748E2
	ldrb r1, [r0]                      @ 080748E4
	mov r2, ip                         @ 080748E6
	strb r1, [r2, #0x1e]               @ 080748E8
	b L_807495C                        @ 080748EA
Cmd_DD_LegatoOn:
	mov r4, ip                         @ 080748EC
	ldrh r1, [r4]                      @ 080748EE
	movs r0, #4                        @ 080748F0
	b L_807493A                        @ 080748F2
Cmd_DE_LegatoOff:
	mov r0, ip                         @ 080748F4
	ldrh r1, [r0]                      @ 080748F6
	ldr r0, L_80748FC                  @ 080748F8
	b L_8074946                        @ 080748FA
L_80748FC:
	.word 0x0000FFFB                  @ 080748FC
Cmd_DB_Vibrato:
	mov r2, ip                         @ 08074900
	ldr r1, [r2, #4]                   @ 08074902
	ldrb r0, [r1]                      @ 08074904
	adds r2, #0x31                     @ 08074906
	strb r0, [r2]                      @ 08074908
	ldrb r2, [r1]                      @ 0807490A
	mov r0, ip                         @ 0807490C
	adds r0, #0x30                     @ 0807490E
	strb r2, [r0]                      @ 08074910
	adds r1, #1                        @ 08074912
	mov r4, ip                         @ 08074914
	str r1, [r4, #4]                   @ 08074916
	ldrb r2, [r1]                      @ 08074918
	adds r0, #4                        @ 0807491A
	strb r2, [r0]                      @ 0807491C
	adds r0, r1, #1                    @ 0807491E
	str r0, [r4, #4]                   @ 08074920
	ldrb r2, [r1, #1]                  @ 08074922
	mov r3, ip                         @ 08074924
	adds r3, #0x33                     @ 08074926
	strb r2, [r3]                      @ 08074928
	ldrb r1, [r1, #1]                  @ 0807492A
	mov r2, ip                         @ 0807492C
	adds r2, #0x32                     @ 0807492E
	strb r1, [r2]                      @ 08074930
	adds r0, #1                        @ 08074932
	str r0, [r4, #4]                   @ 08074934
	ldrh r1, [r4]                      @ 08074936
	movs r0, #2                        @ 08074938
L_807493A:
	orrs r0, r1                        @ 0807493A
	strh r0, [r4]                      @ 0807493C
	b Cmd_Return                       @ 0807493E
Cmd_DC_VibOff:
	mov r0, ip                         @ 08074940
	ldrh r1, [r0]                      @ 08074942
	ldr r0, L_8074950                  @ 08074944
L_8074946:
	ands r0, r1                        @ 08074946
	mov r1, ip                         @ 08074948
	strh r0, [r1]                      @ 0807494A
	b Cmd_Return                       @ 0807494C
	.hword 0x0000                      @ 0807494E  (padding)
L_8074950:
	.word 0x0000FFFD                  @ 08074950
Cmd_D9_Glide:
	mov r2, ip                         @ 08074954
	ldr r0, [r2, #4]                   @ 08074956
	ldrb r1, [r0]                      @ 08074958
	strb r1, [r2, #0x1c]               @ 0807495A
L_807495C:
	adds r0, #1                        @ 0807495C
	str r0, [r2, #4]                   @ 0807495E
	b Cmd_Return                       @ 08074960
Cmd_DA_GlideOff:
	movs r0, #0                        @ 08074962
	mov r4, ip                         @ 08074964
	strb r0, [r4, #0x1c]               @ 08074966
	b Cmd_Return                       @ 08074968
Cmd_D7_Env:
	mov r1, ip                         @ 0807496A
	ldr r0, [r1, #4]                   @ 0807496C
	ldrb r1, [r0]                      @ 0807496E
	mov r3, ip                         @ 08074970
	adds r3, #0x2b                     @ 08074972
	movs r2, #0                        @ 08074974
	strb r1, [r3]                      @ 08074976
	adds r0, #1                        @ 08074978
	mov r4, ip                         @ 0807497A
	str r0, [r4, #4]                   @ 0807497C
	ldrb r0, [r3]                      @ 0807497E
	mov r1, ip                         @ 08074980
	adds r1, #0x29                     @ 08074982
	strb r0, [r1]                      @ 08074984
	str r2, [r4, #0x24]                @ 08074986
	b Cmd_Return                       @ 08074988

@ D8 v t v t ... : envelope sequence; the stream skips to the first 0
@ after the first byte (a value byte of 0 would end the skip early).
Cmd_D8_EnvSeq:
	mov r1, ip                         @ 0807498A
	ldr r0, [r1, #4]                   @ 0807498C
	str r0, [r1, #0x24]                @ 0807498E
	adds r0, #1                        @ 08074990
	str r0, [r1, #4]                   @ 08074992
	ldrb r0, [r0]                      @ 08074994
	cmp r0, #0                         @ 08074996
	beq L_80749A8                      @ 08074998
L_807499A:
	mov r2, ip                         @ 0807499A
	ldr r0, [r2, #4]                   @ 0807499C
	adds r1, r0, #1                    @ 0807499E
	str r1, [r2, #4]                   @ 080749A0
	ldrb r0, [r0, #1]                  @ 080749A2
	cmp r0, #0                         @ 080749A4
	bne L_807499A                      @ 080749A6
L_80749A8:
	mov r4, ip                         @ 080749A8
	ldr r0, [r4, #4]                   @ 080749AA
L_80749AC:
	adds r0, #1                        @ 080749AC
	str r0, [r4, #4]                   @ 080749AE
	b Cmd_Return                       @ 080749B0
Cmd_E5_RestEnv:
	mov r1, ip                         @ 080749B2
	ldr r0, [r1, #4]                   @ 080749B4
	ldrb r1, [r0]                      @ 080749B6
	mov r2, ip                         @ 080749B8
	adds r2, #0x2d                     @ 080749BA
	strb r1, [r2]                      @ 080749BC
	adds r0, #1                        @ 080749BE
	mov r2, ip                         @ 080749C0
	str r0, [r2, #4]                   @ 080749C2
	b Cmd_Return                       @ 080749C4
Cmd_E4_WaveInline:
	mov r4, ip                         @ 080749C6
	ldrh r1, [r4]                      @ 080749C8
	movs r0, #0x80                     @ 080749CA
	lsls r0, r0, #3                    @ 080749CC
	ands r0, r1                        @ 080749CE
	ldr r1, [r4, #4]                   @ 080749D0
	cmp r0, #0                         @ 080749D2
	beq L_80749D8                      @ 080749D4
	str r1, [r4, #0x20]                @ 080749D6
L_80749D8:
	adds r0, r1, #0                    @ 080749D8
	adds r0, #0x10                     @ 080749DA
	mov r1, ip                         @ 080749DC
	str r0, [r1, #4]                   @ 080749DE
	b Cmd_Return                       @ 080749E0
Cmd_D0_Duty50:
	mov r2, ip                         @ 080749E2
	ldrh r1, [r2]                      @ 080749E4
	movs r0, #0x80                     @ 080749E6
	lsls r0, r0, #3                    @ 080749E8
	ands r0, r1                        @ 080749EA
	cmp r0, #0                         @ 080749EC
	beq L_80749FC                      @ 080749EE
	ldr r0, L_80749F8                  @ 080749F0
	str r0, [r2, #0x20]                @ 080749F2
	b Cmd_Return                       @ 080749F4
	.hword 0x0000                      @ 080749F6  (padding)
L_80749F8:
	.word Wave_Duty50                  @ 080749F8
L_80749FC:
	movs r0, #0x80                     @ 080749FC
	b L_8074A5E                        @ 080749FE
Cmd_D1_Duty25:
	mov r0, ip                         @ 08074A00
	ldrh r1, [r0]                      @ 08074A02
	movs r0, #0x80                     @ 08074A04
	lsls r0, r0, #3                    @ 08074A06
	ands r0, r1                        @ 08074A08
	cmp r0, #0                         @ 08074A0A
	beq L_8074A18                      @ 08074A0C
	ldr r0, L_8074A14                  @ 08074A0E
	b L_8074A3C                        @ 08074A10
	.hword 0x0000                      @ 08074A12  (padding)
L_8074A14:
	.word Wave_Duty25                  @ 08074A14
L_8074A18:
	movs r0, #0x40                     @ 08074A18
	mov r2, ip                         @ 08074A1A
	str r0, [r2, #0x20]                @ 08074A1C
	b Cmd_Return                       @ 08074A1E
Cmd_D2_Duty12:
	mov r4, ip                         @ 08074A20
	ldrh r1, [r4]                      @ 08074A22
	movs r0, #0x80                     @ 08074A24
	lsls r0, r0, #3                    @ 08074A26
	ands r0, r1                        @ 08074A28
	lsls r0, r0, #0x10                 @ 08074A2A
	lsrs r0, r0, #0x10                 @ 08074A2C
	cmp r0, #0                         @ 08074A2E
	beq L_8074A3C                      @ 08074A30
	ldr r0, L_8074A38                  @ 08074A32
	str r0, [r4, #0x20]                @ 08074A34
	b Cmd_Return                       @ 08074A36
L_8074A38:
	.word Wave_Duty12                  @ 08074A38
L_8074A3C:
	mov r1, ip                         @ 08074A3C
	str r0, [r1, #0x20]                @ 08074A3E
	b Cmd_Return                       @ 08074A40
Cmd_D3_Duty75:
	mov r2, ip                         @ 08074A42
	ldrh r1, [r2]                      @ 08074A44
	movs r0, #0x80                     @ 08074A46
	lsls r0, r0, #3                    @ 08074A48
	ands r0, r1                        @ 08074A4A
	cmp r0, #0                         @ 08074A4C
	beq L_8074A5C                      @ 08074A4E
	ldr r0, L_8074A58                  @ 08074A50
	str r0, [r2, #0x20]                @ 08074A52
	b Cmd_Return                       @ 08074A54
	.hword 0x0000                      @ 08074A56  (padding)
L_8074A58:
	.word Wave_Duty25                  @ 08074A58
L_8074A5C:
	movs r0, #0xc0                     @ 08074A5C
L_8074A5E:
	mov r4, ip                         @ 08074A5E
	str r0, [r4, #0x20]                @ 08074A60
	b Cmd_Return                       @ 08074A62
Cmd_D4_ArpOff:
	mov r0, ip                         @ 08074A64
	ldrh r1, [r0]                      @ 08074A66
	ldr r0, L_8074A7C                  @ 08074A68
	ands r0, r1                        @ 08074A6A
	movs r2, #0                        @ 08074A6C
	ldr r1, L_8074A80                  @ 08074A6E
	ands r0, r1                        @ 08074A70
	mov r1, ip                         @ 08074A72
	strh r0, [r1]                      @ 08074A74
	strb r2, [r1, #0x19]               @ 08074A76
	strb r2, [r1, #0x1a]               @ 08074A78
	b Cmd_Return                       @ 08074A7A
L_8074A7C:
	.word 0x0000FFFE                  @ 08074A7C
L_8074A80:
	.word 0x0000FFBF                  @ 08074A80
Cmd_D5_Arp:
	mov r2, ip                         @ 08074A84
	ldr r0, [r2, #4]                   @ 08074A86
	ldrb r4, [r0]                      @ 08074A88
	adds r0, #1                        @ 08074A8A
	str r0, [r2, #4]                   @ 08074A8C
	ldr r3, [r2, #0x44]                @ 08074A8E
	cmp r3, #0                         @ 08074A90
	beq Cmd_Return                     @ 08074A92
	movs r0, #0                        @ 08074A94
	strb r0, [r2, #0x1a]               @ 08074A96
	ldrh r1, [r2]                      @ 08074A98
	ldr r0, L_8074AB8                  @ 08074A9A
	ands r0, r1                        @ 08074A9C
	movs r1, #1                        @ 08074A9E
	movs r2, #0                        @ 08074AA0
	orrs r0, r1                        @ 08074AA2
	mov r1, ip                         @ 08074AA4
	strh r0, [r1]                      @ 08074AA6
	lsls r0, r4, #2                    @ 08074AA8
	adds r0, r0, r3                    @ 08074AAA
	ldr r0, [r0]                       @ 08074AAC
	str r0, [r1, #0x14]                @ 08074AAE
	strb r2, [r1, #0x18]               @ 08074AB0
	strb r2, [r1, #0x19]               @ 08074AB2
	b Cmd_Return                       @ 08074AB4
	.hword 0x0000                      @ 08074AB6  (padding)
L_8074AB8:
	.word 0x0000FFBF                  @ 08074AB8

@ D6 b.. CA|CB: arpeggio written in the stream (offsets, rate 0).
Cmd_D6_ArpInline:
	movs r0, #0                        @ 08074ABC
	mov r2, ip                         @ 08074ABE
	strb r0, [r2, #0x1a]               @ 08074AC0
	ldr r0, [r2, #4]                   @ 08074AC2
	str r0, [r2, #0x14]                @ 08074AC4
	ldrh r2, [r2]                      @ 08074AC6
	movs r0, #1                        @ 08074AC8
	movs r1, #0                        @ 08074ACA
	orrs r0, r2                        @ 08074ACC
	mov r4, ip                         @ 08074ACE
	strh r0, [r4]                      @ 08074AD0
	strb r1, [r4, #0x18]               @ 08074AD2
	strb r1, [r4, #0x19]               @ 08074AD4
L_8074AD6:
	mov r0, ip                         @ 08074AD6
	ldr r1, [r0, #4]                   @ 08074AD8
	ldrb r0, [r1]                      @ 08074ADA
	adds r1, #1                        @ 08074ADC
	mov r2, ip                         @ 08074ADE
	str r1, [r2, #4]                   @ 08074AE0
	adds r0, #0x36                     @ 08074AE2
	lsls r0, r0, #0x18                 @ 08074AE4
	lsrs r0, r0, #0x18                 @ 08074AE6
	cmp r0, #1                         @ 08074AE8
	bhi L_8074AD6                      @ 08074AEA
Cmd_Return:
	pop {r4}                           @ 08074AEC
	pop {r0}                           @ 08074AEE
	bx r0                              @ 08074AF0
	.hword 0x0000                      @ 08074AF2  (padding)

@ ---------------------------------------------------------------------------
@ void Tone_Tick(Tone *ch)
@   When the length runs out, read the stream until a byte ends the tick:
@     00-7F note (ends the tick)        80-AF length 1-48
@     B0-C9 instrument 0-25: run the macro from the song's instrument table
@           through Tone_ExecCmd until CB, then continue the stream
@     CA next order entry (order end 0 -> channel reset)   CB end of stream
@     CC n  instrument n   CD wait (tie)   CE rest   CF n length n
@     D0-E5, E9 -> Tone_ExecCmd          E6/E7/E8 note sequence (abs. notes,
@           a new note every 1/2/3 ticks, ends at CA = loop / CB = hold)
@   Then every tick: envelope sequence, arpeggio, vibrato, glide.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Tone_Tick
Tone_Tick:
	push {r4, r5, r6, r7, lr}          @ 08074AF4
	mov r7, r8                         @ 08074AF6
	push {r7}                          @ 08074AF8
	adds r5, r0, #0                    @ 08074AFA
	ldrb r0, [r5, #9]                  @ 08074AFC
	cmp r0, #0                         @ 08074AFE
	beq L_8074B12                      @ 08074B00
	subs r0, #1                        @ 08074B02
	strb r0, [r5, #9]                  @ 08074B04
	lsls r0, r0, #0x18                 @ 08074B06
	adds r7, r5, #0                    @ 08074B08
	adds r7, #0x24                     @ 08074B0A
	cmp r0, #0                         @ 08074B0C
	beq L_8074B12                      @ 08074B0E
	b TT_Effects                       @ 08074B10
L_8074B12:
	ldrb r0, [r5, #8]                  @ 08074B12
	strb r0, [r5, #9]                  @ 08074B14
	movs r0, #0                        @ 08074B16
	mov r8, r0                         @ 08074B18
	adds r7, r5, #0                    @ 08074B1A
	adds r7, #0x24                     @ 08074B1C
TT_ReadLoop:
	ldr r2, [r5, #4]                   @ 08074B1E
	ldrb r3, [r2]                      @ 08074B20
	adds r2, #1                        @ 08074B22
	str r2, [r5, #4]                   @ 08074B24
	lsls r0, r3, #0x18                 @ 08074B26  byte < 0x80: note
	cmp r0, #0                         @ 08074B28
	blt L_8074B58                      @ 08074B2A
	ldrh r1, [r5]                      @ 08074B2C
	movs r0, #0x40                     @ 08074B2E
	ands r0, r1                        @ 08074B30
	cmp r0, #0                         @ 08074B32
	beq L_8074B44                      @ 08074B34
	ldr r0, L_8074B50                  @ 08074B36
	ands r0, r1                        @ 08074B38
	movs r2, #0                        @ 08074B3A
	ldr r1, L_8074B54                  @ 08074B3C
	ands r0, r1                        @ 08074B3E
	strh r0, [r5]                      @ 08074B40
	strb r2, [r5, #0x19]               @ 08074B42
L_8074B44:
	strb r3, [r5, #0xa]                @ 08074B44
	adds r0, r5, #0                    @ 08074B46
	adds r1, r3, #0                    @ 08074B48
	bl Tone_NoteOn                     @ 08074B4A
	b TT_Effects                       @ 08074B4E
L_8074B50:
	.word 0x0000FFFE                  @ 08074B50
L_8074B54:
	.word 0x0000FFBF                  @ 08074B54
L_8074B58:
	cmp r3, #0xaf                      @ 08074B58  80-AF: length
	bhi L_8074B66                      @ 08074B5A
	adds r0, r3, #0                    @ 08074B5C
	adds r0, #0x81                     @ 08074B5E
	strb r0, [r5, #9]                  @ 08074B60
	strb r0, [r5, #8]                  @ 08074B62
	b TT_Continue                      @ 08074B64
L_8074B66:
	adds r0, r3, #0                    @ 08074B66
	adds r0, #0x50                     @ 08074B68
	lsls r0, r0, #0x18                 @ 08074B6A
	lsrs r0, r0, #0x18                 @ 08074B6C
	cmp r0, #0x19                      @ 08074B6E  B0-C9: instrument
	bhi L_8074BA4                      @ 08074B70
	ldr r1, [r5, #0x48]                @ 08074B72
	cmp r1, #0                         @ 08074B74
	bne L_8074B7A                      @ 08074B76
	b TT_Continue                      @ 08074B78
L_8074B7A:
	lsls r0, r3, #2                    @ 08074B7A
	adds r0, r0, r1                    @ 08074B7C
	ldr r1, L_8074BA0                  @ 08074B7E
	adds r0, r0, r1                    @ 08074B80
	ldr r0, [r0]                       @ 08074B82
	adds r6, r2, #0                    @ 08074B84
	str r0, [r5, #4]                   @ 08074B86
L_8074B88:
	ldr r0, [r5, #4]                   @ 08074B88
	ldrb r4, [r0]                      @ 08074B8A
	adds r0, #1                        @ 08074B8C
	str r0, [r5, #4]                   @ 08074B8E
	adds r0, r5, #0                    @ 08074B90
	adds r1, r4, #0                    @ 08074B92
	bl Tone_ExecCmd                    @ 08074B94  run the macro
	cmp r4, #0xcb                      @ 08074B98  ... until CB
	bne L_8074B88                      @ 08074B9A
	str r6, [r5, #4]                   @ 08074B9C
	b TT_Continue                      @ 08074B9E
L_8074BA0:
	.word 0xFFFFFD40                  @ 08074BA0
L_8074BA4:
	adds r0, r3, #0                    @ 08074BA4
	subs r0, #0xca                     @ 08074BA6
	cmp r0, #0x1e                      @ 08074BA8  CA-E8: jump table
	bls L_8074BAE                      @ 08074BAA
	b TT_Cmd                           @ 08074BAC
L_8074BAE:
	lsls r0, r0, #2                    @ 08074BAE
	ldr r1, L_8074BB8                  @ 08074BB0
	adds r0, r0, r1                    @ 08074BB2
	ldr r0, [r0]                       @ 08074BB4
	mov pc, r0                         @ 08074BB6
L_8074BB8:
	.word ToneTick_JumpTable           @ 08074BB8
ToneTick_JumpTable:
	.word TT_CA_Next                   @ 08074BBC
	.word TT_CB_End                    @ 08074BC0
	.word TT_CC_InstrN                 @ 08074BC4
	.word TT_Effects                   @ 08074BC8
	.word TT_CE_Rest                   @ 08074BCC
	.word TT_CF_Length                 @ 08074BD0
	.word TT_Cmd                       @ 08074BD4
	.word TT_Cmd                       @ 08074BD8
	.word TT_Cmd                       @ 08074BDC
	.word TT_Cmd                       @ 08074BE0
	.word TT_Cmd                       @ 08074BE4
	.word TT_Cmd                       @ 08074BE8
	.word TT_Cmd                       @ 08074BEC
	.word TT_Cmd                       @ 08074BF0
	.word TT_Cmd                       @ 08074BF4
	.word TT_Cmd                       @ 08074BF8
	.word TT_Cmd                       @ 08074BFC
	.word TT_Cmd                       @ 08074C00
	.word TT_Cmd                       @ 08074C04
	.word TT_Cmd                       @ 08074C08
	.word TT_Cmd                       @ 08074C0C
	.word TT_Cmd                       @ 08074C10
	.word TT_Cmd                       @ 08074C14
	.word TT_Cmd                       @ 08074C18
	.word TT_Cmd                       @ 08074C1C
	.word TT_Cmd                       @ 08074C20
	.word TT_Cmd                       @ 08074C24
	.word TT_Cmd                       @ 08074C28
	.word TT_E6_NoteSeq1               @ 08074C2C
	.word TT_E7_NoteSeq2               @ 08074C30
	.word TT_E8_NoteSeq3               @ 08074C34
TT_E8_NoteSeq3:
	movs r0, #0x20                     @ 08074C38
	strb r0, [r5, #0x1a]               @ 08074C3A
	ldr r0, [r5, #4]                   @ 08074C3C
	str r0, [r5, #0x14]                @ 08074C3E
	ldrh r2, [r5]                      @ 08074C40
	movs r0, #0x41                     @ 08074C42
	movs r1, #0                        @ 08074C44
	orrs r0, r2                        @ 08074C46
	strh r0, [r5]                      @ 08074C48
	strb r1, [r5, #0x18]               @ 08074C4A
	strb r1, [r5, #0x19]               @ 08074C4C
L_8074C4E:
	ldr r1, [r5, #4]                   @ 08074C4E
	ldrb r0, [r1]                      @ 08074C50
	adds r1, #1                        @ 08074C52
	str r1, [r5, #4]                   @ 08074C54
	adds r0, #0x36                     @ 08074C56  skip to CA/CB
	lsls r0, r0, #0x18                 @ 08074C58
	lsrs r0, r0, #0x18                 @ 08074C5A
	cmp r0, #1                         @ 08074C5C
	bhi L_8074C4E                      @ 08074C5E
	b TT_NoteSeqStart                  @ 08074C60
TT_E7_NoteSeq2:
	movs r0, #0x10                     @ 08074C62
	strb r0, [r5, #0x1a]               @ 08074C64
	ldr r0, [r5, #4]                   @ 08074C66
	str r0, [r5, #0x14]                @ 08074C68
	ldrh r2, [r5]                      @ 08074C6A
	movs r0, #0x41                     @ 08074C6C
	movs r1, #0                        @ 08074C6E
	orrs r0, r2                        @ 08074C70
	strh r0, [r5]                      @ 08074C72
	strb r1, [r5, #0x18]               @ 08074C74
	strb r1, [r5, #0x19]               @ 08074C76
L_8074C78:
	ldr r1, [r5, #4]                   @ 08074C78
	ldrb r0, [r1]                      @ 08074C7A
	adds r1, #1                        @ 08074C7C
	str r1, [r5, #4]                   @ 08074C7E
	adds r0, #0x36                     @ 08074C80
	lsls r0, r0, #0x18                 @ 08074C82
	lsrs r0, r0, #0x18                 @ 08074C84
	cmp r0, #1                         @ 08074C86
	bhi L_8074C78                      @ 08074C88
	b TT_NoteSeqStart                  @ 08074C8A
TT_E6_NoteSeq1:
	movs r0, #0                        @ 08074C8C
	strb r0, [r5, #0x1a]               @ 08074C8E
	ldr r0, [r5, #4]                   @ 08074C90
	str r0, [r5, #0x14]                @ 08074C92
	ldrh r2, [r5]                      @ 08074C94
	movs r0, #0x41                     @ 08074C96
	movs r1, #0                        @ 08074C98
	orrs r0, r2                        @ 08074C9A
	strh r0, [r5]                      @ 08074C9C
	strb r1, [r5, #0x18]               @ 08074C9E
	strb r1, [r5, #0x19]               @ 08074CA0
L_8074CA2:
	ldr r1, [r5, #4]                   @ 08074CA2
	ldrb r0, [r1]                      @ 08074CA4
	adds r1, #1                        @ 08074CA6
	str r1, [r5, #4]                   @ 08074CA8
	adds r0, #0x36                     @ 08074CAA
	lsls r0, r0, #0x18                 @ 08074CAC
	lsrs r0, r0, #0x18                 @ 08074CAE
	cmp r0, #1                         @ 08074CB0
	bhi L_8074CA2                      @ 08074CB2
TT_NoteSeqStart:
	adds r0, r5, #0                    @ 08074CB4
	movs r1, #0                        @ 08074CB6
	bl Tone_NoteOn                     @ 08074CB8
	b TT_Effects                       @ 08074CBC
TT_CF_Length:
	ldr r0, [r5, #4]                   @ 08074CBE
	ldrb r1, [r0]                      @ 08074CC0
	strb r1, [r5, #9]                  @ 08074CC2
	ldrb r1, [r0]                      @ 08074CC4
	strb r1, [r5, #8]                  @ 08074CC6
	adds r0, #1                        @ 08074CC8
	str r0, [r5, #4]                   @ 08074CCA
	b TT_Continue                      @ 08074CCC
TT_CB_End:
	movs r0, #0                        @ 08074CCE
	str r0, [r5, #4]                   @ 08074CD0
	b TT_Effects                       @ 08074CD2
TT_CC_InstrN:
	ldr r1, [r5, #4]                   @ 08074CD4
	ldrb r0, [r1]                      @ 08074CD6
	adds r1, #1                        @ 08074CD8
	str r1, [r5, #4]                   @ 08074CDA
	ldr r2, [r5, #0x48]                @ 08074CDC
	cmp r2, #0                         @ 08074CDE
	beq TT_Continue                    @ 08074CE0
	lsls r0, r0, #2                    @ 08074CE2
	adds r0, r0, r2                    @ 08074CE4
	ldr r0, [r0]                       @ 08074CE6
	adds r6, r1, #0                    @ 08074CE8
	str r0, [r5, #4]                   @ 08074CEA
L_8074CEC:
	ldr r0, [r5, #4]                   @ 08074CEC
	ldrb r4, [r0]                      @ 08074CEE
	adds r0, #1                        @ 08074CF0
	str r0, [r5, #4]                   @ 08074CF2
	adds r0, r5, #0                    @ 08074CF4
	adds r1, r4, #0                    @ 08074CF6
	bl Tone_ExecCmd                    @ 08074CF8
	cmp r4, #0xcb                      @ 08074CFC
	bne L_8074CEC                      @ 08074CFE
	str r6, [r5, #4]                   @ 08074D00
	b TT_Continue                      @ 08074D02
TT_CE_Rest:
	ldrb r0, [r7, #9]                  @ 08074D04  CE rest: NRx2 = rest value, sequence paused
	strb r0, [r7, #7]                  @ 08074D06
	movs r0, #0xff                     @ 08074D08
	strb r0, [r7, #6]                  @ 08074D0A
	movs r0, #1                        @ 08074D0C
	strb r0, [r7, #8]                  @ 08074D0E
	b TT_Effects                       @ 08074D10
TT_CA_Next:
	adds r2, r5, #0                    @ 08074D12
	adds r2, #0x38                     @ 08074D14
	ldr r3, [r5, #0x38]                @ 08074D16
	ldrb r0, [r2, #4]                  @ 08074D18
	adds r1, r0, #1                    @ 08074D1A
	strb r1, [r2, #4]                  @ 08074D1C
	lsls r0, r0, #0x18                 @ 08074D1E
	lsrs r0, r0, #0x16                 @ 08074D20
	adds r0, r0, r3                    @ 08074D22
	ldr r0, [r0]                       @ 08074D24
	cmp r0, #1                         @ 08074D26
	bne L_8074D3E                      @ 08074D28
	ldrb r0, [r2, #4]                  @ 08074D2A
	lsls r0, r0, #2                    @ 08074D2C
	adds r0, r0, r3                    @ 08074D2E
	ldr r0, [r0]                       @ 08074D30
	adds r1, r0, #1                    @ 08074D32
	strb r1, [r2, #4]                  @ 08074D34
	lsls r0, r0, #0x18                 @ 08074D36
	lsrs r0, r0, #0x16                 @ 08074D38
	adds r0, r0, r3                    @ 08074D3A
	ldr r0, [r0]                       @ 08074D3C
L_8074D3E:
	str r0, [r5, #4]                   @ 08074D3E
	cmp r0, #0                         @ 08074D40
	bne TT_Continue                    @ 08074D42
	movs r2, #1                        @ 08074D44
	mov r8, r2                         @ 08074D46
	adds r0, r5, #0                    @ 08074D48
	bl Tone_Reset                      @ 08074D4A  order list ended: reset the channel
	b TT_Continue                      @ 08074D4E
TT_Cmd:
	adds r0, r5, #0                    @ 08074D50
	adds r1, r3, #0                    @ 08074D52
	bl Tone_ExecCmd                    @ 08074D54
TT_Continue:
	mov r0, r8                         @ 08074D58
	cmp r0, #0                         @ 08074D5A
	bne TT_Effects                     @ 08074D5C
	b TT_ReadLoop                      @ 08074D5E
TT_Effects:
	adds r0, r7, #0                    @ 08074D60
	bl EnvSeq_Tick                     @ 08074D62
	ldrh r1, [r5]                      @ 08074D66
	movs r0, #1                        @ 08074D68
	ands r0, r1                        @ 08074D6A
	cmp r0, #0                         @ 08074D6C
	beq L_8074D76                      @ 08074D6E
	adds r0, r5, #0                    @ 08074D70
	bl Arp_Tick                        @ 08074D72  arpeggio
L_8074D76:
	ldrh r1, [r5]                      @ 08074D76
	movs r0, #2                        @ 08074D78
	ands r0, r1                        @ 08074D7A
	cmp r0, #0                         @ 08074D7C
	beq L_8074DAE                      @ 08074D7E
	adds r1, r5, #0                    @ 08074D80
	adds r1, #0x30                     @ 08074D82
	ldrb r0, [r1]                      @ 08074D84
	cmp r0, #0                         @ 08074D86
	bne L_8074DAA                      @ 08074D88
	ldrb r0, [r1, #2]                  @ 08074D8A
	cmp r0, #0                         @ 08074D8C
	bne L_8074D9A                      @ 08074D8E
	ldrb r0, [r1, #3]                  @ 08074D90
	strb r0, [r1, #2]                  @ 08074D92
	ldrb r0, [r1, #4]                  @ 08074D94
	rsbs r0, r0, #0                    @ 08074D96
	strb r0, [r1, #4]                  @ 08074D98
L_8074D9A:
	ldrb r0, [r1, #2]                  @ 08074D9A
	subs r0, #1                        @ 08074D9C
	strb r0, [r1, #2]                  @ 08074D9E
	ldrb r0, [r1, #4]                  @ 08074DA0
	ldrb r2, [r1, #5]                  @ 08074DA2
	adds r0, r0, r2                    @ 08074DA4
	strb r0, [r1, #5]                  @ 08074DA6
	b L_8074DAE                        @ 08074DA8
L_8074DAA:
	subs r0, #1                        @ 08074DAA
	strb r0, [r1]                      @ 08074DAC
L_8074DAE:
	ldrb r1, [r5, #0x1c]               @ 08074DAE
	movs r0, #0x1c                     @ 08074DB0
	ldrsb r0, [r5, r0]                 @ 08074DB2
	cmp r0, #0                         @ 08074DB4  glide
	beq L_8074DBE                      @ 08074DB6
	ldrb r2, [r5, #0x1d]               @ 08074DB8
	adds r0, r1, r2                    @ 08074DBA
	strb r0, [r5, #0x1d]               @ 08074DBC
L_8074DBE:
	pop {r3}                           @ 08074DBE
	mov r8, r3                         @ 08074DC0
	pop {r4, r5, r6, r7}               @ 08074DC2
	pop {r0}                           @ 08074DC4
	bx r0                              @ 08074DC6

@ ---------------------------------------------------------------------------
@ void Noise_ResetDrum(Noise *ch)    before every drum: envelope = 8 (silent,
@   write pending), drum pointer/timer, glide cleared, 15-bit noise.
@   Vibrato (flag b1, +24..+29) is NOT cleared.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Noise_ResetDrum
Noise_ResetDrum:
	adds r3, r0, #0                    @ 08074DC8
	adds r3, #0x18                     @ 08074DCA
	movs r1, #0                        @ 08074DCC
	str r1, [r0, #0x18]                @ 08074DCE
	strb r1, [r3, #4]                  @ 08074DD0
	strb r1, [r3, #5]                  @ 08074DD2
	strb r1, [r3, #6]                  @ 08074DD4
	movs r2, #8                        @ 08074DD6
	strb r2, [r3, #7]                  @ 08074DD8
	strb r2, [r3, #9]                  @ 08074DDA
	movs r2, #1                        @ 08074DDC
	strb r2, [r3, #8]                  @ 08074DDE
	str r1, [r0, #0xc]                 @ 08074DE0
	strb r1, [r0, #0x11]               @ 08074DE2
	strb r1, [r0, #0x13]               @ 08074DE4
	strb r1, [r0, #0x14]               @ 08074DE6
	ldrh r2, [r0]                      @ 08074DE8
	ldr r1, L_8074DF4                  @ 08074DEA
	ands r1, r2                        @ 08074DEC
	strh r1, [r0]                      @ 08074DEE
	bx lr                              @ 08074DF0
	.hword 0x0000                      @ 08074DF2  (padding)
L_8074DF4:
	.word 0x0000FFF7                  @ 08074DF4

@ ---------------------------------------------------------------------------
@ void Noise_TrackTick(Noise *ch)
@     00 wait   01-7F drum n (macro drumtable[n-1])   80-AF length
@     CA next   CB end   CD/CE wait   CF n length   E0-E2 pan; others ignored
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Noise_TrackTick
Noise_TrackTick:
	push {r4, r5, r6, lr}              @ 08074DF8
	adds r5, r0, #0                    @ 08074DFA
	ldrb r0, [r5, #9]                  @ 08074DFC
	cmp r0, #0                         @ 08074DFE
	beq L_8074E0E                      @ 08074E00
	subs r0, #1                        @ 08074E02
	strb r0, [r5, #9]                  @ 08074E04
	lsls r0, r0, #0x18                 @ 08074E06
	cmp r0, #0                         @ 08074E08
	beq L_8074E0E                      @ 08074E0A
	b NT_Return                        @ 08074E0C
L_8074E0E:
	ldrb r0, [r5, #8]                  @ 08074E0E
	strb r0, [r5, #9]                  @ 08074E10
	movs r6, #0                        @ 08074E12
NT_ReadLoop:
	ldr r0, [r5, #4]                   @ 08074E14
	ldrb r4, [r0]                      @ 08074E16
	adds r1, r4, #0                    @ 08074E18
	adds r0, #1                        @ 08074E1A
	str r0, [r5, #4]                   @ 08074E1C
	lsls r0, r4, #0x18                 @ 08074E1E
	cmp r0, #0                         @ 08074E20
	blt L_8074E46                      @ 08074E22
	cmp r4, #0                         @ 08074E24
	bne L_8074E2A                      @ 08074E26
	b NT_Return                        @ 08074E28
L_8074E2A:
	ldr r0, [r5, #0x38]                @ 08074E2A
	cmp r0, #0                         @ 08074E2C
	bne L_8074E32                      @ 08074E2E
	b NT_Return                        @ 08074E30
L_8074E32:
	adds r0, r5, #0                    @ 08074E32
	bl Noise_ResetDrum                 @ 08074E34
	ldr r0, [r5, #0x38]                @ 08074E38
	lsls r1, r4, #2                    @ 08074E3A
	adds r1, r1, r0                    @ 08074E3C
	subs r1, #4                        @ 08074E3E
	ldr r0, [r1]                       @ 08074E40
	str r0, [r5, #0xc]                 @ 08074E42
	b NT_Return                        @ 08074E44
L_8074E46:
	cmp r4, #0xaf                      @ 08074E46
	bhi L_8074E54                      @ 08074E48
	adds r0, r4, #0                    @ 08074E4A
	adds r0, #0x81                     @ 08074E4C
	strb r0, [r5, #9]                  @ 08074E4E
	strb r0, [r5, #8]                  @ 08074E50
	b NT_Continue                      @ 08074E52
L_8074E54:
	adds r0, r1, #0                    @ 08074E54
	subs r0, #0xca                     @ 08074E56
	cmp r0, #0x18                      @ 08074E58
	bhi NT_Continue                    @ 08074E5A
	lsls r0, r0, #2                    @ 08074E5C
	ldr r1, L_8074E68                  @ 08074E5E
	adds r0, r0, r1                    @ 08074E60
	ldr r0, [r0]                       @ 08074E62
	mov pc, r0                         @ 08074E64
	.hword 0x0000                      @ 08074E66  (padding)
L_8074E68:
	.word NoiseTrack_JumpTable         @ 08074E68
NoiseTrack_JumpTable:
	.word NT_CA_Next                   @ 08074E6C
	.word NT_CB_End                    @ 08074E70
	.word NT_Continue                  @ 08074E74
	.word NT_Return                    @ 08074E78
	.word NT_Return                    @ 08074E7C
	.word NT_CF_Length                 @ 08074E80
	.word NT_Continue                  @ 08074E84
	.word NT_Continue                  @ 08074E88
	.word NT_Continue                  @ 08074E8C
	.word NT_Continue                  @ 08074E90
	.word NT_Continue                  @ 08074E94
	.word NT_Continue                  @ 08074E98
	.word NT_Continue                  @ 08074E9C
	.word NT_Continue                  @ 08074EA0
	.word NT_Continue                  @ 08074EA4
	.word NT_Continue                  @ 08074EA8
	.word NT_Continue                  @ 08074EAC
	.word NT_Continue                  @ 08074EB0
	.word NT_Continue                  @ 08074EB4
	.word NT_Continue                  @ 08074EB8
	.word NT_Continue                  @ 08074EBC
	.word NT_Continue                  @ 08074EC0
	.word NT_E0_PanC                   @ 08074EC4
	.word NT_E1_PanL                   @ 08074EC8
	.word NT_E2_PanR                   @ 08074ECC
NT_CF_Length:
	ldr r0, [r5, #4]                   @ 08074ED0
	ldrb r1, [r0]                      @ 08074ED2
	strb r1, [r5, #9]                  @ 08074ED4
	ldrb r1, [r0]                      @ 08074ED6
	strb r1, [r5, #8]                  @ 08074ED8
	adds r0, #1                        @ 08074EDA
	str r0, [r5, #4]                   @ 08074EDC
	b NT_Continue                      @ 08074EDE
NT_CB_End:
	movs r0, #0                        @ 08074EE0
	str r0, [r5, #4]                   @ 08074EE2
	b NT_Return                        @ 08074EE4
NT_CA_Next:
	adds r2, r5, #0                    @ 08074EE6
	adds r2, #0x2c                     @ 08074EE8
	ldr r3, [r5, #0x2c]                @ 08074EEA
	ldrb r0, [r2, #4]                  @ 08074EEC
	adds r1, r0, #1                    @ 08074EEE
	strb r1, [r2, #4]                  @ 08074EF0
	lsls r0, r0, #0x18                 @ 08074EF2
	lsrs r0, r0, #0x16                 @ 08074EF4
	adds r0, r0, r3                    @ 08074EF6
	ldr r0, [r0]                       @ 08074EF8
	cmp r0, #1                         @ 08074EFA
	bne L_8074F12                      @ 08074EFC
	ldrb r0, [r2, #4]                  @ 08074EFE
	lsls r0, r0, #2                    @ 08074F00
	adds r0, r0, r3                    @ 08074F02
	ldr r0, [r0]                       @ 08074F04
	adds r1, r0, #1                    @ 08074F06
	strb r1, [r2, #4]                  @ 08074F08
	lsls r0, r0, #0x18                 @ 08074F0A
	lsrs r0, r0, #0x16                 @ 08074F0C
	adds r0, r0, r3                    @ 08074F0E
	ldr r0, [r0]                       @ 08074F10
L_8074F12:
	str r0, [r5, #4]                   @ 08074F12
	cmp r0, #0                         @ 08074F14
	bne NT_Continue                    @ 08074F16
	b NT_Return                        @ 08074F18
NT_E0_PanC:
	adds r1, r5, #0                    @ 08074F1A
	adds r1, #0x34                     @ 08074F1C
	movs r0, #0x11                     @ 08074F1E
	b L_8074F30                        @ 08074F20
NT_E1_PanL:
	adds r1, r5, #0                    @ 08074F22
	adds r1, #0x34                     @ 08074F24
	movs r0, #0x10                     @ 08074F26
	b L_8074F30                        @ 08074F28
NT_E2_PanR:
	adds r1, r5, #0                    @ 08074F2A
	adds r1, #0x34                     @ 08074F2C
	movs r0, #1                        @ 08074F2E
L_8074F30:
	strb r0, [r1]                      @ 08074F30
NT_Continue:
	cmp r6, #0                         @ 08074F32
	bne NT_Return                      @ 08074F34
	b NT_ReadLoop                      @ 08074F36
NT_Return:
	pop {r4, r5, r6}                   @ 08074F38
	pop {r0}                           @ 08074F3A
	bx r0                              @ 08074F3C
	.hword 0x0000                      @ 08074F3E  (padding)

@ ---------------------------------------------------------------------------
@ void Noise_DrumTick(Noise *ch)     runs the drum macro (+0C):
@     00-7F noise note (index into NoiseTable; restarts envelope, vibrato)
@     80-AF length  CB end of drum  CD/CE wait  CF n length
@     D0 15-bit  D1 7-bit  D7 v env  D8 env sequence  D9 n glide
@     DB d,s,p vibrato  DC vibrato off  E0-E2 pan  E5 n rest value
@   Then every tick: envelope sequence, vibrato, glide.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Noise_DrumTick
Noise_DrumTick:
	push {r4, r5, r6, lr}              @ 08074F40
	adds r4, r0, #0                    @ 08074F42
	ldrb r0, [r4, #0x11]               @ 08074F44
	cmp r0, #0                         @ 08074F46
	beq L_8074F5A                      @ 08074F48
	subs r0, #1                        @ 08074F4A
	strb r0, [r4, #0x11]               @ 08074F4C
	lsls r0, r0, #0x18                 @ 08074F4E
	adds r5, r4, #0                    @ 08074F50
	adds r5, #0x18                     @ 08074F52
	cmp r0, #0                         @ 08074F54
	beq L_8074F5A                      @ 08074F56
	b DT_Effects                       @ 08074F58
L_8074F5A:
	ldrb r0, [r4, #0x10]               @ 08074F5A
	strb r0, [r4, #0x11]               @ 08074F5C
	movs r6, #0                        @ 08074F5E
	adds r5, r4, #0                    @ 08074F60
	adds r5, #0x18                     @ 08074F62
DT_ReadLoop:
	ldr r0, [r4, #0xc]                 @ 08074F64
	ldrb r1, [r0]                      @ 08074F66
	adds r2, r1, #0                    @ 08074F68
	adds r0, #1                        @ 08074F6A
	str r0, [r4, #0xc]                 @ 08074F6C
	lsls r0, r1, #0x18                 @ 08074F6E
	cmp r0, #0                         @ 08074F70
	blt L_8074FB8                      @ 08074F72
	strb r1, [r4, #0x12]               @ 08074F74
	adds r1, r5, #0                    @ 08074F76
	ldr r0, [r4, #0x18]                @ 08074F78
	cmp r0, #0                         @ 08074F7A
	beq L_8074F96                      @ 08074F7C
	movs r0, #1                        @ 08074F7E
	strb r0, [r5, #4]                  @ 08074F80
	ldr r0, [r4, #0x18]                @ 08074F82
	ldrb r0, [r0]                      @ 08074F84
	strb r0, [r5, #7]                  @ 08074F86
	movs r0, #2                        @ 08074F88
	strb r0, [r5, #4]                  @ 08074F8A
	ldr r0, [r4, #0x18]                @ 08074F8C
	ldrb r0, [r0, #1]                  @ 08074F8E
	strb r0, [r5, #5]                  @ 08074F90
	strb r0, [r5, #6]                  @ 08074F92
	b L_8074F9A                        @ 08074F94
L_8074F96:
	ldrb r0, [r5, #5]                  @ 08074F96
	strb r0, [r5, #7]                  @ 08074F98
L_8074F9A:
	movs r2, #0                        @ 08074F9A
	movs r0, #1                        @ 08074F9C
	strb r0, [r1, #8]                  @ 08074F9E
	adds r1, r4, #0                    @ 08074FA0
	adds r1, #0x24                     @ 08074FA2
	ldrb r0, [r1, #1]                  @ 08074FA4
	strb r0, [r1]                      @ 08074FA6
	ldrb r0, [r1, #3]                  @ 08074FA8
	lsrs r0, r0, #1                    @ 08074FAA
	strb r0, [r1, #2]                  @ 08074FAC
	strb r2, [r1, #5]                  @ 08074FAE
	ldrb r0, [r1, #4]                  @ 08074FB0
	rsbs r0, r0, #0                    @ 08074FB2
	strb r0, [r1, #4]                  @ 08074FB4
	b DT_Effects                       @ 08074FB6
L_8074FB8:
	cmp r1, #0xaf                      @ 08074FB8
	bhi L_8074FC6                      @ 08074FBA
	adds r0, r1, #0                    @ 08074FBC
	adds r0, #0x81                     @ 08074FBE
	strb r0, [r4, #0x11]               @ 08074FC0
	strb r0, [r4, #0x10]               @ 08074FC2
	b DT_Continue                      @ 08074FC4
L_8074FC6:
	adds r0, r2, #0                    @ 08074FC6
	subs r0, #0xcb                     @ 08074FC8
	cmp r0, #0x1a                      @ 08074FCA
	bls L_8074FD0                      @ 08074FCC
	b DT_Continue                      @ 08074FCE
L_8074FD0:
	lsls r0, r0, #2                    @ 08074FD0
	ldr r1, L_8074FDC                  @ 08074FD2
	adds r0, r0, r1                    @ 08074FD4
	ldr r0, [r0]                       @ 08074FD6
	mov pc, r0                         @ 08074FD8
	.hword 0x0000                      @ 08074FDA  (padding)
L_8074FDC:
	.word Drum_JumpTable               @ 08074FDC
Drum_JumpTable:
	.word DT_CB_End                    @ 08074FE0
	.word DT_Continue                  @ 08074FE4
	.word DT_Effects                   @ 08074FE8
	.word DT_Effects                   @ 08074FEC
	.word DT_CF_Length                 @ 08074FF0
	.word DT_D0_Noise15                @ 08074FF4
	.word DT_D1_Noise7                 @ 08074FF8
	.word DT_Continue                  @ 08074FFC
	.word DT_Continue                  @ 08075000
	.word DT_Continue                  @ 08075004
	.word DT_Continue                  @ 08075008
	.word DT_Continue                  @ 0807500C
	.word DT_D7_Env                    @ 08075010
	.word DT_D8_EnvSeq                 @ 08075014
	.word DT_D9_Glide                  @ 08075018
	.word DT_Continue                  @ 0807501C
	.word DT_DB_Vibrato                @ 08075020
	.word DT_DC_VibOff                 @ 08075024
	.word DT_Continue                  @ 08075028
	.word DT_Continue                  @ 0807502C
	.word DT_Continue                  @ 08075030
	.word DT_E0_PanC                   @ 08075034
	.word DT_E1_PanL                   @ 08075038
	.word DT_E2_PanR                   @ 0807503C
	.word DT_Continue                  @ 08075040
	.word DT_Continue                  @ 08075044
	.word DT_E5_RestEnv                @ 08075048
DT_D0_Noise15:
	ldrh r1, [r4]                      @ 0807504C
	ldr r0, L_8075054                  @ 0807504E
	b L_80750A0                        @ 08075050
	.hword 0x0000                      @ 08075052  (padding)
L_8075054:
	.word 0x0000FFF7                  @ 08075054
DT_D1_Noise7:
	ldrh r1, [r4]                      @ 08075058
	movs r0, #8                        @ 0807505A
	b L_8075096                        @ 0807505C
DT_DB_Vibrato:
	ldr r1, [r4, #0xc]                 @ 0807505E
	ldrb r0, [r1]                      @ 08075060
	adds r2, r4, #0                    @ 08075062
	adds r2, #0x25                     @ 08075064
	strb r0, [r2]                      @ 08075066
	ldrb r2, [r1]                      @ 08075068
	adds r0, r4, #0                    @ 0807506A
	adds r0, #0x24                     @ 0807506C
	strb r2, [r0]                      @ 0807506E
	adds r1, #1                        @ 08075070
	str r1, [r4, #0xc]                 @ 08075072
	ldrb r2, [r1]                      @ 08075074
	adds r0, #4                        @ 08075076
	strb r2, [r0]                      @ 08075078
	adds r2, r1, #1                    @ 0807507A
	str r2, [r4, #0xc]                 @ 0807507C
	ldrb r0, [r1, #1]                  @ 0807507E
	adds r3, r4, #0                    @ 08075080
	adds r3, #0x27                     @ 08075082
	strb r0, [r3]                      @ 08075084
	ldrb r0, [r1, #1]                  @ 08075086
	adds r1, r4, #0                    @ 08075088
	adds r1, #0x26                     @ 0807508A
	strb r0, [r1]                      @ 0807508C
	adds r2, #1                        @ 0807508E
	str r2, [r4, #0xc]                 @ 08075090
	ldrh r1, [r4]                      @ 08075092
	movs r0, #2                        @ 08075094
L_8075096:
	orrs r0, r1                        @ 08075096
	strh r0, [r4]                      @ 08075098
	b DT_Continue                      @ 0807509A
DT_DC_VibOff:
	ldrh r1, [r4]                      @ 0807509C
	ldr r0, L_80750A8                  @ 0807509E
L_80750A0:
	ands r0, r1                        @ 080750A0
	strh r0, [r4]                      @ 080750A2
	b DT_Continue                      @ 080750A4
	.hword 0x0000                      @ 080750A6  (padding)
L_80750A8:
	.word 0x0000FFFD                  @ 080750A8
DT_D7_Env:
	ldr r0, [r4, #0xc]                 @ 080750AC
	ldrb r1, [r0]                      @ 080750AE
	movs r2, #0                        @ 080750B0
	strb r1, [r4, #0x1f]               @ 080750B2
	adds r0, #1                        @ 080750B4
	str r0, [r4, #0xc]                 @ 080750B6
	strb r1, [r4, #0x1d]               @ 080750B8
	str r2, [r4, #0x18]                @ 080750BA
	b DT_Continue                      @ 080750BC
DT_D8_EnvSeq:
	ldr r0, [r4, #0xc]                 @ 080750BE
	str r0, [r4, #0x18]                @ 080750C0
	adds r0, #1                        @ 080750C2
	str r0, [r4, #0xc]                 @ 080750C4
	ldrb r0, [r0]                      @ 080750C6
	cmp r0, #0                         @ 080750C8
	beq L_80750D8                      @ 080750CA
L_80750CC:
	ldr r0, [r4, #0xc]                 @ 080750CC
	adds r1, r0, #1                    @ 080750CE
	str r1, [r4, #0xc]                 @ 080750D0
	ldrb r0, [r0, #1]                  @ 080750D2
	cmp r0, #0                         @ 080750D4
	bne L_80750CC                      @ 080750D6
L_80750D8:
	ldr r0, [r4, #0xc]                 @ 080750D8
	b L_80750F2                        @ 080750DA
DT_E5_RestEnv:
	ldr r0, [r4, #0xc]                 @ 080750DC
	ldrb r1, [r0]                      @ 080750DE
	adds r2, r4, #0                    @ 080750E0
	adds r2, #0x21                     @ 080750E2
	strb r1, [r2]                      @ 080750E4
	b L_80750F2                        @ 080750E6
DT_CF_Length:
	ldr r0, [r4, #0xc]                 @ 080750E8
	ldrb r1, [r0]                      @ 080750EA
	strb r1, [r4, #0x11]               @ 080750EC
	ldrb r1, [r0]                      @ 080750EE
	strb r1, [r4, #0x10]               @ 080750F0
L_80750F2:
	adds r0, #1                        @ 080750F2
	str r0, [r4, #0xc]                 @ 080750F4
	b DT_Continue                      @ 080750F6
DT_CB_End:
	movs r0, #0                        @ 080750F8
	str r0, [r4, #0xc]                 @ 080750FA
	b DT_Effects                       @ 080750FC
DT_E0_PanC:
	adds r1, r4, #0                    @ 080750FE
	adds r1, #0x34                     @ 08075100
	movs r0, #0x11                     @ 08075102
	strb r0, [r1]                      @ 08075104
	b DT_Continue                      @ 08075106
DT_E1_PanL:
	adds r1, r4, #0                    @ 08075108
	adds r1, #0x34                     @ 0807510A
	movs r0, #0x10                     @ 0807510C
	strb r0, [r1]                      @ 0807510E
	b DT_Continue                      @ 08075110
DT_E2_PanR:
	adds r1, r4, #0                    @ 08075112
	adds r1, #0x34                     @ 08075114
	movs r0, #1                        @ 08075116
	strb r0, [r1]                      @ 08075118
	b DT_Continue                      @ 0807511A
DT_D9_Glide:
	ldr r1, [r4, #0xc]                 @ 0807511C
	ldrb r0, [r1]                      @ 0807511E
	strb r0, [r4, #0x13]               @ 08075120
	adds r1, #1                        @ 08075122
	str r1, [r4, #0xc]                 @ 08075124
DT_Continue:
	cmp r6, #0                         @ 08075126
	bne DT_Effects                     @ 08075128
	b DT_ReadLoop                      @ 0807512A
DT_Effects:
	adds r0, r5, #0                    @ 0807512C
	bl EnvSeq_Tick                     @ 0807512E
	ldrh r1, [r4]                      @ 08075132
	movs r0, #2                        @ 08075134
	ands r0, r1                        @ 08075136
	cmp r0, #0                         @ 08075138
	beq L_807516A                      @ 0807513A
	adds r1, r4, #0                    @ 0807513C
	adds r1, #0x24                     @ 0807513E
	ldrb r0, [r1]                      @ 08075140
	cmp r0, #0                         @ 08075142
	bne L_8075166                      @ 08075144
	ldrb r0, [r1, #2]                  @ 08075146
	cmp r0, #0                         @ 08075148
	bne L_8075156                      @ 0807514A
	ldrb r0, [r1, #3]                  @ 0807514C
	strb r0, [r1, #2]                  @ 0807514E
	ldrb r0, [r1, #4]                  @ 08075150
	rsbs r0, r0, #0                    @ 08075152
	strb r0, [r1, #4]                  @ 08075154
L_8075156:
	ldrb r0, [r1, #2]                  @ 08075156
	subs r0, #1                        @ 08075158
	strb r0, [r1, #2]                  @ 0807515A
	ldrb r0, [r1, #4]                  @ 0807515C
	ldrb r2, [r1, #5]                  @ 0807515E
	adds r0, r0, r2                    @ 08075160
	strb r0, [r1, #5]                  @ 08075162
	b L_807516A                        @ 08075164
L_8075166:
	subs r0, #1                        @ 08075166
	strb r0, [r1]                      @ 08075168
L_807516A:
	ldrb r1, [r4, #0x13]               @ 0807516A
	movs r0, #0x13                     @ 0807516C
	ldrsb r0, [r4, r0]                 @ 0807516E
	cmp r0, #0                         @ 08075170
	beq L_807517A                      @ 08075172
	ldrb r2, [r4, #0x14]               @ 08075174
	adds r0, r1, r2                    @ 08075176
	strb r0, [r4, #0x14]               @ 08075178
L_807517A:
	pop {r4, r5, r6}                   @ 0807517A
	pop {r0}                           @ 0807517C
	bx r0                              @ 0807517E

@ ---------------------------------------------------------------------------
@ void Pcm_Tick(Pcm *ch)
@     00 wait   01-7F play sample n (ends the tick)   80-AF length
@     CA next   CB end   CD wait   CE stop sample   CF n length
@     D0 hold: the next event waits until the sample has finished
@     E0-E2 pan; others ignored
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Pcm_Tick
Pcm_Tick:
	push {r4, r5, lr}                  @ 08075180
	adds r2, r0, #0                    @ 08075182
	ldrh r1, [r2, #2]                  @ 08075184
	movs r0, #0x20                     @ 08075186
	ands r0, r1                        @ 08075188
	cmp r0, #0                         @ 0807518A
	beq L_807519A                      @ 0807518C
	ldrb r0, [r2]                      @ 0807518E
	cmp r0, #0                         @ 08075190
	beq L_80751A4                      @ 08075192
	movs r0, #0                        @ 08075194
	strb r0, [r2]                      @ 08075196
	b L_80751A2                        @ 08075198
L_807519A:
	ldrb r0, [r2, #9]                  @ 0807519A
	cmp r0, #0                         @ 0807519C
	beq L_80751AC                      @ 0807519E
	subs r0, #1                        @ 080751A0
L_80751A2:
	strb r0, [r2, #9]                  @ 080751A2
L_80751A4:
	ldrb r0, [r2, #9]                  @ 080751A4
	cmp r0, #0                         @ 080751A6
	beq L_80751AC                      @ 080751A8
	b PT_Return                        @ 080751AA
L_80751AC:
	ldrb r0, [r2, #8]                  @ 080751AC
	strb r0, [r2, #9]                  @ 080751AE
	movs r5, #0                        @ 080751B0
PT_ReadLoop:
	ldr r0, [r2, #4]                   @ 080751B2
	ldrb r1, [r0]                      @ 080751B4
	adds r3, r1, #0                    @ 080751B6
	adds r0, #1                        @ 080751B8
	str r0, [r2, #4]                   @ 080751BA
	lsls r0, r1, #0x18                 @ 080751BC
	cmp r0, #0                         @ 080751BE
	blt L_80751CC                      @ 080751C0
	cmp r1, #0                         @ 080751C2
	bne L_80751C8                      @ 080751C4
	b PT_Return                        @ 080751C6
L_80751C8:
	strb r1, [r2, #0x10]               @ 080751C8
	b PT_Return                        @ 080751CA
L_80751CC:
	cmp r1, #0xaf                      @ 080751CC
	bhi L_80751DA                      @ 080751CE
	adds r0, r1, #0                    @ 080751D0
	adds r0, #0x81                     @ 080751D2
	strb r0, [r2, #9]                  @ 080751D4
	strb r0, [r2, #8]                  @ 080751D6
	b L_8075272                        @ 080751D8
L_80751DA:
	adds r0, r3, #0                    @ 080751DA
	subs r0, #0xca                     @ 080751DC
	cmp r0, #0x18                      @ 080751DE
	bhi PT_Continue                    @ 080751E0
	lsls r0, r0, #2                    @ 080751E2
	ldr r1, L_80751EC                  @ 080751E4
	adds r0, r0, r1                    @ 080751E6
	ldr r0, [r0]                       @ 080751E8
	mov pc, r0                         @ 080751EA
L_80751EC:
	.word PcmTick_JumpTable            @ 080751EC
PcmTick_JumpTable:
	.word PT_CA_Next                   @ 080751F0
	.word PT_CB_End                    @ 080751F4
	.word PT_Continue                  @ 080751F8
	.word PT_Return                    @ 080751FC
	.word PT_CE_Stop                   @ 08075200
	.word PT_CF_Length                 @ 08075204
	.word PT_D0_Hold                   @ 08075208
	.word PT_Continue                  @ 0807520C
	.word PT_Continue                  @ 08075210
	.word PT_Continue                  @ 08075214
	.word PT_Continue                  @ 08075218
	.word PT_Continue                  @ 0807521C
	.word PT_Continue                  @ 08075220
	.word PT_Continue                  @ 08075224
	.word PT_Continue                  @ 08075228
	.word PT_Continue                  @ 0807522C
	.word PT_Continue                  @ 08075230
	.word PT_Continue                  @ 08075234
	.word PT_Continue                  @ 08075238
	.word PT_Continue                  @ 0807523C
	.word PT_Continue                  @ 08075240
	.word PT_Continue                  @ 08075244
	.word PT_E0_PanC                   @ 08075248
	.word PT_E1_PanL                   @ 0807524C
	.word PT_E2_PanR                   @ 08075250
PT_D0_Hold:
	ldrh r0, [r2, #2]                  @ 08075254
	movs r1, #0x20                     @ 08075256
	orrs r1, r0                        @ 08075258
	strh r1, [r2, #2]                  @ 0807525A
	movs r0, #1                        @ 0807525C
	strb r0, [r2, #9]                  @ 0807525E
	strb r0, [r2, #8]                  @ 08075260
	b PT_Continue                      @ 08075262
PT_CF_Length:
	ldr r1, [r2, #4]                   @ 08075264
	ldrb r0, [r1]                      @ 08075266
	strb r0, [r2, #9]                  @ 08075268
	ldrb r0, [r1]                      @ 0807526A
	strb r0, [r2, #8]                  @ 0807526C
	adds r1, #1                        @ 0807526E
	str r1, [r2, #4]                   @ 08075270
L_8075272:
	ldrh r1, [r2, #2]                  @ 08075272
	ldr r0, L_807527C                  @ 08075274
	ands r0, r1                        @ 08075276
	strh r0, [r2, #2]                  @ 08075278
	b PT_Continue                      @ 0807527A
L_807527C:
	.word 0x0000FFDF                  @ 0807527C
PT_CB_End:
	movs r0, #0                        @ 08075280
	str r0, [r2, #4]                   @ 08075282
	b PT_Return                        @ 08075284
PT_CE_Stop:
	movs r0, #0xff                     @ 08075286
	strb r0, [r2, #0x10]               @ 08075288
	b PT_Return                        @ 0807528A
PT_CA_Next:
	adds r3, r2, #0                    @ 0807528C
	adds r3, #0x14                     @ 0807528E
	ldr r4, [r2, #0x14]                @ 08075290
	ldrb r0, [r3, #4]                  @ 08075292
	adds r1, r0, #1                    @ 08075294
	strb r1, [r3, #4]                  @ 08075296
	lsls r0, r0, #0x18                 @ 08075298
	lsrs r0, r0, #0x16                 @ 0807529A
	adds r0, r0, r4                    @ 0807529C
	ldr r0, [r0]                       @ 0807529E
	cmp r0, #1                         @ 080752A0
	bne L_80752B8                      @ 080752A2
	ldrb r0, [r3, #4]                  @ 080752A4
	lsls r0, r0, #2                    @ 080752A6
	adds r0, r0, r4                    @ 080752A8
	ldr r0, [r0]                       @ 080752AA
	adds r1, r0, #1                    @ 080752AC
	strb r1, [r3, #4]                  @ 080752AE
	lsls r0, r0, #0x18                 @ 080752B0
	lsrs r0, r0, #0x16                 @ 080752B2
	adds r0, r0, r4                    @ 080752B4
	ldr r0, [r0]                       @ 080752B6
L_80752B8:
	str r0, [r2, #4]                   @ 080752B8
	cmp r0, #0                         @ 080752BA
	bne PT_Continue                    @ 080752BC
	b PT_Return                        @ 080752BE
PT_E0_PanC:
	movs r0, #0x11                     @ 080752C0
	b L_80752CA                        @ 080752C2
PT_E1_PanL:
	movs r0, #0x10                     @ 080752C4
	b L_80752CA                        @ 080752C6
PT_E2_PanR:
	movs r0, #1                        @ 080752C8
L_80752CA:
	strb r0, [r2, #0x1c]               @ 080752CA
PT_Continue:
	cmp r5, #0                         @ 080752CC
	bne PT_Return                      @ 080752CE
	b PT_ReadLoop                      @ 080752D0
PT_Return:
	pop {r4, r5}                       @ 080752D2
	pop {r0}                           @ 080752D4
	bx r0                              @ 080752D6

@ ---------------------------------------------------------------------------
@ void Snd_TickAll(void)
@   Music channels (0-2, 8, 9, 6) unless paused, then the sfx channels
@   (3, 4, 5, 10, 11, 7).  A channel is ticked while its stream pointer is set;
@   the noise drum macro runs while +0C is set.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_TickAll
Snd_TickAll:
	push {r4, lr}                      @ 080752D8
	ldr r4, L_807542C                  @ 080752DA
	ldr r1, [r4]                       @ 080752DC
	movs r2, #0xb4                     @ 080752DE
	lsls r2, r2, #2                    @ 080752E0
	adds r0, r1, r2                    @ 080752E2
	ldrb r0, [r0]                      @ 080752E4
	cmp r0, #0                         @ 080752E6
	bne L_807537E                      @ 080752E8
	ldr r0, [r1, #4]                   @ 080752EA
	cmp r0, #0                         @ 080752EC
	beq L_80752F6                      @ 080752EE
	adds r0, r1, #0                    @ 080752F0
	bl Tone_Tick                       @ 080752F2
L_80752F6:
	ldr r1, [r4]                       @ 080752F6
	ldr r0, [r1, #0x50]                @ 080752F8
	cmp r0, #0                         @ 080752FA
	beq L_8075306                      @ 080752FC
	adds r0, r1, #0                    @ 080752FE
	adds r0, #0x4c                     @ 08075300
	bl Tone_Tick                       @ 08075302
L_8075306:
	ldr r1, [r4]                       @ 08075306
	adds r0, r1, #0                    @ 08075308
	adds r0, #0x9c                     @ 0807530A
	ldr r0, [r0]                       @ 0807530C
	cmp r0, #0                         @ 0807530E
	beq L_807531A                      @ 08075310
	adds r0, r1, #0                    @ 08075312
	adds r0, #0x98                     @ 08075314
	bl Tone_Tick                       @ 08075316
L_807531A:
	ldr r1, [r4]                       @ 0807531A
	movs r2, #0x91                     @ 0807531C
	lsls r2, r2, #2                    @ 0807531E
	adds r0, r1, r2                    @ 08075320
	ldr r0, [r0]                       @ 08075322
	cmp r0, #0                         @ 08075324
	beq L_807533A                      @ 08075326
	movs r0, #0x90                     @ 08075328
	lsls r0, r0, #2                    @ 0807532A
	adds r1, r1, r0                    @ 0807532C
	ldr r0, [r1, #4]                   @ 0807532E
	cmp r0, #0                         @ 08075330
	beq L_807533A                      @ 08075332
	adds r0, r1, #0                    @ 08075334
	bl Pcm_Tick                        @ 08075336
L_807533A:
	ldr r0, L_807542C                  @ 0807533A
	ldr r1, [r0]                       @ 0807533C
	movs r2, #0x9a                     @ 0807533E
	lsls r2, r2, #2                    @ 08075340
	adds r0, r1, r2                    @ 08075342
	ldr r0, [r0]                       @ 08075344
	cmp r0, #0                         @ 08075346
	beq L_807535C                      @ 08075348
	movs r0, #0x99                     @ 0807534A
	lsls r0, r0, #2                    @ 0807534C
	adds r1, r1, r0                    @ 0807534E
	ldr r0, [r1, #4]                   @ 08075350
	cmp r0, #0                         @ 08075352
	beq L_807535C                      @ 08075354
	adds r0, r1, #0                    @ 08075356
	bl Pcm_Tick                        @ 08075358
L_807535C:
	ldr r0, L_807542C                  @ 0807535C
	ldr r0, [r0]                       @ 0807535E
	movs r1, #0xe4                     @ 08075360
	lsls r1, r1, #1                    @ 08075362
	adds r4, r0, r1                    @ 08075364
	ldr r0, [r4, #4]                   @ 08075366
	cmp r0, #0                         @ 08075368
	beq L_8075372                      @ 0807536A
	adds r0, r4, #0                    @ 0807536C
	bl Noise_TrackTick                 @ 0807536E
L_8075372:
	ldr r0, [r4, #0xc]                 @ 08075372
	cmp r0, #0                         @ 08075374
	beq L_807537E                      @ 08075376
	adds r0, r4, #0                    @ 08075378
	bl Noise_DrumTick                  @ 0807537A
L_807537E:
	ldr r4, L_807542C                  @ 0807537E
	ldr r1, [r4]                       @ 08075380
	adds r0, r1, #0                    @ 08075382
	adds r0, #0xe8                     @ 08075384
	ldr r0, [r0]                       @ 08075386
	cmp r0, #0                         @ 08075388
	beq L_8075394                      @ 0807538A
	adds r0, r1, #0                    @ 0807538C
	adds r0, #0xe4                     @ 0807538E
	bl Tone_Tick                       @ 08075390
L_8075394:
	ldr r1, [r4]                       @ 08075394
	movs r2, #0x9a                     @ 08075396
	lsls r2, r2, #1                    @ 08075398
	adds r0, r1, r2                    @ 0807539A
	ldr r0, [r0]                       @ 0807539C
	cmp r0, #0                         @ 0807539E
	beq L_80753AA                      @ 080753A0
	subs r2, #4                        @ 080753A2
	adds r0, r1, r2                    @ 080753A4
	bl Tone_Tick                       @ 080753A6
L_80753AA:
	ldr r1, [r4]                       @ 080753AA
	movs r2, #0xc0                     @ 080753AC
	lsls r2, r2, #1                    @ 080753AE
	adds r0, r1, r2                    @ 080753B0
	ldr r0, [r0]                       @ 080753B2
	cmp r0, #0                         @ 080753B4
	beq L_80753C0                      @ 080753B6
	subs r2, #4                        @ 080753B8
	adds r0, r1, r2                    @ 080753BA
	bl Tone_Tick                       @ 080753BC
L_80753C0:
	ldr r1, [r4]                       @ 080753C0
	movs r2, #0xa3                     @ 080753C2
	lsls r2, r2, #2                    @ 080753C4
	adds r0, r1, r2                    @ 080753C6
	ldr r0, [r0]                       @ 080753C8
	cmp r0, #0                         @ 080753CA
	beq L_80753E0                      @ 080753CC
	movs r0, #0xa2                     @ 080753CE
	lsls r0, r0, #2                    @ 080753D0
	adds r1, r1, r0                    @ 080753D2
	ldr r0, [r1, #4]                   @ 080753D4
	cmp r0, #0                         @ 080753D6
	beq L_80753E0                      @ 080753D8
	adds r0, r1, #0                    @ 080753DA
	bl Pcm_Tick                        @ 080753DC
L_80753E0:
	ldr r0, L_807542C                  @ 080753E0
	ldr r1, [r0]                       @ 080753E2
	movs r2, #0xac                     @ 080753E4
	lsls r2, r2, #2                    @ 080753E6
	adds r0, r1, r2                    @ 080753E8
	ldr r0, [r0]                       @ 080753EA
	cmp r0, #0                         @ 080753EC
	beq L_8075402                      @ 080753EE
	movs r0, #0xab                     @ 080753F0
	lsls r0, r0, #2                    @ 080753F2
	adds r1, r1, r0                    @ 080753F4
	ldr r0, [r1, #4]                   @ 080753F6
	cmp r0, #0                         @ 080753F8
	beq L_8075402                      @ 080753FA
	adds r0, r1, #0                    @ 080753FC
	bl Pcm_Tick                        @ 080753FE
L_8075402:
	ldr r0, L_807542C                  @ 08075402
	ldr r0, [r0]                       @ 08075404
	movs r1, #0x81                     @ 08075406
	lsls r1, r1, #2                    @ 08075408
	adds r4, r0, r1                    @ 0807540A
	ldr r0, [r4, #4]                   @ 0807540C
	cmp r0, #0                         @ 0807540E
	beq L_8075418                      @ 08075410
	adds r0, r4, #0                    @ 08075412
	bl Noise_TrackTick                 @ 08075414
L_8075418:
	ldr r0, [r4, #0xc]                 @ 08075418
	cmp r0, #0                         @ 0807541A
	beq L_8075424                      @ 0807541C
	adds r0, r4, #0                    @ 0807541E
	bl Noise_DrumTick                  @ 08075420
L_8075424:
	pop {r4}                           @ 08075424
	pop {r0}                           @ 08075426
	bx r0                              @ 08075428
	.hword 0x0000                      @ 0807542A  (padding)
L_807542C:
	.word gSndRam                      @ 0807542C

@ ---------------------------------------------------------------------------
@ void Snd_Update(void)                 API: once per frame (the game calls it
@                                       right before waiting for V-Blank)
@   1. Snd_TickAll(), plus an extra one every (speed+1) frames when cmd E9 set
@      a speed.
@   2. Software envelope for CH3 (music ch2, then sfx ch5): when the NRx2 flag
@      is set, volume = value >> 4; otherwise every (value & 7) ticks +-1
@      (bit 3 = up), 0..15 -- the GB hardware envelope, emulated.
@   3. Hw_WriteChannel for SQ1, SQ2, WAVE, NOISE, FIFO A, FIFO B: the sfx
@      channel if its stream runs (then the music channel's pending write is
@      dropped), otherwise the music channel; collect the pan bits.
@   4. NR51 (SOUNDCNT_L high byte) = pan bits.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_Update
Snd_Update:
	push {r4, r5, r6, r7, lr}          @ 08075430
	ldr r4, L_8075468                  @ 08075432
	ldr r0, [r4]                       @ 08075434
	movs r1, #0xbd                     @ 08075436
	lsls r1, r1, #2                    @ 08075438
	adds r0, r0, r1                    @ 0807543A
	ldrb r0, [r0]                      @ 0807543C
	cmp r0, #0                         @ 0807543E  speed-up active?
	beq L_8075476                      @ 08075440
	bl Snd_TickAll                     @ 08075442
	ldr r0, [r4]                       @ 08075446
	ldr r5, L_807546C                  @ 08075448
	adds r2, r0, r5                    @ 0807544A
	movs r1, #0xbd                     @ 0807544C
	lsls r1, r1, #2                    @ 0807544E
	adds r0, r0, r1                    @ 08075450
	ldrb r1, [r2]                      @ 08075452
	ldrb r0, [r0]                      @ 08075454
	cmp r1, r0                         @ 08075456
	bne L_8075470                      @ 08075458
	bl Snd_TickAll                     @ 0807545A
	ldr r0, [r4]                       @ 0807545E
	adds r0, r0, r5                    @ 08075460
	movs r1, #0                        @ 08075462
	strb r1, [r0]                      @ 08075464
	b L_807547A                        @ 08075466
L_8075468:
	.word gSndRam                      @ 08075468
L_807546C:
	.word 0x000002F5                  @ 0807546C
L_8075470:
	adds r0, r1, #1                    @ 08075470
	strb r0, [r2]                      @ 08075472
	b L_807547A                        @ 08075474
L_8075476:
	bl Snd_TickAll                     @ 08075476
L_807547A:
	ldr r0, L_80754AC                  @ 0807547A
	ldr r2, [r0]                       @ 0807547C
	adds r1, r2, #0                    @ 0807547E
	adds r1, #0xc4                     @ 08075480
	ldrb r1, [r1]                      @ 08075482
	adds r3, r0, #0                    @ 08075484
	cmp r1, #0                         @ 08075486
	beq L_80754B4                      @ 08075488
	adds r0, r2, #0                    @ 0807548A
	adds r0, #0xc3                     @ 0807548C
	ldrb r0, [r0]                      @ 0807548E
	lsrs r0, r0, #4                    @ 08075490  ch2 NRx2 written: volume = value >> 4
	movs r4, #0xb8                     @ 08075492
	lsls r4, r4, #2                    @ 08075494
	adds r1, r2, r4                    @ 08075496
	movs r2, #0                        @ 08075498
	strb r0, [r1]                      @ 0807549A
	ldr r0, [r3]                       @ 0807549C
	ldr r5, L_80754B0                  @ 0807549E
	adds r0, r0, r5                    @ 080754A0
	strb r2, [r0]                      @ 080754A2
	ldr r0, [r3]                       @ 080754A4
	adds r0, #0xc4                     @ 080754A6
	strb r2, [r0]                      @ 080754A8
	b L_8075520                        @ 080754AA
L_80754AC:
	.word gSndRam                      @ 080754AC
L_80754B0:
	.word 0x000002E1                  @ 080754B0
L_80754B4:
	adds r0, r2, #0                    @ 080754B4
	adds r0, #0xc3                     @ 080754B6
	ldrb r1, [r0]                      @ 080754B8
	movs r5, #7                        @ 080754BA
	adds r0, r5, #0                    @ 080754BC
	ands r0, r1                        @ 080754BE
	cmp r0, #0                         @ 080754C0
	beq L_8075520                      @ 080754C2  envelope step time 0 = static
	ldr r4, L_807550C                  @ 080754C4
	adds r1, r2, r4                    @ 080754C6
	ldrb r0, [r1]                      @ 080754C8
	cmp r0, #0                         @ 080754CA
	beq L_80754DC                      @ 080754CC
	subs r0, #1                        @ 080754CE
	strb r0, [r1]                      @ 080754D0
	ldr r0, [r3]                       @ 080754D2
	adds r0, r0, r4                    @ 080754D4
	ldrb r0, [r0]                      @ 080754D6
	cmp r0, #0                         @ 080754D8
	bne L_8075520                      @ 080754DA
L_80754DC:
	ldr r1, [r3]                       @ 080754DC
	adds r0, r1, #0                    @ 080754DE
	adds r0, #0xc3                     @ 080754E0
	ldrb r2, [r0]                      @ 080754E2
	adds r0, r5, #0                    @ 080754E4
	ands r0, r2                        @ 080754E6
	adds r1, r1, r4                    @ 080754E8
	strb r0, [r1]                      @ 080754EA
	ldr r2, [r3]                       @ 080754EC
	adds r0, r2, #0                    @ 080754EE
	adds r0, #0xc3                     @ 080754F0
	ldrb r1, [r0]                      @ 080754F2
	movs r0, #8                        @ 080754F4
	ands r0, r1                        @ 080754F6  bit 3: up
	cmp r0, #0                         @ 080754F8
	beq L_8075510                      @ 080754FA
	movs r0, #0xb8                     @ 080754FC
	lsls r0, r0, #2                    @ 080754FE
	adds r1, r2, r0                    @ 08075500
	ldrb r0, [r1]                      @ 08075502
	cmp r0, #0xe                       @ 08075504
	bhi L_8075520                      @ 08075506  max 15
	adds r0, #1                        @ 08075508
	b L_807551E                        @ 0807550A
L_807550C:
	.word 0x000002E1                  @ 0807550C
L_8075510:
	movs r4, #0xb8                     @ 08075510
	lsls r4, r4, #2                    @ 08075512
	adds r1, r2, r4                    @ 08075514
	ldrb r0, [r1]                      @ 08075516
	cmp r0, #0                         @ 08075518
	beq L_8075520                      @ 0807551A
	subs r0, #1                        @ 0807551C  down to 0
L_807551E:
	strb r0, [r1]                      @ 0807551E
L_8075520:
	ldr r1, [r3]                       @ 08075520
	movs r4, #0xd4                     @ 08075522
	lsls r4, r4, #1                    @ 08075524
	adds r0, r1, r4                    @ 08075526
	ldrb r0, [r0]                      @ 08075528
	cmp r0, #0                         @ 0807552A
	beq L_8075580                      @ 0807552C
	ldr r5, L_8075574                  @ 0807552E
	adds r0, r1, r5                    @ 08075530
	ldrb r0, [r0]                      @ 08075532
	lsrs r0, r0, #4                    @ 08075534
	ldr r2, L_8075578                  @ 08075536
	adds r1, r1, r2                    @ 08075538
	movs r2, #0                        @ 0807553A
	strb r0, [r1]                      @ 0807553C
	ldr r0, [r3]                       @ 0807553E
	ldr r5, L_807557C                  @ 08075540
	adds r0, r0, r5                    @ 08075542
	strb r2, [r0]                      @ 08075544
	ldr r0, [r3]                       @ 08075546
	adds r0, r0, r4                    @ 08075548
	strb r2, [r0]                      @ 0807554A
	ldr r1, [r3]                       @ 0807554C
	adds r0, r1, r4                    @ 0807554E
	ldrb r0, [r0]                      @ 08075550
	cmp r0, #0                         @ 08075552
	beq L_8075580                      @ 08075554
	ldr r5, L_8075574                  @ 08075556
	adds r0, r1, r5                    @ 08075558
	ldrb r0, [r0]                      @ 0807555A
	lsrs r0, r0, #4                    @ 0807555C
	ldr r5, L_8075578                  @ 0807555E
	adds r1, r1, r5                    @ 08075560
	strb r0, [r1]                      @ 08075562
	ldr r0, [r3]                       @ 08075564
	ldr r1, L_807557C                  @ 08075566
	adds r0, r0, r1                    @ 08075568
	strb r2, [r0]                      @ 0807556A
	ldr r0, [r3]                       @ 0807556C
	adds r0, r0, r4                    @ 0807556E
	strb r2, [r0]                      @ 08075570
	b L_80755F2                        @ 08075572
L_8075574:
	.word 0x000001A7                  @ 08075574
L_8075578:
	.word 0x000002E2                  @ 08075578
L_807557C:
	.word 0x000002E3                  @ 0807557C
L_8075580:
	adds r5, r3, #0                    @ 08075580
	ldr r2, [r5]                       @ 08075582
	ldr r4, L_80755D8                  @ 08075584
	adds r0, r2, r4                    @ 08075586
	ldrb r1, [r0]                      @ 08075588
	movs r7, #7                        @ 0807558A
	adds r0, r7, #0                    @ 0807558C
	ands r0, r1                        @ 0807558E
	cmp r0, #0                         @ 08075590
	beq L_80755F2                      @ 08075592
	ldr r6, L_80755DC                  @ 08075594
	adds r1, r2, r6                    @ 08075596
	ldrb r0, [r1]                      @ 08075598
	cmp r0, #0                         @ 0807559A
	beq L_80755AC                      @ 0807559C
	subs r0, #1                        @ 0807559E
	strb r0, [r1]                      @ 080755A0
	ldr r0, [r5]                       @ 080755A2
	adds r0, r0, r6                    @ 080755A4
	ldrb r0, [r0]                      @ 080755A6
	cmp r0, #0                         @ 080755A8
	bne L_80755F2                      @ 080755AA
L_80755AC:
	ldr r1, [r3]                       @ 080755AC
	adds r0, r1, r4                    @ 080755AE
	ldrb r2, [r0]                      @ 080755B0
	adds r0, r7, #0                    @ 080755B2
	ands r0, r2                        @ 080755B4
	adds r1, r1, r6                    @ 080755B6
	strb r0, [r1]                      @ 080755B8
	ldr r2, [r3]                       @ 080755BA
	adds r0, r2, r4                    @ 080755BC
	ldrb r1, [r0]                      @ 080755BE
	movs r0, #8                        @ 080755C0
	ands r0, r1                        @ 080755C2
	cmp r0, #0                         @ 080755C4
	beq L_80755E4                      @ 080755C6
	ldr r4, L_80755E0                  @ 080755C8
	adds r1, r2, r4                    @ 080755CA
	ldrb r0, [r1]                      @ 080755CC
	cmp r0, #0xe                       @ 080755CE
	bhi L_80755F2                      @ 080755D0
	adds r0, #1                        @ 080755D2
	b L_80755F0                        @ 080755D4
	.hword 0x0000                      @ 080755D6  (padding)
L_80755D8:
	.word 0x000001A7                  @ 080755D8
L_80755DC:
	.word 0x000002E3                  @ 080755DC
L_80755E0:
	.word 0x000002E2                  @ 080755E0
L_80755E4:
	ldr r5, L_8075620                  @ 080755E4
	adds r1, r2, r5                    @ 080755E6
	ldrb r0, [r1]                      @ 080755E8
	cmp r0, #0                         @ 080755EA
	beq L_80755F2                      @ 080755EC
	subs r0, #1                        @ 080755EE
L_80755F0:
	strb r0, [r1]                      @ 080755F0
L_80755F2:
	ldr r4, L_8075624                  @ 080755F2
	ldr r0, [r4]                       @ 080755F4
	adds r0, #0xe8                     @ 080755F6
	ldr r0, [r0]                       @ 080755F8
	cmp r0, #0                         @ 080755FA
	beq L_8075628                      @ 080755FC
	movs r0, #3                        @ 080755FE
	bl Hw_WriteChannel                 @ 08075600
	ldr r0, [r4]                       @ 08075604
	movs r2, #0x92                     @ 08075606
	lsls r2, r2, #1                    @ 08075608
	adds r1, r0, r2                    @ 0807560A
	ldrb r4, [r1]                      @ 0807560C
	adds r1, r0, #0                    @ 0807560E
	adds r1, #0x2c                     @ 08075610
	ldrb r0, [r1]                      @ 08075612
	cmp r0, #0                         @ 08075614
	beq L_8075634                      @ 08075616
	movs r0, #0                        @ 08075618
	strb r0, [r1]                      @ 0807561A
	b L_8075634                        @ 0807561C
	.hword 0x0000                      @ 0807561E  (padding)
L_8075620:
	.word 0x000002E2                  @ 08075620
L_8075624:
	.word gSndRam                      @ 08075624
L_8075628:
	movs r0, #0                        @ 08075628
	bl Hw_WriteChannel                 @ 0807562A
	ldr r0, [r4]                       @ 0807562E
	adds r0, #0x40                     @ 08075630
	ldrb r4, [r0]                      @ 08075632
L_8075634:
	ldr r5, L_807566C                  @ 08075634
	ldr r0, [r5]                       @ 08075636
	movs r1, #0x9a                     @ 08075638
	lsls r1, r1, #1                    @ 0807563A
	adds r0, r0, r1                    @ 0807563C
	ldr r0, [r0]                       @ 0807563E
	cmp r0, #0                         @ 08075640
	beq L_8075670                      @ 08075642
	movs r0, #4                        @ 08075644
	bl Hw_WriteChannel                 @ 08075646
	ldr r1, [r5]                       @ 0807564A
	movs r2, #0xb8                     @ 0807564C
	lsls r2, r2, #1                    @ 0807564E
	adds r0, r1, r2                    @ 08075650
	ldrb r0, [r0]                      @ 08075652
	lsls r0, r0, #1                    @ 08075654
	orrs r4, r0                        @ 08075656
	lsls r0, r4, #0x18                 @ 08075658
	lsrs r4, r0, #0x18                 @ 0807565A
	adds r1, #0x78                     @ 0807565C
	ldrb r0, [r1]                      @ 0807565E
	cmp r0, #0                         @ 08075660
	beq L_8075684                      @ 08075662
	movs r0, #0                        @ 08075664
	strb r0, [r1]                      @ 08075666
	b L_8075684                        @ 08075668
	.hword 0x0000                      @ 0807566A  (padding)
L_807566C:
	.word gSndRam                      @ 0807566C
L_8075670:
	movs r0, #1                        @ 08075670
	bl Hw_WriteChannel                 @ 08075672
	ldr r0, [r5]                       @ 08075676
	adds r0, #0x8c                     @ 08075678
	ldrb r0, [r0]                      @ 0807567A
	lsls r0, r0, #1                    @ 0807567C
	orrs r4, r0                        @ 0807567E
	lsls r0, r4, #0x18                 @ 08075680
	lsrs r4, r0, #0x18                 @ 08075682
L_8075684:
	ldr r5, L_80756A4                  @ 08075684
	ldr r0, [r5]                       @ 08075686
	movs r1, #0xc0                     @ 08075688
	lsls r1, r1, #1                    @ 0807568A
	adds r0, r0, r1                    @ 0807568C
	ldr r0, [r0]                       @ 0807568E
	cmp r0, #0                         @ 08075690
	beq L_80756A8                      @ 08075692
	movs r0, #5                        @ 08075694
	bl Hw_WriteChannel                 @ 08075696
	ldr r0, [r5]                       @ 0807569A
	movs r2, #0xde                     @ 0807569C
	lsls r2, r2, #1                    @ 0807569E
	adds r0, r0, r2                    @ 080756A0
	b L_80756B2                        @ 080756A2
L_80756A4:
	.word gSndRam                      @ 080756A4
L_80756A8:
	movs r0, #2                        @ 080756A8
	bl Hw_WriteChannel                 @ 080756AA
	ldr r0, [r5]                       @ 080756AE
	adds r0, #0xd8                     @ 080756B0
L_80756B2:
	ldrb r0, [r0]                      @ 080756B2
	lsls r0, r0, #2                    @ 080756B4
	orrs r4, r0                        @ 080756B6
	lsls r0, r4, #0x18                 @ 080756B8
	lsrs r4, r0, #0x18                 @ 080756BA
	ldr r5, L_80756F8                  @ 080756BC
	ldr r0, [r5]                       @ 080756BE
	movs r1, #0x84                     @ 080756C0
	lsls r1, r1, #2                    @ 080756C2
	adds r0, r0, r1                    @ 080756C4
	ldr r0, [r0]                       @ 080756C6
	cmp r0, #0                         @ 080756C8
	beq L_80756FC                      @ 080756CA
	movs r0, #7                        @ 080756CC
	bl Hw_WriteChannel                 @ 080756CE
	ldr r1, [r5]                       @ 080756D2
	movs r2, #0x8e                     @ 080756D4
	lsls r2, r2, #2                    @ 080756D6
	adds r0, r1, r2                    @ 080756D8
	ldrb r0, [r0]                      @ 080756DA
	lsls r0, r0, #3                    @ 080756DC
	orrs r4, r0                        @ 080756DE
	lsls r0, r4, #0x18                 @ 080756E0
	lsrs r4, r0, #0x18                 @ 080756E2

@ BUG: this should clear ch6's NR42 flag (+1E8) but clears gSndRam+0x350,
@ past the end of the sound RAM.  Only reached while a noise sfx plays,
@ and no sfx in this game uses the noise channel.
	movs r5, #0xd4                     @ 080756E4
	lsls r5, r5, #2                    @ 080756E6
	adds r1, r1, r5                    @ 080756E8
	ldrb r0, [r1]                      @ 080756EA
	cmp r0, #0                         @ 080756EC
	beq L_8075714                      @ 080756EE
	movs r0, #0                        @ 080756F0
	strb r0, [r1]                      @ 080756F2
	b L_8075714                        @ 080756F4
	.hword 0x0000                      @ 080756F6  (padding)
L_80756F8:
	.word gSndRam                      @ 080756F8
L_80756FC:
	movs r0, #6                        @ 080756FC
	bl Hw_WriteChannel                 @ 080756FE
	ldr r0, [r5]                       @ 08075702
	movs r1, #0xfe                     @ 08075704
	lsls r1, r1, #1                    @ 08075706
	adds r0, r0, r1                    @ 08075708
	ldrb r0, [r0]                      @ 0807570A
	lsls r0, r0, #3                    @ 0807570C
	orrs r4, r0                        @ 0807570E
	lsls r0, r4, #0x18                 @ 08075710
	lsrs r4, r0, #0x18                 @ 08075712
L_8075714:
	ldr r5, L_8075740                  @ 08075714
	ldr r0, [r5]                       @ 08075716
	movs r2, #0xa3                     @ 08075718
	lsls r2, r2, #2                    @ 0807571A
	adds r0, r0, r2                    @ 0807571C
	ldr r0, [r0]                       @ 0807571E
	cmp r0, #0                         @ 08075720
	beq L_8075744                      @ 08075722
	movs r0, #0xa                      @ 08075724
	bl Hw_WriteChannel                 @ 08075726
	ldr r0, [r5]                       @ 0807572A
	movs r5, #0x94                     @ 0807572C
	lsls r5, r5, #2                    @ 0807572E
	adds r1, r0, r5                    @ 08075730
	ldrb r0, [r1]                      @ 08075732
	cmp r0, #0                         @ 08075734
	beq L_807574A                      @ 08075736
	movs r0, #0                        @ 08075738
	strb r0, [r1]                      @ 0807573A
	b L_807574A                        @ 0807573C
	.hword 0x0000                      @ 0807573E  (padding)
L_8075740:
	.word gSndRam                      @ 08075740
L_8075744:
	movs r0, #8                        @ 08075744
	bl Hw_WriteChannel                 @ 08075746
L_807574A:
	ldr r5, L_8075774                  @ 0807574A
	ldr r0, [r5]                       @ 0807574C
	movs r1, #0xac                     @ 0807574E
	lsls r1, r1, #2                    @ 08075750
	adds r0, r0, r1                    @ 08075752
	ldr r0, [r0]                       @ 08075754
	cmp r0, #0                         @ 08075756
	beq L_8075778                      @ 08075758
	movs r0, #0xb                      @ 0807575A
	bl Hw_WriteChannel                 @ 0807575C
	ldr r0, [r5]                       @ 08075760
	movs r2, #0x9d                     @ 08075762
	lsls r2, r2, #2                    @ 08075764
	adds r1, r0, r2                    @ 08075766
	ldrb r0, [r1]                      @ 08075768
	cmp r0, #0                         @ 0807576A
	beq L_807577E                      @ 0807576C
	movs r0, #0                        @ 0807576E
	strb r0, [r1]                      @ 08075770
	b L_807577E                        @ 08075772
L_8075774:
	.word gSndRam                      @ 08075774
L_8075778:
	movs r0, #9                        @ 08075778
	bl Hw_WriteChannel                 @ 0807577A
L_807577E:
	ldr r0, L_8075788                  @ 0807577E  SOUNDCNT_L high byte (NR51) = pan bits
	strb r4, [r0]                      @ 08075780
	pop {r4, r5, r6, r7}               @ 08075782
	pop {r0}                           @ 08075784
	bx r0                              @ 08075786
L_8075788:
	.word 0x04000081                  @ 08075788

@ ---------------------------------------------------------------------------
@ void Snd_Pause(void)               API: stop ticking the music and silence
@   its channels (NRx2 = 8, CH3 volume 0, FIFO A/B stop).  Sfx keep playing.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_Pause
Snd_Pause:
	push {r4, lr}                      @ 0807578C
	ldr r2, L_80757FC                  @ 0807578E
	ldr r1, [r2]                       @ 08075790
	movs r0, #0xb4                     @ 08075792
	lsls r0, r0, #2                    @ 08075794
	adds r1, r1, r0                    @ 08075796
	ldrb r3, [r1]                      @ 08075798
	movs r0, #1                        @ 0807579A
	movs r4, #0                        @ 0807579C
	orrs r0, r3                        @ 0807579E
	strb r0, [r1]                      @ 080757A0
	ldr r0, [r2]                       @ 080757A2
	adds r0, #0x2b                     @ 080757A4
	movs r3, #8                        @ 080757A6
	strb r3, [r0]                      @ 080757A8
	ldr r0, [r2]                       @ 080757AA
	adds r0, #0x2c                     @ 080757AC
	movs r1, #1                        @ 080757AE
	strb r1, [r0]                      @ 080757B0
	ldr r0, [r2]                       @ 080757B2
	adds r0, #0x77                     @ 080757B4
	strb r3, [r0]                      @ 080757B6
	ldr r0, [r2]                       @ 080757B8
	adds r0, #0x78                     @ 080757BA
	strb r1, [r0]                      @ 080757BC
	ldr r0, [r2]                       @ 080757BE
	adds r0, #0xc3                     @ 080757C0
	strb r4, [r0]                      @ 080757C2
	ldr r0, [r2]                       @ 080757C4
	adds r0, #0xc4                     @ 080757C6
	strb r1, [r0]                      @ 080757C8
	ldr r0, [r2]                       @ 080757CA
	ldr r4, L_8075800                  @ 080757CC
	adds r0, r0, r4                    @ 080757CE
	strb r3, [r0]                      @ 080757D0
	ldr r0, [r2]                       @ 080757D2
	movs r3, #0xf4                     @ 080757D4
	lsls r3, r3, #1                    @ 080757D6
	adds r0, r0, r3                    @ 080757D8
	strb r1, [r0]                      @ 080757DA
	ldr r0, [r2]                       @ 080757DC
	adds r4, #0x69                     @ 080757DE
	adds r0, r0, r4                    @ 080757E0
	movs r1, #0xff                     @ 080757E2
	strb r1, [r0]                      @ 080757E4
	ldr r0, [r2]                       @ 080757E6
	movs r1, #0x9d                     @ 080757E8
	lsls r1, r1, #2                    @ 080757EA
	adds r0, r0, r1                    @ 080757EC
	movs r1, #1                        @ 080757EE
	rsbs r1, r1, #0                    @ 080757F0
	strb r1, [r0]                      @ 080757F2
	pop {r4}                           @ 080757F4
	pop {r0}                           @ 080757F6
	bx r0                              @ 080757F8
	.hword 0x0000                      @ 080757FA  (padding)
L_80757FC:
	.word gSndRam                      @ 080757FC
L_8075800:
	.word 0x000001E7                  @ 08075800

@ ---------------------------------------------------------------------------
@ void Noise_Reset(Noise *ch)
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Noise_Reset
Noise_Reset:
	mov ip, r0                         @ 08075804
	movs r3, #0                        @ 08075806
	str r3, [r0, #4]                   @ 08075808
	strb r3, [r0, #8]                  @ 0807580A
	strb r3, [r0, #9]                  @ 0807580C
	str r3, [r0, #0xc]                 @ 0807580E
	strb r3, [r0, #0x10]               @ 08075810
	strb r3, [r0, #0x11]               @ 08075812
	ldrh r1, [r0]                      @ 08075814
	movs r0, #0xff                     @ 08075816
	lsls r0, r0, #8                    @ 08075818
	ands r0, r1                        @ 0807581A
	movs r2, #0                        @ 0807581C
	mov r1, ip                         @ 0807581E
	strh r0, [r1]                      @ 08075820
	adds r1, #0x18                     @ 08075822
	mov r0, ip                         @ 08075824
	str r3, [r0, #0x18]                @ 08075826
	strb r2, [r1, #4]                  @ 08075828
	strb r2, [r1, #5]                  @ 0807582A
	strb r2, [r1, #6]                  @ 0807582C
	movs r0, #8                        @ 0807582E
	strb r0, [r1, #7]                  @ 08075830
	strb r0, [r1, #9]                  @ 08075832
	movs r0, #1                        @ 08075834
	strb r0, [r1, #8]                  @ 08075836
	mov r1, ip                         @ 08075838
	strb r2, [r1, #0x13]               @ 0807583A
	strb r2, [r1, #0x14]               @ 0807583C
	mov r0, ip                         @ 0807583E
	adds r0, #0x24                     @ 08075840
	strb r2, [r0]                      @ 08075842
	adds r0, #1                        @ 08075844
	strb r2, [r0]                      @ 08075846
	adds r0, #1                        @ 08075848
	strb r2, [r0]                      @ 0807584A
	adds r0, #1                        @ 0807584C
	strb r2, [r0]                      @ 0807584E
	adds r0, #1                        @ 08075850
	strb r2, [r0]                      @ 08075852
	adds r0, #1                        @ 08075854
	strb r2, [r0]                      @ 08075856
	adds r1, #0x34                     @ 08075858
	movs r0, #0x11                     @ 0807585A
	strb r0, [r1]                      @ 0807585C
	mov r0, ip                         @ 0807585E
	str r3, [r0, #0x2c]                @ 08075860
	adds r0, #0x30                     @ 08075862
	strb r2, [r0]                      @ 08075864
	mov r1, ip                         @ 08075866
	str r3, [r1, #0x38]                @ 08075868
	bx lr                              @ 0807586A

@ ---------------------------------------------------------------------------
@ void Tone_Reset(Tone *ch)    keeps the duty/wave (+20) and the song tables
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Tone_Reset
Tone_Reset:
	push {r4, lr}                      @ 0807586C
	mov ip, r0                         @ 0807586E
	movs r3, #0                        @ 08075870
	str r3, [r0, #4]                   @ 08075872
	strb r3, [r0, #8]                  @ 08075874
	strb r3, [r0, #9]                  @ 08075876
	strb r3, [r0, #0xa]                @ 08075878
	movs r1, #0                        @ 0807587A
	strh r3, [r0, #0xc]                @ 0807587C
	str r3, [r0, #0x14]                @ 0807587E
	strb r1, [r0, #0x19]               @ 08075880
	strb r1, [r0, #0x1a]               @ 08075882
	strb r1, [r0, #0x18]               @ 08075884
	ldrh r2, [r0]                      @ 08075886
	movs r4, #0xff                     @ 08075888
	lsls r4, r4, #8                    @ 0807588A
	adds r0, r4, #0                    @ 0807588C
	ands r0, r2                        @ 0807588E
	mov r2, ip                         @ 08075890
	strh r0, [r2]                      @ 08075892
	strb r1, [r2, #0x1e]               @ 08075894
	adds r2, #0x24                     @ 08075896
	mov r0, ip                         @ 08075898
	str r3, [r0, #0x24]                @ 0807589A
	strb r1, [r2, #4]                  @ 0807589C
	strb r1, [r2, #5]                  @ 0807589E
	strb r1, [r2, #6]                  @ 080758A0
	movs r0, #8                        @ 080758A2
	strb r0, [r2, #7]                  @ 080758A4
	strb r0, [r2, #9]                  @ 080758A6
	movs r0, #1                        @ 080758A8
	strb r0, [r2, #8]                  @ 080758AA
	mov r2, ip                         @ 080758AC
	strb r1, [r2, #0x1c]               @ 080758AE
	strb r1, [r2, #0x1d]               @ 080758B0
	mov r0, ip                         @ 080758B2
	adds r0, #0x30                     @ 080758B4
	strb r1, [r0]                      @ 080758B6
	adds r0, #1                        @ 080758B8
	strb r1, [r0]                      @ 080758BA
	adds r0, #1                        @ 080758BC
	strb r1, [r0]                      @ 080758BE
	adds r0, #1                        @ 080758C0
	strb r1, [r0]                      @ 080758C2
	adds r0, #1                        @ 080758C4
	strb r1, [r0]                      @ 080758C6
	adds r0, #1                        @ 080758C8
	strb r1, [r0]                      @ 080758CA
	adds r2, #0x40                     @ 080758CC
	movs r0, #0x11                     @ 080758CE
	strb r0, [r2]                      @ 080758D0
	mov r0, ip                         @ 080758D2
	adds r0, #0x41                     @ 080758D4
	strb r1, [r0]                      @ 080758D6
	mov r0, ip                         @ 080758D8
	str r3, [r0, #0x38]                @ 080758DA
	adds r0, #0x3c                     @ 080758DC
	strb r1, [r0]                      @ 080758DE
	mov r1, ip                         @ 080758E0
	ldrh r0, [r1]                      @ 080758E2
	ands r4, r0                        @ 080758E4
	strh r4, [r1]                      @ 080758E6
	pop {r4}                           @ 080758E8
	pop {r0}                           @ 080758EA
	bx r0                              @ 080758EC
	.hword 0x0000                      @ 080758EE  (padding)

@ ---------------------------------------------------------------------------
@ void Snd_ResetMusic(void)    reset ch0-2, ch6, ch8, ch9, silence them,
@   speed-up off.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_ResetMusic
Snd_ResetMusic:
	push {r4, r5, r6, lr}              @ 080758F0
	ldr r4, L_80759CC                  @ 080758F2
	ldr r0, [r4]                       @ 080758F4
	bl Tone_Reset                      @ 080758F6
	ldr r0, [r4]                       @ 080758FA
	adds r0, #0x4c                     @ 080758FC
	bl Tone_Reset                      @ 080758FE
	ldr r0, [r4]                       @ 08075902
	adds r0, #0x98                     @ 08075904
	bl Tone_Reset                      @ 08075906
	ldr r0, [r4]                       @ 0807590A
	movs r1, #0xe4                     @ 0807590C
	lsls r1, r1, #1                    @ 0807590E
	adds r0, r0, r1                    @ 08075910
	bl Noise_Reset                     @ 08075912
	ldr r1, [r4]                       @ 08075916
	movs r2, #0x90                     @ 08075918
	lsls r2, r2, #2                    @ 0807591A
	adds r1, r1, r2                    @ 0807591C
	movs r2, #0                        @ 0807591E
	strb r2, [r1]                      @ 08075920
	str r2, [r1, #4]                   @ 08075922
	ldrh r5, [r1, #2]                  @ 08075924
	movs r3, #0xff                     @ 08075926
	lsls r3, r3, #8                    @ 08075928
	adds r0, r3, #0                    @ 0807592A
	ands r0, r5                        @ 0807592C
	movs r5, #0                        @ 0807592E
	strh r0, [r1, #2]                  @ 08075930
	str r2, [r1, #0xc]                 @ 08075932
	strb r5, [r1, #8]                  @ 08075934
	strb r5, [r1, #9]                  @ 08075936
	str r2, [r1, #0x20]                @ 08075938
	movs r6, #0x11                     @ 0807593A
	strb r6, [r1, #0x1c]               @ 0807593C
	str r2, [r1, #0x14]                @ 0807593E
	strb r5, [r1, #0x18]               @ 08075940
	ldr r0, [r4]                       @ 08075942
	movs r1, #0x99                     @ 08075944
	lsls r1, r1, #2                    @ 08075946
	adds r0, r0, r1                    @ 08075948
	strb r5, [r0]                      @ 0807594A
	str r2, [r0, #4]                   @ 0807594C
	ldrh r1, [r0, #2]                  @ 0807594E
	ands r3, r1                        @ 08075950
	strh r3, [r0, #2]                  @ 08075952
	str r2, [r0, #0xc]                 @ 08075954
	strb r5, [r0, #8]                  @ 08075956
	strb r5, [r0, #9]                  @ 08075958
	str r2, [r0, #0x20]                @ 0807595A
	strb r6, [r0, #0x1c]               @ 0807595C
	str r2, [r0, #0x14]                @ 0807595E
	strb r5, [r0, #0x18]               @ 08075960
	ldr r0, [r4]                       @ 08075962
	adds r0, #0x2b                     @ 08075964
	movs r2, #8                        @ 08075966
	strb r2, [r0]                      @ 08075968
	ldr r0, [r4]                       @ 0807596A
	adds r0, #0x2c                     @ 0807596C
	movs r1, #1                        @ 0807596E
	strb r1, [r0]                      @ 08075970
	ldr r0, [r4]                       @ 08075972
	adds r0, #0x77                     @ 08075974
	strb r2, [r0]                      @ 08075976
	ldr r0, [r4]                       @ 08075978
	adds r0, #0x78                     @ 0807597A
	strb r1, [r0]                      @ 0807597C
	ldr r0, [r4]                       @ 0807597E
	adds r0, #0xc3                     @ 08075980
	strb r5, [r0]                      @ 08075982
	ldr r0, [r4]                       @ 08075984
	adds r0, #0xc4                     @ 08075986
	strb r1, [r0]                      @ 08075988
	ldr r0, [r4]                       @ 0807598A
	ldr r3, L_80759D0                  @ 0807598C
	adds r0, r0, r3                    @ 0807598E
	strb r2, [r0]                      @ 08075990
	ldr r0, [r4]                       @ 08075992
	movs r2, #0xf4                     @ 08075994
	lsls r2, r2, #1                    @ 08075996
	adds r0, r0, r2                    @ 08075998
	strb r1, [r0]                      @ 0807599A
	ldr r0, [r4]                       @ 0807599C
	adds r3, #0x69                     @ 0807599E
	adds r0, r0, r3                    @ 080759A0
	movs r1, #0xff                     @ 080759A2
	strb r1, [r0]                      @ 080759A4
	ldr r0, [r4]                       @ 080759A6
	movs r1, #0x9d                     @ 080759A8
	lsls r1, r1, #2                    @ 080759AA
	adds r0, r0, r1                    @ 080759AC
	movs r1, #1                        @ 080759AE
	rsbs r1, r1, #0                    @ 080759B0
	strb r1, [r0]                      @ 080759B2
	ldr r0, [r4]                       @ 080759B4
	movs r2, #0xbd                     @ 080759B6
	lsls r2, r2, #2                    @ 080759B8
	adds r0, r0, r2                    @ 080759BA
	strb r5, [r0]                      @ 080759BC
	ldr r0, [r4]                       @ 080759BE
	adds r3, #0xa5                     @ 080759C0
	adds r0, r0, r3                    @ 080759C2
	strb r5, [r0]                      @ 080759C4
	pop {r4, r5, r6}                   @ 080759C6
	pop {r0}                           @ 080759C8
	bx r0                              @ 080759CA
L_80759CC:
	.word gSndRam                      @ 080759CC
L_80759D0:
	.word 0x000001E7                  @ 080759D0

@ ---------------------------------------------------------------------------
@ void Snd_StopAll(void)       API: reset all 12 channels, silence, unpause.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_StopAll
Snd_StopAll:
	push {r4, r5, r6, lr}              @ 080759D4
	mov r6, r8                         @ 080759D6
	push {r6}                          @ 080759D8
	ldr r5, L_8075B38                  @ 080759DA
	ldr r0, [r5]                       @ 080759DC
	bl Tone_Reset                      @ 080759DE
	ldr r0, [r5]                       @ 080759E2
	adds r0, #0x4c                     @ 080759E4
	bl Tone_Reset                      @ 080759E6
	ldr r0, [r5]                       @ 080759EA
	adds r0, #0x98                     @ 080759EC
	bl Tone_Reset                      @ 080759EE
	ldr r0, [r5]                       @ 080759F2
	adds r0, #0xe4                     @ 080759F4
	bl Tone_Reset                      @ 080759F6
	ldr r0, [r5]                       @ 080759FA
	movs r1, #0x98                     @ 080759FC
	lsls r1, r1, #1                    @ 080759FE
	adds r0, r0, r1                    @ 08075A00
	bl Tone_Reset                      @ 08075A02
	ldr r0, [r5]                       @ 08075A06
	movs r2, #0xbe                     @ 08075A08
	lsls r2, r2, #1                    @ 08075A0A
	adds r0, r0, r2                    @ 08075A0C
	bl Tone_Reset                      @ 08075A0E
	ldr r0, [r5]                       @ 08075A12
	movs r3, #0xe4                     @ 08075A14
	lsls r3, r3, #1                    @ 08075A16
	adds r0, r0, r3                    @ 08075A18
	bl Noise_Reset                     @ 08075A1A
	ldr r0, [r5]                       @ 08075A1E
	movs r1, #0x81                     @ 08075A20
	lsls r1, r1, #2                    @ 08075A22
	adds r0, r0, r1                    @ 08075A24
	bl Noise_Reset                     @ 08075A26
	ldr r1, [r5]                       @ 08075A2A
	movs r2, #0x90                     @ 08075A2C
	lsls r2, r2, #2                    @ 08075A2E
	adds r1, r1, r2                    @ 08075A30
	movs r2, #0                        @ 08075A32
	strb r2, [r1]                      @ 08075A34
	str r2, [r1, #4]                   @ 08075A36
	ldrh r3, [r1, #2]                  @ 08075A38
	movs r6, #0xff                     @ 08075A3A
	lsls r6, r6, #8                    @ 08075A3C
	adds r0, r6, #0                    @ 08075A3E
	ands r0, r3                        @ 08075A40
	movs r4, #0                        @ 08075A42
	strh r0, [r1, #2]                  @ 08075A44
	str r2, [r1, #0xc]                 @ 08075A46
	strb r4, [r1, #8]                  @ 08075A48
	strb r4, [r1, #9]                  @ 08075A4A
	str r2, [r1, #0x20]                @ 08075A4C
	movs r3, #0x11                     @ 08075A4E
	mov r8, r3                         @ 08075A50
	mov r0, r8                         @ 08075A52
	strb r0, [r1, #0x1c]               @ 08075A54
	str r2, [r1, #0x14]                @ 08075A56
	strb r4, [r1, #0x18]               @ 08075A58
	ldr r1, [r5]                       @ 08075A5A
	movs r3, #0x99                     @ 08075A5C
	lsls r3, r3, #2                    @ 08075A5E
	adds r1, r1, r3                    @ 08075A60
	strb r4, [r1]                      @ 08075A62
	str r2, [r1, #4]                   @ 08075A64
	ldrh r3, [r1, #2]                  @ 08075A66
	adds r0, r6, #0                    @ 08075A68
	ands r0, r3                        @ 08075A6A
	strh r0, [r1, #2]                  @ 08075A6C
	str r2, [r1, #0xc]                 @ 08075A6E
	strb r4, [r1, #8]                  @ 08075A70
	strb r4, [r1, #9]                  @ 08075A72
	str r2, [r1, #0x20]                @ 08075A74
	mov r0, r8                         @ 08075A76
	strb r0, [r1, #0x1c]               @ 08075A78
	str r2, [r1, #0x14]                @ 08075A7A
	strb r4, [r1, #0x18]               @ 08075A7C
	ldr r1, [r5]                       @ 08075A7E
	movs r3, #0xa2                     @ 08075A80
	lsls r3, r3, #2                    @ 08075A82
	adds r1, r1, r3                    @ 08075A84
	strb r4, [r1]                      @ 08075A86
	str r2, [r1, #4]                   @ 08075A88
	ldrh r3, [r1, #2]                  @ 08075A8A
	adds r0, r6, #0                    @ 08075A8C
	ands r0, r3                        @ 08075A8E
	strh r0, [r1, #2]                  @ 08075A90
	str r2, [r1, #0xc]                 @ 08075A92
	strb r4, [r1, #8]                  @ 08075A94
	strb r4, [r1, #9]                  @ 08075A96
	str r2, [r1, #0x20]                @ 08075A98
	mov r0, r8                         @ 08075A9A
	strb r0, [r1, #0x1c]               @ 08075A9C
	str r2, [r1, #0x14]                @ 08075A9E
	strb r4, [r1, #0x18]               @ 08075AA0
	ldr r0, [r5]                       @ 08075AA2
	movs r1, #0xab                     @ 08075AA4
	lsls r1, r1, #2                    @ 08075AA6
	adds r0, r0, r1                    @ 08075AA8
	strb r4, [r0]                      @ 08075AAA
	str r2, [r0, #4]                   @ 08075AAC
	ldrh r1, [r0, #2]                  @ 08075AAE
	ands r6, r1                        @ 08075AB0
	strh r6, [r0, #2]                  @ 08075AB2
	str r2, [r0, #0xc]                 @ 08075AB4
	strb r4, [r0, #8]                  @ 08075AB6
	strb r4, [r0, #9]                  @ 08075AB8
	str r2, [r0, #0x20]                @ 08075ABA
	mov r3, r8                         @ 08075ABC
	strb r3, [r0, #0x1c]               @ 08075ABE
	str r2, [r0, #0x14]                @ 08075AC0
	strb r4, [r0, #0x18]               @ 08075AC2
	ldr r0, [r5]                       @ 08075AC4
	adds r0, #0x2b                     @ 08075AC6
	movs r2, #8                        @ 08075AC8
	strb r2, [r0]                      @ 08075ACA
	ldr r0, [r5]                       @ 08075ACC
	adds r0, #0x2c                     @ 08075ACE
	movs r1, #1                        @ 08075AD0
	strb r1, [r0]                      @ 08075AD2
	ldr r0, [r5]                       @ 08075AD4
	adds r0, #0x77                     @ 08075AD6
	strb r2, [r0]                      @ 08075AD8
	ldr r0, [r5]                       @ 08075ADA
	adds r0, #0x78                     @ 08075ADC
	strb r1, [r0]                      @ 08075ADE
	ldr r0, [r5]                       @ 08075AE0
	adds r0, #0xc3                     @ 08075AE2
	strb r4, [r0]                      @ 08075AE4
	ldr r0, [r5]                       @ 08075AE6
	adds r0, #0xc4                     @ 08075AE8
	strb r1, [r0]                      @ 08075AEA
	ldr r0, [r5]                       @ 08075AEC
	ldr r3, L_8075B3C                  @ 08075AEE
	adds r0, r0, r3                    @ 08075AF0
	strb r2, [r0]                      @ 08075AF2
	ldr r0, [r5]                       @ 08075AF4
	movs r2, #0xf4                     @ 08075AF6
	lsls r2, r2, #1                    @ 08075AF8
	adds r0, r0, r2                    @ 08075AFA
	strb r1, [r0]                      @ 08075AFC
	ldr r0, [r5]                       @ 08075AFE
	adds r3, #0x69                     @ 08075B00
	adds r0, r0, r3                    @ 08075B02
	movs r1, #0xff                     @ 08075B04
	strb r1, [r0]                      @ 08075B06
	ldr r0, [r5]                       @ 08075B08
	movs r1, #0x9d                     @ 08075B0A
	lsls r1, r1, #2                    @ 08075B0C
	adds r0, r0, r1                    @ 08075B0E
	movs r1, #1                        @ 08075B10
	rsbs r1, r1, #0                    @ 08075B12
	strb r1, [r0]                      @ 08075B14
	ldr r0, [r5]                       @ 08075B16
	adds r2, #0xe8                     @ 08075B18
	adds r0, r0, r2                    @ 08075B1A
	strb r4, [r0]                      @ 08075B1C
	ldr r0, [r5]                       @ 08075B1E
	adds r3, #0xa4                     @ 08075B20
	adds r0, r0, r3                    @ 08075B22
	strb r4, [r0]                      @ 08075B24
	ldr r0, [r5]                       @ 08075B26
	ldr r1, L_8075B40                  @ 08075B28
	adds r0, r0, r1                    @ 08075B2A
	strb r4, [r0]                      @ 08075B2C
	pop {r3}                           @ 08075B2E
	mov r8, r3                         @ 08075B30
	pop {r4, r5, r6}                   @ 08075B32
	pop {r0}                           @ 08075B34
	bx r0                              @ 08075B36
L_8075B38:
	.word gSndRam                      @ 08075B38
L_8075B3C:
	.word 0x000001E7                  @ 08075B3C
L_8075B40:
	.word 0x000002F5                  @ 08075B40

@ ---------------------------------------------------------------------------
@ void Snd_Init(void *ram)     API: ram = 0x2F8 bytes (the game: 03001190).
@   StopAll, hardware bits, default duty 50 % and wave Wave_Duty50, timers and
@   DMAs off, SOUNDBIAS resolution 6 bit / 262 kHz, NR52 = 0x8F,
@   NR50 = 0x77, SOUNDCNT_H = 0x0E (PSG 100 %, DS A and B 100 %).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_Init
Snd_Init:
	push {r4, lr}                      @ 08075B44
	ldr r4, L_8075C58                  @ 08075B46
	str r0, [r4]                       @ 08075B48
	bl Snd_StopAll                     @ 08075B4A
	ldr r4, [r4]                       @ 08075B4E
	mov ip, r4                         @ 08075B50
	movs r2, #0                        @ 08075B52
	movs r4, #0x80                     @ 08075B54
	lsls r4, r4, #1                    @ 08075B56
	mov r0, ip                         @ 08075B58
	strh r4, [r0]                      @ 08075B5A
	adds r0, #0x4c                     @ 08075B5C
	movs r3, #0x80                     @ 08075B5E
	lsls r3, r3, #2                    @ 08075B60
	strh r3, [r0]                      @ 08075B62
	adds r0, #0x4c                     @ 08075B64
	movs r1, #0x80                     @ 08075B66
	lsls r1, r1, #3                    @ 08075B68
	strh r1, [r0]                      @ 08075B6A
	adds r0, #0x4c                     @ 08075B6C
	strh r4, [r0]                      @ 08075B6E
	movs r0, #0x98                     @ 08075B70
	lsls r0, r0, #1                    @ 08075B72
	add r0, ip                         @ 08075B74
	strh r3, [r0]                      @ 08075B76
	movs r0, #0xbe                     @ 08075B78
	lsls r0, r0, #1                    @ 08075B7A
	add r0, ip                         @ 08075B7C
	strh r1, [r0]                      @ 08075B7E
	movs r0, #0xe4                     @ 08075B80
	lsls r0, r0, #1                    @ 08075B82
	add r0, ip                         @ 08075B84
	movs r1, #0x80                     @ 08075B86
	lsls r1, r1, #4                    @ 08075B88
	strh r1, [r0]                      @ 08075B8A
	movs r0, #0x81                     @ 08075B8C
	lsls r0, r0, #2                    @ 08075B8E
	add r0, ip                         @ 08075B90
	strh r1, [r0]                      @ 08075B92
	ldr r0, L_8075C5C                  @ 08075B94
	add r0, ip                         @ 08075B96
	movs r3, #0x80                     @ 08075B98
	lsls r3, r3, #5                    @ 08075B9A
	strh r3, [r0]                      @ 08075B9C
	ldr r0, L_8075C60                  @ 08075B9E
	add r0, ip                         @ 08075BA0
	movs r1, #0x80                     @ 08075BA2
	lsls r1, r1, #6                    @ 08075BA4
	strh r1, [r0]                      @ 08075BA6
	ldr r0, L_8075C64                  @ 08075BA8
	add r0, ip                         @ 08075BAA
	strh r3, [r0]                      @ 08075BAC
	ldr r0, L_8075C68                  @ 08075BAE
	add r0, ip                         @ 08075BB0
	strh r1, [r0]                      @ 08075BB2
	movs r0, #0xb5                     @ 08075BB4
	lsls r0, r0, #2                    @ 08075BB6
	add r0, ip                         @ 08075BB8
	str r2, [r0]                       @ 08075BBA
	movs r0, #0xb6                     @ 08075BBC
	lsls r0, r0, #2                    @ 08075BBE
	add r0, ip                         @ 08075BC0
	strh r2, [r0]                      @ 08075BC2
	movs r0, #0xb7                     @ 08075BC4
	lsls r0, r0, #2                    @ 08075BC6
	add r0, ip                         @ 08075BC8
	str r2, [r0]                       @ 08075BCA
	mov r0, ip                         @ 08075BCC
	adds r0, #0xb8                     @ 08075BCE
	ldr r1, L_8075C6C                  @ 08075BD0
	str r1, [r0]                       @ 08075BD2
	movs r0, #0xce                     @ 08075BD4
	lsls r0, r0, #1                    @ 08075BD6
	add r0, ip                         @ 08075BD8
	str r1, [r0]                       @ 08075BDA
	movs r1, #0x80                     @ 08075BDC
	mov r3, ip                         @ 08075BDE
	str r1, [r3, #0x20]                @ 08075BE0
	movs r0, #0x82                     @ 08075BE2
	lsls r0, r0, #1                    @ 08075BE4
	add r0, ip                         @ 08075BE6
	str r1, [r0]                       @ 08075BE8
	str r1, [r3, #0x6c]                @ 08075BEA
	movs r0, #0xa8                     @ 08075BEC
	lsls r0, r0, #1                    @ 08075BEE
	add r0, ip                         @ 08075BF0
	str r1, [r0]                       @ 08075BF2
	movs r0, #0xbb                     @ 08075BF4
	lsls r0, r0, #2                    @ 08075BF6
	add r0, ip                         @ 08075BF8
	str r2, [r0]                       @ 08075BFA
	movs r0, #0xbc                     @ 08075BFC
	lsls r0, r0, #2                    @ 08075BFE
	add r0, ip                         @ 08075C00
	str r2, [r0]                       @ 08075C02
	movs r0, #0xb7                     @ 08075C04
	lsls r0, r0, #2                    @ 08075C06
	add r0, ip                         @ 08075C08
	str r2, [r0]                       @ 08075C0A
	ldr r0, L_8075C70                  @ 08075C0C
	str r2, [r0]                       @ 08075C0E
	subs r0, #0x3c                     @ 08075C10
	str r2, [r0]                       @ 08075C12
	movs r0, #0xb9                     @ 08075C14
	lsls r0, r0, #2                    @ 08075C16
	add r0, ip                         @ 08075C18
	str r2, [r0]                       @ 08075C1A
	ldr r0, L_8075C74                  @ 08075C1C
	str r2, [r0]                       @ 08075C1E
	subs r0, #0x34                     @ 08075C20
	str r2, [r0]                       @ 08075C22
	movs r0, #0xba                     @ 08075C24
	lsls r0, r0, #2                    @ 08075C26
	add r0, ip                         @ 08075C28
	str r2, [r0]                       @ 08075C2A
	ldr r2, L_8075C78                  @ 08075C2C
	ldrh r1, [r2]                      @ 08075C2E
	ldr r0, L_8075C7C                  @ 08075C30
	ands r0, r1                        @ 08075C32
	movs r3, #0xc0                     @ 08075C34
	lsls r3, r3, #8                    @ 08075C36
	adds r1, r3, #0                    @ 08075C38
	orrs r0, r1                        @ 08075C3A
	strh r0, [r2]                      @ 08075C3C  SOUNDBIAS: 6-bit resolution
	ldr r1, L_8075C80                  @ 08075C3E
	movs r0, #0x8f                     @ 08075C40
	strb r0, [r1]                      @ 08075C42  NR52 = 0x8F
	subs r1, #4                        @ 08075C44
	movs r0, #0x77                     @ 08075C46
	strb r0, [r1]                      @ 08075C48  NR50 = 0x77
	adds r1, #2                        @ 08075C4A
	movs r0, #0xe                      @ 08075C4C
	strb r0, [r1]                      @ 08075C4E  SOUNDCNT_H low = 0x0E
	pop {r4}                           @ 08075C50
	pop {r0}                           @ 08075C52
	bx r0                              @ 08075C54
	.hword 0x0000                      @ 08075C56  (padding)
L_8075C58:
	.word gSndRam                      @ 08075C58
L_8075C5C:
	.word 0x00000242                  @ 08075C5C
L_8075C60:
	.word 0x00000266                  @ 08075C60
L_8075C64:
	.word 0x0000028A                  @ 08075C64
L_8075C68:
	.word 0x000002AE                  @ 08075C68
L_8075C6C:
	.word Wave_Duty50                  @ 08075C6C
L_8075C70:
	.word 0x04000100                  @ 08075C70
L_8075C74:
	.word 0x04000104                  @ 08075C74
L_8075C78:
	.word 0x04000088                  @ 08075C78
L_8075C7C:
	.word 0x00003FFF                  @ 08075C7C
L_8075C80:
	.word 0x04000084                  @ 08075C80

@ ---------------------------------------------------------------------------
@ void Pcm_Reset(Pcm *ch)
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Pcm_Reset
Pcm_Reset:
	movs r3, #0                        @ 08075C84
	strb r3, [r0]                      @ 08075C86
	str r3, [r0, #4]                   @ 08075C88
	ldrh r2, [r0, #2]                  @ 08075C8A
	movs r1, #0xff                     @ 08075C8C
	lsls r1, r1, #8                    @ 08075C8E
	ands r1, r2                        @ 08075C90
	movs r2, #0                        @ 08075C92
	strh r1, [r0, #2]                  @ 08075C94
	str r3, [r0, #0xc]                 @ 08075C96
	strb r2, [r0, #8]                  @ 08075C98
	strb r2, [r0, #9]                  @ 08075C9A
	str r3, [r0, #0x20]                @ 08075C9C
	movs r1, #0x11                     @ 08075C9E
	strb r1, [r0, #0x1c]               @ 08075CA0
	str r3, [r0, #0x14]                @ 08075CA2
	strb r2, [r0, #0x18]               @ 08075CA4
	bx lr                              @ 08075CA6

@ ---------------------------------------------------------------------------
@ void Tone_RunMacro(Tone *ch, u8 *macro)   UNREFERENCED: the same loop is
@   written out inline in Tone_Tick.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Tone_RunMacro
Tone_RunMacro:
	push {r4, r5, r6, lr}              @ 08075CA8
	adds r5, r0, #0                    @ 08075CAA
	ldr r6, [r5, #4]                   @ 08075CAC
	str r1, [r5, #4]                   @ 08075CAE
L_8075CB0:
	ldr r0, [r5, #4]                   @ 08075CB0
	ldrb r4, [r0]                      @ 08075CB2
	adds r0, #1                        @ 08075CB4
	str r0, [r5, #4]                   @ 08075CB6
	adds r0, r5, #0                    @ 08075CB8
	adds r1, r4, #0                    @ 08075CBA
	bl Tone_ExecCmd                    @ 08075CBC
	cmp r4, #0xcb                      @ 08075CC0
	bne L_8075CB0                      @ 08075CC2
	str r6, [r5, #4]                   @ 08075CC4
	pop {r4, r5, r6}                   @ 08075CC6
	pop {r0}                           @ 08075CC8
	bx r0                              @ 08075CCA

@ ---------------------------------------------------------------------------
@ u8 *Order_Next(OrderPos *o)   next pattern; an entry of 1 is a jump: the next
@   word is the new position.  Returns 0 at the end of a one-shot list.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Order_Next
Order_Next:
	adds r2, r0, #0                    @ 08075CCC
	ldr r3, [r2]                       @ 08075CCE
	ldrb r0, [r2, #4]                  @ 08075CD0
	adds r1, r0, #1                    @ 08075CD2
	strb r1, [r2, #4]                  @ 08075CD4
	lsls r0, r0, #0x18                 @ 08075CD6
	lsrs r0, r0, #0x16                 @ 08075CD8
	adds r0, r0, r3                    @ 08075CDA
	ldr r0, [r0]                       @ 08075CDC
	cmp r0, #1                         @ 08075CDE
	bne L_8075CF6                      @ 08075CE0
	ldrb r0, [r2, #4]                  @ 08075CE2
	lsls r0, r0, #2                    @ 08075CE4
	adds r0, r0, r3                    @ 08075CE6
	ldr r0, [r0]                       @ 08075CE8
	adds r1, r0, #1                    @ 08075CEA
	strb r1, [r2, #4]                  @ 08075CEC
	lsls r0, r0, #0x18                 @ 08075CEE
	lsrs r0, r0, #0x16                 @ 08075CF0
	adds r0, r0, r3                    @ 08075CF2
	ldr r0, [r0]                       @ 08075CF4
L_8075CF6:
	bx lr                              @ 08075CF6

@ ---------------------------------------------------------------------------
@ void Snd_PlaySong(int n)      API: unpause, start song n (0-31)
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_PlaySong
Snd_PlaySong:
	push {lr}                          @ 08075CF8
	ldr r1, L_8075D14                  @ 08075CFA
	ldr r2, [r1]                       @ 08075CFC
	movs r1, #0xb4                     @ 08075CFE
	lsls r1, r1, #2                    @ 08075D00
	adds r2, r2, r1                    @ 08075D02
	ldrb r3, [r2]                      @ 08075D04
	movs r1, #0xfe                     @ 08075D06
	ands r1, r3                        @ 08075D08
	strb r1, [r2]                      @ 08075D0A
	bl Song_Start                      @ 08075D0C
	pop {r0}                           @ 08075D10
	bx r0                              @ 08075D12
L_8075D14:
	.word gSndRam                      @ 08075D14

@ ---------------------------------------------------------------------------
@ void Snd_PlaySfx(int n)       API
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_PlaySfx
Snd_PlaySfx:
	push {lr}                          @ 08075D18
	bl Sfx_Dispatch                    @ 08075D1A
	pop {r0}                           @ 08075D1E
	bx r0                              @ 08075D20
	.hword 0x0000                      @ 08075D22  (padding)

@ ---------------------------------------------------------------------------
@ void Snd_Resume(void)         API: clear the pause bit
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Snd_Resume
Snd_Resume:
	ldr r0, L_8075D38                  @ 08075D24
	ldr r1, [r0]                       @ 08075D26
	movs r0, #0xb4                     @ 08075D28
	lsls r0, r0, #2                    @ 08075D2A
	adds r1, r1, r0                    @ 08075D2C
	ldrb r2, [r1]                      @ 08075D2E
	movs r0, #0xfe                     @ 08075D30
	ands r0, r2                        @ 08075D32
	strb r0, [r1]                      @ 08075D34
	bx lr                              @ 08075D36
L_8075D38:
	.word gSndRam                      @ 08075D38

@ ---------------------------------------------------------------------------
@ void Pcm_DmaIrqA(void)   DMA1 interrupt (one per 16-byte FIFO refill; the
@   game's IRQ table at 08019B24 points here).  Counts the bytes down; at the
@   end stops Timer 0 / DMA1 and raises the channel's "finished" flag.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Pcm_DmaIrqA
Pcm_DmaIrqA:
	ldr r3, L_8075D7C                  @ 08075D3C
	ldr r2, [r3]                       @ 08075D3E
	movs r0, #0xb9                     @ 08075D40
	lsls r0, r0, #2                    @ 08075D42
	adds r1, r2, r0                    @ 08075D44
	ldr r0, [r1]                       @ 08075D46
	cmp r0, #0                         @ 08075D48
	beq L_8075D78                      @ 08075D4A
	subs r0, #0x10                     @ 08075D4C
	str r0, [r1]                       @ 08075D4E
	cmp r0, #0                         @ 08075D50
	bgt L_8075D78                      @ 08075D52
	movs r1, #0xbb                     @ 08075D54
	lsls r1, r1, #2                    @ 08075D56
	adds r0, r2, r1                    @ 08075D58
	ldr r1, [r0]                       @ 08075D5A
	cmp r1, #0                         @ 08075D5C
	beq L_8075D64                      @ 08075D5E
	movs r0, #1                        @ 08075D60
	strb r0, [r1]                      @ 08075D62
L_8075D64:
	ldr r0, L_8075D80                  @ 08075D64
	movs r1, #0                        @ 08075D66
	str r1, [r0]                       @ 08075D68
	subs r0, #0x3c                     @ 08075D6A
	str r1, [r0]                       @ 08075D6C
	ldr r0, [r3]                       @ 08075D6E
	movs r2, #0xb9                     @ 08075D70
	lsls r2, r2, #2                    @ 08075D72
	adds r0, r0, r2                    @ 08075D74
	str r1, [r0]                       @ 08075D76
L_8075D78:
	bx lr                              @ 08075D78
	.hword 0x0000                      @ 08075D7A  (padding)
L_8075D7C:
	.word gSndRam                      @ 08075D7C
L_8075D80:
	.word 0x04000100                  @ 08075D80

@ ---------------------------------------------------------------------------
@ void Pcm_DmaIrqB(void)   DMA2 interrupt (08019B28), FIFO B
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Pcm_DmaIrqB
Pcm_DmaIrqB:
	ldr r3, L_8075DC4                  @ 08075D84
	ldr r2, [r3]                       @ 08075D86
	movs r0, #0xba                     @ 08075D88
	lsls r0, r0, #2                    @ 08075D8A
	adds r1, r2, r0                    @ 08075D8C
	ldr r0, [r1]                       @ 08075D8E
	cmp r0, #0                         @ 08075D90
	beq L_8075DC0                      @ 08075D92
	subs r0, #0x10                     @ 08075D94
	str r0, [r1]                       @ 08075D96
	cmp r0, #0                         @ 08075D98
	bgt L_8075DC0                      @ 08075D9A
	movs r1, #0xbc                     @ 08075D9C
	lsls r1, r1, #2                    @ 08075D9E
	adds r0, r2, r1                    @ 08075DA0
	ldr r1, [r0]                       @ 08075DA2
	cmp r1, #0                         @ 08075DA4
	beq L_8075DAC                      @ 08075DA6
	movs r0, #1                        @ 08075DA8
	strb r0, [r1]                      @ 08075DAA
L_8075DAC:
	ldr r0, L_8075DC8                  @ 08075DAC
	movs r1, #0                        @ 08075DAE
	str r1, [r0]                       @ 08075DB0
	subs r0, #0x34                     @ 08075DB2
	str r1, [r0]                       @ 08075DB4
	ldr r0, [r3]                       @ 08075DB6
	movs r2, #0xba                     @ 08075DB8
	lsls r2, r2, #2                    @ 08075DBA
	adds r0, r0, r2                    @ 08075DBC
	str r1, [r0]                       @ 08075DBE
L_8075DC0:
	bx lr                              @ 08075DC0
	.hword 0x0000                      @ 08075DC2  (padding)
L_8075DC4:
	.word gSndRam                      @ 08075DC4
L_8075DC8:
	.word 0x04000104                  @ 08075DC8

@ Two empty functions, unreferenced.
	.thumb_func
	.global Snd_EmptyStub1
Snd_EmptyStub1:
	bx lr                              @ 08075DCC
	.hword 0x0000                      @ 08075DCE  (padding)
	.thumb_func
	.global Snd_EmptyStub2
Snd_EmptyStub2:
	bx lr                              @ 08075DD0
	.hword 0x0000                      @ 08075DD2  (padding)

@ ---------------------------------------------------------------------------
@ void Sfx_Dispatch(int n)   SfxTable[n] = {handler, arg0, arg1}: handler(arg0, arg1)
@   (no range check, no priority).
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Sfx_Dispatch
Sfx_Dispatch:
	push {r4, lr}                      @ 08075DD4
	ldr r3, L_8075E00                  @ 08075DD6
	lsls r1, r0, #1                    @ 08075DD8
	adds r1, r1, r0                    @ 08075DDA
	lsls r2, r1, #2                    @ 08075DDC
	adds r0, r2, r3                    @ 08075DDE
	ldr r4, [r0]                       @ 08075DE0
	cmp r4, #0                         @ 08075DE2
	beq L_8075DF8                      @ 08075DE4
	adds r0, r3, #4                    @ 08075DE6
	adds r0, r2, r0                    @ 08075DE8
	ldr r0, [r0]                       @ 08075DEA
	adds r1, r3, #0                    @ 08075DEC
	adds r1, #8                        @ 08075DEE
	adds r1, r2, r1                    @ 08075DF0
	ldr r1, [r1]                       @ 08075DF2
	bl _call_via_r4                    @ 08075DF4
L_8075DF8:
	pop {r4}                           @ 08075DF8
	pop {r0}                           @ 08075DFA
	bx r0                              @ 08075DFC
	.hword 0x0000                      @ 08075DFE  (padding)
L_8075E00:
	.word SfxTable                     @ 08075E00

@ ---------------------------------------------------------------------------
@ Sfx starters (handlers in SfxTable): reset the channel and point it at the
@ stream.  PCM sfx use the global SampleTable.  No starter exists for SQ2
@ (ch4) or noise (ch7) sfx.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Sfx_StartPcmA
Sfx_StartPcmA:
	push {r4, r5, lr}                  @ 08075E04
	adds r5, r0, #0                    @ 08075E06
	ldr r4, L_8075E30                  @ 08075E08
	ldr r0, [r4]                       @ 08075E0A
	movs r1, #0xa2                     @ 08075E0C
	lsls r1, r1, #2                    @ 08075E0E
	adds r0, r0, r1                    @ 08075E10
	bl Pcm_Reset                       @ 08075E12
	ldr r2, [r4]                       @ 08075E16
	movs r0, #0xaa                     @ 08075E18
	lsls r0, r0, #2                    @ 08075E1A
	adds r1, r2, r0                    @ 08075E1C
	ldr r0, L_8075E34                  @ 08075E1E
	str r0, [r1]                       @ 08075E20
	movs r1, #0xa3                     @ 08075E22
	lsls r1, r1, #2                    @ 08075E24
	adds r0, r2, r1                    @ 08075E26
	str r5, [r0]                       @ 08075E28
	pop {r4, r5}                       @ 08075E2A
	pop {r0}                           @ 08075E2C
	bx r0                              @ 08075E2E
L_8075E30:
	.word gSndRam                      @ 08075E30
L_8075E34:
	.word SampleTable                  @ 08075E34
	.thumb_func
	.global Sfx_StartPcmB
Sfx_StartPcmB:
	push {r4, r5, lr}                  @ 08075E38
	adds r5, r0, #0                    @ 08075E3A
	ldr r4, L_8075E64                  @ 08075E3C
	ldr r0, [r4]                       @ 08075E3E
	movs r1, #0xab                     @ 08075E40
	lsls r1, r1, #2                    @ 08075E42
	adds r0, r0, r1                    @ 08075E44
	bl Pcm_Reset                       @ 08075E46
	ldr r2, [r4]                       @ 08075E4A
	movs r0, #0xb3                     @ 08075E4C
	lsls r0, r0, #2                    @ 08075E4E
	adds r1, r2, r0                    @ 08075E50
	ldr r0, L_8075E68                  @ 08075E52
	str r0, [r1]                       @ 08075E54
	movs r1, #0xac                     @ 08075E56
	lsls r1, r1, #2                    @ 08075E58
	adds r0, r2, r1                    @ 08075E5A
	str r5, [r0]                       @ 08075E5C
	pop {r4, r5}                       @ 08075E5E
	pop {r0}                           @ 08075E60
	bx r0                              @ 08075E62
L_8075E64:
	.word gSndRam                      @ 08075E64
L_8075E68:
	.word SampleTable                  @ 08075E68
	.thumb_func
	.global Sfx_StartSq1
Sfx_StartSq1:
	push {r4, r5, lr}                  @ 08075E6C
	adds r5, r0, #0                    @ 08075E6E
	ldr r4, L_8075E88                  @ 08075E70
	ldr r0, [r4]                       @ 08075E72
	adds r0, #0xe4                     @ 08075E74
	bl Tone_Reset                      @ 08075E76
	ldr r0, [r4]                       @ 08075E7A
	adds r0, #0xe8                     @ 08075E7C
	str r5, [r0]                       @ 08075E7E
	pop {r4, r5}                       @ 08075E80
	pop {r0}                           @ 08075E82
	bx r0                              @ 08075E84
	.hword 0x0000                      @ 08075E86  (padding)
L_8075E88:
	.word gSndRam                      @ 08075E88
	.thumb_func
	.global Sfx_StartWave
Sfx_StartWave:
	push {r4, r5, lr}                  @ 08075E8C
	adds r5, r0, #0                    @ 08075E8E
	ldr r4, L_8075EB0                  @ 08075E90
	ldr r0, [r4]                       @ 08075E92
	movs r1, #0xbe                     @ 08075E94
	lsls r1, r1, #1                    @ 08075E96
	adds r0, r0, r1                    @ 08075E98
	bl Tone_Reset                      @ 08075E9A
	ldr r0, [r4]                       @ 08075E9E
	movs r1, #0xc0                     @ 08075EA0
	lsls r1, r1, #1                    @ 08075EA2
	adds r0, r0, r1                    @ 08075EA4
	str r5, [r0]                       @ 08075EA6
	pop {r4, r5}                       @ 08075EA8
	pop {r0}                           @ 08075EAA
	bx r0                              @ 08075EAC
	.hword 0x0000                      @ 08075EAE  (padding)
L_8075EB0:
	.word gSndRam                      @ 08075EB0

@ ---------------------------------------------------------------------------
@ void Song_Start(int n)
@   Song (SongTable[n], n < 32):
@     +00 instrument table  +04 drum table  +08 sample table  +0C arpeggio table
@     +10 tracks: {u32 order list; u8 channel; pad} ... terminated by 0
@   channel 0-5 -> tone, 6-7 -> noise, 8-11 -> pcm.  Each track's channel is
@   reset, gets its tables and order list, and starts the first pattern.
@ ---------------------------------------------------------------------------
	.thumb_func
	.global Song_Start
Song_Start:
	push {r4, r5, r6, r7, lr}          @ 08075EB4
	mov r7, sb                         @ 08075EB6
	mov r6, r8                         @ 08075EB8
	push {r6, r7}                      @ 08075EBA
	adds r4, r0, #0                    @ 08075EBC
	ldr r5, L_8075F38                  @ 08075EBE
	bl Snd_ResetMusic                  @ 08075EC0
	cmp r4, #0x1f                      @ 08075EC4  n < 32
	bls L_8075ECA                      @ 08075EC6
	b L_8075FF0                        @ 08075EC8
L_8075ECA:
	lsls r0, r4, #2                    @ 08075ECA
	adds r0, r0, r5                    @ 08075ECC
	ldr r5, [r0]                       @ 08075ECE
	cmp r5, #0                         @ 08075ED0
	bne L_8075ED6                      @ 08075ED2
	b L_8075FF0                        @ 08075ED4
L_8075ED6:
	mov sb, r5                         @ 08075ED6
	mov r1, sb                         @ 08075ED8
	adds r1, #0x10                     @ 08075EDA
	mov r2, sb                         @ 08075EDC
	ldr r0, [r2, #0x10]                @ 08075EDE
	cmp r0, #0                         @ 08075EE0
	bne L_8075EE6                      @ 08075EE2
	b L_8075FF0                        @ 08075EE4
L_8075EE6:
	ldr r3, L_8075F3C                  @ 08075EE6
	mov r8, r3                         @ 08075EE8
	adds r7, r1, #0                    @ 08075EEA
L_8075EEC:
	ldrb r4, [r7, #4]                  @ 08075EEC
	adds r6, r4, #0                    @ 08075EEE
	cmp r4, #5                         @ 08075EF0  tone channel 0-5
	bhi L_8075F40                      @ 08075EF2
	movs r0, #0x4c                     @ 08075EF4
	muls r4, r0, r4                    @ 08075EF6
	mov r1, r8                         @ 08075EF8
	ldr r0, [r1]                       @ 08075EFA
	adds r0, r0, r4                    @ 08075EFC
	bl Tone_Reset                      @ 08075EFE
	mov r3, r8                         @ 08075F02
	ldr r2, [r3]                       @ 08075F04
	adds r0, r2, #0                    @ 08075F06
	adds r0, #0x48                     @ 08075F08
	adds r0, r0, r4                    @ 08075F0A
	mov r3, sb                         @ 08075F0C
	ldr r1, [r3]                       @ 08075F0E
	str r1, [r0]                       @ 08075F10
	adds r0, r2, #0                    @ 08075F12
	adds r0, #0x44                     @ 08075F14
	adds r0, r0, r4                    @ 08075F16
	ldr r1, [r3, #0xc]                 @ 08075F18
	str r1, [r0]                       @ 08075F1A
	adds r0, r2, #0                    @ 08075F1C
	adds r0, #0x38                     @ 08075F1E
	adds r0, r0, r4                    @ 08075F20
	ldr r1, [r7]                       @ 08075F22
	str r1, [r0]                       @ 08075F24
	adds r0, r2, r4                    @ 08075F26
	adds r0, #0x38                     @ 08075F28
	bl Order_Next                      @ 08075F2A
	mov r2, r8                         @ 08075F2E
	ldr r1, [r2]                       @ 08075F30
	adds r1, #4                        @ 08075F32
	b L_8075FE2                        @ 08075F34
	.hword 0x0000                      @ 08075F36  (padding)
L_8075F38:
	.word SongTable                    @ 08075F38
L_8075F3C:
	.word gSndRam                      @ 08075F3C
L_8075F40:
	cmp r4, #7                         @ 08075F40  noise channel 6-7
	bhi L_8075F8E                      @ 08075F42
	lsls r5, r4, #4                    @ 08075F44
	subs r5, r5, r4                    @ 08075F46
	lsls r5, r5, #2                    @ 08075F48
	adds r5, #0x60                     @ 08075F4A
	mov r3, r8                         @ 08075F4C
	ldr r0, [r3]                       @ 08075F4E
	adds r0, r0, r5                    @ 08075F50
	bl Noise_Reset                     @ 08075F52
	mov r1, r8                         @ 08075F56
	ldr r0, [r1]                       @ 08075F58
	subs r1, r4, #6                    @ 08075F5A
	lsls r4, r1, #4                    @ 08075F5C
	subs r4, r4, r1                    @ 08075F5E
	lsls r4, r4, #2                    @ 08075F60
	movs r2, #0x80                     @ 08075F62
	lsls r2, r2, #2                    @ 08075F64
	adds r1, r0, r2                    @ 08075F66
	adds r1, r1, r4                    @ 08075F68
	mov r3, sb                         @ 08075F6A
	ldr r2, [r3, #4]                   @ 08075F6C
	str r2, [r1]                       @ 08075F6E
	movs r2, #0xfa                     @ 08075F70
	lsls r2, r2, #1                    @ 08075F72
	adds r1, r0, r2                    @ 08075F74
	adds r1, r1, r4                    @ 08075F76
	ldr r2, [r7]                       @ 08075F78
	str r2, [r1]                       @ 08075F7A
	adds r0, r0, r5                    @ 08075F7C
	adds r0, #0x2c                     @ 08075F7E
	bl Order_Next                      @ 08075F80
	mov r3, r8                         @ 08075F84
	ldr r1, [r3]                       @ 08075F86
	movs r2, #0xe6                     @ 08075F88
	lsls r2, r2, #1                    @ 08075F8A
	b L_8075FE0                        @ 08075F8C
L_8075F8E:
	cmp r6, #0xb                       @ 08075F8E  pcm channel 8-11
	bhi L_8075FE6                      @ 08075F90
	lsls r5, r6, #3                    @ 08075F92
	adds r5, r5, r6                    @ 08075F94
	lsls r5, r5, #2                    @ 08075F96
	movs r3, #0x90                     @ 08075F98
	lsls r3, r3, #1                    @ 08075F9A
	adds r5, r5, r3                    @ 08075F9C
	mov r1, r8                         @ 08075F9E
	ldr r0, [r1]                       @ 08075FA0
	adds r0, r0, r5                    @ 08075FA2
	bl Pcm_Reset                       @ 08075FA4
	mov r2, r8                         @ 08075FA8
	ldr r0, [r2]                       @ 08075FAA
	adds r1, r6, #0                    @ 08075FAC
	subs r1, #8                        @ 08075FAE
	lsls r4, r1, #3                    @ 08075FB0
	adds r4, r4, r1                    @ 08075FB2
	lsls r4, r4, #2                    @ 08075FB4
	movs r3, #0x98                     @ 08075FB6
	lsls r3, r3, #2                    @ 08075FB8
	adds r1, r0, r3                    @ 08075FBA
	adds r1, r1, r4                    @ 08075FBC
	mov r3, sb                         @ 08075FBE
	ldr r2, [r3, #8]                   @ 08075FC0
	str r2, [r1]                       @ 08075FC2
	movs r2, #0x95                     @ 08075FC4
	lsls r2, r2, #2                    @ 08075FC6
	adds r1, r0, r2                    @ 08075FC8
	adds r1, r1, r4                    @ 08075FCA
	ldr r2, [r7]                       @ 08075FCC
	str r2, [r1]                       @ 08075FCE
	adds r0, r0, r5                    @ 08075FD0
	adds r0, #0x14                     @ 08075FD2
	bl Order_Next                      @ 08075FD4
	mov r3, r8                         @ 08075FD8
	ldr r1, [r3]                       @ 08075FDA
	movs r2, #0x91                     @ 08075FDC
	lsls r2, r2, #2                    @ 08075FDE
L_8075FE0:
	adds r1, r1, r2                    @ 08075FE0
L_8075FE2:
	adds r1, r1, r4                    @ 08075FE2
	str r0, [r1]                       @ 08075FE4
L_8075FE6:
	adds r7, #8                        @ 08075FE6
	ldr r0, [r7]                       @ 08075FE8
	cmp r0, #0                         @ 08075FEA
	beq L_8075FF0                      @ 08075FEC
	b L_8075EEC                        @ 08075FEE
L_8075FF0:
	pop {r3, r4}                       @ 08075FF0
	mov r8, r3                         @ 08075FF2
	mov sb, r4                         @ 08075FF4
	pop {r4, r5, r6, r7}               @ 08075FF6
	pop {r0}                           @ 08075FF8
	bx r0                              @ 08075FFA

@ _call_via_r4 belongs to the C library (08076050, after the driver);
@ it is assembled here only so that the linker sees a Thumb target.
	.section .callvia, "ax"
	.thumb_func
_call_via_r4:
	bx r4

