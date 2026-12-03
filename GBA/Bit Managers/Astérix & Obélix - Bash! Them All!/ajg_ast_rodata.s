@ ===========================================================================
@  AJG GBA sound driver -- constant tables (ROM 08077468-08077AAB)
@ ===========================================================================
	.global PeriodTable, NoiseTable, WaveVolTable, Wave_Duty50, Wave_Duty25,
	.global Wave_Duty12, SampleTable
	.section .ajgrodata, "a"

@ The code addresses PeriodTable as "PeriodTable-60" (index = note, the -30
@ note offset folded into the base), which is exactly this string.
	.global AJG_Copyright
AJG_Copyright:
	.asciz "Sound Driver & Music (C) 2001 Alberto Jose Gonzalez Pedraza"

@ GB periods (2048 - 131072/f) for notes 30-127; the driver only reads 36-107
@ (C2-B7) and uses 0x7FF outside that range.
	.global PeriodTable
PeriodTable:
	.hword 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x02C, 0x09C, 0x106, 0x16B, 0x1C9, 0x223   @ F#1-
	.hword 0x277, 0x2C6, 0x312, 0x356, 0x39B, 0x3DA, 0x416, 0x44E, 0x483, 0x4B5, 0x4E5, 0x511   @ F#2-
	.hword 0x53B, 0x563, 0x589, 0x5AC, 0x5CE, 0x5ED, 0x60A, 0x627, 0x642, 0x65B, 0x672, 0x689   @ F#3-
	.hword 0x69E, 0x6B2, 0x6C4, 0x6D6, 0x6E7, 0x6F7, 0x706, 0x714, 0x721, 0x72D, 0x739, 0x744   @ F#4-
	.hword 0x74F, 0x759, 0x762, 0x76B, 0x773, 0x77B, 0x783, 0x78A, 0x790, 0x797, 0x79D, 0x7A2   @ F#5-
	.hword 0x7A7, 0x7AC, 0x7B1, 0x7B6, 0x7BA, 0x7BE, 0x7C1, 0x7C4, 0x7C8, 0x7CB, 0x7CE, 0x7D1   @ F#6-
	.hword 0x7D4, 0x7D6, 0x7D9, 0x7DB, 0x7DD, 0x7DF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF   @ F#7-
	.hword 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF, 0x7FF   @ F#8-
	.hword 0x7FF, 0x7FF   @ F#9-

@ noise "notes": NR43 = shift << 4 | divider (8 + 13*4 entries)
	.global NoiseTable
NoiseTable:
	.byte 0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x14, 0x15, 0x16, 0x17
	.byte 0x24, 0x25, 0x26, 0x27, 0x34, 0x35, 0x36, 0x37, 0x44, 0x45, 0x46, 0x47
	.byte 0x54, 0x55, 0x56, 0x57, 0x64, 0x65, 0x66, 0x67, 0x74, 0x75, 0x76, 0x77
	.byte 0x84, 0x85, 0x86, 0x87, 0x94, 0x95, 0x96, 0x97, 0xA4, 0xA5, 0xA6, 0xA7
	.byte 0xB4, 0xB5, 0xB6, 0xB7, 0xC4, 0xC5, 0xC6, 0xC7, 0xD4, 0xD5, 0xD6, 0xD7

@ CH3 volume 0-15 -> NR32 high byte (0x20 100 %, 0x80 75 %, 0x40 50 %, 0x60 25 %)
	.global WaveVolTable
WaveVolTable:
	.byte 0x00, 0x60, 0x60, 0x60, 0x60, 0x40, 0x40, 0x40, 0x40, 0x80, 0x80, 0x80, 0x80, 0x20, 0x20, 0x20

@ built-in CH3 waves for D0-D3 on the wave channel: two pulse cycles per wave,
@ so they sound at the same pitch as SQ1/SQ2
	.global Wave_Duty50
Wave_Duty50:
	.byte 0xFF, 0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00
	.global Wave_Duty25
Wave_Duty25:
	.byte 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
	.global Wave_Duty12
Wave_Duty12:
	.byte 0x00, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00

@ 153 samples {header, Timer reload}; entries 0-48 for sfx, songs use the
@ table from entry 49 (SampleTable_Music).  0xFC00 = 16384 Hz.
	.global SampleTable
