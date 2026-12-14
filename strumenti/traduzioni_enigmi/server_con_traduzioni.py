#!/usr/bin/env python3
"""Per rigenerare le affinità dopo le traduzioni: aggiunge le lingue nuove (traduzioni.json di traduci.py) all'elenco
degli enigmi del server che usa applica.mjs (--server, [{id, parola, forme, lingue: {l: {accettate}}}]).
Uso: python3 server_con_traduzioni.py server_enigmi.json traduzioni.json uscita.json"""
import json, sys
server, tr = json.load(open(sys.argv[1])), {r["id"]: r for r in json.load(open(sys.argv[2]))}
n = 0
for e in server:
    r = tr.get(e["id"])
    if not r:
        continue
    e["lingue"] = dict(e.get("lingue") or {})
    if r["lingue"] and "it" not in e["lingue"]:
        e["lingue"]["it"] = {"accettate": list(dict.fromkeys([e["parola"], *(e.get("forme") or [])]))}
    for l, x in r["lingue"].items():
        if not e["lingue"].get(l):
            e["lingue"][l] = {"accettate": x["accettate"]}
            n += 1
json.dump(server, open(sys.argv[3], "w"), ensure_ascii=False)
print("lingue aggiunte all'elenco del server:", n)
