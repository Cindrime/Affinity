#!/usr/bin/env python3
# Mira giudica OGNI parola del vocabolario per OGNI soluzione, in tutte le 6 lingue (14/12/2026, ordine di Andrei).
# Solo libreria standard, riprendibile. Uso sul pod:
#   python3 mira_tutte.py cartella_dati cartella_uscita [url] [paralleli]
# Dati: soluzioni.json {lingua: [parole soluzione]} e vocabolario-<lingua>.txt (una parola per riga, in ordine di frequenza).
# Metodo (passaggio unico, sistematico): per ogni soluzione Mira legge il vocabolario a lotti di LOTTO parole e scrive SOLO
# quelle che hanno un legame di significato con la soluzione, con un punteggio 0-100; le altre del lotto sono «nessun legame»
# secondo Mira. Si va per fasce di frequenza (prime 20.000 parole per tutte le soluzioni, poi 20.000-40.000, …): se il credito
# finisce, le parole più comuni sono già fatte. Uscita: tutte.jsonl, una riga per lotto {l, s, a (inizio), n, r: {parola: punteggio}}.
import json, sys, re, os, time, threading, urllib.request
from concurrent.futures import ThreadPoolExecutor
D, cart = sys.argv[1], sys.argv[2]; os.makedirs(cart, exist_ok=True)
url = sys.argv[3] if len(sys.argv) > 3 else 'http://127.0.0.1:8099/v1/chat/completions'
PAR = int(sys.argv[4]) if len(sys.argv) > 4 else 10
LOTTO = int(os.environ.get('LOTTO', '150')); FASCIA = int(os.environ.get('FASCIA', '21000'))
LINGUE = os.environ.get('LINGUE', 'it,en,es,pt,fr,de').split(',')
NOMI = {'it': 'italiane', 'en': 'inglesi', 'es': 'spagnole', 'pt': 'portoghesi (Brasile)', 'fr': 'francesi', 'de': 'tedesche'}
SIS = """Sei il giudice di un gioco di parole («caldo o freddo»). Ti do una PAROLA NASCOSTA e un elenco di parole {lingua}.
Scrivi SOLO le parole dell'elenco che hanno un legame di SIGNIFICATO con la parola nascosta (sinonimo, parte, oggetto, luogo, persona, azione, categoria, situazione in cui si pensa all'una pensando all'altra), ognuna con un punteggio da 1 a 100:
90-100 legame fortissimo, 60-89 forte, 30-59 medio, 10-29 debole. Una somiglianza solo di suono o di lettere NON è un legame. Parole grammaticali, nomi propri senza legame e parole che non c'entrano: NON scriverle.
Formato: parola|punteggio , una per riga, nello stesso ordine dell'elenco. Se nessuna parola ha un legame scrivi solo: -"""
# PROMPT=tutte (rigiudica, 18/12/2026): Mira scrive TUTTE le parole del lotto con un punteggio, 0 = nessun legame,
# così una parola saltata non viene scambiata per «nessun legame».
if os.environ.get('PROMPT') == 'tutte':
    SIS = """Sei il giudice di un gioco di parole («caldo o freddo»). Ti do una PAROLA NASCOSTA e un elenco di parole {lingua}.
Per OGNUNA delle parole dell'elenco scrivi quanto è legata di SIGNIFICATO alla parola nascosta (sinonimo, parte, oggetto, luogo, persona, azione, categoria, situazione in cui si pensa all'una pensando all'altra), con un punteggio da 0 a 100:
90-100 legame fortissimo, 60-89 forte, 30-59 medio, 10-29 debole, 0 nessun legame. Una somiglianza solo di suono o di lettere NON è un legame; anche un nome proprio, una sigla o una parola che nella lingua dell'elenco significa altro valgono 0 se il loro significato non c'entra.
Formato: parola|punteggio , una per riga, TUTTE le parole, nello stesso ordine dell'elenco."""
sol = json.load(open(os.path.join(D, 'soluzioni.json')))
voc = {l: [w for w in open(os.path.join(D, f'vocabolario-{l}.txt'), encoding='utf8').read().split('\n') if re.fullmatch(r"[^\W\d_][\w'’ -]{0,40}", w)] for l in LINGUE}
# ELENCO=elenco.json.gz (vicine_pod.py): invece di tutto il vocabolario, le parole più vicine a ogni soluzione, per fasce di
# vicinanza (prime FASCIA per tutte le soluzioni, poi le successive). Uscita in vicine.jsonl.
ELENCO = os.environ.get('ELENCO')
if ELENCO:
    import gzip
    EL = json.load(gzip.open(os.path.join(D, ELENCO), 'rt', encoding='utf8'))
    sol = {l: [s for s in sol.get(l, []) if s in EL.get(l, {})] for l in LINGUE}
