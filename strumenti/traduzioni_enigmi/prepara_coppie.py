#!/usr/bin/env python3
"""Dopo traduci.py: le soluzioni nuove (lingua, parola) che Mira non ha mai giudicato, per vicine_pod.py e mira_tutte.py.
Uso: python3 prepara_coppie.py traduzioni.json giudicate.json cartella_dati
giudicate.json = {lingua: [soluzioni già giudicate]} (dalle vicine del 14/12: vicine_finale_tutte + vicine_ext_tutte).
Scrive cartella_dati/soluzioni.json {lingua: [parole]}."""
import json, sys, os
tr, giud, D = json.load(open(sys.argv[1])), json.load(open(sys.argv[2])), sys.argv[3]
os.makedirs(D, exist_ok=True)
gia = {l: set(v) for l, v in giud.items()}
sol = {}
for r in tr:
    for l, x in (r.get("lingue") or {}).items():
        s = (x.get("accettate") or [""])[0]
        if s and s not in gia.get(l, set()):
            sol.setdefault(l, set()).add(s)
sol = {l: sorted(v) for l, v in sol.items()}
json.dump(sol, open(os.path.join(D, "soluzioni.json"), "w"), ensure_ascii=False)
print("soluzioni nuove da giudicare:", {l: len(v) for l, v in sol.items()}, "totale", sum(map(len, sol.values())))
