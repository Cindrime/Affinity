#!/usr/bin/env python3
"""Prepara il motore caldo/freddo di Allusive per una lingua, dai vettori fastText addestrati da noi.

Uso: python3 prepara_motore_lingua.py <xx>.vec CARTELLA_USCITA [N_PAROLE] [enigmi.json]

Legge il .vec (parole già in ordine di frequenza) e scrive nella cartella:
  vocabolario.txt   una parola per riga, dalla più comune (stesso formato di assets/dati)
  vettori.bin       N × D int8 (D = dimensione del .vec, 150 per i nostri vettori), una riga per parola, normalizzate (stesso formato di assets/dati)
  controllo.txt     le parole più vicine a qualche parola di prova, per un controllo a occhio
Tiene le N parole più frequenti fatte solo di lettere (salta «</s>», numeri, sigle, parole di 1 lettera)
più tutte le soluzioni e forme degli enigmi della lingua, se passato enigmi.json con lingue.<xx>.
Licenze: fastText è MIT; i vettori sono addestrati da noi su Leipzig (CC BY). Nessun dato CC BY-SA.
"""
import json, os, re, sys
import numpy as np

vec, out = sys.argv[1], sys.argv[2]
N = int(sys.argv[3]) if len(sys.argv) > 3 else 80000
lingua = os.path.basename(vec).split('.')[0]
os.makedirs(out, exist_ok=True)

LETTERE = {
    'it': "a-zàèéìíòóù", 'en': "a-z", 'es': "a-záéíóúñü", 'pt': "a-záàâãçéêíóôõú",
    'fr': "a-zàâæçéèêëîïôœùûüÿ", 'de': "a-zäöüß",
}[lingua]
buona = re.compile(f"[{LETTERE}]{{2,}}")

volute = set()
if len(sys.argv) > 4:
    cat = json.load(open(sys.argv[4]))
    for e in cat.get('enigmi', []) + cat.get('classicaExtra', []):
        l = (e.get('lingue') or {}).get(lingua) or {}
        for f in [l.get('parola'), *(l.get('accettate') or []), *(l.get('forme') or [])]:
            if f: volute.add(f.lower())

parole, righe, viste = [], [], set()
with open(vec, encoding='utf-8', errors='replace') as f:
    n, dim = map(int, f.readline().split())
    for riga in f:
        w, _, resto = riga.rstrip('\n').partition(' ')
        if w == '</s>' or w in viste: continue
        prendi = len(parole) < N and buona.fullmatch(w)
        if not prendi and w not in volute: 
            if len(parole) >= N and not volute - viste: break
            continue
        v = np.array(resto.split(), dtype=np.float32)
        if v.shape[0] != dim: continue
        parole.append(w); righe.append(v); viste.add(w)

M = np.stack(righe)
M /= np.maximum(np.linalg.norm(M, axis=1, keepdims=True), 1e-6)
Q = np.clip(np.round(M * 127), -127, 127).astype(np.int8)
assert Q.shape[1] in (100, 150, 200, 300), Q.shape  # il motore ricava la dimensione da vettori.bin
Q.tofile(os.path.join(out, 'vettori.bin'))
open(os.path.join(out, 'vocabolario.txt'), 'w', encoding='utf-8').write('\n'.join(parole))

prove = {'it': ['cane', 'faro', 'mare', 'pane'], 'en': ['dog', 'lighthouse', 'sea', 'bread'],
         'es': ['perro', 'faro', 'mar', 'pan'], 'pt': ['cachorro', 'farol', 'mar', 'pão'],
         'fr': ['chien', 'phare', 'mer', 'pain'], 'de': ['hund', 'leuchtturm', 'meer', 'brot']}[lingua]
F = Q.astype(np.float32) / 127
idx = {w: i for i, w in enumerate(parole)}
with open(os.path.join(out, 'controllo.txt'), 'w', encoding='utf-8') as c:
    c.write(f'{lingua}: {len(parole)} parole, {Q.nbytes/1e6:.1f} MB di vettori; mancanti dagli enigmi: {sorted(volute - viste)[:50]}\n')
    for w in prove:
        if w not in idx: c.write(f'{w}: non nel vocabolario\n'); continue
        s = F @ F[idx[w]]
        vicine = [parole[i] for i in np.argsort(-s)[1:13]]
        c.write(f'{w}: {", ".join(vicine)}\n')
print(open(os.path.join(out, 'controllo.txt'), encoding='utf-8').read())
