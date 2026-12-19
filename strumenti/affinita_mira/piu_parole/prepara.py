#!/usr/bin/env python3
"""Più parole giudicate da Mira (18/12/2026, Andrei: «vorrei far giudicare più parole possibili»).
Prepara, sul computer di lavoro (servono i dati privati del progetto), gli elenchi per il pod:
  elenco_piu.json.gz  {lingua: {soluzione: [parole]}}: prima le parole degli indizi e delle spiegazioni che non hanno
                      ancora un punteggio (anche se erano già in un lotto: Mira a lotti di 150 a volte le salta, es.
                      stoppino/candela), poi le parole che Mira stessa aveva elencato come legate ma senza punteggio
                      (donner/regen), poi le parole nuove (vedi mancanti.json), poi le parole più usate della lingua mai mandate a Mira per quella soluzione.
  rigiudica.json.gz   {lingua: {soluzione: [parole]}}: punteggi ≥ 50 da ricontrollare, dove stanno quasi tutti gli errori visti
                      nella prova del 18/12 (tractor/bulb, tiber/weise, marte/lancia): vettori lontanissimi dalla soluzione
                      (coseno < 0,15), numero arrivato da una traduzione dall'italiano (non giudicato nella lingua), numero
                      dato solo dal giudizio veloce Q4. Mira li rigiudica nella lingua e, se il nuovo giudizio è molto
                      diverso, sostituisce quello vecchio (applica.mjs --rigiudica).
  mancanti.json       {lingua: [parole]}: parole che Mira stessa ha elencato tra le più legate a una soluzione (genera) ma che
                      il gioco non conosce (copo, latir, flocke…): mira_parole.py vicine chiede se sono vere e un equivalente,
                      e diventano «parole nuove» (applica.mjs --vicine); vanno anche in testa all'elenco della loro soluzione.
  soluzioni.json      {lingua: [soluzioni]}
Uso (dalla radice della repo): python3 strumenti/affinita_mira/piu_parole/prepara.py N cartella_uscita [server.json] [traduzioni.json]
  N = parole per soluzione (indizi compresi). P = dati privati (DATI_PRIVATI, predefinito /mnt/project-files/allusive-affinita-mira)."""
import json, gzip, re, os, sys, unicodedata
import numpy as np
N, OUT = int(sys.argv[1]), sys.argv[2].rstrip('/') + '/'
SERVER = sys.argv[3] if len(sys.argv) > 3 else None
TRAD = sys.argv[4] if len(sys.argv) > 4 else None
P = os.environ.get('DATI_PRIVATI', '/mnt/project-files/allusive-affinita-mira').rstrip('/') + '/'
L = ['it', 'en', 'es', 'pt', 'fr', 'de']
RC = 'strumenti/affinita_mira/ricontrollo/'
os.makedirs(OUT, exist_ok=True)
norm = lambda s: unicodedata.normalize('NFC', s).strip().lower().replace('’', "'")
PAROLA = re.compile(r"[^\W\d_][\w'’ -]{0,40}")

def vocabolario(l):
    p = 'apps/gioco/assets/dati/' if l == 'it' else f'data/motore/{l}/'
    voc = [norm(x) for x in open(p + 'vocabolario.txt', encoding='utf8').read().split('\n') if x.strip()]
    v = np.fromfile(p + 'vettori.bin', dtype=np.int8); d = len(v) // len(voc)
    V = v[:d * len(voc)].reshape(len(voc), d).astype(np.float32); n = np.linalg.norm(V, axis=1); n[n == 0] = 1
    return voc, {w: i for i, w in enumerate(voc)}, V / n[:, None]

def vec(idx, V, w):
    if w in idx: return V[idx[w]]
    parti = [x for x in re.split(r"[\s-]+", w) if x in idx]
    if not parti: return None
    s = sum(V[idx[x]] for x in parti); return s / (np.linalg.norm(s) or 1)

