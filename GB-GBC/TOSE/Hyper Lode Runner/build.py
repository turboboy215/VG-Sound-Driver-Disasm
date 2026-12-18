"""build one game's .asm and compare with the ROM: python tools/build.py GAME"""
import sys, os, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tosefmt as F
g = sys.argv[1]
cfg = F.GAMES[g]
d = 'rgbds'
r = subprocess.run(['rgbasm', '-Wall', '-o', f'{g}.o', f'{g}_sound.asm'], cwd=d, capture_output=True, text=True)
if r.returncode or r.stderr:
    print(r.stderr[:3000]); sys.exit(1)
args = ['rgblink', '-o', f'{g}.gb', f'{g}.o']
if cfg['version'] == 1:
    args.insert(1, '-t')
r = subprocess.run(args, cwd=d, capture_output=True, text=True)
if r.returncode or r.stderr:
    print(r.stderr[:3000]); sys.exit(1)
a = open(os.path.join(d, f'{g}.gb'), 'rb').read()
b = F.load(g)
sys.path.insert(0, 'tools')
from gen_tose import DRV, DRVBANK
ranges = [(DRVBANK.get(g, 1), DRV[g]['code'][0], DRV[g]['code'][1])]
ranges += [(1, t[0], t[1]) for t in DRV[g].get('extra', [])]
for line in open(os.path.join(d, f'{g}.ranges')):
    bk, lo, hi = [int(x, 16) for x in line.split()]
    ranges.append((bk, lo, hi))
tot = 0; bad = 0
for bk, lo, hi in ranges:
    for x in range(lo, hi):
        off = x if x < 0x4000 else bk * 0x4000 + x - 0x4000
        tot += 1
        if off >= len(a) or a[off] != b[off]:
            if bad < 10: print(f'diff bank {bk:02X} ${x:04X}: {a[off] if off < len(a) else None} vs {b[off]}')
            bad += 1
print(f'{g}: {tot} bytes compared, {bad} differ' + (' - byte-identical' if not bad else ''))
