        .ORG    0
        .ORG    40h

INT40h: jp      VBlank
        RETI
        RETI
        RETI
        RETI
        RETI

        .ORG    100h           ; Gameboy info area

        NOP                     ; Gameboy startup code
        JP      Start
        .BYTE   0CEh,0EDh,66h,66h,0CCh,0Dh,0,0Bh,03h,73h,0,83h,0,0Ch,0,0Dh
        .BYTE   0,08h,11h,1Fh,88h,89h,0,0Eh,0DCh,0CCh,6Eh,0E6h,0DDh,0DDh,0D9h,99h
        .BYTE   0BBh,0BBh,67h,63h,6Eh,0Eh,0ECh,0CCh,0DDh,0DCh,99h,9Fh,0BBh,0B9h,33h,3Eh
        .BYTE   "123456789012345"
        .BYTE   0               ; CGB ja/nee
        .BYTE   0,0,0           ; SGB info
        .BYTE   0h,0,0          ; ROM, 32kB ROM, NO RAM
        .BYTE   0               ; Non-japanese
        .BYTE   0               ; Licensee number
        .BYTE   0               ; Version number
        .BYTE   0               ; Complement
        .BYTE   0,0             ; Checksum ******* klopt niet!

Start:
;*****************************************************************************
;* NINTENDO GAMEBOY - AUDIO-DRIVER                                           *
;* (C) 1993-1999 MANIACS OF NOISE                                                 *
;*****************************************************************************
;* MUSIC & SFX BY        :JEROEN TEL                                         *
;* FORMAT                :NINTENDO GAMEBOY                                   *
;*****************************************************************************
;		*** SPECIFICATIONS ***
;
;
; INITIALISATION FOR ALL CHANNELS: CALL  MAININIT  (GAME-INITIALISATION)
;
; INITIALISATION OF INDIVIDUAL CHANNEL: LD	A,#XX (AUDIO-NUMBER)
;					CALL	AUDIOIN0-AUDIOIN3
;
; PLAY AN INDIVIDUAL CHANNEL:		CALL	AUDIOPL0-AUDIOPL3 (V-BLANK)
;
;
; THE MUSIC AND SOUNDEFFECTS ARE SPECIFIED IN THE 'AUDIOTAB'. THE FIRST NUMBER
; INDICATES THE AUDIO-NUMBER. THE SECOND NUMBER STANDS FOR THE CHANNEL-NUMBER
; TO INITIALISE THE AUDIO-PIECE ON.
;
; EXAMPLE:	LD	A,#35	 (THIS NUMBER IS SPECIFIED IN 'AUDIOTAB'
;		CALL	AUDIOIN2 (THE CHANNEL-NUMBER TO INITIALISE).
;
; BEST REGARDS,
;
; JEROEN TEL / MANIACS OF NOISE
;
; HARMONIESTRAAT 77
; 5702 JD HELMOND
; NL
;
; TEL: (+31) - (0)4290-521950
;----------------------------------------------------------------------------

#DEFINE         DUMPA   PUSH    AF
#DEFCONT        \ LD      BC,$0006
#DEFCONT        \ CALL    SETPOS
#DEFCONT        \ POP     AF
#DEFCONT        \ CALL    DUMP_HEX:


#DEFINE         DUMPAFREEZE     PUSH    AF
#DEFCONT        \ LD      BC,$0006
#DEFCONT        \ CALL    SETPOS
#DEFCONT        \ POP     AF
#DEFCONT        \ CALL    DUMP_HEX:
#DEFCONT        \ XOR     A
#DEFCONT        \ LD      [NR52],A
#DEFCONT        \ JP      $0153

;****************************************
;*          RAM ALLOCATION
;****************************************

MBASE           .equ       $DFC0

SCRADD          .equ       MBASE+2                 ;WORD


;****************************************
;*          CONTROL REGISTERS           *
;****************************************

STOP            .equ       0
AT              .equ       1

BANKSEL         .equ       $3FFF

P1              .equ       $FF00           ;KEY PORT

SB              .equ       $FF01           ;SERIAL DATA
SC              .equ       $FF02           ;SERIAL CONTROL

DIV             .equ       $FF04           ;DIVIDER
TIMA            .equ       $FF05           ;TIMER
TMA             .equ       $FF06           ;TIMER
TAC             .equ       $FF07           ;TIMER CONTROLL

IF              .equ       $FF0F           ;INTERRUPT FLAG
IE              .equ       $FFFF           ;INTERRUPT ENABLE FLAG

NR10            .equ       $FF10           ;SOUND REGISTERS FOR CHANNEL 1
NR11            .equ       $FF11
NR12            .equ       $FF12
NR13            .equ       $FF13
NR14            .equ       $FF14

NR21            .equ       $FF16           ;SOUND REGISTERS FOR CHANNEL 2
NR22            .equ       $FF17
NR23            .equ       $FF18
NR24            .equ       $FF19

NR30            .equ       $FF1A           ;SOUND REGISTERS FOR CHANNEL 3
NR31            .equ       $FF1B
NR32            .equ       $FF1C
NR33            .equ       $FF1D
NR34            .equ       $FF1E

NR41            .equ       $FF20           ;SOUND REGISTERS FOR CHANNEL 4
NR42            .equ       $FF21
NR43            .equ       $FF22
NR44            .equ       $FF23

NR50            .equ       $FF24           ;CHANNEL OUTPUT CONTROL
NR51            .equ       $FF25
NR52            .equ       $FF26

WAVERAM         .equ       $FF30

LCDC            .equ       $FF40           ;LCD CONTROLL
STAT            .equ       $FF41           ;LCDC STATUS

SCY             .equ       $FF42           ;SCROLL X
SCX             .equ       $FF43           ;SCROLL Y

LY              .equ       $FF44           ;LCDC Y
LYC             .equ       $FF45           ;LCDC Y COMPARE

DMA             .equ       $FF46           ;DMA CONTROL

BGP             .equ       $FF47           ;BAK PALET
OBP0            .equ       $FF48           ;OBJ 0 PALET
OBP1            .equ       $FF49           ;OBJ 1 PALET

WY              .equ       $FF4A           ;WINDOW X
WX              .equ       $FF4B           ;WINDOW Y
			
;****************************************
;*               VARIABLES              *
;****************************************

AUDIONR         .equ       $FF80           ; AUDIO-PIECE SELECTION

IEB             .equ       $FF81


CNT1            .equ       $FF8A           ; KEYS DEPRESSED
TRG1            .equ       $FF8B           ; KEYS PRESSED THIS FRAME

;****************************************
;*               PLAY AUDIO             *
;****************************************

                CALL    CLS

;               LD      DE,$9C00
;               LD      HL,$9800
;_COPY_01       CALL    WAIT_STAT 
;               LD      A,[DE]
;               SUB     $20
;               LD      [HLI],A
;
;		INC	DE
;		BIT	2,H
;               jp      Z,_COPY_01 

		xor	a				; CLEAR KEY-BUFFER
                LD      [CNT1],A

		CALL	MAININIT

                LD      A,$01
		CALL	AUDIOIN1
                LD      A,$00
		CALL	AUDIOIN2
                LD      A,$02
                CALL    AUDIOIN3
                LD      A,$03
		CALL	AUDIOIN4

                LD      A,$00
                LD      [AUDIONR],A

		
MAINLOOP	CALL	VBLANK				; WAIT

                LD      BC,$0000
		CALL	SETPOS
		xor	a
		CALL	DUMP_HEX
		
		CALL	WAIT_STAT 			; CHANGE COLOR
                LD      A,[BGP]
                AND     $FC
                OR      $02
                LD      [BGP],A

		CALL	AUDIOPL1			; PLAY CHANNEL 1
		CALL	AUDIOPL2
		CALL	AUDIOPL3
		CALL	AUDIOPL4

		CALL	WAIT_STAT			; RESTORE COLOR
                LD      A,[BGP]
                AND     $FC
                LD      [BGP],A

                LD      BC,$0910                        ; SET POS FOR PRTCHR
		CALL	SETPOS

		CALL	CONT				; READ KEYS
                LD      A,[TRG1]
		BIT	3,A				; CHECK "START"
		JP	NZ,DOWNLOAD 
		LD	B,A

                LD      A,[AUDIONR]
		BIT	6,B	  			; CHECK "UP"
                JP      Z,_SKIP1
		INC	A
_SKIP1          BIT     7,B                             ; CHECK "DOWN"
                JP      Z,_SKIP2
		DEC	A
_SKIP2          LD      [AUDIONR],A

		CALL	DUMP_HEX

		BIT	2,B	  			; CHECK "SELECT"
		JP	NZ,RESTART

		BIT	1,B				; CHECK "B"
		JP	NZ,FASTPLAY

		BIT	0,B				; CHECK "A"
		JP	NZ,FASTPLAY

		JP	MAINLOOP

DOWNLOAD	
		XOR	A				; SET SOUND OFF
                LD      [NR52],A
		CALL	CLS				; DOWNLOAD MESSAGE		CALL	PRINT
		CALL	PRINT
                .DB      AT,$07
                .DB      "  HELP, FEED ME !!! ",STOP
                JP      $0153                           ; GO TO DOWNLOADER

RESTART		LD	HL,SFXTAB0	     		; RESTART AUDIO
                LD      A,[AUDIONR]
		LD	E,A
                LD      D,$00
		ADD	HL,DE
                LD      A,[HL]
		CALL	AUDIOIN1
		
  		LD	HL,SFXTAB1
                LD      A,[AUDIONR]
		LD	E,A
                LD      D,$00
		ADD	HL,DE
                LD      A,[HL]
		CALL	AUDIOIN2

		LD	HL,SFXTAB2
                LD      A,[AUDIONR]
		LD	E,A
                LD      D,$00
		ADD	HL,DE
                LD      A,[HL]
		CALL	AUDIOIN3

		LD	HL,SFXTAB3
                LD      A,[AUDIONR]
		LD	E,A
                LD      D,$00
		ADD	HL,DE
                LD      A,[HL]
		CALL	AUDIOIN4

		JP	MAINLOOP

FASTPLAY	CALL	WAIT_STAT			; CHANGE COLOR
                LD      A,[BGP]
                AND     $3C
                OR      $03
                LD      [BGP],A

_02
		CALL	AUDIOPL1			; FAST FORWARD
		CALL	AUDIOPL2
		CALL	AUDIOPL3
		CALL	AUDIOPL4
	
		CALL	CONT				; CHECK KEYS
                LD      A,[CNT1]
		BIT	1,A
                jp      NZ,_02
		BIT	0,A
                jp      NZ,_02

		CALL	WAIT_STAT
                LD      A,[BGP]                         ; RESTORE COLOR
                AND     $3C
                OR      $C0
                LD      [BGP],A

		JP	MAINLOOP

;****************************************************************************
;*		SUBROUTINES
;****************************************************************************

DUMP_HEX	PUSH	AF
		SWAP	A
                CALL    _01
		POP	AF
_01             AND     $0F
                CP      $0A
                jp      C,_02b
                ADD     A,$07
_02b            ADD     A,$30
		JP	PRCHR

;LCDC_OFF       LD      A,[IE]
;               LD      [IEB],A                 ; SAVE INT ENABLE FLAG
;		RES	0,A			; DISABLE INTERUPT
;               LD      [IE],A
;LCDC_OF10
;               LD      A,[LY]                  ; WAIT V_BLANK [LY=145]
;		CP	145
;		jp	NZ,LCDC_OF10
;
;               LD      A,[LCDC]                ; STOP LCDC
;		AND	%01111111
;               LD      [LCDC],A
;
;               LD      A,[IEB]
;               LD      [IE],A                  ; ENABLE INTERUPT
;
;		RET
		

CONT            LD      C,$00                   ; KEY PORT ADDRESS

                LD      A,$20                   ; P14 LOW P15 HI
                LD      [C],A
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; READ KEY DATA [L,R,U,D]

		LD	B,A
                LD      A,$10                   ; P15 LOW P14 HI
                LD      [C],A
		LD	A,B

                AND     $0F
		SWAP	A
		LD	B,A

                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; DUMMY WAIT
                LD      A,[C]                   ; READ DATA [A,B,START,SELECT]

                AND     $0F
		OR	B
		CPL
		LD	B,A			; KEY DATA

                LD      A,$30                   ; P14 HI P15 HI
                LD      [C],A

                LD      A,[CNT1]
		XOR	B
		AND	B
                LD      [TRG1],A

		LD	A,B
                LD      [CNT1],A

		RET

VBLANK          LD      A,[LY]
                CP      $58                     ; Y-POS >90 [=VBLANK] ?         jp      CC,@LOOP
		jp	NZ,VBLANK
		RET

;****************************************
;*            CLEAR SCREEN
;****************************************

CLS             LD      HL,$9800
                LD      B,$00
		XOR	A

_LOOP           CALL    WAIT_STAT
                LD      [HLI],A
                LD      [HLI],A
                LD      [HLI],A
                LD      [HLI],A
                DJNZ    _LOOP
		RET

;****************************************
;*          LOCATE CHAR ON MAP
;*                IN BC
;****************************************

CHPOS		LD	L,B
                LD      H,$00
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
		ADD	HL,HL
                LD      B,$00
		ADD	HL,BC
                LD      BC,$9800
		ADD	HL,BC
		RET

;****************************************
;*            SET MAP POSITION
;****************************************
		
SETPOS		CALL	CHPOS
		LD	A,L
                LD      [SCRADD],A
		LD	A,H
                LD      [SCRADD+1],A
		RET

;****************************************
;*          PRINT A CHR ON MAP
;****************************************

PRCHR		SUB	32

PRCHAR		CALL	WAIT_STAT
		LD	HL,SCRADD
                LD      E,[HL]
		INC	HL
                LD      D,[HL]

                LD      [DE],A
 
CURR		INC	DE
                LD      [HL],D
		DEC	HL
                LD      [HL],E
		RET

;****************************************
;* WAIT FOR CORRECT TIME TO PUT ON CHRS
;****************************************

WAIT_STAT	PUSH	AF

_WAIT           LD      A,[STAT]
		AND	2
                JP      Z,_WAIT

_WAIT2          LD      A,[STAT]
		AND	2
                JP      NZ,_WAIT2

		POP	AF   
		RET

;****************************************
;*       WAIT FOR FRAME FLYBACK
;****************************************

;WAIT_FLY	PUSH	AF
;
;_WAIT          LDZ     A,[LY]
;		CP	145
;               JP      NZ,_WAIT
;
;		POP	AF
;		RET

;****************************************
;*            PRINT A STRING
;****************************************

PRINT		POP	HL

_LOOP2          LD      A,[HL]
		CP	STOP
                JP      Z,_END

		CP	AT
                JP      Z,_AT
		
		PUSH	HL
		SUB	32
		CALL	PRCHAR
		POP	HL

		INC	HL
                JP      _LOOP2

_AT             INC     HL
                LD      B,[HL]
		INC	HL
                LD      C,[HL]
		INC	HL

		PUSH	HL
		CALL	SETPOS
		POP	HL
					  
                JP      _LOOP
		
_END            INC     HL
                JP      [HL]

                .DB    00,01,02,03,04

;!!!!!!!!!!!!!!!!!!! EVERYTHING FROM HERE TO INSERT IN GAME !!!!!!!!!!!!!!!!!!
;!!!!!!!!!!!!!!!!!!! EVERYTHING FROM HERE TO INSERT IN GAME !!!!!!!!!!!!!!!!!!
;!!!!!!!!!!!!!!!!!!! EVERYTHING FROM HERE TO INSERT IN GAME !!!!!!!!!!!!!!!!!!
;!!!!!!!!!!!!!!!!!!! EVERYTHING FROM HERE TO INSERT IN GAME !!!!!!!!!!!!!!!!!!
;*****************************************************************************
;*               AUDIO ROUTINES
;*****************************************************************************


;		JP	MAININIT

;		JP	AUDIOIN1
;		JP	AUDIOIN2
;		JP	AUDIOIN3
;		JP	AUDIOIN4

;		JP	AUDIOPL1
;		JP	AUDIOPL2
;		JP	AUDIOPL3
;		JP	AUDIOPL4

;*****************************************************************************
;*                                                                           *
;*       MAIN INITIALISATION OF AUDIO-DRIVER                                 *
;*                                                                           *
;*****************************************************************************

MAININIT	
		xor	a			; CHANNEL 1 TO 4 DISABLED
                OR      $80                     ; MASTER SOUND ENABLED
                LD      [NR52],A                ; TRANSFER TO SOUNDCONTROL 52

                LD      A,%11111111             ; CH 4&3 TO SO2,CH 2&1 TO SO1
                LD      [NR51],A                ; TRANSFER TO SOUNDCONTROL 51

                LD      A,$07                   ; SO1 OUTPUT LEVEL
                OR      $70                     ; SO2 OUTPUT LEVEL
                OR      $08                     ; SOUND OUTPUT 1 ON
                OR      $80                     ; SOUND OUTPUT 2 ON
                LD      [NR50],A                ; TRANSFER TO SOUNDCONTROL 50

		xor	a
                LD      [NR30],A

		LD	HL,DIGIWAVE
		LD	BC,WAVERAM
                LD      E,$10
_COPYWAVE       LD      A,[HLI]
                LD      [BC],A
		INC	BC
		DEC	E
                JP      NZ,_COPYWAVE
		RET

;*****************************************************************************
;*                                                                           *
;*       INITIALISATION OF INDIVIDUAL AUDIO-CHANNELS                         *
;*                                                                           *
;*****************************************************************************

		; ENTRY : A = SEQUENCE NO.



AUDIOIN1	add	A,a			;CHANNEL INIT 1
                LD      [AUDIONUM1],A
		LD	C,A
                LD      B,$00
		LD	HL,AUDIOTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [SEQINDLO1],A
                LD      A,[HL]
                LD      [SEQINDHI1],A

		LD	HL,SEX
		LD	A,L
                LD      [STPINDLO1],A
		LD	A,H
                LD      [STPINDHI1],A

		XOR	A
                LD      [SFXTRANS1],A
                LD      [SPDCHECK1],A
                LD      [NOTEINIT1],A
                LD      [TRANBYTE1],A
                LD      [STEPNUMB1],A
                LD      [AMPINDEX1],A
                LD      [AMPLITUD1],A
                LD      A,$01
                LD      [SPDCOUNT1],A
                LD      [VOICTEST1],A
                LD      [LENGCOPY1],A
                LD      A,$FF
                LD      [AMPLSAME1],A

                LD      a,[NR52]
                or      $01
                ld      [nr52],a
		RET

AUDIOIN2  	add	A,a			;CHANNEL INIT 2
                LD      [AUDIONUM2],A
		LD	C,A
                LD      B,$00
		LD	HL,AUDIOTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [SEQINDLO2],A
                LD      A,[HL]
                LD      [SEQINDHI2],A
		
		LD	HL,SEX
		LD	A,L
                LD      [STPINDLO2],A
		LD	A,H
                LD      [STPINDHI2],A

		XOR	A
                LD      [SFXTRANS2],A
                LD      [SPDCHECK2],A
                LD      [NOTEINIT2],A
                LD      [TRANBYTE2],A
                LD      [STEPNUMB2],A
                LD      [AMPINDEX2],A
                LD      [AMPLITUD2],A
                LD      A,$01
                LD      [SPDCOUNT2],A
                LD      [VOICTEST2],A
                LD      [LENGCOPY2],A
                LD      A,$FF
                LD      [AMPLSAME2],A

                LD      a,[NR52]
                or      $02
                ld      [nr52],a
		RET

AUDIOIN3  	add	A,a			;CHANNEL INIT 3
                LD      [AUDIONUM3],A
		LD	C,A
                LD      B,$00
		LD	HL,AUDIOTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [SEQINDLO3],A
                LD      A,[HL]
                LD      [SEQINDHI3],A

		LD	HL,SEX
		LD	A,L
                LD      [STPINDLO3],A
		LD	A,H
                LD      [STPINDHI3],A

		XOR	A
                LD      [SFXTRANS3],A
                LD      [SPDCHECK3],A
                LD      [NOTEINIT3],A
                LD      [TRANBYTE3],A
                LD      [STEPNUMB3],A
                LD      [AMPINDEX3],A
                LD      [AMPLITUD3],A
                LD      A,$01
                LD      [SPDCOUNT3],A
                LD      [VOICTEST3],A
                LD      [LENGCOPY3],A
                LD      A,$FF
                LD      [AMPLSAME3],A

                LD      a,[NR52]
                or      $04
                ld      [nr52],a
		RET

AUDIOIN4  	add	a,A			;CHANNEL INIT 4
                LD      [AUDIONUM4],A
		LD	C,A
                LD      B,$00
		LD	HL,AUDIOTAB
		ADD	HL,BC
		
                LD      A,[HLI]
                LD      [SEQINDLO4],A
                LD      A,[HL]
                LD      [SEQINDHI4],A

		LD	HL,SEX
		LD	A,L	 
                LD      [STPINDLO4],A
		LD	A,H
                LD      [STPINDHI4],A

		XOR	A
                LD      [SPDCHECK4],A
                LD      [NOTEINIT4],A
                LD      [STEPNUMB4],A
                LD      [AMPINDEX4],A
                LD      [AMPLITUD4],A
                LD      A,$01
                LD      [SPDCOUNT4],A
                LD      [VOICTEST4],A
                LD      [LENGCOPY4],A
                LD      A,$FF
                LD      [AMPLSAME4],A

                LD      a,[NR52]
                or      $08
                ld      [nr52],a

		RET

;*****************************************************************************
;*                                                                           *
;*       CHANNEL 01 AUDIO-PLAY                                               *
;*                                                                           *
;*****************************************************************************


AUDIOPL1        LD      A,[VOICTEST1]           ; CHECK IF CHANNEL IS ON
                CP      $01
                JP      Z,_PLAYON1
		RET

	;*********************************
	;*   SOUND-CHIP UPDATE SECTION	 *
	;*********************************


_PLAYON1 
                XOR     A                       ; SWEEP-DEPTH TO $00
                LD      [NR10],A                ;

                LD      A,[PULSVALU1]           ; PULSE-BITS <7-6> TO 25% 
                LD      [NR11],A                ; TRANSFER A TO NR11

                LD      A,[LOFRQWRD1]           ; READ LOW-FREQUENCY
                LD      [NR13],A                ; TRANSFER A TO NR13

                LD      A,[HIFRQWRD1]           ; READ HF
                LD      [NR14],A                ; TRANSFER A TO NR14


                LD      A,[AMPLSAME1]
		LD	E,A
                LD      A,[AMPLITUD1]           ; READ AMPLITUDE
		CP	E
                jp      Z,_NOINITSN1
                LD      [AMPLSAME1],A
                LD      [NR12],A

                LD      [AMPLITUD1],A
                LD      A,[HIFRQWRD1]
                OR      $80
                LD      [NR14],A
_NOINITSN1

	;*********************************
        ;*   SPEED-ROUTINE [TWO BYTES]   *
	;*********************************

                XOR     A                       ; SET REALPLAY TO $00
                LD      [REALPLAY1],A           ;

                LD      A,[SPDCOUNT1]           ; DECREASE SPEEDCOUNT
		DEC	A			;
                LD      [SPDCOUNT1],A           ;
                JP      NZ,_SPDHDX1             ; NOT 0, EXIT SPEED-HANDLE

                LD      A,[SPDCHECK1]           ; INVERT SPDCHECK
                XOR     255                     ;
                LD      [SPDCHECK1],A           ;
                JP      NZ,_SECONS1             ; IF SPDCHECK $FF, GOTO 2ND-SPD

                LD      A,[AUDIONUM1]           ; READ SPEED 01
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDA		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;
                JP      _SPDSET1                ; JUMP TO SPDSET

_SECONS1        LD      A,[AUDIONUM1]           ; READ SPEED 02
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDB		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;

_SPDSET1        LD      [SPDCOUNT1],A           ; SET A TO SPDCOUNT
                LD      A,$FF                   ; SET REALPLAY TO $FF
                LD      [REALPLAY1],A           ;

_SPDHDX1
                LD      A,[REALPLAY1]           ; LENGTH SUBTRACTION NECESSARY?
		OR	A			;
                JP      Z,_NOSTPH1              ; NO, GOTO... 

