#!/usr/bin/env python3
# Parole comuni che il gioco non conosce («rucola», 13/12/2026): Mira elenca parole di tutti i giorni per
# categoria nelle 6 lingue; quelle fuori dal vocabolario si aggiungono come «nuove» (applica.mjs).
# Solo libreria standard, riprendibile. Uso sul pod:
#   python3 mira_parole.py comuni  cartella [url] [paralleli]          → comuni.jsonl {l, cat, p:[...]}
#   python3 mira_parole.py vicine  mancanti.json cartella [url] [par]  → vicine.jsonl {l, w, it, alt:[...]}
#        mancanti.json = {"it": [...], "en": [...], ...}: per ogni parola Mira dà la traduzione italiana
#        (per avere lo stesso punteggio in tutte le lingue) e 5 parole comuni della stessa lingua con lo
#        stesso significato o il più vicino possibile (la prima che il gioco conosce fa da «equivalente»)
#   python3 mira_parole.py --uscita cartella file.jsonl                  → stdout base64(gzip(file))
import json, sys, re, os, time, threading, urllib.request, gzip, base64
from concurrent.futures import ThreadPoolExecutor
if sys.argv[1] == '--uscita':
    sys.stdout.write(base64.b64encode(gzip.compress(open(os.path.join(sys.argv[2], sys.argv[3]), 'rb').read(), 9)).decode())
    sys.exit(0)
fase = sys.argv[1]
if fase == 'comuni': cart, resto = sys.argv[2], sys.argv[3:]
else: manc, cart, resto = json.load(open(sys.argv[2])), sys.argv[3], sys.argv[4:]
os.makedirs(cart, exist_ok=True)
url = resto[0] if resto else 'http://127.0.0.1:8099/v1/chat/completions'
PAR = int(resto[1]) if len(resto) > 1 else 4
NOMI = {'it': 'italiano', 'en': 'inglese', 'es': 'spagnolo', 'pt': 'portoghese del Brasile', 'fr': 'francese', 'de': 'tedesco'}
CAT = ["frutta", "verdura, insalate ed erbe aromatiche", "piatti, cibi e cucina di tutti i giorni", "dolci, snack e colazione",
       "bevande", "spezie, condimenti e frutta secca", "animali domestici e da fattoria", "animali selvatici", "uccelli",
       "pesci e animali di mare", "insetti e piccoli animali", "alberi, piante e fiori", "corpo umano", "salute, malattie e medicina",
       "vestiti, scarpe e accessori", "casa, stanze e mobili", "utensili da cucina ed elettrodomestici", "bagno, igiene e pulizia",
       "attrezzi e fai da te", "giardino e campagna", "città, edifici e luoghi pubblici", "natura e paesaggi", "tempo e meteo",
       "trasporti e veicoli", "sport", "giochi e giocattoli", "musica e strumenti", "scuola, ufficio e cancelleria",
       "lavori e mestieri", "tecnologia e telefoni", "negozi, soldi e acquisti", "feste, tradizioni e ricorrenze",
       "famiglia e persone", "emozioni e carattere", "verbi di azioni quotidiane (all'infinito)", "aggettivi comuni",
       "colori, forme e materiali", "mare, spiaggia e vacanze", "viaggi e turismo", "cinema, libri, arte e spettacolo"]
lock = threading.Lock()
def chiama(msg, maxt):
    body = {"model": "mira-base", "messages": [{"role": "user", "content": msg}], "temperature": 0, "seed": 42,
            "max_tokens": maxt, "cache_prompt": True, "chat_template_kwargs": {"enable_thinking": False}}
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
def esegui(lavori, nome):
    t0 = time.time(); fatti = [0]
    def uno(x):
        for tent in range(3):
            try: x(); break
            except Exception as e: print("errore", nome, e, flush=True); time.sleep(5)
        fatti[0] += 1
        if fatti[0] % 20 == 0: print(f"{nome} {fatti[0]}/{len(lavori)} {time.time()-t0:.0f}s", flush=True)
    with ThreadPoolExecutor(PAR) as p: list(p.map(uno, lavori))
    print(f"{nome} FINE {len(lavori)} lavori in {time.time()-t0:.0f}s", flush=True)
PAROLA = r"[a-zàâäçéèêëíìîïñóòôöúùûüœß'-]{2,30}"
if fase == 'comuni':
    f = open(os.path.join(cart, 'comuni.jsonl'), 'a'); fatte = letti('comuni.jsonl', lambda d: (d['l'], d['cat']))
    def com(l, c):
        def g():
            t = chiama(f"Elenca 80 parole comuni di tutti i giorni in {NOMI[l]} sulla categoria: {c}. Parole che una persona "
                       f"qualunque usa o conosce (anche cose della cucina e della vita quotidiana come rucola, scolapasta, "
                       f"ciabatte). Scrivi le parole in {NOMI[l]}, al singolare, in minuscolo, una per riga, senza articoli, "
                       f"senza numeri né spiegazioni, niente nomi propri.", 900)
            ws = [w.strip().strip('-*•.0123456789) ').lower() for w in t.splitlines()]
            ws = list(dict.fromkeys(w for w in ws if re.fullmatch(PAROLA, w)))[:80]
            with lock: f.write(json.dumps({"l": l, "cat": c, "p": ws}, ensure_ascii=False) + "\n"); f.flush()
        return g
    esegui([com(l, c) for l in NOMI for c in CAT if (l, c) not in fatte], 'comuni')
else:
    f = open(os.path.join(cart, 'vicine.jsonl'), 'a'); fatte = letti('vicine.jsonl', lambda d: (d['l'], d['w']))
    def vic(l, ws):
        def g():
            resto = ws
            for giro in range(3):
                t = chiama(f"Per ogni parola in {NOMI[l]} scrivi: la parola; «sì» se è una parola vera di {NOMI[l]}, scritta giusta "
                           f"(accenti compresi) e di uso comune, altrimenti «no» (refusi, parole di un'altra lingua, parole inventate); "
                           f"la sua traduzione italiana più comune (una parola); e 5 parole comuni in {NOMI[l]} con lo stesso significato "
                           f"o il significato più vicino possibile (sinonimi, poi la categoria: per «rucola» → insalata, verdura). "
                           f"Minuscolo, niente spiegazioni. Rispondi SOLO con righe nel formato: parola|sì o no|italiano|v1|v2|v3|v4|v5 , "
                           f"una per parola, nello stesso ordine.\n"
                           + "\n".join(resto), 2000)
                ris = {}
                for riga in t.splitlines():
                    p = [x.strip().lower() for x in riga.strip().strip('-* ').split('|')]
                    if len(p) >= 4 and p[0] in resto:
                        ris[p[0]] = (p[2], [x for x in p[3:8] if x and x != p[0]], not p[1].startswith('n'))
                with lock:
                    for w in resto:
                        if w in ris: f.write(json.dumps({"l": l, "w": w, "valida": ris[w][2], "it": ris[w][0], "alt": ris[w][1]}, ensure_ascii=False) + "\n")
                    f.flush()
                resto = [w for w in resto if w not in ris]
                if not resto: break
        return g
    lav = []
    for l, ws in manc.items():
        ws = [w for w in ws if (l, w) not in fatte]
        lav += [vic(l, ws[i:i+30]) for i in range(0, len(ws), 30)]
    esegui(lav, 'vicine')
print("TUTTO FATTO", flush=True)
