"""Generate the Pokemon Pinball (E) sound engine disassembly."""
import os
import sys
import hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from codegen import CodeGen
from datagen import DataGen, env
from symbols import JUNK, WRAM, CHANNEL_FIELDS, CHANNEL_STRUCT_LENGTH, camel, WCHANNEL1
from engine_notes import OVERRIDES, COMMENTS, H
from streams import header_channels

ROMPATH = sys.argv[1] if len(sys.argv) > 1 else 'baserom.gbc'
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
rom = open(ROMPATH, 'rb').read()

SONGS = {
    0x0f: ['Nothing', 'RedField', 'CatchEmRed', 'HurryUpRed', 'Pokedex',
           'GastlyInTheGraveyard', 'HaunterInTheGraveyard', 'GengarInTheGraveyard'],
    0x10: ['Nothing', 'BlueField', 'CatchEmBlue', 'HurryUpBlue', 'HiScore', 'GameOver'],
    0x11: ['Nothing', 'WhackTheDiglett', 'WhackTheDugtrio', 'SeelStage', 'Title'],
    0x12: ['Nothing', 'MewtwoStage', 'Options', 'FieldSelect', 'MeowthStage'],
    0x13: ['Nothing', 'EndCredits', 'NameEntry'],
}
BANKS = sorted(SONGS)

MONS = """BULBASAUR IVYSAUR VENUSAUR CHARMANDER CHARMELEON CHARIZARD SQUIRTLE WARTORTLE BLASTOISE
CATERPIE METAPOD BUTTERFREE WEEDLE KAKUNA BEEDRILL PIDGEY PIDGEOTTO PIDGEOT RATTATA RATICATE
SPEAROW FEAROW EKANS ARBOK PIKACHU RAICHU SANDSHREW SANDSLASH NIDORAN_F NIDORINA NIDOQUEEN
NIDORAN_M NIDORINO NIDOKING CLEFAIRY CLEFABLE VULPIX NINETALES JIGGLYPUFF WIGGLYTUFF ZUBAT GOLBAT
ODDISH GLOOM VILEPLUME PARAS PARASECT VENONAT VENOMOTH DIGLETT DUGTRIO MEOWTH PERSIAN PSYDUCK
GOLDUCK MANKEY PRIMEAPE GROWLITHE ARCANINE POLIWAG POLIWHIRL POLIWRATH ABRA KADABRA ALAKAZAM
MACHOP MACHOKE MACHAMP BELLSPROUT WEEPINBELL VICTREEBEL TENTACOOL TENTACRUEL GEODUDE GRAVELER
GOLEM PONYTA RAPIDASH SLOWPOKE SLOWBRO MAGNEMITE MAGNETON FARFETCH_D DODUO DODRIO SEEL DEWGONG
GRIMER MUK SHELLDER CLOYSTER GASTLY HAUNTER GENGAR ONIX DROWZEE HYPNO KRABBY KINGLER VOLTORB
ELECTRODE EXEGGCUTE EXEGGUTOR CUBONE MAROWAK HITMONLEE HITMONCHAN LICKITUNG KOFFING WEEZING
RHYHORN RHYDON CHANSEY TANGELA KANGASKHAN HORSEA SEADRA GOLDEEN SEAKING STARYU STARMIE MR__MIME
SCYTHER JYNX ELECTABUZZ MAGMAR PINSIR TAUROS MAGIKARP GYARADOS LAPRAS DITTO EEVEE VAPOREON
JOLTEON FLAREON PORYGON OMANYTE OMASTAR KABUTO KABUTOPS AERODACTYL SNORLAX ARTICUNO ZAPDOS
MOLTRES DRATINI DRAGONAIR DRAGONITE MEWTWO MEW""".split()
assert len(MONS) == 151

