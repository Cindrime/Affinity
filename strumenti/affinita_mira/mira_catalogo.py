#!/usr/bin/env python3
# Punteggi di affinità di Mira su TUTTO il catalogo (13/12/2026). Solo libreria standard.
# Uso sul pod:  python3 mira_catalogo.py candidati_catalogo.json cartella_uscita [url] [paralleli]
# Tre fasi, tutte riprendibili (scrive riga per riga, salta ciò che è già fatto):
#   1. genera.jsonl    Mira elenca 40 parole italiane legate a ogni soluzione (si aggiungono ai candidati)
#   2. punteggi.jsonl  4 criteri C R K F 0-100 per ogni coppia, stesso testo della prova sulle 20 soluzioni
#                      (punteggi_mira.py): lotti di 30 parole, temperatura 0, seme 42, senza ragionamento
#   3. verifica.jsonl  le coppie sospette (punteggio alto ma parola che somiglia solo nel suono/nelle lettere,
#                      o legame non ovvio) si richiedono una a una con «sì/no»: serve a togliere errori come
#                      montagna/forchetta 79 o calcio/calzino 45. Quali sono sospette lo decide applica.mjs dopo;
#                      qui si verificano quelle con punteggio ≥ 40 che contengono 3+ lettere in comune
#                      all'inizio o alla fine con la soluzione, più quelle passate in sospette.json se c'è.
import json, sys, re, os, time, threading, urllib.request, gzip, base64
from concurrent.futures import ThreadPoolExecutor
P = [0.542, 0.385, 0.010, 0.063]
if sys.argv[1] == '--pacchetto':
    # Risultato compatto da portare via con exec-pod (stdout): un byte per candidato (punteggio 0-100,
    # 255 = mancante) nell'ordine di candidati_catalogo.json, le parole aggiunte da Mira col loro
    # punteggio e le coppie dette «no» dalla verifica. Uso: python3 mira_catalogo.py --pacchetto candidati.json cartella
    cand = json.load(open(sys.argv[2])); cart = sys.argv[3]
    v = {}
    for r in open(os.path.join(cart, 'punteggi.jsonl')):
        d = json.loads(r); v[(d['s'], d['w'])] = round(sum(a * b for a, b in zip(P, d['c'])))
    byte = bytearray(); nuove = {}
    for s, ws in cand.items():
        vis = set(ws)
        for w in ws: byte.append(min(100, v.pop((s, w), 255)) if (s, w) in v else 255)
    for (s, w), x in v.items(): nuove.setdefault(s, {})[w] = x
    no = []
    if os.path.exists(os.path.join(cart, 'verifica.jsonl')):
        for r in open(os.path.join(cart, 'verifica.jsonl')):
            d = json.loads(r); no += [[d['s'], d['w']]] if not d['si'] else []
    corpo = json.dumps({"byte": base64.b64encode(bytes(byte)).decode(), "nuove": nuove, "no": no}, ensure_ascii=False, separators=(',', ':'))
    sys.stdout.write(base64.b64encode(gzip.compress(corpo.encode(), 9)).decode())
    sys.exit(0)
if sys.argv[1] == '--traduzioni':
    # Traduzioni compatte per le altre lingue: python3 mira_catalogo.py --traduzioni cartella en,es  → stdout base64(gzip(json))
    # {"en": {"cane": "dog", ...}, ...} solo per le lingue chieste (si portano via una o due per volta).
    cart = sys.argv[2]; vogliamo = sys.argv[3].split(','); out = {l: {} for l in vogliamo}
    for r in open(os.path.join(cart, 'traduzioni.jsonl')):
        d = json.loads(r)
        for l in vogliamo:
            if d['t'].get(l): out[l][d['w']] = d['t'][l]
    sys.stdout.write(base64.b64encode(gzip.compress(json.dumps(out, ensure_ascii=False, separators=(',', ':')).encode(), 9)).decode())
    sys.exit(0)
