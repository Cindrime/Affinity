#!/usr/bin/env python3
"""Esporta un piccolo lotto per W1. Non avvia processi, non usa rete né credenziali.

    python3 strumenti/enigmi_nuovi/lotto_mira.py /tmp/allusive-1 --lotto 1
    python3 strumenti/enigmi_nuovi/lotto_mira.py /tmp/allusive-2 --numero 20 --escludi /tmp/allusive-1

La selezione automatica esclude le voci con lacune lessicali, salvo --includi-riserva.
Il numero del lotto identifica sempre le stesse venti schede.
Conservare la cartella e passarla a --escludi nei giri successivi. Il file
codice/parole_nuove.json è utilizzabile anche in ingresso a enigmi_v3.py.
"""
import argparse
import json
import shutil
import unicodedata
from collections import Counter
from pathlib import Path

QUI = Path(__file__).resolve().parent
POD = QUI.parent / "mira_import" / "prova_pod"
MIRA = QUI.parent / "mira"
ARCHIVIO = QUI / "concetti_15000.json"
LINGUE = ("it", "en", "es", "pt", "fr", "de")


def leggi(file):
    return json.loads(file.read_text(encoding="utf-8"))


def chiave(testo):
    testo = testo.casefold().replace("œ", "oe").replace("æ", "ae")
    return "".join(c for c in unicodedata.normalize("NFKD", testo) if c.isalnum())


def scegli(voci, numero, inviate, precedenti):
    if not 4 <= numero <= 100:
        raise ValueError("Scegli da 4 a 100 voci per lotto.")
    note = {l: set() for l in LINGUE}
    note["it"].update(chiave(p) for p in inviate)
    usati = set()

    def registra(v):
        usati.add(v["id"])
        for l in LINGUE:
            note[l].add(chiave(v["parole"][l]))

    for v in precedenti:
        registra(v)

    scelte = []
    conteggi = Counter()
    minimo = (numero + 4) // 5
    massimo = numero * 3 // 10
    # In ogni lotto almeno un quinto difficile e al massimo tre decimi
    # della stessa categoria. All'interno di ciascuna fascia vale l'ordine del file.
    difficili = 0
    for v in voci:
        if len(scelte) == numero:
            break
        difficile = v["difficolta"] in ("hard", "expert")
        if not difficile and numero - len(scelte) <= minimo - difficili:
            continue
        if v["id"] in usati or conteggi[v["categoria"]] >= massimo:
            continue
        if any(chiave(v["parole"][l]) in note[l] for l in LINGUE):
            continue
        registra(v)
        scelte.append(v)
        difficili += int(difficile)
        conteggi[v["categoria"]] += 1
    if difficili < minimo:
        raise ValueError("Parole difficili insufficienti per il lotto.")
    if len(scelte) != numero:
        raise ValueError("Voci distinte insufficienti con le categorie richieste.")
    return scelte


def coperta(voce):
    return all(voce["lessico"][l] in ("intera", "composta") for l in LINGUE)


def prepara(destinazione, numero, escludi, lotto=None, includi_riserva=False):
    precedenti = []
    for cartella in escludi:
        precedenti.extend(leggi(cartella / "codice" / "parole_nuove.json")["parole"])
    elenco = leggi(ARCHIVIO)["parole"]
    if lotto is not None:
        elenco = [v for v in elenco if v["lotto"] == lotto]
        if len(elenco) != 20:
            raise ValueError(f"Lotto {lotto} assente o incompleto.")
        if not includi_riserva and not all(map(coperta, elenco)):
            raise ValueError("Il lotto contiene lacune lessicali. Esaminalo prima di usare --includi-riserva.")
    elif not includi_riserva:
        elenco = [v for v in elenco if coperta(v)]
    voci = scegli(elenco, numero, leggi(POD / "gia_inviate.json"), precedenti)

    # La prova W1 usa la cartella dello script per avanzamento e risultati.
    # Non riutilizzare i file di un tentativo precedente.
    destinazione.mkdir(parents=True, exist_ok=False)
    codice = destinazione / "codice"
    codice.mkdir()
    for file in ("enigmi_v2.py", "enigmi_v3.py", "enigmi_v3_config.json"):
        shutil.copyfile(MIRA / file, codice / file)
    shutil.copyfile(POD / "gia_inviate.json", codice / "gia_inviate.json")
    shutil.copyfile(POD / "prova_enigmi.py", destinazione / "prova_enigmi.py")
    ingresso = codice / "parole_nuove.json"
    ingresso.write_text(json.dumps({"parole": voci}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return ingresso


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("destinazione", type=Path, help="Nuova cartella, da creare")
    selezione = parser.add_mutually_exclusive_group()
    selezione.add_argument("--lotto", type=int, help="Numero del lotto predefinito da 20")
    selezione.add_argument("--numero", type=int, default=20, help="Numero di voci da 4 a 100, normalmente 20")
    parser.add_argument("--escludi", type=Path, action="append", default=[], help="Lotto precedente, ripetibile")
    parser.add_argument("--includi-riserva", action="store_true",
                        help="Ammette anche le schede con copertura parziale o assente")
    args = parser.parse_args()
    try:
        file = prepara(args.destinazione, args.numero, args.escludi, args.lotto, args.includi_riserva)
    except (OSError, ValueError, KeyError) as exc:
        parser.error(str(exc))
    lacune = sum(not coperta(v) for v in leggi(file)["parole"])
    if lacune:
        print(f"Attenzione, {lacune} schede richiedono una verifica dei vocabolari.")
    print(f"{args.numero} concetti salvati in {file}. Nessuna generazione avviata.")


if __name__ == "__main__":
    main()