_AUDIPL1        LD      A,[LENGCOPY1]           ; DECREASE LENGTH
		DEC	A			;
                LD      [LENGCOPY1],A           ;
                JP      Z,_STPHDL1              ; IF 0, THEN GOTO STEPHANDLE

_NOSTPH1        LD      A,[REALNOTE1]           ; IF REALNOTE PAUSED, NO FX
                CP      $FF      
                CALL    NZ,_FXPLAY1      

_NOFXPL1        XOR     A                       ; CLEAR NOTEINIT
                LD      [NOTEINIT1],A           ;  
		RET				; 

	;*********************************
	;*   STEP-HANDLE		 *
	;*********************************


_STPHDL1
                XOR     A                       ; GLIDE-RESET [!]
                LD      [GLDSPEED1],A  

                LD      A,[STPINDLO1]           ; TRANSFER STEPINDEX TO HL
		LD	L,A
                LD      A,[STPINDHI1]
		LD	H,A

                LD      A,[HLI]

                CP      $FF                     ; STEP-END-CHECK 
                jp      Z,_SEQHDL1              ; YO, GOTO SEQUENCE-HANDLE

                JP      _STPHD21                ; NO, GOTO STEPHANDLE 02

	;*********************************
	;*   SEQUENCE-HANDLE		 *
	;*********************************

_SEQHDL1
                LD      A,[SEQINDLO1]           ; TAKE SEQUENCE-INDEX
		LD	L,A
                LD      A,[SEQINDHI1]
		LD	H,A		

                LD      A,[HLI]

                CP      $FF                     ; SEQ-END-REPEAT-CHECK
                jp      NZ,_SEQHD21

                LD      E,[HL]                  ; TAKE SEQ-REPEAT POINT
                LD      A,[AUDIONUM1]           ; RESET SEQINDEX WITH
		LD	C,A			; SEQREPEAT OFFSET
                LD      B,$00       
		LD	HL,AUDIOTAB 
		ADD	HL,BC	    

                LD      A,[HLI]                 ; READ 'RESTART' SEQINDEX
                LD      [SEQINDLO1],A
                LD      A,[HL]
                LD      [SEQINDHI1],A 

                LD      A,[SEQINDLO1]           ; TRANSFER SEQ-INDEX TO HL
		LD	L,A
                LD      A,[SEQINDHI1]
		LD	H,A

		LD	C,E	    
		ADD	HL,BC	    

                LD      A,[HLI]                 ; FIRST SEQUENCE TO REPEAT
                JP      _SEQHD51                ; GOTO NEXT SEQUENCE
		
_SEQHD21        CP      $FE                     ; SEQ-STOP-CHECK
                jp      NZ,_SEQHD31             ;
		xor	a			; YES, DISABLE VOICE
                LD      [VOICTEST1],A           ;

                LD      a,[NR52]
                and     $fe
                ld      [nr52],a

		RET

_SEQHD31       ;CP      $FC                     ; !!! DO THE FADE! GODDAMNED !!!
               ;jp      NZ,_SEQHD51             ; !!! STILL TO BE PROGRAMMED !!!

_SEQHD51        CP      $80                     ; NOTE TRANSPOSE CHECK
                jp      C,_SEQHD61
                AND     $7F
                LD      [TRANBYTE1],A
		
                LD      A,[HLI]
_SEQHD61
                CP      $70                     ; SFIX-TRANSPOSE CHECK
                jp      C,_SEQHD91
                AND     $0F
                LD      [SFXTRANS1],A
                LD      A,[HLI]

_SEQHD91 
		ADD	A,A
                LD      [STEPNUMB1],A           ; SET STEP & CLEAR STEPINDEX

		LD	A,L
                LD      [SEQINDLO1],A
		LD	A,H
                LD      [SEQINDHI1],A

                LD      A,[STEPNUMB1]           ; CALCULATE STEP-INDEX+POSIT
		LD	C,A
                LD      B,$00
		LD	HL,STEPTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [STPINDLO1],A
                LD      A,[HL]
                LD      [STPINDHI1],A 

                JP      _STPHDL1                ; BACK TO STEP-HANDLE

	;*********************************
	;*   STEP-HANDLE 2		 *
	;*********************************


_STPHD21        CP      $FD                     ; GLIDE CHECK IN STEP
                jp      NZ,_STPHD41
_STPHDG1        LD      A,[HLI]
                LD      [GLDSPEED1],A
                LD      A,[HLI]
		LD	E,A
                LD      A,[TRANBYTE1]
		ADD	A,E
                LD      [REALNOTE1],A
                LD      A,[HLI]
		LD	E,A
                LD      A,[TRANBYTE1]
		ADD	A,E
                LD      [DESTNOTE1],A
                JP      _NONEWN1

_STPHD41        CP      $E0                     ; PAUSE CHECK
                jp      C,_STPHD51
                AND     $1F
                LD      [REALLENG1],A
                LD      A,$FF
                LD      [REALNOTE1],A
	       	xor	a
                LD      [AMPLITUD1],A

		LD	A,L
                LD      [STPINDLO1],A
		LD	A,H
                LD      [STPINDHI1],A
                JP      _PAUSEX1

_STPHD51        CP      $C0                     ; SOUND CHECK
                jp      C,_STPHD61
                AND     $1F
		LD	E,A
                LD      A,[SFXTRANS1]
		ADD	A,E
		ADD	A,A
		ADD	A,A
                LD      [REALSOUN1],A
                LD      A,[HLI]
                CP      $FD
                jp      Z,_STPHDG1
                CP      $C0
                jp      C,_STPHD61
		DEC	HL
                jp      _NONEWN1
	
_STPHD61        CP      $80                     ; LENGTH CHECK
                jp      C,_STPHD71
                AND     $7F
                LD      [REALLENG1],A
                LD      A,[HLI]
                CP      $FD
                jp      Z,_STPHDG1
                CP      $80
                jp      C,_STPHD71
		DEC	HL
                jp      _NONEWN1

_STPHD71        CP      $60                     ; ARP CHECK
                jp      C,_STPHD81
                AND     $1F 
                LD      [ARPNUMBO1],A
                LD      A,[HLI]
                CP      $60
                jp      C,_STPHD81
		DEC	HL
                jp      _NONEWN1

_STPHD81 
		LD	E,A			;SET NOTE + NOTE TRANSPOSE
                LD      A,[TRANBYTE1]
		ADD	A,E		
                LD      [REALNOTE1],A

_NONEWN1
		LD	A,L
                LD      [STPINDLO1],A
		LD	A,H
                LD      [STPINDHI1],A

                LD      A,[NOTEINIT1]           ;FIRST INIT HAS BEEN DONE
		INC	A			;
                LD      [NOTEINIT1],A           ;

                ;CP     $02                     ; !!! NOT FOR CHAN 3&4 !!!
                ;JP     NC,_NONEWP1

                LD      A,[REALSOUN1]
		LD	C,A		
                LD      B,$00
		LD	HL,SOUNDFIX
		ADD	HL,BC
                LD      A,[HLI]
		LD	E,A
                AND     $08
                JP      NZ,_NONEWP1
		LD	A,E
                AND     $C0
                LD      [PULSVALU1],A
                XOR     A
                LD      [PULINDEX1],A    

_NONEWP1        LD      A,[HLI]
                LD      [FX01WORD1],A           ; SET EFFECTS [ARP, ETC]
                LD      A,[HLI]
                LD      [FX02WORD1],A           ; SET VIBRATO-DELAY + PULSTAB
                LD      A,[HL]
                LD      [FX03WORD1],A           ; AMPLITUDE-TABLE-NR INTO FX03 

;               CP      $03
;               JP      Z,_ITSFOR4

                LD      A,[REALNOTE1]           ; READ REALNOTE AS INDEX
	       	LD	C,A
                LD      B,$00
	       	LD	HL,FRQTABLE
	       	ADD	HL,BC
	       	ADD	HL,BC
                LD      A,[HLI]                 ; HIGH-FREQUENCY <BIT 7-0>
                LD      [LOFRQWRD1],A           ; HF SET
                LD      A,[HL]                  ; LOW-FREQUENCY <BIT 2-0>
                LD      [HIFRQWRD1],A           ; LF SET
                JP      _PAUSEX1

;_ITSFOR4       LD      A,[REALNOTE1]
;               LD      [LOFRQWRD1],A

_PAUSEX1        LD      A,[REALLENG1]
                LD      [LENGCOPY1],A
		RET

	;*********************************
	;*   EFFECT-INIT TAKE 2		 *
	;*********************************


_FXPLAY1        LD      A,[NOTEINIT1]
		OR	A
                JP      Z,_PLYFXR1

_INTPLA1        LD      A,[GLDSPEED1]
		OR	A
                jp      Z,_FXPLA21
		LD	C,A
		SWAP	A
                AND     $0F
                LD      [GLDDELAY1],A
		LD	A,C
                AND     $0F
                LD      [GLDSPEED1],A

                LD      A,[GLDDELAY1]
		LD	E,A
                LD      A,[REALLENG1]
		SUB	E
                LD      [GLDDELAY1],A
                LD      A,[DESTNOTE1]
		LD	E,A
                LD      A,[REALNOTE1]
		SUB	E
                LD      [GLDDIREC1],A

_FXPLA21 
		XOR	A
                LD      [AMPINDEX1],A
                LD      [VIBINDEX1],A
                LD      [ARPINDEX1],A
                LD      A,[FX02WORD1]
		SWAP	A
                AND     $0F
                LD      [VIBDELAY1],A
                LD      A,[VIBDELAY1]
		LD	E,A
                LD      A,[REALLENG1]
		SUB	E
                jp      NC,_REFIX01
                LD      A,[FX01WORD1]
                AND     $F0
                LD      [FX01WORD1],A
                LD      A,[REALLENG1] 
_REFIX01        LD      [VIBDELAY1],A
_EXITIN1        JP      _NOVIB01 


_PLYFXR1

	;*********************************
	;*   PULSE-WIDTH-ROUTINE	 *
	;*********************************

	
                LD      A,[FX02WORD1] 
                AND     $0F
                JP      Z,_NOPULS1
	       	LD	C,A
                LD      B,$00
		LD	HL,PULTAB
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[PULINDEX1]
		LD	C,A		
		ADD	HL,BC
                LD      A,[HLI]
                CP      $FE                     ; PULS-TABLE END?
                jp      Z,_NOPULS1
                CP      $FF                     ; PULS-TABLE REPEAT?
                jp      NZ,_PULSER1

                LD      A,[HL]                  ; SET PULSE-REPEAT-POINT
		LD	E,A
                LD      A,[FX02WORD1]
                AND     $0F
		LD	C,A
		LD	HL,PULTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

		LD	C,E
		ADD	HL,BC
                LD      A,[HL]
_PULSER1
                LD      [PULSVALU1],A

		INC	C
		LD	A,C
                LD      [PULINDEX1],A
_NOPULS1 

                LD      A,[PULSVALU1]


	;*********************************
	;*   GLIDE-ROUTINE		 *
	;*********************************

_GLIDER1        LD      A,[GLDSPEED1]           ;GLIDE ROUTINE
		OR	A
                JP      Z,_NOGLD21

                LD      A,[GLDDELAY1]
		LD	E,A
                LD      A,[LENGCOPY1]
		CP	E
                JP      NC,_NOGLD21

                LD      A,[GLDDIREC1]
                CP      $80
                JP      C,_DOWNGL1

                LD      A,[LOFRQWRD1]
		LD	E,A
                LD      A,[GLDSPEED1]
		ADD	A,E
                LD      [LOFRQWRD1],A
                jp      NC,_CHECV11
                LD      A,[HIFRQWRD1]
		INC	A
                LD      [HIFRQWRD1],A

_CHECV11
                LD      A,[LOFRQWRD1]
		LD	E,A
                LD      A,[HIFRQWRD1]
		LD	D,A

                LD      A,[DESTNOTE1]
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		SUB	E
                LD      A,[HL]
		SBC	A,D
                jp      C,_FROTER1
                jp      _NOGLD01

_DOWNGL1 
                LD      A,[GLDSPEED1]
		LD	E,A
                LD      A,[LOFRQWRD1]
		SUB	E
                LD      [LOFRQWRD1],A
                jp      NC,_CHECV21
                LD      A,[HIFRQWRD1]
		DEC	A
                LD      [HIFRQWRD1],A

_CHECV21  
                LD      A,[DESTNOTE1]
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	E,A
                LD      A,[HL]
		LD	D,A

                LD      A,[LOFRQWRD1]
		SUB	E
                LD      A,[HIFRQWRD1]
		SBC	A,D

                jp      C,_FROTER1 
                jp      _NOGLD01

_FROTER1        LD      A,C                     ; DESTINATION NOTE BECOMES
                LD      [REALNOTE1],A           ; REAL NOTE
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]                 ; READ NEW FREQUENCY
                LD      [LOFRQWRD1],A
                LD      A,[HL]   
                LD      [HIFRQWRD1],A

		XOR	A
                LD      [GLDSPEED1],A
_NOGLD01        JP      _NOVIB01
_NOGLD21

		
	;*********************************
	;*   VIBRATO-ROUTINE		 *
	;*********************************

_VIBRA01        LD      A,[FX01WORD1]             ;VIBRATO ROUTINE
                AND     $0F
                jp      Z,_NOVIB01
                LD      A,[LENGCOPY1]
		LD	E,A
                LD      A,[VIBDELAY1]
		CP	E
                jp      C,_NOVIB01

                LD      A,[FX01WORD1]
                AND     $0F
		LD	C,A
                LD      B,$00
		LD	HL,VIBTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[VIBINDEX1]
		LD	C,A
                LD      B,$00
		ADD	HL,BC
                LD      A,[HL]
                CP      $80
                jp      NZ,_VIBER01

                LD      A,[FX01WORD1]
                AND     $0F
		LD	C,A
                LD      B,$00
		LD	HL,VIBTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      C,$00

_VIBER01        LD      A,[HL]
                CP      $80
                JP      C,_UPVIBO1
                XOR     $FF
                ADD     A,$01
		LD	E,A

                LD      A,[LOFRQWRD1]
		SUB	E
                LD      [LOFRQWRD1],A
                jp      NC,_NOHIG11
                LD      A,[HIFRQWRD1]
		DEC	A
                LD      [HIFRQWRD1],A
_NOHIG11        JP      _VIBNO01
       
_UPVIBO1        LD      E,A
                LD      A,[LOFRQWRD1]
		ADD	A,E
                LD      [LOFRQWRD1],A
                jp      NC,_NOHIG21
                LD      A,[HIFRQWRD1]
		INC	A
                LD      [HIFRQWRD1],A
_NOHIG21         
_VIBNO01        LD      A,C
		INC	A
                LD      [VIBINDEX1],A
_NOVIB01


	;*********************************
	;*   AMPLITUDE-ROUTINE		 *
	;*********************************

;               LD      A,[REALLENG1]           ;CHECK IF THE REAL LENGCOPYTH IS 1
;               CP      $1
;               JP      Z,_AMPLIT1                      ;IF SO, DO NOT CUT NOTE OFF AT END
;
;               LD      A,[LENGCOPY1]
;               CP      $01
;               JP      NZ,_AMPLIT1
;               LD      A,[SPDCOUNT1]           ;!
;               CP      $1                      ;!
;               JP      NC,_AMPLIT1             ;!
;
;               LD      A,[AMPLITUD1]           ;+ THIS FADE THE VOLUME  BY FORMULA X/2
;		SRL	A			;+
;               LD      [AMPLITUD1],A           ;+
;               JP      _NOAMPL1                ;+

;               LD      [AMPLITUD1],$00         ; THIS WOULD CUT VOLUME TO 00! 
;               JP      _NOAMPL1 


	
_AMPLIT1        LD      A,[FX03WORD1]           ;AMPLITUDE ROUTINE       
                AND     $7F
	       	LD	C,A
                LD      B,$00
		LD	HL,AMPTAB
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[AMPINDEX1]
		LD	C,A		
		ADD	HL,BC
                LD      A,[HL]
                CP      $FE
                jp      Z,_NOAMPL1
		SWAP	A
                LD      [AMPLITUD1],A

                LD      A,[AMPINDEX1]
		INC	A
                LD      [AMPINDEX1],A
_NOAMPL1 


	;*********************************
	;*   ARPEGGIO-ROUTINE		 *
	;*********************************

_ARPEG01        LD      A,[FX01WORD1]           ;ARPEGGIO ROUTINE
                AND     $40      
                JP      Z,_NOARP01

                LD      A,[FX01WORD1]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                JP      Z,_ARPBNK1              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO1]           ;
		set	5,a			;
                JP      _ARPSET1

_ARPBNK1        LD      A,[ARPNUMBO1]
_ARPSET1        LD      C,A
                LD      B,$00
		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[ARPINDEX1]
		LD	C,A
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]
                CP      $FF                     ; REPEAT ARPEGGIO?
                jp      NZ,_ARPER01

                LD      A,[HL]
		LD	E,A

                LD      A,[FX01WORD1]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                jp      Z,_ARPBN21              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO1]           ;
		set	5,a			;
                JP      _ARPSE21                ;
_ARPBN21        LD      A,[ARPNUMBO1]           ;
_ARPSE21        LD      C,A
		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

		LD	C,E
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]

_ARPER01        CP      $FE
                jp      Z,_NOARP01
                CP      $80
                JP      NC,_NORMA01
		LD	E,A
                LD      A,[REALNOTE1]
		ADD	A,E

_NORMA01        AND     $7F
                LD      [ARPONOTO1],A
		LD	A,C
		INC	A
                LD      [ARPINDEX1],A
_ARPNO01 
		
;               CP      $03
;               JP      Z,_FOR4TOO

                LD      A,[ARPONOTO1]

                JP      _SETAN01 
;_FOR4TOO
;               LD      A,[ARPONOTO1]
;               LD      [LOFRQWRD1],A
;		RET

_SETAN01        LD      C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
                LD      [LOFRQWRD1],A
                LD      A,[HL]
                LD      [HIFRQWRD1],A
_NOARP01
		RET







;*****************************************************************************
;*                                                                           *
;*       CHANNEL 02 AUDIO-PLAY                                               *
;*                                                                           *
;*****************************************************************************


AUDIOPL2        LD      A,[VOICTEST2]           ; CHECK IF CHANNEL IS ON
                CP      $01
                JP      Z,_PLAYON2
		RET

	;*********************************
	;*   SOUND-CHIP UPDATE SECTION	 *
	;*********************************


_PLAYON2 
                LD      A,[PULSVALU2]           ; PULSE-BITS <7-6> TO 25% 
                LD      [NR21],A                ; TRANSFER A TO NR21

                LD      A,[LOFRQWRD2]           ; READ LOW-FREQUENCY
                LD      [NR23],A                ; TRANSFER A TO NR23

                LD      A,[HIFRQWRD2]           ; READ HF
                LD      [NR24],A                ; TRANSFER A TO NR24


                LD      A,[AMPLSAME2]
		LD	E,A
                LD      A,[AMPLITUD2]           ; READ AMPLITUDE
		CP	E
                jp      Z,_NOINITSN2
                LD      [AMPLSAME2],A
                LD      [NR22],A

                LD      [AMPLITUD2],A
                LD      A,[HIFRQWRD2]
                OR      $80
                LD      [NR24],A
_NOINITSN2

	;*********************************
        ;*   SPEED-ROUTINE [TWO BYTES]   *
	;*********************************

                XOR     A                       ; SET REALPLAY TO $00
                LD      [REALPLAY2],A           ;

                LD      A,[SPDCOUNT2]           ; DECREASE SPEEDCOUNT
		DEC	A			;
                LD      [SPDCOUNT2],A           ;
                JP      NZ,_SPDHDX2             ; NOT 0, EXIT SPEED-HANDLE

                LD      A,[SPDCHECK2]           ; INVERT SPDCHECK
                XOR     255                     ;
                LD      [SPDCHECK2],A           ;
                JP      NZ,_SECONS2             ; IF SPDCHECK $FF, GOTO 2ND-SPD

                LD      A,[AUDIONUM2]           ; READ SPEED 01
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDA		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;
                JP      _SPDSET2                ; JUMP TO SPDSET

_SECONS2        LD      A,[AUDIONUM2]           ; READ SPEED 02
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDB		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;

_SPDSET2        LD      [SPDCOUNT2],A           ; SET A TO SPDCOUNT
                LD      A,$FF                   ; SET REALPLAY TO $FF
                LD      [REALPLAY2],A           ;

_SPDHDX2
                LD      A,[REALPLAY2]           ; LENGTH SUBTRACTION NECESSARY?
		OR	A			;
                JP      Z,_NOSTPH2              ; NO, GOTO... 

_AUDIPL2        LD      A,[LENGCOPY2]           ; DECREASE LENGTH
		DEC	A			;
                LD      [LENGCOPY2],A           ;
                JP      Z,_STPHDL2              ; IF 0, THEN GOTO STEPHANDLE

_NOSTPH2        LD      A,[REALNOTE2]           ; IF REALNOTE PAUSED, NO FX
                CP      $FF      
                CALL    NZ,_FXPLAY2      

_NOFXPL2        XOR     A                       ; CLEAR NOTEINIT
                LD      [NOTEINIT2],A           ;  
		RET				; 

	;*********************************
	;*   STEP-HANDLE		 *
	;*********************************


_STPHDL2
                XOR     A                       ; GLIDE-RESET [!]
                LD      [GLDSPEED2],A  

                LD      A,[STPINDLO2]           ; TRANSFER STEPINDEX TO HL
		LD	L,A
                LD      A,[STPINDHI2]
		LD	H,A

                LD      A,[HLI]

                CP      $FF                     ; STEP-END-CHECK 
                jp      Z,_SEQHDL2              ; YO, GOTO SEQUENCE-HANDLE

                JP      _STPHD22                ; NO, GOTO STEPHANDLE 02

	;*********************************
	;*   SEQUENCE-HANDLE		 *
	;*********************************

_SEQHDL2
                LD      A,[SEQINDLO2]           ; TAKE SEQUENCE-INDEX
		LD	L,A
                LD      A,[SEQINDHI2]
		LD	H,A		

                LD      A,[HLI]

                CP      $FF                     ; SEQ-END-REPEAT-CHECK
                jp      NZ,_SEQHD22

                LD      E,[HL]                  ; TAKE SEQ-REPEAT POINT
                LD      A,[AUDIONUM2]           ; RESET SEQINDEX WITH
		LD	C,A			; SEQREPEAT OFFSET
                LD      B,$00       
		LD	HL,AUDIOTAB 
		ADD	HL,BC	    

                LD      A,[HLI]                 ; READ 'RESTART' SEQINDEX
                LD      [SEQINDLO2],A
                LD      A,[HL]
                LD      [SEQINDHI2],A 

                LD      A,[SEQINDLO2]           ; TRANSFER SEQ-INDEX TO HL
		LD	L,A
                LD      A,[SEQINDHI2]
		LD	H,A

		LD	C,E	    
		ADD	HL,BC	    

                LD      A,[HLI]                 ; FIRST SEQUENCE TO REPEAT
                JP      _SEQHD52                ; GOTO NEXT SEQUENCE
		
_SEQHD22        CP      $FE                     ; SEQ-STOP-CHECK
                jp      NZ,_SEQHD32             ;
		xor	a			; YES, DISABLE VOICE
                LD      [VOICTEST2],A           ;

                LD      a,[NR52]
                and     $fd
                ld      [nr52],a

		RET

_SEQHD32       ;CP      $FC                     ; !!! DO THE FADE! GODDAMNED !!!
               ;jp      NZ,_SEQHD52             ; !!! STILL TO BE PROGRAMMED !!!

_SEQHD52        CP      $80                     ; NOTE TRANSPOSE CHECK
                jp      C,_SEQHD62
                AND     $7F
                LD      [TRANBYTE2],A
		
                LD      A,[HLI]
_SEQHD62
                CP      $70                     ; SFIX-TRANSPOSE CHECK
                jp      C,_SEQHD92
                AND     $0F
                LD      [SFXTRANS2],A
                LD      A,[HLI]