# enigmi: id -> {lingua: {s: soluzione (prima accettata), testi: [indizi + spiegazioni]}}
cat = json.load(open('apps/gioco/assets/dati/enigmi.json'))
lin = json.load(open('apps/gioco/assets/dati/enigmi_lingue.json'))
enigmi = {}
for e in [*cat['enigmi'], *cat.get('classicaExtra', [])]:
    x = enigmi.setdefault(e['id'], {}); x['it'] = {'s': norm(e['parola']), 'testi': e.get('indizi', []) + e.get('spiegazioni', [])}
    for l, v in lin.get(e['id'], {}).get('lingue', {}).items():
        if v.get('accettate'): x[l] = {'s': norm(v['accettate'][0]), 'testi': v.get('indizi', []) + v.get('spiegazioni', [])}
if SERVER:
    for e in json.load(open(SERVER)):
        x = enigmi.setdefault(e['id'], {}); x.setdefault('it', {'s': norm(e['parola']), 'testi': []})
        for l, v in (e.get('lingue') or {}).items():
            if l != 'it' and v.get('accettate'): x.setdefault(l, {'s': norm(v['accettate'][0]), 'testi': []})
if TRAD:
    for r in json.load(open(TRAD)):
        for l, v in (r.get('lingue') or {}).items():
            if r['id'] in enigmi and v.get('accettate'):
                enigmi[r['id']][l] = {'s': norm(v['accettate'][0]), 'testi': v.get('indizi', []) + v.get('spiegazioni', [])}

# parole che il gioco conosce già (vocabolario + extra in italiano + parole nuove dei file di Mira)
conosciute = {}
for l in L:
    p = 'apps/gioco/assets/dati/' if l == 'it' else f'data/motore/{l}/'
    conosciute[l] = set(norm(x) for x in open(p + 'vocabolario.txt', encoding='utf8').read().split('\n') if x.strip())
    conosciute[l] |= set(json.load(gzip.open(f'data/affinita/mira-{l}.json.gz')).get('nuove', {}))
conosciute['it'] |= set(norm(x) for x in json.load(open('data/affinita/extra.json')))
provate = set()
if os.path.exists(P + 'vicine_finale.jsonl'):
    for r in open(P + 'vicine_finale.jsonl'): d = json.loads(r); provate.add((d['l'], norm(d['w'])))
SOLO_LETTERE = re.compile(r"[a-zàâäçéèêëíìîïñóòôöúùûüœß'-]{3,30}")
genera_fuori = {l: {} for l in L}  # lingua -> soluzione -> parole generate fuori dal vocabolario
genera_note = {l: {} for l in L}  # lingua -> soluzione -> parole generate che il gioco conosce (se ancora senza punteggio: di nuovo)
# già mandate a Mira (per soluzione): elenco base, esteso, parole generate da Mira
gia = {l: {} for l in L}
def aggiungi(l, s, ws): gia[l].setdefault(norm(s), set()).update(norm(w) for w in ws)
for src in [RC + 'elenco_base.json.gz', P + 'elenco_ext_4000.json.gz']:
    if os.path.exists(src):
        for l, d in json.load(gzip.open(src, 'rt', encoding='utf8')).items():
            for s, ws in d.items(): aggiungi(l, s, ws)
for r in gzip.open(RC + 'genera.jsonl.gz', 'rt', encoding='utf8'):
    d = json.loads(r); aggiungi(d['l'], d['s'], d['g'])
    for w in d['g']:
        w = norm(w)
        if w in conosciute[d['l']]: genera_note[d['l']].setdefault(norm(d['s']), []).append(w)
        elif SOLO_LETTERE.fullmatch(w) and (d['l'], w) not in provate:
            genera_fuori[d['l']].setdefault(norm(d['s']), []).append(w)
# punteggi già in uso, per soluzione
punti = {l: {} for l in L}
for l in L:
    S = json.load(gzip.open(f'data/affinita/mira-{l}.json.gz'))['soluzioni']
    for id, x in enigmi.items():
        if l in x and id in S: punti[l].setdefault(x[l]['s'], {}).update(S[id])

# da dove viene ogni punteggio: coppie italiane giudicate una per una, lotti veloci Q4/FP8, origine delle traduzioni
coppie_it = set()
for r in open(P + 'punteggi_tutti.jsonl'):
    try: d = json.loads(r); coppie_it.add((norm(d['s']), norm(d['w'])))
    except Exception: pass
