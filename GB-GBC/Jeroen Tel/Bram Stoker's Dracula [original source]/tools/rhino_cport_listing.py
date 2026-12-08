"""Write rhino_cport_listing.txt: the C port in ROM bank 23 ($4000-$596E),
disassembled, with the channel-structure field names filled in."""
import os, sys, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import *
from sm83 import disasm
F = ['VOICTEST','STPINDLO','STPINDHI','SEQINDLO','SEQINDHI','AUDIONUM','STEPNUMB','SPDCOUNT','SPDCHECK','REALPLAY',
     'NOTEINIT','REALSOUN','SFXTRANS','LENGCOPY','REALLENG','REALNOTE','LOFRQWRD','HIFRQWRD','TRANBYTE','ARPINDEX',
     'ARPNUMBO','ARPONOTO','GLDSPEED','GLDDIREC','GLDDELAY','DESTNOTE','VIBDELAY','VIBINDEX','AMPLITUD','AMPINDEX',
     'FX01WORD','FX02WORD','FX03WORD','AMPLSAME','PULSVALU','PULINDEX','NR52MASK']
K = {0x7A70: '#$0025', 0x7A72: '#$00F7', 0x7A74: '#$00C0', 0x7A76: '#$00E0', 0x7A78: '#$00FD', 0x7A7A: '#$0080',
     0x7A7C: '#$00FF', 0x7A7E: '#$0000', 0x7A80: '#$0001', 0x7A82: '#$0080', 0x7A84: '#$00FF', 0x7A86: '#$00FE',
     0x7A88: '#$00F0', 0x7A8A: '#$0010'}
FUN = {0x4000: 'MAININIT', 0x4027: 'audio_init(ch*)', 0x40CA: 'AUDIOIN1(n)', 0x410B: 'AUDIOIN2(n)', 0x414C: 'AUDIOIN3(n)',
       0x418D: 'AUDIOIN4(n)', 0x41EC: 'fxplay (ch 1-3)', 0x47AE: 'audioplay (ch 1-3)', 0x5177: 'AUDIOPL1', 0x5185: 'AUDIOPL2',
       0x5193: 'AUDIOPL3', 0x51A1: 'fxplay4', 0x52DC: 'AUDIOPL4', 0x5692: 'init_all(n1,n2,n3,n4)', 0x56BA: 'play_all',
       0x56C7: 'stop_all', 0x56E0: 'save_state (unused)', 0x57C6: 'restore_state (unused)'}
rom = RHINO_ROM.read_bytes()[23 * 0x4000:24 * 0x4000]
raw = disasm(rom, 0x4000, 0x4000, 0x596F)
ins = [(int(l[:4], 16), l[5:15].strip(), re.sub(r'^.{4}: [0-9A-F ]{2,9} +', '', l).strip()) for l in raw]
out = []
i = 0
while i < len(ins):
    a, hx, t = ins[i]
    if a in FUN:
        out.append('\n; ---- %s' % FUN[a])
    seq = [x[2] for x in ins[i:i + 6]]
    if seq[:4] == ['ld a,($DB65)', 'ld d,a', 'ld a,($DB64)', 'ld e,a']:
        if len(seq) > 5 and seq[4].startswith('ld hl,$00') and seq[5] == 'add hl,de':
            off = int(seq[4][7:], 16)
            out.append('%04X        HL = &ch->%s' % (a, F[off] if off < len(F) else hex(off))); i += 6; continue
        out.append('%04X        DE = ch' % a); i += 4; continue
    m = re.search(r'\(\$(7A[0-9A-F]{2})\)', t)
    if m and int(m.group(1), 16) in K:
        t += '    ; low byte of ' + K[int(m.group(1), 16)]
    if m and int(m.group(1), 16) - 1 in K:
        t += '    ; high byte of ' + K[int(m.group(1), 16) - 1]
    out.append('%04X %-9s %s' % (a, hx, t)); i += 1
(REBUILD / 'rhino_cport_listing.txt').write_text(
    '; Rhino Rumble (U) [C][!].gbc, bank 23: C port of the Jeroen Tel driver\n'
    '; ch 1-3 use a 37-byte structure ($DBB0 ch1, $DB8B ch2, $DB66 ch3); $DB64/65 = current structure\n'
    '; ch 4 uses separate globals ($DAC8-$DAF4, every second byte; the odd bytes are the save copies)\n'
    + '\n'.join(out) + '\n')
print('wrote', REBUILD / 'rhino_cport_listing.txt', len(out), 'lines')
