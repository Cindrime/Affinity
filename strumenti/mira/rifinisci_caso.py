#!/usr/bin/env python3
"""Prova: applica la rifinitura (correzioni minime) a un caso già scritto e lo fa rileggere alla revisora.
Uso: python3 rifinisci_caso.py detective_v4_caso3.json uscita.json"""
import json, sys
import detective_v4 as v4
log = json.load(open(sys.argv[1])); r = log["tentativi"][0]; c = r["caso_it"]; pw = r["parole"]
v4.CORRENTE["log"] = {"tentativi": []}
nuovo = {"rifinitura": []}
intro = v4.rifinisci(c["introduzione"], nuovo, "introduzione")
cap = [v4.rifinisci(t, nuovo, "capitolo %d" % (k + 1), pw[k]) for k, t in enumerate(c["capitoli"])]
rev = v4.mira(v4.REVISORA_G, json.dumps({"ossatura": c["ossatura"], "parole_nascoste": pw, "introduzione": intro, "capitoli": cap}, ensure_ascii=False), pensa=True)
json.dump({"rifinitura": nuovo["rifinitura"], "revisione": rev, "introduzione": intro, "capitoli": cap,
           "parola_una_volta": [v4.conta(cap[k], pw[k]) for k in range(4)]}, open(sys.argv[2], "w"), ensure_ascii=False, indent=1)
print(json.dumps(nuovo["rifinitura"], ensure_ascii=False)[:3000]); print(json.dumps(rev, ensure_ascii=False)[:2500])
