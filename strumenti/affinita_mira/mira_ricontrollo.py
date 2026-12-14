#!/usr/bin/env python3
# Passaggio automatico unico di Mira sulle affinità (14/12/2026, sì di Andrei). Solo libreria standard, riprendibile.
# Uso sul pod:  python3 mira_ricontrollo.py cartella_dati cartella_uscita [url] [paralleli]
# Dati (preparati da strumenti/affinita_mira/prepara_ricontrollo.py, in cartella_dati, .json.gz):
#   verifica_tutte  {soluzione: [parole]}  coppie italiane ≥ 50 mai verificate → «sì/no» (omonimi, parole lette male:
#                   trattore/frangente, reno/rene). Le «no» scendono al 5% in applica.mjs.
#   buchi_it        {soluzione: [parole]}  parole italiane vicine alle giudicate ma mai giudicate (agricoltura per trattore)
#   estere          {lingua: [parole]}     parole straniere vicine alle soluzioni e mai giudicate (airplane, aviones):
#                   Mira le traduce in italiano; la coppia italiana si giudica se manca (stesso numero in tutte le lingue)
#   coppie_estere   {lingua: {soluzione: [parole straniere]}}
#   giudicate       {soluzione: [parole già giudicate]}    tradotte.json  [parole italiane già tradotte nelle 5 lingue]
# Uscite (jsonl, una riga per risultato): verifica.jsonl, ritradotte.jsonl, punteggi.jsonl, traduzioni.jsonl;
# alla fine log/FINE_RICONTROLLO. Stessi testi e regole di mira_catalogo.py (temperatura 0, seme 42, senza ragionamento).
import json, sys, re, os, time, gzip, threading, urllib.request
from concurrent.futures import ThreadPoolExecutor
D, cart = sys.argv[1], sys.argv[2]; os.makedirs(cart, exist_ok=True)
url = sys.argv[3] if len(sys.argv) > 3 else 'http://127.0.0.1:8099/v1/chat/completions'
PAR = int(sys.argv[4]) if len(sys.argv) > 4 else 8
P = [0.542, 0.385, 0.010, 0.063]
def carica(n):
    f = os.path.join(D, n)
    return json.load(gzip.open(f) if f.endswith('.gz') else open(f))
