#!/usr/bin/env python3
"""Secondo passaggio: la parola di tutti i giorni in ogni lingua.

Le etichette Wikidata sono spesso enciclopediche (Anthophila, Equus ferus caballus).
Mira riceve la parola italiana del gioco, la categoria e le etichette/alias Wikidata (CC0)
e indica la parola comune in ogni lingua, se è una sola e non ambigua.
Poi le forme vengono riprese dai Lexeme Wikidata (CC0).
Uso: python3 parola_comune.py parole_wikidata.json uscita.json
"""
import json, os, sys

from wikidata_parole import forme, mira

LINGUE = ["it", "en", "es", "pt", "fr", "de"]
NOMI = {"it": "italiano", "en": "inglese", "es": "spagnolo", "pt": "portoghese", "fr": "francese", "de": "tedesco"}


def main():
    d = json.load(open(sys.argv[1]))
    uscita = sys.argv[2]
    fatti = json.load(open(uscita)) if os.path.exists(uscita) else {}
    for p, rec in d.items():
        if p in fatti:
            continue
        rif = {l: {"etichetta": (rec.get("traduzioni") or {}).get(l), "alias": (rec.get("alias") or {}).get(l, [])} for l in LINGUE}
        domanda = (
            "Gioco di parole. Parola nascosta italiana: «%s» (categoria: %s / %s). Riferimenti Wikidata: %s\n"
            "Per ogni lingua (%s) indica la parola di uso comune, quella che un giocatore qualunque scriverebbe "
            "(non il nome scientifico o enciclopedico), al singolare, in minuscolo tranne i nomi propri e i sostantivi tedeschi. "
            "Indica \"unica\": true se in quella lingua c'è una sola parola comune chiara per questo concetto, false se ce ne sono "
            "più di una ugualmente comuni o se è ambigua. Aggiungi \"altre\" con al massimo 3 sinonimi stretti accettabili come risposta.\n"
            "Rispondi SOLO con JSON: {\"it\": {\"parola\": \"...\", \"unica\": true, \"altre\": []}, \"en\": {...}, ...}"
        ) % (p, rec.get("categoria"), rec.get("sottocategoria"), json.dumps(rif, ensure_ascii=False),
             ", ".join(f"{l}={NOMI[l]}" for l in LINGUE))
        out = {"wikidata": rec.get("wikidata")}
        try:
            r = mira(domanda)
            for l in LINGUE:
                x = r.get(l) or {}
                w = (x.get("parola") or "").strip()
                out[l] = {"parola": w, "unica": bool(x.get("unica")), "altre": x.get("altre") or [],
                          "forme": forme(w, l) if w else []}
            out["it"]["parola_gioco"] = p
            out["internazionale"] = all(out[l]["parola"] and out[l]["unica"] for l in LINGUE) and bool(rec.get("wikidata"))
        except Exception as ex:
            out["errore"] = str(ex)
        fatti[p] = out
        json.dump(fatti, open(uscita, "w"), ensure_ascii=False, indent=1)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
