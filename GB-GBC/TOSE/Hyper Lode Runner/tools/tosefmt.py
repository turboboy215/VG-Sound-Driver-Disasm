"""TOSE Game Boy sound driver: per-game layout and data parsers.

Versions:
  1  Hyper Lode Runner        21-byte slots, 8-bit step, linear period table, RAM tables
  2  Yoshi's Cookie           25-byte slots, 16-bit step, octave period table, wave select
  2b Crayon Shin-chan 4       version 2 + banked header table + music pause flag
  3  Kirby's Block Ball       version 2 + fractional speed, wave commands, NRx2 compare, rests keep NR51
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))

GAMES = {
    'HLR': dict(
        rom="Hyper Lode Runner (JU) (V1.1) [!].gb", title="Hyper Lode Runner",
        version=1, slot_size=21, step16=False,
        code=(0x3DCF, 0x4215),           # driver code (spans $3FFF/$4000; 32 KB ROM, no MBC)
        tables_end=0x43DD,
        data_banks=[(1, 0x43DD, None)],  # (bank, header table, end) bank 1 = flat 32 KB
        ram=0xDD00, hram=0xFFE8,
    ),
    'YC': dict(
        rom="Yoshi's Cookie (U) [!].gb", title="Yoshi's Cookie",
        version=2, slot_size=25, step16=True,
        code=(0x2E15, 0x35D3),
        data_banks=[(3, 0x4001, None)],
        ram=0xDD00, hram=0xFFE6,
    ),
    'CS4': dict(
        rom="Crayon Shin-Chan 4 (J) [S].gb", title="Crayon Shin-chan 4",
        version=2, slot_size=25, step16=True, banked_play=7, pause_flag=True,
        code=(0x0F0D, 0x1603),
        data_banks=[(7, 0x6201, None)],
        ram=0xDD00, hram=0xFFE6,
    ),
    'KBB': dict(
        rom="Kirby's Block Ball (U) [S][!].gb", title="Kirby's Block Ball",
        version=3, slot_size=25, step16=True,
        code=(0x3507, 0x3DAD),
        data_banks=[(0x11, 0x4001, None), (0x12, 0x4001, None), (0x13, 0x4001, None)],
        ram=0xDD00, hram=0xFFE6,
    ),
    'LRK': dict(
        rom="Legend of the River King GB (E) [C][!].gbc", title="Legend of the River King GB",
        version='3b', slot_size=25, step16=True, drv_bank=0x18,
        code=(0x4000, 0x49A9),
        data_banks=[(0x18, 0x49A9, None)],
        ram=0xDD00, hram=0xFFE6,
    ),
    'BRM': dict(
        rom="Bakuchou Retrieve Master (J) [S].gb", title="Bakuchou Retrieve Master",
        version=4, slot_size=27, step16=True,
        code=(0x31DC, 0x3F0E),
        data_banks=[(0x16, 0x4001, None), (0x17, 0x4001, None)],
        ram=0xDC00, hram=0xFFD8,
    ),
    'STK': dict(
        rom="Sanrio Timenet - Kako Hen (J) [C][!].gbc", title="Sanrio Timenet: Kako Hen",
        version='4s', slot_size=27, step16=True,
        code=(0x278D, 0x3476), banktab=(0x3F6E, 0x3F7F),
        data_banks=[(0x0C, 0x4001, None), (0x09, 0x4001, None), (0x0B, 0x4001, None), (0x0A, 0x4001, None)],
        ram=0xC200, hram=0xFFD8,
    ),
    'GMR': dict(
        rom="Gurander Musashi RV (J) [S].gb", title="Gurander Musashi RV",
        version='4g', slot_size=38, step16=True,
        code=(0x222A, 0x2CEC),
        data_banks=[(0x17, 0x4001, None), (0x18, 0x4001, None)],
        ram=0xD500, hram=0xFFC7,
    ),
    'HKB': dict(
        rom="Hello Kitty no Beads Koubou (J) [C][!].gbc", title="Hello Kitty no Beads Koubou",
        version='4h', slot_size=27, step16=True,
        code=(0x0A31, 0x15B6), banktab=(0x3114, 0x3125),
        data_banks=[(0x05, 0x4001, None), (0x06, 0x4001, None), (0x07, 0x4001, None), (0x08, 0x4001, None)],
        ram=0xDC00, hram=0xFFD8,
    ),
    'DWM': dict(
        rom="Dragon Warrior Monsters (U) [C][!].gbc", title="Dragon Warrior Monsters",
        version='3d', slot_size=26, step16=True,
        code=(0x316E, 0x3C25),
        data_banks=[(0x1C, 0x4001, None), (0x1D, 0x4001, None), (0x1E, 0x4001, None)],
        ram=0xDD80, hram=0xFFE4,
    ),
    'MGS': dict(
        rom="Metal Gear Solid (E) (M5) [C][!].gbc", title="Metal Gear Solid",
        version='4m', slot_size=28, step16=True,
        code=(0x1CC8, 0x2BCA), banktab=(0x2BCA, 0x2C06),
        data_banks=[(0x02, 0x4A8F, None)],
        ram=0xDC00, hram=0xFFD8,
    ),
    'GBH': dict(
        rom="GB Harobots (J) [C][!].gbc", title="GB Harobots",
        version=5, slot_size=30, step16=False,
        code=(0x2D51, 0x3E41),
        data_banks=[(0x10, 0x4001, None)],
        ram=0xC698, hram=0xFFD8,
    ),
    'LK2': dict(
        rom="Legend of the River King 2 (E) [C][!].gbc", title="Legend of the River King 2",
        version='4r', slot_size=27, step16=True,
        code=(0x2D18, 0x3A98),
        data_banks=[(0x1D, 0x4001, None), (0x1E, 0x4001, None)],
        ram=0xDD00, hram=0xFFD8,
    ),
    'MAR': dict(
        rom="Marie no Atelier GB (J) [C][!].gbc", title="Marie no Atelier GB",
        version='4a', slot_size=32, step16=True,
        code=(0x1E93, 0x2CC2),           # starts with the PCM player
        data_banks=[(0x14, 0x4001, None)],
        ram=0xC680, hram=0xFFD8,
    ),
    'ELI': dict(
        rom="Elie no Atelier GB (J) [C][!].gbc", title="Elie no Atelier GB",
        version='4a', slot_size=32, step16=True,
        code=(0x1E93, 0x2CC2),
        data_banks=[(0x14, 0x4001, None)],
        ram=0xC680, hram=0xFFD8,
    ),
    'TOP': dict(
        rom="Tales of Phantasia - Narikiri Dungeon (J) [C][!].gbc", title="Tales of Phantasia: Narikiri Dungeon",
        version='4t', slot_size=32, step16=True,
        code=(0x1652, 0x23BB),
        data_banks=[(0x0F, 0x4001, None)],
        ram=0xDE80, hram=0xFFD8,
    ),
}

# games whose streams have $AC / $AD (call a part of the stream)
CALLGAMES = ('MAR', 'ELI', 'TOP')

# id ranges of the banked sound tables (version 4): (first id, table, bank)
BANKTABLES = {
    'BRM': [(0x00, 0x4001, 0x16), (0x34, 0x4001, 0x17)],
    'STK': [(0x00, 0x4001, 0x0C), (0x10, 0x4001, 0x09), (0x1C, 0x4001, 0x0B), (0x54, 0x4001, 0x0A)],
    'GMR': [(0x00, 0x4001, 0x17), (0x30, 0x4001, 0x18), (0x71, 0x4001, 0x18)],
    'HKB': [(0x00, 0x4001, 0x05), (0x22, 0x4001, 0x06), (0x71, 0x4001, 0x07), (0xB9, 0x4001, 0x08)],
    'LK2': [(0x00, 0x4001, 0x1D), (0x43, 0x4001, 0x1E)],
    'MGS': [(0, 0x4A8F, 0x02), (224, 0x4001, 0x03), (252, 0x4001, 0x1A), (333, 0x4001, 0x1B), (366, 0x4001, 0x1C),
            (396, 0x4001, 0x1D), (420, 0x4001, 0x2E), (512, 0x4001, 0x2F), (768, 0x4001, 0x2F),
            (1024, 0x7319, 0x02), (1280, 0x7319, 0x02)],
    'GBH': [(0, 0x4001, 0x10), (20, 0x4001, 0x11), (40, 0x4001, 0x12), (64, 0x4001, 0x13), (88, 0x4001, 0x14),
            (104, 0x4001, 0x15), (124, 0x4001, 0x16), (215, 0x68AB, 0x14)],
    'DWM': [(0x00, 0x4001, 0x1C), (0x21, 0x4001, 0x1D), (0x37, 0x4001, 0x1E)],
    'MAR': [(0, 0x4001, 0x14), (28, 0x4001, 0x15), (49, 0x4001, 0x16), (71, 0x4001, 0x17), (92, 0x4001, 0x18),
            (114, 0x4001, 0x19), (135, 0x4001, 0x1A), (158, 0x4001, 0x1B)],
    'TOP': [(0, 0x4001, 0x0F), (34, 0x4001, 0x10), (68, 0x4001, 0x11), (84, 0x4001, 0x12), (162, 0x4001, 0x13),
            (182, 0x4001, 0x14), (198, 0x4001, 0x15)],
}
BANKTABLES['ELI'] = BANKTABLES['MAR']


def load(game, folder='.'):
    g = GAMES[game]
    return open(os.path.join(folder, g['rom']), 'rb').read()


def rd(rom, bank, a):
    if a < 0x4000:
        return rom[a]
    return rom[bank * 0x4000 + a - 0x4000]


def rdw(rom, bank, a):
    return rd(rom, bank, a) | (rd(rom, bank, a + 1) << 8)


def headers(rom, bank, tab):
    """returns list of (slotofs, chan, ptr) until the lowest stream pointer"""
    a = tab
    out = []
    lo = 0x10000
    while a < lo:
        s, c, p = rd(rom, bank, a), rd(rom, bank, a + 1), rdw(rom, bank, a + 2)
        out.append((s, c, p))
        if 0x4000 <= p < 0x8000:
            lo = min(lo, p)
        a += 4
    return out, a


def stream_events(rom, bank, ptr, limit=0x8000, stops=()):
    """linear parse: header (4 bytes) then 2-byte events up to the $FF stop byte.
    returns (header bytes, [(addr, cmd, arg)], end address)"""
    hdr = [rd(rom, bank, ptr + i) for i in range(4)]
    a = ptr + 4
    ev = []
    while a < limit:
        if a in stops and a != ptr:
            return hdr, ev, a
        c = rd(rom, bank, a)
        if c == 0xFF:
            ev.append((a, 0xFF, None))
            return hdr, ev, a + 1
        ev.append((a, c, rd(rom, bank, a + 1)))
        a += 2
    return hdr, ev, a


# ---------------------------------------------------------------- version 4 streams
def analyze4(rom, bank, ptr, limit, gmr=False, maxvar=32, calls=False):
    """Reachability of a version 4 stream.

    Returns (steps, tables, end):
      steps  : {step: (cmd, arg)} events that can be read
      tables : {step: [targets]} jump tables after $A9 $FE / $A9 $FF (step of the first entry)
      end    : address after the last byte that belongs to the stream
    The branch variable is followed as a set of values (it starts at 0); $A9 $FE tables
    (game variable) run from after the command up to the first target they name.
    calls=True (MAR, ELI, TOP): $AC n + word plays the part at byte offset 'word' n times ($AD ends it);
    the word is recorded in tables as a one-entry table {step: [target step]}.
    """
    nmax = (limit - ptr) // 2

    def ev(st):
        a = ptr + st * 2
        return rd(rom, bank, a), rd(rom, bank, a + 1)

    def word(st):
        a = ptr + st * 2
        return rd(rom, bank, a) | (rd(rom, bank, a + 1) << 8)

    # marks: index -> steps after FD (found linearly, refined below)
    callers = {}           # step of an $AC event -> target step
    rets = {}              # step of an $AD event -> branch values there
    states = {}            # step -> frozenset of var values (None = unknown/any)
    work = [(2, frozenset([0]))]
    steps = {}
    tables = {}
    marks = {}
    while work:
        st, vs = work.pop()
        if st < 2 or st >= nmax:
            continue
        old = states.get(st)
        new = vs if old is None else frozenset(old | vs)
        if len(new) > maxvar:
            new = frozenset(sorted(new)[:maxvar])
        if old is not None and new == old:
            continue
        states[st] = new
        c, x = ev(st)
        steps[st] = (c, x)
        nxt = st + 1
        if c == 0xFF:
            continue
        if c == 0xFD:
            m = x & 15
            if nxt not in marks.setdefault(m, set()):
                marks[m].add(nxt)
                # re-run every loop that refers to this mark
                for s2, (c2, x2) in list(steps.items()):
                    if 0xB0 <= c2 <= 0xBF and (x2 & 15) == m:
                        work.append((nxt, states[s2]))
            work.append((nxt, new))
            continue
        if 0xB0 <= c <= 0xBF:
            n = c & 15
            if n or (x & 0xF0) == 0xF0:
                for t in marks.get(x & 15, ()):
                    work.append((t, new))
            if not (n == 0 and (x & 0xF0) == 0xF0):
                work.append((nxt, new))
            continue
        if c == 0xA9:
            if x == 0xF0:
                work.append((nxt, frozenset((v + 1) & 255 for v in new)))
            elif x == 0xF1:
                work.append((nxt, frozenset((v - 1) & 255 for v in new)))
            elif x == 0xFE:
                ents = tables.get(nxt)
                if ents is None:
                    ents = []
                    lim = nmax
                    k = nxt
                    while k < lim and k < nmax:
                        w = word(k)
                        if not (k < w < nmax):
                            break
                        ents.append(w)
                        lim = min(lim, w)
                        k += 1
                    tables[nxt] = ents
                for t in ents:
                    work.append((t, new))
            elif x == 0xFF:
                ents = tables.get(nxt, [])
                need = max(new) + 1 if new else 1
                while len(ents) < need and nxt + len(ents) < nmax:
                    w = word(nxt + len(ents))
                    if not (2 <= w < nmax):
                        break
                    ents.append(w)
                tables[nxt] = ents
                for v in new:
                    if v < len(ents):
                        work.append((ents[v], frozenset([v])))
            else:
                work.append((nxt, frozenset([x])))
            continue
        if calls and c == 0xAC:
            t = word(nxt) >> 1
            tables[nxt] = [t]
            if st not in callers:
                callers[st] = t
                for vs2 in rets.values():     # (any part may end at any $AD: over-approximation)
                    if x:
                        work.append((nxt + 1, vs2))
            work.append((t, new))
            continue
        if calls and c == 0xAD:
            rets[st] = new
            for s2 in callers:
                if steps[s2][1]:              # n = 0 never ends
                    work.append((s2 + 2, new))
            continue
        work.append((nxt, new))
    used = set(steps)
    for t, ents in tables.items():
        used |= set(range(t, t + len(ents)))
    end = ptr + (max(used) + 1) * 2 if used else ptr + 4
    if any(steps.get(s, (0,))[0] == 0xFF for s in steps) and max(used) in steps and steps[max(used)][0] == 0xFF:
        end -= 1
    return steps, tables, end


def analyze_dwm(rom, bank, ptr, limit):
    """Reachability of a Dragon Warrior Monsters (version 3d) stream.

    Returns (steps, longs, end): steps = {step: (cmd, arg)} events that can be read,
    longs = {step of a $Bn $FC event: target step} (the word in the next event),
    end = address after the last reached byte.
    The loop mark is followed along each path (None = not set yet).
    """
    nmax = (limit - ptr) // 2

    def ev(st):
        a = ptr + st * 2
        return rd(rom, bank, a), rd(rom, bank, a + 1)

    seen = set()
    work = [(2, None)]
    steps, longs = {}, {}
    while work:
        st, mk = work.pop()
        if st < 2 or st >= nmax or (st, mk) in seen:
            continue
        seen.add((st, mk))
        c, x = ev(st)
        steps[st] = (c, x)
        if c == 0xFF:
            continue
        if c == 0xFD:
            work.append((st + 1, st + 1))
            continue
        if 0xB0 <= c <= 0xBF:
            n = c & 15
            if x == 0xFC:
                lo, hi = ev(st + 1)
                t = lo | (hi << 8)
                longs[st] = t
                steps[st + 1] = (lo, hi)
                work.append((t, mk))
            elif mk is not None:
                work.append((mk, mk))
            if n:
                work.append((st + 2 if x else st + 1, mk))   # counter 2 skips the next event
            continue
        work.append((st + 1, mk))
    end = ptr + 2 * (max(steps) + 1) if steps else ptr + 4
    return steps, longs, end