cand = json.load(open(sys.argv[1])); cart = sys.argv[2]; os.makedirs(cart, exist_ok=True)
url = sys.argv[3] if len(sys.argv) > 3 else 'http://127.0.0.1:8099/v1/chat/completions'
PAR = int(sys.argv[4]) if len(sys.argv) > 4 else 8
LOTTO = int(os.environ.get("LOTTO", "30"))  # lotti più piccoli (es. LOTTO=5) per le coppie che Mira non riesce a leggere
SIS = """Sei un giudice di un gioco di parole italiano. Data una PAROLA NASCOSTA e una lista di parole, per ogni parola dai 4 punteggi interi da 0 a 100:
C = contestuale-semantico: vicinanza di significato e contesti d'uso (compaiono nelle stesse situazioni, si pensa all'una pensando all'altra).
R = relazionale: legami funzionali, causali, ecologici o associativi (parte di, serve a, cresce su, causa, luogo, chi lo usa).
K = concettuale: somiglianza astratta e proprietà in comune.
F = famiglia: appartenenza alla stessa categoria o famiglia tematica.
Scala: 90-100 legame fortissimo, 60-89 forte, 30-59 medio, 10-29 debole, 0-9 nessun legame. Parole grammaticali (di, sotto, aveva) e parole senza legame: valori bassi. Sii severo e coerente.
Esempio, parola nascosta ALBERO: pino C95 R98 K98 F100; fungo C78 R85 K45 F85; acqua C75 R90 K40 F45; telefono C3 R2 K2 F0.
Rispondi SOLO con righe nel formato: parola|C|R|K|F , una per parola, nello stesso ordine, senza altro testo."""
GEN = """Elenca le 40 parole italiane più legate di significato alla parola data: sinonimi, parti, oggetti, luoghi, persone, azioni e cose che vengono in mente subito. Solo nomi comuni, verbi o aggettivi in minuscolo, una parola per riga, niente nomi propri, niente forme della parola stessa, niente numeri né spiegazioni."""
VER = """Gioco di parole italiano. Rispondi solo «sì» o «no». La seconda parola ha un vero legame di SIGNIFICATO con la prima (stessa cosa, parte, uso, luogo, categoria, situazione)? Una somiglianza solo di suono o di lettere NON conta. Nomi di paesi, cognomi o marchi che somigliano alla parola NON contano."""
lock = threading.Lock()
def chiama(sis, msg, maxt):
    body = {"model": "mira-base", "messages": [{"role": "system", "content": sis}, {"role": "user", "content": msg}],
            "temperature": 0, "seed": 42, "max_tokens": maxt, "cache_prompt": True,
            "chat_template_kwargs": {"enable_thinking": False}}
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
        for tent in range(3):
            try: x(); break
            except Exception as e: print("errore", nome, e, flush=True); time.sleep(5)
        fatti[0] += 1
        if fatti[0] % 50 == 0: print(f"{nome} {fatti[0]}/{len(lavori)} {time.time()-t0:.0f}s", flush=True)
    with ThreadPoolExecutor(PAR) as p: list(p.map(uno, lavori))
    print(f"{nome} FINE {len(lavori)} lavori in {time.time()-t0:.0f}s", flush=True)

SOLO = os.environ.get('SOLO_PUNTEGGI') == '1'  # parole nuove (mira_parole.py): solo la fase 2, senza generare né tradurre
# ---- 1. generazione
fg = open(os.path.join(cart, 'genera.jsonl'), 'a'); fatte = letti('genera.jsonl', lambda d: d['s'])
def gen(s):
    def f():
        t = chiama(GEN, "Parola: " + s.upper(), 400)
        ws = [w.strip().strip('-*•.0123456789) ').lower() for w in t.splitlines()]
        ws = [w for w in ws if re.fullmatch(r"[a-zàèéìòù']{3,30}", w) and w != s][:40]
        scrivi(fg, {"s": s, "g": ws})
    return f
esegui([gen(s) for s in cand if s not in fatte and not SOLO], 'genera')
for r in ([] if SOLO else open(os.path.join(cart, 'genera.jsonl'))):
    d = json.loads(r); base = cand[d['s']]; v = set(base)
    base += [w for w in d['g'] if w not in v and not v.add(w)]

