"""Probe sound-driver music format parser (shared by MK2 / Jelly Boy / Pagemaster).
ver: 'mk2' or 'jb' (JB and Pagemaster)."""

GATE_TABLE = [3, 6, 9, 12, 18, 24, 36, 48, 72, 96, 144, 192]


def rd_vlq(d, p):
    b = d[p]
    if b >= 0x80:
        return ((b & 0x7F) << 8) | d[p + 1], 2
    return b, 1


def parse_track(d, base, addr, ver, flags0=0x01):
    """Parse a track at cpu addr. Returns list of events (addr, size, kind, args, delta, delta_size)
    following straight-line (loops not followed). Tracks run until $FF.
    flags bit0 (velocity byte present) starts set."""
    ev = []
    p = addr
    first, n = rd_vlq(d, base + p)
    ev.append((p, n, 'start', (first,), None, None))
    p += n
    flags = flags0
    while True:
        o = base + p
        b = d[o]
        a = p
        args = ()
        if b < 0x80:
            if flags & 1:
                args = (b, d[o + 1]); p += 2; kind = 'note'
            else:
                args = (b,); p += 1; kind = 'note'
        elif b < 0x90:
            kind = 'nop'; args = (b,); p += 1
        elif b < 0xA0:
            # gate commands are followed directly by the next event (no delta)
            if b == 0x9F:
                v, n = rd_vlq(d, o + 1); args = (b, v, n); p += 1 + n
            else:
                args = (b,); p += 1
            ev.append((a, p - a, 'gate', args, None, None))
            continue
        elif b < 0xF1:
            kind = 'nop'; args = (b,); p += 1
        elif b in (0xF1, 0xF2, 0xF8, 0xF9, 0xFA, 0xFE):
            kind = {0xF1: 'mode', 0xF2: 'prio', 0xF8: 'prio', 0xF9: 'tempo2sel', 0xFA: 'loop', 0xFE: 'prog'}[b]
            args = (b, d[o + 1]); p += 2
        elif b in (0xF3, 0xF4):
            kind = 'nop'; args = (b,); p += 1
        elif b == 0xF5:
            kind = 'velon'; args = (b, d[o + 1]); p += 2; flags |= 1
        elif b == 0xF6:
            kind = 'veloff'; args = (b, d[o + 1]); p += 2; flags &= ~1
        elif b in (0xF7, 0xFC):
            v, n = rd_vlq(d, o + 1)
            kind = 'tempo2' if b == 0xF7 else 'tempo'; args = (b, v, n); p += 1 + n
        elif b == 0xFB:
            kind = 'endloop'; args = (b, d[o + 1]); p += 2
        elif b == 0xFD:
            if ver == 'mk2':
                kind = 'bend'; args = (b, d[o + 1] | d[o + 2] << 8); p += 3
            else:
                kind = 'nop'; args = (b,); p += 1
        else:  # FF
            ev.append((a, 1, 'end', (b,), None, None))
            return ev, p
        dl, n = rd_vlq(d, base + p)
        ev.append((a, p - a, kind, args, dl, n))
        p += n
