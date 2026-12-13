#!/usr/bin/env python3
# Mira assegna i 4 criteri del modello di affinità (C, R, K, F, 0-100) a parole candidate.
# Uso: python3 punteggi_mira.py candidati.json uscita.jsonl [url]
# Ripetibile: temperatura 0, seme fisso, stesso testo; riprende da dove era rimasto.
import json, sys, re, time, urllib.request
cand = json.load(open(sys.argv[1])); out = sys.argv[2]
url = sys.argv[3] if len(sys.argv) > 3 else 'http://127.0.0.1:8086/v1/chat/completions'
LOTTO = 30
SIS = """Sei un giudice di un gioco di parole italiano. Data una PAROLA NASCOSTA e una lista di parole, per ogni parola dai 4 punteggi interi da 0 a 100:
C = contestuale-semantico: vicinanza di significato e contesti d'uso (compaiono nelle stesse situazioni, si pensa all'una pensando all'altra).
R = relazionale: legami funzionali, causali, ecologici o associativi (parte di, serve a, cresce su, causa, luogo, chi lo usa).
K = concettuale: somiglianza astratta e proprietà in comune.
F = famiglia: appartenenza alla stessa categoria o famiglia tematica.
Scala: 90-100 legame fortissimo, 60-89 forte, 30-59 medio, 10-29 debole, 0-9 nessun legame. Parole grammaticali (di, sotto, aveva) e parole senza legame: valori bassi. Sii severo e coerente.
Esempio, parola nascosta ALBERO: pino C95 R98 K98 F100; fungo C78 R85 K45 F85; acqua C75 R90 K40 F45; telefono C3 R2 K2 F0.
Rispondi SOLO con righe nel formato: parola|C|R|K|F , una per parola, nello stesso ordine, senza altro testo."""
fatto = set()
try:
    for r in open(out): d = json.loads(r); fatto.add((d['s'], d['w']))
except FileNotFoundError: pass
def chiedi(s, parole):
    msg = f"PAROLA NASCOSTA: {s.upper()}\nParole:\n" + "\n".join(parole)
    body = {"messages": [{"role": "system", "content": SIS}, {"role": "user", "content": msg}],
            "temperature": 0, "seed": 42, "max_tokens": 1500, "cache_prompt": True,
            "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(url, json.dumps(body).encode(), {"Content-Type": "application/json"})
    t = json.load(urllib.request.urlopen(req, timeout=600))["choices"][0]["message"]["content"]
    t = re.sub(r"<think>.*?</think>", "", t, flags=re.S)
    ris = {}
    for riga in t.splitlines():
        p = [x.strip() for x in riga.strip().strip('-* ').split('|')]
        if len(p) >= 5 and all(re.fullmatch(r"\d{1,3}", x) for x in p[1:5]):
            ris[p[0].lower()] = [min(100, int(x)) for x in p[1:5]]
    return ris
f = open(out, 'a'); t0 = time.time(); n = 0
for s, parole in cand.items():
    resto = [w for w in parole if (s, w) not in fatto]
    for i in range(0, len(resto), LOTTO):
        lotto = resto[i:i+LOTTO]
        for tent in range(3):
            try:
                ris = chiedi(s, lotto); mancano = [w for w in lotto if w not in ris]
                for w in lotto:
                    if w in ris: f.write(json.dumps({"s": s, "w": w, "crit": ris[w]}, ensure_ascii=False) + "\n")
                f.flush(); n += len(lotto) - len(mancano)
                if mancano and tent < 2: lotto = mancano; continue
                break
            except Exception as e:
                print("errore", s, e, flush=True); time.sleep(5)
        print(f"{s} {i+len(lotto)}/{len(resto)} tot {n} {time.time()-t0:.0f}s", flush=True)
print("FINE", n, flush=True)