# base cries: same order (and data) as the gen 1 cries of pokegold
CRY_CONSTS = ['CRY_NIDORAN_M', 'CRY_NIDORAN_F', 'CRY_SLOWPOKE', 'CRY_KANGASKHAN', 'CRY_CHARMANDER', 'CRY_GRIMER', 'CRY_VOLTORB', 'CRY_MUK', 'CRY_ODDISH', 'CRY_RAICHU', 'CRY_NIDOQUEEN', 'CRY_DIGLETT', 'CRY_SEEL', 'CRY_DROWZEE', 'CRY_PIDGEY', 'CRY_BULBASAUR', 'CRY_SPEAROW', 'CRY_RHYDON', 'CRY_GOLEM', 'CRY_BLASTOISE', 'CRY_PIDGEOTTO', 'CRY_WEEDLE', 'CRY_CATERPIE', 'CRY_EKANS', 'CRY_FEAROW', 'CRY_CLEFAIRY', 'CRY_VENONAT', 'CRY_LAPRAS', 'CRY_METAPOD', 'CRY_SQUIRTLE', 'CRY_PARAS', 'CRY_GROWLITHE', 'CRY_KRABBY', 'CRY_PSYDUCK', 'CRY_RATTATA', 'CRY_VILEPLUME', 'CRY_VULPIX', 'CRY_WEEPINBELL']
CRY_LABELS = ['Cry_Nidoran_M', 'Cry_Nidoran_F', 'Cry_Slowpoke', 'Cry_Kangaskhan', 'Cry_Charmander', 'Cry_Grimer', 'Cry_Voltorb', 'Cry_Muk', 'Cry_Oddish', 'Cry_Raichu', 'Cry_Nidoqueen', 'Cry_Diglett', 'Cry_Seel', 'Cry_Drowzee', 'Cry_Pidgey', 'Cry_Bulbasaur', 'Cry_Spearow', 'Cry_Rhydon', 'Cry_Golem', 'Cry_Blastoise', 'Cry_Pidgeotto', 'Cry_Weedle', 'Cry_Caterpie', 'Cry_Ekans', 'Cry_Fearow', 'Cry_Clefairy', 'Cry_Venonat', 'Cry_Lapras', 'Cry_Metapod', 'Cry_Squirtle', 'Cry_Paras', 'Cry_Growlithe', 'Cry_Krabby', 'Cry_Psyduck', 'Cry_Rattata', 'Cry_Vileplume', 'Cry_Vulpix', 'Cry_Weepinbell']


files = {}


def write(path, text):
    files[path] = text
    full = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, 'w', newline='\n') as f:
        f.write(text)


def rw(bank, a):
    o = bank * 0x4000 + a - 0x4000
    return rom[o] | rom[o + 1] << 8


def rb(bank, a):
    return rom[bank * 0x4000 + a - 0x4000]


# ============================================================ per-bank analysis
class BankInfo:
    pass


def analyze_bank(bank):
    info = BankInfo()
    info.bank = bank
    info.sfxt = rw(bank, 0x40ca)
    info.cryd = rw(bank, 0x40fa)
    info.cryb = rw(bank, 0x411d)
    first = rw(bank, 0x4ca2)
    info.songs = [rw(bank, a) for a in range(0x4ca2, first, 2)]
    assert len(info.songs) == len(SONGS[bank])
    info.nsfx = (rw(bank, info.sfxt) - info.sfxt) // 2
    info.sfx = [rw(bank, info.sfxt + 2 * i) for i in range(info.nsfx)]
    info.ncry = (info.cryd - info.cryb) // 2
    info.cries = [rw(bank, info.cryb + 2 * i) for i in range(info.ncry)]
    return info


# ============================================================ engine code
def gen_engine():
    junk_names = {a: f'ENGINE_UNUSED_{a:04X}' for a, n in JUNK}
    g = CodeGen(rom, 0x0f, comments=COMMENTS, overrides=OVERRIDES, headers=H,
                extra={0x63ce: 'SFXPointers', 0x6faf: 'CryData', 0x6f63: 'CryHeaderPointers'})
    body = g.emit(junk_names)
    for a in COMMENTS:
        pass
    ws = [w for w in g.warnings]
    head = """; Game Freak sound engine, Pokemon Pinball version
;
; This file is INCLUDEd once in each of the five sound banks ($0F-$13).
; Every copy is identical except for the unreferenced filler bytes
; (ENGINE_UNUSED_*, defined by each bank file) and the addresses of the
; bank-specific tables SongHeaderPointers, SFXPointers, CryHeaderPointers
; and CryData.
;
; Entry points used by home/audio.asm (all at the same address in every bank):
;   _InitSound    $4000
;   _PlayMusic    $4090
;   _PlaySFX      $40c0
;   _PlayCry      $40f0
;   _UpdateSound  $4180
"""
    return head + body, ws


