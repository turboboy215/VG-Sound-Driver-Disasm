# Pokémon Pinball (E) — sound engine disassembly

Game Freak's sound engine as used in *Pokemon Pinball (E) (M5) [C][!].gbc*: five engine copies (banks $0F–$13) with all
songs, sound effects and cries, the bank-0 interface and the Pikachu PCM bank ($14).
Documentation: `..\GF_PokemonPinball_SoundDriver.md`.

Build and verify (RGBDS 0.9+ on the PATH):

    python build.py "..\Pokemon Pinball (E) (M5) [C][!].gbc"

Regenerate the generated sources from the ROM (constants, macros and the RAM/hardware files are hand-written):

    python tools\build_disasm.py "..\Pokemon Pinball (E) (M5) [C][!].gbc" .
