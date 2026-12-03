"""The Smurfs: The Revenge of the Smurfs -- find the AJG driver in the five mini-game
(multiboot) images and list their sound effects, matched against Asterix's.
usage: python3 smurfs_sfx.py <smurfs rom> <asterix rom>   (prints the section of the data dump)"""
import sys, os, re, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ajgdata import Walker

d = open(sys.argv[1], 'rb').read()
a = open(sys.argv[2], 'rb').read()
# image table in the main game: (rom pointer, size) x 5 at 080A7E58
IMGS = [struct.unpack_from('<II', d, 0xA7E58 + 8 * i) for i in range(5)]
TICK = ('NOTE', 'WAIT', 'REST', 'DRUM', 'NOTE_SEQ1', 'NOTE_SEQ2', 'NOTE_SEQ3', 'WAIT_CE')

def ticks(W, x):
    t = ln = 0
    for e in W.events[x]:
        if e[2] == 'LEN': ln = e[3]
        elif e[2] == 'LENGTH': ln = e[3][0]
        elif e[2] in TICK: t += ln
    return t

# Asterix PSG sfx (SfxTable 0815A1FC, 65 x 12; handlers 08075E6D = SQ1, 08075E8D = WAVE)
WA = Walker(a); ast = {}
for i in range(65):
    f, x = struct.unpack_from('<II', a, 0x15A1FC + 12 * i)
    if f in (0x08075E6D, 0x08075E8D):
        e = WA.tone_stream(x, {}); ast[i] = a[x - 0x08000000:e - 0x08000000]

out = ['', 'The Smurfs: The Revenge of the Smurfs -- mini-game images', '=' * 86]
first = None
for k, (rom, size) in enumerate(IMGS):
    buf = d[rom - 0x08000000:rom - 0x08000000 + size]
    # Snd_PlaySfx dispatcher: push {lr}; cmp r0,#N; bhi; ldr r2,=SfxTable; lsls r1,r0,#1; ...
    m = re.search(rb'\x00\xb5(.)\x28.\xd8.\x4a\x41\x00\x09\x18\x89\x00', buf, re.S)
    o, n = m.start(), m.group(1)[0]
    h = struct.unpack_from('<H', buf, o + 6)[0]
    tab = struct.unpack_from('<I', buf, ((o + 10) & ~3) + ((h & 0xFF) << 2))[0]
    ents = [struct.unpack_from('<III', buf, tab - 0x02000000 + 12 * i) for i in range(n + 1)]
    hs = sorted(set(e[0] for e in ents))
    W = Walker(buf, 0x02000000)
    st = hs[3] & ~1     # noise starter: its literal pool holds the drum table
    drum = [v for v in (struct.unpack_from('<I', buf, q)[0] for q in range(st - 0x02000000, st - 0x02000000 + 0x40, 4))
            if 0x02008000 <= v < 0x02040000][0]
    kinds = {hs[0]: ('tone', 'SQ1 (slot 0)'), hs[1]: ('tone', 'SQ2 (slot 1)'),
             hs[2]: ('tone', 'WAVE (slot 2)'), hs[3]: ('noise', 'NOISE (slot 6)')}
    rows = []
    for i, (f, x, y) in enumerate(ents):
        kind, hw = kinds[f]
        e = (W.tone_stream if kind == 'tone' else W.noise_stream)(x, {'drum': drum})
        s = buf[x - 0x02000000:e - 0x02000000]
        mt = [j for j, v in ast.items() if v == s]
        rows.append((hw, x, e - x, ticks(W, x), s, ('= %d' % mt[0]) if mt else 'new'))
    out.append('image %d: ROM %08X, %X bytes, PlaySfx dispatcher %08X, SfxTable %08X (%d), drum table %08X'
               % (k + 1, rom, size, 0x02000000 + o, tab, n + 1, drum))
    if first is None:
        first = rows
        out.append(' n  starter          stream    bytes  ticks  Asterix sfx')
        for i, r in enumerate(rows):
            out.append('%2d  %-15s  %08X  %4d  %5d  %s' % (i, r[0], r[1], r[2], r[3], r[5]))
    else:
        same = sum(1 for p, q in zip(first, rows) if p[4] == q[4] and p[0] == q[0])
        out.append('   effects identical to image 1: %d/%d' % (same, len(rows)))
print('\n'.join(out))