def gen_engine_data():
    """FrequencyTable .. ChannelPointers ($4b20-$4ca2), identical in all banks."""
    bank = 0x0f
    L = []
    L.append('FrequencyTable:')
    notes = ['__', 'C_', 'C#', 'D_', 'D#', 'E_', 'F_', 'F#', 'G_', 'G#', 'A_', 'A#', 'B_']
    for i in range(25):
        v = rw(bank, 0x4b20 + 2 * i)
        n = notes[i] if i < 13 else notes[i - 12]
        L.append(f'\tdw ${v:04x} ; {n}' if v else '\tdw 0     ; __')
    L.append('')
    L.append('WaveSamples:')
    L.append('; 32 nybbles each; selected by the low nybble of the wave channel\'s "volume envelope"')
    for w in range(5):
        a = 0x4b52 + 16 * w
        nyb = []
        for i in range(16):
            b = rb(bank, a + i)
            nyb += [b >> 4, b & 15]
        L.append('\tdn ' + ', '.join(f'{x:2d}' for x in nyb) + f' ; {w}')
    L.append('')
    # drumkits
    kits = [rw(bank, 0x4ba2 + 2 * i) for i in range(6)]
    L.append('Drumkits:')
    L.append('; drum_note n plays entry n of the kit selected by toggle_noise;')
    L.append('; entry 0 can never be played (drum_note 0 is a rest)')
    kit_names = {}
    for i, k in enumerate(kits):
        kit_names.setdefault(k, f'Drumkit{i}')
    for i, k in enumerate(kits):
        L.append(f'\tdw {kit_names[k]}')
    # kit tables run from the first kit to the first drum
    drum_addrs = set()
    kit_sorted = sorted(set(kits))
    first_drum = None
    a = kit_sorted[0]
    # collect drum pointers until we reach the lowest drum address
    ptrs = []
    while True:
        if first_drum is not None and a >= first_drum:
            break
        p = rw(bank, a)
        ptrs.append((a, p))
        first_drum = p if first_drum is None else min(first_drum, p)
        a += 2
    drum_list = []
    for _, p in ptrs:
        if p not in drum_list:
            drum_list.append(p)
    drum_names = {d: f'Drum{j:02d}' for j, d in enumerate(drum_list)}
    for a, p in ptrs:
        if a in kit_names.values() or a in kit_names:
            L.append('')
            L.append(f'{kit_names[a]}:')
        L.append(f'\tdw {drum_names[p]}')
    L.append('')
    # drum data
    a = first_drum
    while a < 0x4c8e:
        if a in drum_names:
            L.append(f'{drum_names[a]}:')
        b = rb(bank, a)
        if b == 0xff:
            L.append('\tsound_ret')
            a += 1
            continue
        L.append(f'\tnoise_note {b}, {env(rb(bank, a + 1))}, ${rb(bank, a + 2):02x}')
        a += 3
    assert a == 0x4c8e, hex(a)
    L.append('')
    L.append('DefaultTracks:')
    L.append('; default rNR51 bits of channels 1-4 (5-8); Pinball has no stereo option')
    L.append('\tdb ' + ', '.join(f'%{rb(bank, 0x4c8e + i):08b}' for i in range(4)))
    L.append('')
    L.append('ChannelPointers:')
    for i in range(8):
        assert rw(bank, 0x4c92 + 2 * i) == WCHANNEL1 + i * CHANNEL_STRUCT_LENGTH
        L.append(f'\tdw wChannel{i + 1}')
    return '\n'.join(L) + '\n'


