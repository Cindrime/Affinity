#!/usr/bin/env python3
"""Controllo automatico in più sulle traduzioni tornate dal pod, prima di mandarle al server (14/12/2026).
Regole uguali per tutto l'archivio:
 - la soluzione (prima risposta accettata) deve essere nel vocabolario del gioco (le altre forme restano: il vocabolario
   non ha tutti i plurali e i casi, toglierle rifiuterebbe risposte giuste);
 - un indizio con una parola italiana che nella lingua non esiste («Finisce là où…») fa fallire la lingua.
Uso: python3 filtro_rientro.py traduzioni.json uscita.json"""
import json, re, sys, os
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
voc = {l: {w.strip().lower() for w in open(os.path.join(A, f"data/motore/{l}/vocabolario.txt"), encoding="utf8") if w.strip()}
       for l in ["en", "es", "pt", "fr", "de"]}
it = {w.strip().lower() for w in open(os.path.join(A, "apps/gioco/assets/dati/vocabolario.txt"), encoding="utf8") if w.strip()}
tr = json.load(open(sys.argv[1]))
conta = {"lingue_fallite": 0}
for r in tr:
    for l in list(r["lingue"]):
        x = r["lingue"][l]
        acc = x["accettate"] if x["accettate"] and x["accettate"][0] in voc[l] else []
        italiane = sorted({w for c in x["indizi"] for w in re.findall(r"[^\W\d_]+", c.lower())
                           if len(w) >= 4 and w in it and w not in voc[l]})
        if not acc or italiane:
            del r["lingue"][l]
            r["fallite"][l] = ("parole italiane nell'indizio: " + ", ".join(italiane)) if italiane else "nessuna risposta nel vocabolario"
            conta["lingue_fallite"] += 1
json.dump(tr, open(sys.argv[2], "w"), ensure_ascii=False)
print(conta, {l: sum(1 for r in tr if l in r["lingue"]) for l in voc}, "tutte 5:", sum(1 for r in tr if len(r["lingue"]) == 5),
      "da rivedere (>=3 fallite):", sum(1 for r in tr if len(r["fallite"]) >= 3))
