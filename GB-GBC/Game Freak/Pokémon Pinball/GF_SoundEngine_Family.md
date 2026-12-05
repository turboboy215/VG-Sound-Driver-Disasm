# Game Freak Sound Engine Family (Red/Blue → Yellow → Pinball → Gold/Silver)

Overview of the four Game Freak Game Boy sound engines covered in `GBAudioLab\GF`:

| Game | Source used | Page |
|---|---|---|
| Pokémon Red/Blue | pret pokered (+ ROM `Pokemon - Red Version (UE) [S][!].gb`) | [GF_PokemonRed_SoundDriver.md](GF_PokemonRed_SoundDriver.md) |
| Pokémon Yellow | pret pokeyellow (+ ROM `Pokemon - Yellow Version (UE) [C][!].gbc`, PCM checked) | [GF_PokemonYellow_SoundDriver.md](GF_PokemonYellow_SoundDriver.md) |
| Pokémon Pinball (E) (M5) | **new disassembly** `GF\PinballAudio` (byte-identical rebuild) | [GF_PokemonPinball_SoundDriver.md](GF_PokemonPinball_SoundDriver.md) |
| Pokémon Gold/Silver | pret pokegold (+ ROM `Pokemon - Gold Version (UE) [C][!].gbc`) | [GF_PokemonGold_SoundDriver.md](GF_PokemonGold_SoundDriver.md) |

## Summary

- **Two generations of data format.**
  - **Red/Yellow:** notes `$00–$BF` with pitch 0–11, rests `$Cx`, `note_type $Dx`, `octave $Ex`. Commands are matched one by one, and SFX use the separate commands `$10`/`$2x`.
  - **Pinball/Gold:** notes with pitch 1–12 (0 = rest), and a 48-entry command jump table `$D0–$FF`. SFX notes are selected by a channel flag (`toggle_sfx`).
- **Three ways to reach data in other banks:**
  - **Red:** one full engine per data bank (3).
  - **Yellow:** one engine, with a ROM0 byte reader that switches banks (4 banks).
  - **Pinball:** Gold's engine, but again **one full copy per data bank** (5).
  - **Gold:** one engine, with a bank byte per song, SFX and cry pointer and per channel.
- **Pinball sits between Yellow and Gold.**
  - Its code, RAM structures, commands, drums and cries are Gold's.
  - Its bank model is Red's, and so is the way it writes rests.
  - It shares Yellow's PCM player.
  - It keeps two Gold features that are dead code in Gold: the `$E2` note cutoff and the envelope override.
- **Cries are carried over almost unchanged:**
  - the 38 base cries (Red's `SFX_Cry00–25`, Gold's `CRY_NIDORAN_M`…`CRY_WEEPINBELL`);
  - the per-Pokémon (base, pitch, length) values;
  - all three later engines keep the same values. Pinball and Gold store them as 6-byte entries, byte-identical to each other.

## Comparison

| | Red/Blue | Yellow | Pinball | Gold/Silver |
|---|---|---|---|---|
| Engine copies | 3 (banks `$02`, `$08`, `$1F`) | 1 update + 4 `PlaySound` | **5 complete** (`$0F–$13`) | 1 (`$3A`) |
| Data access | engine runs in the data bank | `GetNextMusicByte` (ROM0, bank switch per byte) | engine runs in the data bank | `_LoadMusicByte` (ROM0, bank switch per byte) |
| Pointer tables | sound ID = header offset / 3 | same | `dw` per bank (song, SFX, base cry) | `dba` |
| Header | `db (n−1)<<6 \| ch, dw addr` | same | same | same |
| Sound IDs / priority | one space per bank; lower ID wins | same | separate song/SFX/cry ids; ROM0 `wSFXTimer` lock | separate; lower SFX id wins |
| Notes | `$00–$BF` pitch 0–11, rests `$C0–$CF` | same | `$10–$CF` pitch 1–12, `$0x` rest | same as Pinball |
| SFX notes | `$2x` commands on channels 4–8 | same | channel flag (`SOUND_SFX`, `toggle_sfx`) | same as Pinball |
| Commands | cascade of compares, `$D0–$FF` + `$10`/`$20` | same | jump table `$D0–$FF`; `$E7/E8/EA/EB/EE–F9` are no-ops | jump table `$D0–$FF`, all defined |
| RAM layout | arrays of 8 at `$C000` | same | 8 structs × `$32` at `$DD01` | 8 structs × `$32` at `$C001` (+ bank byte) |
| Hardware writes | as each note starts, effects write NRx3/4 | same | per-frame register image (`UpdateChannels`) | same as Pinball |
| Rest | NRx2 = `$08` + trigger (ch 3: NR51 off) | same | NRx2 = `$08` + trigger (ch 3: NR30 = 0) | NR52 channel off + `ClearChannel` |
| Tempo | music tempo global; SFX tempo global (cry: `$80` + mod) | same | per channel, set for 4 at a time | same as Pinball |
| Drums | noise-instrument **SFX** started by `drum_note` | same | drumkits of `noise_note` lists (music only) | drumkits (music + `sfx_toggle_noise`) |
| Cry modifiers | frequency + low byte, tempo `$80` + x | same (the battle-SFX check is now in the shared engine) | pitch offset (word), tempo = length; **noise scaled too** | pitch offset, tempo = length (noise not scaled) |
| Note cutoff `$E2` | – | – | **works** | flag/field set, never read |
| Low-health alarm | engine copy 2 | every frame | – | `PlayDanger` |
| Stereo | `stereo_panning` | + mono/earphone tables | `force_stereo_panning` only | `stereo_panning` (option), `PlayStereoSFX`, cry sides |
| Waves | 6 (5 + 1 reading past the table) | same | 5 (2 used), 2 shared with Gold | 10 |
| PCM | – | Pikachu: 42 clips, 1-bit, ≈23.3 kHz | Pikachu: 2 clips, **same player** | – |
| Update | V-Blank | V-Blank | V-Blank, or the timer (≈60.2 Hz) in the stages | V-Blank |

## Common to all four

- 8 software channels: 1–4 music, 5–8 SFX on the same hardware channels. A music channel is not written while its SFX channel is on.
- **Note length** = length × note speed (`note_type`) × tempo, in 8.8 fixed point with the fraction carried over. 8.8 means the high byte counts frames.
- **Frequency:** a table of one octave of 11-bit values (Gold/Pinball: 2 octaves + 0), shifted right for lower octaves.
- `sound_call` with one return address per channel, `sound_loop` (0 = forever) and `sound_ret`.
- **Vibrato:**
  - the extent is split into up ⌈*n*/2⌉ and down ⌊*n*/2⌋;
  - the rate nybble is used as both counter and reload;
  - only the low frequency byte changes.
- **The pitch-slide "decreasing" path** doubles the step fraction in place: Red's `wChannelPitchSlideFrequencyStepsFractionalPart`, Gold/Pinball's `PITCH_SLIDE_AMOUNT_FRACTION`.

## Disassembly status

| Game | Disassembly | Rebuild |
|---|---|---|
| Red, Yellow, Gold | pret (complete games) | byte-identical (pret) |
| Pinball (E) | `GF\PinballAudio`: engine × 5, all songs/SFX/cries, home interface, PCM bank | byte-identical: banks `$0F–$13` complete, bank `$14` `$4000–$5FA5`, ROM0 `$047E–$051F` |