_SEQHD92 
		SLA	A
                LD      [STEPNUMB2],A           ; SET STEP & CLEAR STEPINDEX

		LD	A,L
                LD      [SEQINDLO2],A
		LD	A,H
                LD      [SEQINDHI2],A

                LD      A,[STEPNUMB2]           ; CALCULATE STEP-INDEX+POSIT
		LD	C,A
                LD      B,$00
		LD	HL,STEPTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [STPINDLO2],A
                LD      A,[HL]
                LD      [STPINDHI2],A 

                JP      _STPHDL2                ; BACK TO STEP-HANDLE

	;*********************************
	;*   STEP-HANDLE 2		 *
	;*********************************


_STPHD22        CP      $FD                     ; GLIDE CHECK IN STEP
                jp      NZ,_STPHD42
_STPHDG2        LD      A,[HLI]
                LD      [GLDSPEED2],A
                LD      A,[HLI]
		LD	E,A
                LD      A,[TRANBYTE2]
		ADD	A,E
                LD      [REALNOTE2],A
                LD      A,[HLI]
		LD	E,A
                LD      A,[TRANBYTE2]
		ADD	A,E
                LD      [DESTNOTE2],A
                JP      _NONEWN2

_STPHD42        CP      $E0                     ; PAUSE CHECK
                jp      C,_STPHD52
                AND     $1F
                LD      [REALLENG2],A
                LD      A,$FF
                LD      [REALNOTE2],A
	       	xor	a
                LD      [AMPLITUD2],A

		LD	A,L
                LD      [STPINDLO2],A
		LD	A,H
                LD      [STPINDHI2],A
                JP      _PAUSEX2

_STPHD52        CP      $C0                     ; SOUND CHECK
                jp      C,_STPHD62
                AND     $1F
		LD	E,A
                LD      A,[SFXTRANS2]
		ADD	A,E
		ADD	A,A
		ADD	A,A
                LD      [REALSOUN2],A
                LD      A,[HLI]
                CP      $FD
                jp      Z,_STPHDG2
                CP      $C0
                jp      C,_STPHD62
		DEC	HL
                jp      _NONEWN2
	
_STPHD62        CP      $80                     ; LENGTH CHECK
                jp      C,_STPHD72
                AND     $7F
                LD      [REALLENG2],A
                LD      A,[HLI]
                CP      $FD
                jp      Z,_STPHDG2
                CP      $80
                jp      C,_STPHD72
		DEC	HL
                jp      _NONEWN2

_STPHD72        CP      $60                     ; ARP CHECK
                jp      C,_STPHD82
                AND     $1F 
                LD      [ARPNUMBO2],A
                LD      A,[HLI]
                CP      $60
                jp      C,_STPHD82
		DEC	HL
                jp      _NONEWN2

_STPHD82 
		LD	E,A			;SET NOTE + NOTE TRANSPOSE
                LD      A,[TRANBYTE2]
		ADD	A,E		
                LD      [REALNOTE2],A

_NONEWN2
		LD	A,L
                LD      [STPINDLO2],A
		LD	A,H
                LD      [STPINDHI2],A

                LD      A,[NOTEINIT2]           ;FIRST INIT HAS BEEN DONE
		INC	A			;
                LD      [NOTEINIT2],A           ;

                ;CP     $02                     ; !!! NOT FOR CHAN 3&4 !!!
                ;JP     NC,_NONEWP2

                LD      A,[REALSOUN2]
		LD	C,A		
                LD      B,$00
		LD	HL,SOUNDFIX
		ADD	HL,BC
                LD      A,[HLI]
		LD	E,A
                AND     $08
                JP      NZ,_NONEWP2
		LD	A,E
                AND     $C0
                LD      [PULSVALU2],A
		XOR	A
                LD      [PULINDEX2],A    

_NONEWP2        LD      A,[HLI]
                LD      [FX01WORD2],A           ; SET EFFECTS [ARP, ETC]
                LD      A,[HLI]
                LD      [FX02WORD2],A           ; SET VIBRATO-DELAY + PULSTAB
                LD      A,[HL]
                LD      [FX03WORD2],A           ; AMPLITUDE-TABLE-NR INTO FX03 

;               CP      $03
;               JP      Z,_ITSFOR4

                LD      A,[REALNOTE2]           ; READ REALNOTE AS INDEX
	       	LD	C,A
                LD      B,$00
	       	LD	HL,FRQTABLE
	       	ADD	HL,BC
	       	ADD	HL,BC
                LD      A,[HLI]                 ; HIGH-FREQUENCY <BIT 7-0>
                LD      [LOFRQWRD2],A           ; HF SET
                LD      A,[HL]                  ; LOW-FREQUENCY <BIT 2-0>
                LD      [HIFRQWRD2],A           ; LF SET
                JP      _PAUSEX2

;_ITSFOR4       LD      A,[REALNOTE2]
;               LD      [LOFRQWRD2],A

_PAUSEX2        LD      A,[REALLENG2]
                LD      [LENGCOPY2],A
		RET

	;*********************************
	;*   EFFECT-INIT TAKE 2		 *
	;*********************************


_FXPLAY2        LD      A,[NOTEINIT2]
		OR	A
                JP      Z,_PLYFXR2

_INTPLA2        LD      A,[GLDSPEED2]
		OR	A
                jp      Z,_FXPLA22
		LD	C,A
		SWAP	A
                AND     $0F
                LD      [GLDDELAY2],A
		LD	A,C
                AND     $0F
                LD      [GLDSPEED2],A

                LD      A,[GLDDELAY2]
		LD	E,A
                LD      A,[REALLENG2]
		SUB	E
                LD      [GLDDELAY2],A
                LD      A,[DESTNOTE2]
		LD	E,A
                LD      A,[REALNOTE2]
		SUB	E
                LD      [GLDDIREC2],A

_FXPLA22 
		XOR	A
                LD      [AMPINDEX2],A
                LD      [VIBINDEX2],A
                LD      [ARPINDEX2],A

                LD      A,[FX02WORD2]
		SWAP	A
                AND     $0F
                LD      [VIBDELAY2],A
                LD      A,[VIBDELAY2]
		LD	E,A
                LD      A,[REALLENG2]
		SUB	E
                jp      NC,_REFIX02
                LD      A,[FX01WORD2]
                AND     $F0
                LD      [FX01WORD2],A
                LD      A,[REALLENG2] 
_REFIX02        LD      [VIBDELAY2],A
_EXITIN2        JP      _NOVIB02 


_PLYFXR2

	;*********************************
	;*   PULSE-WIDTH-ROUTINE	 *
	;*********************************

	
                LD      A,[FX02WORD2] 
                AND     $0F
                JP      Z,_NOPULS2
	       	LD	C,A
                LD      B,$00
		LD	HL,PULTAB
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[PULINDEX2]
		LD	C,A		
		ADD	HL,BC
                LD      A,[HLI]
                CP      $FE                     ; PULS-TABLE END?
                jp      Z,_NOPULS2
                CP      $FF                     ; PULS-TABLE REPEAT?
                jp      NZ,_PULSER2

                LD      A,[HL]                  ; SET PULSE-REPEAT-POINT
		LD	E,A
                LD      A,[FX02WORD2]
                AND     $0F
		LD	C,A
		LD	HL,PULTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

		LD	C,E
		ADD	HL,BC
                LD      A,[HL]
_PULSER2
                LD      [PULSVALU2],A

		INC	C
		LD	A,C
                LD      [PULINDEX2],A
_NOPULS2 

                LD      A,[PULSVALU2]


	;*********************************
	;*   GLIDE-ROUTINE		 *
	;*********************************

_GLIDER2        LD      A,[GLDSPEED2]           ;GLIDE ROUTINE
		OR	A
                JP      Z,_NOGLD22

                LD      A,[GLDDELAY2]
		LD	E,A
                LD      A,[LENGCOPY2]
		CP	E
                JP      NC,_NOGLD22

                LD      A,[GLDDIREC2]
                CP      $80
                JP      C,_DOWNGL2

                LD      A,[LOFRQWRD2]
		LD	E,A
                LD      A,[GLDSPEED2]
		ADD	A,E
                LD      [LOFRQWRD2],A
                jp      NC,_CHECV12
                LD      A,[HIFRQWRD2]
		INC	A
                LD      [HIFRQWRD2],A

_CHECV12
                LD      A,[LOFRQWRD2]
		LD	E,A
                LD      A,[HIFRQWRD2]
		LD	D,A

                LD      A,[DESTNOTE2]
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		SUB	E
                LD      A,[HL]
		SBC	A,D
                jp      C,_FROTER2
                jp      _NOGLD02

_DOWNGL2 
                LD      A,[GLDSPEED2]
		LD	E,A
                LD      A,[LOFRQWRD2]
		SUB	E
                LD      [LOFRQWRD2],A
                jp      NC,_CHECV22
                LD      A,[HIFRQWRD2]
		DEC	A
                LD      [HIFRQWRD2],A

_CHECV22  
                LD      A,[DESTNOTE2]
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	E,A
                LD      A,[HL]
		LD	D,A

                LD      A,[LOFRQWRD2]
		SUB	E
                LD      A,[HIFRQWRD2]
		SBC	A,D

                jp      C,_FROTER2 
                jp      _NOGLD02

_FROTER2        LD      A,C                     ; DESTINATION NOTE BECOMES
                LD      [REALNOTE2],A           ; REAL NOTE
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]                 ; READ NEW FREQUENCY
                LD      [LOFRQWRD2],A
                LD      A,[HL]   
                LD      [HIFRQWRD2],A

		XOR	A
                LD      [GLDSPEED2],A
_NOGLD02        JP      _NOVIB02
_NOGLD22

		
	;*********************************
	;*   VIBRATO-ROUTINE		 *
	;*********************************

_VIBRA02        LD      A,[FX01WORD2]             ;VIBRATO ROUTINE
                AND     $0F
                jp      Z,_NOVIB02
                LD      A,[LENGCOPY2]
		LD	E,A
                LD      A,[VIBDELAY2]
		CP	E
                jp      C,_NOVIB02

                LD      A,[FX01WORD2]
                AND     $0F
		LD	C,A
                LD      B,$00
		LD	HL,VIBTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[VIBINDEX2]
		LD	C,A
                LD      B,$00
		ADD	HL,BC
                LD      A,[HL]
                CP      $80
                jp      NZ,_VIBER02

                LD      A,[FX01WORD2]
                AND     $0F
		LD	C,A
                LD      B,$00
		LD	HL,VIBTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      C,$00

_VIBER02        LD      A,[HL]
                CP      $80
                JP      C,_UPVIBO2
                XOR     $FF
                ADD     A,$01
		LD	E,A

                LD      A,[LOFRQWRD2]
		SUB	E
                LD      [LOFRQWRD2],A
                jp      NC,_NOHIG12
                LD      A,[HIFRQWRD2]
		DEC	A
                LD      [HIFRQWRD2],A
_NOHIG12        JP      _VIBNO02
       
_UPVIBO2        LD      E,A
                LD      A,[LOFRQWRD2]
		ADD	A,E
                LD      [LOFRQWRD2],A
                jp      NC,_NOHIG22
                LD      A,[HIFRQWRD2]
		INC	A
                LD      [HIFRQWRD2],A
_NOHIG22         
_VIBNO02        LD      A,C
		INC	A
                LD      [VIBINDEX2],A
_NOVIB02


	;*********************************
	;*   AMPLITUDE-ROUTINE		 *
	;*********************************

;               LD      A,[REALLENG2]           ;CHECK IF THE REAL LENGCOPYTH IS 1
;               CP      $1
;               JP      Z,_AMPLIT2                      ;IF SO, DO NOT CUT NOTE OFF AT END
;
;               LD      A,[LENGCOPY2]
;               CP      $01
;               JP      NZ,_AMPLIT2
;               LD      A,[SPDCOUNT2]           ;!
;               CP      $1                      ;!
;               JP      NC,_AMPLIT2             ;!
;
;               LD      A,[AMPLITUD2]           ;+ THIS FADE THE VOLUME  BY FORMULA X/2
;		SRL	A			;+
;               LD      [AMPLITUD2],A           ;+
;               JP      _NOAMPL2                ;+

;               LD      [AMPLITUD2],$00         ; THIS WOULD CUT VOLUME TO 00! 
;               JP      _NOAMPL2 


	
_AMPLIT2        LD      A,[FX03WORD2]           ;AMPLITUDE ROUTINE       
                AND     $7F
	       	LD	C,A
                LD      B,$00
		LD	HL,AMPTAB
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[AMPINDEX2]
		LD	C,A		
		ADD	HL,BC
                LD      A,[HL]
                CP      $FE
                jp      Z,_NOAMPL2
		SWAP	A
                LD      [AMPLITUD2],A

                LD      A,[AMPINDEX2]
		INC	A
                LD      [AMPINDEX2],A
_NOAMPL2 


	;*********************************
	;*   ARPEGGIO-ROUTINE		 *
	;*********************************

_ARPEG02        LD      A,[FX01WORD2]           ;ARPEGGIO ROUTINE
                AND     $40      
                JP      Z,_NOARP02

                LD      A,[FX01WORD2]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                JP      Z,_ARPBNK2              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO2]           ;
		set	5,a			;
                JP      _ARPSET2
_ARPBNK2        LD      A,[ARPNUMBO2]
_ARPSET2        LD      C,A
		LD	HL,ARPTAB
                LD      B,$00
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[ARPINDEX2]
		LD	C,A
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]
                CP      $FF                     ; REPEAT ARPEGGIO?
                jp      NZ,_ARPER02

                LD      A,[HL]
		LD	E,A

                LD      A,[FX01WORD2]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                jp      Z,_ARPBN22              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO2]           ;
		set	5,a			;
                JP      _ARPSE22                ;
_ARPBN22        LD      A,[ARPNUMBO2]           ;
_ARPSE22        LD      C,A

		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

		LD	C,E
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]

_ARPER02        CP      $FE
                jp      Z,_NOARP02
                CP      $80
                JP      NC,_NORMA02
		LD	E,A
                LD      A,[REALNOTE2]
		ADD	A,E

_NORMA02        AND     $7F
                LD      [ARPONOTO2],A
		LD	A,C
		INC	A
                LD      [ARPINDEX2],A
_ARPNO02 
		
;               CP      $03
;               JP      Z,_FOR4TOO

                LD      A,[ARPONOTO2]

                JP      _SETAN02 
;_FOR4TOO
;               LD      A,[ARPONOTO2]
;               LD      [LOFRQWRD2],A
;		RET

_SETAN02        LD      C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
                LD      [LOFRQWRD2],A
                LD      A,[HL]
                LD      [HIFRQWRD2],A
_NOARP02
		RET




;*****************************************************************************
;*                                                                           *
;*       CHANNEL 03 AUDIO-PLAY                                               *
;*                                                                           *
;*****************************************************************************


AUDIOPL3        LD      A,[VOICTEST3]           ; CHECK IF CHANNEL IS ON
                CP      $01
                JP      Z,_PLAYON3
		RET

	;*********************************
	;*   SOUND-CHIP UPDATE SECTION	 *
	;*********************************


_PLAYON3 
                LD      A,$80                   ; SOUND ON BIT <7>
                LD      [NR30],A                ; TRANSFER A TO NR30

                xor     a                       ; HARDWARE-LENGTH 00
                LD      [NR31],A                ; TRANSFER A TO NR31

                LD      A,[LOFRQWRD3]           ; READ LOW-FREQUENCY
                LD      [NR33],A                ; TRANSFER A TO NR33

                LD      A,[AMPLSAME3]
		LD	E,A
                LD      A,[AMPLITUD3]           ; READ AMPLITUDE
		CP	E
                jp      Z,_NOINITSN3
                LD      [AMPLSAME3],A
                LD      [NR32],A

                LD      [AMPLITUD3],A           ;!!!!!!!!!!!!!19aug99 ;
                LD      A,[HIFRQWRD3]
                OR      $80
                JP      _SETNR34

_NOINITSN3      LD      A,[HIFRQWRD3]           ; READ HF
_SETNR34        LD      [NR34],A                ; TRANSFER A TO NR34


	;*********************************
        ;*   SPEED-ROUTINE [TWO BYTES]   *
	;*********************************

                XOR     A                       ; SET REALPLAY TO $00
                LD      [REALPLAY3],A           ;

                LD      A,[SPDCOUNT3]           ; DECREASE SPEEDCOUNT
		DEC	A			;
                LD      [SPDCOUNT3],A           ;
                JP      NZ,_SPDHDX3             ; NOT 0, EXIT SPEED-HANDLE

                LD      A,[SPDCHECK3]           ; INVERT SPDCHECK
                XOR     255                     ;
                LD      [SPDCHECK3],A           ;
                JP      NZ,_SECONS3             ; IF SPDCHECK $FF, GOTO 2ND-SPD

                LD      A,[AUDIONUM3]           ; READ SPEED 01
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDA		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;
                JP      _SPDSET3                ; JUMP TO SPDSET

_SECONS3        LD      A,[AUDIONUM3]           ; READ SPEED 02
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDB		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;

_SPDSET3        LD      [SPDCOUNT3],A           ; SET A TO SPDCOUNT
                LD      A,$FF                   ; SET REALPLAY TO $FF
                LD      [REALPLAY3],A           ;

_SPDHDX3
                LD      A,[REALPLAY3]           ; LENGTH SUBTRACTION NECESSARY?
		OR	A			;
                JP      Z,_NOSTPH3              ; NO, GOTO... 

_AUDIPL3        LD      A,[LENGCOPY3]           ; DECREASE LENGTH
		DEC	A			;
                LD      [LENGCOPY3],A           ;
                JP      Z,_STPHDL3              ; IF 0, THEN GOTO STEPHANDLE

_NOSTPH3        LD      A,[REALNOTE3]           ; IF REALNOTE PAUSED, NO FX
                CP      $FF      
                CALL    NZ,_FXPLAY3      

_NOFXPL3        XOR     A                       ; CLEAR NOTEINIT
                LD      [NOTEINIT3],A           ;  
		RET				; 

	;*********************************
	;*   STEP-HANDLE		 *
	;*********************************


_STPHDL3
                XOR     A                       ; GLIDE-RESET [!]
                LD      [GLDSPEED3],A  

                LD      A,[STPINDLO3]           ; TRANSFER STEPINDEX TO HL
		LD	L,A
                LD      A,[STPINDHI3]
		LD	H,A

                LD      A,[HLI]

                CP      $FF                     ; STEP-END-CHECK 
                jp      Z,_SEQHDL3              ; YO, GOTO SEQUENCE-HANDLE

                JP      _STPHD23                ; NO, GOTO STEPHANDLE 02

	;*********************************
	;*   SEQUENCE-HANDLE		 *
	;*********************************

_SEQHDL3
                LD      A,[SEQINDLO3]           ; TAKE SEQUENCE-INDEX
		LD	L,A
                LD      A,[SEQINDHI3]
		LD	H,A		

                LD      A,[HLI]

                CP      $FF                     ; SEQ-END-REPEAT-CHECK
                jp      NZ,_SEQHD23

                LD      E,[HL]                  ; TAKE SEQ-REPEAT POINT
                LD      A,[AUDIONUM3]           ; RESET SEQINDEX WITH
		LD	C,A			; SEQREPEAT OFFSET
                LD      B,$00       
		LD	HL,AUDIOTAB 
		ADD	HL,BC	    

                LD      A,[HLI]                 ; READ 'RESTART' SEQINDEX
                LD      [SEQINDLO3],A
                LD      A,[HL]
                LD      [SEQINDHI3],A 

                LD      A,[SEQINDLO3]           ; TRANSFER SEQ-INDEX TO HL
		LD	L,A
                LD      A,[SEQINDHI3]
		LD	H,A

		LD	C,E	    
		ADD	HL,BC	    

                LD      A,[HLI]                 ; FIRST SEQUENCE TO REPEAT
                JP      _SEQHD53                ; GOTO NEXT SEQUENCE
		
_SEQHD23        CP      $FE                     ; SEQ-STOP-CHECK
                jp      NZ,_SEQHD33             ;
		xor	a			; YES, DISABLE VOICE
                LD      [VOICTEST3],A           ;

                LD      a,[NR52]
                and     $fb
                ld      [nr52],a

		RET

_SEQHD33       ;CP      $FC                     ; !!! DO THE FADE! GODDAMNED !!!
               ;jp      NZ,_SEQHD53             ; !!! STILL TO BE PROGRAMMED !!!

_SEQHD53        CP      $80                     ; NOTE TRANSPOSE CHECK
                jp      C,_SEQHD63
                AND     $7F
                LD      [TRANBYTE3],A
		
                LD      A,[HLI]
_SEQHD63
                CP      $70                     ; SFIX-TRANSPOSE CHECK
                jp      C,_SEQHD93
                AND     $0F
                LD      [SFXTRANS3],A
                LD      A,[HLI]

_SEQHD93 
		ADD	A,A
                LD      [STEPNUMB3],A           ; SET STEP & CLEAR STEPINDEX

		LD	A,L
                LD      [SEQINDLO3],A
		LD	A,H
                LD      [SEQINDHI3],A

                LD      A,[STEPNUMB3]           ; CALCULATE STEP-INDEX+POSIT
		LD	C,A
                LD      B,$00
		LD	HL,STEPTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [STPINDLO3],A
                LD      A,[HL]
                LD      [STPINDHI3],A 

                JP      _STPHDL3                ; BACK TO STEP-HANDLE

	;*********************************
	;*   STEP-HANDLE 2		 *
	;*********************************


_STPHD23        CP      $FD                     ; GLIDE CHECK IN STEP
                jp      NZ,_STPHD43
_STPHDG3        LD      A,[HLI]
                LD      [GLDSPEED3],A
                LD      A,[HLI]
		LD	E,A
                LD      A,[TRANBYTE3]
		ADD	A,E
                LD      [REALNOTE3],A
                LD      A,[HLI]
		LD	E,A
                LD      A,[TRANBYTE3]
		ADD	A,E
                LD      [DESTNOTE3],A
                JP      _NONEWN3

_STPHD43        CP      $E0                     ; PAUSE CHECK
                jp      C,_STPHD53
                AND     $1F
                LD      [REALLENG3],A
                LD      A,$FF
                LD      [REALNOTE3],A
	       	xor	a
                LD      [AMPLITUD3],A

		LD	A,L
                LD      [STPINDLO3],A
		LD	A,H
                LD      [STPINDHI3],A
                JP      _PAUSEX3

_STPHD53        CP      $C0                     ; SOUND CHECK
                jp      C,_STPHD63
                AND     $1F                     ;was $0F ???????????????
		LD	E,A
                LD      A,[SFXTRANS3]
		ADD	A,E
		ADD	A,A
		ADD	A,A
                LD      [REALSOUN3],A
                LD      A,[HLI]
                CP      $FD
                jp      Z,_STPHDG3
                CP      $C0
                jp      C,_STPHD63
		DEC	HL
                jp      _NONEWN3
	
_STPHD63        CP      $80                     ; LENGTH CHECK
                jp      C,_STPHD73
                AND     $7F
                LD      [REALLENG3],A
                LD      A,[HLI]
                CP      $FD
                jp      Z,_STPHDG3
                CP      $80
                jp      C,_STPHD73
		DEC	HL
                jp      _NONEWN3

_STPHD73        CP      $60                     ; ARP CHECK
                jp      C,_STPHD83
                AND     $1F 
                LD      [ARPNUMBO3],A
                LD      A,[HLI]
                CP      $60
                jp      C,_STPHD83
		DEC	HL
                jp      _NONEWN3

_STPHD83 
		LD	E,A			;SET NOTE + NOTE TRANSPOSE
                LD      A,[TRANBYTE3]
		ADD	A,E		
                LD      [REALNOTE3],A

_NONEWN3
		LD	A,L
                LD      [STPINDLO3],A
		LD	A,H
                LD      [STPINDHI3],A

                LD      A,[NOTEINIT3]           ;FIRST INIT HAS BEEN DONE
		INC	A			;
                LD      [NOTEINIT3],A           ;

                LD      A,[REALSOUN3]           ;!!!!!!!!!!!BUG FOUND!!!AUG99
		LD	C,A		
                LD      B,$00
		LD	HL,SOUNDFIX
		ADD	HL,BC
		INC	HL 			; TO SKIP PULS-INIT-VALUE

                LD      A,[HLI]
                LD      [FX01WORD3],A           ; SET EFFECTS [ARP, ETC]
                LD      A,[HLI]
                LD      [FX02WORD3],A           ; SET VIBRATO-DELAY + PULSTAB
                LD      A,[HL]
                LD      [FX03WORD3],A           ; AMPLITUDE-TABLE-NR INTO FX03 

