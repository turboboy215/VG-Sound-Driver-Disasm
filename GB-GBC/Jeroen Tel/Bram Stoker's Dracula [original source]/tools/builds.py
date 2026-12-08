"""Assemble the three sources and compare them with the ROMs.

    python tools\\builds.py            (all three)
    python tools\\builds.py drac|mk|rhino

Dracula: the driver part of the .zsm (MAININIT ... DIGIWAVE) is assembled at
$4000 with the variables at $C732 after applying patches_drac.py; the result is
compared with ROM bank 2 and written to dracula_bank2.bin, and the patched
source to dracula_rom.zsm.
Mortal Kombat: MUSICVAR.SUB + MUSIC.SUB at $6100, MEMB from $D87C, FMEMB from
$FFB6, with the undefined symbol D3 = $21 (see the documentation); compared
with ROM bank 2, written to mk_bank2.bin.
Rhino Rumble: the driver part of the .asm assembled at $4000 (the shipped game
uses a C port, so there is nothing to compare byte for byte); written to
rhino_src_driver.bin and used by verify.py.
"""
import os, re, sys, pickle
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import *
from jtasm import Assembler, parse_zsm, parse_tasm


def find(src, pat, start=0):
    for i in range(start, len(src)):
        if re.match(pat, src[i]):
            return i
    raise ValueError(pat)


def report(name, out, rom_bank, start, end):
    diff = [a for a in range(start, end) if out.get(a) != rom_bank[a - 0x4000]]
    print('%s: built $%04X-$%04X, %d bytes, %d differ from the ROM' % (name, start, end - 1, end - start, len(diff)))
    return not diff


def build_drac(patch=True):
    from patches_drac import PATCHES
    src = lines(DRAC_SRC)
    if patch:
        for no, old, new in sorted(PATCHES, reverse=True):
            assert old in src[no - 1], (no, src[no - 1])
            if new is None:
                del src[no - 1]
            else:
                src[no - 1] = new
        (REBUILD / 'dracula_rom.zsm').write_text('\r\n'.join(src) + '\r\n', encoding='latin-1')
    eq = src[find(src, r'MBASE'):find(src, r'\*\s+PLAY AUDIO')]
    drv = src[find(src, r'MAININIT'):find(src, r'.*EVERYTHING TILL HERE')]
    var = src[find(src, r'VOICTEST1\s'):find(src, r'\s+END\s*$')]
    text = '\n'.join(eq + ['\tORG\t#4000'] + drv + ['\tORG\t#C732'] + var)
    a = Assembler(parse_zsm(text), '#', '@')
    out = a.assemble(relax='pess')
    rom = DRAC_ROM.read_bytes()[0x8000:0xC000]
    end = max(k for k in out if k < 0x8000) + 1
    ok = report('Dracula bank 2' + ('' if patch else ' (unpatched source)'), out, rom, 0x4000, end)
    (REBUILD / 'dracula_bank2.bin').write_bytes(bytes(out[k] for k in range(0x4000, end)))
    pickle.dump((out, a.sym, a.listing), open(REBUILD / 'drac_build.pkl', 'wb'))
    return ok


def build_mk(d3='#21'):
    src = lines(MK_SRC)
    var = lines(MK_VAR)
    # 'D3' is used in the song data but not defined in MUSIC.SUB (the equate
    # is NOTE_D3). In the game it resolved to $21.
    text = '\n'.join(var + ['D3\tEQU\t' + d3, '\tORG\t#6100'] + src)
    a = Assembler(parse_zsm(text), '#', '@')
    out = a.assemble(relax=False, memb=0xD87C, fmemb=0xFFB6, autoldh=False)
    rom = MK_ROM.read_bytes()[0x8000:0xC000]
    end = max(k for k in out if k < 0x8000) + 1
    ok = report('Mortal Kombat bank 2 (D3=%s)' % d3, out, rom, 0x6100, end)
    (REBUILD / 'mk_bank2.bin').write_bytes(bytes(out[k] for k in range(0x6100, end)))
    pickle.dump((out, a.sym, a.listing), open(REBUILD / 'mk_build.pkl', 'wb'))
    return ok


def build_rhino():
    src = lines(RHINO_SRC)
    i0 = find(src, r'MBASE'); i1 = find(src, r'MAINLOOP')
    eq = [l for l in src[i0:i1] if re.search(r'\.equ', l, re.I)]
    drv = src[find(src, r'MAININIT'):find(src, r'\s+\.ORG\s+\$c000')]
    var = src[find(src, r'VOICTEST1\s'):find(src, r'\s+\.ORG\s+10000h')]
    text = '\n'.join(eq + ['\t.ORG\t$4000'] + drv + ['\t.ORG\t$C000'] + var)
    a = Assembler(parse_tasm(text), '$', '_')
    out = a.assemble(relax='pess')
    end = max(k for k in out if k < 0x8000) + 1
    print('Rhino Rumble source driver: built $4000-$%04X (%d bytes); the game uses a C port' % (end - 1, end - 0x4000))
    (REBUILD / 'rhino_src_driver.bin').write_bytes(bytes(out[k] for k in range(0x4000, end)))
    pickle.dump((out, a.sym, a.listing), open(REBUILD / 'rhino_build.pkl', 'wb'))
    return True


if __name__ == '__main__':
    which = sys.argv[1:] or ['drac', 'mk', 'rhino']
    if 'drac' in which:
        build_drac(patch=False)
        build_drac()
    if 'mk' in which:
        build_mk('NOTE_D3')
        build_mk()
    if 'rhino' in which:
        build_rhino()
