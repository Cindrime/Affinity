"""Prepara apps/gioco/assets/dati/enigmi_lingue.json dalle traduzioni della revisione del catalogo
(strumenti/revisione_enigmi/lotti/*.json + campione_revisionato.json, approvata da Andrei il 6/12/2026)
più strumenti/lingue/catalogo_extra.json (matita e pavone, i 2 enigmi della Classica fuori dalla revisione).

Per ogni enigma del catalogo: etichetta (portata) e le versioni in en, es, pt, fr, de
(risposte accettate, 5 indizi, spiegazioni). L'italiano resta quello di enigmi.json.
Lo leggono sia l'app (indizi nella lingua del giocatore) sia il server (risposta accettata
nella lingua del giocatore nei duelli e nei tornei). Uso: python3 strumenti/lingue/catalogo_lingue.py
"""
import glob, json, os

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REV = os.path.join(RADICE, "strumenti", "revisione_enigmi")
LINGUE = ["en", "es", "pt", "fr", "de"]

voci = []
for f in sorted(glob.glob(os.path.join(REV, "lotti", "*.json"))) + [os.path.join(REV, "campione_revisionato.json"), os.path.join(RADICE, "strumenti", "lingue", "catalogo_extra.json")]:
    d = json.load(open(f, encoding="utf-8"))
    voci += d if isinstance(d, list) else d.get("enigmi", [])

cat = json.load(open(os.path.join(RADICE, "apps/gioco/assets/dati/enigmi.json"), encoding="utf-8"))
ids = {e["id"] for e in cat["enigmi"] + cat["classicaExtra"]}
out, mancano = {}, []
for v in voci:
    if v["id"] not in ids or v.get("esito") == "scartato":
        continue
    lg = {}
    for c in LINGUE:
        x = (v.get("lingue") or {}).get(c)
        if not x or not x.get("accettate") or len(x.get("indizi") or []) < 5:
            continue
        lg[c] = {"accettate": [a.strip().lower() for a in x["accettate"] if a.strip()],
                 "indizi": x["indizi"][:5],
                 **({"spiegazioni": x["spiegazioni"][:5]} if x.get("spiegazioni") else {})}
    voce = {"portata": v.get("portata") or "internazionale", "lingue": lg}
    if v.get("motivoPortata"):
        voce["motivoPortata"] = v["motivoPortata"]
    out[v["id"]] = voce
mancano = sorted(ids - set(out))
dest = os.path.join(RADICE, "apps/gioco/assets/dati/enigmi_lingue.json")
json.dump(out, open(dest, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"), sort_keys=True)
complete = sum(1 for x in out.values() if len(x["lingue"]) == len(LINGUE))
print(f"{len(out)} enigmi, {complete} con tutte e 5 le altre lingue, senza traduzione: {mancano}")
