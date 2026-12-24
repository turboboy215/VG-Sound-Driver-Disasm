"""LZ format of the Takamoto driver's music blocks.
  python tools/lz.py d <rom> <bank hex> <block addr hex> out.bin    decompress one block
  python tools/lz.py c in.bin out.lz                                compress (block data incl. the $03 byte)
The compressor is an Okumura-style LZSS (N=32, F=9, position 0 unused); it reproduces 126 of the 212
original blocks byte for byte, and every block it writes decodes correctly."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import okumura2
from lzenc import encode_tokens, block_tokens
from tkfmt import Rom


def compress(data):
    toks = okumura2.encode(list(data))
    return encode_tokens(toks, 3)


def decompress_bytes(comp):
    """decode a compressed block (starting with the $03 byte) fully, as the driver would."""
    class R:  # minimal rom stand-in: bank 1, data at $4000
        def __init__(s, d): s.d = d
        def b(s, bank, a): return s.d[a - 0x4000] if 0 <= a - 0x4000 < len(s.d) else 0
        def w(s, bank, a): return s.b(bank, a) | s.b(bank, a + 1) << 8
    hdr = bytes([0, 0, len(comp) & 0xFF, len(comp) >> 8])
    return block_tokens(R(hdr + bytes(comp) + b'\0\0'), 1, 0x4000)[2]


if __name__ == '__main__':
    if sys.argv[1] == 'c':
        d = open(sys.argv[2], 'rb').read()
        open(sys.argv[3], 'wb').write(compress(d))
    elif sys.argv[1] == 'd':
        rom = Rom(open(sys.argv[2], 'rb').read())
        out = block_tokens(rom, int(sys.argv[3], 16), int(sys.argv[4], 16))[2]
        open(sys.argv[5], 'wb').write(bytes(out))
