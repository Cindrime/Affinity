# Simula 100 Classiche di fila con le regole di prima e con «Classica varia» (stesso codice dell'app, dati veri del server).
import json, math, random, sys
from collections import Counter
cat = json.load(open('apps/gioco/assets/dati/enigmi.json'))
per = {e['id']: e for e in cat['enigmi'] + cat.get('classicaExtra', [])}
appr = json.load(open(sys.argv[1]))['enigmi']
try:
    d = json.load(open(sys.argv[2])); vere = {**{k: v for k, v in (d.get('partenza') or {}).items()}, **{k: v.get('livello') for k, v in (d.get('parole') or {}).items()}}
except Exception:
    vere = {}
base_parole = {e['parola'] for e in per.values()}
L = ['en', 'es', 'pt', 'fr', 'de']
def ha(e, l): x = (e.get('lingue') or {}).get(l) or {}; return bool(x.get('accettate')) and len(x.get('indizi') or []) >= 3
viste = set(); aeh = []
for e in appr:
    if len(e.get('indizi', [])) >= 3 and e['parola'] not in base_parole and e['parola'] not in viste and e.get('portata') in (None, 'internazionale', 'it'):
        viste.add(e['parola']); aeh.append(e)
VAL = {'easy': 850, 'normal': 1000, 'hard': 1150, 'expert': 1300, 'legendary': 1450, 'mythic': 1600, 'impossible': 1750}
def diff(e): return VAL.get(vere.get(e['parola']) or e.get('difficolta', 'normal'), 1000)
classica = [per[i] for i in cat['percorsi']['classica'] if i in per]
def pesata(pool, elo, rnd, ampia):
    s, m = (400, .35) if ampia else (170, .04)
    w = [math.exp(-((diff(e) - elo - 70) ** 2) / (2 * s * s)) + m for e in pool]
    return rnd.choices(pool, w)[0]
def gioca(varia, lingua_it, elo, risolti_n, partite=100, seme=1):
    rnd = random.Random(seme)
    pool = classica + ([e for e in aeh if lingua_it or all(ha(e, l) for l in L)] if varia else [])
    risolti = {e['id'] for e in classica[:risolti_n]}; recenti = []; uscite = []
    for _ in range(partite):
        nuovi = [e for e in pool if e['id'] not in risolti and e['id'] not in recenti]
        scelta = nuovi
        if not scelta and varia:
            scelta = [e for e in pool if e['id'] not in recenti] or sorted(pool, key=lambda e: recenti.index(e['id']))[:max(1, len(pool) // 2)]
        if not scelta: scelta = pool
        e = pesata(scelta, elo, rnd, varia); uscite.append(e['id'])
        if rnd.random() < .8: risolti.add(e['id'])
        if e['id'] in recenti: recenti.remove(e['id'])
        recenti = (recenti + [e['id']])[-60:]
    return len(set(uscite)), len(pool)
print('approvati giocabili in italiano', len(aeh), '· in 6 lingue', sum(all(ha(e, l) for l in L) for e in aeh))
for risolti_n in (60, 90, 100):
    for elo in (1000, 1300):
        p = gioca(False, True, elo, risolti_n); n = gioca(True, True, elo, risolti_n); o = gioca(True, False, elo, risolti_n)
        print(f'risolti {risolti_n}/100, livello {elo}: PRIMA {p[0]} diversi su 100 partite (pool {p[1]}) · ORA italiano {n[0]} (pool {n[1]}) · ORA altre lingue {o[0]} (pool {o[1]})')
