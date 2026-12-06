#!/usr/bin/env python3
"""Trasforma elenco_sorgente.txt in parole_nuove.json (l'elenco da dare a chi produce gli enigmi).

Uso: python3 crea_elenco.py
"""
import collections, json, pathlib

QUI = pathlib.Path(__file__).parent
LINGUE = ["it", "en", "es", "pt", "fr", "de"]

righe = []
for l in (QUI / "elenco_sorgente.txt").read_text(encoding="utf-8").splitlines():
    if not l.strip() or l.startswith("#"):
        continue
    c = [x.strip() for x in l.split("|")]
    parole = {lg: c[i] for i, lg in enumerate(LINGUE) if c[i] != "-"}
    voce = {"parole": parole, "categoria": c[6], "difficolta": c[7], "temi": c[8].split(","), "portata": c[9]}
    if c[10]:
        voce["motivoPortata"] = c[10]
    righe.append(voce)

diff = collections.Counter(r["difficolta"] for r in righe)
uscita = {
    "nota": "Parole nuove per Allusive: concetti, emozioni, mestieri, luoghi, natura e cultura. "
            "La difficoltà è una stima: quella vera arriva dai dati dei giocatori.",
    "riepilogo": {
        "totale": len(righe),
        "difficolta": dict(diff),
        "quota_difficili": round((diff["hard"] + diff["expert"]) / len(righe), 2),
        "categorie": dict(collections.Counter(r["categoria"] for r in righe).most_common()),
        "locali": sum(r["portata"] != "internazionale" for r in righe),
    },
    "parole": righe,
}
(QUI / "parole_nuove.json").write_text(json.dumps(uscita, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(json.dumps(uscita["riepilogo"], ensure_ascii=False))
