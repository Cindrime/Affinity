#!/usr/bin/env python3
# Prova di creazione enigmi su un pod con vLLM già acceso (14/12/2026, B300): pipeline v3 di Mira (strumenti/mira/enigmi_v3.py),
# N parole insieme, si lanciano parole nuove per LANCIO secondi e alle TETTO secondi si ferma TUTTO (tetto di Andrei: 10 minuti).
# NIENTE invio diretto (niente chiave): gli enigmi passati finiscono in pronti.json, che va messo in strumenti/mira_import/enigmi/
# (+ nome in indice.json): il server li importa da solo nel pannello «Da approvare» (PR 799).
# Uso: python3 prova_enigmi.py URL MODELLO N LANCIO TETTO PREZZO_ORA
import collections, json, os, random, subprocess, sys, time, urllib.request
URL, MOD, N, LANCIO, TETTO, PREZZO = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5]), float(sys.argv[6])
BASE = os.path.dirname(os.path.abspath(__file__)); COD = BASE + "/codice"; DIR = BASE + "/lavori"; os.makedirs(DIR, exist_ok=True)
cfg = json.load(open(COD + "/enigmi_v3_config.json"))
def metti(d):  # base_url e model_name ovunque siano nella configurazione
    if isinstance(d, dict):
        for k in list(d):
            if k == "base_url": d[k] = URL
            elif k == "model_name": d[k] = MOD
            else: metti(d[k])
metti(cfg); json.dump(cfg, open(COD + "/config_prova.json", "w"), ensure_ascii=False, indent=1)
env = dict(os.environ); env.pop("INVIA", None); env.pop("AFFINITY_TOKEN", None); env["MIRA_URL"] = URL; env["MIRA_MODELLO"] = MOD
base_metriche = URL.split("/v1/")[0] + "/metrics"
def metriche():
    try:
        t = urllib.request.urlopen(base_metriche, timeout=10).read().decode(); g = p = 0.0
        for r in t.splitlines():
            if r.startswith("vllm:generation_tokens_total"): g += float(r.split()[-1])
            if r.startswith("vllm:prompt_tokens_total"): p += float(r.split()[-1])
        return g, p
    except Exception: return None, None
gia = set(x.lower() for x in json.load(open(COD + "/gia_inviate.json")))
nome = lambda w: (w["parole"].get("it") or next(iter(w["parole"].values()))) if isinstance(w, dict) else w
parole = [w for w in json.load(open(COD + "/parole_nuove.json"))["parole"] if nome(w).lower() not in gia]; random.seed(14)
if os.environ.get("IN_ORDINE") != "1": random.shuffle(parole)  # IN_ORDINE=1: catalogo dei concetti, dal primo lotto libero
coda = list(parole); attivi = {}; fatti = []; k = 0; g0, p0 = metriche(); T0 = time.time()
def lancia(w):
    global k
    k += 1; d = f"{DIR}/l{k}"; os.makedirs(d, exist_ok=True)
    json.dump({"parole": [w]}, open(d + "/p.json", "w"), ensure_ascii=False)
    e = dict(env, V3_CONFIG=COD + "/config_prova.json", V3_SCARTI="scarti.jsonl", V3_VALIDATI="validati.jsonl", ENIGMI_V2_AVANZAMENTO="avanz.json")
    return subprocess.Popen(["python3", COD + "/enigmi_v3.py", "p.json", "-", "uscita.json"], cwd=d, env=e,
                            stdout=open(d + "/log.txt", "w"), stderr=subprocess.STDOUT), d, time.time(), w
interrotti = []
while True:
    ora = time.time() - T0
    while len(attivi) < N and ora < LANCIO and coda:
        pr, d, t, w = lancia(coda.pop(0)); attivi[pr.pid] = (pr, d, t, nome(w))
    for pid, (pr, d, t, w) in list(attivi.items()):
        if pr.poll() is not None: fatti.append({"parola": w, "dir": d, "inizio": round(t - T0), "fine": round(time.time() - T0)}); del attivi[pid]
    if not attivi and (ora >= LANCIO or not coda): break
    if ora >= TETTO:
        for pr, d, t, w in attivi.values(): pr.kill(); interrotti.append(w)
        break
    time.sleep(2)
g1, p1 = metriche(); T = time.time() - T0
pronti = []; motivi = collections.Counter(); scartate = []
for f in fatti:
    v = f["dir"] + "/validati.jsonl"
    righe = [json.loads(r) for r in open(v)] if os.path.exists(v) else []
    if righe: pronti += righe
    else: scartate.append(f["parola"])
    s = f["dir"] + "/scarti.jsonl"
    if os.path.exists(s):
        for r in open(s):
            m = json.loads(r).get("motivo", "?"); motivi[m.split(":")[0] + ": " + ":".join(m.split(":")[1:2]).strip()[:50]] += 1
json.dump(pronti, open(BASE + "/pronti.json", "w"), ensure_ascii=False, indent=1)
ris = {"secondi": round(T), "parole_lanciate": k, "finite": len(fatti), "enigmi_passati": len(pronti), "parole_scartate": len(scartate),
       "interrotte_al_tetto": len(interrotti), "enigmi_al_minuto": round(len(pronti) / (T / 60), 2),
       "dollari_per_enigma": round(PREZZO * T / 3600 / max(1, len(pronti)), 3), "costo_prova_dollari": round(PREZZO * T / 3600, 2),
       "token_generati": None if g0 is None else int(g1 - g0), "tok_s_generati": None if g0 is None else round((g1 - g0) / T),
       "passate": [e.get("parola") for e in pronti], "scartate": scartate, "interrotte": interrotti,
       "motivi_scarto_tentativi": motivi.most_common(15)}
json.dump(ris, open(BASE + "/risultato.json", "w"), ensure_ascii=False, indent=1)
print(json.dumps(ris, ensure_ascii=False))
