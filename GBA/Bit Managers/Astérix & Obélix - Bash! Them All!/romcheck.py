"""Compare every section of the linked ELF with the ROM.
usage: python3 romcheck.py ajg_ast.elf rom.gba"""
import sys, subprocess, tempfile, os
elf, rom = sys.argv[1], open(sys.argv[2], 'rb').read()
names = {'.ajgtext': 'driver code', '.ajgrodata': 'constant tables',
         '.ajgdata1': 'song data 1', '.ajgsamples': 'samples', '.ajgdata2': 'song data 2'}
ok = True
for sec, desc in names.items():
    with tempfile.TemporaryDirectory() as t:
        f = os.path.join(t, 'x.bin')
        subprocess.check_call(['arm-none-eabi-objcopy', '-O', 'binary', '-j', sec, elf, f])
        data = open(f, 'rb').read()
        hdr = subprocess.check_output(['arm-none-eabi-objdump', '-h', elf]).decode()
        vma = [l.split() for l in hdr.splitlines() if (' ' + sec + ' ') in l][0]
        addr = int(vma[3], 16)
        off = addr - 0x08000000
        same = rom[off:off + len(data)] == data
        ok &= same
        print('%-12s %08X-%08X  %-16s %s' % (sec, addr, addr + len(data) - 1, desc,
              'identical' if same else 'DIFFERENT'))
sys.exit(0 if ok else 1)
