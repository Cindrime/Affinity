#!/usr/bin/env python3
"""Secondo giro «più parole» (19/12/2026): ricostruisce sul pod l'elenco completo da giudicare.
Per ogni soluzione: le parole di testa (elenco_testa.json.gz: indizi, parole elencate da Mira, parole nuove) e poi tutte le
parole del vocabolario ancora da mandare (coda_<lingua>.npy di prepara.py con CODA=1), dalla più usata alla meno usata (sono
quelle che i giocatori scrivono; le più vicine per vettori erano già state mandate nei giri del 14/12: oltre quelle i vettori
non ordinano più bene), fino a MAX parole per soluzione. ORDINE=vicine: invece dalla più vicina secondo i vettori. Solo numpy.
Uso: python3 espandi.py cartella_dati MAX   (legge soluzioni.json, elenco_testa.json.gz, coda_<l>.npy,
     vocabolario-<l>.txt, vettori-<l>.bin; scrive elenco_piu.json.gz e espandi.json con i conteggi)"""
import json, gzip, os, re, sys, unicodedata
import numpy as np
D, MAX = sys.argv[1].rstrip('/') + '/', int(sys.argv[2])
L = ['it', 'en', 'es', 'pt', 'fr', 'de']
norm = lambda s: unicodedata.normalize('NFC', s).strip().lower().replace('’', "'")
sol = json.load(open(D + 'soluzioni.json')); testa = json.load(gzip.open(D + 'elenco_testa.json.gz', 'rt', encoding='utf8'))
out, conti = {}, {}
for l in L:
    voc = [norm(x) for x in open(D + f'vocabolario-{l}.txt', encoding='utf8').read().split('\n') if x.strip()]
    v = np.fromfile(D + f'vettori-{l}.bin', dtype=np.int8); d = len(v) // len(voc)
    V = v[:d * len(voc)].reshape(len(voc), d).astype(np.float32); n = np.linalg.norm(V, axis=1); n[n == 0] = 1; V /= n[:, None]
    idx = {w: i for i, w in enumerate(voc)}
    M = np.unpackbits(np.load(D + f'coda_{l}.npy'), axis=1)[:, :len(voc)].astype(bool)
    assert M.shape[0] == len(sol[l]), (l, M.shape, len(sol[l]))
    out[l] = {}; tot = 0
    for k, s in enumerate(sol[l]):
        t = testa[l].get(s, [])
        if s in idx: sv = V[idx[s]]
        else:
            parti = [x for x in re.split(r"[\s-]+", s) if x in idx]
            sv = sum(V[idx[x]] for x in parti) if parti else None
            if sv is not None: sv = sv / (np.linalg.norm(sv) or 1)
        j = np.flatnonzero(M[k])
        if sv is not None and os.environ.get('ORDINE') == 'vicine': j = j[np.argsort(-(V[j] @ sv), kind='stable')]
        out[l][s] = t + [voc[i] for i in j[:max(0, MAX - len(t))]]; tot += len(out[l][s])
    conti[l] = {'soluzioni': len(sol[l]), 'parole': tot}
    print(l, conti[l], flush=True)
json.dump(out, gzip.open(D + 'elenco_piu.json.gz', 'wt', encoding='utf8', compresslevel=1), ensure_ascii=False)
conti['totale'] = sum(c['parole'] for c in conti.values()); json.dump(conti, open(D + 'espandi.json', 'w'))
print('totale', conti['totale'])