USCITA = 'vicine.jsonl' if ELENCO else 'tutte.jsonl'
def parole(l, s): return EL[l][s] if ELENCO else voc[l]
lock = threading.Lock()
# URLS=url1,url2,… (misura su più copie di Mira): ogni richiesta va alla copia successiva, a giro.
URLS = [u for u in os.environ.get('URLS', '').split(',') if u] or [url]; giro = [0]
# ORDINE=inverso: lotti dalla fine della fascia (un secondo pod non si sovrappone a quello che va dall'inizio).
# DURATA=secondi: dopo quel tempo non parte nessun lotto nuovo (quelli in corso finiscono). Ogni riga porta t (ora di fine).
# MODELLO=etichetta del motore che ha giudicato (es. q4 = llama.cpp GGUF Q4_K_M, fp8 = vLLM FP8), scritta in ogni riga.
MODELLO = os.environ.get('MODELLO', 'q4')
DURATA = float(os.environ.get('DURATA', '0')); T0 = time.time()
# SCADENZA=secondi epoch (18/12/2026, tetto di spesa): dopo quell'ora non parte nessun lotto nuovo (come DURATA, ma assoluta).
SCADENZA = float(os.environ.get('SCADENZA', '0'))
# PAROLE=1: ogni riga porta anche w = le parole mandate a Mira (serve a --rigiudica: chi manca da r per Mira non ha legame).
PAROLE = os.environ.get('PAROLE') == '1'
def chiama(sis, msg, maxt):
    with lock: u = URLS[giro[0] % len(URLS)]; giro[0] += 1
    body = {"model": "mira-base", "messages": [{"role": "system", "content": sis}, {"role": "user", "content": msg}],
            "temperature": 0, "seed": 42, "max_tokens": maxt, "cache_prompt": True, "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(u, json.dumps(body).encode(), {"Content-Type": "application/json"})
    t = json.load(urllib.request.urlopen(req, timeout=900))["choices"][0]["message"]["content"]
    return re.sub(r"<think>.*?</think>", "", t, flags=re.S)
# GENERA=1 (con ELENCO): prima Mira elenca da sola le 150 parole più legate a ogni soluzione (le più ovvie: fieno, campo,
# gasolio per trattore), che vanno in testa all'elenco se il gioco le conosce. Uscita genera.jsonl {l, s, g}.
GEN = """Elenca le 60 parole {lingua} più legate di significato alla parola data: sinonimi, parti, oggetti, luoghi, persone, azioni, materiali, categorie e cose che vengono in mente subito a chi ci pensa. Nomi comuni, verbi o aggettivi, in minuscolo, anche al plurale se si usa così; una parola per riga, niente nomi propri, niente numeri né spiegazioni."""
if ELENCO and os.environ.get('GENERA') == '1':
    giag = {}
    try:
        for r in open(os.path.join(cart, 'genera.jsonl')): d = json.loads(r); giag[(d['l'], d['s'])] = d['g']
    except FileNotFoundError: pass
    fg = open(os.path.join(cart, 'genera.jsonl'), 'a'); lockg = threading.Lock()
    def gen(l, s):
        t = chiama(GEN.format(lingua=NOMI[l]), "Parola: " + s, 700)
        g = [w.strip().strip('-*•.0123456789) ').lower() for w in t.splitlines()]
        g = [w for w in g if w and w != s][:200]
        with lockg: fg.write(json.dumps({"l": l, "s": s, "g": g}, ensure_ascii=False) + "\n"); fg.flush()
        giag[(l, s)] = g
    def unog(x):
        for _ in range(3):
            try: gen(*x); break
            except Exception as e: print("errore genera", e, flush=True); time.sleep(5)
    lavg = [(l, s) for l in LINGUE for s in sol.get(l, []) if (l, s) not in giag]
    print(f"genera: {len(lavg)} soluzioni", flush=True)
    with ThreadPoolExecutor(PAR) as p: list(p.map(unog, lavg))
    print("genera FINE", flush=True)
    for l in LINGUE:
        vs = set(voc[l])
        for s in sol.get(l, []):
            base = EL[l][s]; visti = set(base)
            nuove = [w for w in giag.get((l, s), []) if w in vs and w not in visti and not visti.add(w)]
            EL[l][s] = (nuove + base)[:int(os.environ.get('MASSIMO', '2150'))]
fatti = set()
try:
    for r in open(os.path.join(cart, USCITA)):
        try: d = json.loads(r); fatti.add((d['l'], d['s'], d['a']))
        except Exception: pass
except FileNotFoundError: pass
fo = open(os.path.join(cart, USCITA), 'a')
def lotto(l, s, a):
    def f():
        ws = parole(l, s)[a:a + LOTTO]; dentro = set(ws); ris = {}
        for riga in chiama(SIS.format(lingua=NOMI[l]), f"PAROLA NASCOSTA: {s.upper()}\nElenco:\n" + "\n".join(ws), 1200).splitlines():
            p = [x.strip() for x in riga.strip().strip('-*• ').split('|')]
            if len(p) >= 2 and p[0].lower() in dentro and re.fullmatch(r"\d{1,3}", p[1]): ris[p[0].lower()] = min(100, int(p[1]))
        riga = {"l": l, "s": s, "a": a, "n": len(ws), "r": ris, "t": round(time.time(), 1), "m": MODELLO}
        if PAROLE: riga["w"] = ws
        with lock: fo.write(json.dumps(riga, ensure_ascii=False) + "\n"); fo.flush()
    return f
t0 = time.time(); n = [0]
def uno(x):
    if DURATA and time.time() - T0 > DURATA: return
    if SCADENZA and time.time() > SCADENZA: return
    for _ in range(3):
        try: x(); break
        except Exception as e: print("errore", e, flush=True); time.sleep(5)
    n[0] += 1
    if n[0] % 200 == 0: print(f"{n[0]} lotti {time.time()-t0:.0f}s", flush=True)
massimo = max(len(parole(l, s)) for l in LINGUE for s in sol.get(l, [])) if ELENCO else max(len(v) for v in voc.values())
# FASCE=n (18/12/2026): fa solo le prime n fasce (poi si rilancia senza FASCE per le altre; i lotti fatti non si rifanno)
FASCE = int(os.environ.get('FASCE', '0'))
for k, inizio in enumerate(range(0, massimo, FASCIA)):
    if FASCE and k >= FASCE: break
    lav = [lotto(l, s, a) for l in LINGUE for s in sol.get(l, []) for a in range(inizio, min(inizio + FASCIA, len(parole(l, s))), LOTTO)
           if (l, s, a) not in fatti]
    if os.environ.get('ORDINE') == 'inverso': lav.reverse()
    print(f"fascia {inizio}-{inizio + FASCIA}: {len(lav)} lotti", flush=True)
    with ThreadPoolExecutor(PAR) as p: list(p.map(uno, lav))
    open(os.path.join(cart, f'FASCIA_{inizio}'), 'w').write(time.ctime())
if FASCE: open(os.path.join(cart, f'FINE_FASCE_{FASCE}'), 'w').write(time.ctime())
elif SCADENZA and time.time() > SCADENZA: open(os.path.join(cart, 'SCADUTO'), 'w').write(time.ctime())
else: open(os.path.join(cart, 'FINE_TUTTE'), 'w').write(time.ctime())
print("TUTTO FATTO", flush=True)
