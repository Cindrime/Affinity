#!/usr/bin/env python3
"""Prepara le «schede» delle parole per Mira usando SOLO dati di gioco con licenza permessa.

Fonti usate (nessuna CC BY-SA / ODbL):
- categorie.json: classificazione fatta a mano da Andrei (opera propria).
- frasi d'esempio da neural/affinity-tatoeba.N.json, solo i pezzi con fonte permessa:
  Tatoeba (CC BY 2.0 FR), UD MarkIT (CC BY 4.0), OpenAssistant (Apache-2.0),
  frasi originali scritte per Aehtra, testi di pubblico dominio (Cuore, CLiGS).
NON usati: knowledge.*.json, diz/, sinonimi, vettori (CC BY-SA), relazioni.json (troppo rumoroso).

Uso: python3 prepara_schede.py RADICE_REPO USCITA.json parola1 parola2 ...
"""
import glob, json, re, sys

radice, uscita, parole = sys.argv[1], sys.argv[2], sys.argv[3:]
FONTI_OK = ("Tatoeba", "UD Italian-MarkIT", "OpenAssistant", "Frasi originali", "Cuore", "CLiGS")
cat = json.load(open(f"{radice}/apps/gioco/assets/dati/categorie.json"))["parole"]
frasi = []
for f in glob.glob(f"{radice}/neural/affinity-tatoeba.*.json"):
    d = json.load(open(f))
    if str(d.get("source", "")).startswith(FONTI_OK):
        frasi += [s for s in d["sentences"] if isinstance(s, str)]
schede = []
for p in parole:
    rx = re.compile(r"(?<![\wàèéìòù])" + re.escape(p) + r"(?![\wàèéìòù])", re.I)
    es = sorted({s.strip() for s in frasi if rx.search(s) and 25 <= len(s) <= 140}, key=len)[:4]
    c = cat.get(p, ["?", "?"])
    schede.append({"parola": p, "categoria": c[0], "sottocategoria": c[1], "frasi_esempio": es})
json.dump(schede, open(uscita, "w"), ensure_ascii=False, indent=1)
print(len(schede), "schede;", sum(1 for s in schede if s["frasi_esempio"]), "con frasi d'esempio")
