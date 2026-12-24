"""Assemble the disassembly and compare it with the ROM.
  python tools/build.py          driver + data (byte for byte) and all music event files
Needs rgbasm/rgblink (RGBDS 0.9.x) on the PATH. Writes logs/build.log."""
import os, sys, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tkfmt import ROOT, Rom, load_rom, songs, parse_channel
from lzenc import block_tokens

RG = os.path.join(ROOT, 'rgbds')
BUILD = os.path.join(ROOT, 'build')


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode or r.stderr.strip():
        print(' '.join(cmd)); print(r.stdout); print(r.stderr)
    if r.returncode: raise SystemExit(1)


def main():
    os.makedirs(os.path.join(BUILD, 'music'), exist_ok=True)
    rom = Rom(load_rom())
    log = []
    o = os.path.join(BUILD, 'DKP.o'); g = os.path.join(BUILD, 'DKP.gb')
    run(['rgbasm', '-Wall', '-I', RG, '-o', o, os.path.join(RG, 'DKP_sound.asm')])
    run(['rgblink', '-n', os.path.join(BUILD, 'DKP.sym'), '-o', g, o])
    out = open(g, 'rb').read()
    total = 0; bad = 0
    for line in open(os.path.join(RG, 'DKP.ranges')):
        if not line.strip(): continue
        bk, s, e = (int(x, 16) for x in line.split())
        base = 0 if bk == 0 else bk * 0x4000 - 0x4000
        a, b = base + s, base + e
        n = sum(1 for i in range(a, b) if i >= len(out) or out[i] != rom.d[i])
        total += b - a; bad += n
        log.append('bank $%02X $%04X-$%04X: %d bytes, %d differ' % (bk, s, e - 1, b - a, n))
    log.append('driver and data: %d bytes compared, %d differ' % (total, bad))
    # music event files
    items = [(i, bk, h, 'song%02d' % i) for i, (bk, h) in enumerate(songs(rom))] + [(47, 0x20, 0x5486, 'unusedsong20')]
    mbad = 0; mbytes = 0
    for i, bk, h, name in items:
        src = os.path.join(RG, 'music', name + '.asm')
        mo = os.path.join(BUILD, 'music', name + '.o'); mb = os.path.join(BUILD, 'music', name + '.bin')
        run(['rgbasm', '-Wall', '-I', RG, '-o', mo, src])
        run(['rgblink', '-x', '-o', mb, mo])
        got = open(mb, 'rb').read()
        want = bytearray()
        for c in range(4):
            bl, _ = parse_channel(rom, bk, 0x4000 + rom.w(bk, h + 2 + 2 * c), c)
            for b in bl:
                want += bytes(block_tokens(rom, bk, b['addr'])[2])
        mbytes += len(want)
        if bytes(want) != got:
            mbad += 1; log.append('%s: DIFFERS (%d vs %d bytes)' % (name, len(got), len(want)))
    log.append('music event files: %d files, %d decompressed bytes, %d differ' % (len(items), mbytes, mbad))
    for l in log: print(l)
    os.makedirs(os.path.join(ROOT, 'logs'), exist_ok=True)
    open(os.path.join(ROOT, 'logs', 'build.log'), 'w').write('\n'.join(log) + '\n')
    return bad + mbad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
