"""Verifica offline delle cinque battute di Mira. Richiede ffmpeg."""
import math
import subprocess
import sys
from array import array
from pathlib import Path

SUONI = Path(__file__).resolve().parents[1] / "assets" / "suoni"
DURATE = {"ritorno": 3.46, "indizio": 2.77, "tentativi": 2.68,
          "svolta": 3.21, "rileggi": 3.8}


def verifica(nome, durata):
    file = SUONI / f"mira_{nome}.mp3"
    raw = subprocess.check_output([
        "ffmpeg", "-v", "error", "-xerror", "-i", str(file),
        "-ac", "1", "-ar", "16000", "-f", "s16le", "-"
    ])
    onda = array("h", raw)
    if sys.byteorder != "little":
        onda.byteswap()
    secondi = len(onda) / 16000
    if abs(secondi - durata) > .09:
        raise ValueError(f"{nome} dura {secondi:.2f} s invece di {durata:.2f} s")
    # Una sola sillaba o un clic non bastano. Cerchiamo finestre da 20 ms
    # con un livello efficace di almeno -45 dBFS in entrambe le metà.
    for blocco in (onda[:len(onda)//2], onda[len(onda)//2:]):
        attivi = 0
        for i in range(0, len(blocco)-319, 320):
            if sum(x*x for x in blocco[i:i+320]) > 320 * 32768**2 * 10**(-4.5):
                attivi += 1
        if attivi < 12:
            raise ValueError(f"Voce assente o tagliata in {file.name}")
    picco = max(map(abs, onda))
    if picco == 0 or picco >= 32767:
        raise ValueError(f"Traccia muta o saturata in {file.name}")
    print(f"{nome} · {secondi:.2f} s · {20*math.log10(picco/32768):.1f} dBFS")


if __name__ == "__main__":
    for chiave, valore in DURATE.items():
        verifica(chiave, valore)
