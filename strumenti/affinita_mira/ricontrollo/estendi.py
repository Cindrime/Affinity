# Elenco esteso (14/12/2026, Andrei: allargare il giudizio oltre le ~2.150 parole più vicine):
# per ogni lingua e soluzione, le N parole del vocabolario del gioco più vicine (vettori del gioco) che NON erano
# nell'elenco già giudicato (elenco_base + parole generate da Mira). Ordine: dalla più vicina alla più lontana.
# Uso: ALLUSIVE_RADICE=<repo> python3 estendi.py N <cartella dati> <genera.jsonl>
#   dati: soluzioni.json, elenco_base.json.gz, vocabolario-*.txt → scrive elenco_ext.json.gz e elenco_ext_stat.json
import os, sys, json, gzip, re, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from carica import vettori
N, R, G = int(sys.argv[1]), sys.argv[2].rstrip('/') + '/', sys.argv[3]
sol = json.load(open(R + 'soluzioni.json'))
EL = json.load(gzip.open(R + 'elenco_base.json.gz', 'rt', encoding='utf8'))
gen = {}
for r in open(G): d = json.loads(r); gen[(d['l'], d['s'])] = d['g']
out = {}; stat = {}
for l in ['it', 'en', 'es', 'pt', 'fr', 'de']:
    gioco = [w for w in open(R + f'vocabolario-{l}.txt', encoding='utf8').read().split('\n') if re.fullmatch(r"[^\W\d_][\w'’ -]{0,40}", w)]
    voc, idx, V = vettori(l)
    gi = [w for w in gioco if w in idx]; GV = V[np.array([idx[w] for w in gi])]
    out[l] = {}; senza = 0; tot = 0
    for s in sol.get(l, []):
        if s not in EL.get(l, {}): continue
        if s not in idx: senza += 1; continue
        vecchie = set(EL[l][s]) | set(gen.get((l, s), [])) | {s}
        lst = []
        for j in np.argsort(-(GV @ V[idx[s]])):
            if gi[j] not in vecchie: lst.append(gi[j])
            if len(lst) >= N: break
        out[l][s] = lst; tot += len(lst)
    stat[l] = {'soluzioni': len(out[l]), 'senza_vettore': senza, 'coppie': tot}
    print(l, stat[l], flush=True)
json.dump(out, gzip.open(R + 'elenco_ext.json.gz', 'wt', encoding='utf8'), ensure_ascii=False)
json.dump(stat, open(R + 'elenco_ext_stat.json', 'w'))