# ============================================================ sound data per bank
def build_bank_data(info):
    bank = info.bank
    d = DataGen(rom, bank)
    # song headers
    for name, s in zip(SONGS[bank], info.songs):
        d.add_header(s, f'Music_{name}', music=True)
    for i, s in enumerate(info.sfx):
        d.add_header(s, f'SFX_{i:02X}', music=False)
    for i, s in enumerate(info.cries):
        d.add_header(s, CRY_LABELS[i], music=False)
    # tables
    d.add_table(info.sfxt, 2 * info.nsfx,
                [f'\tdw SFX_{i:02X}' for i in range(info.nsfx)], 'SFXPointers')
    d.add_table(info.cryb, 2 * info.ncry,
                [f'\tdw {CRY_LABELS[i]} ; {CRY_CONSTS[i]}' for i in range(info.ncry)], 'CryHeaderPointers')
    lines = []
    for i in range(151):
        a = info.cryd + 6 * i
        base, pitch, length = rw(bank, a), rw(bank, a + 2), rw(bank, a + 4)
        lines.append(f'\tmon_cry {CRY_CONSTS[base]}, ${pitch:04x}, ${length:04x} ; {MONS[i]}')
    d.add_table(info.cryd, 6 * 151, lines, 'CryData')
    # extra (unreferenced) streams found in gaps
    info.unused_local = None
    extra_streams(d, info)
    d.finalize_labels()
    if info.unused_local:
        a = info.unused_local
        d.locals[a] = (d.owner_of(a), '.unused_sub')
    return d


def extra_streams(d, info):
    """Decode leftover data that is not reachable from any table."""
    bank = info.bank
    # an unreferenced cry right after the referenced cry data: 3 channels (5, 6, 8)
    end_of_cries = max(a + ins.size for a, ins in d.t.ins.items() if a > info.cryd)
    # find gap start: first byte after CryData + referenced cries
    covered = set(d.t.owner)
    for e in d.hdr_entries:
        covered.update((e, e + 1, e + 2))
    a = info.cryd + 6 * 151
    while a in covered:
        a += 1
    start = a
    # try to parse 3 sfx streams for channels 5, 6, 8
    a = start
    ok = True
    for ch in (4, 5, 7):
        if rb(bank, a) >= 0xd0 and rb(bank, a) != 0xde and rb(bank, a) != 0xdd:
            pass
        t0 = a
        d.add_stream(a, f'Cry_Unused_Ch{ch + 1}', ch, True)
        # advance to end of that stream
        while True:
            ins = d.t.ins.get(a)
            if ins is None:
                ok = False
                break
            a += ins.size
            if ins.kind == 'sound_ret':
                break
        if not ok:
            break
    info.unused_cry = (start, a)
    if bank == 0x12:
        # 16 bytes of an orphaned music channel subroutine inside the Mewtwo Stage song
        d.t.trace(0x5052, (1, False, False, False))
        info.unused_local = 0x5052


def split_music(d, info, start, end):
    """Emit music region split into one chunk per song (by header address)."""
    lines = d.emit_range(start, end)
    hdr_order = sorted((s, n) for n, s in zip(SONGS[info.bank], info.songs))
    chunks = []
    for i, (s, n) in enumerate(hdr_order):
        nxt = hdr_order[i + 1][0] if i + 1 < len(hdr_order) else end
        chunks.append((n, s, nxt))
    out = {}
    for n, s, nxt in chunks:
        out[n] = [l for a, l in lines if s <= a < nxt]
    # data before the first header (should not exist)
    pre = [l for a, l in lines if a < hdr_order[0][0]]
    assert not pre, pre[:5]
    # check that every channel stream of a song lies in its own chunk
    for n, s, nxt in chunks:
        for ch, target, e in header_channels(d.t, s):
            if not (s <= target < nxt):
                print(f'  note: {n} channel {ch + 1} data at ${target:04x} outside its chunk')
    return out, [c[0] for c in chunks]


