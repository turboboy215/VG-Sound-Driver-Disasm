#!/usr/bin/env python3
"""Assemble the Pokemon Pinball (E) sound engine disassembly and verify it.

Usage:  python build.py [path to "Pokemon Pinball (E) (M5) [C][!].gbc"]

Needs rgbasm/rgblink (RGBDS 0.9 or newer) on the PATH.
1. Every source file is assembled to build/*.o
2. Strict check: the objects are linked WITHOUT the original ROM and every
   byte they define is compared with the ROM (banks $0F-$13 must be covered
   completely).
3. The objects are linked over the original ROM (rgblink -O) to produce
   build/pinball_audio.gbc, which must be identical to the original.
"""
import hashlib
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = ['audio/bank_0f.asm', 'audio/bank_10.asm', 'audio/bank_11.asm',
           'audio/bank_12.asm', 'audio/bank_13.asm', 'audio/pikachu_pcm.asm',
           'home/audio.asm', 'ram/audio_ram.asm']
SHA1 = '24c693b8048594e2bf61ec1dc2182e75d81e532d'


def run(*args):
    print(' '.join(args))
    subprocess.run(args, check=True, cwd=HERE)


def main():
    rom = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, 'baserom.gbc')
    rom = os.path.abspath(rom)
    data = open(rom, 'rb').read()
    if hashlib.sha1(data).hexdigest() != SHA1:
        print('warning: ROM sha1 differs from Pokemon Pinball (E) (M5) [C][!]')
    os.makedirs(os.path.join(HERE, 'build'), exist_ok=True)
    objs = []
    for src in SOURCES:
        obj = 'build/' + src.replace('/', '_').replace('.asm', '.o')
        run('rgbasm', '-o', obj, src)
        objs.append(obj)
    # strict check
    run('rgblink', '-p', '0', '-m', 'build/strict.map', '-o', 'build/strict.gbc', *objs)
    run('rgblink', '-p', '255', '-o', 'build/strict_ff.gbc', *objs)
    a = open(os.path.join(HERE, 'build/strict.gbc'), 'rb').read()
    b = open(os.path.join(HERE, 'build/strict_ff.gbc'), 'rb').read()
    bad = 0
    defined = 0
    for i in range(min(len(a), len(data))):
        if a[i] == b[i]:           # byte is defined by the sources (same with both pad values)
            defined += 1
            if a[i] != data[i]:
                bad += 1
                if bad <= 10:
                    print(f'mismatch at ROM offset ${i:06x}: built ${a[i]:02x}, ROM ${data[i]:02x}')
    for bank in range(0x0f, 0x14):
        s = bank * 0x4000
        undefined = sum(1 for i in range(s, s + 0x4000) if a[i] != b[i])
        if undefined:
            print(f'bank ${bank:02x}: {undefined} bytes not defined by the sources')
            bad += 1
    print(f'{defined} bytes defined by the sources, {bad} problems')
    # overlay build
    run('rgblink', '-O', rom, '-o', 'build/pinball_audio.gbc', *objs)
    out = open(os.path.join(HERE, 'build/pinball_audio.gbc'), 'rb').read()
    same = out == data
    print('build/pinball_audio.gbc', 'matches the original ROM' if same else 'DIFFERS from the original ROM')
    sys.exit(0 if same and not bad else 1)


if __name__ == '__main__':
    main()
