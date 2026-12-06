#!/usr/bin/env python3
"""Prova con i vettori del gioco (apps/gioco/assets/dati/vettori.bin, 300 dimensioni int8, stesso ordine di vocabolario.txt).

Per ogni enigma (solo la scheda madre italiana): media dei vettori delle parole dei primi N indizi
(saltando le 400 parole più frequenti del vocabolario) e posizione della soluzione tra le parole più vicine.
Se dopo i primi 2 indizi la soluzione è tra le prime 10 su 20.000 parole comuni, l'enigma è probabilmente troppo facile all'inizio.

Uso: python3 prova_vettori.py file.json [altri.json]   (formato di campione_revisionato.json o di enigmi.json)
"""
import json, re, sys
import numpy as np

DATI = "/home/claude/Affinity/apps/gioco/assets/dati/" if len(sys.argv) < 2 or not sys.argv[1].startswith("--dati=") else sys.argv.pop(1)[7:]
DIM, COMUNI, VUOTE, SOGLIA = 300, 20000, 400, 10

parole = open(DATI + "vocabolario.txt", encoding="utf-8").read().split("\n")
raw = np.fromfile(DATI + "vettori.bin", dtype=np.int8)[: len(parole) * DIM].reshape(len(parole), DIM).astype(np.float32)
norme = np.linalg.norm(raw, axis=1)
norme[norme == 0] = 1
V = raw / norme[:, None]
indice = {w: i for i, w in enumerate(parole)}
comuni = V[:COMUNI]


def posizione(soluzione, indizi):
    ids = [indice[t] for s in indizi for t in re.findall(r"[a-zàèéìíòóùú]+", s.lower())
           if t in indice and indice[t] >= VUOTE]
    if soluzione not in indice or not ids:
        return None
    q = V[ids].mean(axis=0)
    sim = comuni @ q
    s = float(V[indice[soluzione]] @ q)
    return int((sim > s).sum()) + 1


def enigmi(f):
    d = json.load(open(f, encoding="utf-8"))
    d = d["enigmi"] if isinstance(d, dict) else d
    for e in d:
        if e.get("esito") == "scartato":
            continue
        it = e["lingue"]["it"]["indizi"] if "lingue" in e else e["indizi"]
        yield e["parola"], it


def main():
    facili = 0
    for f in sys.argv[1:]:
        for parola, it in enigmi(f):
            p2, p4 = posizione(parola, it[:2]), posizione(parola, it[:4])
            segno = ""
            if p2 is not None and p2 <= SOGLIA:
                segno = "  <-- troppo facile all'inizio?"
                facili += 1
            print(f"{parola:18} dopo 2 indizi: {p2!s:>6}   dopo 4: {p4!s:>6}{segno}")
    print(f"sospetti troppo facili: {facili}")


if __name__ == "__main__":
    main()