;               CP      $03
;               JP      Z,_ITSFOR4

                LD      A,[REALNOTE3]           ; READ REALNOTE AS INDEX
	       	LD	C,A
                LD      B,$00
	       	LD	HL,FRQTABLE
	       	ADD	HL,BC
	       	ADD	HL,BC
                LD      A,[HLI]                 ; HIGH-FREQUENCY <BIT 7-0>
                LD      [LOFRQWRD3],A           ; HF SET
                LD      A,[HL]                  ; LOW-FREQUENCY <BIT 2-0>
                LD      [HIFRQWRD3],A           ; LF SET
                JP      _PAUSEX3

;_ITSFOR4       LD      A,[REALNOTE3]
;               LD      [LOFRQWRD3],A

_PAUSEX3        LD      A,[REALLENG3]
                LD      [LENGCOPY3],A
		RET

	;*********************************
	;*   EFFECT-INIT TAKE 2		 *
	;*********************************


_FXPLAY3        LD      A,[NOTEINIT3]
		OR	A
                JP      Z,_PLYFXR3

_INTPLA3        LD      A,[GLDSPEED3]
		OR	A
                jp      Z,_FXPLA23
		LD	C,A
		SWAP	A
                AND     $0F
                LD      [GLDDELAY3],A
		LD	A,C
                AND     $0F
                LD      [GLDSPEED3],A

                LD      A,[GLDDELAY3]
		LD	E,A
                LD      A,[REALLENG3]
		SUB	E
                LD      [GLDDELAY3],A
                LD      A,[DESTNOTE3]
		LD	E,A
                LD      A,[REALNOTE3]
		SUB	E
                LD      [GLDDIREC3],A

_FXPLA23 
		XOR	A
                LD      [AMPINDEX3],A
                LD      [VIBINDEX3],A
                LD      [ARPINDEX3],A

                LD      A,[FX02WORD3]
		SWAP	A
                AND     $0F
                LD      [VIBDELAY3],A
                LD      A,[VIBDELAY3]
		LD	E,A
                LD      A,[REALLENG3]
		SUB	E
                jp      NC,_REFIX03
                LD      A,[FX01WORD3]
                AND     $F0
                LD      [FX01WORD3],A
                LD      A,[REALLENG3] 
_REFIX03        LD      [VIBDELAY3],A
_EXITIN3        JP      _NOVIB03 


_PLYFXR3

	;*********************************
	;*   GLIDE-ROUTINE		 *
	;*********************************

_GLIDER3        LD      A,[GLDSPEED3]           ;GLIDE ROUTINE
		OR	A
                JP      Z,_NOGLD23

                LD      A,[GLDDELAY3]
		LD	E,A
                LD      A,[LENGCOPY3]
		CP	E
                JP      NC,_NOGLD23

                LD      A,[GLDDIREC3]
                CP      $80
                JP      C,_DOWNGL3

                LD      A,[LOFRQWRD3]
		LD	E,A
                LD      A,[GLDSPEED3]
		ADD	A,E
                LD      [LOFRQWRD3],A
                jp      NC,_CHECV13
                LD      A,[HIFRQWRD3]
		INC	A
                LD      [HIFRQWRD3],A

_CHECV13
                LD      A,[LOFRQWRD3]
		LD	E,A
                LD      A,[HIFRQWRD3]
		LD	D,A

                LD      A,[DESTNOTE3]
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		SUB	E
                LD      A,[HL]
		SBC	A,D
                jp      C,_FROTER3
                jp      _NOGLD03

_DOWNGL3 
                LD      A,[GLDSPEED3]
		LD	E,A
                LD      A,[LOFRQWRD3]
		SUB	E
                LD      [LOFRQWRD3],A
                jp      NC,_CHECV23
                LD      A,[HIFRQWRD3]
		DEC	A
                LD      [HIFRQWRD3],A

_CHECV23  
                LD      A,[DESTNOTE3]
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	E,A
                LD      A,[HL]
		LD	D,A

                LD      A,[LOFRQWRD3]
		SUB	E
                LD      A,[HIFRQWRD3]
		SBC	A,D

                jp      C,_FROTER3 
                jp      _NOGLD03

_FROTER3        LD      A,C                     ; DESTINATION NOTE BECOMES
                LD      [REALNOTE3],A           ; REAL NOTE
		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]                 ; READ NEW FREQUENCY
                LD      [LOFRQWRD3],A
                LD      A,[HL]   
                LD      [HIFRQWRD3],A

		XOR	A
                LD      [GLDSPEED3],A
_NOGLD03        JP      _NOVIB03
_NOGLD23

		
	;*********************************
	;*   VIBRATO-ROUTINE		 *
	;*********************************

_VIBRA03        LD      A,[FX01WORD3]             ;VIBRATO ROUTINE
                AND     $0F
                jp      Z,_NOVIB03
                LD      A,[LENGCOPY3]
		LD	E,A
                LD      A,[VIBDELAY3]
		CP	E
                jp      C,_NOVIB03

                LD      A,[FX01WORD3]
                AND     $0F
		LD	C,A
                LD      B,$00
		LD	HL,VIBTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[VIBINDEX3]
		LD	C,A
                LD      B,$00
		ADD	HL,BC
                LD      A,[HL]
                CP      $80
                jp      NZ,_VIBER03

                LD      A,[FX01WORD3]
                AND     $0F
		LD	C,A
                LD      B,$00
		LD	HL,VIBTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      C,$00

_VIBER03        LD      A,[HL]
                CP      $80
                JP      C,_UPVIBO3
                XOR     $FF
                ADD     A,$01
		LD	E,A

                LD      A,[LOFRQWRD3]
		SUB	E
                LD      [LOFRQWRD3],A
                jp      NC,_NOHIG13
                LD      A,[HIFRQWRD3]
		DEC	A
                LD      [HIFRQWRD3],A
_NOHIG13        JP      _VIBNO03
       
_UPVIBO3        LD      E,A
                LD      A,[LOFRQWRD3]
		ADD	A,E
                LD      [LOFRQWRD3],A
                jp      NC,_NOHIG23
                LD      A,[HIFRQWRD3]
		INC	A
                LD      [HIFRQWRD3],A
_NOHIG23         
_VIBNO03        LD      A,C
		INC	A
                LD      [VIBINDEX3],A
_NOVIB03


	;*********************************
	;*   AMPLITUDE-ROUTINE		 *
	;*********************************

;               LD      A,[REALLENG3]           ;CHECK IF THE REAL LENGCOPYTH IS 1
;               CP      $1
;               JP      Z,_AMPLIT3                      ;IF SO, DO NOT CUT NOTE OFF AT END
;
;               LD      A,[LENGCOPY3]
;               CP      $01
;               JP      NZ,_AMPLIT3
;               LD      A,[SPDCOUNT3]           ;!
;               CP      $1                      ;!
;               JP      NC,_AMPLIT3             ;!
;
;               LD      A,[AMPLITUD3]           ;+ THIS FADE THE VOLUME  BY FORMULA X/2
;		SRL	A			;+
;               LD      [AMPLITUD3],A           ;+
;               JP      _NOAMPL3                ;+

;               LD      [AMPLITUD3],$00         ; THIS WOULD CUT VOLUME TO 00! 
;               JP      _NOAMPL3 


	
_AMPLIT3        LD      A,[FX03WORD3]           ;AMPLITUDE ROUTINE       
                AND     $7F
	       	LD	C,A
                LD      B,$00
		LD	HL,AMPTAB
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[AMPINDEX3]
		LD	C,A		
		ADD	HL,BC
                LD      A,[HL]
                CP      $FE
                jp      Z,_NOAMPL3

;               ld      a,$20                    ; !!!!!!!! GEWOON HARD MAN!
;               SWAP    A                       ; !!!!!!!!!!!!! WEGGEHAALD AUG99
;               SRA     A                       ; SHIFT AMPLITUDE TO BIT <6-3>
;               AND     $60                     ; KEEP BIT <6-5>
                LD      [AMPLITUD3],A

                LD      A,[AMPINDEX3]
		INC	A
                LD      [AMPINDEX3],A
_NOAMPL3 


	;*********************************
	;*   ARPEGGIO-ROUTINE		 *
	;*********************************

_ARPEG03        LD      A,[FX01WORD3]           ;ARPEGGIO ROUTINE
                AND     $40      
                JP      Z,_NOARP03

                LD      A,[FX01WORD3]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                JP      Z,_ARPBNK3              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO3]           ;
		set	5,a			;
                JP      _ARPSET3
_ARPBNK3        LD      A,[ARPNUMBO3]
_ARPSET3        LD      C,A
                LD      B,$00
		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[ARPINDEX3]
		LD	C,A
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]
                CP      $FF                     ; REPEAT ARPEGGIO?
                jp      NZ,_ARPER03

                LD      A,[HL]
		LD	E,A

                LD      A,[FX01WORD3]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                jp      Z,_ARPBN23              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO3]           ;
		set	5,a			;
                JP      _ARPSE23                ;
_ARPBN23        LD      A,[ARPNUMBO3]           ;
_ARPSE23        LD      C,A
		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

		LD	C,E
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]

_ARPER03        CP      $FE
                jp      Z,_NOARP03
                CP      $80
                JP      NC,_NORMA03
		LD	E,A
                LD      A,[REALNOTE3]
		ADD	A,E

_NORMA03        AND     $7F
                LD      [ARPONOTO3],A
		LD	A,C
		INC	A
                LD      [ARPINDEX3],A
_ARPNO03 
		
;               CP      $03
;               JP      Z,_FOR4TOO

                LD      A,[ARPONOTO3]

		LD	C,A
                LD      B,$00
		LD	HL,FRQTABLE
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
                LD      [LOFRQWRD3],A
                LD      A,[HL]
                LD      [HIFRQWRD3],A
_NOARP03
		RET

;*****************************************************************************
;*                                                                           *
;*       CHANNEL 04 AUDIO-PLAY                                               *
;*                                                                           *
;*****************************************************************************


AUDIOPL4        LD      A,[VOICTEST4]           ; CHECK IF CHANNEL IS ON
                CP      $01
                JP      Z,_PLAYON4
		RET

	;*********************************
	;*   SOUND-CHIP UPDATE SECTION	 *
	;*********************************


_PLAYON4 
		xor	a			; HARDWARE-LENGTH 00
                LD      [NR41],A                ; TRANSFER A TO NR41

                LD      A,[ARPONOTO4]           ; READ REALNOTE AS INDEX
;               LD      A,[REALNOTE4]
	       	LD	C,A
                LD      B,$00
                LD      HL,FRQNOISE
	       	ADD	HL,BC
                LD      A,[HLI]                 ; HIGH-FREQUENCY <BIT 7-0>
                LD      [NR43],A                ; TRANSFER A TO NR43

                LD      A,[AMPLSAME4]
		LD	E,A
                LD      A,[AMPLITUD4]           ; READ AMPLITUDE
		CP	E
                jp      Z,_NOINITSN4
                LD      [AMPLSAME4],A
                LD      [NR42],A

                LD      A,$80
                LD      [NR44],A
_NOINITSN4

	;*********************************
        ;*   SPEED-ROUTINE [TWO BYTES]   *
	;*********************************

                XOR     A                       ; SET REALPLAY TO $00
                LD      [REALPLAY4],A           ;

                LD      A,[SPDCOUNT4]           ; DECREASE SPEEDCOUNT
		DEC	A			;
                LD      [SPDCOUNT4],A           ;
                JP      NZ,_SPDHDX4             ; NOT 0, EXIT SPEED-HANDLE

                LD      A,[SPDCHECK4]           ; INVERT SPDCHECK
                XOR     255                     ;
                LD      [SPDCHECK4],A           ;
                JP      NZ,_SECONS4             ; IF SPDCHECK $FF, GOTO 2ND-SPD

                LD      A,[AUDIONUM4]           ; READ SPEED 01
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDA		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;
                JP      _SPDSET4                ; JUMP TO SPDSET

_SECONS4        LD      A,[AUDIONUM4]           ; READ SPEED 02
		LD	C,A
                LD      B,$00                   ;
		LD	HL,AUDIOSPDB		;
		ADD	HL,BC			;
                LD      A,[HL]                  ;

_SPDSET4        LD      [SPDCOUNT4],A           ; SET A TO SPDCOUNT
                LD      A,$FF                   ; SET REALPLAY TO $FF
                LD      [REALPLAY4],A           ;

_SPDHDX4
                LD      A,[REALPLAY4]           ; LENGTH SUBTRACTION NECESSARY?
		OR	A			;
                JP      Z,_NOSTPH4              ; NO, GOTO... 

_AUDIPL4        LD      A,[LENGCOPY4]           ; DECREASE LENGTH
		DEC	A			;
                LD      [LENGCOPY4],A           ;
                JP      Z,_STPHDL4              ; IF 0, THEN GOTO STEPHANDLE

_NOSTPH4        LD      A,[REALNOTE4]           ; IF REALNOTE PAUSED, NO FX
                CP      $FF
                CALL    NZ,_FXPLAY4

_NOFXPL4        XOR     A                       ; CLEAR NOTEINIT
                LD      [NOTEINIT4],A           ;  
		RET				; 

	;*********************************
	;*   STEP-HANDLE		 *
	;*********************************


_STPHDL4
                LD      A,[STPINDLO4]           ; TRANSFER STEPINDEX TO HL
		LD	L,A
                LD      A,[STPINDHI4]
		LD	H,A

                LD      A,[HLI]

                CP      $FF                     ; STEP-END-CHECK 
                jp      Z,_SEQHDL4              ; YO, GOTO SEQUENCE-HANDLE

                JP      _STPHD24                ; NO, GOTO STEPHANDLE 02

	;*********************************
	;*   SEQUENCE-HANDLE		 *
	;*********************************

_SEQHDL4
                LD      A,[SEQINDLO4]           ; TAKE SEQUENCE-INDEX
		LD	L,A
                LD      A,[SEQINDHI4]
		LD	H,A		

                LD      A,[HLI]

                CP      $FF                     ; SEQ-END-REPEAT-CHECK
                jp      NZ,_SEQHD24

                LD      E,[HL]                  ; TAKE SEQ-REPEAT POINT
                LD      A,[AUDIONUM4]           ; RESET SEQINDEX WITH
		LD	C,A			; SEQREPEAT OFFSET
                LD      B,$00       
		LD	HL,AUDIOTAB 
		ADD	HL,BC	    

                LD      A,[HLI]                 ; READ 'RESTART' SEQINDEX
                LD      [SEQINDLO4],A
                LD      A,[HL]
                LD      [SEQINDHI4],A 

                LD      A,[SEQINDLO4]           ; TRANSFER SEQ-INDEX TO HL
		LD	L,A
                LD      A,[SEQINDHI4]
		LD	H,A

		LD	C,E	    
		ADD	HL,BC	    

                LD      A,[HLI]                 ; FIRST SEQUENCE TO REPEAT
                JP      _SEQHD54                ; GOTO NEXT SEQUENCE
		
_SEQHD24        CP      $FE                     ; SEQ-STOP-CHECK
                jp      NZ,_SEQHD34             ;
		xor	a			; YES, DISABLE VOICE
                LD      [VOICTEST4],A           ;

                LD      a,[NR52]
                and     $f7
                ld      [nr52],a

		RET

_SEQHD34       ;CP      $FC                     ; !!! DO THE FADE! GODDAMNED !!!
               ;jp      NZ,_SEQHD54             ; !!! STILL TO BE PROGRAMMED !!!

_SEQHD54 
_SEQHD64
_SEQHD94 
		ADD	A,A
                LD      [STEPNUMB4],A           ; SET STEP & CLEAR STEPINDEX

		LD	A,L
                LD      [SEQINDLO4],A
		LD	A,H
                LD      [SEQINDHI4],A

                LD      A,[STEPNUMB4]           ; CALCULATE STEP-INDEX+POSIT
		LD	C,A
                LD      B,$00
		LD	HL,STEPTAB
		ADD	HL,BC

                LD      A,[HLI]
                LD      [STPINDLO4],A
                LD      A,[HL]
                LD      [STPINDHI4],A 

                JP      _STPHDL4                ; BACK TO STEP-HANDLE

	;*********************************
	;*   STEP-HANDLE 2		 *
	;*********************************


_STPHD24
_STPHD44        CP      $E0                     ; PAUSE CHECK
                jp      C,_STPHD54
                AND     $1F
                LD      [REALLENG4],A
                LD      A,$FF
                LD      [REALNOTE4],A
	       	xor	a
                LD      [AMPLITUD4],A

		LD	A,L
                LD      [STPINDLO4],A
		LD	A,H
                LD      [STPINDHI4],A
                JP      _PAUSEX4

_STPHD54        CP      $C0                     ; SOUND CHECK
                jp      C,_STPHD64
                AND     $1F
		ADD	A,A
		ADD	A,A
                LD      [REALSOUN4],A
                LD      A,[HLI]
                CP      $C0
                jp      C,_STPHD64
		DEC	HL
                jp      _NONEWN4
	
_STPHD64        CP      $80                     ; LENGTH CHECK
                jp      C,_STPHD74
                AND     $7F
                LD      [REALLENG4],A
                LD      A,[HLI]
                CP      $80
                jp      C,_STPHD74
		DEC	HL
                jp      _NONEWN4

_STPHD74
                CP      $60                     ; ARP CHECK
                jp      C,_STPHD84
                AND     $1F 
                LD      [ARPNUMBO4],A
                LD      A,[HLI]
                CP      $60
                jp      C,_STPHD84
                DEC     HL
                jp      _NONEWN4

_STPHD84
                LD      [REALNOTE4],A
                LD      [ARPONOTO4],A
_NONEWN4
		LD	A,L
                LD      [STPINDLO4],A
		LD	A,H
                LD      [STPINDHI4],A

                LD      A,[NOTEINIT4]           ;FIRST INIT HAS BEEN DONE
		INC	A			;
                LD      [NOTEINIT4],A           ;

		xor	a
                LD      [AMPINDEX4],A
                LD      [ARPINDEX4],A

                LD      A,[REALSOUN4]           ; FOUND BUG !!!! AUG99!!!!
		LD	C,A		
                LD      B,$00
		LD	HL,SOUNDFIX
		ADD	HL,BC
		INC	HL 			; TO SKIP PULS-INIT-VALUE

                LD      A,[HLI]
                LD      [FX01WORD4],A           ; SET EFFECTS [ARP, ETC]
                INC     HL                      ; TO SKIP VIBDEL&PULTABIDX
                LD      A,[HLI]
                LD      [FX03WORD4],A           ; AMPLITUDE-TABLE-NR INTO FX03 

_PAUSEX4        LD      A,[REALLENG4]
                LD      [LENGCOPY4],A
		RET

	;*********************************
	;*   EFFECT-INIT TAKE 2		 *
	;*********************************


_FXPLAY4  
_INTPLA4 
_FXPLA24 
_PLYFXR4


	;*********************************
	;*   AMPLITUDE-ROUTINE		 *
	;*********************************

;               LD      A,[REALLENG4]           ;CHECK IF THE REAL LENGCOPYTH IS 1
;               CP      $01
;               JP      Z,_AMPLIT4              ;IF SO, DO NOT CUT NOTE OFF AT END
;
;               LD      A,[LENGCOPY4]
;               CP      $01
;               JP      NZ,_AMPLIT4
;               LD      A,[SPDCOUNT4]           ;!
;               CP      $1                      ;!
;               JP      NC,_AMPLIT4             ;!
;
;               LD      A,[AMPLITUD4]           ;+ THIS FADE THE VOLUME  BY FORMULA X/2
;		SRL	A			;+
;               LD      [AMPLITUD4],A           ;+
;               JP      _NOAMPL4                ;+

;               LD      [AMPLITUD4],$00         ; THIS WOULD CUT VOLUME TO 00! 
;               JP      _NOAMPL4 


	
_AMPLIT4
                LD      A,[FX03WORD4]           ;AMPLITUDE ROUTINE
                AND     $7F
	       	LD	C,A
                LD      B,$00
		LD	HL,AMPTAB
		ADD	HL,BC
		ADD	HL,BC
                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[AMPINDEX4]
		LD	C,A		
		ADD	HL,BC
                LD      A,[HL]
                CP      $FE
                jp      Z,_NOAMPL4
                SWAP    A
                LD      [AMPLITUD4],A

                LD      A,[AMPINDEX4]
		INC	A
                LD      [AMPINDEX4],A
_NOAMPL4 

	;*********************************
	;*   ARPEGGIO-ROUTINE		 *
	;*********************************

_ARPEG04        LD      A,[FX01WORD4]           ;ARPEGGIO ROUTINE
                AND     $40      
                JP      Z,_NOARP04

                LD      A,[FX01WORD4]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                JP      Z,_ARPBNK4              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO4]           ;
		set	5,A			;
                JP      _ARPSET4
_ARPBNK4        LD      A,[ARPNUMBO4]
_ARPSET4        LD      C,A
                LD      B,$00
		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

                LD      A,[ARPINDEX4]
		LD	C,A
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]
                CP      $FF                     ; REPEAT ARPEGGIO?
                jp      NZ,_ARPER04

                LD      A,[HL]
		LD	E,A

                LD      A,[FX01WORD4]           ; ONLY USE WHEN $20+ ARPS
                AND     $80                     ; REQUIRED
                jp      Z,_ARPBN24              ; OTHERWISE REMOVE !!!
                LD      A,[ARPNUMBO4]           ;
		set	5,a			;
                JP      _ARPSE24                ;
_ARPBN24        LD      A,[ARPNUMBO4]           ;
_ARPSE24        LD      C,A
		LD	HL,ARPTAB
		ADD	HL,BC
		ADD	HL,BC

                LD      A,[HLI]
		LD	C,A
                LD      A,[HL]
		LD	H,A
		LD	L,C

		LD	C,E
                LD      B,$00
		ADD	HL,BC

                LD      A,[HLI]

_ARPER04        CP      $FE
                jp      Z,_NOARP04
                CP      $80
                JP      NC,_NORMA04

                LD      E,A
                LD      A,[REALNOTE4]
                ADD     A,E
_NORMA04
                AND     $7F

                LD      [ARPONOTO4],A
		LD	A,C
		INC	A
                LD      [ARPINDEX4],A
;_ARPNO04 
_NOARP04
		RET

;----------------------------------------------------------------------------------------------------------------------
FRQTABLE
        .DW      $0010,$0082,$00EE,$0153,$01B3,$020E,$0263,$02B4,$0300,$0348,$038C,$03CC ;1
        .DW      $0408,$0441,$0477,$04AA,$04DA,$0507,$0532,$055A,$0580,$05A4,$05C6,$05E6 ;2
        .DW      $0604,$0621,$063B,$0655,$066D,$0683,$0699,$06AD,$06C0,$06D2,$06E3,$06F3 ;3
        .DW      $0702,$0710,$071E,$072A,$0736,$0742,$074C,$0756,$0760,$0769,$0771,$0779 ;4
        .DW      $0781,$0788,$078F,$0795,$079B,$07A1,$07A6,$07AB,$07B0,$07B4,$07B9,$07BD ;5
        .DW      $07C1,$07C4,$07C7,$07CB,$07CE,$07D0,$07D3,$07D6,$07D8,$07DA,$07DC,$07DE ;6
        .DW      $07E0,$07E2,$07E4,$07E5,$07E7,$07E8,$07EA,$07EB,$07EC,$07ED,$07EE,$07EF ;7
        .DW      $07F0,$07F1,$07F2,$07F3,$07F4,$07F5,$07F6,$07F7,$07F8,$07F9,$07FA,$07FB ;+/-8
FRQNOISE
        .DB     $D7,$D6,$D5,$D4,$C7,$C6,$C5,$C4         ;50=$32 different
        .DB     $B7,$B6,$B5,$B4,$A7,$A6,$A5,$A4         ;HEIGHTS
        .DB     $97,$96,$95,$94,$87,$86,$85,$84
        .DB     $77,$76,$75,$74,$67,$66,$65,$64
        .DB     $57,$56,$55,$54,$47,$46,$45,$44
        .DB     $37,$36,$35,$34,$27,$26,$25,$24
        .DB     $17,$16

