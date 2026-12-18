"""Regenerate, build and compare all thirteen games, then run the emulator checks.
python tools/run_all.py [quick]      (from the folder with the ROMs; quick = no emulator checks)"""
import sys, os, subprocess
here = os.path.dirname(os.path.abspath(__file__))
games = ['HLR', 'YC', 'CS4', 'KBB']
new = ['LRK', 'BRM', 'STK', 'GMR', 'DWM', 'HKB', 'LK2', 'MGS', 'GBH']
os.makedirs('logs', exist_ok=True)
def run(args, log):
    r = subprocess.run([sys.executable] + args, capture_output=True, text=True)
    out = ''.join(l + '\n' for l in (r.stdout + r.stderr).splitlines() if 'Warning' not in l)
    print(out, end='')
    with open(os.path.join('logs', log), 'a') as f:
        f.write(out)
for log in ('build.log',) + (() if 'quick' in sys.argv else ('verify_all.log', 'verify_mix.log', 'synth_test.log', 'sanity.log', 'songstats.log', 'verify_all_v4.log', 'verify_mix_v4.log', 'sanity_v4.log')):
    open(os.path.join('logs', log), 'w').close()
for g in games + new:
    run([os.path.join(here, 'gen_tose.py'), g, os.path.join('rgbds', f'{g}_sound.asm')], 'build.log')
    run([os.path.join(here, 'build.py'), g], 'build.log')
if 'quick' not in sys.argv:
    for g in games:
        run([os.path.join(here, 'verify_emu.py'), g, '3000'], 'verify_all.log')
        run([os.path.join(here, 'verify_emu.py'), g, 'mix', '40', '3000'], 'verify_mix.log')
    run([os.path.join(here, 'synth_test.py')], 'synth_test.log')
    run([os.path.join(here, 'sanity_check.py')], 'sanity.log')
    run([os.path.join(here, 'songstats.py')] + games, 'songstats.log')
    for g in new:
        run([os.path.join(here, 'verify_emu.py'), g, '3000'], 'verify_all_v4.log')
        run([os.path.join(here, 'verify_emu.py'), g, 'mix', '40', '3000'], 'verify_mix_v4.log')
    run([os.path.join(here, 'sanity_check.py'), 'v4'], 'sanity_v4.log')
