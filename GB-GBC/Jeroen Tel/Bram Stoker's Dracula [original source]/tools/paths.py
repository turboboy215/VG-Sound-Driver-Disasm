"""File locations. JT = the folder that holds the sources and ROMs
(GBAudioLab\\JT); this file lives in JT\\Rebuild\\tools."""
from pathlib import Path
TOOLS = Path(__file__).resolve().parent
REBUILD = TOOLS.parent
JT = REBUILD.parent
DRAC_SRC = JT / "Bram Stoker's Dracula.zsm"
DRAC_ROM = JT / "Bram Stoker's Dracula (UE) [!].gb"
MK_SRC = JT / "MUSIC.SUB"
MK_VAR = JT / "MUSICVAR.SUB"
MK_ROM = JT / "Mortal Kombat (U) [!].gb"
RHINO_SRC = JT / "Rhino Rumble.asm"
RHINO_ROM = JT / "Rhino Rumble (U) [C][!].gbc"

def lines(p):
    # the sources use CRLF (Dracula, Rhino) or CR only (Mortal Kombat)
    return Path(p).read_bytes().decode('latin-1').replace('\r\n', '\n').replace('\r', '\n').split('\n')