def gen_bank(info, shared):
    bank = info.bank
    d = build_bank_data(info)
    music_start = 0x4ca2 + 2 * len(info.songs)
    music_end = info.sfxt
    music, order = split_music(d, info, music_start, music_end)
    sfx_lines = [l for a, l in d.emit_range(info.sfxt, info.cryb)]
    cry_tbl_end = info.cryd + 6 * 151
    crytable = [l for a, l in d.emit_range(info.cryb, info.cryd)]
    crydata = [l for a, l in d.emit_range(info.cryd, cry_tbl_end)]
    # cries: up to the end of the last decoded stream
    last = max(a + ins.size for a, ins in d.t.ins.items())
    cries = [l for a, l in d.emit_range(cry_tbl_end, last)]
    tail = [l for a, l in d.emit_range(last, 0x8000, unref_comment='unused')]
    return dict(d=d, music=music, order=order, sfx=sfx_lines, crytable=crytable,
                crydata=crydata, cries=cries, tail=tail, last=last)


def main():
    infos = {b: analyze_bank(b) for b in BANKS}
    eng, ws = gen_engine()
    for w in ws:
        print('engine warning:', w)
    write('audio/engine.asm', eng)
    write('audio/engine_data.asm', gen_engine_data())
    results = {b: gen_bank(infos[b], None) for b in BANKS}

    # shared sfx / cries if identical
    def same(key):
        return all(results[b][key] == results[BANKS[0]][key] for b in BANKS)
    for key in ('sfx', 'crytable', 'crydata', 'cries'):
        print(key, 'identical in all banks:', same(key))
    return infos, results



# ============================================================ remaining files
def gen_ram():
    L = ['; Sound engine RAM ($dd00-$deaf in WRAM bank 1)', '',
         'SECTION "Audio RAM", WRAMX[$dd00], BANK[1]', '',
         'wMusicPlaying:: db ; nonzero: _UpdateSound runs', '',
         'wAudio::']
    for n in range(8):
        L.append(f'wChannel{n + 1}::')
        for off, name, size in CHANNEL_FIELDS:
            if name is None:
                L.append(f'\tds {size}')
            elif off == 0:
                L.append(f'wChannel{n + 1}{camel(name)}:: ' + ('dw' if size == 2 else 'db'))
            else:
                L.append(f'wChannel{n + 1}{camel(name)}:: ' + ('dw' if size == 2 else 'db'))
        L.append('')
    notes = {
        'wCurTrackFrequency': '',
        'wCurNoteDuration': 'pitch_slide duration (pokegold has an unused byte before this)',
        'wCurChannel': 'channel being processed by _UpdateSound',
        'wVolume': 'rNR50',
        'wSoundOutput': 'rNR51',
        'wPitchSweep': 'rNR10',
        'wMusicID': 'song/sfx/cry id being loaded (copied into CHANNEL_MUSIC_ID)',
        'wMusicNoiseSampleSet': 'drumkit selected by toggle_noise',
        'wMusicFade': 'bit 7: fade in; bits 0-6: frames per volume step',
        'wMusicFadeID': 'song started when a fade-out ends',
        'wCryPitch': 'copied to CHANNEL_PITCH_OFFSET of every cry channel',
        'wCryLength': 'copied to CHANNEL_TEMPO of the cry channels 5-7',
        'wLastVolume': 'wVolume saved while a cry plays',
        'wSFXPriority': 'nonzero: music channels rest while sfx channels play (set by cries)',
        'wLoadingChannel': 'channel id read by LoadChannel (pokegold reuses wCurChannel)',
    }
    for addr, name, size in WRAM[1:]:
        if name is None:
            L.append(f'\tds {size} ; ${addr:04x} unused')
        else:
            c = notes.get(name, '')
            L.append(f'{name}:: ' + ('dw' if size == 2 else 'db') + (f' ; {c}' if c else ''))
    L += ['', 'wAudioEnd::', '']
    return '\n'.join(L)


