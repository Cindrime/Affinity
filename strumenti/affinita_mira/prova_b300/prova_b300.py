# Prova di velocità e costo di Mira (vLLM FP8) su una scheda nuova (es. B300), 14/12/2026.
# Stessi lotti per ogni scheda: prova_b300/lotti_b300.jsonl.gz (4.000 lotti, 577.556 coppie):
#   A 2.000 lotti già giudicati da FP8 sull'H200 (ripetibilità), B 1.500 lotti del modello compresso Q4 con punteggi >=50
#   (falsi alti come carotide/cucito), C 500 lotti di parole MAI giudicate (copertura, con coniglio/talpa e cuoco/polizia).
# Stesso prompt e stessi parametri di mira_tutte.py (giudizio rapido, temperature 0, seed 42, max_tokens 1200).
# Uso: python3 prova_b300.py lotti_b300.jsonl.gz uscita.jsonl URL PAR      → poi rapporto_b300.py
import json, sys, re, gzip, time, threading, urllib.request
from concurrent.futures import ThreadPoolExecutor
fin, fout, url, PAR = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
NOMI = {'it': 'italiane', 'en': 'inglesi', 'es': 'spagnole', 'pt': 'portoghesi (Brasile)', 'fr': 'francesi', 'de': 'tedesche'}
SIS = """Sei il giudice di un gioco di parole («caldo o freddo»). Ti do una PAROLA NASCOSTA e un elenco di parole {lingua}.
Scrivi SOLO le parole dell'elenco che hanno un legame di SIGNIFICATO con la parola nascosta (sinonimo, parte, oggetto, luogo, persona, azione, categoria, situazione in cui si pensa all'una pensando all'altra), ognuna con un punteggio da 1 a 100:
90-100 legame fortissimo, 60-89 forte, 30-59 medio, 10-29 debole. Una somiglianza solo di suono o di lettere NON è un legame. Parole grammaticali, nomi propri senza legame e parole che non c'entrano: NON scriverle.
Formato: parola|punteggio , una per riga, nello stesso ordine dell'elenco. Se nessuna parola ha un legame scrivi solo: -"""
lotti = [json.loads(r) for r in gzip.open(fin, 'rt', encoding='utf8')]
fatti = set()
try:
    for r in open(fout, encoding='utf8'): d = json.loads(r); fatti.add((d['k'], d['l'], d['s'], str(d['a'])))
except FileNotFoundError: pass
fo = open(fout, 'a', encoding='utf8'); lock = threading.Lock(); n = [0]; t0 = time.time()
def uno(d):
    ws = d['w']; dentro = set(ws); ris = {}; t1 = time.time()
    for _ in range(3):
        try:
            testo, uso = chiama_l(d['l'], f"PAROLA NASCOSTA: {d['s'].upper()}\nElenco:\n" + "\n".join(ws)); break
        except Exception as e: print("errore", e, flush=True); time.sleep(5)
    else: return
    for riga in testo.splitlines():
        p = [x.strip() for x in riga.strip().strip('-*• ').split('|')]
        if len(p) >= 2 and p[0].lower() in dentro and re.fullmatch(r"\d{1,3}", p[1]): ris[p[0].lower()] = min(100, int(p[1]))
    with lock:
        fo.write(json.dumps({"k": d['k'], "l": d['l'], "s": d['s'], "a": d['a'], "n": len(ws), "r": ris, "t0": round(t1, 2), "t": round(time.time(), 2),
                             "pt": uso.get("prompt_tokens"), "ct": uso.get("completion_tokens")}, ensure_ascii=False) + "\n"); fo.flush()
        n[0] += 1
        if n[0] % 200 == 0: print(f"{n[0]} lotti {time.time() - t0:.0f}s", flush=True)
def chiama_l(l, msg):
    body = {"model": "mira-base", "messages": [{"role": "system", "content": SIS.format(lingua=NOMI[l])}, {"role": "user", "content": msg}],
            "temperature": 0, "seed": 42, "max_tokens": 1200, "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(url, json.dumps(body).encode(), {"Content-Type": "application/json"})
    j = json.load(urllib.request.urlopen(req, timeout=900))
    return re.sub(r"<think>.*?</think>", "", j["choices"][0]["message"]["content"], flags=re.S), j.get("usage", {})
lav = [d for d in lotti if (d['k'], d['l'], d['s'], str(d['a'])) not in fatti]
print(f"lotti da fare {len(lav)} su {len(lotti)}, PAR {PAR}", flush=True)
with ThreadPoolExecutor(PAR) as p: list(p.map(uno, lav))
print(f"FINE {n[0]} lotti {time.time() - t0:.0f}s", flush=True)
