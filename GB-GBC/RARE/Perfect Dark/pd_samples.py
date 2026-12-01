#!/usr/bin/env python3
"""Perfect Dark (GBC) PCM sample extractor.

Usage: python3 pd_samples.py "Perfect Dark (U) (M5) [C][!].gbc" outdir

Writes stream_NN.wav (the compressed samples, TblPcmStream at $0C:5920; 15,888 Hz,
since the game runs in double speed and the timer runs twice as fast) and
raw_NN.wav (the uncompressed samples, TblPcmRaw at $54:7E30; 4,599 Hz, set by the LCD
and so not affected by the CPU speed) as 8-bit mono WAV.
NR50 levels 0-7 are written as 8-bit values 16 + 32 * level (centred, no DC removal).
"""
import sys, struct, wave

def wav(path, rate, levels):
    w = wave.open(path, 'wb')
    w.setnchannels(1); w.setsampwidth(1); w.setframerate(rate)
    w.writeframes(bytes(16 + 32 * v for v in levels))
    w.close()

class Reader:
    """ROM reader that moves to the next bank at $8000, like the decoder."""
    def __init__(self, rom, bank, addr):
        self.rom, self.bank, self.addr = rom, bank, addr
    def byte(self):
        v = self.rom[self.bank * 0x4000 + (self.addr - 0x4000)]
        self.addr += 1
        if self.addr & 0x8000:
            self.addr = 0x4000
            self.bank += 1
        return v

def decode_stream(rom, bank, addr):
    """Returns (rate, NR50 levels, bytes read)."""
    r = Reader(rom, bank, addr)
    h = [r.byte() for _ in range(4)]
    pages = (h[1] | h[2] << 8) - 6
    rate = 524288 / (256 - h[3])   # timer clock 262144 Hz x 2: the game runs in CGB double speed
    out = []
    bits = 0; byte = 0
    def get3():
        nonlocal bits, byte
        v = 0
        for _ in range(3):
            if bits == 0:
                byte = r.byte(); bits = 8
            v = v << 1 | (byte >> 7)
            byte = (byte << 1) & 0xFF
            bits -= 1
        return v
    last = 0
    total = 256 * (pages + 1)    # the first page is decoded by PcmStart itself
    while len(out) < total:
        v = get3()
        if v:
            last = v; out.append(v)
        else:
            out.extend([last] * (get3() + 3))
    start = bank * 0x4000 + addr
    used = (r.bank * 0x4000 + r.addr) - start
    return rate, out[:total], used, h

def main():
    rom = open(sys.argv[1], 'rb').read()
    od = sys.argv[2]
    rows = []
    for i in range(69):
        e = 0x0C * 0x4000 + 0x1920 + 3 * i
        b, a = rom[e], rom[e + 1] | rom[e + 2] << 8
        rate, lv, used, h = decode_stream(rom, b, a)
        wav('%s/stream_%02d.wav' % (od, i), int(round(rate)), lv)
        rows.append(('stream', i, b, a, len(lv), rate, used, h))
    for i in range(116):
        e = 0x54 * 0x4000 + 0x3E30 + 4 * i
        b, a, n = rom[e], rom[e + 1] | rom[e + 2] << 8, rom[e + 3]
        if not n:
            continue
        r = Reader(rom, b, a)
        data = [r.byte() for _ in range(77 * n)]
        wav('%s/raw_%03d.wav' % (od, i), 4599, [x & 7 for x in data])
        rows.append(('raw', i, b, a, 77 * n, 4599, 77 * n, [x for x in data[:4]]))
    for row in rows:
        print('%-6s %3d %02X:%04X samples=%6d rate=%5.0f bytes=%6d %s' % (row[0], row[1], row[2], row[3], row[4], row[5], row[6], row[7]))

if __name__ == '__main__':
    main()
