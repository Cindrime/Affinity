#!/usr/bin/env python3
# Dal pacchetto di mira_catalogo.py --pacchetto (base64 di un gzip) a punteggi_catalogo.jsonl {"s","w","v"}
# e verifica_no.jsonl, da dare ad applica.mjs. Uso: python3 spacchetta.py pacchetto.b64 candidati_catalogo.json cartella
import json, sys, gzip, base64, os
pac = json.loads(gzip.decompress(base64.b64decode(open(sys.argv[1]).read().strip())))
cand = json.load(open(sys.argv[2])); cart = sys.argv[3]; os.makedirs(cart, exist_ok=True)
b = base64.b64decode(pac['byte']); i = 0; n = 0
with open(os.path.join(cart, 'punteggi_catalogo.jsonl'), 'w') as f:
    for s, ws in cand.items():
        for w in ws:
            if b[i] != 255: f.write(json.dumps({"s": s, "w": w, "v": b[i]}, ensure_ascii=False) + "\n"); n += 1
            i += 1
        for w, v in pac['nuove'].get(s, {}).items():
            f.write(json.dumps({"s": s, "w": w, "v": v, "da_mira": True}, ensure_ascii=False) + "\n"); n += 1
    for s, ws in pac['nuove'].items():
        if s not in cand: print("soluzione sconosciuta", s)
assert i == len(b), (i, len(b))
with open(os.path.join(cart, 'verifica_no.jsonl'), 'w') as f:
    for s, w in pac['no']: f.write(json.dumps({"s": s, "w": w, "si": False}, ensure_ascii=False) + "\n")
print(n, "coppie,", len(pac['no']), "dette «no» dalla verifica,", sum(1 for x in b if x == 255), "mancanti")