;----------------------------------------------------------------------------------------------------------------------
; Note range Channel 1,2,3   = $00-$5F
; Note range Channel 4 NOISE = $00-$31
; NO TRANSPOSE for channel 4 in the SEQUENCE HANDLING!
; CHANNEL 3 envelopes are $20=100%, $40=50%, $60=25% and $00=OFF
;
;----------------------------------------------------------------------------------------------------------------------




;****************************************
;*       MUSIC DATA
;****************************************

STEPTAB
                .DW      S00,S01,S02,S03,S04,S05,S06,S07,S08,S09,S0A,S0B,S0C,S0D,S0E,S0F
                .DW      S10,S11,S12,S13,S14,S15,S16,S17,S18,S19,S1A,S1B,S1C,S1D,S1E,S1F
                .DW      S20,S21,S22,S23,S24,S25,S26,S27,S28,S29,S2A,S2B,S2C,S2D,S2E,S2F
                .DW      S30,S31,S32,S33,S34,S35,S36,S37,S38,S39,S3A,S3B,S3C,S3D,S3E,S3F
                .DW      S40,S41,S42,S43,S44,S45,S46,S47,S48,S49,S4A,S4B,S4C,S4D,S4E,S4F
                .DW      S50,S51,S52,S53,S54,S55,S56,S57,S58,S59,S5A,S5B,S5C,S5D,S5E,S5F
;               .DW      S60,S61,S62,S63,S64,S65,S66,S67,S68,S69,S6A,S6B,S6C,S6D,S6E,S6F
;               .DW      S70,S71,S72,S73,S74,S75,S76,S77,S78,S79,S7A,S7B,S7C,S7D,S7E,S7F

AMPTAB
                .DW      AM00,AM01,AM02,AM03,AM04,AM05,AM06,AM07
                .DW      AM08,AM09,AM0A,AM0B,AM0C,AM0D,AM0E,AM0F
                .DW      AM10,AM11,AM12,AM13,AM14,AM15,AM16,AM17
                .DW      AM18,AM19
VIBTAB          .DW      AM1A
                .DW      V01,V02,V03

PULTAB          .DW      V04
                .DW      P01,P02,P03,P04,P05,P06,P07

ARPTAB          .DW      A00,A01,A02,A03,A04,A05,A06,A07
                .DW      A08,A09,A0A,A0B,A0C,A0D,A0E,A0F
                .DW      A10,A11,A12,A13,A14,A15,A16,A17
                .DW      A18,A19,A1A,A1B,A1C,A1D,A1E,A1F
                .DW      A20,A21,A22,A23,A24,A25,A26,A27
                .DW      A28,A29,A2A,A2B,A2C,A2D,A2E,A2F
                .DW      A30,A31,A32,A33,A34,A35,A36,A37
                .DW      A38,A39
;---------------------------------------------------------------------------

SFXTAB0         .DB      $01,$04,$07,$0a,$0d,$10,$13,$17
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00

SFXTAB1         .DB      $00,$00,$00,$00,$00,$00,$14,$18
                .DB      $1b,$1c,$1d,$1e,$1f,$20,$21,$22
                .DB      $23,$24,$25,$26,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00

SFXTAB2         .DB      $02,$05,$08,$0b,$0e,$11,$15,$19
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00

SFXTAB3         .DB      $03,$06,$09,$0c,$0f,$12,$16,$1a
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00
                .DB      $00,$00,$00,$00,$00,$00,$00,$00

                                         ; LD A
AUDIOTAB
                .DW      CLEARAUD        ; $00 $XX
                .DW      LEVEL1A         ; $01 $00
                .DW      LEVEL1B         ; $02 $02
                .DW      LEVEL1C         ; $03,$03
                .DW      WHACKY1A        ; $04 $00
                .DW      WHACKY1B        ; $05 $02
                .DW      WHACKY1C        ; $06 $03
                .DW      LEVEL2A         ; $07 $00
                .DW      LEVEL2B         ; $08 $02
                .DW      LEVEL2C         ; $09 $03
                .DW      LEVEL3A         ; $0a $00
                .DW      LEVEL3B         ; $0b $02
                .DW      LEVEL3C         ; $0c $03
                .DW      LEVEL4A         ; $0d $00
                .DW      LEVEL4B         ; $0e $02
                .DW      LEVEL4C         ; $0f $03
                .DW      LEVEL5A         ; $10 $00
                .DW      LEVEL5B         ; $11 $02
                .DW      LEVEL5C         ; $12 $03
                .DW      GAMEOVERA       ; $13 $00
                .DW      GAMEOVERB       ; $14 $01
                .DW      GAMEOVERC       ; $15 $02
                .DW      GAMEOVERD       ; $16 $03
                .DW      NEXTLEVELA      ; $17 $00
                .DW      NEXTLEVELB      ; $18 $01
                .DW      NEXTLEVELC      ; $19 $02
                .DW      NEXTLEVELD      ; $1A $03

                .DW      JUMP            ; $1B $01
                .DW      LAND            ; $1C $01
                .DW      LANDHARD        ; $1D $01
                .DW      SHOOT           ; $1E $01
                .DW      ENEMDIE1        ; $1F $01
                .DW      ENEMDIE2        ; $20 $01
                .DW      PICKUP1         ; $21 $01
                .DW      PICKUP2         ; $22 $01
                .DW      WAGGONWHEEL     ; $23 $01
                .DW      RHINODIE        ; $24 $01
                .DW      FOOTSTEP        ; $25 $01
                .DW      FOOTSTEPRUN     ; $26 $01

AUDIOSPDA       .DB      $01
AUDIOSPDB       .DB      $01             ; $00 $XX
                .DB      $03,$03         ; $01 $00
                .DB      $03,$03         ; $02 $02
                .DB      $03,$03         ; $03 $03
                .DB      $03,$03         ; $04 $00
                .DB      $03,$03         ; $05 $02
                .DB      $03,$03         ; $06 $03
                .DB      $03,$03         ; $07 $00
                .DB      $03,$03         ; $08 $02
                .DB      $03,$03         ; $09 $03
                .DB      $03,$03         ; $0a $00
                .DB      $03,$03         ; $0b $02
                .DB      $03,$03         ; $0c $03
                .DB      $03,$03         ; $0d $00
                .DB      $03,$03         ; $0e $02
                .DB      $03,$03         ; $0f $03
                .DB      $03,$03         ; $10 $00
                .DB      $03,$03         ; $11 $02
                .DB      $03,$03         ; $12 $03
                .DB      $03,$03         ; $13 $00
                .DB      $03,$03         ; $14 $01
                .DB      $03,$03         ; $15 $02
                .DB      $03,$03         ; $16 $03
                .DB      $04,$03         ; $17 $00
                .DB      $04,$03         ; $18 $01
                .DB      $04,$03         ; $19 $02
                .DB      $04,$03         ; $1A $03

                .DB      $03,$03         ; $1B $01
                .DB      $03,$03         ; $1C $01
                .DB      $03,$03         ; $1D $01
                .DB      $03,$03         ; $1E $01
                .DB      $03,$03         ; $1F $01
                .DB      $03,$03         ; $20 $01
                .DB      $03,$03         ; $21 $01
                .DB      $03,$03         ; $22 $01
                .DB      $01,$01         ; $23 $01
                .DB      $01,$01         ; $24 $01
                .DB      $03,$03         ; $25 $01
                .DB      $02,$02         ; $26 $01

;---------------------------------------------------------------------------
AM00	       	
        .DB     $20,$20,$20,$20,$20,$20,$40,$FE
AM01	
        .DB     $20,$20,$20,$20,$00,$FE
AM02
        .DB     $0e,$0d,$0c,$0b,$FE
AM03
        .DB     $0e,$08,$FE
AM04
        .db     9,8,7,6,6,6,5,5,5,4,5,4,4,4,4,3,4,3,4
        .db     3,3,3,3,2,3,2,3,2,2,2,2,1,2,1,2,1,1,1,1,0,1,0,1,0,$fe
AM05
        .db     8,6,3,1,0,$fe
AM06
        .db     10,7,6,5,5,4,4,3,3,2,2,1,1,0,$fe
AM07
        .db     4,2,1,0,$fe
AM08
        .db     8,7,6,5,$fe
AM09
        .db     14,13,12,11,11,10,10,10,9,9,9,9
        .db     8,8,8,8,7,7,7,7,6,6,6,6
        .db     5,5,5,5,5,5,4,4,4,4,4,4
        .db     4,4,4,3,3,3,3,3,3,3,3,3
        .db     3,3,3,2,2,2,2,2,2,2,2,2
        .db     2,2,2,1,1,1,1,1,1,1,1,1
        .db     1,1,1,1,1,1,1,1,1,1,1,1,0,$fe
AM0A
        .DB     $08,$04,$fe
AM0B
        .DB     $06,$03,$fe
AM0C
        .DB     $04,$02,$fe
AM0D
        .DB     $02,$01,$fe
AM0E
        .DB     11,11,11,10,10,10,9,9,9,8,$fe
AM0F
        .DB     12,11,10,9,8,7,7,7,6,7,6,6,6,5,6,5,5,5,4,5,4,4,4
        .db     3,4,3,3,3,2,3,2,2,2,1,2,1,2,1,1,1,0,1,0,1,0,$fe
AM10
        .db     10,10,9,9,8,8,7,7,7,7,7,7
        .db     6,6,6,6,6,6,5,6,5,6,5,6
        .db     5,5,5,5,5,5,4,5,4,5,4,5
        .db     4,4,4,4,4,4,3,4,3,4,3,4
        .db     3,3,3,3,3,3,4,3,4,3,4,3
        .db     4,4,4,4,4,4,5,4,5,4,5,4
        .db     5,5,5,5,5,5,6,5,6,5,6,5
        .db     6,6,6,6,6,6,7,6,7,6,7,6
        .db     8,8,8,8,8,8,7,7,7,7,7,7
        .db     6,6,6,6,6,6,5,6,5,6,5,6
        .db     5,5,5,5,5,5,4,5,4,5,4,5
        .db     4,4,4,4,4,4,3,4,3,4,3,4
        .db     3
        .db     $fe
AM11
        .db     7,$fe
AM12
        .DB     $40,$40,$40,$40,$00,$FE
AM13
        .db     6,5,4,3,3,2,2,1,0,$fe
AM14
        .db     15,14,13,9,8,$fe
AM15
        .db     $40,$60,$60,$fe
AM16
        .db     14,12,10,8,7,6
        .db     5,5,5,4,4,4
        .db     3,3,3,2,2,2
        .db     1,1,1,0,0,0
        .db     10,8,6,5,4,4
        .db     3,3,3,2,3,2
        .db     2,2,2,1,1,1
        .db     1,1,1,0,0,0
        .db     6,5,4,3,3,3
        .db     2,2,2,1,2,1
        .db     1,1,1,0,0,0
        .db     0,0,0,0,0,0
        .db     4,3,2,2,1,1
        .db     1,1,1,1,1,1
        .db     0,0,0,0,0,0
        .db     0,0,0,0,0,0
        .db     $fe
AM17
        .db     15,15,15,14,14,14,13,13
        .db     12,12,11,11,10,10,10,10
        .db     9,9,9,9,8,8,8,8
        .db     7,7,7,7,7,6,6,6
        .db     6,6,5,5,5,5,5,5
        .db     4,4,4,4,4,4,4,4
        .db     3,4,3,4,3,3,3,3
        .db     2,3,2,3,2,2,2,2
        .db     1,2,1,2,1,1,1,1
        .db     0,1,0,1,0,1,0
        .db     $fe
AM18    .db     15,14,13,12,11,10,9,8,7,6,5,4,3,3,3,2,2,1,0,$fe    
AM19    .db     15,11,7,3,7,11
        .db     13,13,12,12,11,11
        .db     9,7,5,4,3,2,1,0
        .db     $fe
AM1A
        .db     15,12,9,6,3,1,0,$fe
;-----------------------------------------------------------------------------
V01		
        .DB      $01,$01,$01,$FF,$FF,$FF
        .DB      $FF,$FF,$FF,$01,$01,$01
        .DB      $80
V02
        .DB      $0c,$0c,$0c,$f4,$f4,$f4
        .DB      $f4,$f4,$f4,$0c,$0c,$0c
        .DB      $80 
V03	     
        .DB      $01,$00,$00,$FF,$00,$00
        .DB      $FF,$00,$00,$01,$00,$00
        .DB      $80
V04
        .DB      $01,$01,$01,$01,$FE,$FF,$FF
        .DB      $FF,$FF,$FF,$FF,$02,$01,$01
        .DB      $80
V05	     
V06	     
V07	     
V08	     
;-----------------------------------------------------------------------------
P01     .DB     $00,$00,$00,$40,$40,$40,$80,$80,$80
        .DB     $fe
P02
        .DB     $40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40
        .DB     $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        .DB     $40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40,$40
        .DB     $80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        .DB     $FF,$00
P03
        .DB     $00,$00,$40,$40,$80,$80,$80,$80,$80,$80,$80,$80
        .DB     $40,$40,$40,$40,$40,$40,$00,$00,$00,$00,$00,$00
        .DB     $40,$40,$40,$40,$40,$40
        .DB     $FF,$06
P04
        .DB     $00,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
        .DB     $40,$40,$40,$40,$40,$40,$00,$00,$00,$00,$00,$00
        .DB     $40,$40,$40,$40,$40,$40
        .DB     $FF,$06
P05
        .DB     $80,$80,$80,$80,$80,$80,$40,$40,$40,$40,$40,$40
        .db     $00,$00,$00,$00,$00,$00,$40,$40,$40,$40,$40,$40
        .DB     $FF,$00
P06
        .DB     $80,$40,$00
        .db     $ff,$00
P07
        .DB     $80,$80,$80,$80,$00,$40,$40,$80,$fe
P08
;-----------------------------------------------------------------------------
A00     .DB     7,3,0,7,3,0,7,7,3,3,0,0,$FF,$06
A01     .DB     7,4,0,7,4,0,7,7,4,4,0,0,$FF,$06
A02     .DB     8,5,0,8,5,0,8,8,5,5,0,0,$FF,$06
A03     .DB     9,5,0,9,5,0,9,9,5,5,0,0,$FF,$06
A04     .DB     8,3,0,8,3,0,8,8,3,3,0,0,$FF,$06
A05     .DB     9,4,0,9,4,0,9,9,4,4,0,0,$FF,$06
A06     .DB     7,5,0,7,5,0,7,7,5,5,0,0,$FF,$06
A07     .DB     10,5,0,10,5,10,10,5,5,0,0,$FF,$06
A08     .DB     7,2,0,7,2,0,7,7,2,2,0,0,$FF,$06
A09     .DB     10,3,0,10,3,0,10,10,3,3,0,0,$FF,$06
A0A     .DB     9,3,0,9,3,0,9,9,3,3,0,0,$FF,$06
A0B     .DB     6,2,0,6,2,0,6,6,2,2,0,0,$FF,$06
A0C     .DB     5,4,3,2,$fe
A0D     .DB     11,4,0,11,4,0,11,11,4,4,0,0,$FF,$06
A0E     .DB     11,5,0,11,5,0,11,11,5,5,0,0,$FF,$06
A0F     .DB     6,3,0,6,3,0,6,6,3,3,0,0,$FF,$06
A10     .DB     $a0,$98,$90,$00,$fe
A11     .DB     $a8,$a4,$a1,$9e,$00,$fe
A12     .DB     $00,$fe
A13     .DB     $a0,$98,$92,$8c,$8a,$ff,$03
A14     .DB     $a8,$a4,$a1,$9e,$9c,$ff,$03
A15     .DB     2,2,0,0,$ff,$00
A16     .DB     4,4,2,2,0,0,$ff,$00
A17     .DB     7,7,4,4,2,2,0,0,$ff,$00
A18     .DB     12,12,12,7,7,7,4,4,2,2,0,0,$ff,$00
A19     .DB     12,12,12,9,9,9,5,5,5,0,0,0,$ff,$00
A1A     .DB     10,10,10,8,8,8,3,3,3,0,0,0,$ff,$00
A1B     .DB     11,11,11,9,9,9,4,4,4,0,0,0,$ff,$00
A1C     .DB     9,9,9,7,7,7,5,5,5,0,0,0,$ff,$00
A1D     .DB     9,9,9,6,6,6,4,4,4,0,0,0,$ff,$00
A1E     .DB     9,9,9,6,6,6,3,3,3,0,0,0,$ff,$00
A1F     .DB     9,9,9,5,5,5,2,2,2,0,0,0,$ff,$00
A20     .DB     2,2,2,0,0,0,$ff,$00
A21     .DB     4,4,4,0,0,0,$ff,$00
A22     .DB     7,7,7,0,0,0,$ff,$00
A23     .DB     12,12,0,$fe
A24     .DB     5,5,5,0,0,0,$ff,$00
A25     .DB     5,5,5,2,2,2,5,5,5,2,2,2,5,5,5,0,0,0
        .DB     5,5,5,2,2,2,5,5,5,2,2,2,5,5,5,3,3,3
        .DB     $ff,$0e
A26     .DB     3,3,3,0,0,0,$ff,$00
A27     .DB     8,8,8,0,0,0,$ff,$00
A28     .DB     9,9,9,0,0,0,$ff,$00
A29     .DB     4,4,4,0,0,0,$ff,$00
A2A     .DB     7,7,7,0,0,0,$ff,$00
A2B     .DB     7,7,7,4,4,4,7,7,7,4,4,4,7,7,7,2,2,2
        .DB     7,7,7,0,0,0,$ff,$12
A2C     .DB     12,5,0,12,5,0,12,12,5,5,0,0,$ff,$06
A2D     .DB     9,6,0,9,6,0,9,9,6,6,0,0,$ff,$06
A2E     .DB     24,12,0,24,12,0,24,24,12,12,0,0,$ff,$06
A2F     .DB     12,1,0,0,0,0,0,0,0,0,0,0,12,1,0,0,0,0,0,0,0,0,0,0,$ff,$00
A30     .DB     0,1,2,3,5,7,9,11,13,15,17,19,$fe
A31     .DB     13,9,11,7,9,5,7,3,5,1,4,0,$ff,$00
A32     .DB     21,16,19,14,17,12,15,10
        .DB     11,6,9,4,7,2,5,0
        .DB     $ff,$08
A33     .DB     24,20,22,18,20,16,18,14,16,12,14,10,12,8,10,6,8,4,6,2,$ff,$00
A34     .db     20,16,12,10,15,20
        .db     25,21,23,19,20,18
        .db     19,17,18,16,17,15
        .db     $fe
A35     .db     20,16,12,10,16,22
        .db     20,18,16,14,12,11
        .db     10,9,8,7,6,5,$fe
A36     .db     0,4,0,4,7,4,7,10,7,10,14,10,14,17,14,17,21,17,21,24,21,24,0,24,$ff,$00
A37     .db     0,0,4,0,4,4,7,4,7,7,11,7,11,11,7,11,7,7,4,7,4,4,0,4,$ff,$00
A38     .db     0,3,6,9,6,3,0,$ff,$00
A39     .db     20,16,12,8,4,0,$fe
;-----------------------------------------------------------------------------
SOUNDFIX


;GAMEBOY       PULSINIT/PULSRUN(8),ARP/VIBTAB,VIBDEL/PULTAB,AMPTAB


;LEADHARD-PULSERESTART
                .DB      $40,$01,$21,$02 ;C0
;WHACKYLEAD
                .DB      $00,$01,$24,$02 ;C1
;DRUM+BAS-CH3
                .DB      $00,$41,$40,$00 ;C2
;DRUMLOS-CH3
                .DB      $00,$40,$00,$01 ;C3
;BASLOS-CH3
                .DB      $00,$41,$40,$00 ;C4
;LEADHARD-ARPEGGIO
                .DB      $48,$41,$42,$02 ;C5
;FLUTE
                .DB      $80,$03,$20,$03 ;C6
;LEAD-VIBAFTER4
                .DB      $40,$01,$43,$02 ;C7
;LEAD-VIBAFTER4-1
                .DB      $40,$01,$43,$08 ;C8
;CRASHCHAN4
                .DB      $00,$00,$00,$04 ;C9
;HHCCHAN4
                .DB      $00,$00,$00,$05 ;CA
;SNARECHAN4
                .DB      $00,$40,$00,$06 ;CB
;HHCCHAN4-1
                .DB      $00,$00,$00,$07 ;CC
;LEADHARD-ARPEGGIO-1
                .DB      $48,$41,$42,$08 ;CD
;LEADHARD-ARPEGGIO-FADE
                .DB      $48,$41,$42,$09 ;CE
;FLUTE-1
                .DB      $80,$03,$20,$0a ;CF
;FLUTE-2
                .DB      $80,$03,$20,$0b ;D0
;FLUTE-3
                .DB      $80,$03,$20,$0c ;D1
;FLUTE-4
                .DB      $80,$03,$20,$0d ;D2
;LEADHARD-ARP-soft
                .DB      $48,$41,$42,$0e ;D3
;SPOOKARP+$20
                .DB      $48,$c1,$42,$10 ;D4
;DangerLevelNoise
                .DB      $00,$00,$00,$0f ;D5
;DRUM+BASVIB-CH3
                .DB      $00,$42,$40,$00 ;D6
;LEAD-8_steady
                .DB      $40,$c1,$45,$11 ;D7
;DRUMLOS-CH3-1
                .DB      $00,$40,$00,$12 ;D8
;SNARECHAN4-1
                .DB      $00,$40,$00,$13 ;D9
;LEADHARDARP+$20
                .DB      $48,$C0,$02,$14 ;DA
;LEADHARDARPNORMAL
                .DB      $48,$40,$02,$14 ;DB
;FLUTEDARP+$20
                .DB      $80,$C3,$40,$10 ;DC
;PLINGCHANNEL3
                .DB      $00,$C0,$00,$15 ;DD
;FluteyPling
                .DB      $80,$C0,$00,$16 ;DE
;LAND
                .DB      $80,$C0,$00,$17 ;DF
;HARDLAND
                .DB      $80,$C0,$06,$17 ;E0
;SHOOT
                .DB      $80,$C0,$00,$18 ;E1
;ENEMDIE
                .DB      $80,$C0,$07,$19 ;E2
;PICKUP
                .DB      $80,$C0,$05,$09 ;E3
;FOOTSTEP
                .DB      $80,$C0,$05,$1A ;E4

JUMP
        .db     $8c,$72,$55,$fe
S55
        .db     $df,$84,$70,$00,$e1
        .db     $ff
LAND
        .db     $8c,$72,$56,$fe
S56
        .db     $df,$84,$71,$00,$e1
        .db     $ff
LANDHARD
        .db     $80,$71,$57,$fe
S57
        .db     $df,$94,$72,$00,$e1
        .db     $ff
SHOOT
        .db     $8a,$72,$58,$fe
S58
        .db     $df,$86,$73,$00,$e1
        .db     $ff
ENEMDIE1
        .db     $91,$73,$59,$fe
S59
        .db     $df,$86,$74,$00,$e1
        .db     $ff
ENEMDIE2
        .db     $8f,$73,$5a,$fe
S5A
        .db     $df,$86,$75,$00,$e1
        .db     $ff
PICKUP1
        .db     $98,$74,$5b,$fe
S5B
        .db     $df,$9a,$76,$00,$e1
        .db     $ff
PICKUP2
        .db     $9f,$74,$5c,$fe
S5C
        .db     $df,$9a,$77,$00,$e1
        .db     $ff
WAGGONWHEEL
        .db     $b0,$5d,$fe
S5D
        .db     $d7,$84,$78,$00,$24,$1b,$e1
        .db     $ff
RHINODIE
        .db     $88,$5e,$fe
S5E
        .db     $dc,$83
        .db     $78,$00,$08,$10,$18,$20
        .db     $24,$18,$20,$14,$1e,$12,$1c,$10
        .db     $1a,$0f,$18,$0e,$16,$0d,$14,$0c
        .db     $13,$0b,$12,$0a,$11,$09,$10,$08,$07,$05,$03,$02,$01,$00,$e1
        .db     $ff
FOOTSTEP
        .db     $88,$75,$5f,$fe