NOMI = {'en': 'inglese', 'es': 'spagnola', 'pt': 'portoghese (Brasile)', 'fr': 'francese', 'de': 'tedesca'}
SIS = """Sei un giudice di un gioco di parole italiano. Data una PAROLA NASCOSTA e una lista di parole, per ogni parola dai 4 punteggi interi da 0 a 100:
C = contestuale-semantico: vicinanza di significato e contesti d'uso (compaiono nelle stesse situazioni, si pensa all'una pensando all'altra).
R = relazionale: legami funzionali, causali, ecologici o associativi (parte di, serve a, cresce su, causa, luogo, chi lo usa).
K = concettuale: somiglianza astratta e proprietà in comune.
F = famiglia: appartenenza alla stessa categoria o famiglia tematica.
Scala: 90-100 legame fortissimo, 60-89 forte, 30-59 medio, 10-29 debole, 0-9 nessun legame. Parole grammaticali (di, sotto, aveva) e parole senza legame: valori bassi. Sii severo e coerente.
Esempio, parola nascosta ALBERO: pino C95 R98 K98 F100; fungo C78 R85 K45 F85; acqua C75 R90 K40 F45; telefono C3 R2 K2 F0.
Rispondi SOLO con righe nel formato: parola|C|R|K|F , una per parola, nello stesso ordine, senza altro testo."""
VER = """Gioco di parole italiano. Ti do una PAROLA NASCOSTA e una lista di parole. Per ognuna rispondi «sì» se ha un vero legame di SIGNIFICATO con la parola nascosta (stessa cosa, parte, uso, luogo, categoria, situazione), «no» se no. Una somiglianza solo di suono o di lettere NON conta; una parola che sembra un'altra parola (es. «rene» per «reno», «frangente» per «trattore») NON conta. Nomi di paesi, cognomi o marchi che somigliano alla parola NON contano.
Rispondi SOLO con righe nel formato: parola|sì oppure parola|no , una per parola, nello stesso ordine."""
RIT = """Traduci in italiano ogni parola {lingua}: la parola italiana singola più comune con lo stesso significato, in minuscolo, stesso numero (singolare/plurale) e stesso tipo. Se è un nome proprio, una sigla o non è una parola {lingua}, scrivi «-».
Rispondi SOLO con righe nel formato: parola|traduzione , una per parola, nello stesso ordine."""
TRA = """Traduci ogni parola italiana nella parola singola più comune con lo stesso significato in inglese (en), spagnolo (es), portoghese del Brasile (pt), francese (fr) e tedesco (de). Mantieni numero (singolare/plurale) e tipo (nome, verbo all'infinito, aggettivo). Tutto in minuscolo, una sola parola per lingua (in tedesco anche parole composte). Rispondi SOLO con righe nel formato: italiano|en|es|pt|fr|de , una per parola, nello stesso ordine."""
lock = threading.Lock()
def chiama(sis, msg, maxt):
    body = {"model": "mira-base", "messages": [{"role": "system", "content": sis}, {"role": "user", "content": msg}],
            "temperature": 0, "seed": 42, "max_tokens": maxt, "cache_prompt": True, "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(url, json.dumps(body).encode(), {"Content-Type": "application/json"})
    t = json.load(urllib.request.urlopen(req, timeout=600))["choices"][0]["message"]["content"]
    return re.sub(r"<think>.*?</think>", "", t, flags=re.S)
def letti(nome, chiave):
    s = set()
    try:
        for r in open(os.path.join(cart, nome)):
            try: s.add(chiave(json.loads(r)))
            except Exception: pass
    except FileNotFoundError: pass
    return s
def scrivi(f, d):
    with lock: f.write(json.dumps(d, ensure_ascii=False) + "\n"); f.flush()
def esegui(lavori, nome):
    t0 = time.time(); fatti = [0]
    def uno(x):
        for _ in range(3):
            try: x(); break
            except Exception as e: print("errore", nome, e, flush=True); time.sleep(5)
        fatti[0] += 1
        if fatti[0] % 50 == 0: print(f"{nome} {fatti[0]}/{len(lavori)} {time.time()-t0:.0f}s", flush=True)
    with ThreadPoolExecutor(PAR) as p: list(p.map(uno, lavori))
    print(f"{nome} FINE {len(lavori)} lavori in {time.time()-t0:.0f}s", flush=True)
def righe(t):
    for r in t.splitlines():
        p = [x.strip() for x in r.strip().strip('-*• ').split('|')]
        if len(p) >= 2 and p[0]: yield [x.lower() for x in p]

# ---- 1. verifica sì/no delle coppie ≥ 50 (lotti di 25)
fv = open(os.path.join(cart, 'verifica.jsonl'), 'a'); fatte = letti('verifica.jsonl', lambda d: (d['s'], d['w']))
def ver(s, ws):
    def f():
        resto = ws
        for _ in range(3):
            ris = {p[0]: p[1].startswith('s') for p in righe(chiama(VER, f"PAROLA NASCOSTA: {s.upper()}\nParole:\n" + "\n".join(resto), 600))
                   if p[1][:1] in ('s', 'n')}
            for w in resto:
                if w in ris: scrivi(fv, {"s": s, "w": w, "si": ris[w]})
            resto = [w for w in resto if w not in ris]
            if not resto: break
    return f
lav = []
for s, ws in carica('verifica_tutte.json.gz').items():
    r = [w for w in ws if (s, w) not in fatte]; lav += [ver(s, r[i:i+25]) for i in range(0, len(r), 25)]
esegui(lav, 'verifica')

# ---- 2. parole straniere vicine alle soluzioni: traduzione in italiano (lotti di 40)
fr_ = open(os.path.join(cart, 'ritradotte.jsonl'), 'a'); fatte = letti('ritradotte.jsonl', lambda d: (d['l'], d['f']))
def rit(l, ws):
    def f():
        resto = ws
        for _ in range(3):
            ris = {p[0]: p[1] for p in righe(chiama(RIT.format(lingua=NOMI[l]), "\n".join(resto), 900))}
            for w in resto:
                if w in ris: scrivi(fr_, {"l": l, "f": w, "it": ris[w]})
            resto = [w for w in resto if w not in ris]
            if not resto: break
    return f
lav = []
for l, ws in carica('estere.json.gz').items():
    r = [w for w in ws if (l, w) not in fatte]; lav += [rit(l, r[i:i+40]) for i in range(0, len(r), 40)]
esegui(lav, 'ritradotte')

# ---- 3. punteggi delle coppie italiane mancanti: buchi + traduzioni delle parole straniere (lotti di 30)
giud = {s: set(ws) for s, ws in carica('giudicate.json.gz').items()}
rit_ = {}
for r in open(os.path.join(cart, 'ritradotte.jsonl')):
    d = json.loads(r); it = d['it'].strip()
    if re.fullmatch(r"[a-zàèéìíòóùú']{2,30}", it): rit_[(d['l'], d['f'])] = it
cand = {s: list(ws) for s, ws in carica('buchi_it.json.gz').items()}
for l, m in carica('coppie_estere.json.gz').items():
    for s, fs in m.items():
        for f in fs:
            it = rit_.get((l, f))
            if it and it != s: cand.setdefault(s, []).append(it)
fp = open(os.path.join(cart, 'punteggi.jsonl'), 'a'); fatto = letti('punteggi.jsonl', lambda d: (d['s'], d['w']))
def lotto(s, ws):
    def f():
        resto = ws
        for _ in range(3):
            ris = {}
            for p in righe(chiama(SIS, f"PAROLA NASCOSTA: {s.upper()}\nParole:\n" + "\n".join(resto), 1500)):
                if len(p) >= 5 and all(re.fullmatch(r"\d{1,3}", x) for x in p[1:5]): ris[p[0]] = [min(100, int(x)) for x in p[1:5]]
            for w in resto:
                if w in ris: scrivi(fp, {"s": s, "w": w, "c": ris[w]})
            resto = [w for w in resto if w not in ris]
            if not resto: break
    return f
lav = []
for s, ws in cand.items():
    g = giud.get(s, set()); r = sorted({w for w in ws if w not in g and (s, w) not in fatto})
    lav += [lotto(s, r[i:i+30]) for i in range(0, len(r), 30)]
esegui(lav, 'punteggi')

# ---- 4. traduzioni delle parole italiane nuove ≥ 40 (lotti di 40)
gia = set(carica('tradotte.json')) | letti('traduzioni.jsonl', lambda d: d['w'])
alte = set()
for r in open(os.path.join(cart, 'punteggi.jsonl')):
    d = json.loads(r)
    if sum(a * b for a, b in zip(P, d['c'])) >= 40: alte.add(d['w'])
ft = open(os.path.join(cart, 'traduzioni.jsonl'), 'a')
def tra(ws):
    def f():
        resto = ws
        for _ in range(3):
            ris = {p[0]: dict(zip(['en', 'es', 'pt', 'fr', 'de'], p[1:6])) for p in righe(chiama(TRA, "\n".join(resto), 1200)) if len(p) >= 6}
            for w in resto:
                if w in ris: scrivi(ft, {"w": w, "t": ris[w]})
            resto = [w for w in resto if w not in ris]
            if not resto: break
    return f
lista = sorted(alte - gia)
esegui([tra(lista[i:i+40]) for i in range(0, len(lista), 40)], 'traduzioni')
os.makedirs(os.path.join(cart, 'log'), exist_ok=True)
open(os.path.join(cart, 'log', 'FINE_RICONTROLLO'), 'w').write(time.ctime())
print("TUTTO FATTO", flush=True)
