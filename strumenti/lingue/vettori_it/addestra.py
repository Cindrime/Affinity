#!/usr/bin/env python3
"""Vettori italiani NOSTRI per Allusive, come le altre 5 lingue: fastText (programma MIT) addestrato
sulle frasi Leipzig news 2023 (CC BY), stessi parametri di allusive-fasttext.sh.

    python3 addestra.py FRASI.txt CARTELLA_LAVORO

Scrive:
  apps/gioco/assets/dati/vocabolario.txt  le 80.000 parole più frequenti + tutte le forme delle soluzioni
  apps/gioco/assets/dati/vettori.bin      int8, 150 dimensioni per parola, stesso ordine
  CARTELLA_LAVORO/tutte.txt + tutte.bin   tutte le parole del modello (per prepara_evidenze_affinita.py)
  CARTELLA_LAVORO/it.bin                  il modello completo
"""
import json, os, re, sys, time
import numpy as np
import fasttext

frasi, lavoro = sys.argv[1], sys.argv[2]
RADICE = os.path.join(os.path.dirname(__file__), '..', '..', '..')
DATI = os.path.join(RADICE, 'apps', 'gioco', 'assets', 'dati')
N = 80000
os.makedirs(lavoro, exist_ok=True)

corpus = os.path.join(lavoro, 'corpus.txt')
n = 0
with open(frasi, encoding='utf-8', errors='ignore') as f, open(corpus, 'w') as g:
    for riga in f:
        testo = riga.split('\t', 1)[-1].lower()
        parole = re.findall(r"[a-zà-öø-ÿß]+", testo)
        if len(parole) > 3:
            g.write(' '.join(parole) + '\n'); n += 1
t = time.time()
m = fasttext.train_unsupervised(corpus, model='skipgram', dim=150, minCount=3, minn=3, maxn=6, epoch=5,
                                thread=os.cpu_count() or 4, bucket=500000)
m.save_model(os.path.join(lavoro, 'it.bin'))
print('frasi', n, 'parole', len(m.words), 'minuti %.1f' % ((time.time() - t) / 60), flush=True)


def q(v):
    """int8 con la stessa direzione (conta solo il coseno)."""
    s = np.abs(v).max()
    return np.zeros(len(v), np.int8) if s == 0 else np.round(v / s * 127).astype(np.int8)


# vocabolario: parole di sole lettere in ordine di frequenza + forme delle soluzioni del catalogo
cat = json.load(open(os.path.join(DATI, 'enigmi.json')))
forme = []
for e in cat['enigmi'] + cat.get('classicaExtra', []):
    forme += [e['parola'], *e.get('forme', [])]
scelte, visto = [], set()
for w in m.words:
    if len(scelte) >= N:
        break
    if w.isalpha() and len(w) > 1 and w not in visto:
        scelte.append(w); visto.add(w)
for w in forme:
    w = w.lower().strip()
    if w and w not in visto and ' ' not in w:
        scelte.append(w); visto.add(w)
with open(os.path.join(DATI, 'vocabolario.txt'), 'w') as f:
    f.write('\n'.join(scelte))
with open(os.path.join(DATI, 'vettori.bin'), 'wb') as f:
    for w in scelte:
        f.write(q(m.get_word_vector(w)).tobytes())
with open(os.path.join(lavoro, 'tutte.txt'), 'w') as f:
    f.write('\n'.join(m.words))
with open(os.path.join(lavoro, 'tutte.bin'), 'wb') as f:
    for w in m.words:
        f.write(q(m.get_word_vector(w)).tobytes())
print('vocabolario', len(scelte), 'di cui forme aggiunte', len(scelte) - N)
for w in ['cane', 'casco', 'melanzana', 'lucchetto', 'faro', 'violino', 'pioggia']:
    print(' ', w, '->', ', '.join(x for _, x in m.get_nearest_neighbors(w, k=6)))
os.remove(corpus)