# ---- 2. punteggi
fp = open(os.path.join(cart, 'punteggi.jsonl'), 'a'); fatto = letti('punteggi.jsonl', lambda d: (d['s'], d['w']))
def lotto(s, ws):
    def f():
        resto = ws
        for giro in range(3):
            msg = f"PAROLA NASCOSTA: {s.upper()}\nParole:\n" + "\n".join(resto)
            ris = {}
            for riga in chiama(SIS, msg, 1500).splitlines():
                p = [x.strip() for x in riga.strip().strip('-* ').split('|')]
                if len(p) >= 5 and all(re.fullmatch(r"\d{1,3}", x) for x in p[1:5]):
                    ris[p[0].lower()] = [min(100, int(x)) for x in p[1:5]]
            for w in resto:
                if w in ris: scrivi(fp, {"s": s, "w": w, "c": ris[w]})
            resto = [w for w in resto if w not in ris]
            if not resto: break
    return f
lavori = []
for s, ws in cand.items():
    resto = [w for w in ws if (s, w) not in fatto]
    lavori += [lotto(s, resto[i:i+LOTTO]) for i in range(0, len(resto), LOTTO)]
esegui(lavori, 'punteggi')
if SOLO: print('TUTTO FATTO', flush=True); sys.exit(0)

# ---- 3. verifica delle sospette
sos = set()
for r in open(os.path.join(cart, 'punteggi.jsonl')):
    d = json.loads(r); s, w = d['s'], d['w']
    v = sum(a * b for a, b in zip(P, d['c']))
    if v >= 40 and w not in (s + 's', s[:-1] + 'i', s[:-1] + 'e') and (w[:3] == s[:3] or w[-3:] == s[-3:]): sos.add((s, w))
if os.path.exists(os.path.join(cart, 'sospette.json')):
    sos |= {tuple(x) for x in json.load(open(os.path.join(cart, 'sospette.json')))}
fv = open(os.path.join(cart, 'verifica.jsonl'), 'a'); fatte = letti('verifica.jsonl', lambda d: (d['s'], d['w']))
def ver(s, w):
    def f():
        t = chiama(VER, f"Prima parola: {s}\nSeconda parola: {w}", 5).strip().lower()
        scrivi(fv, {"s": s, "w": w, "si": t.startswith('s')})
    return f
esegui([ver(s, w) for s, w in sorted(sos) if (s, w) not in fatte], 'verifica')

# ---- 4. traduzioni per le altre 5 lingue (stessi punteggi in tutte le lingue: albero/pino = tree/pine)
# Si traducono una volta le parole italiane che Mira ha giudicato ≥ 40 per almeno una soluzione
# (le altre restano basse in ogni lingua). Lotti di 40, temperatura 0, una riga per parola.
TRA = """Traduci ogni parola italiana nella parola singola più comune con lo stesso significato in inglese (en), spagnolo (es), portoghese del Brasile (pt), francese (fr) e tedesco (de). Mantieni numero (singolare/plurale) e tipo (nome, verbo all'infinito, aggettivo). Tutto in minuscolo, una sola parola per lingua (in tedesco anche parole composte). Rispondi SOLO con righe nel formato: italiano|en|es|pt|fr|de , una per parola, nello stesso ordine."""
alte = set()
for r in open(os.path.join(cart, 'punteggi.jsonl')):
    d = json.loads(r)
    if sum(a * b for a, b in zip(P, d['c'])) >= 40: alte.add(d['w'])
alte |= set(cand)  # anche le soluzioni (per controllo con enigmi_lingue.json)
ft = open(os.path.join(cart, 'traduzioni.jsonl'), 'a'); fatte = letti('traduzioni.jsonl', lambda d: d['w'])
def tra(ws):
    def f():
        resto = ws
        for giro in range(3):
            ris = {}
            for riga in chiama(TRA, "\n".join(resto), 1200).splitlines():
                p = [x.strip().lower() for x in riga.strip().strip('-* ').split('|')]
                if len(p) >= 6 and p[0] in resto: ris[p[0]] = dict(zip(['en', 'es', 'pt', 'fr', 'de'], p[1:6]))
            for w in resto:
                if w in ris: scrivi(ft, {"w": w, "t": ris[w]})
            resto = [w for w in resto if w not in ris]
            if not resto: break
    return f
lista = sorted(alte - fatte)
esegui([tra(lista[i:i+40]) for i in range(0, len(lista), 40)], 'traduzioni')
print("TUTTO FATTO", flush=True)