HOME_CODE = {
    0x047e: 'PlaySong',
    0x049d: 'PlaySoundEffect',
    0x04ab: '.play',
    0x04c6: 'PlaySFXIfNoneActive',
    0x04dd: 'PlayCry',
    0x04f2: 'UpdateSound',
    0x051a: 'SetSongBank',
}
HOME_EXTRA = {0xfff8: 'hLoadedROMBank', 0x2000: 'MBC5RomBank', 0xd86f: 'wCurrentSongBank',
              0xd7bf: 'wStageSong', 0xd7c0: 'wStageSongBank', 0xd814: 'wSFXTimer',
              0xd815: 'wSFXTimerCounter', 0x4090: '_PlayMusic', 0x40c0: '_PlaySFX',
              0x40f0: '_PlayCry', 0x4180: '_UpdateSound', 0xdead: 'wSFXPriority',
              0xddcb: 'wChannel5Flags1', 0xddfd: 'wChannel6Flags1', 0xde2f: 'wChannel7Flags1'}
HOME_H = {}
for a, lines in {
    0x047e: ['Play song e of the engine copy in bank wCurrentSongBank.'],
    0x049d: ['Play sound effect e with priority/duration d.',
             'While wSFXTimer is running, only effects with d != 0 may interrupt.',
             'Nothing is played while a cry has priority (wSFXPriority).'],
    0x04c6: ['Play sound effect e only if channels 5-7 are all idle.'],
    0x04dd: ['Play the cry of Pokemon e (1-151).'],
    0x04f2: ['Called from V-Blank, or from the timer interrupt during the pinball stages',
             '(TMA = -68 at 4096 Hz = ~60.2 Hz) so that long V-Blank work does not',
             'slow down the music.'],
    0x051a: ['a = ROM bank of the engine copy to use ($0f-$13)'],
}.items():
    HOME_H[a] = ['; ' + l for l in lines]


def gen_home():
    g = CodeGen(rom, 0, code=HOME_CODE, start=0x047e, end=0x0520, tables={}, junk=[],
                extra=HOME_EXTRA, headers=HOME_H,
                comments={0x04af: 'only e is used as the sfx id'})
    body = g.emit({})
    for w in g.warnings:
        print('home warning:', w)
    head = ('; Bank 0 interface to the sound engine copies in banks $0F-$13.\n'
            '; (Part of the game code; included so the call chain is complete.)\n\n'
            'INCLUDE "includes.asm"\n\n'
            'SECTION "Audio Home", ROM0[$047e]\n')
    return head + body


PCM_CODE = {
    0x4000: 'PlayPikachuSoundClip',
    0x4010: '.wait_ly0',
    0x402b: '.save_wave',
    0x4062: '.restore_wave',
    0x4076: 'PikachuSoundClipPointers',
    0x5f56: 'PlayPikachuPCM',
    0x5f5a: '.loop',
    0x5f5e: '.delay',
    0x5f94: 'LoadNextSoundClipSample',
    0x5fa0: 'PlaySoundClipSample',
    0x5fa2: '.loop',
}


