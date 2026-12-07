#!/usr/bin/env python3
"""Prepara il motore caldo/freddo di Allusive per una lingua, dai vettori fastText addestrati da noi.

Uso: python3 prepara_motore_lingua.py <xx>.vec|<xx>.bin CARTELLA_USCITA [N_PAROLE] [enigmi.json]

Con il .bin (serve il modulo python fasttext) usa solo il vettore proprio di ogni parola, senza
i pezzi di parola (sottoparole): così «faro» non è vicino a «furfaro» solo perché ha le stesse
lettere. Nel gioco conta il significato, non l'ortografia. Con il .vec usa i vettori completi.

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
    # enigmi.json (enigmi con lingue.<xx>) oppure enigmi_lingue.json (id -> {lingue: {...}})
    voci = cat.get('enigmi', []) + cat.get('classicaExtra', []) if 'enigmi' in cat else list(cat.values())
    for e in voci:
        l = (e.get('lingue') or {}).get(lingua) or {}
        for f in [l.get('parola'), *(l.get('accettate') or []), *(l.get('forme') or [])]:
            if not f: continue
            f = f.lower().strip()
            volute.add(f)
            # risposte di più parole («pavo real», «guarda-chuva»): servono anche i pezzi, il gioco fa la media
            for pezzo in re.split(r"[\s-]+", f):
                if len(pezzo) >= 2: volute.add(pezzo)

def voci_vec():
    with open(vec, encoding='utf-8', errors='replace') as f:
        n, dim = map(int, f.readline().split())
        for riga in f:
            w, _, resto = riga.rstrip('\n').partition(' ')
            v = np.array(resto.split(), dtype=np.float32)
            if v.shape[0] == dim: yield w, v

# PESO_PEZZI (variabile d'ambiente, solo col .bin): quanto contano i pezzi di parola.
# 0 = solo il vettore proprio (troppo debole su 1 milione di frasi), 1 = come il .vec.
PESO = float(os.environ.get('PESO_PEZZI', '0'))

def voci_bin():
    import fasttext
    m = fasttext.load_model(vec)
    parole_bin = m.get_words(on_unicode_error='replace')  # già in ordine di frequenza
    entrate = m.get_input_matrix()  # righe 0..nwords-1 = vettore proprio della parola
    for i, w in enumerate(parole_bin):
        v = np.asarray(entrate[i], dtype=np.float32)
        if PESO > 0 and buona.fullmatch(w):
            _, ids = m.get_subwords(w)
            pezzi = [j for j in ids if j != i]
            if pezzi:  # il .vec è (proprio + somma dei pezzi); qui i pezzi pesano PESO
                v = v + PESO * np.asarray(entrate[pezzi], dtype=np.float32).sum(axis=0)
        yield w, v

parole, righe, viste = [], [], set()
for w, v in (voci_bin() if vec.endswith('.bin') else voci_vec()):
    if w == '</s>' or w in viste: continue
    prendi = len(parole) < N and buona.fullmatch(w)
    if not prendi and w not in volute:
        if len(parole) >= N and not volute - viste: break
        continue
    parole.append(w); righe.append(v); viste.add(w)

# parole degli enigmi che il modello non ha visto: col .bin si ricava il vettore dai pezzi di parola
if vec.endswith('.bin'):
    import fasttext
    mod = fasttext.load_model(vec)
    for w in sorted(volute - viste):
        if ' ' in w or '-' in w: continue
        parole.append(w); righe.append(np.asarray(mod.get_word_vector(w), dtype=np.float32)); viste.add(w)

M = np.stack(righe)
M /= np.maximum(np.linalg.norm(M, axis=1, keepdims=True), 1e-6)
Q = np.clip(np.round(M * 127), -127, 127).astype(np.int8)
assert Q.shape[1] in (100, 150, 200, 300), Q.shape  # il motore ricava la dimensione da vettori.bin
Q.tofile(os.path.join(out, 'vettori.bin'))
open(os.path.join(out, 'vocabolario.txt'), 'w', encoding='utf-8').write('\n'.join(parole))

prove = {'it': ['cane', 'faro', 'mare', 'pane', 'ombrello', 'vulcano', 'cipolla', 'canguro', 'termometro', 'libro'],
         'en': ['dog', 'lighthouse', 'sea', 'bread', 'umbrella', 'volcano', 'onion', 'kangaroo', 'thermometer', 'book'],
         'es': ['perro', 'faro', 'mar', 'pan', 'paraguas', 'volcán', 'cebolla', 'canguro', 'termómetro', 'libro'],
         'pt': ['cachorro', 'farol', 'mar', 'pão', 'guarda', 'vulcão', 'cebola', 'canguru', 'termômetro', 'livro'],
         'fr': ['chien', 'phare', 'mer', 'pain', 'parapluie', 'volcan', 'oignon', 'kangourou', 'thermomètre', 'livre'],
         'de': ['hund', 'leuchtturm', 'meer', 'brot', 'regenschirm', 'vulkan', 'zwiebel', 'känguru', 'thermometer', 'buch']}[lingua]
F = Q.astype(np.float32) / 127
idx = {w: i for i, w in enumerate(parole)}
with open(os.path.join(out, 'controllo.txt'), 'w', encoding='utf-8') as c:
    c.write(f'peso pezzi di parola: {PESO if vec.endswith(".bin") else 1}\n')
    c.write(f'{lingua}: {len(parole)} parole, {Q.nbytes/1e6:.1f} MB di vettori; mancanti dagli enigmi: {sorted(volute - viste)[:50]}\n')
    stesse = totale = 0
    for w in prove:
        if w not in idx: c.write(f'{w}: non nel vocabolario\n'); continue
        s = F @ F[idx[w]]
        vicine = [parole[i] for i in np.argsort(-s)[1:13]]
        # quante vicine condividono le prime 4 lettere (o contengono la parola): segno di ortografia, non significato
        stesse += sum(1 for v in vicine if v[:4] == w[:4] or w in v); totale += len(vicine)
        c.write(f'{w}: {", ".join(vicine)}\n')
    c.write(f'vicine con le stesse lettere: {stesse}/{totale}\n')
print(open(os.path.join(out, 'controllo.txt'), encoding='utf-8').read())