FOOTSTEPRUN
        .db     $8c,$75,$5f,$82,$5f,$80,$5f
        .db     $ff,$00
S5F
        .db     $df,$82,$79,$00,$e1
        .db     $ff
NEXTLEVELA
        .db     $99,$50,$54,$54,$54,$54
        .db     $ff,$00
NEXTLEVELB
        .db     $8d,$51
        .db     $ff,$00
NEXTLEVELC
        .db     $8d,$52
        .db     $ff,$00
NEXTLEVELD
        .db     $53
        .db     $ff,$00
S54
        .db     $f0,$f0,$f0,$f0
        .db     $ff
S50
        .db     $de
        .db     $84,$6f,$0c
        .db     $84,$0e
        .db     $84,$10
        .db     $84,$13
        .db     $86,$11
        .db     $82,$10
        .db     $84,$0e
        .db     $84,$11
        .db     $86,$10
        .db     $82,$0e
        .db     $84,$0c
        .db     $84,$10
        .db     $86,$0e
        .db     $82,$07
        .db     $84,$09
        .db     $84,$07

        .db     $82,$0c
        .db     $82,$0c
        .db     $84,$0e
        .db     $84,$10
        .db     $84,$13
        .db     $86,$11
        .db     $82,$10
        .db     $84,$0e
        .db     $84,$11
        .db     $82,$10
        .db     $82,$10
        .db     $84,$07
        .db     $84,$0e
        .db     $84,$07
        .db     $84,$0c
        .db     $84,$18
        .db     $84,$18
        .db     $e4
        .db     $ff
S51
        .db     $ce
        .db     $90,$6b,$16
        .db     $90,$68,$16
        .db     $90,$6b,$16
        .db     $90,$63,$11
        .db     $90,$6b,$16
        .db     $90,$68,$16
        .db     $98,$61,$18
        .db     $84,$64,$1c,$e4
        .db     $ff
S52
        .db     $c2,$84,$70,$0c,$e4
        .db     $c4,$84,$72,$13
        .db     $c3,$84,$73,0
        .db     $c2,$84,$70,$0a,$e4
        .db     $c4,$84,$72,$05
        .db     $c3,$84,$73,0

        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$83,$72,$0c,$e1
        .db     $c4,$83,$72,$13,$e1
        .db     $c2,$83,$70,$13,$e1
        .db     $c2,$84,$70,$0a,$e4
        .db     $c4,$84,$72,$05
        .db     $c3,$84,$73,0

        .db     $c2,$84,$70,$0c,$e4
        .db     $c4,$84,$72,$13
        .db     $c3,$84,$73,0
        .db     $c2,$84,$70,$0a,$e4
        .db     $c4,$84,$72,$05
        .db     $c3,$84,$73,0

        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$83,$72,$0c,$e1
        .db     $c4,$83,$72,$13,$e1
        .db     $c2,$83,$70,$13,$e1
        .db     $c2,$88,$70,$0c
        .db     $c3,$88,$74,0
        .db     $ff
S53
        .db     $ca,$84,$31,$cc,$ca,$ca,$ca,$cc,$ca,$ca
        .db     $ca,$cc,$ca,$ca,$ca,$cc,$ca,$ca
        .db     $ca,$cc,$ca,$ca,$ca,$cc,$ca,$ca
        .db     $ca,$cc,$ca,$ca,$ca,$cc
        .db     $cb,$88,$6c,$2c
        .db     $ff

GAMEOVERA
        .db     $96,$4c
        .db     $fe     
GAMEOVERB
        .db     $96,$4d
        .db     $fe     
GAMEOVERC
        .db     $96,$4e
        .db     $fe     
GAMEOVERD
        .db     $4f
        .db     $fe     
S4C
        .db     $c6
        .db     $82,$0f,$10,$13,$84,$16,$82,$15,$13,$11
        .db     $0f,$10,$13,$84,$18,$e6
        .db     $84,$1a,$e4
        .db     $84,$1b,$e2
        .db     $84,$1c,$e6,$f0,$f0
        .db     $85,$18,$e1
        .db     $ff
S4D
        .db     $c6
        .db     $82,$0c,$0c,$10,$84,$13,$82,$11,$10,$0e
        .db     $0c,$0c,$10,$84,$13,$e6
        .db     $84,$16,$e4
        .db     $84,$17,$e2
        .db     $84,$18,$e6,$f0,$f0
        .db     $c5,$85,$64,$10,$e1
        .db     $ff
S4E
        .db     $c3,$84,$73,0
        .db     $c3,$84,$74,0
        .db     $c3,$84,$73,0
        .db     $c3,$84,$74,0
        .db     $c3,$84,$73,0
        .db     $c3,$82,$74,0,0
        .db     $c3,$84,$73,0
        .db     $c3,$84,$74,0
        .db     $c2,$84,$70,$0a
        .db     $c3,$84,$71,0
        .db     $c2,$84,$70,$0b
        .db     $c3,$82,$71,0
        .db     $c2,$84,$70,$0c,$e6

        .db     $c3,$84,$74,0
        .db     $c3,$81,0,0,0,0
        .db     $c3,$84,0,0
        .db     $c3,$82,0,0,0,$8a,0
        .db     $c2,$85,$70,$0c,$e1
        .db     $ff
S4F
        .DB     $ca,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $ca,$84,$31
        .DB     $cb,$84,$2c
        .DB     $ca,$84,$31
        .DB     $cb,$82,$2c,$2c
        .DB     $ca,$84,$31
        .DB     $cb,$84,$2c
        .DB     $ca,$84,$31
        .DB     $cb,$84,$2c
        .DB     $ca,$84,$31
        .DB     $cb,$82,$2c
        .DB     $ca,$8a,$31
        .DB     $cb,$84,$2c
        .db     $cb,$81,$2c,$2c,$2c,$2c
        .db     $cb,$84,$2c
        .db     $cb,$84,$2c
        .db     $cb,$82,$2c
        .db     $cb,$82,$2c
        .db     $cb,$82,$2c
        .db     $cb,$8a,$2c
        .db     $ca,$85,$31,$e1
        .db     $ff
LEVEL5A
        .db     $8a,$3e,$3e
        .db     $8a,$3e,$3e
        .db     $96,$43,$44,$43,$45
        .db     $96,$46
        .db     $88,$3e,$4b
        .db     $ff,$00
LEVEL5B
        .db     $8a,$3f,$3f
        .db     $8a,$41,$47,$41,$47
        .db     $8a,$41,$47,$41,$48
        .db     $8a,$49
        .db     $88,$41,$47,$41,$47
        .db     $ff,$00
LEVEL5C
        .db     $40,$40,$40,$40
        .db     $40,$40,$40,$40
        .db     $42,$42,$42,$42
        .db     $42,$42,$42,$42

        .db     $42,$42,$42,$42
        .db     $42,$42,$42,$42
        .db     $42,$42,$42,$42
        .db     $42,$42,$42,$4a

        .db     $42,$42,$42,$42
        .db     $42,$42,$42,$42
        .db     $ff,$00
S3E
        .db     $dc,$84,$63,$18
        .db     $dc,$88,$1f
        .db     $dc,$84,$18
        .db     $dc,$8c,$1f
        .db     $dc,$82,$1f
        .db     $dc,$82,$21
        .db     $dc,$84,$22
        .db     $dc,$84,$21
        .db     $dc,$84,$1f
        .db     $dc,$88,$1d
        .db     $dc,$84,$1c
        .db     $dc,$82,$1a
        .db     $dc,$81,$1c
        .db     $dc,$81,$1a
        .db     $dc,$84,$18
        .db     $dc,$84,$16
        .db     $dc,$88,$1d
        .db     $dc,$84,$16
        .db     $dc,$8c,$1d
        .db     $dc,$82,$18
        .db     $dc,$82,$16
        .db     $dc,$84,$15
        .db     $dc,$88,$1d
        .db     $dc,$84,$15
        .db     $dc,$90,$1d
        .db     $ff
S3F
        .db     $c3,$84,$73,$5f
        .db     $dd,$84,$6e,$13
        .db     $dd,$84,$18
        .db     $dd,$84,$1f
        .db     $dd,$88,$24
        .db     $dd,$84,$1f
        .db     $dd,$84,$18
        .db     $c3,$84,$73,$5f
        .db     $dd,$84,$6e,$11
        .db     $dd,$84,$18
        .db     $dd,$84,$1d
        .db     $dd,$88,$24
        .db     $dd,$84,$1d
        .db     $dd,$84,$18
        .db     $c3,$84,$73,$5f
        .db     $dd,$84,$6e,$11
        .db     $dd,$84,$16
        .db     $dd,$84,$1d
        .db     $dd,$88,$24
        .db     $dd,$84,$1d
        .db     $dd,$84,$16
        .db     $c3,$84,$73,$5f
        .db     $dd,$84,$6e,$11
        .db     $dd,$84,$15
        .db     $dd,$84,$1d
        .db     $dd,$88,$24
        .db     $dd,$84,$1d
        .db     $dd,$84,$15
        .db     $ff
S40
        .db     $cc,$84,$31,$31,$ca,$31
        .db     $cc,$31,$31,$31,$ca,$31
        .db     $cc,$31
        .db     $ff
S41
        .db     $c2,$88,$70,$0c,$e4
        .db     $c4,$82,$72,$13,$e2
        .db     $c2,$88,$71,$18
        .db     $c4,$84,$72,$10
        .db     $c4,$82,$72,$11
        .db     $c4,$82,$72,$13
        .db     $c2,$8a,$70,$11,$e2
        .db     $c4,$82,$72,$18,$e2
        .db     $c2,$84,$71,$1d
        .db     $c4,$82,$72,$11,$e2
        .db     $c4,$84,$72,$13
        .db     $c4,$82,$72,$15,$e2
        .db     $c2,$88,$70,$16
        .db     $c4,$86,$72,$0a,$e2
        .db     $c2,$88,$71,$11
        .db     $ff
S47
        .db     $c4,$86,$72,$16,$e2
        .db     $c2,$84,$70,$15
        .db     $c2,$84,$72,$11,$e8
        .db     $c2,$8a,$71,$05
        .db     $c4,$82,$72,$0c
        .db     $c4,$82,$72,$11
        .db     $c4,$82,$72,$18
        .db     $ff
S48
        .db     $c4,$84,$72,$0a
        .db     $c4,$82,$72,$0c
        .db     $c4,$82,$72,$0d
        .db     $c2,$8e,$70,$0e,$e2
        .db     $c2,$84,$71,$1a
        .db     $c4,$82,$72,$18,$15,$12,$0e,$0c,$09
        .db     $ff
S42
        .db     $cc,$84,$31,$31,$ca,$31
        .db     $cc,$31
        .db     $cb,$6c,$2c
        .db     $cc,$31,$ca,$31,$cc,$31
        .db     $ff
S43
        .db     $de,$82,$6f,$10
        .db     $82,$11
        .db     $82,$13
        .db     $82,$15
        .db     $82,$13
        .db     $82,$10
        .db     $84,$0c
        .db     $84,$18
        .db     $82,$1a
        .db     $84,$1c
        .db     $82,$1a
        .db     $84,$18
        .db     $88,$16
        .db     $84,$18
        .db     $88,$15
        .db     $84,$11
        .db     $82,$13
        .db     $82,$15
        .db     $82,$16
        .db     $82,$18
        .db     $84,$1a
        .db     $84,$16
        .db     $84,$11
        .db     $ff
s44
        .db     $de,$88,$6f,$1d
        .db     $86,$1a
        .db     $86,$16
        .db     $a0,$15
        .db     $ff
S45
        .db     $de,$84,$6f,$1d
        .db     $84,$1a
        .db     $8c,$16
        .db     $a0,$15
        .db     $ff
S46
        .db     $de,$82,$6f,$17
        .db     $82,$18
        .db     $82,$17
        .db     $82,$15
        .db     $82,$13
        .db     $82,$15
        .db     $82,$17
        .db     $82,$18
        .db     $88,$1a
        .db     $88,$1f
        .db     $84,$1d
        .db     $88,$1f
        .db     $84,$1c
        .db     $84,$1d
        .db     $84,$1c
        .db     $84,$1a
        .db     $84,$18

        .db     $84,$18
        .db     $86,$15
        .db     $86,$18
        .db     $84,$1d
        .db     $82,$1f
        .db     $82,$1d
        .db     $84,$1c
        .db     $82,$1d
        .db     $82,$1c
        .db     $84,$1a
        .db     $86,$22
        .db     $86,$24
        .db     $84,$22
        .db     $84,$21
        .db     $84,$1f
        .db     $84,$1d

        .db     $84,$1c
        .db     $88,$1a
        .db     $84,$19
        .db     $84,$1a
        .db     $84,$19
        .db     $84,$1a
        .db     $84,$1c

        .db     $84,$1d
        .db     $84,$20
        .db     $84,$1d
        .db     $88,$25
        .db     $84,$23
        .db     $84,$22
        .db     $84,$20

        .db     $84,$22
        .db     $84,$20
        .db     $84,$1e
        .db     $84,$1d
        .db     $84,$1e
        .db     $84,$19
        .db     $84,$1e
        .db     $84,$1d

        .db     $82,$1b
        .db     $82,$19
        .db     $88,$17
        .db     $84,$19
        .db     $8c,$1b

        .db     $dc,$82,$63,$08,$09
        .db     $ff
S49
        .db     $c2,$88,$70,$13,$e4
        .db     $c4,$82,$72,$0e,$e2
        .db     $c2,$88,$71,$07
        .db     $c4,$84,$72,$0b
        .db     $c4,$82,$72,$0c
        .db     $c4,$82,$72,$0e
        .db     $c2,$8a,$70,$0c,$e2
        .db     $c4,$82,$72,$13,$e2
        .db     $c2,$84,$71,$18
        .db     $c4,$82,$72,$17,$e2
        .db     $c4,$84,$72,$15
        .db     $c4,$82,$72,$13,$e2

        .db     $c2,$88,$70,$11
        .db     $c4,$86,$72,$05,$e2
        .db     $c2,$88,$71,$0c
        .db     $c4,$84,$72,$11
        .db     $c4,$82,$72,$14
        .db     $c4,$82,$72,$15

        .db     $c2,$8e,$70,$16,$e2
        .db     $c2,$8e,$71,$0a,$e2

        .db     $c2,$8c,$70,$09
        .db     $c4,$84,$72,$10
        .db     $c2,$88,$71,$15
        .db     $c4,$84,$72,$09
        .db     $c4,$82,$72,$0b
        .db     $c4,$82,$72,$0c
        .db     $c2,$8c,$70,$0d
        .db     $c4,$84,$72,$14
        .db     $c2,$84,$71,$19
        .db     $c4,$84,$72,$0d
        .db     $c4,$84,$72,$0f
        .db     $c4,$84,$72,$11

        .db     $c2,$88,$70,$12
        .db     $c4,$88,$72,$06
        .db     $c2,$88,$71,$16
        .db     $c4,$88,$72,$0a
        .db     $c4,$90,$72,$17
        .db     $c2,$84,$71,$0b
        .db     $d8,$84,$74,$5f
        .db     $d8,$84,$74,$5f
        .db     $d8,$84,$74,$5f
        .db     $ff
S4A
        .db     $ca,$82,$31,$cc,$31,$31,$31
        .db     $ca,$82,$31,$cc,$31,$31,$31
        .db     $cb,$84,$6c,$2c
        .db     $d9,$2c,$2c,$2c
        .db     $ff
S4B
        .db     $dc,$84,$63,$18
        .db     $dc,$88,$1f
        .db     $dc,$84,$18
        .db     $dc,$8c,$1f
        .db     $dc,$82,$1f
        .db     $dc,$82,$21
        .db     $dc,$84,$22
        .db     $dc,$84,$21
        .db     $dc,$84,$1f
        .db     $dc,$88,$1d
        .db     $dc,$84,$1c
        .db     $dc,$82,$1a
        .db     $dc,$81,$1c
        .db     $dc,$81,$1a
        .db     $dc,$84,$18
        .db     $dc,$84,$16
        .db     $dc,$88,$1d
        .db     $dc,$84,$16
        .db     $dc,$8c,$1d
        .db     $dc,$82,$18
        .db     $dc,$82,$16
        .db     $dc,$84,$15
        .db     $dc,$88,$1d
        .db     $dc,$84,$15
        .db     $dc,$84,$21
        .db     $dc,$82,$1f,$e2
        .db     $dc,$84,$1d
        .db     $dc,$82,$1c,$e2
        .db     $ff

LEVEL4A
        .db     $8d,$34,$35,$34,$36
        .db     $8d,$37
        .db     $8d,$39
        .db     $8d,$3b
        .db     $8d,$3d
        .db     $ff,$00
LEVEL4B
        .db     $8d,$32
        .db     $8d,$32,$32
        .db     $8d,$38
        .db     $8d,$3a
        .db     $8d,$3c
        .db     $ff,$00
LEVEL4C
        .db     $33,$33,$33,$33
        .db     $33,$33,$33,$33
        .db     $ff,$00

S3D
        .db     $db,$84,$66,$18
        .db     $db,$82,$61,$18
        .db     $db,$84,$68,$18
        .db     $db,$88,$61,$18
        .db     $db,$84,$66,$18,$e2
        .db     $db,$84,$65,$16,$e2
        .db     $db,$84,$62,$1a,$e2
        .db     $db,$86,$60,$1f
        .db     $db,$84,$65,$22,$e2
        .db     $db,$84,$61,$22,$e2
        .db     $db,$8c,$68,$22
        .db     $db,$84,$65,$22
        .db     $db,$98,$64,$21
        .db     $da,$82,$6c,$1f

        .db     $db,$8a,$63,$1f,$e2
        .db     $db,$8a,$64,$1c,$e2
        .db     $db,$8a,$62,$1a,$e2
        .db     $db,$8a,$65,$16,$e2

        .db     $db,$98,$66,$1d
        .db     $da,$98,$6d,$1b
        .db     $ff
S3C
        .db     $c2,$86,$70,$0c
        .db     $c4,$84,$72,$00
        .db     $c2,$82,$70,$0c
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$10
        .db     $c2,$82,$70,$11

        .db     $c2,$86,$70,$13
        .db     $c2,$84,$70,$07
        .db     $c2,$82,$70,$13
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$15
        .db     $c2,$82,$70,$11

        .db     $c2,$86,$70,$16
        .db     $c2,$84,$70,$0a
        .db     $c4,$82,$72,$16
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$15
        .db     $c2,$82,$70,$13

        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$11
        .db     $c2,$86,$70,$05
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c2,$84,$70,$16
        .db     $c4,$82,$72,$0a

        .db     $c2,$86,$70,$0c
        .db     $c4,$84,$72,$00
        .db     $c2,$82,$70,$0c
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$10
        .db     $c2,$82,$70,$11

        .db     $c2,$86,$70,$13
        .db     $c2,$84,$70,$07
        .db     $c2,$82,$70,$13
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$15
        .db     $c2,$82,$70,$11

        .db     $c2,$86,$70,$16
        .db     $c2,$84,$70,$0a
        .db     $c4,$82,$72,$16
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$16
        .db     $c2,$82,$70,$10

        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$11
        .db     $c2,$86,$70,$05
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c2,$84,$70,$16
        .db     $c4,$82,$72,$18
        .db     $ff
S3B
        .db     $da
        .db     $96,$67,$13,$e2
        .db     $8a,$66,$17
        .db     $88,$64,$0e
        .db     $84,$66,$17,$e2
        .db     $92,$69,$14
        .db     $84,$69,$16
        .db     $82,$66,$18
        .db     $8a,$66,$13
        .db     $88,$69,$1b
        .db     $84,$64,$16,$e2

        .db     $8a,$67,$18
        .db     $88,$68,$0f
        .db     $84,$67,$18,$e2

        .db     $8a,$68,$16
        .db     $88,$6a,$0f
        .db     $84,$68,$16,$e2

        .db     $84,$68,$14
        .db     $82,$68,$16
        .db     $86,$67,$18
        .db     $86,$68,$16
        .db     $84,$68,$14,$e2

        .db     $8a,$68,$1a
        .db     $82,$67,$18
        .db     $8c,$67,$17
        .db     $ff
S3A
        .db     $c2,$86,$70,$0c
        .db     $c4,$84,$72,$00
        .db     $c2,$82,$70,$0c
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$0f
        .db     $c2,$82,$70,$11

        .db     $c2,$86,$70,$13
        .db     $c2,$84,$70,$07
        .db     $c2,$82,$70,$13
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$13

        .db     $c2,$86,$70,$14
        .db     $c2,$84,$70,$08
        .db     $c4,$82,$72,$14
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$13
        .db     $c2,$82,$70,$11

        .db     $c4,$84,$72,$0f
        .db     $c2,$82,$70,$0f
        .db     $c2,$84,$70,$03
        .db     $c4,$82,$72,$0f
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c2,$84,$70,$0a
        .db     $c4,$82,$72,$07

        .db     $c2,$88,$70,$08,$e2
        .db     $c2,$82,$70,$14
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$13
        .db     $c2,$82,$70,$11

        .db     $c2,$86,$70,$0f
        .db     $c2,$84,$70,$03
        .db     $c2,$82,$70,$0f
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$13
        .db     $c2,$82,$70,$0f

        .db     $c2,$86,$70,$11
        .db     $c2,$84,$70,$05
        .db     $c4,$82,$72,$11
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$13
        .db     $c2,$82,$70,$14

        .db     $c4,$84,$72,$13
        .db     $c2,$82,$70,$13
        .db     $c2,$84,$70,$07
        .db     $c4,$82,$72,$13
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c2,$84,$70,$13
        .db     $c4,$82,$72,$07
        .db     $ff
S39
        .db     $da
        .db     $84,$68,$0a
        .db     $82,$67,$0c
        .db     $84,$68,$0a
        .db     $88,$67,$0c
        .db     $84,$6a,$08,$e2

        .db     $84,$68,$08
        .db     $82,$67,$0a
        .db     $84,$68,$08
        .db     $88,$67,$0a
        .db     $84,$67,$0c,$e2

        .db     $8a,$68,$0d
        .db     $82,$6a,$12,$e6
        .db     $98,$6b,$0d

        .db     $84,$68,$0d
        .db     $82,$68,$0e
        .db     $8a,$68,$0f
        .db     $82,$6a,$14,$e6
        .db     $98,$6a,$0f
        .db     $84,$6a,$11,$e2

        .db     $8a,$6a,$12
        .db     $82,$67,$16,$e6
        .db     $92,$68,$14
        .db     $8a,$67,$11
        .db     $82,$67,$12
        .db     $ff
S38
        .db     $c2,$88,$70,$08,$e2
        .db     $c2,$82,$70,$14
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$0c
        .db     $c2,$82,$70,$0d

        .db     $c2,$86,$70,$0f
        .db     $c2,$84,$70,$03
        .db     $c2,$82,$70,$0f
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$09

        .db     $c2,$86,$70,$12
        .db     $c2,$84,$70,$06
        .db     $c4,$82,$72,$12
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$0f

        .db     $c4,$84,$72,$0d
        .db     $c2,$82,$70,$0d
        .db     $c2,$84,$70,$01
        .db     $c4,$82,$72,$0d
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c2,$84,$70,$12
        .db     $c4,$82,$72,$06

        .db     $c2,$88,$70,$08,$e2
        .db     $c2,$82,$70,$14
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$0c
        .db     $c2,$82,$70,$0d

        .db     $c2,$86,$70,$0f
        .db     $c2,$84,$70,$03
        .db     $c2,$82,$70,$0f
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$09

        .db     $c2,$86,$70,$12
        .db     $c2,$84,$70,$06
        .db     $c4,$82,$72,$12
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$0f

        .db     $c4,$84,$72,$0d
        .db     $c2,$82,$70,$0d
        .db     $c2,$84,$70,$01
        .db     $c4,$82,$72,$0d
        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f
        .db     $c2,$84,$70,$0d
        .db     $c4,$82,$72,$01
        .db     $ff

