"""Regenerate, assemble, link and byte-compare all four drivers.

python tools/build_all.py          (from the folder with the ROMs; needs rgbasm/rgblink on PATH)
"""
import os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
RG = os.path.join(HERE, '..', 'rgbds')
bad = 0
for g in ('DD1', 'DIG', 'DD2', 'UB'):
    asm = os.path.join(RG, g + '_sound.asm')
    subprocess.check_call([sys.executable, os.path.join(HERE, 'gen_tj.py'), g, asm])
    subprocess.check_call(['rgbasm', '-Wall', '-o', g + '.o', g + '_sound.asm'], cwd=RG)
    subprocess.check_call(['rgblink', '-o', g + '.gb', g + '.o'], cwd=RG)
    bad += subprocess.call([sys.executable, os.path.join(HERE, 'verify.py'), g])
sys.exit(1 if bad else 0)
