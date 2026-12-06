#!/usr/bin/env python3
"""Confronta la difficoltà stimata nella revisione con quella calcolata dal gioco sulle partite vere.

Il Worker calcola già la difficoltà dai dati dei giocatori (rotta pubblica, sola lettura):
  GET <sito>/api/difficolta?dettagli=1   -> {"parole": {parola: {g, v, i, livello, ...}}}
  g = partite, v = risolte, i = somma degli indizi usati, livello = easy/normal/hard/expert/legendary.
Salva quella pagina in un file e passalo qui. Lo script non cambia nulla, stampa solo il confronto.

Uso: python3 confronta_difficolta.py difficolta.json campione_revisionato.json lotti/*.json [--minimo 20]
"""
import json, sys

ORDINE = ["easy", "normal", "hard", "expert", "legendary"]


def main():
    args = sys.argv[1:]
    minimo = 20
    if "--minimo" in args:
        k = args.index("--minimo"); minimo = int(args[k + 1]); del args[k:k + 2]
    dati = json.load(open(args[0], encoding="utf-8"))["parole"]
    righe, lontani = [], 0
    for f in args[1:]:
        for e in json.load(open(f, encoding="utf-8")):
            if e.get("esito") == "scartato":
                continue
            r = dati.get(e["parola"].lower())
            if not r or r.get("g", 0) < minimo:
                righe.append((e["parola"], e["difficolta"], "-", "pochi dati", ""))
                continue
            vera = r.get("livello", "?")
            info = f"{r['g']} partite, {round(100 * r['v'] / r['g'])}% risolte, {r['i'] / r['g']:.1f} indizi in media"
            d = abs(ORDINE.index(e["difficolta"]) - ORDINE.index(vera)) if vera in ORDINE and e["difficolta"] in ORDINE else 0
            segno = "  <-- da rivedere" if d >= 2 else ""
            lontani += d >= 2
            righe.append((e["parola"], e["difficolta"], vera, info, segno))
    for p, stima, vera, info, segno in righe:
        print(f"{p:18} stima {stima:9} dati {vera:9} {info}{segno}")
    print(f"enigmi con stima lontana dai dati (2 livelli o più): {lontani}")
    print("Nota: gli enigmi appena corretti vanno misurati di nuovo, perché i dati vecchi valgono per gli indizi vecchi.")


if __name__ == "__main__":
    main()
