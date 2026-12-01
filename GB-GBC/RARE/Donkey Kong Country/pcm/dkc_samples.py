#!/usr/bin/env python3
"""Donkey Kong Country (GBC) raw PCM sample extractor.

Usage: python3 dkc_samples.py "Donkey Kong Country (UE) (M5) [C][!].gbc" outdir

TblRawPcm ($52:41C2) has 11 entries: bank, address, length in frames. The STAT ISR
writes one byte to NR50 on every other line, 77 bytes per frame (about 4599 Hz).
Each byte holds the same 3-bit level in both nibbles; the WAVs use 16 + 32 * level.
The player never changes bank inside a sample.
"""
import sys, wave

def main():
    rom = open(sys.argv[1], 'rb').read()
    od = sys.argv[2]
    for i in range(11):
        e = 0x52 * 0x4000 + 0x01C2 + 4 * i
        b, a, n = rom[e], rom[e + 1] | rom[e + 2] << 8, rom[e + 3]
        o = b * 0x4000 + (a - 0x4000)
        data = rom[o:o + 77 * n]
        w = wave.open('%s/raw_%02d.wav' % (od, i), 'wb')
        w.setnchannels(1); w.setsampwidth(1); w.setframerate(4599)
        w.writeframes(bytes(16 + 32 * (x & 7) for x in data))
        w.close()
        print('raw %2d %02X:%04X frames=%3d bytes=%5d' % (i, b, a, n, len(data)))

if __name__ == '__main__':
    main()