S32
        .db     $c2,$89,$70,$0c,$e1
        .db     $c2,$82,$70,$0c
        .db     $c3,$84,$74,$5f
        .db     $d8,$86,$74,$5f
        .db     $c2,$82,$70,$05

        .db     $c2,$86,$70,$07
        .db     $c2,$83,$70,$07,$e1
        .db     $c2,$82,$70,$07
        .db     $c3,$84,$74,$5f
        .db     $d8,$86,$74,$5f
        .db     $c2,$82,$70,$09

        .db     $c2,$86,$70,$0a
        .db     $c2,$83,$70,$0a,$e1
        .db     $c4,$82,$72,$0a
        .db     $c3,$84,$74,$5f
        .db     $d8,$86,$74,$5f

        .db     $c2,$82,$70,$04
        .db     $c4,$84,$72,$05
        .db     $c2,$82,$70,$05
        .db     $c2,$83,$70,$05,$e1
        .db     $c4,$82,$72,$05

        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f

        .db     $c2,$84,$70,$09
        .db     $c4,$82,$72,$07

        .db     $c2,$89,$70,$0c,$e1
        .db     $c2,$82,$70,$0c
        .db     $c3,$84,$74,$5f
        .db     $d8,$86,$74,$5f
        .db     $c2,$82,$70,$0e

        .db     $c2,$86,$70,$07
        .db     $c2,$83,$70,$07,$e1
        .db     $c2,$82,$70,$07
        .db     $c3,$84,$74,$5f
        .db     $d8,$86,$74,$5f
        .db     $c2,$82,$70,$09

        .db     $c2,$86,$70,$0a
        .db     $c2,$83,$70,$0a,$e1
        .db     $c4,$82,$72,$0a
        .db     $c3,$84,$74,$5f
        .db     $d8,$86,$74,$5f
        .db     $c2,$82,$70,$0c

        .db     $c4,$84,$72,$11
        .db     $c2,$82,$70,$11
        .db     $c2,$83,$70,$11,$e1
        .db     $c4,$82,$72,$11

        .db     $c3,$84,$74,$5f
        .db     $d8,$82,$74,$5f

        .db     $c2,$84,$70,$11
        .db     $c4,$82,$72,$13

        .db     $ff
S33
        .db     $ca,$84,$31
        .db     $cc,$82,$31
        .db     $ca,$84,$31
        .db     $cc,$82,$31
        .db     $cb,$84,$6c,$2c
        .db     $d9,$82,$2c
        .db     $ca,$84,$31
        .db     $cc,$82,$31
        .db     $ca,$84,$31
        .db     $cc,$82,$31
        .db     $ca,$84,$31
        .db     $cc,$82,$31
        .db     $cb,$84,$6c,$2c
        .db     $d9,$82,$2c
        .db     $ca,$84,$31
        .db     $cc,$82,$31
        .db     $ff
S34
        .db     $c6
        .db     $84,$10,$82,$13,$84,$18,$82,$1c
        .db     $d0
        .db     $84,$10,$82,$13,$84,$18,$82,$1c
        .db     $c6
        .db     $84,$0e,$82,$13,$84,$16,$82,$1a
        .db     $d0
        .db     $84,$0e,$82,$13,$84,$16,$82,$1a
        .db     $c6
        .db     $84,$0c,$82,$11,$84,$16,$82,$18
        .db     $d0
        .db     $84,$0c,$82,$11,$84,$16,$82,$18
        .db     $c6
        .db     $84,$0c,$82,$11
        .db     $ff
S35
        .db     $c6,$84,$15,$82,$18
        .db     $d0
        .db     $84,$0c,$82,$11,$84,$15,$82,$18
        .db     $ff
S36
        .db     $da,$84,$69,$0c,$e2
        .db     $da,$86,$66,$0e
        .db     $da,$84,$66,$0f,$e2
        .db     $ff
S37
        .db     $da
        .db     $92,$66,$10
        .db     $84,$69,$11
        .db     $82,$64,$0c
        .db     $92,$64,$0e
        .db     $84,$69,$11
        .db     $82,$64,$0c
        .db     $8c,$65,$11
        .db     $84,$66,$15,$e2
        .db     $8c,$69,$11

        .db     $84,$66,$13,$e2
        .db     $84,$66,$13
        .db     $82,$69,$11
        .db     $84,$66,$10
        .db     $82,$66,$0e

        .db     $92,$66,$10
        .db     $84,$69,$11
        .db     $82,$64,$0c
        .db     $92,$64,$0e
        .db     $84,$69,$11
        .db     $82,$64,$0c
        .db     $8c,$65,$11
        .db     $84,$66,$15,$e2
        .db     $8c,$69,$11

        .db     $84,$67,$15,$e2
        .db     $84,$67,$15
        .db     $82,$68,$13
        .db     $84,$68,$11,$e2

        .db     $92,$68,$13
        .db     $84,$68,$11
        .db     $82,$67,$10
        .db     $8c,$62,$13
        .db     $84,$67,$0e,$e2
        .db     $84,$67,$10
        .db     $8c,$68,$11
        .db     $82,$6a,$16
        .db     $84,$67,$1a
        .db     $82,$6a,$1d
        .db     $8c,$68,$18
        .db     $84,$6a,$1d,$e2
        .db     $84,$68,$18,$e2
        .db     $84,$67,$15

        .db     $9a,$6a,$18
        .db     $98,$68,$16

        .db     $84,$66,$1a
        .db     $82,$69,$18
        .db     $84,$69,$16
        .db     $82,$64,$11
        .db     $84,$66,$0e
        .db     $82,$64,$11
        .db     $84,$69,$16
        .db     $82,$66,$1a

        .db     $84,$69,$1d
        .db     $82,$6a,$18
        .db     $84,$67,$15
        .db     $86,$6a,$11

        .db     $82,$67,$0e
        .db     $84,$68,$0c
        .db     $82,$67,$09
        .db     $ff

LEVEL3A
        .db     $93,$2b,$2b
        .db     $93,$2e,$2e
        .db     $93,$31
        .db     $ff,$00
LEVEL3B
        .db     $87,$2c,$2c
        .db     $87,$2c,$2c,$2f,$2f
        .db     $87,$2f,$2f,$2f,$2f
        .db     $87,$2f,$2f
        .db     $ff,$00
LEVEL3C
        .db     $2d,$2d,$2d,$2d
        .db     $2d,$2d,$2d,$2d,$30,$30,$30,$30
        .db     $30,$30,$30,$30,$30,$30,$30,$30
        .db     $30,$30,$30,$30
        .db     $ff,$00
S2B
        .db     $d4,$9f,$60,$0f,$e1
        .db     $d4,$9f,$61,$0d,$e1
        .db     $d4,$9f,$62,$0b,$e1
        .db     $d4,$9f,$62,$0b,$e1
        .db     $ff
S2C
        .db     $d6,$8c,$70,$0f
        .db     $84,$70,$0f
        .db     $8c,$70,$0f
        .db     $84,$70,$0f
        .db     $8c,$70,$0a
        .db     $84,$70,$0a
        .db     $8c,$70,$0a
        .db     $84,$70,$0a
        .db     $8c,$70,$10
        .db     $84,$70,$10
        .db     $8c,$70,$10
        .db     $84,$70,$10
        .db     $8c,$70,$08
        .db     $84,$70,$08
        .db     $8c,$70,$08
        .db     $84,$70,$08
        .db     $ff
S2D
        .db     $e8
        .db     $d5,$88,$22
        .db     $d5,$84,$26,$ec
        .db     $d5,$90,$20
        .db     $f0
        .db     $ff
S2E
        .db     $c6,$86,$16,$e2
        .db     $d0,$86,$16,$e2
        .db     $d1,$86,$16,$e2

        .db     $c6,$82,$14,$e2
        .db     $c6,$8a,$16,$e2
        .db     $d0,$82,$14,$e2
        .db     $d0,$8a,$16,$e2
        .db     $c6,$82,$14,$e2
        .db     $d0,$82,$14,$e2
        .db     $c6,$81,$11,$89,$12,$e2
        .db     $c6,$82,$11,$e2
        .db     $d0,$82,$11,$e2
        .db     $d1,$82,$11,$e2

        .db     $c6,$82,$0d,$e2
        .db     $c6,$8a,$0f,$e2
        .db     $d0,$82,$0d,$e2
        .db     $d0,$8a,$0f,$e2

        .db     $c6,$82,$14,$e2
        .db     $c6,$82,$19,$e2

        .db     $c6,$86,$16,$e2
        .db     $d0,$86,$16,$e2
        .db     $d1,$86,$16,$e2

        .db     $c6,$82,$1b,$e2
        .db     $c6,$82,$14,$e2
        .db     $c6,$86,$16,$e2
        .db     $d0,$86,$16,$e2
        .db     $d1,$86,$16,$e2

        .db     $c6,$82,$14,$e2
        .db     $d0,$82,$14,$e2

        .db     $c6,$81,$11,$89,$12,$e2
        .db     $c6,$82,$11,$e2
        .db     $d0,$82,$11,$e2
        .db     $d1,$82,$11,$e2

        .db     $c6,$82,$0d,$e2
        .db     $c6,$86,$0f,$e2
        .db     $c6,$82,$1b,$e2
        .db     $c6,$83,$19,$e1
        .db     $c6,$82,$17,$e2
        .db     $d0,$82,$17,$e2
        .db     $c6,$86,$16,$e2
        .db     $c6,$82,$14,$e2
        .db     $ff
S2F
        .db     $d6,$8c,$70,$0f
        .db     $84,$70,$0f
        .db     $8c,$71,$0f
        .db     $84,$70,$0f
        .db     $8c,$70,$0a
        .db     $84,$70,$0a
        .db     $8c,$71,$0a
        .db     $84,$70,$0a
        .db     $8c,$70,$10
        .db     $84,$70,$10
        .db     $8c,$71,$10
        .db     $84,$70,$10
        .db     $8c,$70,$08
        .db     $84,$70,$08
        .db     $8c,$71,$08
        .db     $84,$70,$08
        .db     $ff
S30
        .db     $ca,$84,$31,$cc,$31
        .db     $d5,$88,$22
        .db     $cb,$88,$6c,$2c
        .db     $cc,$88,$31
        .db     $d5,$90,$20
        .db     $cb,$88,$6c,$2c
        .db     $cc,$84,$31,$31
        .db     $ff
S31
        .db     $d7,$90,$63,$0f
        .db     $90,$11
        .db     $90,$0d
        .db     $90,$0a
        .db     $90,$0b
        .db     $90,$16
        .db     $a0,$14

        .db     $90,$12
        .db     $90,$14
        .db     $90,$11
        .db     $90,$0d
        .db     $90,$10
        .db     $90,$19
        .db     $94,$17
        .db     $82,$19,$17,$19,$17,$16,$14

        .db     $90,$16
        .db     $90,$1e
        .db     $90,$1d
        .db     $90,$19
        .db     $90,$1c
        .db     $90,$17
        .db     $98,$23
        .db     $82,$22,$20,$1e,$20

        .db     $90,$22
        .db     $90,$1b
        .db     $90,$20
        .db     $90,$14
        .db     $90,$1e
        .db     $90,$17
        .db     $90,$2a
        .db     $82,$23,$25,$27,$29,$84,$2a,$2e
        .db     $d7,$84,$33
        .db     $81,$2d,$27,$21,$1e,$1b,$18,$15,$12,$0f,$0c,$09,$06
        .db     $d4,$8f,$60,$1b,$e1
        .db     $d4,$9f,$61,$19,$e1
        .db     $d4,$8b,$62,$17,$e1
        .db     $d4,$8b,$62,$17,$e1
        .db     $d4,$87,$62,$17,$e1
        .db     $d4,$9f,$62,$17,$e1

        .db     $d4,$9f,$60,$1b,$e1
        .db     $d4,$9f,$61,$19,$e1
        .db     $d4,$8b,$62,$17,$e1
        .db     $d4,$8b,$62,$17,$e1
        .db     $d4,$87,$62,$17,$e1
        .db     $d4,$9f,$62,$17,$e1
        .db     $ff


LEVEL2A
        .DB     $89,$0b
        .DB     $89,$0e,$0e
        .DB     $89,$11
        .DB     $89,$11
        .DB     $95,$27
        .DB     $89,$28
        .DB     $ff,$00
LEVEL2B
        .DB     $89,$0c,$0c,$0d,$0c
        .DB     $89,$0f,$10
        .DB     $89,$0f,$0f,$0f,$0f,$12
        .DB     $89,$0f,$0f,$0f,$0f,$12
        .DB     $89,$0f,$0f,$87,$0f,$89,$0f
        .DB     $87,$29,$2a,$89,$29,$2a,$85,$2a,$84,$2a,$89,$2a,$2a
        .DB     $ff,$00
LEVEL2C
        .DB     $16,$16,$16,$16
        .DB     $17,$18
        .DB     $17,$17,$17,$17,$17,$19
        .DB     $17,$17,$17,$17,$17,$19
        .DB     $17,$17,$17,$17
        .DB     $17,$17,$17,$17
        .DB     $ff,$00
S27
        .db     $c6
        .db     $93,$07,$e1
        .db     $82,$0c,$e2
        .db     $84,$0d
        .db     $82,$10,$e2
        .db     $84,$11
        .db     $84,$13
        .db     $82,$14,$e2
        .db     $82,$11,$e2
        .db     $84,$13
        .db     $84,$11
        .db     $82,$10,$e2
        .db     $82,$0d,$e2

        .db     $82,$0c
        .db     $82,$0d
        .db     $82,$0c
        .db     $82,$0a
        .db     $84,$0c
        .db     $82,$0a,$e2
        .db     $84,$0c
        .db     $84,$0d
        .db     $84,$10
        .db     $82,$0d,$e2

        .db     $82,$0c
        .db     $82,$0d
        .db     $82,$0c
        .db     $82,$0a
        .db     $84,$0c
        .db     $82,$07,$e2
        .db     $84,$08
        .db     $84,$05
        .db     $88,$04,$e4

        .db     $82,$05,$e2
        .db     $84,$09
        .db     $82,$0a,$e2
        .db     $82,$0d
        .db     $82,$11
        .db     $82,$15,$e2
        .db     $84,$16
        .db     $82,$19,$e2

        .db     $84,$18
        .db     $82,$16,$e2
        .db     $82,$11,$e2
        .db     $82,$0f,$e2
        .db     $82,$0d
        .db     $82,$0c
        .db     $84,$0a
        .db     $82,$08,$e2
        .db     $82,$05,$e2
        .db     $98,$07,$e2

        .db     $82,$08
        .db     $82,$07
        .db     $82,$05
        .db     $86,$07,$e2
        .db     $86,$0c,$e2
        .db     $86,$10,$e2
        .db     $86,$13,$e2
        .db     $ff
S28
        .db     $c5,$88,$61,$19
        .db     $87,$61,$18,$e1
        .db     $87,$61,$17,$e1
        .db     $87,$60,$16,$e1
        .db     $88,$6b,$16
        .db     $87,$60,$16,$e1
        .db     $87,$62,$11,$e1
        .db     $87,$65,$0d,$e1
        .db     $8f,$64,$10,$e1
        .db     $8f,$63,$13,$e1
        .db     $8f,$61,$18,$e1
        .db     $8f,$6f,$1c,$e1

        .db     $8f,$63,$1b,$e1
        .db     $8f,$61,$20,$e1
        .db     $8f,$63,$1d,$e1
        .db     $8f,$64,$1a,$e1
        .db     $9f,$68,$1d,$e1
        .db     $8f,$64,$1c,$e1

        .db     $82,$63,$1f
        .db     $82,$64,$1c
        .db     $82,$64,$1a
        .db     $82,$61,$18
        .db     $82,$61,$16
        .db     $82,$63,$13
        .db     $83,$64,$10,$e1
        .db     $ff
S29
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$82,$72,$0c,$e2
        .db     $c2,$82,$71,$0c,$e2
        .db     $c2,$83,$70,$0c,$e1
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$82,$72,$0c,$e2
        .db     $c2,$83,$71,$0c,$e1
        .db     $c4,$82,$72,$0c,$e2
        .db     $ff
S2A
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$82,$72,$0c,$e2
        .db     $c2,$82,$71,$0c,$e2
        .db     $c2,$83,$70,$0c,$e1
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$82,$72,$0c,$e2
        .db     $c2,$82,$71,$24
        .db     $c4,$82,$72,$18
        .db     $c4,$83,$72,$0c,$e1
        .db     $ff
S16
        .db     $ca,$84,$31,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$6c,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $ff
S17
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$6c,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ff
S18
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$6c,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ca,$84,$31
        .db     $cb,$84,$2c
        .db     $cb,$82,$2c
        .db     $cb,$82,$2c
        .db     $cb,$84,$2c
        .db     $ff
S19
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$6c,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c,$cc,$31
        .db     $ca,$84,$31,$cc,$31
        .db     $cb,$84,$2c
        .db     $cb,$82,$2c
        .db     $cb,$82,$2c
        .db     $ff
S0B
        .db     $C5,$8c,$72,$0c
        .db     $94,$75,$0c
        .db     $8c,$76,$0c
        .db     $94,$77,$0c
        .db     $bf,$78,$0c,$e1

        .db     $9e,$61,$16,$e2
        .db     $8a,$61,$11,$e2
        .db     $92,$61,$13,$e2

        .db     $9c,$63,$13
        .db     $82,$65,$12,$11
        .db     $9e,$64,$10,$e2
        .db     $ff
S0C
        .db     $c2,$86,$70,$0c,$e2
        .db     $c4,$83,$72,$13,$e1
        .db     $c2,$83,$70,$16,$e1
        .db     $c3,$84,$73,$5f
        .db     $c4,$82,$72,$1a
        .db     $c4,$82,$72,$1d
        .db     $c2,$82,$71,$1c
        .db     $c4,$82,$72,$18
        .db     $c4,$82,$72,$13
        .db     $c4,$82,$72,$16
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$83,$72,$0c,$e5
        .db     $c2,$84,$70,$0c
        .db     $c3,$84,$73,$5f,$ec
        .db     $ff
S0D
        .db     $c2,$86,$70,$16,$e2
        .db     $c4,$84,$72,$16
        .db     $c3,$84,$73,$5f
        .db     $c2,$84,$70,$16
        .db     $c4,$84,$72,$1a
        .db     $c2,$84,$71,$16
        .db     $c4,$84,$72,$11

        .db     $c2,$86,$70,$13,$e2
        .db     $c4,$84,$72,$13
        .db     $c3,$84,$73,$5f
        .db     $c2,$86,$70,$13,$e2
        .db     $c4,$82,$72,$1f
        .db     $c4,$82,$72,$1a
        .db     $c4,$84,$72,$13
        .db     $ff
S0E
        .db     $c5,$87,$64,$1c,$e1
        .db     $c5,$87,$61,$18,$e1
        .db     $c5,$87,$64,$1a,$e1
        .db     $c5,$87,$6b,$16,$e1
        .db     $c5,$87,$61,$18,$e1
        .db     $c5,$87,$64,$10,$e1
        .db     $c5,$87,$6b,$16,$e1
        .db     $c5,$87,$64,$0e,$e1
        .db     $ff
S0F
        .db     $c2,$86,$70,$0c,$e2
        .db     $c4,$83,$71,$13,$e1
        .db     $c2,$83,$70,$16,$e1
        .db     $c3,$84,$73,$5f
        .db     $c4,$82,$72,$1a
        .db     $c4,$82,$72,$1d
        .db     $c2,$82,$71,$1c
        .db     $c4,$82,$72,$18
        .db     $c4,$82,$72,$13
        .db     $c4,$82,$72,$16
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$83,$72,$0c,$e1
        .db     $c3,$84,$74,$5f
        .db     $c2,$84,$70,$0c
        .db     $c3,$88,$73,$5f
        .db     $c3,$88,$74,$5f
        .db     $ff
S10
        .db     $c2,$86,$70,$0c,$e2
        .db     $c4,$83,$71,$13,$e1
        .db     $c2,$83,$70,$16,$e1
        .db     $c3,$84,$73,$5f
        .db     $c4,$82,$72,$1a
        .db     $c4,$82,$72,$1d
        .db     $c2,$82,$71,$1c
        .db     $c4,$82,$72,$18
        .db     $c4,$82,$72,$13
        .db     $c4,$82,$72,$16
        .db     $c2,$83,$70,$0c,$e1
        .db     $c4,$83,$72,$0c,$e1
        .db     $c3,$84,$74,$5f
        .db     $c2,$84,$70,$0c
        .db     $c3,$84,$73,$5f
        .db     $c3,$84,$74,$5f
        .db     $c3,$82,$74,$5f
        .db     $c3,$82,$74,$5f
        .db     $c3,$84,$74,$5f
        .db     $ff
S11
        .db     $c7,$87,$1f,$e1
        .db     $87,$1d,$e1
        .db     $8b,$1a,$e1
        .db     $82,$18
        .db     $82,$1a
        .db     $87,$1c,$e1
        .db     $83,$18,$e1
        .db     $8b,$13,$e1
        .db     $87,$15,$e1
        .db     $97,$16,$e1
        .db     $83,$1a,$e1
        .db     $84,$18,$e4

        .db     $c6,$82,$22,$24,$29,$28,$24,$1f
        .db     $22,$26,$29,$2e,$29,$2b,$32,$30

        .db     $c7,$87,$1f,$e1
        .db     $87,$1d,$e1
        .db     $8b,$1a,$e1
        .db     $82,$18
        .db     $82,$1a
        .db     $87,$1c,$e1
        .db     $83,$18,$e1
        .db     $8b,$13,$e1
        .db     $87,$15,$e1
        .db     $87,$16,$e1
        .db     $87,$1a,$e1
        .db     $87,$1d,$e1
        .db     $83,$22,$e1
        .db     $84,$24,$e4

        .db     $c6,$82,$35,$34,$30,$2b,$29,$26
        .db     $28,$24,$1f,$1d,$1b,$1c,$1f,$21

        .db     $84,$24
        .db     $82,$29,$e2
        .db     $82,$2e,$e2
        .db     $88,$2d
        .db     $82,$24,$e2
        .db     $84,$2e
        .db     $88,$30
        .db     $82,$24,$e2
        .db     $84,$2d
        .db     $82,$24,$e2
        .db     $84,$2b
        .db     $82,$24,$e2
        .db     $84,$29
        .db     $82,$24,$e2

        .db     $82,$2b,$e2
        .db     $82,$2f,$e2
        .db     $84,$32
        .db     $82,$2f,$e2
        .db     $84,$35
        .db     $82,$32,$e2
        .db     $82,$39,$e2
        .db     $92,$37,$e2
        .db     $82,$35,$37,$32,$33,$34,$30,$3c,$30
        .db     $ff
S12
        .db     $c2,$86,$70,$11,$e2
        .db     $c4,$83,$71,$18,$e1
        .db     $c2,$83,$70,$1b,$e1
        .db     $c3,$84,$73,$5f
        .db     $c4,$82,$72,$1f
        .db     $c4,$82,$72,$22
        .db     $c2,$82,$71,$21
        .db     $c4,$82,$72,$1d
        .db     $c4,$82,$72,$18
        .db     $c4,$82,$72,$1b
        .db     $c2,$83,$70,$11,$e1
        .db     $c4,$83,$72,$11,$e1
        .db     $c3,$84,$74,$5f
        .db     $c2,$84,$70,$11
        .db     $c3,$88,$73,$5f
        .db     $c2,$82,$71,$1d
        .db     $c4,$82,$72,$11
        .db     $c4,$82,$72,$12
        .db     $c4,$82,$72,$1e

        .db     $c2,$86,$70,$13,$e2
        .db     $c4,$83,$71,$1a,$e1
        .db     $c2,$83,$70,$1d,$e1
        .db     $c3,$84,$73,$5f
        .db     $c4,$82,$72,$21
        .db     $c4,$82,$72,$24
        .db     $c2,$82,$71,$23
        .db     $c4,$82,$72,$1f
        .db     $c4,$82,$72,$1a
        .db     $c4,$82,$72,$1d
        .db     $c2,$83,$70,$13,$e1
        .db     $c4,$83,$72,$13,$e1
        .db     $c3,$84,$74,$5f
        .db     $c2,$84,$70,$13
        .db     $c3,$84,$73,$5f
        .db     $c4,$82,$72,$1f
        .db     $c4,$82,$72,$1d
        .db     $c2,$82,$71,$1a
        .db     $c4,$82,$72,$1b
        .db     $c4,$82,$71,$1c
        .db     $c4,$82,$71,$18
        .db     $ff

