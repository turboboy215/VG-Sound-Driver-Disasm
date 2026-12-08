# Differences between 'Bram Stoker's Dracula.zsm' and the shipped ROM (bank 2).
# (line number in the original .zsm, expected text fragment, replacement or None = delete)
CH4_ENV = '''\t\tLD\tA,(AUDIONUM4)\t\t; ROM: music numbers < #13 get a decay
\t\tCP\t#26
\t\tJP\tNC,@SFXAMP4
\t\tLD\tA,(AMPLITUD4)
\t\tCP\tE
\t\tJP\tZ,@NOINITSN4
\t\tLD\t(AMPLSAME4),A
\t\tOR\t#01\t\t\t; ENVELOPE DOWN, STEP 1
\t\tLD\t(NR42),A
\t\tJP\t@TRIG4
@SFXAMP4\tLD\tA,(AMPLITUD4)'''
PATCHES = [
    (2663, 'LD\tA,(REALSOUN2)', '\t\tLD\tA,(REALSOUN3)\t\t; ROM: channel 3 reads its own sound'),
    (2690, 'JP\t@PAUSEX3', None),
    (3112, 'LD\tA,(AMPLITUD4)', CH4_ENV),
    (3118, 'LD\tA,#80', '@TRIG4\t\tLD\tA,#80'),
    (3340, 'LD\tA,(REALSOUN2)', '\t\tLD\tA,(REALSOUN4)\t\t; ROM: channel 4 reads its own sound'),
    (3424, 'jp\t@noarp04', None),
]
PATCHES += [
    (3550, 'DW \tA30,A31,A32,A33', '\t\tDW \tA30,A31,A32,A33,A34'),
    (3857, '#0F,#0E,#0D,#0C,#0B,#0A,#09,#08', '\tDB\t#0F,#0E,#0D,#0C,#0B,#0A,#09,#09'),
    (3858, '#08,#07,#07,#06,#06,#05,#05,#04', '\tDB\t#08,#07,#06,#05,#04,#03,#03,#02'),
    (3859, '#04,#03,#03,#02,#02,#01,#FE', '\tDB\t#02,#01,#01,#FE'),
    (3992, 'A34', 'A34\tDB\t#01,#00,#FF,#00'),
]
PATCHES += [
    (4064, '#00,#02,#10,#0B', '\t\tDB\t#C0,#00,#00,#0B\t;DA'),
    (5258, 'S46\tDB\t#E3,#DA,#83,#38', 'S46\tDB\t#E3,#DA,#83,#74,#38'),
]
