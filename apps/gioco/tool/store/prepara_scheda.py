"""Verifica offline l'intero pacchetto Stellare prima di preparare la scheda iOS."""
import argparse
import hashlib
from pathlib import Path
import re
import shutil
import sys
import tempfile

from carica_video import ALIAS, GIOCO, LINGUE, Errore, pacchetto

IMMAGINI = tuple(f"{i:02}_{nome}.jpg" for i, nome in enumerate((
    "indizi", "record", "costellazioni", "detective", "avventura",
    "duello", "squadre", "battaglia", "party", "daily"), 1))


def verifica(store):
    base = store / "stellare"
    attesi = {f"screenshots/{l}/{nome}" for nome in IMMAGINI for l in LINGUE}
    attesi.update(f"anteprime/{l}.mp4" for l in LINGUE)
    visti = set()
    for riga in (base / "SHA256SUMS").read_text().splitlines():
        esito = re.fullmatch(r"([0-9a-f]{64})  (.+)", riga)
        if not esito or esito[2] not in attesi or esito[2] in visti:
            raise Errore("Manifesto Stellare non valido o duplicato.")
        nome = esito[2]
        visti.add(nome)
        file = base / nome
        if not file.is_file() or file.is_symlink() or hashlib.sha256(file.read_bytes()).hexdigest() != esito[1]:
            raise Errore(f"File mancante o modificato in Stellare: {nome}")
    if visti != attesi:
        raise Errore("Manifesto incompleto. Mancano " + ", ".join(sorted(attesi - visti)))
    lingue = {p.name for p in (store / "metadata").iterdir()
              if p.is_dir() and not p.name.startswith(".") and p.name != "review_information"}
    if lingue != set(LINGUE).union(ALIAS):
        raise Errore("Le localizzazioni dei testi e dei materiali non coincidono.")
    limiti = {"name": 30, "subtitle": 30, "description": 4000, "keywords": 100,
              "release_notes": 4000, "promotional_text": 170}
    for lingua in lingue:
        meta = store / "metadata" / lingua
        for nome, limite in limiti.items():
            testo = (meta / f"{nome}.txt").read_text(encoding="utf-8").strip()
            lunghezza = len(testo.encode("utf-8")) if nome == "keywords" else len(testo)
            if not testo or lunghezza > limite:
                raise Errore(f"Testo mancante o troppo lungo in {lingua}: {nome}")
        for nome in ("privacy_url", "support_url"):
            url = (meta / f"{nome}.txt").read_text(encoding="utf-8").strip()
            if not re.fullmatch(r"https://[^/\s]+(?:/\S*)?", url):
                raise Errore(f"Indirizzo non valido in {lingua}: {nome}")


def prepara(store, destinazione):
    verifica(store)
    if destinazione.exists() or destinazione.is_symlink():
        raise Errore("La destinazione degli screenshot deve essere nuova.")
    # Solo i file approvati. Nessuna sovrapposizione con serie vecchie o stagionali.
    with tempfile.TemporaryDirectory(dir=destinazione.parent) as tmp:
        cartella = Path(tmp) / "screenshots"
        for lingua in (*LINGUE, *ALIAS):
            (cartella / lingua).mkdir(parents=True)
            origine = store / "stellare/screenshots" / ALIAS.get(lingua, lingua)
            for nome in IMMAGINI:
                shutil.copyfile(origine / nome, cartella / lingua / nome)
        cartella.rename(destinazione)


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--destinazione", required=True, type=Path)
    opt = parser.parse_args()
    store = GIOCO / "app_store"
    try:
        versione = re.search(r"^version:\s*(\d+\.\d+\.\d+)(?:\+\d+)?\s*$",
                             (GIOCO / "pubspec.yaml").read_text(), re.M)
        if not versione:
            raise Errore("Versione mancante in pubspec.yaml.")
        video = pacchetto(store / "stellare/anteprime", versione[1])
        prepara(store, opt.destinazione)
        print(f"Allusive {versione[1]} · 60 schermate e 6 filmati verificati per {len(video)} localizzazioni.",
              file=sys.stderr)
        print(versione[1])
        return 0
    except (Errore, OSError, ValueError) as e:
        print(f"Preparazione interrotta. {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
