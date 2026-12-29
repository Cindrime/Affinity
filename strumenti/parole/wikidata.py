#!/usr/bin/env python3
"""Nomi delle cose e delle persone note da Wikidata (CC0): python3 wikidata.py <lingua> <file>"""
import json, sys, time, urllib.parse, urllib.request
L, F = sys.argv[1:3]
T0 = time.time()
def chiedi(q):
    if time.time() - T0 > 3000: return []
    for k in range(2):
        try:
            r = urllib.request.Request("https://query.wikidata.org/sparql?format=json&query=" + urllib.parse.quote(q), headers={"User-Agent": "allusive-words/1.0 (word list builder)"})
            return [b["x"]["value"] for b in json.load(urllib.request.urlopen(r, timeout=90))["results"]["bindings"]]
        except Exception as e:
            print("riprovo", int(time.time() - T0), str(e)[:80], flush=True); time.sleep(10)
    return []
voci = set(); saltate = 0
# concetti (sottoclassi di qualcosa) e persone, dal numero di lingue in cui se ne parla
for filtro, minimo in (("?i wdt:P279 [] .", 6), ("?i wdt:P31 wd:Q5 .", 25), ("?i wdt:P31/wdt:P279? wd:Q515 .", 25), ("?i wdt:P31 wd:Q16521 .", 12)):
    n = 330
    while n >= minimo:
        passo = 60 if n > 150 else 20 if n > 90 else 5 if n > 45 else 1
        valori = " ".join(str(x) for x in range(n, max(n - passo, minimo - 1), -1))
        r = chiedi(f'SELECT DISTINCT ?x WHERE {{ VALUES ?s {{ {valori} }} ?i wikibase:sitelinks ?s . {filtro} ?i rdfs:label ?x . FILTER(LANG(?x)="{L}") }}')
        if not r: saltate += 1
        print(n, passo, len(r), int(time.time() - T0), flush=True)
        voci.update(r); n -= passo; time.sleep(1)
    print(filtro, len(voci), "voci, gruppi vuoti", saltate, flush=True)
lingue = {"it": "Q652", "en": "Q1860", "es": "Q1321", "pt": "Q5146", "fr": "Q150", "de": "Q188"}
for k in range(40):  # lessemi: lemmi della lingua
    r = chiedi(f'SELECT DISTINCT ?x WHERE {{ {{ SELECT ?x WHERE {{ ?l dct:language wd:{lingue[L]} ; wikibase:lemma ?x }} ORDER BY ?l LIMIT 20000 OFFSET {k*20000} }} }}')
    voci.update(r)
    if len(r) < 1000: break
open(F, "w", encoding="utf8").write("\n".join(sorted(voci)))
print("totale", len(voci))