def gen_pcm():
    bank = 0x14
    clips = [rw(bank, 0x4076), rw(bank, 0x4078)]
    hdr = {0x4000: ['; Play Pikachu PCM sound clip a (0-1) via callba.',
                    '; Same 1-bit PCM method as Pokemon Yellow: wave RAM is filled with $ff',
                    '; and every sample bit switches the wave channel output level (NR32)',
                    '; between mute ($00) and 100% ($20).'],
           0x5f56: ['; in: hl = clip (dw length - 1, then the samples, 8 per byte, MSB first)'],
           0x5f94: ['; output level = bit 7 of d (100% or mute)']}
    g1 = CodeGen(rom, bank, code=PCM_CODE, start=0x4000, end=0x4076, tables={}, junk=[],
                 extra={0xd85f: 'wSavedWavePattern', 0x5f56: 'PlayPikachuPCM'}, headers=hdr)
    part1 = g1.emit({})
    g2 = CodeGen(rom, bank, code=PCM_CODE, start=0x5f56, end=0x5fa6, tables={}, junk=[],
                 extra={}, headers=hdr)
    part2 = g2.emit({})
    for w in g1.warnings + g2.warnings:
        print('pcm warning:', w)
    names = ['PikachuBillboardBonusSoundClip', 'PikachuThundershockSoundClip']
    L = ['; Pikachu voice clips (bank $14)', '', 'INCLUDE "includes.asm"', '',
         'SECTION "Pikachu PCM", ROMX[$4000], BANK[$14]', part1,
         'PikachuSoundClipPointers:', f'\tdw {names[0]}', f'\tdw {names[1]}', '']
    for i, c in enumerate(clips):
        n = rw(bank, c)
        data = rom[bank * 0x4000 + c - 0x4000 + 2: bank * 0x4000 + c - 0x4000 + 2 + n + 1]
        fname = f'audio/pcm/pikachu_{i + 1}.pcm'
        full = os.path.join(OUT, fname)
        with open(full, 'wb') as f:
            f.write(data)
        L += [f'{names[i]}:',
              '; as in Pokemon Yellow, the length is one less than the data size:',
              '; the last byte is never played',
              '\tdw .End - .Start - 1', '.Start', f'\tINCBIN "{fname}"', '.End', '']
    end2 = clips[1] + 2 + rw(bank, clips[1]) + 1
    assert end2 <= 0x5f56
    if end2 < 0x5f56:
        L.append('\tdb ' + ', '.join(f'${rb(bank, a):02x}' for a in range(end2, 0x5f56)) + ' ; unused')
    L.append(part2)
    return '\n'.join(L)


def bank_file(info, r):
    bank = info.bank
    L = [f'; Sound engine copy for bank ${bank:02X}', '', 'INCLUDE "includes.asm"', '']
    for a, n in JUNK:
        bs = ', '.join(f'${rb(bank, a + i):02x}' for i in range(n))
        L.append(f'DEF ENGINE_UNUSED_{a:04X} EQUS "{bs}"')
    L += ['', f'SECTION "Sound Engine {bank:02X}", ROMX[$4000], BANK[${bank:02X}]', '']
    if bank == 0x0f:
        L += ['; the home routines call the entry points through this copy',
              'EXPORT _InitSound, _PlayMusic, _PlaySFX, _PlayCry, _UpdateSound', '']
    L += ['INCLUDE "audio/engine.asm"', 'INCLUDE "audio/engine_data.asm"', '',
          'SongHeaderPointers:']
    for n in SONGS[bank]:
        L.append(f'\tdw Music_{n}')
    L.append('')
    for n in r['order']:
        L.append(f'INCLUDE "audio/music/{bank:02x}_{n.lower()}.asm"')
    L += ['', 'INCLUDE "audio/sfx.asm"', 'INCLUDE "audio/cry_data.asm"', 'INCLUDE "audio/cries.asm"', '']
    if r['tail']:
        L += ['; end of bank'] + r['tail']
    return '\n'.join(L) + '\n'


def write_all():
    infos, results = main()
    write('ram/audio_ram.asm', gen_ram())
    write('home/audio.asm', gen_home())
    write('audio/pikachu_pcm.asm', gen_pcm())
    b0 = results[BANKS[0]]
    write('audio/sfx.asm', '; Sound effects (identical copy in every engine bank)\n\n'
          + '\n'.join(b0['sfx']) + '\n')
    write('audio/cry_data.asm', '; Base cry headers and the cry of every Pokemon\n'
          '; (identical copy in every engine bank)\n\n'
          + '\n'.join(b0['crytable']) + '\n\n' + '\n'.join(b0['crydata']) + '\n')
    write('audio/cries.asm', '; Base cries (identical copy in every engine bank)\n\n'
          + '\n'.join(b0['cries']) + '\n')
    for b in BANKS:
        r = results[b]
        for n in r['order']:
            write(f'audio/music/{b:02x}_{n.lower()}.asm', '\n'.join(r['music'][n]) + '\n')
        write(f'audio/bank_{b:02x}.asm', bank_file(infos[b], r))
    return infos, results


if __name__ == '__main__':
    write_all()
