"""Lettore comune per gli strumenti locali di categorie e difficoltà."""
import json
import sys
from pathlib import Path


def v1(valore):
    return type(valore) is int and valore == 1


def leggi_enigmi(percorso):
    percorso = Path(percorso)
    try:
        dati = json.loads(percorso.read_text(encoding="utf-8"))
        if not isinstance(dati, dict):
            raise ValueError
        if "version" in dati:
            versione = dati["version"]
        else:
            indice = percorso.with_name("versioni_cataloghi.json")
            registro = json.loads(indice.read_text(encoding="utf-8"))
            if not v1(registro["version"]):
                raise ValueError
            versione = registro["file"]["enigmi.json"]["version"]
            print("enigmi.json senza version, uso versioni_cataloghi.json", file=sys.stderr)
        if not v1(versione) or not v1(dati.get("versione", 1)):
            raise ValueError
        righe = dati["enigmi"]
        if not isinstance(righe, list) or not righe:
            raise ValueError
        for riga in righe:
            if not isinstance(riga, dict) or not isinstance(riga.get("parola"), str) or not riga["parola"].strip():
                raise ValueError
            for nome in ("indizi", "forme"):
                voci = riga.get(nome, [])
                if not isinstance(voci, list) or not all(isinstance(x, str) for x in voci):
                    raise ValueError
        return righe
    except (OSError, ValueError, KeyError, TypeError):
        raise SystemExit("Catalogo enigmi assente o incompatibile. Uscita invariata.") from None
