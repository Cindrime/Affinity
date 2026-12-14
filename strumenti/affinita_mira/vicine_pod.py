#!/usr/bin/env python3
# Per ogni soluzione, in ogni lingua, le N parole più vicine nei vettori della lingua (14/12/2026): l'elenco che Mira
# giudica tutto (mira_tutte.py con ELENCO=…). Sul pod: python3 vicine_pod.py cartella_dati [N]
# Legge soluzioni.json, vocabolario-<l>.txt e i vettori (vettori-<l>.bin int8 150 dim, stesso ordine del vocabolario del gioco).
import json, sys, gzip, numpy as np
D = sys.argv[1]; N = int(sys.argv[2]) if len(sys.argv) > 2 else 2000
sol = json.load(open(D + '/soluzioni.json')); out = {}
for l, ss in sol.items():
    if l == 'it':  # come il gioco: vocabolario.txt + extra.json, vettori.bin + vettori-extra.bin
        vb = np.fromfile(f'{D}/vettori-it.bin', dtype=np.int8).reshape(-1, 150)
        ve = np.fromfile(f'{D}/vettori-extra.bin', dtype=np.int8).reshape(-1, 150); ex = json.load(open(f'{D}/extra.json'))
        voc = open(f'{D}/vocabolario-base-it.txt', encoding='utf8').read().split('\n')[:len(vb)] + ex[:len(ve)]
        V = np.vstack([vb, ve[:len(ex)]]).astype(np.float32)
    else:
        voc = open(f'{D}/vocabolario-{l}.txt', encoding='utf8').read().split('\n')
        V = np.fromfile(f'{D}/vettori-{l}.bin', dtype=np.int8).reshape(-1, 150).astype(np.float32)
    n = np.linalg.norm(V, axis=1, keepdims=True); n[n == 0] = 1; V /= n
    k = min(len(V), len(voc)); V = V[:k]; idx = {w: i for i, w in enumerate(voc[:k]) if w}
    out[l] = {}
    for s in ss:
        if s not in idx: continue
        sims = V @ V[idx[s]]; order = np.argsort(-sims)[:N + 1]
        out[l][s] = [voc[j] for j in order if voc[j] and voc[j] != s][:N]
    print(l, len(out[l]), flush=True)
json.dump(out, gzip.open(D + '/elenco.json.gz', 'wt', encoding='utf8'), ensure_ascii=False)
