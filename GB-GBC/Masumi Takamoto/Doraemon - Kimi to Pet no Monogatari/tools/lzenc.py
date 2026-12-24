"""Re-encoder for the driver's LZ format, to test what the original compressor did."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tkfmt import *


def block_tokens(rom, bank, addr):
    """Decode a whole block (tokens up to the last full token before the padding)."""
    ln = rom.w(bank, addr + 2)
    end = addr + 4 + ln
    br = BitReader(rom, bank, addr + 4)
    hdr = br.read8()
    # total bits available
    toks = []
    ring = [0] * 32; W = 0; data = []
    nbits_total = (ln - 1) * 8
    used = 0
    def pos():
        # bits consumed from start of data (after header byte)
        F = br.F
        if F == 0: k = 8
        else: k = (F & -F).bit_length() - 1  # sentinel pos: remaining bits = 7-k
        rem = 0 if F == 0 else 7 - k
        return (br.ptr - (addr + 5)) * 8 - rem
    while True:
        p0 = pos()
        if nbits_total - p0 < 9: break
        save = (br.ptr, br.F)
        f = br.bit()
        if f:
            v = br.read8()
            toks.append(('lit', v)); ring[W] = v; W = (W + 1) & 31; data.append(v)
        else:
            off = br.bits(5); l = br.bits(3)
            if off == 0 and l == 0 and all(rom.b(bank, a) == 0 for a in range(save[0], end)) and (save[1] & 0x7F) == 0 or (off==0 and l==0 and pos() > nbits_total - 6 - 9):
                br.ptr, br.F = save
                break
            toks.append(('copy', off, l))
            p = (off - 1) & 0xFF
            for _ in range(l + 2):
                v = ring[p] if p < 32 else None
                ring[W] = v; W = (W + 1) & 31; data.append(v); p = (p + 1) & 31
    return hdr, toks, data, pos()


class BitWriter:
    def __init__(self):
        self.out = bytearray(); self.acc = 0; self.n = 0; self.bits = 0
    def put(self, v, n):
        for i in range(n - 1, -1, -1):
            self.acc = (self.acc << 1) | ((v >> i) & 1); self.n += 1; self.bits += 1
            if self.n == 8:
                self.out.append(self.acc); self.acc = 0; self.n = 0
    def finish(self):
        total = (self.bits + 13) // 8
        if self.n:
            self.out.append((self.acc << (8 - self.n)) & 0xFF); self.acc = 0; self.n = 0
        while len(self.out) < total: self.out.append(0)
        return bytes(self.out)


def encode_tokens(toks, hdr=3):
    bw = BitWriter()
    for t in toks:
        if t[0] == 'lit':
            bw.put(1, 1); bw.put(t[1], 8)
        else:
            bw.put(0, 1); bw.put(t[1], 5); bw.put(t[2], 3)
    return bytes([hdr]) + bw.finish()


def _mlen(ring, W, p, data, i, maxl=9):
    r = list(ring); w = W; q = p; L = 0
    while L < maxl and i + L < len(data):
        v = r[q]
        if v != data[i + L]: break
        r[w] = v; w = (w + 1) & 31; q = (q + 1) & 31; L += 1
    return L


def compress(data, order=None):
    """Greedy: longest match (2..9); ties -> rule. Source index p = off - 1 (off 0 = index 31 is never used)."""
    ring = [0] * 32; W = 0; i = 0; toks = []
    while i < len(data):
        best = 1; bq = None
        cands = order(W) if order else range(31)
        for q in cands:
            L = _mlen(ring, W, q, data, i)
            if L > best:
                best = L; bq = q
        if best >= 2:
            toks.append(('copy', (bq + 1) & 31, best - 2))
            for _ in range(best):
                ring[W] = ring[bq]; W = (W + 1) & 31; bq = (bq + 1) & 31
            i += best
        else:
            toks.append(('lit', data[i])); ring[W] = data[i]; W = (W + 1) & 31; i += 1
    return toks
