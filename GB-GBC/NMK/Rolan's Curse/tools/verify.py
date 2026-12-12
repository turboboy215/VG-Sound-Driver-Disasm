"""Byte-compare a bank range of the original ROM with the rebuilt file.

python verify.py original.gb rebuilt.gb BANK START END   (hex; END exclusive)
The rebuilt file is the rgblink output (bank 1 at file offset $4000).
"""
import sys


def main():
    orig, built, bank, start, end = sys.argv[1:6]
    bank, start, end = int(bank, 16), int(start, 16), int(end, 16)
    a = open(orig, 'rb').read()
    b = open(built, 'rb').read()
    oa = bank * 0x4000 + start - 0x4000
    ob = (1 if bank else 0) * 0x4000 + start - 0x4000
    bad = [i for i in range(end - start) if a[oa + i] != b[ob + i]]
    if bad:
        for i in bad[:20]:
            print(f'${start + i:04X}: original ${a[oa + i]:02X}, rebuilt ${b[ob + i]:02X}')
        print(f'FAIL: {len(bad)} of {end - start} bytes differ')
        sys.exit(1)
    print(f'OK: ${start:04X}-${end - 1:04X} of bank {bank}, {end - start} bytes identical')


if __name__ == '__main__':
    main()
