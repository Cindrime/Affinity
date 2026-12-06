#!/usr/bin/env python3
"""Per ogni parola del catalogo: concetto Wikidata (CC0), traduzioni nelle 6 lingue, forme dai Lexeme.

Passi: 1) candidati Wikidata per la parola italiana; 2) Mira sceglie il concetto giusto
(con la categoria di Andrei); 3) etichette nelle 6 lingue; 4) forme (plurali ecc.) dai Lexeme.
Uso: python3 wikidata_parole.py categorie.json uscita.json
"""
import json, os, sys, time, urllib.parse, urllib.request

LINGUE = ["it", "en", "es", "pt", "fr", "de"]
API = "https://www.wikidata.org/w/api.php"
UA = {"User-Agent": "AllusiveBot/0.1 (gioco di parole; https://github.com/Cindrime/Affinity)"}
MIRA = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")


def wd(**p):
    p["format"] = "json"
    for i in range(4):
        try:
            req = urllib.request.Request(API + "?" + urllib.parse.urlencode(p), headers=UA)
            return json.load(urllib.request.urlopen(req, timeout=30))
        except Exception:
            time.sleep(2 + 3 * i)
    return {}


def mira(testo):
    corpo = {"messages": [{"role": "user", "content": testo}], "max_tokens": 800, "temperature": 0.1,
             "chat_template_kwargs": {"enable_thinking": False}}
    r = json.load(urllib.request.urlopen(urllib.request.Request(MIRA, data=json.dumps(corpo).encode(),
                                                                 headers={"content-type": "application/json"}), timeout=300))
    t = r["choices"][0]["message"].get("content") or ""
    return json.loads(t[t.find("{"):t.rfind("}") + 1])


def forme(lemma, lingua):
    r = wd(action="wbsearchentities", search=lemma, language=lingua, type="lexeme", limit=5)
    ids = [x["id"] for x in r.get("search", []) if x.get("label", "").lower() == lemma.lower()]
    if not ids:
        return []
    ent = wd(action="wbgetentities", ids="|".join(ids[:3])).get("entities", {})
    out = set()
    for e in ent.values():
        lang_ok = any(v.get("language", "").split("-")[0] == lingua for v in e.get("lemmas", {}).values())
        if not lang_ok:
            continue
        for f in e.get("forms", []):
            for v in f.get("representations", {}).values():
                out.add(v["value"])
    return sorted(out)


def main():
    parole = json.load(open(sys.argv[1]))["parole"]
    uscita = sys.argv[2]
    fatti = json.load(open(uscita)) if os.path.exists(uscita) else {}
    for p, (cat, sub) in parole.items():
        if p in fatti:
            continue
        rec = {"categoria": cat, "sottocategoria": sub}
        cand = wd(action="wbsearchentities", search=p, language="it", uselang="it", limit=8).get("search", [])
        cand = [{"id": c["id"], "etichetta": c.get("label", ""), "descrizione": c.get("description", "")} for c in cand]
        rec["candidati"] = cand
        scelta = None
        if cand:
            try:
                ris = mira("Gioco di parole: la parola italiana «%s» (categoria: %s / %s). Quale di questi concetti Wikidata "
                           "corrisponde al significato comune della parola in questa categoria? Se nessuno corrisponde, rispondi null.\n%s\n"
                           "Rispondi SOLO con JSON: {\"id\": \"Q...\" oppure null, \"motivo\": \"breve\"}"
                           % (p, cat, sub, json.dumps(cand, ensure_ascii=False)))
                scelta = ris.get("id")
                rec["motivo_scelta"] = ris.get("motivo")
            except Exception as ex:
                rec["errore_mira"] = str(ex)
        rec["wikidata"] = scelta
        if scelta:
            e = wd(action="wbgetentities", ids=scelta, props="labels|aliases|descriptions",
                   languages="|".join(LINGUE)).get("entities", {}).get(scelta, {})
            rec["traduzioni"] = {l: e.get("labels", {}).get(l, {}).get("value") for l in LINGUE}
            rec["alias"] = {l: [a["value"] for a in e.get("aliases", {}).get(l, [])][:5] for l in LINGUE}
            rec["descrizioni"] = {l: e.get("descriptions", {}).get(l, {}).get("value") for l in LINGUE}
            rec["forme"] = {l: forme(t, l) for l, t in rec["traduzioni"].items() if t}
            rec["tutte_le_lingue"] = all(rec["traduzioni"].get(l) for l in LINGUE)
        fatti[p] = rec
        json.dump(fatti, open(uscita, "w"), ensure_ascii=False, indent=1)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