SampleTable:
	.word Smp_80F6DF4, 0xFC00   @   0             16384.0 Hz
	.word Smp_80F7BD4, 0xFC00   @   1             16384.0 Hz
	.word Smp_80F9D14, 0xFC00   @   2             16384.0 Hz
	.word Smp_80FA8E4, 0xFC00   @   3             16384.0 Hz
	.word Smp_80FB5F4, 0xFC00   @   4             16384.0 Hz
	.word Smp_80FC284, 0xFC00   @   5             16384.0 Hz
	.word Smp_80FC284, 0xF82F   @   6              8384.4 Hz
	.word Smp_80FCAC4, 0xFC00   @   7             16384.0 Hz
	.word Smp_80FDC24, 0xFC00   @   8             16384.0 Hz
	.word Smp_80FFAB4, 0xFC00   @   9             16384.0 Hz
	.word Smp_80FFAB4, 0xFD85   @  10             26420.8 Hz
	.word Smp_8100774, 0xFC00   @  11             16384.0 Hz
	.word Smp_8100AC4, 0xFC00   @  12             16384.0 Hz
	.word Smp_8102C34, 0xFC00   @  13             16384.0 Hz
	.word Smp_8103224, 0xFC00   @  14             16384.0 Hz
	.word Smp_8103224, 0xFA3F   @  15             11389.8 Hz
	.word Smp_8103974, 0xFC00   @  16             16384.0 Hz
	.word Smp_8106F84, 0xFC00   @  17             16384.0 Hz
	.word Smp_8108E04, 0xFC00   @  18             16384.0 Hz
	.word Smp_8111A24, 0xFC00   @  19             16384.0 Hz
	.word Smp_8113694, 0xFC00   @  20             16384.0 Hz
	.word Smp_8114944, 0xFC00   @  21             16384.0 Hz
	.word Smp_81165D4, 0xFC00   @  22             16384.0 Hz
	.word Smp_8118694, 0xFC00   @  23             16384.0 Hz
	.word Smp_80F6DF4, 0xFD85   @  24             26420.8 Hz
	.word Smp_811BBA4, 0xFC00   @  25             16384.0 Hz
	.word Smp_811C474, 0xFCF0   @  26             21399.5 Hz
	.word Smp_811D344, 0xFCF0   @  27             21399.5 Hz
	.word Smp_811E984, 0xFCF0   @  28             21399.5 Hz
	.word Smp_8120974, 0xFD50   @  29             24385.5 Hz
	.word Smp_8120974, 0xFC00   @  30             16384.0 Hz
	.word Smp_8122314, 0xFC00   @  31             16384.0 Hz
	.word Smp_8123384, 0xFC00   @  32             16384.0 Hz
	.word Smp_811FB34, 0xFC00   @  33             16384.0 Hz
	.word Smp_8124064, 0xFC00   @  34             16384.0 Hz
	.word Smp_812A3A4, 0xFC00   @  35             16384.0 Hz
	.word Smp_8130884, 0xFC00   @  36             16384.0 Hz
	.word Smp_8135DB4, 0xFC9F   @  37             19395.6 Hz
	.word Smp_8136834, 0xFC9F   @  38             19395.6 Hz
	.word Smp_8138BD4, 0xFC00   @  39             16384.0 Hz
	.word Smp_813A8D4, 0xFCC9   @  40             20385.4 Hz
	.word Smp_813C6A4, 0xFC00   @  41             16384.0 Hz
	.word Smp_81417F4, 0xFC00   @  42             16384.0 Hz
	.word Smp_814C394, 0xFC70   @  43             18396.1 Hz
	.word Smp_814C394, 0xFCA3   @  44             19485.7 Hz
	.word Smp_814C394, 0xFCD4   @  45             20661.6 Hz
	.word Smp_814C394, 0xFD01   @  46             21873.8 Hz
	.word Smp_814C394, 0xFD2C   @  47             23173.0 Hz
	.word Smp_814C394, 0xFD55   @  48             24564.0 Hz
	.word Smp_8148CA4, 0xFC00   @  49 (music   1) 16384.0 Hz
	.word Smp_8148CA4, 0xFCF0   @  50 (music   2) 21399.5 Hz
	.word Smp_8148CA4, 0xF5BC   @  51 (music   3)  6384.0 Hz
	.word Smp_81493E4, 0xFC00   @  52 (music   4) 16384.0 Hz
	.word Smp_8149CB4, 0xFC00   @  53 (music   5) 16384.0 Hz
	.word Smp_814E6E4, 0xFC00   @  54 (music   6) 16384.0 Hz
	.word Smp_814EEF4, 0xFC00   @  55 (music   7) 16384.0 Hz
	.word Smp_814FF04, 0xFC00   @  56 (music   8) 16384.0 Hz
	.word Smp_814FF04, 0xFAB6   @  57 (music   9) 12390.9 Hz
	.word Smp_81521D4, 0xFC00   @  58 (music  10) 16384.0 Hz
	.word Smp_81529D4, 0xFC00   @  59 (music  11) 16384.0 Hz
	.word Smp_81529D4, 0xF2E5   @  60 (music  12)  5000.7 Hz
	.word Smp_8158F94, 0xFCF0   @  61 (music  13) 21399.5 Hz
	.word Smp_81503B4, 0xF800   @  62 (music  14)  8192.0 Hz
	.word Smp_81503B4, 0xF9A7   @  63 (music  15) 10324.4 Hz
	.word Smp_81503B4, 0xFAAA   @  64 (music  16) 12282.0 Hz
	.word Smp_81503B4, 0xFAF6   @  65 (music  17) 13005.6 Hz
	.word Smp_81503B4, 0xFB3F   @  66 (music  18) 13785.7 Hz
	.word Smp_81503B4, 0xFB83   @  67 (music  19) 14601.6 Hz
	.word Smp_81503B4, 0xFBC4   @  68 (music  20) 15477.1 Hz
	.word Smp_81503B4, 0xFC00   @  69 (music  21) 16384.0 Hz
	.word Smp_81503B4, 0xFC3A   @  70 (music  22) 17367.7 Hz
	.word Smp_81503B4, 0xFC70   @  71 (music  23) 18396.1 Hz
	.word Smp_81503B4, 0xFCA3   @  72 (music  24) 19485.7 Hz
	.word Smp_81503B4, 0xFCD4   @  73 (music  25) 20661.6 Hz
	.word Smp_81503B4, 0xFD2C   @  74 (music  26) 23173.0 Hz
	.word Smp_81503B4, 0xFD01   @  75 (music  27) 21873.8 Hz
	.word Smp_81503B4, 0xFD55   @  76 (music  28) 24564.0 Hz
	.word Smp_81503B4, 0xFD7B   @  77 (music  29) 26011.2 Hz
	.word Smp_81503B4, 0xFDA0   @  78 (music  30) 27594.1 Hz
	.word Smp_81503B4, 0xFDE2   @  79 (music  31) 30954.3 Hz
	.word Smp_81503B4, 0xFE00   @  80 (music  32) 32768.0 Hz
	.word Smp_8153C64, 0xF67C   @  81 (music  33)  6887.2 Hz
	.word Smp_8153C64, 0xF34C   @  82 (music  34)  5159.0 Hz
	.word Smp_8153C64, 0xF403   @  83 (music  35)  5466.7 Hz
	.word Smp_8153C64, 0xF551   @  84 (music  36)  6134.3 Hz
	.word Smp_8153C64, 0xF786   @  85 (music  37)  7731.4 Hz
	.word Smp_8153C64, 0xF800   @  86 (music  38)  8192.0 Hz
	.word Smp_8153C64, 0xF873   @  87 (music  39)  8679.4 Hz
	.word Smp_8153C64, 0xF8DF   @  88 (music  40)  9193.0 Hz
	.word Smp_8153C64, 0xF946   @  89 (music  41)  9742.9 Hz
	.word Smp_8153C64, 0xF9A6   @  90 (music  42) 10318.1 Hz
	.word Smp_8153C64, 0xFA02   @  91 (music  43) 10936.9 Hz
	.word Smp_8153C64, 0xFA58   @  92 (music  44) 11586.5 Hz
	.word Smp_8153C64, 0xFAA9   @  93 (music  45) 12273.0 Hz
	.word Smp_8153C64, 0xFAF6   @  94 (music  46) 13005.6 Hz
	.word Smp_8153C64, 0xFB3F   @  95 (music  47) 13785.7 Hz
	.word Smp_8153C64, 0xFB83   @  96 (music  48) 14601.6 Hz
	.word Smp_8153C64, 0xFBC3   @  97 (music  49) 15462.9 Hz
	.word Smp_8153C64, 0xFC00   @  98 (music  50) 16384.0 Hz
	.word Smp_8153C64, 0xFC3A   @  99 (music  51) 17367.7 Hz
	.word Smp_8153C64, 0xFC70   @ 100 (music  52) 18396.1 Hz
	.word Smp_8153C64, 0xFCD4   @ 101 (music  53) 20661.6 Hz
	.word Smp_8153C64, 0xFDA0   @ 102 (music  54) 27594.1 Hz
	.word Smp_8153C64, 0xFD01   @ 103 (music  55) 21873.8 Hz
	.word Smp_8153C64, 0xFD2C   @ 104 (music  56) 23173.0 Hz
	.word Smp_8154F74, 0xFB83   @ 105 (music  57) 14601.6 Hz
	.word Smp_8154F74, 0xFBC4   @ 106 (music  58) 15477.1 Hz
	.word Smp_8154F74, 0xFC00   @ 107 (music  59) 16384.0 Hz
	.word Smp_8154F74, 0xFC3A   @ 108 (music  60) 17367.7 Hz
	.word Smp_8154F74, 0xFC70   @ 109 (music  61) 18396.1 Hz
	.word Smp_8154F74, 0xFCA3   @ 110 (music  62) 19485.7 Hz
	.word Smp_8154F74, 0xFCD4   @ 111 (music  63) 20661.6 Hz
	.word Smp_8154F74, 0xFD55   @ 112 (music  64) 24564.0 Hz
	.word Smp_8154F74, 0xFD7B   @ 113 (music  65) 26011.2 Hz
	.word Smp_8154F74, 0xFD01   @ 114 (music  66) 21873.8 Hz
	.word Smp_8154F74, 0xFD2C   @ 115 (music  67) 23173.0 Hz
	.word Smp_8154F74, 0xFDA0   @ 116 (music  68) 27594.1 Hz
	.word Smp_8154F74, 0xFDC2   @ 117 (music  69) 29228.6 Hz
	.word Smp_8154F74, 0xFE00   @ 118 (music  70) 32768.0 Hz
	.word Smp_8154F74, 0xFEAB   @ 119 (music  71) 49200.0 Hz
	.word Smp_8156D34, 0xF5EC   @ 120 (music  72)  6502.8 Hz
	.word Smp_8156D34, 0xF706   @ 121 (music  73)  7300.8 Hz
	.word Smp_8156D34, 0xF800   @ 122 (music  74)  8192.0 Hz
	.word Smp_8156D34, 0xF873   @ 123 (music  75)  8679.4 Hz
	.word Smp_8156D34, 0xF8E0   @ 124 (music  76)  9198.0 Hz
	.word Smp_8156D34, 0xF946   @ 125 (music  77)  9742.9 Hz
	.word Smp_8156D34, 0xF9A7   @ 126 (music  78) 10324.4 Hz
	.word Smp_8156D34, 0xFA02   @ 127 (music  79) 10936.9 Hz
	.word Smp_8156D34, 0xFA58   @ 128 (music  80) 11586.5 Hz
	.word Smp_8156D34, 0xFAAA   @ 129 (music  81) 12282.0 Hz
	.word Smp_8156D34, 0xFAF6   @ 130 (music  82) 13005.6 Hz
	.word Smp_8156D34, 0xFB3F   @ 131 (music  83) 13785.7 Hz
	.word Smp_8156D34, 0xFB83   @ 132 (music  84) 14601.6 Hz
	.word Smp_8156D34, 0xFBC4   @ 133 (music  85) 15477.1 Hz
	.word Smp_8156D34, 0xFC00   @ 134 (music  86) 16384.0 Hz
	.word Smp_8156D34, 0xFC3A   @ 135 (music  87) 17367.7 Hz
	.word Smp_8156D34, 0xFC70   @ 136 (music  88) 18396.1 Hz
	.word Smp_8156D34, 0xFCA3   @ 137 (music  89) 19485.7 Hz
	.word Smp_8156D34, 0xFD01   @ 138 (music  90) 21873.8 Hz
	.word Smp_8156D34, 0xFD2C   @ 139 (music  91) 23173.0 Hz
	.word Smp_814C394, 0xF551   @ 140 (music  92)  6134.3 Hz
	.word Smp_814C394, 0xF67B   @ 141 (music  93)  6884.4 Hz
	.word Smp_814C394, 0xF786   @ 142 (music  94)  7731.4 Hz
	.word Smp_814C394, 0xF7FF   @ 143 (music  95)  8188.0 Hz
	.word Smp_814C394, 0xF8DF   @ 144 (music  96)  9193.0 Hz
	.word Smp_814C394, 0xF945   @ 145 (music  97)  9737.2 Hz
	.word Smp_814C394, 0xF9A6   @ 146 (music  98) 10318.1 Hz
	.word Smp_814C394, 0xFA02   @ 147 (music  99) 10936.9 Hz
	.word Smp_814C394, 0xFA58   @ 148 (music 100) 11586.5 Hz
	.word Smp_814C394, 0xFAA9   @ 149 (music 101) 12273.0 Hz
	.word Smp_814C394, 0xFB3E   @ 150 (music 102) 13774.4 Hz
	.word Smp_814C394, 0xFBC3   @ 151 (music 103) 15462.9 Hz
	.word Smp_814C394, 0xFC00   @ 152 (music 104) 16384.0 Hz