import lzma
q4, fp8 = set(), set()
for f in ['vicine_finale_tutte.jsonl.xz', 'vicine_ext_tutte.jsonl.xz', 'traduzioni/vicine_traduzioni.jsonl.xz']:
    if not os.path.exists(P + f): continue
    for r in lzma.open(P + f, 'rt', encoding='utf8'):
        d = json.loads(r); dest = q4 if d.get('m') == 'q4' else fp8
        for w in d.get('r', {}): dest.add((d['l'], norm(d['s']), norm(w)))
origine = {l: {} for l in L}  # lingua -> soluzione -> {parola: parola italiana} (vuota = giudizio nella lingua)
for l in L[1:]:
    O = json.load(gzip.open(f'data/affinita/mira-{l}.origine.json.gz'))['origine']
    for id, x in enigmi.items():
        if l in x and id in O: origine[l].setdefault(x[l]['s'], {}).update(O[id])
elenco, rig, sol, stat = {}, {}, {}, {}
mancanti = {l: set() for l in L}
for l in L:
    voc, idx, V = vocabolario(l)
    stop = set(voc[:250]); comuni = [w for w in voc if PAROLA.fullmatch(w)]
    per = {}
    for id, x in enigmi.items():
        if l in x: per.setdefault(x[l]['s'], []).extend(x[l]['testi'])
    elenco[l], rig[l] = {}, {}; ni = nc = nr = nf = ng = 0
    for s, testi in sorted(per.items()):
        pt = punti[l].get(s, {}); g = gia[l].get(s, set()); radice = s[:4]
        lst, visti = [], {s}
        for t in testi:  # parole degli indizi e delle spiegazioni senza punteggio
            for w in re.findall(r"[^\W\d_]+", t.lower()):
                w = norm(w)
                if len(w) >= 4 and w in conosciute[l] and w not in stop and not w.startswith(radice) and w not in pt and w not in visti:
                    visti.add(w); lst.append(w); ni += 1
        for w in genera_note[l].get(s, []):  # Mira le ha elencate come legate ma nel lotto le ha saltate (donner/regen)
            if w not in visti and w not in pt and w not in stop: visti.add(w); lst.append(w); ng += 1
        for w in genera_fuori[l].get(s, []):  # parole fuori dal vocabolario elencate da Mira per questa soluzione
            if w not in visti: visti.add(w); lst.append(w); nf += 1; mancanti[l].add(w)
        for w in comuni:  # parole più usate mai mandate a Mira per questa soluzione
            if len(lst) >= N: break
            if w in visti or w in g or w in pt or w in stop: continue
            visti.add(w); lst.append(w); nc += 1
        elenco[l][s] = lst
        sv = vec(idx, V, s); og = origine[l].get(s, {}); sosp = set()
        for w, v in pt.items():
            if v < 5000: continue
            if sv is not None and w in idx and float(V[idx[w]] @ sv) < 0.15: sosp.add(w); continue
            if l != 'it' and og.get(w): sosp.add(w); continue  # numero arrivato dalla traduzione
            veloce = (s, w) not in coppie_it if l == 'it' else not og.get(w)
            if veloce and (l, s, w) in q4 and (l, s, w) not in fp8: sosp.add(w)
        if sosp: rig[l][s] = sorted(sosp); nr += len(sosp)
    sol[l] = sorted(elenco[l]); stat[l] = {'soluzioni': len(sol[l]), 'indizi': ni, 'generate': ng, 'nuove': nf, 'comuni': nc, 'rigiudica': nr}
    print(l, stat[l], flush=True)
json.dump(elenco, gzip.open(OUT + 'elenco_piu.json.gz', 'wt', encoding='utf8'), ensure_ascii=False)
json.dump(rig, gzip.open(OUT + 'rigiudica.json.gz', 'wt', encoding='utf8'), ensure_ascii=False)
json.dump(sol, open(OUT + 'soluzioni.json', 'w'), ensure_ascii=False)
json.dump({l: sorted(v) for l, v in mancanti.items()}, open(OUT + 'mancanti.json', 'w'), ensure_ascii=False)
json.dump(stat, open(OUT + 'stat.json', 'w'))
print('totale', sum(v['indizi'] + v['generate'] + v['nuove'] + v['comuni'] for v in stat.values()), 'rigiudica', sum(v['rigiudica'] for v in stat.values()))