WHACKY1A
        .DB     $86,$09
        .DB     $ff,$00
WHACKY1B
        .DB     $86,$0a
        .DB     $ff,$00
WHACKY1C
        .DB     $15
        .DB     $ff,$00

S15
        .DB     $ca,$84,$31
        .DB     $cc,$82,$31,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$82,$31,$31
        .DB     $ff

S09      
        .db     $c1,$82,$18
        .db     $82,$19,$1a,$1f,$1e,$1d
        .db     $8a,$1b,$e2
        .db     $84,$1d
        .db     $82,$1b,$e2
        .db     $82,$1f,$21,$22,$26,$29,$28
        .db     $86,$27
        .db     $82,$29,$27,$29,$27,$26,$24,$22

        .db     $82,$21,$24,$1d,$28,$1b
        .db     $82,$22,$e2
        .db     $82,$21,$e2
        .db     $82,$1d,$e2
        .db     $84,$18
        .db     $82,$16,$15,$16,$15,$11,$18,$15,$1b,$18,$1d,$1b,$21,$1d,$1b
        .db     $86,$24
        .db     $82,$26,$27

        .db     $82,$29,$2a,$2b
        .db     $82,$26,$27,$29
        .db     $82,$24,$26,$27
        .db     $82,$22,$24,$26
        .db     $82,$1f,$21,$22
        .db     $82,$1b,$1d,$1f
        .db     $82,$21,$20,$1f,$1d,$1b,$1c
        .db     $82,$18,$1b,$1d,$1e,$1f,$22,$21

        .db     $84,$1d,$82,$1b
        .db     $84,$22,$82,$1d
        .db     $84,$21,$82,$1b
        .db     $84,$24,$82,$1a
        .db     $84,$22,$82,$16
        .db     $82,$1f,$21

        .db     $82,$22,$e2
        .db     $82,$21,$22,$e2
        .db     $82,$22,$24,$e2
        .db     $81,$24,$83,$26,$e4
        .db     $88,$22
        .db     $ff

S0A
        .db     $c2,$82,$70,$0c,$e2
        .db     $c4,$82,$72,$0c
        .db     $c3,$82,$73,$5f
        .db     $c2,$84,$71,$15,$e2
        .db     $c2,$82,$70,$16,$e2
        .db     $c4,$82,$72,$1d
        .db     $c3,$82,$73,$5f,$e2
        .db     $c2,$84,$71,$15
        .db     $c3,$82,$73,$5f
        .db     $c4,$82,$72,$16

        .db     $c2,$82,$70,$0c,$e2
        .db     $c4,$82,$72,$0c
        .db     $c3,$82,$73,$5f
        .db     $c2,$84,$71,$15,$e2
        .db     $c2,$82,$70,$16,$e2
        .db     $c4,$82,$72,$1d
        .db     $c3,$82,$73,$5f,$e2
        .db     $c2,$82,$71,$16
        .db     $c4,$82,$72,$18
        .db     $c2,$82,$70,$1b
        .db     $c4,$82,$72,$18

        .db     $c2,$82,$70,$0c,$e2
        .db     $c4,$82,$72,$0c
        .db     $c3,$82,$73,$5f
        .db     $c2,$84,$71,$15,$e2
        .db     $c2,$82,$70,$16,$e2
        .db     $c4,$82,$72,$1d
        .db     $c3,$82,$73,$5f,$e2
        .db     $c2,$82,$71,$15
        .db     $c4,$82,$72,$13
        .db     $c2,$82,$70,$0f
        .db     $c4,$82,$72,$0c

        .db     $c2,$82,$70,$11,$e2
        .db     $c4,$82,$72,$11
        .db     $c3,$82,$73,$5f
        .db     $c2,$82,$71,$1b
        .db     $c4,$82,$72,$1d
        .db     $c4,$82,$72,$1b
        .db     $c2,$82,$72,$1d

        .db     $c4,$82,$72,$21
        .db     $c4,$82,$72,$1b
        .db     $c2,$82,$70,$16
        .db     $c4,$82,$72,$15
        .db     $c3,$82,$74,$5f
        .db     $c4,$82,$72,$1d
        .db     $c2,$82,$70,$18
        .db     $c4,$82,$72,$1b
        .db     $ff

LEVEL1A
        .db     $8a,$01
        .db     $8a,$01,$01
        .db     $8a,$08
        .db     $8a,$1a,$1b,$1a,$1c
        .db     $8a,$26
        .db     $FF,$00
LEVEL1B
        .db     $8a,$02
        .db     $8a,$03,$03,$03,$04,$03,$03,$03,$04
        .db     $8a,$03,$03,$03,$03,$05,$03,$06,$03,$03,$03,$03,$05,$03,$07
        .db     $8a,$1d,$1e,$1d,$1f,$1d,$1e,$1d,$20
        .db     $8a,$03,$03,$03,$04,$03,$03,$03,$21
        .db     $8a,$03,$03,$03,$23,$03,$03,$03,$24
        .db     $8a,$03,$03,$03,$25,$03,$03,$03,$21
        .db     $FF,$00
LEVEL1C
        .db     $13
        .db     $14,$14,$14,$14
        .db     $14,$14,$14,$14,$14,$14,$14,$14
        .db     $14,$14,$14,$14,$14,$14,$14,$14
        .db     $14,$14,$14,$22
        .db     $14,$14,$14,$14,$14,$14,$14,$22
        .db     $FF,$00

S1D
        .db     $c2,$84,$70,$0f,$e4
        .db     $c2,$84,$71,$0f,$e4
        .db     $c2,$83,$70,$0f,$e1
        .db     $c4,$84,$72,$0f
        .db     $c3,$84,$74,$5f
        .db     $c4,$82,$72,$11
        .db     $c4,$82,$72,$13

        .db     $c2,$84,$70,$16
        .db     $c4,$83,$72,$0a,$e1
        .db     $c2,$84,$71,$0a,$e4
        .db     $c2,$83,$70,$0a,$e1
        .db     $c4,$84,$72,$0a
        .db     $c3,$84,$74,$5f
        .db     $c4,$82,$72,$11
        .db     $c4,$82,$72,$12

        .db     $c2,$84,$70,$13
        .db     $c4,$83,$72,$07,$e1
        .db     $c2,$84,$71,$07,$e4
        .db     $c2,$83,$70,$07,$e1
        .db     $c4,$83,$72,$07,$e1
        .db     $c2,$84,$71,$13
        .db     $c4,$83,$72,$07,$e1
        .db     $ff
S1E
        .db     $c2,$84,$70,$0c,$e4
        .db     $c2,$84,$71,$18,$e4
        .db     $c2,$82,$70,$16
        .db     $c4,$82,$72,$13
        .db     $c4,$83,$72,$11,$e1
        .db     $c2,$84,$71,$10
        .db     $c4,$83,$72,$18,$e1
        .db     $FF
S1F
        .db     $c2,$86,$70,$0c,$e2
        .db     $c2,$86,$71,$18,$e2
        .db     $c2,$82,$70,$1c
        .db     $c4,$82,$72,$1d
        .db     $c4,$84,$72,$1c
        .db     $c2,$82,$71,$18
        .db     $c4,$82,$72,$16
        .db     $c4,$82,$72,$10
        .db     $c4,$82,$72,$0c
        .db     $FF
S20
        .db     $c2,$84,$70,$09
        .db     $c4,$83,$72,$15,$e1
        .db     $c2,$84,$71,$09
        .db     $c4,$83,$72,$15,$e1
        .db     $c2,$88,$70,$09
        .db     $c4,$86,$71,$09,$e2
        .db     $ff
S21
        .DB     $C2,$84,$70,$0C,$E4
        .DB     $C2,$84,$71,$0C
        .DB     $C2,$8c,$70,$0C
        .DB     $C3,$84,$74,$5f,$82,$5f,$5f
        .DB     $FF
S22
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cb,$82,$6c,$2c,$2c
        .DB     $ff
S23
        .DB     $C2,$84,$70,$0C,$E4
        .DB     $C2,$84,$71,$0C
        .DB     $C4,$84,$72,$0C
        .DB     $C3,$84,$73,$5f
        .DB     $C4,$84,$72,$0C
        .DB     $C2,$82,$71,$1a
        .DB     $C4,$82,$72,$18
        .DB     $C4,$82,$72,$15
        .DB     $C4,$82,$72,$18
        .DB     $ff
S24
        .DB     $C2,$84,$70,$0C,$E4
        .DB     $C2,$84,$71,$0C
        .DB     $C4,$84,$72,$0C
        .DB     $C3,$84,$73,$5f
        .DB     $C4,$84,$72,$0C
        .DB     $C2,$82,$71,$1d
        .DB     $C4,$82,$72,$1c
        .DB     $C4,$82,$72,$18
        .DB     $C4,$82,$72,$13
        .DB     $ff
S25
        .DB     $C2,$84,$70,$0C,$E4
        .DB     $C2,$84,$71,$0C
        .DB     $C4,$84,$72,$0C
        .DB     $C3,$84,$73,$5f
        .DB     $C4,$84,$72,$0C
        .DB     $C2,$82,$71,$1a
        .DB     $C4,$82,$72,$1b
        .DB     $C4,$82,$72,$1a
        .DB     $C4,$82,$72,$18
        .DB     $ff
S26
        .DB     $d3,$bf,$79,$13,$e1
        .DB     $bf,$7a,$15,$e1
        .DB     $bf,$7b,$14,$e1
        .DB     $bf,$79,$13,$e1
        .DB     $bf,$7c,$13,$e1
        .DB     $bf,$7d,$14,$e1
        .DB     $bf,$7e,$12,$e1
        .DB     $bf,$7f,$13,$e1
        .DB     $ff
S1A
        .DB     $C5
        .DB     $8f,$61,$0f,$e1
        .DB     $83,$65,$0f,$e1
        .DB     $84,$6d,$0f,$e4

        .DB     $93,$61,$16,$e1
        .DB     $83,$64,$1a,$e1
        .DB     $84,$69,$1a,$e4

        .DB     $8b,$63,$1d,$e1
        .DB     $84,$61,$22,$e4
        .DB     $83,$61,$22,$e1
        .DB     $83,$6e,$1d,$e1
        .DB     $83,$63,$1d,$e1

        .DB     $84,$63,$1f,$e4
        .DB     $84,$64,$1c,$e4
        .DB     $87,$61,$18,$e1

        .DB     $83,$67,$13,$e1
        .DB     $82,$63,$13
        .DB     $82,$64,$1c
        .DB     $82,$63,$13
        .DB     $82,$64,$10

        .DB     $8f,$61,$0f,$e1
        .DB     $83,$65,$0f,$e1
        .DB     $84,$6d,$0f,$e4

        .DB     $93,$61,$16,$e1
        .DB     $83,$64,$1a,$e1
        .DB     $84,$69,$1a,$e4
        .DB     $ff
S1B
        .DB     $c5,$8b,$63,$1d,$e1
        .DB     $84,$61,$22,$e4
        .DB     $83,$61,$22,$e1
        .DB     $83,$65,$22,$e1
        .DB     $83,$62,$26,$e1
        .DB     $83,$61,$22,$e1

        .DB     $83,$63,$1f,$e1
        .DB     $83,$61,$24,$e1
        .DB     $83,$64,$28,$e1

        .DB     $8c,$64,$28
        .DB     $cd,$82,$63,$1f
        .DB     $82,$64,$10
        .DB     $82,$61,$0c
        .DB     $82,$64,$04
        .DB     $FF
S1C
        .DB     $c5,$8b,$63,$1d,$e1
        .DB     $84,$61,$22,$e4
        .DB     $83,$61,$22,$e1
        .DB     $84,$65,$22,$e4
        .DB     $82,$62,$26,$27
        .DB     $8f,$62,$28,$e1

        .DB     $83,$6d,$24,$e1
        .DB     $88,$65,$24,$e4

        .db     $ce,$9c,$61,$24

        .db     $c6,$82,$24,$26,$28,$e2
        .db     $82,$24,$e2
        .db     $83,$24,$e1
        .db     $82,$24,$26,$28,$e2
        .db     $82,$24,$e2
        .db     $86,$2b,$e1
        .db     $81,$24,$2b,$84,$30,$e3
        .db     $cf,$86,$2b,$e1
        .db     $81,$24,$2b,$84,$30,$e3
        .db     $d0,$86,$2b,$e1
        .db     $81,$24,$2b,$84,$30,$e3
        .db     $d1,$86,$2b,$e2

        .db     $c6,$82,$29,$2b,$2d,$29
        .db     $82,$30,$2d,$2b,$29,$84,$2b,$e4
        .db     $cf,$82,$30,$2d,$2b,$29,$84,$2b,$e4
        .db     $d0,$82,$30,$2d,$2b,$29,$84,$2b,$e4
        .db     $d1,$82,$30,$2d,$2b,$29,$84,$2b,$e4
        .db     $d2,$82,$30,$2d,$2b,$29,$84,$2b,$e4

        .db     $e8,$f0,$f0,$f0
        .db     $ff
S14
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ca,$84,$31
        .DB     $cc,$84,$31
        .DB     $cb,$84,$6c,$2c
        .DB     $cc,$84,$31
        .DB     $ff
S13
        .DB     $c9,$a0,$30
        .DB     $ca,$a0,$31
        .DB     $c9,$a0,$30
        .DB     $ca,$a0,$31
        .DB     $ff
S01
        .DB     $c0,$82,$11,$13
        .DB     $18,$13,$11,$13,$18,$13,$11,$13,$18,$13,$11
        .DB     $84,$13
        .DB     $82,$0c
        .DB     $11,$13,$18,$13,$11,$13,$18,$13,$11,$13,$18,$13,$11
        .DB     $84,$13
        .DB     $82,$0c
        .DB     $11,$13,$18,$13,$11,$13,$18,$13,$11,$13,$18,$13,$11
        .DB     $84,$13
        .DB     $82,$0c
        .DB     $0f,$11,$18,$11,$0f,$11,$18
        .DB     $86,$16,$84,$15,$11,$13
        .DB     $FF
S02
        .DB     $C2,$88,$70,$0C,$F8
        .DB     $C3,$84,$73,$0C,$F0,$EC
        .DB     $C2,$88,$70,$0C,$F8
        .DB     $C3,$84,$73,$0C,$F0,$EC
        .DB     $ff
S03
        .DB     $C2,$84,$70,$0C,$E4
        .DB     $C2,$84,$71,$0C
        .DB     $C4,$84,$72,$0C
        .DB     $C3,$84,$73,$0C
        .DB     $C4,$84,$72,$0C
        .DB     $C2,$84,$71,$13
        .DB     $C4,$84,$72,$18
        .DB     $ff
S04
        .DB     $C2,$84,$70,$11,$E4
        .DB     $C2,$84,$71,$11
        .DB     $C4,$84,$72,$11
        .DB     $C3,$84,$73,$11
        .DB     $C4,$84,$72,$11
        .DB     $C2,$84,$71,$16
        .DB     $C2,$84,$72,$18
        .DB     $ff
S05
        .DB     $C2,$84,$70,$0A,$E4
        .DB     $C2,$84,$71,$0A
        .DB     $C4,$84,$72,$0A
        .DB     $C3,$84,$73,$0A
        .DB     $C4,$84,$72,$0A
        .DB     $C2,$84,$71,$11
        .DB     $C4,$84,$72,$16
        .DB     $C2,$84,$70,$07,$E4
        .DB     $C2,$84,$71,$07
        .DB     $C4,$84,$72,$07
        .DB     $C3,$84,$73,$07
        .DB     $C4,$84,$72,$07
        .DB     $C2,$84,$71,$0E
        .DB     $C4,$84,$72,$13
        .DB     $FF
S06
        .DB     $C2,$84,$70,$0C,$E4
        .DB     $C2,$84,$71,$0C
        .DB     $C4,$84,$72,$1D
        .DB     $C2,$84,$70,$1C
        .DB     $C4,$84,$72,$18
        .DB     $C2,$84,$71,$13
        .DB     $C4,$84,$72,$10
        .DB     $FF
S07
        .DB     $C2,$82,$70,$1C
        .DB     $C4,$82,$72,$1D
        .DB     $C4,$82,$72,$1C,$E2
        .DB     $C2,$84,$71,$18
        .DB     $C4,$82,$72,$16
        .DB     $C4,$82,$72,$13
        .DB     $C2,$82,$70,$11,$E2
        .DB     $C4,$84,$72,$10
        .DB     $C2,$88,$71,$10
        .DB     $FF
S08
        .DB     $C5
        .DB     $97,$66,$13,$E1
        .DB     $83,$63,$13,$E1
        .DB     $8B,$67,$13,$E1
        .DB     $84,$67,$13,$E4
        .DB     $87,$63,$13,$E1
        .DB     $84,$66,$13,$E4

        .DB     $97,$63,$13,$E1
        .DB     $83,$67,$13,$E1
        .DB     $8B,$61,$18,$E1
        .DB     $84,$61,$18,$E4
        .DB     $87,$65,$18,$E1
        .DB     $84,$64,$1C,$E4

        .DB     $83,$64,$1A,$E1
        .DB     $84,$60,$1A,$E4
        .DB     $84,$65,$16,$E4
        .DB     $84,$61,$16,$E4
        .DB     $8B,$63,$11,$E1
        .DB     $84,$66,$11,$E4
        .DB     $84,$64,$0E,$E4
        .DB     $83,$60,$0E,$E1
        .DB     $A3,$66,$0C,$E1
        .DB     $9E,$61,$0C,$E2

        .DB     $97,$66,$13,$E1
        .DB     $83,$63,$13,$E1
        .DB     $8B,$67,$13,$E1
        .DB     $84,$67,$13,$E4
        .DB     $87,$63,$13,$E1
        .DB     $84,$66,$13,$E4

        .DB     $97,$63,$13,$E1
        .DB     $83,$67,$13,$E1
        .DB     $8B,$61,$18,$E1
        .DB     $84,$61,$18,$E4
        .DB     $87,$65,$18,$E1
        .DB     $84,$64,$1C,$E4

        .DB     $83,$63,$1D,$E1
        .DB     $84,$66,$1D,$E4
        .DB     $84,$64,$1A,$E4
        .DB     $84,$61,$16,$E4
        .DB     $8B,$65,$16,$E1
        .DB     $84,$62,$1A,$E4
        .DB     $87,$69,$13,$E1
        .DB     $83,$6A,$13,$E1
        .DB     $A3,$68,$11,$E1
        .DB     $9E,$64,$10,$E2
        .DB     $FF

CLEARAUD        .DB      $00,$FE         ;EMPTY SFX
S00             .DB      $E1
SEX             .DB      $FF


DIGIWAVE        .DB     $00,$00,$00,$00,$00,$00,$00,$FF
                .DB     $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF


;*************************************************************
;*              GAMEBOY AUDIO-DRIVER VARIABLES               *
;*************************************************************

;		SHOW	;	ILLEGAL! ON PURPOSE!



;*************************************************************
;*              GAMEBOY AUDIO-DRIVER VARIABLES               *
;*************************************************************

                .ORG    $c000                   ; RESERVED FOR DRIVER
                                                ; $FF00-aantal rambytes

VOICTEST1       .DB      $00
STPINDLO1       .DB      $00
STPINDHI1       .DB      $00
SEQINDLO1       .DB      $00
SEQINDHI1       .DB      $00
AUDIONUM1       .DB      $00
STEPNUMB1       .DB      $00
SPDCOUNT1       .DB      $00
SPDCHECK1       .DB      $00
REALPLAY1       .DB      $00
NOTEINIT1       .DB      $00
REALSOUN1       .DB      $00
SFXTRANS1       .DB      $00
LENGCOPY1       .DB      $00
REALLENG1       .DB      $00
REALNOTE1       .DB      $00
LOFRQWRD1       .DB      $00
HIFRQWRD1       .DB      $00
TRANBYTE1       .DB      $00
ARPINDEX1       .DB      $00
ARPNUMBO1       .DB      $00
ARPONOTO1       .DB      $00
GLDSPEED1       .DB      $00
GLDDIREC1       .DB      $00 
GLDDELAY1       .DB      $00
DESTNOTE1       .DB      $00
VIBDELAY1       .DB      $00
VIBINDEX1       .DB      $00
AMPLITUD1       .DB      $00
AMPINDEX1       .DB      $00
FX01WORD1       .DB      $00
FX02WORD1       .DB      $00
FX03WORD1       .DB      $00
AMPLSAME1       .DB      $00
PULSVALU1       .DB      $00
PULINDEX1       .DB      $00

VOICTEST2       .DB      $00
STPINDLO2       .DB      $00
STPINDHI2       .DB      $00
SEQINDLO2       .DB      $00
SEQINDHI2       .DB      $00
AUDIONUM2       .DB      $00
STEPNUMB2       .DB      $00
SPDCOUNT2       .DB      $00
SPDCHECK2       .DB      $00
REALPLAY2       .DB      $00
NOTEINIT2       .DB      $00
REALSOUN2       .DB      $00
SFXTRANS2       .DB      $00
LENGCOPY2       .DB      $00
REALLENG2       .DB      $00
REALNOTE2       .DB      $00
LOFRQWRD2       .DB      $00
HIFRQWRD2       .DB      $00
TRANBYTE2       .DB      $00
ARPINDEX2       .DB      $00
ARPNUMBO2       .DB      $00
ARPONOTO2       .DB      $00
GLDSPEED2       .DB      $00
GLDDIREC2       .DB      $00 
GLDDELAY2       .DB      $00
DESTNOTE2       .DB      $00
VIBDELAY2       .DB      $00
VIBINDEX2       .DB      $00
AMPLITUD2       .DB      $00
AMPINDEX2       .DB      $00
FX01WORD2       .DB      $00
FX02WORD2       .DB      $00
FX03WORD2       .DB      $00
AMPLSAME2       .DB      $00
PULSVALU2       .DB      $00
PULINDEX2       .DB      $00

VOICTEST3       .DB      $00
STPINDLO3       .DB      $00
STPINDHI3       .DB      $00
SEQINDLO3       .DB      $00
SEQINDHI3       .DB      $00
AUDIONUM3       .DB      $00
STEPNUMB3       .DB      $00
SPDCOUNT3       .DB      $00
SPDCHECK3       .DB      $00
REALPLAY3       .DB      $00
NOTEINIT3       .DB      $00
REALSOUN3       .DB      $00
SFXTRANS3       .DB      $00
LENGCOPY3       .DB      $00
REALLENG3       .DB      $00
REALNOTE3       .DB      $00
LOFRQWRD3       .DB      $00
HIFRQWRD3       .DB      $00
TRANBYTE3       .DB      $00
ARPINDEX3       .DB      $00
ARPNUMBO3       .DB      $00
ARPONOTO3       .DB      $00
GLDSPEED3       .DB      $00
GLDDIREC3       .DB      $00 
GLDDELAY3       .DB      $00
DESTNOTE3       .DB      $00
VIBDELAY3       .DB      $00
VIBINDEX3       .DB      $00
AMPLITUD3       .DB      $00
AMPINDEX3       .DB      $00
FX01WORD3       .DB      $00
FX02WORD3       .DB      $00
FX03WORD3       .DB      $00
AMPLSAME3       .DB      $00

VOICTEST4       .DB      $00
STPINDLO4       .DB      $00
STPINDHI4       .DB      $00
SEQINDLO4       .DB      $00
SEQINDHI4       .DB      $00
AUDIONUM4       .DB      $00
STEPNUMB4       .DB      $00
SPDCOUNT4       .DB      $00
SPDCHECK4       .DB      $00
REALPLAY4       .DB      $00
NOTEINIT4       .DB      $00
REALSOUN4       .DB      $00
LENGCOPY4       .DB      $00
REALLENG4       .DB      $00
REALNOTE4       .DB      $00
ARPINDEX4       .DB      $00
ARPNUMBO4       .DB      $00
ARPONOTO4       .DB      $00
AMPLITUD4       .DB      $00
AMPINDEX4       .DB      $00
FX01WORD4       .DB      $00
FX03WORD4       .DB      $00
AMPLSAME4       .DB      $00


;****************************************
;*         END OF PROGRAM
;****************************************
        .ORG    10000h           ; zorgt voor opvulling tot 64kB
        .END






